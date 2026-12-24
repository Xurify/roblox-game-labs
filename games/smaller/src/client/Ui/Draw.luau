--!strict
--!native
--!optimize 2
-- Paints small pictures in memory: shapes with a real edge, paper, ink, thread, shadow. No Roblox in here, so lab/art
-- can look at every piece without Studio. Colours are { r, g, b } from 0 to 1. A shape is a function that tells how far
-- a point is from its edge (less than 0 = inside).
local Draw = {}

export type Colour = { number }
export type Shape = (x: number, y: number) -> number
export type Tint = (x: number, y: number, d: number) -> (number, number, number, number) -- r g b, how solid
export type Canvas = { w: number, h: number, b: buffer }

local floor, abs, max, min, sqrt, sin, cos, exp, clamp, noise =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.cos, math.exp, math.clamp, math.noise

Draw.rest = function() end -- called after every few rows, the game waits a frame here when it has painted long enough

function Draw.hex(n: number): Colour
	return { floor(n / 65536) / 255, floor(n / 256) % 256 / 255, n % 256 / 255 }
end
function Draw.mix(a: Colour, b: Colour, k: number): Colour
	return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
end
function Draw.new(w: number, h: number): Canvas
	return { w = w, h = h, b = buffer.create(w * h * 16) } -- four f32 for each pixel: colour times cover, cover
end

-- ------------------------------------------------------------ noise
function Draw.cloud(x: number, y: number, size: number, seed: number): number -- about -1..1
	local a, b = x / size, y / size
	return noise(a, b, seed) + 0.5 * noise(a * 2.1, b * 2.1, seed + 7) + 0.25 * noise(a * 4.3, b * 4.3, seed + 13)
end
local function speck(x: number, y: number, seed: number): number -- 0..1, every pixel another
	local s = sin(floor(x) * 127.1 + floor(y) * 311.7 + seed * 74.7) * 43758.5453
	return s - floor(s)
end
Draw.speck = speck

-- ------------------------------------------------------------ shapes
function Draw.rect(x0: number, y0: number, x1: number, y1: number, r: number?): Shape
	local cx, cy, k = (x0 + x1) / 2, (y0 + y1) / 2, r or 0
	local hx, hy = (x1 - x0) / 2 - k, (y1 - y0) / 2 - k
	return function(x, y)
		local dx, dy = abs(x - cx) - hx, abs(y - cy) - hy
		local ox, oy = max(dx, 0), max(dy, 0)
		return sqrt(ox * ox + oy * oy) + min(max(dx, dy), 0) - k
	end
end
function Draw.circle(cx: number, cy: number, r: number): Shape
	return function(x, y)
		return sqrt((x - cx) ^ 2 + (y - cy) ^ 2) - r
	end
end
function Draw.oval(cx: number, cy: number, rx: number, ry: number): Shape
	return function(x, y)
		local a, b = (x - cx) / rx, (y - cy) / ry
		local l = sqrt(a * a + b * b)
		local g = sqrt((a / rx) ^ 2 + (b / ry) ^ 2)
		return if g < 1e-6 then -min(rx, ry) else l * (l - 1) / g
	end
end
function Draw.poly(p: { number }): Shape -- x, y, x, y ...
	local n = #p // 2
	return function(x, y)
		local best, inside = 1e9, false
		local ax, ay = p[n * 2 - 1], p[n * 2]
		for i = 1, n do
			local bx, by = p[i * 2 - 1], p[i * 2]
			local ex, ey, wx, wy = ax - bx, ay - by, x - bx, y - by
			local k = clamp((wx * ex + wy * ey) / max(1e-9, ex * ex + ey * ey), 0, 1)
			local dx, dy = wx - ex * k, wy - ey * k
			best = min(best, dx * dx + dy * dy)
			if (by > y) ~= (ay > y) and x < (ax - bx) * (y - by) / (ay - by) + bx then
				inside = not inside
			end
			ax, ay = bx, by
		end
		return if inside then -sqrt(best) else sqrt(best)
	end
end
-- a smooth line through points, w wide
function Draw.line(p: { number }, w: number): Shape
	local n = #p // 2
	return function(x, y)
		local best = 1e9
		local ax, ay = p[1], p[2]
		for i = 2, n do
			local bx, by = p[i * 2 - 1], p[i * 2]
			local ex, ey, wx, wy = bx - ax, by - ay, x - ax, y - ay
			local k = clamp((wx * ex + wy * ey) / max(1e-9, ex * ex + ey * ey), 0, 1)
			local dx, dy = wx - ex * k, wy - ey * k
			best = min(best, dx * dx + dy * dy)
			ax, ay = bx, by
		end
		return sqrt(best) - w / 2
	end
