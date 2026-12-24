--!strict
--[[ Start: the title and the choice of a stage.
  Start.title(done, reached, { stage?, coat?, set?, animal, stripe })   the destination roll winds to the name of the game; below
                          it hang Drive and three small things. done() when Drive is pressed
  Start.stages(reached, done)     postcards on a line. done(1 | 6 | 11 ...) or done(nil)
  Start.hide()   Start.isOpen()
  Start.trip(n)           the roll comes down for 3 s and winds to the new trip ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Start = {}
export type Beside = {
	stage: (() -> ())?,
	coat: (() -> ())?,
	set: (() -> ())?,
	animal: string,
	stripe: number,
}
local parent: Instance
local open: Desk.Desk? = nil
local cards: Desk.Desk? = nil
local short: Desk.Desk? = nil

function Start.build(p: Instance)
	parent = p
end
function Start.isOpen(): boolean
	return open ~= nil or cards ~= nil
end

local CREAM = Color3.fromHex("FFEFC9")
-- the box with the roll in it, 940 x 300. Gives back step(dt) and wind(lines)
local function roll(frame: Frame, x: number, y: number, first: string): ((number) -> (), ({ string }, number) -> ())
	local all = Set.frame(frame, "Roll", 940, 300, x, y, 3)
	local TALL = 160
	local glass = Set.frame(all, "Window", 784, 148, 466, 142, 1)
	glass.ClipsDescendants = true
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromHex("17131F")
	back.BorderSizePixel = 0
	back.Parent = glass
	local pages: { Frame } = {}
	local at = Move.spring(0, 5.2, 0.78)
	local function page(i: number, text: string)
		local f = Set.frame(glass, "Page", 784, TALL, 392, 74, 2)
		local cloth = Goods.image(f, "rollcloth", 392, TALL / 2, Vector2.new(790, TALL))
		cloth.ZIndex = 1
		-- the glow of the lamp behind the letters, then the letters
		for k = 1, 2 do
			local l = Set.text(
				f,
				text,
				146,
				if k == 1 then Color3.fromHex("E07A1E") else CREAM,
				392,
				TALL / 2 + 3,
				744,
				156,
				{
					z = 1 + k,
				}
			)
			if k == 1 then
				l.TextTransparency = 1
				local s = Instance.new("UIStroke")
				s.Color = Color3.fromHex("F09A3A")
				s.Thickness = 5
				s.Transparency = 0.82
				s.Parent = l
			else
				local g = Instance.new("UIGradient")
				g.Rotation = 90
				g.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHex("E9BE7A")),
					ColorSequenceKeypoint.new(0.45, Color3.new(1, 1, 1)),
					ColorSequenceKeypoint.new(1, Color3.fromHex("DDA868")),
				})
				g.Parent = l
			end
		end
		pages[i] = f
	end
	page(1, first)
	Set.image(all, "rollglass", 466, 142, 4)
	Set.image(all, "rollcase", 470, 150, 5)
	-- small lamps around the case, they take turns
	local lamps: { { on: ImageLabel, glow: ImageLabel, k: number } } = {}
	local function lamp(lx: number, ly: number)
		local glow = Set.image(all, "bokeh", lx, ly, 6, 0.95, Color3.fromHex("FFB347"))
		Set.image(all, "bulb_off", lx, ly, 7, 1.15)
		local on = Set.image(all, "bulb_on", lx, ly, 8, 1.15)
		table.insert(lamps, { on = on, glow = glow, k = 1 })
	end
	for i = 0, 15 do
		lamp(76 + i * 52, 36)
	end
	for i = 0, 15 do
		lamp(856 - i * 52, 249)
	end
	local clock, last = 0, 0
	local function step(dt: number)
		clock += dt
		local a = at:step(dt)
		for i, f in pages do
			local off = i - 1 - a
			f.Position = UDim2.fromOffset(392, 74 + off * TALL)
			f.Visible = math.abs(off) < 1.2
		end
		if math.floor(a + 0.5) ~= last then
			last = math.floor(a + 0.5)
			Move.sound("signs_roll", 0.5)
		end
		local calm = Move.calm()
		local beat = math.floor(clock * 1.8)
		for i, l in lamps do
			local lit = calm or (i + beat) % 2 == 0
			l.k += ((if lit then 1 else 0.12) - l.k) * math.min(1, dt * 12)
			l.on.ImageTransparency = 1 - l.k
			l.glow.ImageTransparency = 1 - l.k * 0.5
		end
	end
	local function wind(lines: { string }, wait_: number)
		for i, text in lines do
			page(i + 1, text)
		end
		at.x, at.v, at.to = 0, 0, 0
		Move.delay(wait_, function()
			at.speed, at.bounce = 4.6, 0.74
			at.to = #lines
		end)
	end
	return step, wind
