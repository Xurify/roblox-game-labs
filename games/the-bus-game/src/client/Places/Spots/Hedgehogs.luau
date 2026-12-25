--!strict
--!native
--[[ The Bates family, hedgehogs, Apple Hill (fam_02, green, apple). What you remember: the house is a hedgehog. Quills of
straw all over its back, two round windows for eyes, a black lamp for a nose, and an apple stuck on top. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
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

local FACE, BEAM, CREAM, RED = c(246, 220, 172), c(126, 84, 60), c(255, 242, 214), c(214, 58, 46)
local TOP = 32

-- half the width of the face at a height: round like a loaf
local function edge(y: number): number
	if y < 9 then
		return 10.6 + 0.7 * sin(y / 9 * pi * 0.5)
	end
	return 11.3 * math.sqrt(math.max(0, 1 - ((y - 9) / (TOP - 9)) ^ 2.3))
end

function Spot.land(): (x: number, z: number) -> number
	return Yard.land(52, 11, -1.4)
end

-- an apple: r across
function Spot.apple(b: B, at: CFrame, r: number, col: Color3?)
	local red = col or RED
	b:lathe(
		{
			v2(0, -0.78 * r),
			v2(0.34 * r, -0.88 * r),
			v2(0.78 * r, -0.55 * r),
			v2(1.02 * r, 0.06 * r),
			v2(0.92 * r, 0.56 * r),
			v2(0.52 * r, 0.82 * r),
			v2(0.2 * r, 0.74 * r),
			v2(0, 0.58 * r),
		},
		if r > 1 then 22 else 9,
		at,
		{
			vary(red, 0.7),
			vary(red, 0.8),
			red,
			vary(red, 1.08),
			red:Lerp(c(250, 180, 70), 0.3),
			red:Lerp(c(250, 200, 90), 0.5),
			c(160, 120, 50),
			c(120, 90, 50),
		}
	)
	b:tube(
		{ at * v3(0, 0.55 * r, 0), at * v3(0.06 * r, 0.95 * r, 0), at * v3(0.24 * r, 1.3 * r, 0) },
		0.07 * r,
		5,
		c(104, 70, 48)
	)
end

function Spot.carve(s: Set, green: Color3, mark: string)
	local holes = {
		{ -2.3, 2.3, 0, 7.6 },
		{ -1.9, 1.9, 12, 18.4 },
		{ -1.5, 1.5, 24.4, 28 },
		{ -8.7, -4.7, 2.9, 6.9 },
		{ 4.7, 8.7, 2.9, 6.9 },
		{ -8, -4.2, 18.6, 22.4 },
		{ 4.2, 8, 18.6, 22.4 },
	}
	local body = Body.of(edge, TOP, {
		{ 1.7, 1.12 },
		{ 0.2, 1.2 },
		{ -4, 1.3 },
		{ -10, 1.3 },
		{ -16, 1.14 },
		{ -21, 0.86 },
		{ -25, 0.5 },
		{ -27, 0.08 },
	})
	s:put("plaster", function(b)
		Body.face(b, body, holes, function(x, y)
			local n = math.noise(x * 0.3, y * 0.3, 4) * 0.12
			-- pale cheeks around the eyes
			local cheek = math.max(0, 1 - (v2(math.abs(x), y) - v2(6, 19)).Magnitude / 6)
			return vary(FACE:Lerp(CREAM, cheek), 1 + n - math.max(0, 1 - y / 3) * 0.16)
		end)
	end, nil, { low = 0.96, high = 1.02, under = 0, grain = 0.03 })
	-- the back: straw, tied into quills
	s:put("soft", function(b)
		Body.shell(b, body, c(104, 70, 48))
	end, nil, { low = 0.9, high = 1.04, under = 0.2 })
	s:put("plain", function(b)
		Body.quills(b, body, {
			cols = { c(128, 84, 54), c(150, 100, 60), c(112, 74, 52), c(166, 116, 68) },
			tip = c(255, 232, 180),
			step = 1.75,
			row = 1.8,
			long = 4,
			from = 1.4,
			to = -26,
			thick = 0.66,
		})
	end, nil, { low = 0.8, high = 1.08, under = 0.3, grain = 0.08 })
	-- beams on the face
	s:put("wood", function(b)
		local function beam(a: Vector2, d: Vector2, w: number)
			local m = (a + d) / 2
			local v = d - a
			b:box(
				v3(v.Magnitude, w, 0.4),
				0.1,
				cf(m.X, m.Y, 0.12) * ang(0, 0, math.atan2(v.Y, v.X)),
				vary(BEAM, 0.9 + hash(m.X, m.Y) * 0.2)
			)
		end
		beam(v2(-11, 9.6), v2(11, 9.6), 0.8)
		beam(v2(-2.75, 0), v2(-2.75, 9.5), 0.8)
		beam(v2(2.75, 0), v2(2.75, 9.5), 0.8)
		beam(v2(-2.4, 8), v2(2.4, 8), 0.7)
		for _, e in { -1, 1 } do
			beam(v2(e * 10.9, 0.4), v2(e * 9.4, 9.4), 0.7)
			beam(v2(e * 3, 9.8), v2(e * 7.6, 15.6), 0.6)
			beam(v2(e * 2.3, 11.6), v2(e * 2.3, 18.6), 0.55)
			beam(v2(e * 3.4, 1.6), v2(e * 10, 1.6), 0.5)
		end
		beam(v2(-2.5, 11.7), v2(2.5, 11.7), 0.6)
		-- eyelids: round boards over the eyes, a little raised, so it looks friendly
		for _, e in { -1, 1 } do
			local path = {}
			for i = 0, 8 do
				local a = (0.16 + i / 8 * 0.68) * pi
				path[i + 1] = v3(e * 6.1 - cos(a) * 2.55, 20.5 + sin(a) * 2.6 + e * cos(a) * -0.2, 0.55)
			end
			b:tube(path, 0.34, 6, BEAM)
		end
		b:box(v3(5, 0.24, 1.8), 0.05, cf(0, 0.02, 0.5), c(176, 132, 96))
	end)
	-- the snout: a hood over the upper door, with a black nose at its end
	s:put("plaster", function(b)
		local rings = {}
		local cols = {}
		for i, q in
			{
				{ 0, 6.6, 4.2, 20.4 },
				{ 1.4, 5.4, 3.5, 20.2 },
				{ 2.8, 3.9, 2.7, 20.05 },
				{ 4, 2.5, 2, 20.1 },
				{ 4.7, 1.4, 1.2, 20.3 },
			}
		do
			rings[i] = Mesh.ring(cf(0, q[4], q[1]) * ang(0, pi, 0), q[2], q[3], 18, 2.3)
			cols[i] = FACE:Lerp(CREAM, i / 5)
		end
		b:loft(rings, cols)
	end, nil, { low = 0.88, high = 1.05, under = 0.25 })
	s:put("metal", function(b)
		b:blob(v3(2.1, 1.8, 1.7), 3, cf(0, 20.75, 5), c(44, 36, 42))
		b:blob(v3(0.6, 0.4, 0.2), 1, cf(-0.4, 21.3, 5.62) * ang(-0.6, -0.3, 0.3), c(240, 230, 226))
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	-- eyes and windows
	for _, e in { -1, 1 } do
		House.window(s, cf(e * 6.1, 20.5, 0), 3.8, 3.8, {
			round = true,
			frame = CREAM,
			room = { kind = "beds", wall = c(244, 186, 120), two = c(236, 170, 104), seed = 2 + e },
		})
		House.window(s, cf(e * 6.7, 4.9, 0), 4, 4, {
			shutter = green,
			box = true,
			bloom = if e < 0 then c(255, 244, 226) else c(240, 130, 96),
			curtain = c(248, 226, 188),
			room = {
				kind = if e < 0 then "kitchen" else "books",
				wall = c(222, 196, 128),
				two = c(206, 178, 110),
				seed = 5 + e,
			},
			seed = 6 + e,
		})
	end
	House.window(s, cf(0, 15.2, 0), 3.8, 6.4, {
		curtain = c(178, 200, 150),
		sill = false,
		room = { kind = "beds", wall = c(232, 200, 150), two = c(222, 184, 132) },
	})
	House.window(s, cf(0, 26.2, 0), 3, 3.6, { room = { kind = "plain", wall = c(210, 160, 104), dim = 0.9 } })
	House.hall(
		s,
		CFrame.identity,
		c(206, 206, 146),
		c(188, 190, 126),
		{ c(150, 96, 60), green, c(226, 156, 58), c(206, 84, 62) },
		function(b)
			-- a crate of apples under the clock
			b:box(v3(2.2, 1.1, 1.3), 0.06, cf(1.9, 0.6, -7.6), c(186, 128, 78))
			for i = 0, 6 do
				Spot.apple(b, cf(1.2 + (i % 4) * 0.46, 1.3 + (i // 4) * 0.2, -7.8 + (i % 2) * 0.5), 0.32)
			end
		end
	)
	-- a little roof over the door, two posts made of branches
	s:put("wood", function(b)
		House.shingles(
			b,
			cf(0, 0, 0),
			{ v2(8.1, 3.6), v2(8.9, 1.9), v2(9.9, 0.1) },
			-3.9,
			3.9,
			{ green, vary(green, 0.84), vary(green, 1.12) },
			{ row = 0.8, wide = 0.85, round = true, thick = 0.16, moss = 0.2 }
		)
		for _, e in { -1, 1 } do
			b:tube(
				Mesh.curve({ v3(e * 3.5, 0, 3.1), v3(e * 3.35, 3, 3.2), v3(e * 3.6, 6, 3), v3(e * 3.5, 8.2, 3.2) }, 4),
				0.27,
				7,
				c(150, 104, 72)
			)
			b:tube({ v3(e * 3.45, 6, 3), v3(e * 2.4, 7.9, 3) }, 0.17, 6, c(150, 104, 72))
		end
		b:box(v3(7.8, 0.4, 0.4), 0.1, cf(0, 8.05, 3.2), c(150, 104, 72))
	end)
	-- the apple that stuck, and some small ones
	s:put("soft", function(b)
		Spot.apple(b, cf(7.6, 37.6, -7) * ang(0.1, 0, -0.32), 3.7)
		for i, q in { { 0.24, -5, 1 }, { 0.33, -11, 0.85 }, { 0.68, -14, 1.1 }, { 0.44, -17, 0.8 }, { 0.8, -6, 0.9 } } do
			local p, out = Body.of(edge, TOP, body.rings).at(q[1], q[2])
			Spot.apple(b, cf(p + out * 3.4) * ang(0.3 * i, i, 0.4), q[3])
		end
	end, nil, { low = 0.86, high = 1.06, under = 0.3, grain = 0.02 })
	s:put("leaf", function(b)
		b:blob(v3(3.4, 0.3, 1.5), 2, cf(10.4, 42.6, -7) * ang(0.2, 0.3, 0.35), c(120, 168, 72))
	end)
	-- a chimney pot between the quills
	s:put("wood", function(b)
		local path = {}
		for i = 0, 9 do
			path[i + 1] = cf(-6.4 - i * 0.1, 31 + i * 0.95, -12) * ang(0, 0, 0.05)
		end
		House.stack(b, path, function()
			return v2(2.6, 2.6)
		end, { c(196, 176, 156), c(176, 156, 144), c(210, 190, 166) }, c(236, 214, 180))
	end)
	s:lamp(v3(0, 6.6, 3.4), 11, House.WARM, 0.32)
	Spot.yard(s, green, mark)
end

function Spot.basket(b: B, at: CFrame, k: number)
	b:lathe({
		v2(0.8 * k, 0),
		v2(0.95 * k, 0.1 * k),
		v2(1.15 * k, 1 * k),
		v2(1.26 * k, 1.05 * k),
		v2(1.2 * k, 1.2 * k),
		v2(1 * k, 0.9 * k),
	}, 14, at, { c(170, 116, 70), c(196, 140, 84), c(214, 160, 100), c(176, 120, 72), c(196, 140, 84), c(110, 74, 50) })
	local ring = {}
	for i = 0, 8 do
		local a = i / 8 * pi
		ring[i + 1] = at * v3(cos(a) * 1.18 * k, 1.1 * k + sin(a) * 1.3 * k, 0)
	end
	b:tube(ring, 0.1 * k, 5, c(170, 116, 70))
	for i = 0, 8 do
		local a = i * 2.4
		local r = if i == 0 then 0 else 0.62 * k
		Spot.apple(b, at * cf(cos(a) * r, 1.12 * k + (if i == 0 then 0.25 else 0), sin(a) * r) * ang(i, i, 0), 0.36 * k)
	end
end

function Spot.yard(s: Set, green: Color3, mark: string)
	local land = Spot.land()
	Yard.ground(s, land)
	Yard.pavement(s, -46, 44, 6.6, c(204, 178, 150))
	-- slices of a tree trunk lead to the door
	s:put("wood", function(b)
		for i, q in
			{
				{ 0, 7.7, 1.9 },
				{ 1.4, 5.2, 1.4 },
				{ -1, 4.9, 1.7 },
				{ 0.3, 2.7, 1.5 },
				{ -1.9, 7.2, 1.1 },
				{ 2.2, 7.4, 1 },
			}
		do
			local r = q[3]
			b:lathe(
				{ v2(r, -0.3), v2(r, 0.05), v2(r * 0.88, 0.09), v2(r * 0.86, 0.06), v2(r * 0.5, 0.08), v2(0, 0.08) },
				13,
				cf(q[1], 0, q[2]) * ang(0, i, 0),
				{
					c(110, 76, 58),
					c(110, 76, 58),
					c(226, 180, 124),
					c(206, 156, 104),
					c(232, 190, 134),
					c(190, 140, 92),
				}
			)
		end
	end)
	-- a wall of field stones with moss on it instead of a fence
	s:put("stone", function(b)
		for _, e in { -1, 1 } do
			for side = 1, 2 do
				local corner = v3(e * 18.5, 0, 6.6)
				local a = if side == 1 then v3(e * 4.4, 0, 6.6) else corner
				local d = if side == 1 then corner else v3(e * 18.5, 0, -14)
				local at = CFrame.lookAt(a, d) * ang(0, pi / 2, 0)
				local long = (d - a).Magnitude
				for r = 0, 2 do
					local x = 0
					local k = 0
					while x < long do
						k += 1
						local w = 1 + hash(k + side * 9, r + e) * 1.3
						local t = hash(r + e * 3, k)
						b:blob(
							v3(w * 1.08, 1 + t * 0.16, 1.7 - r * 0.24),
							1,
							at * cf(x + w / 2, 0.38 + r * 0.72, 0) * ang(0, 0, (t - 0.5) * 0.12),
							if r == 2 and t > 0.45 then c(128, 152, 78) else vary(c(192, 176, 166), 0.78 + t * 0.34),
							function(q)
								return 1 / math.max(math.abs(q.X), math.abs(q.Y), math.abs(q.Z)) ^ 0.72 * 0.86
							end
						)
						x += w
					end
				end
			end
			b:box(v3(1.5, 3.4, 1.5), 0.22, cf(e * 4.4, 1.7, 6.6), c(204, 188, 172))
		end
	end)
	s:put("soft", function(b)
		for _, e in { -1, 1 } do
			Spot.apple(b, cf(e * 4.4, 4.2, 6.6) * ang(0, e, 0), 0.95, green:Lerp(c(214, 200, 90), 0.35))
		end
	end)
	-- the tree with a ladder, baskets under it
	Yard.tree(
		s,
		v3(-14.6, 0, -1.4),
		{ col = c(126, 160, 66), tall = 15, wide = 13, seed = 3, fruit = RED, leaves = 130 }
	)
	s:put("wood", function(b)
		local at = CFrame.lookAt(v3(-11.4, 0, 3.2), v3(-14, 9.4, -0.2)) * ang(-pi / 2, 0, 0)
		for _, e in { -0.8, 0.8 } do
			b:box(v3(0.24, 10.6, 0.3), 0.06, at * cf(e, 5.2, 0), c(196, 144, 92))
		end
		for i = 0, 8 do
			b:box(v3(1.6, 0.2, 0.26), 0.05, at * cf(0, 0.9 + i * 1.12, 0), c(216, 166, 110))
		end
	end)
	s:put("wood", function(b)
		Spot.basket(b, cf(-9.6, 0, 4.4), 1.15)
		Spot.basket(b, cf(-12.6, 0, 5) * ang(0, 1, 0), 0.9)
		Spot.basket(b, cf(5.6, 0, 3.2) * ang(0, 0.6, 0), 0.8)
	end)
	-- apples that rolled away over the pavement
	s:put("soft", function(b)
		for i, q in
			{ { -7.4, 7.6 }, { -6, 9.6 }, { -3.4, 10.8 }, { -7.8, 3 }, { -15.4, 4.4 }, { -11, 1.6 }, { 7, 4.6 } }
		do
			Spot.apple(b, cf(q[1], 0.36, q[2]) * ang(i, i * 2, i), 0.42)
		end
	end)
	-- a cart with crates, ready for the market
	s:put("wood", function(b)
		local at = cf(12.6, 0, 2) * ang(0, -0.3, 0)
		b:box(v3(6.4, 0.3, 3.4), 0.08, at * cf(0, 1.9, 0), c(172, 118, 76))
		for _, e in { -1, 1 } do
			b:box(v3(6.4, 0.8, 0.2), 0.05, at * cf(0, 2.4, e * 1.6), green)
			b:lathe(
				{ v2(0.2, -0.18), v2(1.36, -0.14), v2(1.5, 0), v2(1.36, 0.14), v2(0.2, 0.18) },
				18,
				at * cf(-0.8, 1.45, e * 1.95) * ang(pi / 2, 0, 0),
				{ c(230, 180, 110), c(150, 100, 66), c(96, 66, 50), c(150, 100, 66), c(230, 180, 110) }
			)
			b:tube({ at * v3(3, 1.9, e * 1.1), at * v3(6.4, 0.5, e * 0.9) }, 0.15, 6, c(196, 144, 92))
		end
		for i = 0, 3 do
			local q = at * cf(-2.1 + (i % 2) * 2.5, 2.6 + (i // 2) * 1.35, (hash(i, 1) - 0.5) * 0.5)
			b:box(v3(2.2, 1.2, 2.5), 0.06, q, vary(c(214, 164, 106), 0.9 + hash(i, 2) * 0.2))
			for k = 0, 8 do
				Spot.apple(
					b,
					q * cf(-0.7 + (k % 3) * 0.7, 0.72, -0.8 + (k // 3) * 0.8) * ang(k, 0, 0.4),
					0.42,
					if i == 1 then c(214, 190, 74) else nil
				)
			end
		end
	end)
	Yard.mailbox(s, cf(-4.6, 0, 9.4) * ang(0, 0.1, 0), green, mark)
	Yard.post(s, v3(19.6, 0, 10))
	Yard.post(s, v3(-21, 0, 10))
	Yard.tree(s, v3(23, 0, -8), { col = c(206, 150, 58), tall = 14, wide = 12, seed = 9, fruit = RED })
	Yard.bush(s, v3(8.8, 0, 1.6), 1.5, nil, c(250, 220, 170), 3)
	Yard.bush(s, v3(-5.4, 0, 1.5), 1.2, nil, c(240, 130, 96), 4)
	Yard.grass(
		s,
		land,
		{ { 8, 5, 1.8 }, { 16, 5, 1.8 }, { 23, 2, 4 }, { -17, 5, 1.6 }, { -23, -2, 4 }, { 27, 7, 2.4 }, { -28, 6, 3 } },
		6,
		{ c(255, 246, 226), c(250, 190, 80) }
	)
	for i, q in
		{
			{ -40, -8, 0.14, c(236, 206, 156), c(120, 92, 76), 19, 15 },
			{ 44, -6, -0.12, c(206, 214, 180), c(166, 84, 68), 18, 17 },
			{ 30, -48, -0.14, c(238, 196, 140), c(96, 118, 112), 17, 17 },
			{ 66, -36, -0.3, c(226, 170, 130), c(110, 84, 100), 18, 16 },
		}
	do
		local x, z = q[1] :: number, q[2] :: number
		Yard.neighbour(
			s,
			cf(x, land(x, z) - 0.6, z) * ang(0, q[3] :: number, 0),
			{ wall = q[4] :: Color3, roof = q[5] :: Color3, w = q[6] :: number, h = q[7] :: number, seed = i * 5 }
		)
	end
	Yard.hills(s, land, { from = -46, houses = 6, trees = 74, seed = 8, orchard = true })
end

function Spot.pieces(green: Color3, mark: string): { [string]: () -> MeshPart? }
	return {
		Door = function()
			return House.leaf(green, CREAM, Marks.of(mark))
		end,
		Lantern = Bits.lantern,
		Shield = function()
			return Bits.shield(green, Marks.of(mark))
		end,
	}
end
function Spot.live(l: Live.Live)
	l:leaf(cf(-2.3, 0.05, -0.1))
	l:hang("Lantern", cf(0, 7.9, 3.2), { amp = 0.12 })
	l:light(v3(0, 6.2, 3.4), 14, 1.1)
	Bits.arm(l, cf(6.8, 11.2, 8.2))
	l:smoke(v3(-7.3, 42.6, -12), 1)
	l:people()
end

return Spot
