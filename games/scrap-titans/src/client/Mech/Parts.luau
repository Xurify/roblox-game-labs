--!strict
-- Sculpted mech parts, one template per role. Bodies are near-white so MeshPart.Color paints them;
-- dark details stay dark under every paint. Units: one build cell is 2 studs, origin at its centre,
-- forward is -Z, and sided parts are drawn for the right side (+X) and mirrored for the left.
local Craft = require(script.Parent.Parent.Kit.Craft)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Shapes = require(script.Parent.Parent.Scene.Shapes)
local CabParts = require(script.Parent.CabParts)
local Foes = require(script.Parent.Foes)
local HullParts = require(script.Parent.HullParts)
local Mecha = require(script.Parent.Mecha)

type B = Mesh.Builder
local at = CFrame.new
local rot = CFrame.Angles
local pi = math.pi
local V = Vector3.new
local W = Color3.new(1, 1, 1)
local slab = Shapes.slab
local g = Shapes.g
local MID = g(0.62)
local DARK = g(0.2)
local INK = g(0.09)
local HAZ = Color3.fromRGB(255, 190, 20)

local DOWN = rot(-pi / 2, 0, 0)
local OUT = rot(0, -pi / 2, 0)

-- Chamfered hull through stations {along, width, height, x?, y?}; travels along the look vector of cf.
local function hull(b: B, cf: CFrame, st: { { number } }, color: Color3, shape: number?)
	local rings = {}
	for i, s in st do
		rings[i] = Mesh.ring(cf * at(s[4] or 0, s[5] or 0, -s[1]), s[2], s[3], 8, shape or 7)
	end
	b:loft(rings, color, true, true)
end

local function bolt(b: B, cf: CFrame, r: number, h: number, color: Color3)
	b:lathe({ Vector2.new(r, 0), Vector2.new(r, h * 0.7), Vector2.new(r * 0.7, h), Vector2.new(0, h) }, 6, cf, color)
end
local function drum(b: B, cf: CFrame, r: number, len: number, color: Color3, sides: number?, inner: Color3?)
	local h = len / 2
	b:lathe({
		Vector2.new(0, -h),
		Vector2.new(r * 0.86, -h),
		Vector2.new(r, -h + r * 0.14),
		Vector2.new(r, h - r * 0.14),
		Vector2.new(r * 0.86, h),
		Vector2.new(r * 0.5, h),
		Vector2.new(r * 0.5, h - 0.12),
		Vector2.new(0, h - 0.12),
	}, sides or 12, cf, { color, color, color, color, color, inner or DARK, inner or DARK, inner or DARK })
end
-- Cylinder axis along X, end face to +X.
local XAX = rot(0, 0, -pi / 2)
local ZFW = rot(-pi / 2, 0, 0) -- lathe top faces -Z

local function vents(b: B, cf: CFrame, w: number, h: number, n: number)
	slab(b, V(w, h, 0.1), cf, INK)
	for i = 1, n do
		local y = (i - 0.5) / n * h - h / 2
		slab(b, V(w * 0.96, h / n * 0.5, 0.16), cf * at(0, y, -0.05) * rot(0.5, 0, 0), MID)
	end
end

local S: { [string]: (B) -> () } = {}

-- Exposed skeleton block.
S.frame = function(b: B)
	b:box(V(1.5, 1.7, 1.5), 0.16, nil, W)
	for _, y in { -0.62, 0, 0.62 } do
		b:box(V(1.74, 0.26, 1.74), 0.08, at(0, y, 0), MID)
	end
	for _, s in { -1, 1 } do
		b:lathe({ Vector2.new(0.17, -0.85), Vector2.new(0.17, 0.85) }, 8, at(s * 0.86, 0, 0.35), DARK)
		b:lathe({ Vector2.new(0.17, -0.85), Vector2.new(0.17, 0.85) }, 8, at(s * 0.86, 0, -0.35), DARK)
	end
end

local function lines(b: B, r: number)
	-- Panel lines and a hatch on every side face plus the roof.
	for i = 0, 3 do
		local f = rot(0, i * pi / 2, 0)
		slab(b, V(r * 1.5, 0.06, 0.05), f * at(0, 0.36, -r - 0.005), DARK)
		slab(b, V(0.06, r * 0.9, 0.05), f * at(0.28, -0.28, -r - 0.005), DARK)
		slab(b, V(0.42, 0.24, 0.09), f * at(-0.42, -0.42, -r - 0.01), MID)
		bolt(b, f * at(r * 0.72, 0.66, -r) * ZFW, 0.09, 0.07, MID)
		bolt(b, f * at(-r * 0.72, 0.66, -r) * ZFW, 0.09, 0.07, MID)
	end
	slab(b, V(0.9, 0.06, 0.9), at(0, r + 0.02, 0), MID)
	slab(b, V(0.6, 0.06, 0.12), at(0, r + 0.06, 0), DARK)
