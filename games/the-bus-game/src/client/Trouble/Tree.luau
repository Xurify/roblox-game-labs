--!strict
--!native
--[[ Tree: an old one lies across the road, roots on the left, crown on the right, and somebody lives in it. It lies at a slant,
so that a saw that goes from left to right cuts through it. Built around the standing bus; every piece is made once.
Two of them: an oak with an owl in a nightcap, and a white birch that has come down from the other side, with washing on the
trunk and a squirrel that has saved nothing but its lamp.
  Tree.new(kit, box, seed) -> t: set(done, busy, pair), open(), step(dt, frame), destroy() ]]
local Leaf = require(script.Parent.Parent.Kit.Leaf)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)
local Homes = require(Road.Kit.Homes)
local Weave = require(Road.Kit.Weave)
local Green = (require :: any)(Road.Hill.Green)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Fx = require(script.Parent.Fx)

local Tree = {}
Tree.__index = Tree
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
type B = Mesh.Builder

local SLANT = math.rad(35)
local DIR = v3(cos(SLANT), 0, -sin(SLANT))
local SIDE = v3(sin(SLANT), 0, cos(SLANT))
local CUT = v3(0, 0.5, -37) -- where the saw goes through, middle of the trunk
local GROUND = -1.5
local RIM = 36
local BARK, BARK2, MOSS, WOOD, RING, EARTH =
	c(136, 92, 74), c(98, 66, 64), c(132, 148, 72), c(238, 198, 142), c(206, 152, 100), c(104, 72, 60)
local LEAF = Green.LEAVES :: { Color3 }
local INK = c(66, 50, 62)
local PAINT = {
	{ bark = BARK, valley = BARK2, moss = MOSS, leaf = LEAF },
	{
		bark = c(244, 234, 216),
		valley = c(204, 182, 170),
		moss = c(172, 176, 104),
		leaf = { c(255, 216, 92), c(252, 190, 70), c(255, 234, 144), c(246, 204, 82) },
		birch = true,
	},
}
local birch = false
local function paint(look: number)
	local p: any = PAINT[look]
	BARK, BARK2, MOSS, LEAF, birch = p.bark, p.valley, p.moss, p.leaf, p.birch == true
end
-- the birch fell the other way: everything of it is mirrored, and so is every way it rolls
local function flip(t: CFrame): CFrame
	local x, y, z, a, b, d, e, f, g, h, i, j = t:GetComponents()
	return cf(-x, y, z, a, -b, -d, -e, f, g, -h, i, j)
end
local function over(b: B): B
	for i, p in b.p do
		b.p[i] = v3(-p.X, p.Y, p.Z)
	end
	for i = 1, #b.f, 3 do
		b.f[i + 1], b.f[i + 2] = b.f[i + 2], b.f[i + 1]
	end
	return b
end

local function radius(t: number): number
	-- t = studs from the cut, negative toward the roots
	return 2 + math.clamp(-t * 0.055, -0.55, 0.9) + (if t < -12 then (-12 - t) * 0.35 else 0)
end

-- a ring of the trunk; near the cut it leans until it lies in the plane of the saw
local function ring(t: number, lean: number, grow: number): { Vector3 }
	local list = {}
	local r = radius(t) * grow
	for i = 0, RIM - 1 do
		local a = i / RIM * 2 * pi
		local bump = 1
			+ 0.055 * math.abs(sin(a * 6 + t * 0.16 + math.noise(a, t * 0.4) * 2))
			+ math.noise(cos(a) * 1.6, t * 0.3, sin(a) * 1.6) * 0.16
		local y, w = cos(a) * r * bump, sin(a) * r * bump
		local along = t + lean * w * SIDE.Z / -DIR.Z
		list[i + 1] = CUT + DIR * along + v3(0, y * 0.96, 0) + SIDE * w
	end
	return list
end

local function skin(b: B, from: number, to: number, cutAt: number)
	local n = if birch then 64 else 26
	local rows: { { number } } = {}
	for j = 0, n do
		local t = from + (to - from) * j / n
		local near = math.clamp(1 - math.abs(t - cutAt) / 6, 0, 1)
		rows[j] = {}
		for i, p in ring(t, near, 1) do
			local a = (i - 1) / RIM * 2 * pi
			local ridge = math.abs(sin(a * 6 + t * 0.16 + math.noise(a, t * 0.4) * 2))
			local col = BARK2:Lerp(BARK, math.clamp(ridge ^ 0.7 * 1.15 + math.noise(t * 1.3, a * 3) * 0.3, 0, 1.2))
			local moss = math.clamp(cos(a) * 1.5 - 0.8 + math.noise(t * 0.5, a * 1.4, 9) * 2.4, 0, 1)
			col = col:Lerp(MOSS, moss * (if birch then 0.4 else 0.75))
			if birch then
				-- short black strokes across the white, as if somebody had counted something
				local stroke = math.noise(t * 2.1, a * 0.95, 4) + math.noise(t * 0.7, a * 2, 8) * 0.35
				col = col:Lerp(INK, math.clamp((stroke - 0.24) * 9, 0, 0.92))
			end
			rows[j][i] = b:vert(p, col)
		end
	end
	for j = 0, n - 1 do
		local mid = CUT + DIR * (from + (to - from) * (j + 0.5) / n)
		for i = 1, RIM do
			local k = i % RIM + 1
			local p = b.p[rows[j][i]]
			Carve.face(b, rows[j][i], rows[j][k], rows[j + 1][k], rows[j + 1][i], p - mid)
		end
	end
