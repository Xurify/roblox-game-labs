--!strict
--!native
--[[ Yard: everything around a house. Ground, paving, fences, trees, lamps, neighbours and the hills far behind.
The same frame as House: x to the right, y up from the ground, z towards the bus; the kerb is at z = 15. ]]
local Client = script.Parent.Parent.Parent
local Leaf = require(Client.Kit.Leaf)
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(script.Parent.Craft)
local Digits = require(Client.Kit.Digits)
local House = require(script.Parent.House)
local Marks = require(script.Parent.Marks)

local Yard = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type B = Craft.B
type Set = Craft.Set

Yard.KERB = 15
Yard.X0, Yard.X1, Yard.Z1 = -112, 104, -198 -- what BusPlan.STOP leaves for a place, in this frame
Yard.LIGHT = c(255, 186, 104)
local GRASS, GRASS2, DRY = c(140, 172, 74), c(98, 146, 70), c(206, 188, 96)
local PALE, SUNNY = c(156, 170, 146), c(232, 206, 128)

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Yard.smooth = smooth

-- ---------------------------------------------------------------- the land
-- flat where people are, then hills. rise = how high the land is 100 studs behind the house
function Yard.land(rise: number, seed: number, lean: number?): (x: number, z: number) -> number
	return function(x, z)
		local back = smooth(-22, -150, z)
		local side = smooth(26, 100, math.abs(x)) * smooth(6, -40, z)
		local y = rise * back ^ 1.1
			+ side * 7
			+ (lean or 0) * x * smooth(-14, -60, z) * 0.1
			+ (noise(x * 0.02 + seed, z * 0.02) * 16 + noise(x * 0.06, z * 0.06 + seed) * 4) * smooth(-24, -80, z)
		-- the far edge goes down, so nobody sees that the land ends
		y -= smooth(-176, -198, z) * (rise + 30)
		-- so do both sides, whatever the hill: from the road one once saw it end like a cut cake
		local e = smooth(Yard.X1 - 34, Yard.X1 - 4, x) + smooth(Yard.X0 + 34, Yard.X0 + 4, x)
		return y * (1 - e) - 10 * e * smooth(16, 4, z)
	end
end

function Yard.ground(s: Set, land: (x: number, z: number) -> number, paint: ((x: number, z: number) -> Color3?)?)
	local b = s:on("turf")
	local function steps(
		from: number,
		near0: number,
		near1: number,
		to: number,
		fine: number,
		coarse: number
	): { number }
		local out = {}
		local x = from
		while x < to - 0.01 do
			table.insert(out, x)
			x += if x >= near0 and x < near1 then fine else coarse
		end
		table.insert(out, to)
		return out
	end
	local xs = steps(Yard.X0, -30, 30, Yard.X1, 2, 7)
	local zs = steps(Yard.Z1, -34, 20, Yard.KERB + 0.2, 1.9, 7)
	local ids: { { number } } = {}
	for j, z in zs do
		ids[j] = {}
		for i, x in xs do
			local y = land(x, z)
			local n = noise(x * 0.07, z * 0.07, 3) + noise(x * 0.23, z * 0.23, 8) * 0.5
			local col = GRASS:Lerp(GRASS2, math.clamp(0.4 + n, 0, 1))
				:Lerp(DRY, math.clamp(noise(x * 0.035, z * 0.05, 5) * 1.6 + 0.1, 0, 0.7))
			local own = if paint then paint(x, z) else nil
			if own then
				col = own
			end
			-- behind the houses the slopes get paler with every hill, and light lies on their tops
			local far, up = smooth(-46, -170, z), smooth(4, 34, y)
			col = col:Lerp(PALE, 0.42 * far):Lerp(SUNNY, 0.2 * up)
			ids[j][i] = b:vert(v3(x, y - 0.06, z), vary(col, 1 + n * 0.1))
		end
		Craft.rest()
	end
	for j = 1, #zs - 1 do
		for i = 1, #xs - 1 do
			Carve.face(b, ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i], Vector3.yAxis)
		end
	end
end

