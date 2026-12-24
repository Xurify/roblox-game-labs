--!strict
--!native
-- Wallpaper, boards, tiles, carpets, all painted here pixel by pixel. Light patterns; each floor tints them.
local Paint = require(script.Parent.Parent.Kit.Paint)

local Patterns = {}
local cache: { [string]: Content } = {}

local sin, cos, abs, pi, floor = math.sin, math.cos, math.abs, math.pi, math.floor
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- u, v from 0 to 1, has to repeat. Returns 0 (ground) to 1 (print).
type Print = (u: number, v: number) -> number
local prints: { [string]: Print } = {}

local function leaf(x: number, y: number, a: number, len: number, wide: number): number
	local dx, dy = x * cos(a) + y * sin(a), -x * sin(a) + y * cos(a)
	local k = dx / len
	if k < 0 or k > 1 then
		return 0
	end
	local w = wide * sin(k * pi) ^ 0.7
	return 1 - smooth(w * 0.7, w, abs(dy)) - (1 - smooth(0, 0.006, abs(dy))) * 0.5
end

prints.damask = function(u: number, v: number): number
	local best = 0
	for i = 0, 1 do
		local x = (u + i * 0.5) % 1 - 0.5
		local y = (v + i * 0.5) % 1 - 0.5
		local ax = abs(x)
		best = math.max(best, 1 - smooth(0.03, 0.045, math.sqrt(x * x + (y + 0.02) ^ 2)))
		for k = 0, 3 do
			local a = pi / 2 - 0.25 - k * 0.62
			best = math.max(best, leaf(ax, y + 0.02, a, 0.3 - k * 0.045, 0.045))
		end
		best = math.max(best, leaf(ax, -y - 0.02, 0.95, 0.22, 0.04))
		best = math.max(best, leaf(ax, y + 0.36, 0.3, 0.14, 0.03))
		local r = math.sqrt((x * 1.5) ^ 2 + y * y)
		best = math.max(best, (1 - smooth(0.006, 0.013, abs(r - 0.455 + 0.02 * cos(12 * math.atan2(y, x))))) * 0.8)
	end
	return best
end
prints.stripe = function(u: number, v: number): number
	local x = (u * 2) % 1
	local wide = smooth(0.0, 0.01, x) * (1 - smooth(0.49, 0.5, x))
	local thin = 1 - smooth(0.008, 0.016, abs(x - 0.75))
	local bead = 1 - smooth(0.03, 0.04, math.sqrt((x - 0.25) ^ 2 + (((v * 6) % 1 - 0.5) / 3) ^ 2))
	return wide * 0.55 + thin * 0.9 + bead * 0.45
end
prints.sprig = function(u: number, v: number): number
	local best = 0
	for i = 0, 3 do
		local x = (u + (i % 2) * 0.5) % 1 - 0.5
		local y = (v + i * 0.25) % 1 - 0.5
		if abs(x) < 0.25 and abs(y) < 0.13 then
			local s = if i % 2 == 0 then 1 else -1
			best = math.max(
				best,
				(1 - smooth(0.004, 0.01, abs(x - 0.03 * sin(y * 20) * s))) * (1 - smooth(0.09, 0.1, abs(y)))
			)
			best = math.max(best, leaf(x * s, y, 0.5, 0.1, 0.022), leaf(-x * s, y + 0.04, 0.6, 0.09, 0.02))
			for p = 0, 4 do
				local a = p / 5 * 2 * pi
				best = math.max(
					best,
					1 - smooth(0.012, 0.018, math.sqrt((x - cos(a) * 0.022) ^ 2 + (y - 0.1 - sin(a) * 0.022) ^ 2))
				)
			end
		end
	end
	return best
end
prints.trellis = function(u: number, v: number): number
	local a, b = (u + v) * 3 % 1, (u - v) * 3 % 1
	local line = math.max(1 - smooth(0.03, 0.055, math.min(a, 1 - a)), 1 - smooth(0.03, 0.055, math.min(b, 1 - b)))
	local knot = (1 - smooth(0.1, 0.13, math.min(a, 1 - a))) * (1 - smooth(0.1, 0.13, math.min(b, 1 - b)))
	local d = math.sqrt((a - 0.5) ^ 2 + (b - 0.5) ^ 2)
	local star = 1 - smooth(0.09, 0.12, d * (1 + 0.35 * cos(4 * math.atan2(b - 0.5, a - 0.5))))
	return math.max(line * 0.7, knot, star)
