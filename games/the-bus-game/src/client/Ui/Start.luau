--!strict
--[[ Start: the title and the choice of a stage.
  Start.title(done, reached, { stage?, coat?, set?, animal, stripe })   the name of the game, Drive, and a short list on the left.
                          done() when Drive is pressed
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

-- The name of the game and a short list, on the left. The picture behind it is the game itself: the bus on the evening road
function Start.title(done: () -> (), reached: number, o: Beside)
	Start.hide()
	local gone = false
	local d: Desk.Desk
	local shade = Instance.new("Frame")
	shade.Name = "TitleShade"
	-- also under the rounded edge of a phone, where the rest of the interface does not go
	shade.Position = UDim2.fromOffset(-160, 0)
	shade.Size = UDim2.new(0.62, 160, 1, 0)
	shade.BackgroundColor3 = Color3.fromHex("231C3A")
	shade.BorderSizePixel = 0
	shade.ZIndex = 1
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(0.55, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = shade
	shade.Parent = parent
	local function go()
		if gone then
			return
		end
		gone = true
		Move.sound("signs_drive", 0.9)
		open = nil
		d.close("left")
		done()
	end
	local W, H = 620, 760
	local plan: Desk.Plan = {
		name = "Title",
		w = W,
		h = H,
		x = 0.2,
		y = if Set.small() then 0.57 else 0.52, -- below the buttons of Roblox
		from = "left",
		level = true,
		least = 0.46,
		speed = 7,
		key = go,
	}
	-- always the same distance from the left edge, however wide the screen is
	plan.step = function(dt: number)
		local v = Set.view()
		plan.x = (W * 0.5 + math.min(96, v.X * 0.05)) * Set.fit(W, H, 0.46) / math.max(1, v.X)
		if gone then
			shade.BackgroundTransparency = math.min(1, shade.BackgroundTransparency + dt * 4)
			if shade.BackgroundTransparency >= 1 then
				shade:Destroy()
			end
		end
	end
	d = Desk.open(parent, plan)
	open = d
	local f = d.frame
	-- "The" small, the rest as large as it goes
	local first, rest = string.match(Words.get("ui_title"), "^(%S+)%s+(.+)$")
	-- Roblox draws no letters above 100, so they are drawn at 100 and the frame around them is made larger
	local function name(text: string, k: number, x: number, y: number, colour: Color3)
		local all = Set.frame(f, "Name", 900, 120, x + 450 * k, y, 3)
		Move.scale(all, k)
		for i = 1, 2 do
			local l = Set.text(
				all,
				text,
				100,
				if i == 1 then Color3.fromHex("2A2145") else colour,
				450,
				60 + (if i == 1 then 5 else 0),
				900,
				120,
				{ left = true, scaled = false, z = 3 + i }
			)
			if i == 1 then
				local s = Instance.new("UIStroke")
				s.Color, s.Thickness = Color3.fromHex("2A2145"), 6 * k
				s.LineJoinMode = Enum.LineJoinMode.Round
				s.Parent = l
			end
		end
	end
	name(first or "", 0.95, 4, 88, Color3.fromHex("FFD98A"))
	name(rest or Words.get("ui_title"), 1.72, 0, 208, Color3.fromHex("FFF6E2"))
	local b = Desk.plate(f, Words.get("ui_play"), 170, 398, 340, 112, go, "E")
	b.Name = "Go"
	Desk.first(b)
	-- the quiet ones below it
	local y = 520
	local function line(text: string, act: () -> (), face: ((Frame) -> ())?)
		local r = Set.frame(f, "Line", 340, 76, 170, y, 4)
		r.BackgroundTransparency, r.BackgroundColor3 = 0.3, Color3.fromHex("2A2145")
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.26, 0)
		c.Parent = r
		local left = 28
		if face then
			local x = Set.frame(r, "Me", 120, 120, 46, 36, 3)
			Move.scale(x, 0.5)
			face(x)
			left = 88
		end
		Set.text(r, text, 34, Color3.fromHex("FFF1D2"), left + 125, 38, 250, 50, { left = true })
		Desk.touch(f, 170, y, 340, 76, act, r, { hover = 1.03 })
		y += 88
	end
	if o.coat then
		line(Words.get("ui_crew_title"), o.coat, function(x)
			Start.crew(x, o.animal, o.stripe)
		end)
	end
	if o.stage and reached > 1 then
		line(Words.get("ui_stage_btn"), o.stage)
	end
	if o.set then
		line(Words.get("set_title"), o.set)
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
