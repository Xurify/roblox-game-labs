--!strict
--!native
--!optimize 2
--[[ Every painted piece of the interface, pixel by pixel: wood, brass, gilding, wax, brush strokes. Pure numbers, no
Roblox in here, so that `lune run scripts/art <name>` shows a piece without starting Studio.

A piece is painted flat with a height for each pixel; `render` then lights it from above left and lays a soft shadow under
it, so that everything in the interface has the same light.

  local p = Art.piece("tag")     -> { w, h, data = buffer of RGBA }   nil if there is no such piece
  Art.rest = function() end      called after every row; may wait ]]
local Art = {}
Art.rest = nil :: (() -> ())?

export type Picture = { w: number, h: number, data: buffer }
-- colour 0 to 1, cover 0 to 1, height in pixels, shine 0 to 1
type Pixel = (x: number, y: number) -> (number, number, number, number, number, number)

local floor, abs, max, min, sqrt, sin, cos, exp, atan2, noise, pi =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.cos, math.exp, math.atan2, math.noise, math.pi

local function clamp(x: number, a: number, b: number): number
	return if x < a then a elseif x > b then b else x
end
local function edge(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function hash(a: number, b: number): number
	local s = sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floor(s)
end
local function fbm(x: number, y: number, seed: number): number
	return noise(x, y, seed) * 0.6 + noise(x * 2.1, y * 2.1, seed + 3) * 0.3 + noise(x * 4.3, y * 4.3, seed + 7) * 0.15
end
-- distance to a box with round corners, negative inside
local function box(x: number, y: number, hw: number, hh: number, r: number): number
	local qx, qy = abs(x) - hw + r, abs(y) - hh + r
	local ox, oy = max(qx, 0), max(qy, 0)
	return sqrt(ox * ox + oy * oy) + min(max(qx, qy), 0) - r
end
local function line(px: number, py: number, ax: number, ay: number, bx: number, by: number): number
	local dx, dy = bx - ax, by - ay
	local t = clamp(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy), 0, 1)
	local ox, oy = px - ax - dx * t, py - ay - dy * t
	return sqrt(ox * ox + oy * oy)
end

type Light = { relief: number?, shadow: number?, drop: number?, dark: number?, ambient: number? }

local function render(w: number, h: number, pixel: Pixel, o: Light?): Picture
	local opt: Light = o or {}
	local relief, shadow, dark = opt.relief or 1, opt.shadow or 7, opt.dark or 0.55
	local drop, ambient = opt.drop or 5, opt.ambient or 0.5
	local n = w * h
	local col, high = buffer.create(n * 16), buffer.create(n * 4)
	local rf, wf = buffer.readf32, buffer.writef32
	local rest = Art.rest
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local r: number, g: number, b: number, a: number, z: number, s: number = pixel(x + 0.5, y + 0.5)
			local i = y * w + x
			wf(high, i * 4, z)
			i *= 16
			wf(col, i, r)
			wf(col, i + 4, g)
			wf(col, i + 8, b)
			-- cover and shine in one number
			wf(col, i + 12, floor(clamp(a, 0, 1) * 255 + 0.5) + clamp(s, 0, 0.99))
		end
		if rest then
			rest()
		end
	end
	-- the shadow: the shape itself, blurred twice, a little lower
	local shade: buffer? = nil
	if shadow > 0 then
		local a, b = buffer.create(n * 4), buffer.create(n * 4)
		for i = 0, n - 1 do
			wf(a, i * 4, floor(rf(col, i * 16 + 12)) / 255)
		end
		local q = floor(shadow)
		for _ = 1, 2 do
			for y = 0, h - 1 do
				local sum = 0
				for x = -q, w - 1 do
					if x + q < w then
						sum += rf(a, (y * w + x + q) * 4)
					end
					if x - q - 1 >= 0 then
						sum -= rf(a, (y * w + x - q - 1) * 4)
					end
					if x >= 0 then
						wf(b, (y * w + x) * 4, sum / (q * 2 + 1))
					end
				end
			end
			if rest then
				rest()
			end
			for x = 0, w - 1 do
				local sum = 0
				for y = -q, h - 1 do
					if y + q < h then
						sum += rf(b, ((y + q) * w + x) * 4)
					end
					if y - q - 1 >= 0 then
						sum -= rf(b, ((y - q - 1) * w + x) * 4)
					end
					if y >= 0 then
						wf(a, (y * w + x) * 4, sum / (q * 2 + 1))
					end
				end
			end
			if rest then
				rest()
			end
		end
		shade = a
	end
	local out = buffer.create(n * 4)
	local w8 = buffer.writeu8
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local i = y * w + x
			local both = rf(col, i * 16 + 12)
			local a255 = floor(both)
			local a, s = a255 / 255, both - a255
			local r: number, g: number, b: number = 0, 0, 0
			if a > 0 then
				r = rf(col, i * 16)
				g = rf(col, i * 16 + 4)
				b = rf(col, i * 16 + 8)
				local x0, x1 = max(x - 1, 0), min(x + 1, w - 1)
				local y0, y1 = max(y - 1, 0), min(y + 1, h - 1)
				local nx = (rf(high, (y * w + x0) * 4) - rf(high, (y * w + x1) * 4)) * 0.5 * relief
				local ny = (rf(high, (y0 * w + x) * 4) - rf(high, (y1 * w + x) * 4)) * 0.5 * relief
				local len = sqrt(nx * nx + ny * ny + 1)
				nx = nx / len
				ny = ny / len
				local nz = 1 / len
				-- light from above left; a weak warm one from below keeps the undersides alive
				local lit = max(0, nx * -0.42 + ny * -0.68 + nz * 0.6)
				local back = max(0, nx * 0.4 + ny * 0.8) * 0.16
				local k = ambient + lit * 0.9
				local half: number = max(0, nx * -0.24 + ny * -0.42 + nz * 0.875)
				local shine = half ^ (12 + 60 * s) * s * 1.5
				r = r * (k + back * 1.4) + shine * mix(1, r + 0.35, 0.5)
				g = g * (k + back) + shine * mix(1, g + 0.35, 0.5)
				b = b * (k + back * 0.7) + shine * mix(1, b + 0.35, 0.5)
			end
			if shade and a < 1 then
				local sy = y - drop
				local under = if sy >= 0 then rf(shade, (sy * w + x) * 4) * dark else 0
				local all = a + under * (1 - a)
				if all > 0 then
					r = r * a / all
					g = g * a / all
					b = b * a / all
				end
				a = all
			end
			i *= 4
			w8(out, i, clamp(r, 0, 1) * 255)
			w8(out, i + 1, clamp(g, 0, 1) * 255)
			w8(out, i + 2, clamp(b, 0, 1) * 255)
			w8(out, i + 3, clamp(a, 0, 1) * 255)
		end
		if rest then
			rest()
		end
	end
	return { w = w, h = h, data = out }
end

-- ---------------------------------------------------------------- wood
-- old wood along x: colour factor and height
local function grain(x: number, y: number, seed: number): (number, number)
	local warp = noise(x * 0.011, y * 0.022, seed) * 13 + noise(x * 0.004, y * 0.05, seed + 5) * 9
	local rings = noise(x * 0.0035, (y + warp) * 0.16, seed + 2)
	local fine = noise(x * 0.016, y * 0.85 + warp * 0.3, seed + 4)
	local pore = noise(x * 0.06, y * 1.7, seed + 8)
	local k = 0.93 + rings * 0.42 + fine * 0.2 - max(0, pore - 0.25) * 0.5
	return k, rings * 1.1 + fine * 0.8 - max(0, pore - 0.2) * 1.6
end

