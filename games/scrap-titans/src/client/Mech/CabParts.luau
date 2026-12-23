--!strict
-- Sculpted parts of the cockpit. The pod is what everyone sees from outside: an open tub with a roll hoop, in
-- pilot units (an avatar is about 5 of them tall), origin at the pilot's hips. The cab is what you see from the
-- seat, in studs from your eyes. Forward is -Z, as everywhere.
local Art = require(script.Parent.Parent.Art)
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
local MID = g(0.62)
local DARK = g(0.24)
local INK = g(0.09)
local HAZ = Color3.fromRGB(255, 190, 20)
local GUN = Color3.fromRGB(92, 98, 112)
local GUNLOW = Color3.fromRGB(58, 62, 74)
local BONE = Art.White
local BRASS = Color3.fromRGB(214, 160, 70)
local PAD = Color3.fromRGB(120, 60, 44)

local ZFW = rot(-pi / 2, 0, 0) -- lathe top faces -Z
local ZBK = rot(pi / 2, 0, 0) -- lathe top faces the pilot, +Z
local XAX = rot(0, 0, -pi / 2)

local function screw(b: B, cf: CFrame, r: number, color: Color3)
	b:lathe({ V2(r, 0), V2(r, r * 0.5), V2(r * 0.7, r * 0.8), V2(0, r * 0.8) }, 6, cf, color)
end

-- Black and yellow stripes on a flat strip, along X.
local function hazard(b: B, cf: CFrame, w: number, h: number, n: number)
	slab(b, V(w, h, 0.01), cf, HAZ)
	for i = 1, n do
		slab(b, V(w / n * 0.42, h * 1.02, 0.012), cf * at((i - 0.5) / n * w - w / 2, 0, 0.002) * rot(0, 0, -0.35), INK)
	end
end

local S: { [string]: (B) -> () } = {}

-- ---------------------------------------------------------------- the pod, from outside
S.pod = function(b: B)
	for _, s in { -1, 1 } do
		b:box(V(0.34, 1.7, 2.5), 0.12, at(s * 2.08, 0.12, -0.1) * rot(0, 0, -s * 0.06), W) -- side walls
		slab(b, V(0.06, 0.1, 1.9), at(s * 2.27, 0.5, -0.1), DARK)
		slab(b, V(0.05, 0.5, 0.7), at(s * 2.26, 0.02, 0.3), INK)
		screw(b, at(s * 2.25, 0.72, 0.85) * XAX * rot(if s > 0 then 0 else pi, 0, 0), 0.1, MID)
		screw(b, at(s * 2.25, 0.72, -1.05) * XAX * rot(if s > 0 then 0 else pi, 0, 0), 0.1, MID)
	end
	b:box(V(4.1, 1.5, 0.36), 0.12, at(0, 0, 1.12), W) -- rear wall
	slab(b, V(2.6, 0.5, 0.06), at(0, 0.02, 1.32), INK)
	for i = -2, 2 do
		slab(b, V(0.3, 0.42, 0.1), at(i * 0.5, 0.02, 1.33) * rot(0, 0.5, 0), MID)
	end
	-- the nose, with the instrument hood on it
	local rings = {}
	for i, r in
		{ { -1.2, 4.2, 1.6, 0.14 }, { -1.75, 4.1, 1.6, 0.14 }, { -2.3, 3.3, 1.2, 0.02 }, { -2.5, 2.7, 0.8, -0.06 } }
	do
		rings[i] = Mesh.ring(at(0, r[4], r[1]), r[2], r[3], 12, 6)
	end
	b:loft(rings, W, true, true)
	b:box(V(3.0, 0.3, 0.7), 0.1, at(0, 1.02, -1.3) * rot(0.25, 0, 0), DARK)
	hazard(b, at(0, -0.36, -2.5) * rot(0.2, pi, 0), 1.7, 0.16, 7)
	-- the seat: low, so the pilot's back shows
	b:box(V(1.4, 1.5, 0.3), 0.12, at(0, 0.44, 0.82) * rot(0.12, 0, 0), DARK)
	b:box(V(1.1, 1.1, 0.16), 0.07, at(0, 0.48, 0.64) * rot(0.12, 0, 0), PAD)
