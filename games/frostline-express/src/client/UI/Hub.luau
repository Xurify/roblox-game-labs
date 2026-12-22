--!strict
-- Hub: the station kiosk. A striped awning, lamplit shelves, enamel signs down the side for each counter.
local Players = game:GetService("Players")
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Sheet = require(script.Parent.Sheet)
local Wares = require(script.Parent.Wares)
local Hud = require(script.Parent.Hud)
local P = Look.P

local Hub = {}
local FADED = Color3.fromRGB(116, 88, 66)
local W, H = 1180, 680
local TABS = {
	{ "Passport", "Passport", "document" },
	{ "Merchant", "Merchant", "shopping-basket" },
	{ "Loom", "Loom", "clothes-hanger" },
	{ "Locker", "Locker", "backpack" },
	{ "SwapPost", "Swap post", "two-arrows-switch-right" },
	{ "Cabin", "Settings", "gear" },
}
local TITLES: { [string]: string } = {
	Passport = "Traveller's passport",
	Merchant = "Night merchant",
	Loom = "The coat loom",
	Locker = "Lost luggage",
	SwapPost = "Swap post",
	Cabin = "Comfort and sound",
}
local tab = "Merchant"
local stage: Frame
local title: TextLabel
local purse: TextLabel
local purseAt = -1
local tabs: { [string]: { b: TextButton, lit: Frame } } = {}
local ticking: { () -> () } = {}
local chosen: number? = nil
local offer: { id: any, text: string }? = nil
Hub.shake = true

local function solid(parent: Instance, color: Color3, props: Look.Props): Frame
	local f = Look.frame(parent, props)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	return f
end
local function words(b: Instance): TextLabel?
	return b:FindFirstChild("Words", true) :: TextLabel?
end
local function price(parent: Instance, text: string, icon: string?, props: Look.Props): Frame
	local t = Look.plate(parent, "tag", props)
	local row = Look.frame(t, { Size = UDim2.fromScale(1, 1) })
	Look.list(row, 6, true, true)
	if icon then
		Look.icon(row, icon, 22, P.Red, { LayoutOrder = 1 })
	end
	Look.text(row, text, 22, P.Ink, {
		FontFace = Look.Bold,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.None,
	})
	return t
end
-- A lamplit alcove with a plank to stand things on.
local function alcove(parent: Instance, props: Look.Props): Frame
	local a = solid(parent, Color3.fromRGB(70, 34, 26), props)
	Look.round(a, 8)
	Look.line(a, P.MahoganyDark, 3)
	Look.fade(a, Color3.fromRGB(255, 214, 160), Color3.fromRGB(96, 70, 90), 90)
	local g = Look.picture(a, "glow", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromScale(1.05, 1),
		ImageColor3 = P.Amber,
		ImageTransparency = 0.55,
	})
	g.ZIndex = 1
	return a
end
local function plank(parent: Instance, y: number, w: number)
	local s =
		solid(parent, P.Mahogany, { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(w, 16), ZIndex = 3 })
	Look.fade(s, Color3.fromRGB(255, 220, 190), Color3.fromRGB(130, 110, 110), 90)
	Look.round(s, 4)
	Look.line(s, P.MahoganyDark, 2)
end

local draw: () -> ()
local pages: { [string]: (Frame, any) -> () } = {}