end
prints.birds = function(u: number, v: number): number
	local best = 0
	for i = 0, 1 do
		local x = (u + i * 0.5) % 1 - 0.5
		local y = (v + i * 0.5) % 1 - 0.5
		if i == 1 then
			x = -x
		end
		local body = math.sqrt((x * 1.0) ^ 2 + ((y + x * 0.35) * 2.1) ^ 2)
		best = math.max(best, 1 - smooth(0.1, 0.112, body))
		best = math.max(best, 1 - smooth(0.042, 0.05, math.sqrt((x - 0.1) ^ 2 + (y - 0.035) ^ 2)))
		best =
			math.max(best, leaf(x + 0.06, y + 0.02, pi - 0.1, 0.2, 0.026), leaf(x - 0.13, y - 0.035, -0.1, 0.05, 0.012))
		-- the eye is left out of the print: a small hole
		best *= smooth(0.006, 0.011, math.sqrt((x - 0.112) ^ 2 + (y - 0.045) ^ 2))
		best = math.max(
			best,
			(1 - smooth(0.005, 0.01, abs(y + 0.14 - 0.03 * sin(x * 12)))) * (1 - smooth(0.23, 0.24, abs(x)))
		)
		for k = -2, 2 do
			best = math.max(best, leaf(x - k * 0.09, y + 0.14, if k % 2 == 0 then 0.9 else -0.9, 0.07, 0.018))
		end
	end
	return best
end
prints.scallop = function(u: number, v: number): number
	local best = 0
	for row = 0, 7 do
		local cy = row / 4
		local cx = (row % 2) * 0.125
		local x = (u - cx) % 0.25 - 0.125
		local y = v - cy + 0.25
		local r = math.sqrt(x * x + y * y)
		if r < 0.176 and y < 0.25 then
			best = 0
			best = math.max(
				best,
				1 - smooth(0.006, 0.012, abs(r - 0.165)),
				(1 - smooth(0.004, 0.009, abs(r - 0.125))) * 0.7
			)
			best = math.max(best, (1 - smooth(0.02, 0.028, r - 0.03)) * 0.8)
			local a = math.atan2(x, y)
			best = math.max(
				best,
				(1 - smooth(0.02, 0.05, abs((a * 5) % 1 - 0.5)))
					* smooth(0.05, 0.06, r)
					* (1 - smooth(0.11, 0.12, r))
					* 0.8
			)
		end
	end
	return best
end

local N = 256
local function paint(
	name: string,
	w: number,
	h: number,
	fn: (number, number) -> (number, number, number, number)
): Content?
	if cache[name] then
		return cache[name]
	end
	local img = Paint.image(w, h, fn)
	if img then
		cache[name] = img
	end
	return img
end

-- Wallpaper: pale print on a deeper ground, a little uneven like hand-printed paper.
function Patterns.paper(name: string): Content?
	local print = prints[name] or prints.damask
	return paint("paper_" .. name, N, N, function(x, y)
		local u, v = x / N, y / N
		local k = math.clamp(print(u, v), 0, 1)
		local fibre = math.noise(x * 0.9, y * 0.12, 3) * 0.035
			+ math.noise(x * 0.05, y * 0.05, 9) * 0.05 * sin(u * pi) * sin(v * pi)
		local g = 0.76 + 0.2 * k + fibre
		return g, g * (0.985 + 0.015 * k), g * (0.95 + 0.05 * k), 1
	end)
end

-- Painted boards, 4 to a tile, seams and nail heads.
function Patterns.boards(): Content?
	return paint("boards", N, N, function(x, y)
		local b = floor(x / 64)
		local lx = x % 64
		local off = (b * 97) % N
		local yy = (y + off) % N
		local tone = 0.8 + ((b * 37) % 11) / 11 * 0.2
		local g = tone + math.noise(lx * 0.16 + b * 9, yy * 0.012, b) * 0.2 + math.noise(lx * 0.5, yy * 0.04, 4) * 0.06
		local seam = math.min(lx, 64 - lx)
		g *= 0.35 + 0.65 * smooth(0, 2.4, seam)
		g *= 0.4 + 0.6 * smooth(0, 1.8, math.min(yy, N - yy))
		for _, nx in { 10, 54 } do
			local d = math.sqrt((lx - nx) ^ 2 + (yy - 9) ^ 2)
			g *= 0.45 + 0.55 * smooth(1.2, 2.4, d)
		end
		return g, g * 0.97, g * 0.92, 1
	end)
end

