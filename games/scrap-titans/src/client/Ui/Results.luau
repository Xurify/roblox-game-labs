--!strict
-- After the fight, in three beats: what broke, one number, and one button that mends it and then
-- sends you back in against the pilot who did it. Everything else is small and stays out of the way.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Config = require(ReplicatedStorage.Shared.Config)
local Diagram = require(script.Parent.Diagram)
local Doll = require(script.Parent.Doll)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Look = require(script.Parent.Parent.Mech.Look)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Results = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center
local gui: ScreenGui? = nil
local onRefit: ((payload: { [string]: any }) -> ())? = nil

-- The machine you just fought in, kept because the server has already packed it away.
local lastBlocks: { any } = {}
local lastScheme: any = nil
function Results.remember(id: number?)
	local r = Rig.get(id)
	if r and #r.blocks > 0 then
		lastBlocks, lastScheme = r.blocks, r.scheme
	end
end

function Results.isOpen(): boolean
	return gui ~= nil
end

function Results.hide()
	local g = gui
	if g then
		gui = nil
		onRefit = nil
		g:Destroy()
	end
end

-- The server's answer to a repair.
function Results.refit(payload: { [string]: any })
	if onRefit then
		onRefit(payload)
	end
end

local W, H = 1340, 706
local PW, PH = 800, 548 -- the drawing

-- The small stuff under the number: pay, the prize, the next goal.
local function pay(card: Frame, g: ScreenGui, p: { [string]: any }, x0: number, y: number)
	local rows = {
		{ "gear", tonumber(p.scrap) or 0, Art.Orange, "SCRAP" },
		{ "lightning-bolt", tonumber(p.xp) or 0, Art.Cyan, "XP" },
		{ "circle-star", tonumber(p.coins) or 0, Art.Yellow, "COINS" },
	}
	for i, r in rows do
		local cell = Box.panel(card, "well", {
			pos = UDim2.fromOffset(x0 + (i - 1) * 161, y),
			size = UDim2.fromOffset(154, 62),
			z = 5,
		})
		local disc = Box.frame(cell, {
			pos = UDim2.new(0, 28, 0.5, 0),
			size = UDim2.fromOffset(40, 40),
			anchor = Vector2.new(0.5, 0.5),
			z = 6,
		}, r[3] :: Color3)
		Box.corner(disc, 20)
		Box.outline(disc, 3)
		local ic = Icons.make(disc, r[1] :: string, 28, Art.Black)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		ic.ZIndex = 7
		local n = Box.text(cell, {
			text = "0",
			px = 26,
			font = Art.Display,
			fit = true,
			pos = UDim2.fromOffset(52, 5),
			size = UDim2.new(1, -60, 0, 32),
			z = 6,
		})
		Box.text(cell, {
			text = r[4] :: string,
			px = 18,
			color = rgb(48, 38, 34),
			pos = UDim2.fromOffset(53, 34),
			size = UDim2.new(1, -60, 0, 22),
			z = 6,
		})
		task.delay(1.9 + i * 0.16, function()
			if gui == g then
				Motion.count(n, 0, r[2] :: number, 0.45, function(v: number): string
					return "+" .. Box.comma(math.floor(v + 0.5))
				end)
				Motion.pop(cell, 0.2)
				Sfx.play("coin", { step = i - 1 })
			end
		end)
	end
	local extra: { string } = {}
	if p.firstWin then
		table.insert(extra, "FIRST WIN x2")
	end
	if p.storm then
		table.insert(extra, "STORM BONUS")
	end
	if (tonumber(p.coopBonus) or 0) > 0 then
		table.insert(extra, "CREW BONUS")
	end
	if p.rampage then
		table.insert(extra, "RAMPAGE")
	end
	for i, e in extra do
		if i <= 3 then
			local tag = Box.panel(card, "tag-red", {
				pos = UDim2.fromOffset(x0 + (i - 1) * 161, y + 54),
				size = UDim2.fromOffset(156, 30),
				z = 7,
				rot = -2,
			})
			Box.text(tag, {
				text = e,
				px = 18,
				font = Art.Display,
				fit = true,
				color = Art.White,
				x = C,
				pos = UDim2.fromOffset(8, 0),
				size = UDim2.new(1, -16, 1, 0),
				z = 8,
			})
		end
	end
