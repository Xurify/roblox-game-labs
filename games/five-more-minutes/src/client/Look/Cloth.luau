--!strict
--!native
--[[ Everything in this game is sewn, knitted or painted by hand. The surfaces are made here, once, pixel by pixel.
  Cloth.get(name) -> SurfaceAppearance?      yields the first time; names: quilt linen ticking knit felt glow silk paper wood paint
  Cloth.wear(part, name, colour?)            puts a copy on a MeshPart; the colours of the mesh come through
  Cloth.square(i, j) -> colour, print, star  one square of the quilt; the land and the blanket on your bed ask the same
  Cloth.cell(print, star, cx, cz) -> (a, b) -> Vector2     where a quarter-of-a-quarter of that square lies in the picture
  Cloth.stitch(k, colour)                    0..n: the thread of the quilt glows, on everything given to Cloth.glows(part)
The engine keeps these pictures live (about 14 MB of the 80 MB a client has). ]]
local AssetService = game:GetService("AssetService")

local Cloth = {}
Cloth.slice = 0.03 -- seconds of painting in one frame

-- r g b, height 0..1, roughness, glow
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
			local r: number, g: number, b: number, z: number, ro: number, e: any = fn(x + 0.5, y + 0.5)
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
-- A square is 4 x 4 pieces. Five prints, each as a middle, an edge (seam at b = 0) and a corner (seams at a = 0, b = 0),
-- and one quarter of a big star (its middle at a = b = 1). Turning a piece by quarters makes the whole square.
local PIECE = 256
local STUDS = 10 -- of the land in one piece
local function prints(p: number, a: number, b: number): number -- 0 ground .. 1 print
	if p == 1 then -- dots
		local x, y = a * 4, b * 4
		local d = 9
		for k = 0, 1 do
			local u, v = (x + k * 0.5) % 1 - 0.5, (y + k * 0.5) % 1 - 0.5
			d = min(d, sqrt(u * u + v * v))
		end
		return 1 - edge(0.12, 0.17, d)
	elseif p == 2 then -- checks
		local u, v = (a * 4) % 1, (b * 4) % 1
		local s = edge(0.23, 0.27, u) - edge(0.73, 0.77, u)
		local t = edge(0.23, 0.27, v) - edge(0.73, 0.77, v)
		return (s + t) * 0.5
	elseif p == 3 then -- small stars
		local best = 0
		for k = 0, 1 do
			local u, v = (a * 2.0 + k * 0.5) % 1 - 0.5, (b * 2.0 + k * 0.5) % 1 - 0.5
			local x, y = abs(u), abs(v)
			local r = sqrt(x * x + y * y)
			local arm = min(x, y) * 7 + max(x, y)
			local arm2 = abs(x - y) * 0.7071 * 7 + (x + y) * 0.7071
			best = max(best, 1 - edge(0.15, 0.18, arm), 1 - edge(0.1, 0.13, arm2), 1 - edge(0.03, 0.05, r))
		end
		return best
	elseif p == 4 then -- flowers
		local best = 0
		for k = 0, 1 do
			local u, v = (a * 2 + k * 0.5) % 1 - 0.5, (b * 2 + k * 0.5) % 1 - 0.5
			local r = sqrt(u * u + v * v)
			local w = math.atan2(v, u)
			local petal = 0.105 + 0.045 * cos(w * 8)
			best = max(best, (1 - edge(petal - 0.02, petal + 0.012, r)) * edge(0.035, 0.05, r))
		end
		return best
	end
	return 0
end