function pages.Merchant(f, p)
	local clock = Look.text(f, "", 20, P.Cream, {
		FontFace = Look.Bold,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 0),
		Size = UDim2.fromOffset(360, 28),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	Look.text(f, "Tonight's goods", 25, P.BrassLight, { FontFace = Look.Display, Size = UDim2.fromOffset(400, 32) })
	table.insert(ticking, function()
		clock.Text = "New stock in " .. Look.long(p.merchantIn - (os.clock() - Hub.at))
	end)
	for i, g in p.merchant do
		local x = (i - 1) * 221
		local a = alcove(f, { Position = UDim2.fromOffset(x, 42), Size = UDim2.fromOffset(208, 206) })
		Wares.show(a, g, 24).ZIndex = 2
		local ribbon = solid(
			a,
			Wares.Rarity[g.rarity] or P.Brass,
			{ Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(100, 26), ZIndex = 4 }
		)
		Look.round(ribbon, 3)
		Look.text(ribbon, g.rarity, 19, P.Cream, {
			FontFace = Look.Bold,
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
		})
		Look.text(f, g.name, 21, P.Cream, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(x, 270),
			Size = UDim2.fromOffset(208, 26),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		if g.owned then
			local o = Look.text(f, "In your locker", 19, P.BrassLight, {
				FontFace = Look.Italic,
				Position = UDim2.fromOffset(x, 304),
				Size = UDim2.fromOffset(208, 40),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			o.TextTransparency = 0.1
		else
			local can = p.embers >= g.price
			local b = Look.button(
				f,
				nil,
				{ Position = UDim2.fromOffset(x + 24, 302), Size = UDim2.fromOffset(160, 56) },
				function()
					if can then
						Bus.meta("Buy", g.id)
						Sfx.play("coin")
					else
						Sfx.play("error")
						Hub.nudge()
					end
				end
			)
			local t = price(b, tostring(g.price), "flame", { Size = UDim2.fromScale(1, 1) })
			if not can then
				for _, d in t:GetDescendants() do
					if d:IsA("TextLabel") then
						d.TextTransparency = 0.45
					end
				end
			end
		end
	end
	plank(f, 246, 872)
	Look.text(
		f,
		"Special orders",
		25,
		P.BrassLight,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(0, 376), Size = UDim2.fromOffset(300, 32) }
	)
	local row = Look.scroll(f, {
		Position = UDim2.fromOffset(0, 412),
		Size = UDim2.new(1, 0, 0, 104),
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
	})
	Look.list(row, 10, true)
	for i, d in p.products do
		local b = Look.button(row, "ticketRed", { LayoutOrder = i, Size = UDim2.fromOffset(280, 92) }, function()
			Bus.meta("Purchase", d.id)
		end)
		Look.text(
			b,
			d.name,
			20,
			P.Cream,
			{ FontFace = Look.Bold, Position = UDim2.fromOffset(22, 10), Size = UDim2.new(1, -44, 0, 26) }
		)
		Look.text(b, d.text, 19, P.CreamDark, { Position = UDim2.fromOffset(22, 34), Size = UDim2.new(1, -44, 0, 22) })
		Look.text(
			b,
			tostring(d.robux) .. " Robux",
			20,
			P.BrassLight,
			{ FontFace = Look.Bold, Position = UDim2.fromOffset(22, 56), Size = UDim2.new(1, -44, 0, 26) }
		)
	end
end

function pages.Loom(f, p)
	local a = alcove(f, { Size = UDim2.fromOffset(430, 430) })
	local left = p.loomIn
	local wip = {
		name = "loom-work",
		slot = "Trim",
		rgb = if left == nil
			then { 0.5, 0.42, 0.36 }
			elseif left <= 0 then { 0.95, 0.68, 0.24 }
			else { 0.62, 0.16, 0.28 },
	}
	wip.name ..= if left == nil then "0" elseif left <= 0 then "2" else "1"
	Wares.show(a, wip, if left == nil then 8 else 90).ZIndex = 2
	plank(f, 424, 430)
	local x = 466
	local head = Look.text(f, "", 36, P.Cream, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(x, 20),
		Size = UDim2.fromOffset(400, 96),
		TextWrapped = true,
	})
	Look.text(
		f,
		"The loom works while you are away. Leave a bolt of cloth and come back for a trim, a lantern or a cabin piece. Some come off the loom marked by the cold.",
		20,
		P.CreamDark,
		{
			Position = UDim2.fromOffset(x, 128),
			Size = UDim2.fromOffset(396, 110),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		}
	)
	if left == nil then
		head.Text = "The loom stands empty"
		local can = p.embers >= p.loomCost
		local b = Look.sign(
			f,
			if can then "signRed" else "signGrey",
			`Start weaving, {p.loomCost}`,
			"flame",
			P.Cream,
			{ Position = UDim2.fromOffset(x, 262), Size = UDim2.fromOffset(320, 68) },
			function()
				if can then
					Bus.meta("StartLoom")
					Sfx.play("rustle")
				else
					Sfx.play("error")
					Hub.nudge()
				end
			end
		)
		local _ = b
	elseif left <= 0 then
		head.Text = "Your cloth is ready"
		Look.sign(
			f,
			"signRed",
			"Take it off the loom",
			"gift-box",
			P.Cream,
			{ Position = UDim2.fromOffset(x, 262), Size = UDim2.fromOffset(320, 68) },
			function()
				Bus.meta("CollectLoom")
				Sfx.play("found")
			end
		)
	else
		table.insert(ticking, function()
			head.Text = "Ready in " .. Look.long(math.max(0, left - (os.clock() - Hub.at)))
		end)
	end
	Look.text(f, "Mend a marked item in the locker to change its mark.", 18, P.CreamDark, {
		FontFace = Look.Italic,
		Position = UDim2.fromOffset(x, 390),
		Size = UDim2.fromOffset(396, 48),
		TextWrapped = true,
	})
end

local function shelf(f: Frame, p: any, h: number, pick: (any) -> ())
	local s = Look.scroll(f, { Size = UDim2.fromOffset(560, h) })
	if #p.items == 0 then
		-- a rack of empty pigeonholes, each waiting for something, and a card that says how to fill the first
		local ghosts = { "hat-fedora", "clothes-hanger", "flame", "shopping-basket" }
		for i = 0, math.floor(h / 151) * 4 - 1 do
			local a = alcove(s, {
				Position = UDim2.fromOffset(3 + (i % 4) * 137, 3 + math.floor(i / 4) * 151),
				Size = UDim2.fromOffset(122, 136),
				BackgroundColor3 = Color3.fromRGB(46, 22, 20),
			})
			Look.icon(a, ghosts[(i + math.floor(i / 4)) % 4 + 1], 52, P.Mahogany, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 3,
			})
		end
		local card = Look.plate(f, "card", { Position = UDim2.fromOffset(580, 0), Size = UDim2.fromOffset(292, h) })
		Look.text(card, "Your first piece", 27, P.Ink, {
			FontFace = Look.Display,
			Position = UDim2.fromOffset(22, 24),
			Size = UDim2.new(1, -44, 0, 36),
		})
		Look.text(
			card,
			"Finish a voyage and pick one up from the lost luggage, or leave cloth on the loom.",
			21,
			P.Ink,
			{
				Position = UDim2.fromOffset(22, 70),
				Size = UDim2.new(1, -44, 0, 120),
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
			}
		)
		Look.sign(card, "sign", "See the loom", "clothes-hanger", P.Cream, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -22),
			Size = UDim2.new(1, -44, 0, 66),
		}, function()
			tab = "Loom"
			Sfx.play("page")
			draw()
		end)
		return
	end
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(128, 142)
	grid.CellPadding = UDim2.fromOffset(9, 9)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = s
	for i, it in p.items do
		local b = Look.button(s, nil, { LayoutOrder = if it.equipped then i - 1000 else i }, function()
			pick(it)
		end)
		local a = alcove(b, { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6) })
		if chosen == it.uid then
			Look.line(a, P.BrassLight, 4)
		end
		Wares.show(Look.frame(a, { Size = UDim2.new(1, 0, 1, -22), ZIndex = 2 }), it)
		Look.text(a, it.name, 19, P.Cream, {
			FontFace = Look.Bold,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 5, 1, -4),
			Size = UDim2.new(1, -10, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 4,
		})
		local dot = solid(
			a,
			Wares.Rarity[it.rarity] or P.Brass,
			{ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(16, 16), ZIndex = 4 }
		)
		Look.round(dot)
		Look.line(dot, P.Cream, 1.5)
		if it.equipped then
			Look.icon(
				a,
				"check-large",
				24,
				P.Mint,
				{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), ZIndex = 5 }
			)
		end
	end
