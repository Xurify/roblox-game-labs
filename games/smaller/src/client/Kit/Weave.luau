--!strict
--!native
-- Weave: paints a surface pixel by pixel and gives it colour, relief, gloss and metal (SurfaceAppearance made in code).
-- Paint yields; call load() behind a loading screen. Every pattern repeats at its edges.
local AssetService = game:GetService("AssetService")

local Weave = {}
Weave.slice = 0.12 -- seconds of painting per frame while loading

type Pixel = (x: number, y: number) -> (number, number, number, number, number, number) -- r g b, relief, roughness, metal
local floor, abs, max, min, sqrt, sin, cos, exp, clamp, noise, pi =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.cos, math.exp, math.clamp, math.noise, math.pi

local function edge(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function hash(a: number, b: number): number
	local s = sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floor(s)
end
-- noise that repeats after `size` cells
local function loop(x: number, y: number, sx: number, sy: number, seed: number): number
	local fx, fy = (x % sx) / sx, (y % sy) / sy
	local function n(a: number, b: number): number
		return noise(a + seed * 7.13, b + seed * 3.7, seed)
	end
	x %= sx
	y %= sy
	local a = n(x, y) * (1 - fx) + n(x - sx, y) * fx
	local b = n(x, y - sy) * (1 - fx) + n(x - sx, y - sy) * fx
	return a * (1 - fy) + b * fy
end

-- The engine wants live EditableImages for these maps (baked content is refused), so they stay alive and count against
-- the client's budget. Measured 2026-12-23: 80 MB in all, 4 bytes per pixel, 10 MB for every growing EditableMesh.
-- So: full size for colour only, small maps for the rest.
local pictures: { [string]: { EditableImage } } = {}
local function bake(name: string, n: number, buf: buffer): Content?
	local ok, result = pcall(function(): Content
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		local own = pictures[name] or {}
		pictures[name] = own
		table.insert(own, img)
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
		return Content.fromObject(img)
	end)
	if not ok then
		warn("[Weave] " .. tostring(result))
		return nil
	end
	return result
end

local clock = os.clock()
local function rest()
	if os.clock() - clock > Weave.slice then
		task.wait()
		clock = os.clock()
	end
end

-- Averages a grid of n x n numbers down to m x m.
local function shrink(from: buffer, n: number, m: number): buffer
	if n == m then
		return from
	end
	local k = n // m
	local out = buffer.create(m * m * 4)
	for y = 0, m - 1 do
		rest()
		for x = 0, m - 1 do
			local sum = 0
			for j = 0, k - 1 do
				for i = 0, k - 1 do
					sum += buffer.readf32(from, ((y * k + j) * n + x * k + i) * 4)
				end
			end
			buffer.writef32(out, (y * m + x) * 4, sum / (k * k))
		end
	end
	return out
end

-- n: pixels per side. nm: size of the relief map. gm: size of the gloss and metal maps.
-- relief: how many pixels of the relief map a step from 0 to 1 is high.
local function make(name: string, n: number, nm: number, gm: number, relief: number, fn: Pixel): SurfaceAppearance?
	local colour, high = buffer.create(n * n * 4), buffer.create(n * n * 4)
	local rough, metal = buffer.create(n * n * 4), buffer.create(n * n * 4)
	local metallic = false
	for y = 0, n - 1 do
		rest()
		for x = 0, n - 1 do
			local r, g, b, z, ro, me = fn(x + 0.5, y + 0.5)
			local i = (y * n + x) * 4
			buffer.writeu32(
				colour,
				i,
				0xFF000000
					+ floor(clamp(b, 0, 1) * 255) * 65536
					+ floor(clamp(g, 0, 1) * 255) * 256
					+ floor(clamp(r, 0, 1) * 255)
			)
			buffer.writef32(high, i, z)
			buffer.writef32(rough, i, ro)
			buffer.writef32(metal, i, me)
			metallic = metallic or me > 0
		end
	end
	local z = shrink(high, n, nm)
	local normal = buffer.create(nm * nm * 4)
	for y = 0, nm - 1 do
		rest()
		local up, down = ((y - 1) % nm) * nm, ((y + 1) % nm) * nm
		for x = 0, nm - 1 do
			local left, right = (x - 1) % nm, (x + 1) % nm
			local dx = (buffer.readf32(z, (y * nm + right) * 4) - buffer.readf32(z, (y * nm + left) * 4)) * relief / 2
			local dy = (buffer.readf32(z, (down + x) * 4) - buffer.readf32(z, (up + x) * 4)) * relief / 2
			local l = 1 / sqrt(dx * dx + dy * dy + 1)
			buffer.writeu32(
				normal,
				(y * nm + x) * 4,
				0xFF000000
					+ floor((l * 0.5 + 0.5) * 255) * 65536
					+ floor((dy * l * 0.5 + 0.5) * 255) * 256
					+ floor((-dx * l * 0.5 + 0.5) * 255)
			)
		end
	end
	local function grey(from: buffer): Content?
		local small = shrink(from, n, gm)
		local out = buffer.create(gm * gm * 4)
		for i = 0, gm * gm - 1 do
			buffer.writeu32(out, i * 4, 0xFF000000 + floor(clamp(buffer.readf32(small, i * 4), 0, 1) * 255) * 0x010101)
		end
		return bake(name, gm, out)
	end
	local maps: { [string]: Content? } = {
		ColorMap = bake(name, n, colour),
		NormalMap = bake(name, nm, normal),
		RoughnessMap = grey(rough),
		MetalnessMap = if metallic then grey(metal) else nil,
	}
	local ok, skin = pcall(function(): SurfaceAppearance
		return (AssetService :: any):CreateSurfaceAppearanceAsync(maps)
	end)
	if not ok then
		warn("[Weave] " .. name .. ": " .. tostring(skin))
		return nil
	end
	skin.Name = name
	return skin
end

type RGB = { number }
local function rgb(r: number, g: number, b: number): RGB
	return { r / 255, g / 255, b / 255 }
end
local function mix(a: RGB, b: RGB, k: number): (number, number, number)
	return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
end
-- 1 inside, 0 outside, soft over s
local function fill(d: number, s: number): number
	return clamp(0.5 - d / s, 0, 1)
end
-- distance to a leaf: an ellipse turned by a around x0, y0
local function leaf(x: number, y: number, x0: number, y0: number, a: number, long: number, wide: number): number
	local dx, dy = x - x0, y - y0
	local c, s = cos(a), sin(a)
	local p, q = dx * c + dy * s, -dx * s + dy * c
	p = p / long
	local w = wide * (1 - p * p * 0.75) * (1 - 0.25 * p)
	return if abs(p) > 1 then (abs(p) - 1) * long + 0.02 else abs(q) - w * (1 - p * p)
end

-- ------------------------------------------------------------ greys that take the colour of what they lie on
local function wood(): Pixel
	local S = 512
	return function(px, py)
		local x, y = px / S, py / S
		local bend = loop(x * 3, y * 2, 3, 2, 4) * 0.35
		local ring = abs(((x + bend) * 7 % 1) - 0.5) * 2
		local fine = loop(x * 90, y * 5, 90, 5, 6)
		local k = 0.86 + 0.14 * edge(0.05, 0.9, ring) + fine * 0.18
		return k, k * 0.99, k * 0.97, ring * 0.25 + fine * 0.35, 0.42 + fine * 0.12, 0
	end
end
local function metal(c: RGB, rough: number, wear: number): Pixel
	local S = 256
	return function(px, py)
		local n = loop(px / 24, py / 24, S // 24, S // 24, 9) * wear
		local s = loop(px / 2, py / 60, 128, 4, 2)
		local k = 0.94 + n * 0.16
		return c[1] * k, c[2] * k, c[3] * k, s * 0.12, rough + n * 0.16 + s * 0.05, 1
	end
end
local function velvet(): Pixel
	return function(px, py)
		local n = loop(px / 40, py / 40, 6, 6, 9)
		local f = hash(px // 2, py // 2)
		local k = 0.88 + n * 0.16 + f * 0.08
		return k, k, k, f * 0.35, 0.88, 0
	end
end
-- linen: over and under
local function linen(): Pixel
	return function(px, py)
		local u, v = px / 8, py / 8
		local a = (floor(u) + floor(v)) % 2 == 0
		local fu, fv = u % 1 - 0.5, v % 1 - 0.5
		local t = if a then fv else fu
		local h = 1 - t * t * 3
		local f = hash(floor(u) * 3 + (if a then 1 else 0), floor(v))
		local k = 0.8 + 0.16 * h + f * 0.06
		return k, k, k, h * (0.8 + f * 0.2), 0.92, 0
	end
end
-- knitted: rows of little v
local function knit(): Pixel
	local S, N = 256, 8
	return function(px, py)
		local u, v = px / S * N, py / S * N * 1.25
		local side = abs((u % 1) - 0.5) * 2 -- 0 in the middle of a stitch, 1 between two
		local w = (v + side * 0.62) % 1 - 0.5
		local arm = side - 0.48
		local h = max(0, 1 - w * w * 3.6) * max(0, 1 - arm * arm * 3.2)
		local f = loop(px / 6, py / 6, S // 6, S // 6, 3)
		local k = 0.52 + 0.48 * h + f * 0.08
		return k, k, k, h + f * 0.1, 0.95, 0
	end
end
-- fur and wool loops
local function fur(): Pixel
	local S = 256
	return function(px, py)
		local n = loop(px / 3.4, py / 16, S / 3.4 // 1, 16, 5)
		local m = loop(px / 34, py / 40, 7, 6, 8)
		local k = 0.86 + n * 0.3 + m * 0.16
		return k, k, k, 0.5 + n, 0.95, 0
	end
end
local function plaster(): Pixel
	return function(px, py)
		local n = loop(px / 40, py / 40, 6, 6, 3) + loop(px / 14, py / 14, 18, 18, 7) * 0.5
		local k = 0.93 + n * 0.1
		return k, k, k, n * 1.6, 0.93, 0
	end
end
local function brick(): Pixel
	local S = 512
	return function(px, py)
		local v = py / S * 8
		local row = floor(v)
		local u = px / S * 4 + (row % 2) * 0.5
		local col = floor(u) % 4
		local rough = loop(px / 18, py / 18, 28, 28, 5)
		local d = min(min(u % 1, 1 - u % 1) * 2.1, min(v % 1, 1 - v % 1)) + rough * 0.03
		local k = edge(0.05, 0.12, d)
		local tone = 0.78 + 0.34 * hash(row, col) + rough * 0.24
		local r, g, b = mix({ 0.5, 0.46, 0.44 }, { tone, tone * 0.93, tone * 0.9 }, k)
		return r, g, b, k * 1.6 + rough * 0.5, 0.9, 0
	end
end

-- ------------------------------------------------------------ patterns with colours of their own
-- floor: long boards with real grain, seams and nails. One picture is 24 studs: six boards of four
local function boards(): Pixel
	local S = 1024
	local a, b, deep = rgb(150, 92, 52), rgb(206, 142, 84), rgb(52, 28, 20)
	return function(px, py)
		local u, v = px / S * 6, py / S -- across, along
		local board = floor(u)
		local fu = u - board
		local shift = hash(board, 3)
		local along = (v * 2 + shift) % 2
		local id = board * 7 + floor(along) * 3
		local fa = along % 1
		local bend = loop(v * 6 + shift * 5, fu * 1.6 + id, 6, 64, 4)
		local ring = abs(((fu * 3.2 + bend * 1.7 + hash(id, 9)) % 1) - 0.5) * 2
		local fine = loop(px / 2.2, py / 46, S / 2.2 // 1, S // 46, 2)
		local knot = (fu - 0.5 - (hash(id, 2) - 0.5) * 0.4) ^ 2 * 9 + ((fa - 0.2 - hash(id, 4) * 0.6) * 12) ^ 2
		local tone = clamp(0.25 + hash(id, 5) * 0.4 + ring * 0.4 + fine * 0.5, 0, 1)
		local r, g, bb = mix(a, b, tone)
		local eye = exp(-knot * 5) * (if hash(id, 7) > 0.45 then 1 else 0)
		local seam = min(min(fu, 1 - fu) * 1.6, min(fa, 1 - fa) * 20)
		local gap = edge(0.012, 0.05, seam)
		local nail = 1 - edge(0.05, 0.075, sqrt((abs(fu - 0.5) - 0.36) ^ 2 + ((min(fa, 1 - fa) - 0.012) * 3) ^ 2))
		local dark = clamp(eye * 0.8 + (1 - gap) + nail * 0.7, 0, 1)
		r, g, bb = r + (deep[1] - r) * dark, g + (deep[2] - g) * dark, bb + (deep[3] - bb) * dark
		return r, g, bb, edge(0, 0.09, seam) * 2 + ring * 0.35 + fine * 0.5 - nail, 0.4 + fine * 0.14 + dark * 0.3, 0
	end
end
-- the hall: old tiles, two and two. One picture is 24 studs, a tile 12
local function tiles(): Pixel
	local S = 512
	local pale, dark, gold = rgb(214, 216, 214), rgb(40, 58, 82), rgb(170, 128, 80)
	return function(px, py)
		local u, v = px / S * 2, py / S * 2
		local cu, cv = floor(u), floor(v)
		local x, y = u - cu - 0.5, v - cv - 0.5
		local flip = (cu + cv) % 2
		local d = min(0.5 - abs(x), 0.5 - abs(y))
		local vein = abs(loop(u * 2.4, v * 2.4, 5, 5, 3 + cu) + loop(u * 6, v * 6, 12, 12, 6) * 0.4)
		local vk = 1 - edge(0, 0.06, vein)
		local r, g, b = mix(if flip == 0 then pale else dark, if flip == 0 then dark else pale, vk * 0.22)
		-- a small star where four corners meet
		local corner = abs(0.5 - abs(x)) + abs(0.5 - abs(y))
		local s = 1 - edge(0.15, 0.156, corner)
		r, g, b = r + (gold[1] - r) * s, g + (gold[2] - g) * s, b + (gold[3] - b) * s
		local gap = edge(0.006, 0.018, if corner < 0.156 then (0.156 - corner) else min(d, corner - 0.15))
		local k = 0.3 + 0.7 * gap
		return r * k, g * k, b * k, gap, 0.2 + (1 - gap) * 0.6 + loop(px / 30, py / 30, 17, 17, 2) * 0.2, 0
	end
end
-- the wall of the living room: sprigs on deep petrol. One picture is 12 studs
local function sprigs(ground: RGB, dark: RGB, green: RGB, light: RGB, berry: RGB): Pixel
	local S = 512
	local LEAVES = {}
	for i = 0, 4 do
		local y = -0.17 + i * 0.075
		local l = 0.085 - i * 0.008
		table.insert(LEAVES, { 0.055 + sin(y * 9) * 0.02, y + 0.03, 0.75, l })
		table.insert(LEAVES, { -0.055 + sin(y * 9) * 0.02, y, pi - 0.75, l })
	end
	return function(px, py)
		local u, v = px / S * 2, 1 - py / S
		local col = floor(u)
		local x, y = (u - col - 0.5) / 2, ((v + (col % 2) * 0.5) % 1) - 0.5
		local turn = if col % 2 == 0 then 1 else -1
		x *= turn
		local silk = loop(px / 3, py / 60, 170, 8, 2) * 0.1
		local r, g, b = mix(ground, dark, clamp(0.4 + silk * 3, 0, 1))
		local stem = fill(abs(x - sin(y * 9) * 0.02) - 0.0045, 0.004) * edge(-0.34, -0.3, y) * (1 - edge(0.2, 0.22, y))
		local lf, vein = 0, 0
		for _, l in LEAVES do
			local d = leaf(x, y, l[1], l[2], l[3], l[4], 0.03)
			if d < 0.004 then
				lf = max(lf, fill(d, 0.004))
				vein = max(vein, fill(abs((x - l[1]) * sin(l[3]) - (y - l[2]) * cos(l[3])) - 0.0014, 0.003))
			end
		end
		-- a flower on top
		local fx, fy = x - sin(0.23 * 9) * 0.02, y - 0.25
		local rad, a = sqrt(fx * fx + fy * fy), math.atan2(fy, fx)
		local petal = fill(rad - 0.062 * (0.66 + 0.34 * cos(a * 5 + 1.57)), 0.004)
		local heart = fill(rad - 0.016, 0.004)
		local b1 = fill(sqrt((x - 0.105) ^ 2 + (y + 0.27) ^ 2) - 0.014, 0.004)
		b1 = max(b1, fill(sqrt((x + 0.095) ^ 2 + (y + 0.31) ^ 2) - 0.014, 0.004))
		b1 = max(b1, fill(sqrt((x - 0.06) ^ 2 + (y + 0.35) ^ 2) - 0.012, 0.004))
		local function over(c: RGB, k: number)
			r, g, b = r + (c[1] - r) * k, g + (c[2] - g) * k, b + (c[3] - b) * k
		end
		over(green, max(stem, lf) * 0.95)
		over(dark, vein * lf * 0.6)
		over(light, petal)
		over(berry, max(heart, b1))
		return r + silk * 0.2, g + silk * 0.2, b + silk * 0.2, max(lf, petal) * 0.5 + silk, 0.78, 0
	end
end
-- the rug: knotted, a star in every diamond. One picture is 16 studs
local STITCH = 96
local function rug(ground: RGB, deep: RGB, cream: RGB, gold: RGB): Pixel
	local S = 1024
	return function(px, py)
		local u, v = px / S * STITCH, py / S * STITCH
		local row = floor(v)
		local cu = floor(u)
		local x, y = ((cu + 0.5) / STITCH % 1), ((row + 0.5) / STITCH % 1)
		local w = sqrt((u - cu - 0.5) ^ 2 + (v - row - 0.5) ^ 2)
		local h = max(0, 1 - w * w * 2.2) * (0.75 + 0.25 * hash(cu, row))
		-- two diamonds in a picture, half a step apart
		local dx, dy = abs(x - 0.5), abs(y - 0.5)
		local inner = dx + dy < 0.5
		if not inner then
			dx, dy = 0.5 - dx, 0.5 - dy
		end
		local d = dx + dy
		local c = if inner then ground else deep
		if d > 0.455 then
			c = cream
		elseif d > 0.42 then
			c = gold
		elseif d > 0.385 then
			c = if (cu + row) % 4 < 2 then cream else c
		else
			-- eight points: a square, a turned square, and rays
			local m, n = max(dx, dy), min(dx, dy)
			local star = (m < 0.2 and n < (0.2 - m) * 0.9 + 0.012) or (n > 0.02 and m < 0.15 and m - n < 0.042)
			if star then
				c = cream
			end
			if d < 0.05 then
				c = gold
			end
			if d > 0.29 and d < 0.33 and abs(dx - dy) < 0.05 then
				c = gold
			end
		end
		local k = (0.42 + 0.58 * h) * (0.92 + 0.16 * hash(cu * 3, row * 5))
		return c[1] * k, c[2] * k, c[3] * k, h, 0.96, 0
	end
end

-- ------------------------------------------------------------ little prints: labels, stamps, a watch, paper with lines
-- 4 x 4 cells. Weave.print(cell) tells where one lies.
local function prints(): Pixel
	local S = 1024
	local cream, ink, red = rgb(250, 236, 204), rgb(38, 32, 48), rgb(206, 58, 48)
	local blue, green, gold = rgb(44, 92, 140), rgb(48, 116, 90), rgb(238, 178, 66)
	local rose, sky = rgb(236, 142, 130), rgb(140, 196, 214)
	local r, g, b = 0, 0, 0
	local function over(c: RGB, k: number)
		if k > 0 then
			r, g, b = r + (c[1] - r) * k, g + (c[2] - g) * k, b + (c[3] - b) * k
		end
	end
	local s = 0.012
	local function disc(x: number, y: number, x0: number, y0: number, rad: number): number
		return fill(sqrt((x - x0) ^ 2 + (y - y0) ^ 2) - rad, s)
	end
	local function box(x: number, y: number, x0: number, y0: number, w: number, h: number): number
		return fill(max(abs(x - x0) - w, abs(y - y0) - h), s)
	end
	local function star(x: number, y: number, rad: number, n: number, deep: number): number
		local a = math.atan2(x, y)
		local k = abs(((a / pi / 2 * n) % 1) - 0.5) * 2
		return fill(sqrt(x * x + y * y) - rad * (deep + (1 - deep) * k), s)
	end
	local function tri(x: number, y: number, x0: number, y0: number, w: number, h: number): number
		return fill(max((abs(x - x0) - w * (1 - (y - y0) / h)) * 0.8, max(y0 - y, y - y0 - h)), s)
	end
	local draw: { (number, number) -> () } = {
		function(x, y) -- a ship on red
			over(red, 1)
			over(gold, disc(x, y, 0.16, 0.16, 0.13))
			over(cream, fill(max(-(x + 0.02), (x + 0.02) * 0.9 + (y - 0.26), -0.1 - y), s))
			over(cream, fill(max(x + 0.05, -(x + 0.05) * 1.3 + (y - 0.16), -0.1 - y), s))
			over(ink, box(x, y, -0.035, 0.06, 0.008, 0.21))
			over(ink, fill(max(abs(x) - 0.26 - (y + 0.13) * 0.8, abs(y + 0.18) - 0.055), s))
			over(blue, fill(y + 0.24 + sin(x * 30) * 0.018, s))
		end,
		function(x, y) -- a swan on blue
			over(blue, 1)
			over(cream, star(x - 0.2, y - 0.24, 0.07, 5, 0.45))
			over(cream, fill(sqrt((x + 0.02) ^ 2 * 0.5 + (y + 0.12) ^ 2) - 0.13, s))
			over(
				cream,
				fill(abs(sqrt((x - 0.12) ^ 2 + (y - 0.08) ^ 2) - 0.11) - 0.032, s)
					* (if x > 0.1 or y > 0.1 then 1 else 0)
			)
			over(cream, disc(x, y, 0.03, 0.14, 0.05))
			over(gold, box(x, y, -0.05, 0.13, 0.035, 0.014))
			over(sky, fill(y + 0.24 + sin(x * 26) * 0.014, s))
		end,
		function(x, y) -- the sun
			over(gold, 1)
			over(red, star(x, y, 0.32, 14, 0.6))
			over(cream, disc(x, y, 0, 0, 0.17))
			over(ink, max(disc(x, y, -0.06, 0.03, 0.018), disc(x, y, 0.06, 0.03, 0.018)))
			over(rose, max(disc(x, y, -0.1, -0.03, 0.026), disc(x, y, 0.1, -0.03, 0.026)))
			over(ink, fill(abs(sqrt(x * x + (y - 0.01) ^ 2) - 0.075) - 0.008, s) * (if y < -0.03 then 1 else 0))
		end,
		function(x, y) -- a key on green
			over(green, 1)
			over(gold, fill(abs(sqrt(x * x + (y - 0.17) ^ 2) - 0.09) - 0.03, s))
			over(gold, box(x, y, 0, -0.08, 0.026, 0.17))
			over(gold, max(box(x, y, 0.06, -0.2, 0.06, 0.024), box(x, y, 0.05, -0.12, 0.045, 0.02)))
		end,
		function(x, y) -- a cat's face on rose
			over(rose, 1)
			over(ink, fill(sqrt(x * x + ((y + 0.04) * 1.15) ^ 2) - 0.21, s))
			over(ink, max(tri(x, y, -0.14, 0.06, 0.09, 0.2), tri(x, y, 0.14, 0.06, 0.09, 0.2)))
			over(gold, max(disc(x, y, -0.08, 0, 0.042), disc(x, y, 0.08, 0, 0.042)))
			over(ink, max(box(x, y, -0.08, 0, 0.009, 0.034), box(x, y, 0.08, 0, 0.009, 0.034)))
			over(rose, disc(x, y, 0, -0.075, 0.02))
		end,
		function(x, y) -- mountains and a moon
			over(ink, 1)
			over(cream, disc(x, y, 0.14, 0.2, 0.09))
			over(ink, disc(x, y, 0.1, 0.23, 0.08))
			over(blue, tri(x, y, -0.13, -0.3, 0.3, 0.42))
			over(cream, tri(x, y, -0.13, 0.02, 0.071, 0.1))
			over(sky, tri(x, y, 0.16, -0.3, 0.26, 0.32))
			over(cream, tri(x, y, 0.16, -0.06, 0.065, 0.08))
		end,
		function(x, y) -- a mushroom
			over(sky, 1)
			over(cream, box(x, y, 0, -0.14, 0.055, 0.15))
			over(red, fill(max(sqrt((x * 0.9) ^ 2 + (y + 0.0) ^ 2) - 0.24, -y - 0.01), s))
			over(cream, max(disc(x, y, -0.1, 0.09, 0.035), disc(x, y, 0.03, 0.16, 0.034), disc(x, y, 0.12, 0.06, 0.03)))
			over(green, fill(y + 0.25 + abs(sin(x * 40)) * 0.03, s))
		end,
		function(x, y) -- a fish
			over(cream, 1)
			over(blue, fill(sqrt((x - 0.03) ^ 2 + (y * 1.9) ^ 2) - 0.21, s))
			over(blue, fill(max(abs(y) - (-x - 0.1) * 0.9, -x - 0.3), s) * (if x < -0.1 then 1 else 0))
			over(gold, fill(abs(sqrt((x - 0.03) ^ 2 + (y * 1.4) ^ 2) - 0.1) - 0.012, s))
			over(cream, disc(x, y, 0.14, 0.03, 0.024))
			over(red, max(box(x, y, 0, 0.27, 0.3, 0.014), box(x, y, 0, -0.27, 0.3, 0.014)))
		end,
		function(x, y) -- stamp: a flower
			over(rgb(226, 214, 190), 1)
			over(red, box(x, y, 0, 0, 0.33, 0.37))
			over(cream, star(x, y - 0.06, 0.2, 6, 0.4))
			over(gold, disc(x, y, 0, 0.06, 0.05))
			over(cream, box(x, y, 0, -0.24, 0.012, 0.1))
		end,
		function(x, y) -- stamp: a bird
			over(rgb(226, 214, 190), 1)
			over(green, box(x, y, 0, 0, 0.33, 0.37))
			over(cream, fill(sqrt((x + 0.02) ^ 2 + ((y + 0.02) * 1.4) ^ 2) - 0.15, s))
			over(cream, disc(x, y, 0.1, 0.12, 0.075))
			over(gold, box(x, y, 0.2, 0.12, 0.035, 0.014))
			over(ink, disc(x, y, 0.12, 0.14, 0.014))
			over(sky, fill(sqrt((x + 0.06) ^ 2 + ((y + 0.0) * 1.8) ^ 2) - 0.09, s))
		end,
		function(x, y) -- a clock face
			over(cream, 1)
			local rad, a = sqrt(x * x + y * y), math.atan2(x, y) / pi * 6
			over(ink, fill(abs(rad - 0.46) - 0.01, s))
			local near = abs(a - math.round(a)) * rad * 0.52
			local quarter = math.round(a) % 3 == 0
			over(ink, fill(max(near - (if quarter then 0.02 else 0.009), abs(rad - 0.38) - 0.05), s))
			over(red, fill(abs(rad - 0.27) - 0.004, s))
		end,
		function(x, y) -- a page
			over(rgb(244, 234, 208), 1)
			local line = floor((y + 0.5) * 22)
			local on = (y + 0.5) * 22 % 1
			local len = if line % 6 == 0 then -0.1 + hash(line, 2) * 0.3 else 0.4
			local word = hash(floor((x + 0.5) * 26 + hash(line, 1) * 9), line)
			if on > 0.3 and on < 0.68 and abs(x) < 0.42 and x < len and word > 0.16 and abs(y) < 0.44 then
				over(ink, 0.62 - 0.2 * hash(floor(x * 60), line))
			end
		end,
		function(x, y) -- a tin: leaves in a band
			over(rgb(24, 74, 78), 1)
			local a = (x * 4) % 1 - 0.5
			local d = leaf(a, y * 4, 0, 0.1, 1.2, 0.5, 0.2)
			over(gold, fill(d, 0.05))
			over(gold, max(box(x, y, 0, 0.42, 1, 0.016), box(x, y, 0, -0.42, 1, 0.016)))
			over(red, max(box(x, y, 0, 0.36, 1, 0.012), box(x, y, 0, -0.36, 1, 0.012)))
			over(cream, fill(sqrt((abs(a) - 0.5) ^ 2 + (y * 4 + 0.6) ^ 2) - 0.1, 0.05))
		end,
		function(x, y) -- cross-stitch
			local cx, cy = floor((x + 0.5) * 24) - 12 + 0.5, floor((y + 0.5) * 24) - 12 + 0.5
			over(rgb(238, 226, 200), 1)
			local ax, ay = abs(cx), abs(cy)
			local c: RGB? = nil
			if ax + ay < 5 and ax + ay > 2 then
				c = red
			elseif ax > 9 or ay > 9 then
				c = if (ax + ay) % 3 < 1.5 then blue else nil
			elseif abs(ax - ay) < 1 and ax < 8 then
				c = green
			end
			if c then
				local fx, fy = ((x + 0.5) * 24 % 1) - 0.5, ((y + 0.5) * 24 % 1) - 0.5
				over(c, 1 - edge(0.12, 0.3, abs(abs(fx) - abs(fy))))
			end
		end,
		function(x, y) -- a playing card
			over(rgb(250, 244, 228), 1)
			local function heart(hx: number, hy: number, k: number)
				local p, q = abs(x - hx) / k, (y - hy) / k
				over(red, fill((p * p + (q - 0.8 * sqrt(p + 0.0001)) ^ 2 - 0.9) * k * 0.4, s))
			end
			heart(0, -0.05, 0.17)
			heart(-0.33, 0.33, 0.055)
			heart(0.33, -0.38, 0.055)
			over(red, fill(abs(max(abs(x) - 0.25, abs(y) - 0.4)) - 0.005, s))
		end,
		function(x) -- stripes
			over(cream, 1)
			over(red, 1 - edge(0.2, 0.23, abs((x * 5) % 1 - 0.5)))
		end,
	}
	return function(px, py)
		local cu, cv = floor(px / 256), floor(py / 256)
		local x, y = (px / 256) % 1 - 0.5, 0.5 - (py / 256) % 1
		r, g, b = 1, 1, 1
		draw[cv * 4 + cu + 1](x, y)
		local f = loop(px / 3, py / 3, S // 3, S // 3, 4) * 0.08 + loop(px / 50, py / 50, 20, 20, 7) * 0.1
		local k = 1 + f
		return r * k, g * k, b * k, f * 2, 0.7, 0
	end
end

-- ------------------------------------------------------------ the list
local PETROL = rgb(22, 74, 84)
local skins: { [string]: SurfaceAppearance } = {}
Weave.skins = skins
local jobs: { [string]: () -> SurfaceAppearance? } = {
	wood = function()
		return make("wood", 512, 256, 128, 1.6, wood())
	end,
	brass = function()
		return make("brass", 256, 128, 64, 0.6, metal(rgb(238, 178, 88), 0.3, 1))
	end,
	silver = function()
		return make("silver", 256, 128, 64, 0.5, metal(rgb(216, 222, 230), 0.3, 0.7))
	end,
	velvet = function()
		return make("velvet", 256, 128, 16, 1, velvet())
	end,
	linen = function()
		return make("linen", 256, 256, 16, 1.4, linen())
	end,
	knit = function()
		return make("knit", 256, 256, 16, 2.4, knit())
	end,
	fur = function()
		return make("fur", 256, 256, 16, 1.6, fur())
	end,
	plaster = function()
		return make("plaster", 256, 256, 16, 1.6, plaster())
	end,
	brick = function()
		return make("brick", 512, 256, 16, 1.6, brick())
	end,
	boards = function()
		return make("boards", 1024, 512, 128, 1.2, boards())
	end,
	tiles = function()
		return make("tiles", 512, 256, 128, 1.4, tiles())
	end,
	sprigs = function()
		return make(
			"sprigs",
			512,
			256,
			16,
			0.8,
			sprigs(PETROL, rgb(14, 52, 64), rgb(70, 132, 112), rgb(238, 214, 164), rgb(214, 96, 74))
		)
	end,
	sprigsCold = function()
		return make(
			"sprigsCold",
			512,
			256,
			16,
			0.8,
			sprigs(rgb(92, 108, 138), rgb(74, 90, 122), rgb(134, 150, 176), rgb(214, 220, 230), rgb(166, 128, 150))
		)
	end,
	rug = function()
		return make(
			"rug",
			1024,
			512,
			16,
			1.4,
			rug(rgb(176, 34, 48), rgb(26, 44, 82), rgb(248, 226, 184), rgb(232, 160, 62))
		)
	end,
	prints = function()
		return make("prints", 1024, 256, 16, 0.5, prints())
	end,
}
-- where a print lies: left top and right bottom corner in the picture
function Weave.print(cell: number): (Vector2, Vector2)
	local cu, cv = (cell - 1) % 4, (cell - 1) // 4
	local e = 0.004
	return Vector2.new(cu / 4 + e, cv / 4 + e), Vector2.new((cu + 1) / 4 - e, (cv + 1) / 4 - e)
end

function Weave.load(names: { string })
	for _, name in names do
		local job = jobs[name]
		if job and not skins[name] then
			local t = os.clock()
			local skin = job()
			if skin then
				skins[name] = skin
			end
			Weave.took[name] = os.clock() - t
		end
	end
end
Weave.took = {} :: { [string]: number }

function Weave.get(name: string): SurfaceAppearance?
	return skins[name]
end

return Weave