-- flagstones along the kerb, and the kerb itself. They lie a hand under the pavement of the road, which runs on top of them:
-- at the same height the two showed through each other
function Yard.pavement(s: Set, x0: number, x1: number, deep: number?, tone: Color3?)
	local d = deep or 5
	local col = tone or c(206, 184, 156)
	local b = Craft.new()
	local rows = math.floor(d / 1.65)
	for r = 0, rows - 1 do
		local z = Yard.KERB - 0.9 - (r + 0.5) * (d / rows)
		local x = x0 + hash(r, 3) * 1.6
		local k = 0
		while x < x1 do
			k += 1
			local w = 1.7 + hash(k, r) * 1.5
			b:box(
				v3(w - 0.09, 0.3, d / rows - 0.09),
				0.04,
				cf(x + w / 2, -0.29 + (hash(k, r + 5) - 0.5) * 0.05, z) * ang(0, (hash(r, k) - 0.5) * 0.02, 0),
				vary(col:Lerp(c(170, 164, 176), hash(k * 2, r) * 0.5), 0.86 + hash(r * 3, k) * 0.2)
			)
			x += w
			if k % 40 == 0 then
				Craft.rest()
			end
		end
	end
	b:box(v3(x1 - x0, 0.2, d + 0.3), 0.02, cf((x0 + x1) / 2, -0.32, Yard.KERB - 0.9 - d / 2), vary(col, 0.5))
	local x, k = x0, 0
	while x < x1 do
		k += 1
		local w = 3 + hash(k, 1)
		b:box(
			v3(w - 0.06, 0.62, 0.86),
			0.12,
			cf(x + w / 2, -0.44, Yard.KERB - 0.4),
			vary(c(226, 214, 194), 0.88 + hash(k, 2) * 0.14)
		)
		x += w
	end
	s:lay("stone", b)
end

-- flat round stones along a line
function Yard.stones(s: Set, points: { Vector3 }, wide: number, tone: Color3?)
	local b = Craft.new()
	local path = Mesh.curve(points, 8)
	local col = tone or c(214, 194, 164)
	local k = 0
	for _, p in path do
		for e = -1, 1 do
			k += 1
			local r = 0.5 + hash(k, 1) * 0.42
			local q = p + v3(e * wide * 0.32 + (hash(k, 2) - 0.5) * 0.5, 0, (hash(k, 3) - 0.5) * 0.7)
			do
				b:lathe(
					{ v2(r * 1.02, -0.2), v2(r, -0.03), v2(r * 0.86, 0.03), v2(0, 0.04) },
					7,
					cf(q) * ang(0, k, 0),
					vary(col, 0.82 + hash(k, 4) * 0.26)
				)
			end
		end
	end
	s:lay("stone", b)
end

-- ---------------------------------------------------------------- what grows
-- a clump of leaves: a dark rough ball that is covered with single leaves, like scales, each a little lifted
function Yard.clump(b: B, at: Vector3, size: Vector3, col: Color3, leaves: number, seed: number, detail: number?)
	local from = #b.p + 1
	-- from the road one looks at the shadow side of a crown: its colour has to carry through that
	col = vary(col, 1.16)
	b:blob(size * 0.94, detail or 2, cf(at) * ang(0, seed, 0), vary(col, 0.95), Mesh.rough(0.08, 1.9, seed))
	local r0 = (size.X + size.Y + size.Z) / 6
	local long = math.clamp(4.1 * r0 / math.sqrt(math.max(leaves, 1)), 0.32, 0.72)
	for i = 1, leaves do
		-- evenly over the ball, a little shaken
		local u = 1 - (i - 0.5) / leaves * 1.94 + (hash(i, seed) - 0.5) * 0.08
		if u < -0.35 then
			break -- below, a leaf that catches the light is a yellow crumb on a dark ball
		end
		local t = i * 2.39996 + (hash(seed + 3, i) - 0.5) * 0.5
		local r = math.sqrt(math.max(0, 1 - u * u))
		local d = v3(r * cos(t), u, r * sin(t))
		local down = v3(0, -1, 0) + d * d.Y
		if down.Magnitude < 0.2 then
			down = v3(cos(i), 0, sin(i))
		end
		down = down.Unit
		local side = d:Cross(down)
		local twist = (hash(i, 4) - 0.5) * 1.3
		local out = (down * cos(twist) + side * sin(twist) + d * (0.16 + hash(i, 9) * 0.3)).Unit
		local wide = out:Cross(d).Unit
		local p = at + d * size / 2 * (0.93 + hash(i, 8) * 0.12)
		local l = long * (0.8 + hash(i, 5) * 0.5)
		local k = vary(col, 0.95 + hash(i, 6) * 0.1)
		local a = b:vert(p - out * l * 0.5, vary(k, 0.93))
		local m1 = b:vert(p + wide * l * 0.36 + d * 0.03, k)
		local m2 = b:vert(p - wide * l * 0.36 + d * 0.03, k)
		local e = b:vert(p + out * l * 0.62 + d * 0.1, vary(k, 1.05))
		Carve.tri(b, a, m1, m2, d)
		Carve.tri(b, m1, e, m2, d)
	end
	Leaf.paint(b, from, at, size.Y / 2)