end
S.plate = function(b: B)
	b:box(V(2.04, 2.04, 2.04), 0.2, nil, W)
	lines(b, 1.02)
end
S.bulwark = function(b: B)
	b:box(V(2, 2, 2), 0.14, nil, MID)
	for i = 0, 3 do
		local f = rot(0, i * pi / 2, 0)
		hull(b, f * at(0, 0, -0.9), { { 0, 1.96, 1.9 }, { 0.3, 1.7, 1.64 } }, W, 9)
		for _, x in { -0.62, 0.62 } do
			for _, y in { -0.6, 0.6 } do
				bolt(b, f * at(x, y, -1.2) * ZFW, 0.12, 0.09, DARK)
			end
		end
	end
	b:box(V(1.7, 0.3, 1.7), 0.1, at(0, 1.02, 0), W)
end

-- Reactor and pilot capsule: hidden behind the chest until the armour goes.
S.core = function(b: B)
	b:box(V(1.9, 1.9, 1.7), 0.24, at(0, 0, 0.12), W)
	b:lathe({
		Vector2.new(0.86, 0),
		Vector2.new(0.86, 0.2),
		Vector2.new(0.66, 0.26),
		Vector2.new(0.6, 0.1),
		Vector2.new(0, 0.1),
	}, 16, at(0, 0, -0.72) * ZFW, { DARK, DARK, MID, INK, INK })
	b:lathe({ Vector2.new(0.5, 0), Vector2.new(0.62, 0.5), Vector2.new(0.4, 0.55) }, 12, at(0, 0.85, 0), DARK)
	vents(b, at(0, 0, 1) * rot(0, pi, 0), 1.2, 1.1, 4)
end
S.reactor = function(b: B)
	b:lathe({ Vector2.new(0.58, 0), Vector2.new(0.5, 0.14), Vector2.new(0, 0.2) }, 14, at(0, 0, -0.78) * ZFW, W)
end

S.headB = function(b: B) -- sniper: narrow skull, V-fin, single scope eye
	hull(b, at(0, 0, 0.95), {
		{ 0, 0.9, 1 },
		{ 0.5, 1.46, 1.6 },
		{ 1.3, 1.4, 1.5 },
		{ 1.95, 0.9, 0.95, 0, -0.12 },
	}, W, 5)
	drum(b, at(0.02, 0.08, -1.02) * ZFW, 0.46, 0.5, DARK, 14, INK)
	for _, s in { -1, 1 } do
		hull(b, at(s * 0.12, 0.55, -0.92) * rot(0, 0, -s * 0.95) * rot(pi / 2, 0, 0), {
			{ 0, 0.34, 0.16 },
			{ 0.8, 0.28, 0.12 },
			{ 1.7, 0.05, 0.05 },
		}, HAZ, 8)
		drum(b, at(s * 0.76, -0.05, 0.1) * rot(0, 0, -s * pi / 2), 0.4, 0.3, MID, 8)
		slab(b, V(0.12, 0.5, 0.7), at(s * 0.5, -0.5, -0.6), MID)
	end
	slab(b, V(0.24, 0.5, 1.3), at(0, 0.84, 0.2), MID, 0.6)
end
S.eyeB = function(b: B)
	b:lathe({ Vector2.new(0.3, 0), Vector2.new(0.24, 0.1), Vector2.new(0, 0.16) }, 14, at(0.02, 0.08, -1.2) * ZFW, W)