local function quilt(px: number, py: number): (number, number, number, number, number, number)
	local n = floor(py / PIECE) * 4 + floor(px / PIECE)
	local a, b = (px % PIECE) / PIECE, (py % PIECE) / PIECE
	local print, kind = n % 5, n // 5
	local star = n == 15
	-- the weave
	local k = 0.8
		+ loop(a * 128, b * 5, 128, 5, 1) * 0.05
		+ loop(a * 5, b * 128, 5, 128, 2) * 0.05
		+ loop(a * 3, b * 3, 3, 3, 3) * 0.07
	local warm, glow = 0, 0
	local z = 0.0
	if star then
		-- eight long diamonds, light and dark halves
		local x, y = (1 - a) * STUDS, (1 - b) * STUDS
		local r = sqrt(x * x + y * y)
		local w = math.atan2(y, x) % (pi / 4)
		local half = if w < pi / 8 then w else pi / 4 - w
		local tip = 9.2 * sin(pi / 8) / sin(pi / 8 + half * 1.0) * (1 - half * 0.62)
		local inside = 1 - edge(tip - 0.1, tip + 0.1, r)
		local shade = if w < pi / 8 then 1.0 else 0.86
		k = k * (1 - inside) * 0.92 + inside * (k + 0.2) * shade
		warm = inside * 0.5
		local rim = abs(r - tip)
		z = 0.55 + 0.35 * edge(0, 1.4, rim)
		local line = (1 - edge(0.05, 0.13, abs(r - tip + 0.45))) * (if (w * 40) % 1 < 0.6 then 1 else 0)
		k += line * 0.1
		glow = line * inside
	else
		local p = prints(print, a, b)
		k += p * (if print == 2 then -0.13 elseif print == 1 or print == 3 then 0.19 else 0.15)
		warm = p * (if print == 2 then 0 else 0.35)
		-- quilted in diamonds, each a little pillow, sewn down along its lines
		local u, v = (a + b) % 1, (a - b) % 1
		local du, dv = min(u, 1 - u), min(v, 1 - v)
		local puff = sqrt(edge(0, 0.3, du) * edge(0, 0.3, dv))
		z = 0.35 + 0.5 * puff
		k *= 0.86 + 0.16 * edge(0, 0.1, min(du, dv))
		local near, along = du, (a - b) * 16
		if dv < du then
			near, along = dv, (a + b) * 16
		end
		if near * STUDS * 0.7071 < 0.1 and along % 1 < 0.62 then
			k += 0.13
			z += 0.05
		end
	end
	if kind > 0 and not star then
		local far, along = b * STUDS, a * STUDS
		if kind == 2 and a < b then
			far, along = a * STUDS, b * STUDS
		end
		local groove = edge(0, 1.5, far)
		z *= 0.12 + 0.88 * sqrt(groove)
		k *= 0.62 + 0.38 * edge(0, 0.55, far)
		-- thread on both sides of the seam
		local thread = (1 - edge(0.09, 0.16, abs(far - 0.85)))
			* edge(0.1, 0.16, along % 1)
			* (1 - edge(0.7, 0.76, along % 1))
		k = k * (1 - thread) + 1.0 * thread
		z += thread * 0.16
		warm = warm * (1 - thread) + thread
		glow = max(glow, thread)
	end
	k += (hash(px, py) - 0.5) * 0.035
	return k, k * (1 - warm * 0.035), k * (1 - warm * 0.13), z, 0.86, glow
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
local TINTS = {
	rgb(255, 244, 222), -- cream
	rgb(176, 198, 246), -- sky
	rgb(126, 152, 222), -- blue
	rgb(222, 226, 250), -- pale
	rgb(92, 116, 194), -- night
	rgb(202, 190, 240), -- lilac
}
local PEACH = rgb(255, 188, 146)
function Cloth.square(i: number, j: number): (Color3, number, boolean)
	local h = hash(i * 1.7 + 3, j * 2.3 + 5)
	local c = (i * 2 + j * 3 + floor(h * 1.99)) % #TINTS + 1
	local tint = TINTS[c]
	if (i * 5 + j * 7) % 17 == 3 then
		tint = PEACH
	end
	return tint, (i + j * 2 + floor(h * 2.99)) % 5, (i + j) % 2 == 0 and hash(j + 9, i) > 0.42
end

local IN = 1.2 / 1024
function Cloth.cell(print: number, star: boolean, cx: number, cz: number): (number, number) -> Vector2
	local ex, ez = cx == 0 or cx == 3, cz == 0 or cz == 3
	local kind = if ex and ez then 2 elseif ex or ez then 1 else 0
	local n = if kind == 0 and star then 15 else kind * 5 + print
	local turn: number
	if kind == 1 then
		turn = if cz == 0 then 0 elseif cx == 3 then 1 elseif cz == 3 then 2 else 3
	else
		turn = if cx < 2 then (if cz < 2 then 0 else 3) else (if cz < 2 then 1 else 2)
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
