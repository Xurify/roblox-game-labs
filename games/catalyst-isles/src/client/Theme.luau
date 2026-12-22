--!strict
--!native
--!optimize 2
-- The interface is made of the same glazed tile as the isles: painted plates, element glyphs, vials and gold repairs.
-- Every image is drawn in code once at boot; labels asking for one early are filled in when it is ready.
local TextService = game:GetService("TextService")
local Paint = require(script.Parent.Kit.Paint)
local Motion = require(script.Parent.Kit.Motion)
local Sfx = require(script.Parent.Kit.Sfx)
local Icons = require(script.Parent.Kit.Icons)
local Art = require(script.Parent.Art)

local Theme = {}

local C = Art.rgb
Theme.Ink = Art.Ink
Theme.Soft = C(78, 92, 118)
Theme.Cobalt = Art.Cobalt
Theme.Deep = Art.DeepCobalt
Theme.Porcelain = Art.Porcelain
Theme.Gold = Art.Gold
Theme.GoldInk = C(146, 98, 22)
Theme.Pink = Art.Pink
Theme.Sea = Art.Sea
Theme.Good = C(38, 128, 96)
Theme.Bad = C(196, 52, 60)

Theme.Display = Font.new("rbxasset://fonts/families/Balthazar.json", Enum.FontWeight.Regular)
Theme.Body = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.SemiBold)
Theme.Bold = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)

-- Text sizes, largest first.
Theme.XL, Theme.L, Theme.M, Theme.S, Theme.XS = 46, 32, 24, 20, 18

-- Element colours dark enough to read as text on porcelain.
Theme.ElementInk = {
	Fire = C(204, 66, 24),
	Frost = C(28, 124, 176),
	Storm = C(160, 112, 8),
	Toxic = C(74, 128, 20),
	Wind = C(30, 134, 108),
	Stone = C(136, 88, 46),
} :: { [string]: Color3 }

local floor, abs, sqrt, sin, cos, atan2, min, max, pi =
	math.floor, math.abs, math.sqrt, math.sin, math.cos, math.atan2, math.min, math.max, math.pi

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function step(e0: number, e1: number, x: number): number
	local t = max(0, min(1, (x - e0) / (e1 - e0)))
	return t * t * (3 - 2 * t)
end
local function cover(d: number): number
	return max(0, min(1, 0.5 - d))
end
local function seg(x: number, y: number, ax: number, ay: number, bx: number, by: number): number
	local dx, dy = bx - ax, by - ay
	local t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
	return sqrt((x - ax - dx * t) ^ 2 + (y - ay - dy * t) ^ 2)
end
local function poly(x: number, y: number, p: { number }): number
	local best = math.huge
	local inside = false
	local n = #p
	local jx, jy = p[n - 1], p[n]
	for i = 1, n, 2 do
		local ix, iy = p[i], p[i + 1]
		best = min(best, seg(x, y, ix, iy, jx, jy))
		if (iy > y) ~= (jy > y) and x < (jx - ix) * (y - iy) / (jy - iy) + ix then
			inside = not inside
		end
		jx, jy = ix, iy
	end
	return if inside then -best else best
end

type RGB = { number }
local PORC: RGB = { 0.968, 0.948, 0.905 }
local COB: RGB = { 0.122, 0.31, 0.66 }
local GOLD: RGB = { 0.85, 0.645, 0.255 }
local SEA: RGB = { 0.17, 0.71, 0.72 }

local function toward(r: number, g: number, b: number, c: RGB, k: number): (number, number, number)
	return r + (c[1] - r) * k, g + (c[2] - g) * k, b + (c[3] - b) * k
end

type Look = {
	size: number,
	radius: number,
	fill: RGB,
	low: RGB,
	border: RGB,
	bw: number,
	hair: RGB?,
	hairAt: number?,
	corner: number?, -- azulejo quarter rosette radius
	gloss: number?,
	inset: boolean?,
	shadow: number?,
	notch: number?,
}