type Board = {
	seed: number,
	field: { number }?, -- colour painted on the wood; nil = bare
	rim: { number }?, -- thin painted line
	crook: number?, -- how far the corners are out of true, pixels
	wood: { number }?,
	holes: boolean?, -- two holes with nails for the ropes
	inset: number?,
}
-- a hand-sawn board: no side is quite straight, the edge is worn round, the middle is painted and rubbed off at the rim
local function board(w: number, h: number, o: Board): Pixel
	local pad = 14
	local seed = o.seed
	local crook = o.crook or 5
	local wood = o.wood or { 0.56, 0.35, 0.2 }
	local inset = o.inset or 9
	local hw, hh = w / 2 - pad, h / 2 - pad
	local t0, t1 = (hash(seed, 1) - 0.5) * crook, (hash(seed, 2) - 0.5) * crook
	local b0, b1 = (hash(seed, 3) - 0.5) * crook, (hash(seed, 4) - 0.5) * crook
	local s0, s1 = (hash(seed, 5) - 0.5) * crook * 1.6, (hash(seed, 6) - 0.5) * crook * 1.6
	local field, rim = o.field, o.rim
	return function(px: number, py: number)
		local x, y = px - w / 2, py - h / 2
		local u, v = x / hw, y / hh
		-- straighten the crooked board first, then measure
		local top = mix(t0, t1, (u + 1) / 2) + noise(px * 0.016, seed, 1) * 3.4
		local low = mix(b0, b1, (u + 1) / 2) + noise(px * 0.014, seed, 5) * 3.4
		local left = mix(s0, -s0, (v + 1) / 2) + noise(py * 0.03, seed, 9) * 3
		local right = mix(s1, -s1, (v + 1) / 2) + noise(py * 0.03, seed, 13) * 3
		local yy = y - mix(top, low, (v + 1) / 2)
		local xx = x - mix(left, right, (u + 1) / 2)
		local nick = max(0, noise(px * 0.05, py * 0.05, seed + 20) - 0.28) * 12
		local d = box(xx, yy, hw, hh, 9) + nick * edge(-9, 0, box(xx, yy, hw, hh, 9))
		if d > 1.2 then
			return 0, 0, 0, 0, 0, 0
		end
		local k: number, z: number = grain(px, py, seed)
		local r: number, g: number, b: number = wood[1] * k, wood[2] * k, wood[3] * k
		local shine = 0.12
		-- the ends of the board are darker, the worn rim is lighter
		local worn = edge(-7, -1, d)
		r = r + 0.13 * worn
		g = g + 0.09 * worn
		b = b + 0.05 * worn
		local high = z * 0.55 + 7 * (1 - (edge(-7.5, 0.5, d)) ^ 1.6)
		if field then
			-- paint: thick in the middle, rubbed through near the rim and on the high grain
			local e = -d - inset + fbm(px * 0.05, py * 0.05, seed + 30) * 4 + noise(px * 0.012, py * 0.6, seed + 31) * 3
			local scuff = fbm(px * 0.018, py * 0.05, seed + 40)
			local on = edge(0, 2.2, e) * (1 - 0.75 * edge(0.36, 0.5, scuff))
			local tone = 0.92 + fbm(px * 0.008, py * 0.014, seed + 50) * 0.42 + noise(px * 0.02, py * 0.5, seed) * 0.09
			r = mix(r, field[1] * tone, on)
			g = mix(g, field[2] * tone, on)
			b = mix(b, field[3] * tone, on)
			high += on * 0.9
			shine = mix(shine, 0.3, on)
			if rim then
				local l = abs(e - 8.5 + noise(px * 0.03, py * 0.03, seed + 60) * 1.5)
				local wide: number = 1.35 + noise(px * 0.02, py * 0.02, seed + 61) * 0.9
				local ink = (1 - edge(wide - 0.6, wide + 0.6, l)) * (1 - 0.6 * edge(0.3, 0.45, scuff)) * on
				r = mix(r, rim[1], ink)
				g = mix(g, rim[2], ink)
				b = mix(b, rim[3], ink)
				high += ink * 0.5
			end
		end
		if o.holes then
			for i = -1, 1, 2 do
				local dx, dy = x - i * (hw - 30), y + hh - 17
				local q = sqrt(dx * dx + dy * dy)
				if q < 9 then
					local iron = 1 - edge(6, 7.2, q)
					r = mix(r, 0.3, iron)
					g = mix(g, 0.26, iron)
					b = mix(b, 0.24, iron)
					high = mix(high * (1 - 0.3 * (1 - edge(7, 9, q))), 10 + sqrt(max(0, 49 - q * q)) * 0.7, iron)
					shine = mix(shine, 0.8, iron)
				end
			end
		end
		return r, g, b, clamp(0.5 - d, 0, 1), high, shine
	end
end

-- ---------------------------------------------------------------- brass and gold
-- colour of old gold for a height between 0 (deep, dark and brown) and 1 (rubbed bright)
local function gilt(q: number, x: number, y: number, seed: number): (number, number, number, number)
	local dirt = fbm(x * 0.022, y * 0.022, seed)
	local t = clamp(q + dirt * 0.35, 0, 1)
	local r = mix(0.17, 0.95, t ^ 0.95)
	local g = mix(0.085, 0.69, t ^ 1.1)
	local b = mix(0.055, 0.31, t ^ 1.35)
	local red = edge(0.24, 0.5, noise(x * 0.05, y * 0.05, seed + 9)) * 0.35 -- the red ground shows through where it is worn
	return mix(r, 0.5, red), mix(g, 0.2, red), mix(b, 0.12, red), 0.25 + 0.6 * t
end

-- one leaf of a carved row: u along the row (0 to 1), v across (-1 to 1) -> height 0 to 1
local function leaf(u: number, v: number): number
	local wide: number = sin(u * pi) ^ 0.7 * 0.95
	if abs(v) > wide then
		return 0
	end
	local body: number = sqrt(max(0, 1 - (v / wide) ^ 2))
	local veins = 0.5 + 0.5 * cos((u * 7 + abs(v) * 3.2) * 2)
	local spine = exp(-(v * 9) ^ 2)
	return body * (0.62 + 0.24 * veins) + spine * 0.2
end

Art.Pieces = {} :: { [string]: () -> Picture }
local P = Art.Pieces

local PLUM, PINE = { 0.2, 0.115, 0.16 }, { 0.09, 0.17, 0.19 }
local HONEY, SILVER = { 0.93, 0.66, 0.3 }, { 0.72, 0.83, 0.92 }

P.tag = function()
	return render(320, 92, board(320, 92, { seed = 3, field = PLUM, rim = HONEY }))
end
P.tag2 = function() -- the same for the family in the snow
	return render(320, 92, board(320, 92, { seed = 3, field = PINE, rim = SILVER }))
end
P.chip = function()
	return render(170, 76, board(170, 76, { seed = 8, field = PLUM, crook = 4, inset = 7 }), { shadow = 5, drop = 4 })
end
P.sign = function()
	return render(
		900,
		200,
		board(900, 200, { seed = 5, field = PLUM, rim = HONEY, crook = 10, holes = true, inset = 12 })
	)
end
P.panel = function()
	return render(
		620,
		640,
		board(620, 640, { seed = 11, field = PLUM, rim = HONEY, crook = 12, holes = true, inset = 14 })
	)
end
P.plank = function() -- the button: bare warm wood, light enough for dark letters
	return render(
		440,
		128,
		board(440, 128, { seed = 14, wood = { 0.86, 0.6, 0.33 }, field = { 0.93, 0.72, 0.4 }, crook = 7, inset = 10 })
	)
