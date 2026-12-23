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
local function put(c: RGB, o: RGB, k: number)
	c[1] += (o[1] - c[1]) * k
	c[2] += (o[2] - c[2]) * k
	c[3] += (o[3] - c[3]) * k
end

-- Short woollen loops, about 9 to a stud. Returns relief 0..1.
local function pile(x: number, y: number, w: number, h: number, nx: number, ny: number): number
	local u, v = x / w * nx, y / h * ny
	local row = floor(v)
	u += (row % 2) * 0.5
	local fu, fv = u - floor(u) - 0.5, v - row - 0.5
	return max(0, 1 - (fu * fu + fv * fv) * 3.4) * (0.75 + 0.25 * hash(floor(u) % nx, row % ny))
end

-- Letters as strokes in a box 1 high. "A" starts an arc: middle x y, radius x y, from and to in degrees (0 = right,
-- 90 = up). O is left out: every O is an eye.
local GLYPHS: { [string]: { w: number, s: { { number } }, a: { { number } }? } } = {
	D = {
		w = 0.64,
		s = { { 0, 0, 0, 1 }, { 0, 1, 0.2, 1 }, { 0, 0, 0.2, 0 } },
		a = { { 0.2, 0.5, 0.44, 0.5, -90, 90 } },
	},
	O = { w = 0.84, s = {} },
	N = { w = 0.66, s = { { 0, 0, 0, 1 }, { 0, 1, 0.66, 0 }, { 0.66, 0, 0.66, 1 } } },
	["'"] = { w = 0.06, s = { { 0.06, 1, 0, 0.8 } } },
	T = { w = 0.66, s = { { 0, 1, 0.66, 1 }, { 0.33, 1, 0.33, 0 } } },
	U = { w = 0.62, s = { { 0, 1, 0, 0.36 }, { 0.62, 1, 0.62, 0.36 } }, a = { { 0.31, 0.36, 0.31, 0.36, 180, 360 } } },
	C = { w = 0.6, s = {}, a = { { 0.38, 0.5, 0.38, 0.5, 52, 308 } } },
	H = { w = 0.62, s = { { 0, 0, 0, 1 }, { 0.62, 0, 0.62, 1 }, { 0, 0.5, 0.62, 0.5 } } },
	E = { w = 0.5, s = { { 0, 0, 0, 1 }, { 0, 1, 0.5, 1 }, { 0, 0.5, 0.42, 0.5 }, { 0, 0, 0.5, 0 } } },
	A = { w = 0.72, s = { { 0, 0, 0.36, 1 }, { 0.36, 1, 0.72, 0 }, { 0.14, 0.3, 0.58, 0.3 } } },
	R = {
		w = 0.58,
		s = { { 0, 0, 0, 1 }, { 0, 1, 0.3, 1 }, { 0, 0.46, 0.3, 0.46 }, { 0.28, 0.46, 0.58, 0 } },
		a = { { 0.3, 0.73, 0.26, 0.27, -90, 90 } },
	},
	P = {
		w = 0.56,
		s = { { 0, 0, 0, 1 }, { 0, 1, 0.3, 1 }, { 0, 0.44, 0.3, 0.44 } },
		a = { { 0.3, 0.72, 0.26, 0.28, -90, 90 } },
	},
	[" "] = { w = 0.3, s = {} },
}
type Letter = { x: number, w: number, s: { number }, eye: boolean }
-- Places a line of text in studs: strokes scaled by sx and sy, left edge at 0. Returns the width too.
local function lay(text: string, sx: number, sy: number): ({ Letter }, number)
	local out: { Letter }, x = {}, 0
	for i = 1, #text do
		local ch = string.sub(text, i, i)
		local g = GLYPHS[ch]
		local s: { number } = {}
		local function add(ax: number, ay: number, bx: number, by: number)
			for _, v in { ax * sx, ay * sy, bx * sx, by * sy } do
				table.insert(s, v)
			end
		end
		for _, l in g.s do
			add(l[1], l[2], l[3], l[4])
		end
		for _, c in g.a or {} do
			local n = 12
			for k = 0, n - 1 do
				local p, q = math.rad(c[5] + (c[6] - c[5]) * k / n), math.rad(c[5] + (c[6] - c[5]) * (k + 1) / n)
				add(c[1] + cos(p) * c[3], c[2] + sin(p) * c[4], c[1] + cos(q) * c[3], c[2] + sin(q) * c[4])
			end
		end
		table.insert(out, { x = x, w = g.w * sx, s = s, eye = ch == "O" })
		x += (g.w + 0.3) * sx
	end
	return out, x - 0.3 * sx
