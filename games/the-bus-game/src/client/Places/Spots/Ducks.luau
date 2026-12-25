--!strict
--!native
--[[ The Lindens, ducklings, Apple Hill (fam_09, orange, star). What you remember: the house is a duck that sits in its own
pond, with a wide orange beak over the upper door, and the children come home down a slide. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Bits = require(Places.Kit.Bits)
local Body = require(Places.Kit.Body)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Marks = require(Places.Kit.Marks)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local FACE, WHITE = c(250, 226, 164), c(255, 246, 226)
local DOWN = { c(250, 206, 92), c(244, 190, 74), c(255, 218, 116), c(238, 178, 66) }
local TOP = 32.5
local POND = v3(12.6, 0, 3.4) -- its middle; 7.2 by 4.6

-- a belly, a neck, a round head
local function edge(y: number): number
	local belly = 11.6 - 0.9 * ((y - 4) / 7) ^ 2
	local r = 10.2
	local head = math.sqrt(math.max(0, r * r - (y - (TOP - r)) ^ 2))
	if y < 7 then
		return belly
	elseif y > 17 then
		return head
	end
	local t = Yard.smooth(7, 17, y)
	local a, d = 11.6 - 0.9 * (3 / 7) ^ 2, math.sqrt(r * r - (17 - (TOP - r)) ^ 2)
	return a + (d - a) * t - 2.1 * sin(t * pi) ^ 1.4
end

function Spot.land(): (x: number, z: number) -> number
	local base = Yard.land(48, 19, 1.6)
	return function(x, z)
		-- the hollow of the pond
		local d = v2((x - POND.X) / 7.2, (z - POND.Z) / 4.6).Magnitude
		return base(x, z) - 1.5 * Yard.smooth(1.1, 0.8, d)
	end
end

function Spot.star(b: B, at: CFrame, r: number, deep: number, col: Color3)
	local pts = {}
	for i = 0, 9 do
		local a = pi / 2 + i / 10 * 2 * pi
		local k = if i % 2 == 0 then r else r * 0.52
		pts[i + 1] = v2(cos(a) * k, sin(a) * k)
	end
	b:extrude(pts, deep, deep * 0.35, at, col)
end

function Spot.carve(s: Set, orange: Color3, mark: string)
	local holes = {
		{ -2.3, 2.3, 0, 7.6 },
		{ -1.9, 1.9, 12, 18.2 },
		{ -1.5, 1.5, 24.6, 28 },
		{ -8.9, -4.9, 2.9, 6.9 },
		{ 4.9, 8.9, 2.9, 6.9 },
		{ -7.2, -3.4, 21, 24.8 },
		{ 3.4, 7.2, 21, 24.8 },
	}
	local body = Body.of(edge, TOP, {
		{ 1.5, 1.08 },
		{ 0.2, 1.13 },
		{ -4, 1.17 },
		{ -10, 1.12 },
		{ -15, 0.98 },
		{ -20, 0.74 },
		{ -23.5, 0.44 },
		{ -25.5, 0.1 },
	})
	s:put("wood", function(b)
		-- rounded boards across the whole face
		House.clap(b, CFrame.identity, 0, TOP - 0.3, function(y)
			local e = math.max(0.1, edge(math.min(y, TOP)))
			return -e, e
		end, holes, FACE, 0.92)
	end, nil, { low = 0.97, high = 1.02, under = 0.14, grain = 0.03 })
	s:put("soft", function(b)
		Body.shell(b, body, vary(DOWN[4], 0.8))
	end, nil, { low = 0.9, high = 1.04, under = 0.2 })
	s:put("wood", function(b)
		Body.feathers(b, body, { cols = DOWN, step = 1.75, row = 1.5, from = 1.5, to = -25 })
		Body.rim(b, body, 0.42, 1.35, WHITE, 1.07)
	end, nil, { low = 0.88, high = 1.06, under = 0.22, grain = 0.05 })
	-- wings: laid against both sides, three rows of long feathers
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			for r = 0, 2 do
				for i = 0, 7 - r do
					local z = -3.4 - i * 1.7 - r * 0.9
					local y = 10.4 - r * 1.9 - (i / 8) ^ 1.6 * 2.6
					local x = edge(y) * 1.17 + 0.7 - r * 0.12 - (i / 8) ^ 2 * 2.6
					local at = cf(e * x, y, z)
						* ang(0, e * pi / 2, 0)
						* ang(0.16, 0, 0)
						* ang(0, 0, e * -(0.5 + i * 0.07))
					House.tile(
						b,
						at * ang(pi / 2, 0, 0),
						2.1,
						4.6 - r * 0.5,
						0.3,
						({ WHITE, orange:Lerp(DOWN[1], 0.35), DOWN[1] })[r + 1],
						true
					)
				end
			end
		end
	end, nil, { low = 0.86, high = 1.05, under = 0.1, grain = 0.05 })
	-- the beak: two halves, a smile between them. It keeps the rain off the upper door
	s:put("soft", function(b)
		local function half(y: number, wide: number, long: number, high: number, dip: number, col: Color3)
			local rings = {}
			for i = 0, 7 do
				local t = i / 7
				local w = wide * (if t < 0.62 then 1 + 0.06 * sin(t * 5) else math.cos((t - 0.62) / 0.38 * 1.42) ^ 0.75)
				rings[i + 1] = Mesh.ring(
					cf(0, y + dip * t ^ 1.7, long * t - 0.4) * ang(0, pi, 0),
					math.max(w, 0.3),
					high * (1 - t * 0.55),
					22,
					2.6
				)
			end
			b:loft(rings, col)
		end
		half(20.1, 8.2, 6.4, 1.9, 0.5, orange)
		half(18.9, 7, 4.9, 1, -0.5, vary(orange, 0.82))
		for _, e in { -1, 1 } do
			b:blob(v3(0.62, 0.16, 0.34), 1, cf(e * 1.1, 21.05, 2.4) * ang(0.2, e * 0.4, 0), c(150, 78, 36))
		end
	end, nil, { low = 0.84, high = 1.06, under = 0.28, grain = 0.02 })
	-- three curls on the head, and the star that turns with the wind stands behind them
	s:put("wood", function(b)
		for i = -1, 1 do
			local path = {}
			for k = 0, 9 do
				local t = k / 9
				local a = t * 3.6
				path[k + 1] = v3(
					i * 1 + (i * 1.5 + 0.2) * sin(a * 0.62) * (0.4 + t),
					32 + t * 4.2 - math.max(0, t - 0.62) * 5,
					-4 - sin(a) * 1.1
				)
			end
			b:tube(path, function(t)
				return 0.62 * (1 - t) + 0.14
			end, 7, DOWN[2 + i])
		end
	end)
	-- frames, a round hood over the door
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			b:box(v3(0.6, 7.9, 0.8), 0.12, cf(e * 2.6, 3.95, 0.16), WHITE)
			b:box(v3(0.45, 6.6, 0.6), 0.1, cf(e * 2.1, 15.2, 0.14), WHITE)
			b:tube(
				Mesh.curve({ v3(e * 2.9, 6.2, 0.3), v3(e * 2.9, 7.2, 1.3), v3(e * 2.9, 8.6, 2.2) }, 4),
				0.19,
				6,
				WHITE
			)
		end
		b:box(v3(5.8, 0.7, 0.8), 0.12, cf(0, 7.95, 0.16), WHITE)
		b:box(v3(5, 0.24, 1.8), 0.05, cf(0, 0.02, 0.5), WHITE)
		for i = 0, 8 do
			local a = (0.06 + i / 8 * 0.88) * pi
			b:box(
				v3(1.36, 0.24, 2.9),
				0.08,
				cf(-cos(a) * 3.5, 8.4 + sin(a) * 1.8, 1.4) * ang(0, 0, pi / 2 - a),
				if i % 2 == 0 then orange else WHITE
			)
		end
		-- a balcony with room for a duck
		b:box(v3(5.4, 0.34, 1.8), 0.08, cf(0, 11.8, 0.9), WHITE)
	end)
	s:put("plain", function(b)
		Spot.star(b, cf(0, 9, 2.9), 0.82, 0.24, c(255, 206, 84))
	end)
	for _, e in { -1, 1 } do
		-- the eyes: a round window with a dark ring and a white spark in it
		House.window(s, cf(e * 5.3, 22.9, 0), 3.8, 3.8, {
			round = true,
			frame = c(70, 50, 52),
			room = { kind = "beds", wall = c(250, 196, 130), two = c(240, 178, 108), seed = 3 + e },
		})
		s:put("plain", function(b)
			b:blob(v3(0.8, 0.8, 0.3), 1, cf(e * 5.3 + 1.35, 24.5, 0.55), WHITE)
		end)
		House.window(s, cf(e * 6.9, 4.9, 0), 4, 4, {
			frame = WHITE,
			shutter = orange,
			box = true,
			bloom = if e < 0 then c(120, 176, 214) else c(255, 250, 236),
			curtain = c(255, 232, 196),
			room = {
				kind = if e < 0 then "kitchen" else "plain",
				wall = c(150, 200, 196),
				two = c(130, 184, 184),
				seed = 7 + e,
			},
			seed = 9 + e,
		})
	end
	House.window(s, cf(0, 15.1, 0), 3.8, 6.2, {
		curtain = c(255, 214, 150),
		sill = false,
		frame = WHITE,
		room = { kind = "beds", wall = c(236, 206, 150), two = c(226, 190, 128) },
	})
	House.window(
		s,
		cf(0, 26.3, 0),
		3,
		3.4,
		{ frame = WHITE, room = { kind = "plain", wall = c(214, 164, 104), dim = 0.9 } }
	)
	House.hall(
		s,
		CFrame.identity,
		c(158, 206, 202),
		c(138, 190, 190),
		{ c(244, 190, 66), c(244, 190, 66), orange, c(250, 214, 110) },
		function(b)
			-- a swimming ring on the wall
			local ring = {}
			for i = 0, 16 do
				local a = i / 16 * 2 * pi
				ring[i + 1] = v3(-0.2 + cos(a) * 0.95, 4.2 + sin(a) * 0.95, -8.6)
			end
			b:tube(ring, 0.34, 8, orange)
		end
	)
	s:lamp(v3(0, 7, 2.2), 11, House.WARM, 0.32)
	Spot.slide(s, orange)
	Spot.yard(s, orange, mark)