end
P.beam = function() -- the sash of the window you look through at the start
	return render(1024, 110, function(px, py)
		local k: number, z: number = grain(px, py, 21)
		local v = py / 110
		local round = edge(0, 0.16, v) * (1 - edge(0.84, 1, v))
		local groove = exp(-((v - 0.3) * 22) ^ 2) + exp(-((v - 0.72) * 22) ^ 2)
		local flake = edge(0.16, 0.3, fbm(px * 0.012, py * 0.03, 22))
		local r: number, g: number, b: number =
			mix(0.88, 0.45, flake) * k, mix(0.82, 0.29, flake) * k, mix(0.7, 0.17, flake) * k
		return r, g, b, 1, z * 0.6 + round * 9 - groove * 3 - flake * 1.2, 0.16
	end, { shadow = 0, ambient = 0.36 })
end

P.cap = function() -- the key cap: an ivory key of the piano
	local n = 76
	return render(n, n, function(px, py)
		local x, y = px - n / 2, py - n / 2
		local d = box(x + noise(py * 0.05, 1, 2) * 1.5, y + noise(px * 0.05, 4, 2) * 1.5, 26, 26, 8)
		if d > 1 then
			return 0, 0, 0, 0, 0, 0
		end
		local stain = fbm(px * 0.05, py * 0.03, 4) * 0.12 + noise(px * 0.9, py * 0.05, 6) * 0.035
		local e = edge(-9, 0, d)
		return 0.96 + stain - e * 0.12,
			0.89 + stain - e * 0.17,
			0.74 + stain - e * 0.24,
			clamp(0.5 - d, 0, 1),
			9 * (1 - e ^ 2),
			0.55
	end, { shadow = 4, drop = 4 })
end

-- the lock plate and, on its own, the head of the key that sticks in it
P.lock = function()
	local w: number, h: number = 116, 132
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py - h / 2
		local a = atan2(y, x)
		local wave = cos(a * 8) * 2.4
		local d = sqrt((x / 0.82) ^ 2 + y * y) - 47 - wave
		if d > 1.2 then
			return 0, 0, 0, 0, 0, 0
		end
		local ring = exp(-((d + 13) / 2.4) ^ 2)
		local cut = edge(0, 10, line(x, y, 0, 0, 0, 0.01) - 6) -- the hole
		local screw: number = 99
		for i = -1, 1, 2 do
			screw = min(screw, sqrt(x * x + (y - i * 33) ^ 2))
		end
		local q = 0.5 + 0.35 * ring + 0.25 * edge(-6, 0, -abs(d + 3))
		local r: number, g: number, b: number, s: number = gilt(q * (0.35 + 0.65 * cut), px, py, 31)
		local z = 6 * (1 - edge(-6, 0, d)) + ring * 2.6 - (1 - cut) * 7
		if screw < 5 then
			z += sqrt(25 - screw * screw) * 0.8
			if abs(x + (py - 66) * 0.02) < 0.9 then
				z -= 1.6
				r = r * 0.5
				g = g * 0.5
				b = b * 0.5
			end
		end
		return r, g, b, clamp(0.5 - d, 0, 1), z, s
	end, { shadow = 5, drop = 4 })
end
P.bow = function() -- seen from the front, upright: three rings like a clover, a shaft in the middle
	local w: number, h: number = 88, 128
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py - h / 2
		local body: number = 99
		for i = -1, 1, 2 do
			body = min(body, abs(sqrt((x * 1.06) ^ 2 + (y - i * 26) ^ 2) - 17) - 5.4)
		end
		body = min(body, sqrt(x * x + y * y) - 12.5)
		for i = -1, 1, 2 do
			body = min(body, sqrt(x * x + (y - i * 52) ^ 2) - 6)
			body = min(body, sqrt((x - i * 24) ^ 2 + (abs(y) - 26) ^ 2) - 5)
		end
		if body > 1.2 then
			return 0, 0, 0, 0, 0, 0
		end
		local q = clamp(-body / 6, 0, 1)
		local r: number, g: number, b: number, s: number = gilt(0.45 + q * 0.6, px, py, 37)
		local dot = sqrt(x * x + y * y)
		local z = sqrt(q) * 8 + (if dot < 7 then sqrt(49 - dot * dot) * 0.7 else 0)
		return r, g, b, clamp(0.5 - body, 0, 1), z, s
	end, { shadow = 5, drop = 7, dark = 0.7 })
end

-- ---------------------------------------------------------------- the three candles
P.candle = function()
	local w: number, h: number = 96, 132
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py
		-- wax
		local top = 40 + noise(px * 0.12, 2, 3) * 5 - 3 * exp(-(x / 6) ^ 2) * -1
		local half: number = 13 + noise(py * 0.03, 5, 1) * 1.6
		local run = -99
		for i = 0, 2 do -- drops that ran down
			local cx = -9 + i * 8.5
			local len = 62 + hash(i, 4) * 34
			run = max(run, 4.4 - line(x, y, cx, 44, cx + 1, len))
		end
		local wax = min(half - abs(x), y - top)
		wax = max(wax, run)
		if y > 108 then
			wax = -9
		end
		-- the holder: a dish with a ring to put a finger through
		local dish = 1 - sqrt((x / 32) ^ 2 + ((y - 108) / 8) ^ 2)
		local cup = min(17 - abs(x) - (y - 96) * 0.12, y - 95, 110 - y)
		local ring = 3.6 - abs(sqrt((x - 34) ^ 2 + (y - 104) ^ 2) - 8)
		local foot = 1 - sqrt((x / 20) ^ 2 + ((y - 117) / 5) ^ 2)
		local r: number, g: number, b: number, a: number, z: number, s: number = 0, 0, 0, 0, 0, 0
		if wax > -0.6 then
			local q = clamp(wax / 11, 0, 1)
			local glow = exp(-max(0, y - top) / 22)
			r = 0.95
			g = mix(0.83, 0.86, q)
			b = mix(0.62, 0.7, q)
			r = r + glow * 0.1
			g = g - glow * 0.08
			b = b - glow * 0.28
			a = clamp(wax + 0.5, 0, 1)
			z = sqrt(q) * 10 + max(0, run) * 0.9
			s = 0.35
		end
		local metal = max(dish * 8, cup, ring, foot * 5)
		if metal > -0.5 and (cup > -0.5 or wax < 0 or dish > 0) then
			local q = clamp(metal / 5, 0, 1)
			local br, bg, bb, bs = gilt(0.5 + q * 0.4 - edge(0, 1, (y - 104) / 12) * 0.2, px, py, 41)
			local on = clamp(metal + 0.5, 0, 1)
			r = mix(r, br, on)
			g = mix(g, bg, on)
			b = mix(b, bb, on)
			s = mix(s, bs, on)
			z = mix(z, 6 + sqrt(q) * 6 + (if cup > 0 then sqrt(max(0, 1 - (x / 17) ^ 2)) * 8 else 0), on)
			a = max(a, on)
		end
		-- the wick
		local wick = 1.7 - line(x, y, 0, top + 2, 1.4, 31)
		if wick > -0.5 then
			local on = clamp(wick + 0.5, 0, 1)
			r = mix(r, 0.13, on)
			g = mix(g, 0.09, on)
			b = mix(b, 0.08, on)
			a = max(a, on)
			z = z + on
		end
		return r, g, b, a, z, s
	end, { shadow = 5, drop = 4 })