end
local function find(p: any): any
	for _, it in p.items do
		if it.uid == chosen then
			return it
		end
	end
	return p.items[1]
end
local function detail(f: Frame, it: any): Frame
	local card = Look.plate(f, "card", { Position = UDim2.fromOffset(580, 0), Size = UDim2.fromOffset(292, 516) })
	local a = alcove(card, { Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -32, 0, 226) })
	Wares.show(a, it, 30).ZIndex = 2
	Look.text(
		card,
		it.name,
		25,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(20, 252), Size = UDim2.new(1, -40, 0, 32) }
	)
	Look.text(
		card,
		`{it.rarity} {string.lower(it.slot)}`,
		19,
		Wares.Rarity[it.rarity] or P.Ink,
		{ FontFace = Look.Bold, Position = UDim2.fromOffset(20, 284), Size = UDim2.new(1, -40, 0, 24) }
	)
	Look.text(
		card,
		if it.mut then `Marked {it.mut}` else "No mark yet",
		19,
		FADED,
		{ FontFace = Look.Italic, Position = UDim2.fromOffset(20, 308), Size = UDim2.new(1, -40, 0, 24) }
	)
	return card
end

function pages.Locker(f, p)
	shelf(f, p, 516, function(it)
		chosen = it.uid
		draw()
	end)
	local it = find(p)
	if not it then
		return
	end
	chosen = it.uid
	local card = detail(f, it)
	if it.equipped then
		Look.text(card, "You are wearing this", 20, P.Lacquer, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(20, 352),
			Size = UDim2.new(1, -40, 0, 56),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	else
		Look.sign(
			card,
			"signRed",
			if it.slot == "Cabin" then "Place it" else "Wear it",
			"check-large",
			P.Cream,
			{ Position = UDim2.fromOffset(20, 350), Size = UDim2.new(1, -40, 0, 62) },
			function()
				Bus.meta("Equip", it.uid)
				Sfx.play("rustle")
			end
		)
	end
	Look.sign(
		card,
		"sign",
		`New mark, {p.reforgeCost}`,
		"flame",
		P.Cream,
		{ Position = UDim2.fromOffset(20, 424), Size = UDim2.new(1, -40, 0, 62) },
		function()
			if p.embers >= p.reforgeCost then
				Bus.meta("Reforge", it.uid)
				Sfx.play("spanner")
			else
				Sfx.play("error")
				Hub.nudge()
			end
		end
	)
end

function pages.SwapPost(f, p)
	shelf(f, p, 380, function(it)
		chosen = it.uid
		draw()
	end)
	local note = Look.plate(f, "slip", { Position = UDim2.fromOffset(0, 396), Size = UDim2.fromOffset(560, 120) })
	if offer then
		local o = offer :: any
		Look.text(note, o.text, 20, P.Ink, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(20, 8),
			Size = UDim2.new(1, -40, 0, 50),
			TextWrapped = true,
		})
		for i, w in { "Accept", "Decline" } do
			Look.sign(
				note,
				if i == 1 then "sign" else "signGrey",
				w,
				if i == 1 then "check-large" else "x-small",
				P.Cream,
				{ Position = UDim2.fromOffset(20 + (i - 1) * 190, 58), Size = UDim2.fromOffset(178, 56) },
				function()
					Bus.meta("Answer", o.id, i == 1)
					offer = nil
					draw()
				end
			)
		end
	else
		Look.text(
			note,
			"Ilse the quartermaster will always make you an offer.",
			20,
			P.Ink,
			{ FontFace = Look.Bold, Position = UDim2.fromOffset(20, 8), Size = UDim2.new(1, -40, 0, 44) }
		)
		Look.sign(
			note,
			"sign",
			"Ask Ilse",
			"envelope",
			P.Cream,
			{ Position = UDim2.fromOffset(20, 54), Size = UDim2.fromOffset(200, 58) },
			function()
				Bus.meta("BotOffer")
			end
		)
		local other: Player? = nil
		for _, pl in Players:GetPlayers() do
			if pl ~= Players.LocalPlayer then
				other = pl
			end
		end
		Look.text(
			note,
			if other then `{other.DisplayName} is on this train.` else "Friends on this train can trade here too.",
			18,
			FADED,
			{
				FontFace = Look.Italic,
				Position = UDim2.fromOffset(236, 60),
				Size = UDim2.new(1, -250, 0, 44),
				TextWrapped = true,
			}
		)
	end
	local it = find(p)
	if it then
		chosen = it.uid
		local card = detail(f, it)
		Look.text(
			card,
			"Drop it in the post and take whatever a stranger left behind.",
			19,
			FADED,
			{ Position = UDim2.fromOffset(20, 340), Size = UDim2.new(1, -40, 0, 70), TextWrapped = true }
		)
		Look.sign(
			card,
			"signRed",
			`Post it, {p.swapFee}`,
			"flame",
			P.Cream,
			{ Position = UDim2.fromOffset(20, 424), Size = UDim2.new(1, -40, 0, 62) },
			function()
				Bus.meta("SwapPost", it.uid)
				Sfx.play("slip")
			end
		)
	end