end
-- turns corner points into a soft curve
function Draw.curve(p: { number }, steps: number?): { number }
	local n, s = #p // 2, steps or 8
	local out = {}
	for i = 1, n - 1 do
		local function at(k: number): (number, number)
			local q = clamp(k, 1, n)
			return p[q * 2 - 1], p[q * 2]
		end
		local x0, y0 = at(i - 1)
		local x1, y1 = at(i)
		local x2, y2 = at(i + 1)
		local x3, y3 = at(i + 2)
		for j = 0, s - 1 do
			local t = j / s
			local t2, t3 = t * t, t * t * t
			table.insert(
				out,
				0.5 * (2 * x1 + (x2 - x0) * t + (2 * x0 - 5 * x1 + 4 * x2 - x3) * t2 + (3 * x1 - x0 - 3 * x2 + x3) * t3)
			)
			table.insert(
				out,
				0.5 * (2 * y1 + (y2 - y0) * t + (2 * y0 - 5 * y1 + 4 * y2 - y3) * t2 + (3 * y1 - y0 - 3 * y2 + y3) * t3)
			)
		end
	end
	table.insert(out, p[n * 2 - 1])
	table.insert(out, p[n * 2])
	return out
end
function Draw.both(...: Shape): Shape
	local list = { ... }
	return function(x, y)
		local d = -1e9
		for _, s in list do
			d = max(d, s(x, y))
		end
		return d
	end
end
function Draw.any(...: Shape): Shape
	local list = { ... }
	return function(x, y)
		local d = 1e9
		for _, s in list do
			d = min(d, s(x, y))
		end
		return d
	end
end
function Draw.cut(a: Shape, b: Shape): Shape
	return function(x, y)
		return max(a(x, y), -b(x, y))
	end
end
function Draw.ring(s: Shape, w: number): Shape -- only the line along the edge
	return function(x, y)
		return abs(s(x, y)) - w / 2
	end
end
function Draw.grow(s: Shape, by: number): Shape
	return function(x, y)
		return s(x, y) - by
	end
end
function Draw.shift(s: Shape, dx: number, dy: number): Shape
	return function(x, y)
		return s(x - dx, y - dy)
	end
end
function Draw.turn(s: Shape, cx: number, cy: number, a: number): Shape
	local c, n = cos(-a), sin(-a)
	return function(x, y)
		local px, py = x - cx, y - cy
		return s(cx + px * c - py * n, cy + px * n + py * c)
	end
end
-- an edge cut by hand or torn
function Draw.rough(s: Shape, by: number, size: number, seed: number): Shape
	return function(x, y)
		local d = s(x, y)
		return if abs(d) > by * 3 then d else d + Draw.cloud(x, y, size, seed) * by
	end
end

-- ------------------------------------------------------------ paint
function Draw.flat(c: Colour, solid: number?): Tint
	local r, g, b, a = c[1], c[2], c[3], solid or 1
	return function()
		return r, g, b, a
	end
end
type Box = { number }
local function over(c: Canvas, i: number, r: number, g: number, b: number, a: number, under: boolean)
	local buf = c.b
	local R, G, B, A =
		buffer.readf32(buf, i), buffer.readf32(buf, i + 4), buffer.readf32(buf, i + 8), buffer.readf32(buf, i + 12)
	local k = if under then a * (1 - A) else a
	local keep = if under then 1 else 1 - a
	buffer.writef32(buf, i, R * keep + r * k)
	buffer.writef32(buf, i + 4, G * keep + g * k)
	buffer.writef32(buf, i + 8, B * keep + b * k)
	buffer.writef32(buf, i + 12, A * keep + k)
end
-- soft = how many pixels the edge takes. box = { x0, y0, x1, y1 } where it can be at all
function Draw.fill(c: Canvas, s: Shape, tint: Tint, soft: number?, box: Box?, under: boolean?)
	local e = soft or 1
	local x0, y0 = max(0, floor(if box then box[1] else 0)), max(0, floor(if box then box[2] else 0))
	local x1 = min(c.w - 1, math.ceil(if box then box[3] else c.w))
	local y1 = min(c.h - 1, math.ceil(if box then box[4] else c.h))
	for y = y0, y1 do
		if y % 8 == 0 then
			Draw.rest()
		end
		for x = x0, x1 do
			local d = s(x + 0.5, y + 0.5)
			local k = 0.5 - d / e
			if k > 0 then
				if k > 1 then
					k = 1
				end
				if e > 2 then
					k = k * k * (3 - 2 * k)
				end
				local r, g, b, a = tint(x + 0.5, y + 0.5, d)
				if a > 0 then
					over(c, (y * c.w + x) * 16, r, g, b, a * k, under == true)
				end
			end
		end
	end