end
P.flame = function()
	local w: number, h: number = 64, 96
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py
		local v = clamp((y - 14) / 66, 0, 1) -- 0 = tip
		local half: number = 14 * sin(min(1, v * 1.02) ^ 0.72 * pi * 0.94) ^ 0.9
		local bend = sin(v * 3) * 1.6 * (1 - v)
		local d = abs(x - bend) - half
		if y < 14 or y > 80 then
			d = max(d, 5)
		end
		local a = 1 - edge(-3.5, 1.5, d)
		local core = 1 - edge(-10, -3, d + (1 - v) * 7)
		local blue = edge(0.8, 1, v)
		local r = 1
		local g = mix(0.52, 0.96, core)
		local b = mix(0.1, 0.72, core)
		r = mix(r, 0.35, blue * 0.8)
		g = mix(g, 0.5, blue * 0.7)
		b = mix(b, 0.95, blue * 0.7)
		return r * 0.96, g * 0.96, b * 0.96, a * mix(1, 0.75, blue), 0, 0
	end, { shadow = 0, ambient = 0.46 })
end
P.glow = function() -- soft light round anything that burns
	return render(128, 128, function(px, py)
		local d = sqrt((px - 64) ^ 2 + (py - 64) ^ 2) / 64
		local a = max(0, 1 - d) ^ 2.4
		return 1, 1, 1, a, 0, 0
	end, { shadow = 0 })
end
P.smoke = function()
	return render(96, 160, function(px, py)
		local v = py / 160
		local c = 48 + sin(v * 7 + 0.6) * 12 * (1 - v) + noise(v * 5, 3, 1) * 8
		local wide: number = mix(20, 3, v)
		local q = max(0, 1 - abs(px - c) / wide)
		local a = q ^ 1.4 * (0.5 + noise(px * 0.05, py * 0.03, 6) * 0.5) * edge(0, 0.25, v) * (1 - edge(0.9, 1, v))
		return 0.86, 0.84, 0.85, a * 0.8, 0, 0
	end, { shadow = 0 })
end
P.lamp = function() -- the lantern on the small tag
	local w: number, h: number = 72, 92
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py
		local iron = 2.6 - abs(sqrt(x * x + (y - 20) ^ 2) - 11)
		if y > 20 then
			iron = -9
		end
		local roof = min(y - 20, 32 - y, 6 + (y - 20) * 1.35 - abs(x))
		local cage = max(min(3, 1.6 + 2 - abs(abs(x) - 17)), 2 - abs(x))
		cage = min(cage, y - 31, 70 - y)
		local base = min(22 - abs(x), y - 68, 77 - y)
		local m = max(iron, roof, cage, base)
		local glass = min(17 - abs(x), y - 32, 69 - y)
		if m < -0.5 and glass < 0 then
			return 0, 0, 0, 0, 0, 0
		end
		local on = clamp(m + 0.5, 0, 1)
		local r: number, g: number, b: number, s: number = gilt(0.45 + clamp(m / 4, 0, 1) * 0.4, px, py, 51)
		local v = 0.5 + noise(px * 0.05, py * 0.1, 2) * 0.4
		return mix(0.32 * v, r, on),
			mix(0.26 * v, g, on),
			mix(0.27 * v, b, on),
			max(on, 0.85),
			clamp(m, 0, 4) * 1.6,
			mix(0.5, s, on)
	end, { shadow = 4, drop = 3 })
end

-- ---------------------------------------------------------------- brush strokes
-- a long stroke, white, to be tinted. Read from left to right it can be cut anywhere
P.brush = function()
	local w, h = 1024, 48
	return render(w, h, function(px, py)
		local v = (py - h / 2) / (h / 2)
		local wide = 0.72 + noise(px * 0.012, 1, 5) * 0.22 + noise(px * 0.05, 4, 5) * 0.1
		local hair = noise(px * 0.006, py * 0.55, 8) + noise(px * 0.02, py * 1.1, 11) * 0.5
		local a = 1 - edge(wide - 0.2, wide + 0.04, abs(v) + noise(px * 0.09, py * 0.4, 13) * 0.18)
		local dry = edge(0.24, 0.46, hair) * edge(0.2, 0.55, abs(v))
		return 1, 1, 1, a * (1 - dry * 0.8), 0, 0
	end, { shadow = 0, ambient = 0.46 })
end
P.dab = function() -- one fat stroke with ragged ends: behind numbers, and for the direction of a noise
	local w: number, h: number = 384, 176
	return render(w, h, function(px, py)
		local u, v = px / w, (py - h / 2) / (h / 2)
		v += sin(u * 3) * 0.12 - 0.08
		local hair = noise(px * 0.007, py * 0.24, 18) + noise(px * 0.02, py * 0.6, 19) * 0.5
		local ends = edge(0.03, 0.13, u + hair * 0.08) * (1 - edge(0.82, 0.97, u + hair * 0.16))
		local wide: number = 0.62 + noise(px * 0.012, 3, 7) * 0.14
		local a = (1 - edge(wide - 0.08, wide + 0.04, abs(v) + noise(px * 0.06, py * 0.2, 9) * 0.1)) * ends
		local dry = edge(0.24, 0.5, hair + max(0, u - 0.5) * 0.4)
		local tone = 0.95 + hair * 0.14
		return tone, tone, tone, a * (1 - dry * 0.8), hair * 1.4, 0.1
	end, { shadow = 0, ambient = 0.52 })
end

-- edges of the picture: frost and shadow, white, to be tinted
P.veil = function()
	local w: number, h: number = 256, 144
	return render(w, h, function(px, py)
		local x, y = (px / w - 0.5) * 2, (py / h - 0.5) * 2
		local d = (abs(x) ^ 2.6 + abs(y) ^ 2.6) ^ (1 / 2.6)
		local n = fbm(px * 0.05, py * 0.05, 3) * 0.12
		return 1, 1, 1, edge(0.62, 1.28, d + n) ^ 1.25, 0, 0
	end, { shadow = 0 })
end

