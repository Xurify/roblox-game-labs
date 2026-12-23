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
local cloud: Sheet = { image = nil, w = 144, h = 144 }
local burst: Sheet = { image = nil, w = 192, h = 192 }

export type Sprite = { at: Attachment, gui: BillboardGui, body: ImageLabel, turn: number }
local holder: Part
local free: { Sprite } = {}

type Ramp = { key: Color3, shade: Color3, mid: Color3, light: Color3, glow: Color3, sheet: Sheet? }
local function ramp(key: string, shade: string, mid: string, light: string, glow: string): Ramp
	local hex = Color3.fromHex
	return { key = hex(key), shade = hex(shade), mid = hex(mid), light = hex(light), glow = hex(glow), sheet = nil }
end
local RAMPS: { Ramp } = {
	ramp("FF7A34", "D63A3E", "FF7B2C", "FFB83E", "FFF6CE"), -- fire
	ramp("96E846", "178C6C", "62CE3A", "C8F25C", "FDFFDA"), -- poison
	ramp("8FE3FF", "4C8FE6", "8ADCFF", "DDF8FF", "FFFFFF"), -- frost
	ramp("FFE066", "8B55DC", "FFC93A", "FFEC8C", "FFFFFF"), -- storm
	ramp("BEF6E2", "4DBBB0", "B4F2DC", "EDFFF8", "FFFFFF"), -- wind
	ramp("C99A6B", "96604E", "D8AB78", "F4DBAE", "FFF6E0"), -- stone
	ramp("F4F6FA", "9DB9E2", "E4EEF9", "FFFFFF", "FFFFFF"), -- steam
	ramp("E5438A", "8E2C8C", "EE4C92", "FF9CB8", "FFF0E4"), -- bougainvillea
}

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

local function label(gui: BillboardGui): ImageLabel
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.AnchorPoint = Vector2.one / 2
	l.Position = UDim2.fromScale(0.5, 0.5)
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
	return { at = at, gui = gui, body = label(gui), turn = 0 }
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

	-- Clouds are modelled once as light, heat and cover, then graded through one ramp per element, so shadows
	-- shift hue instead of going brown and the seams between lumps glow while the blast is young.
	local W, H = cloud.w * COLS, cloud.h * 2
	local lightOf, heatOf, coverOf = table.create(W * H, 0), table.create(W * H, 0), table.create(W * H, 0)
	local lobes: { { x: number, y: number, r: number } } = { { x = 0, y = 0.02, r = 0.5 } }
	for i = 1, 15 do
		local a = i * 2.39996
		local far = 0.2 + 0.4 * sqrt(i / 15)
		table.insert(lobes, { x = cos(a) * far, y = sin(a) * far, r = 0.17 + (i * 0.754877 % 1) * 0.17 })
	end
	local function field(x: number, yy: number, t: number): (number, number, number)
		local y = yy * 2 - 1
		local wx = x + Paint.fbm(x * 3 + 3, y * 3 - t, 9, 2) * 0.1
		local wy = y + Paint.fbm(x * 3 - 5, y * 3 - t, 14, 2) * 0.1
		local best, next, bx, by, cover = -1, -1, 0, 0, 0
		for _, l in lobes do
			local dx, dy = wx - l.x * (1 + t * 0.2), wy - l.y * (1 + t * 0.2)
			local rr = l.r * (1.04 - t * 0.34)
			local h = 1 - (dx * dx + dy * dy) / (rr * rr)
			if h > 0 then
				local z = sqrt(h) * rr + (0.62 - sqrt(l.x * l.x + l.y * l.y)) * 0.55
				cover = max(cover, h)
				if z > best then
					next = best
					best, bx, by = z, dx / rr, dy / rr
				elseif z > next then
					next = z
				end
			end
		end
		local light, heat, a = 0, 0, 0
		if best > 0 then
			local n = Paint.fbm(x * 3.4 + 7, y * 3.4 + t * 1.2, 21, 3)
			light = clamp(0.5 + (by * 0.62 - bx * 0.34) * 0.62 + n * 0.16 + y * 0.14, 0, 1)
			local seam = 1 - step(0, 0.16, best - next)
			local mid = 1 - sqrt(x * x + y * y)
			heat = clamp(mid * 1.25 + seam * 0.4 + n * 0.5 + 0.12 - t * 2, 0, 1)
			a = step(0, 0.16, cover)
			if t > 0.3 then
				a *= step(-0.05, 0.08, n + 0.7 - t * 1.3 + mid * 0.1)
			end
		end
		return light, heat, a
	end
	local first = true
	for _, grade in RAMPS do
		local s: Sheet = { image = nil, w = cloud.w, h = cloud.h }
		local fresh = first
		first = false
		s.image = Paint.image(W, H, function(px, py)
			local id = py * W + px + 1
			if fresh then
				local col, row = px // s.w, py // s.h
				lightOf[id], heatOf[id], coverOf[id] =
					field((px - col * s.w) / s.w * 2 - 1, 1 - (py - row * s.h) / s.h, (row * COLS + col) / FRAMES)
			end
			local a = coverOf[id]
			if a <= 0 then
				local m = grade.mid
				return m.R, m.G, m.B, 0
			end
			local l, h = lightOf[id], heatOf[id]
			-- Three painted bands with narrow soft joins.
			local k1, k2 = step(0.3, 0.42, l), step(0.62, 0.72, l)
			local c = grade.shade:Lerp(grade.mid, k1):Lerp(grade.light, k2)
			if h > 0 then
				c = c:Lerp(grade.light, step(0, 0.3, h)):Lerp(grade.glow, step(0.34, 0.6, h))
			end
			return c.R, c.G, c.B, a
		end)
		grade.sheet = s
	end
	-- The first two frames of any blast: a thrown star of light.
	sheet(burst, function(x, yy)
		local y = yy * 2 - 1
		local r, a = sqrt(x * x + y * y), math.atan2(y, x)
		local spoke = 0.3 + 0.62 * abs(cos(a * 4 + 0.4)) ^ 9 + 0.34 * abs(cos(a * 7 + 1.3)) ^ 12
		return 1, 1, 1, max(step(0, 0.09, spoke - r), clamp(1 - r * 1.05, 0, 1) ^ 2 * 0.8)
	end, 1)
	for _ = 1, 10 do
		local s = make()
		s.gui.Enabled = false
		table.insert(free, s)
	end