local function glaze(o: Look): Content?
	local s = o.size
	local pad = 8
	local h = s / 2 - pad
	local shadow = o.shadow or 0.4
	return Paint.image(s, s, function(px, py)
		local x, y = px - s / 2, py - s / 2
		local d = Paint.roundBox(x, y, h, h, o.radius)
		if o.notch then
			-- Concave corners, like a cut tile.
			local cx, cy = h - abs(x), h - abs(y)
			d = max(d, o.notch - sqrt(cx * cx + cy * cy))
		end
		local r: number, g: number, b: number = o.fill[1], o.fill[2], o.fill[3]
		r, g, b = toward(r, g, b, o.low, step(-h, h, y))
		local depth = -d
		local corner = o.corner
		if corner then
			local cx, cy = h - abs(x), h - abs(y)
			local rad = sqrt(cx * cx + cy * cy)
			local ang = atan2(cy, cx)
			if rad < corner then
				local fold = abs(((ang / (pi / 2)) * 3) % 1 - 0.5) * 2
				local petal = corner * (0.62 + 0.36 * (1 - fold))
				r, g, b = toward(r, g, b, COB, cover(rad - petal) * 0.92)
				r, g, b = toward(r, g, b, PORC, cover(rad - petal + 5))
				r, g, b = toward(r, g, b, SEA, cover(rad - petal + 11) * 0.75)
				r, g, b = toward(r, g, b, PORC, cover(rad - corner * 0.44))
				r, g, b = toward(r, g, b, GOLD, cover(rad - corner * 0.38))
			end
		end
		local hair, at = o.hair, o.hairAt
		if hair and at then
			local clear = if corner then step(corner - 2, corner + 2, sqrt((h - abs(x)) ^ 2 + (h - abs(y)) ^ 2)) else 1
			r, g, b = toward(r, g, b, hair, cover(abs(depth - at) - 0.9) * clear)
		end
		r, g, b = toward(r, g, b, o.border, cover(depth - o.bw))
		-- Glaze catches light along the top rim and pools darker at the bottom.
		if o.inset then
			local k = step(12, 0, depth) * step(h * 0.2, -h, y) * 0.32
			r, g, b = r * (1 - k), g * (1 - k), b * (1 - k * 0.8)
		else
			local rim = cover(abs(depth - o.bw - 1.6) - 1) * step(h * 0.3, -h, y) * (o.gloss or 0.5)
			r, g, b = toward(r, g, b, { 1, 1, 1 }, rim)
			local low = cover(abs(depth - 1.4) - 1.6) * step(-h * 0.2, h, y) * 0.3
			r, g, b = r * (1 - low), g * (1 - low), b * (1 - low)
			if o.gloss and o.gloss > 0.6 then
				r, g, b = toward(r, g, b, { 1, 1, 1 }, step(0, -h * 0.9, y) * 0.16 * step(0, 6, depth))
			end
		end
		local a = cover(d)
		local sd = Paint.roundBox(x, y - 4, h - 1, h - 1, o.radius)
		local sa = step(8, -4, sd) * shadow
		local out = a + sa * (1 - a)
		if out <= 0 then
			return 0, 0, 0, 0
		end
		return mix(0.07, r, a / out), mix(0.12, g, a / out), mix(0.26, b, a / out), out
	end)
end

-- Element and reaction glyphs: white masks in a 96 px box, tinted by the label.
type Draw = (x: number, y: number) -> number
local function flameD(x: number, y: number, k: number): number
	-- A leaning flame: a disc whose top is pulled to a tip.
	local yy = y - 12 * k
	if yy < 0 then
		local t = min(1, -yy / (46 * k))
		local w = 24 * k * (1 - t) ^ 0.75
		return abs(x - sin(t * 3.4) * 9 * k * t) - w
	end
	return sqrt(x * x + yy * yy) - 24 * k
end
local BOLT = { 10, -40, -24, 8, -4, 8, -12, 40, 26, -10, 5, -10, 20, -40 }
local ROCK = { -34, 24, -26, -10, -6, -30, 18, -24, 34, 2, 30, 26, 4, 34 }
local function spiral(x: number, y: number, turns: number, outer: number): number
	local r = sqrt(x * x + y * y)
	local a = (atan2(y, x) / (2 * pi)) % 1
	local pitch = outer / turns
	local d = abs(((r / pitch - a + 0.5) % 1) - 0.5) * pitch
	return max(d - 3.6, r - outer)
end
local function drop(x: number, y: number, k: number): number
	local yy = y - 10 * k
	if yy < 0 then
		local t = min(1, -yy / (44 * k))
		return abs(x) - 25 * k * (1 - t * t) ^ 0.8 * (1 - t * 0.35)
	end
	return sqrt(x * x + yy * yy) - 25 * k
end
local function arrow(x: number, y: number): number
	return min(seg(x, y, 0, 14, 0, -26), min(seg(x, y, 0, -28, -13, -13), seg(x, y, 0, -28, 13, -13))) - 4.6
end

