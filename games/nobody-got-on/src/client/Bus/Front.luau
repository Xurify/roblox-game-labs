--!strict
--!native
--[[ Front: what the driver sees over the windscreen. A painted night on the ceiling of the cabin, a teal rail with brass
buttons where wall and ceiling meet, and two sun flaps with things tucked under a strap. ]]
local Road = script.Parent.Parent.Road
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Carve = require(Road.Kit.Carve)
local Mesh = require(Road.Kit.Mesh)
local Paint = require(Road.Kit.Paint)
local Paints = require(script.Parent.Paints)
local Skin = require(script.Parent.Skin)

local Front = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local C = Paints.colour
local c3 = Color3.fromRGB
local BACK = (BusPlan.ROW_Z[1] :: number) - 3.4 -- the painting ends at the first rib
local NOSE = -24
local W, H = 640, 576 -- the painting, 13 by 11.6 studs

local function star(x: number, y: number, size: number, turn: number, points: number): number
	local d = math.sqrt(x * x + y * y)
	if d > size * 1.2 then
		return 0
	end
	local k = math.abs(((math.atan2(y, x) + turn) / (math.pi * 2) * points) % 1 - 0.5) * 2
	return math.clamp((size * (0.38 + 0.62 * k ^ 1.5) - d) * 1.1 + 0.5, 0, 1)
end

