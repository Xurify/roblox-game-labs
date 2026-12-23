--!strict
--!native
--[[ The sewing box: cloth, woven labels, buttons with four holes, thread, pins, tape. Painted pixel by pixel, once, then baked,
so a finished picture costs nothing but its own memory. Pictures are painted at twice their size in the layout.
  Sew.paint(w, h, fn) -> Content?       fn(x, y) -> r, g, b, a (0..1). Yields.
  Sew.cloth(kind, x, y) -> k            brightness of a weave at a pixel: "linen", "satin", "felt"
  Sew.label(o) Sew.button(o) Sew.strap(o) ...      each returns { image, slice?, pad }
  Sew.on(imageLabel, piece)             puts it on
Light always comes from the upper left; every piece throws its shadow down and to the right. ]]
local AssetService = game:GetService("AssetService")

local Sew = {}
Sew.slice = 0.05 -- seconds of painting in one frame; small once somebody plays

export type Pixel = (x: number, y: number) -> (number, number, number, number)
export type Piece = { image: Content?, w: number, h: number, slice: Rect?, pad: number }
export type RGB = { number }

local floor, abs, max, min, sqrt, sin, cos, clamp, noise =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.cos, math.clamp, math.noise

-- One palette for everything. Cream and night blue are the bedding, red is the marking thread, honey is lamplight.
Sew.cream = Color3.fromRGB(246, 235, 212)
Sew.night = Color3.fromRGB(35, 36, 74)
Sew.red = Color3.fromRGB(196, 58, 52)
Sew.honey = Color3.fromRGB(255, 200, 104)
Sew.blue = Color3.fromRGB(94, 124, 190)

local function edge(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Sew.edge = edge
local function hash(a: number, b: number): number
	local s = sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floor(s)
end
Sew.hash = hash
-- distance to a rounded box, below 0 inside
local function box(x: number, y: number, hx: number, hy: number, r: number): number
	local dx, dy = abs(x) - hx + r, abs(y) - hy + r
	local ox, oy = max(dx, 0), max(dy, 0)
	return sqrt(ox * ox + oy * oy) + min(max(dx, dy), 0) - r
end
Sew.box = box
-- distance to a line from a to b
local function line(x: number, y: number, ax: number, ay: number, bx: number, by: number): number
	local dx, dy = bx - ax, by - ay
	local k = clamp(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
	local ex, ey = x - ax - dx * k, y - ay - dy * k
	return sqrt(ex * ex + ey * ey)
end
Sew.line = line

local clock = os.clock()
function Sew.rest()
	if os.clock() - clock > Sew.slice then
		task.wait()
		clock = os.clock()
	end
end

function Sew.paint(w: number, h: number, fn: Pixel): Content?
	w, h = floor(w), floor(h)
	local buf = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local r, g, b, a = fn(x + 0.5, y + 0.5)
			buffer.writeu32(
				buf,
				(y * w + x) * 4,
				floor(clamp(a, 0, 1) * 255) * 16777216
					+ floor(clamp(b, 0, 1) * 255) * 65536
					+ floor(clamp(g, 0, 1) * 255) * 256
					+ floor(clamp(r, 0, 1) * 255)
			)
		end
		Sew.rest()
	end
	local ok, result = pcall(function(): Content
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), buf)
		local status, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
		img:Destroy()
		assert(typeof(baked) == "Content", tostring(status))
		return baked
	end)
	if not ok then
		warn("[Sew] " .. tostring(result))
		return nil
	end
	return result
end

-- ---------------------------------------------------------------- weaves, as brightness around 1
function Sew.linen(x: number, y: number, s: number): number
	local u, v = x / s, y / s
	local iu, iv = floor(u), floor(v)
	local fu, fv = u - iu - 0.5, v - iv - 0.5
	local over = (iu + iv) % 2 == 0
	local across = if over then fu else fv
	local along = if over then fv else fu
	local thread = if over then hash(iu, 7) else hash(iv, 3)
	local slub = noise(if over then iu * 0.7 else u * 0.11, if over then v * 0.11 else iv * 0.7, 4.3)
	return 0.9 + 0.13 * (1 - 4 * across * across) - 0.12 * 4 * along * along * 0.5 + (thread - 0.5) * 0.09 + slub * 0.1
end
-- ribs run along x, so a label can be stretched that way without a smear
function Sew.ribs(y: number, s: number): number
	local v = y / s
	local f = v - floor(v) - 0.5
	return 0.95 + 0.1 * (1 - 5 * f * f) + (hash(floor(v), 5) - 0.5) * 0.04
