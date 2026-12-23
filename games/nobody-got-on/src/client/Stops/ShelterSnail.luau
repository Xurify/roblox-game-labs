--!strict
--!native
--[[ ShelterSnail: it rains, so the snails are out. Small ones creep over the stones of the path and pull in their eyes when
you come near. One is as big as a hill: it carries a crooked house with lit windows along the edge of the land. ]]
local Road = script.Parent.Parent.Road
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Green = require(script.Parent.ShelterGreen)

local Snail = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local c = Color3.fromRGB
local CREAM, WOOD = c(238, 220, 186), c(120, 78, 66)

-- turns the faces from `first` on inside out when they look inwards
local function outward(b: Mesh.Builder, first: number)
	local volume = 0
	for i = first, #b.f, 3 do
		volume += b.p[b.f[i]]:Dot(b.p[b.f[i + 1]]:Cross(b.p[b.f[i + 2]]))
	end
	if volume < 0 then
		for i = first, #b.f, 3 do
			b.f[i + 1], b.f[i + 2] = b.f[i + 2], b.f[i + 1]
		end
	end
end

-- A shell like a rolled-up sweet: a tube that gets thinner on its way to the middle. Unit size: about 1 high.
local function shell(b: Mesh.Builder, at: CFrame, size: number, a: Color3, d: Color3, sides: number)
	local turns, n = 2.7, 64
	local rings: { { { Vector3 } } } = { {}, {} }
	local cols: { Color3 } = {}
	for i = 0, n do
		local t = i / n
		local r = 0.36 * math.exp(-t * 2.05) -- how thick the tube is
		local far = 0.6 * math.exp(-t * 2.05) -- how far out it runs
		local turn = -0.5 + t * turns * 2 * pi
		local side = (0.05 + t * 0.2)
		local mid = v3(0, sin(turn) * far, cos(turn) * far)
		for s, out in { side, -side } do
			local ring = {}
			for k = 1, sides do
				local q = -k / sides * 2 * pi
				local up = mid.Unit * cos(q) * r + v3(1, 0, 0) * sin(q) * r * 1.05
				ring[k] = at * ((mid + v3(out, 0, 0) + up) * size)
			end
			table.insert(rings[s], ring)
		end
		cols[i + 1] = if i % 6 < 3 then a else d
	end
	for i = 1, 2 do
		local first = #b.f + 1
		b:loft(rings[i], cols, true, true)
		outward(b, first)
	end
end