end

export type Dyes = { ground: RGB, line: RGB, ink: RGB, eye: RGB, iris: RGB, gold: RGB }
Weave.night = {
	ground = rgb(150, 14, 28),
	line = rgb(226, 180, 104),
	ink = rgb(20, 14, 30),
	eye = rgb(250, 232, 196),
	iris = rgb(16, 112, 104),
	gold = rgb(214, 140, 44),
} :: Dyes

-- THE CARPET. Pointed scales that lock into each other; every scale holds an open eye. tw, th: studs per tile.
local function scales(d: Dyes, tw: number, th: number): Pixel
	local W, H = 1024, 1024
	local c: RGB = { 0, 0, 0 }
	return function(px, py)
		local tuft = pile(px, py, W, H, floor(tw * 13), floor(th * 13))
		local wob = (tuft - 0.5) * 0.05
		local u, v = px / W, py / H
		-- nearest of the two centres in a tile (half drop)
		local du, dv = (u % 1) - 0.5, (v % 1) - 0.5
		local reach = 0.25 + 0.25 * cos(2 * pi * dv)
		if abs(du) > reach then
			du = if du > 0 then du - 0.5 else du + 0.5
			dv = if dv > 0 then dv - 0.5 else dv + 0.5
			reach = 0.25 + 0.25 * cos(2 * pi * dv)
		end
		local slope = tw / th * 0.5 * pi * sin(2 * pi * dv)
		local e = (reach - abs(du)) * tw / sqrt(1 + slope * slope) + wob -- studs to the edge of the scale
		local x, y = du * tw, dv * th
		c[1], c[2], c[3] = d.ground[1], d.ground[2], d.ground[3]
		-- rays from the eye, like the barbs of a feather
		local r = sqrt(x * x + (y * 0.8) ^ 2)
		local ray = sin(math.atan2(y * 0.8, x) * 18)
		local mix = edge(-0.12, 0.12, ray + wob * 3) * edge(1.9, 2.1, r) * edge(1.2, 1.28, e)
		put(c, d.ink, mix * 0.78)
		put(c, d.gold, edge(0.96, 1.01, e) * (1 - edge(1.12, 1.17, e)))
		put(c, d.ink, 1 - edge(0.56, 0.61, e))
		put(c, d.line, 1 - edge(0.19, 0.24, e))
		-- the eye: two arcs, a ring, a pupil
		local ay = abs(y)
		local lid = 1.42 * (1 - (abs(x) / 2.35) ^ 1.8) - ay
		if abs(x) >= 2.35 then
			lid = -1
		end
		lid += wob
		put(c, d.ink, edge(-0.3, -0.25, lid))
		put(c, d.eye, edge(0, 0.05, lid))
		local ring = sqrt(x * x + y * y) + wob
		local inside = edge(0, 0.05, lid)
		put(c, d.ink, (1 - edge(1.18, 1.23, ring)) * inside)
		put(c, d.iris, (1 - edge(1.04, 1.09, ring)) * inside)
		put(c, d.gold, (1 - edge(1.04, 1.09, ring)) * edge(0.86, 0.91, ring) * inside)
		put(c, d.ink, (1 - edge(0.52, 0.57, ring)) * inside)
		local wear = 1 + loop(px / 128, py / 128, 8, 8, 3) * 0.22
		local k = (0.72 + 0.34 * tuft) * wear
		return c[1] * k, c[2] * k, c[3] * k, tuft, 0.94, 0
	end
end