end

-- from a little door in the side of the belly, once around a post, into the pond
function Spot.slide(s: Set, orange: Color3)
	local path = Mesh.curve({
		v3(11.2, 13.2, -6),
		v3(14, 12.8, -6.6),
		v3(17.4, 11.6, -4.8),
		v3(17.6, 9.8, -0.6),
		v3(14.4, 8, 0.6),
		v3(12, 6.4, -2),
		v3(13.6, 4.4, -4),
		v3(16.4, 2.6, -2.4),
		v3(15.6, 1, 1),
		v3(13.6, 0.5, 2.6),
	}, 5)
	s:put("soft", function(b)
		local poses: { CFrame } = {}
		for i, p in path do
			local q = path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)]
			poses[i] = CFrame.lookAt(p, p + q)
		end
		-- a gutter: out of nine strips, and once more from below
		for side = 0, 1 do
			local rows: { { number } } = {}
			for i, at in poses do
				rows[i] = {}
				for k = 0, 8 do
					local a = pi + k / 8 * pi
					local r = 1.5 + side * 0.16
					rows[i][k] = b:vert(
						at * v3(cos(a) * r, sin(a) * 1.15 * (r / 1.5) + 0.9, 0),
						if side == 0 then (if k == 0 or k == 8 then WHITE else c(120, 190, 204)) else orange
					)
				end
			end
			for i = 1, #poses - 1 do
				for k = 0, 7 do
					local a = pi + (k + 0.5) / 8 * pi
					local out = poses[i]:VectorToWorldSpace(v3(cos(a), sin(a), 0)) * (if side == 0 then -1 else 1)
					Carve.face(b, rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], out)
				end
			end
		end
		for _, e in { -1, 1 } do
			local rail = {}
			for i, at in poses do
				rail[i] = at * v3(e * 1.58, 0.94, 0)
			end
			b:tube(rail, 0.17, 6, WHITE)
		end
	end, nil, { low = 0.94, high = 1.04, under = 0.12, grain = 0.02 })
	s:put("wood", function(b)
		-- the post in the middle, with arms
		b:box(v3(0.7, 13.6, 0.7), 0.12, cf(14.9, 6, -3), WHITE)
		Spot.star(b, cf(14.9, 13.5, -3), 0.9, 0.3, c(255, 206, 84))
		for _, q in { { 11.4, 17.2, -2.6 }, { 9.4, 17.4, -1 }, { 6.1, 12.2, -2 }, { 2.4, 16.2, -2.2 } } do
			b:tube({ v3(14.9, q[1] - 0.9, -3), v3(q[2], q[1] - 0.4, q[3]) }, 0.14, 5, WHITE)
		end
		-- the little door it begins at, with a roof
		b:box(v3(0.5, 4.4, 3.6), 0.12, cf(10.6, 14.4, -6), WHITE)
		b:box(v3(0.55, 3.6, 2.8), 0.05, cf(10.66, 14.4, -6), c(110, 70, 48))
		for _, e in { -1, 1 } do
			b:box(v3(2.6, 0.24, 2.6), 0.06, cf(11.7, 17.1, -6 + e * 1.05) * ang(e * 0.55, 0, 0), orange)
		end
	end)
	s:put("glow", function(b)
		b:box(v3(0.5, 3.2, 2.4), 0.04, cf(10.72, 14.3, -6), c(250, 176, 92))
	end, nil, { low = 0.9, high = 1.05, under = 0 })