end
S.headC = function(b: B) -- bruiser: squat bucket, heavy jaw, stub horns
	hull(b, rot(pi / 2, 0, 0), {
		{ -0.8, 1.9, 1.9 },
		{ 0.1, 2.06, 2 },
		{ 0.55, 1.6, 1.6 },
		{ 0.62, 1, 1 },
	}, W, 7)
	slab(b, V(1.5, 0.4, 0.4), at(0, 0.12, -0.86), INK)
	slab(b, V(0.16, 0.5, 0.5), at(0, 0.12, -0.86), W)
	hull(b, at(0, -0.46, -0.6), { { 0, 1.9, 0.72 }, { 0.42, 1.8, 0.6 }, { 0.7, 1.2, 0.4 } }, MID, 7)
	for i = -2, 2 do
		slab(b, V(0.12, 0.4, 0.1), at(i * 0.24, -0.46, -1.26), INK)
	end
	for _, s in { -1, 1 } do
		hull(b, at(s * 0.86, 0.3, -0.1) * rot(0, 0, -s * 0.5) * rot(pi / 2, 0, 0), {
			{ 0, 0.5, 0.5 },
			{ 0.6, 0.36, 0.36 },
			{ 1.1, 0.08, 0.08 },
		}, HAZ, 3)
	end
end
S.eyeC = function(b: B)
	slab(b, V(0.46, 0.18, 0.1), at(0.4, 0.12, -1.06) * rot(0, 0, 0.18), W)
	slab(b, V(0.46, 0.18, 0.1), at(-0.4, 0.12, -1.06) * rot(0, 0, -0.18), W)
end

-- Chest.
S.hatch = function(b: B)
	hull(
		b,
		at(0, 0, 1),
		{ { 0, 2.06, 2.06 }, { 1.1, 2.06, 2.06 }, { 1.9, 1.7, 1.5, 0, -0.12 }, { 2.12, 1.4, 1.2, 0, -0.12 } },
		W,
		9
	)
	hull(b, at(0, -0.12, -1.1), { { 0, 1.0, 0.86 }, { 0.2, 0.8, 0.66 } }, DARK, 5)
	slab(b, V(0.5, 0.12, 0.08), at(0, 0.02, -1.32), HAZ)
	slab(b, V(0.5, 0.12, 0.08), at(0, -0.24, -1.32), W)
	slab(b, V(1.5, 0.07, 0.06), at(0, 0.52, -0.96) * rot(-0.4, 0, 0), DARK)
end
S.belly = function(b: B)
	b:box(V(1.7, 2, 1.2), 0.16, at(0, 0, 0.4), DARK)
	for i = 0, 2 do
		local w = 1.96 - i * 0.18
		hull(
			b,
			at(0, 0.62 - i * 0.62, 0.5),
			{ { 0, w, 0.52 }, { 0.8, w, 0.52 }, { 1.12 - i * 0.12, w - 0.5, 0.36 } },
			if i == 1 then MID else W,
			8
		)
	end
end
S.intake = function(b: B) -- right chest: raked plate with a big vent
	hull(b, at(0, 0, 1), {
		{ 0, 2.06, 2.06 },
		{ 1.0, 2.1, 2.06, 0.02 },
		{ 2.0, 1.72, 1.66, -0.12, 0.04 },
		{ 2.36, 1.2, 1.2, -0.2, 0.06 },
	}, W, 8)
	vents(b, at(-0.14, 0.02, -1.36), 1.02, 0.8, 4)
	slab(b, V(0.8, 0.1, 0.05), at(-0.1, -0.74, -1.02) * rot(0.3, 0, 0), HAZ)
	slab(b, V(0.07, 1.4, 0.05), at(0.86, 0, -0.62) * rot(0, -0.9, 0), DARK)
end
S.flank = function(b: B) -- right abdomen
	hull(b, at(0, 0, 1), { { 0, 1.8, 1.9 }, { 1, 1.8, 1.9 }, { 1.7, 1.2, 1.3, -0.18, 0.12 } }, W, 7)
	slab(b, V(1.2, 0.07, 0.05), at(-0.1, 0.1, -0.52) * rot(0, -0.35, 0), DARK)
	drum(b, at(0.78, -0.35, 0.2) * XAX, 0.34, 0.4, DARK, 8)
end
-- The view the player lives with: a jump-pack with real depth instead of a wall of plates.
S.spine = function(b: B) -- upper centre: exhaust stack and reactor drum
	hull(b, at(0, 0, -1) * rot(0, pi, 0), { { 0, 2.04, 2.04 }, { 1.1, 1.9, 1.9 }, { 1.5, 1.5, 1.6 } }, MID, 7)
	drum(b, at(0, 0.05, 0.62), 0.62, 2.1, W, 12)
	for _, y in { -0.55, 0, 0.55 } do
		drum(b, at(0, y + 0.05, 0.62), 0.69, 0.16, DARK, 12)
	end
	for _, s in { -1, 1 } do
		b:tube(
			{ V(s * 0.8, -0.9, 0.3), V(s * 0.95, 0.2, 0.66), V(s * 0.7, 1.25, 0.5), V(s * 0.7, 1.75, 0.8) },
			0.2,
			8,
			DARK
		)
		drum(b, at(s * 0.7, 1.72, 0.78) * rot(0.45, 0, 0), 0.3, 0.42, W, 10, INK)
	end
	slab(b, V(0.5, 0.34, 0.08), at(0, 0.98, 1.0) * rot(-0.5, 0, 0), HAZ)