-- The title, woven into the field. The picture shows half `side` (0 left, 1 right) of a field w x d studs.
-- y: middle of the letters in studs from the far edge, h: their height, w: how wide, fat: half a stroke
export type Row = { text: string, y: number, h: number, w: number, fat: number }
local function title(d: Dyes, w: number, depth: number, side: number, rows: { Row }): Pixel
	local W, H = 1024, 1024
	local c: RGB = { 0, 0, 0 }
	local laid = {}
	for i, r in rows do
		local letters, width = lay(r.text, r.w, r.h)
		laid[i] = { letters = letters, left = (w - width) / 2, foot = r.y + r.h / 2, h = r.h, w = r.w, fat = r.fat }
	end
	local nu, nv = floor(w / 2 * 8), floor(depth * 8)
	return function(px, py)
		local tuft = pile(px, py, W, H, nu, nv)
		local x, y = (px / W + side) * w / 2, py / H * depth
		c[1], c[2], c[3] = d.ground[1], d.ground[2], d.ground[3]
		-- pointed scales in the ground, dark on red
		local su, sv = x / 5.5, y / 8
		local du, dv = (su % 1) - 0.5, (sv % 1) - 0.5
		local reach = 0.25 + 0.25 * cos(2 * pi * dv)
		if abs(du) > reach then
			du = if du > 0 then du - 0.5 else du + 0.5
			dv = if dv > 0 then dv - 0.5 else dv + 0.5
			reach = 0.25 + 0.25 * cos(2 * pi * dv)
		end
		local e = (reach - abs(du)) * 5.5
		put(c, d.ink, (1 - edge(0.1, 0.18, e)) * 0.75)
		put(c, d.ink, edge(0.85, 0.93, e) * (1 - edge(1, 1.08, e)) * 0.45)
		for _, r in laid do
			local v = r.foot - y -- studs above the foot of the letters
			if v > -2.2 and v < r.h + 2.2 then
				local u = x - r.left
				for _, g in r.letters do
					local lx = u - g.x
					if lx > -2.2 and lx < g.w + 2.2 then
						if g.eye then
							local ex, ey =
								(lx - g.w / 2) / (g.w * 0.5 + r.fat * 0.6), (v - r.h / 2) / (r.h * 0.5 + r.fat)
							local q = sqrt(ex * ex + ey * ey)
							put(c, d.ink, 1 - edge(1.1, 1.13, q))
							put(c, d.line, 1 - edge(0.97, 1, q))
							put(c, d.ink, 1 - edge(0.66, 0.69, q))
							put(c, d.iris, 1 - edge(0.58, 0.61, q))
							put(c, d.gold, (1 - edge(0.58, 0.61, q)) * edge(0.47, 0.5, q))
							put(c, d.ink, 1 - edge(0.27, 0.3, q))
						else
							local best = math.huge
							local s = g.s
							for k = 1, #s, 4 do
								local ax, ay = s[k], s[k + 1]
								local vx, vy = s[k + 2] - ax, s[k + 3] - ay
								local t = clamp(((lx - ax) * vx + (v - ay) * vy) / (vx * vx + vy * vy), 0, 1)
								local ox, oy = lx - ax - vx * t, v - ay - vy * t
								best = min(best, ox * ox + oy * oy)
							end
							best = sqrt(best) + (tuft - 0.5) * 0.06
							put(c, d.ink, 1 - edge(r.fat + 0.42, r.fat + 0.5, best))
							put(c, d.line, 1 - edge(r.fat - 0.04, r.fat + 0.04, best))
						end
					end
				end
			end
		end
		local k = (0.72 + 0.34 * tuft) * (1 + loop(px / 128, py / 128, 8, 8, 3) * 0.2)
		return c[1] * k, c[2] * k, c[3] * k, tuft, 0.94, 0
	end
end

-- Border: a running wave between two cords. x runs along the edge, y from the outside (0) to the inside (1).
local function waves(d: Dyes): Pixel
	local W, H = 512, 512
	local c: RGB = { 0, 0, 0 }
	return function(px, py)
		local tuft = pile(px, py, W, H, 45, 45)
		local wob = (tuft - 0.5) * 0.01
		local u, v = px / W, py / H + wob
		c[1], c[2], c[3] = d.ink[1], d.ink[2], d.ink[3]
		local foam = 0
		for k = -1, 1 do
			local x, y = u - 0.5 + k, v
			local big = sqrt((x - 0.02) ^ 2 + (y - 0.46) ^ 2)
			local bite = sqrt((x + 0.13) ^ 2 + (y - 0.55) ^ 2)
			foam = max(foam, (1 - edge(0.285, 0.295, big)) * edge(0.205, 0.215, bite))
			foam = max(foam, 1 - edge(0.075, 0.085, sqrt((x + 0.13) ^ 2 + (y - 0.55) ^ 2)))
		end
		foam = max(foam, edge(0.2, 0.21, v) * (1 - edge(0.29, 0.3, v)))
		put(c, d.line, foam)
		put(c, d.ground, 1 - edge(0.14, 0.15, v))
		put(c, d.gold, edge(0.045, 0.05, v) * (1 - edge(0.075, 0.08, v)))
		put(c, d.gold, edge(0.8, 0.81, v) * (1 - edge(0.86, 0.87, v)))
		put(c, d.ground, edge(0.9, 0.91, v))
		put(c, d.line, edge(0.965, 0.975, v))
		local k = (0.72 + 0.34 * tuft) * (1 + loop(px / 64, py / 64, 8, 8, 5) * 0.2)
		return c[1] * k, c[2] * k, c[3] * k, tuft, 0.94, 0
	end