end

-- something that hangs from two chains and swings
type Hanging = { frame: Frame, turn: Move.Spring, seed: number, calm: number }
local function hang(frame: Frame, x: number, y: number, long: number, wide: number, w: number, h: number): Hanging
	-- turns around the point it hangs from: the frame is twice as high
	local tall = (long + h) * 2
	local f = Set.frame(frame, "Hanging", w, tall, x, y, 1)
	for _, s in if wide > 0 then { -1, 1 } else { 0 } do
		local c = Goods.image(f, "chain", w / 2 + s * wide, tall / 2 + long / 2, Vector2.new(24, long))
		c.ScaleType = Enum.ScaleType.Tile
		c.TileSize = UDim2.fromOffset(24, 56)
		c.ZIndex = 1
	end
	return { frame = f, turn = Move.spring(-7, 5.4, 0.24), seed = x * 0.013, calm = 1 }
end

function Start.title(done: () -> (), reached: number, o: Beside)
	Start.hide()
	local gone = false
	local steps: { (number) -> () } = {}
	local d: Desk.Desk
	local function go()
		if gone then
			return
		end
		gone = true
		Move.sound("signs_drive", 0.9)
		open = nil
		d.close("above")
		done()
	end
	d = Desk.open(parent, {
		name = "Title",
		w = 980,
		h = 660,
		x = 0.5,
		y = 0.45,
		from = "above",
		level = true,
		least = 0.44,
		speed = 7,
		key = go,
		step = function(dt)
			for _, s in steps do
				s(dt)
			end
		end,
	})
	open = d
	local f = d.frame
	-- the case hangs from two long chains
	for _, x in { 190, 790 } do
		local c = Goods.image(f, "chain", x, -230, Vector2.new(26, 520))
		c.ScaleType = Enum.ScaleType.Tile
		c.TileSize = UDim2.fromOffset(26, 60)
		c.ZIndex = 1
	end
	local step, wind = roll(f, 490, 165, Words.get("plc_04"))
	table.insert(steps, step)
	wind({ Words.get("plc_01"), Words.get("plc_03"), Words.get("ui_title") }, 0.35)

	local hung: { Hanging } = {}
	local clock = 0
	table.insert(steps, function(dt)
		clock += dt
		for _, h in hung do
			local sway = if Move.calm() then 0 else math.sin(clock * 1.25 + h.seed) * 0.9
			h.frame.Rotation = h.turn:step(dt) + sway
		end
	end)
	-- Drive
	local LONG = 78
	local main = hang(f, 490, 272, LONG, 118, 380, 112)
	table.insert(hung, main)
	local top = (LONG + 112)
	local b = Desk.plate(main.frame, Words.get("ui_play"), 190, top + LONG + 50, 350, 108, go, "E")
	b.Name = "Go"
	Desk.first(b)
	-- the small things beside it
	local function small(x: number, long: number, draw: (Frame, number) -> Frame, act: () -> ())
		local h = hang(f, x, 272, long, 0, 130, 130)
		table.insert(hung, h)
		local y = (long + 130) + long + 48
		local bodyOf = draw(h.frame, y)
		Desk.touch(h.frame, 65, y, 116, 116, function()
			h.turn.v += 60
			act()
		end, bodyOf, { hover = 1.08 })
	end
	if o.coat then
		small(238, 54, function(frame, y)
			local x = Set.frame(frame, "Coat", 124, 124, 65, y, 3)
			Set.image(x, "round", 62, 65, 1)
			local face = Set.frame(x, "Me", 120, 120, 62, 58, 2)
			Move.scale(face, 0.62)
			Start.crew(face, o.animal, o.stripe)
			return x
		end, o.coat)
	end
	if o.set then
		small(742, 54, function(frame, y)
			local x = Set.frame(frame, "Cog", 124, 124, 65, y, 3)
			Set.image(x, "cog", 62, 62, 1, 1.75)
			return x
		end, o.set)
	end
	if o.stage and reached > 1 then
		small(862, 92, function(frame, y)
			local x = Set.frame(frame, "Stage", 124, 124, 65, y, 3)
			local card = Set.image(x, "block" .. math.clamp((reached - 1) // 5 + 1, 1, 5), 62, 62, 1, 0.42)
			card.Rotation = 4
			return x
		end, o.stage)
	end
end

-- somebody has put on another coat while the title hangs there
function Start.wear(animal: string, stripe: number)
	local face = if open then open.frame:FindFirstChild("Me", true) else nil
	if face then
		for _, o in face:GetChildren() do
			if o:IsA("ImageLabel") then
				o:Destroy()
			end
		end
		Start.crew(face :: Frame, animal, stripe)
	end
end
-- head and shoulders of somebody of the crew, 120 x 120
function Start.crew(f: Frame, animal: string, stripe: number)
	Set.image(f, "coat", 60, 104, 1)
	Set.image(f, "coatstripe", 60, 104, 2, 1, Look.STRIPE[stripe])
	Set.image(f, "face_" .. animal, 60, 54, 3)
end

local FIRST = { 1, 6, 11, 16, 21 }
-- where the bus is on the card of each stage, and how it moves: it rolls, floats, dives, flies, dreams
type Place = {
	x: number,
	y: number,
	k: number,
	turn: number,
	fast: number,
	up: number,
	far: number,
	tint: Color3?,
}
local BUS: { Place } = {
	{ x = 104, y = 216, k = 0.6, turn = 0, fast = 7, up = 0.6, far = 8 },
	{ x = 124, y = 164, k = 0.6, turn = 0, fast = 1.7, up = 3, far = 5 },
	{ x = 106, y = 158, k = 0.62, turn = 5, fast = 1.1, up = 4, far = 8, tint = Color3.fromHex("9FD3D6") },
	{ x = 110, y = 168, k = 0.6, turn = -7, fast = 1.3, up = 5, far = 7 },
	{ x = 112, y = 212, k = 0.58, turn = -14, fast = 0.9, up = 6, far = 6 },
}
function Start.stages(reached: number, done: (number?) -> ())
	if cards then
		return
	end
	local d: Desk.Desk
	local function away(n: number?)
		if cards == d then
			cards = nil
			d.close("right")
			done(n)
		end
	end
	local swing: { { f: Frame, s: Move.Spring, k: number } } = {}
	local clock = 0
	local buses: { { l: ImageLabel, on: Place, k: number } } = {}
	d = Desk.open(parent, {
		name = "Stages",
		w = 1240,
		h = 560,
		y = 0.5,
		from = "right",
		least = 0.5,
		key = function()
			away(reached)
		end,
		back = function()
			away(nil)
		end,
		step = function(dt)
			clock += dt
			for _, x in swing do
				x.f.Rotation = x.s:step(dt) + (if Move.calm() then 0 else math.sin(clock * 1.1 + x.k) * 1.1)
			end
			if not Move.calm() then
				for _, b in buses do
					local t = clock * b.on.fast + b.k
					b.l.Position =
						UDim2.fromOffset(b.on.x + math.sin(t * 0.6) * b.on.far, b.on.y + math.sin(t) * b.on.up)
					b.l.Rotation = b.on.turn + math.cos(t) * b.on.up * 0.8
				end
			end
		end,
	})
	cards = d
	local f = d.frame
	-- a line from one side of the picture to the other
	local line = Goods.image(f, "rope", 620, 74, Vector2.new(9, 2600))
	line.ScaleType = Enum.ScaleType.Tile
	line.Rotation = 90
	line.ZIndex = 1
	for i, n in FIRST do
		local have = n <= reached
		local x = 124 + (i - 1) * 248
		local tall = 780
		local h = Set.frame(f, "Card", 230, tall, x, 78, 2)
		local body_ = Set.frame(h, "Body", 230, tall / 2, 115, tall * 0.75, 1)
		Set.image(body_, if have then "block" .. i else "blocklock", 118, 186, 1, 1.05)
		-- "Trip 1: Dry town": the number small, the name of the town large
		local a, b = string.match(Words.get("ui_stg_" .. n), "^(.-):%s*(.*)$")
		if have then
			-- the bus is already there, and it moves
			local on = BUS[i]
			local bus = Set.image(body_, "b_bus", on.x, on.y, 2, on.k, on.tint)
			table.insert(buses, { l = bus, on = on, k = i * 1.7 })
			if i == 2 or i == 4 then
				Set.image(body_, "blockfront" .. i, 118, 186, 3, 1.05)
			end
			Set.text(body_, a or "", 21, Look.CORAL, 108, 288, 150, 24, { font = Look.CALM, z = 3 })
			Set.text(body_, b or "", 32, Look.INK, 108, 317, 152, 34, { z = 3 })
			Desk.touch(body_, 115, 190, 216, 350, function()
				away(n)
			end, body_, { hover = 1.05 })
		else
			local lock = Set.frame(body_, "Lock", 104, 112, 112, 140, 3)
			Move.scale(lock, 0.86)
			Set.image(lock, "badge", 52, 56, 1)
			Set.image(lock, "do_lock", 52, 53, 2)
			Set.text(body_, Words.get("ui_stg_lock", { n = n }), 25, Look.INK, 108, 306, 150, 34, { z = 3 })
		end
		-- two wooden pegs
		for _, s in { -1, 1 } do
			local p = Instance.new("Frame")
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Position = UDim2.fromOffset(112 + s * 52, tall / 2 + 10)
			p.Size = UDim2.fromOffset(11, 42)
			p.BackgroundColor3 = Color3.fromHex("C9925A")
			p.BorderSizePixel = 0
			p.ZIndex = 6
			Instance.new("UICorner", p).CornerRadius = UDim.new(0, 3)
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("9A7A64"))
			g.Parent = p
			p.Parent = h
		end
		table.insert(swing, { f = h, s = Move.spring(if i % 2 == 0 then 5 else -5, 5, 0.26), k = i * 1.3 })
	end
end

function Start.trip(n: number)
	if open or cards then
		return
	end
	if short then
		short.close("above")
	end
	local step: (number) -> ()
	local d = Desk.open(parent, {
		name = "TripRoll",
		w = 940,
		h = 300,
		x = 0.25, -- beside the mirror, not over it
		y = 0.2,
		from = "above",
		level = true,
		still = true,
		speed = 9,
		least = 0.4,
		step = function(dt)
			if step then
				step(dt)
			end
		end,
	})
	short = d
	local size = Set.frame(d.frame, "Small", 940, 300, 470, 150)
	Move.scale(size, 0.62)
	local wind
	step, wind = roll(size, 470, 150, Words.get("ui_trip_done", { n = math.max(1, n - 1) }))
	wind({ Words.get("ui_trip_done", { n = n }) }, 0.7)
	Move.delay(3.6, function()
		d.close("above")
		if short == d then
			short = nil
		end
	end)
end

function Start.hide()
	if open then
		open.close("above")
		open = nil
	end
	if cards then
		cards.close("right")
		cards = nil
	end
end

return Start