end
-- the fresh wood, with its rings
local function face(b: B, out: Vector3)
	local edge = ring(0, 1, 0.985)
	local last: { number }? = nil
	for q, k in { 1, 0.93, 0.9, 0.7, 0.67, 0.45, 0.42, 0.2, 0.17, 0 } do
		local col = if q == 1 then BARK2 elseif q % 2 == 0 then WOOD else RING
		local now = {}
		for i, p in edge do
			now[i] = b:vert(CUT + (p - CUT) * k + v3(0, 0, 0), col)
		end
		if last then
			for i = 1, RIM do
				local j = i % RIM + 1
				Carve.face(b, last[i], last[j], now[j], now[i], out)
			end
		end
		last = now
	end
end
local function branch(
	b: B,
	from: Vector3,
	way: Vector3,
	long: number,
	r: number,
	depth: number,
	rng: Random,
	tips: { Vector3 }
)
	local path = { from }
	local p, d = from, way.Unit
	for i = 1, 4 do
		d = (d + rng:NextUnitVector() * 0.3 + v3(0, 0.04, 0)).Unit
		p += d * long / 4
		p = v3(p.X, math.max(p.Y, GROUND + 0.3), p.Z)
		path[i + 1] = p
	end
	b:tube(Mesh.curve(path, 2), function(t)
		return r * (1 - t * 0.6)
	end, 9, BARK2:Lerp(BARK, 0.4))
	if depth > 0 then
		for _ = 1, 3 do
			branch(
				b,
				path[3 + rng:NextInteger(0, 1)],
				d + rng:NextUnitVector() * 0.9,
				long * 0.62,
				r * 0.5,
				depth - 1,
				rng,
				tips
			)
		end
	else
		table.insert(tips, p)
	end
end

