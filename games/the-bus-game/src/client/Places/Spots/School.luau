--!strict
--!native
--[[ Oak School (plc_01), on its hill. What you remember: the oak was there first. The school is built around its trunk, the
bell hangs from its lowest branch over the yard, and in the fork there is a hut with a light where somebody always reads.
The kids stand in front of an iron gate; the building is far enough back that nine of them can queue. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Block = require(Places.Kit.Block)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local WALL, TRIM, IRON = c(104, 146, 138), c(240, 226, 198), c(54, 68, 74)
local TILES = { c(190, 100, 66), c(172, 86, 62), c(204, 116, 72), c(158, 80, 66) }
local BARK, LEAF, CHALK = c(122, 88, 72), c(190, 132, 56), c(236, 230, 220)
local BRASS = c(226, 168, 84)
local FRONT = -22 -- the front wall
local OAK = v3(-15.5, 0, -17)
local BELL = v3(-4.6, 20.6, -9)

function Spot.land(): (number, number) -> number
	return Yard.land(12, 9, 0.6)
end

-- the trunk: not round, with roots that hold on to the ground
function Spot.oak(s: Set)
	s:put("wood", function(b)
		local rings, cols = {}, {}
		local n = 22
		for j = 0, 13 do
			local y = -0.8 + j * 1.9
			local t = math.clamp(y / 24, 0, 1)
			local lean = v3(sin(t * 2.4) * 1.6, 0, sin(t * 3) * 0.9)
			local ring = {}
			for i = 1, n do
				local a = -i / n * 2 * pi
				local flare = math.exp(-math.max(y, 0) / 2.2)
				local root = math.max(0, cos(a * 5 + 0.6)) ^ 2
				local r = 3.5 * (1 - t * 0.3)
					+ flare * (1 + root * 3.6)
					+ sin(a * 9 + y * 0.25) * 0.2
					+ noise(cos(a) * 1.4, y * 0.16, sin(a) * 1.4) * 0.9
					+ math.max(0, t - 0.78) * 7
				ring[i] = OAK + lean + v3(cos(a) * r, y, sin(a) * r)
			end
			rings[j + 1] = ring
			cols[j + 1] = vary(BARK, 0.86 + noise(j * 0.7, 2) * 0.3)
		end
		b:loft(rings, cols)
		-- limbs: the long one carries the bell
		local function limb(points: { Vector3 }, r: number)
			b:tube(Mesh.curve(points, 5), function(t)
				return r * (1 - t * 0.78)
			end, 9, BARK)
		end
		local top = OAK + v3(1.2, 19, 0.6)
		limb({ top - v3(0, 4, 0), top + v3(4.5, 1.6, 3), v3(-5, 23.4, -9), v3(3, 24.4, -4), v3(10, 28, -3) }, 1.9)
		limb({ top, top + v3(4, 6, -1), v3(-3, 33, -20), v3(6, 38, -22) }, 1.8)
		limb({ top, top + v3(-3, 7, 1), v3(-21, 32, -12), v3(-26, 38, -9) }, 1.8)
		limb({ top - v3(0, 1, 0), top + v3(-6, 3, 3), v3(-28, 25, -8), v3(-35, 29, -5) }, 1.5)
		limb({ top, top + v3(0, 8, 5), v3(-12, 34, -4), v3(-9, 40, 2) }, 1.4)
		-- a branch that has been cut, a hole with a rim
		limb({ OAK + v3(2.6, 9, 2), OAK + v3(4.6, 10.6, 3.4) }, 1)
	end, nil, { low = 0.7, high = 1.02, under = 0.28, grain = 0.22 })
	-- the crown
	local b = Craft.new()
	local list = {
		{ -14, 39, -14, 15 },
		{ -4, 41, -18, 14 },
		{ -24, 38, -11, 13 },
		{ 6, 37, -22, 13 },
		{ -33, 31, -7, 12 },
		{ -10, 38, -2, 13 },
		{ 4, 34, -8, 12 },
		{ 12, 31, -4, 11 },
		{ -20, 33, -3, 11 },
		{ -27, 43, -16, 12 },
		{ -14, 47, -11, 14 },
		{ -2, 47, -12, 12 },
		{ -38, 27, -4, 8 },
		{ 17, 28, -1, 8 },
		{ -23, 47, -7, 11 },
		{ -16, 33, 1, 8 },
		{ -6, 33, -14, 9 },
		{ 10, 35, -14, 9 },
		{ -30, 37, -16, 9 },
		{ -1, 35, 1, 8 },
	}
	for i, q in list do
		Craft.rest()
		local t = hash(i, 3)
		Yard.clump(
			b,
			v3(q[1], q[2], q[3]),
			v3(q[4], q[4] * 0.64, q[4]) * 1.3,
			LEAF:Lerp(if t > 0.6 then c(206, 104, 54) elseif t > 0.3 then c(214, 164, 70) else c(140, 142, 66), 0.55),
			240,
			i * 5 + 3,
			1
		)
	end
	b:shade({ low = 0.62, high = 1.1, under = 0.16, grain = 0.08, tint = c(130, 90, 60) })
	s:lay("leaf", b)
	-- the hut in the fork
	Block.new(s, cf(-23.6, 23.4, -9.4) * ang(0, 0.24, 0.03), {
		w = 6.4,
		h = 5,
		d = 6,
		peak = 3.6,
		wall = c(178, 118, 78),
		trim = TRIM,
		roof = TILES,
		round = true,
		base = 0,
		thin = 0.5,
		over = 0.8,
		row = 0.8,
		front = { { 0, 2.7, 2.6, 2.8, { frame = TRIM, pane = { who = "owl", seed = 3 }, sill = false } } },
		right = { { 0, 2.7, 2, 2.4, { frame = TRIM, pane = { seed = 5 }, sill = false } } },
	})
	s:put("wood", function(b2)
		b2:box(v3(9, 0.5, 8.6), 0.14, cf(-23.4, 23.1, -11.6) * ang(0, 0.24, 0.03), c(150, 104, 76))
		for i = 0, 6 do
			b2:box(v3(0.2, 1.9, 0.2), 0.04, cf(-27.6 + i * 1.4, 24.2, -7.2 + i * -0.34 + 0.4), TRIM)
		end
		b2:box(v3(8.8, 0.2, 0.26), 0.04, cf(-23.4, 25.1, -7.7) * ang(0, 0.24, 0.03), TRIM)
		-- a rope ladder
		for i = 0, 15 do
			b2:box(v3(1.8, 0.16, 0.3), 0.04, cf(-20.4, 1.4 + i * 1.42, -7.6), c(196, 146, 96))
		end
		for _, e in { -0.8, 0.8 } do
			b2:tube(
				{ v3(-20.4 + e, 0.3, -7.4), v3(-20.4 + e, 12, -7.7), v3(-20.4 + e, 23.2, -7.6) },
				0.07,
				4,
				c(214, 190, 140)
			)
		end
	end)
end

function Spot.building(s: Set)
	local function win(o: { [string]: any }): any
		o.frame = TRIM
		return o
	end
	local DOOR = { -3.4, 3.4, 0, 8.8 }
	Block.new(s, cf(3, 0, FRONT), {
		w = 24,
		h = 16,
		d = 20,
		peak = 11.5,
		wall = WALL,
		trim = TRIM,
		roof = TILES,
		round = true,
		holes = { { DOOR[1] - 3, DOOR[2] - 3, DOOR[3], DOOR[4] } },
		front = {
			{ -8.4, 5.2, 3.4, 4.4, win({ pane = { who = "moth", seed = 2 }, box = true, bloom = c(222, 150, 80) }) },
			{ 6.4, 5.2, 3.4, 4.4, win({ pane = { seed = 3 }, box = true, bloom = c(222, 150, 80) }) },
			{ -7, 13, 3, 4, win({ pane = { seed = 5 } }) },
			{ 7, 13, 3, 4, win({ pane = { who = "duckling", seed = 6 } }) },
			{ 0, 13.4, 4, 4.6, win({ pane = { who = "cat", seed = 4 }, bars = 2 }) },
		},
		right = { { -3, 5, 3.4, 4.4, win({ pane = { seed = 7 } }) }, { 4, 5, 3.4, 4.4, win({ pane = { seed = 8 } }) } },
	})
	-- the classrooms: a long low wing with tall windows, everything on the sills
	Block.new(s, cf(26, 0, FRONT - 3), {
		w = 24,
		h = 11.5,
		d = 15,
		peak = 8.6,
		along = true,
		wall = WALL,
		trim = TRIM,
		roof = TILES,
		round = true,
		front = {
			{ -7.4, 5.8, 5.4, 6, win({ pane = { who = "teacher", seed = 9 }, bars = 2 }) },
			{ 0, 5.8, 5.4, 6, win({ pane = { who = "frog", seed = 11 }, bars = 2 }) },
			{ 7.4, 5.8, 5.4, 6, win({ pane = { who = "hare", seed = 10 }, bars = 2 }) },
		},
		right = { { 0, 5.6, 5, 5.6, win({ pane = { seed = 12 }, bars = 2 }) } },
	})
	-- and one on the other side of the oak
	Block.new(s, cf(-30, 0, FRONT - 3), {
		w = 18,
		h = 11.5,
		d = 15,
		peak = 8.6,
		along = true,
		wall = WALL,
		trim = TRIM,
		roof = TILES,
		round = true,
		front = {
			{ -4.6, 5.8, 5.4, 6, win({ pane = { who = "hedgehog", seed = 13 }, bars = 2 }) },
			{ 3, 5.8, 5.4, 6, win({ pane = { who = "mouse", seed = 14 }, bars = 2 }) },
		},
		left = { { 0, 5.6, 5, 5.6, win({ pane = { seed = 15 }, bars = 2 }) } },
	})
	Block.chimney(s, cf(31, 17.6, FRONT - 12), 8, 2.2, 0.7)
	-- the way in: two wide open doors, a half round window over them, three steps
	House.hall(s, cf(0, 0.4, FRONT), c(206, 150, 90), c(190, 134, 80), {
		c(70, 122, 130),
		c(200, 90, 66),
		c(222, 164, 62),
		c(110, 146, 84),
	})
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			b:box(v3(0.8, 9.4, 0.9), 0.12, cf(e * 3.7, 4.7, FRONT + 0.2), TRIM)
			local leaf = cf(e * 3.3, 0.5, FRONT + 0.5) * ang(0, e * -1.9, 0)
			b:box(v3(3.2, 8, 0.36), 0.1, leaf * cf(-e * 1.6, 4, 0), c(178, 74, 58))
			b:box(v3(2.4, 2.6, 0.2), 0.08, leaf * cf(-e * 1.6, 2, 0.2), c(152, 60, 52))
			b:box(v3(2.4, 2.6, 0.2), 0.08, leaf * cf(-e * 1.6, 5.8, 0.2), c(152, 60, 52))
			-- posts of the porch
			b:lathe(
				{ v2(0.55, 0), v2(0.55, 0.5), v2(0.4, 0.8), v2(0.34, 7.6), v2(0.6, 8.2), v2(0.6, 8.6) },
				10,
				cf(e * 5, 0.8, FRONT + 5),
				TRIM
			)
		end
		b:box(v3(8.2, 0.8, 0.8), 0.14, cf(0, 9.3, FRONT + 0.2), TRIM)
		-- the porch roof with a gable, an acorn in it
		for _, e in { -1, 1 } do
			for j = 0, 4 do
				for i = 0, 5 do
					House.tile(
						b,
						cf(e * (0.5 + i * 1.16), 12.9 - i * 0.55, FRONT + 0.7 + j * 1.15) * ang(0, 0, -e * 0.45),
						1.34,
						1.4,
						0.28,
						vary(TILES[1 + (i + j) % 4], 0.86 + hash(i, j + e) * 0.3),
						true
					)
				end
			end
			b:box(v3(7.2, 0.6, 0.4), 0.1, cf(e * 3, 11.3, FRONT + 5.9) * ang(0, 0, -e * 0.45), TRIM)
		end
		b:box(v3(11.4, 0.7, 0.7), 0.12, cf(0, 9.6, FRONT + 5.3), TRIM)
	end)
	s:put("stone", function(b)
		for i = 0, 2 do
			b:box(v3(12.4 - i * 1.1, 0.36, 7.6 - i * 1.1), 0.12, cf(0, 0.14 + i * 0.32, FRONT + 3), c(196, 180, 168))
		end
	end)
	s:put("plain", function(b)
		Spot.acorn(b, cf(0, 10.9, FRONT + 5.7), 0.9)
		-- the clock in the gable
		b:lathe(
			{ v2(2.4, 0), v2(2.4, 0.3), v2(2, 0.4), v2(1.9, 0.2), v2(0, 0.2) },
			28,
			cf(3, 21.4, FRONT + 0.1) * ang(pi / 2, 0, 0),
			{
				TRIM,
				TRIM,
				TRIM,
				c(250, 236, 204),
				c(250, 236, 204),
			}
		)
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			b:box(
				v3(0.12, 0.34, 0.06),
				0.02,
				cf(3 + sin(a) * 1.56, 21.4 + cos(a) * 1.56, FRONT + 0.34) * ang(0, 0, -a),
				IRON
			)
		end
		b:box(v3(0.2, 1.3, 0.08), 0.03, cf(3, 21.4, FRONT + 0.4) * ang(0, 0, -1.9) * cf(0, 0.5, 0), IRON)
		b:box(v3(0.26, 0.9, 0.08), 0.03, cf(3, 21.4, FRONT + 0.44) * ang(0, 0, 2.2) * cf(0, 0.36, 0), IRON)
		-- things kids have made, hung over the sills: paper stars and moons
		for i = 0, 11 do
			local x = 17 + i * 1.6
			b:tube({ v3(x, 11, FRONT - 2.4), v3(x, 9.8 - hash(i, 1), FRONT - 2.4) }, 0.03, 3, TRIM)
			b:blob(
				v3(0.7, 0.7, 0.12),
				1,
				cf(x, 9.4 - hash(i, 1), FRONT - 2.4),
				({ c(222, 164, 62), c(200, 90, 66), c(120, 170, 170) })[1 + i % 3]
			)
		end
	end)
end

function Spot.acorn(b: B, at: CFrame, k: number)
	b:blob(v3(1.5, 1.9, 1.5) * k, 2, at, BRASS, function(d)
		return if d.Y < -0.7 then 1.12 else 1
	end)
	b:blob(v3(1.8, 0.9, 1.8) * k, 2, at * cf(0, 0.62 * k, 0), c(150, 96, 58))
	b:tube({ at * v3(0, 1 * k, 0), at * v3(0.16 * k, 1.6 * k, 0) }, 0.12 * k, 5, c(150, 96, 58))
end

-- the gate to the street: two pillars, an iron arch with leaves and an acorn, a lamp on each side
function Spot.gate(s: Set)
	s:put("brick", function(b)
		for _, e in { -1, 1 } do
			b:box(v3(2, 7.4, 2), 0.12, cf(e * 5.6, 3.6, 5.4), c(168, 104, 84))
		end
	end)
	s:put("stone", function(b)
		for _, e in { -1, 1 } do
			b:box(v3(2.6, 0.5, 2.6), 0.16, cf(e * 5.6, 7.5, 5.4), c(200, 184, 170))
			b:box(v3(2.4, 0.9, 2.4), 0.16, cf(e * 5.6, 0.4, 5.4), c(180, 164, 156))
		end
	end)
	s:put("metal", function(b)
		for _, r in { 0, 1.3 } do
			local path = {}
			for i = 0, 20 do
				local a = pi - i / 20 * pi
				path[i + 1] = v3(cos(a) * (5.6 + r * 0.2), 7.8 + sin(a) * (3.6 + r), 5.4)
			end
			b:tube(path, 0.15, 6, IRON)
		end
		for i = 1, 11 do
			local a = pi - i / 12 * pi
			b:tube(
				{ v3(cos(a) * 5.6, 7.8 + sin(a) * 3.6, 5.4), v3(cos(a) * 5.86, 7.8 + sin(a) * 4.9, 5.4) },
				0.08,
				4,
				IRON
			)
		end
		-- the railings: iron spears between low walls
		for _, e in { -1, 1 } do
			for i = 0, 25 do
				local x = e * (7.6 + i * 1.1)
				b:tube({ v3(x, 0.8, 5.4), v3(x, 4.2 + (i % 2) * 0.3, 5.4) }, 0.08, 4, IRON)
				b:blob(v3(0.24, 0.5, 0.24), 0, cf(x, 4.5 + (i % 2) * 0.3, 5.4), BRASS)
			end
			b:tube({ v3(e * 6.6, 3.7, 5.4), v3(e * 35.6, 3.7, 5.4) }, 0.09, 4, IRON)
		end
	end)
	s:put("stone", function(b)
		for _, e in { -1, 1 } do
			for i = 0, 12 do
				b:box(
					v3(2.14, 0.95, 1),
					0.14,
					cf(e * (7.8 + i * 2.2), 0.42, 5.4),
					vary(c(180, 164, 156), 0.84 + hash(i, e) * 0.24)
				)
			end
		end
	end)
	s:put("leaf", function(b)
		for i = 0, 25 do
			local a = pi - (i + 0.5) / 26 * pi
			local at = cf(cos(a) * 5.9, 7.8 + sin(a) * 4.9, 5.4 + (hash(i, 2) - 0.5) * 0.7)
			b:blob(
				v3(0.9, 0.24, 0.6),
				1,
				at * ang(hash(i, 3) * 2, hash(i, 4) * 6, a),
				(if i % 3 == 0 then c(206, 104, 54) elseif i % 3 == 1 then c(214, 164, 70) else c(140, 142, 66))
			)
		end
	end)
	s:put("plain", function(b)
		Spot.acorn(b, cf(0, 13.2, 5.4), 0.95)
	end)
	for _, e in { -1, 1 } do
		local at = v3(e * 5.6, 7.7, 5.4)
		s:put("metal", function(b)
			for i = 0, 3 do
				local a = i / 4 * 2 * pi + pi / 4
				b:tube({ v3(cos(a) * 0.42, 0, sin(a) * 0.42), v3(cos(a) * 0.62, 1.5, sin(a) * 0.62) }, 0.07, 4, IRON)
			end
			b:lathe({ v2(0.95, 1.45), v2(0.86, 1.62), v2(0.26, 2.2), v2(0.14, 2.5), v2(0, 2.52) }, 8, nil, IRON)
		end, cf(at))
		s:put("glow", function(b)
			b:lathe({ v2(0.36, 0.05), v2(0.52, 1.44) }, 8, cf(at), c(250, 206, 136))
		end, nil, { low = 1, high = 1, under = 0, grain = 0 })
		s:lamp(at + v3(0, 0.8, 0), 10, Yard.LIGHT, 0.4)
		table.insert(s.posts, at + v3(-e * 0.4, 0.4, 1.4))
	end
end

function Spot.yard(s: Set)
	local land = Spot.land()
	Yard.ground(s, land, function(x, z)
		return if z > -19 and z < 5 and math.abs(x + 2) < 27 then c(186, 158, 124) else nil
	end)
	Yard.pavement(s, -46, 44, 6.6, c(200, 182, 162))
	-- the yard is of old bricks; under the oak they are lifted by the roots
	s:put("stone", function(b)
		for j = 0, 13 do
			for i = 0, 15 do
				local t = hash(i, j)
				local x, z = -26 + i * 3.3 + (j % 2) * 1.6, -18 + j * 1.62
				if (v2(x, z) - v2(OAK.X, OAK.Z)).Magnitude < 6 then
					continue
				end
				local near = math.max(0, 1 - (v2(x, z) - v2(OAK.X, OAK.Z)).Magnitude / 13)
				b:box(
					v3(3.2, 0.3, 1.54),
					0.05,
					cf(x, -0.12 + near * t * 0.4, z) * ang((t - 0.5) * near * 0.3, 0, (hash(j, i) - 0.5) * near * 0.3),
					vary(c(222, 186, 150), 0.84 + t * 0.2)
				)
			end
		end
	end, nil, { low = 1, high = 1, under = 0.1, grain = 0.08 })
	-- chalk: squares to hop on, a sun, a bus
	s:put("plain", function(b)
		local y = 0.07
		local function line(points: { Vector2 }, at: CFrame, closed: boolean?)
			local path: { Vector3 } = {}
			for i, p in points do
				path[i] = at * v3(p.X, 0, p.Y)
			end
			if closed then
				table.insert(path, path[1])
			end
			for i = 1, #path - 1 do
				local a, d = path[i], path[i + 1]
				b:box(
					v3(0.15, 0.03, (a - d).Magnitude),
					0.01,
					CFrame.lookAt((a + d) / 2, d),
					vary(CHALK, 0.9 + hash(i, a.X) * 0.1)
				)
			end
		end
		local hop = cf(11, y, -1) * ang(0, 0.14, 0)
		for _, q in { { 0, 0 }, { 0, -2 }, { -1, -4 }, { 1, -4 }, { 0, -6 }, { -1, -8 }, { 1, -8 }, { 0, -10 } } do
			local x, z = q[1] :: number, q[2] :: number
			line(
				{ v2(x - 0.95, z - 0.95), v2(x + 0.95, z - 0.95), v2(x + 0.95, z + 0.95), v2(x - 0.95, z + 0.95) },
				hop,
				true
			)
		end
		local sun = cf(-9.5, y, -2.6)
		local round = {}
		for i = 0, 15 do
			local a = i / 16 * 2 * pi
			round[i + 1] = v2(cos(a) * 1.5, sin(a) * 1.5)
			if i % 2 == 0 then
				line({ v2(cos(a) * 1.9, sin(a) * 1.9), v2(cos(a) * 2.7, sin(a) * 2.7) }, sun)
			end
		end
		line(round, sun, true)
		local bus = cf(18.4, y, 0.4) * ang(0, -0.1, 0)
		line({ v2(-2.6, 1), v2(-2.6, -1), v2(-2.2, -1.5), v2(2.6, -1.5), v2(2.6, 1) }, bus, true)
		for i = 0, 2 do
			line(
				{ v2(-1.9 + i * 1.5, -0.9), v2(-0.9 + i * 1.5, -0.9), v2(-0.9 + i * 1.5, 0), v2(-1.9 + i * 1.5, 0) },
				bus,
				true
			)
		end
		for _, x in { -1.5, 1.5 } do
			local w = {}
			for i = 0, 8 do
				local a = i / 9 * 2 * pi
				w[i + 1] = v2(x + cos(a) * 0.5, 1.4 + sin(a) * 0.5)
			end
			line(w, bus, true)
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.1 })
	-- a bench around the trunk is where the bags lie; a seesaw; a bicycle against the railings
	s:put("wood", function(b)
		for i = 0, 6 do
			local a = 0.1 + i * 0.42
			local at = cf(OAK.X + cos(a) * 6.9, 0, OAK.Z + sin(a) * 6.9) * ang(0, -a + pi / 2, 0)
			b:box(v3(2.7, 0.26, 1.4), 0.08, at * cf(0, 1.6, 0), vary(c(190, 128, 84), 0.9 + hash(i, 1) * 0.2))
			b:box(v3(0.3, 1.5, 1), 0.06, at * cf(-1, 0.8, 0), IRON)
		end
		local at = cf(23, 0, -9) * ang(0, 0.5, 0)
		b:box(v3(9, 0.36, 1), 0.1, at * cf(0, 1.9, 0) * ang(0, 0, 0.2), c(222, 164, 62))
		b:extrude({ v2(-0.9, 0), v2(0.9, 0), v2(0.2, 1.8), v2(-0.2, 1.8) }, 0.9, 0.08, at, c(178, 74, 58))
		for _, e in { -1, 1 } do
			b:box(v3(0.2, 1, 0.9), 0.05, at * cf(e * 3.4, 1.9 + e * 0.68 + 0.6, 0), c(178, 74, 58))
		end
	end)
	s:put("soft", function(b)
		-- school bags on the bench
		for i, q in
			{ { 0.3, c(200, 90, 66) }, { 0.75, c(70, 122, 130) }, { 1.55, c(222, 164, 62) }, { 1.9, c(110, 146, 84) } }
		do
			local a = q[1] :: number
			local col = q[2] :: Color3
			local at = cf(OAK.X + cos(a) * 6.8, 1.72, OAK.Z + sin(a) * 6.8) * ang(0, -a + pi / 2 + hash(i, 2), 0)
			b:box(v3(1.3, 1.4, 0.7), 0.24, at * cf(0, 0.7, 0), col)
			b:box(v3(1.24, 0.66, 0.3), 0.14, at * cf(0, 1.04, 0.32), vary(col, 0.84))
			b:box(v3(0.26, 0.26, 0.1), 0.04, at * cf(0, 0.72, 0.46), BRASS)
		end
		-- heaps of leaves
		for i, q in { { -6.8, 1.4, 1.5 }, { 27, 2, 1.8 }, { 14, -15, 1.4 }, { -27, 0.6, 2 } } do
			for k = 0, 21 do
				local a, r = hash(k, i) * 6.28, math.sqrt(hash(i, k)) * q[3]
				b:blob(
					v3(0.9, 0.16, 0.6),
					0,
					cf(q[1] + cos(a) * r, 0.12 + (q[3] - r) * 0.42, q[2] + sin(a) * r)
						* ang(hash(k, 5) - 0.5, hash(k, 6) * 6, hash(k, 7) - 0.5),
					({ c(206, 104, 54), c(214, 164, 70), c(186, 122, 56) })[1 + k % 3]
				)
			end
		end
	end)
	s:put("metal", function(b)
		local at = cf(12.6, 0, 3.6) * ang(0.16, 0.05, 0)
		local red = c(190, 76, 60)
		for _, x in { -1.7, 1.7 } do
			local ring = {}
			for i = 0, 18 do
				local a = i / 18 * 2 * pi
				ring[i + 1] = at * v3(x + cos(a) * 1.15, 1.2 + sin(a) * 1.15, 0)
			end
			b:tube(ring, 0.1, 5, IRON)
			for i = 0, 5 do
				local a = i / 6 * pi
				b:tube({
					at * v3(x + cos(a) * 1.1, 1.2 + sin(a) * 1.1, 0),
					at * v3(x - cos(a) * 1.1, 1.2 - sin(a) * 1.1, 0),
				}, 0.025, 3, TRIM)
			end
		end
		for _, q in
			{
				{ v3(-1.7, 1.2, 0), v3(-0.9, 2.9, 0) },
				{ v3(-0.9, 2.9, 0), v3(1.3, 2.9, 0) },
				{ v3(-1.7, 1.2, 0), v3(0.1, 1.1, 0) },
				{ v3(0.1, 1.1, 0), v3(-0.95, 3.3, 0) },
				{ v3(0.1, 1.1, 0), v3(1.3, 2.9, 0) },
				{ v3(1.7, 1.2, 0), v3(1.2, 3.6, 0) },
				{ v3(1.2, 3.6, -0.7), v3(1.2, 3.6, 0.7) },
			}
		do
			b:tube({ at * q[1], at * q[2] }, 0.1, 6, red)
		end
		b:blob(v3(1, 0.34, 0.6), 1, at * cf(-1, 3.4, 0), c(120, 76, 56))
	end)
	Yard.grass(
		s,
		land,
		{ { -31, 2, 3 }, { 33, 2, 3 }, { -36, -8, 5 }, { 40, -6, 4 }, { -40, 8, 3 }, { 30, 7.4, 2 } },
		6,
		{
			c(250, 236, 206),
			c(230, 150, 90),
		}
	)
	Yard.bush(s, v3(-29, 0, -3.4), 2.4, c(120, 138, 72), c(206, 100, 84), 3)
	Yard.bush(s, v3(29.6, 0, -16), 2.2, c(120, 138, 72), nil, 4)
	Yard.tree(s, v3(45, 0, -16), { tall = 17, wide = 15, col = c(206, 116, 60), seed = 4 })
	Yard.tree(s, v3(-50, 0, -14), { tall = 16, wide = 14, col = c(176, 150, 66), seed = 8 })
	Yard.hills(s, land, { from = -58, houses = 7, trees = 54, seed = 11, orchard = true })
