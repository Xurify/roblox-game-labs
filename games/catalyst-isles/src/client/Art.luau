--!strict
--!native
--!optimize 2
-- The porcelain palette, the painted tile textures and the element colours every module shares.
local AssetService = game:GetService("AssetService")

local Paint = require(script.Parent.Kit.Paint)

local Art = {}

local function C(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Art.rgb = C

Art.Porcelain = C(246, 241, 230)
Art.Chalk = C(228, 219, 201)
Art.Stone = C(206, 194, 173)
Art.Cobalt = C(31, 79, 168)
Art.DeepCobalt = C(22, 50, 112)
Art.Sea = C(44, 181, 184)
Art.Pink = C(229, 67, 138)
Art.Gold = C(217, 164, 65)
Art.Ink = C(20, 35, 63)
Art.Leaf = C(74, 118, 74)

Art.Element = {
	Fire = C(255, 106, 61),
	Frost = C(143, 227, 255),
	Storm = C(255, 224, 102),
	Toxic = C(155, 224, 74),
	Wind = C(199, 245, 227),
	Stone = C(201, 154, 107),
} :: { [string]: Color3 }

function Art.element(name: string?): Color3
	return Art.Element[name or ""] or Art.Porcelain
end

local floor, abs, sqrt, cos, min, max = math.floor, math.abs, math.sqrt, math.cos, math.min, math.max

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function step(e0: number, e1: number, x: number): number
	local t = max(0, min(1, (x - e0) / (e1 - e0)))
	return t * t * (3 - 2 * t)
end

-- Paint.image bakes to DataModel content, which SurfaceAppearance shows as white; keep the live image instead.
local function paint(w: number, h: number, fn: (x: number, y: number) -> (number, number, number, number)): Content?
	local buf = buffer.create(w * h * 4)
	local clock = os.clock()
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local r, g, b, a = fn(x + 0.5, y + 0.5)
			local i = (y * w + x) * 4
			buffer.writeu8(buf, i, max(0, min(r, 1)) * 255)
			buffer.writeu8(buf, i + 1, max(0, min(g, 1)) * 255)
			buffer.writeu8(buf, i + 2, max(0, min(b, 1)) * 255)
			buffer.writeu8(buf, i + 3, max(0, min(a, 1)) * 255)
		end
		if os.clock() - clock > 0.008 then
			task.wait()
			clock = os.clock()
		end
	end
	local ok, img = pcall(function(): EditableImage
		local made = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
		made:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), buf)
		return made
	end)
	return if ok then Content.fromObject(img) else nil
end

-- Soft contact shadow, tinted cobalt.
function Art.shadow(): Content?
	return paint(64, 64, function(x, y)
		local d = sqrt((x - 32) ^ 2 + (y - 32) ^ 2) / 32
		local k = 1 - step(0.15, 1, d)
		return 0.1, 0.14, 0.3, k * 0.62
	end)
end

-- Tileable Aegean wave swells painted once for the open sea.
function Art.sea(): Content?
	local tau = math.pi * 2
	local sin = math.sin
	return paint(256, 256, function(x, y)
		local u, v = x / 256 * tau, y / 256 * tau
		local w1 = sin(u * 2 + v + sin(u - v * 2) * 0.65)
		local w2 = sin(u * 3 - v * 2 + cos(u * 2 + v) * 0.55)
		local w3 = cos(u * 5 + v * 3 - sin(u * 2 - v * 3) * 0.45)
		local swell = 0.5 + 0.28 * w1 + 0.14 * w2 + 0.08 * w3
		local crest = step(0.55, 0.92, swell)
		local r = mix(0.11, 0.29, crest)
		local g = mix(0.65, 0.81, crest)
		local b = mix(0.69, 0.84, crest)
		return r, g, b, 1
	end)
end