-- a line between two pegs on the side of the bus, and what a squirrel wears in a week
local function washing(b: B)
	local function peg(t: number, up: number): Vector3
		return CUT + DIR * t + v3(0, up, 0) + SIDE * (radius(t) + 0.3)
	end
	local p, q = peg(-6.9, 1.1), peg(-1.5, 1.2)
	for _, at in { p, q } do
		b:tube({ at - SIDE * 0.9 - v3(0, 0.12, 0), at + SIDE * 0.22 + v3(0, 0.06, 0) }, 0.11, 7, c(186, 120, 74))
	end
	local rope = Mesh.curve({ p, (p + q) / 2 - v3(0, 0.34, 0), q }, 7)
	b:tube(rope, 0.035, 4, c(250, 236, 206))
	local cloth = { c(222, 92, 70), c(58, 140, 142), c(248, 244, 232), c(240, 186, 78), c(222, 92, 70) }
	for i, col in cloth do
		local k = 0.05 + i / (#cloth + 1) * 0.92
		local at = rope[math.clamp(math.floor(k * #rope + 0.5), 1, #rope)]
		local pose = CFrame.lookAt(at, at - SIDE) * ang(0.06, 0, (i % 3 - 1) * 0.06)
		if i == 3 then
			-- a shirt with nothing but short sleeves
			b:box(v3(0.72, 0.86, 0.12), 0.05, pose * cf(0, -0.5, 0), col)
			b:box(v3(1.3, 0.34, 0.11), 0.05, pose * cf(0, -0.26, 0), col)
			b:box(v3(0.74, 0.12, 0.14), 0.03, pose * cf(0, -0.62, 0), c(58, 140, 142))
		else
			b:box(v3(0.3, 0.72, 0.14), 0.05, pose * cf(0, -0.38, 0), col)
			b:blob(v3(0.58, 0.32, 0.2), 1, pose * cf(0.12, -0.78, 0), col)
			b:box(v3(0.34, 0.14, 0.17), 0.03, pose * cf(0, -0.14, 0), c(250, 240, 220))
		end
		b:box(v3(0.09, 0.26, 0.2), 0.02, pose * cf(0, 0.02, 0), c(206, 152, 100))
	end
end
local function rootHalf(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	skin(b, -15, 0, 0)
	face(b, v3(0, 0, -1):Cross(Vector3.yAxis) * -1 + v3(1, 0, 0))
	-- the plate of earth that came out of the ground with it
	local at = CFrame.lookAt(CUT + DIR * -16.4 + v3(0, 0.9, 0), CUT)
	b:blob(v3(10, 9, 3.4), 4, at, EARTH, Mesh.rough(0.2, 3.1, 5))
	local rng = Random.new(4)
	for i = 1, 15 do
		local a = i / 15 * 2 * pi + rng:NextNumber(-0.1, 0.1)
		local out = at.RightVector * cos(a) + at.UpVector * sin(a)
		local p0 = at.Position + out * 3 + at.LookVector * 0.6
		local p1 = at.Position + out * 5 - at.LookVector * rng:NextNumber(0, 1.6)
		local p2 = p1 + out * rng:NextNumber(1, 2.4) + rng:NextUnitVector() * 0.9 - at.LookVector * 0.6
		b:tube(Mesh.curve({ p0, p1, p2, p2 + rng:NextUnitVector() * 0.9 }, 3), function(t)
			return 0.66 * (1 - t * 0.86)
		end, 9, BARK:Lerp(EARTH, if birch then 0.6 else 0.35))
	end
	for _ = 1, 8 do
		local p = at.Position + rng:NextUnitVector() * v3(3.6, 3.2, 3.6) - at.LookVector * 1.2
		b:blob(Vector3.one * rng:NextNumber(0.5, 1.3), 1, cf(p), c(176, 164, 160), Mesh.rough(0.12, 2, p.X))
	end
	-- somebody lives here: a round window, a door for a mouse, a crooked chimney. Toward the bus
	local home = CFrame.lookAt(CUT + DIR * -8.4, CUT + DIR * -8.4 + SIDE)
	local face_ = -radius(-8.4)
	local w = home * cf(0, 0.6, face_ - 0.02) * ang(-pi / 2, 0, 0)
	b:lathe({ v2(0.98, -0.3), v2(0.98, 0.16), v2(0.78, 0.2), v2(0.76, 0) }, 16, w, c(222, 96, 70))
	g:lathe({ v2(0.78, 0.02), v2(0, 0.05) }, 16, w, Color3.new(1, 1, 1))
	b:box(v3(1.5, 0.16, 0.12), 0.02, home * cf(0, 0.6, face_ - 0.08), c(222, 96, 70))
	b:box(v3(0.16, 1.5, 0.12), 0.02, home * cf(0, 0.6, face_ - 0.08), c(222, 96, 70))
	b:box(v3(2.1, 0.3, 0.6), 0.06, home * cf(0, -0.55, face_ - 0.16), c(238, 206, 150))
	for i = -1, 1 do
		b:blob(
			v3(0.5, 0.5, 0.5),
			1,
			home * cf(i * 0.6, -0.2, face_ - 0.2),
			if i == 0 then c(236, 92, 96) else c(248, 204, 92)
		)
	end
	local chim = cf(CUT + DIR * -9.8 + v3(0, 2.2, 0)) * ang(0, 0, 0.16)
	b:lathe(
		{ v2(0.44, -0.6), v2(0.38, 1.3), v2(0.54, 1.34), v2(0.54, 1.6), v2(0.3, 1.6), v2(0.3, 1.3) },
		10,
		chim,
		c(188, 110, 92)
	)
	-- a stub of a branch with a letter box on it
	b:tube({ CUT + DIR * -4.6 + v3(0, 1.4, 0), CUT + DIR * -4.9 + v3(0, 3.1, 0.3) }, function(t)
		return 0.5 - t * 0.12
	end, 8, BARK)
	b:lathe({ v2(0.4, 0), v2(0, 0.04) }, 8, cf(CUT + DIR * -4.9 + v3(0, 3.08, 0.3)) * ang(0.17, 0, 0.17), WOOD)
	-- somebody has drawn a line with chalk: cut here
	local rim = ring(-0.02, 1, 1.03)
	for i = 0, RIM - 1 do
		local p, q = rim[i + 1], rim[(i + 1) % RIM + 1]
		if i % 2 == 0 and (p.Y + q.Y) / 2 > CUT.Y - 0.9 then
			b:tube({ p - DIR * 0.3, (p + q) / 2 - DIR * 0.3, q - DIR * 0.3 }, 0.075, 4, c(255, 250, 232))
		end
	end
	if birch then
		washing(b)
		return b, g
	end
	-- mushrooms that liked it here
	for i, p in { v3(-2.6, 0, 0), v3(-3.3, 0, 0.3), v3(-2.9, 0, 0.7) } do
		local f = CUT + DIR * (p.X - 3.4) + SIDE * (1.7 - p.Z * 0.2) + v3(0, 1.1 + p.Z * 0.6, 0)
		b:lathe(
			{ v2(0, 0.36), v2(0.4, 0.26), v2(0.52, 0.02), v2(0.2, -0.04), v2(0.14, -0.5) },
			9,
			cf(f) * ang(0.5, 0, 0.1 * i),
			c(240, 226, 196)
		)
	end
	return b, g
end
-- How far a half has to roll and turn until the whole bus fits past it, also when it is steered all the way to that side. Of
-- all turns the one that needs the shortest way: a branch once came in through the side of the bus.
local ROOT_PIVOT, CROWN_PIVOT = CUT + DIR * -14, CUT + DIR * 15
local CLEAR = 10.6 + BusPlan.LANE
local apart = { left = { turn = 0.86, far = 6.5 }, right = { turn = -0.72, far = 6 } }
local function room(
	tips: { Vector3 },
	wide: number,
	long: number,
	pivot: number,
	side: number
): { turn: number, far: number }
	local middle = CUT + DIR * pivot
	local best = { turn = 0, far = math.huge }
	for n = 7, 17 do
		local turn = -side * n * 0.1
		local spin = ang(0, turn, 0)
		local near = math.huge
		for _, p in tips do
			near = math.min(near, side * (middle + spin * (p - middle)).X - wide)
		end
		for i = 0, 6 do
			local d = long * i / 6
			near = math.min(near, side * (middle + spin * (CUT + DIR * d - middle)).X - radius(d) - 0.3)
		end
		if CLEAR - near < best.far then
			best = { turn = turn, far = math.max(4, CLEAR - near) }
		end
	end
	return best
end
local function crownHalf(): (B, { Vector3 })
	local b = Mesh.new()
	skin(b, 0, 12, 0)
	face(b, v3(-1, 0, 0))
	local rng = Random.new(11)
	local tips = {}
	local top = CUT + DIR * 12
	b:blob(Vector3.one * radius(12) * 2, 2, cf(top), BARK)
	for i = 1, 5 do
		local a = i / 5 * 2 * pi
		branch(b, top, DIR * 1.1 + v3(0, sin(a) * 0.8 + 0.25, 0) + SIDE * cos(a) * 0.9, 8.5, 0.95, 1, rng, tips)
	end
	branch(b, CUT + DIR * 5.4 + v3(0, 1.4, 0), v3(0.35, 1, -0.2), 5.4, 0.55, 1, rng, tips)
	branch(b, CUT + DIR * 2.6 + v3(0, 1.2, 0), v3(-0.12, 1, 0.05), 6.2, 0.5, 0, rng, tips)
	return b, tips
end
-- the same leaves as the trees of the hill: a body, tufts on it, a few leaves that lie on them
local function clump(b: B, at: Vector3, r: number, col: Color3, n: number, rng: Random)
	local from = #b.p + 1
	b:blob(
		v3(r * 1.7, r * 1.45, r * 1.7),
		2,
		cf(at),
		Homes.tone(col, if birch then 0.84 else 0.8),
		Mesh.rough(0.08, 2, at.X)
	)
	for i = 1, n do
		local y = 1 - (i - 0.5) / n * 1.8
		local flat = math.sqrt(math.max(0, 1 - y * y))
		local a = i * 2.39996
		local p = at + v3(cos(a) * flat, y * 0.86, sin(a) * flat) * r * 0.82
		local size = r * rng:NextNumber(0.55, 0.8)
		if p.Y < GROUND + 0.2 then
			continue
		end
		b:blob(
			v3(size, size * 0.86, size),
			1,
			cf(p) * ang(a, i, 0),
			Homes.tone(col, (if birch then 0.92 else 0.9) + 0.16 * (y + 1) / 2 + rng:NextNumber(-0.04, 0.05))
		)
		-- as on the standing trees: two leaves that lie on the ball. Six small ones on each were crumbs
		for _ = 1, 2 do
			local out = (rng:NextUnitVector() + (p - at).Unit + v3(0, 0.3, 0)).Unit
			Green.leaf(
				b,
				p + out * size * 0.47,
				out,
				out:Cross(rng:NextUnitVector()),
				rng:NextNumber(0.6, 0.95),
				Homes.tone(col, 1.02)
			)
		end
	end
	Leaf.paint(b, from, at, r * 0.8)
end
-- one mesh holds no more than 60,000 normals, and the whole crown has more: it comes in handfuls
local HANDFUL = 9
local function leaves(tips: { Vector3 }): { B }
	local list: { B } = {}
	local rng = Random.new(3)
	for i, p in tips do
		if (i - 1) % HANDFUL == 0 then
			table.insert(list, Mesh.new())
		end
		local r = rng:NextNumber(2.2, 3.4)
		clump(list[#list], v3(p.X, math.max(p.Y, GROUND + r * 0.4), p.Z), r, LEAF[i % #LEAF + 1], 8, rng)
	end
	clump(list[#list], CUT + DIR * 18 + v3(0, 1, 0), 4.6, LEAF[2], 14, rng)
	for _, b in list do
		b:shade(
			if birch
				then { low = 0.86, high = 1.2, under = 0.16, grain = 0.05, tint = c(226, 150, 84) }
				else { low = 0.72, high = 1.14, under = 0.24, grain = 0.05, tint = c(150, 84, 90) }
		)
	end
	return list
end
-- what fell off, flat on the cobbles, and the first sawdust
local function litter(): B
	local b = Mesh.new()
	local rng = Random.new(8)
	for i = 1, 150 do
		local p = v3(rng:NextNumber(-13, 22), GROUND + 0.07 + rng:NextNumber(0, 0.05), rng:NextNumber(-54, -29))
		local s = rng:NextNumber(0.26, 0.5)
		local at = cf(p) * ang(rng:NextNumber(-0.16, 0.16), rng:NextNumber(0, 6), rng:NextNumber(-0.16, 0.16))
		-- pointed at both ends, a stalk, folded along the middle, one half in the shade
		local col = Homes.tone(LEAF[i % #LEAF + 1], rng:NextNumber(0.72, 1))
		local spine: { number } = {}
		for q = 0, 4 do
			spine[q] = b:vert(at * v3((q / 4 * 2 - 1) * s, 0, 0), Homes.tone(col, 0.8))
		end
		for _, side in { -1, 1 } do
			local last = spine[0]
			for q = 1, 4 do
				local k = q / 4
				local wide = sin(k ^ 0.8 * pi) * s * 0.52
				local edge = if q == 4
					then spine[4]
					else b:vert(at * v3((k * 2 - 1) * s, wide * 0.3, side * wide), Homes.tone(col, 1 + side * 0.1))
				Carve.tri(b, spine[q - 1], last, edge, Vector3.yAxis)
				if q < 4 then
					Carve.tri(b, spine[q - 1], edge, spine[q], Vector3.yAxis)
				end
				last = edge
			end
		end
		b:tube({ at * v3(-s, 0, 0), at * v3(-s * 1.4, 0.03, s * 0.08) }, 0.02, 3, Homes.tone(col, 0.6))
	end
	for i = 1, 7 do
		local p = v3(rng:NextNumber(-8, 14), GROUND + 0.2, rng:NextNumber(-34, -30))
		b:tube({ p, p + v3(rng:NextNumber(-1.6, 1.6), 0.1, rng:NextNumber(-1.2, 1.2)) }, 0.13, 5, BARK2)
		b:blob(v3(0.4, 0.3, 0.4), 0, cf(p), BARK2:Lerp(BARK, i / 7))
	end
	return b
end
-- the saw: a long belly with teeth, a grip at each end, a bit of cloth round one of them
local function saw(): B
	local b = Mesh.new()
	-- the headlights stand 13 studs away, so everything here is darker than it looks
	local steel, dark = c(66, 72, 86), c(44, 50, 64)
	local n = 28
	local HALF = 5
	for _, z in { 0.05, -0.05 } do
		local rows = {}
		for i = 0, n do
			local x = -HALF + i / n * HALF * 2
			local belly = -0.62 - 0.5 * (1 - (x / HALF) ^ 2)
			local tooth = if i % 2 == 0 then 0 else -0.24
			rows[i] = {
				b:vert(v3(x, 0.42 - 0.16 * (x / HALF) ^ 2, z), dark),
				b:vert(v3(x, belly, z), steel),
				b:vert(v3(x, belly + tooth, z), c(112, 118, 132)),
			}
		end
		for i = 0, n - 1 do
			local a, e = rows[i], rows[i + 1]
			Carve.face(b, a[1], e[1], e[2], a[2], v3(0, 0, z))
			Carve.face(b, a[2], e[2], e[3], a[3], v3(0, 0, z))
		end
	end
	for _, s in { -1, 1 } do
		b:box(v3(0.9, 0.5, 0.24), 0.06, cf(s * (HALF - 0.1), -0.1, 0), c(150, 108, 54))
		b:tube({ v3(s * (HALF + 0.25), -0.8, 0), v3(s * (HALF + 0.25), 1.35, 0) }, 0.22, 9, c(128, 70, 42))
		b:blob(Vector3.one * 0.56, 1, cf(s * (HALF + 0.25), 1.36, 0), c(146, 48, 38))
		b:blob(Vector3.one * 0.5, 1, cf(s * (HALF + 0.25), -0.8, 0), c(128, 70, 42))
	end
	b:tube({ v3(HALF + 0.25, 0.1, 0), v3(HALF + 0.25, 0.75, 0) }, 0.27, 9, c(136, 112, 84))
	return b
end

-- whoever lives in there has been woken up: an owl in a nightcap, on the trunk, too close to the saw
local function owl(): B
	local b = Mesh.new()
	local coat, bib = c(158, 116, 92), c(236, 214, 178)
	b:blob(v3(1.5, 1.7, 1.35), 3, cf(0, 0.85, 0), coat)
	b:blob(v3(1.16, 1.2, 0.7), 2, cf(0, 0.7, -0.42), bib)
	for i = 0, 6 do
		b:blob(
			v3(0.24, 0.2, 0.1),
			1,
			cf(-0.3 + (i % 3) * 0.3 + (if i > 2 then 0.02 else 0), 0.46 + i // 3 * 0.26, -0.76),
			coat:Lerp(bib, 0.35)
		)
	end
	b:blob(v3(1.46, 1.1, 1.2), 3, cf(0, 1.66, -0.02), coat)
	for _, side in { -1, 1 } do
		b:blob(v3(0.7, 0.72, 0.3), 2, cf(side * 0.33, 1.68, -0.5), bib)
		b:blob(v3(0.48, 0.5, 0.16), 2, cf(side * 0.33, 1.68, -0.64), c(250, 244, 226))
		b:blob(v3(0.22, 0.26, 0.1), 2, cf(side * 0.29, 1.62, -0.72), c(48, 38, 48))
		-- lids half down: it is late
		b:blob(v3(0.54, 0.3, 0.24), 2, cf(side * 0.33, 1.88, -0.63) * ang(0, 0, side * 0.16), coat:Lerp(EARTH, 0.25))
		b:blob(v3(0.36, 1.1, 0.8), 2, cf(side * 0.76, 0.86, 0.02) * ang(0, 0, side * 0.14), coat:Lerp(EARTH, 0.22))
		b:blob(v3(0.36, 0.16, 0.44), 1, cf(side * 0.3, 0.05, -0.5), c(232, 168, 84))
	end
	b:lathe(
		{ v2(0.15, 0), v2(0.1, 0.16), v2(0, 0.3) },
		8,
		cf(0, 1.56, -0.7) * ang(-pi / 2 - 0.5, 0, 0),
		c(232, 168, 84)
	)
	-- the cap falls over to one side and ends in a bobble
	b:lathe({ v2(0.66, -0.1), v2(0.72, 0), v2(0.66, 0.12) }, 14, cf(0, 2.02, 0), c(250, 240, 226))
	local tail = Mesh.curve(
		{ v3(0, 1.98, 0), v3(0.06, 2.55, 0.06), v3(0.5, 2.86, 0.1), v3(0.98, 2.5, 0.06), v3(1.1, 2.1, 0) },
		4
	)
	for i = 1, #tail - 1 do
		local t0, t1 = (i - 1) / (#tail - 1), i / (#tail - 1)
		b:tube({ tail[i], tail[i + 1] }, function(q)
			return 0.62 * (1 - (t0 + (t1 - t0) * q)) ^ 0.8 + 0.07
		end, 12, if i % 4 < 2 then c(126, 134, 186) else c(232, 222, 236))
	end
	b:blob(Vector3.one * 0.34, 1, cf(1.12, 1.98, 0), c(250, 240, 226))
	return b
end

-- the one from the birch: a nightshirt, a tail as big as itself, and a walnut for a lamp
local function squirrel(): B
	local b = Mesh.new()
	local coat, bib, shirt = c(196, 98, 58), c(246, 226, 194), c(74, 148, 152)
	b:lathe({ v2(0.74, 0.12), v2(0.8, 0.2), v2(0.62, 0.9), v2(0.44, 1.36), v2(0, 1.42) }, 16, nil, shirt)
	for i = 0, 2 do
		local y = 0.32 + i * 0.32
		b:lathe({ v2(0.79 - i * 0.085, y), v2(0.77 - i * 0.085, y + 0.12) }, 16, nil, c(240, 226, 196))
	end
	b:blob(v3(1.16, 1, 1.06), 3, cf(0, 1.86, -0.06), coat)
	b:blob(v3(0.62, 0.5, 0.5), 2, cf(0, 1.66, -0.46), bib)
	b:blob(v3(0.18, 0.13, 0.12), 1, cf(0, 1.8, -0.7), c(62, 40, 46))
	b:box(v3(0.17, 0.2, 0.05), 0.02, cf(0, 1.5, -0.69), c(255, 250, 236))
	for _, side in { -1, 1 } do
		b:blob(v3(0.3, 0.34, 0.12), 2, cf(side * 0.3, 1.98, -0.52) * ang(0, -side * 0.35, 0), c(252, 246, 228))
		b:blob(v3(0.18, 0.24, 0.1), 2, cf(side * 0.29, 1.96, -0.57) * ang(0, -side * 0.35, 0), c(48, 34, 44))
		b:blob(v3(0.3, 0.6, 0.18), 2, cf(side * 0.36, 2.44, 0) * ang(0, 0, -side * 0.22), coat)
		b:tube({ v3(side * 0.36, 2.66, 0), v3(side * 0.46, 2.96, 0.04) }, function(t)
			return 0.08 * (1 - t * 0.8)
		end, 5, c(142, 66, 48))
		b:blob(v3(0.42, 0.2, 0.6), 1, cf(side * 0.34, 0.1, -0.34), coat)
	end
	-- one paw at the cheek, one that holds the lamp up
	b:tube({ v3(-0.42, 1.2, -0.1), v3(-0.7, 1.3, -0.46), v3(-0.46, 1.56, -0.62) }, 0.15, 7, shirt)
	b:blob(Vector3.one * 0.28, 1, cf(-0.42, 1.6, -0.62), coat)
	b:tube({ v3(0.42, 1.2, -0.1), v3(0.86, 1.34, -0.4), v3(0.98, 1.72, -0.5) }, 0.15, 7, shirt)
	b:blob(Vector3.one * 0.28, 1, cf(1, 1.8, -0.5), coat)
	b:tube({ v3(1, 1.78, -0.5), v3(1.04, 1.5, -0.74) }, 0.03, 4, c(84, 66, 66))
	b:blob(v3(0.4, 0.46, 0.4), 2, cf(1.04, 1.24, -0.76), c(255, 208, 112))
	b:lathe({ v2(0.24, 1.34), v2(0.22, 1.46), v2(0, 1.52) }, 9, cf(1.04, 0, -0.76), c(150, 94, 58))
	-- the tail goes up behind it and curls over
	local tail = Mesh.curve({
		v3(0, 0.3, 0.5),
		v3(0.05, 0.6, 1.2),
		v3(0.1, 1.6, 1.45),
		v3(0.1, 2.6, 1.1),
		v3(0.05, 2.9, 1.6),
		v3(0, 2.5, 1.86),
	}, 4)
	for i = 1, #tail - 1 do
		local k = i / #tail
		local r = 0.3 + sin(k ^ 0.8 * pi) * 0.42
		b:blob(
			Vector3.one * r * 2,
			2,
			cf(tail[i]),
			coat:Lerp(bib, math.clamp(k * 1.7 - 1, 0, 0.7)),
			Mesh.rough(0.1, 3, i)
		)
	end
	return b
end

local kits: { [number]: { [string]: MeshPart } } = {}
local loading, loaded: { [number]: boolean } = false, {}
function Tree.load(look_: number?)
	local look = look_ or 1
	while loading do
		task.wait()
	end
	if loaded[look] then
		return
	end
	loading = true
	paint(look)
	local kit: { [string]: MeshPart } = {}
	local side: (B) -> B = if birch
		then over
		else function(b)
			return b
		end
	local shade: Mesh.Shade = { low = 0.66, high = 1.1, grain = 0.05, tint = c(72, 44, 74) }
	local b, g = rootHalf()
	b:shade(shade)
	kit.root = side(b):build({ smooth = 48, name = "Roots", of = "bark" }) :: any
	kit.lit = side(g):build({ material = Enum.Material.Neon, color = c(176, 122, 62), name = "Lit" }) :: any
	local b2, tips = crownHalf()
	b2:shade(shade)
	kit.crown = side(b2):build({ smooth = 48, name = "Crown", of = "bark" }) :: any
	for n, handful in leaves(tips) do
		kit["leaves" .. n] = Carve.dress(
			side(handful):build({ smooth = 60, name = "Leaves", of = "leaf", uv = 8 }),
			Weave.leaves()
		) :: any
	end
	apart.right = room(tips, 3.4, 12, 15, 1)
	apart.left = room({ CUT + DIR * -15 }, 5, -15, -14, -1)
	kit.litter = side(litter()):build({ smooth = 10, name = "Litter" }) :: any
	kit.guest = (if birch then squirrel() else owl()):build({ smooth = 70, name = "Guest" }) :: any
	kit.saw = saw():build({ smooth = 24, name = "Saw" }) :: any
	kits[look], loaded[look] = kit, true
	loading = false
end

function Tree.new(o: any, box: Instance, seed: number?): any
	local self: any = setmetatable({}, Tree)
	self.kit, self.box = o, box
	self.k, self.shown, self.phase, self.push = 0, 0, 0, 0
	self.busy, self.pair, self.dust, self.puff = false, false, 0, 0
	self.opened = nil
	self.look = (seed or 1) // 1 % 2 + 1
	self.root, self.crown, self.still, self.saw = Fx.group(), Fx.group(), Fx.group(), Fx.group()
	task.spawn(function()
		Tree.load(self.look)
		Fx.load()
		if self.gone then
			return
		end
		local kit = kits[self.look]
		self.leaf = PAINT[self.look].leaf
		local function put(name: string, g: any)
			if kit[name] then
				Fx.join(g, Mesh.place(kit[name], CFrame.identity, box))
			end
		end
		put("root", self.root)
		put("lit", self.root)
		put("crown", self.crown)
		local n = 1
		while kit["leaves" .. n] do
			put("leaves" .. n, self.crown)
			n += 1
		end
		put("litter", self.still)
		put("saw", self.saw)
		if kit.guest then
			self.owl = Mesh.place(kit.guest, cf(0, -400, 0), box)
			self.owlOff = cf(kit.guest:GetAttribute("Offset") :: Vector3)
			self.owlSize = kit.guest.Size
		end
		local home = cf(CUT + DIR * -8.4 + SIDE * 3.4 + v3(0, 1, 0))
		local glow = Fx.part(box, Vector3.one * 0.1, if self.look == 2 then flip(home) else home, c(255, 190, 110))
		glow.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = c(255, 184, 104), 13, 1.3, false
		l.Parent = glow
		Fx.join(self.root, glow)
		self.light = l
		self.heap = Fx.shape("puff", v3(0.1, 0.1, 0.1), cf(0, -400, 0), c(242, 210, 150), box)
	end)
	return self
end
function Tree.set(self: any, done: number, busy: boolean, pair: boolean)
	self.k, self.busy, self.pair = done, busy, pair
end
function Tree.open(self: any)
	if not self.opened then
		self.opened = 0
		self.k = 1
	end
end
function Tree.step(self: any, dt: number, frame: CFrame)
	self.shown += (self.k - self.shown) * math.min(1, dt * 6)
	self.push += ((if self.busy then 1 else 0) - self.push) * math.min(1, dt * 7)
	local k: number = self.shown
	local speed = if self.pair then 9.5 else 6
	local before = sin(self.phase)
	self.phase += dt * speed * self.push
	local now = sin(self.phase)
	local swing = now * 1.5 * self.push + (1 - self.push) * 0.5
	-- one breath of the saw is over: dust, a sound, the leaves shiver
	if self.busy and before * now < 0 and self.push > 0.3 then
		local side = if cos(self.phase) > 0 then 1 else -1
		self.kit.sound(if side > 0 then "trouble_saw_a" else "trouble_saw_b", (frame * cf(CUT)).Position)
		Fx.fling(self.box, {
			n = if self.pair then 9 else 5,
			at = frame * (CUT + v3(side * 2.9, 0.9 - k * 2.6, 0.1)),
			spread = v3(0.4, 0.5, 0.3),
			dir = v3(side, 0.8, 0.5),
			speed = { 4, 9 },
			cone = 0.45,
			size = { 0.12, 0.3 },
			color = { WOOD, c(250, 224, 172), RING },
			life = { 0.5, 0.9 },
			fall = 26,
			floor = GROUND,
			shape = "chip",
			spin = 9,
		})
	end
	local shiver = self.push * sin(self.phase * 2) * 0.004
	local o = 0
	if self.opened then
		local was: number = self.opened
		self.opened += dt
		o = self.opened
		if was < 0.55 and o >= 0.55 then
			self:thud(frame)
		end
	end
	-- the halves roll away to the left and to the right, a bit too far, and lie still
	local t = Fx.over((o - 0.05) / 0.75, 1.1)
	if o == 0 then
		t = 0
	end
	local sag = k * 0.022
	local hop = math.max(0, sin(math.clamp(o / 0.6, 0, 1) * pi)) * 1.4
	local left = cf(ROOT_PIVOT + v3(-apart.left.far * t, hop * 0.5, 2 * t))
		* ang(0, apart.left.turn * t, -sag * (1 - t))
		* cf(-ROOT_PIVOT)
		* ang(shiver * 0.3, 0, 0)
	local right = cf(CROWN_PIVOT + v3(apart.right.far * t, hop, 1 * t))
		* ang(0, apart.right.turn * t, sag * (1 - t) + shiver)
		* cf(-CROWN_PIVOT)
	local two = self.look == 2
	Fx.move(self.root, frame * (if two then flip(left) else left))
	Fx.move(self.crown, frame * (if two then flip(right) else right))
	Fx.move(self.still, frame)
	if self.owl then
		-- it moves over every time the saw has come a quarter further, and looks at you
		local want = 3.6 + math.floor(math.min(k, 0.99) * 4) * 1.25
		if want ~= self.owlTo then
			self.owlFrom, self.owlTo, self.owlHop = self.owlAt or want, want, 0
		end
		self.owlHop = math.min(1, (self.owlHop or 1) + dt / 0.34)
		local h: number = self.owlHop
		self.owlAt = self.owlFrom + (self.owlTo - self.owlFrom) * Fx.ease(h)
		local d: number = self.owlAt
		local up = sin(h * pi) * 0.9 + (if o > 0 and o < 0.7 then sin(o / 0.7 * pi) * 1.3 else 0)
		local squash = 1 - 0.12 * math.max(0, sin(self.phase * 2)) * self.push
		local at = CUT + DIR * -d + v3(0, radius(-d) - 0.12 + up, 0)
		self.owl.Size = self.owlSize * v3(1, squash, 1)
		local stand = left * CFrame.lookAt(at, at + SIDE + DIR * (0.25 + 0.25 * sin(self.phase)) * self.push)
		self.owl.CFrame = frame * (if two then flip(stand) else stand) * cf(self.owlOff.Position * v3(1, squash, 1))
	end
	-- the saw sinks, and at the end somebody has leant it against the trunk
	local y = 2.75 - k * 2.9
	local pose = cf(swing, y, CUT.Z) * ang(0, 0, (1 - self.push) * 0.05 + cos(self.phase) * 0.03 * self.push)
	if o > 0 then
		local q = Fx.ease(o / 0.6)
		pose =
			pose:Lerp(left * cf(CUT + DIR * -7 + SIDE * 3 + v3(0, -0.5, 0)) * ang(0, SLANT, 0) * ang(-0.35, 0, 0.05), q)
	end
	Fx.move(self.saw, frame * (if two then flip(pose) else pose))
	if self.heap then
		local s = 0.1 + math.sqrt(k) * 2.6
		self.heap.Size = v3(s * 1.5, s * 0.5, s)
		self.heap.CFrame = frame * cf((3.1 - o) * (if two then -1 else 1), GROUND, CUT.Z + 0.6)
	end
	-- smoke rings from the chimney; when the saw goes, quicker
	self.puff -= dt * (1 + self.push * 2)
	if self.puff < 0 and #self.root.parts > 0 and frame.Position.Magnitude < 160 then
		self.puff = 0.9
		local top = left * cf(CUT + DIR * -9.7 + v3(-0.2, 4.2, 0))
		Fx.fling(self.box, {
			n = 1,
			at = (frame * (if two then flip(top) else top)).Position,
			dir = v3(0.2, 1, 0),
			speed = { 1.4, 2 },
			cone = 0.1,
			size = { 0.5, 0.8 },
			color = { c(236, 228, 232), c(214, 206, 218) },
			shape = "smoke",
			life = { 1.6, 2.4 },
			grow = 2.2,
			drag = 0.4,
			spin = 0.6,
		})
	end
	if self.light then
		self.light.Brightness = 1.3 + math.noise(os.clock() * 3, 2) * 0.4
	end
end
function Tree.thud(self: any, frame: CFrame)
	self.kit.sound("trouble_tree_roll", (frame * cf(CUT)).Position)
	for _, x in { -14, 16 } do
		Fx.fling(self.box, {
			n = 12,
			at = frame * v3(x, GROUND + 0.6, -42),
			spread = v3(6, 0.6, 14),
			speed = { 4, 11 },
			cone = 0.6,
			size = { 0.9, 1.9 },
			color = { c(222, 200, 176), c(198, 176, 160) },
			life = { 0.6, 1.1 },
			drag = 2.4,
			grow = 1.5,
			shape = "smoke",
		})
	end
	Fx.fling(self.box, {
		n = 34,
		at = frame * v3(if self.look == 2 then -16 else 16, 5, -46),
		spread = v3(14, 7, 14),
		speed = { 2, 9 },
		cone = 1,
		size = { 0.6, 1.1 },
		color = self.leaf or LEAF,
		life = { 1.6, 3 },
		fall = 7,
		drag = 1.4,
		floor = GROUND,
		bounce = 0,
		shape = "leaf",
		spin = 5,
	})
end
function Tree.destroy(self: any)
	self.gone = true
end

return Tree