end

function Spot.duck(b: B, at: CFrame, k: number, col: Color3)
	b:blob(v3(1.5, 1, 1.9) * k, 2, at * cf(0, 0.36 * k, 0), col, function(d)
		return 1 + math.max(0, -d.Z) * math.max(0, d.Y + 0.3) * 0.5
	end)
	b:blob(v3(0.98, 0.94, 0.94) * k, 2, at * cf(0, 1.16 * k, 0.56 * k), col)
	b:blob(v3(0.52, 0.18, 0.5) * k, 1, at * cf(0, 1.06 * k, 1.1 * k), c(240, 138, 60))
	for _, e in { -1, 1 } do
		b:blob(Vector3.one * 0.13 * k, 1, at * cf(e * 0.3 * k, 1.32 * k, 0.94 * k), c(40, 30, 34))
	end
end

function Spot.yard(s: Set, orange: Color3, mark: string)
	local land = Spot.land()
	local MUD, MOSS = c(120, 104, 74), c(96, 140, 78)
	Yard.ground(s, land, function(x, z)
		local d = v2((x - POND.X) / 7.2, (z - POND.Z) / 4.6).Magnitude
		return if d < 0.95 then MUD elseif d < 1.2 then MOSS else nil
	end)
	Yard.pavement(s, -46, 44, 6.6, c(206, 190, 164))
	-- the pond: water a hand below the grass, round stones around it
	s:put("water", function(b)
		local rows: { { number } } = {}
		for r = 0, 4 do
			rows[r] = {}
			for i = 0, 27 do
				local a = i / 28 * 2 * pi
				rows[r][i] = b:vert(
					POND + v3(cos(a) * 7.2 * r / 4, -0.42, sin(a) * 4.6 * r / 4),
					c(96, 168, 176):Lerp(c(66, 128, 146), 1 - r / 4)
				)
			end
		end
		for r = 0, 3 do
			for i = 0, 27 do
				local j = (i + 1) % 28
				Carve.face(b, rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i], Vector3.yAxis)
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.02 })
	s:put("stone", function(b)
		for i = 0, 25 do
			local a = i / 26 * 2 * pi
			local t = hash(i, 3)
			b:blob(
				v3(1.7 + t * 0.7, 0.8 + t * 0.3, 1.3),
				1,
				cf(POND + v3(cos(a) * 7.5, -0.1, sin(a) * 4.9)) * ang(0, -a + pi / 2, 0),
				vary(c(214, 200, 184), 0.82 + hash(i, 5) * 0.26)
			)
		end
	end)
	s:put("leaf", function(b)
		-- lily pads, reeds
		for i, q in { { -4.4, 1.6, 0.9 }, { -3, 2.9, 0.7 }, { 4.6, 1.2, 0.8 }, { -5.2, -0.6, 0.7 }, { 1.4, 3.4, 0.6 } } do
			b:lathe(
				{ v2(q[3], 0), v2(q[3] * 0.96, 0.07), v2(0, 0.03) },
				11,
				cf(POND + v3(q[1], -0.4, q[2])) * ang(0, i, 0),
				vary(c(110, 160, 82), 0.88 + hash(i, 1) * 0.24)
			)
		end
		for i = 0, 26 do
			local a = 0.2 + hash(i, 2) * 1.3 + (if i % 3 == 0 then 2.4 else 0)
			local p = POND
				+ v3(
					cos(a) * (6.6 + hash(i, 4)),
					-0.6,
					sin(a) * (4 + hash(i, 6) * 0.8) * (if i % 2 == 0 then -1 else 1)
				)
			local h = 2.4 + hash(i, 7) * 2
			b:tube({ p, p + v3(0.1, h * 0.6, 0), p + v3((hash(i, 8) - 0.5) * 1.6, h, (hash(i, 9) - 0.5)) }, function(t)
				return 0.09 * (1 - t) + 0.02
			end, 4, vary(c(120, 160, 74), 0.8 + hash(i, 3) * 0.4))
		end
	end)
	s:put("plain", function(b)
		Spot.star(b, cf(POND + v3(-3.8, -0.28, 1.7)) * ang(-pi / 2, 0, 0.4), 0.5, 0.2, c(250, 180, 190))
		Spot.star(b, cf(POND + v3(4.6, -0.28, 1.2)) * ang(-pi / 2, 0, 1), 0.44, 0.2, c(255, 244, 236))
		for i = 0, 5 do
			local a = 0.4 + i * 0.5
			local p = POND + v3(cos(a) * 7, 2.6 + hash(i, 2), sin(a) * -4.4)
			b:blob(v3(0.4, 1.2, 0.4), 1, cf(p), c(140, 88, 56))
		end
	end)
	-- stones across the grass to the door
	Yard.stones(s, { v3(0, 0.02, 8), v3(-0.5, 0.02, 5), v3(0, 0.02, 1.8) }, 4.2)
	-- a low fence of rope between white posts
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			local last: Vector3? = nil
			for i = 0, 4 do
				local p = v3(e * (4.4 + i * 4), 0, 6.9 + (if e > 0 and i > 0 then 1.4 else 0))
				b:lathe(
					{ v2(0.36, 0), v2(0.34, 2.4), v2(0.46, 2.5), v2(0.46, 2.8), v2(0, 3.1) },
					9,
					cf(p),
					{ WHITE, WHITE, orange, orange, orange }
				)
				if last then
					local a, d = last + v3(0, 2.1, 0), p + v3(0, 2.1, 0)
					b:tube(Mesh.curve({ a, (a + d) / 2 - v3(0, 0.7, 0), d }, 4), 0.13, 6, c(232, 206, 156))
				end
				last = p
			end
		end
	end)
	-- a bath tub with flowers, a small boat that waits for more water
	s:put("soft", function(b)
		local at = cf(-10.6, 0, 3.4) * ang(0, 0.2, 0)
		b:loft({
			Mesh.ring(at * cf(0, 0.5, 0) * ang(pi / 2, 0, 0), 3.6, 1.9, 18, 3),
			Mesh.ring(at * cf(0, 1.5, 0) * ang(pi / 2, 0, 0), 5, 2.6, 18, 3),
			Mesh.ring(at * cf(0, 2.4, 0) * ang(pi / 2, 0, 0), 5.4, 2.9, 18, 3),
			Mesh.ring(at * cf(0, 2.6, 0) * ang(pi / 2, 0, 0), 5.8, 3.3, 18, 3),
		}, { vary(orange, 0.9), orange, WHITE, WHITE })
		for _, x in { -1.5, 1.5 } do
			for _, z in { -0.7, 0.7 } do
				b:blob(v3(0.7, 0.9, 0.6), 1, at * cf(x, 0.36, z), c(232, 176, 84))
			end
		end
	end)
	House.flowers(s, cf(-10.6, 2.6, 3.4) * ang(0, 0.2, 0), 4.6, c(120, 176, 214), 4)
	House.flowers(s, cf(-10.6, 2.7, 4) * ang(0, 0.2, 0), 4, c(250, 180, 80), 6)
	Yard.mailbox(s, cf(-5, 0, 8.6), orange, mark)
	Yard.post(s, v3(21.4, 0, 10))
	Yard.post(s, v3(-21, 0, 10))
	Yard.tree(s, v3(-18.4, 0, -6), { col = c(150, 172, 74), tall = 15, wide = 12, seed = 12 })
	Yard.tree(s, v3(25, 0, -10), { col = c(214, 150, 60), tall = 13, wide = 11, seed = 5, fruit = c(214, 58, 46) })
	Yard.bush(s, v3(-13.4, 0, -1.4), 1.8, nil, c(255, 246, 226), 3)
	Yard.bush(s, v3(21.4, 0, 2), 1.4, nil, c(250, 190, 90), 4)
	Yard.grass(s, land, {
		{ 6, 6.6, 1.2 },
		{ -8, 5.8, 2 },
		{ -15, 4.6, 2.4 },
		{ 21, 5, 2.2 },
		{ -23, -2, 4 },
		{ 27, 7, 2.4 },
		{ -28, 6, 3 },
	}, 6, { c(255, 246, 226), c(250, 200, 90) })
	Yard.washing(
		s,
		v3(-16.6, 8.4, -4),
		v3(-11.6, 9.4, -7),
		{ c(250, 200, 80), c(255, 246, 230), orange, c(250, 200, 80) }
	)
	for i, q in
		{
			{ -42, -8, 0.14, c(214, 220, 186), c(150, 78, 66), 19, 16 },
			{ 46, -8, -0.14, c(240, 208, 150), c(98, 116, 128), 18, 18 },
			{ -28, -50, 0.12, c(232, 176, 136), c(120, 84, 96), 17, 17 },
			{ -68, -32, 0.3, c(244, 218, 160), c(90, 122, 112), 18, 17 },
		}
	do
		local x, z = q[1] :: number, q[2] :: number
		Yard.neighbour(
			s,
			cf(x, land(x, z) - 0.6, z) * ang(0, q[3] :: number, 0),
			{ wall = q[4] :: Color3, roof = q[5] :: Color3, w = q[6] :: number, h = q[7] :: number, seed = i * 7 }
		)
	end
	Yard.hills(s, land, { from = -50, houses = 7, trees = 60, seed = 14, orchard = true })