local GLYPHS: { [string]: Draw } = {
	Fire = function(x, y)
		return max(flameD(x, y, 1.05), -flameD(x + 1, y - 13, 0.5))
	end,
	Frost = function(x, y)
		local r = sqrt(x * x + y * y)
		local a = (atan2(y, x) + pi / 6) % (pi / 3) - pi / 6
		local u, v = r * cos(a), abs(r * sin(a))
		local d = min(seg(u, v, 0, 0, 38, 0), min(seg(u, v, 22, 0, 32, 11), seg(u, v, 12, 0, 19, 8)))
		return d - 3.6
	end,
	Storm = function(x, y)
		return poly(x, y, BOLT) - 1.5
	end,
	Toxic = function(x, y)
		local d = min(sqrt((x + 9) ^ 2 + (y - 9) ^ 2) - 23, sqrt((x - 21) ^ 2 + (y + 11) ^ 2) - 13)
		d = min(d, sqrt((x + 13) ^ 2 + (y + 27) ^ 2) - 8)
		d = max(d, -(abs(sqrt((x + 9) ^ 2 + (y - 9) ^ 2) - 14.5) - 2.4 + (if x + y > 0 then 9 else 0)))
		return d
	end,
	Wind = function(x, y)
		local d = min(seg(x, y, -38, -2, 14, -2), abs(sqrt((x - 14) ^ 2 + (y + 15) ^ 2) - 13))
		if x < 12 and y < -4 and y > -26 then
			d = seg(x, y, -38, -2, 14, -2)
		end
		local e = min(seg(x, y, -30, 11, 18, 11), 99)
		if x > 16 then
			e = min(e, abs(sqrt((x - 18) ^ 2 + (y - 21) ^ 2) - 10))
		end
		return min(min(d, e), min(seg(x, y, -36, -15, -10, -15), seg(x, y, -22, 24, 2, 24))) - 3.8
	end,
	Stone = function(x, y)
		local d = poly(x, y, ROCK) - 1.5
		local line = min(seg(x, y, -6, -30, 2, -4), min(seg(x, y, 2, -4, 34, 2), seg(x, y, 2, -4, -10, 34)))
		return max(d, -(line - 2))
	end,
	Water = function(x, y)
		return max(drop(x, y, 1), -(max(abs(sqrt((x + 2) ^ 2 + (y - 10) ^ 2) - 15) - 2.4, -(x + 4))) * 1)
	end,
	Oil = function(x, y)
		return min(drop(x + 13, y - 6, 0.8), drop(x - 21, y + 8, 0.5))
	end,
	Grass = function(x, y)
		local d = 99
		for i = -2, 2 do
			local tip = i * 15
			local t = max(0, min(1, (30 - y) / (56 - abs(i) * 10)))
			d = min(d, max(abs(x - i * 6 - (tip - i * 6) * t * t) - 5.5 * (1 - t), y - 30))
		end
		return d
	end,
	-- What the reaction does.
	Blast = function(x, y)
		local r = sqrt(x * x + y * y)
		local a = atan2(y, x)
		return (r - (25 + 15 * cos(a * 8))) * 0.6
	end,
	Tornado = function(x, y)
		local d = 99
		for i = 0, 4 do
			local cy = -30 + i * 15
			local w = 36 - i * 7
			local cx = sin(i * 1.3) * 5
			d = min(d, abs(sqrt(((x - cx) / w) ^ 2 + ((y - cy) / 7) ^ 2) - 1) * 7 - 2.6)
		end
		return d
	end,
	Field = function(x, y)
		local r = sqrt(x * x + (y * 1.7) ^ 2)
		return min(min(abs(r - 40), abs(r - 26)) - 3, r - 12) * 0.8
	end,
	Freeze = function(x, y)
		local d = poly(x, y, { 0, -40, 15, -12, 12, 34, -12, 34, -15, -12 })
		d = min(d, poly(x, y, { 25, -14, 34, 4, 31, 34, 17, 34, 17, 2 }))
		d = min(d, poly(x, y, { -25, -20, -17, 0, -17, 34, -31, 34, -34, 0 }))
		return max(d, -(seg(x, y, 0, -30, 0, 34) - 1.4))
	end,
	Stun = function(x, y)
		local d = 99
		for _, s in { { 0, -14, 22 }, { -24, 18, 13 }, { 24, 18, 13 } } do
			local dx, dy = x - s[1], y - s[2]
			local r, a = sqrt(dx * dx + dy * dy), atan2(dy, dx)
			d = min(d, (r - s[3] * (0.62 + 0.38 * cos(a * 5 + pi / 2))) * 0.7)
		end
		return d
	end,
	Slow = function(x, y)
		return spiral(x, y, 2.6, 38)
	end,
	Pull = function(x, y)
		local d = sqrt(x * x + y * y) - 7
		for i = 0, 3 do
			local a = i * pi / 2 + pi / 4
			local u, v = x * cos(a) + y * sin(a), -x * sin(a) + y * cos(a)
			d = min(d, min(seg(u, v, 16, 0, 40, 0), min(seg(u, v, 15, 0, 25, 9), seg(u, v, 15, 0, 25, -9))) - 3.8)
		end
		return d
	end,
	Shred = function(x, y)
		local d = 99
		for i = -1, 1 do
			local t = max(0, min(1, (y + 36) / 72))
			d = min(d, max(abs(x - i * 19 - (0.5 - t) * 22) - 7 * sin(t * pi), abs(y) - 36))
		end
		return d
	end,
	Spread = function(x, y)
		local r = sqrt(x * x + y * y)
		local a = (atan2(y, x) + pi / 8) % (pi / 4) - pi / 8
		local u, v = r * cos(a), r * sin(a)
		return min(r - 11, min(sqrt((u - 24) ^ 2 + v * v) - 5, sqrt((u - 37) ^ 2 + v * v) - 3.2))
	end,
	Launch = function(x, y)
		return min(arrow(x, y + 6), seg(x, y, -20, 30, 20, 30) - 4)
	end,
	Wall = function(x, y)
		local row = floor((y + 30) / 20)
		if abs(y) > 30 or abs(x) > 38 then
			return max(abs(y) - 30, abs(x) - 38)
		end
		local u = (x + (if row % 2 == 0 then 0 else 13)) % 26 - 13
		local v = (y + 30) % 20 - 10
		return max(abs(u) - 11, abs(v) - 8)
	end,
	Burn = function(x, y)
		return min(flameD(x, y + 2, 0.8), min(flameD(x + 26, y - 12, 0.42), flameD(x - 26, y - 12, 0.42)))
	end,
	Steam = function(x, y)
		local d = 99
		for _, s in { { -18, 14, 17 }, { 6, 18, 18 }, { 24, 8, 13 }, { -4, -4, 18 }, { 14, -20, 11 }, { -20, -20, 7 } } do
			d = min(d, sqrt((x - s[1]) ^ 2 + (y - s[2]) ^ 2) - s[3])
		end
		return d
	end,
}