-- ---------------------------------------------------------------- the double picture frame
--[[ The right half; the left one is the same picture turned round. Measures in studs of the big frame (see Moments/Frame):
the opening goes from x 1 to 17.4 and from y 0 to 11.6 with a round top, the frame from y -4.4 to 16. ]]
Art.Half = { wide = 20.6, low = -4.4, high = 16, x0 = 1, x1 = 17.4, top = 11.6, scale = 44 }
local ROUND = 4.6
P.frame = function()
	local H = Art.Half
	local k = H.scale
	local w: number, h: number = floor(H.wide * k), floor((H.high - H.low) * k)
	local cx, hw = (H.x0 + H.x1) / 2, (H.x1 - H.x0) / 2
	local hh = H.top / 2
	-- distance to the opening and the way along its edge
	local function pane(x: number, y: number): (number, number)
		local dx, dy = x - cx, y - hh
		local r = if dy > 0 then ROUND else 0.5
		local d = box(dx, dy, hw, hh, r)
		local ax, ay = abs(dx) - hw + r, abs(dy) - hh + r
		local sx = if dx < 0 then -1 else 1
		local s: number
		if ax > 0 and ay > 0 then
			-- round the corner: count on from the middle of the side
			s = 40
				+ sx * 20
				+ (atan2(ay, ax) * (r + 1.2)) * (if dy > 0 then 1 else -1)
				+ (if dy > 0 then hh - r else -(hh - r))
		elseif ax > ay then
			s = 40 + sx * 20 + dy
		elseif dy > 0 then
			s = dx
		else
			s = 100 + dx
		end
		return d, s
	end
	return render(w, h, function(px, py)
		local x, y = px / k, H.high - py / k
		local d, s = pane(x, y)
		if d < -0.05 then
			return 0, 0, 0, 0, 0, 0
		end
		-- the outline: round both openings, a foot along the bottom, a crest in the middle of the top
		local out: number = d - 2.5
		out = min(out, box(x, y + 2.9, 19.7 + 0.22 * sin(y * 5), 1.35, 0.4))
		out = min(out, box(x, y + 1, 19.2, 2, 0.8))
		local cd = sqrt((x / 1.25) ^ 2 + (y - 12) ^ 2)
		local ca = atan2(x / 1.25, y - 11.4)
		local crest = cd - 3.3 - 0.2 * abs(cos(ca * 8.5))
		if y > 11 then
			out = min(out, crest)
		end
		local fill = max(abs(x) - 3, y - 12, 9 - y)
		out = min(out, fill)
		for i = 0, 1 do -- a rose on the lower corner, a smaller one on the shoulder
			local rx: number, ry: number, rr: number =
				if i == 0 then 18.6 else 16.4, if i == 0 then -1.2 else 12.2, if i == 0 then 1.75 else 1.25
			local a = atan2(y - ry, x - rx)
			out = min(out, sqrt((x - rx) ^ 2 + (y - ry) ^ 2) - rr - 0.14 * abs(cos(a * 3)))
		end
		if out > 0.03 then
			return 0, 0, 0, 0, 0, 0
		end
		-- the section, from the picture outwards: a row of pearls, a slope, a hollow with leaves, a rope
		local z: number, q: number = 0, 0.5
		if d < 0.4 then
			local u = (s * 2.4) % 1 - 0.5
			local v = (d - 0.2) / 0.2
			local ball = max(0, 1 - (u * 2.1) ^ 2 - v * v)
			z = 6 + sqrt(ball) * 9
			q = -0.02 + sqrt(ball) * 1
		elseif d < 0.75 then
			z = 7 + (d - 0.4) * 34
			q = 0.5 + edge(0.6, 0.75, d) * 0.45
		elseif d < 1.85 then
			local v = (d - 1.3) / 0.55
			local u = (s / 1.35) % 1
			local l = leaf(u, v * 1.02)
			local bud = max(0, 1 - ((((s / 1.35) + 0.5) % 1 - 0.5) * 5) ^ 2 - ((abs(v) - 0.72) * 3.4) ^ 2)
			z = 8 + v * v * 5 + l * 12 + sqrt(bud) * 6
			q = -0.08 + 0.2 * v * v + l * 0.95 + sqrt(bud) * 0.6
		elseif d < 2.5 then
			local v = (d - 2.17) / 0.33
			local rope = 0.5 + 0.5 * cos((s * 3.1 + v * 0.9) * 2 * pi / 1.6)
			local body: number = sqrt(max(0, 1 - v * v))
			z = 9 + body * (10 + rope * 6)
			q = 0.05 + body * (0.3 + 0.65 * rope)
		else
			z = 9
			q = 0.4
		end
		-- the foot
		if y < -1.55 then
			local v = (y + 2.95) / 1.4
			local ribs = 0.5 + 0.5 * cos(x * 2 * pi / 0.62)
			local band = edge(0.62, 0.3, abs(v))
			local fz = 10
				+ band * 3
				+ (1 - band) * 10 * sqrt(max(0, 1 - ((abs(v) - 0.8) / 0.24) ^ 2))
				+ band * ribs * 2.6
			local on = if d > 1.85 then 1 else edge(-1.55, -1.7, y)
			z = mix(z, fz, on)
			q = mix(q, 0.16 + (1 - band) * 0.62 + band * ribs * 0.5, on)
		end
		-- the crest: a shell
		if crest < 0 and y > 11 and d > 0.75 then
			local ribs = abs(cos(ca * 8.5))
			local r = clamp(cd / 3.4, 0, 1)
			local sz: number = 11 + sin(r * pi * 0.8) * 9 + ribs ^ 0.6 * 9 * r
			local sq: number = 0.02 + ribs ^ 0.7 * 0.8 * (0.35 + r * 0.65) + edge(0.8, 1, r) * 0.12
			local eye = sqrt((x / 1.1) ^ 2 + (y - 11.8) ^ 2)
			if eye < 1.05 then
				sz = 20 + sqrt(max(0, 1.1 - eye * eye)) * 12
				sq = 0.95
			end
			local on = edge(0, -0.12, crest)
			z = mix(z, sz, on)
			q = mix(q, sq, on)
		end
		-- the post between the two pictures is a twisted column
		if x < 0.62 and y < 9.6 and y > -1.5 then
			local v = x / 0.62
			local twist = 0.5 + 0.5 * cos((y * 1.25 + v * 0.42) * 2 * pi)
			local body: number = sqrt(max(0, 1 - v * v))
			z = 9 + body * 13 + twist * 7 * body
			q = 0.02 + body * 0.32 + twist * 0.66
		end
		for i = 0, 1 do
			local rx: number, ry: number, rr: number =
				if i == 0 then 18.6 else 16.4, if i == 0 then -1.2 else 12.2, if i == 0 then 1.75 else 1.25
			local rd = sqrt((x - rx) ^ 2 + (y - ry) ^ 2) / rr
			if rd < 1.08 then
				local a = atan2(y - ry, x - rx)
				-- two rings of petals with a vein each, a button in the middle
				local o1 = abs(cos(a * 3))
				local o2 = abs(cos(a * 3 + pi / 2))
				local e1 = clamp((1.06 - rd) / 0.5, 0, 1)
				local outer = o1 ^ 0.45 * sin(e1 * pi * 0.62) * (1 - 0.18 * exp(-((1 - o1) * 60) ^ 2))
				local small = 0.4 + 0.24 * o2
				local e2 = clamp((small - rd) / 0.3, 0, 1)
				local rz = 13 + outer * 13
				local rq = 0.02 + outer * 0.85
				if e2 > 0 then
					local up = o2 ^ 0.4 * sin(e2 * pi * 0.6)
					rz = 16 + up * 13
					rq = 0.05 + up * 0.85
				end
				local button = 1 - (rd / 0.17) ^ 2
				if button > 0 then
					rz = 24 + sqrt(button) * 11
					rq = 0.55 + 0.4 * sqrt(button)
				end
				z = rz
				q = rq
			end
		end
		z *= edge(0.03, -0.3, out) * 0.55 + 0.45
		local r: number, g: number, b: number, shine: number = gilt(q, px, py, 61)
		-- dirt in the deep places, a warm rub on the high ones
		return r, g, b, clamp(0.5 - out * k, 0, 1), z, shine
	end, { shadow = 12, drop = 9, dark = 0.75, relief = 0.8 })
end
P.plate = function() -- brass, engraved round the rim: carries the number under the pictures
	local w: number, h: number = 420, 176
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py - h / 2
		local d = box(x, y, w / 2 - 14, h / 2 - 14, 4)
		local bite = 22 - sqrt((abs(x) - w / 2 + 14) ^ 2 + (abs(y) - h / 2 + 14) ^ 2) -- the corners are cut out round
		d = max(d, bite)
		if d > 1 then
			return 0, 0, 0, 0, 0, 0
		end
		local brush = noise(px * 0.012, py * 1.6, 3) * 0.1 + noise(px * 0.05, py * 0.6, 4) * 0.04
		local tarn = edge(0.05, 0.5, fbm(px * 0.014, py * 0.02, 7)) * 0.22 + edge(-26, 0, d) * 0.2
		local k = 1 + brush - tarn
		local rim = exp(-((d + 11) / 1.7) ^ 2)
		local r: number, g: number, b: number = 0.87 * k, 0.66 * k, 0.33 * k
		local z = 6 * (1 - edge(-7, 0, d)) - rim * 2.6
		for i = -1, 1, 2 do
			local q = sqrt((abs(x) - w / 2 + 34) ^ 2 + y * y)
			if q < 6 then
				z += sqrt(36 - q * q) * 0.8 - (if abs(y - (px - w / 2 - i * (w / 2 - 34)) * 0.5) < 1 then 2 else 0)
			end
		end
		return r * (1 - rim * 0.45), g * (1 - rim * 0.5), b * (1 - rim * 0.5), clamp(0.5 - d, 0, 1), z, 0.62
	end, { shadow = 5, drop = 4, dark = 0.8 })