end
function Sew.felt(x: number, y: number): number
	return 1
		+ noise(x * 0.09, y * 0.09, 1.7) * 0.07
		+ (hash(floor(x), floor(y)) - 0.5) * 0.07
		+ noise(x * 0.4, y * 0.13, 3) * 0.07
end

-- ---------------------------------------------------------------- a picture is made of layers
type Brush = {
	r: number,
	g: number,
	b: number,
	a: number,
}
local function over(c: Brush, r: number, g: number, b: number, a: number)
	if a <= 0 then
		return
	end
	local out = a + c.a * (1 - a)
	local k = a / out
	c.r += (r - c.r) * k
	c.g += (g - c.g) * k
	c.b += (b - c.b) * k
	c.a = out
end
Sew.over = over
-- a running stitch along x: 0 none, 1 thread; second value: its brightness
local function running(along: number, across: number, step: number, long: number, thick: number): (number, number)
	local f = (along / step) % 1 * step
	local q = sqrt(max(abs(f - step / 2) - (long - thick) / 2, 0) ^ 2 + across * across)
	local twist = 0.86 + 0.22 * cos((f * 0.9 + across * 1.2) * 1.9)
	return 1 - edge(thick / 2 - 0.6, thick / 2 + 0.6, q), twist * (1.05 - across / thick * 0.45)
end
Sew.running = running

function Sew.on(l: any, p: Piece)
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	if p.image then
		l.ImageContent = p.image
		if p.slice then
			l.ScaleType = Enum.ScaleType.Slice
			l.SliceCenter = p.slice
			l.SliceScale = 0.5
		else
			l.ScaleType = Enum.ScaleType.Stretch
		end
	end
end

local made: { [string]: Piece } = {}
local making: { [string]: boolean } = {}
-- paints a piece once, however often it is asked for
local function once(name: string, fn: () -> Piece): Piece
	while making[name] do
		task.wait()
	end
	local p = made[name]
	if not p then
		making[name] = true
		p = fn()
		made[name] = p
		making[name] = nil
	end
	return p
end
Sew.once = once

-- ---------------------------------------------------------------- pieces
-- A woven label: satin, a woven line above and below, both ends folded under and sewn down. Stretches sideways.
-- `tall`: height of the cloth in the layout
function Sew.label(name: string, tall: number, cloth: Color3, mark: Color3): Piece
	return once("label" .. name .. tall, function()
		local pad = 12
		local W, H = 176, (tall + pad * 2) * 2
		local hx, hy = W / 2 - pad * 2, tall
		local c: Brush = { r = 0, g = 0, b = 0, a = 0 }
		local dark = cloth:Lerp(Color3.new(0.12, 0.06, 0.1), 0.45)
		local image = Sew.paint(W, H, function(px, py)
			local x, y = px - W / 2, py - H / 2
			c.r, c.g, c.b, c.a = 0, 0, 0, 0
			over(c, 0.05, 0.03, 0.1, 0.42 * (1 - edge(-10, 13, box(x - 3, y - 8, hx, hy, 6))))
			over(c, 0.05, 0.03, 0.1, 0.4 * (1 - edge(-3, 5, box(x - 1, y - 3, hx, hy, 5))))
			-- its thickness, below and to the right
			local under = box(x - 0.6, y - 2.6, hx, hy, 5)
			over(c, dark.R, dark.G, dark.B, 1 - edge(-0.6, 0.6, under))
			local d = box(x, y, hx, hy, 5)
			local k = Sew.ribs(py, 3.4)
			-- the ends are folded over: a step, a little shade behind it
			local e = hx - abs(x)
			k *= 1 + 0.05 * edge(27, 25, e) - 0.16 * edge(26, 27, e) * (1 - edge(27, 35, e))
			k *= 1.04 - 0.09 * (y / hy) -- the light
			k *= 1 - 0.22 * (1 - edge(0, 5, -d))
			over(c, cloth.R * k, cloth.G * k, cloth.B * k, 1 - edge(-0.6, 0.6, d))
			if d < 0 then
				local m = hy - abs(y)
				local woven = edge(8, 9, m) * (1 - edge(12, 13, m)) + 0.8 * edge(16, 17, m) * (1 - edge(18, 19, m))
				over(c, mark.R * k, mark.G * k, mark.B * k, woven * edge(27, 28, e))
				local a, t = running(py - H / 2 + 7, e - 14, 15, 10, 4.4)
				over(c, 0.1, 0.05, 0.1, 0.35 * (running(py - H / 2 + 5, e - 13, 15, 11, 7)))
				over(c, mark.R * t, mark.G * t, mark.B * t, a)
			end
			return c.r, c.g, c.b, c.a
		end)
		return { image = image, w = W / 2, h = H / 2, slice = Rect.new(76, H / 2 - 1, W - 76, H / 2 + 1), pad = pad }
	end)