end

export type Tree = {
	col: Color3?,
	tall: number?,
	wide: number?,
	fruit: Color3?,
	seed: number?,
	leaves: number?,
	bark: Color3?,
}
function Yard.tree(s: Set, at: Vector3, o: Tree?)
	Craft.rest()
	local q: Tree = o or {}
	local seed = q.seed or 1
	local tall, wide = q.tall or 11, q.wide or 9
	local col = q.col or c(124, 158, 62)
	local bark = q.bark or c(132, 92, 72)
	local lean = v3((hash(seed, 1) - 0.5) * 2.4, 0, (hash(seed, 2) - 0.5) * 2)
	local w = Craft.new()
	local top = v3(0, tall * 0.62, 0) + lean
	w:tube(
		Mesh.curve({ v3(0, -0.6, 0), v3(0.1, tall * 0.24, 0), v3(-lean.X * 0.4, tall * 0.44, lean.Z * 0.3), top }, 4),
		function(t)
			return (0.62 + 0.55 * (1 - t) ^ 6) * (1 - t * 0.45) * tall / 12
		end,
		9,
		bark
	)
	for i = 0, 3 do
		local a = i * 1.7 + seed
		local from = v3(0, tall * (0.36 + i * 0.05), 0) + lean * 0.3
		w:tube(
			Mesh.curve({
				from,
				from + v3(cos(a) * wide * 0.16, tall * 0.12, sin(a) * wide * 0.16),
				from + v3(cos(a) * wide * 0.32, tall * 0.3, sin(a) * wide * 0.32),
			}, 3),
			function(t)
				return (0.3 - t * 0.18) * tall / 12
			end,
			6,
			bark
		)
	end
	w:shade({ low = 0.72, high = 1.05, under = 0.2, grain = 0.2 })
	s:lay("wood", w, cf(at))
	local b = Craft.new()
	for i = 0, 8 do
		local ring = if i < 5 then 0 elseif i < 8 then 1 else 2
		local a = (if ring == 0 then i / 5 else (i - 5) / 3 + 0.1) * 2 * pi + seed
		local r = wide * ({ 0.33, 0.2, 0 })[ring + 1] * (0.86 + hash(seed, i + 7) * 0.3)
		local size = wide * ({ 0.46, 0.46, 0.42 })[ring + 1] * (0.86 + hash(i, seed) * 0.3)
		Yard.clump(
			b,
			top + v3(cos(a) * r, (({ 0.02, 0.2, 0.34 })[ring + 1] + (hash(seed, i) - 0.5) * 0.08) * tall, sin(a) * r),
			v3(size, size * 0.82, size),
			vary(col, 0.94 + hash(i, seed + 2) * 0.14),
			q.leaves or 110,
			seed * 7 + i,
			2
		)
	end
	b:shade({ low = 0.92, high = 1.1, under = 0.05, grain = 0.04 })
	s:lay("leaf", b, cf(at))
	local fruit = q.fruit
	if fruit then
		local f = Craft.new()
		for i = 1, 26 do
			local a, u = hash(i, seed + 5) * 2 * pi, hash(i, seed + 6)
			local p = top + v3(cos(a) * wide * 0.5, tall * (-0.06 + u * 0.36), sin(a) * wide * 0.5) * v3(0.98, 1, 0.98)
			f:blob(Vector3.one * 0.72, 1, cf(p), vary(fruit, 0.88 + u * 0.2))
			f:tube({ p + v3(0, 0.3, 0), p + v3(0.05, 0.6, 0) }, 0.04, 3, bark)
		end
		s:lay("plain", f, cf(at))
	end