-- Small enamel tiles, light and dark.
function Patterns.tiles(): Content?
	return paint("tiles", N, N, function(x, y)
		local ix, iy = floor(x / 64), floor(y / 64)
		local lx, ly = x % 64, y % 64
		local dark = (ix + iy) % 2 == 0
		local g = (if dark then 0.42 else 0.98) + math.noise(ix * 7.3, iy * 3.1, 2) * 0.1
		local e = math.min(lx, ly, 64 - lx, 64 - ly)
		g *= 0.4 + 0.6 * smooth(0.6, 3, e)
		g += (1 - smooth(3, 7, e)) * smooth(1.5, 3, e) * 0.08
		return g, g, g * 0.96, 1
	end)
end

-- Worn slabs for the courtyard, moss in the seams.
function Patterns.paving(): Content?
	return paint("paving", N, N, function(x, y)
		local row = floor(y / 64)
		local xx = (x + row * 37) % N
		local wide = if row % 2 == 0 then 85.34 else 64
		local col = floor(xx / wide)
		local lx, ly = xx % wide, y % 64
		local e = math.min(lx, ly, wide - lx, 64 - ly) + math.noise(x * 0.15, y * 0.15, 3) * 2
		local g = 0.74 + math.noise(col * 7.7, row * 5.3, 1) * 0.3 + math.noise(x * 0.12, y * 0.12, 6) * 0.14
		local k = smooth(1, 4.5, e)
		return g * (0.36 + 0.64 * k), g * (0.44 + 0.56 * k), g * (0.4 + 0.6 * k), 1
	end)
end

-- A stitched carpet. a: field, b: border and figures. long: repeats along v, for halls.
function Patterns.rug(name: string, a: Color3, b: Color3, long: boolean): Content?
	local W, H = 128, if long then 128 else 192
	return paint("rug_" .. name, W, H, function(x, y)
		local ex = math.min(x, W - x) / 128
		local ey = if long then 1 else math.min(y, H - y) / 128
		local e = math.min(ex, ey)
		local k = 0
		k = math.max(k, (1 - smooth(0.005, 0.01, abs(e - 0.075))), (1 - smooth(0.01, 0.018, abs(e - 0.135))) * 0.9)
		if e > 0.08 and e < 0.13 then
			local along = if ex < ey then y else x
			k = math.max(k, 1 - smooth(0.2, 0.3, abs((along / 8) % 1 - 0.5)))
		end
		-- halls stay plain in the middle: that is where the footprints go
		if e > 0.17 and not long then
			local u = (x - W / 2) / 40
			local v = (y - H / 2) / 52
			local d = abs(u) + abs(v)
			k = math.max(
				k,
				1 - smooth(0.02, 0.05, abs(d - 0.42)),
				(1 - smooth(0.1, 0.13, d)) * 0.9,
				(1 - smooth(0.015, 0.04, abs(d - 0.24))) * 0.6
			)
		end
		-- the stitches
		local st = 0.86
			+ 0.14 * sin(x * pi) * 0
			+ 0.1 * sin((x + (floor(y / 2) % 2)) * pi)
			+ math.noise(x * 0.7, y * 0.7, 5) * 0.16
		local c = a:Lerp(b, math.clamp(k, 0, 1))
		if e < 0.02 then
			c = b:Lerp(a, 0.4)
		end
		return c.R * st, c.G * st, c.B * st, 1
	end)
end

-- Knitting in one colour: rows of little vs. A mesh with a picture ignores its own colour, so every wool has its own.
function Patterns.knit(c: Color3): Content?
	return paint("knit_" .. c:ToHex(), 64, 64, function(x, y)
		local u = (x / 16) % 1 - 0.5
		local v = (y / 16 + abs(u) * 1.1) % 1
		local g = 0.35 + 0.65 * (1 - smooth(0.2, 0.48, abs(v - 0.5)))
		g *= 0.6 + 0.4 * smooth(0, 0.1, abs(u)) * (1 - smooth(0.42, 0.5, abs(u)) * 0.6)
		local k = math.clamp(0.42 + g * 0.62, 0, 1.02)
		-- shadows between the stitches lean to blue
		return c.R * k, c.G * (k * 0.97 + 0.03), c.B * (k * 0.86 + 0.14), 1
	end)
end

function Patterns.names(): { string }
	return { "damask", "stripe", "sprig", "trellis", "birds", "scallop" }
end

Patterns.paint = paint
Patterns.smooth = smooth
Patterns.leaf = leaf
return Patterns