local function painting(): Content?
	local rng = Random.new(12)
	local stars: { { number } } = {}
	for i = 1, 46 do
		stars[i] = {
			rng:NextNumber(20, W - 20),
			rng:NextNumber(20, H - 70),
			if i <= 9 then rng:NextNumber(13, 19) else rng:NextNumber(4, 8),
			rng:NextNumber(0, 6),
		}
	end
	local LINES = { { 1, 4 }, { 4, 6 }, { 6, 2 }, { 3, 7 }, { 7, 9 }, { 5, 8 } }
	-- a cell for each star, so that not every pixel asks all of them
	local cells: { [number]: { { number } } } = {}
	for _, s in stars do
		for i = (s[1] - 24) // 40, (s[1] + 24) // 40 do
			for k = (s[2] - 24) // 40, (s[2] + 24) // 40 do
				local id = i * 100 + k
				cells[id] = cells[id] or {}
				table.insert(cells[id], s)
			end
		end
	end
	local smooth, fbm = Paint.smooth, Paint.fbm
	return Paint.image(W, H, function(px: number, py: number)
		-- py 0 at the nose
		local t = py / H
		local r, g, b = 0.17 + t * 0.09, 0.29 + t * 0.14, 0.56 + t * 0.1
		local brush = fbm(px * 0.012, py * 0.03, 4, 3)
		local k = 1 + brush * 0.4
		-- clouds in two flat tones along the back
		for i = 0, 1 do
			local edge = H
				- 92
				+ i * 34
				+ math.sin(px * 0.019 + i * 2.2) * 14
				- math.abs(math.sin(px * 0.034 + i * 1.3)) * 26
			local a = smooth(-1, 1, py - edge)
			local cr, cg, cb =
				if i == 0 then 0.36 else 0.55, if i == 0 then 0.55 else 0.7, if i == 0 then 0.74 else 0.78
			r, g, b = r + (cr - r) * a, g + (cg - g) * a, b + (cb - b) * a
			local rim = math.exp(-((py - edge - 3) / 1.7) ^ 2) * 0.8
			r, g, b = r + (0.93 - r) * rim, g + (0.74 - g) * rim, b + (0.38 - b) * rim
		end
		local gold = 0
		for _, s in cells[(px // 40) * 100 + py // 40] or {} do
			gold = math.max(gold, star(px - s[1], py - s[2], s[3], s[4], if s[3] > 10 then 8 else 5))
		end
		for _, l in LINES do
			local a, c = stars[l[1]], stars[l[2]]
			local dx, dy = c[1] - a[1], c[2] - a[2]
			local u = math.clamp(((px - a[1]) * dx + (py - a[2]) * dy) / (dx * dx + dy * dy), 0, 1)
			local d = math.sqrt((px - a[1] - dx * u) ^ 2 + (py - a[2] - dy * u) ^ 2)
			if d < 2 and u * math.sqrt(dx * dx + dy * dy) % 13 < 7 then
				gold = math.max(gold, (1 - smooth(0.6, 2, d)) * 0.6)
			end
		end
		-- a sickle moon left of the mirror, with a sleeping eye
		local mx, my = px - 128, py - 250
		local d1, d2 = math.sqrt(mx * mx + my * my), math.sqrt((mx - 30) ^ 2 + (my + 12) ^ 2)
		local moon = smooth(1, -1, d1 - 62) * smooth(-1, 1, d2 - 54)
		if moon > 0 then
			local lid = math.exp(-((my - 8 - ((mx + 36) / 9) ^ 2 * 3) / 1.5) ^ 2)
				* (if math.abs(mx + 36) < 9 then 1 else 0)
			r = r + (0.98 * (1 - lid * 0.7) - r) * moon
			g = g + (0.8 * (1 - lid * 0.7) - g) * moon
			b = b + (0.46 * (1 - lid * 0.4) - b) * moon
		end
		r, g, b = r + (0.95 - r) * gold, g + (0.74 - g) * gold, b + (0.36 - b) * gold
		-- a rope of gold where it ends, and paint that has come off here and there
		if py > H - 16 then
			local rope = math.abs(((px + py * 1.4) / 15) % 1 - 0.5) * 2
			r, g, b = 0.74 + rope * 0.2, 0.52 + rope * 0.18, 0.24 + rope * 0.12
		end
		local off = smooth(0.5, 0.56, fbm(px * 0.028, py * 0.028, 21, 4))
		r, g, b = r + (0.76 - r) * off, g + (0.62 - g) * off, b + (0.44 - b) * off
		return r * k, g * k, b * k, 1
	end)
end

local function sky(s: Skin.Skin, model: Model)
	local b = Mesh.new()
	local from, to = s:R(BACK), s:L(BACK)
	if to < from then
		to += s.total
	end
	-- whichever way round goes over the nose
	if math.abs((from + to) / 2 % s.total - s:front(0) % s.total) > s.total / 4 then
		from, to = to, from + s.total
	end
	local NA, NV = 64, 9
	local rows: { { number } } = {}
	for i = 0, NA do
		rows[i] = {}
		for j = 0, NV do
			local a = (from + (to - from) * i / NA) % s.total
			local p = s:at(a, Skin.WALL + 0.06 + (j / NV) * 0.94)
			if j == NV then
				p = v3(0, p.Y, p.Z)
			end
			p = v3(p.X, p.Y, math.min(p.Z, BACK))
			-- just below the boards
			local at = p + (v3(0, 6, p.Z * 0.9) - p).Unit * 0.05
			local id = b:vert(at, Color3.new(1, 1, 1))
			b.u[id] = v2(0.5 - at.X / 13, (at.Z - NOSE) / (BACK - NOSE))
			rows[i][j] = id
		end
	end
	for i = 0, NA - 1 do
		for j = 0, NV - 1 do
			local q = b.p[rows[i][j]]
			Carve.face(b, rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], v3(0, 5, -17) - q)
		end
	end
	local part = Carve.set(b, model, CFrame.identity, { smooth = 80, name = "CabinSky" })
	Carve.dress(part, painting())
	if part then
		part.CastShadow = false
	end
end

local function rail(s: Skin.Skin, b: Mesh.Builder)
	local path = {}
	local n = 116
	for i = 0, n - 1 do
		local p, out = s:at(s.total * i / n, Skin.WALL - 0.02)
		local u = v3(out.X, 0, out.Z).Unit
		path[i + 1] = { p = p, u = Vector3.yAxis, v = u }
	end
	Carve.sweep(b, path, Carve.bar(-0.15, 0.15, -0.16, 0.06, 0.05), C.teal, true)
	Carve.sweep(b, path, Carve.bar(-0.25, -0.17, -0.1, 0.04, 0.02), C.brass, true)
	for i = 0, n - 1, 2 do
		local q = path[i + 1]
		b:blob(Vector3.one * 0.13, 1, cf(q.p - q.v * 0.17), C.brass)
	end
end

-- a padded flap over the windscreen, tilted up out of the way
local function flap(b: Mesh.Builder, at: CFrame, wide: number, col: Color3)
	Carve.cushion(b, v3(wide, 0.16, 1.05), at, col, 7, 24)
	for _, z in { -0.4, 0.4 } do
		Carve.stitches(
			b,
			at * v3(-wide / 2 + 0.2, -0.08, z),
			at * v3(wide / 2 - 0.2, -0.08, z),
			-at.UpVector,
			C.cream,
			0.045,
			0.24
		)
	end
	b:box(v3(0.14, 0.2, 1.08), 0.05, at * cf(-wide * 0.18, -0.01, 0), C.wood)
	b:box(v3(0.14, 0.2, 1.08), 0.05, at * cf(wide * 0.3, -0.01, 0), C.wood)
	-- what is tucked in: a card, a ticket, a photo, a feather
	b:box(v3(0.72, 0.03, 0.5), 0.01, at * cf(-wide * 0.17, -0.12, 0.06) * ang(0, 0.2, 0), c3(246, 236, 214))
	b:box(v3(0.56, 0.03, 0.34), 0.01, at * cf(-wide * 0.17, -0.14, 0.04) * ang(0, 0.2, 0), c3(96, 150, 170))
	b:box(v3(0.36, 0.03, 0.8), 0.01, at * cf(wide * 0.27, -0.12, 0.02) * ang(0, -0.24, 0), c3(228, 118, 92))
	b:box(v3(0.36, 0.03, 0.8), 0.01, at * cf(wide * 0.36, -0.13, 0.1) * ang(0, 0.12, 0), c3(240, 200, 110))
end
function Front.build(s: Skin.Skin, model: Model)
	task.spawn(sky, s, model)
	local b = Mesh.new()
	rail(s, b)
	flap(b, cf(-5, 8.05, -21.9) * ang(0.5, 0.42, 0), 2.1, C.seat)
	flap(b, cf(4.55, 8.1, -22.05) * ang(0.5, -0.2, 0), 2.7, C.coral)
	b:shade({ low = 0.88, high = 1.04, under = 0.12, grain = 0.08 })
	local p = Carve.set(b, model, CFrame.identity, { smooth = 45, name = "FrontTrim" })
	if p then
		p.CastShadow = false
	end
end

return Front