end

function Yard.bush(s: Set, at: Vector3, r: number, col: Color3?, bloom: Color3?, seed: number?)
	local q = seed or 1
	local b = Craft.new()
	for i = 0, 2 do
		local a = i * 2.1 + q
		Yard.clump(
			b,
			v3(cos(a) * r * 0.45, r * 0.42, sin(a) * r * 0.4),
			v3(r * 1.3, r * 1.15, r * 1.2),
			vary(col or c(104, 146, 66), 0.9 + i * 0.08),
			72,
			q + i,
			1
		)
	end
	b:shade({ low = 0.78, high = 1.08, under = 0.16, grain = 0.05 })
	s:lay("leaf", b, cf(at))
	if bloom then
		local f = Craft.new()
		for i = 1, 14 do
			local a, u = hash(i, q) * 2 * pi, 0.1 + hash(q, i) * 0.8
			local d = v3(cos(a) * math.sqrt(1 - u * u), u, sin(a) * math.sqrt(1 - u * u))
			f:lathe(
				{ v2(0.08, -0.06), v2(0.24, 0.02), v2(0.16, 0.12), v2(0, 0.13) },
				6,
				cf(v3(0, r * 0.4, 0) + d * r * 0.98) * CFrame.lookAt(Vector3.zero, d).Rotation * ang(-pi / 2, 0, 0),
				vary(bloom, 0.9 + u * 0.2)
			)
		end
		s:lay("plain", f, cf(at))
	end
end