end

function Spot.carve(s: Set, _: Color3, _: string)
	Spot.oak(s)
	Spot.building(s)
	Spot.gate(s)
	Spot.yard(s)
end

function Spot.pieces(_: Color3, _: string): { [string]: () -> MeshPart? }
	return {
		-- the bell on its bracket, with the rope that hangs down to the height of a teacher
		Bell = function()
			return Craft.piece("Bell", "metal", function(b)
				b:tube({ v3(0, 0, 0), v3(0, -0.8, 0) }, 0.16, 5, IRON)
				b:lathe({
					v2(1.5, -3.4),
					v2(1.62, -3.3),
					v2(1.2, -2.6),
					v2(1.02, -1.6),
					v2(0.8, -1),
					v2(0.3, -0.76),
					v2(0, -0.74),
				}, 18, nil, BRASS)
				b:blob(Vector3.one * 0.7, 1, cf(0, -3.5, 0), IRON)
				b:tube({ v3(0, -3.6, 0), v3(0.1, -9, 0), v3(0, -13.6, 0) }, 0.08, 4, c(214, 190, 140))
				b:blob(v3(0.4, 0.8, 0.4), 1, cf(0, -13.9, 0), c(200, 90, 66))
			end)
		end,
		Leaf = function()
			return Craft.piece("Leaf", "leaf", function(b)
				b:blob(v3(0.9, 0.1, 0.55), 1, nil, c(216, 140, 60))
			end)
		end,
	}