end
function Draw.shadow(c: Canvas, s: Shape, dx: number, dy: number, blur: number, dark: number, box: Box?)
	local r, g, b = 0.09, 0.04, 0.05
	Draw.fill(c, function(x, y)
		return s(x - dx, y - dy)
	end, function()
		return r, g, b, dark
	end, blur * 2, box, true)
end
-- light from the upper left on an edge that is `deep` pixels round, and a dark line at the far side
function Draw.edge(c: Canvas, s: Shape, deep: number, strong: number, box: Box?)
	Draw.fill(c, s, function(x, y, d)
		if d < -deep then
			return 0, 0, 0, 0
		end
		local gx, gy = s(x + 0.7, y) - s(x - 0.7, y), s(x, y + 0.7) - s(x, y - 0.7)
		local l = max(1e-6, sqrt(gx * gx + gy * gy))
		local lit = (gx * -0.55 + gy * -0.83) / l
		local k = (1 + d / deep) ^ 1.5 * strong
		if lit > 0 then
			return 1, 0.96, 0.86, k * lit * 0.8
		end
		return 0.12, 0.05, 0.04, k * -lit
	end, 1, box)
end

-- paper: fibres, clouds, a few specks, browner towards the edge
function Draw.paper(c: Colour, seed: number, old: number?): Tint
	local age = old or 0.5
	return function(x, y, d)
		local k = 1
			+ 0.045 * Draw.cloud(x, y, 70, seed)
			+ 0.03 * noise(x * 0.9, y * 0.14, seed)
			+ 0.03 * noise(x * 0.17, y * 0.8, seed + 3)
			+ 0.035 * (speck(x, y, seed) - 0.5)
		if noise(x * 0.31, y * 0.31, seed + 21) > 0.62 then
			k -= 0.07
		end
		local brown = age * 0.24 * exp(min(0, d) / 13)
		return c[1] * k * (1 - brown * 0.45), c[2] * k * (1 - brown * 0.8), c[3] * k * (1 - brown), 1
	end
end
-- printing ink: not quite solid, as from an old press
function Draw.ink(c: Colour, seed: number, solid: number?): Tint
	local a = solid or 0.94
	return function(x, y)
		local n = Draw.cloud(x, y, 9, seed)
		local k = a - 0.12 * max(0, n) - (if speck(x, y, seed) > 0.955 then 0.3 else 0)
		return c[1], c[2], c[3], k
	end
end
function Draw.cloth(c: Colour, seed: number, size: number?): Tint
	local s = size or 3
	return function(x, y)
		local u, v = x / s, y / s
		local up = (floor(u) + floor(v)) % 2 == 0
		local a = if up then sin((u % 1) * math.pi) else sin((v % 1) * math.pi)
		local k = 0.86 + 0.16 * a + (if up then 0.03 else -0.02) + 0.05 * Draw.cloud(x, y, 40, seed)
		return c[1] * k, c[2] * k, c[3] * k, 1
	end
end
function Draw.wood(a: Colour, b: Colour, seed: number, along: boolean?): Tint
	return function(x, y)
		if not along then
			x, y = y, x
		end
		local w = y + 9 * noise(x * 0.006, y * 0.03, seed) + 5 * noise(x * 0.02, y * 0.02, seed + 5)
		local ring = 0.5 + 0.5 * sin(w * 0.42 + 6 * noise(x * 0.003, w * 0.02, seed + 9))
		local fine = noise(x * 0.02, y * 1.3, seed + 2)
		local k = clamp(0.25 + 0.5 * ring ^ 2 + 0.45 * fine, 0, 1)
		return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, 1
	end
end