end

-- Second look: broad ribbons that swing like water seen from above.
local function ribbons(d: Dyes): Pixel
	local W, H = 1024, 1024
	local c: RGB = { 0, 0, 0 }
	return function(px, py)
		local tuft = pile(px, py, W, H, 59, 94)
		local wob = (tuft - 0.5) * 0.006
		local u, v = px / W, py / H
		local s = (v + 0.085 * sin(2 * pi * u) + 0.018 * sin(4 * pi * u + 1) + wob) * 2
		local band = s % 1
		c[1], c[2], c[3] = d.iris[1], d.iris[2], d.iris[3]
		put(c, d.line, edge(0.1, 0.108, band) * (1 - edge(0.36, 0.368, band)))
		put(c, d.ground, edge(0.44, 0.448, band) * (1 - edge(0.62, 0.628, band)))
		put(c, d.gold, edge(0.66, 0.668, band) * (1 - edge(0.71, 0.718, band)))
		put(c, d.ink, edge(0.79, 0.798, band) * (1 - edge(0.93, 0.938, band)))
		-- beads riding on the pale ribbon
		local bu = (u * 6) % 1 - 0.5
		local bead = sqrt((bu / 6 * 6.6) ^ 2 + ((band - 0.234) / 2 * 10.5) ^ 2)
		put(c, d.ink, 1 - edge(0.3, 0.33, bead))
		put(c, d.ground, 1 - edge(0.17, 0.2, bead))
		local k = (0.76 + 0.3 * tuft) * (1 + loop(px / 128, py / 128, 8, 8, 3) * 0.16)
		return c[1] * k, c[2] * k, c[3] * k, tuft, 0.94, 0
	end
end
local function checks(d: Dyes): Pixel
	local W, H = 512, 512
	local c: RGB = { 0, 0, 0 }
	return function(px, py)
		local tuft = pile(px, py, W, H, 45, 45)
		local u, v = px / W + (tuft - 0.5) * 0.008, py / H + (tuft - 0.5) * 0.008
		c[1], c[2], c[3] = d.ground[1], d.ground[2], d.ground[3]
		local inner = edge(0.2, 0.21, v) * (1 - edge(0.8, 0.81, v))
		local tri = abs((u * 2) % 1 - 0.5) * 2 -- a row of teeth
		put(c, d.line, inner)
		put(c, d.iris, inner * edge(-0.02, 0.02, (v - 0.2) / 0.6 - tri))
		put(c, d.ink, edge(0.86, 0.87, v))
		put(c, d.line, edge(0.965, 0.975, v))
		put(c, d.gold, edge(0.08, 0.085, v) * (1 - edge(0.12, 0.125, v)))
		local k = 0.76 + 0.3 * tuft
		return c[1] * k, c[2] * k, c[3] * k, tuft, 0.94, 0
	end
end