-- blades of grass and small flowers in patches: list of { x, z, radius }
function Yard.grass(
	s: Set,
	land: (x: number, z: number) -> number,
	spots: { { number } },
	dense: number?,
	bloom: { Color3 }?
)
	local b = Craft.new()
	local f = Craft.new()
	for n, q in spots do
		local count = math.floor(q[3] * q[3] * (dense or 7))
		for i = 1, count do
			local a, r = hash(i, n) * 2 * pi, math.sqrt(hash(n + 4, i)) * q[3]
			local x, z = q[1] + cos(a) * r, q[2] + sin(a) * r
			local foot = v3(x, land(x, z) - 0.1, z)
			local tall = (0.5 + hash(i, 9) * 0.8) * (1 - r / q[3] * 0.5)
			local t = hash(i, 11) * 2 * pi
			local out, side = v3(cos(t), 0, sin(t)), v3(-sin(t), 0, cos(t)) * 0.07
			local tip = GRASS:Lerp(DRY, hash(i, 13) * 0.7)
			local m = foot + v3(0, tall * 0.6, 0) + out * tall * 0.14
			local i1, i2 = b:vert(foot - side, vary(GRASS2, 0.72)), b:vert(foot + side, vary(GRASS2, 0.72))
			local i3, i4 = b:vert(m - side * 0.7, tip), b:vert(m + side * 0.7, tip)
			local i5 = b:vert(foot + v3(0, tall, 0) + out * tall * 0.5, vary(tip, 1.12))
			b:quad(i1, i2, i4, i3)
			b:tri(i3, i4, i5)
			b:quad(i2, i1, i3, i4)
			b:tri(i4, i3, i5)
			if bloom and i % 9 == 0 then
				local p = foot + v3(0, tall + 0.3, 0)
				f:tube({ foot, p }, 0.03, 3, GRASS2)
				f:lathe(
					{ v2(0.06, -0.06), v2(0.24, 0.02), v2(0.15, 0.1), v2(0, 0.12) },
					6,
					cf(p) * ang(0.4, i, 0),
					(bloom :: { Color3 })[1 + i // 9 % #(bloom :: { Color3 })]
				)
			end
			if i % 60 == 0 then
				Craft.rest()
			end
		end
	end
	s:lay("leaf", b)
	if #f.f > 0 then
		s:lay("plain", f)
	end
end

-- ---------------------------------------------------------------- fences, lamps, small things
-- pickets from a to b, each a little different
function Yard.fence(s: Set, a: Vector3, d: Vector3, col: Color3, tall: number?)
	local h = tall or 2.7
	local b = Craft.new()
	local n = math.max(2, math.floor((d - a).Magnitude / 0.72))
	local at = CFrame.lookAt(a, d) * ang(0, pi / 2, 0) -- x runs along the fence
	local long = (d - a).Magnitude
	for i = 0, n do
		local t = hash(i, a.X + a.Z)
		local tallNow = h * (0.92 + t * 0.12)
		b:extrude(
			{ v2(0.2, 0), v2(0.22, tallNow - 0.32), v2(0, tallNow), v2(-0.22, tallNow - 0.32), v2(-0.2, 0) },
			0.16,
			0.03,
			at * cf(i / n * long, 0, 0) * ang(0, 0, (t - 0.5) * 0.09),
			vary(col, 0.88 + t * 0.16)
		)
	end
	for _, y in { h * 0.3, h * 0.72 } do
		b:box(v3(long, 0.2, 0.14), 0.03, at * cf(long / 2, y, -0.14), vary(col, 0.84))
	end
	for i = 0, math.ceil(long / 6) do
		local x = math.min(i * 6, long)
		b:box(v3(0.44, h + 0.5, 0.44), 0.08, at * cf(x, h / 2, -0.3), vary(col, 0.95))
		b:lathe({ v2(0.3, 0), v2(0.3, 0.12), v2(0, 0.42) }, 8, at * cf(x, h + 0.25, -0.3), vary(col, 1.05))
	end
	s:lay("wood", b)
end

-- a street lamp with a warm head; paints its light on the ground
function Yard.post(s: Set, at: Vector3, tall: number?, col: Color3?)
	local h = tall or 9.5
	local iron = col or c(52, 78, 84)
	s:put("metal", function(b)
		b:lathe({
			v2(0.7, 0),
			v2(0.7, 0.4),
			v2(0.42, 0.8),
			v2(0.34, 1.6),
			v2(0.42, 1.8),
			v2(0.24, 2),
			v2(0.18, h - 0.7),
			v2(0.36, h - 0.5),
			v2(0.5, h - 0.1),
			v2(0.2, h),
		}, 10, nil, iron)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + pi / 4
			b:tube({ v3(cos(a) * 0.4, h, sin(a) * 0.4), v3(cos(a) * 0.72, h + 1.5, sin(a) * 0.72) }, 0.07, 4, iron)
		end
		b:lathe({
			v2(1, h + 1.45),
			v2(0.9, h + 1.65),
			v2(0.3, h + 2.2),
			v2(0.12, h + 2.3),
			v2(0.16, h + 2.6),
			v2(0, h + 2.7),
		}, 12, nil, iron)
	end, cf(at))
	local g = Craft.new()
	g:lathe({ v2(0.36, h + 0.05), v2(0.62, h + 1.4), v2(0, h + 1.45) }, 10, cf(at), c(255, 214, 138))
	s:lay("glow", g)
	s:lamp(at + v3(0, h + 0.4, 0), 14, Yard.LIGHT, 0.3)
	table.insert(s.posts, at + v3(0, h - 0.2, 0))
end

-- a letter box on a post, in the colour of the home
-- in the colour of the house, its number on the end that looks to the street. mark = the name of the house (Marks)
function Yard.mailbox(s: Set, at: CFrame, col: Color3, mark: string?)
	s:put("plain", function(b)
		b:box(v3(0.4, 3.2, 0.4), 0.08, cf(0, 1.6, 0), c(140, 98, 70))
		local rings = {}
		for i, z in { -1.1, 1.1 } do
			local ring = {}
			for k, q in Carve.rounded(-0.95, 0.95, 3.1, 4.75, 0.6, 4) do
				ring[k] = v3(q.X, q.Y, z)
			end
			rings[i] = ring
		end
		b:loft(rings, col)
		b:box(v3(0.12, 0.9, 0.3), 0.03, cf(1.03, 4.3, 0.2), c(248, 214, 110))
		if mark then
			b:box(v3(1.62, 1.18, 0.1), 0.045, cf(0, 3.92, 1.1), c(250, 238, 212))
			Digits.draw(b, Marks.text(mark), cf(0, 3.92, 1.15), 0.96, Marks.INK, 0.2)
		end
	end, at)
end

-- washing on a line between two points: a job for the wind. Returns nothing, it hangs still
function Yard.washing(s: Set, a: Vector3, d: Vector3, cols: { Color3 })
	local b = Craft.new()
	local n = 12
	local function on(t: number): Vector3
		return a:Lerp(d, t) - v3(0, sin(t * pi) * 0.9, 0)
	end
	local path = {}
	for i = 0, n do
		path[i + 1] = on(i / n)
	end
	b:tube(path, 0.035, 4, c(226, 214, 190))
	local at = CFrame.lookAt(a, d) * ang(0, pi / 2, 0)
	for i, col in cols do
		local t = i / (#cols + 1)
		local p = on(t)
		local w, h = 0.9 + hash(i, 3) * 0.8, 1.3 + hash(i, 5) * 1.2
		local hang = CFrame.new(p) * at.Rotation * cf(0, -h / 2, 0) * ang(pi / 2, 0, 0)
		b:sheet(w, h, 5, 5, function(x, z)
			local down = z / h + 0.5
			return sin(x * 3 + i) * 0.16 * down + down * 0.2, vary(col, 0.9 + sin(x * 3 + i) * 0.12)
		end, hang, true)
		for _, e in { -0.36, 0.36 } do
			b:box(v3(0.08, 0.3, 0.1), 0.02, cf(p) * at.Rotation * cf(e * w, 0, 0), c(206, 150, 92))
		end
	end
	s:lay("plain", b)
end

-- ---------------------------------------------------------------- what is behind
-- a house further down the street: few pieces, but lit windows and a real roof
export type Neighbour = {
	w: number?,
	h: number?,
	d: number?,
	wall: Color3?,
	roof: Color3?,
	trim: Color3?,
	seed: number?,
	porch: boolean?,
}
function Yard.neighbour(s: Set, at: CFrame, o: Neighbour?)
	Craft.rest()
	local q: Neighbour = o or {}
	local w, h, d = q.w or 18, q.h or 17, q.d or 16
	local wall, roof, trim = q.wall or c(224, 190, 140), q.roof or c(150, 82, 74), q.trim or c(246, 232, 204)
	local seed = q.seed or 1
	local b = Craft.new()
	local peak = w * 0.52
	local function edge(y: number): (number, number)
		local t = math.clamp((y - h) / peak, 0, 1)
		return -w / 2 * (1 - t), w / 2 * (1 - t)
	end
	House.clap(b, cf(0, 0, 0), 0, h + peak, edge, {}, wall, 1.5)
	House.clap(b, cf(0, 0, -d) * ang(0, pi, 0), 0, h + peak, edge, {}, wall, 2.6)
	for _, e in { -1, 1 } do
		House.clap(b, cf(e * w / 2, 0, -d / 2) * ang(0, e * pi / 2, 0), 0, h, function()
			return -d / 2, d / 2
		end, {}, wall, 1.5)
		for _, z in { 0.1, -d - 0.1 } do
			b:box(v3(0.6, h, 0.6), 0.1, cf(e * w / 2, h / 2, z), trim)
		end
		-- a board along the edge of the gable
		local slope = math.atan2(peak, w / 2)
		b:box(
			v3(math.sqrt((w / 2) ^ 2 + peak ^ 2) + 1.6, 0.7, 0.4),
			0.08,
			cf(e * w / 4, h + peak / 2 + 0.1, 0.5) * ang(0, 0, -e * slope),
			trim
		)
		-- the roof runs back from the front
		House.shingles(
			b,
			cf(0, 0, -d / 2) * ang(0, e * pi / 2, 0),
			{ v2(h - 1.1, w / 2 + 1), v2(h + peak * 0.5, w / 4), v2(h + peak + 0.2, 0) },
			-d / 2 - 1,
			d / 2 + 1,
			{ roof, vary(roof, 1.14), vary(roof, 0.88) },
			{ row = 2.5, wide = 2.3, thick = 0.4 }
		)
	end
	b:box(v3(2.2, 7, 2.2), 0.1, cf(w * 0.24, h + peak * 0.9, -d * 0.6), c(176, 104, 84))
	b:box(v3(2.7, 0.5, 2.7), 0.1, cf(w * 0.24, h + peak * 0.9 + 3.6, -d * 0.6), c(214, 190, 160))
	b:shade({ low = 0.8, high = 1.05, under = 0.25, grain = 0.06 })
	s:lay("wood", b, at)
	local g, f = Craft.new(), Craft.new()
	local function window(p: CFrame, ww: number, hh: number, on: boolean)
		local col = if on then c(255, 206, 128) else c(120, 128, 150)
		if on then
			-- brighter in the middle, as if a lamp hung there
			local ids = {}
			for j = 0, 2 do
				for i = 0, 2 do
					ids[j * 3 + i] = g:vert(
						p * v3((i - 1) * ww / 2, (j - 1) * hh / 2, 0.06),
						if i == 1 and j == 1 then c(244, 214, 158) else c(214, 160, 104)
					)
				end
			end
			for j = 0, 1 do
				for i = 0, 1 do
					local k = j * 3 + i
					Carve.face(g, ids[k], ids[k + 1], ids[k + 4], ids[k + 3], (p - p.Position) * v3(0, 0, 1))
				end
			end
		else
			f:box(v3(ww, hh, 0.1), 0.02, p, col)
		end
		f:box(v3(ww + 0.9, 0.4, 0.5), 0.05, p * cf(0, hh / 2 + 0.2, 0.1), trim)
		f:box(v3(ww + 1, 0.36, 0.7), 0.05, p * cf(0, -hh / 2 - 0.1, 0.1), trim)
		for _, e in { -1, 0, 1 } do
			f:box(v3(if e == 0 then 0.18 else 0.4, hh, 0.36), 0.04, p * cf(e * (ww / 2 + 0.1), 0, 0.1), trim)
		end
		f:box(v3(ww, 0.18, 0.3), 0.04, p * cf(0, hh * 0.14, 0.1), trim)
	end
	for j = 0, 1 do
		for i = -1, 1 do
			if not (j == 0 and i == 0) then
				window(cf(i * w * 0.3, 4.6 + j * 8, 0.2), 2.7, 4, hash(i + seed, j) > 0.26)
			end
			if i ~= 0 then
				for _, e in { -1, 1 } do
					window(
						cf(e * (w / 2 + 0.2), 4.6 + j * 8, -d / 2 + i * d * 0.22) * ang(0, e * pi / 2, 0),
						2.6,
						4,
						hash(i * 3 + seed, j + e) > 0.3
					)
				end
			end
		end
	end
	window(cf(0, h + peak * 0.34, 0.2), 2.4, 3, true)
	f:box(v3(3.6, 7, 0.4), 0.1, cf(0, 3.5, 0.2), vary(roof, 0.9))
	f:box(v3(5.4, 0.5, 2.4), 0.12, cf(0, 7.8, 0.9), trim)
	f:shade({ low = 0.9, high = 1.03, under = 0.2, grain = 0.04 })
	s:lay("wood", f, at)
	s:lay("glow", g, at)
end

-- hills with trees and small lit houses, one behind the other. y0 = height of the land where they begin
export type Hills = { from: number?, houses: number?, trees: number?, seed: number?, col: Color3?, orchard: boolean? }
function Yard.hills(s: Set, land: (x: number, z: number) -> number, o: Hills?)
	local q: Hills = o or {}
	local seed = q.seed or 1
	local b, g = Craft.new(), Craft.new()
	for i = 1, q.trees or 46 do
		Craft.rest()
		local x = Yard.X0 + 8 + hash(i, seed) * (Yard.X1 - Yard.X0 - 16)
		local z = (q.from or -52) - hash(seed + 1, i) ^ 0.8 * 118
		if q.orchard then
			-- in rows
			x = math.floor(x / 11) * 11 + 3
			z = math.floor(z / 11) * 11
		end
		local y = land(x, z)
		local k = 3 + hash(i, 5) * 3
		local col = ({ c(118, 156, 66), c(150, 164, 66), c(92, 138, 72), c(202, 150, 60) })[1 + math.floor(
			hash(i, 7) * 3.7
		)]
		b:tube({ v3(x, y - 1, z), v3(x, y + k, z) }, 0.4, 5, c(120, 86, 70))
		if not q.orchard and hash(i, 8) > 0.6 then
			-- a fir
			for r = 0, 2 do
				b:lathe(
					{ v2(k * (0.72 - r * 0.18), 0), v2(k * 0.2, k * 0.8), v2(0, k * 0.86) },
					8,
					cf(x, y + k * (0.4 + r * 0.62), z) * ang(0, r + i, 0),
					vary(c(74, 122, 78), 0.9 + r * 0.12)
				)
			end
		else
			local from = #b.p + 1
			b:blob(v3(k * 1.7, k * 1.5, k * 1.7), 2, cf(x, y + k * 1.4, z), col, Mesh.rough(0.07, 2, i))
			b:blob(
				v3(k * 1.1, k, k * 1.1),
				2,
				cf(x + k * 0.5, y + k * 1.1, z + k * 0.3),
				vary(col, 1.04),
				Mesh.rough(0.07, 2, i + 3)
			)
			Leaf.paint(b, from, v3(x, y + k * 1.4, z), k * 0.8)
		end
	end
	for i = 1, q.houses or 7 do
		Craft.rest()
		local x = Yard.X0
			+ 20
			+ (i - 0.5 + (hash(i, seed + 9) - 0.5) * 0.7) * (Yard.X1 - Yard.X0 - 40) / (q.houses or 7)
		local z = -84 - hash(seed + 9, i) * 62
		local y = land(x, z)
		local w, h, d = 7 + hash(i, 1) * 4, 6 + hash(i, 2) * 5, 7
		-- a stone foot that goes down into the slope, so that no corner hangs in the air
		y = math.max(land(x - 4, z), land(x + 4, z), land(x, z - 4), land(x, z + 4), y)
		local at = cf(x, y - 0.2, z) * ang(0, (hash(i, 3) - 0.5) * 0.9, 0)
		b:box(v3(w + 0.8, 7, d + 0.8), 0.05, at * cf(0, -3.2, 0), c(150, 138, 132))
		local wall = ({ c(236, 206, 156), c(214, 150, 112), c(180, 190, 170), c(240, 224, 190) })[1 + i % 4]
		local roof = ({ c(166, 82, 70), c(110, 84, 110), c(84, 116, 118) })[1 + i % 3]
		b:box(v3(w, h, d), 0.05, at * cf(0, h / 2, 0), wall)
		b:extrude({ v2(w * 0.62, 0), v2(0, w * 0.62), v2(-w * 0.62, 0) }, d + 1.4, 0.05, at * cf(0, h, 0), roof)
		-- the lines of painted boards, rows of tiles, a door and frames round the windows: no house is one flat colour
		for r = 1, 3 do
			b:box(v3(w + 0.08, 0.12, d + 0.08), 0.02, at * cf(0, h * r / 4, 0), vary(wall, 0.84))
			for side = -1, 1, 2 do
				local t = r / 4
				b:box(
					v3(0.7, 0.14, d + 1.5),
					0.02,
					at * cf(side * w * 0.62 * (1 - t), h + w * 0.62 * t, 0) * ang(0, 0, -side * pi / 4),
					vary(roof, if r == 2 then 1.14 else 0.84)
				)
			end
		end
		b:box(v3(1.5, 2.9, 0.14), 0.03, at * cf(0, 1.45, d / 2 + 0.03), vary(roof, 0.8))
		b:box(v3(1.2, 4, 1.2), 0.04, at * cf(w * 0.24, h + w * 0.42, 0), c(170, 104, 86))
		for k = -1, 1, 2 do
			b:box(v3(1.8, 2.3, 0.1), 0.02, at * cf(k * w * 0.24, h * 0.5, d / 2 + 0.02), c(244, 230, 204))
			b:box(v3(0.1, 2.3, 1.8), 0.02, at * cf(w / 2 + 0.02, h * 0.5, k * 1.7), c(244, 230, 204))
			g:box(v3(1.3, 1.8, 0.1), 0.02, at * cf(k * w * 0.24, h * 0.5, d / 2 + 0.05), c(248, 178, 98))
			g:box(v3(0.1, 1.8, 1.3), 0.02, at * cf(w / 2 + 0.05, h * 0.5, k * 1.7), c(248, 178, 98))
		end
	end
	b:shade({ low = 0.9, high = 1.05, under = 0.3, grain = 0.06 })
	s:lay("leaf", b)
	s:lay("glow", g)
end

return Yard
