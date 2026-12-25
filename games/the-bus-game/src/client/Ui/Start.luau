--!strict
--[[ Start: the title and the choice of a stage.
  Start.title(done, reached, { stage?, coat?, set?, animal, stripe })   the name of the game, Drive, and a short list on the left.
                          done() when Drive is pressed
  Start.stages(reached, done)     postcards on a line. done(1 | 6 | 11 ...) or done(nil)
  Start.hide()   Start.isOpen()
  Start.trip(n)           the number of the new trip, for 3 s ]]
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

-- Large letters with a dark edge. Roblox draws none above 100, so they are drawn at 100 and the frame around them is made larger
local function large(f: Frame, text: string, k: number, x: number, y: number, colour: Color3)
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
	-- on a phone the list lies in two columns, so that letters and buttons are large enough for a thumb
	local phone = Set.small()
	local W, H, LEAST = 620, 760, 0.46
	if phone then
		W, H, LEAST = 720, 500, 0.78
	end
	local plan: Desk.Plan = {
		name = "Title",
		w = W,
		h = H,
		x = 0.2,
		y = if phone then 0.5 else 0.52,
		from = "left",
		level = true,
		least = LEAST,
		speed = 7,
		key = go,
	}
	-- always the same distance from the left edge, however wide the screen is
	plan.step = function()
		local v = Set.view()
		plan.x = (W * 0.5 + math.min(96, v.X * 0.05)) * Set.fit(W, H, LEAST) / math.max(1, v.X)
	end
	d = Desk.open(parent, plan)
	open = d
	Move.run(function(dt)
		if not d.open then
			shade.BackgroundTransparency += dt * 4
		end
		if shade.BackgroundTransparency >= 1 then
			shade:Destroy()
			return false
		end
		return true
	end)
	local f = d.frame
	-- "The" small, the rest as large as it goes
	local first, rest = string.match(Words.get("ui_title"), "^(%S+)%s+(.+)$")
	if phone then
		-- below the buttons of Roblox
		large(f, Words.get("ui_title"), 1, 0, 148, Color3.fromHex("FFF6E2"))
	else
		large(f, first or "", 0.95, 4, 88, Color3.fromHex("FFD98A"))
		large(f, rest or Words.get("ui_title"), 1.72, 0, 208, Color3.fromHex("FFF6E2"))
	end
	local b =
		Desk.plate(f, Words.get("ui_play"), 170, if phone then 268 else 398, 340, if phone then 100 else 112, go, "E")
	b.Name = "Go"
	Desk.first(b)
	-- the quiet ones below it
	local x0, y = 170, if phone then 370 else 520
	local function line(text: string, act: () -> (), face: ((Frame) -> ())?)
		local r = Set.frame(f, "Line", 340, 76, x0, y, 4)
		r.BackgroundTransparency, r.BackgroundColor3 = 0.3, Color3.fromHex("2A2145")
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.26, 0)
		c.Parent = r
		local left = 28
		if face then
			-- on the right, so that all the words begin on one line
			local x = Set.frame(r, "Me", 120, 120, 298, 36, 3)
			Move.scale(x, 0.5)
			face(x)
		end
		Set.text(r, text, 34, Color3.fromHex("FFF1D2"), left + 125, 38, 250, 50, { left = true })
		Desk.touch(f, x0, y, 340, 76, act, r, { hover = 1.03 })
		if phone and x0 == 170 then
			x0 = 530
		else
			x0 = 170
			y += 88
		end
	end
	if o.coat then
		-- painted now, so that nobody stands there without a head when the coats open
		for _, animal in { "bear", "goose", "toad", "badger", "goat" } do
			Goods.hurry("face_" .. animal)
		end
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
			if open then
				open.frame.Visible = true
			end
			done(n)
		end
	end
	local phone = Set.small()
	local swing: { { f: Frame, s: Move.Spring, k: number } } = {}
	local clock = 0
	local buses: { { l: ImageLabel, on: Place, k: number } } = {}
	d = Desk.open(parent, {
		name = "Stages",
		w = 1240,
		h = 560,
		y = 0.5,
		from = "right",
		least = if phone then 0.66 else 0.5,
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
	-- the cards hang where the title stands
	if open then
		open.frame.Visible = false
	end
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
			if phone then
				-- two lines of large letters do not fit under the picture: the number stands on it
				local tag = Set.frame(body_, "Number", 156, 50, 108, 44, 4)
				tag.BackgroundTransparency, tag.BackgroundColor3 = 0, Color3.fromHex("F8ECD0")
				Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 8)
				Set.text(tag, a or "", 40, Look.INK, 78, 25, 152, 48, { font = Look.CALM, z = 5 })
			else
				Set.text(body_, a or "", 21, Look.CORAL, 108, 288, 150, 24, { font = Look.CALM, z = 3 })
			end
			Set.text(
				body_,
				b or "",
				if phone then 38 else 32,
				Look.INK,
				108,
				317,
				152,
				if phone then 40 else 34,
				{ z = 3 }
			)
			local pick = Desk.touch(body_, 115, 190, 216, 350, function()
				away(n)
			end, body_, { hover = 1.05 })
			if n == reached then
				Desk.first(pick)
			end
		else
			local lock = Set.frame(body_, "Lock", 104, 112, 112, 140, 3)
			Move.scale(lock, 0.86)
			Set.image(lock, "badge", 52, 56, 1)
			Set.image(lock, "do_lock", 52, 53, 2)
			Set.text(
				body_,
				Words.get("ui_stg_lock", { n = n }),
				if phone then 36 else 25,
				Look.INK,
				108,
				306,
				150,
				40,
				{ z = 3 }
			)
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
		short.close("left")
	end
	local plan: Desk.Plan = {
		name = "TripSign",
		w = 620,
		h = 150,
		x = 0.2,
		y = 0.2,
		from = "left",
		level = true,
		still = true,
		speed = 9,
		least = 0.42,
	}
	plan.step = function()
		local v = Set.view()
		plan.x = (310 + math.min(96, v.X * 0.05)) * Set.fit(620, 150, 0.42) / math.max(1, v.X)
	end
	local d = Desk.open(parent, plan)
	short = d
	large(d.frame, Words.get("ui_trip_done", { n = n }), 1.25, 0, 75, Color3.fromHex("FFF6E2"))
	Move.sound("signs_roll", 0.5)
	Move.delay(3.6, function()
		d.close("left")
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
