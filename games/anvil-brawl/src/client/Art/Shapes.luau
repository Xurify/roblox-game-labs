--!strict
-- Small sculpting helpers shared by every model: hex columns, iron plates, rivets, chains, cogs, awnings.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Palette = require(script.Parent.Palette)
local P = Palette.C

local Shapes = {}

local V2, V3, CF = Vector2.new, Vector3.new, CFrame.new
local cos, sin, pi = math.cos, math.sin, math.pi

type B = Mesh.Builder

-- A basalt column: hexagonal, chamfered on top, hot at the foot where the lake lights it.
function Shapes.column(
	b: B,
	x: number,
	z: number,
	r: number,
	foot: number,
	top: number,
	color: Color3,
	hot: Color3?,
	turn: number?
)
	local h = top - foot
	local low = hot or color
	b:lathe(
		{ V2(r, 0), V2(r, h * 0.42), V2(r, h - r * 0.16), V2(r * 0.86, h), V2(0, h) },
		6,
		CF(x, foot, z) * CFrame.Angles(0, turn or 0, 0),
		{ low, color:Lerp(P.IronDeep, 0.25), color, color:Lerp(P.Bone, 0.16), color:Lerp(P.Bone, 0.06) }
	)
end

-- An arc-shaped plate lying flat with its top at y. Angles in radians.
function Shapes.sector(
	b: B,
	c: Vector3,
	r0: number,
	r1: number,
	a0: number,
	a1: number,
	thick: number,
	bevel: number,
	color: Color3
)
	local steps = math.max(1, math.ceil((a1 - a0) * r1 / 5))
	local out: { Vector2 } = {}
	-- Laid flat, the outline's y becomes -z, so walk the angles in reverse to stay counter-clockwise.
	for i = 0, steps do
		local a = a0 + (a1 - a0) * i / steps
		table.insert(out, V2(cos(a) * r1, sin(a) * r1))
	end
	for i = steps, 0, -1 do
		local a = a0 + (a1 - a0) * i / steps
		if r0 > 0.05 then
			table.insert(out, V2(cos(a) * r0, sin(a) * r0))
		elseif i == 0 then
			table.insert(out, V2(0, 0))
		end
	end
	b:extrude(out, thick, bevel, CF(c.X, c.Y - thick / 2, c.Z) * CFrame.Angles(-pi / 2, 0, 0), color)
end

function Shapes.rivet(b: B, cf: CFrame, r: number, color: Color3)
	b:lathe({ V2(r, 0), V2(r * 0.8, r * 0.45), V2(0, r * 0.6) }, 6, cf, color)
end

function Shapes.disc(b: B, c: Vector3, r: number, color: Color3, sides: number?)
	b:lathe({ V2(r, -0.4), V2(r, 0), V2(0, 0) }, sides or 40, CF(c), color)
end