end

function Spot.live(l: Live.Live)
	-- the teacher stands beside the gate, the whole time
	local at = cf(8.2, 0, 8.6) * ang(0, -0.5, 0)
	l.family = l:figure("teacher", l.stop.seed + 5, { grown = true })
	l.inside = (Live.FRAME * cf(0, 0.8, FRONT - 6)).Position
	if l.family then
		l:stand(l.family, at)
	end
	(l :: any).hide = function(self: Live.Live)
		if self.family then
			self:stand(self.family, at)
		end
	end
	(l :: any).greet = function(self: Live.Live)
		if self.family and self.family.wave then
			(self.family.wave :: any)(self.family, 4)
		end
	end
	l:light(v3(0, 6, FRONT + 3), 22, 0.8)
	l:smoke(v3(31.7, 27.6, FRONT - 12), 1)
	-- the bell rings once when the bus comes, then it only sways
	local bell = l:set("Bell", cf(BELL))
	local off = if bell then cf(bell:GetAttribute("Offset") :: Vector3) else CFrame.identity
	local rung = 0
	local was = l.arrived;
	(l :: any).arrived = function(self: Live.Live)
		was(self)
		rung = 1
		self.kit.sound("places_school_bell", self:at(cf(BELL)).Position)
	end
	-- leaves come down one by one
	local leaves = {}
	for i = 1, 9 do
		local p = l:set("Leaf", cf(0, 30, 0))
		if p then
			p.Color = ({ c(255, 255, 255), c(240, 190, 170), c(255, 230, 160) })[1 + i % 3]
			leaves[i] = { p = p, off = cf(p:GetAttribute("Offset") :: Vector3), k = i * 1.73 }
		end
	end
	table.insert(l.steps, function(self: Live.Live, dt: number)
		local t = self.t
		if bell then
			rung *= math.exp(-dt * 0.55)
			bell.CFrame = self:at(cf(BELL) * ang(sin(t * 0.9) * 0.03, 0, sin(t * 3.6) * 0.42 * rung)) * off
		end
		for i, q in leaves do
			local k = (t * 0.11 + q.k) % 1
			local n = math.floor(t * 0.11 + q.k)
			local x, z = -26 + hash(i, n) * 40, -12 + hash(n, i) * 16
			local sway = sin(t * 1.4 + q.k * 5)
			q.p.CFrame = self:at(
				cf(x + sway * 1.6 + k * 5, 30 * (1 - k) + 0.1, z + cos(t * 1.1 + q.k * 3) * 1.1)
					* ang(sway * 0.8, t * 0.7 + q.k, cos(t * 1.7 + q.k) * 0.8)
			) * q.off
		end
	end)
end

return Spot