end
-- Rim, roll hoop and lamp housings: the second colour.
S.podhoop = function(b: B)
	local rim = Mesh.curve({
		V(-2.12, 1.0, 1.1),
		V(-2.14, 1.0, 0),
		V(-2.08, 1.02, -1.15),
		V(-1.5, 1.12, -1.62),
		V(0, 1.16, -1.74),
		V(1.5, 1.12, -1.62),
		V(2.08, 1.02, -1.15),
		V(2.14, 1.0, 0),
		V(2.12, 1.0, 1.1),
	}, 3)
	b:tube(rim, 0.15, 8, W)
	b:tube(
		Mesh.curve({
			V(-1.72, 0.7, 1.12),
			V(-1.66, 2.0, 1.2),
			V(-1.3, 3.35, 1.24),
			V(0, 3.86, 1.24),
			V(1.3, 3.35, 1.24),
			V(1.66, 2.0, 1.2),
			V(1.72, 0.7, 1.12),
		}, 4),
		0.13,
		8,
		W
	)
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0.2, 0), V2(0.2, 0.5), V2(0.24, 0.5), V2(0.24, 0.62), V2(0.2, 0.62) },
			8,
			at(s * 1.67, 1.0, 1.14),
			DARK
		)
		b:lathe(
			{ V2(0.3, 0), V2(0.44, 0.3), V2(0.44, 0.52), V2(0.36, 0.52), V2(0.34, 0.4), V2(0, 0.4) },
			12,
			at(s * 1.12, 0.12, -2.24) * ZFW,
			{ W, W, W, DARK, INK, INK }
		)
	end
end
S.podglow = function(b: B) -- two headlamps: the machine's eyes
	for _, s in { -1, 1 } do
		b:lathe({ V2(0.34, 0), V2(0.3, 0.12), V2(0, 0.18) }, 12, at(s * 1.12, 0.12, -2.62) * ZFW, W)
	end
end
S.podglass = function(b: B) -- a low clear windscreen
	local low: { Vector3 }, high: { Vector3 } = {}, {}
	for i = 0, 8 do
		local a = (i / 8 - 0.5) * 2.3
		low[i + 1] = V(math.sin(a) * 1.95, 1.12, -0.62 - math.cos(a) * 1.12)
		high[i + 1] = V(math.sin(a) * 1.62, 1.98, -0.42 - math.cos(a) * 0.92)
	end
	for side = 1, 2 do
		local r1: { number }, r2: { number } = {}, {}
		for i = 1, 9 do
			r1[i], r2[i] = b:vert(low[i], W), b:vert(high[i], W)
		end
		for i = 1, 8 do
			if side == 1 then
				b:quad(r1[i], r1[i + 1], r2[i + 1], r2[i])
			else
				b:quad(r1[i + 1], r1[i], r2[i], r2[i + 1])
			end
		end
	end
end
S.podstick = function(b: B) -- pivot at the foot
	b:lathe({ V2(0.2, 0), V2(0.12, 0.16), V2(0.08, 0.2), V2(0.08, 0.7) }, 8, nil, DARK)
	b:box(V(0.24, 0.5, 0.28), 0.08, at(0, 0.9, 0), INK)
end
-- What the back guns stand on: two struts that leave the pilot's back in view.
S.mast = function(b: B)
	for _, s in { -1, 1 } do
		b:tube({ V(s * 1.25, -2.6, 0.9), V(s * 1.42, -1.5, 0.85), V(s * 0.55, -0.5, 0.2) }, 0.13, 8, DARK)
		b:lathe({ V2(0.22, 0), V2(0.22, 0.24) }, 8, at(s * 1.41, -1.7, 0.86), HAZ)
	end
	b:box(V(1.3, 0.24, 0.5), 0.08, at(0, -0.62, 0.2), DARK)
end

S.podlever = function(b: B) -- hangs from its pivot
	b:lathe({ V2(0.16, 0), V2(0.16, -0.12), V2(0.07, -0.18), V2(0.07, -0.72) }, 8, nil, DARK)
	b:box(V(0.7, 0.2, 0.22), 0.08, at(0, -0.9, 0), Color3.fromRGB(226, 60, 44))
end

