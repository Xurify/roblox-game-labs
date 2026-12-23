--!strict
-- Other cabins that were tried for the pilot (blast doors, cage). The one in use is drawn in Hero parts: Mecha.luau.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Shapes = require(script.Parent.Parent.Scene.Shapes)

type B = Mesh.Builder
local at = CFrame.new
local rot = CFrame.Angles
local pi = math.pi
local V = Vector3.new
local V2 = Vector2.new
local W = Color3.new(1, 1, 1)
local slab = Shapes.slab
local g = Shapes.g
local DARK, INK = g(0.22), g(0.09)
local HAZ = Color3.fromRGB(255, 190, 20)
local PAD = Color3.fromRGB(120, 60, 44)
local ZFW = rot(-pi / 2, 0, 0)

local S: { [string]: (B) -> () } = {}

local function bolt(b: B, cf: CFrame, r: number, color: Color3)
	b:lathe({ V2(r, 0), V2(r, r * 0.6), V2(r * 0.7, r), V2(0, r) }, 6, cf, color)
end
local function hazard(b: B, cf: CFrame, w: number, h: number, n: number)
	slab(b, V(w, h, 0.04), cf, HAZ)
	for i = 1, n do
		slab(b, V(w / n * 0.42, h * 1.02, 0.05), cf * at((i - 0.5) / n * w - w / 2, 0, 0) * rot(0, 0, -0.35), INK)
	end
end
-- A plate through stations {along, width, height, y?}, travelling along the look vector of cf.
local function hull(b: B, cf: CFrame, st: { { number } }, color: Color3, shape: number?)
	local rings = {}
	for i, s in st do
		rings[i] = Mesh.ring(cf * at(0, s[4] or 0, -s[1]), s[2], s[3], 8, shape or 8)
	end
	b:loft(rings, color, true, true)
end
-- A flat pane that shows from both sides.
local function pane(b: B, p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3)
	for side = 1, 2 do
		local i1, i2, i3, i4 = b:vert(p1, W), b:vert(p2, W), b:vert(p3, W), b:vert(p4, W)
		if side == 1 then
			b:quad(i1, i2, i3, i4)
		else
			b:quad(i4, i3, i2, i1)
		end
	end
end

-- ---------------------------------------------------------------- blast doors over the window, hinges at the origin
S.doorup = function(b: B)
	hull(b, at(0, -0.62, 0.02), { { 0, 3.9, 1.36 }, { 0.42, 3.7, 1.22 }, { 0.62, 2.9, 0.8 } }, W, 9)
	hazard(b, at(0, -1.12, -0.6) * rot(-0.25, 0, 0), 2.2, 0.16, 8)
end
S.doorlow = function(b: B)
	hull(b, at(0, 0.5, 0.02), { { 0, 3.9, 1.1 }, { 0.42, 3.7, 0.98 }, { 0.62, 2.9, 0.6 } }, W, 9)
	for _, s in { -1, 1 } do
		bolt(b, at(s * 1.2, 0.5, -0.6) * ZFW, 0.16, DARK)
	end
end

-- ---------------------------------------------------------------- the armoured cage, in pilot units, origin at the hips
S.cage = function(b: B)
	-- a collar of plates up to the pilot's chest, higher at the back
	for _, s in { -1, 1 } do
		b:box(V(0.6, 2.0, 3.0), 0.2, at(s * 2.2, 0.55, -0.1) * rot(0, 0, s * 0.08), W)
	end
	b:box(V(4.4, 2.5, 0.6), 0.2, at(0, 0.8, 1.45), W)
	hull(b, at(0, 0.4, -1.0), { { 0, 4.7, 1.9 }, { 0.9, 4.3, 1.7 }, { 1.4, 3.2, 1.1 } }, W, 7)
	-- helmet: a thick roof with a brow and a crest
	hull(b, at(0, 3.95, 1.75), {
		{ 0, 2.6, 0.5, -0.1 },
		{ 0.6, 3.7, 0.95 },
		{ 2.4, 3.8, 1.0 },
		{ 3.3, 3.3, 0.7, -0.1 },
		{ 3.7, 2.7, 0.3, -0.18 },
	}, W, 7)
	b:box(V(0.5, 0.5, 2.6), 0.16, at(0, 4.5, 0), W)
end
S.cagetrim = function(b: B)
	for _, p in
		{
			{ V(1.95, 1.3, -1.35), V(1.55, 3.7, -0.95), 0.66 },
			{ V(2.1, 1.5, 0.25), V(1.72, 3.7, 0.2), 0.6 },
			{ V(1.8, 1.9, 1.4), V(1.5, 3.7, 1.2), 0.8 },
			{ V(0.62, 1.4, -2.0), V(0.52, 3.65, -1.4), 0.3 },
		}
	do
		for _, s in { -1, 1 } do
			local a, c = p[1] :: Vector3, p[2] :: Vector3
			Shapes.beam(b, V(a.X * s, a.Y, a.Z), V(c.X * s, c.Y, c.Z), p[3] :: number, W, p[3] :: number)
		end
	end
end
S.cagedark = function(b: B)
	b:box(V(1.6, 2.2, 0.36), 0.12, at(0, 1.1, 0.98), PAD)
	b:box(V(3.4, 0.4, 0.8), 0.12, at(0, 1.35, -1.5), DARK)
	for _, s in { -1, 1 } do
		b:lathe({ V2(0.4, 0), V2(0.4, 0.3), V2(0.3, 0.36) }, 10, at(s * 1.85, 3.95, 0.2) * rot(0, 0, -s * pi / 2), DARK)
	end
end
S.cageglass = function(b: B)
	pane(b, V(-1.95, 1.3, -1.35), V(-0.55, 1.4, -2.0), V(-0.45, 3.65, -1.4), V(-1.5, 3.7, -0.95))
	pane(b, V(-0.55, 1.4, -2.0), V(0.55, 1.4, -2.0), V(0.45, 3.65, -1.4), V(-0.45, 3.65, -1.4))
	pane(b, V(0.55, 1.4, -2.0), V(1.95, 1.3, -1.35), V(1.5, 3.7, -0.95), V(0.45, 3.65, -1.4))
	for _, s in { -1, 1 } do
		pane(b, V(1.95 * s, 1.3, -1.35), V(2.1 * s, 1.5, 0.25), V(1.68 * s, 3.7, 0.2), V(1.5 * s, 3.7, -0.95))
		pane(b, V(2.1 * s, 1.5, 0.25), V(1.8 * s, 1.9, 1.4), V(1.45 * s, 3.7, 1.2), V(1.68 * s, 3.7, 0.2))
	end
	pane(b, V(1.8, 1.9, 1.4), V(-1.8, 1.9, 1.4), V(-1.45, 3.7, 1.2), V(1.45, 3.7, 1.2))
end
S.cageglow = function(b: B)
	for _, s in { -1, 1 } do
		b:lathe({ V2(0.3, 0), V2(0.26, 0.12), V2(0, 0.18) }, 12, at(s * 1.05, 3.95, -1.85) * ZFW, W)
	end
end

return S
