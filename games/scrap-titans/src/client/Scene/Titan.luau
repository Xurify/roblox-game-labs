--!strict
-- The landmark: a dead titan slumped over the yard, one eye still flickering. Faces +Z, ground at y = 0.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Shapes = require(script.Parent.Shapes)

local Titan = {}
type B = Mesh.Builder
local V = Vector3.new
local at = CFrame.new
local rot = CFrame.Angles
local slab = Shapes.slab
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local RUST = rgb(134, 74, 58)
local DARK = rgb(66, 48, 62)
local STEEL = rgb(120, 104, 112)
local BONE = rgb(222, 206, 184)
local RED = rgb(200, 62, 46)
local REDDK = rgb(140, 44, 42)
local BLACK = rgb(34, 26, 36)

-- Frame along a segment: -Z runs from a to c.
local function along(a: Vector3, c: Vector3, t: number, up: Vector3?): CFrame
	return CFrame.lookAt(a:Lerp(c, t), a:Lerp(c, t) + (c - a), up or V(0, 0.2, 1))
end

local function bone(b: B, a: Vector3, c: Vector3, w0: number, w1: number, color: Color3)
	local len = (c - a).Magnitude
	local rings = {}
	local prof = {
		{ 0, 0.55 },
		{ 0.06, 0.95 },
		{ 0.16, 1 },
		{ 0.2, 0.62 },
		{ 0.5, 0.56 },
		{ 0.8, 0.62 },
		{ 0.84, 1 },
		{ 0.94, 0.95 },
		{ 1, 0.55 },
	}
	for _, p in prof do
		local w = (w0 + (w1 - w0) * p[1]) * p[2]
		table.insert(rings, Mesh.ring(along(a, c, p[1]), w, w, 10, 4))
	end
	b:loft(rings, { color, color, DARK, DARK, STEEL, DARK, DARK, color, color })
	for s = -1, 1, 2 do
		local f = along(a, c, 0.5)
		b:tube(
			{ f * V(s * w0 * 0.42, w0 * 0.1, len * 0.33), f * V(s * w0 * 0.46, w0 * 0.1, -len * 0.33) },
			w0 * 0.09,
			6,
			STEEL
		)
	end
end

-- Armour shell over part of a bone: chunky, chamfered, with panel lines and vents.
local function shell(
	b: B,
	a: Vector3,
	c: Vector3,
	t0: number,
	t1: number,
	w: number,
	h: number,
	color: Color3,
	up: Vector3?
)
	local f0, f1 = along(a, c, t0, up), along(a, c, t1, up)
	local function r(f: CFrame, k: number): { Vector3 }
		return Mesh.ring(f * at(0, h * 0.12, 0), w * k, h * k, 8, 3)
	end
	local fm = f0:Lerp(f1, 0.5)
	b:loft({ r(f0, 0.8), r(f0:Lerp(f1, 0.08), 1), r(fm, 1.04), r(f0:Lerp(f1, 0.9), 0.94), r(f1, 0.74) }, color)
	local len = (f1.Position - f0.Position).Magnitude
	for i = -1, 1 do
		slab(b, V(w * 0.5, 1, len * 0.09), fm * at(0, h * 0.64, i * len * 0.16), BLACK)
	end
	slab(b, V(w * 0.8, h * 0.3, len * 0.05), fm * at(0, h * 0.5, len * 0.32), BLACK)
end