end
S.thruster = function(b: B) -- upper right: raked nacelle over a bell nozzle
	hull(b, at(0, 0, -1) * rot(0, pi, 0), { { 0, 2.04, 2.04 }, { 1, 1.96, 1.96 } }, MID, 7)
	hull(b, at(0.12, 1.15, 0.5) * rot(-pi / 2 + 0.2, 0, 0), {
		{ 0, 1.1, 0.9 },
		{ 0.5, 1.7, 1.6 },
		{ 1.7, 1.8, 1.9, 0, -0.1 },
		{ 2.5, 1.35, 1.4, 0, -0.1 },
	}, W, 7)
	b:lathe({
		Vector2.new(0.46, 0),
		Vector2.new(0.5, 0.3),
		Vector2.new(0.78, 0.95),
		Vector2.new(0.66, 0.95),
		Vector2.new(0.36, 0.3),
		Vector2.new(0, 0.3),
	}, 12, at(0.12, -1.2, 0.95) * rot(pi - 0.4, 0, 0), { DARK, MID, DARK, INK, INK, INK })
	slab(b, V(0.16, 1.5, 1.1), at(0.98, 0.62, 1.15) * rot(0.45, 0, -0.25), W, 0.4)
	slab(b, V(0.9, 0.1, 0.06), at(0.1, 0.45, 1.56) * rot(0.2, 0, 0), DARK)
	slab(b, V(0.9, 0.1, 0.06), at(0.1, 0.2, 1.6) * rot(0.2, 0, 0), DARK)
end
S.jet = function(b: B) -- the fire inside the nozzle, and two hot slots above it
	b:lathe(
		{ Vector2.new(0.6, 0.86), Vector2.new(0.34, 0.62), Vector2.new(0, 0.5) },
		12,
		at(0.12, -1.2, 0.95) * rot(pi - 0.4, 0, 0),
		W
	)
	slab(b, V(0.86, 0.09, 0.07), at(0.1, 0.33, 1.62) * rot(0.2, 0, 0), W)
end
S.stacktip = function(b: B) -- embers in the twin exhausts
	for _, s in { -1, 1 } do
		drum(b, at(s * 0.7, 1.9, 0.86) * rot(0.45, 0, 0), 0.2, 0.1, W, 10)
	end
end
S.lumbar = function(b: B) -- lower centre: ribbed waist
	hull(b, at(0, 0, -1) * rot(0, pi, 0), { { 0, 1.7, 2 }, { 1.3, 1.5, 1.9 } }, DARK, 7)
	for i, y in { 0.66, 0.1, -0.46 } do
		hull(b, at(0, y, 0) * rot(0, pi, 0), { { 0, 1.7, 0.46 }, { 0.6 - i * 0.08, 1.2, 0.34 } }, MID, 7)
	end
end
S.kidney = function(b: B) -- lower right: tucked side plate with a cooling grille
	hull(b, at(0, 0, -1) * rot(0, pi, 0), {
		{ 0, 1.8, 1.9 },
		{ 1, 1.8, 1.9, 0, 0 },
		{ 1.6, 1.2, 1.3, -0.12, 0.14 },
	}, W, 7)
	vents(b, at(0.12, 0.14, 0.62) * rot(0, pi, 0), 0.8, 0.7, 3)
end
S.rack = function(b: B) -- armour carried further back on heavy builds
	hull(b, at(0, 0, -1) * rot(0, pi, 0), { { 0, 1.96, 1.8 }, { 1.4, 1.9, 1.7 }, { 1.9, 1.5, 1.3 } }, W, 7)
	drum(b, at(0, 0.98, 0) * XAX, 0.3, 1.5, DARK, 8)
	slab(b, V(1.3, 0.14, 0.06), at(0, -0.3, 0.92), DARK)
	slab(b, V(1.3, 0.14, 0.06), at(0, 0.1, 0.93), HAZ)