end

-- Threads that lie over woven letters, so that the letters belong to the cloth. Tiled.
function Sew.threads(): Piece
	return once("threads", function()
		local image = Sew.paint(16, 34, function(px, py)
			local v = py / 3.4
			local f = v - floor(v) - 0.5
			local iu = floor(px / 2)
			local dip = if (iu + floor(v)) % 2 == 0 then 0.12 else 0
			local k = f * f * 4
			return 0.1, 0.05, 0.12, 0.3 * k + dip * (1 - k)
		end)
		return { image = image, w = 8, h = 17, slice = nil, pad = 0 }
	end)
end

-- A button with four holes, sewn on with a cross of thread. `r`: half its width in the layout
function Sew.button(name: string, r: number, colour: Color3, thread: Color3): Piece
	return once("button" .. name .. r, function()
		local pad = 10
		local S = (r + pad) * 4
		local R = r * 2
		local c: Brush = { r = 0, g = 0, b = 0, a = 0 }
		local lx, ly = -0.55, -0.83
		local image = Sew.paint(S, S, function(px, py)
			local x, y = px - S / 2, py - S / 2 + 4
			c.r, c.g, c.b, c.a = 0, 0, 0, 0
			local sx, sy = x - 5, y - 12
			over(c, 0.04, 0.02, 0.08, 0.55 * (1 - edge(-R * 0.16, R * 0.17, sqrt(sx * sx + sy * sy) - R)))
			local side = sqrt((x - 1) ^ 2 + (y - 6) ^ 2) - R
			over(c, colour.R * 0.36, colour.G * 0.34, colour.B * 0.4, 1 - edge(-0.7, 0.7, side))
			local q = sqrt(x * x + y * y)
			local d = q - R
			if d < 1 then
				local nx, ny = x / max(q, 1e-3), y / max(q, 1e-3)
				local t = q / R
				-- a round rim, a groove, a shallow bowl
				local slope = 0
				if t > 0.76 then
					slope = (t - 0.88) / 0.12
				elseif t > 0.68 then
					slope = -1.1 * (1 - abs(t - 0.72) / 0.04 * 0.4)
				else
					slope = -0.32 * (t / 0.68)
				end
				local lit = (nx * lx + ny * ly) * slope
				local grain = noise(x * 0.02 + 3, y * 0.05, 2) * 0.1 + noise(x * 0.05, y * 0.11, 5) * 0.05
				local k = 0.86 + 0.42 * lit + grain
				local shine = max(0, lit) ^ 6 * 0.55
				if t > 0.76 then
					shine += edge(0.25, 0.9, nx * lx + ny * ly) * (1 - edge(0, 0.05, abs(t - 0.86))) * 0.5
				end
				over(c, colour.R * k + shine, colour.G * k + shine, colour.B * k + shine * 0.9, 1 - edge(-0.7, 0.7, d))
				-- holes, dark, lit at their lower right edge
				local hr, off = R * 0.115, R * 0.205
				local hx, hy = abs(x) - off, abs(y) - off
				local h = sqrt(hx * hx + hy * hy) - hr
				local hxs, hys = x - (if x > 0 then off else -off), y - (if y > 0 then off else -off)
				local rim = (hxs * lx + hys * ly) / hr
				over(c, colour.R * 0.5, colour.G * 0.45, colour.B * 0.5, (1 - edge(0, 4, h)) * 0.6)
				over(c, 1, 0.95, 0.9, (1 - edge(0.5, 3.5, abs(h - 1.5))) * edge(0.2, 0.9, -rim) * 0.5)
				over(c, 0.12, 0.06, 0.1, 1 - edge(-0.8, 0.8, h))
				-- thread: two strands each way, one pair on top
				for i = 1, 4 do
					local first = i <= 2
					local s = if i % 2 == 0 then 1 else -1
					local w = R * 0.052
					local ax, ay = -off, if first then -off else off
					local bx, by = off, if first then off else -off
					local ox, oy = s * w * 0.72, (if first then -s else s) * w * 0.72
					local dl = line(x, y, ax + ox, ay + oy, bx + ox, by + oy)
					local dsh = line(x - 2, y - 5, ax + ox, ay + oy, bx + ox, by + oy)
					over(c, 0.1, 0.04, 0.06, 0.4 * (1 - edge(w * 0.3, w * 1.5, dsh)))
					local along = (x + (if first then y else -y)) * 0.7
					local kk = 0.82 + 0.22 * cos(along * 1.05 + dl * 0.5) - (dl / w) ^ 2 * 0.25
					over(c, thread.R * kk, thread.G * kk, thread.B * kk, 1 - edge(w - 0.8, w + 0.6, dl))
				end
			end
			return c.r, c.g, c.b, c.a
		end)
		return { image = image, w = S / 2, h = S / 2, slice = nil, pad = pad }
	end)