end

local function prize(card: Frame, p: { [string]: any }, x0: number, y: number)
	local unlocks = p.unlocks :: { string }?
	local first = unlocks and unlocks[1]
	local drop = p.drop :: { [string]: any }?
	if not first and not drop then
		return
	end
	local small, big, id, mut = "SALVAGE", "", nil :: string?, nil :: string?
	if first then
		local rank = tonumber(string.match(first, "Rank (%d+)")) or 0
		for _, u in Config.Unlocks do
			if u.rank == rank and u.blocks and u.blocks[1] then
				id = u.blocks[1]
			end
		end
		small = `RANK {rank}. NEW PART`
		big = (string.gsub(first, "^Rank %d+: ", ""))
	elseif drop then
		id, mut = drop.block :: string?, drop.mut :: string?
		local block = if id then Config.Blocks[id] else nil
		local m = if mut then Config.Mutations[mut] else nil
		small = if mut then "RARE SALVAGE" else "SALVAGE"
		big = if block then `{if m then `{m.name} ` else ""}{block.name or id}` else `+{drop.scrap or 0} scrap`
	end
	local box = Box.panel(
		card,
		if first or mut then "yellowcard" else "well",
		{ pos = UDim2.fromOffset(x0, y), size = UDim2.fromOffset(476, 92), z = 5 }
	)
	if id then
		Doll.part(box, id, { pos = UDim2.fromOffset(2, -10), size = UDim2.fromOffset(112, 112), z = 7 }, nil, mut)
	else
		local ic = Icons.make(box, "gift-box", 50, Art.Red, true)
		ic.Position = UDim2.fromOffset(32, 20)
		ic.ZIndex = 6
	end
	Box.text(box, {
		text = small,
		px = 18,
		color = if mut then Art.RedDeep else rgb(48, 38, 34),
		pos = UDim2.fromOffset(120, 12),
		size = UDim2.new(1, -134, 0, 24),
		z = 6,
	})
	Box.text(box, {
		text = big,
		px = 25,
		font = Art.Display,
		fit = true,
		wrap = true,
		pos = UDim2.fromOffset(120, 36),
		size = UDim2.new(1, -152, 0, 44),
		z = 6,
	})
	Motion.enter(box, 0.8, 4, 0.5)
end

local function goalBar(card: Frame, g: ScreenGui, goal: { [string]: any }, x0: number, y: number)
	Box.text(card, {
		text = `NEXT: {string.upper(tostring(goal.label))}`,
		px = 18,
		fit = true,
		pos = UDim2.fromOffset(x0, y),
		size = UDim2.fromOffset(386, 26),
		z = 5,
	})
	local share = math.clamp(tonumber(goal.progress) or 0, 0, 1)
	local pct = Box.text(card, {
		text = "0%",
		px = 26,
		font = Art.Display,
		x = Enum.TextXAlignment.Right,
		pos = UDim2.fromOffset(x0 + 386, y - 4),
		size = UDim2.fromOffset(90, 32),
		z = 5,
	})
	local bar =
		Box.bar(card, { pos = UDim2.fromOffset(x0, y + 30), size = UDim2.fromOffset(476, 26), z = 5 }, Art.Yellow, 10)
	bar.set(0, true)
	task.delay(2.3, function()
		if gui == g then
			bar.set(share)
			Motion.count(pct, 0, share * 100, 0.7, function(v: number): string
				return `{math.floor(v + 0.5)}%`
			end)
			Sfx.play("count")
		end
	end)
end

