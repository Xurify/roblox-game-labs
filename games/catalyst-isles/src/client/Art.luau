--!strict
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

local floor, abs, sqrt, sin, cos, min, max = math.floor, math.abs, math.sqrt, math.sin, math.cos, math.min, math.max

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

-- Calm limestone flags with cobalt keystones: the ground you fight on. 512 px over 20 studs.
function Art.flagstones(): Content?
	return paint(512, 512, function(x, y)
		local cell = 128
		local cx, cy = floor(x / cell), floor(y / cell)
		local u, v = x - cx * cell - 64, y - cy * cell - 64
		local id = (cx * 7 + cy * 13) % 5
		local tone = 0.9 + id * 0.018
		local n = Paint.fbm(x / 60, y / 60, 3, 3) - 0.5
		local r: number, g: number, b: number = 0.86 * tone, 0.815 * tone, 0.725 * tone
		r = r + n * 0.12
		g = g + n * 0.11
		b = b + n * 0.08
		-- grout
		local edge = 64 - max(abs(u), abs(v))
		local grout = 1 - step(1.5, 4, edge + n * 2)
		r = mix(r, 0.6, grout * 0.7)
		g = mix(g, 0.565, grout * 0.7)
		b = mix(b, 0.52, grout * 0.7)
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
			r = mix(r, 0.17, key * 0.86)
			g = mix(g, 0.35, key * 0.86)
			b = mix(b, 0.64, key * 0.86)
			r = mix(r, 0.9, ring * 0.8)
			g = mix(g, 0.87, ring * 0.8)
			b = mix(b, 0.8, ring * 0.8)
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
		local wash = 0.72 + n * 0.7
		r = mix(r, 0.14, ink * wash)
		g = mix(g, 0.33, ink * wash)
		b = mix(b, 0.66, ink * wash)
		r = mix(r, 0.86, gold * 0.75)
		g = mix(g, 0.65, gold * 0.75)
		b = mix(b, 0.28, gold * 0.75)
		local edge = 1 - max(au, av)
		local grout = 1 - step(0.015, 0.05, edge)
		r = mix(r, 0.62, grout * 0.75)
		g = mix(g, 0.6, grout * 0.75)
		b = mix(b, 0.56, grout * 0.75)
		return r, g, b, 1
	end)
end

-- The orrery inlaid at the heart of the plaza: rings, rays and six element suns.
function Art.medallion(): Content?
	local els = { "Fire", "Storm", "Wind", "Frost", "Toxic", "Stone" }
	return paint(512, 512, function(px, py)
		-- wrapped by half a tile because the disc is centred on the UV origin
		local x, y = (px + 256) % 512, (py + 256) % 512
		local u, v = (x - 256) / 256, (y - 256) / 256
		local rad = sqrt(u * u + v * v)
		local ang = math.atan2(v, u)
		local n = Paint.fbm(x / 40, y / 40, 5, 3) - 0.5
		local r: number, g: number, b: number = 0.9 + n * 0.08, 0.87 + n * 0.08, 0.8 + n * 0.06
		local ink, gold = 0, 0
		local function ring(at: number, w: number): number
			return step(at - w - 0.006, at - w, rad) - step(at + w, at + w + 0.006, rad)
		end
		ink = max(ink, ring(0.93, 0.035), ring(0.5, 0.012), ring(0.3, 0.01))
		gold = max(gold, ring(0.86, 0.012), ring(0.985, 0.012))
		-- sixteen-point star
		local a16 = abs(((ang / (math.pi / 8)) % 1) - 0.5) * 2
		local reach = 0.3 + 0.42 * a16 ^ 1.6
		if rad > 0.3 and rad < reach + 0.05 then
			ink = max(ink, 1 - step(reach - 0.01, reach, rad))
		end
		if rad < 0.27 then
			local s = 0.13 + 0.12 * abs(cos(ang * 4)) ^ 2
			gold = max(gold, 1 - step(s - 0.01, s, rad))
		end
		local w = 0.8 + n * 0.6
		r = mix(r, 0.13, ink * w)
		g = mix(g, 0.31, ink * w)
		b = mix(b, 0.64, ink * w)
		r = mix(r, 0.87, gold * 0.9)
		g = mix(g, 0.66, gold * 0.9)
		b = mix(b, 0.28, gold * 0.9)
		for i, e in els do
			local a = i / 6 * math.pi * 2
			local d = sqrt((u - cos(a) * 0.68) ^ 2 + (v - sin(a) * 0.68) ^ 2)
			local c = Art.Element[e]
			local k = 1 - step(0.085, 0.095, d)
			local o = (1 - step(0.115, 0.125, d)) * (1 - k)
			r = mix(r, c.R * 0.9, k)
			g = mix(g, c.G * 0.9, k)
			b = mix(b, c.B * 0.9, k)
			r = mix(r, 0.12, o)
			g = mix(g, 0.28, o)
			b = mix(b, 0.6, o)
		end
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