end

export type Strap = {
	w: number,
	h: number,
	cloth: Color3,
	stripe: Color3?,
	thread: Color3,
	hole: Vector2?,
	round: number?,
}
-- A strap or patch of strong cloth: turned edges, a line of stitches all round, a buttonhole if wanted.
function Sew.strap(name: string, o: Strap): Piece
	return once("strap" .. name, function()
		local pad = 14
		local W, H = (o.w + pad * 2) * 2, (o.h + pad * 2) * 2
		local hx, hy, rad = o.w, o.h, (o.round or 9) * 2
		local cl, th, st = o.cloth, o.thread, o.stripe
		local c: Brush = { r = 0, g = 0, b = 0, a = 0 }
		local image = Sew.paint(W, H, function(px, py)
			local x, y = px - W / 2, py - H / 2
			c.r, c.g, c.b, c.a = 0, 0, 0, 0
			-- cloth is never quite straight
			local wob = noise(px * 0.012, py * 0.02, 6.1) * 3
			local d = box(x, y, hx, hy, rad) + wob
			over(c, 0.04, 0.03, 0.09, 0.45 * (1 - edge(-14, 17, box(x - 4, y - 11, hx, hy, rad) + wob)))
			over(c, 0.04, 0.03, 0.09, 0.45 * (1 - edge(-4, 6, box(x - 2, y - 4, hx, hy, rad) + wob)))
			over(c, cl.R * 0.45, cl.G * 0.42, cl.B * 0.5, 1 - edge(-0.7, 0.7, box(x - 1, y - 4, hx, hy, rad) + wob))
			if d < 1 then
				local k = Sew.linen(px, py, 3)
				local r, g, b = cl.R, cl.G, cl.B
				if st then
					local s = (y / 13) % 1
					local m = edge(0.3, 0.36, s) * (1 - edge(0.62, 0.68, s))
					r += (st.R - r) * m
					g += (st.G - g) * m
					b += (st.B - b) * m
				end
				-- puffed up inside, pressed down along the seam
				local m = -d
				local seam = 17
				k *= 0.74 + 0.3 * edge(0, 7, m) - 0.2 * (1 - edge(0, 9, abs(m - seam)))
				k *= 1.07 - 0.13 * (y / hy) + noise(px * 0.008, py * 0.012, 2.2) * 0.12
				local rim = (1 - edge(0, 6, m)) * edge(0.2, 1, -(y / hy) * 0.8 - (x / hx) * 0.4)
				over(c, r * k + rim * 0.12, g * k + rim * 0.12, b * k + rim * 0.1, 1 - edge(-0.7, 0.7, d))
				-- stitches all round: along x on the long sides, along y on the short ones
				local long = hy - abs(y) < hx - abs(x)
				local along = if long then px else py
				local across = (m - seam) * (if (long and y > 0) or (not long and x > 0) then -1 else 1)
				local sa = running(along - 2, across - 2, 21, 15, 8)
				over(c, 0.03, 0.02, 0.06, sa * 0.4)
				local a, t = running(along, across, 21, 14.5, 5)
				over(c, th.R * t, th.G * t, th.B * t, a)
				local hole = o.hole
				if hole then
					local qx, qy = x - hole.X * 2, y - hole.Y * 2
					local q = line(qx, qy, -28, 0, 28, 0)
					local teeth = 0.8
						+ 0.25 * cos((if abs(qx) < 28 then qx else math.atan2(qy, abs(qx) - 28) * 14) * 1.5)
					over(c, 0.03, 0.02, 0.06, 0.4 * (1 - edge(8, 15, line(qx - 2, qy - 3, -28, 0, 28, 0))))
					over(c, th.R * teeth, th.G * teeth, th.B * teeth, 1 - edge(9, 10.5, q))
					over(c, 0.04, 0.02, 0.06, 1 - edge(1.6, 3.4, q))
				end
			end
			return c.r, c.g, c.b, c.a
		end)
		return { image = image, w = W / 2, h = H / 2, slice = nil, pad = pad }
	end)
end

return Sew
