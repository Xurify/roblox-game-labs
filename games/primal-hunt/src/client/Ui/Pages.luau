--!strict
-- The six walls of the lodge. Each page is laid out on a 1360 x 620 board and hung by Menu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared", 20) :: any
local Catalog = require(Shared.Sim.Catalog) :: any
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Motion = require(Client.Kit.Motion)
local Portrait = require(script.Parent.Portrait)
local Sfx = require(Client.Kit.Sfx)
local State = require(Client.State)

local Pages = { Width = 1360, Height = 620 }
Pages.hunt = (nil :: any) :: ({ [string]: any }?) -> ()
Pages.redraw = (nil :: any) :: () -> ()

local U, V, O, S = UDim2.new, Vector2.new, UDim2.fromOffset, UDim2.fromScale
local Config = State.Config
local MID = V(0.5, 0.5)
local WHITE = Color3.new(1, 1, 1)

type Ticks = { () -> () }
type Page = (Frame, any, Ticks, boolean) -> ()

local GLYPH = {
	Harpoon = "harpoon",
	Dome = "cage",
	Heal = "heal",
	Shield = "shield",
	Orbital = "skyfall",
	Guard = "guard",
	Pounce = "pounce",
	Breath = "breath",
	Burrow = "burrow",
}
local PLAIN = {
	Harpoon = "Harpoon",
	Dome = "Dome trap",
	Heal = "Heal",
	Shield = "Shield",
	Orbital = "Skyfall",
	Guard = "Guard",
	Pounce = "Pounce",
	Breath = "Breath",
	Burrow = "Burrow",
}
local ORDER = { "Harpoon", "Dome", "Heal", "Shield", "Orbital", "Guard", "Pounce", "Breath", "Burrow" }

local function rarity(name: string): Color3
	return ({
		Common = Color3.fromHex("7C6A55"),
		Rare = Color3.fromHex("2C6E7D"),
		Epic = Color3.fromHex("7A3B74"),
		Legendary = Color3.fromHex("C2701B"),
	})[name] or Brush.Faded
end

