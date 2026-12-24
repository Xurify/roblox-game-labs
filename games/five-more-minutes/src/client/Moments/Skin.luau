--!strict
--!native
--[[ Cloth for things in the world: colour and relief, painted in code (SurfaceAppearance). The engine only takes live pictures
for these, and they count against 80 MB for the whole game, so there are few and they are small.
  Skin.make(name, n, relief, fn) -> SurfaceAppearance?     fn(x, y) -> r, g, b, height 0..1, rough;  n pixels a side
  Skin.quilt()    the blanket of your bed with the title sewn on     Skin.linen()    the sheet, tiles
  Skin.wool()     knitted, tiles ]]
local AssetService = game:GetService("AssetService")

local Ui = script.Parent.Parent.Ui
local Letters = require(Ui.Letters)
local Sew = require(Ui.Sew)

local Skin = {}
local floor, abs, max, min, sqrt, sin, cos, clamp, noise =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.cos, math.clamp, math.noise
local edge = Sew.edge

type Pixel = (x: number, y: number) -> (number, number, number, number, number)
Skin.live = {} :: { EditableImage } -- they have to stay alive
local function live(n: number, buf: buffer): Content
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	table.insert(Skin.live, img)
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
	return Content.fromObject(img)
end

function Skin.make(name: string, n: number, relief: number, fn: Pixel): SurfaceAppearance?
	local m = n // 2
	local colour, high = buffer.create(n * n * 4), buffer.create(m * m * 4)
	local rough = buffer.create(128 * 128 * 4)
	local rk = n // 128
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local r, g, b, z, ro = fn(x + 0.5, y + 0.5)
			buffer.writeu32(
				colour,
				(y * n + x) * 4,
				0xFF000000
					+ floor(clamp(b, 0, 1) * 255) * 65536
					+ floor(clamp(g, 0, 1) * 255) * 256
					+ floor(clamp(r, 0, 1) * 255)
			)
			local i = ((y // 2) * m + x // 2) * 4
			buffer.writef32(high, i, buffer.readf32(high, i) + z * 0.25)
			if x % rk == 0 and y % rk == 0 then
				buffer.writeu32(
					rough,
					((y // rk) * 128 + x // rk) * 4,
					0xFF000000 + floor(clamp(ro, 0, 1) * 255) * 0x010101
				)
			end
		end
		Sew.rest()
	end
	local normal = buffer.create(m * m * 4)
	for y = 0, m - 1 do
		local up, down = ((y - 1) % m) * m, ((y + 1) % m) * m
		for x = 0, m - 1 do
			local dx = (
				buffer.readf32(high, (y * m + (x + 1) % m) * 4) - buffer.readf32(high, (y * m + (x - 1) % m) * 4)
			)
				* relief
				/ 2
			local dy = (buffer.readf32(high, (down + x) * 4) - buffer.readf32(high, (up + x) * 4)) * relief / 2
			local l = 1 / sqrt(dx * dx + dy * dy + 1)
			buffer.writeu32(
				normal,
				(y * m + x) * 4,
				0xFF000000
					+ floor((l * 0.5 + 0.5) * 255) * 65536
					+ floor((dy * l * 0.5 + 0.5) * 255) * 256
					+ floor((-dx * l * 0.5 + 0.5) * 255)
			)
		end
		Sew.rest()
	end
	local ok, skin = pcall(function(): SurfaceAppearance
		return (AssetService :: any):CreateSurfaceAppearanceAsync({
			ColorMap = live(n, colour),
			NormalMap = live(m, normal),
			RoughnessMap = live(128, rough),
		})
	end)
	if not ok then
		warn("[Skin] " .. name .. ": " .. tostring(skin))
		return nil
	end
	skin.Name = name
	return skin
end

type RGB = { number }
local function rgb(r: number, g: number, b: number): RGB
	return { r / 255, g / 255, b / 255 }
end
local NIGHT, CREAM = rgb(38, 46, 104), rgb(244, 232, 208)
-- the patches are the land you fall onto: the same cloths, the same colours (Look/Cloth)
local STUFF = { -- ground, second colour, cloth
	{ rgb(74, 116, 214), rgb(236, 240, 255), "rib" },
	{ rgb(126, 62, 168), rgb(168, 96, 200), "tuft" },
	{ rgb(214, 92, 108), rgb(255, 238, 220), "knit" },
	{ rgb(160, 188, 240), rgb(255, 246, 226), "star" },
	{ rgb(40, 140, 150), rgb(96, 190, 190), "tuft" },
	{ rgb(250, 238, 216), rgb(206, 76, 78), "flower" },
	{ rgb(112, 150, 230), rgb(244, 244, 255), "knit" },
	{ rgb(236, 180, 92), rgb(255, 236, 190), "rib" },
}

type Made = { done: boolean, skin: SurfaceAppearance? }
local cache: { [string]: Made } = {}
local function once(name: string, fn: () -> SurfaceAppearance?): SurfaceAppearance?
	local c = cache[name]
	if not c then
		local new: Made = { done = false, skin = nil }
		cache[name] = new
		new.skin = fn()
		new.done = true
		c = new
	end
	local got = c :: Made
	while not got.done do
		task.wait()
	end
	local skin = got.skin
	return if skin then skin:Clone() else nil
end

Skin.SIDE = 9.2 -- studs the whole picture covers
function Skin.quilt(): SurfaceAppearance?
	return once("quilt", function()
		local N = 1024
		local P = N / 8 -- one patch
		-- a dark panel for the title, patches all round it
		local X0, X1, Y0, Y1 = P * 1.42, N - P * 1.42, 34, P * 4.86
		local mid = N / 2
		local function row(text: string, y: number, wide: number): (Letters.Laid, number)
			local h = wide / Letters.width(text)
			return Letters.lay(text, mid - wide / 2, y, h, h * 0.1), h * 0.1
		end
		local top, fat1 = row("Set the", Y0 + 236, 500)
		local low, fat2 = row("Alarm", Y1 - 78, 520)
		local stars = {
			{ X0 + 62, Y0 + 74, 17 },
			{ X1 - 60, Y0 + 60, 20 },
			{ X1 - 44, Y0 + 300, 13 },
			{ X0 + 40, Y1 - 50, 14 },
			{ X1 - 70, Y1 - 40, 17 },
			{ X0 + 36, Y0 + 292, 11 },
			{ mid + 30, Y0 + 56, 10 },
		}
		return Skin.make("quilt", N, 9, function(x, y)
			local weave = Sew.linen(x, y, 3.1)
			local r, g, b, z, ro = 0, 0, 0, 0.4 + (weave - 1) * 0.55, 0.92
			local panel = min(x - X0, X1 - x, y - Y0, Y1 - y)
			local seam, along
			if panel > 0 then
				local wash = 1 + noise(x * 0.006, y * 0.006, 2) * 0.24
				r, g, b = NIGHT[1] * wash, NIGHT[2] * wash, NIGHT[3] * wash
				seam = panel
				along = if min(x - X0, X1 - x) < min(y - Y0, Y1 - y) then y else x
				z += 0.28 * edge(0, 46, panel)
				-- a line of running stitches round it
				local a, t = Sew.running(along, panel - 17, 19, 12, 4.6)
				r += (0.96 * t - r) * a
				g += (0.78 * t - g) * a
				b += (0.42 * t - b) * a
				z += a * 0.35
				for _, s in stars do
					local dx, dy = x - s[1], y - s[2]
					if abs(dx) < 26 and abs(dy) < 26 then
						for i = 0, 2 do
							local c, q = cos(i * 1.047 + 0.3), sin(i * 1.047 + 0.3)
							local d = Sew.line(dx, dy, -c * s[3], -q * s[3], c * s[3], q * s[3])
							local st = 1 - edge(1.6, 3.2, d)
							r += (0.98 - r) * st
							g += (0.88 - g) * st
							b += (0.62 - b) * st
							z += st * 0.25
						end
					end
				end
				for i = 1, 2 do
					local laid, fat = if i == 1 then top else low, if i == 1 then fat1 else fat2
					local lit, k, high, dark = Letters.at(laid, x, y, fat, 4)
					local sh = 1 - dark * 0.55
					r, g, b = r * sh, g * sh, b * sh
					local cr, cg, cb =
						if i == 1 then 0.97 else 1, if i == 1 then 0.92 else 0.79, if i == 1 then 0.82 else 0.44
					r += (cr * k - r) * lit
					g += (cg * k - g) * lit
					b += (cb * k - b) * lit
					z += (0.75 * high) * lit
					ro -= 0.35 * lit
				end
				weave = 1 + (weave - 1) * 0.8
			else
				local i, j = floor(x / P), floor(y / P)
				local s = STUFF[(i * 3 + j * 5 + (i * j) % 3) % #STUFF + 1]
				local fx, fy = x - i * P, y - j * P
				local ex0, ey0 = min(fx, P - fx), min(fy, P - fy)
				local k, up, tone = 0, 0, 1 -- how much of the second colour, relief, light and dark
				if s[3] == "rib" then
					-- corduroy, sewn round and round
					local d = min(ex0, ey0)
					local rib = abs(sin(d * math.pi / 6.4))
					up, tone = rib * 0.5, 0.62 + 0.44 * rib
					k = if floor(d / 6.4) % 4 == 3 then 0.85 else 0
				elseif s[3] == "tuft" then
					local u, v = (fx + fy) / 42.67, (fx - fy) / 42.67
					local puff = sqrt(abs(sin(u * math.pi) * sin(v * math.pi)))
					up, tone = puff * 1.5, 0.66 + 0.42 * puff
					local cx, cy = (fx + 21.3) % 42.67 - 21.3, (fy + 21.3) % 42.67 - 21.3
					local button = 1 - edge(3.4, 4.6, sqrt(cx * cx + cy * cy))
					k, up = button, up + button * 0.7
				elseif s[3] == "knit" then
					local u, v = fx / 10.67, fy / 9.14
					local side = abs(u % 1 - 0.5) * 2
					local w = v + side * 0.6
					local strand = max(sin(w % 1 * math.pi), 0) ^ 0.6 * sin(clamp(side, 0.05, 0.95) * math.pi) ^ 0.4
					up, tone = strand * 0.8, 0.56 + 0.5 * strand
					local col, n = floor(u) % 3, floor(w) % 7
					k = if n == 3 or (n == 2 or n == 4) and col ~= 1 or (n == 1 or n == 5) and col == 0 then 1 else 0
				elseif s[3] == "star" then
					local u, v = abs(fx - P / 2) / P, abs(fy - P / 2) / P
					local arm = min(u, v) * 4.2 + max(u, v)
					local slant = abs(u - v) * 0.7071 * 4.2 + (u + v) * 0.7071
					k = max(1 - edge(0.33, 0.35, arm), 1 - edge(0.25, 0.27, slant))
					up = k * 0.5
				else
					local u, v = (fx + (if (fy // 32) % 2 == 0 then 0 else 16)) % 32 - 16, fy % 32 - 16
					local q, a = sqrt(u * u + v * v), math.atan2(v, u)
					k = 1 - edge(5.4, 7, q - 1.9 * cos(a * 5))
					up = k * 0.35
				end
				local A, B = s[1] :: RGB, s[2] :: RGB
				r, g, b =
					(A[1] + (B[1] - A[1]) * k) * tone,
					(A[2] + (B[2] - A[2]) * k) * tone,
					(A[3] + (B[3] - A[3]) * k) * tone
				z += up
				local ex, ey = min(fx, P - fx), min(fy, P - fy)
				seam = min(ex, ey, -panel)
				along = if ex < ey then y else x
				z += 0.28 * edge(0, 40, seam)
				local a, t = Sew.running(along, seam - 9, 15, 9, 3.4)
				r += (CREAM[1] * t - r) * a
				g += (CREAM[2] * t - g) * a
				b += (CREAM[3] * t - b) * a
				z += a * 0.25
			end
			local k = weave * (0.6 + 0.4 * edge(0, 7, seam))
			return r * k, g * k, b * k, z, ro
		end)
	end)
end

-- 32 threads to a side, with a little dark between them, as wide apart as the ropes of the net below (Net)
Skin.THREADS = 32
function Skin.linen(): SurfaceAppearance?
	return once("linen", function()
		local N = 512
		local S = N / Skin.THREADS
		return Skin.make("linen", N, 7, function(x, y)
			local u, v = x / S, y / S
			local iu, iv = floor(u), floor(v)
			local fu, fv = u - iu - 0.5, v - iv - 0.5
			local over = (iu + iv) % 2 == 0
			local R = 0.38
			-- height of the two threads here: they go over and under each other
			local hu = if abs(fu) < R
				then sqrt(R * R - fu * fu) + 0.16 * cos(fv * math.pi) * (if over then 1 else -1)
				else -1
			local hv = if abs(fv) < R
				then sqrt(R * R - fv * fv) + 0.16 * cos(fu * math.pi) * (if over then -1 else 1)
				else -1
			local h = max(hu, hv)
			if h < -0.5 then
				return 0.05, 0.06, 0.16, 0, 1
			end
			local warp = hu > hv
			local a, l = if warp then fu else fv, if warp then v else u
			local twist = 0.88 + 0.16 * cos((l * 2.6 + a * 2.2) * 6.283)
			local own = 0.94 + 0.12 * Sew.hash(if warp then iu else iv, if warp then 3 else 8)
			local k = (0.52 + 0.62 * clamp(h / 0.5, 0, 1)) * twist * own
			return 0.95 * k, 0.87 * k, 0.74 * k, 0.3 + h, 0.95
		end)
	end)
end

-- knitted, white, to be tinted by the colour of the part: 12 stitches to a side
function Skin.wool(): SurfaceAppearance?
	return once("wool", function()
		local N = 512
		local W, H = N / 10, N / 14
		return Skin.make("wool", N, 10, function(x, y)
			-- every stitch is a V of two leaning strands
			local u = x / W
			local i = floor(u)
			local f = u - i - 0.5
			local side = if f < 0 then -1 else 1
			local lean = abs(f) * 1.25
			local v = y / H + lean
			local j = floor(v)
			local q = v - j - 0.5
			local across = (abs(f) - 0.25) / 0.25
			local d = sqrt(across * across * 0.85 + q * q * 3.2)
			local h = sqrt(max(0, 1 - d * d))
			local fibre = 0.9
				+ 0.14 * sin((q * 5 + across * 2.2 * side) * 4 + i * 2)
				+ noise(x * 0.16, y * 0.16, 2) * 0.16
			local fuzz = noise(x * 0.35, y * 0.35, 7) * 0.12
			local k = (0.4 + 0.62 * h) * fibre + fuzz
			return k, k * 0.985, k * 0.96, h * 0.9 + fuzz * 0.5, 1
		end)
	end)
end

return Skin