end

local function bar(parent: Instance, frac: number, color: Color3, props: Look.Props)
	local track = solid(parent, Color3.fromRGB(120, 92, 66), props)
	Look.round(track, 6)
	Look.line(track, P.Ink, 2)
	local fill = solid(track, color, { Size = UDim2.fromScale(0, 1) })
	Look.round(fill, 6)
	Look.fade(fill, Color3.new(1, 1, 1), Color3.fromRGB(170, 160, 160), 90)
	Motion.tween(fill, 0.6, { Size = UDim2.fromScale(math.clamp(frac, 0.02, 1), 1) })
end

function pages.Passport(f, p)
	for i, x in { 0, 440 } do
		local page = Look.plate(f, "page", { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(434, 516) })
		local _, _ = i, page
	end
	local face = solid(
		f,
		P.Snow:Lerp(P.Cobalt, 0.4),
		{ Position = UDim2.fromOffset(28, 28), Size = UDim2.fromOffset(130, 150), ClipsDescendants = true }
	)
	Look.line(face, P.Ink, 3)
	local me = Bus.me()
	if me then
		task.defer(Hud.portrait, face, me, 2, 14)
	end
	Look.text(
		f,
		Players.LocalPlayer.DisplayName,
		25,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(178, 28), Size = UDim2.fromOffset(236, 34) }
	)
	Look.text(
		f,
		`Rank {p.rank}`,
		44,
		P.Red,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(178, 60), Size = UDim2.fromOffset(236, 52) }
	)
	Look.text(
		f,
		`{p.voyages} voyages, {p.wins} won`,
		20,
		FADED,
		{ Position = UDim2.fromOffset(178, 114), Size = UDim2.fromOffset(236, 26) }
	)
	Look.text(
		f,
		`Night {p.day} aboard`,
		20,
		FADED,
		{ Position = UDim2.fromOffset(178, 138), Size = UDim2.fromOffset(236, 26) }
	)
	bar(f, p.progress, P.Red, { Position = UDim2.fromOffset(28, 202), Size = UDim2.fromOffset(378, 24) })
	Look.text(
		f,
		`Rank {p.nextUnlock.rank} brings {p.nextUnlock.text}`,
		20,
		P.Ink,
		{ FontFace = Look.Bold, Position = UDim2.fromOffset(28, 234), Size = UDim2.fromOffset(378, 28) }
	)
	Look.text(
		f,
		"Season pass",
		25,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(28, 282), Size = UDim2.fromOffset(240, 32) }
	)
	Look.text(f, `{p.pass.tier} of {p.pass.tiers}`, 25, P.Red, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(266, 282),
		Size = UDim2.fromOffset(140, 32),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	bar(f, p.pass.into, P.Brass, { Position = UDim2.fromOffset(28, 320), Size = UDim2.fromOffset(378, 20) })
	Look.text(
		f,
		"This week's bulletin",
		25,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(28, 366), Size = UDim2.fromOffset(378, 32) }
	)
	Look.text(
		f,
		p.weekly.text,
		20,
		P.Ink,
		{ FontFace = Look.Bold, Position = UDim2.fromOffset(28, 398), Size = UDim2.fromOffset(378, 26) }
	)
	bar(
		f,
		p.weekly.progress / math.max(1, p.weekly.goal),
		P.LacquerLight,
		{ Position = UDim2.fromOffset(28, 430), Size = UDim2.fromOffset(378, 20) }
	)
	Look.text(
		f,
		if p.weekly.claimed
			then "Done. Reward paid."
			else `{p.weekly.progress} of {p.weekly.goal}. Pays {p.weekly.reward}`,
		18,
		FADED,
		{ Position = UDim2.fromOffset(28, 456), Size = UDim2.fromOffset(378, 40), TextWrapped = true }
	)
	Look.text(
		f,
		"Duties",
		25,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(470, 26), Size = UDim2.fromOffset(240, 34) }
	)
	local icons: { [string]: string } =
		{ Engineer = "gear", Cook = "flame", Hunter = "location-pin", Doctor = "lab-beaker", Conductor = "hat-fedora" }
	for i, r in p.roles do
		local y = 72 + (i - 1) * 76
		local disc = solid(
			f,
			if r.unlocked then P.Lacquer else Color3.fromRGB(168, 142, 112),
			{ Position = UDim2.fromOffset(470, y), Size = UDim2.fromOffset(54, 54) }
		)
		Look.round(disc)
		Look.line(disc, P.Ink, 2)
		Look.icon(
			disc,
			if r.unlocked then icons[r.id] or "star" else "lock-closed",
			30,
			P.Cream,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
		)
		Look.text(
			f,
			r.id,
			21,
			if r.unlocked then P.Ink else FADED,
			{ FontFace = Look.Bold, Position = UDim2.fromOffset(536, y - 4), Size = UDim2.fromOffset(320, 26) }
		)
		Look.text(f, if r.unlocked then r.blurb else `Opens at rank {r.rank}`, 19, FADED, {
			Position = UDim2.fromOffset(536, y + 20),
			Size = UDim2.fromOffset(316, 42),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
	local ready = p.junction
	Look.sign(
		f,
		if ready then "sign" else "signGrey",
		if ready then "Take the junction line" else tostring(p.junctionNeeds or "Junction line locked"),
		if ready then "compass" else "lock-closed",
		P.Cream,
		{ Position = UDim2.fromOffset(468, 454), Size = UDim2.fromOffset(384, 50) },
		function()
			if ready then
				Bus.act("SetRoute", "Junction")
			else
				Sfx.play("error")
			end
		end
	)
end

local SLIDERS = {
	{ "Bells and buttons", "ui", "bell" },
	{ "Train and weather", "world", "speaker" },
	{ "Music", "music", "music-note" },
}
function pages.Cabin(f, _p)
	for i, d in SLIDERS do
		local y = 30 + (i - 1) * 118
		Look.icon(f, d[3], 44, P.BrassLight, { Position = UDim2.fromOffset(30, y + 20) })
		Look.text(
			f,
			d[1],
			25,
			P.Cream,
			{ FontFace = Look.Display, Position = UDim2.fromOffset(100, y), Size = UDim2.fromOffset(400, 34) }
		)
		local pips = {}
		local function paint(level: number)
			for k, pip in pips do
				pip.BackgroundColor3 = if k <= level then P.Amber else P.MahoganyDark
			end
		end
		for k = 1, 10 do
			local b = Look.button(
				f,
				nil,
				{ Position = UDim2.fromOffset(100 + (k - 1) * 62, y + 40), Size = UDim2.fromOffset(60, 58) },
				function()
					Sfx.setLevel(d[2] :: any, k / 10)
					paint(k)
					Sfx.play("bell", { vol = 0.4 })
				end
			)
			local pip = solid(b, P.Amber, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.fromOffset(40, 14 + k * 3.6),
			})
			Look.round(pip, 6)
			Look.line(pip, P.Ink, 2)
			pips[k] = pip
		end
		paint(math.floor(Sfx.getLevel(d[2] :: any) * 10 + 0.5))
	end
	local b: TextButton
	b = Look.sign(
		f,
		"sign",
		if Hub.shake then "Camera sway is on" else "Camera sway is off",
		"video-camera",
		P.Cream,
		{ Position = UDim2.fromOffset(100, 400), Size = UDim2.fromOffset(300, 66) },
		function()
			Hub.shake = not Hub.shake
			local w = words(b)
			if w then
				w.Text = if Hub.shake then "Camera sway is on" else "Camera sway is off"
			end
		end
	)
end

Hub.at = 0
function draw()
	local p = Bus.prof
	if not stage or not p then
		return
	end
	table.clear(ticking)
	stage:ClearAllChildren()
	title.Text = TITLES[tab]
	for name, t in tabs do
		t.lit.Visible = name == tab
		Motion.spring(
			t.b,
			{ Position = UDim2.fromOffset(if name == tab then 16 else 0, t.b.Position.Y.Offset) },
			5,
			0.6
		)
	end
	pages[tab](stage, p)
	for _, fn in ticking do
		fn()
	end
end
function Hub.nudge()
	purse.TextColor3 = P.Flame
	Motion.pop(purse, 0.8)
	task.delay(0.5, function()
		purse.TextColor3 = P.Ink
	end)
end
local function money()
	local p = Bus.prof
	if purse and p and p.embers ~= purseAt then
		if purseAt >= 0 then
			Motion.count(purse, purseAt, p.embers, 0.6)
			Motion.pop(purse, 0.4)
		else
			purse.Text = tostring(p.embers)
		end
		purseAt = p.embers
	end
end

local function build(s: Sheet.Sheet)
	local b = s.body
	Look.plate(b, "wood", { Position = UDim2.fromOffset(222, 40), Size = UDim2.fromOffset(W - 222, H - 40) })
	-- the awning
	local n = 16
	local w = (W - 200) / n
	for i = 0, n - 1 do
		local c = if i % 2 == 0 then P.Velvet else P.Cream
		local strip = solid(
			b,
			c,
			{ Position = UDim2.fromOffset(211 + i * w, 0), Size = UDim2.fromOffset(math.ceil(w) + 1, 92), ZIndex = 6 }
		)
		Look.fade(strip, Color3.fromRGB(255, 255, 255), Color3.fromRGB(158, 140, 160), 90)
		Look.round(strip, 22)
		solid(strip, c, { Size = UDim2.new(1, 0, 0, 40), ZIndex = 6 })
	end
	local lip =
		solid(b, P.Brass, { Position = UDim2.fromOffset(205, -8), Size = UDim2.fromOffset(W - 188, 16), ZIndex = 7 })
	Look.round(lip, 8)
	Look.fade(lip, P.Cream, P.BrassDark, 90)
	Look.line(lip, P.Ink, 2)
	local board = Look.plate(b, "sign", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(222 + (W - 222) / 2, -30),
		Size = UDim2.fromOffset(470, 84),
		ZIndex = 8,
	})
	title = Look.text(board, "", 36, P.Cream, {
		FontFace = Look.Display,
		Size = UDim2.new(1, 0, 1, -4),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 9,
	})
	local coin =
		Look.plate(b, "tag", { Position = UDim2.fromOffset(W - 260, 26), Size = UDim2.fromOffset(180, 62), ZIndex = 8 })
	Look.icon(
		coin,
		"flame",
		32,
		P.Red,
		{ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 34, 0.5, 0), ZIndex = 9 }
	)
	purse = Look.text(
		coin,
		"",
		36,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(72, 0), Size = UDim2.new(1, -80, 1, -2), ZIndex = 9 }
	)
	stage = Look.frame(b, { Position = UDim2.fromOffset(264, 124), Size = UDim2.fromOffset(872, 520) })
	for i, t in TABS do
		local y = 44 + (i - 1) * 102
		if i > 1 then
			for _, x in { 40, 158 } do
				solid(
					b,
					P.BrassDark,
					{ Position = UDim2.fromOffset(x, y - 26), Size = UDim2.fromOffset(4, 32), ZIndex = 0 }
				)
			end
		end
		local tb = Look.button(
			b,
			"sign",
			{ Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(202, 80) },
			function()
				if tab ~= t[1] then
					tab = t[1]
					Sfx.play("page")
					draw()
				end
			end
		)
		local lit = Look.frame(tb, { Size = UDim2.fromScale(1, 1), Visible = false })
		Look.dress(lit, "signRed")
		Look.icon(
			tb,
			t[3],
			30,
			P.Cream,
			{ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 20, 0.5, -2), ZIndex = 3 }
		)
		Look.text(
			tb,
			t[2],
			22,
			P.Cream,
			{ FontFace = Look.Bold, Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -66, 1, -4), ZIndex = 3 }
		)
		tb.Name = "Tab" .. t[1]
		tabs[t[1]] = { b = tb, lit = lit }
	end
end

function Hub.go(name: string?)
	local want = name or tab
	if want == "Bulletin" or want == "Roles" or want == "Pass" then
		want = "Passport"
	elseif want == "Shop" then
		want = "Merchant"
	end
	if pages[want] then
		tab = want
	end
	if Bus.open == "Hub" then
		draw()
	else
		Bus.show("Hub")
	end
end
function Hub.offer(id: any, text: string)
	offer = { id = id, text = text }
	Hub.go("SwapPost")
end
function Hub.profile()
	Hub.at = os.clock()
	if Bus.open == "Hub" then
		money()
		draw()
	end
end
function Hub.init()
	Sheet.new({
		name = "Hub",
		w = W,
		h = H,
		key = "H",
		sound = "bell",
		tilt = 1.5,
		build = build,
		refresh = function()
			money()
			draw()
		end,
	})
end
function Hub.step()
	if Bus.open == "Hub" then
		for _, fn in ticking do
			fn()
		end
	end
end

return Hub
