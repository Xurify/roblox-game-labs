--!strict
--!native
--[[ The surfaces of the house, painted in code: colour, relief, gloss and metal (SurfaceAppearance).

  Skins.load(names, step?)   paints them, yields; step() after each one
  Skins.get(name)            SurfaceAppearance to clone, or nil

  A ground is painted first, then motifs are stamped on it; every picture repeats at its edges.
  The live pictures count against the client's budget of 80 MB, 4 bytes per pixel: all of these take about 24 MB. ]]
local AssetService = game:GetService("AssetService")

local Skins = {}
Skins.slice = 0.1 -- seconds of painting per frame while loading

local floor, abs, max, min, sqrt, sin, cos, clamp, noise, pi =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.cos, math.clamp, math.noise, math.pi

export type RGB = { number }
local function c(hex: string): RGB
	local k = Color3.fromHex(hex)
	return { k.R, k.G, k.B }
end
local function mix(a: RGB, b: RGB, t: number): RGB
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end
local function step(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function hash(a: number, b: number): number
	local s = sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floor(s)
end
-- noise that repeats after sx, sy cells
local function loop(x: number, y: number, sx: number, sy: number, seed: number): number
	local fx, fy = (x % sx) / sx, (y % sy) / sy
	x %= sx
	y %= sy
	local ox, oy = seed * 7.13, seed * 3.7
	local a = noise(x + ox, y + oy, seed) * (1 - fx) + noise(x - sx + ox, y + oy, seed) * fx
	local b = noise(x + ox, y - sy + oy, seed) * (1 - fx) + noise(x - sx + ox, y - sy + oy, seed) * fx
	return a * (1 - fy) + b * fy
end

local clock = os.clock()
local function rest()
	if os.clock() - clock > Skins.slice then
		task.wait()
		clock = os.clock()
	end
end

-- ---------------------------------------------------------------- a canvas
type Canvas = { n: number, r: buffer, g: buffer, b: buffer, h: buffer, ro: buffer, me: buffer, metal: boolean }
type Ground = (u: number, v: number, px: number, py: number) -> (number, number, number, number, number, number)

local function canvas(n: number, ground: Ground): Canvas
	local k: Canvas = {
		n = n,
		r = buffer.create(n * n * 4),
		g = buffer.create(n * n * 4),
		b = buffer.create(n * n * 4),
		h = buffer.create(n * n * 4),
		ro = buffer.create(n * n * 4),
		me = buffer.create(n * n * 4),
		metal = false,
	}
	local w = buffer.writef32
	for y = 0, n - 1 do
		rest()
		for x = 0, n - 1 do
			local r, g, b, h, ro, me = ground((x + 0.5) / n, (y + 0.5) / n, x, y)
			local i = (y * n + x) * 4
			w(k.r, i, r)
			w(k.g, i, g)
			w(k.b, i, b)
			w(k.h, i, h)
			w(k.ro, i, ro)
			w(k.me, i, me)
			k.metal = k.metal or me > 0
		end
	end
	return k
end

type Ink = { h: number?, ro: number?, me: number?, soft: number?, a: number? }
-- Paints where d(x, y) < 0. x, y and d are in parts of the picture (0 to 1), measured from the middle cx, cy.
local function stamp(
	k: Canvas,
	cx: number,
	cy: number,
	reach: number,
	color: RGB,
	d: (number, number) -> number,
	ink: Ink?
)
	local o: Ink = ink or {}
	local n = k.n
	local soft = (o.soft or 1.2) / n
	local alpha = o.a or 1
	local h, ro, me = o.h, o.ro, o.me
	if me then
		k.metal = true
	end
	local rd, wr = buffer.readf32, buffer.writef32
	local function toward(buf: buffer, i: number, v: number, a: number)
		local old = rd(buf, i)
		wr(buf, i, old + (v - old) * a)
	end
	rest()
	for y = floor((cy - reach) * n), floor((cy + reach) * n) do
		for x = floor((cx - reach) * n), floor((cx + reach) * n) do
			local dist = d((x + 0.5) / n - cx, (y + 0.5) / n - cy)
			if dist < soft then
				local a = clamp(0.5 - dist / soft * 0.5, 0, 1) * alpha
				local i = ((y % n) * n + (x % n)) * 4
				toward(k.r, i, color[1], a)
				toward(k.g, i, color[2], a)
				toward(k.b, i, color[3], a)
				if h then
					toward(k.h, i, h, a)
				end
				if ro then
					toward(k.ro, i, ro, a)
				end
				if me then
					toward(k.me, i, me, a)
				end
			end
		end
	end
end

-- shapes: signed distances, negative inside
local function disc(r: number): (number, number) -> number
	return function(x, y)
		return sqrt(x * x + y * y) - r
	end
end
local function oval(rx: number, ry: number, turn: number): (number, number) -> number
	local s, co = sin(turn), cos(turn)
	local m = min(rx, ry)
	return function(x, y)
		local u, v = (x * co + y * s) / rx, (y * co - x * s) / ry
		return (sqrt(u * u + v * v) - 1) * m
	end
end
-- a leaf that starts at the middle and points along `turn`
local function leaf(len: number, wide: number, turn: number, bite: number?): (number, number) -> number
	local s, co = sin(turn), cos(turn)
	local lobes = bite or 0
	return function(x, y)
		local u, v = (x * co + y * s) / len, abs(y * co - x * s)
		if u < 0 or u > 1 then
			return 1
		end
		local half = wide * sin(pi * u ^ 0.8) ^ 0.75
		if lobes > 0 then
			half *= 0.72 + 0.28 * abs(cos(u * pi * lobes))
		end
		return v - half
	end
end
local function line(x0: number, y0: number, x1: number, y1: number, w: number): (number, number) -> number
	local vx, vy = x1 - x0, y1 - y0
	local l = vx * vx + vy * vy
	return function(x, y)
		local t = clamp(((x - x0) * vx + (y - y0) * vy) / l, 0, 1)
		local dx, dy = x - x0 - vx * t, y - y0 - vy * t
		return sqrt(dx * dx + dy * dy) - w
	end
end
local function star(r: number, points: number, turn: number, thin: number?): (number, number) -> number
	local t = thin or 0.45
	return function(x, y)
		local a = (math.atan2(y, x) + turn) / (2 * pi) * points
		local q = abs(a - math.round(a)) * 2 -- 0 at a point, 1 between two
		local edge = r * (1 - (1 - t) * q ^ 0.8)
		return (sqrt(x * x + y * y) - edge) * 0.7
	end
end
-- ---------------------------------------------------------------- from a canvas to a SurfaceAppearance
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
local function bake(n: number, buf: buffer): Content
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	assert(img, "no room for a picture")
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
	return Content.fromObject(img)
end
-- A SurfaceAppearance with a full picture hides the colours of the mesh. These surfaces are a thin dark wash over them
-- instead: their picture is only shadow, as strong as its transparency says. The number is the grey that stays clear.
local TINT: { [string]: number } =
	{ wood = 0.96, plaster = 0.98, boards = 0.9, cloth = 0.98, velvet = 0.98, metal = 1, shingle = 0.95 }
-- nm, gm: size of the relief map and of the gloss map; relief: how many pixels high a step from 0 to 1 is
local function finish(name: string, k: Canvas, nm: number, gm: number, relief: number): SurfaceAppearance?
	local n = k.n
	local ok, result = pcall(function(): SurfaceAppearance
		local out = buffer.create(n * n * 4)
		local tint = TINT[name]
		for i = 0, n * n - 1 do
			if i % 65536 == 0 then
				rest()
			end
			local function byte(b: buffer): number
				return floor(clamp(buffer.readf32(b, i * 4), 0, 1) * 255)
			end
			if tint then
				local grey = (byte(k.r) + byte(k.g) + byte(k.b)) / 3 / tint
				buffer.writeu32(out, i * 4, floor(clamp(255 - grey, 0, 255)) * 16777216 + 0x0C0610)
			else
				buffer.writeu32(out, i * 4, 0xFF000000 + byte(k.b) * 65536 + byte(k.g) * 256 + byte(k.r))
			end
		end
		local z = shrink(k.h, n, nm)
		local normal = buffer.create(nm * nm * 4)
		for y = 0, nm - 1 do
			rest()
			local up, down = ((y - 1) % nm) * nm, ((y + 1) % nm) * nm
			for x = 0, nm - 1 do
				local left, right = (x - 1) % nm, (x + 1) % nm
				local dx = (buffer.readf32(z, (y * nm + right) * 4) - buffer.readf32(z, (y * nm + left) * 4))
					* relief
					/ 2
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
		local function grey(from: buffer): Content
			local small = shrink(from, n, gm)
			local g = buffer.create(gm * gm * 4)
			for i = 0, gm * gm - 1 do
				buffer.writeu32(
					g,
					i * 4,
					0xFF000000 + floor(clamp(buffer.readf32(small, i * 4), 0, 1) * 255) * 0x010101
				)
			end
			return bake(gm, g)
		end
		local maps: { [string]: Content? } = {
			ColorMap = bake(n, out),
			NormalMap = bake(nm, normal),
			RoughnessMap = grey(k.ro),
			MetalnessMap = if k.metal then grey(k.me) else nil,
		}
		return (AssetService :: any):CreateSurfaceAppearanceAsync(maps)
	end)
	if not ok then
		warn("[Skins] " .. name .. ": " .. tostring(result))
		return nil
	end
	local skin = result :: SurfaceAppearance
	skin.Name = name
	return skin
end

-- ---------------------------------------------------------------- grounds
-- grey surfaces take the colour of the mesh; coloured ones keep their own
local function wood(u: number, v: number): (number, number, number, number, number, number)
	local bend = loop(u * 3, v * 2, 3, 2, 4) * 0.4
	local rings = abs(((u + bend * 0.6) * 9 % 1) - 0.5) * 2
	local fine = loop(u * 80, v * 4, 80, 4, 6)
	local streak = loop(u * 22, v * 2, 22, 2, 11)
	local k = 0.8 + 0.13 * step(0.05, 0.9, rings) + fine * 0.2 + streak * 0.16
	return k * 1.02, k, k * 0.96, fine * 0.4 + streak * 0.3, 0.42 + fine * 0.16 - streak * 0.1, 0
end
-- old wall paint with the marks of the brush
local function plaster(u: number, v: number): (number, number, number, number, number, number)
	local big = loop(u * 4, v * 4, 4, 4, 3)
	local fine = loop(u * 40, v * 14, 40, 14, 5)
	local k = 0.92 + big * 0.14 + fine * 0.07
	return k, k, k, big * 0.6 + fine * 0.35, 0.82, 0
end
local function paper(a: RGB, b: RGB): Ground
	return function(u, v)
		local silk = loop(u * 110, v * 9, 110, 9, 2)
		local age = loop(u * 3, v * 3, 3, 3, 8)
		local t = clamp(0.5 + age * 0.9 + silk * 0.3, 0, 1)
		local k = 1 + silk * 0.14
		return (a[1] + (b[1] - a[1]) * t) * k,
			(a[2] + (b[2] - a[2]) * t) * k,
			(a[3] + (b[3] - a[3]) * t) * k,
			silk * 0.25,
			0.78,
			0
	end
end
-- woven cloth, threads over and under
local function weave(count: number, deep: number): Ground
	return function(u, v)
		local x, y = u * count, v * count
		local fx, fy = x % 1 - 0.5, y % 1 - 0.5
		local over = (floor(x) + floor(y)) % 2 == 0
		local h = if over then 1 - fx * fx * 3.4 else 1 - fy * fy * 3.4
		local k = 0.86 + 0.14 * h * deep + loop(u * 5, v * 5, 5, 5, 4) * 0.14
		return k, k, k, h * 0.5, 0.92, 0
	end
end

-- ---------------------------------------------------------------- the pictures
local TEAL, DEEP, COPPER, HONEY, CREAM, PLUM, BERRY, INK =
	c("23605B"), c("17413F"), c("C67A3A"), c("E8AC4C"), c("F3E3BF"), c("6B2F47"), c("8E3B48"), c("231A22")
local GOLDEN: Ink = { h = 0.8, ro = 0.34, me = 0.65 }

local JOBS: { [string]: () -> SurfaceAppearance? } = {
	wood = function()
		return finish("wood", canvas(512, wood), 256, 128, 1.6)
	end,
	plaster = function()
		return finish("plaster", canvas(256, plaster), 256, 32, 1.4)
	end,
	-- floor boards: 8 boards on 8 studs, each with its own grain; boards run along v
	boards = function()
		local n = 8
		return finish(
			"boards",
			canvas(768, function(u, v)
				local x = u * n
				local id = floor(x)
				local f = x - id
				local cut = hash(id, 3)
				local along = (v + cut) % 1
				local id2 = id + (if along > 0.5 then 40 else 0)
				local tone = hash(id2, 7)
				local r, _, _, h = wood((f * 0.35 + hash(id2, 1)) % 1, (v * 2 + hash(id2, 2)) % 1)
				local seam = min(f, 1 - f) * 1.0
				local joint = min(abs(along - 0.5), min(along, 1 - along)) * 8
				local gap = step(0.012, 0.05, min(seam, joint))
				local edge = step(0, 0.14, min(seam, joint))
				-- two nails at each joint
				local nail = 1
				local dx = min(abs(f - 0.25), abs(f - 0.75))
				if dx < 0.05 then
					local dy = min(min(abs(along - 0.02), abs(along - 0.48)), min(abs(along - 0.52), abs(along - 0.98)))
						* 8
					nail = step(0.03, 0.045, sqrt(dx * dx + dy * dy))
				end
				local k = r * (0.74 + 0.36 * tone) * (0.25 + 0.75 * gap) * (0.9 + 0.1 * edge) * (0.4 + 0.6 * nail)
				local warm = (tone - 0.5) * 0.1
				return k * (1 + warm),
					k,
					k * (1 - warm),
					edge * 1.1 + h * 0.35 + gap * 0.6,
					0.36 + (1 - edge) * 0.3 - h * 0.15,
					0
			end),
			384,
			192,
			2.2
		)
	end,
	-- the hall: big tiles, cream and oxblood, worn in the middle
	chequer = function()
		local a, b, a2, b2 = c("E9D8B4"), c("6E2A30"), c("CDB489"), c("40181F")
		return finish(
			"chequer",
			canvas(512, function(u, v)
				local x, y = u * 4, v * 4
				local ix, iy = floor(x), floor(y)
				local fx, fy = x - ix, y - iy
				local dark = (ix + iy) % 2 == 1
				local id = hash(ix, iy + 9)
				local cloud = loop(u * 7 + id * 0, v * 7, 7, 7, 3 + (if dark then 5 else 0))
				local vein = abs(loop(u * 5, v * 5, 5, 5, 21) + cloud * 0.3)
				local base = if dark then b else a
				local deep = if dark then b2 else a2
				local t = clamp(0.35 + cloud * 0.9 + (id - 0.5) * 0.5, 0, 1)
				local e = min(min(fx, 1 - fx), min(fy, 1 - fy))
				local joint = step(0.012, 0.03, e)
				local soft = step(0, 0.09, e)
				local k = (0.35 + 0.65 * joint)
					* (0.92 + 0.08 * soft)
					* (1 + step(0.03, 0, vein) * (if dark then 0.5 else -0.12))
				local m = mix(base, deep, t)
				return m[1] * k,
					m[2] * k,
					m[3] * k,
					soft * 0.9 + cloud * 0.12 + (id - 0.5) * 0.2,
					0.26 + (1 - joint) * 0.5 + cloud * 0.2,
					0
			end),
			256,
			256,
			2
		)
	end,
	-- the hall and its stairs: oak branches in copper on petrol
	oak = function()
		local k = canvas(512, paper(TEAL, DEEP))
		local light = c("2F7A70")
		for _, p in { { 0.25, 0.25, 1 }, { 0.75, 0.75, -1 } } do
			local x, y, s = p[1], p[2], p[3]
			-- the branch: two strokes in an S
			local last: { number }? = nil
			for i = 0, 10 do
				local t = i / 10
				local q = { s * 0.085 * sin(t * 2 * pi), 0.42 - t * 0.84 }
				if last then
					stamp(k, x, y, 0.45, COPPER, line(last[1], last[2], q[1], q[2], 0.0065), GOLDEN)
				end
				last = q
			end
			for i = 0, 8 do
				local t = 0.05 + i / 8 * 0.9
				local bx, by = x + s * 0.085 * sin(t * 2 * pi), y + 0.42 - t * 0.84
				local side = if i % 2 == 0 then 1 else -1
				local turn = -pi / 2 + side * (0.95 + 0.12 * (i % 3))
				local len = 0.175 - 0.007 * i
				stamp(k, bx, by, 0.2, light, leaf(len, 0.06, turn, 3.6), { h = 0.5 })
				stamp(k, bx, by, 0.2, COPPER, function(px, py)
					return abs(leaf(len, 0.06, turn, 3.6)(px, py)) - 0.0042
				end, GOLDEN)
				stamp(k, bx, by, 0.2, COPPER, line(0, 0, cos(turn) * len * 0.8, sin(turn) * len * 0.8, 0.0028), GOLDEN)
			end
			-- acorns
			for _, q in { { -0.02, 0.23, 0.5 }, { 0.06, -0.03, -0.4 }, { -0.05, -0.27, 0.3 } } do
				local ax, ay = x + s * q[1], y + q[2]
				stamp(k, ax, ay, 0.08, HONEY, oval(0.02, 0.031, s * q[3]), { h = 1, ro = 0.4 })
				stamp(k, ax + s * sin(q[3]) * 0.02, ay - 0.02, 0.08, COPPER, oval(0.026, 0.014, s * q[3]), GOLDEN)
			end
		end
		for _, p in { { 0.75, 0.25 }, { 0.25, 0.75 } } do
			stamp(k, p[1], p[2], 0.09, COPPER, star(0.05, 4, 0, 0.3), GOLDEN)
			stamp(k, p[1], p[2], 0.06, DEEP, disc(0.008))
		end
		return finish("oak", k, 256, 256, 2)
	end,
	-- the parlour: large birds among leaves
	birds = function()
		local k = canvas(512, paper(PLUM, c("4B1F36")))
		local leafy, gold, rose, blue = c("9A5A4C"), c("D9994A"), c("E7C7A0"), c("5C7F8C")
		for _, p in { { 0.27, 0.26, 1 }, { 0.77, 0.76, -1 } } do
			local x, y, s = p[1], p[2], p[3]
			for i = 0, 9 do -- the bough it sits on
				local t0, t1 = i / 10 - 0.5, (i + 1) / 10 - 0.5
				stamp(
					k,
					x,
					y + 0.115,
					0.36,
					leafy,
					line(t0 * 0.6, 0.03 * sin(t0 * 7) * s, t1 * 0.6, 0.03 * sin(t1 * 7) * s, 0.0075),
					{ h = 0.5 }
				)
				local turn = (if i % 2 == 0 then -1.05 else 1.15) + (i % 3) * 0.2
				stamp(
					k,
					x + t0 * 0.6,
					y + 0.115 + 0.03 * sin(t0 * 7) * s,
					0.12,
					leafy,
					leaf(0.095, 0.02, turn),
					{ h = 0.5 }
				)
			end
			local function part(
				dx: number,
				dy: number,
				reach: number,
				col: RGB,
				d: (number, number) -> number,
				ink: Ink?
			)
				stamp(k, x + dx * s, y + dy, reach, col, function(px, py)
					return d(px * s, py)
				end, ink)
			end
			for i = -2, 2 do -- tail
				part(-0.07, 0.045, 0.24, if i % 2 == 0 then gold else blue, leaf(0.2, 0.017, 2.5 + i * 0.13), GOLDEN)
			end
			part(0, 0, 0.16, rose, oval(0.11, 0.064, 0.42), { h = 0.9, ro = 0.6 })
			part(0.082, -0.075, 0.08, rose, disc(0.043), { h = 0.9, ro = 0.6 })
			part(0.118, -0.075, 0.08, gold, leaf(0.05, 0.013, 0.12), GOLDEN)
			part(0.092, -0.084, 0.03, INK, disc(0.0085), { h = 1 })
			part(0.095, -0.087, 0.03, CREAM, disc(0.0028))
			for i = -1, 1 do -- crest
				part(0.072, -0.108, 0.08, gold, leaf(0.055, 0.007, -1.75 + i * 0.35), GOLDEN)
			end
			for i = 0, 4 do -- wing feathers
				part(
					0.03 - i * 0.012,
					-0.018 + i * 0.011,
					0.16,
					if i % 2 == 0 then blue else gold,
					leaf(0.135 - i * 0.012, 0.021, 2.72 - i * 0.07),
					{ h = 0.95, ro = 0.5 }
				)
			end
			for i = 0, 2 do
				part(0.05, 0.02 + i * 0.012, 0.06, BERRY, disc(0.006))
			end
			part(0.0, 0.08, 0.06, gold, line(0, -0.02, 0.012, 0.035, 0.0045))
			part(0.03, 0.075, 0.06, gold, line(0, -0.02, 0.012, 0.035, 0.0045))
		end
		for _, p in { { 0.77, 0.27 }, { 0.27, 0.77 } } do -- a blossom between two birds
			for i = 0, 5 do
				local a = i / 6 * 2 * pi
				stamp(k, p[1], p[2], 0.09, BERRY, leaf(0.07, 0.022, a), { h = 0.6 })
				stamp(k, p[1], p[2], 0.09, gold, leaf(0.045, 0.004, a), GOLDEN)
			end
			stamp(k, p[1], p[2], 0.04, gold, disc(0.016), GOLDEN)
		end
		return finish("birds", k, 256, 256, 2)
	end,
	-- the nursery: night with stars, moons and small kites
	night = function()
		local k = canvas(512, paper(c("44679A"), c("2F4C80")))
		local pale = c("F4E2AE")
		local spots = {
			{ 0.16, 0.2, 0.05 },
			{ 0.66, 0.13, 0.034 },
			{ 0.42, 0.45, 0.04 },
			{ 0.9, 0.42, 0.05 },
			{ 0.17, 0.72, 0.034 },
			{ 0.6, 0.74, 0.052 },
			{ 0.88, 0.88, 0.03 },
			{ 0.38, 0.93, 0.026 },
		}
		for i, p in spots do
			stamp(k, p[1], p[2], 0.08, pale, star(p[3], 5, 0.3 * i, 0.42), { h = 0.8, ro = 0.5 })
		end
		stamp(k, 0.4, 0.18, 0.12, HONEY, function(x, y)
			return max(sqrt(x * x + y * y) - 0.07, 0.066 - sqrt((x - 0.035) ^ 2 + (y + 0.018) ^ 2))
		end, { h = 0.8 })
		stamp(k, 0.8, 0.62, 0.12, HONEY, function(x, y)
			return max(sqrt(x * x + y * y) - 0.055, 0.052 - sqrt((x + 0.028) ^ 2 + (y + 0.014) ^ 2))
		end, { h = 0.8 })
		for i = 0, 30 do
			stamp(k, hash(i, 2), hash(i, 5), 0.02, pale, disc(0.0026 + 0.003 * hash(i, 8)))
		end
		return finish("night", k, 128, 32, 1.6)
	end,
	-- the landing: climbing leaves between stripes
	vine = function()
		local a, b = c("C08F35"), c("A87628")
		local green, red = c("4C6B45"), c("A8452F")
		local k = canvas(512, function(u, v)
			local r, g, b2, h, ro = paper(a, b)(u, v, 0, 0)
			local s = abs(((u * 2) % 1) - 0.5) * 2
			local dark = 1 - 0.13 * step(0.6, 0.62, s)
			local thread = 1 - 0.35 * (1 - step(0.008, 0.016, abs(s - 0.66)))
			return r * dark * thread, g * dark * thread, b2 * dark * thread, h, ro, 0
		end)
		for _, x in { 0.25, 0.75 } do
			local flip = if x < 0.5 then 1 else -1
			for i = 0, 15 do
				local t0, t1 = i / 16, (i + 1) / 16
				local x0, x1 = 0.045 * sin(t0 * 4 * pi) * flip, 0.045 * sin(t1 * 4 * pi) * flip
				stamp(k, x + x0, t0, 0.1, green, line(0, 0, x1 - x0, 1 / 16, 0.005), { h = 0.6 })
				local side = if i % 2 == 0 then 1 else -1
				stamp(k, x + x0, t0, 0.13, green, leaf(0.09, 0.025, -pi / 2 + side * 1.05), { h = 0.7 })
				stamp(k, x + x0, t0, 0.13, c("7B9A5C"), leaf(0.075, 0.003, -pi / 2 + side * 1.05), { h = 0.8 })
				if i % 4 == 1 then
					for q = 0, 4 do
						stamp(
							k,
							x + x0 - side * 0.045,
							t0 + 0.02,
							0.06,
							red,
							leaf(0.036, 0.014, q / 5 * 2 * pi),
							{ h = 0.9 }
						)
					end
					stamp(k, x + x0 - side * 0.045, t0 + 0.02, 0.03, CREAM, disc(0.008), { h = 1 })
				end
			end
		end
		return finish("vine", k, 256, 32, 1.8)
	end,
	-- the bedroom: loose roses on faded pink
	rose = function()
		local k = canvas(512, paper(c("C98474"), c("B06A62")))
		local red, dark, green = c("9C3040"), c("742233"), c("55704F")
		for i, p in { { 0.25, 0.22 }, { 0.75, 0.47 }, { 0.25, 0.72 }, { 0.75, 0.97 } } do
			local r = if i % 2 == 1 then 0.075 else 0.06
			for q = 0, 4 do
				stamp(k, p[1], p[2], 0.2, green, leaf(r * 2, r * 0.42, q / 5 * 2 * pi + i), { h = 0.5 })
				stamp(k, p[1], p[2], 0.2, c("88A070"), leaf(r * 1.8, 0.003, q / 5 * 2 * pi + i), { h = 0.6 })
			end
			stamp(k, p[1], p[2], 0.12, red, function(x, y)
				return sqrt(x * x + y * y) - r * (1 + 0.1 * cos(math.atan2(y, x) * 5 + i))
			end, { h = 0.9 })
			stamp(k, p[1], p[2], 0.12, dark, function(x, y) -- the petals roll into a spiral
				local d = sqrt(x * x + y * y)
				if d > r * 0.9 then
					return 1
				end
				local s = (d / r * 2.6 - math.atan2(y, x) / (2 * pi)) % 1
				return (abs(s - 0.5) - 0.13) * r * 0.3
			end, { h = 0.6 })
		end
		for i = 0, 11 do
			local x, y = (i % 4) * 0.25 + 0.06 * (i % 3), hash(i, 3)
			stamp(k, x, y, 0.02, CREAM, disc(0.007), { h = 0.7 })
		end
		return finish("rose", k, 256, 32, 1.8)
	end,
	-- the kitchen: painted tiles, four kinds
	tiles = function()
		local blue, white = c("2C5C8F"), c("F2EBDA")
		local k = canvas(512, function(u, v)
			local x, y = u * 4, v * 4
			local fx, fy = x % 1, y % 1
			local id = hash(floor(x), floor(y))
			local e = min(min(fx, 1 - fx), min(fy, 1 - fy))
			local joint, soft = step(0.012, 0.03, e), step(0, 0.1, e)
			local glaze = loop(u * 16, v * 16, 16, 16, 5)
			local tone = (0.45 + 0.55 * joint) * (0.93 + 0.1 * id + glaze * 0.05)
			return white[1] * tone,
				white[2] * tone,
				white[3] * tone * (0.96 + 0.06 * id),
				soft + (id - 0.5) * 0.25 + glaze * 0.12,
				if joint > 0.5 then 0.16 else 0.8,
				0
		end)
		for iy = 0, 3 do
			for ix = 0, 3 do
				local x, y = (ix + 0.5) / 4, (iy + 0.5) / 4
				local kind = (ix + iy * 2) % 4
				local shade: Ink = { a = 0.88 }
				if kind == 0 then
					for q = 0, 7 do
						stamp(k, x, y, 0.1, blue, leaf(0.075, 0.014, q / 8 * 2 * pi), shade)
					end
					stamp(k, x, y, 0.03, white, disc(0.014))
				elseif kind == 1 then -- a ship
					stamp(k, x, y + 0.03, 0.09, blue, function(px, py)
						return max(abs(px) - 0.055 + py * 0.8, abs(py) - 0.014)
					end, shade)
					stamp(k, x, y - 0.025, 0.09, blue, function(px, py)
						return max(px - 0.03 - py * 0.4, max(-px + 0.002, abs(py) - 0.04)) * 0.8
					end, shade)
					stamp(k, x, y - 0.02, 0.09, blue, function(px, py)
						return max(-px - 0.028 - py * 0.4, max(px + 0.006, abs(py) - 0.033)) * 0.8
					end, { a = 0.55 })
					stamp(k, x, y + 0.06, 0.1, blue, function(px, py)
						return abs(py - 0.006 * sin(px * 90)) - 0.003
					end, shade)
				elseif kind == 2 then -- a tree
					stamp(k, x, y + 0.03, 0.09, blue, line(0, -0.02, 0, 0.045, 0.005), shade)
					for q = 0, 5 do
						stamp(
							k,
							x + cos(q * 1.05) * 0.028,
							y - 0.02 + sin(q * 1.05) * 0.024,
							0.05,
							blue,
							disc(0.018),
							{ a = 0.6 }
						)
					end
				else -- a hare
					stamp(k, x, y + 0.02, 0.08, blue, oval(0.043, 0.024, -0.2), shade)
					stamp(k, x + 0.042, y - 0.005, 0.05, blue, disc(0.016), shade)
					stamp(k, x + 0.036, y - 0.015, 0.06, blue, leaf(0.048, 0.007, -1.9), shade)
					stamp(k, x + 0.042, y - 0.015, 0.06, blue, leaf(0.045, 0.007, -1.5), shade)
				end
				for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
					stamp(
						k,
						x + q[1] * 0.112,
						y + q[2] * 0.112,
						0.04,
						blue,
						leaf(0.034, 0.008, math.atan2(-q[2], -q[1])),
						shade
					)
				end
			end
		end
		return finish("tiles", k, 256, 256, 1.6)
	end,
	-- a whole rug: borders, a field, a tree of life in the middle. Read from 0 to 1 on both sides.
	rug = function()
		local red, navy, gold, cream, green = c("8C2B2E"), c("1F2B45"), c("D9973F"), c("EFDDB6"), c("4B7362")
		local k = canvas(768, function(u, v)
			local x, y = u * 13, v * 9 -- studs
			local e = min(min(x, 13 - x), min(y, 9 - y)) + (hash(floor(u * 170), floor(v * 118)) - 0.5) * 0.045
			local col = red
			if e < 0.18 then
				col = navy
			elseif e < 0.3 or (e >= 1.35 and e < 1.47) then
				col = gold
			elseif e < 1.35 then
				col = navy
				-- a running row of leaves
				local onLong = min(y, 9 - y) < min(x, 13 - x)
				local s = if onLong then x else y
				local q = (e - 0.82)
				local w = q - 0.26 * sin(s * pi * 2 / 1.3)
				if abs(w) < 0.045 then
					col = gold
				end
				local f = (s % 0.65) - 0.325
				local side = if (s // 0.65) % 2 == 0 then 1 else -1
				local d = abs(q + side * 0.18) / 0.15 + abs(f) / 0.2
				if d < 1 then
					col = if d < 0.45 then cream else red
				end
			elseif e < 1.6 then
				col = cream
			else
				-- small diamonds all over the field
				local a, b = (x + y * 1.35) % 1.1, (x - y * 1.35) % 1.1
				if min(a, b) < 0.07 then
					col = c("742024")
				elseif abs(a - 0.55) < 0.09 and abs(b - 0.55) < 0.09 then
					col = gold
				end
				-- the middle: a pointed medallion in rings
				local m = abs(x - 6.5) / 3.6 + abs(y - 4.5) / 2.5
				m += 0.05 * cos(math.atan2(y - 4.5, x - 6.5) * 12)
				if m < 1 then
					col = if m > 0.94
						then gold
						elseif m > 0.86 then cream
						elseif m > 0.6 then navy
						elseif m > 0.56 then gold
						else green
				end
			end
			local tu, tv = u * 117, v * 81
			local knot = 1 - ((tu % 1 - 0.5) ^ 2 + (tv % 1 - 0.5) ^ 2) * 1.5
			local wear = 1 + loop(u * 6, v * 6, 6, 6, 3) * 0.28
			local t = (0.7 + 0.34 * knot) * wear
			return col[1] * t, col[2] * t, col[3] * t, knot, 0.95, 0
		end)
		for i = 0, 7 do
			local a = i / 8 * 2 * pi
			stamp(k, 0.5, 0.5, 0.16, if i % 2 == 0 then cream else gold, function(x, y)
				return leaf(if i % 2 == 0 then 1.35 else 0.95, 0.2, a)(x * 13, y * 9) / 13
			end)
		end
		stamp(k, 0.5, 0.5, 0.1, red, function(x, y)
			return (sqrt((x * 13) ^ 2 + (y * 9) ^ 2) - 0.34) / 13
		end)
		return finish("rug", k, 384, 16, 0.9)
	end,
	cloth = function()
		return finish("cloth", canvas(256, weave(32, 1)), 256, 16, 1.3)
	end,
	velvet = function()
		return finish(
			"velvet",
			canvas(256, function(u, v, px, py)
				local n = loop(u * 6, v * 6, 6, 6, 9)
				local f = hash(px // 2, py // 2)
				local k = 0.86 + n * 0.2 + f * 0.1
				return k, k, k, f * 0.4, 0.84, 0
			end),
			128,
			16,
			1
		)
	end,
	-- metal with fingerprints: the mesh gives the colour (brass, copper, iron)
	metal = function()
		return finish(
			"metal",
			canvas(256, function(u, v)
				local n = loop(u * 7, v * 7, 7, 7, 9)
				local s = loop(u * 90, v * 4, 90, 4, 2)
				local k = 0.95 + n * 0.16
				return k, k, k, s * 0.14 + n * 0.3, 0.24 + n * 0.26 + s * 0.08, 1
			end),
			128,
			128,
			0.8
		)
	end,
	-- quilt: patches with stitches
	quilt = function()
		local dyes = { c("A93B35"), c("E2A348"), c("2F6660"), c("EBDCB9"), c("7A3550"), c("5C7F9C"), c("C96F3C") }
		return finish(
			"quilt",
			canvas(512, function(u, v)
				local x, y = u * 6, v * 6
				local ix, iy = floor(x), floor(y)
				local fx, fy = x - ix - 0.5, y - iy - 0.5
				local id = floor(hash(ix + 1, iy + 3) * 7)
				local col = dyes[id % 7 + 1]
				local kind = floor(hash(ix + 7, iy + 1) * 4)
				local other = dyes[(id + 3) % 7 + 1]
				local diamond = kind == 0 and abs(fx) + abs(fy) < 0.32
				local striped = kind == 1 and (fx * 5) % 1 < 0.3
				local dotted = kind == 2 and ((fx * 5) % 1 - 0.5) ^ 2 + ((fy * 5) % 1 - 0.5) ^ 2 < 0.05
				if diamond or striped or dotted then
					col = other
				end
				local e = 0.5 - max(abs(fx), abs(fy))
				local puff = sqrt(clamp(e * 5, 0, 1))
				local s = if abs(fx) > abs(fy) then fy else fx
				local stitch = abs(e - 0.06) < 0.012 and (s * 9) % 1 < 0.55
				local k = (0.55 + 0.45 * step(0, 0.03, e)) * (0.9 + 0.12 * hash(floor(u * 180), floor(v * 180)))
				if stitch then
					return 0.95, 0.9, 0.8, puff, 0.9, 0
				end
				return col[1] * k, col[2] * k, col[3] * k, puff, 0.95, 0
			end),
			256,
			16,
			3
		)
	end,
	-- the roof: rounded shingles, no two alike
	shingle = function()
		return finish(
			"shingle",
			canvas(512, function(u, v)
				local rows, cols = 8, 6
				local y = v * rows
				local best, bh, bt = 0.2, 0, 0
				for k = 0, 1 do -- the row above lies over this one
					local iy = floor(y) - k
					local off = (iy % 2) * 0.5
					local x = u * cols + off
					local ix = floor(x)
					local fx, fy = x - ix - 0.5, y - iy
					local id = hash(ix % cols, iy % rows)
					local long = 1.18 + id * 0.16
					local tip = long - fx * fx * 1.1
					if fy < tip and abs(fx) < 0.47 then
						local grain = loop(u * 60, v * 6, 60, 6, 7)
						local e = min(tip - fy, 0.47 - abs(fx))
						best = (0.62 + 0.42 * id + grain * 0.22)
							* (0.72 + 0.28 * step(0, 0.1, e))
							* (0.7 + 0.3 * step(0, 0.5, fy))
						bh, bt = 0.35 + fy * 0.6 + grain * 0.15, id
						break
					end
				end
				return best * (1 + (bt - 0.5) * 0.16), best, best * (1 - (bt - 0.5) * 0.1), bh, 0.72, 0
			end),
			512,
			32,
			3
		)
	end,
	-- the ground: fallen leaves over dark earth, and snow with fine glitter
	leaves = function()
		local dyes = { c("C9632A"), c("E0963A"), c("A8402B"), c("8A5A2C"), c("D9B04A"), c("74432A") }
		local k = canvas(512, function(u, v)
			local n = loop(u * 12, v * 12, 12, 12, 3)
			return 0.24 + n * 0.1, 0.17 + n * 0.09, 0.09 + n * 0.04, n * 0.2, 1, 0.18 -- rough and a little metal: against the low sun they shine gold and not grey
		end)
		for i = 1, 420 do
			local col = mix(dyes[i % 6 + 1], c("3A2418"), hash(i, 9) * 0.45 * (1 - i / 420) + 0.05)
			local len, turn = 0.05 + 0.035 * hash(i, 4), hash(i, 5) * 2 * pi
			local x, y = hash(i, 1), hash(i, 2)
			stamp(
				k,
				x,
				y,
				0.09,
				col,
				leaf(len, len * 0.34, turn, if i % 3 == 0 then 3 else 0),
				{ h = 0.3 + i / 420 * 0.7 }
			)
			stamp(k, x, y, 0.09, mix(col, CREAM, 0.3), leaf(len * 0.9, 0.0018, turn))
		end
		return finish("leaves", k, 256, 32, 0.8)
	end,
	snow = function()
		return finish(
			"snow",
			canvas(256, function(u, v, px, py)
				local n = loop(u * 5, v * 5, 5, 5, 3)
				local g = hash(px, py)
				local k = 0.93 + n * 0.1
				return k * 0.96, k * 0.98, k, n + g * 0.25, if g > 0.985 then 0.12 else 0.85, 0
			end),
			256,
			256,
			1
		)
	end,
}

local made: { [string]: SurfaceAppearance } = {}
Skins.names = {} :: { string }
for name in JOBS do
	table.insert(Skins.names, name)
end
table.sort(Skins.names)

function Skins.load(names: { string }, tick: (() -> ())?)
	for _, name in names do
		if not made[name] then
			local skin = JOBS[name]()
			if skin then
				made[name] = skin
			end
		end
		if tick then
			tick()
		end
	end
end

function Skins.get(name: string): SurfaceAppearance?
	return made[name]
end

return Skins