-- Beam between two points with a square section.
function Shapes.beam(b: B, p0: Vector3, p1: Vector3, w: number, h: number, color: Color3, bevel: number?)
	local d = p1 - p0
	local up = if math.abs(d.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	b:box(V3(w, h, d.Magnitude), bevel or math.min(w, h) * 0.18, CFrame.lookAt((p0 + p1) / 2, p1, up), color)
end

function Shapes.cog(b: B, r: number, teeth: number, thick: number, cf: CFrame, color: Color3, hub: Color3?)
	local out = {}
	local n = teeth * 4
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		local k = i % 4
		local rr = if k == 0 or k == 1 then r else r * 0.84
		local aa = a + (if k == 0 then 0.03 elseif k == 1 then -0.03 else 0)
		table.insert(out, V2(cos(aa) * rr, sin(aa) * rr))
	end
	b:extrude(out, thick, thick * 0.12, cf, color)
	b:lathe({
		V2(r * 0.62, 0),
		V2(r * 0.56, thick * 0.14),
		V2(r * 0.3, thick * 0.14),
		V2(r * 0.24, thick * 0.5),
		V2(0, thick * 0.5),
	}, 18, cf * CF(0, 0, thick / 2) * CFrame.Angles(pi / 2, 0, 0), hub or color:Lerp(P.Bone, 0.12))
	b:lathe({
		V2(r * 0.62, 0),
		V2(r * 0.56, thick * 0.14),
		V2(r * 0.3, thick * 0.14),
		V2(r * 0.24, thick * 0.5),
		V2(0, thick * 0.5),
	}, 18, cf * CF(0, 0, -thick / 2) * CFrame.Angles(-pi / 2, 0, 0), hub or color:Lerp(P.Bone, 0.12))
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		Shapes.rivet(
			b,
			cf * CF(cos(a) * r * 0.72, sin(a) * r * 0.72, thick / 2) * CFrame.Angles(pi / 2, 0, 0),
			r * 0.06,
			P.Brass
		)
	end
end

-- One chain link, long axis Y.
function Shapes.link(b: B, w: number, h: number, t: number, cf: CFrame, color: Color3)
	local path = {}
	for i = 0, 14 do
		local a = i / 14 * 2 * pi
		local s, c = sin(a), cos(a)
		table.insert(
			path,
			cf * V3(math.sign(c) * math.abs(c) ^ 0.7 * w / 2, math.sign(s) * math.abs(s) ^ 0.7 * h / 2, 0)
		)
	end
	b:tube(path, t, 6, color)
end

function Shapes.chain(b: B, p0: Vector3, p1: Vector3, sag: number, size: number, color: Color3)
	local pts: { Vector3 } = {}
	for i = 0, 12 do
		local t = i / 12
		table.insert(pts, p0:Lerp(p1, t) - Vector3.yAxis * sag * 4 * t * (1 - t))
	end
	local step = size * 0.74
	local walked, seg = 0, 1
	local k = 0
	while seg < #pts do
		local a, c = pts[seg] :: Vector3, pts[seg + 1] :: Vector3
		local len = (c - a).Magnitude
		if walked > len then
			walked -= len
			seg += 1
			continue
		end
		local at = a:Lerp(c, walked / len)
		local dir = (c - a).Unit
		local up = if math.abs(dir.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
		local cf = CFrame.lookAt(at, at + dir, up)
			* CFrame.Angles(pi / 2, 0, 0)
			* CFrame.Angles(0, if k % 2 == 0 then pi / 2 else 0, 0)
		Shapes.link(b, size * 0.6, size, size * 0.12, cf, color)
		walked += step
		k += 1
	end
end

-- A sagging striped canopy. Width along X, slopes down towards +Z, scalloped front edge.
function Shapes.awning(b: B, w: number, d: number, drop: number, stripes: number, a: Color3, c: Color3, cf: CFrame)
	local sw = w / stripes
	for i = 0, stripes - 1 do
		local col = if i % 2 == 0 then a else c
		local x0 = -w / 2 + sw * i
		b:sheet(sw, d, 2, 5, function(x, z)
			local t = z / d + 0.5
			return -drop * t + math.sin(t * pi) * -0.5 + math.cos(x / sw * pi) * 0.12,
				col:Lerp(P.IronDeep, 0.22 * (1 - t))
		end, cf * CF(x0 + sw / 2, 0, 0), true)
		-- valance: a rounded tongue per stripe
		local out = {
			V2(-sw / 2, 0),
			V2(-sw / 2, -0.7),
			V2(-sw * 0.3, -1.15),
			V2(0, -1.35),
			V2(sw * 0.3, -1.15),
			V2(sw / 2, -0.7),
			V2(sw / 2, 0),
		}
		b:extrude(out, 0.12, 0.03, cf * CF(x0 + sw / 2, -drop + 0.05, d / 2), col:Lerp(P.IronDeep, 0.1))
	end
end

function Shapes.barrel(b: B, cf: CFrame, r: number, h: number)
	b:lathe({
		V2(r * 0.8, 0),
		V2(r, h * 0.35),
		V2(r, h * 0.65),
		V2(r * 0.82, h),
		V2(r * 0.7, h),
		V2(r * 0.7, h - 0.15),
		V2(0, h - 0.15),
	}, 12, cf, P.Wood)
	for _, y in { 0.2, 0.8 } do
		b:lathe({
			V2(r * 0.93, h * y - 0.14),
			V2(r * 1.02, h * y - 0.12),
			V2(r * 1.02, h * y + 0.12),
			V2(r * 0.93, h * y + 0.14),
		}, 12, cf, P.IronDark)
	end
end

function Shapes.crate(b: B, cf: CFrame, s: number)
	b:box(V3(s, s, s), s * 0.05, cf * CF(0, s / 2, 0), P.Wood)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(V3(s * 0.18, s * 1.04, s * 0.18), s * 0.03, cf * CF(x * s * 0.44, s / 2, z * s * 0.44), P.WoodDark)
		end
	end
	for _, y in { 0.06, 0.94 } do
		b:box(V3(s * 1.04, s * 0.14, s * 1.04), s * 0.03, cf * CF(0, s * y, 0), P.WoodDark)
	end
end

return Shapes