-- ---------------------------------------------------------------- the stand-in pilot
-- A moulded kit figure for players whose avatar is not here yet, or never comes. Same proportions as an avatar.
local SUIT = Color3.fromRGB(245, 132, 62)
S.pilothead = function(b: B)
	b:blob(V(1.26, 1.24, 1.3), 2, at(0, 0.04, 0.02), BONE)
	b:box(V(1.0, 0.42, 0.5), 0.14, at(0, -0.02, -0.46), INK)
	b:box(V(0.24, 0.1, 1.2), 0.04, at(0, 0.64, 0.04), HAZ)
	b:box(V(0.7, 0.24, 0.6), 0.08, at(0, -0.44, -0.3), DARK)
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0.24, 0), V2(0.24, 0.1), V2(0.16, 0.14), V2(0, 0.14) },
			12,
			at(s * 0.58, -0.04, 0.04) * rot(0, 0, -s * pi / 2),
			DARK
		)
	end
end
S.pilottorso = function(b: B)
	b:box(V(1.9, 1.6, 1.0), 0.18, nil, SUIT)
	for _, s in { -1, 1 } do
		slab(b, V(0.22, 1.62, 1.03), at(s * 0.5, 0, 0), DARK)
	end
	slab(b, V(0.5, 0.3, 0.06), at(0, 0.1, -0.52), BONE)
	b:box(V(1.0, 0.24, 0.8), 0.08, at(0, 0.78, 0), BONE)
	slab(b, V(0.9, 0.34, 0.05), at(0, 0.32, 0.52), HAZ)
end
S.pilothips = function(b: B)
	b:box(V(1.8, 0.4, 0.98), 0.1, nil, DARK)
end
S.pilotupper = function(b: B)
	b:box(V(0.86, 1.2, 0.86), 0.2, nil, SUIT)
	b:box(V(0.92, 0.14, 0.92), 0.04, at(0, 0.18, 0), BONE)
end
S.pilotlower = function(b: B)
	b:box(V(0.82, 1.06, 0.82), 0.18, nil, SUIT)
	b:box(V(0.94, 0.24, 0.94), 0.07, at(0, -0.4, 0), DARK)
end
S.pilothand = function(b: B)
	b:box(V(0.78, 0.4, 0.8), 0.16, nil, DARK)
end

-- ---------------------------------------------------------------- the cab, from the seat
-- The panel lies in its own frame: x along the dashboard, y up it, z towards your eyes.
local TILT = -0.5
local PANEL = at(0, -1.17, -1.86) * rot(TILT, 0, 0)
local function wing(s: number): CFrame
	return at(s * 1.3, -1.17, -1.86) * rot(0, -s * 0.55, 0) * rot(TILT, 0, 0) * at(s * 0.8, 0, 0)
end

S.cabdash = function(b: B)
	b:box(V(2.7, 1.0, 0.1), 0.03, PANEL * at(0, -0.03, -0.05), GUN)
	slab(b, V(1.7, 0.44, 0.02), PANEL * at(0, -0.1, 0.004), GUNLOW)
	for _, s in { -1, 1 } do
		local w = wing(s)
		b:box(V(1.7, 1.0, 0.1), 0.03, w * at(0, -0.03, -0.05), GUN)
		-- toggle switches with guards, a grille and a stencil block: the busy work of a real panel
		for i = 0, 3 do
			local p = w * at(s * (0.12 + i * 0.13), -0.08, 0)
			slab(b, V(0.08, 0.12, 0.012), p, INK)
			b:tube(
				{ (p * at(0, 0, 0)).Position, (p * at(0, if i % 2 == 0 then 0.035 else -0.035, 0.06)).Position },
				0.013,
				6,
				BONE
			)
		end
		for i = 0, 4 do
			slab(b, V(0.5, 0.018, 0.012), w * at(s * 0.32, -0.2 - i * 0.035, 0.002), INK)
		end
		hazard(b, w * at(s * 0.32, 0.04, 0.004), 0.5, 0.035, 9)
		for _, x in { -0.76, 0.76 } do
			screw(b, w * at(x, 0.36, 0) * ZBK, 0.022, BONE)
			screw(b, w * at(x, -0.3, 0) * ZBK, 0.022, BONE)
		end
		-- a rib over the seam between panel and wing
		local rib = at(s * 1.31, -1.17, -1.86) * rot(0, -s * 0.275, 0) * rot(TILT, 0, 0)
		b:box(V(0.07, 1.02, 0.07), 0.02, rib * at(0, 0, 0.01), HAZ)
	end
	-- a screw row and a stencilled strip between modules and gauges
	for _, x in { -1.2, -0.6, 0.6, 1.2 } do
		screw(b, PANEL * at(x, 0.42, 0) * ZBK, 0.022, BONE)
	end