function Results.show(p: { [string]: any }, send: (string, { [string]: any }?) -> ())
	Results.hide()
	local g = Screen.layer("Results", 32, true)
	gui = g
	local won, raid = p.won == true, p.kind == "raid"
	local shade = Box.frame(g, {}, if won then rgb(60, 20, 20) else rgb(18, 22, 44))
	shade.BackgroundTransparency = 1
	Motion.tween(shade, 0.35, { BackgroundTransparency = 0.36 })
	local sheet = Box.sheet(g)
	local card = Box.frame(
		sheet,
		{ pos = UDim2.fromOffset(740, 438), size = UDim2.fromOffset(W, H), anchor = Vector2.new(0.5, 0.5) }
	)
	Box.panel(card, "card", { size = UDim2.new(1, 8, 1, 10) })

	-- Beat one: what broke.
	local own, foe = p.own :: any, p.foe :: any
	local paper =
		Box.frame(card, { pos = UDim2.fromOffset(20, 20), size = UDim2.fromOffset(PW, PH), z = 3 }, rgb(238, 233, 214))
	paper.ClipsDescendants = true
	local grid = Box.texture(paper, "grid", 0)
	grid.ImageColor3 = rgb(96, 140, 210)
	grid.ImageTransparency = 0.35
	Box.outline(paper, 4)
	local page: Frame? = nil
	local side = if foe then "foe" else "own"
	local mended: { [string]: any }? = nil
	local thumb: Frame? = nil
	local function leaf(): Frame
		if page then
			page:Destroy()
		end
		local f = Box.frame(paper, { z = 4, name = "Page" })
		page = f
		return f
	end
	local function headline(f: Frame, big: string, small: string?, look: string)
		local t = Box.title(f, {
			text = big,
			px = if #big > 24 then 32 else 42,
			color = Art.White,
			pos = UDim2.fromOffset(16, 14),
			size = UDim2.fromOffset(700, 56),
			z = 9,
		})
		Motion.enter(t, 0.7, 4, 0.55)
		if small then
			local tag = Box.panel(f, look, {
				pos = UDim2.fromOffset(16, 74),
				size = UDim2.fromOffset(#small * 14 + 44, 38),
				z = 9,
				rot = -1.5,
			})
			Box.text(tag, {
				text = small,
				px = 21,
				font = Art.Display,
				color = if look == "tag-yellow" then Art.Black else Art.White,
				x = C,
				fit = true,
				pos = UDim2.fromOffset(12, 0),
				size = UDim2.new(1, -24, 1, 0),
				z = 10,
			})
		end
	end
	-- Whose machine this is, like the name strip on a model box.
	local function plate(f: Frame, who: string, what: string, color: Color3)
		local s = Box.frame(f, {
			pos = UDim2.new(0, 16, 1, -16),
			size = UDim2.fromOffset(250, 62),
			anchor = Vector2.new(0, 1),
			z = 8,
		}, Art.Black)
		Box.frame(s, { size = UDim2.new(0, 10, 1, 0), z = 9 }, color)
		Box.text(s, {
			text = who,
			px = 24,
			font = Art.Display,
			fit = true,
			color = Art.White,
			pos = UDim2.fromOffset(22, 5),
			size = UDim2.new(1, -32, 0, 30),
			z = 9,
		})
		Box.text(s, {
			text = what,
			px = 18,
			fit = true,
			color = rgb(214, 206, 190),
			pos = UDim2.fromOffset(22, 34),
			size = UDim2.new(1, -32, 0, 22),
			z = 9,
		})
	end
	local function draw()
		local f = leaf()
		if side == "own" and mended then
			local refit = p.refit :: { [string]: any }
			headline(
				f,
				`{refit.label} {if refit.kind == "fit"
					then "REFITTED"
					elseif refit.kind == "cover" then "SHIELDED"
					else "BRACED"}`,
				if refit.kind == "fit"
					then string.upper(tostring(refit.part))
					else `{Box.comma(refit.after)} DAMAGE TO TEAR IT OFF. IT WAS {Box.comma(refit.before)}`,
				"tag-blue"
			)
			local scheme = lastScheme or Look.scheme("Scrapper", "own")
			Diagram.fixed(f, mended.blocks, scheme, refit.op, PW, PH, function()
				Motion.pop(card, -0.03)
			end)
		elseif side == "foe" and foe then
			local shot = foe.shot :: string?
			local part = nil
			for _, q in foe.report.parts do
				if q.zone == shot then
					part = q
				end
			end
			headline(
				f,
				if part and shot ~= "core" then `YOU SHOT OFF THE {part.label}` else "YOU BROKE THE CORE",
				nil,
				"tag-red"
			)
			Diagram.case(f, foe, PW, PH)
			plate(f, string.upper(tostring(foe.pilot)), string.upper(tostring(foe.name)), Art.Red)
		elseif own then
			local r = own.report
			local worst = nil
			for _, q in r.parts do
				if q.zone == r.lead then
					worst = q
				end
			end
			if worst then
				headline(
					f,
					if worst.first then `{worst.label} BROKE FIRST` else `{worst.label} WAS HIT MOST`,
					if worst.first
						then `{worst.share}% OF THE DAMAGE`
						elseif worst.lost then (if worst.zone == "chest" or worst.zone == "core"
							then "DESTROYED"
							else "TORN OFF")
						else "STILL ON",
					if worst.first or worst.lost then "tag-red" else "tag-blue"
				)
			else
				headline(f, "NO DAMAGE", nil, "tag-blue")
			end
			own.shot = nil
			Diagram.case(f, own, PW, PH)
			plate(f, "YOUR MECH", string.upper(tostring(own.name)), Art.Blue)
			local v = p.versus :: { [string]: any }?
			if v then
				local better = v.now < v.was
				local text = `{v.label}: {v.was}% LAST TIME, {v.now}% NOW`
				local strip = Box.panel(f, if better then "tag-blue" else "tag", {
					pos = UDim2.new(1, -14, 1, -24),
					size = UDim2.fromOffset(math.min(500, #text * 13 + 50), 46),
					anchor = Vector2.new(1, 1),
					z = 9,
				})
				Box.text(strip, {
					text = text,
					px = 22,
					font = Art.Display,
					fit = true,
					color = Art.White,
					x = C,
					pos = UDim2.fromOffset(14, 0),
					size = UDim2.new(1, -28, 1, 0),
					z = 10,
				})
				Motion.enter(strip, 0.6, 3.5, 0.5)
			end
		elseif lastScheme then
			Doll.portrait(f, lastBlocks, lastScheme, { yaw = 205, pitch = 4, pose = 0.5, zoom = 0.95, z = 3 })
		end
		-- The other machine waits on a small card beside the button.
		if thumb then
			thumb:ClearAllChildren()
			local other = if side == "foe" then own else foe
			if other then
				Diagram.mini(
					thumb,
					other.blocks,
					if side == "foe" then (if p.refit then (p.refit :: any).zone else other.report.lead) else nil,
					124,
					96
				)
			end
		end
	end
	if own and foe then
		thumb = Box.frame(card, { name = "Thumb" })
	end
	draw()

	-- The stamp.
	local x0 = 842
	local word = if raid
		then (if won then "TITAN DESTROYED" else "TITAN ESCAPED")
		elseif p.draw or p.scoreBlue == p.scoreRed then "DRAW"
		elseif won then "VICTORY"
		else "DEFEAT"
	local stamp = Box.frame(card, {
		pos = UDim2.fromOffset(x0 + 238, 58),
		size = UDim2.fromOffset(496, 112),
		anchor = Vector2.new(0.5, 0.5),
		z = 8,
		rot = -3,
	})
	Box.panel(stamp, if won then "tag-red" else "tag-blue", {})
	Box.title(stamp, {
		text = word,
		px = if #word > 8 then 54 elseif #word > 7 then 68 else 78,
		color = if won then Art.Yellow else Art.White,
		x = C,
		z = 9,
		bare = true,
	})
	stamp.Visible = false
	task.delay(0.25, function()
		if gui == g then
			stamp.Visible = true
			local s = Motion.scaleOf(stamp)
			s.Scale = 2.2
			Motion.tween(s, 0.13, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Sfx.play("stamp")
			task.delay(0.13, function()
				Motion.pop(card, -0.05)
				Sfx.play(if won then "win" else "lose")
			end)
		end
	end)
	Box.text(card, {
		text = if raid
			then `YOU DID {math.floor(tonumber(p.damagePct) or 0)}% OF THE DAMAGE`
			else `YOUR TEAM {if p.myTeam == 2 then p.scoreRed else p.scoreBlue}  -  {if p.myTeam == 2
				then p.scoreBlue
				else p.scoreRed} THEM`,
		px = 22,
		font = Art.Display,
		fit = true,
		x = C,
		pos = UDim2.fromOffset(x0, 122),
		size = UDim2.fromOffset(476, 34),
		z = 5,
	})

	-- Beat two: one number.
	local mark = p.mark :: { [string]: any }?
	local value = if mark then tonumber(mark.value) or 0 else math.floor(tonumber(p.damagePct) or 0)
	local well = Box.panel(
		card,
		if mark and mark.record then "yellowcard" else "well",
		{ pos = UDim2.fromOffset(x0, 164), size = UDim2.fromOffset(476, 122), z = 5 }
	)
	local num = Box.text(well, {
		text = "0",
		px = 92,
		font = Art.Display,
		x = C,
		pos = UDim2.fromOffset(8, 6),
		size = UDim2.fromOffset(if raid then 220 else 140, 108),
		z = 6,
	})
	local tx = if raid then 232 else 154
	Box.text(well, {
		text = if raid
			then "OF ITS HULL"
			elseif mark and mark.kind == "limb" then "BLOCKS IN ONE SHOT"
			elseif value == 1 then "WRECK"
			else "WRECKS",
		px = 34,
		font = Art.Display,
		fit = true,
		wrap = true,
		pos = UDim2.fromOffset(tx, 14),
		size = UDim2.new(1, -tx - 14, 0, 54),
		z = 6,
	})
	if mark and not mark.first then
		Box.text(well, {
			text = if mark.record then `NEXT: {mark.next}` else `YOUR BEST IS {mark.best}`,
			px = 22,
			fit = true,
			pos = UDim2.fromOffset(tx, 72),
			size = UDim2.new(1, -tx - 14, 0, 32),
			z = 6,
		})
	elseif mark and value > 0 then
		Box.text(well, {
			text = "YOUR BEST",
			px = 20,
			fit = true,
			pos = UDim2.fromOffset(tx, 72),
			size = UDim2.new(1, -tx - 14, 0, 32),
			z = 6,
		})
	end
	task.delay(1.35, function()
		if gui ~= g then
			return
		end
		Motion.count(num, 0, value, 0.35, function(v: number): string
			return tostring(math.floor(v + 0.5)) .. (if raid then "%" else "")
		end)
		Motion.pop(well, 0.18)
		Sfx.play("count")
		if mark and mark.record then
			task.wait(0.4)
			if gui ~= g then
				return
			end
			local seal = Box.panel(well, "tag-red", {
				pos = UDim2.new(1, -84, 1, -26),
				size = UDim2.fromOffset(170, 50),
				anchor = Vector2.new(0.5, 0.5),
				rot = -4,
				z = 9,
			})
			Box.text(seal, { text = "NEW BEST", px = 24, font = Art.Display, color = Art.White, x = C, z = 10 })
			local s = Motion.scaleOf(seal)
			s.Scale = 2.4
			Motion.tween(s, 0.12, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Sfx.play("stamp")
		end
	end)

	pay(card, g, p, x0, 300)
	prize(card, p, x0, 394)
	if p.goal then
		goalBar(card, g, p.goal, x0, 504)
	end

	-- Beat three: the next thing.
	local left, ready, busy = false, false, false
	local function leave(action: string)
		if not left then
			left = true
			send(action)
		end
	end
	local refit = p.refit :: { [string]: any }?
	local rival = p.rival :: { [string]: any }?
	local main: Box.Button? = nil
	local skip: Box.Button? = nil
	local press: () -> () = function() end
	local function big(text: string, under: string?, color: string, sound: string?)
		if main then
			main.root:Destroy()
		end
		local b = Box.button(card, {
			text = text,
			px = 38,
			color = color,
			key = "B",
			pos = UDim2.fromOffset(W - 20, 584),
			size = UDim2.fromOffset(612, 104),
			anchor = Vector2.new(1, 0),
			z = 9,
			name = "Again",
			sound = sound or "stamp",
			click = function()
				press()
			end,
		})
		b.label.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = 38
		cap.Parent = b.label
		if under then
			b.label.Size = UDim2.new(1, -76, 0, 60)
			b.label.Position = UDim2.fromOffset(12, 4)
			Box.text(b.face, {
				text = under,
				px = 20,
				color = b.label.TextColor3,
				x = C,
				fit = true,
				pos = UDim2.fromOffset(12, 62),
				size = UDim2.new(1, -76, 0, 28),
				z = 3,
			})
		end
		Motion.enter(b.root, 0.4, 3.6, 0.5)
		main = b
	end
	local function again()
		if skip then
			skip.root:Destroy()
			skip = nil
		end
		if raid then
			big("BATTLE", "", "red")
			press = function()
				leave("battle")
			end
		elseif rival then
			local sub = if type(rival.trophy) == "string"
				then `Bolted back the {rival.trophy} · You {rival.you} - {rival.them}`
				else `You {rival.you} - {rival.them} {rival.pilot}`
			big(`REMATCH {string.upper(rival.pilot)}`, sub, "red")
			press = function()
				leave("rematch")
			end
		else
			big("BATTLE AGAIN", nil, "red")
			press = function()
				leave("battle")
			end
		end
	end
	if refit then
		local fit = refit.kind == "fit"
		local why = "Weakest part."
		for _, q in if own then own.report.parts else {} do
			if q.zone == refit.zone then
				why = if q.first
					then "It broke first."
					elseif q.lost then "It came off."
					else `{q.share}% of the damage.`
			end
		end
		big(
			if fit
				then `FIT THE {string.upper(tostring(refit.part))}`
				else `{if refit.kind == "cover" then "SHIELD" else "BRACE"} YOUR {refit.label}`,
			if fit
				then `Goes on your {string.lower(refit.label)}`
				else `{why} Tears off at {Box.comma(refit.before)}. After this: {Box.comma(refit.after)}.`,
			"yellow",
			"tap"
		)
		press = function()
			if not busy then
				busy = true
				send("refit")
				task.delay(2.5, function()
					if gui == g and mended == nil then
						again()
					end
				end)
			end
		end
	else
		again()
	end
	onRefit = function(payload: { [string]: any })
		if gui ~= g or mended then
			return
		end
		if payload.ok == true and type(payload.blocks) == "table" then
			mended = payload
			lastBlocks = payload.blocks :: { any }
			side = "own"
			draw()
			task.delay(0.55, function()
				if gui == g then
					again()
				end
			end)
		else
			again()
		end
	end
	local yard = Box.button(card, {
		text = "",
		px = 28,
		color = "cream",
		pos = UDim2.fromOffset(20, 588),
		size = UDim2.fromOffset(96, 96),
		z = 9,
		name = "Yard",
		click = function()
			leave("hub")
		end,
	})
	local home = Icons.make(yard.face, "house", 46, Art.Black)
	home.AnchorPoint = Vector2.new(0.5, 0.5)
	home.Position = UDim2.fromScale(0.5, 0.46)
	home.ZIndex = 12
	if thumb then
		local flip = Box.button(card, {
			text = "",
			px = 22,
			color = "cream",
			pos = UDim2.fromOffset(566, 584),
			size = UDim2.fromOffset(134, 104),
			z = 9,
			name = "Flip",
			sound = "open",
			click = function()
				side = if side == "foe" then "own" else "foe"
				draw()
			end,
		})
		thumb.Parent = flip.face
		thumb.ZIndex = 11
	end
	if refit then
		skip = Box.button(card, {
			text = "FIGHT AGAIN",
			px = 26,
			color = "cream",
			pos = UDim2.fromOffset(132, 588),
			size = UDim2.fromOffset(300, 96),
			z = 9,
			name = "Skip",
			click = function()
				leave(if raid or not rival then "battle" else "rematch")
			end,
		})
	end
	Motion.enter(yard.root, 0.3, 3.4, 0.5)
	Motion.enter(card, 0.78, 3.4, 0.62)
	Sfx.play("open")
	-- A trigger still held from the fight must not press anything.
	task.delay(0.6, function()
		ready = true
	end)
	local link: RBXScriptConnection
	link = UserInputService.InputBegan:Connect(function(io: InputObject)
		if gui ~= g then
			link:Disconnect()
		elseif not ready or UserInputService:GetFocusedTextBox() then
			return
		elseif io.KeyCode == Enum.KeyCode.H or io.KeyCode == Enum.KeyCode.ButtonB then
			leave("hub")
		elseif io.KeyCode == Enum.KeyCode.B or io.KeyCode == Enum.KeyCode.ButtonA then
			press()
		end
	end)
end

return Results
