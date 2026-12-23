--!strict
--[[ Machine: the conductor's ticket machine: your money, and what the long ticket comes out of. It hangs from the upper edge.
  Machine.show(where?)       "corner", "middle" or nil (goes up out of sight)
  Machine.set(n, roll?)      the number on the wheels. roll = it turns there
  Machine.take(from, pay, odds?)   a paid ticket flies from a point on the screen into the machine, then the number turns
  Machine.jolt(k), Machine.crank(turns, seconds)
  Machine.frame              for the printer: units, the mouth is at Machine.MOUTH ]]
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Machine = {}
Machine.MOUTH = 150 -- units below its top
local WIDE, TALL = 642, 184
local WHEELS = 5
local CORNER = 0.52 -- size in the corner

local root: Frame
local size: UIScale
local crank: ImageLabel
local wheels: { { strip: Frame, at: Move.Spring } } = {}
local pos = { x = Move.spring(0, 13, 0.85), y = Move.spring(-1.3, 13, 0.75), s = Move.spring(CORNER, 13, 0.9) }
local where: string? = nil
local value, goal = 0, 0
local spin = Move.spring(0, 7, 0.75)
local kick = Move.spring(0, 34, 0.32)
local awake = false
local layer: Instance

local function wake()
	if awake then
		return
	end
	awake = true
	Move.run(function(dt)
		local f = Move.fitted
		local x, y, s = pos.x:step(dt), pos.y:step(dt), pos.s:step(dt)
		spin:step(dt)
		kick:step(dt)
		root.Visible = y > -1.25
		size.Scale = s * f
		-- x: 0 = right corner, 1 = middle. y: in its own heights, 0 = hangs right under the edge
		local cam = workspace.CurrentCamera
		local w = if cam then cam.ViewportSize.X else 1600
		local right = w - (WIDE / 2 - 14) * s * f
		root.Position = UDim2.fromOffset(right + (w / 2 - right) * x, (y * TALL * s + kick.x * 5) * f)
		crank.Rotation = spin.x * 360
		local rest = Move.rests(pos.x)
			and Move.rests(pos.y)
			and Move.rests(pos.s)
			and Move.rests(kick)
			and Move.rests(spin)
		-- the number wheels: the last one runs, each other waits until it is pushed
		if value ~= goal then
			local step = math.max(12, math.abs(goal - value) * 5) * dt
			value = if goal > value then math.min(goal, value + step) else math.max(goal, value - step)
			rest = false
		end
		for i, wheel in wheels do
			local place = 10 ^ (i - 1)
			local v = value / place
			local whole = math.floor(v)
			local part = if i == 1 then v - whole else math.clamp((v - whole) * place - (place - 1), 0, 1)
			local d = whole % 10 + part
			wheel.strip.Position = UDim2.fromOffset(0, 8 - d * 48)
		end
		if rest then
			awake = false
			return false
		end
		return true
	end)
end
Machine.wake = wake

function Machine.build(parent: Instance)
	layer = parent
	root = Instance.new("Frame")
	root.Name = "Machine"
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Size = UDim2.fromOffset(WIDE, TALL)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.ZIndex = 8
	root.Parent = parent
	size = Move.scale(root, CORNER)
	crank = Goods.image(root, "crank", WIDE - 34, 74)
	crank.ZIndex = 1
	local body = Goods.image(root, "machine", WIDE / 2, TALL / 2)
	body.ZIndex = 2
	local window = Instance.new("Frame")
	window.Name = "Wheels"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromOffset(WIDE / 2, 78)
	window.Size = UDim2.fromOffset(212, 58)
	window.BackgroundTransparency = 1
	window.ClipsDescendants = true
	window.ZIndex = 3
	window.Parent = root
	for i = 1, WHEELS do
		local hole = Instance.new("Frame")
		hole.Name = "Wheel" .. i
		hole.Size = UDim2.fromOffset(38, 64)
		hole.Position = UDim2.fromOffset(212 - 6 - i * 40, -3)
		hole.BackgroundColor3 = Color3.fromHex(if i == 1 then "B8402F" else "2A2333")
		hole.BorderSizePixel = 0
		hole.ClipsDescendants = true
		hole.Parent = window
		local strip = Instance.new("Frame")
		strip.Name = "Strip"
		strip.BackgroundTransparency = 1
		strip.Size = UDim2.fromScale(1, 1)
		strip.Parent = hole
		for d = 0, 10 do
			local l = Instance.new("TextLabel")
			l.Name = tostring(d)
			l.BackgroundTransparency = 1
			l.Size = UDim2.fromOffset(38, 48)
			l.Position = UDim2.fromOffset(0, d * 48 + 2)
			l.FontFace = Look.BIG
			l.TextSize = 46
			l.TextColor3 = Look.CREAM
			l.Text = tostring(d % 10)
			l.Parent = strip
		end
		local shade = Goods.image(hole, "drum", 19, 32, Vector2.new(38, 64))
		shade.ZIndex = 3
		table.insert(wheels, { strip = strip, at = Move.spring(0, 10, 1) })
	end
	Machine.frame = root
	wake()
end
Machine.frame = nil :: Frame?