end
-- The rolled lip on top of the dashboard: the yellow line your view stands on.
S.cabhood = function(b: B)
	local path = {
		V(-2.75, -0.74, -1.1),
		V(-2.1, -0.75, -1.66),
		V(-1.36, -0.76, -2.06),
		V(0, -0.76, -2.12),
		V(1.36, -0.76, -2.06),
		V(2.1, -0.75, -1.66),
		V(2.75, -0.74, -1.1),
	}
	b:tube(Mesh.curve(path, 4), 0.062, 8, W)
	for _, x in { -0.85, 0.85 } do
		b:lathe({ V2(0.05, 0), V2(0.05, 0.02), V2(0, 0.03) }, 8, at(x, -0.7, -2.08), INK)
	end
end
S.cabframe = function(b: B)
	for _, s in { -1, 1 } do
		local foot, head = V(s * 2.5, -0.8, -1.62), V(s * 1.95, 1.75, -1.55)
		Shapes.beam(b, foot, head, 0.17, GUN, 0.2)
		Shapes.beam(b, foot + V(-s * 0.1, 0, 0.02), head + V(-s * 0.1, 0, 0.02), 0.03, HAZ, 0.12)
		for i = 1, 4 do
			local p = foot:Lerp(head, i / 5)
			screw(b, at(p + V(0, 0, 0.1)) * ZBK, 0.018, BONE)
		end
		b:box(V(0.3, 0.2, 0.9), 0.07, at(s * 1.75, -1.42, -0.95) * rot(0.1, s * 0.2, 0), PAD) -- arm rests
	end
	b:tube(
		Mesh.curve(
			{ V(-2.0, 1.6, -1.55), V(-1.2, 1.58, -1.84), V(0, 1.58, -1.95), V(1.2, 1.58, -1.84), V(2.0, 1.6, -1.55) },
			4
		),
		0.07,
		8,
		GUN
	)
	b:box(V(0.34, 0.1, 0.12), 0.03, at(0, 1.52, -1.92), HAZ)
end
S.cabbezel = function(b: B) -- ring of a dial, radius 0.2, facing you
	b:lathe({ V2(0.2, 0), V2(0.215, 0.03), V2(0.2, 0.045), V2(0.182, 0.03), V2(0.18, 0) }, 24, ZBK, BONE)
end
S.cabneedle = function(b: B) -- pivot at the origin, pointing up the panel
	slab(b, V(0.026, 0.15, 0.012), at(0, 0.06, 0.03), W, 0.3)
	b:lathe({ V2(0.026, 0), V2(0.026, 0.04), V2(0, 0.046) }, 10, ZBK, INK)
end
S.cabslot = function(b: B) -- an empty socket: hazard frame, brass pins
	slab(b, V(0.44, 0.32, 0.014), at(0, 0, 0.004), INK)
	hazard(b, at(0, 0.15, 0.014), 0.46, 0.04, 8)
	hazard(b, at(0, -0.15, 0.014), 0.46, 0.04, 8)
	hazard(b, at(-0.22, 0, 0.014) * rot(0, 0, pi / 2), 0.3, 0.04, 5)
	hazard(b, at(0.22, 0, 0.014) * rot(0, 0, pi / 2), 0.3, 0.04, 5)
	for x = -1, 1 do
		for _, y in { -0.05, 0.05 } do
			b:lathe({ V2(0.02, 0), V2(0.02, 0.05), V2(0.01, 0.06), V2(0, 0.06) }, 8, at(x * 0.1, y, 0) * ZBK, BRASS)
		end
	end
end
S.cabslotglow = function(b: B)
	for _, y in { -0.185, 0.185 } do
		slab(b, V(0.52, 0.02, 0.02), at(0, y, 0.014), W)
	end
	for _, x in { -0.25, 0.25 } do
		slab(b, V(0.02, 0.37, 0.02), at(x, 0, 0.014), W)
	end