end
S.pack = function(b: B) -- back plates, centre of the backpack
	hull(b, at(0, 0, -1) * rot(0, pi, 0), { { 0, 2.04, 2.04 }, { 1.2, 2, 2 }, { 2, 1.5, 1.6 } }, W, 7)
	vents(b, at(0, 0.2, 1.02) * rot(0, pi, 0), 1.1, 0.8, 4)
	slab(b, V(1.1, 0.12, 0.08), at(0, -0.5, 1.0), HAZ)
end
S.collar = function(b: B) -- low armour on the shoulders of the torso
	hull(b, at(0, -0.4, 1), { { 0, 2, 1.1 }, { 1, 2.02, 1.2 }, { 2, 1.7, 0.7, 0, -0.1 } }, W, 7)
	slab(b, V(1.2, 0.06, 0.8), at(0, 0.21, 0), MID)
	bolt(b, at(0.7, 0.2, 0.5), 0.12, 0.08, DARK)
	bolt(b, at(-0.7, 0.2, 0.5), 0.12, 0.08, DARK)
end
S.trap = function(b: B) -- torso side under the neck
	b:box(V(2, 1.9, 1.9), 0.22, nil, W)
	hull(b, at(0.1, 0.8, 0.9), { { 0, 1.5, 0.6 }, { 1.8, 1.5, 0.6 } }, MID, 7)
	vents(b, at(0, 1.12, 0) * rot(pi / 2, 0, 0), 0.9, 1.1, 4)
	slab(b, V(0.06, 1.2, 0.06), at(0.4, -0.1, -0.96), DARK)
end
S.skirt = function(b: B) -- hanging hip plate
	hull(b, at(0, 0.7, 0.2) * rot(0.22, 0, 0) * DOWN, { { 0, 1.7, 0.5 }, { 1.2, 2, 0.56 }, { 2.1, 1.3, 0.4 } }, W, 6)
	slab(b, V(1.3, 0.07, 0.05), at(0, 0.1, -0.1) * rot(0.22, 0, 0), DARK)
	b:box(V(1.5, 0.8, 1), 0.14, at(0, 0.5, 0.4), DARK)
end

S.crest = function(b: B) -- top-of-shoulder armour
	hull(
		b,
		at(-0.9, -0.3, 0) * OUT,
		{ { 0, 2, 0.9 }, { 0.7, 2.5, 1.5, 0, 0.1 }, { 1.6, 2.4, 1.3 }, { 2.1, 1.5, 0.5, 0, -0.2 } },
		W,
		5
	)
	hull(b, at(0.2, 0.36, 1), { { 0, 0.3, 0.3 }, { 0.5, 0.5, 0.9 }, { 1.8, 0.4, 0.5 }, { 2.3, 0.1, 0.1 } }, MID, 5)
end
-- Side plates on arms: bolted slabs.
S.guard = function(b: B)
	b:box(V(1.9, 1.9, 1.9), 0.3, nil, W)
	slab(b, V(1.3, 0.07, 0.05), at(0, 0.3, -0.96), DARK)
	slab(b, V(1.3, 0.07, 0.05), at(0, 0.3, 0.96), DARK)
	slab(b, V(0.05, 0.07, 1.3), at(0.96, 0.3, 0), DARK)
	slab(b, V(0.06, 0.5, 0.9), at(0.97, -0.35, 0), MID)
	slab(b, V(0.9, 0.5, 0.06), at(0, -0.35, -0.97), MID)
end

S.tread = function(b: B) -- one cell of track; neighbours join into a run
	for i = 0, 3 do
		b:box(V(1.66, 0.3, 0.44), 0.06, at(0, 0.86, -0.75 + i * 0.5), DARK)
		b:box(V(1.66, 0.3, 0.44), 0.06, at(0, -1.72, -0.75 + i * 0.5), DARK)
	end
	b:box(V(1.2, 2.2, 2.02), 0.05, at(-0.1, -0.42, 0), g(0.3))
	drum(b, at(0.5, -0.9, 0) * XAX, 0.72, 0.66, MID, 12)
	drum(b, at(0.5, 0.26, 0) * XAX, 0.4, 0.6, MID, 10)
	hull(b, at(0.1, 0.72, 1), { { 0, 1.9, 0.5 }, { 2, 1.9, 0.5 } }, W, 8)
	slab(b, V(0.08, 0.6, 1.94), at(1.02, 0.44, 0), W)
	slab(b, V(0.1, 0.14, 1.94), at(1.04, 0.2, 0), HAZ)