local ALIAS: { [string]: string } =
	{ Frozen = "Freeze", Wet = "Water", Ice = "Frost", Burning = "Burn", Mud = "Stone", Miasma = "Toxic" }

local images: { [string]: Content } = {}
local waiting: { [string]: { (Content) -> () } } = {}
local function put(key: string, content: Content?)
	if not content then
		return
	end
	images[key] = content
	for _, fn in waiting[key] or {} do
		fn(content)
	end
	waiting[key] = nil
end
local function want(key: string, fn: (Content) -> ())
	local have = images[key]
	if have then
		fn(have)
		return
	end
	local list = waiting[key]
	if not list then
		local fresh: { (Content) -> () } = {}
		waiting[key], list = fresh, fresh
	end
	table.insert(list, fn)
end

-- key -> { slice inset, natural size }
local PLATES: { [string]: { number } } = {
	panel = { 72, 176 },
	card = { 30, 80 },
	sel = { 30, 80 },
	cobalt = { 30, 80 },
	gold = { 30, 80 },
	pink = { 30, 80 },
	well = { 24, 64 },
	shard = { 34, 88 },
	key = { 22, 56 },
	bar = { 20, 48 },
}

local VIAL_W, VIAL_H = 120, 168
local function vialD(x: number, y: number): number
	-- Round-bellied flask with a straight neck, centred on x.
	local body = Paint.roundBox(x, y - 104, 50, 54, 40)
	local neck = Paint.roundBox(x, y - 40, 20, 26, 6)
	local k = 14
	local h = max(k - abs(body - neck), 0) / k
	return min(body, neck) - h * h * k * 0.25
end

Theme.flaskShape = vialD