-- A hide you can press. Lifts under the cursor, the chosen one hangs forward.
local function hide(parent: Instance, at: Brush.Spot, art: string, name: string, click: (() -> ())?): ImageButton
	local b = Instance.new("ImageButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.ImageTransparency = 1
	b.Size = at.size or O(100, 100)
	b.Position = at.pos or O(0, 0)
	b.AnchorPoint = at.anchor or Vector2.zero
	b.ZIndex = at.z or 1
	b.Parent = parent
	Brush.art(b, art, { z = 1 })
	if click then
		Motion.button(b, {
			hover = 1.03,
			down = 0.96,
			onHover = function()
				Sfx.play("hover")
			end,
		})
		b.Activated:Connect(function()
			Sfx.play("tap")
			click()
		end)
	else
		b.Active = false
		b.Selectable = false
	end
	return b
end

local function tint(b: Instance, art: string, c: Color3)
	local i = b:FindFirstChild(art)
	if i and i:IsA("ImageLabel") then
		i.ImageColor3 = c
	end
end

local function lock(parent: Instance, at: UDim2, size: number, words: string?)
	Brush.art(parent, "daub", { size = O(size * 1.9, size * 1.9), pos = at, anchor = MID, z = 6 }, Brush.Soot, 0.1)
	Brush.art(parent, "lock", { size = O(size, size), pos = at, anchor = MID, z = 7 }, Brush.Amber)
	if words then
		Brush.text(
			parent,
			words,
			{ size = O(300, 32), pos = at + O(0, size * 1.1), anchor = MID, z = 8 },
			{ size = 26, face = Brush.Display, align = "center", outline = 2 }
		)
	end
end

local function arrive(list: { GuiObject }, fresh: boolean)
	if not fresh then
		return
	end
	for i, o in list do
		local rest = o.Position
		local lean = o.Rotation
		o.Position = rest + O(0, 46)
		o.Rotation = lean + (if i % 2 == 0 then 5 else -5)
		task.delay((i - 1) * 0.035, function()
			if o.Parent then
				Motion.spring(o, { Position = rest, Rotation = lean }, 3.6, 0.6)
			end
		end)
	end
end

local function item(parent: Instance, it: any, spin: boolean?)
	local c = Cast.itemColor(it.Id) or WHITE
	local how: any = { yaw = 160, pitch = 6, zoom = 1.15, spin = if spin then 18 else nil }
	if it.Kind == "HunterPaint" then
		local p = State.profile
		Portrait.show(parent, Portrait.hunter(p and p.preferredRole or "Snarer", c), how)
	elseif it.Kind == "ThornmawSkin" then
		how.yaw, how.zoom = 52, 1.25
		Portrait.show(parent, Portrait.beast("Thornmaw", 1, c), how)
	elseif it.Kind == "GloomwingSkin" then
		how.yaw, how.zoom = 40, 1.2
		Portrait.show(parent, Portrait.beast("Gloomwing", 1, c), how)
	elseif it.Kind == "JetTrail" then
		Brush.art(parent, "stroke", { size = S(0.5, 0.86), pos = S(0.5, 0.52), anchor = MID, z = 2 }, c).Rotation = 82
		Brush.art(parent, "jet", { size = S(0.44, 0.44), pos = S(0.5, 0.36), anchor = MID, z = 3 }, Brush.Ink)
	elseif it.Kind == "Display" then
		Brush.art(parent, "ring", { size = S(0.74, 0.74), pos = S(0.5, 0.5), anchor = MID, z = 2 }, c:Lerp(WHITE, 0.2))
		Brush.art(parent, "skull", { size = S(0.4, 0.4), pos = S(0.5, 0.5), anchor = MID, z = 3 }, Brush.Ink)
	else
		Brush.art(parent, "stroke", { size = S(0.96, 0.4), pos = S(0.5, 0.5), anchor = MID, z = 2 }, Brush.Ink)
		Brush.art(parent, "claw", { size = S(0.3, 0.3), pos = S(0.5, 0.5), anchor = MID, z = 3 }, Brush.Amber)
	end
	for _, d in parent:GetChildren() do
		if d:IsA("ImageLabel") and d.Name ~= "stroke" then
			local sq = Instance.new("UIAspectRatioConstraint")
			sq.Parent = d
		end
	end
end

local function price(parent: Instance, at: Brush.Spot, amount: number, color: Color3?): Frame
	local r = Brush.box(parent, at, "Price")
	Brush.line(r, 6, false, "center")
	Brush.art(r, "bone", { size = O(32, 32) }, Brush.Blood)
	local l = Brush.text(
		r,
		tostring(amount),
		{ size = O(0, 36) },
		{ size = 32, face = Brush.Heavy, color = color or Brush.Ink }
	)
	l.AutomaticSize = Enum.AutomaticSize.X
	return r
end

---------------------------------------------------------------- hunt

local function huntPage(page: Frame, p: any, _ticks: Ticks, fresh: boolean)
	local come: { GuiObject } = {}
	local beastSide = p.preferredSide == "monster"
	for i, role in Config.RoleOrder do
		local on = not beastSide and p.preferredRole == role
		local x = (i - 1) * 248
		local b = hide(
			page,
			{ size = O(258, 424), pos = O(x + 129, if on then 206 else 220), anchor = MID, z = if on then 3 else 2 },
			"pelt",
			role,
			function()
				State.send("setPref", { side = "hunter", role = role })
			end
		)
		b.Rotation = ({ -1.2, 0.8, -0.6, 1.3 })[i]
		tint(b, "pelt", if on then WHITE else Color3.fromHex("C4B7A4"))
		local paint = Cast.itemColor(p.equipped and p.equipped.HunterPaint)
		local hold = Brush.box(b, { size = O(250, 330), pos = U(0.5, 0, 0, 176), anchor = MID, z = 3 }, "Stand")
		Portrait.show(
			hold,
			Portrait.hunter(role, paint),
			{ yaw = 158 + i * 9, pitch = 5, zoom = if on then 1.22 else 1.1, spin = if on then 14 else nil }
		)
		if on then
			local s =
				Brush.art(b, "stroke", { size = O(236, 70), pos = U(0.5, 0, 1, -62), anchor = MID, z = 4 }, Brush.Blood)
			s.Rotation = -2
		end
		Brush.text(
			b,
			Config.Roles[role].Display,
			{ size = O(240, 50), pos = U(0.5, 0, 1, -66), anchor = MID, z = 5 },
			{ size = 42, face = Brush.Display, align = "center", color = if on then Brush.Bone else Brush.Ink }
		)
		table.insert(come, b)
	end

	for i, species in { "Thornmaw", "Gloomwing" } do
		local open = species ~= "Gloomwing" or p.gloomwingUnlocked
		local on = beastSide and p.preferredSpecies == species
		local b = hide(
			page,
			{ size = O(350, 206), pos = O(1186, 105 + (i - 1) * 212), anchor = MID, z = if on then 3 else 2 },
			"sheet",
			species,
			function()
				State.send("setPref", { side = "monster", species = species })
			end
		)
		b.Rotation = if i == 1 then 1.2 else -1
		tint(b, "sheet", if on then WHITE else Color3.fromHex("C4B7A4"))
		local skin = Cast.itemColor(p.equipped and p.equipped[species .. "Skin"])
		local hold = Brush.box(b, { size = O(310, 150), pos = U(0.5, 0, 0, 84), anchor = MID, z = 3 }, "Stand")
		Portrait.show(hold, Portrait.beast(species, 1, skin), {
			yaw = 62,
			pitch = 8,
			zoom = 1.5,
			spin = if on then 14 else nil,
			tint = if open then nil else Color3.new(0.06, 0.05, 0.05),
		})
		if on then
			Brush.art(b, "stroke", { size = O(230, 56), pos = U(0.5, 0, 1, -36), anchor = MID, z = 4 }, Brush.Blood)
		end
		Brush.text(
			b,
			if open then species else species .. " on day 4",
			{ size = O(300, 44), pos = U(0.5, 0, 1, -40), anchor = MID, z = 5 },
			{ size = 36, face = Brush.Display, align = "center", color = if on then Brush.Bone else Brush.Ink }
		)
		if not open then
			lock(b, U(0.5, 0, 0, 80), 44)
		end
		table.insert(come, b)
	end

	-- what you picked, in one breath
	local who = if beastSide then Config.Species[p.preferredSpecies] else Config.Roles[p.preferredRole]
	local strip = Brush.box(page, { size = O(980, 150), pos = O(10, 462), z = 3 }, "Picked")
	Brush.text(
		strip,
		who.Blurb or "",
		{ size = O(960, 40), pos = O(8, 0) },
		{ size = 28, face = Brush.Strong, outline = 2 }
	)
	local row = Brush.box(strip, { size = O(960, 84), pos = O(0, 52) }, "Skills")
	Brush.line(row, 22, false)
	for _, id in ORDER do
		if who.Abilities[id] then
			local cell = Brush.box(row, { size = O(0, 84) }, id)
			cell.AutomaticSize = Enum.AutomaticSize.X
			Brush.line(cell, 10, false)
			local disc = Brush.box(cell, { size = O(72, 72) }, "Disc")
			Brush.art(disc, "daub", {}, Color3.fromHex("5B2C1D"))
			Brush.art(
				disc,
				(GLYPH :: any)[id],
				{ size = S(0.6, 0.6), pos = S(0.5, 0.5), anchor = MID, z = 2 },
				Brush.Bone
			)
			local l = Brush.text(
				cell,
				if p.preferredSpecies == "Gloomwing"
						and beastSide
						and id == "Burrow"
					then "Veil"
					else (PLAIN :: any)[id],
				{ size = O(0, 60) },
				{ size = 28, face = Brush.Display, outline = 2 }
			)
			l.AutomaticSize = Enum.AutomaticSize.X
		end
	end
	local go = Brush.button(page, { size = O(350, 110), pos = O(1186, 520), anchor = MID, z = 4 }, {
		text = if State.place == "hunt" then "Hunting" else "Hunt",
		kind = "blood",
		size = 62,
		key = "H",
		off = State.place == "hunt",
	}, function()
		Pages.hunt({ side = p.preferredSide, role = p.preferredRole, species = p.preferredSpecies })
	end)
	if p.features and p.features.Chaos and State.place == "yard" then
		go.root.Position = O(1186, 492)
		Brush.button(
			page,
			{ size = O(280, 58), pos = O(1186, 588), anchor = MID, z = 4 },
			{ text = "Chaos, two beasts", kind = "bone", size = 26 },
			function()
				Pages.hunt({
					side = p.preferredSide,
					role = p.preferredRole,
					species = p.preferredSpecies,
					mode = "chaos",
				})
			end
		)
	end
	table.insert(come, go.root :: any)
	arrive(come, fresh)
end

---------------------------------------------------------------- trophies

local picked: string? = nil

local function trophyArt(parent: Instance, tr: any, big: boolean?)
	local c = if tr.Mutation then Cast.mutationColor(tr.Mutation) else nil
	if tr.Kind == "Tag" then
		Brush.art(parent, "mask", { size = S(0.7, 0.7), pos = S(0.5, 0.5), anchor = MID, z = 2 }, c or Brush.Faded)
	elseif tr.Kind == "Tooth" and not big then
		Brush.art(parent, "claw", { size = S(0.7, 0.7), pos = S(0.5, 0.5), anchor = MID, z = 2 }, c or Brush.Faded)
	else
		local species = if Config.Species[tr.Species] then tr.Species else "Thornmaw"
		Portrait.show(
			parent,
			Portrait.trophy(species, if tr.Kind == "Pelt" then 2 else 1, c),
			{ yaw = 32, pitch = 8, zoom = 1.12, spin = if big then 20 else nil }
		)
	end
end

local function trophyName(tr: any): string
	return (if tr.Mutation then tr.Mutation .. " " else "") .. tostring(tr.Species) .. " " .. string.lower(tr.Kind)
end

local function curing(p: any, uid: string): boolean
	for _, b in p.benches or {} do
		if b.Recipe and b.TrophyUid == uid then
			return true
		end
	end
	return false
end

local function trophyPage(page: Frame, p: any, _ticks: Ticks, fresh: boolean)
	local list = p.trophies or {}
	local come: { GuiObject } = {}
	if #list == 0 then
		local b = hide(page, { size = O(760, 420), pos = O(680, 260), anchor = MID }, "sheet", "Empty")
		Brush.art(b, "skull", { size = O(150, 150), pos = U(0.5, 0, 0, 140), anchor = MID, z = 2 }, Brush.Faded, 0.25)
		Brush.text(
			b,
			"The wall is bare",
			{ size = O(700, 60), pos = U(0.5, 0, 0, 246), anchor = MID, z = 2 },
			{ size = 48, face = Brush.Display, color = Brush.Ink, align = "center" }
		)
		Brush.text(
			b,
			"Every hunt you finish brings one home",
			{ size = O(700, 40), pos = U(0.5, 0, 0, 294), anchor = MID, z = 2 },
			{ size = 26, face = Brush.Body, color = Brush.Ink, align = "center" }
		)
		Brush.button(
			page,
			{ size = O(320, 96), pos = O(680, 520), anchor = MID, z = 3 },
			{ text = "Hunt", kind = "blood", size = 56 },
			function()
				Pages.hunt(nil)
			end
		)
		arrive({ b }, fresh)
		return
	end

	local chosen: any = nil
	for _, tr in list do
		if tr.Uid == picked then
			chosen = tr
		end
	end
	if not chosen then
		chosen = list[#list]
		picked = chosen.Uid
	end
	Brush.text(
		page,
		string.format("%d of %d places on the wall are filled", #(p.displayed or {}), p.displaySlots or 3),
		{ size = O(860, 34), pos = O(6, 0) },
		{ size = 26, face = Brush.Strong, outline = 2 }
	)
	local wall = Instance.new("ScrollingFrame")
	wall.Name = "Wall"
	wall.BackgroundTransparency = 1
	wall.BorderSizePixel = 0
	wall.Size = O(880, 570)
	wall.Position = O(-6, 46)
	wall.CanvasSize = O(0, 0)
	wall.AutomaticCanvasSize = Enum.AutomaticSize.Y
	wall.ScrollBarThickness = 8
	wall.ScrollBarImageColor3 = Brush.Bone
	wall.Parent = page
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = O(164, 176)
	grid.CellPadding = O(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = wall
	for n = 1, math.min(#list, 40) do
		local tr = list[#list + 1 - n]
		local on = tr.Uid == picked
		local cell = Brush.box(wall, {}, "Cell")
		cell.LayoutOrder = n
		local b = hide(cell, { size = O(164, 176), pos = S(0.5, 0.5), anchor = MID }, "pelt", "Trophy" .. n, function()
			picked = tr.Uid
			Pages.redraw()
		end)
		tint(b, "pelt", if on then WHITE else Color3.fromHex("A0948A"))
		local hold = Brush.box(b, { size = O(130, 116), pos = U(0.5, 0, 0, 82), anchor = MID, z = 2 })
		trophyArt(hold, tr)
		if table.find(p.displayed or {}, tr.Uid) then
			Brush.art(b, "tick", { size = O(34, 34), pos = U(1, -28, 0, 28), anchor = MID, z = 4 }, Brush.Blood)
		elseif curing(p, tr.Uid) then
			Brush.art(b, "hammer", { size = O(34, 34), pos = U(1, -28, 0, 28), anchor = MID, z = 4 }, Brush.Faded)
		end
		if on then
			Brush.art(b, "stroke", { size = O(120, 20), pos = U(0.5, 0, 1, -22), anchor = MID, z = 3 }, Brush.Blood)
		end
		if n <= 15 then
			table.insert(come, b)
		end
	end

	local side = hide(page, { size = O(440, 480), pos = O(1130, 236), anchor = MID, z = 2 }, "pelt", "Chosen")
	side.Rotation = 1
	local hold = Brush.box(side, { size = O(380, 300), pos = U(0.5, 0, 0, 180), anchor = MID, z = 2 })
	trophyArt(hold, chosen, true)
	Brush.text(
		side,
		trophyName(chosen),
		{ size = O(400, 50), pos = U(0.5, 0, 0, 360), anchor = MID, z = 3 },
		{ size = 36, face = Brush.Display, color = Brush.Ink, align = "center" }
	)
	Brush.text(
		side,
		if chosen.Mutation then "Mutated in the wild" else "Plain hide. Infuse it and it may change",
		{ size = O(400, 34), pos = U(0.5, 0, 0, 398), anchor = MID, z = 3 },
		{
			size = 23,
			face = Brush.Body,
			color = if chosen.Mutation
				then (Cast.mutationColor(chosen.Mutation) or Brush.Blood):Lerp(Brush.Ink, 0.45)
				else Brush.Faded,
			align = "center",
		}
	)
	table.insert(come, side)
	local up = table.find(p.displayed or {}, chosen.Uid) ~= nil
	local busy = curing(p, chosen.Uid)
	Brush.button(
		page,
		{ size = O(410, 64), pos = O(1130, 494), anchor = MID, z = 4 },
		{ text = if up then "Take it down" else "Hang on the wall", kind = "blood", size = 32 },
		function()
			State.send("displayTrophy", { uid = chosen.Uid })
		end
	)
	Brush.button(page, { size = O(216, 62), pos = O(1022, 570), anchor = MID, z = 4 }, {
		text = "Infuse " .. Config.Economy.InfuseCost,
		icon = "bone",
		kind = "bone",
		size = 26,
		off = p.bones < Config.Economy.InfuseCost or busy,
	}, function()
		State.send("infuse", { uid = chosen.Uid })
	end)
	local trade = p.features and p.features.Trading
	Brush.button(page, { size = O(196, 62), pos = O(1238, 570), anchor = MID, z = 4 }, {
		text = if trade then "Trade" else "Rank " .. Config.Economy.TradeRank,
		icon = if trade then "people" else "lock",
		kind = "bone",
		size = 26,
		off = not trade or busy,
	}, function()
		State.send("lodgeTrade", { uid = chosen.Uid })
	end)
	arrive(come, fresh)
end

---------------------------------------------------------------- workshop

local choice = {} :: { [number]: number }

local function workshopPage(page: Frame, p: any, ticks: Ticks, fresh: boolean)
	local come: { GuiObject } = {}
	local free = {}
	for i = #(p.trophies or {}), 1, -1 do
		local tr = p.trophies[i]
		if not tr.Mounted and not curing(p, tr.Uid) then
			table.insert(free, tr)
		end
	end
	for i = 1, 3 do
		local b =
			hide(page, { size = O(1340, 198), pos = O(680, 100 + (i - 1) * 208), anchor = MID }, "banner", "Bench" .. i)
		b.Rotation = ({ -0.4, 0.5, -0.3 })[i]
		table.insert(come, b)
		local bench = p.benches and p.benches[i]
		if i > (p.benchCount or 1) then
			tint(b, "banner", Color3.fromHex("5D554B"))
			lock(b, U(0, 130, 0.5, -2), 50)
			Brush.text(
				b,
				if i == 2 then "A second bench at rank 3" else "A third bench",
				{ size = O(700, 50), pos = O(240, 50), z = 3 },
				{ size = 38, face = Brush.Display, outline = 2 }
			)
			Brush.text(
				b,
				if i == 2 then "Cure two skins at once" else "Time only. Never stronger in the hunt",
				{ size = O(700, 34), pos = O(242, 102), z = 3 },
				{ size = 24, face = Brush.Body, outline = 2 }
			)
			if i == 3 or (p.features and p.features.Bench2) then
				local pass = Catalog.Passes[1]
				Brush.button(
					b,
					{ size = O(260, 72), pos = U(1, -180, 0.5, 0), anchor = MID, z = 4 },
					{ text = pass.Robux .. " Robux", kind = "bone", size = 30 },
					function()
						State.send("buyShopStub", { itemId = pass.Id })
					end
				)
			end
		elseif bench and bench.Recipe then
			local recipe: any = nil
			for _, r in Config.Economy.Workshop do
				if r.Id == bench.Recipe then
					recipe = r
				end
			end
			recipe = recipe or Config.Economy.Workshop[1]
			local tr: any = nil
			for _, t in p.trophies do
				if t.Uid == bench.TrophyUid then
					tr = t
				end
			end
			local hold = Brush.box(b, { size = O(190, 160), pos = U(0, 130, 0.5, -4), anchor = MID, z = 2 })
			if tr then
				trophyArt(hold, tr)
			end
			Brush.text(
				b,
				if tr then trophyName(tr) else recipe.Display,
				{ size = O(620, 44), pos = O(250, 28), z = 3 },
				{ size = 36, face = Brush.Display, color = Brush.Ink }
			)
			local bar =
				Brush.bar(b, { size = O(600, 34), pos = O(246, 82), z = 3 }, Brush.Blood, "long", Brush.Ink, 0.25)
			local left = Brush.text(
				b,
				"",
				{ size = O(620, 34), pos = O(250, 122), z = 3 },
				{ size = 26, face = Brush.Strong, color = Brush.Ink }
			)
			price(b, { size = O(160, 40), pos = U(1, -390, 0.5, -4), anchor = MID, z = 3 }, recipe.Bones)
			local take = Brush.button(
				b,
				{ size = O(240, 84), pos = U(1, -170, 0.5, -2), anchor = MID, z = 4 },
				{ text = "Take it", kind = "blood", size = 38, off = true, sound = "claw" },
				function()
					State.send("claimBench", { bench = i })
				end
			)
			local was: boolean? = nil
			local function tick()
				local now = p.now + (os.clock() - (p.heard or os.clock()))
				local rest = bench.EndsAt - now
				bar.set(1 - rest / recipe.Seconds, was == nil)
				left.Text = if rest > 0 then "Ready in " .. Brush.time(rest) else "Cured and ready"
				local done = rest <= 0
				if done ~= was then
					was = done
					take.enable(done)
					if done then
						Motion.pop(take.root, 1)
					end
				end
			end
			tick()
			table.insert(ticks, tick)
		elseif #free == 0 then
			Brush.art(
				b,
				"paw",
				{ size = O(110, 110), pos = U(0, 130, 0.5, -2), anchor = MID, z = 2 },
				Brush.Faded,
				0.35
			)
			Brush.text(
				b,
				"The bench is empty",
				{ size = O(700, 50), pos = O(240, 50), z = 3 },
				{ size = 38, face = Brush.Display, color = Brush.Ink }
			)
			Brush.text(
				b,
				"Bring a trophy home and it can cure overnight",
				{ size = O(700, 34), pos = O(242, 102), z = 3 },
				{ size = 24, face = Brush.Body, color = Brush.Ink }
			)
		else
			local idx = ((choice[i] or 1) - 1) % #free + 1
			local tr = free[idx]
			local hold = Brush.box(b, { size = O(190, 160), pos = U(0, 130, 0.5, -4), anchor = MID, z = 2 })
			trophyArt(hold, tr)
			Brush.text(
				b,
				trophyName(tr),
				{ size = O(420, 46), pos = O(250, 44), z = 3 },
				{ size = 36, face = Brush.Display, color = Brush.Ink }
			)
			if #free > 1 then
				Brush.button(
					b,
					{ size = O(210, 56), pos = O(246, 98), z = 4 },
					{ text = string.format("Next, %d of %d", idx, #free), kind = "bone", size = 24 },
					function()
						choice[i] = idx + 1
						Pages.redraw()
					end
				)
			else
				Brush.text(
					b,
					"Waiting for salt and smoke",
					{ size = O(420, 34), pos = O(252, 98), z = 3 },
					{ size = 24, face = Brush.Body, color = Brush.Ink }
				)
			end
			for n, r in Config.Economy.Workshop do
				local x = 690 + (n - 1) * 312
				Brush.button(b, { size = O(292, 74), pos = O(x, 36), z = 4 }, {
					text = string.format(if n == 1 then "Quick, %s" else "Overnight, %s", r.Seconds // 3600 .. " h"),
					kind = if n == 1 then "bone" else "blood",
					size = 30,
					off = p.bones < r.Cost,
				}, function()
					State.send("startBench", { bench = i, recipe = r.Id, uid = tr.Uid })
				end)
				Brush.text(
					b,
					string.format(
						"Pay %d, get %d. %d%% to mutate",
						r.Cost,
						r.Bones,
						math.floor(r.MutationChance * 100 + 0.5)
					),
					{ size = O(300, 32), pos = O(x - 4, 116), z = 4 },
					{ size = 22, face = Brush.Strong, color = Brush.Ink, align = "center" }
				)
			end
		end
	end
	arrive(come, fresh)
end

---------------------------------------------------------------- trader

local function traderPage(page: Frame, p: any, ticks: Ticks, fresh: boolean)
	local come: { GuiObject } = {}
	local clock = Brush.text(
		page,
		"",
		{ size = O(900, 34), pos = O(6, 0) },
		{ size = 26, face = Brush.Strong, outline = 2 }
	)
	local function tick()
		clock.Text = "The cart moves on in "
			.. Brush.time(math.max(0, p.merchantEndsIn - (os.clock() - (p.heard or os.clock()))))
	end
	tick()
	table.insert(ticks, tick)
	for i, id in p.merchantStock or {} do
		local it = Catalog.ById[if type(id) == "table" then id.Id else id]
		if not it or i > 4 then
			continue
		end
		local mine = p.owned and p.owned[it.Id]
		local b =
			hide(page, { size = O(326, 420), pos = O(168 + (i - 1) * 341, 256), anchor = MID, z = 2 }, "pelt", it.Id)
		b.Rotation = ({ -1, 0.7, -0.5, 1.2 })[i]
		tint(b, "pelt", if mine then Color3.fromHex("9E9588") else WHITE)
		local hold = Brush.box(b, { size = O(270, 220), pos = U(0.5, 0, 0, 142), anchor = MID, z = 2 })
		item(hold, it, true)
		Brush.text(
			b,
			it.Display,
			{ size = O(296, 44), pos = U(0.5, 0, 0, 274), anchor = MID, z = 3 },
			{ size = 32, face = Brush.Display, color = Brush.Ink, align = "center" }
		)
		Brush.text(
			b,
			it.Rarity,
			{ size = O(296, 30), pos = U(0.5, 0, 0, 304), anchor = MID, z = 3 },
			{ size = 24, face = Brush.Strong, color = rarity(it.Rarity), align = "center" }
		)
		if mine then
			Brush.text(
				b,
				"Already yours",
				{ size = O(296, 40), pos = U(0.5, 0, 0, 356), anchor = MID, z = 3 },
				{ size = 28, face = Brush.Display, color = Brush.Faded, align = "center" }
			)
		else
			Brush.button(
				b,
				{ size = O(228, 66), pos = U(0.5, 0, 0, 358), anchor = MID, z = 4 },
				{ text = tostring(it.Price), icon = "bone", kind = "blood", size = 36, off = p.bones < it.Price },
				function()
					State.send("buyItem", { itemId = it.Id })
				end
			)
		end
		table.insert(come, b)
	end
	-- the far shelf: paid extras, none of which hunt better
	local n = 0
	for _, pass in Catalog.Passes do
		n += 1
		local got = p.passes and p.passes[pass.Id]
		local b = hide(
			page,
			{ size = O(446, 126), pos = O(228 + (n - 1) * 455, 552), anchor = MID, z = 2 },
			"scrap",
			pass.Id,
			if got
				then nil
				else function()
					State.send("buyShopStub", { itemId = pass.Id })
				end
		)
		tint(b, "scrap", if got then Color3.fromHex("9E9588") else WHITE)
		Brush.art(
			b,
			({ "hammer", "skull", "flame" })[n] or "sack",
			{ size = O(62, 62), pos = U(0, 62, 0.5, -3), anchor = MID, z = 2 },
			Brush.Faded
		)
		Brush.text(
			b,
			({ "Third bench", "Grand hall", "Season pass" })[n] or pass.Display,
			{ size = O(220, 40), pos = O(108, 24), z = 2 },
			{ size = 32, face = Brush.Display, color = Brush.Ink }
		)
		Brush.text(
			b,
			({ "Cure three at once", "12 more wall places", "Looks only" })[n] or "",
			{ size = O(230, 30), pos = O(110, 64), z = 2 },
			{ size = 22, face = Brush.Body, color = Brush.Ink }
		)
		Brush.text(
			b,
			if got then "Yours" else pass.Robux .. " Robux",
			{ size = O(130, 40), pos = U(1, -26, 0.5, -4), anchor = V(1, 0.5), z = 2 },
			{ size = 24, face = Brush.Strong, color = Brush.Blood:Lerp(Brush.Ink, 0.25), align = "right" }
		)
		table.insert(come, b)
	end
	arrive(come, fresh)
end

---------------------------------------------------------------- wardrobe

local KINDS = {
	{ "HunterPaint", "Armor", "mask" },
	{ "JetTrail", "Trails", "jet" },
	{ "ThornmawSkin", "Thornmaw", "beast" },
	{ "GloomwingSkin", "Gloomwing", "pounce" },
	{ "Display", "Plinths", "skull" },
	{ "Title", "Titles", "claw" },
}
local kind = "HunterPaint"
local wearing: string? = nil

local function wardrobePage(page: Frame, p: any, _ticks: Ticks, fresh: boolean)
	local come: { GuiObject } = {}
	for i, k in KINDS do
		local on = kind == k[1]
		local b = Brush.button(
			page,
			{ size = O(196, 72), pos = O(98, 44 + (i - 1) * 88), anchor = MID, z = 3 },
			{ text = k[2], kind = if on then "blood" else "bone", size = 30 },
			function()
				kind = k[1]
				wearing = nil
				Pages.redraw()
			end
		)
		table.insert(come, b.root)
	end
	local items: { any } = {}
	for _, it in Catalog.Items do
		if it.Kind == kind then
			table.insert(items, it)
		end
	end
	local have = p.owned or {}
	local worn = p.equipped and p.equipped[kind]
	local focus: any = nil
	for _, it in items do
		if it.Id == wearing then
			focus = it
		end
	end
	if not focus then
		for _, it in items do
			if it.Id == worn then
				focus = it
			end
		end
	end
	focus = focus or items[1]
	table.sort(items, function(a: any, b: any)
		local ha, hb = have[a.Id] == true, have[b.Id] == true
		if ha ~= hb then
			return ha
		end
		return a.Price < b.Price or (a.Price == b.Price and a.Id < b.Id)
	end)
	local shelf = Instance.new("ScrollingFrame")
	shelf.Name = "Shelf"
	shelf.BackgroundTransparency = 1
	shelf.BorderSizePixel = 0
	shelf.Size = O(690, 616)
	shelf.Position = O(218, 0)
	shelf.CanvasSize = O(0, 0)
	shelf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	shelf.ScrollBarThickness = 8
	shelf.ScrollBarImageColor3 = Brush.Bone
	shelf.Parent = page
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = if kind == "Title" then O(334, 92) else O(162, 196)
	grid.CellPadding = O(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = shelf
	for n, it in items do
		local mine = have[it.Id] == true
		local on = focus == it
		local cell = Brush.box(shelf, {}, "Cell")
		cell.LayoutOrder = n
		local art = if kind == "Title" then "scrap" else "pelt"
		local b = hide(cell, { size = S(1, 1), pos = S(0.5, 0.5), anchor = MID }, art, it.Id, function()
			wearing = it.Id
			Pages.redraw()
		end)
		tint(b, art, if on then WHITE elseif mine then Color3.fromHex("C9BEAE") else Color3.fromHex("6E665C"))
		if kind == "Title" then
			Brush.text(
				b,
				it.Display,
				{ size = O(300, 60), pos = S(0.5, 0.46), anchor = MID, z = 2 },
				{ size = 30, face = Brush.Display, color = Brush.Ink, align = "center" }
			)
		else
			local c = Cast.itemColor(it.Id) or WHITE
			local s = Brush.art(b, "daub", { size = O(108, 108), pos = U(0.5, 0, 0, 78), anchor = MID, z = 2 }, c)
			s.Rotation = n * 47
			Brush.text(
				b,
				(string.match(it.Id, ":(.+)$") or it.Display),
				{ size = O(150, 34), pos = U(0.5, 0, 0, 152), anchor = MID, z = 3 },
				{
					size = 26,
					face = Brush.Display,
					color = if mine or on then Brush.Ink else Brush.Bone,
					align = "center",
				}
			)
		end
		if worn == it.Id then
			Brush.art(b, "tick", { size = O(36, 36), pos = U(1, -26, 0, 28), anchor = MID, z = 4 }, Brush.Blood)
		elseif not mine then
			Brush.art(b, "lock", { size = O(30, 30), pos = U(1, -28, 0, 30), anchor = MID, z = 4 }, Brush.Bone)
		end
		table.insert(come, b)
	end

	local side = hide(page, { size = O(420, 490), pos = O(1140, 246), anchor = MID, z = 2 }, "pelt", "Mirror")
	side.Rotation = -0.8
	local hold = Brush.box(side, { size = O(370, 330), pos = U(0.5, 0, 0, 190), anchor = MID, z = 2 })
	item(hold, focus, true)
	Brush.text(
		side,
		focus.Display,
		{ size = O(390, 46), pos = U(0.5, 0, 0, 382), anchor = MID, z = 3 },
		{ size = 34, face = Brush.Display, color = Brush.Ink, align = "center" }
	)
	Brush.text(
		side,
		focus.Rarity,
		{ size = O(390, 32), pos = U(0.5, 0, 0, 416), anchor = MID, z = 3 },
		{ size = 24, face = Brush.Strong, color = rarity(focus.Rarity), align = "center" }
	)
	table.insert(come, side)
	local mine = have[focus.Id] == true
	if mine then
		Brush.button(page, { size = O(320, 84), pos = O(1140, 546), anchor = MID, z = 4 }, {
			text = if worn == focus.Id then "Wearing it" else "Wear it",
			kind = "blood",
			size = 42,
			off = worn == focus.Id,
		}, function()
			State.send("equipItem", { itemId = focus.Id })
		end)
	elseif focus.Source == "Shop" then
		Brush.button(
			page,
			{ size = O(320, 76), pos = O(1140, 546), anchor = MID, z = 4 },
			{ text = "Buy with Robux", kind = "bone", size = 32 },
			function()
				State.send("buyShopStub", { itemId = focus.Id })
			end
		)
	else
		Brush.text(
			page,
			if focus.Source == "Rank" then "Earned by ranking up" else "Look for it at the trader",
			{ size = O(420, 44), pos = O(1140, 536), anchor = MID, z = 4 },
			{ size = 28, face = Brush.Display, align = "center", outline = 2 }
		)
	end
	arrive(come, fresh)
end

---------------------------------------------------------------- records

local EVENTS = {
	BloodMoon = { "Blood Moon", "moon", "Beasts hit harder, skins mutate more" },
	Stampede = { "Stampede", "paw", "The whole herd runs. Easy food" },
	Chaos = { "Chaos hunt", "skull", "Two beasts, eight hunters" },
}

local function recordsPage(page: Frame, p: any, ticks: Ticks, fresh: boolean)
	local come: { GuiObject } = {}
	local me = hide(page, { size = O(420, 600), pos = O(212, 306), anchor = MID }, "pelt", "Me")
	me.Rotation = -0.8
	Brush.text(
		me,
		"Rank",
		{ size = O(300, 40), pos = U(0.5, 0, 0, 84), anchor = MID, z = 2 },
		{ size = 38, face = Brush.Display, color = Brush.Ink, align = "center" }
	)
	local daub =
		Brush.art(me, "daub", { size = O(190, 190), pos = U(0.5, 0, 0, 184), anchor = MID, z = 2 }, Brush.Blood)
	daub.Rotation = 20
	Brush.text(
		me,
		tostring(p.rank),
		{ size = O(300, 110), pos = U(0.5, 0, 0, 176), anchor = MID, z = 3 },
		{ size = 98, face = Brush.Heavy, align = "center" }
	)
	local bar = Brush.bar(
		me,
		{ size = O(310, 30), pos = U(0.5, 0, 0, 296), anchor = MID, z = 2 },
		Brush.Amber,
		"long",
		Brush.Ink,
		0.2
	)
	bar.set(p.nextProgress or p.progress or 0, not fresh)
	Brush.text(
		me,
		if p.nextLabel and p.nextLabel ~= "" then "Next: " .. p.nextLabel else "Nothing left to prove",
		{ size = O(350, 32), pos = U(0.5, 0, 0, 330), anchor = MID, z = 2 },
		{ size = 24, face = Brush.Strong, color = Brush.Ink, align = "center" }
	)
	for i, r in
		{
			{ "Hunts", p.matches },
			{ "Won", p.wins },
			{ "Days in a row", p.streak },
			{ "Trophies", #(p.trophies or {}) },
		}
	do
		local y = 322 + i * 45
		Brush.text(
			me,
			r[1] :: string,
			{ size = O(230, 40), pos = O(72, y), z = 2 },
			{ size = 30, face = Brush.Display, color = Brush.Ink }
		)
		local n = Brush.text(
			me,
			"0",
			{ size = O(120, 40), pos = U(1, -72, 0, y), anchor = V(1, 0), z = 2 },
			{ size = 36, face = Brush.Heavy, color = Brush.Ink, align = "right" }
		)
		Motion.count(n, if fresh then 0 else (r[2] or 0), r[2] or 0, 0.7)
	end
	table.insert(come, me)

	local w = hide(page, { size = O(890, 366), pos = O(890, 188), anchor = MID }, "sheet", "Contracts")
	w.Rotation = 0.4
	Brush.text(
		w,
		"This week",
		{ size = O(400, 50), pos = O(60, 38), z = 2 },
		{ size = 42, face = Brush.Display, color = Brush.Ink }
	)
	local ends = Brush.text(
		w,
		"",
		{ size = O(360, 40), pos = U(1, -56, 0, 38), anchor = V(1, 0), z = 2 },
		{ size = 24, face = Brush.Strong, color = Brush.Ink, align = "right" }
	)
	table.insert(come, w)
	local got = (p.weeklyProgress and p.weeklyProgress.Progress) or {}
	for i, t in p.weekly.Tasks do
		local y = 36 + i * 64
		local have = math.min(got[t.Id] or 0, t.Goal)
		Brush.text(
			w,
			t.Display,
			{ size = O(420, 44), pos = O(60, y), z = 2 },
			{ size = 27, face = Brush.Strong, color = Brush.Ink }
		)
		local b = Brush.bar(
			w,
			{ size = O(270, 30), pos = O(470, y + 8), z = 2 },
			if have >= t.Goal then Brush.Amber else Brush.Blood,
			"long",
			Brush.Ink,
			0.25
		)
		b.set(have / t.Goal, not fresh)
		if have >= t.Goal then
			Brush.art(w, "tick", { size = O(40, 40), pos = O(764, y + 2), z = 2 }, Brush.Blood)
		else
			Brush.text(
				w,
				have .. "/" .. t.Goal,
				{ size = O(90, 44), pos = O(752, y), z = 2 },
				{ size = 28, face = Brush.Heavy, color = Brush.Ink }
			)
		end
	end
	Brush.text(
		w,
		if p.weeklyProgress and p.weeklyProgress.Claimed
			then "All done. The crest is yours"
			else string.format("All three pay %d bones and this week's crest", p.weekly.CrestBones or 400),
		{ size = O(780, 36), pos = O(60, 290), z = 2 },
		{ size = 25, face = Brush.Body, color = Brush.Ink }
	)

	local e = hide(page, { size = O(890, 220), pos = O(890, 496), anchor = MID }, "banner", "Sky")
	e.Rotation = -0.4
	tint(e, "banner", Color3.fromHex("B7A48E"))
	table.insert(come, e)
	local on: string? = nil
	for id in p.events or {} do
		on = id
	end
	local id = on or p.nextEvent or "BloodMoon"
	local ev = (EVENTS :: any)[id] or { id, "moon", "" }
	local sky = Brush.art(e, "daub", { size = O(150, 150), pos = U(0, 122, 0.5, -4), anchor = MID, z = 2 }, Brush.Ink)
	sky.Rotation = 60
	Brush.art(
		e,
		ev[2],
		{ size = O(84, 84), pos = U(0, 122, 0.5, -4), anchor = MID, z = 3 },
		if on then Brush.Blood else Brush.Bone
	)
	Brush.text(
		e,
		ev[1],
		{ size = O(400, 54), pos = O(222, 44), z = 2 },
		{ size = 44, face = Brush.Display, color = Brush.Ink }
	)
	Brush.text(
		e,
		ev[3],
		{ size = O(440, 34), pos = O(224, 102), z = 2 },
		{ size = 24, face = Brush.Body, color = Brush.Ink }
	)
	local when = Brush.text(
		e,
		"",
		{ size = O(220, 60), pos = U(1, -56, 0.5, -6), anchor = V(1, 0.5), z = 2 },
		{ size = 46, face = Brush.Heavy, color = Brush.Ink, align = "right" }
	)
	local function tick()
		local gone = os.clock() - (p.heard or os.clock())
		when.Text = if on then "Now" else Brush.time(math.max(0, (p.nextEventIn or 0) - gone))
		ends.Text = "Ends in " .. Brush.time(math.max(0, p.weekly.EndsIn - gone))
	end
	tick()
	table.insert(ticks, tick)
	arrive(come, fresh)
end

local BOOK: { [string]: Page } = {
	Hunt = huntPage,
	Trophies = trophyPage,
	Workshop = workshopPage,
	Merchant = traderPage,
	Wardrobe = wardrobePage,
	Records = recordsPage,
}

function Pages.draw(name: string, page: Frame, p: any, ticks: Ticks, fresh: boolean)
	local fn = BOOK[name] or huntPage
	fn(page, p, ticks, fresh)
end

return Pages