-- Wallpaper: silk ground with thin metal lines: overlapping fans of reeds, a lens where they meet.
local function fans(ground: RGB, deep: RGB, print: RGB, shine: number): Pixel
	local S = 512
	local c: RGB = { 0, 0, 0 }
	return function(px, py)
		local u, v = px / S, 1 - py / S
		-- two rows of fans per tile, half a fan apart; the lower row lies in front
		local hit, line, dist, ang = false, 0, 0, 0
		for row = 2, -1, -1 do
			local cy = row * 0.5 - 0.02
			local cx = (row % 2) * 0.5
			local x = (u - cx + 0.5) % 1 - 0.5
			local y = v - cy
			local r = sqrt(x * x + y * y)
			if r < 0.5 and y > -0.001 then
				hit, dist, ang = true, r, math.atan2(y, x)
			end
		end
		local depth = 0
		if hit then
			for _, r in { 0.488, 0.44, 0.2, 0.13 } do
				line = max(line, 1 - edge(0.003, 0.006, abs(dist - r)))
			end
			local spoke = abs(((ang / pi * 14) % 1) - 0.5) / 14 * pi * dist
			line = max(line, (1 - edge(0.003, 0.006, spoke)) * edge(0.2, 0.205, dist) * (1 - edge(0.435, 0.44, dist)))
			line = max(line, 1 - edge(0.055, 0.06, dist))
			depth = edge(0.1, 0.5, dist)
		end
		local silk = loop(px / 5, py / 40, floor(S / 5), floor(S / 40), 2) * 0.12
		c[1], c[2], c[3] = deep[1], deep[2], deep[3]
		put(c, ground, 0.35 + 0.65 * depth)
		local k = 1 + silk
		c[1] *= k
		c[2] *= k
		c[3] *= k
		put(c, print, line)
		return c[1], c[2], c[3], line * 0.8 + silk * 0.3, 0.72 - line * 0.42, line * shine
	end
end

-- Second look: wide satin stripes with a small flower.
local function stripes(a: RGB, b: RGB, print: RGB): Pixel
	local S = 512
	local c: RGB = { 0, 0, 0 }
	return function(px, py)
		local u, v = px / S, py / S
		local s = abs(((u * 2) % 1) - 0.5) * 2
		c[1], c[2], c[3] = a[1], a[2], a[3]
		put(c, b, edge(0.49, 0.51, s))
		put(c, print, (1 - edge(0.012, 0.022, abs(s - 0.56))) * 0.8)
		local x, y = ((u * 2 + 0.5) % 1) - 0.5, ((v * 2 + floor(u * 2 + 0.5) * 0.5) % 1) - 0.5
		local r, t = sqrt(x * x + y * y), math.atan2(y, x)
		local petal = 1 - edge(0.0, 0.012, r - 0.1 * (0.62 + 0.38 * cos(t * 5)))
		put(c, print, petal)
		put(c, b, 1 - edge(0.02, 0.028, r))
		local silk = loop(px / 5, py / 40, floor(S / 5), floor(S / 40), 2) * 0.06
		return c[1] + silk, c[2] + silk, c[3] + silk, petal * 0.5, 0.7, 0
	end
end

-- Floor: slanted boards in columns, polished.
local function chevron(a: RGB, b: RGB, gloss: number): Pixel
	local S = 1024
	local c: RGB = { 0, 0, 0 }
	return function(px, py)
		local u, v = px / S * 2, py / S * 8
		local col = floor(u)
		local fu = u - col
		local along = if col % 2 == 0 then fu else 1 - fu
		local t = v + along * 2
		local board = floor(t)
		local ft = t - board
		local id = board % 8 + col * 17
		local grain = loop(along * 6 + hash(id, 1) * 5, ft * 9 + (id % 7) * 1.1, 64, 64, 1)
		local fine = noise(along * 5 + id * 3.3, ft * 34, id)
		c[1], c[2], c[3] = a[1], a[2], a[3]
		put(c, b, clamp(hash(id, 5) * 0.8 + grain * 0.5 + fine * 0.35, 0, 1))
		local seam = min(min(ft, 1 - ft) * 0.7, min(fu, 1 - fu) * 2)
		local k = 0.45 + 0.55 * edge(0.0, 0.035, seam)
		return c[1] * k, c[2] * k, c[3] * k, edge(0, 0.05, seam) + fine * 0.05, gloss + fine * 0.12 + (1 - k) * 0.5, 0
	end
end

-- Varnished wood in greys: the part's own colours come through.
local function wood(): Pixel
	local S = 512
	return function(px, py)
		local x, y = px / S, py / S
		local bend = loop(x * 3, y * 2, 3, 2, 4) * 0.35
		local ring = abs(((x + bend) * 7 % 1) - 0.5) * 2
		local fine = loop(x * 90, y * 5, 90, 5, 6)
		local k = 0.9 + 0.1 * edge(0.05, 0.9, ring) + fine * 0.14
		return k, k, k, fine * 0.25, 0.3 + fine * 0.12, 0
	end
