--!strict
-- Sculpted props for the junkyard. Bodies are near-white so one template takes any paint through
-- MeshPart.Color; dark details stay dark under every tint.
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Shapes = {}
type B = Mesh.Builder

local W = Color3.new(1, 1, 1)
local function g(v: number): Color3
	return Color3.new(v, v, v)
end
local function rgb(r: number, gg: number, b: number): Color3
	return Color3.fromRGB(r, gg, b)
end
Shapes.g = g

local CORNER = {
	Vector3.new(-1, -1, -1),
	Vector3.new(1, -1, -1),
	Vector3.new(1, 1, -1),
	Vector3.new(-1, 1, -1),
	Vector3.new(-1, -1, 1),
	Vector3.new(1, -1, 1),
	Vector3.new(1, 1, 1),
	Vector3.new(-1, 1, 1),
}
-- Twelve-triangle box for small details; `taper` narrows the +Y end.
function Shapes.slab(b: B, size: Vector3, cf: CFrame, color: Color3, taper: number?)
	local k = taper or 1
	local v = {}
	for i, q in CORNER do
		local s = if q.Y > 0 then k else 1
		v[i] = b:vert(cf:PointToWorldSpace(Vector3.new(q.X * size.X * s, q.Y * size.Y, q.Z * size.Z * s) / 2), color)
	end
	b:quad(v[1], v[4], v[3], v[2])
	b:quad(v[5], v[6], v[7], v[8])
	b:quad(v[1], v[5], v[8], v[4])
	b:quad(v[2], v[3], v[7], v[6])
	b:quad(v[4], v[8], v[7], v[3])
	b:quad(v[1], v[2], v[6], v[5])
end
local slab = Shapes.slab

