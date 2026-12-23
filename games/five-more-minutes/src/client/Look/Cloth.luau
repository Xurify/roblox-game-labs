--!strict
--!native
--[[ Everything in this game is sewn, knitted or painted by hand. The surfaces are made here, once, pixel by pixel.
  Cloth.get(name) -> SurfaceAppearance?      yields the first time; names: quilt linen ticking knit felt glow silk paper wood paint
  Cloth.wear(part, name, colour?)            puts a copy on a MeshPart; the colours of the mesh come through
  Cloth.square(i, j) -> colour, stuff, star, seams    one square of the quilt; the land and the blanket on your bed ask the
                                             same; seams = on which sides it ends (some patches are 2 squares wide)
  Cloth.cell(stuff, star, cx, cz, seams?) -> (a, b) -> Vector2     where a sixteenth of that square lies in the picture
  Cloth.stitch(k, colour)                    0..n: the thread of the quilt glows, on everything given to Cloth.glows(part)
The engine keeps these pictures live (about 14 MB of the 80 MB a client has). ]]
local AssetService = game:GetService("AssetService")

local Cloth = {}
Cloth.slice = 0.03 -- seconds of painting in one frame

-- r g b, height 0..1, roughness, glow, cover (1 = this colour hides the one of the mesh)
type Pixel = (x: number, y: number) -> (number, number, number, number, number, ...number)
local floor, abs, max, min, sqrt, sin, cos, clamp, noise, pi =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.cos, math.clamp, math.noise, math.pi

