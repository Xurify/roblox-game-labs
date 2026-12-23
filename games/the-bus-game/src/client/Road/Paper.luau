--!strict
--!native
--[[ PAPER: somebody cut this country out and folded it. It lies flat like a map until the bus comes near; then the
mountains, trees and houses stand up on their hinges, and lie down again behind it. Stars, cranes and lanterns hang on
strings. The big quiet thing: a sleeping paper moon, hauled up between two mountains. It opens its eyes for a moment. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Paint = require(Kit.Paint)
local Types = require(script.Parent.Types)

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp

local GROUND = -1.95
local CREAM, TORN = c(236, 224, 204), c(255, 246, 228)
local WAY = c(198, 182, 166) -- the road: darker than other paper, the headlights do the rest
local CORAL, PLUM = c(232, 96, 84), c(70, 48, 112)
local LAMP = c(255, 184, 96)
local TILE = 24

local kit: { [string]: MeshPart } = {}

local function finish(name: string, b: Carve.Builder, o: Mesh.BuildOptions?, behind: number?)
	local opt: Mesh.BuildOptions = o or { smooth = 8 }
	opt.material = opt.material or Enum.Material.Cardboard
	local part = b:build(opt)
	if part then
		part.Name = name
		part:SetAttribute("Behind", behind)
		kit[name] = part
	end
end

local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

local ROAD = {
	{ -12.6, GROUND, PLUM },
	{ -11.9, -1.5, TORN },
	{ -11.2, -1.44, WAY },
	{ -4, -1.42, WAY },
	{ 4, -1.42, WAY },
	{ 11.2, -1.44, WAY },
	{ 11.9, -1.5, TORN },
	{ 12.6, GROUND, PLUM },
}

local function tile(seed: number): Carve.Builder
	local b = Mesh.new()
	-- a strip of cream paper, folded and pressed flat again, with torn edges
	local steps = 16
	local rows: { { number } } = {}
	for i = 0, steps do
		local t = i / steps
		local z = (t - 0.5) * TILE
		local rag = sin(t * pi)
		local fold = if i % 4 == 0 then 0.05 else 0
		local function edge(side: number): number
			return side * (11.7 + math.noise(z * 0.9, seed, side) * 1.1 * rag + math.noise(z * 0.2, seed, side) * rag)
		end
		local l, r = edge(-1), edge(1)
		local shade = 1 - (if i % 8 == 0 then 0.12 else 0)
		rows[i + 1] = {
			b:vert(v3(l - 0.8, GROUND, z), c(40, 28, 76)),
			b:vert(v3(l - 0.25, -1.52, z), TORN),
			b:vert(v3(l + 0.35, -1.47, z), tone(WAY, 0.94 * shade)),
			b:vert(v3(-4, -1.46 + fold, z), tone(WAY, shade)),
			b:vert(v3(4, -1.46 + fold, z), tone(WAY, shade)),
			b:vert(v3(r - 0.35, -1.47, z), tone(WAY, 0.94 * shade)),
			b:vert(v3(r + 0.25, -1.52, z), TORN),
			b:vert(v3(r + 0.8, GROUND, z), c(40, 28, 76)),
		}
	end
	for i = 1, steps do
		for k = 1, 7 do
			Carve.face(b, rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], v3(0, 1, 0))
		end
	end
	-- the line to cut along
	for i = 0, 2 do
		b:box(v3(0.5, 0.05, 4.4), 0.02, cf(0, -1.4, -TILE / 2 + 4 + i * 8), CORAL)
	end
	return b
end

-- Peaks out of one sheet folded like a fan: every second panel lies in the shade, the tips are cream.
local function mountain(
	seed: number,
	wide: number,
	tall: number,
	foot: Color3,
	top: Color3,
	peaks: number
): Carve.Builder
	local rng = Random.new(seed)
	local b = Mesh.new()
	local tips: { { x: number, h: number } } = {}
	for i = 1, peaks do
		local t = (i - 0.5) / peaks
		table.insert(tips, {
			x = (t - 0.5) * wide * 0.72 + rng:NextNumber(-0.05, 0.05) * wide,
			h = tall * (0.62 + 0.38 * sin(t * pi)) * rng:NextNumber(0.78, 1),
		})
	end
	tips[math.ceil(peaks / 2)].h = tall
	local function height(x: number): number
		local h = 0
		for _, q in tips do
			h = math.max(h, q.h - math.abs(x - q.x) * (tall / (wide * 0.36)))
		end
		return h
	end
	local xs: { number } = { -wide / 2 }
	for i, q in tips do
		table.insert(xs, q.x)
		local nxt = tips[i + 1]
		if nxt then
			table.insert(xs, (q.x + nxt.x) / 2 + (q.h - nxt.h) / (tall / (wide * 0.36)) / 2)
		end
	end
	table.insert(xs, wide / 2)
	-- a crease between every two
	local all: { number } = {}
	for i, x in xs do
		table.insert(all, x)
		if xs[i + 1] then
			table.insert(all, x + (xs[i + 1] - x) * rng:NextNumber(0.4, 0.6))
		end
	end
	local deep = wide * 0.045
	for _, front in { 1, -1 } do
		for i = 1, #all - 1 do
			local x0, x1 = all[i], all[i + 1]
			local h0, h1 = math.max(height(x0), 1.2), math.max(height(x1), 1.2)
			local z0, z1 = if i % 2 == 0 then deep else -deep, if i % 2 == 0 then -deep else deep
			local lit = if i % 2 == 0 then 1.12 else 0.78
			local back = v3(0, 0, if front == 1 then 0.35 else -0.35)
			local c0, c1 = math.max(h0 - tall * (if i % 2 == 0 then 0.24 else 0.12), h0 * 0.3), 0
			c1 = math.max(h1 - tall * (if i % 2 == 0 then 0.12 else 0.24), h1 * 0.3)
			local lean = 0.06
			local function point(x: number, y: number, z: number): Vector3
				return v3(x, y, z - y * lean) + back
			end
			local f, m, t = tone(foot, lit), tone(foot:Lerp(top, 0.55), lit), tone(top, lit)
			local a = {
				b:vert(point(x0, 0, z0), f),
				b:vert(point(x1, 0, z1), f),
				b:vert(point(x1, c1, z1), if c1 > tall * 0.5 then t else m),
				b:vert(point(x0, c0, z0), if c0 > tall * 0.5 then t else m),
			}
			Carve.face(b, a[1], a[2], a[3], a[4], v3(0, 0, front))
			local snow = tone(CREAM, if i % 2 == 0 then 1.04 else 0.8)
			local d = {
				b:vert(point(x0, c0, z0), snow),
				b:vert(point(x1, c1, z1), snow),
				b:vert(point(x1, h1, z1), snow),
				b:vert(point(x0, h0, z0), snow),
			}
			Carve.face(b, d[1], d[2], d[3], d[4], v3(0, 0, front))
			-- the torn white edge along the top
			if front == 1 then
				local w = tall * 0.012 + 0.25
				local e = {
					b:vert(point(x0, h0 - w, z0) + v3(0, 0, 0.25), TORN),
					b:vert(point(x1, h1 - w, z1) + v3(0, 0, 0.25), TORN),
					b:vert(point(x1, h1 + w * 0.6, z1) + v3(0, 0, 0.1), TORN),
					b:vert(point(x0, h0 + w * 0.6, z0) + v3(0, 0, 0.1), TORN),
				}
				Carve.face(b, e[1], e[2], e[3], e[4], v3(0, 0, 1))
			end
		end
	end
	-- the flap it is glued down with
	local flap = tall * 0.05 + 1.4
	b:box(v3(wide * 0.8, 0.12, flap), 0.04, cf(0, 0.1, deep + flap / 2), tone(CREAM, 0.72))
	return b
end

-- Trees out of pleated paper, on a rolled stem.
local function tree(color: Color3, seed: number): Carve.Builder
	local b = Mesh.new()
	b:tube({ v3(0, 0, 0), v3(0, 5, 0) }, 0.55, 7, tone(CREAM, 0.8))
	local n = 18
	for tier = 0, 2 do
		local r = 5.4 - tier * 1.35
		local y = 3.4 + tier * 4.1
		local high = 6.4 - tier * 0.5
		local turn = tier * 0.4 + seed
		for i = 0, n - 1 do
			local a0, a1 = turn + i / n * pi * 2, turn + (i + 1) / n * pi * 2
			local r0, r1 = if i % 2 == 0 then r else r * 0.78, if i % 2 == 0 then r * 0.78 else r
			local col = tone(color, (if i % 2 == 0 then 1.12 else 0.74) * (0.85 + tier * 0.1))
			local p0, p1 = v3(cos(a0) * r0, y, sin(a0) * r0), v3(cos(a1) * r1, y, sin(a1) * r1)
			local tip = v3(0, y + high, 0)
			local out = (p0 + p1) * v3(1, 0, 1) + v3(0, 1, 0)
			local q0, q1 = p0:Lerp(tip, 0.1), p1:Lerp(tip, 0.1)
			Carve.face(b, b:vert(p0, TORN), b:vert(p1, TORN), b:vert(q1, TORN), b:vert(q0, TORN), out)
			Carve.tri(b, b:vert(q0, col), b:vert(q1, col), b:vert(tip, tone(col, 1.1)), out)
			Carve.tri(
				b,
				b:vert(p0, tone(color, 0.4)),
				b:vert(p1, tone(color, 0.4)),
				b:vert(v3(0, y + 1, 0), tone(color, 0.3)),
				v3(0, -1, 0)
			)
		end
	end
	return b
end

local function house(wall: Color3, roof: Color3, tall: number): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local w, d = 9, 8
	b:box(v3(w, tall, d), 0.05, cf(0, tall / 2, 0), wall)
	-- the gable is one piece with the wall, the roof a folded card that sticks out
	local top = tall + 5.4
	for _, z in { d / 2, -d / 2 } do
		Carve.tri(
			b,
			b:vert(v3(-w / 2, tall, z), wall),
			b:vert(v3(w / 2, tall, z), wall),
			b:vert(v3(0, top, z), wall),
			v3(0, 0, z)
		)
	end
	for _, s in { -1, 1 } do
		local eave, ridge = v3(s * (w / 2 + 1.3), tall - 1.4, 0), v3(0, top + 0.25, 0)
		for _, under in { 0, 1 } do
			local shift = v3(0, -under * 0.25, 0)
			local col = if under == 1 then tone(CREAM, 0.7) else tone(roof, if s == 1 then 1.1 else 0.8)
			local z = d / 2 + 1.1
			Carve.face(
				b,
				b:vert(eave + v3(0, 0, z) + shift, col),
				b:vert(eave + v3(0, 0, -z) + shift, col),
				b:vert(ridge + v3(0, 0, -z) + shift, col),
				b:vert(ridge + v3(0, 0, z) + shift, col),
				if under == 1 then v3(-s, -1, 0) else v3(s, 1, 0)
			)
		end
		-- a white torn edge down the front of the roof
		b:tube({ eave + v3(0, 0, d / 2 + 1.1), ridge + v3(0, 0, d / 2 + 1.1) }, 0.16, 4, TORN)
	end
	b:box(v3(1.3, 3.4, 1.3), 0.03, cf(2.6, top - 0.6, 0.6), tone(CREAM, 0.86))
	for _, q in { { -2.1, tall * 0.55, 2, 2.4 }, { 2.1, tall * 0.55, 2, 2.4 }, { 0, tall + 1.8, 1.5, 1.5 } } do
		for _, z in { d / 2 + 0.06, -d / 2 - 0.06 } do
			g:box(v3(q[3], q[4], 0.1), 0.02, cf(q[1], q[2], z), Color3.new(1, 1, 1))
			b:box(v3(0.16, q[4], 0.12), 0.02, cf(q[1], q[2], z), wall)
			b:box(v3(q[3], 0.16, 0.12), 0.02, cf(q[1], q[2], z), wall)
		end
	end
	for _, x in { -w / 2 - 0.06, w / 2 + 0.06 } do
		g:box(v3(0.1, 2.2, 2), 0.02, cf(x, tall * 0.55, 0), Color3.new(1, 1, 1))
	end
	b:paint(function(p, col)
		return tone(col, 0.7 + 0.32 * clamp(p.Y / tall, 0, 1))
	end)
	return b, g
end

local STRING = 150
local function thread(b: Carve.Builder, from: Vector3)
	b:tube({ from, from + v3(0, STRING, 0) }, 0.05, 3, c(210, 196, 220))
end

local function star(points: number, r: number, color: Color3): Carve.Builder
	local b = Mesh.new()
	for _, z in { 0.9, -0.9 } do
		for i = 0, points * 2 - 1 do
			local a0, a1 = i / points * pi + pi / 2, (i + 1) / points * pi + pi / 2
			local r0, r1 = if i % 2 == 0 then r else r * 0.44, if i % 2 == 0 then r * 0.44 else r
			local col = tone(color, if i % 2 == 0 then 1.08 else 0.76)
			Carve.tri(
				b,
				b:vert(v3(cos(a0) * r0, sin(a0) * r0, 0), col),
				b:vert(v3(cos(a1) * r1, sin(a1) * r1, 0), col),
				b:vert(v3(0, 0, z), col),
				v3(0, 0, z)
			)
		end
	end
	thread(b, v3(0, r, 0))
	return b
end

local function crane(color: Color3): Carve.Builder
	local b = Mesh.new()
	local function leaf(p: Vector3, q: Vector3, r: Vector3, k: number)
		local out = (q - p):Cross(r - p)
		local off = out.Unit * 0.03
		Carve.tri(
			b,
			b:vert(p + off, tone(color, k)),
			b:vert(q + off, tone(color, k)),
			b:vert(r + off, tone(color, k)),
			out
		)
		local dark = tone(color, k * 0.8)
		Carve.tri(b, b:vert(p - off, dark), b:vert(q - off, dark), b:vert(r - off, dark), -out)
	end
	local low, front, back = v3(0, -1.3, 0), v3(0, 0.2, -1.5), v3(0, 0.2, 1.5)
	for _, s in { -1, 1 } do
		local hip = v3(s * 0.7, 0.2, 0)
		local tip = v3(s * 5.6, 2.4, 0.7)
		leaf(front, hip, low, 0.86)
		leaf(back, hip, low, 0.7)
		leaf(front + v3(0, 0.3, 0.2), tip, hip, 1.1)
		leaf(back + v3(0, 0.3, -0.2), tip, hip, 0.84)
		leaf(v3(s * 0.4, 0.2, -1.1), v3(0, 3.1, -4), v3(0, -0.5, -1.2), 1)
		leaf(v3(s * 0.4, 0.2, 1.1), v3(0, 3.4, 4.4), v3(0, -0.5, 1.2), 0.9)
	end
	leaf(v3(0, 3.1, -4), v3(0, 2.3, -5.5), v3(0, 2.5, -3.8), 1.1)
	leaf(v3(0, 1, -0.9), v3(0, 1.5, 0), v3(0, 0.4, 0.9), 1)
	thread(b, v3(0, 1.4, 0))
	return b
end

local function lantern(): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local profile = {}
	for i = 0, 14 do
		local t = i / 14
		local r = 0.7 + sin(t * pi) ^ 0.7 * 1.45
		table.insert(profile, v2(if i % 2 == 0 then r else r * 0.9, (t - 0.5) * 3.6))
	end
	g:lathe(profile, 14, nil, Color3.new(1, 1, 1))
	g:paint(function(p, col)
		return tone(col, 0.72 + 0.28 * (1 - math.abs(p.Y) / 1.8))
	end)
	for _, s in { -1, 1 } do
		b:lathe({ v2(0.75, -0.15), v2(0.75, 0.15), v2(0, 0.2) }, 12, cf(0, s * 1.85, 0), CORAL)
	end
	b:tube({ v3(0, -2, 0), v3(0.05, -4, 0.1) }, 0.12, 4, CORAL)
	b:lathe({ v2(0.42, -1.2), v2(0.2, 0) }, 8, cf(0.05, -4, 0.1), CORAL)
	thread(b, v3(0, 2, 0))
	return b, g
end

local function cloud(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	for layer = 1, 2 do
		local outline = {}
		local n = 7
		for i = 0, n - 1 do
			local a = i / n * pi
			local r = rng:NextNumber(3.2, 4.6)
			local mid = v2(cos(a) * 11, sin(a) * 4.6 + 1)
			for k = 0, 4 do
				local q = a - pi / 2 + k / 4 * pi
				table.insert(outline, mid + v2(cos(q), sin(q)) * r)
			end
		end
		table.insert(outline, v2(-15, -1))
		table.insert(outline, v2(15, -1))
		local col = if layer == 1 then c(222, 204, 226) else c(150, 118, 178)
		b:extrude(
			outline,
			0.4,
			0.06,
			cf(if layer == 1 then 0 else 5, if layer == 1 then 0 else 2.6, (layer - 1) * -1.6),
			col
		)
	end
	thread(b, v3(-9, 4, 0))
	thread(b, v3(9, 4, 0))
	return b
end

local function pencil(): Carve.Builder
	local b = Mesh.new()
	-- stuck into the ground by whoever drew all this
	b:lathe({ v2(0.1, -3), v2(0.5, -1), v2(0.6, 0) }, 6, nil, c(60, 50, 80))
	b:lathe({ v2(0.6, 0), v2(2.6, 7) }, 6, nil, c(232, 196, 150))
	b:lathe({ v2(2.6, 7), v2(2.6, 44) }, 6, nil, CORAL)
	b:lathe({ v2(2.75, 44), v2(2.75, 47) }, 12, nil, c(226, 190, 110))
	b:lathe({ v2(2.6, 47), v2(2.6, 50), v2(1.9, 51.4), v2(0, 51.8) }, 12, nil, c(240, 156, 160))
	b:shade({ low = 0.75, high = 1.05, grain = 0.05 })
	return b
end

local function scissors(): Carve.Builder
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		local at = ang(0, s * 0.32, 0)
		local blade = { v2(-1.6, 0), v2(1.4, 0), v2(0.2, 34), v2(-0.2, 34) }
		b:extrude(blade, 0.8, 0.2, at * cf(0, 1.2 + s * 0.5, 0) * ang(-pi / 2, 0, 0), c(196, 204, 226))
		b:tube({ at * v3(0, 1.2, 0), at * v3(s * 1.4, 1.2, 7) }, 1.2, 8, CORAL)
		local ring = {}
		for i = 0, 18 do
			local a = i / 18 * pi * 2
			ring[i + 1] = at * v3(s * 3.4 + cos(a) * 4.2, 1.4, 13 + sin(a) * 6)
		end
		b:tube(ring, 1.1, 8, CORAL)
	end
	b:lathe({ v2(1.1, 0), v2(1.1, 2.4), v2(0, 2.7) }, 12, nil, c(226, 190, 110))
	b:shade({ low = 0.75, high = 1.06, grain = 0.04 })
	return b
end

-- A deer cut out of card, folded along its back so that it stands.
local function deer(): Carve.Builder
	local b = Mesh.new()
	local col = c(226, 142, 104)
	for _, s in { -1, 1 } do
		local tilt = cf(0, 0, 0) * ang(s * 0.16, 0, 0)
		local z = s * 0.1
		local body = { v2(-2.6, 3), v2(2.6, 3.1), v2(3, 4.4), v2(2.4, 5.3), v2(-2.2, 5.2), v2(-3, 4.6) }
		b:extrude(body, 0.2, 0.02, tilt * cf(0, 0, z), tone(col, 0.9 + s * 0.12))
		for _, x in { -2.2, -1.3, 1.6, 2.4 } do
			local leg = { v2(x - 0.3, 0), v2(x + 0.12, 0), v2(x + 0.4, 3.4), v2(x - 0.4, 3.4) }
			b:extrude(leg, 0.2, 0.02, tilt * cf(0, 0, z), tone(col, 0.8 + s * 0.12))
		end
		b:extrude(
			{ v2(1.9, 4.4), v2(3, 4.6), v2(3.9, 7.2), v2(5, 7.1), v2(4.9, 7.8), v2(3.4, 8.3), v2(2.8, 7.4) },
			0.2,
			0.02,
			tilt * cf(0, 0, z),
			tone(col, 0.95 + s * 0.12)
		)
		-- cream spots, a white tail, an ear and an eye, all glued on
		for i = 0, 6 do
			b:lathe(
				{ v2(0.26, 0), v2(0.26, 0.06), v2(0, 0.07) },
				8,
				tilt
					* cf(-2.1 + (i % 4) * 0.95 + (i // 4) * 0.5, 4 + (i // 4) * 0.72, z + s * 0.1)
					* ang(s * pi / 2, 0, 0),
				TORN
			)
		end
		b:extrude({ v2(-3.7, 4.4), v2(-2.6, 4.3), v2(-2.7, 5.2), v2(-3.4, 5.4) }, 0.2, 0.02, tilt * cf(0, 0, z), TORN)
		b:extrude({ v2(2.6, 8), v2(3.2, 8.1), v2(2.2, 9.1) }, 0.2, 0.02, tilt * cf(0, 0, z + s * 0.25), tone(col, 1.1))
		b:lathe({ v2(0.14, 0), v2(0, 0.1) }, 7, tilt * cf(3.9, 7.7, z + s * 0.1) * ang(s * pi / 2, 0, 0), c(52, 34, 70))
		b:tube({ tilt * v3(3.3, 8, z), tilt * v3(2.8, 9.8, s * 0.8), tilt * v3(3.4, 11.2, s * 1.3) }, 0.12, 4, CREAM)
		b:tube({ tilt * v3(2.8, 9.8, s * 0.8), tilt * v3(2, 10.8, s * 1.2) }, 0.1, 4, CREAM)
	end
	return b
end

-- ---------------------------------------------------------------- standing up and lying down
local function spring(x: number): number
	-- quickly up, a little too far, and back
	local t = clamp(x, 0, 1) - 1
	return 1 + 2.4 * t * t * t + 1.4 * t * t
end
local function hinge(from: number, over: number, behind: number): (number, number) -> CFrame
	return function(ahead: number, _: number): CFrame
		local up = if ahead > -behind
			then spring((from - ahead) / over)
			else 1 - clamp((-behind - ahead) / (over * 0.8), 0, 1) ^ 2
		return ang((up - 1) * pi / 2 * 0.985, 0, 0)
	end
end
local function sway(phase: number, turn: number): (number, number) -> CFrame
	return function(_: number, time: number): CFrame
		return ang(sin(time * 0.7 + phase) * 0.03, sin(time * 0.35 + phase * 2) * turn, cos(time * 0.6 + phase) * 0.03)
	end
end

-- The front of a sheet looks at the road and at the bus that comes.
local function facing(side: number, x: number, z: number, turn: number): CFrame
	return cf(side * x, GROUND, z) * ang(0, -side * turn, 0)
end

-- ---------------------------------------------------------------- the moon on its strings
local SIZE = 118 -- its radius
local function moonParts(): { [string]: Carve.Builder }
	local out: { [string]: Carve.Builder } = {}
	local function disc(r: number, z: number, rag: number, col: Color3, seed: number): Carve.Builder
		local b = Mesh.new()
		local n = 72
		local mid = b:vert(v3(0, 0, z), col)
		local ring, back = {}, {}
		for i = 0, n - 1 do
			local a = i / n * pi * 2
			local q = r + math.noise(cos(a) * 3, sin(a) * 3, seed) * rag
			ring[i] = b:vert(v3(cos(a) * q, sin(a) * q, z), tone(col, 0.9))
			back[i] = b:vert(v3(cos(a) * (q + 0.8), sin(a) * (q + 0.8), z - 2.4), tone(col, 0.7))
		end
		for i = 0, n - 1 do
			local k = (i + 1) % n
			local dir = v3(cos(i / n * pi * 2), sin(i / n * pi * 2), 0)
			Carve.tri(b, mid, ring[i], ring[k], v3(0, 0, 1))
			Carve.face(b, ring[i], ring[k], back[k], back[i], dir + v3(0, 0, 0.3))
			Carve.tri(b, b:vert(v3(0, 0, z - 2.4), tone(col, 0.6)), back[i], back[k], v3(0, 0, -1))
		end
		return b
	end
	out.halo3 = disc(SIZE * 1.52, -18, 7, Color3.new(1, 1, 1), 5)
	out.halo2 = disc(SIZE * 1.32, -12, 6, Color3.new(1, 1, 1), 9)
	out.halo1 = disc(SIZE * 1.15, -6, 5, Color3.new(1, 1, 1), 2)
	local face = disc(SIZE, 0, 2.5, Color3.new(1, 1, 1), 1)
	-- a cut-out sickle of shade on one side, and craters
	out.face = face
	local dark = Mesh.new()
	do
		local n = 40
		for i = 0, n - 1 do
			local function pair(k: number): (Vector3, Vector3)
				local a = -pi * 0.62 + k / n * pi * 1.24
				local w = cos((k / n - 0.5) * pi) ^ 0.8
				local o = v3(cos(a), sin(a), 0)
				return o * (SIZE - 1) + v3(0, 0, 1.2), o * (SIZE - 1 - w * 38) + v3(0, 0, 1.2)
			end
			local a0, b0 = pair(i)
			local a1, b1 = pair(i + 1)
			local w = Color3.new(1, 1, 1)
			Carve.face(dark, dark:vert(a0, w), dark:vert(a1, w), dark:vert(b1, w), dark:vert(b0, w), v3(0, 0, 1))
		end
		for _, q in { { -72, 46, 13 }, { -56, 72, 7 }, { -84, -22, 9 }, { 18, 86, 9 }, { -30, -88, 11 } } do
			dark:lathe(
				{ v2(q[3], 0), v2(q[3], 1.2), v2(0, 1.4) },
				22,
				cf(q[1], q[2], 0.6) * ang(pi / 2, 0, 0),
				Color3.new(1, 1, 1)
			)
		end
	end
	out.dark = dark
	local blush = Mesh.new()
	for _, s in { -1, 1 } do
		blush:lathe(
			{ v2(17, 0), v2(17, 1.2), v2(0, 1.5) },
			28,
			cf(s * 62, -22, 1.4) * ang(pi / 2, 0, 0),
			Color3.new(1, 1, 1)
		)
	end
	blush:tube(
		Mesh.curve({ v3(-15, -38, 3), v3(-6, -44, 3), v3(6, -44, 3), v3(15, -38, 3) }, 5),
		2,
		6,
		Color3.new(1, 1, 1)
	)
	out.blush = blush
	-- the open eyes lie under the lids
	local eyes = Mesh.new()
	for _, s in { -1, 1 } do
		eyes:lathe({ v2(14, 0), v2(14, 1), v2(0, 1.2) }, 28, cf(s * 36, 12, 1.4) * ang(pi / 2, 0, 0), c(70, 44, 96))
		eyes:lathe(
			{ v2(4.4, 0), v2(4.4, 1), v2(0, 1.2) },
			14,
			cf(s * 36 + 4, 17, 2.8) * ang(pi / 2, 0, 0),
			c(255, 240, 210)
		)
	end
	out.eyes = eyes
	local lids = Mesh.new()
	for _, s in { -1, 1 } do
		lids:lathe({ v2(17, 0), v2(17, 1), v2(0, 1.3) }, 28, cf(s * 36, 12, 4) * ang(pi / 2, 0, 0), Color3.new(1, 1, 1))
	end
	out.lids = lids
	local lash = Mesh.new()
	for _, s in { -1, 1 } do
		local arc = {}
		for i = 0, 10 do
			local a = pi + i / 10 * pi
			arc[i + 1] = v3(s * 36 + cos(a) * 16, 13 + sin(a) * 9, 6)
		end
		lash:tube(arc, 1.9, 6, c(78, 46, 98))
		for _, i in { 2, 4, 7, 9 } do
			local a = pi + (i - 0.5) / 10 * pi
			local p = v3(s * 36 + cos(a) * 16, 13 + sin(a) * 9, 6)
			lash:tube({ p, p + v3(cos(a) * 6, sin(a) * 6.4, 0) }, 1.3, 5, c(78, 46, 98))
		end
	end
	out.lash = lash
	local cords = Mesh.new()
	for _, x in { -52, 52 } do
		cords:tube({ v3(x, SIZE * 0.86, 1), v3(x, SIZE * 0.86 + 620, 1) }, 0.9, 5, c(214, 200, 224))
		cords:lathe({ v2(3.4, -2), v2(3.4, 2) }, 12, cf(x, SIZE * 0.86, 1.6) * ang(pi / 2, 0, 0), CORAL)
	end
	out.cords = cords
	return out
end

local MOON: { [string]: Color3 } = {
	halo3 = c(94, 72, 86),
	halo2 = c(112, 82, 82),
	halo1 = c(140, 98, 78),
	face = c(147, 122, 98),
	dark = c(138, 108, 84),
	blush = c(136, 95, 80),
	lids = c(144, 117, 92),
}

-- The picture on the ground, painted once.
local lines: Content? = nil
local function paintMap(): Content?
	local n = 256
	local tau = pi * 2
	return Paint.image(n, n, function(px: number, py: number)
		-- the ground is an old map: height lines, a few dotted paths, and the creases it was folded along
		local x, y = px / n * tau, py / n * tau
		local h = sin(x + sin(y) * 1.1) * 0.5 + sin(y * 2 + 1 + sin(x * 2) * 0.7) * 0.35 + sin(x * 3 - y) * 0.2
		local line = (h * 5) % 1
		local on = clamp((0.07 - math.abs(line - 0.5)) * 24, 0, 1) * 0.5
		local r: number, g: number, b: number, a: number = 0.74, 0.6, 0.86, on
		local gx: number, gy: number = math.abs((px / n * 2) % 1 - 0.5), math.abs((py / n * 2) % 1 - 0.5)
		local fold = clamp(1 - math.min(gx, gy) * 60, 0, 1)
		if fold > 0 then
			r, g, b = 0.95, 0.86, 0.95
			a = math.max(on, fold * 0.34)
		end
		local side = clamp(math.min(gx, gy) * 7, 0, 1)
		if a < 0.05 then
			local grain = math.noise(px * 0.7, py * 0.7, 2) * 0.5 + 0.5
			local dark = (if ((px / n * 2) % 1 < 0.5) == ((py / n * 2) % 1 < 0.5) then 0.2 else 0.02)
				+ (1 - side) * 0.06
			return 0.13, 0.08, 0.28, dark + grain * 0.12
		end
		return r, g, b, a
	end)
end

local land: Types.Land = {
	name = "PAPER",
	sky = {
		zenith = c(30, 22, 82),
		mid = c(84, 54, 136),
		horizon = c(226, 136, 142),
		ground = c(84, 54, 124),
		stars = 420,
		starColor = c(255, 236, 200),
		paper = true,
		glowAt = v3(0.5, 0, -1),
		glow = c(255, 176, 138),
		seed = 23,
	},
	light = {
		clock = 9.6,
		latitude = -28,
		moon = 1.5,
		moonColor = c(236, 190, 214),
		ambient = c(76, 62, 96),
		outdoor = c(132, 104, 164),
		exposure = 0.1,
		density = 0.24,
		haze = 1,
		air = c(196, 132, 164),
		decay = c(112, 74, 146),
		mist = c(206, 158, 190),
		contrast = 0.08,
		saturation = 0.12,
	},
	moon = { dir = v3(0.5, 0.3, -1), size = 0 },
	road = ROAD,
	post = CORAL,
	deep = -3,
	weather = { kind = "none" },
	load = function()
		local jobs: { () -> () } = {}
		table.insert(jobs, function()
			lines = paintMap()
		end)
		for i = 1, 3 do
			table.insert(jobs, function()
				finish("road" .. i, tile(i * 5))
			end)
		end
		local near = {
			{ c(74, 58, 140), c(150, 104, 186) },
			{ c(46, 92, 128), c(104, 172, 176) },
			{ c(120, 58, 118), c(226, 118, 124) },
		}
		for i = 1, 3 do
			table.insert(jobs, function()
				finish("hill" .. i, mountain(i * 7, 84, 44, near[i][1], near[i][2], 3), nil, 380)
			end)
			table.insert(jobs, function()
				finish(
					"peak" .. i,
					mountain(i * 11 + 2, 210, 136, near[i % 3 + 1][1], near[i % 3 + 1][2], if i == 2 then 5 else 4),
					nil,
					620
				)
			end)
		end
		for i = 1, 2 do
			table.insert(jobs, function()
				finish("far" .. i, mountain(i * 5 + 1, 760, 300, c(104, 72, 150), c(196, 124, 170), 6), nil, 900)
			end)
		end
		for i, col in { c(56, 136, 136), c(222, 104, 92), c(232, 172, 84) } do
			table.insert(jobs, function()
				finish("tree" .. i, tree(col, i), nil, 380)
			end)
			table.insert(jobs, function()
				finish(
					"star" .. i,
					star(if i == 3 then 6 else 5, 2.1 + i * 0.5, ({ CREAM, c(240, 190, 104), c(214, 200, 236) })[i])
				)
			end)
		end
		for i, q in { { c(226, 206, 196), c(222, 96, 84), 7 }, { c(130, 160, 196), c(240, 180, 96), 10 } } do
			table.insert(jobs, function()
				local b, g = house(q[1] :: any, q[2] :: any, q[3] :: any)
				finish("house" .. i, b, nil, 380)
				finish("house" .. i .. "Lit", g, { material = Enum.Material.Neon, color = Types.AMBER }, 380)
			end)
		end
		table.insert(jobs, function()
			finish("crane1", crane(c(240, 232, 220)))
			finish("crane2", crane(c(236, 116, 100)))
		end)
		table.insert(jobs, function()
			local b, g = lantern()
			finish("lantern", b)
			finish("lanternLit", g, { material = Enum.Material.Neon, color = Types.AMBER, smooth = 60 })
		end)
		table.insert(jobs, function()
			finish("cloud1", cloud(4))
			finish("cloud2", cloud(9))
		end)
		table.insert(jobs, function()
			finish("pencil", pencil(), { smooth = 35 })
			finish("scissors", scissors(), { smooth = 40 })
			finish("deer", deer(), nil, 380)
		end)
		Types.all(jobs)
	end,
	layers = {
		{
			every = TILE,
			ahead = 860,
			behind = 380,
			slot = function(t)
				t.put(
					kit["road" .. t.rng:NextInteger(1, 3)],
					ang(0, if t.i % 2 == 0 then 0 else pi, 0),
					nil,
					nil,
					{ ground = true }
				)
			end,
		},
		{
			-- lanterns over the edge of the road
			every = 108,
			ahead = 760,
			behind = 330,
			slot = function(t)
				local side = if t.i % 2 == 0 then -1 else 1
				local at = cf(side * 13.4, t.rng:NextNumber(12, 15), 0)
				local move = sway(t.i, 0.6)
				local o: Types.Options = { lamp = v3(0, 0, 0), lampColor = LAMP, move = move }
				if t.put(kit.lanternLit, at, nil, nil, o) then
					t.put(kit.lantern, at, nil, nil, { move = move })
				end
			end,
		},
		{
			-- trees, houses and animals near the road
			every = 34,
			ahead = 760,
			behind = 420,
			slot = function(t)
				local side = if t.i % 2 == 0 then -1 else 1
				local rng = t.rng
				local x = rng:NextNumber(22, 60)
				local from = 400 + rng:NextNumber(-60, 90)
				local move = hinge(from, 150, 190)
				local o: Types.Options = { wide = 8, move = move }
				if t.i % 7 == 3 then
					local k = rng:NextInteger(1, 2)
					local at = facing(side, x + 8, 0, rng:NextNumber(0.5, 1.1))
					if t.put(kit["house" .. k], at, 1.25, nil, o) then
						t.put(kit["house" .. k .. "Lit"], at, 1.25, nil, o)
					end
				elseif t.i % 11 == 5 then
					t.put(kit.deer, facing(side, 21 + rng:NextNumber(0, 6), 0, rng:NextNumber(-0.4, 0.5)), 1.15, nil, o)
				else
					local k = rng:NextInteger(1, 6)
					local kind = if k <= 3 then 1 elseif k <= 5 then 2 else 3
					t.put(
						kit["tree" .. kind],
						facing(side, x, 0, rng:NextNumber(0, 3)),
						rng:NextNumber(0.8, 1.7),
						nil,
						o
					)
				end
			end,
		},
		{
			every = 74,
			ahead = 860,
			behind = 430,
			slot = function(t)
				for _, side in { -1, 1 } do
					if side == -1 and t.near > -430 and t.near < 210 then
						continue -- here the moon goes up
					end
					local move = hinge(520 + t.rng:NextNumber(-60, 60), 190, 200)
					t.put(
						kit["hill" .. t.rng:NextInteger(1, 3)],
						facing(side, t.rng:NextNumber(92, 132), t.rng:NextNumber(-14, 14), t.rng:NextNumber(0.8, 1.15)),
						t.rng:NextNumber(0.8, 1.25),
						nil,
						{ wide = 30, move = move }
					)
				end
			end,
		},
		{
			every = 150,
			ahead = 1400,
			behind = 620,
			slot = function(t)
				for _, side in { -1, 1 } do
					if side == -1 and t.near > -560 and t.near < 330 then
						continue
					end
					local move = hinge(980 + t.rng:NextNumber(-90, 90), 260, 330)
					t.put(
						kit["peak" .. t.rng:NextInteger(1, 3)],
						facing(side, t.rng:NextNumber(230, 330), t.rng:NextNumber(-20, 20), t.rng:NextNumber(0.75, 1.1)),
						t.rng:NextNumber(0.85, 1.25),
						nil,
						{ wide = 80, move = move }
					)
				end
			end,
		},
		{
			every = 520,
			far = true,
			ahead = 2300,
			behind = 800,
			slot = function(t)
				for _, side in { -1, 1 } do
					t.put(
						kit["far" .. t.rng:NextInteger(1, 2)],
						facing(side, t.rng:NextNumber(720, 860), 0, 1.05),
						t.rng:NextNumber(0.85, 1.15),
						nil,
						{ ground = true }
					)
				end
			end,
		},
		{
			-- what hangs on strings
			every = 26,
			ahead = 560,
			behind = 240,
			slot = function(t)
				local rng = t.rng
				local side = if rng:NextNumber() < 0.5 then -1 else 1
				local x, y = side * rng:NextNumber(18, 74), rng:NextNumber(15, 46)
				local k = rng:NextInteger(1, 8)
				local name = if k == 1 then "crane1" elseif k == 2 then "crane2" else "star" .. rng:NextInteger(1, 3)
				t.put(
					kit[name],
					cf(x, y, 0) * ang(0, rng:NextNumber(0, 6), 0),
					nil,
					nil,
					{ move = sway(t.i * 1.7, 0.8) }
				)
			end,
		},
		{
			every = 210,
			ahead = 1100,
			behind = 420,
			slot = function(t)
				local side = if t.i % 2 == 0 then 1 else -1
				t.put(
					kit["cloud" .. t.rng:NextInteger(1, 2)],
					cf(side * t.rng:NextNumber(90, 190), t.rng:NextNumber(70, 110), 0) * ang(0, -side * 0.7, 0),
					t.rng:NextNumber(1.6, 2.6),
					nil,
					{ move = sway(t.i, 0.1) }
				)
			end,
		},
		{
			every = 760,
			ahead = 900,
			behind = 420,
			slot = function(t)
				local side = if t.i % 2 == 0 then 1 else -1
				if t.i % 2 == 0 then
					t.put(kit.pencil, cf(side * 40, GROUND, 0) * ang(0.1, 0, -side * 0.28), 1.3, nil, { wide = 10 })
				else
					t.put(kit.scissors, cf(side * 46, GROUND, 0) * ang(0, 0.9, 0), 1.2, nil, { wide = 26 })
				end
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "Map"
		local sheet = Carve.part(folder, v3(2048, 0.1, 2048), cf(0, GROUND - 0.12, 0), c(62, 42, 108))
		sheet.CastShadow = false
		sheet.Name = "Sheet"
		local studs = 160
		local map = Carve.tiles(sheet, Enum.NormalId.Top, lines, studs)
		return {
			folder = folder,
			step = function(frame: CFrame, d: number)
				if map then
					-- the texture slides along with the road, and a little sideways in the bends
					map.OffsetStudsV = -d % studs
					map.OffsetStudsU = -frame.X % studs
				end
			end,
		}
	end,
	moment = {
		at = 0.52,
		before = 640,
		after = 400,
		build = function()
			local model = Instance.new("Model")
			model.Name = "PaperMoon"
			local parts: { [string]: MeshPart } = {}
			local jobs = {}
			for name, b in moonParts() do
				table.insert(jobs, function()
					local col = MOON[name]
					local p = b:build({
						smooth = 20,
						name = name,
						material = if col then Enum.Material.Neon else Enum.Material.Cardboard,
						color = col,
					})
					if p then
						p.CastShadow = false
						p.Parent = model
						parts[name] = p
					end
				end)
			end
			for i = 1, 2 do
				table.insert(jobs, function()
					local p = mountain(60 + i, 380, 170, c(58, 40, 112), c(134, 80, 150), 4):build({
						smooth = 8,
						name = "Mount" .. i,
					})
					if p then
						p.Parent = model
						parts["mount" .. i] = p
					end
				end)
			end
			Types.all(jobs)
			local lamp = Carve.part(model, v3(1, 1, 1), cf(0, 0, 0), Color3.new(1, 1, 1))
			lamp.Transparency = 1
			lamp.Name = "MoonLight"
			return { model = model, parts = parts, lamp = lamp }
		end,
		step = function(big, p, at, time)
			local parts = big.parts :: { [string]: MeshPart }
			local function ease(a: number, b: number): number
				local t = clamp((p - a) / (b - a), 0, 1)
				return t * t * (3 - 2 * t)
			end
			-- two mountains stand up first
			for i, q in { { -430, -330, 0.02 }, { -470, 270, 0.07 } } do
				local part = parts["mount" .. i]
				if part then
					local up = spring((p - q[3]) / 0.13) * (1 - ease(0.93, 1))
					part.CFrame = at
						* cf(q[1], GROUND, q[2])
						* ang(0, if i == 1 then 0.9 else 1.35, 0)
						* ang((up - 1) * pi / 2 * 0.98, 0, 0)
						* cf(part:GetAttribute("Offset") :: Vector3)
				end
			end
			-- then somebody hauls the moon up, pull by pull
			local pulls = 5
			local h = clamp((p - 0.17) / 0.3, 0, 1) * pulls
			local step = math.floor(h)
			local f = h - step
			local high = (step + f * f * (3 - 2 * f)) / pulls
			high -= ease(0.86, 1) * 1.1
			local home = (at * cf(-560, -150 + high * 345, -30)).Position
			-- it always looks at the bus, which stands in the middle of everything
			local flat = v3(home.X, 0, home.Z)
			local rock = sin(time * 0.6) * 0.02 + sin(f * pi * 2) * 0.012
			local pose = CFrame.lookAt(home, home + flat) * ang(0, 0, rock)
			local open = ease(0.5, 0.56) * (1 - ease(0.74, 0.8))
			-- one blink
			local wink = clamp(1 - math.abs(p - 0.65) / 0.012, 0, 1)
			open *= 1 - wink
			for name, part in parts do
				if string.sub(name, 1, 5) ~= "mount" then
					local shift = CFrame.identity
					if name == "lids" then
						shift = cf(0, open * 24, 0)
						part.Transparency = if open > 0.5 then 1 else 0
					elseif name == "lash" then
						-- open: the same lashes turned over stand above the eyes
						shift = if open > 0.5 then cf(0, 14 + open * 17, 0) * ang(0, 0, pi) else cf(0, open * 17, 0)
					elseif name == "halo3" then
						shift = ang(0, 0, time * 0.02)
					elseif name == "halo2" then
						shift = ang(0, 0, -time * 0.03)
					end
					part.CFrame = pose * shift * cf(part:GetAttribute("Offset") :: Vector3)
				end
			end
			big.lamp.CFrame = pose
		end,
	},
}

return land
