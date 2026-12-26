--!strict
--!native
-- Green: what grows and stands beside the road on the hill. Trees, dry stone walls, fences, hills with cottages on them.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Homes = require(Kit.Homes)
local Ground = require(game:GetService("ReplicatedStorage").Shared.Sim.Ground)
local Leaf = require(script.Parent.Parent.Parent.Kit.Leaf)
local Tree = require(script.Parent.Parent.Parent.Kit.Tree)

local Green = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp, noise = math.pi, math.cos, math.sin, math.clamp, math.noise
local tone = Homes.tone
local WHITE = Color3.new(1, 1, 1)
type B = Carve.Builder

Green.GRASS = c(156, 186, 80)
Green.STRAW = c(214, 200, 94)
Green.LAWN = c(Ground.LAWN[1], Ground.LAWN[2], Ground.LAWN[3])
local GRASS, STRAW = Green.GRASS, Green.STRAW
local BARK = c(146, 106, 94)
local STONE = c(204, 180, 160)
Green.LEAVES = { c(226, 138, 52), c(238, 184, 70), c(204, 84, 56), c(138, 170, 68) }

-- single leaves that stand out of a crown, so that its edge is never a smooth ball. at: a place on it, out: away from it
function Green.sprig(b: B, at: Vector3, out: Vector3, long: number, col: Color3, rng: Random)
	local pose = CFrame.lookAt(at, at + out)
		* ang(rng:NextNumber(-0.9, 0.9), rng:NextNumber(-0.9, 0.9), rng:NextNumber(0, 6))
	local w = long * 0.3
	local a, d = b:vert(pose.Position, tone(col, 0.9)), b:vert(pose * v3(0, w * 0.3, -long), tone(col, 1.07))
	local e, f = b:vert(pose * v3(w, 0, -long * 0.45), col), b:vert(pose * v3(-w, 0, -long * 0.45), tone(col, 0.97))
	b:tri(a, e, d)
	b:tri(a, d, f)
	b:tri(a, d, e)
	b:tri(a, f, d)
end

-- one leaf that lies on a crown; its tip stands off a little. up: away from the crown, along: where it points
function Green.leaf(b: B, at: Vector3, up: Vector3, along: Vector3, long: number, col: Color3)
	local pose = CFrame.lookAt(at, at + along, up)
	local ids = {}
	for i, q in
		{ v3(0, 0, long * 0.4), v3(long * 0.3, 0.05, 0), v3(0, 0.24 * long, -long * 0.6), v3(-long * 0.3, 0.05, 0) }
	do
		ids[i] = b:vert(pose * q, col)
	end
	b:quad(ids[1], ids[2], ids[3], ids[4])
	b:quad(ids[4], ids[3], ids[2], ids[1])
end

function Green.tree(seed: number, col: Color3, apples: boolean): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local bend = rng:NextNumber(0.7, 1.3) * (if seed % 2 == 0 then 1 else -1)
	Tree.trunk(
		b,
		Mesh.curve({ v3(0, -1, 0), v3(-bend * 0.3, 2.6, 0.2), v3(bend * 0.5, 6, 0.1), v3(bend, 9, 0) }, 3),
		function(t)
			return 0.86 - t * 0.42
		end,
		9,
		BARK,
		{ seed = seed }
	)
	for _, s in { -1, 1 } do
		Tree.limb(
			b,
			Mesh.curve({ v3(bend * 0.5, 5.2, 0), v3(bend + s * 1.5, 6.9, 0.3 * s), v3(bend + s * 3, 8.8, 0.8 * s) }, 2),
			0.42,
			0.22,
			BARK
		)
	end
	-- one large lump, four round it: enough for an uneven edge
	local k = rng:NextNumber(0, 1)
	Tree.crown(b, {
		{ at = v3(bend, 12, 0), size = v3(8.6, 7.6, 8.2) },
		{ at = v3(bend - 3.5, 9.8, 1 - k), size = v3(6.4, 5.2, 6.2), col = tone(col, 0.97) },
		{ at = v3(bend + 3.4, 10.4, k - 1), size = v3(6.6, 5.6, 6), col = tone(col, 1.03) },
		{ at = v3(bend + 0.6 - k, 9.8, 3.2), size = v3(5.6, 4.6, 4.8) },
		{ at = v3(bend - 0.4 + k, 10.2, -3.2), size = v3(5.8, 5, 4.8) },
	}, { col = col, seed = seed, leaf = 1.15 })
	if apples then
		for i = 1, 16 do
			local a, y = i * 2.4, rng:NextNumber(-0.7, 0.4)
			local f = math.sqrt(1 - y * y)
			b:blob(Vector3.one * 0.95, 1, cf(bend + cos(a) * f * 6, 10.8 + y * 4, sin(a) * f * 5), c(214, 52, 44))
		end
	end
	return b
end