-- the foot: a long soft body with a frill, the neck comes up at the front (-Z)
local function foot(b: Mesh.Builder, at: CFrame, size: number, col: Color3, sides: number)
	local pts = {
		{ 0.98, 0.02, 0.02, 0.02 },
		{ 0.7, 0.07, 0.16, 0.09 },
		{ 0.35, 0.12, 0.27, 0.16 },
		{ 0, 0.14, 0.31, 0.2 },
		{ -0.35, 0.14, 0.29, 0.2 },
		{ -0.62, 0.2, 0.25, 0.24 },
		{ -0.8, 0.34, 0.22, 0.25 },
		{ -0.92, 0.5, 0.21, 0.23 },
		{ -1.02, 0.58, 0.17, 0.18 },
		{ -1.1, 0.6, 0.05, 0.05 },
	}
	local path, wide, high = {}, {}, {}
	for i, q in pts do
		path[i], wide[i], high[i] = v3(0, q[2], q[1]), q[3], q[4]
	end
	local rings = {}
	local fine = Mesh.curve(path, 3)
	for i, p in fine do
		local t = (i - 1) / (#fine - 1) * (#pts - 1) + 1
		local k = math.min(math.floor(t), #pts - 1)
		local f = t - k
		local w, h = wide[k] + (wide[k + 1] - wide[k]) * f, high[k] + (high[k + 1] - high[k]) * f
		local ahead = fine[math.min(i + 1, #fine)] - fine[math.max(i - 1, 1)]
		local pose = CFrame.lookAt(p, p + ahead)
		local ring = {}
		for s = 1, sides do
			local a = -(s - 0.5) / sides * 2 * pi
			local y = sin(a) * h
			-- the frill along the ground
			local x = cos(a) * w * (1 + math.max(0, -sin(a)) ^ 3 * (0.3 + sin(p.Z * 26 + s) * 0.08))
			local q = pose * v3(x, y, 0)
			ring[s] = at * (v3(q.X, math.max(q.Y, 0.005), q.Z) * size)
		end
		rings[i] = ring
	end
	local first = #b.f + 1
	b:loft(rings, col)
	outward(b, first)
end

local function eye(b: Mesh.Builder, long: number, thick: number, col: Color3, ball: Color3)
	b:tube(Mesh.curve({ v3(0, 0, 0), v3(0, long * 0.5, -long * 0.05), v3(0, long, -long * 0.2) }, 4), function(t)
		return thick * (1 - t * 0.35)
	end, 8, col)
	b:blob(Vector3.one * thick * 3.1, 2, cf(0, long, -long * 0.2), ball)
	b:blob(Vector3.one * thick * 1.5, 1, cf(0, long + thick * 0.2, -long * 0.2 - thick * 1.1), c(34, 28, 52))
end

-- ---------------------------------------------------------------- the big one
Snail.LONG = 58 -- half its length, roughly
local S = Snail.LONG
local BODY = c(150, 138, 190)

-- a tall crooked house that leans, on top of the shell
local function house(b: Mesh.Builder, lit: Mesh.Builder, at: CFrame)
	local from = #b.p + 1
	b:box(v3(15, 14, 13), 0.5, at * cf(0, 7, 0), c(214, 190, 164))
	b:box(v3(17, 11, 15), 0.5, at * cf(0.6, 19, 0), c(196, 150, 128))
	for i = 0, 5 do
		b:box(v3(0.7, 11, 15.4), 0.1, at * cf(-7 + i * 3, 19, 0), WOOD)
	end
	for _, y in { 13.6, 24.4 } do
		b:box(v3(18, 1, 16), 0.2, at * cf(0.6, y, 0), WOOD)
	end
	-- the roof: rows of round tiles
	for _, s in { -1, 1 } do
		for row = 0, 6 do
			for i = 0, 7 do
				b:box(
					v3(2.5, 0.7, 2.6),
					0.3,
					at
						* cf(-8.6 + i * 2.6 + (row % 2) * 1.1, 24.8 + row * 1.75, s * (9.6 - row * 1.45))
						* ang(s * 0.86, 0, 0),
					if (i + row) % 3 == 0 then c(150, 72, 88) else c(122, 58, 84)
				)
			end
		end
	end
	b:box(v3(3.4, 12, 3.4), 0.3, at * cf(5.6, 34, -2.6), c(170, 100, 92))
	b:box(v3(4.4, 1, 4.4), 0.2, at * cf(5.6, 40, -2.6), CREAM)
	-- windows on all four sides, a round one under the roof
	for _, s in { -1, 1 } do
		for _, q in
			{
				{ -4, 7.5, 3.4, 5 },
				{ 4, 7.5, 3.4, 5 },
				{ -4.4, 19.4, 3.2, 4.6 },
				{ 1, 19.4, 3.2, 4.6 },
				{ 6, 19.4, 3, 4.6 },
			}
		do
			local z = if q[2] < 13 then 6.6 else 7.6
			lit:box(v3(q[3], q[4], 0.2), 0.05, at * cf(q[1], q[2], s * z), Color3.new(1, 1, 1))
			b:box(v3(q[3] + 1, 0.5, 0.8), 0.1, at * cf(q[1], q[2] - q[4] / 2, s * z), CREAM)
			b:box(v3(0.4, q[4], 0.5), 0.05, at * cf(q[1], q[2], s * z), CREAM)
			b:box(v3(q[3], 0.4, 0.5), 0.05, at * cf(q[1], q[2] + 0.4, s * z), CREAM)
		end
	end
	for _, s in { -1, 1 } do
		lit:box(v3(0.2, 5, 4), 0.05, at * cf(if s > 0 then 9.2 else -8, 19.4, 0), Color3.new(1, 1, 1))
		lit:box(v3(0.2, 5, 4), 0.05, at * cf(s * 7.6, 7.5, -2), Color3.new(1, 1, 1))
		lit:lathe(
			{ v2(1.6, -0.1), v2(1.6, 0.1), v2(0, 0.1) },
			16,
			at * cf(if s > 0 then 9 else -8.2, 29, 0) * ang(0, 0, -s * pi / 2),
			Color3.new(1, 1, 1)
		)
		b:extrude(
			{ v2(-8.4, 24), v2(8.4, 24), v2(0, 36) },
			0.6,
			0.1,
			at * cf(if s > 0 then 8.6 else -7.8, 0, 0) * ang(0, pi / 2, 0),
			c(196, 150, 128)
		)
	end
	-- a balcony with a lantern, and a line of washing down to the shell
	b:box(v3(10, 0.6, 5), 0.1, at * cf(0, 13.4, -9.4), WOOD)
	for i = 0, 6 do
		b:box(v3(0.3, 3, 0.3), 0.05, at * cf(-4.6 + i * 1.53, 15, -11.6), CREAM)
	end
	b:box(v3(10, 0.4, 0.4), 0.05, at * cf(0, 16.5, -11.6), CREAM)
	lit:blob(v3(1.6, 2, 1.6), 1, at * cf(-4.6, 17.8, -11.6), Color3.new(1, 1, 1))
	-- crooked: the higher, the more it leans and turns
	local back = at:Inverse()
	local function lean(p: Vector3): Vector3
		local q = back * p
		local k = q.Y / 40
		return at * (ang(0, k * 0.35, 0) * v3(q.X + math.sin(k * 3) * 3.4, q.Y, q.Z - k * k * 4))
	end
	Carve.warp(b, lean, from)
	Carve.warp(lit, lean)
end

-- everything stands at the origin and looks along -Z
function Snail.big(): { [string]: () -> MeshPart? }
	local SHELL = cf(0, S * 0.62, S * 0.12)
	local TOP = cf(0, S * 1.315, S * 0.1) * ang(0, 0.35, 0.05)
	-- a place on the back of the shell: a = how far round
	local function on(a: number, x: number): Vector3
		local r = 0.98 * S * math.exp(-(a + 0.5) / (2.7 * 2 * pi) * 2.05) - math.abs(x) * 0.16 - 1.2
		return SHELL * v3(x, sin(a) * r, cos(a) * r)
	end
	-- the engine's moon would leave its near side dark: its light is painted on
	local LOW, HIGH = Color3.new(0.27, 0.25, 0.56), Color3.new(0.78, 0.78, 1)
	local NEON = Enum.Material.Neon
	return {
		bigFoot = function()
			local b = Mesh.new()
			foot(b, CFrame.identity, S, BODY, 26)
			Green.moonlit(b, LOW, HIGH)
			return b:build({ smooth = 80, name = "SnailFoot", material = NEON })
		end,
		bigShell = function()
			local b = Mesh.new()
			shell(b, SHELL, S * 1.02, c(226, 158, 132), c(178, 96, 112), 20)
			-- small trees on it
			for i = 0, 5 do
				local p = on(0.35 + i * 0.36, (i % 3 - 1) * 8)
				b:tube({ p - v3(0, 1, 0), p + v3(0, 5, 0) }, 0.5, 5, WOOD)
				b:blob(v3(6, 7, 6), 2, cf(p + v3(0, 7, 0)), c(96, 156, 138), Mesh.rough(0.16, 2, i))
			end
			Green.moonlit(b, LOW, HIGH)
			return b:build({ smooth = 70, name = "SnailShell", material = NEON })
		end,
		bigHouse = function()
			local b, lit = Mesh.new(), Mesh.new()
			house(b, lit, TOP)
			Green.moonlit(b, Color3.new(0.34, 0.27, 0.5), Color3.new(0.9, 0.84, 1))
			return b:build({ smooth = 35, name = "SnailHouse", material = NEON })
		end,
		bigLit = function()
			local b, lit = Mesh.new(), Mesh.new()
			house(b, lit, TOP)
			-- lanterns on the way up to it
			for i = 0, 4 do
				lit:blob(Vector3.one * 1.7, 1, cf(on(0.5 + i * 0.27, -9) + v3(0, 2.6, 0)), Color3.new(1, 1, 1))
			end
			return lit:build({ smooth = 30, name = "SnailLit", material = Enum.Material.Neon, color = c(176, 128, 74) })
		end,
		bigEye = function()
			local b = Mesh.new()
			eye(b, S * 0.42, S * 0.026, BODY, CREAM)
			Green.moonlit(b, LOW, HIGH)
			return b:build({ smooth = 80, name = "SnailEye", material = NEON })
		end,
	}
end
Snail.EYES =
	{ cf(-0.09 * S, 0.7 * S, -0.98 * S) * ang(-0.1, 0, 0.22), cf(0.09 * S, 0.7 * S, -0.98 * S) * ang(-0.1, 0, -0.22) }

-- ---------------------------------------------------------------- the small ones, about one stud long
function Snail.small(): { [string]: () -> MeshPart? }
	return {
		smallBody = function()
			local b = Mesh.new()
			foot(b, CFrame.identity, 0.62, c(224, 190, 170), 12)
			b:shade({ low = 0.8, high = 1.08, grain = 0.05 })
			return b:build({ smooth = 80, name = "SmallSnail" })
		end,
		smallShell = function()
			local b = Mesh.new()
			shell(b, cf(0, 0.4, 0.06), 0.66, c(244, 176, 92), c(214, 92, 84), 10)
			b:shade({ low = 0.8, high = 1.08, grain = 0.05 })
			return b:build({ smooth = 70, name = "SmallShell" })
		end,
		smallEye = function()
			local b = Mesh.new()
			eye(b, 0.3, 0.026, c(224, 190, 170), CREAM)
			return b:build({ smooth = 80, name = "SmallEye" })
		end,
	}
end

return Snail