-- Calm limestone flags with cobalt keystones: the ground you fight on. 512 px over 20 studs.
function Art.flagstones(): Content?
	return paint(512, 512, function(x, y)
		local cell = 128
		local cx, cy = floor(x / cell), floor(y / cell)
		local u, v = x - cx * cell - 64, y - cy * cell - 64
		local id = (cx * 7 + cy * 13) % 5
		local tone = 0.9 + id * 0.018
		local n = Paint.fbm(x / 60, y / 60, 3, 3) - 0.5
		local r: number, g: number, b: number = 0.97 * tone, 0.9 * tone, 0.765 * tone
		r = r + n * 0.12
		g = g + n * 0.11
		b = b + n * 0.08
		-- grout
		local edge = 64 - max(abs(u), abs(v))
		local grout = 1 - step(1.5, 4, edge + n * 2)
		r = mix(r, 0.72, grout * 0.7)
		g = mix(g, 0.64, grout * 0.7)
		b = mix(b, 0.53, grout * 0.7)
		-- lit upper-left lip, shaded lower-right
		local lip = step(4, 9, edge) - step(9, 16, edge)
		local side = if abs(u) > abs(v) then -u else -v
		local l = lip * (if side > 0 then 0.05 else -0.06)
		r = r + l
		g = g + l
		b = b + l
		-- keystone diamond on each corner
		local kx, ky = 64 - abs(u), 64 - abs(v)
		local d = kx + ky
		local key = 1 - step(24, 26, d)
		local ring = key * step(17, 19, d)
		local alt = (cx + (if u > 0 then 1 else 0) + cy + (if v > 0 then 1 else 0)) % 2
		if alt == 0 then
			r = mix(r, 0.5, key * 0.5)
			g = mix(g, 0.6, key * 0.5)
			b = mix(b, 0.74, key * 0.5)
			r = mix(r, 0.9, ring * 0.5)
			g = mix(g, 0.87, ring * 0.5)
			b = mix(b, 0.8, ring * 0.5)
		end
		return r, g, b, 1
	end)
end

-- Azulejo: hand-painted cobalt tiles, two motifs in a checker. 512 px over 20 studs.
function Art.azulejo(): Content?
	return paint(512, 512, function(x, y)
		local cell = 128
		local cx, cy = floor(x / cell), floor(y / cell)
		local u, v = (x - cx * cell - 64) / 64, (y - cy * cell - 64) / 64
		local au, av = abs(u), abs(v)
		local n = Paint.fbm(x / 34, y / 34, 9, 3) - 0.5
		local r: number, g: number, b: number = 0.89 + n * 0.08, 0.87 + n * 0.08, 0.82 + n * 0.06
		local rad = sqrt(u * u + v * v)
		local ang = math.atan2(v, u)
		local ink, gold = 0, 0
		-- quarter rings meeting at the corners
		local kr = sqrt((1 - au) ^ 2 + (1 - av) ^ 2)
		ink = max(ink, step(0.5, 0.53, kr) - step(0.6, 0.63, kr))
		ink = max(ink, (step(0.66, 0.68, kr) - step(0.69, 0.71, kr)) * 0.8)
		gold = max(gold, 1 - step(0.24, 0.27, kr))
		ink = max(ink, step(0.24, 0.27, kr) - step(0.31, 0.34, kr))
		if (cx + cy) % 2 == 0 then
			local petal = 0.44 + 0.13 * cos(ang * 8)
			ink = max(ink, 1 - step(petal - 0.03, petal, rad))
			ink = min(ink, 1 - (1 - step(0.2, 0.23, rad)) * 0.95)
			gold = max(gold, 1 - step(0.1, 0.13, rad))
		else
			local dia = au + av
			ink = max(ink, step(0.36, 0.39, dia) - step(0.52, 0.55, dia))
			ink = max(ink, 1 - step(0.17, 0.2, dia))
		end
		local wash = 0.36 + n * 0.4
		r = mix(r, 0.14, ink * wash)
		g = mix(g, 0.33, ink * wash)
		b = mix(b, 0.66, ink * wash)
		r = mix(r, 0.88, gold * 0.4)
		g = mix(g, 0.74, gold * 0.4)
		b = mix(b, 0.48, gold * 0.4)
		local edge = 1 - max(au, av)
		local grout = 1 - step(0.015, 0.05, edge)
		r = mix(r, 0.62, grout * 0.75)
		g = mix(g, 0.6, grout * 0.75)
		b = mix(b, 0.56, grout * 0.75)
		return r, g, b, 1
	end)
end

-- Puts a painted texture on a mesh template before it is cloned.
function Art.texture(part: MeshPart, image: Content?): boolean
	if not image then
		return false
	end
	local ok, made = pcall(function(): SurfaceAppearance
		return (AssetService :: any):CreateSurfaceAppearanceAsync({ ColorMap = image })
	end)
	if ok and made then
		made.Parent = part
		return true
	end
	warn("[Art] texture failed: " .. tostring(made))
	return false
end

return Art