local loading = false
function Theme.load(progress: ((number) -> ())?)
	if loading then
		return
	end
	loading = true
	local jobs: { () -> () } = {}
	local function job(key: string, fn: () -> Content?)
		table.insert(jobs, function()
			put(key, fn())
		end)
	end
	local function plate(key: string, look: Look)
		job(key, function()
			look.size = PLATES[key][2]
			return glaze(look)
		end)
	end
	local low: RGB = { 0.925, 0.893, 0.83 }
	plate("panel", {
		size = 0,
		radius = 14,
		fill = PORC,
		low = { 0.945, 0.92, 0.868 },
		border = COB,
		bw = 5,
		hair = GOLD,
		hairAt = 13,
		corner = 58,
		shadow = 0.5,
	})
	plate("card", { size = 0, radius = 10, fill = { 0.985, 0.97, 0.935 }, low = low, border = COB, bw = 3 })
	plate("sel", {
		size = 0,
		radius = 10,
		fill = { 1, 0.985, 0.93 },
		low = { 0.98, 0.93, 0.79 },
		border = GOLD,
		bw = 5,
		hair = COB,
		hairAt = 7,
	})
	plate("cobalt", {
		size = 0,
		radius = 12,
		fill = { 0.19, 0.42, 0.8 },
		low = { 0.09, 0.24, 0.55 },
		border = { 0.07, 0.17, 0.4 },
		bw = 2,
		hair = GOLD,
		hairAt = 5.5,
		gloss = 0.7,
	})
	plate("gold", {
		size = 0,
		radius = 12,
		fill = { 0.98, 0.8, 0.4 },
		low = { 0.86, 0.6, 0.2 },
		border = { 0.45, 0.27, 0.06 },
		bw = 2,
		hair = { 1, 0.95, 0.75 },
		hairAt = 5.5,
		gloss = 0.7,
	})
	plate("pink", {
		size = 0,
		radius = 12,
		fill = { 0.95, 0.38, 0.62 },
		low = { 0.76, 0.17, 0.44 },
		border = { 0.42, 0.06, 0.24 },
		bw = 2,
		hair = { 1, 0.9, 0.85 },
		hairAt = 5.5,
		gloss = 0.7,
	})
	plate("well", {
		size = 0,
		radius = 10,
		fill = { 0.8, 0.835, 0.855 },
		low = { 0.885, 0.9, 0.895 },
		border = { 0.62, 0.68, 0.77 },
		bw = 1.5,
		inset = true,
		shadow = 0,
	})
	plate("shard", {
		size = 0,
		radius = 4,
		notch = 13,
		fill = { 0.985, 0.97, 0.935 },
		low = low,
		border = COB,
		bw = 3,
		hair = GOLD,
		hairAt = 6.5,
	})
	plate("key", { size = 0, radius = 9, fill = { 1, 0.99, 0.965 }, low = { 0.9, 0.87, 0.81 }, border = COB, bw = 2 })
	job("bar", function()
		return Paint.image(48, 48, function(px, py)
			local d = Paint.roundBox(px - 24, py - 24, 24, 24, 12)
			local k = step(24, 0, py) * 0.35
			local s = step(26, 48, py) * 0.24
			local v = 0.86 + k * 0.4 - s
			return v, v, v, cover(d)
		end)
	end)
	job("disc", function()
		return Paint.image(192, 192, function(px, py)
			local x, y = px - 96, py - 94
			local r = sqrt(x * x + y * y)
			local a = atan2(y, x)
			local cr: number, cg: number, cb: number = PORC[1], PORC[2], PORC[3]
			cr, cg, cb = toward(cr, cg, cb, low, step(-86, 86, y))
			local fold = abs(((a / (2 * pi)) * 24) % 1 - 0.5) * 2
			local petal = 82 - 9 * fold
			cr, cg, cb = toward(cr, cg, cb, COB, cover(72 - r) * cover(r - 88))
			cr, cg, cb = toward(cr, cg, cb, PORC, cover(74 - r) * cover(r - petal))
			cr, cg, cb = toward(cr, cg, cb, GOLD, cover(abs(r - 71) - 1.4))
			cr, cg, cb = toward(cr, cg, cb, { 1, 1, 1 }, cover(abs(r - 86) - 1) * step(20, -86, y) * 0.6)
			local al = cover(r - 88)
			local sa = step(95, 82, sqrt(x * x + (y - 4) ^ 2)) * 0.42
			local out = al + sa * (1 - al)
			if out <= 0 then
				return 0, 0, 0, 0
			end
			local k = al / out
			return mix(0.07, cr, k), mix(0.12, cg, k), mix(0.26, cb, k), out
		end)
	end)
	for name, draw in GLYPHS do
		job("g:" .. name, function()
			return Paint.image(96, 96, function(px, py)
				return 1, 1, 1, cover(draw(px - 48, py - 48))
			end)
		end)
	end
	job("fill", function()
		return Paint.image(VIAL_W, VIAL_H, function(px, py)
			local x = px - VIAL_W / 2
			local d = vialD(x, py) + 7
			local v = 0.86 + 0.16 * step(-46, 10, x) - 0.24 * step(8, 50, x) - 0.12 * step(110, 156, py)
			local bubble = min(sqrt((x + 18) ^ 2 + (py - 96) ^ 2) - 4, sqrt((x - 14) ^ 2 + (py - 122) ^ 2) - 3)
			v = v + cover(bubble) * 0.12
			return v, v, v, cover(d)
		end)
	end)
	job("glass", function()
		return Paint.image(VIAL_W, VIAL_H, function(px, py)
			local x = px - VIAL_W / 2
			local d = vialD(x, py)
			local a = cover(d)
			local r: number = 0.88
			local g: number = 0.95
			local b: number = 0.98
			local al: number = a * 0.2
			local wall = cover(abs(d + 4) - 2.6) * a
			r = 0.97
			g = 0.985
			b = 1
			al = max(al, wall * 0.85)
			local rim = cover(abs(d + 0.8) - 1.4)
			if rim > 0.02 then
				r += (COB[1] - r) * rim
				g += (COB[2] - g) * rim
				b += (COB[3] - b) * rim
				al = max(al, rim)
			end
			-- Window light down the left flank.
			local shine = cover(Paint.roundBox(x + 28, py - 92, 4.5, 22, 4.5))
			al = max(al, shine * 0.8)
			if shine > 0.1 then
				r, g, b = 1, 1, 1
			end
			-- Porcelain collar bound in gold.
			local collar = Paint.roundBox(x, py - 24, 28, 11, 5)
			local ca = cover(collar)
			if ca > 0 then
				local v = 1 - 0.18 * step(0, 28, x)
				local cr: number, cg: number, cb: number = PORC[1] * v, PORC[2] * v, PORC[3] * v
				cr, cg, cb = toward(cr, cg, cb, COB, cover(abs(((x + 60) % 14) - 7) + abs(py - 24) - 5) * 0.9)
				cr, cg, cb = toward(cr, cg, cb, GOLD, cover(abs(abs(py - 24) - 8.5) - 1.6))
				cr, cg, cb = toward(cr, cg, cb, COB, cover(-collar - 1.6) * 0.9)
				r, g, b = toward(r, g, b, { cr, cg, cb }, ca)
				al = max(al, ca)
			end
			local sa = step(8, -2, vialD(x, py - 4)) * 0.3
			local out = al + sa * (1 - al) * (1 - a)
			if out <= 0.003 then
				return 0, 0, 0, 0
			end
			local k = al / out
			return mix(0.07, r, k), mix(0.12, g, k), mix(0.26, b, k), out
		end)
	end)
	job("cork", function()
		return Paint.image(72, 70, function(px, py)
			local x, y = px - 36, py - 35
			local taper = 27 - (y + 30) * 0.13
			local d = Paint.roundBox(x, y, taper, 29, 7)
			local a = cover(d)
			local v = 0.98 - 0.3 * step(-6, 28, x) + 0.1 * step(-14, -24, y)
			local grain = Paint.fbm(px * 0.16, py * 0.22, 5, 3)
			v = v - 0.22 * step(0.56, 0.7, grain)
			local r: number, g: number, b: number = 0.86 * v, 0.62 * v, 0.36 * v
			r, g, b = toward(r, g, b, { 0.32, 0.19, 0.1 }, cover(-d - 2.2))
			return r, g, b, a
		end)
	end)
	job("shardIcon", function()
		local outline = { -30, 6, -14, -32, 20, -28, 32, 2, 8, 34, -20, 28 }
		return Paint.image(96, 96, function(px, py)
			local x, y = px - 48, py - 46
			local d = poly(x, y, outline) - 2
			local r: number, g: number, b: number = PORC[1], PORC[2], PORC[3]
			local rr = sqrt((x + 30) ^ 2 + (y + 30) ^ 2)
			r, g, b = toward(r, g, b, COB, cover(abs(rr - 34) - 6))
			r, g, b = toward(r, g, b, SEA, cover(abs(rr - 52) - 5))
			r, g, b = toward(r, g, b, COB, cover(abs(rr - 68) - 4))
			local facet = step(-20, 30, x + y * 0.4) * 0.16
			r, g, b = r * (1 - facet), g * (1 - facet), b * (1 - facet)
			r, g, b = toward(r, g, b, GOLD, cover(-d - 5))
			r, g, b = toward(r, g, b, { 0.45, 0.28, 0.08 }, cover(-d - 1.4))
			local a = cover(d)
			local sa = step(9, -2, poly(x, y - 4, outline)) * 0.3
			local out = a + sa * (1 - a)
			if out <= 0 then
				return 0, 0, 0, 0
			end
			local k = a / out
			return mix(0.07, r, k), mix(0.12, g, k), mix(0.26, b, k), out
		end)
	end)
	job("cracks", function()
		-- One long gold repair with a few hairline branches, as a mended bowl has.
		local lines: { { number } } = {}
		local rng = Random.new(19)
		local x, y = -4, 22
		while x < 388 do
			local nx = x + rng:NextNumber(12, 26)
			local ny = math.clamp(y + rng:NextNumber(-13, 13), 7, 33)
			table.insert(lines, { x, y, nx, ny, 1.5 })
			if rng:NextNumber() < 0.42 then
				local up = if ny < 20 then 1 else -1
				local bx, by = nx + rng:NextNumber(-6, 12), ny + up * rng:NextNumber(8, 14)
				table.insert(lines, { nx, ny, bx, by, 0.7 })
				table.insert(lines, { bx, by, bx + rng:NextNumber(4, 14), by + up * rng:NextNumber(3, 12), 0.35 })
			end
			x, y = nx, ny
		end
		return Paint.image(384, 40, function(px, py)
			local d = 99
			for _, l in lines do
				if abs(px - l[1]) < 34 then
					d = min(d, seg(px, py, l[1], l[2], l[3], l[4]) - l[5])
				end
			end
			local a = cover(d)
			local dark = step(2.4, 0, d) * 0.3
			local k = if a > 0 then a / max(a, dark) else 0
			return mix(0.4, 0.95, k), mix(0.25, 0.74, k), mix(0.05, 0.3, k), max(a, dark)
		end)
	end)
	job("glow", function()
		return Paint.image(96, 96, function(px, py)
			local r = sqrt((px - 48) ^ 2 + (py - 48) ^ 2) / 48
			return 1, 1, 1, step(1, 0, r) ^ 1.6
		end)
	end)
	job("ray", function()
		return Paint.image(192, 192, function(px, py)
			local x, y = px - 96, py - 96
			local r = sqrt(x * x + y * y) / 96
			local a = atan2(y, x)
			local k = step(-0.1, 0.5, cos(a * 9)) * step(1, 0.25, r)
			return 1, 1, 1, k * 0.8
		end)
	end)
	-- Letter tiles and their gold repair first: the title needs them. The rest shares the frame three ways.
	jobs[1], jobs[2] = jobs[2], jobs[1]
	local tell: (number) -> () = progress or function() end
	local nextJob, done = 1, 0
	local function work()
		while nextJob <= #jobs do
			local i = nextJob
			nextJob += 1
			jobs[i]()
			done += 1
			tell(done / #jobs)
		end
	end
	for _ = 1, 3 do
		task.spawn(work)
	end
	while done < #jobs do
		task.wait()
	end
end

-- Builders ---------------------------------------------------------------------------------------------

-- The display serif draws its 1 like a capital I, so any label that holds a figure switches to the plain bold face.
local FIGURE = 0.84
function Theme.figures(l: TextLabel, size: number)
	local function fit()
		local has = string.find(l.Text, "%d") ~= nil
		l.FontFace = if has then Theme.Bold else Theme.Display
		l.TextSize = if has then math.floor(size * FIGURE) else size
	end
	fit()
	l:GetPropertyChangedSignal("Text"):Connect(fit)
end

export type Text = {
	text: string?,
	size: number?,
	color: Color3?,
	font: Font?,
	box: UDim2?,
	pos: UDim2?,
	anchor: Vector2?,
	align: Enum.TextXAlignment?,
	valign: Enum.TextYAlignment?,
	wrap: boolean?,
	z: number?,
	name: string?,
	halo: boolean?,
}

function Theme.text(parent: Instance, o: Text): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = o.name or "Label"
	l.BackgroundTransparency = 1
	l.FontFace = o.font or Theme.Body
	l.TextSize = o.size or Theme.S
	l.TextColor3 = o.color or Theme.Ink
	l.Text = o.text or ""
	l.Size = o.box or UDim2.new(1, 0, 0, (o.size or Theme.S) + 6)
	l.Position = o.pos or UDim2.new()
	l.AnchorPoint = o.anchor or Vector2.zero
	l.TextXAlignment = o.align or Enum.TextXAlignment.Left
	l.TextYAlignment = o.valign or Enum.TextYAlignment.Center
	l.TextWrapped = o.wrap == true
	l.ZIndex = o.z or 1
	if o.font == Theme.Display then
		Theme.figures(l, o.size or Theme.S)
	end
	if o.halo then
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = Theme.Porcelain
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = l
	end
	l.Parent = parent
	return l
end

-- Text size in points, whatever scale the label sits under. Falls back to a guess if the font is not in yet.
function Theme.measure(text: string, size: number, font: Font?, width: number?): Vector2
	local swap = font == Theme.Display and string.find(text, "%d") ~= nil
	local face: Font = if swap then Theme.Bold else font or Theme.Body
	local points: number = if swap then math.floor(size * FIGURE) else size
	local ok, v = pcall(function()
		local p = Instance.new("GetTextBoundsParams")
		p.Text = text
		p.Size = points
		p.Font = face
		p.Width = width or 4000
		return TextService:GetTextBoundsAsync(p)
	end)
	return if ok then v else Vector2.new(#text * size * 0.56, size * 1.3)
end

-- What each label shows now. Pictures land late on a slow device, and an old request must not overwrite a newer one.
local showing: { [ImageLabel]: string } = setmetatable({}, { __mode = "k" }) :: any
local function show(label: ImageLabel, key: string)
	showing[label] = key
	want(key, function(c)
		if showing[label] == key then
			label.ImageContent = c
		end
	end)
end

function Theme.image(
	parent: Instance,
	key: string,
	size: UDim2,
	pos: UDim2?,
	color: Color3?,
	anchor: Vector2?
): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = key
	i.BackgroundTransparency = 1
	i.Size = size
	i.Position = pos or UDim2.new()
	i.AnchorPoint = anchor or Vector2.zero
	i.ScaleType = Enum.ScaleType.Fit
	i.ImageColor3 = color or Color3.new(1, 1, 1)
	show(i, key)
	i.Parent = parent
	return i
end

function Theme.glyphKey(name: string): string
	return "g:" .. (ALIAS[name] or name)
end
function Theme.setGlyph(label: ImageLabel, name: string)
	local key = Theme.glyphKey(name)
	label.Name = key
	show(label, key)
end
function Theme.glyph(
	parent: Instance,
	name: string,
	size: number,
	pos: UDim2?,
	color: Color3?,
	anchor: Vector2?
): ImageLabel
	return Theme.image(
		parent,
		Theme.glyphKey(name),
		UDim2.fromOffset(size, size),
		pos,
		color or Theme.elementInk(name),
		anchor
	)
end
function Theme.elementInk(name: string): Color3
	return Theme.ElementInk[name]
		or (
			if name == "Water"
					or name == "Wet"
					or name == "Frozen"
					or name == "Ice"
				then Theme.ElementInk.Frost
				elseif name == "Grass" then C(66, 128, 62)
				elseif name == "Oil" then C(138, 100, 24)
				elseif name == "Burning" then Theme.ElementInk.Fire
				elseif name == "Mud" then Theme.ElementInk.Stone
				elseif name == "Miasma" then Theme.ElementInk.Toxic
				else Theme.Cobalt
		)
end

local function slice(i: any, key: string, scale: number?)
	local info = PLATES[key]
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	i.ScaleType = Enum.ScaleType.Slice
	i.SliceCenter = Rect.new(info[1], info[1], info[2] - info[1], info[2] - info[1])
	i.SliceScale = scale or 1
	i:SetAttribute("Plate", key)
	want(key, function(c)
		if i:GetAttribute("Plate") == key then
			i.ImageContent = c
		end
	end)
end
function Theme.has(key: string): boolean
	return images[key] ~= nil
end
Theme.skin = slice :: (any, string, number?) -> ()

function Theme.plate(
	parent: Instance,
	key: string,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	scale: number?
): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = key
	i.Size = size
	i.Position = pos or UDim2.new()
	i.AnchorPoint = anchor or Vector2.zero
	slice(i, key, scale)
	i.Parent = parent
	return i
end

function Theme.frame(parent: Instance, size: UDim2, pos: UDim2?, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = size
	f.Position = pos or UDim2.new()
	f.AnchorPoint = anchor or Vector2.zero
	f.Parent = parent
	return f
end

-- A plate you can press. Everything inside it is laid out by the caller.
function Theme.press(
	parent: Instance,
	key: string,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	onClick: () -> ()
): ImageButton
	local b = Instance.new("ImageButton")
	b.Name = key
	b.AutoButtonColor = false
	b.Size = size
	b.Position = pos or UDim2.new()
	b.AnchorPoint = anchor or Vector2.zero
	slice(b, key)
	Motion.button(b, {
		down = 0.95,
		hover = 1.025,
		onDown = function()
			Sfx.play("press")
		end,
		onHover = function()
			Sfx.play("brush")
		end,
	})
	b.Activated:Connect(function()
		onClick()
	end)
	b.Parent = parent
	return b
end

export type ButtonLook = {
	label: string,
	style: string?, -- cobalt | gold | pink | card
	icon: string?,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	text: number?,
	off: boolean?,
	name: string?,
	shards: boolean?,
}
function Theme.button(parent: Instance, o: ButtonLook, onClick: () -> ()): (ImageButton, TextLabel)
	local style = if o.off then "well" else (o.style or "cobalt")
	local ink = if o.off then Theme.Soft elseif style == "cobalt" or style == "pink" then Theme.Porcelain else Theme.Ink
	local b = Theme.press(parent, style, o.size, o.pos, o.anchor, function()
		if o.off then
			Sfx.play("dull")
		else
			onClick()
		end
	end)
	b.Name = o.name or o.label
	local row = Theme.frame(b, UDim2.new(1, -16, 1, -14), UDim2.fromOffset(8, 5))
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 7)
	list.Parent = row
	local size = o.text or Theme.S
	if o.icon then
		Icons.make(row, o.icon, size + 5, ink)
	end
	local l = Theme.text(row, { text = o.label, size = size, font = Theme.Bold, color = ink, box = UDim2.new() })
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.LayoutOrder = 2
	if o.shards then
		local i = Theme.image(row, "shardIcon", UDim2.fromOffset(size + 8, size + 8))
		i.LayoutOrder = 3
	end
	return b, l
end

function Theme.keycap(parent: Instance, key: string, pos: UDim2, anchor: Vector2?): ImageLabel
	local wide = if #key > 1 then 18 + #key * 9 else 30
	local k = Theme.plate(parent, "key", UDim2.fromOffset(wide + 8, 38), pos, anchor, 0.62)
	k.Name = "Key"
	if key == "LMB" or key == "RMB" then
		k.Size = UDim2.fromOffset(38, 38)
		local i = Icons.make(k, if key == "LMB" then "mouse-button-left" else "mouse-button-right", 20, Theme.Ink)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.new(0.5, 0, 0.5, -2)
	else
		Theme.text(k, {
			text = key,
			size = Theme.XS,
			font = Theme.Bold,
			box = UDim2.new(1, 0, 1, -4),
			align = Enum.TextXAlignment.Center,
		})
	end
	return k
end

-- A recessed channel with a glazed fill. Returns a setter for the fraction.
function Theme.bar(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	anchor: Vector2?
): ((number, boolean?) -> (), ImageLabel, ImageLabel, Frame)
	local well = Theme.plate(parent, "well", size, pos, anchor, 0.4)
	local inner = Theme.frame(well, UDim2.new(1, -10, 1, -10), UDim2.fromOffset(5, 5))
	local fill = Theme.plate(inner, "bar", UDim2.fromScale(0, 1), nil, nil, 0.4)
	fill.ImageColor3 = color
	local shown = -1
	return function(k: number, instant: boolean?)
		k = max(0, min(1, k))
		if k == shown then
			return
		end
		shown = k
		fill.Visible = k > 0.005
		local goal = UDim2.fromScale(max(k, 0.03), 1)
		if instant then
			fill.Size = goal
		else
			Motion.spring(fill, { Size = goal }, 4, 0.9)
		end
	end,
		fill,
		well,
		inner
end

function Theme.commas(n: number): string
	local s = tostring(floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end
function Theme.clock(seconds: number): string
	local s = max(0, floor(seconds))
	if s >= 86400 then
		return `{floor(s / 86400)}d {floor(s % 86400 / 3600)}h`
	elseif s >= 3600 then
		return `{floor(s / 3600)}h {floor(s % 3600 / 60)}m`
	end
	return string.format("%d:%02d", floor(s / 60), s % 60)
end

return Theme