-- a twisted thread through points
function Draw.thread(c: Canvas, p: { number }, w: number, colour: Colour, dark: number?)
	local x0: number, y0: number, x1: number, y1: number = 1e9, 1e9, -1e9, -1e9
	for i = 1, #p, 2 do
		x0, x1, y0, y1 = min(x0, p[i]), max(x1, p[i]), min(y0, p[i + 1]), max(y1, p[i + 1])
	end
	local s = Draw.line(p, w)
	local box: Box = { x0 - w * 2, y0 - w * 2, (x1 :: number) + w * 3, (y1 :: number) + w * 3 }
	if dark then
		Draw.fill(c, Draw.shift(s, w * 0.35, w * 0.6), Draw.flat({ 0.09, 0.04, 0.05 }, dark), w * 0.9, box)
	end
	Draw.fill(c, s, function(x, y, d)
		local t = 0.5 + 0.5 * sin((x + y * 0.55) / w * 4.2)
		local k = 0.72 + 0.34 * t * min(1, -d / w * 3)
		return colour[1] * k, colour[2] * k, colour[3] * k, 1
	end, 1, box)
end

-- letters. glyphs = Glyphs.luau. x = where the word begins (or its middle), y = the line it stands on
local KERN = { To = -70, Ta = -60, Tu = -40, Pl = -10 } :: { [string]: number }
local function kern(text: string, i: number): number
	return KERN[string.sub(text, i, i + 1)] or 0
end
local function outlines(list: { { number } }): Shape
	return function(x, y)
		local best, inside = 1e9, false
		for _, p in list do
			local n = #p
			local ax, ay = p[n - 1], p[n]
			for i = 1, n, 2 do
				local bx, by = p[i], p[i + 1]
				local ex, ey, wx, wy = ax - bx, ay - by, x - bx, y - by
				local k = clamp((wx * ex + wy * ey) / max(1e-9, ex * ex + ey * ey), 0, 1)
				local dx, dy = wx - ex * k, wy - ey * k
				best = min(best, dx * dx + dy * dy)
				if (by > y) ~= (ay > y) and x < (ax - bx) * (y - by) / (ay - by) + bx then
					inside = not inside
				end
				ax, ay = bx, by
			end
		end
		return if inside then -sqrt(best) else sqrt(best)
	end
end
function Draw.long(glyphs: any, text: string, size: number): number
	local w = 0
	for i = 1, #text do
		local g = glyphs[string.sub(text, i, i)]
		w += (if g then g[1] else 260) + kern(text, i)
	end
	return w * size / 1000
end
-- spot(i, x) may move and turn each letter: gives x, y, angle of the point on the line. paint(shape, box, i) colours it
function Draw.write(
	glyphs: any,
	text: string,
	size: number,
	spot: (i: number, x: number) -> (number, number, number),
	paint: (s: Shape, box: Box, i: number) -> ()
)
	local at = 0
	for i = 1, #text do
		local g: any = glyphs[string.sub(text, i, i)]
		local wide = (if g then g[1] :: number else 260) * size / 1000
		if g then
			local px, py, a = spot(i, at + wide / 2)
			local co, si = cos(a), sin(a)
			local list, box = {}, { 1e9, 1e9, -1e9, -1e9 }
			for j = 2, #g do
				local q = table.create(#g[j], 0)
				for k = 1, #g[j], 2 do
					local lx, ly = g[j][k] * size / 1000 - wide / 2, g[j][k + 1] * size / 1000
					local x, y = px + lx * co - ly * si, py + lx * si + ly * co
					q[k], q[k + 1] = x, y
					box[1], box[2] = min(box[1], x), min(box[2], y)
					box[3], box[4] = max(box[3], x), max(box[4], y)
				end
				table.insert(list, q)
			end
			for k = 1, 4 do
				box[k] += if k < 3 then -9 else 9
			end
			paint(outlines(list), box, i)
		end
		at += wide + kern(text, i) * size / 1000
	end
end

-- eight bits for each colour, not multiplied, as pictures want it
function Draw.bytes(c: Canvas): buffer
	local out = buffer.create(c.w * c.h * 4)
	for i = 0, c.w * c.h - 1 do
		if i % 16384 == 0 then
			Draw.rest()
		end
		local a = buffer.readf32(c.b, i * 16 + 12)
		if a > 0.002 then
			local k = 255 / a
			local r = floor(clamp(buffer.readf32(c.b, i * 16) * k, 0, 255) + 0.5)
			local g = floor(clamp(buffer.readf32(c.b, i * 16 + 4) * k, 0, 255) + 0.5)
			local b = floor(clamp(buffer.readf32(c.b, i * 16 + 8) * k, 0, 255) + 0.5)
			buffer.writeu32(out, i * 4, floor(min(1, a) * 255 + 0.5) * 16777216 + b * 65536 + g * 256 + r)
		end
	end
	return out
end

return Draw