end
S.nose = function(b: B) -- rounded track end, forward
	for i = 0, 5 do
		local a = -pi / 2 + (i + 0.5) / 6 * pi
		b:box(
			V(1.66, 0.3, 0.72),
			0.06,
			at(0, -0.43 + math.sin(a) * 1.29, -math.cos(a) * 1.2) * rot(-a - pi / 2, 0, 0),
			DARK
		)
	end
	drum(b, at(0.4, -0.42, 0) * XAX, 0.9, 0.8, MID, 12)
end
S.wheel = function(b: B)
	b:lathe({
		Vector2.new(0, -0.6),
		Vector2.new(0.7, -0.6),
		Vector2.new(0.8, -0.72),
		Vector2.new(1.35, -0.72),
		Vector2.new(1.62, -0.45),
		Vector2.new(1.66, 0),
		Vector2.new(1.62, 0.45),
		Vector2.new(1.35, 0.72),
		Vector2.new(0.8, 0.72),
		Vector2.new(0.7, 0.45),
		Vector2.new(0, 0.55),
	}, 18, XAX, { DARK, DARK, INK, g(0.13), g(0.16), g(0.16), g(0.16), g(0.13), W, W, MID })
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		slab(b, V(1.36, 0.16, 0.34), rot(a, 0, 0) * at(0, 1.64, 0), g(0.08))
	end
	for i = 0, 4 do
		bolt(b, rot(i / 5 * 2 * pi, 0, 0) * at(0.5, 0.42, 0) * XAX, 0.1, 0.1, DARK)
	end
end
S.fork = function(b: B)
	b:box(V(0.9, 1.2, 1.4), 0.2, at(-0.5, 0.5, 0), DARK)
	hull(
		b,
		at(0.1, 1.2, 1.5),
		{ { 0, 1.7, 0.3, 0, -0.7 }, { 0.8, 1.8, 0.5 }, { 2.2, 1.8, 0.5 }, { 3, 1.6, 0.3, 0, -0.7 } },
		W,
		7
	)
end
S.hover = function(b: B)
	b:lathe({
		Vector2.new(0, 0.7),
		Vector2.new(0.8, 0.66),
		Vector2.new(1.3, 0.2),
		Vector2.new(1.36, -0.3),
		Vector2.new(1.1, -0.6),
		Vector2.new(0.9, -0.5),
		Vector2.new(0, -0.4),
	}, 14, nil, { W, W, W, DARK, DARK, INK, INK })
	slab(b, V(0.4, 0.5, 2.2), at(0, 0.6, 0.1), MID)
end
S.hoverglow = function(b: B)
	b:lathe({ Vector2.new(0.86, -0.5), Vector2.new(0.5, -0.72), Vector2.new(0, -0.78) }, 14, nil, W)
end
S.booster = function(b: B)
	hull(b, at(0, 0.15, -1) * rot(0, pi, 0), { { 0, 1.7, 1.8 }, { 1.2, 1.7, 1.8 }, { 1.7, 1.2, 1.2 } }, W, 6)
	b:lathe({
		Vector2.new(0.5, 0),
		Vector2.new(0.66, 0.5),
		Vector2.new(0.9, 1.1),
		Vector2.new(0.78, 1.1),
		Vector2.new(0.4, 0.4),
		Vector2.new(0, 0.4),
	}, 12, at(0, -0.1, 0.55) * rot(pi / 2 + 0.35, 0, 0), { DARK, MID, DARK, INK, INK, INK })
	slab(b, V(0.16, 1.5, 1.4), at(0.75, 0.7, 0.4) * rot(0.3, 0, -0.2), W, 0.5)
end

S.rail = function(b: B)
	hull(b, at(0, 0, 1.3), { { 0, 0.8, 1.1 }, { 0.5, 1.2, 1.5 }, { 2, 1.2, 1.4 }, { 2.7, 0.8, 0.9 } }, W, 6)
	for _, s in { -1, 1 } do
		b:box(V(0.5, 0.26, 4.6), 0.06, at(0, s * 0.36, -3.3), MID)
	end
	for i = 0, 3 do
		b:box(V(0.74, 1.1, 0.3), 0.08, at(0, 0, -1.7 - i * 1.1), DARK)
	end
	drum(b, at(0, 1.05, 0.2) * ZFW, 0.3, 1.5, DARK, 10)
	slab(b, V(0.14, 0.4, 0.2), at(0, 0.75, 0.2), DARK)
end
S.railglow = function(b: B)
	slab(b, V(0.26, 0.26, 4.4), at(0, 0, -3.2), W)