function Machine.show(to: string?)
	if to == where then
		return
	end
	if to and not where then
		-- comes down where it is needed, not across the screen
		pos.x.x = if to == "middle" then 1 else 0
		pos.s.x = if to == "middle" then 1 else CORNER
	end
	where = to
	if to then
		pos.x.to = if to == "middle" then 1 else 0
		pos.s.to = if to == "middle" then 1 else CORNER
		pos.y.to = 0
		Move.sound("ui_machine")
	else
		pos.y.to = -1.3
	end
	wake()
end
-- it hangs where it should
function Machine.ready(): boolean
	return math.abs(pos.x.to - pos.x.x) < 0.02 and math.abs(pos.y.to - pos.y.x) < 0.04
end
function Machine.where(): string?
	return where
end
-- on a phone only its mouth is seen at the top, there is no room for more. k = pixels for a unit, seen = units of it
function Machine.small(k: number, seen: number)
	pos.s.to = k / Move.fitted
	pos.y.to = -(Machine.MOUTH - seen) / TALL
	wake()
end
function Machine.set(n: number, roll: boolean?)
	goal = n
	if not roll then
		value = n
	end
	wake()
end
function Machine.jolt(k: number)
	if not Move.calm() then
		kick.v += 26 * k
	end
	wake()
end
function Machine.crank(turns: number)
	spin.to += turns
	wake()
end
-- where the mouth is on the screen, in pixels
function Machine.mouth(): Vector2
	return Vector2.new(root.Position.X.Offset, root.Position.Y.Offset + Machine.MOUTH * size.Scale)
end

local function smoothstep(k: number): number
	return k * k * (3 - 2 * k)
end
-- a paid ticket: out of the hand at the door, a bow through the air, into the mouth
function Machine.take(from: Vector2, pay: number, odds: number?)
	local gold = odds ~= nil
	local name = if gold then "pay_gold" else "pay"
	local z = Goods.size[name] or Vector2.new(156, 92)
	local t = Instance.new("Frame")
	t.Name = "Paid"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromOffset(z.X, z.Y)
	t.BackgroundTransparency = 1
	t.ZIndex = 7
	t.Parent = layer
	local paper = Goods.image(t, name, z.X / 2, z.Y / 2)
	paper.ZIndex = 1
	local function word(text: string, big: number, x: number, w: number, y: number): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w, big)
		l.FontFace = Look.BIG
		l.TextSize = big
		l.TextColor3 = if gold then Color3.fromHex("5A2C14") else Look.INK
		l.Text = text
		l.ZIndex = 3
		l.Parent = t
		return l
	end
	if gold then
		word(tostring(pay), 34, z.X / 2, 110, 30)
		word("1 in " .. tostring(odds), 24, z.X / 2, 110, 57)
	else
		word(tostring(pay), 38, z.X / 2 - 14, 80, z.Y / 2 - 3)
		local c = Goods.image(t, "coin", z.X / 2 + 26, z.Y / 2 - 3, Vector2.new(34, 35))
		c.ZIndex = 3
	end
	local scale = Move.scale(t, 0.2)
	local age = 0
	-- out of the hand (0.3), held up so that you can read it, then in (0.45)
	local hold = if gold then 1.25 else 0.5
	local flight = 0.45
	local start = Vector2.new(from.X, from.Y)
	local up = Vector2.new(from.X, from.Y - 70 * Move.fitted)
	local tilt = (pay * 37 % 11) - 5
	Move.sound(if gold then "ui_gold" else "ui_paid")
	Move.run(function(dt)
		age += dt
		local f = Move.fitted
		if age < 0.3 + hold then
			local k = math.min(1, age / 0.3)
			local o = 1 - (1 - k) ^ 3
			local over = 1 + math.sin(k * math.pi) * 0.16
			local p = start:Lerp(up, o)
			t.Position = UDim2.fromOffset(p.X, p.Y + math.sin(age * 5) * 2 * f)
			t.Rotation = tilt * o + math.sin(age * 3.4) * 1.6
			scale.Scale = f * (if gold then 1.35 else 1.1) * (0.25 + 0.75 * o) * over
			return true
		end
		local k = math.min(1, (age - 0.3 - hold) / flight)
		local e = k * k * (3 - 2 * k)
		local mouth = Machine.mouth() + Vector2.new(0, 4 * f)
		-- a bow: first to the side, then up into the mouth
		local mid = Vector2.new((up.X + mouth.X) / 2 + 60 * f, math.max(up.Y, mouth.Y) + 90 * f)
		local a, b = up:Lerp(mid, e), mid:Lerp(mouth, e)
		local p = a:Lerp(b, e)
		t.Position = UDim2.fromOffset(p.X, p.Y)
		t.Rotation = tilt + (90 - tilt) * smoothstep(k)
		scale.Scale = f * ((if gold then 1.35 else 1.1) * (1 - e) + 0.55 * e)
		if k >= 1 then
			t:Destroy()
			Machine.set(goal + pay, true)
			Machine.jolt(0.8)
			Machine.crank(0.5)
			Move.sound("ui_count")
			return false
		end
		return true
	end)
end

return Machine
