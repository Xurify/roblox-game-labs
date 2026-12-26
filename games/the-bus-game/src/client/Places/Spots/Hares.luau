--!strict
--!native
--[[ The Nolans, hares, Cedar Lane (fam_01, red, carrot). What you remember: two tall chimneys like ears, one of them folded
over, and a carrot in the front garden that nobody could pull out yet. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Kit = require(Places.Kit.Bits)
local Live = require(Places.Kit.Live)
local Marks = require(Places.Kit.Marks)
local Yard = require(Places.Kit.Yard)

local Hares = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set

local WALL, TRIM, SOIL = c(244, 218, 168), c(255, 246, 224), c(104, 70, 54)
local W, EAVE, PEAK, D = 11.5, 17, 33.5, 21
Hares.SMOKE = { v3(-5, 46.6, -9), v3(12.6, 36.4, -7.4) }

local function crooked(p: Vector3): Vector3
	local k = math.max(0, p.Y - 9) / 24
	return v3(p.X + sin(p.Y * 0.13) * 0.9 * k + k * k * 0.8, p.Y + p.X * k * 0.03, p.Z + k * k * 0.7)
end

function Hares.land(): (x: number, z: number) -> number
	return Yard.land(44, 3, 2.2)
end

function Hares.carve(s: Set, red: Color3, mark: string)
	local function edge(y: number): (number, number)
		local t = math.clamp((y - EAVE) / (PEAK - EAVE), 0, 1)
		return -W * (1 - t), W * (1 - t)
	end
	local DOOR, UP, HATCH = { -2.3, 2.3, 0, 7.6 }, { -1.9, 1.9, 12, 18.4 }, { -1.5, 1.5, 24, 28 }
	local win = { { -6.8, 4.7, 3.8, 4 }, { 6.8, 4.7, 3.8, 4 }, { -6.6, 14.8, 3, 4 }, { 6.6, 14.8, 3, 4 } }
	local holes = { DOOR, UP, HATCH }
	for _, q in win do
		table.insert(holes, { q[1] - q[3] / 2, q[1] + q[3] / 2, q[2] - q[4] / 2, q[2] + q[4] / 2 })
	end
	-- walls
	s:put("wood", function(b)
		House.clap(b, CFrame.identity, 1.1, PEAK - 0.6, edge, holes, WALL)
		House.clap(b, cf(0, 0, -D) * ang(0, pi, 0), 0, PEAK - 0.6, edge, {}, WALL, 2)
		for _, e in { -1, 1 } do
			House.clap(
				b,
				cf(e * W, 0, -D / 2) * ang(0, e * pi / 2, 0),
				1.1,
				EAVE,
				function()
					return -D / 2, D / 2
				end,
				{ { -7.3, -3.9, 2.7, 6.7 }, { 3.9, 7.3, 2.7, 6.7 }, { -7, -4, 12.8, 16.8 }, { 4, 7, 12.8, 16.8 } },
				WALL
			)
			for _, z in { 0.12, -D } do
				b:box(v3(0.7, EAVE, 0.7), 0.1, cf(e * W, EAVE / 2, z), TRIM)
			end
		end
		b:box(v3(W * 2 + 0.5, 0.6, 0.55), 0.1, cf(0, 10.3, 0.16), TRIM)
		b:box(v3(W * 2 + 0.1, 0.55, 0.5), 0.1, cf(0, 20.6, 0.16) * cf(0, 0, 0), TRIM)
	end, nil, { low = 0.94, high = 1.03, under = 0.16, grain = 0.05 })
	-- a base of field stones
	s:put("stone", function(b)
		for side = -1, 1 do
			local long = if side == 0 then W * 2 else D
			local at = if side == 0 then cf(-W, 0, 0.1) else cf(side * (W + 0.1), 0, 0) * ang(0, pi / 2, 0)
			local x = 0
			local k = 0
			while x < long do
				k += 1
				local w = math.min(1.1 + hash(k, side) * 1.3, long - x)
				local mid = x + w / 2
				if not (side == 0 and math.abs(mid - W) < 2.6) and w > 0.2 then
					b:box(
						v3(w - 0.07, 1.25, 0.7),
						0.16,
						at * cf(mid, 0.55, 0),
						vary(c(196, 176, 166), 0.8 + hash(k, 4) * 0.3)
					)
				end
				x += w
			end
		end
	end)
	-- roof: red shingles, a cream board along the front edge
	s:put("wood", function(b)
		local reds = { red, vary(red, 0.84), vary(red, 1.14), c(196, 96, 72) }
		for _, e in { -1, 1 } do
			local at = cf(0, 0, -D / 2) * ang(0, e * pi / 2, 0)
			House.shingles(b, at, {
				v2(EAVE - 1.9, W + 2.3),
				v2(EAVE - 0.7, W + 0.9),
				v2((EAVE + PEAK) / 2, W / 2 + 0.1),
				v2(PEAK + 0.5, 0),
			}, -D / 2 - 1.6, D / 2 + 1.6, reds, { round = true, row = 1.5, wide = 1.5, moss = 0.12 })
		end
		for _, e in { -1, 1 } do
			for _, z in { 1.45, -D - 1.45 } do
				local a, d = v3(e * (W + 0.5), EAVE - 0.8, z), v3(0, PEAK + 0.1, z)
				b:box(v3(0.42, 0.95, (a - d).Magnitude + 0.4), 0.1, CFrame.lookAt((a + d) / 2, d) * ang(0, 0, 0), TRIM)
			end
		end
		for i = 0, 11 do
			b:box(v3(1, 0.5, 2.1), 0.2, cf(0, PEAK + 0.72, 1.4 - i * 2.08), vary(red, 0.8 + hash(i, 1) * 0.2))
		end
		-- a beam with a pulley over the attic door
		b:box(v3(0.5, 0.6, 3.6), 0.1, cf(0, 30.2, 1.5), c(140, 92, 62))
	end, nil, { low = 0.82, high = 1.08, under = 0.3, grain = 0.06 })
	s:put("plain", function(b)
		b:lathe(
			{ v2(0.2, -0.16), v2(0.55, -0.16), v2(0.4, 0), v2(0.55, 0.16), v2(0.2, 0.16) },
			14,
			cf(0, 29.4, 2.8) * ang(0, 0, pi / 2),
			c(214, 160, 82)
		)
		b:tube({ v3(0.42, 29.4, 2.8), v3(0.42, 24.4, 2.8) }, 0.05, 4, c(222, 200, 160))
		b:tube({ v3(0.42, 24.4, 2.8), v3(0.42, 24, 2.8), v3(0.2, 23.8, 2.8) }, 0.09, 5, c(80, 84, 100))
	end)
	-- the ears
	s:put("wood", function(b)
		local bricks = { c(206, 116, 88), c(188, 98, 78), c(222, 136, 100) }
		local up, over = {}, {}
		for i = 0, 25 do
			local t = i / 25
			up[i + 1] = cf(-5 - t * t * 1.6, 23.6 + i * 0.88, -9) * ang(0, 0, t * 0.12)
		end
		local p, a = v3(5, 23.6, -9), 0
		for i = 0, 27 do
			-- straight at first, then it folds over to the side and a bit forward
			a = -2.35 * Yard.smooth(0.42, 0.8, i / 27) - 0.05
			local turn = CFrame.fromAxisAngle(v3(-0.28, 0, 1).Unit, a)
			over[i + 1] = cf(p) * turn
			p += turn.UpVector * 0.88
		end
		local function size(t: number): Vector2
			local k = 2.5 + sin(math.min(t * 1.25, 1) * pi) * 1.1 - t * 0.5
			return v2(k, 2.3)
		end
		House.stack(b, up, size, bricks, c(236, 214, 180), c(244, 176, 158))
		House.stack(b, over, size, bricks, c(236, 214, 180), c(244, 176, 158))
	end)
	-- windows with rooms
	local curtain = c(255, 236, 206)
	House.window(s, cf(win[1][1], win[1][2], 0), win[1][3], win[1][4], {
		shutter = red,
		box = true,
		bloom = c(250, 176, 60),
		room = { kind = "kitchen", wall = c(240, 200, 130), two = c(230, 170, 106), seed = 2 },
		seed = 3,
	})
	House.window(s, cf(win[2][1], win[2][2], 0), win[2][3], win[2][4], {
		shutter = red,
		box = true,
		bloom = c(250, 240, 220),
		curtain = curtain,
		room = { kind = "books", wall = c(150, 188, 168), two = c(130, 170, 154) },
		seed = 5,
	})
	House.window(s, cf(win[3][1], win[3][2], 0), win[3][3], win[3][4], {
		shutter = red,
		curtain = c(240, 150, 120),
		room = { kind = "beds", wall = c(240, 190, 160), two = c(250, 214, 184) },
	})
	House.window(
		s,
		cf(win[4][1], win[4][2], 0),
		win[4][3],
		win[4][4],
		{ shutter = red, curtain = c(150, 190, 190), room = { kind = "plain", wall = c(188, 206, 180) } }
	)
	House.window(s, cf(0, 15.2, 0), 3.8, 6.4, {
		shutter = red,
		curtain = curtain,
		sill = false,
		room = { kind = "beds", wall = c(236, 196, 150), two = c(226, 176, 128) },
	})
	House.window(
		s,
		cf(0, 26, 0),
		3,
		4,
		{ room = { kind = "plain", wall = c(206, 150, 100), two = c(190, 134, 90), dim = 0.9 }, sill = true }
	)
	for _, e in { -1, 1 } do
		for i, x in { -5.6, 5.6 } do
			local at = cf(e * W, 0, -D / 2) * ang(0, e * pi / 2, 0)
			House.window(s, at * cf(x, 4.7, 0), 3.4, 4, {
				shutter = red,
				curtain = if i == 1 then curtain else nil,
				room = { kind = if i == e then "kitchen" else "books", wall = c(238, 200, 140), seed = i },
			})
			House.window(s, at * cf(x * 0.98, 14.8, 0), 3, 4, {
				shutter = red,
				curtain = if i == 2 then c(240, 150, 120) else nil,
				room = { kind = "beds", wall = c(196, 206, 196), dim = if i == 1 then 1 else 0.6 },
			})
		end
	end
	-- a little balcony under the upper door: in the boat you step onto it
	s:put("wood", function(b)
		b:box(v3(5.6, 0.36, 1.7), 0.08, cf(0, 11.8, 0.9), TRIM)
		for _, e in { -1, 1 } do
			b:tube(
				Mesh.curve({ v3(e * 2.3, 11.6, 1.5), v3(e * 2.3, 10.8, 0.7), v3(e * 2.3, 10, 0.2) }, 4),
				0.16,
				6,
				TRIM
			)
		end
	end)
	House.flowers(s, cf(-2.1, 12.2, 1.2), 1.2, c(250, 176, 60), 8)
	House.flowers(s, cf(2.1, 12.2, 1.2), 1.2, c(226, 86, 72), 9)
	House.hall(
		s,
		CFrame.identity,
		c(244, 206, 146),
		c(234, 180, 116),
		{ c(70, 132, 130), red, c(250, 180, 70), c(120, 160, 90) }
	)
	-- the frame of the door and a hood with its own small roof
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			b:box(v3(0.6, 7.9, 0.8), 0.12, cf(e * 2.6, 3.95, 0.16), TRIM)
			b:tube(Mesh.curve({ v3(e * 2.7, 6.3, 0.3), v3(e * 2.7, 7.3, 1.4), v3(e * 2.7, 8.7, 2.5) }, 5), 0.2, 6, TRIM)
			House.shingles(
				b,
				cf(0, 0, 1.5) * ang(0, e * pi / 2, 0),
				{ v2(8.5, 3.9), v2(9.4, 1.9), v2(10.6, 0) },
				-1.6,
				1.6,
				{ red, vary(red, 0.86), vary(red, 1.1) },
				{ row = 0.8, wide = 0.8, round = true, thick = 0.16 }
			)
		end
		b:box(v3(5.8, 0.7, 0.8), 0.12, cf(0, 7.95, 0.16), TRIM)
		b:box(v3(5, 0.24, 1.8), 0.05, cf(0, 0.02, 0.5), c(214, 190, 160))
		b:extrude({ v2(3.3, 8.7), v2(0, 10.3), v2(-3.3, 8.7) }, 0.2, 0.04, cf(0, 0, 2.7), TRIM)
	end)
	s:warp(crooked)
	Hares.yard(s, red, mark)
end

-- the bed with the carrots, a wheelbarrow, the lane behind it
function Hares.yard(s: Set, red: Color3, mark: string)
	local land = Hares.land()
	Yard.ground(s, land, function(x, z)
		if x > -13 and x < -3.6 and z > 1.6 and z < 5.8 then
			return SOIL
		end
		return nil
	end)
	Yard.pavement(s, -46, 44, 6.6)
	Yard.stones(s, { v3(0, 0.02, 8), v3(0.5, 0.02, 5), v3(0, 0.02, 1.8) }, 4.2)
	for _, e in { -1, 1 } do
		Yard.fence(s, v3(e * 4.2, 0, 6.7), v3(e * 17, 0, 6.7), TRIM, 2.6)
		Yard.fence(s, v3(e * 17, 0, 6.7), v3(e * 17, 0, -13), TRIM, 2.6)
	end
	-- rows of carrots: shoulders in the soil, tops in the wind
	local soil, root, top = Craft.new(), Craft.new(), Craft.new()
	for r = 0, 2 do
		local z = 2.6 + r * 1.35
		soil:tube({ v3(-12.8, -0.1, z), v3(-8, 0.06, z), v3(-3.6, -0.1, z) }, 0.52, 8, vary(SOIL, 1.1))
		for i = 0, 7 do
			local x = -12.4 + i * 1.18
			if r == 1 and i > 2 and i < 6 then
				continue
			end
			local k = 0.8 + hash(i, r) * 0.5
			root:lathe(
				{ v2(0.3 * k, 0.1), v2(0.38 * k, 0.4), v2(0.26 * k, 0.6), v2(0, 0.62) },
				8,
				cf(x, 0, z),
				c(240, 128, 48)
			)
			for q = 0, 4 do
				local a = q / 5 * 2 * pi + i
				top:tube(
					Mesh.curve({
						v3(x, 0.55, z),
						v3(x + cos(a) * 0.3, 1.2 * k, z + sin(a) * 0.3),
						v3(x + cos(a) * 0.8, 1.6 * k, z + sin(a) * 0.8),
					}, 2),
					0.07,
					4,
					vary(c(112, 164, 70), 0.85 + hash(q, i) * 0.3)
				)
			end
		end
	end
	-- the one that stays
	root:lathe(
		{ v2(1.5, -0.5), v2(1.95, 0.5), v2(1.98, 1.2), v2(1.75, 1.85), v2(1.1, 2.25), v2(0.5, 2.3), v2(0, 2.2) },
		22,
		cf(-7.9, 0, 3.9) * ang(0.1, 0, -0.12),
		c(242, 126, 44)
	)
	for i = 0, 3 do
		local a = i * 1.9
		local ring = {}
		for k = 0, 6 do
			local q = a + k / 6 * 1.1
			ring[k + 1] = v3(-7.9 + cos(q) * 1.98, 0.6 + (i % 3) * 0.42, 3.9 + sin(q) * 1.98)
		end
		root:tube(ring, 0.05, 4, c(200, 92, 34))
	end
	for q = 0, 10 do
		local a = q / 11 * 2 * pi
		local k = 0.8 + hash(q, 3) * 0.5
		local tip = v3(-7.9 + cos(a) * 2.3 * k, 5 * k + 1.6, 3.9 + sin(a) * 1.7 * k)
		local path = Mesh.curve({ v3(-7.7, 2.1, 3.9), v3(-7.8 + cos(a) * 0.7, 3.4, 3.9 + sin(a) * 0.7), tip }, 4)
		top:tube(path, function(t)
			return 0.17 - t * 0.12
		end, 5, c(126, 178, 80))
		for i = 3, #path do
			local p = path[i]
			for e = -1, 1, 2 do
				top:blob(
					v3(0.95, 0.16, 0.42),
					1,
					cf(p) * ang(0, -a + e * 0.9, 0.3) * cf(0.42, 0, 0),
					vary(c(118, 172, 74), 0.88 + hash(i, q) * 0.3)
				)
			end
		end
	end
	soil:shade({ low = 0.8, high = 1.1 })
	root:shade({ low = 0.8, high = 1.06, grain = 0.05 })
	top:shade({ low = 0.75, high = 1.1, grain = 0.1 })
	s:lay("stone", soil)
	s:lay("soft", root)
	s:lay("leaf", top)
	-- a rope around the big one, and a barrow that waits for it
	s:put("plain", function(b)
		local ring = {}
		for k = 0, 16 do
			local a = k / 16 * 2 * pi
			ring[k + 1] = v3(-7.8 + cos(a) * 0.95, 2.4, 3.9 + sin(a) * 0.95)
		end
		b:tube(ring, 0.1, 5, c(226, 200, 150))
		b:tube(
			Mesh.curve({ v3(-7, 2.4, 4.4), v3(-4.6, 0.8, 6), v3(-3.3, 0.12, 5), v3(-2.7, 0.1, 5.7) }, 5),
			0.1,
			5,
			c(226, 200, 150)
		)
	end)
	s:put("wood", function(b)
		local at = cf(9.6, 0, 3.6) * ang(0, 0.5, 0)
		b:loft({
			Mesh.ring(at * cf(0, 0.9, 0) * ang(pi / 2, 0, 0), 2, 1.6, 12, 6),
			Mesh.ring(at * cf(0, 2.1, 0) * ang(pi / 2, 0, 0), 3.4, 2.4, 12, 6),
		}, c(86, 146, 138))
		for _, e in { -0.8, 0.8 } do
			b:tube({ at * v3(1.6, 0.9, e * 0.5), at * v3(-1.6, 1.3, e), at * v3(-3.6, 2, e) }, 0.13, 6, c(170, 112, 70))
			b:tube({ at * v3(-1.3, 1.2, e), at * v3(-1.5, 0, e) }, 0.12, 5, c(170, 112, 70))
		end
		b:lathe(
			{ v2(0.2, -0.16), v2(0.72, -0.14), v2(0.72, 0.14), v2(0.2, 0.16) },
			14,
			at * cf(2, 0.72, 0) * ang(pi / 2, 0, 0),
			c(80, 64, 66)
		)
		for i = 0, 6 do
			local q = at * cf(-0.9 + (i % 4) * 0.6, 2 + (i // 4) * 0.4, (i % 2 - 0.5) * 1) * ang(0.2, i * 1.3, 1.4)
			b:lathe({ v2(0.05, -0.9), v2(0.24, 0), v2(0.34, 0.6), v2(0.1, 0.8), v2(0, 0.8) }, 8, q, c(240, 128, 48))
		end
	end)
	Yard.mailbox(s, cf(-4.9, 0, 7.4), red, mark)
	Yard.post(s, v3(17.6, 0, 10))
	Yard.post(s, v3(-22, 0, 10))
	Yard.tree(s, v3(22, 0, -5), { col = c(222, 154, 58), tall = 15, wide = 12, seed = 4 })
	Yard.tree(s, v3(-19, 0, -9), { col = c(150, 164, 66), tall = 13, wide = 10, seed = 7 })
	Yard.bush(s, v3(13.6, 0, 3.4), 1.7, nil, c(236, 96, 84), 2)
	Yard.bush(s, v3(13.8, 0, -3), 1.9, nil, nil, 5)
	Yard.bush(s, v3(-14.6, 0, 1), 1.6, nil, c(250, 220, 170), 6)
	Yard.grass(
		s,
		land,
		{ { 9, 5, 2.4 }, { 14.4, 5, 1.8 }, { 20, 2, 4 }, { -15, 4, 2 }, { -21, -2, 4 }, { 26, 7, 2.4 }, { -28, 6, 3 } },
		6,
		{ c(255, 236, 200), c(236, 110, 90) }
	)
	Yard.washing(
		s,
		v3(12.4, 8, -6),
		v3(21.4, 7.4, -5),
		{ c(236, 110, 90), c(250, 240, 220), c(110, 170, 170), c(250, 190, 80) }
	)
	-- Cedar Lane climbs away behind it
	for i, q in
		{
			{ -38, -6, 0.12, c(170, 196, 190), c(96, 100, 128), 20, 19 },
			{ 42, -4, -0.1, c(238, 200, 130), c(98, 130, 120), 19, 16 },
			{ -30, -46, 0.1, c(232, 168, 130), c(120, 84, 100), 17, 18 },
			{ 26, -44, -0.14, c(222, 214, 196), c(176, 96, 78), 17, 19 },
			{ 62, -34, -0.3, c(190, 204, 160), c(150, 84, 78), 18, 16 },
			{ -68, -30, 0.3, c(244, 214, 150), c(170, 90, 72), 18, 17 },
		}
	do
		local x, z = q[1] :: number, q[2] :: number
		Yard.neighbour(
			s,
			cf(x, land(x, z) - 0.6, z) * ang(0, q[3] :: number, 0),
			{ wall = q[4] :: Color3, roof = q[5] :: Color3, w = q[6] :: number, h = q[7] :: number, seed = i * 3 }
		)
	end
	Yard.hills(s, land, { from = -66, houses = 8, trees = 44, seed = 5 })
end

-- ---------------------------------------------------------------- what moves
function Hares.pieces(red: Color3, mark: string): { [string]: () -> MeshPart? }
	return {
		Door = function()
			return House.leaf(red, TRIM, Marks.of(mark))
		end,
		Lantern = Kit.lantern,
		Shield = function()
			return Kit.shield(red, Marks.of(mark))
		end,
	}
end
function Hares.live(l: Live.Live)
	l:leaf(cf(-2.3, 0.05, -0.1))
	l:hang("Lantern", cf(3.9, 7.6, 1.1), { amp = 0.12 })
	l:light(v3(3.9, 6.4, 1.6), 17, 0.8)
	Kit.arm(l, cf(6.6, 11.2, 6.7))
	for i, at in Hares.SMOKE do
		l:smoke(at, if i == 1 then 1 else 0.8)
	end
	l:people()
end

return Hares