end

function Spot.pieces(orange: Color3, mark: string): { [string]: () -> MeshPart? }
	return {
		Door = function()
			return House.leaf(orange, WHITE, Marks.of(mark))
		end,
		Lantern = Bits.lantern,
		Shield = function()
			return Bits.shield(orange, Marks.of(mark))
		end,
		Duck = function()
			return Craft.piece("Duck", "soft", function(b)
				Spot.duck(b, CFrame.identity, 1, c(255, 214, 84))
			end)
		end,
		Star = function()
			return Craft.piece("Star", "plain", function(b)
				b:tube({ v3(0, -4, 0), v3(0, 0, 0) }, 0.12, 5, c(70, 60, 66))
				b:tube({ v3(-1.8, 0, 0), v3(3.2, 0, 0) }, 0.1, 5, c(70, 60, 66))
				Spot.star(b, cf(3.6, 0, 0), 1.7, 0.3, c(255, 200, 74))
				Spot.star(b, cf(-2, 0, 0), 0.7, 0.24, c(255, 220, 130))
			end)
		end,
	}
end
function Spot.live(l: Live.Live)
	l:leaf(cf(-2.3, 0.05, -0.1))
	l:hang("Lantern", cf(3.7, 8.2, 1.6), { amp = 0.12 })
	l:light(v3(3.7, 6.6, 2), 17, 0.8)
	Bits.arm(l, cf(-6.6, 11.2, 7.4))
	l:people()
	-- rubber ducks bob in the pond, the star turns
	local ducks = {}
	for i, q in { { 1.6, 0.4 }, { -1.4, -1.6 }, { 3.6, -1.6 } } do
		local p = l:set("Duck", cf(POND))
		if p then
			ducks[i] = { p = p, x = q[1], z = q[2], k = i * 1.9, off = cf(p:GetAttribute("Offset") :: Vector3) }
		end
	end
	local star = l:set("Star", cf(0, 38.6, -9))
	local off = if star then cf(star:GetAttribute("Offset") :: Vector3) else CFrame.identity
	table.insert(l.steps, function(self: Live.Live)
		local t = self.t
		for _, d in ducks do
			local at = cf(
				POND
					+ v3(
						d.x + sin(t * 0.21 + d.k) * 0.9,
						-0.5 + sin(t * 1.3 + d.k) * 0.06,
						d.z + cos(t * 0.17 + d.k) * 0.6
					)
			) * ang(sin(t * 1.1 + d.k) * 0.06, t * 0.16 + d.k + sin(t * 0.3) * 0.5, sin(t * 0.9 + d.k) * 0.07)
			d.p.CFrame = self:at(at) * d.off
		end
		if star then
			star.CFrame = self:at(cf(0, 38.6, -9) * ang(0, 0.5 + sin(t * 0.31) * 0.8 + sin(t * 0.77) * 0.3, 0)) * off
		end
	end)
end

return Spot