end
S.cabblank = function(b: B) -- a cover plate over a socket that is not in use yet
	b:box(V(0.46, 0.34, 0.03), 0.012, at(0, 0, 0.012), GUNLOW)
	for _, x in { -0.19, 0.19 } do
		for _, y in { -0.13, 0.13 } do
			screw(b, at(x, y, 0.026) * ZBK, 0.02, BONE)
		end
	end
	slab(b, V(0.26, 0.016, 0.01), at(0, 0, 0.028), INK)
end

-- Modules: a moulded block in the old owner's paint with the gun it stands for on its face.
local function brick(b: B)
	b:box(V(0.46, 0.34, 0.13), 0.035, at(0, 0, 0.075), W)
	for _, x in { -0.235, 0.235 } do
		slab(b, V(0.03, 0.16, 0.1), at(x, 0, 0.06), DARK)
	end
end
S.modrail = function(b: B)
	brick(b)
	b:box(V(0.4, 0.17, 0.06), 0.02, at(0, 0, 0.15), DARK)
	b:lathe({ V2(0.03, -0.27), V2(0.03, 0.27) }, 8, at(0, 0.12, 0.15) * XAX, DARK)
end
S.modrailglow = function(b: B)
	for i = -1, 1 do
		slab(b, V(0.075, 0.11, 0.02), at(i * 0.12, 0, 0.185), W)
	end
end
S.modarc = function(b: B)
	brick(b)
	for i = 0, 3 do
		b:lathe(
			{ V2(0.03, 0), V2(0.085 - i * 0.008, 0.012), V2(0.085 - i * 0.008, 0.03), V2(0.03, 0.042) },
			12,
			at(-0.16 + i * 0.062, 0, 0.19) * XAX,
			Color3.fromRGB(150, 84, 60)
		)
	end
	b:box(V(0.06, 0.2, 0.12), 0.02, at(-0.19, 0, 0.16), DARK)
end
S.modarcglow = function(b: B)
	b:blob(V(0.16, 0.16, 0.16), 2, at(0.14, 0, 0.2), W)
end
S.modmortar = function(b: B)
	brick(b)
	b:lathe(
		{ V2(0.15, 0), V2(0.15, 0.12), V2(0.17, 0.12), V2(0.17, 0.17), V2(0.12, 0.17), V2(0.11, 0.06), V2(0, 0.06) },
		16,
		at(0, 0, 0.1) * ZBK,
		{ W, W, W, W, INK, INK, INK }
	)
end
S.modmortarglow = function(b: B)
	b:lathe({ V2(0.1, 0), V2(0.08, 0.03), V2(0, 0.045) }, 16, at(0, 0, 0.17) * ZBK, W)
end
S.modblaster = function(b: B)
	brick(b)
	for _, x in { -0.1, 0.1 } do
		b:lathe({
			V2(0.07, 0),
			V2(0.07, 0.09),
			V2(0.08, 0.09),
			V2(0.08, 0.12),
			V2(0.052, 0.12),
			V2(0.05, 0.05),
			V2(0, 0.05),
		}, 12, at(x, 0, 0.12) * ZBK, { MID, MID, MID, MID, INK, INK, INK })
	end
end
S.modblasterglow = function(b: B)
	for _, x in { -0.1, 0.1 } do
		b:lathe({ V2(0.046, 0), V2(0.04, 0.02), V2(0, 0.03) }, 12, at(x, 0, 0.18) * ZBK, W)
	end
end

S.cabstick = function(b: B) -- pivot at the foot
	b:lathe(
		{ V2(0.11, 0), V2(0.1, 0.05), V2(0.05, 0.1), V2(0.03, 0.14), V2(0.03, 0.4) },
		10,
		nil,
		{ INK, INK, DARK, GUN, GUN }
	)
	b:box(V(0.105, 0.27, 0.125), 0.035, at(0, 0.5, 0.01) * rot(0.12, 0, 0), INK)
	b:box(V(0.13, 0.05, 0.16), 0.02, at(0, 0.655, -0.012) * rot(0.12, 0, 0), GUN)
	b:lathe({ V2(0.024, 0), V2(0.024, 0.02), V2(0, 0.026) }, 8, at(0.02, 0.68, 0.01), HAZ)