end
S.mortar = function(b: B)
	b:box(V(1.6, 1, 1.7), 0.2, at(0, -0.4, 0.1), W)
	local cf = at(0, 0.1, 0.2) * rot(0.62, 0, 0) * ZFW
	b:lathe({
		Vector2.new(0.6, -0.8),
		Vector2.new(0.86, -0.4),
		Vector2.new(0.76, 0.2),
		Vector2.new(0.76, 1.7),
		Vector2.new(0.96, 1.75),
		Vector2.new(0.96, 2.2),
		Vector2.new(0.7, 2.2),
		Vector2.new(0.64, 1.6),
		Vector2.new(0, 1.6),
	}, 14, cf, { DARK, DARK, W, W, MID, MID, INK, INK, INK })
	b:lathe({ Vector2.new(0.9, 0.7), Vector2.new(0.9, 0.95) }, 14, cf, HAZ)
	for _, s in { -1, 1 } do
		b:box(V(0.24, 1.2, 0.8), 0.08, at(s * 0.9, 0, 0), DARK)
	end
end
S.arc = function(b: B)
	b:box(V(1.5, 1.5, 1.4), 0.24, at(0, 0, 0.3), W)
	b:lathe({ Vector2.new(0.4, 0), Vector2.new(0.4, 1.7) }, 10, at(0, 0, -0.4) * ZFW, DARK)
	for i = 0, 3 do
		b:lathe(
			{ Vector2.new(0.4, -0.1), Vector2.new(0.86 - i * 0.12, 0), Vector2.new(0.4, 0.1) },
			14,
			at(0, 0, -0.65 - i * 0.36) * ZFW,
			HAZ
		)
	end
end
S.arcglow = function(b: B)
	b:lathe({
		Vector2.new(0, -0.5),
		Vector2.new(0.36, -0.36),
		Vector2.new(0.5, 0),
		Vector2.new(0.36, 0.36),
		Vector2.new(0, 0.5),
	}, 12, at(0, 0, -2.4), W)
end
S.timer = function(b: B)
	b:box(V(1.5, 1.5, 1.2), 0.2, at(0, 0, 0.1), W)
	drum(b, at(0, 0, -0.6) * ZFW, 0.6, 0.3, DARK, 16)
	slab(b, V(0.1, 0.45, 0.06), at(0, 0.18, -0.78), HAZ)
end
S.sensor = function(b: B)
	b:box(V(1.2, 0.8, 1.2), 0.2, at(0, -0.5, 0), W)
	b:lathe({ Vector2.new(0.12, 0), Vector2.new(0.12, 0.7) }, 6, at(0, -0.1, 0), DARK)
	b:lathe({
		Vector2.new(0.2, 0),
		Vector2.new(1, 0.5),
		Vector2.new(0.92, 0.55),
		Vector2.new(0.2, 0.2),
		Vector2.new(0, 0.2),
	}, 14, at(0, 0.6, 0) * rot(-0.7, 0, 0), { W, W, MID, DARK, DARK })
end

-- Colossus hull, drawn in 2-stud cells and scaled up.
S.bossplate = function(b: B)
	b:box(V(1.96, 1.96, 1.96), 0.2, nil, W)
	slab(b, V(1.4, 0.14, 2.04), at(0, 0.5, 0), DARK)
	slab(b, V(2.04, 0.14, 1.4), at(0, 0.5, 0), DARK)
end
S.bossgirder = function(b: B)
	b:box(V(1.5, 2, 1.5), 0.3, nil, W)
	b:box(V(1.7, 0.34, 1.7), 0.1, at(0, 0.6, 0), DARK)
end
S.bosscap = function(b: B) -- swept shoulder and crown plates
	hull(
		b,
		at(0, -0.1, 1.05),
		{ { 0, 1.9, 1.6 }, { 0.6, 2.2, 2 }, { 1.6, 2.2, 1.9 }, { 2.3, 1.6, 1.1, 0, -0.3 } },
		W,
		5
	)
	hull(b, at(0, 0.8, 0.9), { { 0, 0.3, 0.3 }, { 0.5, 0.5, 1.2 }, { 1.2, 0.4, 0.8 }, { 1.9, 0.1, 0.1 } }, MID, 5)