function Green.poplar(seed: number, col: Color3): B
	local b = Mesh.new()
	Tree.trunk(b, { v3(0, -1, 0), v3(0.05, 0.6, 0), v3(0.15, 2.4, 0), v3(0, 5, 0), v3(0, 9, 0) }, function(t)
		return 0.78 - t * 0.2
	end, 8, BARK, { seed = seed, roots = 4, foot = 1.1 })
	-- a flame, not a pile: tall lumps that lean against each other
	local s = seed * 1.7
	local lumps: { Tree.Lump } =
		{ { at = v3(0, 13.5, 0), size = v3(6, 18.5, 6) }, { at = v3(0.2, 23.4, 0), size = v3(3.7, 12, 3.7) } }
	for i = 0, 6 do
		local a, up = i * 2.4 + s, i / 6
		local r = 1.9 - up * 0.9
		table.insert(lumps, {
			at = v3(cos(a) * r, 7.4 + up * 13.6, sin(a) * r),
			size = v3(4.1 - up * 1.1, 8.4 - up * 1.4, 4.1 - up * 1.1),
			col = tone(col, 0.97 + (i % 3) * 0.03),
		})
	end
	Tree.crown(b, lumps, { col = col, seed = seed, leaf = 1.05 })
	return b
end

function Green.bush(seed: number, col: Color3, dots: Color3?): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local lumps: { Tree.Lump } = {}
	for i = -1, 1 do
		table.insert(lumps, {
			at = v3(i * 1.9, 1 + (1 - math.abs(i)) * 0.5, rng:NextNumber(-0.4, 0.4)),
			size = v3(3.4, 3.1 - math.abs(i + 0.3) * 0.5, 3),
		})
	end
	Tree.crown(b, lumps, { col = col, seed = seed, leaf = 0.72 })
	if dots then
		for _ = 1, 18 do
			local x = rng:NextNumber(-3.2, 3.2)
			local z = (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(0.9, 1.5)
			b:blob(Vector3.one * 0.5, 1, cf(x, rng:NextNumber(0.9, 2.5), z), dots)
		end
	end
	return b
end

-- What lies and grows between the houses, 26 x 24 studs, its middle at 0: grass in clumps, flowers in drifts, fallen leaves
function Green.field(seed: number, flowers: { Color3 }): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local green = { tone(GRASS, 0.8), tone(GRASS, 1.12), tone(STRAW, 0.95), c(124, 146, 66) }
	for n = 1, 13 do
		local x, z = rng:NextNumber(-12, 12), rng:NextNumber(-11, 11)
		local col = green[n % 4 + 1]
		for _ = 1, 9 do
			local a, r = rng:NextNumber(0, pi * 2), rng:NextNumber(0, 0.9)
			local at = v3(x + cos(a) * r, 0, z + sin(a) * r)
			local lean = v3(cos(a), 0, sin(a)) * rng:NextNumber(0.2, 0.7)
			local h = rng:NextNumber(0.8, 1.9)
			local side = v3(-sin(a), 0, cos(a)) * 0.13
			local p, q = b:vert(at - side, tone(col, 0.6)), b:vert(at + side, tone(col, 0.6))
			local tip = b:vert(at + lean + v3(0, h, 0), tone(col, 1.2))
			b:tri(p, q, tip)
			b:tri(q, p, tip)
		end
	end
	Green.nook(b, cf(rng:NextNumber(-9, 9), 0.05, rng:NextNumber(-8, 8)), seed + 20)
	-- a drift of flowers
	local dx, dz = rng:NextNumber(-6, 6), rng:NextNumber(-6, 6)
	for i = 1, 26 do
		local x, z =
			dx + rng:NextNumber(-1, 1) * rng:NextNumber(0, 7), dz + rng:NextNumber(-1, 1) * rng:NextNumber(0, 7)
		local h, col = rng:NextNumber(0.7, 1.6), flowers[i % #flowers + 1]
		local stem = b:vert(v3(x, h, z), tone(col, 0.7))
		local r = rng:NextNumber(0.26, 0.4)
		for k = 0, 4 do
			local a, e = k / 5 * pi * 2, (k + 0.8) / 5 * pi * 2
			local p = b:vert(v3(x + cos(a) * r, h + 0.14, z + sin(a) * r), col)
			local q = b:vert(v3(x + cos(e) * r, h + 0.14, z + sin(e) * r), col)
			b:tri(stem, q, p)
			b:tri(stem, p, q)
		end
		local s0, s1 = b:vert(v3(x - 0.05, 0, z), tone(GRASS, 0.6)), b:vert(v3(x + 0.05, 0, z), tone(GRASS, 0.6))
		b:tri(s0, s1, stem)
		b:tri(s1, s0, stem)
	end
	return b
end

-- leaves the wind has swept to the kerb, 16 long; x = 0 is the edge of the road, they lie towards its middle
function Green.leaves(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 1, 46 do
		local x = -(rng:NextNumber() ^ 2.2) * 7
		local z = rng:NextNumber(-8, 8)
		local col = Green.LEAVES[i % 3 + 1]
		local s = rng:NextNumber(0.24, 0.46)
		local pose = cf(x, 0.05 + rng:NextNumber(0, 0.1), z)
			* ang(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6), rng:NextNumber(-0.25, 0.25))
		local a, d = b:vert(pose * v3(0, 0, -s), tone(col, 0.8)), b:vert(pose * v3(0, 0, s), tone(col, 1.1))
		local e, f = b:vert(pose * v3(s * 0.62, 0.04, 0), col), b:vert(pose * v3(-s * 0.62, 0.04, 0), tone(col, 0.9))
		b:tri(a, d, e)
		b:tri(a, f, d)
	end
	return b
end

-- a dry stone wall, 12 long
function Green.wall(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local y = -0.9
	for row = 0, 3 do
		local h = 0.86 - row * 0.05
		local z = -6 - rng:NextNumber(0, 0.7)
		while z < 5.7 do
			local w = math.min(rng:NextNumber(1, 2.1), 6.1 - z)
			b:box(
				v3(1.5 - row * 0.14, h, w - 0.06),
				0.16,
				cf(rng:NextNumber(-0.08, 0.08), y + h / 2, z + w / 2) * ang(0, 0, rng:NextNumber(-0.04, 0.04)),
				tone(STONE, rng:NextNumber(0.7, 1.05))
			)
			z += w
		end
		y += h - 0.03
	end
	for i = 0, 10 do
		b:box(
			v3(1.35, 0.95, 0.86),
			0.22,
			cf(0, y + 0.32, -5.4 + i * 1.08) * ang(rng:NextNumber(-0.24, 0.24), 0, 0),
			tone(STONE, rng:NextNumber(0.78, 1.1))
		)
	end
	-- moss, and grass at its foot
	for _ = 1, 5 do
		b:blob(v3(0.9, 0.3, 1.5), 1, cf(rng:NextNumber(-0.4, 0.4), y + 0.76, rng:NextNumber(-5, 5)), c(134, 152, 66))
	end
	b:shade({ low = 0.66, high = 1.06, grain = 0.05, tint = c(110, 74, 110) })
	return b
end

function Green.fence(seed: number, col: Color3): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 0, 8 do
		local h = 3 + rng:NextNumber(-0.18, 0.18)
		local at = cf(0, h / 2 - 0.3, -5.3 + i * 1.33)
			* ang(0, 0, rng:NextNumber(-0.05, 0.05))
			* ang(rng:NextNumber(-0.05, 0.05), 0, 0)
		b:box(v3(0.26, h, 0.86), 0.08, at, tone(col, rng:NextNumber(0.86, 1.05)))
		b:lathe({ v2(0.5, 0), v2(0, 0.55) }, 4, at * cf(0, h / 2, 0) * ang(0, pi / 4, 0), tone(col, 0.98))
	end
	for _, y in { 0.7, 1.9 } do
		b:box(v3(0.24, 0.36, 12), 0.06, cf(0.24, y, 0), tone(col, 0.82))
	end
	b:shade({ low = 0.7, high = 1.05 })
	return b
end

-- grass and flowers, a tuft two studs wide
function Green.tuft(seed: number, flowers: { Color3 }): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 1, 24 do
		local a, r = i * 2.4, rng:NextNumber(0.1, 1.7)
		local p = v3(cos(a) * r, -0.3, sin(a) * r)
		local h = rng:NextNumber(0.9, 2.1)
		local out = v3(cos(a) * 0.5, h, sin(a) * 0.5)
		local side = v3(-sin(a), 0, cos(a)) * 0.17
		local col = tone(if i % 3 == 0 then STRAW else GRASS, rng:NextNumber(0.72, 1.1))
		local q, w, e = b:vert(p - side, tone(col, 0.6)), b:vert(p + side, tone(col, 0.6)), b:vert(p + out, col)
		b:tri(q, w, e)
		b:tri(w, q, e)
		if i % 2 == 0 and #flowers > 0 then
			local at = cf(p + out + v3(0, 0.05, 0)) * ang(0.5 * cos(a), 0, 0.5 * sin(a))
			b:lathe({ v2(0, 0.02), v2(0.27, 0.1), v2(0, 0.08) }, 6, at, flowers[i % #flowers + 1])
			b:blob(Vector3.one * 0.17, 0, at * cf(0, 0.1, 0), c(250, 214, 110))
		end
	end
	return b
end

-- a corner where nobody mows: stones with moss, a fern, mushrooms, one tall flower. About 3 studs wide
function Green.nook(b: B, at: CFrame, seed: number)
	local rng = Random.new(seed)
	for i = 1, 3 do
		local a, s = i * 2.1 + seed, 1.5 - i * 0.32
		local p = v3(cos(a) * (i - 1) * 0.75, s * 0.2, sin(a) * (i - 1) * 0.8)
		b:blob(
			v3(s * 1.2, s * 0.85, s),
			1,
			at * cf(p) * ang(0, a, 0),
			tone(STONE, 0.84 + i * 0.06),
			Mesh.rough(0.1, 1.5, seed + i)
		)
		if i < 3 then
			b:blob(v3(s * 0.9, s * 0.3, s * 0.76), 1, at * cf(p + v3(0, s * 0.35, 0)) * ang(0, a, 0), c(128, 150, 70))
		end
	end
	for i = 0, 6 do
		local a = i / 7 * pi * 2 + seed
		local out, side = v3(cos(a), 0, sin(a)), v3(-sin(a), 0, cos(a))
		local long, last = rng:NextNumber(1.3, 1.9), nil :: { number }?
		for k = 0, 3 do
			local t = k / 3
			local mid = v3(-0.9, 0.1, 0.8) + out * long * t + v3(0, sin(t * 2.3) * 0.95, 0)
			local wide = side * 0.3 * (1 - t) ^ 0.7 * (0.5 + t)
			local col = tone(c(112, 146, 72), 0.72 + t * 0.42)
			local pair = { b:vert(at * (mid - wide), col), b:vert(at * (mid + wide), col) }
			if last then
				b:quad(last[1], last[2], pair[2], pair[1])
				b:quad(last[2], last[1], pair[1], pair[2])
			end
			last = pair
		end
	end
	for i = 0, 2 do
		local tall = 0.4 + i * 0.16
		local p = at * cf(0.95 + i * 0.34, 0, 0.5 - (i % 2) * 0.42) * ang(0.08 * (i - 1), 0, 0.1)
		b:lathe({ v2(0.1, -0.2), v2(0.08, tall) }, 5, p, c(250, 236, 212))
		b:lathe(
			{ v2(0.1, tall - 0.04), v2(0.34, tall), v2(0.24, tall + 0.18), v2(0, tall + 0.28) },
			7,
			p,
			c(206, 104, 74)
		)
	end
end

local BLOOMS = {
	{ c(226, 82, 62), c(250, 236, 214) },
	{ c(250, 190, 70), c(196, 120, 170) },
	{ c(250, 236, 214), c(236, 150, 90) },
}
-- 24 studs of the edge of the valley in one piece: wall, grass, flowers. x = 0 is the middle of the wall
function Green.verge(seed: number, open: boolean): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	if not open then
		b:add(Green.wall(seed), cf(0, 0, -6))
		b:add(Green.wall(seed + 7), cf(0, 0, 6) * ang(0, pi, 0))
	else
		-- a gate stands open on a path down into the valley
		for _, s in { -1, 1 } do
			b:add(Green.wall(seed + s), cf(0, 0, s * 9.6) * ang(0, if s > 0 then pi else 0, 0), nil)
			b:box(v3(1.1, 5, 1.1), 0.12, cf(0, 2, s * 3.4), c(150, 104, 80))
			b:blob(Vector3.one * 1.5, 1, cf(0, 4.8, s * 3.4), c(222, 190, 150))
		end
		for i = 0, 4 do
			b:box(v3(5.6, 0.34, 0.24), 0.05, cf(-2.9, 0.8 + i * 0.72, -3.2) * ang(0, 0.16, 0), c(178, 124, 88))
		end
		b:box(v3(6, 0.34, 0.2), 0.05, cf(-2.9, 2.2, -3.1) * ang(0, 0.16, 0.5), c(178, 124, 88))
		for i = 0, 7 do
			b:box(
				v3(2.3, 0.4, 1.8),
				0.14,
				cf(1.6 - i * 2.4, -0.2 - math.max(0, i - 2) * 0.3, rng:NextNumber(-0.6, 0.6))
					* ang(0, rng:NextNumber(-0.4, 0.4), 0),
				tone(STONE, rng:NextNumber(0.8, 1.05))
			)
		end
	end
	-- in two places, and nothing between them
	Green.nook(b, cf(2, 0.1, -7.4) * ang(0, seed, 0), seed)
	Green.nook(b, cf(-2.5, 0, 6.6) * ang(0, seed * 2, 0), seed + 5)
	for i = 1, 11 do
		local z = -11 + i * 2 + rng:NextNumber(-0.8, 0.8)
		local x = if i % 3 == 0 then -rng:NextNumber(2, 9) else rng:NextNumber(1.2, 2.7)
		if not open or math.abs(z) > 3.6 then
			b:add(
				Green.tuft(seed * 20 + i, if i % 2 == 0 then BLOOMS[(seed + i) % 3 + 1] else {}),
				cf(x, 0.2 + math.min(0, x + 3) * 0.1, z) * ang(0, i, 0) * cf(0, 0, 0)
			)
		end
	end
	return b
end
-- the same length on the side of the houses: fence, wall or hedge with grass behind it
function Green.border(seed: number, kind: string): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for _, s in { -1, 1 } do
		if kind == "wall" then
			b:add(Green.wall(seed + s), cf(0, -0.5, s * 6))
		elseif kind == "hedge" then
			local lumps: { Tree.Lump } = {}
			for i = 0, 3 do
				local z = s * 6 - 4.6 + i * 3.05
				lumps[i + 1] = { at = v3(0, 1.2 + (i % 2) * 0.25, z), size = v3(2.9, 4.2, 4) }
			end
			Tree.crown(b, lumps, { col = c(126, 146, 70), seed = seed, leaf = 0.95 })
		else
			b:add(Green.fence(seed + s, if kind == "white" then c(250, 236, 208) else c(196, 134, 92)), cf(0, 0, s * 6))
		end
	end
	Green.nook(b, cf(2.4, -0.4, -5) * ang(0, seed, 0), seed + 2)
	Green.nook(b, cf(2.2, -0.4, 8.6) * ang(0, seed * 2, 0), seed + 9)
	for i = 1, 8 do
		b:add(
			Green.tuft(seed * 30 + i, if i % 2 == 0 then BLOOMS[(seed + i) % 3 + 1] else {}),
			cf(rng:NextNumber(1.2, 3), -0.4, -12 + i * 2.9) * ang(0, i, 0)
		)
	end
	return b
end

function Green.sheep(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local wool, face = c(252, 240, 220), c(92, 66, 74)
	b:blob(v3(3, 2.6, 4), 2, cf(0, 2.4, 0), tone(wool, 0.9))
	for i = 1, 20 do
		local a, y = i * 2.4, 1 - i / 20 * 1.7
		local f = math.sqrt(1 - math.min(1, y * y))
		b:blob(
			Vector3.one * rng:NextNumber(1, 1.4),
			1,
			cf(cos(a) * f * 1.35, 2.4 + y * 1.1, sin(a) * f * 1.8),
			tone(wool, 0.92 + y * 0.1)
		)
	end
	local up = if seed % 2 == 0 then 0 else -1.5 -- some of them eat
	b:blob(v3(1.3, 1.5, 1.7), 2, cf(0, 3.2 + up, -2.5), face)
	b:blob(v3(1.4, 0.9, 1.2), 1, cf(0, 4 + up, -2.1), wool)
	for _, s in { -1, 1 } do
		b:blob(v3(1.1, 0.4, 0.6), 1, cf(s * 0.95, 3.4 + up, -2.2) * ang(0, 0, -s * 0.4), face)
		for _, z in { -1.1, 1.1 } do
			b:tube({ v3(s * 0.8, 1.6, z), v3(s * 0.85, -0.2, z) }, 0.26, 5, face)
		end
	end
	return b
end

-- a small house far away. Five shapes, so that one tells them apart before one sees a colour: a gable, a tall one under a tent
-- roof, a long low farm, one with a wing, one with a round tower. haze: how much of the evening air lies before it, 0 to 1
local WALLS = { c(244, 218, 178), c(232, 176, 140), c(206, 208, 190), c(240, 200, 118), c(220, 170, 176) }
local ROOFS = { c(178, 80, 62), c(120, 78, 112), c(206, 112, 62), c(86, 104, 134) }
Green.HAZE = c(216, 184, 202)
local function gable(
	b: B,
	at: CFrame,
	w: number,
	h: number,
	d: number,
	up: number,
	k: number,
	wall: Color3,
	roof: Color3
)
	b:box(v3(w, h + 6 * k, d), 0.03, at * cf(0, h / 2 - 3 * k, 0), wall)
	local over = 1.1 * k
	local z = d / 2 + over
	for _, s in { -1, 1 } do
		local p, m, q = v3(s * (w / 2 + over), h - 0.7 * k, 0), v3(s * w * 0.24, h + up * 0.42, 0), v3(0, h + up, 0)
		for _, r in { { p, m, 0.86 }, { m, q, 1.08 } } :: { { any } } do
			local e, f = r[1] :: Vector3, r[2] :: Vector3
			local col = tone(roof, r[3])
			local out = at:VectorToWorldSpace(v3(s, 1, 0))
			for _, y in { 0, -0.5 * k } do
				Carve.face(
					b,
					b:vert(at * (e + v3(0, y, z)), tone(col, 0.88)),
					b:vert(at * (e + v3(0, y, -z)), tone(col, 0.88)),
					b:vert(at * (f + v3(0, y, -z)), tone(col, 1.08)),
					b:vert(at * (f + v3(0, y, z)), tone(col, 1.08)),
					if y == 0 then out else -out
				)
			end
			Carve.face(
				b,
				b:vert(at * (e + v3(0, 0, z)), tone(col, 0.8)),
				b:vert(at * (f + v3(0, 0, z)), tone(col, 0.8)),
				b:vert(at * (f + v3(0, -0.5 * k, z)), tone(col, 0.8)),
				b:vert(at * (e + v3(0, -0.5 * k, z)), tone(col, 0.8)),
				at.LookVector * -1
			)
		end
		Carve.tri(
			b,
			b:vert(at * v3(-w / 2, h, s * d / 2), wall),
			b:vert(at * v3(w / 2, h, s * d / 2), wall),
			b:vert(at * v3(0, h + up * 0.86, s * d / 2), tone(wall, 1.08)),
			at:VectorToWorldSpace(v3(0, 0, s))
		)
	end
end
function Green.cottage(b: B, g: B, at: CFrame, k: number, seed: number, haze: number?)
	local from = #b.p + 1
	local shape = (seed * 2 + seed // 5) % 5
	local wall, roof = WALLS[seed % 5 + 1], ROOFS[(seed * 3) % 4 + 1]
	local w = ({ 8, 6.4, 13, 8.4, 8 })[shape + 1] * k
	local h = ({ 7.5, 13, 5, 7, 8 })[shape + 1] * (0.94 + seed % 3 * 0.08) * k
	local d = ({ 7, 6.4, 6.4, 6, 7 })[shape + 1] * k
	local up = ({ 6, 8.4, 4.6, 5.6, 7.4 })[shape + 1] * k
	local function chimney(x: number, z: number, y: number)
		b:box(v3(1.3 * k, up, 1.3 * k), 0.03, at * cf(x, y, z), c(176, 104, 84))
		b:box(v3(1.7 * k, 0.5 * k, 1.7 * k), 0.03, at * cf(x, y + up / 2, z), c(206, 134, 108))
	end
	local function pane(p: CFrame, wide: number, high: number, lit: boolean)
		b:box(v3(wide + 0.7, high + 0.7, 0.2) * k, 0.02, p, c(250, 236, 208))
		if lit then
			g:box(v3(wide, high, 0.34) * k, 0.02, p, WHITE)
		else
			b:box(v3(wide, high, 0.34) * k, 0.02, p, c(84, 88, 128))
		end
	end
	if shape == 1 then
		b:box(v3(w, h + 6 * k, d), 0.03, at * cf(0, h / 2 - 3 * k, 0), wall)
		b:lathe(
			{ v2(w * 0.86, -0.6 * k), v2(w * 0.5, up * 0.36), v2(0, up) },
			4,
			at * cf(0, h, 0) * ang(0, pi / 4, 0),
			{ tone(roof, 0.84), roof, tone(roof, 1.14) }
		)
		b:box(v3(w + 0.5 * k, 0.5 * k, d + 0.5 * k), 0.03, at * cf(0, h * 0.52, 0), tone(roof, 0.9))
	else
		gable(b, at, w, h, d, up, k, wall, roof)
		if shape == 3 then
			gable(
				b,
				at * cf(-w * 0.2, 0, d * 0.62),
				w * 0.5,
				h * 0.82,
				d * 0.7,
				up * 0.8,
				k * 0.8,
				tone(wall, 1.06),
				roof
			)
		elseif shape == 4 then
			local p = at * cf(w * 0.52, 0, d * 0.32)
			b:lathe({ v2(2.3, -6) * k, v2(2.3, 11) * k, v2(0, 11) * k }, 8, p, tone(wall, 0.96))
			b:lathe(
				{ v2(3.1, 10.6) * k, v2(1.7, 14) * k, v2(0, 19) * k },
				8,
				p,
				{ tone(roof, 0.84), roof, tone(roof, 1.14) }
			)
		elseif shape == 2 then
			-- a lean-to at one end, and a second chimney
			b:box(v3(4.4, 9, 5) * k, 0.03, at * cf(w / 2 + 1.8 * k, -1.2 * k, 0), tone(wall, 0.86))
			b:box(v3(5.4, 0.5, 6.2) * k, 0.03, at * cf(w / 2 + 2 * k, 3.5 * k, 0) * ang(0, 0, -0.3), tone(roof, 0.9))
			chimney(-w * 0.36, 0, h + up * 0.5)
		end
	end
	if shape ~= 1 then
		chimney(w * 0.26, -d * 0.2, h + up * 0.62)
	end
	local front = if shape == 3 then d * 0.97 else d / 2
	local door = if shape == 3 then -w * 0.2 elseif shape == 1 then 0 else -w * 0.24
	b:box(v3(1.9, 3.8, 0.3) * k, 0.02, at * cf(door, 1.9 * k, front), tone(roof, 0.8))
	b:box(v3(2.6, 0.5, 1.2) * k, 0.02, at * cf(door, 0.1 * k, front + 0.3 * k), c(196, 178, 170))
	pane(
		at * cf(w * (if shape == 1 then 0 else 0.22), h * (if shape == 1 then 0.74 else 0.52), d / 2 + 0.03),
		1.8,
		2,
		seed % 3 ~= 0
	)
	pane(
		at * cf(if shape == 3 then door else 0, h + (if shape == 1 then -h * 0.62 + 1.6 * k else 1 * k), front + 0.03),
		if shape == 1 then 1.2 else 1.5,
		1.6,
		(seed + 1) % 3 ~= 0
	)
	if haze then
		for i = from, #b.p do
			b.c[i] = b.c[i]:Lerp(Green.HAZE, haze)
		end
	end
end

-- A round green hill with fields on it: the hill with its houses, what shines at night, and its trees. The hill and its houses wear
-- the painted meadow (Weave.meadow), laid along the slope. The trees are a mesh of their own because of their leaves. Every house stands on a level garden cut into the
-- slope: they used to stand on puffed steps and looked as if they were sliding down
export type Knoll = { rx: number, rz: number, h: number, seed: number, homes: number, trees: number, kind: string? }
local MEADOW = { c(152, 178, 82), c(172, 186, 88), c(134, 170, 80), c(196, 188, 94), c(160, 182, 86), c(140, 172, 92) }
local HEDGE = c(92, 112, 58)
local YARD, SOFT = 11, 15 -- how far the garden is level, and how far it takes to become slope again
function Green.knoll(o: Knoll): (B, B, B)
	local b, g, wood = Mesh.new(), Mesh.new(), Mesh.new()
	local rng = Random.new(o.seed)
	local function round(x: number, z: number): number
		local r = math.sqrt((x / o.rx) ^ 2 + (z / o.rz) ^ 2)
		if r >= 1 then
			return -3
		end
		local k = (cos(r * pi) + 1) / 2
		k = k * 0.7 + (1 - r * r) * 0.3
		return k * o.h * (1 + noise(x * 0.012 + o.seed, z * 0.012, 2) * 0.22) - 2.4 * (1 - k)
	end
	local taken: { Vector3 } = {}
	local yards: { Vector3 } = {}
	local function spot(near: number, far: number, gap: number): Vector3?
		for _ = 1, 40 do
			local a, r = rng:NextNumber(0, pi * 2), rng:NextNumber(near, far)
			local x, z = cos(a) * r * o.rx, sin(a) * r * o.rz
			local free = true
			for _, t in taken do
				free = free and (t - v3(x, 0, z)).Magnitude > gap
			end
			if free then
				table.insert(taken, v3(x, 0, z))
				return v3(x, round(x, z), z)
			end
		end
		return nil
	end
	if o.kind then
		table.insert(taken, Vector3.zero)
	end
	for _ = 1, o.homes do
		local p = spot(0.2, 0.74, 31)
		if p then
			table.insert(yards, p)
		end
	end
	local function height(x: number, z: number): number
		local y = round(x, z)
		for _, p in yards do
			local d = math.sqrt((x - p.X) ^ 2 + (z - p.Z) ^ 2)
			if d < YARD + SOFT then
				local k = clamp((YARD + SOFT - d) / SOFT, 0, 1)
				y += (p.Y - y) * k * k * (3 - 2 * k)
			end
		end
		return y
	end
	-- the place in the picture: as far from the top as it is along the ground, or a steep side would pull it long
	local function lie(x: number, z: number): Vector2
		local far, last = 0, round(0, 0)
		for i = 1, 10 do
			local y = round(x * i / 10, z * i / 10)
			far += math.sqrt((x * x + z * z) / 100 + (y - last) ^ 2)
			last = y
		end
		local flat = math.max(0.01, math.sqrt(x * x + z * z))
		-- z first: the strokes lie along the slope that looks at the road, not down it like rain
		return v2(z, x) * (far / flat / 80)
	end
	local RINGS, SEGS, FINE = 5, 11, 5 -- a mesh may have 20 000 triangles, and the trees take most of them
	for i = 0, RINGS - 1 do
		for j = 0, SEGS - 1 do
			-- the fields differ a little; the large tones are in the picture
			local col = MEADOW[(i * 5 + j * 3 + o.seed) % 6 + 1]:Lerp(MEADOW[1], if o.homes > 0 then 0.5 else 0.8)
			local rows: { { number } } = {}
			for q = 0, FINE do
				rows[q] = {}
				for w = 0, FINE do
					local r = (i + q / FINE) / RINGS
					local a = (j + w / FINE) / SEGS * pi * 2
					local x, z = cos(a) * r * o.rx, sin(a) * r * o.rz
					local id = b:vert(v3(x, height(x, z), z), tone(col, 1.2 + noise(x * 0.03, z * 0.03, 7) * 0.1))
					b.u[id] = lie(x, z)
					rows[q][w] = id
				end
			end
			for q = 0, FINE - 1 do
				for w = 0, FINE - 1 do
					Carve.face(b, rows[q][w], rows[q][w + 1], rows[q + 1][w + 1], rows[q + 1][w], Vector3.yAxis)
				end
			end
			-- a hedge along some of the fields, never through a garden. The steep railway hill has none: they were rings round it
			if o.homes > 0 and i > 0 and i < RINGS - 1 and (i * 2 + j + o.seed) % 3 == 0 then
				local line: { Vector3 } = {}
				for w = 0, FINE, 0.5 do
					local r, a = (i + 1) / RINGS, (j + w / FINE) / SEGS * pi * 2
					local x, z = cos(a) * r * o.rx, sin(a) * r * o.rz
					local free = true
					for _, p in yards do
						free = free and (v3(p.X, 0, p.Z) - v3(x, 0, z)).Magnitude > YARD + 3
					end
					if not free then
						break
					end
					table.insert(line, v3(x, height(x, z) + 0.9, z))
				end
				if #line > 4 then
					-- bushes in a row, thin at both ends. It was a pipe
					local from = #b.p + 1
					b:tube(line, function(t)
						return (1.35 + 0.55 * sin(t * 23 + i + j)) * math.min(1, 0.3 + sin(t * pi) * 2)
					end, 7, HEDGE)
					for k = from, #b.p do
						local v = b.p[k]
						b.c[k] = Leaf.tone(HEDGE, clamp((v.Y - height(v.X, v.Z)) / 1.6 - 0.5, -1, 1))
					end
				end
			end
		end
	end
	-- its foot goes far down: the road beside it climbs and dips
	local skirt: { { number } } = {}
	for i = 0, 40 do
		local t = i / 40 * pi * 2
		skirt[i] = {}
		for k, q in { { 0.985, -2.4, 0.66 }, { 1.02, -14, 0.56 }, { 1.1, -70, 0.5 } } do
			skirt[i][k] = b:vert(v3(cos(t) * o.rx * q[1], q[2], sin(t) * o.rz * q[1]), tone(GRASS, q[3]))
		end
	end
	for i = 0, 39 do
		for k = 1, 2 do
			local at = b.p[skirt[i][k]]
			Carve.face(b, skirt[i][k], skirt[i + 1][k], skirt[i + 1][k + 1], skirt[i][k + 1], v3(at.X, 10, at.Z))
		end
	end
	for i, p in yards do
		-- the doors look down to the road, which is towards -x
		Green.cottage(b, g, cf(p) * ang(0, -pi / 2 + rng:NextNumber(-0.35, 0.35), 0), 1.35, i * 3 + o.seed, 0.06)
	end
	for i = 1, o.trees do
		local p = spot(0.15, 0.9, 13)
		if p then
			local r = rng:NextNumber(2.6, 4.2)
			local col = Green.LEAVES[(i + o.seed) % 4 + 1]
			local at = v3(p.X, height(p.X, p.Z), p.Z)
			wood:tube({ at - v3(0, 1, 0), at + v3(0, 4, 0) }, 0.6, 5, BARK)
			-- the crowns of the road with few, large leaves: from there nobody can count them, but a ball is a ball
			Tree.crown(wood, {
				{ at = at + v3(0, 2.6 + r, 0), size = v3(r * 2, r * 1.8, r * 2), col = tone(col, 0.96) },
				{ at = at + v3(r * 0.25, 3.2 + r * 1.6, 0.3), size = v3(1.35, 1.2, 1.35) * r },
			}, { col = col, seed = i, leaf = r * 0.96 })
		end
	end
	local top = v3(0, height(0, 0), 0)
	if o.kind == "church" then
		local wall = c(240, 222, 190)
		b:box(v3(20, 15, 12), 0.1, cf(top + v3(2, 5, 0)), wall)
		for _, s in { -1, 1 } do
			local out = v3(0, 1, s)
			Carve.face(
				b,
				b:vert(top + v3(-9, 12, s * 7), c(196, 92, 66)),
				b:vert(top + v3(13, 12, s * 7), c(196, 92, 66)),
				b:vert(top + v3(13, 20, 0), c(222, 116, 80)),
				b:vert(top + v3(-9, 20, 0), c(222, 116, 80)),
				out
			)
		end
		b:box(v3(9, 36, 9), 0.2, cf(top + v3(-9, 15, 0)), wall)
		b:box(v3(10.4, 1, 10.4), 0.2, cf(top + v3(-9, 33, 0)), c(255, 240, 212))
		b:lathe(
			{ v2(7.6, 33.4), v2(5.4, 37), v2(3.6, 42), v2(0, 57) },
			4,
			cf(top + v3(-9, 0, 0)) * ang(0, pi / 4, 0),
			c(88, 104, 136)
		)
		b:blob(Vector3.one * 1.4, 1, cf(top + v3(-9, 57.4, 0)), c(240, 196, 92))
		g:lathe({ v2(3.1, 0), v2(3.1, 0.4), v2(0, 0.5) }, 18, cf(top + v3(-13.5, 25, 0)) * ang(0, 0, pi / 2), WHITE)
		b:box(v3(0.3, 2.6, 0.4), 0.02, cf(top + v3(-14.2, 26.1, 0)), c(70, 52, 60))
		b:box(v3(0.3, 0.4, 2), 0.02, cf(top + v3(-14.2, 25, 0.9)), c(70, 52, 60))
		for _, x in { -2, 4, 10 } do
			for _, s in { -1, 1 } do
				g:box(v3(2, 5, 0.4), 0.02, cf(top + v3(x, 7, s * 6)), WHITE)
			end
		end
	elseif o.kind == "mill" then
		b:lathe(
			{ v2(7.4, -4), v2(6, 12), v2(5, 22), v2(5.6, 22.4), v2(5.4, 23.4), v2(3.6, 27), v2(0, 29) },
			14,
			cf(top),
			{
				c(246, 228, 196),
				c(246, 228, 196),
				c(246, 228, 196),
				c(178, 80, 62),
				c(178, 80, 62),
				c(200, 96, 70),
				c(200, 96, 70),
			}
		)
		b:box(v3(0.5, 6, 3.2), 0.05, cf(top + v3(-7, 3, 0)), c(150, 78, 62))
		for _, y in { 9, 16 } do
			g:box(v3(0.6, 2.4, 2), 0.02, cf(top + v3(-6.5 + y * 0.06, y, 1)), WHITE)
		end
	end
	for _, x in { b, wood } do
		x:paint(function(p, col)
			-- paler and cooler than the garden in front of it, warm where the sun gets
			local up = clamp(p.Y / o.h, 0, 1)
			return tone(col, 0.82 + 0.24 * up):Lerp(Green.HAZE, 0.16 - 0.06 * up)
		end)
	end
	return b, g, wood
end

-- four sails, turning round the x axis
function Green.sails(): B
	local b = Mesh.new()
	b:blob(Vector3.one * 2.4, 1, nil, c(150, 78, 62))
	for i = 0, 3 do
		local at = ang(i * pi / 2, 0, 0)
		b:box(v3(0.5, 17, 0.5), 0.05, at * cf(0, 8.5, 0), c(120, 82, 66))
		b:box(v3(0.2, 12, 4), 0.03, at * cf(0, 10.6, 2), c(250, 232, 198))
		for k = 0, 4 do
			b:box(v3(0.34, 0.3, 4.2), 0.03, at * cf(0, 5 + k * 2.8, 2), c(150, 104, 80))
		end
	end
	return b
end

return Green