end

local function take(): Sprite
	local s: Sprite = table.remove(free) or make()
	s.turn = math.random() * 360
	s.gui.Enabled = true
	return s
end

local MAX_FREE = 48
function Blaze.give(s: Sprite)
	s.gui.Enabled = false
	if #free >= MAX_FREE then
		s.at:Destroy()
		return
	end
	table.insert(free, s)
end

-- The ramp closest to a colour.
local function rampFor(c: Color3): Ramp
	local best, bestD = RAMPS[1], math.huge
	for _, r in RAMPS do
		local d = (r.key.R - c.R) ^ 2 + (r.key.G - c.G) ^ 2 + (r.key.B - c.B) ^ 2
		if d < bestD then
			best, bestD = r, d
		end
	end
	return best
end

function Blaze.cloud(color: Color3): Sprite
	local s = take()
	local sh = rampFor(color).sheet
	s.body.ImageContent = if sh and sh.image then sh.image else Content.none
	s.body.ImageRectSize = Vector2.new(cloud.w, cloud.h)
	s.body.ImageColor3 = Color3.new(1, 1, 1)
	s.body.Visible = true
	s.gui.SizeOffset = Vector2.zero
	s.turn = (s.turn - 180) * 0.2
	return s
end

-- One moment in a cloud's life: `age` 0 is a white-hot ball, 1 is the last rags of smoke.
function Blaze.poseCloud(s: Sprite, at: Vector3, r: number, age: number, veil: number?)
	s.at.WorldPosition = at
	s.gui.Size = UDim2.fromScale(r * 2.3, r * 2.3)
	frame(s.body, cloud, math.min(FRAMES - 1, math.floor(age * FRAMES)))
	s.body.Rotation = s.turn + age * 14
	s.body.ImageTransparency = math.max(veil or 0, clamp((age - 0.7) * 2.4, 0, 1))
	s.gui.Brightness = 1 + clamp(0.3 - age, 0, 0.3)
end

function Blaze.burst(): Sprite
	local s = take()
	s.body.ImageContent = burst.image or Content.none
	s.body.ImageRectSize = Vector2.zero
	s.body.ImageRectOffset = Vector2.zero
	s.gui.SizeOffset = Vector2.zero
	return s
end
function Blaze.poseBurst(s: Sprite, at: Vector3, r: number, color: Color3, alpha: number)
	s.at.WorldPosition = at
	s.gui.Size = UDim2.fromScale(r * 2, r * 2)
	s.gui.Brightness = 1.6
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