end
P.label = function()
	local w: number, h: number = 340, 76
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py - h / 2
		local d = box(x, y, w / 2 - 10, h / 2 - 12, 24)
		if d > 1 then
			return 0, 0, 0, 0, 0, 0
		end
		local k = 1 + noise(px * 0.012, py * 1.6, 13) * 0.1 - edge(-14, 0, d) * 0.22
		local z = 5 * (1 - edge(-5, 0, d))
		local q = sqrt((abs(x) - w / 2 + 26) ^ 2 + y * y)
		if q < 4 then
			z += sqrt(16 - q * q) * 0.8
		end
		return 0.87 * k, 0.66 * k, 0.33 * k, clamp(0.5 - d, 0, 1), z, 0.6
	end, { shadow = 4, drop = 3, dark = 0.8 })
end

-- ---------------------------------------------------------------- the wall behind the frame and the piano it stands on
P.wall = function()
	local n = 256 -- repeats
	return render(n, n, function(px, py)
		local cell = 128
		local row = floor(py / cell)
		local x = ((px + (row % 2) * cell / 2) % cell - cell / 2) / (cell / 2)
		local y = (py % cell - cell / 2) / (cell / 2)
		-- a pear on a stem between leaves
		local ax = abs(x)
		local pear = sqrt((ax / 0.2) ^ 2 + ((y - 0.12) / 0.27) ^ 2) - 1
		pear = min(pear, sqrt((ax / 0.12) ^ 2 + ((y + 0.2) / 0.22) ^ 2) - 1)
		local ink = 1 - edge(-0.08, 0.05, pear)
		for i = 0, 2 do
			local a = 0.6 + i * 0.75
			local lx, ly = ax - 0.16 - i * 0.05, y - 0.42 + i * 0.36
			local u, v = lx * cos(a) - ly * sin(a) * 1, lx * sin(a) + ly * cos(a)
			ink = max(ink, leaf(clamp(u / 0.52, 0, 1), v / 0.13) * 1.1)
		end
		ink = max(ink, 1 - edge(0.012, 0.03, abs(ax - 0.05 * sin(y * 6)) + (if y > -0.4 then 9 else 0)))
		local tone = 0.9 + fbm(px * 0.03, py * 0.03, 3) * 0.1
		local t = clamp(ink, 0, 1) * 0.8
		return mix(0.215, 0.42, t) * tone,
			mix(0.12, 0.23, t) * tone,
			mix(0.16, 0.2, t) * tone,
			1,
			t * 1.4,
			0.18 + t * 0.2
	end, { shadow = 0, ambient = 0.42 })
end
P.top = function() -- polished dark wood with a lace cloth hanging over its edge
	local w: number, h: number = 1024, 150
	return render(w, h, function(px, py)
		local k: number, z: number = grain(px, py, 71)
		local r: number, g: number, b: number = 0.27 * k, 0.135 * k, 0.09 * k
		local s = 0.5
		local fall = 44 + abs(sin(px * pi / 64)) * 24 -- scallops
		local e = fall - py
		if e > 0 then
			local u, v = (px % 64) / 64 - 0.5, py - 20
			local fx, fy = u * 64, v - 17
			local a = atan2(fy, fx)
			local ring = (a / (pi / 4) + 0.5) % 1 - 0.5 -- eight small holes round one, like a flower
			local far = sqrt(fx * fx + fy * fy)
			local hole = min(far - 3.4, sqrt((far - 11.5) ^ 2 + (ring * (pi / 4) * far) ^ 2) - 2.5)
			local on = edge(0, 1.4, e) * edge(-0.6, 0.6, hole)
			local thread = 0.94 + (sin(px * 2.2) * sin(py * 2.2)) * 0.05 + noise(px * 0.03, 1, 1) * 0.12
			r = mix(r * 0.55, 0.93 * thread, on)
			g = mix(g * 0.55, 0.86 * thread, on)
			b = mix(b * 0.55, 0.74 * thread, on)
			z = mix(0, 4 + exp(-(e - 3) ^ 2 / 5) * 2 + exp(-(hole - 2) ^ 2 / 2) * 1.6 + sin(px * 0.05) * 3, on)
			s = mix(s, 0.05, on)
		else
			local dark = 1 - 0.5 * exp(e / 9)
			r = r * dark
			g = g * dark
			b = b * dark
		end
		return r, g, b, 1, z, s
	end, { shadow = 0, ambient = 0.44 })
end

-- ---------------------------------------------------------------- the score: the house, sawn out of wood and painted
--[[ Windows are where the light comes from: `Art.Windows` lists the middle of each one in pixels of this picture. ]]
-- the sky over both seasons, seen from the garden: winter on the left, autumn on the right
-- only = 0: winter alone, 1: autumn alone
local function sky(w: number, h: number, only: number?): Picture
	local big = 960 / w -- drawn as if it were 960 wide
	local ground = 366 -- below this it is hidden behind the garden
	return render(w, h, function(px0, py0)
		local x, y = px0 * big, py0 * big
		local u, v = x / 960, clamp(y / ground, 0, 1)
		-- clouds are drawn out sideways, and the two skies flow into each other along them
		local drift = fbm(x / 260, y / 74, 11)
		local side: number = only or edge(0.36, 0.66, u + drift * 0.2)
		local v17 = v ^ 1.7
		local r = mix(mix(0.045, 0.36, v17), mix(0.2, 0.98, v ^ 1.5), side)
		local g = mix(mix(0.085, 0.56, v17), mix(0.07, 0.52, v * v), side)
		local b = mix(mix(0.22, 0.78, v ^ 1.5), mix(0.17, 0.2, v), side)
		-- stars, more of them high up on the cold side
		local cx, cy = floor(x / 19), floor(y / 19)
		if hash(cx, cy) > 0.62 + side * 0.3 + v * 0.34 then
			local px, py = (cx + 0.2 + 0.6 * hash(cy, cx + 5)) * 19, (cy + 0.2 + 0.6 * hash(cx + 9, cy)) * 19
			local d = sqrt((x - px) ^ 2 + (y - py) ^ 2)
			local s = exp(-(d / (0.7 + 1.1 * hash(cx, cy + 3))) ^ 2) * (0.5 + 0.5 * hash(cx + 2, cy))
			r += s
			g += s * 0.98
			b += s * 0.9
		end
		-- the moon and its ring of light
		local mx, my = x - 262, y - 216
		local md = sqrt(mx * mx + my * my)
		local halo = (exp(-md / 62) * 0.5 + exp(-((md - 62) / 16) ^ 2) * 0.05) * (1 - side)
		r += halo * 0.62
		g += halo * 0.82
		b += halo
		local disc = if only == 1 then 0 else edge(25.5, 23.5, md)
		local face = 0.93 + 0.1 * fbm(x / 13, y / 13, 5)
		r = mix(r, face, disc)
		g = mix(g, face * 0.985, disc)
		b = mix(b, face * 0.9, disc)
		-- the sun has just gone down behind the hill
		local sx, sy = (x - 742) / 1.7, y - 352
		local sun = exp(-sqrt(sx * sx + sy * sy) / 82) * side
		r += sun * 0.62
		g += sun * 0.44
		b += sun * 0.1
		-- three bands of cloud with a lit rim, laid on with a broad brush
		for i = 1, 3 do
			local n = (if i == 1 then -24 else 0)
				+ fbm(x / (150 + i * 30) + i * 9, i * 3.3, 21) * 62
				+ fbm(x / 34, y / 26, 31 + i) * 15
			local top = y - (70 + i * 74 + n)
			local c = edge(-2, 5, top) * edge(62, 6, top) * edge(-0.12, 0.22, noise(x / 190, i * 7.7, 3) + 0.08)
			if c > 0 then
				local rim = exp(-(max(top, 0) / 6) ^ 2) * 0.75
				local k = c * 0.62 * edge(26, 60, md)
				r = mix(r, mix(mix(0.2, 0.52, side), mix(0.72, 1, side), rim), k)
				g = mix(g, mix(mix(0.31, 0.17, side), mix(0.85, 0.68, side), rim), k)
				b = mix(b, mix(mix(0.52, 0.22, side), mix(1, 0.36, side), rim), k)
			end
		end
		-- hills: snow with firs on the left, a wood of round trees on the right
		for i = 1, 2 do
			local far = i == 1
			local hill = (if far then 318 else 344)
				+ sin(x / (if far then 96 else 61) + i * 2) * 10
				+ noise(x / 50, i) * 8
			local step = if far then 15 else 24
			local n = floor(x / step)
			local k = hash(n, i * 5)
			local dx = (x - (n + 0.5) * step) / (step * 0.5)
			local tall = if k > 0.2 then step * (1 + k * 1.1) else 0
			local wood: number = only or edge(0.44, 0.54, u)
			local top = if wood > 0.5
				then hill - tall * 0.42 * sqrt(max(0, 1 - dx * dx)) - (5 + 9 * abs(noise(x / 17, i * 3.7))) + noise(
					x / 4,
					y / 4,
					i
				) * 4
				else hill - tall * (1 - abs(dx)) + (((hill - y) * 3.2 / step) % 1) * 3
			local c = edge(-1, 1.2, y - top)
			local snow = edge(-1, 2, y - hill)
			local d = if far then 0.82 else 0.48
			local kk = mix(0.75 + 0.5 * k, 1, snow)
			r = mix(r, mix(mix(0.3, 0.62, snow), mix(0.62, 0.5, snow) * kk, wood) * d, c)
			g = mix(g, mix(mix(0.44, 0.76, snow), mix(0.26, 0.22, snow) * kk, wood) * d, c)
			b = mix(b, mix(mix(0.6, 0.98, snow), mix(0.17, 0.16, snow), wood) * d, c)
		end
		local cloth = fbm(x / 40, y / 5, 77) * 0.035
		return clamp(r + cloth, 0, 1), clamp(g + cloth, 0, 1), clamp(b + cloth, 0, 1), 1, 0, 0
	end, { relief = 0, shadow = 0 })