end
local function brass(c: RGB, rough: number, wear: number?): Pixel
	local S = 256
	return function(px, py)
		local n = loop(px / 24, py / 24, S / 24 // 1, S / 24 // 1, 9) * (wear or 1)
		local s = loop(px / 2, py / 60, 128, 4, 2)
		local k = 0.96 + n * 0.12
		return c[1] * k, c[2] * k, c[3] * k, s * 0.12, rough + n * 0.14 + s * 0.05 * (wear or 1), 1
	end
end
local function velvet(): Pixel
	return function(px, py)
		local n = loop(px / 40, py / 40, 6, 6, 9)
		local f = hash(px // 2, py // 2)
		local k = 0.88 + n * 0.16 + f * 0.08
		return k, k, k, f * 0.35, 0.86, 0
	end
end

Weave.tile = { u = 8.25, v = 14 } -- studs per carpet tile
local skins: { [string]: SurfaceAppearance } = {}
Weave.skins = skins
local jobs: { [string]: () -> SurfaceAppearance? } = {
	carpetNight = function()
		return make("carpetNight", 1024, 512, 16, 0.75, scales(Weave.night, 8.25, 14))
	end,
	borderNight = function()
		return make("borderNight", 512, 256, 16, 0.8, waves(Weave.night))
	end,
	carpetDay = function()
		return make("carpetDay", 1024, 512, 16, 0.75, ribbons(Weave.day))
	end,
	borderDay = function()
		return make("borderDay", 512, 256, 16, 0.8, checks(Weave.day))
	end,
	wallNight = function()
		return make("wallNight", 512, 512, 512, 2, fans(rgb(24, 74, 60), rgb(8, 34, 32), rgb(150, 112, 58), 0.7))
	end,
	wallDay = function()
		return make("wallDay", 512, 256, 64, 1, stripes(rgb(246, 178, 176), rgb(252, 222, 206), rgb(226, 118, 120)))
	end,
	floorNight = function()
		return make("floorNight", 1024, 512, 256, 1.6, chevron(rgb(52, 24, 14), rgb(104, 54, 28), 0.26))
	end,
	floorDay = function()
		return make("floorDay", 1024, 512, 256, 1.6, chevron(rgb(196, 144, 96), rgb(232, 190, 140), 0.36))
	end,
	wood = function()
		return make("wood", 512, 256, 128, 1.2, wood())
	end,
	brass = function()
		return make("brass", 256, 128, 128, 0.6, brass(rgb(236, 170, 74), 0.26))
	end,
	silver = function()
		return make("silver", 256, 128, 128, 0.5, brass(rgb(214, 222, 230), 0.22, 0))
	end,
	velvet = function()
		return make("velvet", 256, 128, 16, 1, velvet())
	end,
}
local TITLE: { Row } = {
	{ text = "DON'T TOUCH", y = 7.4, h = 8.8, w = 6, fat = 0.74 },
	{ text = "THE CARPET", y = 26.6, h = 12.2, w = 6.5, fat = 0.86 },
}
for side = 0, 1 do
	jobs["title" .. side] = function()
		return make("title" .. side, 1024, 512, 16, 1.2, title(Weave.bright, 66, 42, side, TITLE))
	end
end
Weave.bright = {
	ground = rgb(158, 14, 28),
	line = rgb(255, 230, 178),
	ink = rgb(20, 14, 30),
	eye = rgb(250, 232, 196),
	iris = rgb(16, 122, 112),
	gold = rgb(226, 150, 46),
} :: Dyes
Weave.day = {
	ground = rgb(238, 96, 78),
	line = rgb(255, 238, 208),
	ink = rgb(14, 46, 66),
	eye = rgb(255, 238, 208),
	iris = rgb(12, 122, 130),
	gold = rgb(250, 186, 66),
} :: Dyes

-- Frees every painted surface that is not in `names`, so two looks never sit in memory together.
function Weave.keep(names: { string })
	for name, own in pictures do
		if not table.find(names, name) then
			if skins[name] then
				skins[name]:Destroy()
				skins[name] = nil
			end
			for _, img in own do
				img:Destroy()
			end
			pictures[name] = nil
		end
	end
end

function Weave.load(names: { string })
	for _, name in names do
		local job = jobs[name]
		if job and not skins[name] then
			local skin = job()
			if skin then
				skins[name] = skin
			end
		end
	end
end

function Weave.get(name: string): SurfaceAppearance?
	return skins[name]
end

Weave.edge, Weave.hash, Weave.exp = edge, hash, exp

return Weave
