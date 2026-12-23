--!strict
-- The body of a Mecha with somebody in it: a cabin inside an armoured hull. Drawn around the middle of the chest
-- block, one build cell is 2 units, forward is -Z. Anything white takes the paint; dark details stay dark.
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
local MID, DARK, INK = g(0.62), g(0.22), g(0.09)
local HAZ = Color3.fromRGB(255, 190, 20)
local PAD = Color3.fromRGB(120, 60, 44)
local ZFW = rot(-pi / 2, 0, 0)
local ZBK = rot(pi / 2, 0, 0)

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

-- The window in the chest: its lower and upper edge, and how far it goes to either side.
local LOW, HIGH = V(0, -0.72, -2.5), V(0, 1.3, -1.86)
local WIDE = 1.62
local TALL = (HIGH - LOW).Magnitude
local TILT = CFrame.fromMatrix((LOW + HIGH) / 2, Vector3.xAxis, (HIGH - LOW).Unit)

-- ---------------------------------------------------------------- the hull: main colour
S.hull = function(b: B)
	for _, s in { -1, 1 } do
		b:box(V(0.85, 3.7, 3.5), 0.26, at(s * 2.12, -0.3, -0.25) * rot(0, 0, -s * 0.2), W) -- flanks, wide at the top
		-- cheeks: slabs that lean in to the window
		b:box(V(0.95, 2.7, 1.1), 0.24, at(s * 2.15, 0.35, -1.95) * rot(-0.3, s * 0.42, -s * 0.12), W)
		-- cut corners make the window six-sided
		b:box(V(1.15, 0.62, 0.62), 0.16, TILT * at(s * (WIDE - 0.12), TALL / 2 - 0.1, 0) * rot(0, 0, -s * 0.72), W)
		b:box(V(1.0, 0.5, 0.58), 0.14, TILT * at(s * (WIDE - 0.05), -TALL / 2 + 0.05, 0) * rot(0, 0, s * 0.72), W)
		-- the breastplate is a bow: two thick plates that meet at the keel
		b:box(V(2.5, 1.7, 0.9), 0.24, at(s * 1.02, -1.55, -2.35) * rot(0.24, -s * 0.38, s * 0.1), W)
	end
	-- brow: one long visor plate
	hull(b, at(0, 1.72, -1.25) * rot(-0.22, 0, 0), {
		{ 0, 4.3, 0.8 },
		{ 0.75, 4.0, 0.62 },
		{ 1.3, 3.2, 0.3, -0.04 },
	}, W, 9)
	b:box(V(4.4, 0.7, 3.0), 0.24, at(0, 1.85, 0.1), W) -- roof
	-- back wall, open where the rear window is
	b:box(V(3.9, 1.9, 0.8), 0.24, at(0, -1.25, 1.35), W)
	for _, s in { -1, 1 } do
		b:box(V(0.95, 1.7, 0.8), 0.2, at(s * 1.85, 0.5, 1.35), W)
	end
end
-- What you tore off paints these: shoulder yoke, side plate and keel take the colour of its old owner.
S.yoke = function(b: B)
	b:box(V(2.1, 1.15, 3.3), 0.34, at(3.0, 1.7, -0.15) * rot(0, 0, -0.26), W)
	b:box(V(1.5, 0.5, 2.5), 0.16, at(2.75, 2.3, -0.1) * rot(0, 0, -0.26), W)
	slab(b, V(1.2, 0.05, 0.12), at(3.05, 2.52, -0.7) * rot(0, 0, -0.26), DARK)
	slab(b, V(1.2, 0.05, 0.12), at(3.05, 2.52, 0.5) * rot(0, 0, -0.26), DARK)
	for _, z in { -1.0, 0, 1.0 } do
		slab(b, V(0.1, 0.4, 0.34), at(4.02, 1.38, z - 0.15) * rot(0, 0, -0.26), INK)
	end
end
S.sideplate = function(b: B)
	b:box(V(0.4, 1.9, 2.4), 0.16, at(2.42, -1.05, -0.3) * rot(0, 0, -0.2), W)
	for i = -1, 1 do
		slab(b, V(0.06, 0.2, 1.5), at(2.64 + i * 0.07, -1.05 + i * 0.36, -0.3) * rot(0, 0, -0.2), DARK)
	end
end
S.keel = function(b: B)
	b:box(V(0.85, 1.9, 0.7), 0.2, at(0, -1.6, -2.86) * rot(0.24, 0, 0), W)
	hazard(b, at(0, -1.2, -3.32) * rot(0.24, 0, 0), 0.6, 0.18, 4)
	slab(b, V(0.4, 0.42, 0.06), at(0, -1.72, -3.2) * rot(0.24, 0, 0), INK)