end
function Art.Pieces.sky(): Picture
	return sky(768, 349)
end
function Art.Pieces.sky1(): Picture
	return sky(576, 262, 1)
end
function Art.Pieces.sky2(): Picture
	return sky(576, 262, 0)
end

Art.Windows = {} :: { { number } }
do
	local W = Art.Windows
	for row, floor_ in { { 150, 5, 44, 0 }, { 104, 5, 41, 3 }, { 62, 3, 38, -4 } } do
		for i = 1, floor_[2] do
			local x = 170 + (i - (floor_[2] + 1) / 2) * floor_[3] + floor_[4]
			table.insert(W, { x, floor_[1] + sin(i * 2.3 + row) * 2.4, (hash(i, row) - 0.5) * 9 })
		end
	end
	table.insert(W, { 171, 26, 3 })
end
P.house = function()
	local w: number, h: number = 340, 214
	return render(w, h, function(px, py)
		-- a little crooked: everything leans to the right further up
		local x = px - 170 - (180 - py) * 0.045 - sin(py * 0.03) * 2.5
		local y = py + sin(px * 0.028) * 2.2
		local body: number = max(abs(x) - 112 - (180 - y) * 0.05, 74 - y, y - 184)
		local mid = max(abs(x) - 70, 44 - y, y - 120)
		-- roofs
		local slope = abs(x)
		local low = max(slope - 138, y - 88, (44 + max(0, slope - 56) * 0.5) - y)
		local peak = max(slope * 0.86 - (y - 4) * 1.02, y - 66)
		peak = max(peak, 6 - y)
		local tower = max(abs(x - 62) - 9, 12 - y, y - 62)
		local ground =
			max(abs(px - 170) - 156, 178 + noise(px * 0.05, 1, 1) * 4 - y, y - 200 - noise(px * 0.02, 2, 1) * 6)
		local d = min(body, mid, low, peak, tower, ground)
		if d > 1.2 then
			return 0, 0, 0, 0, 0, 0
		end
		local k: number, z: number = grain(px, py, 81)
		local snow = edge(10, -10, px - 170 + noise(py * 0.05, 3, 1) * 26) -- winter left, autumn right, as from the garden
		local r: number, g: number, b: number, s: number = 0, 0, 0, 0.18
		if ground < 0.5 and y > 176 then
			local n = 0.88 + noise(px * 0.12, py * 0.12, 5) * 0.3
			r = mix(0.72, 0.9, snow) * n
			g = mix(0.38, 0.95, snow) * n
			b = mix(0.13, 1, snow) * n
			z += 5
		elseif tower < 0.5 and peak > 0 then
			local brick = if (y % 9 < 1.4) or ((x + floor(y / 9) * 7) % 13 < 1.4) then 0.6 else 1
			r = 0.52 * brick
			g = 0.27 * brick
			b = 0.22 * brick
			z += brick * 3
			if y < 17 then
				r = 0.93
				g = 0.97
				b = 1
			end
		elseif low < 0.5 and y < 86 and not (mid < 0 and y > 66) or peak < 0.5 then
			-- shingles in rows
			local row = floor(y / 11)
			local off = (row % 2) * 9
			local cell = ((x + off) % 18) / 18
			local bottom = (y % 11) / 11
			local tile = 0.72 + hash(floor((x + off) / 18), row) * 0.42
			local gap = edge(0, 0.1, cell) * edge(1, 0.9, cell) * (0.55 + 0.45 * edge(0, 0.24, bottom))
			r = 0.46 * tile * gap
			g = 0.2 * tile * gap
			b = 0.27 * tile * gap
			z += bottom * 5 * gap + 6
			local cap = edge(0.1, 0.3, noise(px * 0.06, py * 0.1, 8) + snow * 0.62 - 0.3 - bottom * 0.1)
			r = mix(r, 0.9, cap)
			g = mix(g, 0.95, cap)
			b = mix(b, 1, cap)
			z += cap * 3
			s = 0.25
		else
			local plank = (y % 13) / 13
			local seam = edge(0, 0.12, plank)
			local v = k * (0.6 + 0.4 * seam)
			r = mix(0.86, 0.55, snow) * v
			g = mix(0.57, 0.63, snow) * v
			b = mix(0.28, 0.74, snow) * v
			z = z * 0.5 + seam * 2
			for _, bx in { -112, -58, 58, 112 } do
				if abs(x - bx * (1 + (180 - y) * 0.0004)) < 4 then
					r = 0.36 * k
					g = 0.2 * k
					b = 0.14 * k
					z = z + 4
				end
			end
			if abs(y - 126) < 3.4 then
				r = 0.36 * k
				g = 0.2 * k
				b = 0.14 * k
				z = z + 4
			end
		end
		-- dusk: the windows are what shines
		r *= 0.62
		g *= 0.58
		b *= 0.66
		-- window frames, dark glass
		for _, q in Art.Windows do
			local wx, wy = px - q[1], py - q[2]
			if abs(wx) < 15 and abs(wy) < 18 then
				local round = box(wx, wy, 11, 14, 7)
				if round < 0 then
					local glass = edge(-3.4, -4.6, round)
					local bar = 1 - edge(0.8, 1.8, min(abs(wx), abs(wy - 1)))
					local on = glass * (1 - bar)
					local wood = 0.98 * k
					r = mix(0.66 * wood, 0.07, on)
					g = mix(0.54 * wood, 0.05, on)
					b = mix(0.38 * wood, 0.09, on)
					z = mix(12, 3, on)
					s = mix(0.2, 0.7, on)
				elseif round < 3 then
					r = r * 0.6
					g = g * 0.6
					b = b * 0.6
				end
			end
		end
		z += 6 * (1 - edge(-6, 0.5, d))
		return r, g, b, clamp(0.5 - d, 0, 1), z, s
	end, { shadow = 6, drop = 5 })