local function knuckle(b: B, p: Vector3, r: number, axis: Vector3, w: number)
	local cf = CFrame.lookAt(p, p + axis, if math.abs(axis.Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis)
		* rot(math.pi / 2, 0, 0)
	b:lathe({
		Vector2.new(0, -w / 2 - r * 0.16),
		Vector2.new(r * 0.5, -w / 2 - r * 0.16),
		Vector2.new(r * 0.55, -w / 2),
		Vector2.new(r, -w / 2),
		Vector2.new(r, w / 2),
		Vector2.new(r * 0.55, w / 2),
		Vector2.new(r * 0.5, w / 2 + r * 0.16),
		Vector2.new(0, w / 2 + r * 0.16),
	}, 16, cf, { STEEL, STEEL, DARK, RUST, RUST, DARK, STEEL, STEEL })
end

local function finish(b: B, seed: number): B
	b:shade({ low = 0.62, high = 1.1, under = 0.55, grain = 0.06, seed = seed })
	b:paint(function(p, c)
		local n = math.noise(p.X * 0.06 + seed, p.Y * 0.045, p.Z * 0.06)
			+ math.noise(p.X * 0.2, p.Y * 0.1, p.Z * 0.2 + seed) * 0.5
		return if n > 0.1 then c:Lerp(rgb(108, 62, 54), math.clamp((n - 0.1) * 2, 0, 0.65)) else c
	end)
	return b
end

function Titan.torso(): B
	local b = Mesh.new()
	-- pelvis
	b:box(V(50, 22, 34), 5, at(0, 22, 0), RUST)
	b:box(V(26, 26, 40), 4, at(0, 20, 2), REDDK)
	for s = -1, 1, 2 do
		b:box(V(18, 26, 10), 3, at(s * 21, 22, 20) * rot(0.25, 0, s * 0.12), RED)
		knuckle(b, V(s * 27, 24, 6), 13, V(1, 0, 0), 12)
	end
	-- spine with vertebrae
	local spine = Mesh.curve({ V(0, 30, -4), V(-5, 66, -16), V(-14, 104, -12), V(-20, 138, 2), V(-24, 156, 22) }, 6)
	b:tube(spine, 4.6, 8, DARK)
	for i = 1, #spine - 1, 1 do
		local p, q = spine[i], spine[i + 1]
		local f = along(p, q, 0.5, V(0, 0, 1))
		b:box(V(15, 12, 4), 1.4, f, if i % 2 == 0 then STEEL else RUST)
		slab(b, V(4, 10, 3), f * at(0, -9, 0), STEEL, 0.5)
	end
	-- ribs, broken on one side
	for i = 0, 5 do
		local t = i / 5
		local c = V(-7 - t * 12, 78 + t * 54, -14 + t * 12)
		local w = 30 + math.sin(t * 2.6) * 12
		for s = -1, 1, 2 do
			local cut = if s > 0 and (i == 2 or i == 3) then 0.55 elseif s < 0 and i == 0 then 0.7 else 1
			local pts = {}
			for k = 0, 9 do
				local a = k / 9 * cut * 2.45
				table.insert(pts, c + V(s * math.sin(a) * w, -k * 1.1, (1 - math.cos(a)) * 21))
			end
			b:tube(pts, function(k: number): number
				return 3.3 - k * 1.3
			end, 7, if i % 2 == 0 then BONE else rgb(196, 176, 158))
		end
	end
	-- sternum and dead reactor
	b:box(V(16, 50, 8), 2.6, at(-13, 100, 29) * rot(0.12, 0, 0.08), REDDK)
	knuckle(b, V(-13, 104, 35), 9, V(0, 0.1, 1), 5)
	-- collar beam, one good pauldron, one stripped to the frame
	bone(b, V(-20, 140, 4), V(48, 148, 4), 22, 26, RUST)
	bone(b, V(-20, 140, 4), V(-76, 128, 10), 22, 22, RUST)
	knuckle(b, V(52, 146, 6), 17, V(1, 0.1, 0), 22)
	knuckle(b, V(-76, 126, 10), 15, V(1, -0.2, 0), 18)
	return finish(b, 1)
end

function Titan.shoulder(): B
	local b = Mesh.new()
	-- slab-sided box-art pauldron, tilted
	local cf = at(62, 158, 8) * rot(0, 0, -0.22)
	b:extrude({
		Vector2.new(-26, -16),
		Vector2.new(24, -22),
		Vector2.new(32, -6),
		Vector2.new(27, 15),
		Vector2.new(-14, 20),
		Vector2.new(-27, 8),
	}, 50, 3.4, cf, RED)
	b:extrude({
		Vector2.new(-15, -12),
		Vector2.new(18, -15),
		Vector2.new(23, -4),
		Vector2.new(20, 9),
		Vector2.new(-10, 13),
		Vector2.new(-17, 5),
	}, 54, 1.6, cf, BONE)
	for i = 0, 3 do
		slab(b, V(3.4, 17, 1.6), cf * at(-6 + i * 7, -1, 27) * rot(0, 0, 0.5), BLACK)
	end
	slab(b, V(5, 18, 46), cf * at(33, -4, 0), REDDK)
	-- chest plate hanging by one hinge
	local cp = at(12, 112, 42) * rot(0.18, 0.5, -0.24)
	b:extrude(
		{ Vector2.new(-14, -18), Vector2.new(10, -22), Vector2.new(17, 4), Vector2.new(13, 19), Vector2.new(-16, 17) },
		6,
		1.8,
		cp,
		RED
	)
	slab(b, V(18, 3, 7), cp * at(-1, 8, 0), BLACK)
	slab(b, V(18, 3, 7), cp * at(-1, 2, 0), BLACK)
	return finish(b, 4)
end

function Titan.arm(): B
	local b = Mesh.new()
	local s, e, h = V(58, 138, 8), V(92, 76, 40), V(78, 14, 84)
	bone(b, s, e, 24, 20, RUST)
	shell(b, s, e, 0.24, 0.8, 32, 28, REDDK, V(1, 0, 0.6))
	knuckle(b, e, 16, V(0.6, 0, -1), 22)
	bone(b, e, h, 20, 16, RUST)
	shell(b, e, h, 0.2, 0.86, 34, 32, RED, V(1, 0.3, 0.3))
	-- hand planted in the ground
	b:box(V(26, 12, 24), 3, at(78, 13, 88) * rot(0.3, 0.2, 0), DARK)
	for i = -1, 2 do
		local x = 70 + i * 8.4
		local p0, p1, p2 = V(x, 14, 98), V(x + 1, 13, 113), V(x + 1, -3, 121)
		bone(b, p0, p1, 7.4, 7, STEEL)
		bone(b, p1, p2, 7.4, 5, BONE)
	end
	bone(b, V(66, 14, 84), V(54, -2, 92), 8, 6, BONE)
	-- the other arm ends at a torn elbow with cables trailing
	local ls, le = V(-78, 122, 10), V(-100, 72, 24)
	bone(b, ls, le, 21, 15, RUST)
	shell(b, ls, le, 0.12, 0.6, 28, 26, BONE, V(-1, 0, 0.5))
	for i = 1, 6 do
		local a = i * 1.05
		b:tube(
			Mesh.curve({
				le + V(math.cos(a) * 4, 2, math.sin(a) * 4),
				le + V(math.cos(a) * 8, -14 - i * 2, math.sin(a) * 8),
				le + V(math.cos(a) * 6 + 2, -30 - (i * 7) % 24, math.sin(a) * 9),
			}, 4),
			1,
			5,
			if i % 3 == 0 then rgb(214, 150, 40) else BLACK
		)
	end
	return finish(b, 7)
end

function Titan.legs(): B
	local b = Mesh.new()
	local h, k, f = V(27, 24, 8), V(44, 78, 62), V(48, 12, 92)
	bone(b, h, k, 26, 22, RUST)
	shell(b, h, k, 0.22, 0.82, 34, 30, BONE, V(0, 1, -0.5))
	knuckle(b, k, 17, V(1, 0, 0), 26)
	b:box(V(24, 20, 12), 4, at(44, 84, 76) * rot(-0.35, 0, 0), RED)
	bone(b, k, f, 22, 18, RUST)
	shell(b, k, f, 0.16, 0.86, 34, 36, REDDK, V(0, 0, 1))
	b:box(V(34, 15, 58), 5, at(48, 7, 104), DARK)
	b:box(V(30, 13, 26), 4.4, at(48, 11, 118) * rot(0.18, 0, 0), RED)
	local h2, k2, f2 = V(-27, 22, 8), V(-70, 26, 72), V(-104, 12, 134)
	bone(b, h2, k2, 26, 22, RUST)
	shell(b, h2, k2, 0.2, 0.84, 34, 30, REDDK, V(0, 1, 0))
	knuckle(b, k2, 17, V(0.8, 0, 0.6), 26)
	bone(b, k2, f2, 22, 18, RUST)
	shell(b, k2, f2, 0.14, 0.8, 34, 30, BONE, V(0, 1, 0))
	b:box(V(32, 46, 18), 5, at(-108, 24, 142) * rot(0.24, 0.5, 0.2), DARK)
	b:box(V(28, 20, 14), 4, at(-109, 38, 150) * rot(0.24, 0.5, 0.2), RED)
	return finish(b, 11)
end

-- Head frame, shared with the eye so both sit in the same socket.
Titan.HeadCF = at(-32, 172, 38) * rot(0.36, -0.12, 0.2)

function Titan.head(): B
	local b = Mesh.new()
	local cf = Titan.HeadCF
	local function r(y: number, w: number, d: number, z: number): { Vector3 }
		return Mesh.ring(cf * at(0, y, z) * rot(math.pi / 2, 0, 0), w, d, 10, 3.4)
	end
	b:loft({
		r(-20, 20, 22, 6),
		r(-14, 32, 34, 3),
		r(-2, 38, 42, 0),
		r(8, 40, 44, -1),
		r(17, 34, 38, -2),
		r(23, 18, 24, -3),
	}, {
		REDDK,
		RED,
		RED,
		RED,
		BONE,
		BONE,
	})
	-- brow, visor trench, cheek guards, jaw vents, crest
	b:box(V(44, 7, 16), 2.4, cf * at(0, 9, 16) * rot(0.2, 0, 0), BONE)
	b:box(V(37, 9, 8), 1, cf * at(0, 1, 19), BLACK)
	for s = -1, 1, 2 do
		b:box(V(9, 24, 22), 3, cf * at(s * 19, -7, 11) * rot(0, 0, s * 0.12), RED)
		knuckle(b, cf * V(s * 21, 1, -3), 7, cf.RightVector, 6)
		slab(b, V(3, 34, 9), cf * at(s * 23, 20, -7) * rot(-0.3, 0, -s * 0.3), BONE, 0.25)
	end
	b:box(V(18, 13, 12), 3, cf * at(0, -15, 17), STEEL)
	for i = -2, 2 do
		slab(b, V(1.8, 9, 2), cf * at(i * 3.2, -15, 23), BLACK)
	end
	b:extrude(
		{ Vector2.new(-4, 0), Vector2.new(4, 0), Vector2.new(2.6, 16), Vector2.new(-2.6, 16) },
		30,
		1.2,
		cf * at(0, 20, -2) * rot(-0.15, 0, 0),
		RED
	)
	return finish(b, 14)
end

function Titan.eye(): B
	local b = Mesh.new()
	b:lathe(
		{ Vector2.new(4.6, 0), Vector2.new(4.2, 1.4), Vector2.new(2.4, 2.2), Vector2.new(0, 2.4) },
		16,
		Titan.HeadCF * at(-8.5, 1, 22.6) * rot(math.pi / 2, 0, 0),
		{ rgb(255, 120, 40), rgb(255, 170, 60), rgb(255, 230, 150), rgb(255, 250, 220) }
	)
	return b
end

-- The forearm it lost, lying in the yard with the palm up. About 90 long.
function Titan.lostArm(): B
	local b = Mesh.new()
	local a, c = V(0, 14, 44), V(0, 16, -14)
	bone(b, a, c, 18, 18, RUST)
	shell(b, a, c, 0.16, 0.86, 32, 28, RED, V(0, 1, 0))
	b:box(V(24, 11, 22), 3, at(0, 14, -24) * rot(0.15, 0, 0), DARK)
	for i = -1, 2 do
		local x = -4.2 + i * 8
		bone(b, V(x, 16, -34), V(x * 1.15, 25, -46), 7, 6.6, STEEL)
		bone(b, V(x * 1.15, 25, -46), V(x * 1.1, 38 - math.abs(i) * 3, -45), 7, 5, BONE)
	end
	bone(b, V(11, 14, -20), V(24, 22, -28), 8, 6, BONE)
	for i = 1, 5 do
		b:tube(
			Mesh.curve({ V(i * 2 - 6, 14, 44), V(i * 4 - 12, 8, 56), V(i * 7 - 20, 1, 62 + (i * 5) % 11) }, 4),
			1,
			5,
			if i % 2 == 0 then rgb(214, 150, 40) else BLACK
		)
	end
	return finish(b, 19)
end

return Titan