end
S.cablever = function(b: B) -- the one that bolts things on
	b:lathe({ V2(0.09, -0.05), V2(0.09, 0.05) }, 12, XAX, INK)
	Shapes.beam(b, V(0, 0, 0), V(0, 0.42, 0), 0.05, GUN, 0.03)
	b:lathe({ V2(0.045, -0.15), V2(0.05, -0.13), V2(0.05, 0.13), V2(0.045, 0.15) }, 10, at(0, 0.44, 0) * XAX, HAZ)
	for _, x in { -0.08, 0, 0.08 } do
		b:lathe({ V2(0.052, -0.018), V2(0.052, 0.018) }, 10, at(x, 0.44, 0) * XAX, INK)
	end
end
S.cabthrottle = function(b: B)
	b:lathe({ V2(0.08, -0.05), V2(0.08, 0.05) }, 12, XAX, INK)
	Shapes.beam(b, V(0, 0, 0), V(0, 0.24, 0), 0.045, GUN, 0.03)
	b:box(V(0.13, 0.1, 0.1), 0.035, at(0, 0.28, 0), BONE)
end
S.cabdome = function(b: B)
	b:lathe({ V2(0.085, 0), V2(0.085, 0.02), V2(0.07, 0.025) }, 14, nil, INK)
end
S.cabdomeglow = function(b: B)
	b:lathe({ V2(0.066, 0.02), V2(0.064, 0.06), V2(0.045, 0.095), V2(0, 0.11) }, 14, nil, W)
end
S.cabnut = function(b: B) -- hangs from its string by the hole
	local cf = at(0, -0.055, 0) * ZBK
	b:lathe(
		{ V2(0.032, -0.022), V2(0.062, -0.022), V2(0.062, 0.022), V2(0.032, 0.022), V2(0.032, -0.022) },
		6,
		cf,
		BRASS
	)
end

-- Cracks in the windscreen: jagged lines out of one point. Not in the middle, so they never cover the aim.
local function crack(seed: number): (B) -> ()
	return function(b: B)
		local r = Random.new(seed)
		for i = 1, 7 do
			local a = i / 7 * 2 * pi + r:NextNumber(-0.3, 0.3)
			local p = Vector3.zero
			for _ = 1, r:NextInteger(2, 4) do
				a += r:NextNumber(-0.5, 0.5)
				local q = p + V(math.cos(a), math.sin(a), 0) * r:NextNumber(0.06, 0.17)
				Shapes.beam(b, p, q, 0.009, W, 0.004)
				if r:NextNumber() < 0.5 then
					local c = a + (if r:NextNumber() < 0.5 then 0.9 else -0.9)
					Shapes.beam(b, q, q + V(math.cos(c), math.sin(c), 0) * r:NextNumber(0.04, 0.1), 0.006, W, 0.004)
				end
				p = q
			end
		end
		b:lathe({ V2(0.03, 0), V2(0, 0.004) }, 7, ZBK, W)
	end
end
S.cabcrackglow1 = crack(3)
S.cabcrackglow2 = crack(11)
S.cabcrackglow3 = crack(24)

-- Where things sit in the cab, for the code that moves them.
return {
	Draw = S,
	Panel = PANEL,
	Slots = {
		shoulderL = wing(-1) * at(0.42, 0.22, 0),
		armL = PANEL * at(-0.98, 0.22, 0),
		back = PANEL * at(0, 0.26, 0),
		armR = PANEL * at(0.98, 0.22, 0),
		shoulderR = wing(1) * at(-0.42, 0.22, 0),
	} :: { [string]: CFrame },
	StickL = at(-1.05, -1.42, -1.42),
	StickR = at(1.05, -1.42, -1.42),
	Lever = at(-1.76, -1.0, -1.4),
	Throttle = at(1.8, -0.98, -1.4),
	Chest = at(0, -1.2, -0.78),
	Hook = at(0.98, 1.5, -1.84),
	String = 0.36,
	Cracks = {
		at(-1.4, 0.78, -1.86) * rot(0, 0.3, 0),
		at(1.5, 0.3, -1.8) * rot(0, -0.3, 0.8),
		at(-0.72, 1.15, -1.9) * rot(0, 0, 2),
	} :: { CFrame },
}