-- Straight beam between two points.
function Shapes.beam(b: B, a: Vector3, c: Vector3, thick: number, color: Color3, deep: number?)
	local d = c - a
	if d.Magnitude < 0.01 then
		return
	end
	local up = if math.abs(d.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	slab(b, Vector3.new(thick, deep or thick, d.Magnitude), CFrame.lookAt((a + c) / 2, c, up), color)
end
local beam = Shapes.beam

local at = CFrame.new
local rot = CFrame.Angles

-- 10 x 10 x 24 shipping container, origin at its centre.
function Shapes.container(): B
	local b = Mesh.new()
	b:box(Vector3.new(9.3, 9.3, 23.4), 0.12, nil, g(0.82))
	for s = -1, 1, 2 do
		for i = -7, 7 do
			slab(b, Vector3.new(0.5, 8.4, 0.8), at(s * 4.65, 0, i * 1.5), g(0.98))
			slab(b, Vector3.new(8.8, 0.4, 0.8), at(0, s * 4.65, i * 1.5), g(0.96))
		end
		for t = -1, 1, 2 do
			b:box(Vector3.new(0.9, 10, 0.9), 0.16, at(s * 4.6, 0, t * 11.6), g(0.7))
			b:box(Vector3.new(0.8, 0.8, 23), 0.14, at(s * 4.7, t * 4.7, 0), g(0.72))
			b:box(Vector3.new(9, 0.8, 0.8), 0.14, at(0, s * 4.7, t * 11.7), g(0.72))
		end
		-- doors, lock bars, hinges
		slab(b, Vector3.new(4.1, 8.4, 0.3), at(s * 2.15, 0, 11.8), g(0.92))
		slab(b, Vector3.new(4.1, 8.4, 0.3), at(s * 2.15, 0, -11.8), g(0.92))
		for t = -1, 1, 2 do
			slab(b, Vector3.new(0.25, 8.6, 0.25), at(s * 1.4, 0, t * 12.05), g(0.34))
			slab(b, Vector3.new(0.25, 8.6, 0.25), at(s * 3, 0, t * 12.05), g(0.34))
			slab(b, Vector3.new(1.6, 0.35, 0.3), at(s * 2.2, -0.6, t * 12.15), g(0.3))
		end
	end
	b:shade({ low = 0.6, high = 1.04, under = 0.55, grain = 0.05, seed = 3 })
	-- rust bleeding up from the floor
	b:paint(function(p, c)
		local n = math.noise(p.X * 0.35, p.Y * 0.3, p.Z * 0.35) + (-p.Y - 2) * 0.16
		return if n > 0.35 then c:Lerp(rgb(120, 66, 44), math.clamp((n - 0.35) * 2, 0, 0.8)) else c
	end)
	return b
end

-- A scrapped car, 6.4 wide, 13 long, about 4.6 tall, wheels on the ground at y = 0.
function Shapes.car(): B
	local b = Mesh.new()
	local ring = function(z: number, w: number, y0: number, y1: number): { Vector3 }
		return Mesh.ring(at(0, (y0 + y1) / 2, z), w, y1 - y0, 12, 5)
	end
	b:loft({
		ring(6.4, 5.2, 1.3, 2.7),
		ring(6, 6, 1, 3),
		ring(2, 6.3, 0.9, 3.2),
		ring(-2.4, 6.3, 0.9, 3.15),
		ring(-5.8, 5.9, 1, 2.8),
		ring(-6.5, 5, 1.3, 2.4),
	}, W)
	b:loft(
		{ ring(4.4, 4.6, 2.9, 3.2), ring(3, 4.7, 2.9, 4.6), ring(-0.6, 4.7, 2.9, 4.7), ring(-2.6, 5, 2.9, 3.1) },
		g(0.2)
	)
	b:box(Vector3.new(4.6, 0.3, 3.6), 0.1, at(0, 4.7, 1.2), g(0.95))
	for s = -1, 1, 2 do
		beam(b, Vector3.new(s * 2.35, 3, -2.5), Vector3.new(s * 2.2, 4.7, -0.6), 0.28, g(0.9))
		beam(b, Vector3.new(s * 2.35, 3, 4.3), Vector3.new(s * 2.2, 4.7, 3), 0.4, g(0.9))
		beam(b, Vector3.new(s * 2.4, 3, 1), Vector3.new(s * 2.3, 4.7, 1), 0.35, g(0.9))
		slab(b, Vector3.new(1.3, 0.6, 0.3), at(s * 2, 2.1, -6.5), Color3.fromRGB(255, 226, 170))
		slab(b, Vector3.new(1.3, 0.5, 0.3), at(s * 2, 2.3, 6.4), rgb(190, 40, 30))
		for z = -4, 4, 8 do
			b:lathe({
				Vector2.new(0.5, -0.5),
				Vector2.new(1.3, -0.5),
				Vector2.new(1.35, 0.3),
				Vector2.new(0.8, 0.5),
				Vector2.new(0, 0.4),
			}, 12, at(s * 2.8, 1.25, z) * rot(0, 0, -s * math.pi / 2), { g(0.12), g(0.14), g(0.14), g(0.4), g(0.45) })
		end
	end
	slab(b, Vector3.new(5.6, 0.5, 0.5), at(0, 1.3, -6.6), g(0.42))
	slab(b, Vector3.new(5.6, 0.5, 0.5), at(0, 1.4, 6.6), g(0.42))
	b:shade({ low = 0.62, high = 1.05, under = 0.5, grain = 0.07, seed = 9 })
	b:paint(function(p, c)
		local n = math.noise(p.X * 0.6, p.Y * 0.6, p.Z * 0.5)
		return if n > 0.22 then c:Lerp(rgb(128, 72, 50), math.clamp((n - 0.22) * 3, 0, 0.75)) else c
	end)
	return b
end

-- Baled car: a dented block of folded panels, 7 x 4 x 11, origin at the base.
function Shapes.bale(seed: number): B
	local b = Mesh.new()
	b:box(Vector3.new(6.6, 3.7, 10.4), 0.5, at(0, 2, 0), g(0.75))
	local r = Random.new(seed)
	for _ = 1, 26 do
		local side = r:NextInteger(1, 3)
		local p = if side == 1
			then Vector3.new(r:NextNumber(-3, 3), 3.8, r:NextNumber(-4.8, 4.8))
			elseif side == 2 then Vector3.new(
				(r:NextInteger(0, 1) * 2 - 1) * 3.3,
				r:NextNumber(0.6, 3.4),
				r:NextNumber(-4.8, 4.8)
			)
			else Vector3.new(r:NextNumber(-2.8, 2.8), r:NextNumber(0.6, 3.4), (r:NextInteger(0, 1) * 2 - 1) * 5.2)
		slab(
			b,
			Vector3.new(r:NextNumber(0.8, 3), r:NextNumber(0.3, 1.1), r:NextNumber(0.8, 3.4)),
			at(p) * rot(r:NextNumber(-0.5, 0.5), r:NextNumber(-3, 3), r:NextNumber(-0.5, 0.5)),
			if r:NextNumber() < 0.3 then g(0.3) else g(r:NextNumber(0.75, 1))
		)
	end
	b:shade({ low = 0.55, high = 1.06, under = 0.5, grain = 0.12, seed = seed })
	b:paint(function(p, c)
		local n = math.noise(p.X * 0.5 + seed, p.Y * 0.6, p.Z * 0.5)
		return if n > 0.12 then c:Lerp(rgb(126, 70, 46), 0.6) else c
	end)
	return b
end

function Shapes.tyre(): B
	local b = Mesh.new()
	local ring = {}
	for i = 0, 8 do
		local t = i / 8 * math.pi * 2
		table.insert(ring, Vector2.new(1.9 + math.cos(t) * 0.75, math.sin(t) * 0.8))
	end
	b:lathe(ring, 16, nil, g(0.2))
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		slab(b, Vector3.new(0.35, 1.3, 0.5), rot(0, a, 0) * at(2.62, 0, 0), g(0.15))
	end
	b:shade({ low = 0.7, high = 1.5, under = 0.6, grain = 0.05 })
	return b
end

-- Concrete barrier 3 x 5 x 14 with hazard paint.
function Shapes.barrier(): B
	local b = Mesh.new()
	b:extrude({
		Vector2.new(-1.9, 0),
		Vector2.new(1.9, 0),
		Vector2.new(1.7, 1),
		Vector2.new(0.8, 2.2),
		Vector2.new(0.6, 5),
		Vector2.new(-0.6, 5),
		Vector2.new(-0.8, 2.2),
		Vector2.new(-1.7, 1),
	}, 14, 0.15, nil, rgb(196, 184, 168))
	for s = -1, 1, 2 do
		for i = -5, 5 do
			local c = if i % 2 == 0 then rgb(255, 198, 26) else rgb(32, 30, 34)
			slab(b, Vector3.new(0.1, 1.5, 1.24), at(s * 0.72, 3.7, i * 1.24) * rot(s * 0.0, 0, 0), c)
		end
	end
	b:shade({ low = 0.65, high = 1.04, under = 0.6, grain = 0.1, seed = 5 })
	return b
end

-- Floodlight mast 30 tall, lamp head faces -Z.
function Shapes.flood(): B
	local b = Mesh.new()
	local steel = rgb(92, 88, 96)
	for s = -1, 1, 2 do
		for t = -1, 1, 2 do
			beam(b, Vector3.new(s * 1.6, 0, t * 1.6), Vector3.new(s * 0.6, 27, t * 0.6), 0.35, steel)
		end
		for i = 0, 5 do
			local w0, w1 = 1.6 - i * 0.17, 1.6 - (i + 1) * 0.17
			local y0, y1 = i * 4.5, (i + 1) * 4.5
			beam(b, Vector3.new(-w0, y0, s * w0), Vector3.new(w1, y1, s * w1), 0.2, steel)
			beam(b, Vector3.new(s * w0, y0, w0), Vector3.new(s * w1, y1, -w1), 0.2, steel)
		end
	end
	b:box(Vector3.new(4.4, 1.2, 4.4), 0.2, at(0, 0.6, 0), rgb(190, 178, 160))
	b:box(Vector3.new(9, 0.6, 1.2), 0.1, at(0, 27, 0), steel)
	for i = -1, 1 do
		local cf = at(i * 3, 28.6, -0.6) * rot(-0.45, 0, 0)
		b:box(Vector3.new(2.6, 2.6, 1.6), 0.25, cf, rgb(255, 198, 26))
		b:box(Vector3.new(2.1, 2.1, 0.3), 0.1, cf * at(0, 0, -0.85), rgb(255, 246, 214))
	end
	b:shade({ low = 0.6, high = 1.1, under = 0.6, grain = 0.04 })
	return b
end

function Shapes.gear(teeth: number): B
	local b = Mesh.new()
	local out = {}
	for i = 0, teeth - 1 do
		for k = 0, 3 do
			local a = (i + k / 4 + 0.05) / teeth * math.pi * 2
			local r = if k == 1 or k == 2 then 5 else 4.1
			table.insert(out, Vector2.new(math.cos(a) * r, math.sin(a) * r))
		end
	end
	b:extrude(out, 1.4, 0.2, nil, g(0.85))
	b:lathe(
		{ Vector2.new(2.2, -1.2), Vector2.new(2.2, 1.2), Vector2.new(1.4, 1.3), Vector2.new(0, 1) },
		14,
		rot(math.pi / 2, 0, 0),
		g(0.5)
	)
	b:shade({ low = 0.7, high = 1.05, under = 0.7, grain = 0.12 })
	return b
end

-- Bent I-beam, 22 long.
function Shapes.girder(): B
	local b = Mesh.new()
	local pts = Mesh.curve(
		{ Vector3.new(0, 0, -11), Vector3.new(0.6, 0.8, -3), Vector3.new(-0.4, 0.4, 4), Vector3.new(1.6, 2.4, 11) },
		3
	)
	for i = 1, #pts - 1 do
		local a, c = pts[i], pts[i + 1]
		beam(b, a + Vector3.yAxis * 0.9, c + Vector3.yAxis * 0.9, 1.7, g(0.95), 0.3)
		beam(b, a - Vector3.yAxis * 0.9, c - Vector3.yAxis * 0.9, 1.7, g(0.8), 0.3)
		beam(b, a, c, 0.35, g(0.6), 1.7)
	end
	b:shade({ low = 0.7, high = 1.05, under = 0.6, grain = 0.12 })
	return b
end

function Shapes.drum(): B
	local b = Mesh.new()
	b:lathe({
		Vector2.new(1.3, 0),
		Vector2.new(1.4, 0.15),
		Vector2.new(1.3, 0.3),
		Vector2.new(1.3, 1.3),
		Vector2.new(1.42, 1.45),
		Vector2.new(1.3, 1.6),
		Vector2.new(1.3, 2.7),
		Vector2.new(1.42, 2.85),
		Vector2.new(1.3, 3),
		Vector2.new(1.3, 3.9),
		Vector2.new(1.4, 4),
		Vector2.new(1.2, 4.05),
		Vector2.new(1.15, 3.9),
		Vector2.new(0, 3.9),
	}, 14, nil, g(0.95))
	b:shade({ low = 0.6, high = 1.05, under = 0.7, grain = 0.1 })
	return b
end

-- Heap of shredded plate, used in dozens at every scale.
function Shapes.shards(seed: number): B
	local b = Mesh.new()
	local r = Random.new(seed)
	b:blob(Vector3.new(11, 4.4, 11), 2, at(0, 0.6, 0), rgb(96, 66, 62), Mesh.rough(0.3, 0.4, seed))
	local tones = {
		rgb(150, 84, 58),
		rgb(96, 92, 104),
		rgb(196, 178, 156),
		rgb(190, 60, 44),
		rgb(54, 92, 170),
		rgb(228, 170, 40),
		rgb(70, 60, 74),
	}
	for _ = 1, 44 do
		local a, d = r:NextNumber(0, 6.28), math.sqrt(r:NextNumber()) * 5
		local y = (1 - (d / 5.4) ^ 2) * 2.6 + 0.2
		slab(
			b,
			Vector3.new(r:NextNumber(0.4, 2.2), r:NextNumber(0.2, 0.6), r:NextNumber(0.8, 3.6)),
			at(math.cos(a) * d, y, math.sin(a) * d) * rot(r:NextNumber(-1, 1), r:NextNumber(-3, 3), r:NextNumber(-1, 1)),
			tones[r:NextInteger(1, #tones)]
		)
	end
	b:shade({ low = 0.5, high = 1.06, under = 0.45, grain = 0.1, seed = seed })
	return b
end

-- Leaning sheets, panels and beams in bright paint: the hard edges on a soft hill.
function Shapes.panels(seed: number): B
	local b = Mesh.new()
	local r = Random.new(seed)
	local tones = {
		rgb(214, 78, 56),
		rgb(178, 92, 58),
		rgb(232, 206, 180),
		rgb(150, 96, 88),
		rgb(224, 150, 60),
		rgb(112, 100, 130),
		rgb(84, 104, 170),
	}
	for i = 1, 11 do
		local a, d = r:NextNumber(0, 6.28), r:NextNumber(0.5, 6)
		local c = tones[r:NextInteger(1, #tones)]
		local cf = at(math.cos(a) * d, r:NextNumber(0.4, 1.8), math.sin(a) * d)
			* rot(r:NextNumber(-0.9, 0.9), r:NextNumber(-3, 3), r:NextNumber(-0.9, 0.9))
		if i % 4 == 0 then
			slab(b, Vector3.new(0.5, 0.5, r:NextNumber(7, 11)), cf, c)
			slab(b, Vector3.new(1.3, 0.16, r:NextNumber(7, 9)), cf * at(0, 0.3, 0), c)
		else
			local w, l = r:NextNumber(2.6, 5.4), r:NextNumber(3, 7)
			slab(b, Vector3.new(w, 0.3, l), cf, c)
			slab(b, Vector3.new(w * 0.7, 0.4, 0.24), cf * at(0, 0.06, l * 0.22), g(0.16))
			slab(b, Vector3.new(w * 0.7, 0.4, 0.24), cf * at(0, 0.06, -l * 0.22), g(0.16))
		end
	end
	b:shade({ low = 0.6, high = 1.12, under = 0.4, grain = 0.12, seed = seed })
	return b
end

-- Bolts, nuts, washers and torn plate dropped across the yard floor.
function Shapes.litter(seed: number): B
	local b = Mesh.new()
	local r = Random.new(seed)
	local tones = { rgb(104, 88, 104), rgb(150, 132, 140), rgb(168, 92, 70), rgb(74, 60, 76), rgb(128, 104, 112) }
	for i = 1, 26 do
		local a, d = r:NextNumber(0, 6.28), math.sqrt(r:NextNumber()) * 11
		local cf = at(math.cos(a) * d, 0.16, math.sin(a) * d) * rot(0, r:NextNumber(-3, 3), 0)
		local c = tones[r:NextInteger(1, #tones)]
		if i % 3 == 0 then
			slab(b, Vector3.new(r:NextNumber(0.6, 1.5), 0.12, r:NextNumber(0.6, 1.9)), cf * rot(0.12, 0, 0.1), c)
		elseif i % 3 == 1 then
			slab(b, Vector3.new(0.24, 0.24, r:NextNumber(0.9, 1.7)), cf, c)
			slab(b, Vector3.new(0.56, 0.46, 0.26), cf * at(0, 0.06, -0.6), c)
		else
			b:lathe(
				{ Vector2.new(0.42, 0), Vector2.new(0.42, 0.22), Vector2.new(0.2, 0.22), Vector2.new(0.2, 0) },
				6,
				cf,
				c
			)
		end
	end
	b:shade({ low = 0.7, high = 1.1, under = 0.3, grain = 0.05, seed = seed })
	return b
end

-- Lattice tower crane: mast 120, jib toward +X. Slewing half is separate so it can turn.
function Shapes.craneMast(h: number): B
	local b = Mesh.new()
	local c = rgb(214, 150, 40)
	local n = math.floor(h / 8)
	for s = -1, 1, 2 do
		for t = -1, 1, 2 do
			beam(b, Vector3.new(s * 3, 0, t * 3), Vector3.new(s * 3, h, t * 3), 0.8, c)
		end
		for i = 0, n - 1 do
			local y0, y1 = i * 8, (i + 1) * 8
			local f = if i % 2 == 0 then 1 else -1
			beam(b, Vector3.new(-3 * f, y0, s * 3), Vector3.new(3 * f, y1, s * 3), 0.45, c)
			beam(b, Vector3.new(s * 3, y0, 3 * f), Vector3.new(s * 3, y1, -3 * f), 0.45, c)
		end
	end
	b:box(Vector3.new(12, 3, 12), 0.4, at(0, 1.5, 0), rgb(170, 158, 144))
	b:shade({ low = 0.7, high = 1.02, under = 0.7, grain = 0.06 })
	return b
end

function Shapes.craneJib(len: number): B
	local b = Mesh.new()
	local c = rgb(214, 150, 40)
	local n = math.floor(len / 7)
	for i = 0, n - 1 do
		local x0, x1 = i * 7, (i + 1) * 7
		for s = -1, 1, 2 do
			beam(b, Vector3.new(x0, 0, s * 2), Vector3.new(x1, 0, s * 2), 0.6, c)
			beam(b, Vector3.new(x0, 0, s * 2), Vector3.new(x0 + 3.5, 4, 0), 0.4, c)
			beam(b, Vector3.new(x0 + 3.5, 4, 0), Vector3.new(x1, 0, s * 2), 0.4, c)
		end
		beam(b, Vector3.new(x0 - 3.5, 4, 0), Vector3.new(x0 + 3.5, 4, 0), 0.6, c)
	end
	beam(b, Vector3.new(0, 0, 0), Vector3.new(-34, 0, 0), 2.6, c, 1)
	b:box(Vector3.new(10, 8, 7), 0.6, at(-30, -3, 0), rgb(120, 112, 120))
	beam(b, Vector3.new(0, 0, 0), Vector3.new(0, 18, 0), 1.2, c)
	beam(b, Vector3.new(0, 18, 0), Vector3.new(len * 0.62, 4, 0), 0.35, rgb(60, 54, 62))
	beam(b, Vector3.new(0, 18, 0), Vector3.new(-30, 0.5, 0), 0.35, rgb(60, 54, 62))
	b:box(Vector3.new(6, 6, 6), 0.7, at(2, -3.4, 5), rgb(226, 59, 46))
	b:box(Vector3.new(5, 3, 0.4), 0.1, at(2, -2.8, 8.1), rgb(255, 224, 160))
	b:shade({ low = 0.75, high = 1.03, under = 0.7, grain = 0.05 })
	return b
end

-- Lifting magnet, 9 wide, hangs from y = 0.
function Shapes.magnet(): B
	local b = Mesh.new()
	b:lathe(
		{
			Vector2.new(0, -5),
			Vector2.new(4.2, -5),
			Vector2.new(4.6, -4.6),
			Vector2.new(4.6, -3),
			Vector2.new(4, -2.4),
			Vector2.new(1.6, -1.8),
			Vector2.new(1.2, -0.6),
			Vector2.new(0, -0.4),
		},
		20,
		nil,
		{
			rgb(70, 70, 80),
			rgb(90, 90, 100),
			rgb(226, 59, 46),
			rgb(226, 59, 46),
			rgb(190, 44, 36),
			rgb(255, 198, 26),
			rgb(60, 60, 68),
			rgb(60, 60, 68),
		}
	)
	b:shade({ low = 0.7, high = 1.1, under = 0.6, grain = 0.03 })
	return b
end

return Shapes