end
-- ---------------------------------------------------------------- second colour
S.hulltrim = function(b: B)
	for _, s in { -1, 1 } do
		b:box(V(0.26, 1.7, 0.36), 0.08, at(s * 1.32, 0.5, 1.62), W) -- rear window frame
	end
	b:box(V(2.9, 0.28, 0.36), 0.08, at(0, -0.32, 1.62), W)
	b:box(V(2.9, 0.28, 0.36), 0.08, at(0, 1.3, 1.62), W)
	b:box(V(2.5, 0.7, 2.3), 0.22, at(0, 2.2, 0.0), W) -- the collar the head sinks into
end
-- ---------------------------------------------------------------- gunmetal: bars, seat, works
S.hulldark = function(b: B)
	for _, x in { -0.54, 0.54 } do
		b:box(V(0.14, 1.5, 0.24), 0.04, at(x, 0.5, 1.6), DARK)
	end
	b:box(V(2.9, 1.3, 2.3), 0.22, at(0, -2.75, -0.1), DARK) -- waist
	for i = -1, 1 do
		b:box(V(3.1, 0.2, 2.5), 0.06, at(0, -2.75 + i * 0.38, -0.1), MID)
	end
	slab(b, V(3.4, 1.7, 0.08), at(0, -1.2, 0.9), INK) -- inner back wall
	b:box(V(1.7, 1.9, 0.36), 0.14, at(0, -1.0, 0.78), PAD) -- seat back
	b:box(V(3.1, 0.5, 0.6), 0.12, at(0, -0.98, -1.75) * rot(0.3, 0, 0), DARK) -- dashboard
	slab(b, V(3.0, 0.08, 2.4), at(0, 1.46, -0.3), INK) -- ceiling
	-- the way in: a hatch with a wheel on the back, and two exhausts
	b:box(V(2.2, 1.5, 0.2), 0.08, at(0, -1.3, 1.8), MID)
	b:lathe({ V2(0.5, 0), V2(0.57, 0.1), V2(0.5, 0.2), V2(0.42, 0.1), V2(0.5, 0) }, 14, at(0, -1.3, 1.96) * ZBK, HAZ)
	for i = 0, 2 do
		slab(b, V(0.9, 0.1, 0.1), at(0, -1.3, 2.04) * rot(0, 0, i * pi / 3), HAZ)
	end
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0.36, -1.2), V2(0.4, -1.1), V2(0.4, 0.9), V2(0.3, 1.0), V2(0.3, 1.6), V2(0.2, 1.6), V2(0.2, 1.2) },
			12,
			at(s * 1.85, -0.2, 2.0) * rot(0.12, 0, 0),
			DARK
		)
		b:box(V(0.95, 0.24, 0.5), 0.06, at(s * 1.85, -0.7, 1.85), MID)
	end
end
S.hullglass = function(b: B)
	pane(b, V(1.25, -0.2, 1.5), V(-1.25, -0.2, 1.5), V(-1.25, 1.2, 1.5), V(1.25, 1.2, 1.5))
end
S.hullglow = function(b: B) -- cabin lamps under the brow, and two running lights
	slab(b, V(2.2, 0.08, 0.16), at(0, 1.38, -1.3), W)
	for _, s in { -1, 1 } do
		b:box(V(0.7, 0.16, 0.12), 0.04, at(s * 1.35, -1.05, -2.78) * rot(0.24, -s * 0.38, s * 0.1), W)
	end
end

-- ---------------------------------------------------------------- the window: one heavy frame that swings up
S.canopy = function(b: B)
	for _, s in { -1, 1 } do
		b:box(V(0.34, TALL - 0.5, 0.56), 0.1, TILT * at(s * (WIDE + 0.06), 0, 0), W)
		for _, y in { -0.26, 0.26 } do
			bolt(b, TILT * at(s * (WIDE + 0.06), y * TALL, -0.28) * ZFW, 0.1, DARK)
		end
	end
	b:box(V(WIDE * 2 - 0.5, 0.34, 0.56), 0.1, TILT * at(0, -TALL / 2 - 0.02, 0), W)
	b:box(V(WIDE * 2 - 0.3, 0.26, 0.5), 0.08, TILT * at(0, TALL / 2 - 0.1, 0), W)
end
S.canopybars = function(b: B)
	for _, x in { -0.98, 0.98 } do
		b:box(V(0.17, TALL, 0.34), 0.04, TILT * at(x, 0, 0), DARK)
	end
	b:box(V(0.9, 0.16, 0.2), 0.04, TILT * at(0, -TALL / 2 + 0.3, -0.24), HAZ) -- the handle
end
S.canopyglass = function(b: B)
	local x, y = WIDE, TALL / 2
	pane(b, TILT * V(-x, -y, 0), TILT * V(x, -y, 0), TILT * V(x, y, 0), TILT * V(-x, y, 0))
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
