--!strict
--!native
-- Painted fire and smoke. Flipbooks are drawn once at boot and shown on billboards, so flames glow, lick and
-- fade at the tips, and blasts burn from a white core to coloured smoke that tears apart.
local Paint = require(script.Parent.Kit.Paint)

local Blaze = {}
local sin, cos, pi, clamp, max, abs, sqrt = math.sin, math.cos, math.pi, math.clamp, math.max, math.abs, math.sqrt

local COLS, FRAMES = 4, 8
type Sheet = { image: Content?, w: number, h: number }
local flame: Sheet = { image = nil, w = 96, h = 144 }
local cloud: Sheet = { image = nil, w = 160, h = 160 }
local heart: Sheet = { image = nil, w = 80, h = 80 }
local burst: Sheet = { image = nil, w = 192, h = 192 }

export type Sprite = { at: Attachment, gui: BillboardGui, body: ImageLabel, core: ImageLabel, turn: number }
local holder: Part
local free: { Sprite } = {}

local function step(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function sheet(s: Sheet, fn: (number, number, number) -> (number, number, number, number), frames: number?)
	local n = frames or FRAMES
	local cols = math.min(n, COLS)
	s.image = Paint.image(s.w * cols, s.h * math.ceil(n / cols), function(px, py)
		local col, row = px // s.w, py // s.h
		return fn((px - col * s.w) / s.w * 2 - 1, 1 - (py - row * s.h) / s.h, (row * cols + col) / n)
	end)
end

local function frame(label: ImageLabel, s: Sheet, index: number)
	label.ImageRectOffset = Vector2.new(index % COLS * s.w, index // COLS * s.h)
end

function Blaze.build()
	holder = Instance.new("Part")
	holder.Name = "Blaze"
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = CFrame.identity
	holder.Parent = workspace

	-- x runs -1..1, y runs 0 at the foot to 1 at the top, t loops once over the sheet.
	sheet(flame, function(x, y, t)
		local w = t * 2 * pi
		local function lick(cx: number, wide: number, tall: number, phase: number): number
			local v = y / tall
			if v > 1 then
				return -1
			end
			local bend = (sin(v * 4.6 - w + phase) * 0.2 + sin(v * 8.5 - w * 2 + phase) * 0.07) * v
			local half = wide * (0.62 + 0.55 * sin(clamp(v * 1.9 + 0.35, 0, 1.57))) * (1 - v ^ 1.5) ^ 0.85
			return half - abs(x - cx * (1 - v * 0.35) - bend)
		end
		local d = lick(0, 0.4, 0.86 + sin(w) * 0.07, 0)
		d = max(d, lick(-0.36, 0.24, 0.56 + sin(w + 2) * 0.1, 2), lick(0.38, 0.23, 0.5 + sin(w + 4) * 0.1, 4))
		-- A torn-off lick climbs away above the flame.
		local ey = 0.7 + t * 0.32
		local er = 0.13 * (1 - t)
		d = max(d, er - sqrt((x - sin(t * 6) * 0.12) ^ 2 + ((y - ey) * 1.1) ^ 2))
		local foot = step(0, 0.1, y)
		local edge = step(-0.015, 0.035, d)
		local halo = step(-0.32, 0.05, d) * 0.26 * (1 - y * 0.6)
		local hot = clamp(d * 3.4 - y * 0.75 + 0.18, 0, 1)
		local r, g, b = 1, 0.3 + 0.32 * step(0.0, 0.22, hot), 0.1
		if hot > 0.3 then
			local k = step(0.3, 0.42, hot)
			g, b = g + (0.8 - g) * k, b + (0.22 - b) * k
		end
		if hot > 0.62 then
			local k = step(0.62, 0.76, hot)
			g, b = g + (0.97 - g) * k, b + (0.74 - b) * k
		end
		local a = edge * (1 - 0.72 * step(0.45, 1, y))
		return r, g, b, max(a, halo) * foot
	end)

	local lobes: { { x: number, y: number, r: number } } = { { x = 0, y = 0, r = 0.52 } }
	for i = 1, 9 do
		local a = i / 9 * 2 * pi
		table.insert(lobes, {
			x = cos(a) * (0.44 + (i * 0.618 % 1) * 0.12),
			y = sin(a) * (0.44 + (i * 0.382 % 1) * 0.12),
			r = 0.26 + (i * 0.77 % 1) * 0.12,
		})
	end
	-- Smoke, lit from above on the left, torn open from the middle as it ages.
	sheet(cloud, function(x, yy, t)
		local y = yy * 2 - 1
		local best, bx, by = -1, 0, 0
		for _, l in lobes do
			local dx, dy = x - l.x * (1 + t * 0.12), y - l.y * (1 + t * 0.12)
			local rr = l.r * (1 - t * 0.3)
			local h = rr * rr - dx * dx - dy * dy
			if h > 0 then
				local z = sqrt(h) + (0.55 - sqrt(l.x * l.x + l.y * l.y)) * 0.5
				if z > best then
					best, bx, by = z, dx / rr, dy / rr
				end
			end
		end
		if best < 0 then
			return 1, 1, 1, 0
		end
		local n = Paint.fbm(x * 2.6 + 7, y * 2.6 + t * 1.2, 21, 3)
		local lit = by * 0.75 - bx * 0.45 + n * 0.35
		local tone = 0.62 + 0.2 * step(-0.34, -0.24, lit) + 0.18 * step(0.2, 0.32, lit)
		local a = 1
		if t > 0.2 then
			a = step(-0.05, 0.05, n + 0.62 - t * 1.25 + (x * x + y * y) * 0.12)
		end
		return tone, tone, tone + (1 - tone) * 0.16, a
	end)
	-- The burning heart inside a young cloud.
	sheet(heart, function(x, yy, t)
		local y = yy * 2 - 1
		local n = Paint.fbm(x * 2.2, y * 2.2 - t * 2, 5, 3)
		local d = 0.72 - t * 0.55 - sqrt(x * x + y * y) + n * 0.45
		return 1, 1, 0.92, step(0, 0.16, d)
	end)
	-- The first two frames of any blast: a thrown star of light.
	sheet(burst, function(x, yy)
		local y = yy * 2 - 1
		local r, a = sqrt(x * x + y * y), math.atan2(y, x)
		local spoke = 0.3 + 0.62 * abs(cos(a * 4 + 0.4)) ^ 9 + 0.34 * abs(cos(a * 7 + 1.3)) ^ 12
		return 1, 1, 1, max(step(0, 0.09, spoke - r), clamp(1 - r * 1.05, 0, 1) ^ 2 * 0.8)
	end, 1)
end

local function label(gui: BillboardGui, z: number): ImageLabel
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.AnchorPoint = Vector2.one / 2
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.ZIndex = z
	l.Parent = gui
	return l
end

local function make(): Sprite
	local at = Instance.new("Attachment")
	at.Parent = holder
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	gui.ClipsDescendants = false
	gui.Adornee = at
	gui.Parent = at
	return { at = at, gui = gui, body = label(gui, 1), core = label(gui, 2), turn = 0 }
end
local function take(): Sprite
	local s: Sprite = table.remove(free) or make()
	s.turn = math.random() * 360
	s.gui.Enabled = true
	return s
end

function Blaze.give(s: Sprite)
	s.gui.Enabled = false
	table.insert(free, s)
end

function Blaze.cloud(): Sprite
	local s = take()
	s.body.ImageContent = cloud.image or Content.none
	s.body.ImageRectSize = Vector2.new(cloud.w, cloud.h)
	s.core.ImageContent = heart.image or Content.none
	s.core.ImageRectSize = Vector2.new(heart.w, heart.h)
	s.core.Visible = true
	s.gui.SizeOffset = Vector2.zero
	s.turn = (s.turn - 180) * 0.2
	return s
end

-- One moment in a cloud's life: `age` 0 is a white-hot ball, 1 is the last rags of smoke.
function Blaze.poseCloud(s: Sprite, at: Vector3, r: number, age: number, body: Color3, core: Color3, heat: number)
	s.at.WorldPosition = at
	s.gui.Size = UDim2.fromScale(r * 2.3, r * 2.3)
	local f = math.min(FRAMES - 1, math.floor(age * FRAMES))
	frame(s.body, cloud, f)
	s.body.ImageColor3 = body
	s.body.Rotation = s.turn + age * 14
	s.body.ImageTransparency = clamp((age - 0.75) * 2.6, 0, 1)
	s.core.Visible = heat > 0.02
	if heat > 0.02 then
		frame(s.core, heart, math.min(FRAMES - 1, math.floor((1 - heat) * FRAMES)))
		s.core.ImageColor3 = core
		s.core.Rotation = -s.turn * 2
		s.core.Size = UDim2.fromScale(0.94, 0.94)
	end
	s.gui.Brightness = 1 + heat * 1.4
end

function Blaze.burst(): Sprite
	local s = take()
	s.body.ImageContent = burst.image or Content.none
	s.body.ImageRectSize = Vector2.zero
	s.body.ImageRectOffset = Vector2.zero
	s.core.Visible = false
	s.gui.SizeOffset = Vector2.zero
	return s
end
function Blaze.poseBurst(s: Sprite, at: Vector3, r: number, color: Color3, alpha: number)
	s.at.WorldPosition = at
	s.gui.Size = UDim2.fromScale(r * 2, r * 2)
	s.gui.Brightness = 2.6
	s.body.ImageColor3 = color
	s.body.Rotation = s.turn
	s.body.ImageTransparency = 1 - alpha
end

function Blaze.flame(): Sprite
	local s = take()
	s.body.ImageContent = flame.image or Content.none
	s.body.ImageRectSize = Vector2.new(flame.w, flame.h)
	s.body.ImageColor3 = Color3.new(1, 1, 1)
	s.body.Rotation = 0
	s.body.ImageTransparency = 0
	s.core.Visible = false
	s.gui.SizeOffset = Vector2.new(0, 0.47)
	s.gui.Brightness = 1.7
	return s
end
-- `t` is time in seconds with a per-flame offset; the flame stands on `at`.
function Blaze.poseFlame(s: Sprite, at: Vector3, tall: number, t: number)
	s.at.WorldPosition = at
	local f = 1 + sin(t * 9) * 0.07 + sin(t * 15.7) * 0.05
	s.gui.Size = UDim2.fromScale(tall * 0.74 * (2 - f), tall * f)
	frame(s.body, flame, math.floor(t * 13) % FRAMES)
end

return Blaze