local function edge(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function hash(a: number, b: number): number
	local s = sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floor(s)
end
-- noise that repeats after sx, sy cells
local function loop(x: number, y: number, sx: number, sy: number, seed: number): number
	x %= sx
	y %= sy
	local fx, fy = x / sx, y / sy
	local ox, oy = seed * 7.13, seed * 3.7
	local a = noise(x + ox, y + oy, seed) * (1 - fx) + noise(x - sx + ox, y + oy, seed) * fx
	local b = noise(x + ox, y - sy + oy, seed) * (1 - fx) + noise(x - sx + ox, y - sy + oy, seed) * fx
	return a * (1 - fy) + b * fy
end

local clock = os.clock()
local function rest()
	if os.clock() - clock > Cloth.slice then
		task.wait()
		clock = os.clock()
	end
end

local kept: { EditableImage } = {} -- let go and they turn white
Cloth.kept = kept
local function bake(n: number, buf: buffer): Content
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	kept[#kept + 1] = img
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
	return Content.fromObject(img)
end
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
local function grey(from: buffer, n: number, m: number): Content
	local small = shrink(from, n, m)
	local out = buffer.create(m * m * 4)
	for i = 0, m * m - 1 do
		buffer.writeu32(out, i * 4, 0xFF000000 + floor(clamp(buffer.readf32(small, i * 4), 0, 1) * 255) * 0x010101)
	end
	return bake(m, out)
end

-- n: pixels per side; nm: of the relief; relief: how many of its pixels high a step from 0 to 1 is
local function make(n: number, nm: number, relief: number, fn: Pixel, glows: boolean?): SurfaceAppearance?
	local colour, high, rough = buffer.create(n * n * 4), buffer.create(n * n * 4), buffer.create(n * n * 4)
	local glow = buffer.create(if glows then n * n * 4 else 4)
	for y = 0, n - 1 do
		rest()
		for x = 0, n - 1 do
			local r: number, g: number, b: number, z: number, ro: number, e: any, own: any = fn(x + 0.5, y + 0.5)
			local i = (y * n + x) * 4
			-- laid over the colours of the mesh: what is darker than 0.86 is a wash of ink, what is lighter a touch of white
			local mr: number, mg: number, mb: number = max(r / 0.86, 0), max(g / 0.86, 0), max(b / 0.86, 0)
			local ink = 1 - min(mr, mg, mb, 1)
			local white = clamp((max(mr, mg, mb) - 1) * 3.2, 0, 1)
			local laid: number
			if ink >= white and ink > 0.002 then
				local under = 0.8 * (1 - ink)
				laid = floor(clamp((0.8 * mb - under) / ink, 0, 1) * 255) * 65536
					+ floor(clamp((0.8 * mg - under) / ink, 0, 1) * 255) * 256
					+ floor(clamp((0.8 * mr - under) / ink, 0, 1) * 255)
			else
				ink = white
				laid = 240 * 65536 + 250 * 256 + 255
			end
			if own and own > 0.003 then
				local all = own + ink * (1 - own)
				local k = own / all
				local lr, lg, lb = laid % 256, (laid // 256) % 256, laid // 65536
				laid = floor(clamp(b * 255 * k + lb * (1 - k), 0, 255)) * 65536
					+ floor(clamp(g * 255 * k + lg * (1 - k), 0, 255)) * 256
					+ floor(clamp(r * 255 * k + lr * (1 - k), 0, 255))
				ink = all
			end
			buffer.writeu32(colour, i, floor(clamp(ink, 0, 1) * 255) * 16777216 + laid)
			buffer.writef32(high, i, z)
			buffer.writef32(rough, i, ro)
			if glows then
				buffer.writef32(glow, i, e or 0)
			end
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
	local ok, skin = pcall(function(): SurfaceAppearance
		return (AssetService :: any):CreateSurfaceAppearanceAsync({
			ColorMap = bake(n, colour),
			NormalMap = bake(nm, normal),
			RoughnessMap = grey(rough, n, 64),
			EmissiveMask = if glows then grey(glow, n, n // 2) else nil :: any,
		})
	end)
	if not ok then
		warn("[Look] cloth: " .. tostring(skin))
		return nil
	end
	return skin
end

-- ---------------------------------------------------------------- the quilt
-- A patch is made of 4 x 4 pieces for each 40 studs. Five stuffs, each as a middle, an edge (seam at b = 0) and a corner
-- (seams at a = 0 and b = 0), and one quarter of a big star (its middle at a = b = 1). A quarter turn of a piece fits its
-- neighbours: everything runs along the nearest seam, as in a log cabin quilt.
local PIECE = 256
local STUDS = 10 -- of the land in one piece
local TAPE = 1.35 -- half as wide as the ribbon that is sewn over a seam

local function diamonds(a: number, b: number): (number, number, number) -- puffed 0..1, how far from a line, thread
	local u, v = (a + b) % 1, (a - b) % 1
	local du, dv = min(u, 1 - u), min(v, 1 - v)
	local near, along = du, (a - b) * 14
	if dv < du then
		near, along = dv, (a + b) * 14
	end
	local line = near * STUDS * 0.7071
	local thread = (1 - edge(0.07, 0.12, line)) * edge(0.06, 0.12, along % 1) * (1 - edge(0.6, 0.66, along % 1))
	return sqrt(edge(0, 0.34, du) * edge(0, 0.34, dv)), line, thread
end

-- 0 linen 1 corduroy 2 knitted 3 velvet 4 calico; d, t = across and along, in pieces
local function stuff(
	p: number,
	a: number,
	b: number,
	d: number,
	t: number
): (number, number, number, number, number, number, number)
	local weave = loop(a * 128, b * 5, 128, 5, 1) * 0.05 + loop(a * 5, b * 128, 5, 128, 2) * 0.05
	local soft = loop(a * 3, b * 3, 3, 3, 3)
	if p == 0 then
		local puff, line, thread = diamonds(a, b)
		local k = 0.8 + weave + soft * 0.08
		k *= 0.84 + 0.16 * edge(0, 0.8, line)
		local z = 0.3 + 0.55 * puff
		-- one small star in every other diamond
		local best = 0
		for q = 0, 1 do
			local x, y = (a + q * 0.5) % 1 - 0.5, (b + q * 0.5) % 1 - 0.5
			local ax, ay = abs(x), abs(y)
			local arm = min(ax, ay) * 5 + max(ax, ay)
			local slant = abs(ax - ay) * 0.7071 * 5 + (ax + ay) * 0.7071
			best = max(best, 1 - edge(0.15, 0.17, arm), 1 - edge(0.1, 0.12, slant))
		end
		k = k * (1 - best) + (0.98 + weave) * best
		z += best * 0.1
		k = k * (1 - thread) + 0.98 * thread
		return k, k * (1 - best * 0.05), k * (1 - best * 0.16), z + thread * 0.05, 0.88, best * 0.16 + thread * 0.3, 0
	elseif p == 1 then
		-- ribs; the pile is dark where it parts
		local rib = (d * 14) % 1
		local round = sqrt(max(sin(rib * pi), 0))
		local pile = loop(t * 24, d * 64, 24, 64, 4) * 0.12
		local wide = if floor(d * 14) % 7 == 4 then 0.13 else 0
		local k = 0.52 + 0.4 * round + pile * (0.5 + round) + soft * 0.12 + wide
		return k, k, k * (1 + wide * 0.4), 0.18 + 0.5 * round + soft * 0.25 + pile * 0.12, 0.95, 0, 0
	elseif p == 2 then
		-- stitches: small hearts in rows; two bands with a pattern
		local u, v = t * 9, d * 11
		local side = abs(u % 1 - 0.5) * 2
		local lifted = v + side * 0.6
		local row = floor(lifted)
		local r = lifted % 1
		local strand = max(sin(r * pi), 0) ^ 0.6 * sin(clamp(side, 0.04, 0.96) * pi) ^ 0.45
		local fuzz = loop(a * 60, b * 60, 60, 60, 2) * 0.1
		local k = 0.5 + strand * 0.42 + fuzz
		local col, n = floor(u) % 3, row % 11
		local white = (n == 5 or (n == 4 or n == 6) and col ~= 1 or (n == 3 or n == 7) and col == 0)
		local g, bl = k, k
		if white then
			k = (0.62 + strand * 0.42 + fuzz) * 1.0
			g, bl = k * 0.97, k * 0.88
		end
		return k, g, bl, 0.2 + strand * 0.42 + soft * 0.3, 1, 0, if white then 0.86 else 0
	elseif p == 3 then
		-- deep tufts, a covered button in every hollow; velvet shines where it bends away
		local puff, line = diamonds(a, b)
		local hollow = 9
		for q = 0, 1 do
			local x0, y0 = (a + q * 0.5) % 1, (b + q * 0.5) % 1
			local x: number, y: number = min(x0, 1 - x0), min(y0, 1 - y0)
			hollow = min(hollow, sqrt(x * x + y * y))
		end
		hollow *= STUDS
		local z = 0.05 + 0.95 * puff ^ 0.8 * edge(0, 3.4, hollow)
		local button = 1 - edge(0.5, 0.62, hollow)
		local bend = 1 - puff
		local nap = loop(a * 6 + b * 3, b * 6, 6, 6, 5) * 0.16 + loop(a * 50, b * 50, 50, 50, 6) * 0.05
		local k = 0.56 + bend * 0.2 + nap + 0.14 * puff ^ 3
		k *= 0.55 + 0.45 * edge(0, 1.1, min(hollow - 0.5, line + 0.35))
		if button > 0 then
			k = k * (1 - button) + (0.86 - hollow * 0.35) * button
			z = z * (1 - button) + (0.45 + 0.3 * sqrt(max(0, 1 - (hollow / 0.62) ^ 2))) * button
		end
		return k, k, k, z, 0.62 + 0.3 * puff, 0, 0
	end
	-- calico: embroidered flowers, quilted round them
	local puff, line, thread = diamonds(a, b)
	local k = 0.86 + weave + soft * 0.06
	k *= 0.86 + 0.14 * edge(0, 0.7, line)
	local z = 0.3 + 0.5 * puff
	k = k * (1 - thread) + 0.98 * thread
	local red, green, blue, cover = k, k, k, 0
	for q = 0, 1 do
		local x, y = ((a + q * 0.5) % 1 - 0.5) * STUDS, ((b + q * 0.5) % 1 - 0.5) * STUDS
		local r, w = sqrt(x * x + y * y), math.atan2(y, x)
		local petals = if q == 0 then 6 else 8
		local size = if q == 0 then 1.45 else 1.0
		local rim = size * (0.72 + 0.28 * abs(cos(w * petals / 2)) ^ 0.6)
		local inside = 1 - edge(rim - 0.05, rim + 0.05, r)
		if inside > 0 then
			-- satin stitch: threads from the rim to the middle
			local s = 0.86 + 0.14 * sin(w * 46) * edge(0.3, 0.6, r) - 0.16 * (1 - edge(0.3, 1.1, r / size))
			local eye = 1 - edge(0.34, 0.4, r)
			local cr, cg, cb = 0.86, 0.4, 0.42
			if q == 1 then
				cr, cg, cb = 0.36, 0.5, 0.82
			end
			cr, cg, cb = cr * (1 - eye) + 0.98 * eye, cg * (1 - eye) + 0.74 * eye, cb * (1 - eye) + 0.36 * eye
			red, green, blue =
				red * (1 - inside) + cr * s * inside,
				green * (1 - inside) + cg * s * inside,
				blue * (1 - inside) + cb * s * inside
			cover = max(cover, inside)
			z += inside * (0.12 + 0.06 * s)
		elseif q == 0 and r < 3 then
			-- two leaves
			for side = -1, 1, 2 do
				local lx, ly = x * 0.7071 + y * 0.7071 * side, y * 0.7071 - x * 0.7071 * side
				ly = abs(ly) - 2.05
				local leaf = 1 - edge(0.86, 1, sqrt((lx / 0.34) ^ 2 + (ly / 0.72) ^ 2))
				if leaf > 0 and side == 1 then
					local s = 0.8 + 0.2 * sin(ly * 16 + abs(lx) * 9)
					red, green, blue =
						red * (1 - leaf) + 0.42 * s * leaf,
						green * (1 - leaf) + 0.62 * s * leaf,
						blue * (1 - leaf) + 0.48 * s * leaf
					cover = max(cover, leaf)
					z += leaf * 0.1
				end
			end
		end
	end
	return red, green, blue, z, 0.88, thread * 0.3, cover
end

local function quilt(px: number, py: number): (number, number, number, number, number, number, number)
	local n = floor(py / PIECE) * 4 + floor(px / PIECE)
	local a, b = (px % PIECE) / PIECE, (py % PIECE) / PIECE
	local print, kind = n % 5, n // 5
	if n == 15 then
		-- a star of eight long diamonds, light and dark halves, sewn on plain cloth
		local puff, line, thread = diamonds(a, b)
		local k = 0.78 + loop(a * 128, b * 5, 128, 5, 1) * 0.05 + loop(a * 5, b * 128, 5, 128, 2) * 0.05
		k *= 0.86 + 0.14 * edge(0, 0.8, line)
		local x, y = (1 - a) * STUDS, (1 - b) * STUDS
		local r = sqrt(x * x + y * y)
		local w = math.atan2(y, x) % (pi / 4)
		local half = if w < pi / 8 then w else pi / 4 - w
		local tip = 9.2 * sin(pi / 8) / sin(pi / 8 + half) * (1 - half * 0.62)
		local inside = 1 - edge(tip - 0.06, tip + 0.06, r)
		local shade = if w < pi / 8 then 1.02 else 0.76
		local stitch = (1 - edge(0.06, 0.12, abs(r - tip + 0.42))) * (if (w * 34) % 1 < 0.6 then 1 else 0)
		local s = shade * (0.95 + loop(a * 90, b * 90, 90, 90, 7) * 0.12) * (1 - 0.14 * edge(0.25, 0, abs(r - tip)))
		k = k * (1 - thread * (1 - inside)) + 0.98 * thread * (1 - inside)
		local z = (0.3 + 0.5 * puff) * (1 - inside) + (0.5 + 0.32 * edge(0, 1.6, tip - r)) * inside
		local red = k * (1 - inside) + s * inside
		return red + stitch * 0.05,
			k * (1 - inside) + s * 0.93 * inside - stitch * inside * 0.35,
			k * (1 - inside) + s * 0.78 * inside - stitch * inside * 0.32,
			z,
			0.88,
			stitch * inside * 0.7,
			inside
	end
	local d: number, t: number = 0, 0
	if kind == 0 then
		d, t = 1 + min(a, b), if b < a then a else b
	elseif kind == 1 then
		d, t = b, a
	else
		d, t = min(a, b), if b < a then a else b
	end
	local red, green, blue, z, rough, glow, own = stuff(print, a, b, d, t)
	local cover = own
	if kind > 0 then
		local far, along = d * STUDS, t * STUDS
		-- the cloth swells up beside the ribbon and is pulled down under it
		z *= 0.2 + 0.8 * sqrt(edge(TAPE - 0.2, TAPE + 2.4, far))
		local dark = 0.5 + 0.5 * edge(TAPE - 0.1, TAPE + 0.75, far)
		red, green, blue = red * dark, green * dark, blue * dark
		-- herringbone ribbon
		local tape = 1 - edge(TAPE - 0.03, TAPE + 0.05, far)
		if tape > 0 then
			local bone = sin((far * 1.0 + abs((along * 0.5) % 1 - 0.5) * 2.2) * 2 * pi * 2.4)
			local s = 0.83 + 0.07 * bone + loop(a * 40, b * 40, 40, 40, 9) * 0.1
			s *= 0.82 + 0.18 * (1 - (far / TAPE) ^ 6)
			local corner = kind == 2 and max(a, b) * STUDS < TAPE
			local cr, cg, cb = 0.96, 0.87, 0.7
			if corner then
				cr, cg, cb = 0.86, 0.42, 0.38
			end
			red, green, blue =
				red * (1 - tape) + cr * s * tape, green * (1 - tape) + cg * s * tape, blue * (1 - tape) + cb * s * tape
			cover = max(cover, tape)
			z = z * (1 - tape) + (0.5 + 0.05 * bone + 0.1 * (1 - (far / TAPE) ^ 4)) * tape
			rough = 0.8
		end
		-- thick thread over its edge, stitch by stitch
		local u = (along * 0.8) % 1
		local lean = (far - TAPE) + 0
		local w = abs(u - 0.5 - lean * 0.12) / 0.8
		local yarn = (1 - edge(0.1, 0.16, w)) * (1 - edge(0.36, 0.44, abs(lean)))
		if yarn > 0 then
			local s = 0.9 + 0.12 * sin((u * 9 + lean * 7) * pi)
			red, green, blue =
				red * (1 - yarn) + 0.93 * s * yarn,
				green * (1 - yarn) + 0.5 * s * yarn,
				blue * (1 - yarn) + 0.36 * s * yarn
			cover = max(cover, yarn)
			z += yarn * 0.34
			glow = max(glow, yarn)
		end
	end
	local grain = (hash(px, py) - 0.5) * 0.03
	return red + grain, green + grain, blue + grain, z, rough, glow, cover
end

-- ---------------------------------------------------------------- the rest
local function weave(x: number, y: number, thread: number): number
	local u, v = x / thread, y / thread
	local over = (floor(u) + floor(v)) % 2
	local a, b = sin(u % 1 * pi), sin(v % 1 * pi)
	return if over == 0 then a * 0.75 + b * 0.25 else b * 0.75 + a * 0.25
end

local paints: { [string]: () -> SurfaceAppearance? } = {
	quilt = function()
		return make(1024, 512, 13, quilt, true)
	end,
	-- a washed sheet: soft creases, fine threads
	linen = function()
		local S = 512
		return make(S, 256, 16, function(x, y)
			local c1 = 1 - abs(loop(x / 128 + loop(x / 128, y / 128, 4, 4, 9) * 0.5, y / 85.3334, 4, 6, 4)) * 2
			local c2 = 1 - abs(loop(x / 64, y / 128, 8, 4, 5)) * 2
			local fold = c1 ^ 3 * 0.5 + c2 ^ 5 * 0.25
			local soft = loop(x / 128, y / 128, 4, 4, 6)
			local w = weave(x, y, 4)
			local k = 0.9 + soft * 0.08 + w * 0.05 + fold * 0.05 + (hash(x, y) - 0.5) * 0.03
			return k, k, k, 0.4 + fold * 0.55 + soft * 0.35 + w * 0.03, 0.9
		end)
	end,
	-- mattress stripes
	ticking = function()
		local S = 512
		return make(S, 256, 14, function(x, y)
			local u = (x / S * 4) % 1
			local wide = edge(0.28, 0.3, u) * (1 - edge(0.52, 0.54, u))
			local thin = edge(0.66, 0.675, u) * (1 - edge(0.7, 0.715, u))
				+ edge(0.12, 0.135, u) * (1 - edge(0.16, 0.175, u))
			local ink = min(1, wide * 0.8 + thin * 0.8) * (0.9 + noise(x * 0.3, y * 0.3, 3) * 0.2)
			local c1 = 1 - abs(loop(x / 128, y / 64, 4, 8, 14)) * 2
			local soft = loop(x / 128, y / 128, 4, 4, 16)
			local w = weave(x, y, 4)
			local k = 0.93 + soft * 0.07 + w * 0.04
			return k * (1 - ink * 0.52),
				k * (1 - ink * 0.4),
				k * (1 - ink * 0.14),
				0.4 + c1 ^ 3 * 0.45 + soft * 0.3 + w * 0.03,
				0.9
		end)
	end,
	-- wool, in rows of small hearts
	knit = function()
		local S = 256
		return make(S, 256, 9, function(x, y)
			local u, v = (x / 32) % 1, y / 25.6
			local side = abs(u - 0.5) * 2
			local row = (v + side * 0.62) % 1
			local strand = sin(row * pi) ^ 0.6 * sin(clamp(side, 0.03, 0.97) * pi) ^ 0.45
			local fuzz = noise(x * 0.35, y * 0.35, 2) * 0.08 + (hash(x, y) - 0.5) * 0.06
			local twist = sin((row * 3 + side * 2.4) * pi * 2) * 0.05
			local k = 0.58 + strand * 0.42 + fuzz + twist
			return k, k, k, strand + twist, 1
		end)
	end,
	felt = function()
		local S = 256
		return make(S, 256, 5, function(x, y)
			local n = loop(x / 6.4, y / 6.4, 40, 40, 1) * 0.5 + loop(x / 16, y / 16, 16, 16, 2) * 0.5
			local hair = abs(loop(x / 12.8, y / 3.2, 20, 80, 5)) + abs(loop(x / 3.2, y / 12.8, 80, 20, 6))
			local k = 0.92 + n * 0.14 - hair * 0.1 + (hash(x, y) - 0.5) * 0.05
			return k, k, k, 0.5 + n * 0.5 + hair * 0.3, 1
		end)
	end,
	-- felt with a light in it: moon, sun, lamp shades
	glow = function()
		local S = 128
		local s = make(S, 128, 5, function(x, y)
			local n = loop(x / 6.4, y / 6.4, 20, 20, 1) * 0.5 + loop(x / 16, y / 16, 8, 8, 2) * 0.5
			local k = 0.95 + n * 0.12
			return k, k, k, 0.5 + n * 0.5, 1, 0.85 + n * 0.3
		end, true)
		if s then
			(s :: any).EmissiveStrength = 0.55
		end
		return s
	end,
	-- the sea of sheets
	silk = function()
		local S = 512
		return make(S, 256, 20, function(x, y)
			local w1 = 1 - abs(loop(x / 128 + loop(x / 128, y / 128, 4, 4, 3), y / 64, 4, 8, 24)) * 2
			local w2 = loop(x / 64, y / 128, 8, 4, 25)
			local k = 0.88 + w1 * 0.1
			return k, k, k, w1 * 0.55 + w2 * 0.4, 0.34
		end)
	end,
	-- wallpaper: a soft stripe with sprigs in between
	paper = function()
		local S = 512
		return make(S, 256, 3, function(x, y)
			local u, v = x / S * 4, y / S * 4
			local s = u % 1
			local band = edge(0.02, 0.05, s) * (1 - edge(0.45, 0.48, s))
			local line = (1 - edge(0.008, 0.018, abs(s - 0.535))) + (1 - edge(0.008, 0.018, abs(s - 0.965)))
			local k = 0.9 - band * 0.12 + line * 0.07
			local col = floor(u)
			local cy = (v + (col % 2) * 0.5) % 1 - 0.5
			local cx = s - 0.75
			local best = 1 - edge(0.006, 0.014, abs(cx - 0.02 * sin(cy * 12))) * 1
			best *= 1 - edge(0.2, 0.22, abs(cy + 0.03))
			for i = 0, 3 do
				local side = if i % 2 == 0 then 1 else -1
				local lx, ly = cx * side - 0.05, cy + 0.12 - i * 0.075
				local d = sqrt((lx * 0.8 + ly * 0.6) ^ 2 * 0.35 + (ly * 0.8 - lx * 0.6) ^ 2 * 2.6)
				best = max(best, 1 - edge(0.022, 0.034, d))
			end
			local r = sqrt(cx * cx + (cy + 0.2) ^ 2)
			local w = math.atan2(cy + 0.2, cx)
			local bloom = 1 - edge(0.06 + 0.018 * cos(w * 5), 0.074 + 0.018 * cos(w * 5), r)
			local eye = 1 - edge(0.018, 0.026, r)
			local n = loop(x / 5.12, y / 5.12, 100, 100, 8) * 0.04
				+ loop(x / 170.667, y / 170.667, 3, 3, 9) * 0.1
				+ (hash(x, y) - 0.5) * 0.03
			k += n
			local red, green, blue = k, k, k
			local leaf = best * 0.62
			red, green, blue = red * (1 - leaf * 0.55), green * (1 - leaf * 0.28), blue * (1 - leaf * 0.22)
			red = red * (1 - bloom) + bloom * (1.02 + n)
			green = green * (1 - bloom) + bloom * (0.93 + n)
			blue = blue * (1 - bloom) + bloom * (0.86 + n)
			green *= 1 - eye * 0.3
			blue *= 1 - eye * 0.6
			return red, green, blue, 0.5 + n + bloom * 0.12 + best * 0.06, 0.95
		end)
	end,
	-- a board, brushed with thin paint a long time ago; runs along v
	wood = function()
		local S = 512
		return make(S, 256, 7, function(x, y)
			local warp = loop(x / 128, y / 256, 4, 2, 11) * 26
			local ring = abs(loop((x + warp) / 12.8, y / 256, 40, 2, 12)) * 2
			local fine = loop(x / 2.56, y / 64, 200, 8, 13)
			local pore = edge(0.25, 0.5, loop(x / 3.2, y / 25.6, 160, 20, 14))
			local wear = edge(0.05, 0.45, loop(x / 85.3334, y / 128, 6, 4, 15))
			local k = 0.88 - ring * 0.13 + fine * 0.07 - pore * 0.11 + wear * 0.08
			return k * (1 + wear * 0.02),
				k,
				k * (1 - wear * 0.05),
				0.6 - ring * 0.25 - pore * 0.5,
				0.62 + pore * 0.2 - wear * 0.1
		end)
	end,
	-- enamel and painted wood: brush marks, small chips
	paint = function()
		local S = 256
		return make(S, 128, 5, function(x, y)
			local brush = loop(x / 5.12, y / 85.3334, 50, 3, 21) * 0.5 + loop(x / 64, y / 64, 4, 4, 22) * 0.6
			local k = 0.9 + brush * 0.045
			return k, k, k, 0.5 + brush * 0.3, 0.38 + brush * 0.2
		end)
	end,
}

local made: { [string]: SurfaceAppearance | false } = {}
local making: { [string]: boolean } = {}
function Cloth.get(name: string): SurfaceAppearance?
	while making[name] do
		task.wait()
	end
	if made[name] == nil then
		making[name] = true
		clock = os.clock()
		local fn = paints[name]
		made[name] = (fn and fn()) or false
		making[name] = false
	end
	return made[name] or nil
end

function Cloth.wear(part: MeshPart?, name: string, colour: Color3?): MeshPart?
	local skin = part and Cloth.get(name)
	if part and skin then
		local s = skin:Clone()
		if colour then
			s.Color = colour
		end
		s.Parent = part
	end
	return part
end

local lit: { [SurfaceAppearance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Cloth.glows(part: BasePart?)
	local s = part and part:FindFirstChildOfClass("SurfaceAppearance")
	if s then
		lit[s] = true
	end
end
function Cloth.stitch(k: number, colour: Color3)
	for s: any in lit do
		s.EmissiveStrength = k
		s.EmissiveTint = colour
	end
end

-- ---------------------------------------------------------------- which square is which
local rgb = Color3.fromRGB
Cloth.CREAM = rgb(255, 244, 222)
-- every stuff has its own colours
local TINTS = {
	{ rgb(214, 226, 255), rgb(150, 178, 238), rgb(255, 240, 214) }, -- linen
	{ rgb(74, 108, 190), rgb(232, 172, 96), rgb(70, 142, 168) }, -- corduroy
	{ rgb(196, 176, 240), rgb(222, 130, 134), rgb(120, 156, 226) }, -- knitted
	{ rgb(82, 78, 168), rgb(134, 84, 166), rgb(48, 112, 140) }, -- velvet
	{ rgb(255, 242, 220), rgb(222, 230, 255), rgb(255, 232, 214) }, -- calico
}
-- some squares are cut from one piece with their neighbours: no seam in between
local function whose(i: number, j: number): (number, number)
	local bi, bj = i // 2, j // 2
	local h = hash(bi * 3.1 + 2, bj * 5.7 + 1)
	if h < 0.34 then
		return bi * 2, bj * 2
	elseif h < 0.56 then
		return i, bj * 2
	elseif h < 0.78 then
		return bi * 2, j
	end
	return i, j
end
local function dye(i: number, j: number): (Color3, number)
	local h = hash(i * 1.7 + 3, j * 2.3 + 5)
	local print = (i * 2 + j * 3 + floor(h * 2.99)) % 5
	return TINTS[print + 1][floor(hash(j * 2.9 + 4, i * 1.3 + 7) * 2.999) + 1], print
end
-- the last number says where its seams are: 1 left (-x) 2 right 4 top (-z) 8 bottom
function Cloth.square(i: number, j: number): (Color3, number, boolean, number)
	local mi, mj = whose(i, j)
	local tint, print = dye(mi, mj)
	local seams = 0
	for n, q in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
		local oi, oj = whose(i + q[1], j + q[2])
		if oi ~= mi or oj ~= mj then
			seams += 2 ^ (n - 1)
		end
	end
	return tint, print, (print == 0 or print == 4) and hash(j + 9, i) > 0.55, seams
end

local IN = 1.2 / 1024
function Cloth.cell(print: number, star: boolean, cx: number, cz: number, seams: number?): (number, number) -> Vector2
	local s0 = seams or 15
	local left, right = cx == 0 and s0 % 2 >= 1, cx == 3 and s0 % 4 >= 2
	local top, bottom = cz == 0 and s0 % 8 >= 4, cz == 3 and s0 >= 8
	local kind = if (left or right) and (top or bottom) then 2 elseif left or right or top or bottom then 1 else 0
	local n = kind * 5 + print
	local turn: number
	if kind == 1 then
		turn = if top then 0 elseif right then 1 elseif bottom then 2 else 3
	elseif kind == 2 then
		turn = if left then (if top then 0 else 3) else (if top then 1 else 2)
	else
		turn = if cx % 2 == 1 then (if cz % 2 == 1 then 0 else 3) else (if cz % 2 == 1 then 1 else 2)
		if star and cx % 3 > 0 and cz % 3 > 0 then
			n = 15
		end
	end
	local ox, oy = (n % 4) / 4 + IN, (n // 4) / 4 + IN
	local s = 0.25 - 2 * IN
	return function(a: number, b: number): Vector2
		if turn == 1 then
			a, b = b, 1 - a
		elseif turn == 2 then
			a, b = 1 - a, 1 - b
		elseif turn == 3 then
			a, b = 1 - b, a
		end
		return Vector2.new(ox + a * s, oy + b * s)
	end
end

return Cloth
