--!strict
--[[ Storm: caught. A brass storm glass comes down: the needle falls from light to dark, below it a lamp for every job the crew
still has to do. Storm.set(left?, need, done): left = seconds. nil: it goes up again. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Storm = {}
Storm.half, Storm.low = 0, 0 -- the room it takes at the top of the picture, in pixels to each side and down
local root: Frame
local size: UIScale
local needle: Frame
local number: TextLabel
local word: Frame
local wordText: TextLabel
local row: Frame
local lamps: { { frame: Frame, size: UIScale, k: Move.Spring, on: boolean, a: ImageLabel, b: ImageLabel } } = {}
local y = Move.spring(-1, 10, 0.6)
local at = Move.spring(0, 7, 0.32)
local nod = Move.spring(0, 20, 0.3)
local last = -1
local clock, since = 0, 0
local on = false

function Storm.build(parent: Instance)
	root = Set.frame(parent, "Storm", 280, 420, 0, 0, 4)
	size = Move.scale(root, 1)
	root.Visible = false
	Set.image(root, "gauge", 140, 143, 1)
	needle = Set.frame(root, "Needle", 34, 220, 139, 138, 3)
	Set.image(needle, "needle", 17, 110, 1)
	number = Set.text(root, "", 74, Look.INK, 139, 202, 120, 66, { z = 2 })
	word = Set.frame(root, "Word", 330, 60, 140, 288, 5)
	Set.nine(word, "word", 165, 32, 330, 60, 14, 1)
	wordText = Set.text(word, "", 30, Look.CREAM, 165, 28, 296, 36, { z = 2 })
	row = Set.frame(root, "Lamps", 280, 80, 140, 352, 4)
end
local function light(need: number)
	if #lamps == need then
		return
	end
	for _, l in lamps do
		l.frame:Destroy()
	end
	lamps = {}
	local gap = math.min(46, 560 / math.max(1, need))
	for i = 1, need do
		local f = Set.frame(row, "Lamp", 60, 74, 140 + (i - (need + 1) / 2) * gap, 40, 1)
		local a, b = Set.image(f, "lampoff", 30, 37, 1), Set.image(f, "lampon", 30, 37, 2)
		b.ImageTransparency = 1
		lamps[i] = { frame = f, size = Move.scale(f, 0.9), k = Move.spring(0.9, 18, 0.35), on = false, a = a, b = b }
	end
end
function Storm.set(left: number?, need: number, done: number)
	if not left then
		on = false
		y.to, y.speed, y.bounce = -1, 13, 1
		return
	end
	if not on then
		on = true
		since = 0
		y.to, y.speed, y.bounce = 0, 10, 0.55
		at.x = 122
		Move.sound("signs_storm", 1)
	end
	light(need)
	for i, l in lamps do
		local lit = i <= done
		if lit ~= l.on then
			l.on = lit
			Move.to(l.b, 0.15, { ImageTransparency = if lit then 0 else 1 })
			if lit then
				l.k.v += 9
				Move.sound("signs_lamp", 0.8)
			end
		end
	end
	local s = math.max(0, math.ceil(left))
	at.to = -122 + math.clamp(left / 60, 0, 1) * 244
	if s ~= last then
		last = s
		number.Text = tostring(s)
		number.TextColor3 = if s <= 15 then Look.CORAL else Look.INK
		nod.v += if s <= 15 then 22 else 8
		Move.sound("signs_tick", if s <= 15 then 0.7 else 0.25)
	end
end
-- the clock over the gate at Lou's: a tin sign on two chains, only for the last 30 s
local gate: Frame? = nil
local gateText: TextLabel? = nil
local gateK = Move.spring(-1, 11, 0.6)
function Storm.gate(left: number?)
	if left and not gate then
		local f = Set.frame(root.Parent :: Instance, "Gate", 420, 96, 0, 0, 4)
		Move.scale(f, 1)
		Set.nine(f, "tin", 210, 50, 420, 78, 18, 1)
		gateText = Set.text(f, "", 36, Look.INK, 210, 47, 380, 46, { z = 2 })
		gate = f
	end
	if gateText and left then
		gateText.Text = Words.get("ui_break_clock", { n = left })
	end
	gateK.to = if left then 0 else -1
end
local function stepGate(dt: number)
	local f = gate
	if not f then
		return
	end
	local k = gateK:step(dt)
	f.Visible = k > -0.97
	local by = Set.fit(420, 96)
	local s = f:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = by
	end
	f.Position = UDim2.new(0.5, 0, 0, (64 + k * 140) * by)
end
function Storm.step(dt: number)
	stepGate(dt)
	local k = y:step(dt)
	if not on and k < -0.98 then
		root.Visible = false
		Storm.half, Storm.low = 0, 0
		return
	end
	root.Visible = true
	clock += dt
	since += dt
	local small = Set.small()
	local f = Set.fit(620, 420, if small then 0.42 else 0) * (if small then 1 else 0.82)
	size.Scale = f
	Storm.half, Storm.low = 222 * f, (352 + k * 480) * f
	root.Position = UDim2.new(0.5, 0, 0, (210 + 8 + k * 480) * f)
	local calm = Move.calm()
	root.Rotation = if calm then 0 else math.sin(clock * 1.7) * 1.4 + math.noise(clock * 5, 1.5, 0.5) * 1.2
	needle.Rotation = at:step(dt) + nod:step(dt) * 0.6 + (if calm then 0 else math.sin(clock * 23) * 0.8)
	-- the name of the thing first, then only the number
	local a = math.clamp((since - 3.4) / 0.25, 0, 1)
	wordText.Text = Words.get("hud_in_storm")
	word.Position = UDim2.fromOffset(140, 288 - a * 60)
	word.Visible = a < 1
	row.Position = UDim2.fromOffset(140, 352 - a * 44)
	for _, l in lamps do
		l.size.Scale = l.k:step(dt)
		l.k.to = 0.9
	end
end

return Storm