end
S.bosscannon = function(b: B)
	hull(b, at(0, 0, 1), { { 0, 1.8, 1.8 }, { 1.2, 1.9, 1.9 }, { 1.9, 1.5, 1.5 } }, W, 5)
	b:lathe({
		Vector2.new(0.75, 0),
		Vector2.new(0.62, 0.3),
		Vector2.new(0.62, 1.2),
		Vector2.new(0.84, 1.3),
		Vector2.new(0.84, 1.7),
		Vector2.new(0.55, 1.7),
		Vector2.new(0.5, 1.1),
		Vector2.new(0, 1.1),
	}, 14, at(0, 0, -0.8) * ZFW, { DARK, DARK, DARK, MID, MID, INK, INK, INK })
end
S.bossjoint = function(b: B)
	drum(b, XAX, 1.05, 2, g(0.3), 14)
	for i = -1, 1 do
		drum(b, at(i * 0.6, 0, 0) * XAX, 1.18, 0.22, HAZ, 14)
	end
end

S.bossring = function(b: B)
	for i = -1, 1, 2 do
		drum(b, at(i * 0.3, 0, 0) * XAX, 1.26, 0.26, W, 14, W)
	end
end

local MIRROR = {
	"intake",
	"flank",
	"crest",
	"guard",
	"tread",
	"nose",
	"wheel",
	"fork",
	"booster",
	"thruster",
	"kidney",
}

local flip: { [string]: boolean } = {}
for _, n in MIRROR do
	flip[n] = true
end
for name, draw in CabParts.Draw do
	S[name] = draw
end
for name, draw in HullParts do
	S[name] = draw
end
-- Painted machines (Kit/Craft); their light is baked by Craft.glaze.
local crafted: { [string]: boolean } = {}
for _, set in { Mecha, Foes } do
	for name, draw in set.Draw do
		S[name] = draw
		crafted[name] = true
	end
	for _, name in set.Mirror do
		flip[name] = true
	end
end

local function glows(name: string): boolean
	return string.find(name, "glow") ~= nil or string.find(name, "eye") ~= nil or name == "reactor"
end
-- Muddy boots, and how deep in shadow the bottom of a part is.
local GLAZE: { [string]: Craft.Glaze } = {
	foot = { low = 0.86, mud = 0.7 },
	footworks = { low = 0.9, mud = 0.8 },
	shin = { low = 0.84, mud = 0.5 },
}

-- One sculpt with its light baked in, which angle still counts as one surface, and how much it shines.
-- A name with an L at the end is the left-hand twin.
local function sculpt(name: string): (Mesh.Builder?, number, number, Enum.Material)
	local base = if S[name] == nil and string.sub(name, -1) == "L" then string.sub(name, 1, -2) else name
	local draw = S[base]
	if draw == nil then
		return nil, 0, 0, Enum.Material.SmoothPlastic
	end
	local b = Mesh.new()
	draw(b)
	local new = crafted[base] == true
	if not glows(base) then
		if new then
			Craft.glaze(b, GLAZE[base])
		else
			b:shade({ low = 0.8, high = 1.06, under = 0.72, grain = 0.05 })
		end
	end
	if base ~= name then
		for i, p in b.p do
			b.p[i] = V(-p.X, p.Y, p.Z)
		end
		for i = 1, #b.f, 3 do
			b.f[i + 1], b.f[i + 2] = b.f[i + 2], b.f[i + 1]
		end
	end
	local metal = string.sub(base, -5) == "works"
	local soft = string.sub(base, -4) == "soft"
	local shine = if glows(base) or soft then 0 elseif metal then 0.14 elseif new then 0.05 else 0.04
	return b, if new then 50 else 24, shine, Enum.Material.SmoothPlastic
end

local Parts = {}
Parts.Ready = false
Parts.sculpt = sculpt
local lib: { [string]: MeshPart } = {}

function Parts.get(name: string): MeshPart?
	return lib[name]
end
function Parts.has(name: string): boolean
	return S[name] ~= nil
end

-- Builds every template. Yields; call once from a task.
function Parts.build()
	if Parts.Ready then
		return
	end
	local jobs: { [string]: () -> MeshPart? } = {}
	local function job(name: string)
		jobs[name] = function(): MeshPart?
			local b, smooth, shine, material = sculpt(name)
			return if b
				then b:build({ smooth = smooth, name = name, material = material, reflectance = shine })
				else nil
		end
	end
	for name in S do
		job(name)
		if flip[name] then
			job(name .. "L")
		end
	end
	for k, v in Mesh.all(jobs) do
		lib[k] = v
	end
	Parts.Ready = true
end

return Parts