end
P.pane = function() -- a lit window, white, to be tinted
	return render(28, 34, function(px, py)
		local x, y = px - 14, py - 17
		local d = box(x, y, 7.2, 10.2, 4.5)
		local bar = edge(0.7, 1.7, min(abs(x), abs(y - 1)))
		local v = 1 - (y + 10) / 40
		return v, v, v, clamp(0.5 - d, 0, 1) * mix(0.25, 1, bar), 0, 0
	end, { shadow = 0, ambient = 0.46 })
end

P.rope = function() -- hangs up signs; repeats downwards
	return render(18, 64, function(px, py)
		local v = (px - 9) / 5.5
		if abs(v) > 1.1 then
			return 0, 0, 0, 0, 0, 0
		end
		local strand = 0.5 + 0.5 * cos((py / 16 + v * 0.45) * 2 * pi)
		local k = 0.62 + strand * 0.5
		return 0.72 * k,
			0.55 * k,
			0.34 * k,
			clamp((1 - abs(v)) * 5.5 + 0.5, 0, 1),
			sqrt(max(0, 1 - v * v)) * 5 + strand * 2,
			0.05
	end, { shadow = 2, drop = 2 })
end
P.leaf = function() -- white, to be tinted: honey, copper, plum
	return render(64, 64, function(px, py)
		local u, v = px / 64, (py - 32) / 32
		local wide: number = sin(clamp((u - 0.08) / 0.8, 0, 1) * pi) ^ 0.8 * 0.72 * (0.86 + 0.14 * abs(cos(u * 17)))
		local stalk = u > 0.84 and abs(v) < 0.07
		if abs(v) > wide and not stalk then
			return 0, 0, 0, 0, 0, 0
		end
		local vein = exp(-(v * 22) ^ 2) + 0.6 * exp(-(((u * 9 + abs(v) * 2.4) % 1 - 0.5) * 9) ^ 2)
		local k = 1 - vein * 0.3
		return k, k, k, clamp((wide - abs(v)) * 20 + 0.2, 0, 1), vein * 2 + abs(v) * 6, 0.1
	end, { shadow = 0, ambient = 0.55 })
end
P.flake = function()
	return render(48, 48, function(px, py)
		local x, y = (px - 24) / 22, (py - 24) / 22
		local d = sqrt(x * x + y * y)
		local a = (atan2(y, x) / (pi / 3)) % 1 - 0.5
		local along, off = d * cos(a * pi / 3), abs(d * sin(a * pi / 3))
		local arm = off - 0.05
		for i = 1, 2 do
			local t = along - 0.28 * i - 0.06
			arm = min(arm, abs(off - t * 0.9) - 0.04 + (if t < 0 or t > 0.34 then 1 else 0))
		end
		local ice = 1 - edge(-0.02, 0.05, arm)
		return 1, 1, 1, max(ice * (1 - edge(0.86, 1, d)), max(0, 1 - d) ^ 2 * 0.5), 0, 0
	end, { shadow = 0 })
end

P.disc = function() -- a turned wooden button for thumbs, brass ring round it
	local n = 176
	return render(n, n, function(px, py)
		local x, y = px - n / 2, py - n / 2
		local q = sqrt(x * x + y * y)
		local d = q - 76
		if d > 1 then
			return 0, 0, 0, 0, 0, 0
		end
		if q > 62 then
			local v = (q - 69) / 7
			local body: number = sqrt(max(0, 1 - v * v))
			local r: number, g: number, b: number, s: number = gilt(0.1 + body * 0.75, px, py, 91)
			return r, g, b, clamp(0.5 - d, 0, 1), 6 + body * 9, s
		end
		local k: number, z: number = grain(px, py, 92)
		local tone = 0.95 + fbm(px * 0.02, py * 0.02, 93) * 0.3
		local on = 1 - edge(54, 58, q + noise(px * 0.06, py * 0.06, 2) * 4)
		local r: number, g: number, b: number =
			mix(0.56 * k, 0.2 * tone, on), mix(0.35 * k, 0.115 * tone, on), mix(0.2 * k, 0.16 * tone, on)
		return r, g, b, 1, z * 0.6 + 10 - (q / 62) ^ 3 * 6 + on, 0.3
	end, { shadow = 6, drop = 5 })
end
P.stud = function() -- brass knob
	local n = 72
	return render(n, n, function(px, py)
		local x, y = px - n / 2, py - n / 2
		local q = sqrt(x * x + y * y)
		if q > 27 then
			return 0, 0, 0, 0, 0, 0
		end
		local rim = exp(-((q - 22) / 1.6) ^ 2)
		local r: number, g: number, b: number, s: number = gilt(0.72 - rim * 0.5, px, py, 95)
		return r, g, b, clamp(26.5 - q, 0, 1), sqrt(max(0, 1 - (q / 27) ^ 2)) * 16 - rim * 3, s
	end, { shadow = 4, drop = 4 })
end
P.cog = function()
	local n = 84
	return render(n, n, function(px, py)
		local x, y = px - n / 2, py - n / 2
		local q, a = sqrt(x * x + y * y), atan2(y, x)
		local tooth = edge(-0.25, 0.25, cos(a * 8))
		local d = max(q - 25 - tooth * 7, 10 - q)
		if d > 1 then
			return 0, 0, 0, 0, 0, 0
		end
		local rim = exp(-((q - 18) / 1.8) ^ 2)
		local r: number, g: number, b: number, s: number =
			gilt(0.7 - rim * 0.45 - (1 - tooth) * edge(22, 26, q) * 0.2, px, py, 97)
		return r, g, b, clamp(0.5 - d, 0, 1), 7 * (1 - edge(-5, 0, d)) - rim * 2, s
	end, { shadow = 4, drop = 4 })
end
P.rail = function() -- a groove in the wood, lined with brass
	local w: number, h: number = 340, 40
	return render(w, h, function(px, py)
		local x, y = px - w / 2, py - h / 2
		local d = box(x, y, w / 2 - 6, 11, 11)
		if d > 1 then
			return 0, 0, 0, 0, 0, 0
		end
		local r: number, g: number, b: number, s: number = gilt(0.62, px, py, 99)
		local deep = edge(-4, -6, d)
		local v = 0.9 + noise(px * 0.03, py * 0.5, 1) * 0.3
		return mix(r, 0.1 * v, deep),
			mix(g, 0.06 * v, deep),
			mix(b, 0.07 * v, deep),
			clamp(0.5 - d, 0, 1),
			mix(5 * (1 - edge(-3, 0, d)), -5, deep),
			mix(s, 0.1, deep)
	end, { shadow = 0 })
end

P.board = function() -- over the porch: carries the name of the game
	return render(
		1024,
		200,
		board(1024, 200, { seed = 27, field = { 0.215, 0.105, 0.15 }, rim = HONEY, crook = 14, inset = 13 }),
		{ shadow = 0 }
	)
end

return Art
