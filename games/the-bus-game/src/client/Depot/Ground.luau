--!strict
--!native
--[[ Ground: what lies and grows on the stones of the yard, and what one sees over its houses. In the frame of the yard: y = 0 is
the ground.
  Ground.lay(b)      two rows of worn slabs from the gate to the buses, flagstones before Lou's door, pebbles
  Ground.grow(b)     grass along the foot of the walls, ivy, fallen leaves under the trees
  Ground.wet(b)      the dark stones round the puddles
  Ground.water(b)    the puddles
  Ground.far(b)      two rows of hills, the far one paler
Everything flat has a height of its own, so that no two faces share a plane: lines 0.07, wet 0.035, water 0.06, slabs 0.1. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Green = require(Client.Road.Hill.Green)
local Leaf = require(Client.Kit.Leaf)
local Mesh = require(Client.Kit.Mesh)
local DepotPlan = require(ReplicatedStorage.Shared.DepotPlan)

local Ground = {}
type B = Mesh.Builder
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local c = Color3.fromRGB

local SLAB, WORN = c(198, 172, 158), c(166, 138, 132)
local GRASS, SUNNY, DEEP = c(122, 138, 76), c(172, 160, 92), c(78, 104, 70)
local DAMP, SKY, EDGE = c(118, 95, 104), c(236, 190, 172), c(138, 132, 164)

local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

-- a stone that lies a finger high: a top, and four sides that lean outwards
local function slab(b: B, at: CFrame, w: number, l: number, col: Color3)
	local up, low = {}, {}
	for k, q in { { -1, -1 }, { -1, 1 }, { 1, 1 }, { 1, -1 } } do
		up[k] = b:vert(at * v3(q[1] * w / 2, 0.1, q[2] * l / 2), col)
		low[k] = b:vert(at * v3(q[1] * (w / 2 + 0.07), -0.05, q[2] * (l / 2 + 0.07)), tone(col, 0.7))
	end
	b:quad(up[1], up[2], up[3], up[4])
	for k = 1, 4 do
		local n = k % 4 + 1
		b:quad(up[k], low[k], low[n], up[n])
	end
end

-- the way of the wheels: in through the gate, round in front of the others, and to each place
Ground.WAYS = {
	{ v3(-64, 0, 2), v3(-55, 0, -1), v3(-44, 0, -10), v3(-30, 0, -20), v3(-14, 0, -20), v3(-5, 0, -8) },
	{ v3(-8, 0, -22), v3(8, 0, -22.5), v3(22, 0, -18), v3(31, 0, -7) },
}
Ground.GAUGE = 4.4 -- half of what lies between the wheels
Ground.PUDDLES = { v3(26, 0, -31), v3(-29, 0, -34.5), v3(44, 0, -14) }
local SIZE = { v3(6.4, 0, 3), v3(4.2, 0, 2.2), v3(3.4, 0, 2.1) }

function Ground.lay(b: B)
	local laid: { Vector3 } = {}
	-- where two ways meet the first one keeps the place: one stone on the other would flicker
	local function free(p: Vector3): boolean
		for _, q in laid do
			if (q - p).Magnitude < 2.3 then
				return false
			end
		end
		return true
	end
	for n, way in Ground.WAYS do
		local path = Mesh.curve(way, 12)
		for _, side in { -1, 1 } do
			local since, i = 0, 0
			local last: Vector3? = nil
			for k = 1, #path - 1 do
				local along = (path[k + 1] - path[k]).Unit
				local p = path[k] + v3(-along.Z, 0, along.X) * side * Ground.GAUGE
				local from = last or p
				since = (p - from).Magnitude
				last = from
				if since >= 2.5 then
					i += 1
					last = p
					-- here and there one is missing: that is where the grass gets through
					local mid = (from + p) / 2
					if (i * 5 + n + side) % 9 ~= 0 and free(mid) then
						table.insert(laid, mid)
						local r = noise(i * 1.3, n * 4.1, side)
						slab(
							b,
							CFrame.lookAt(mid, p) * ang(0, r * 0.06, 0),
							1.7 + r * 0.4,
							since - 0.24,
							SLAB:Lerp(WORN, math.clamp(0.5 + r * 1.4, 0, 1))
						)
					end
				end
			end
		end
	end
	-- flagstones before Lou's door, laid by somebody who had time
	local f = cf(0, -DepotPlan.GROUND, 0) * DepotPlan.ORIGIN:ToObjectSpace(DepotPlan.LOU) * ang(0, pi, 0)
	for row = 0, 1 do
		local x = -10.4 + row * 0.9
		local i = 0
		while x < 9 do
			i += 1
			local w = 3.1 + noise(i * 2.3, row * 3.7, 5) * 1.6
			slab(
				b,
				f * cf(x + w / 2, 0, 2.3 + row * 2.7),
				w - 0.24,
				2.46,
				-- warmer in the middle, where the light comes out of the door
				tone(SLAB:Lerp(c(255, 214, 150), 0.4 * math.exp(-(((x + w / 2) / 3.4) ^ 2))), 0.98 + (i % 3) * 0.03)
			)
			x += w
		end
	end
	local rng = Random.new(5)
	for _ = 1, 12 do
		local s = rng:NextNumber(0.3, 0.75)
		local x, z = rng:NextNumber(-60, 40), DepotPlan.Z0 + rng:NextNumber(3, 5.4)
		b:blob(
			v3(s * 1.3, s * 0.7, s),
			1,
			cf(x, s * 0.15, z) * ang(0, rng:NextNumber(0, 6), 0),
			tone(WORN, rng:NextNumber(0.86, 1.14))
		)
	end
end

local function tuft(b: B, at: Vector3, tall: number, rng: Random)
	for i = 1, 6 do
		local a = i * 1.05 + rng:NextNumber(-0.3, 0.3)
		local out = v3(cos(a), 0, sin(a))
		local wide = v3(-out.Z, 0, out.X) * 0.13
		local h = tall * rng:NextNumber(0.7, 1.1)
		local foot = at + out * 0.14
		local bend, tip = foot + out * h * 0.18 + v3(0, h * 0.6, 0), foot + out * h * 0.5 + v3(0, h, 0)
		local x, y = b:vert(foot - wide, DEEP), b:vert(foot + wide, DEEP)
		local p, q = b:vert(bend - wide * 0.8, GRASS), b:vert(bend + wide * 0.8, GRASS)
		local t = b:vert(tip, SUNNY)
		b:quad(x, y, q, p)
		b:quad(y, x, p, q)
		b:tri(p, q, t)
		b:tri(q, p, t)
	end
end

-- a bank of grass from a to b along a wall; `into` looks into the yard
local function bank(b: B, from: Vector3, to: Vector3, into: Vector3, seed: number, rng: Random)
	local long = (to - from).Magnitude
	local n = math.max(3, math.floor(long / 1.9))
	local rows: { { number } } = {}
	for i = 0, n do
		local t = i / n
		local ends = math.min(1, math.min(t, 1 - t) * long / 3)
		local k = noise(t * long * 0.16, seed, 2)
		local wide = (1.5 + k * 1.7 + noise(t * long * 0.5, seed, 8) * 0.8) * ends + 0.5
		local p = from:Lerp(to, t)
		rows[i + 1] = {
			b:vert(p + v3(0, 0.62 * ends + 0.1, 0), DEEP),
			b:vert(p + into * wide * 0.5 + v3(0, 0.36 * ends + 0.05, 0), GRASS),
			b:vert(p + into * wide + v3(0, -0.04, 0), SUNNY:Lerp(GRASS, 0.35)),
		}
		if i % 3 == 1 and ends == 1 then
			tuft(b, p + into * (wide * 0.45) + v3(0, 0.2, 0), 1.1 + k, rng)
		end
	end
	-- the winding depends on the side, so that it always looks up
	local up = (to - from):Cross(into).Y < 0
	for i = 1, n do
		for k = 1, 2 do
			local p, q, r, s = rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]
			if up then
				b:quad(p, q, r, s)
			else
				b:quad(p, s, r, q)
			end
		end
	end
end

function Ground.grow(b: B)
	local X, Z0, Z1 = DepotPlan.X - 0.7, DepotPlan.Z0 + 0.7, DepotPlan.Z1 - 0.7
	local rng = Random.new(11)
	bank(b, v3(-X, 0, Z0), v3(X, 0, Z0), v3(0, 0, 1), 1, rng)
	bank(b, v3(-X, 0, Z1), v3(X, 0, Z1), v3(0, 0, -1), 2, rng)
	bank(b, v3(-X, 0, Z0), v3(-X, 0, -12), v3(1, 0, 0), 3, rng)
	bank(b, v3(-X, 0, 16), v3(-X, 0, Z1), v3(1, 0, 0), 4, rng)
	bank(b, v3(X, 0, -9), v3(X, 0, Z1), v3(-1, 0, 0), 5, rng)
	-- at the foot of every lamp, in the rings of the trees, and where a slab is missing
	for _, q in DepotPlan.LAMPS do
		for i = 1, 3 do
			tuft(b, q + v3(cos(i * 2.1) * 1.1, 0, sin(i * 2.1) * 1.1), 0.9, rng)
		end
	end
	for _, q in DepotPlan.TREES do
		b:lathe(
			{ Vector2.new(2.62, 0.62), Vector2.new(1.6, 0.86), Vector2.new(0, 0.98) },
			14,
			cf(q),
			{ GRASS, GRASS, DEEP }
		)
		for i = 1, 5 do
			tuft(b, q + v3(cos(i * 1.3) * 1.9, 0.7, sin(i * 1.3) * 1.9), 0.9, rng)
		end
	end
	-- ivy up the wall, wider the higher it gets, and a little over the top
	for n, q in { { v3(-36, 0, Z0), 0 }, { v3(X, 0, 20), -pi / 2 } } do
		local place = cf(q[1] :: Vector3) * ang(0, q[2] :: number, 0)
		for i = 0, 15 do
			local up = (i / 15) ^ 0.8
			local x = noise(i * 2.7, n * 3.1, 1) * 4 * up + (i % 5 - 2) * 1.25 * up
			local at = place * v3(x, 0.5 + up * 5.3, 0.25 + (if i > 12 then -0.7 else 0))
			local start = #b.p + 1
			b:blob(
				v3(2, 1.7, 1) * (1 + noise(i, n, 9) * 0.5),
				1,
				cf(at) * place.Rotation,
				tone(DEEP, 1 + noise(i, n, 7) * 0.3)
			)
			Leaf.paint(b, start, at, 1)
		end
	end
	-- what fell from the trees, most of it close by
	for _, q in DepotPlan.TREES do
		for _ = 1, 40 do
			local a, r = rng:NextNumber(0, 2 * pi), 3.8 + rng:NextNumber() ^ 2 * 9
			local s = rng:NextNumber(0.2, 0.36)
			local pose = cf(q + v3(cos(a) * r, 0.14, sin(a) * r)) * ang(0, rng:NextNumber(0, 6), 0)
			local col = tone(Green.LEAVES[2], rng:NextNumber(0.82, 1.06))
			local ids = {}
			for k, p in { v3(0, 0, -s), v3(-s * 0.6, 0.05, 0), v3(0, 0, s), v3(s * 0.6, 0.05, 0) } do
				ids[k] = b:vert(pose * p, if k == 1 then tone(col, 0.86) else col)
			end
			b:quad(ids[1], ids[2], ids[3], ids[4])
		end
	end
end

-- an uneven round patch at height y, `grow` larger than the puddle
local function patch(b: B, i: number, y: number, grow: number, middle: Color3, rim: Color3)
	local at, size = Ground.PUDDLES[i], SIZE[i]
	local mid = b:vert(at + v3(0, y, 0), middle)
	local inner, outer = {}, {}
	for k = 0, 27 do
		local a = k / 28 * 2 * pi
		local r = 1 + noise(cos(a) * 1.3 + i * 5, sin(a) * 1.3, 4) * 0.5
		local p = v3(cos(a) * (size.X * r + grow), y, sin(a) * (size.Z * r + grow))
		inner[k + 1] = b:vert(at + v3(p.X * 0.72, y, p.Z * 0.72), middle:Lerp(rim, 0.25))
		outer[k + 1] = b:vert(at + p, if p.Z < 0 then rim else rim:Lerp(middle, 0.5))
	end
	for k = 1, 28 do
		local n = k % 28 + 1
		b:tri(mid, inner[n], inner[k])
		b:quad(inner[k], inner[n], outer[n], outer[k])
	end
end
function Ground.wet(b: B)
	for i in Ground.PUDDLES do
		patch(b, i, 0.035, 0.75, DAMP, DAMP)
	end
end
function Ground.water(b: B)
	for i in Ground.PUDDLES do
		patch(b, i, 0.06, 0, SKY, EDGE)
	end
end

function Ground.far(b: B)
	for n, o in
		{
			{ r = 330, low = 46, high = 40, foot = c(206, 154, 148), top = c(214, 164, 150) },
			{ r = 215, low = 18, high = 34, foot = c(146, 118, 128), top = c(166, 138, 124) },
		}
	do
		local rows: { { number } } = {}
		local sides = 72
		for i = 0, sides do
			local a = i / sides * 2 * pi
			local x, z = cos(a), sin(a)
			local h = o.low
				+ o.high * (0.5 + noise(x * 1.7 + n * 9, z * 1.7, 5) + noise(x * 4.3, z * 4.3 + n, 2) * 0.35)
			rows[i + 1] = {}
			for k, q in { { 0, 0 }, { 0.6, 0.1 }, { 1, 0.3 } } do
				rows[i + 1][k] = b:vert(
					v3(x * o.r * (1 + q[2]), -4 + (h + 4) * q[1], z * o.r * (1 + q[2])),
					o.foot:Lerp(o.top, (k - 1) / 2)
				)
			end
		end
		for i = 1, sides do
			for k = 1, 2 do
				b:quad(rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1])
			end
		end
	end
end

return Ground
