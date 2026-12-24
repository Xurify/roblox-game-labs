--!strict
--!native
--[[ Nook: the right side of the hall, opposite the door of the bus. Lou's counter with the small shelf, two bays of boards
where the parts hang, the stove with its bench, the small table where the caught aliens play cards, the photographs, and the
thing under the sheet.
  Nook.carve(s)     Nook.BENCH, Nook.TABLE, Nook.LOU, Nook.COATS, Nook.PHOTOS ... = places for figures and other parts ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Pane = require(Places.Kit.Pane)
local Yard = require(Places.Kit.Yard)
local Hall = require(script.Parent.Hall)

local Nook = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local F = -1.5
local X1 = Hall.X1
local K = Hall.COLOURS
local OLIVE, PLUM, EMBER = c(150, 160, 110), c(132, 98, 128), c(255, 132, 60)

-- ---------------------------------------------------------------- places
Nook.LOU = CFrame.lookAt(v3(37, F, -31.6), v3(14, F, -20))
Nook.STOVE = v3(37.6, F, 5.5)
Nook.BENCH = {} :: { CFrame } -- four seats before the stove; where somebody sits, looking into the fire
for i = 0, 3 do
	local z = 1.3 + i * 2.8
	Nook.BENCH[i + 1] = CFrame.lookAt(v3(29.6, F + 2, z), v3(37.6, F + 2, 5.5 + (z - 5.5) * 0.4))
end
Nook.TABLE = v3(33.6, F, 16.6)
Nook.SEATS = {} :: { CFrame } -- six crates around the small table, for the aliens
for i = 0, 5 do
	local a = i / 6 * 2 * pi + 0.35
	local p = Nook.TABLE + v3(cos(a) * 3.1, 1.15, sin(a) * 3.1)
	Nook.SEATS[i + 1] = CFrame.lookAt(p, v3(Nook.TABLE.X, p.Y, Nook.TABLE.Z))
end
Nook.PHOTOS = Hall.right(F + 10.6, 16.5, 1.5) -- the cork board, 9 x 6: photographs go here
Nook.PHOTOS_SIZE = v2(8.4, 5.4)
Nook.COATS = Hall.right(F + 6.4, 38.5, 1.3) -- the hooks for the coats hang here, 8 wide
Nook.SHEET = v3(31.6, F, 27.8)
Nook.KETTLE = cf(37.3, F + 5.35, 4.9) * ang(0, 0.6, 0)
Nook.SHELF = {} :: { CFrame } -- the small shelf: five places on Lou's counter
for i = 0, 4 do
	Nook.SHELF[i + 1] = Hall.right(F + 4.05, -35.8 + i * 1.95, X1 - 31.6)
end

-- ---------------------------------------------------------------- Lou's counter
local function counter(s: Set)
	local z0, z1 = -37, -26.2
	local mid, long = (z0 + z1) / 2, z1 - z0
	s:put("wood", function(b)
		b:box(v3(3.6, 0.5, long), 0.16, cf(32, F + 3.8, mid), c(204, 150, 98))
		b:box(v3(2.7, 3.5, long - 0.8), 0.14, cf(32.3, F + 1.8, mid), vary(K.teal, 1.05))
		for i = 0, 3 do
			local z = z0 + 1.7 + i * 2.75
			b:box(v3(0.24, 2.5, 2.4), 0.08, cf(30.9, F + 1.9, z), vary(K.teal, 0.88))
			b:blob(Vector3.one * 0.36, 1, cf(30.7, F + 2.5, z), K.brass)
		end
		for _, z in { z0 - 0.1, z1 + 0.1 } do
			b:box(v3(0.44, 9.6, 0.44), 0.1, cf(30.3, F + 4.8, z), K.cream)
			b:box(v3(0.44, 11.4, 0.44), 0.1, cf(35.2, F + 5.7, z), K.cream)
			b:blob(Vector3.one * 0.7, 1, cf(30.3, F + 9.8, z), K.brass)
		end
		-- shelves behind him
		for j = 0, 3 do
			b:box(v3(1.9, 0.3, long + 1), 0.06, cf(X1 - 1.8, F + 4.8 + j * 2.8, mid), c(184, 130, 88))
		end
		for _, z in { z0 - 0.4, mid, z1 + 0.4 } do
			b:box(v3(1.9, 12, 0.4), 0.06, cf(X1 - 1.8, F + 8, z), vary(K.rib, 1.1))
		end
		-- a crate of apples and a broom at the side
		b:box(v3(2, 1.5, 2.4), 0.1, cf(31.6, F + 0.75, z1 + 1.8) * ang(0, 0.2, 0), K.pine)
	end)
	s:put("soft", function(b)
		-- the striped cloth hangs a little in the middle of each stripe
		local n = 10
		for i = 0, n - 1 do
			local w = (long + 0.8) / n
			local z = z0 - 0.4 + (i + 0.5) * w
			local col = if i % 2 == 0 then K.coral else K.cream
			b:box(v3(6.7, 0.18, w), 0.03, cf(32.6, F + 10.7, z) * ang(0, 0, 0.3), col)
			b:lathe({ v2(w / 2, 0), v2(w / 2, 0.14), v2(0, 0.14) }, 12, cf(29.42, F + 9.4, z) * ang(0, 0, pi / 2), col)
		end
	end)
	s:put("plain", function(b)
		for j = 0, 3 do
			local z = z0 + 0.4
			local k = 0
			while z < z1 - 0.4 do
				k += 1
				local t = hash(k, j)
				local col = ({ K.coral, K.gold, K.teal, K.cream, OLIVE, PLUM, c(206, 150, 120) })[1 + math.floor(
					t * 6.99
				)]
				local at = cf(X1 - 1.9 + (hash(j, k) - 0.5) * 0.3, F + 4.95 + j * 2.8, z)
				if (k + j) % 3 == 0 then
					b:box(
						v3(1.3, 0.9 + t * 0.8, 1.3),
						0.08,
						at * cf(0, 0.45 + t * 0.4, 0) * ang(0, t - 0.5, 0),
						vary(col, 0.9)
					)
					b:box(v3(1.36, 0.2, 0.34), 0.03, at * cf(0, 0.45 + t * 0.4, 0) * ang(0, t - 0.5, 0), K.cream)
					z += 1.75
				elseif (k + j) % 5 == 1 then
					-- a roll of rope
					b:lathe(
						{ v2(0.3, 0), v2(0.62, 0.1), v2(0.62, 0.7), v2(0.3, 0.8), v2(0.26, 0.4) },
						12,
						at,
						c(214, 182, 128)
					)
					z += 1.5
				else
					b:lathe({
						v2(0.42, 0),
						v2(0.46, 0.9 + t * 0.6),
						v2(0.3, 1.1 + t * 0.6),
						v2(0.34, 1.34 + t * 0.6),
						v2(0, 1.34 + t * 0.6),
					}, 9, at, { col, col, col, K.brass, K.brass })
					z += 1.05
				end
			end
		end
		for i = 0, 8 do
			b:blob(
				Vector3.one * 0.72,
				1,
				cf(31.6 + (hash(i, 1) - 0.5) * 1.3, F + 1.6 + hash(i, 3) * 0.3, z1 + 1.9 + (hash(i, 2) - 0.5) * 1.6),
				vary(c(206, 64, 46), 0.86 + hash(i, 4) * 0.3)
			)
		end
	end)
	s:put("metal", function(b)
		-- the till: brass, round shoulders, a crank
		local at = Hall.right(F + 4.05, z1 - 1.3, X1 - 32.2)
		b:extrude({ v2(-1, 0), v2(1, 0), v2(1, 0.9), v2(0.5, 1.7), v2(-0.5, 1.7), v2(-1, 0.9) }, 1.5, 0.12, at, K.brass)
		b:box(v3(1.1, 0.6, 0.2), 0.06, at * cf(0, 2, 0), K.brass)
		for i = 0, 5 do
			b:lathe(
				{ v2(0.14, 0), v2(0.14, 0.12), v2(0, 0.14) },
				8,
				at * cf(-0.6 + (i % 3) * 0.6, 0.55 + math.floor(i / 3) * 0.42, 0.76) * ang(pi / 2, 0, 0),
				K.cream
			)
		end
		b:tube({ at * v3(1.05, 0.9, 0), at * v3(1.4, 0.9, 0), at * v3(1.4, 0.9, 0.7) }, 0.08, 5, K.iron)
	end)
	s:lamp(v3(32.6, F + 8.4, mid), 11, Hall.WARM, 0.7)
	s:put("glow", function(b)
		b:blob(v3(0.9, 0.8, 0.9), 1, cf(33, F + 8.7, mid + 2.6), c(255, 216, 148))
		b:blob(v3(0.9, 0.8, 0.9), 1, cf(33, F + 8.7, mid - 2.6), c(255, 216, 148))
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
end

-- ---------------------------------------------------------------- the boards where the parts hang
-- they stand a good step out from the wall, like the front of a shop; on top is what does not fit anywhere
Nook.DEEP = 4.6
local function bays(s: Set)
	local D = Nook.DEEP
	s:put("wood", function(b)
		for _, z in { -16.5, -5.5 } do
			for k = 0, 5 do
				b:box(
					v3(1.76, 14, 0.3),
					0.05,
					Hall.right(F + 10, z - 4.5 + k * 1.8, D - 0.3),
					vary(c(208, 174, 132), 0.9 + hash(z, k) * 0.16)
				)
			end
			-- wooden pegs
			for i = 0, 5 do
				for j = 0, 5 do
					b:lathe(
						{ v2(0.13, 0), v2(0.11, 0.42), v2(0.15, 0.5), v2(0, 0.56) },
						6,
						Hall.right(F + 5 + j * 2.2, z - 4.2 + i * 1.68, D - 0.15) * ang(pi / 2, 0, 0),
						vary(K.rib, 1.16)
					)
				end
			end
			-- drawers below
			for k = 0, 2 do
				b:box(
					v3(3.3, 2.1, 0.5),
					0.1,
					Hall.right(F + 1.75, z - 3.6 + k * 3.6, D - 0.1),
					vary(K.teal, 0.9 + hash(k, z) * 0.16)
				)
				b:blob(v3(0.8, 0.3, 0.3), 1, Hall.right(F + 1.9, z - 3.6 + k * 3.6, D + 0.25), K.brass)
			end
		end
		for _, z in { -22, -11, 0 } do
			b:box(v3(0.6, 17.6, D + 0.2), 0.14, Hall.right(F + 8.8, z, D / 2), K.rib)
			b:box(v3(0.8, 0.8, 0.8), 0.1, Hall.right(F + 17.5, z, D - 0.1), K.cream)
		end
		b:box(v3(22.8, 0.6, D + 0.9), 0.14, Hall.right(F + 17.4, -11, D / 2 + 0.1), K.rib)
		b:box(v3(22, 0.5, 1), 0.12, Hall.right(F + 3.2, -11, D), K.rib)
		b:box(v3(22, 0.5, 0.8), 0.12, Hall.right(F + 0.3, -11, D), K.rib)
		-- crates and a rolled chart on top
		for i, q in { { -20, 1.8, 2.6 }, { -17.2, 1.3, 2 }, { -8.6, 2.2, 3 }, { -1.8, 1.5, 2.2 } } do
			b:box(
				v3(q[3], q[2], 2.4),
				0.12,
				Hall.right(F + 17.7 + q[2] / 2, q[1], 2.6) * ang(0, (hash(i, 1) - 0.5) * 0.5, 0),
				vary(({ K.coral, K.pine, K.pine, K.teal })[i], 0.92)
			)
		end
		for i = 0, 2 do
			b:tube({ v3(X1 - 1.6 - i * 0.7, F + 18.1, -15.4), v3(X1 - 2 - i * 0.6, F + 18.1, -10.6) }, 0.36, 8, K.cream)
		end
	end)
	s:put("plain", function(b)
		-- the shadow of every part is painted on the boards: you see at once what is gone
		for _, q in Nook.SHADOWS do
			local x, y, w, h = q[1], q[2], q[3], q[4]
			b:box(v3(w, h, 0.03), 0.01, Hall.right(y, x, D - 0.13), c(178, 140, 104))
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.02 })
	for _, z in { -16.5, -5.5 } do
		Hall.gooseneck(s, Hall.right(F + 17.6, z, D + 0.4), 3.6, K.teal, 1.4)
		s:lamp(Hall.right(F + 10, z, D + 6).Position, 11, Hall.WARM, 0.24)
	end
end
-- centre along the wall, centre of height, wide, high
Nook.SHADOWS = {
	{ -19, F + 13.2, 5.4, 4.9 },
	{ -13.9, F + 13.2, 3.4, 2.1 },
	{ -18.7, F + 8.1, 5.5, 4 },
	{ -13.6, F + 7.1, 3.6, 2.8 },
	{ -8.6, F + 13.2, 4.6, 2.9 },
	{ -8.6, F + 7.6, 3, 4 },
	{ -2.9, F + 9.6, 5.4, 9.8 },
} :: { { number } }

-- ---------------------------------------------------------------- the stove, the bench, the rug
local function stove(s: Set)
	local W = Nook.STOVE
	-- it looks at the bench, its door along -x
	local at = cf(W) * ang(0, -pi / 2, 0)
	s:put("metal", function(b)
		b:lathe({
			v2(1.7, 1),
			v2(2.15, 1.1),
			v2(2.25, 1.5),
			v2(2, 1.9),
			v2(2.15, 2.8),
			v2(2, 4.2),
			v2(2.3, 4.5),
			v2(2.3, 4.85),
			v2(1.1, 5.1),
			v2(0.62, 5.3),
			v2(0.62, 14),
		}, 22, at * cf(0, 0, -0.3), K.iron)
		-- the pipe bends once and goes out through the roof
		b:tube(
			Mesh.curve({
				at * v3(0, 13.6, -0.3),
				at * v3(0, 15.4, -0.3),
				at * v3(0, 17, 1.4),
				at * v3(0, 19.4, 2.6),
				at * v3(0, 23, 2.8),
				at * v3(0, 36, 2.8),
			}, 5),
			0.62,
			10,
			K.iron
		)
		for _, y in { 7, 10.4, 13.8 } do
			b:lathe({ v2(0.68, y), v2(0.76, y + 0.12), v2(0.68, y + 0.34) }, 14, at * cf(0, 0, -0.3), K.brass)
		end
		b:lathe({ v2(2.36, 4.55), v2(2.42, 4.68), v2(2.36, 4.82) }, 22, at * cf(0, 0, -0.3), K.brass)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + pi / 4
			b:tube(
				Mesh.curve({
					at * v3(cos(a) * 1.5, 1.2, sin(a) * 1.5 - 0.3),
					at * v3(cos(a) * 2.1, 0.8, sin(a) * 2.1 - 0.3),
					at * v3(cos(a) * 2.2, 0, sin(a) * 2.2 - 0.3),
				}, 3),
				0.24,
				6,
				K.brass
			)
		end
		-- the frame of the fire door with bars before it, a shelf for the ash
		for _, e in { -1, 1 } do
			b:box(v3(0.26, 2, 0.3), 0.06, at * cf(e * 1.12, 2.95, 1.76), K.brass)
			b:box(v3(2.5, 0.26, 0.3), 0.06, at * cf(0, 2.95 + e * 1, 1.76), K.brass)
		end
		for i = -2, 2 do
			b:box(v3(0.1, 1.8, 0.1), 0.02, at * cf(i * 0.4, 2.95, 1.86), K.iron)
		end
		b:box(v3(2.6, 0.2, 1), 0.06, at * cf(0, 1.6, 2.1), K.iron)
		-- a brass rail around it: here the socks dry
		for _, y in { 3.6 } do
			b:tube(
				Mesh.curve({ at * v3(-3.4, y, -1.6), at * v3(-3.5, y, 1.4), at * v3(-2.6, y, 2.8) }, 4),
				0.09,
				5,
				K.brass
			)
			b:tube(
				Mesh.curve({ at * v3(3.4, y, -1.6), at * v3(3.5, y, 1.4), at * v3(2.6, y, 2.8) }, 4),
				0.09,
				5,
				K.brass
			)
			for _, p in { v3(-3.5, 0, 1.2), v3(3.5, 0, 1.2), v3(-2.6, 0, 2.8), v3(2.6, 0, 2.8) } do
				b:tube({ at * p, at * (p + v3(0, y, 0)) }, 0.09, 5, K.brass)
			end
		end
	end)
	-- warm tiles on the wall and the floor, so that no spark reaches the wood
	s:put("plain", function(b)
		for i = 0, 6 do
			for j = 0, 6 do
				local t = hash(i, j)
				b:box(
					v3(1.24, 1.24, 0.16),
					0.05,
					Hall.right(F + 1.2 + j * 1.3, W.Z - 3.9 + i * 1.3, 0.62),
					vary(if (i + j) % 2 == 0 then c(214, 178, 130) else c(196, 108, 76), 0.88 + t * 0.2)
				)
			end
		end
		for i = 0, 5 do
			for j = 0, 4 do
				b:box(
					v3(1.36, 0.16, 1.36),
					0.05,
					cf(33.9 + i * 1.42, F + 0.06, W.Z - 2.9 + j * 1.42),
					vary(if (i + j) % 2 == 0 then c(206, 170, 126) else c(180, 98, 72), 0.86 + hash(i, j + 9) * 0.2)
				)
			end
		end
		-- a row of small wet boots
		for i, col in { K.coral, K.gold, K.teal, OLIVE } do
			for _, e in { -0.26, 0.26 } do
				local o = cf(33.4, F, 0.6 - i * 1.5 + e * 1.4) * ang(0, -pi / 2 + (hash(i, e * 9) - 0.5) * 0.4, 0)
				b:lathe({ v2(0.3, 0), v2(0.29, 1), v2(0.35, 1.08), v2(0.24, 1.08), v2(0, 0.8) }, 10, o, col)
				b:blob(v3(0.6, 0.5, 1), 1, o * cf(0, 0.24, 0.3), col)
			end
		end
		-- mugs on the stove's edge and on the bench
		for i, q in { { 36.1, 5.0, 7 }, { 36.2, 5.0, 7.7 } } do
			b:lathe(
				{ v2(0.26, 0), v2(0.3, 0.56), v2(0.24, 0.56), v2(0.22, 0.4), v2(0, 0.4) },
				10,
				cf(q[1], F + q[2] - 0.15, q[3] - 0.6),
				if i == 1 then K.coral else K.cream
			)
		end
	end)
	s:put("wood", function(b)
		-- logs, cut and stacked
		for j = 0, 3 do
			for i = 0, 4 - j do
				local o = cf(39.6, F + 0.5 + j * 0.86, W.Z + 5 - (4 - j) * 0.5 + i * 1 - 0.9) * ang(0, 0, pi / 2)
				local r = 0.46 + hash(i, j) * 0.08
				b:lathe(
					{ v2(0, -1.4), v2(r, -1.4), v2(r, 1.4), v2(0, 1.4) },
					9,
					o,
					{ c(232, 194, 140), c(232, 194, 140), c(126, 86, 64), c(232, 194, 140) }
				)
			end
		end
		-- the bench: one thick plank, bent around the fire, on turned legs
		local rows: { Vector3 }, back: { Vector3 } = {}, {}
		for i = 0, 14 do
			local t = i / 14 * 2 - 1
			local z = 5.5 + t * 6
			local x = 29.5 + (t * t) * 1.3
			rows[i + 1] = v3(x, F + 1.62, z)
			back[i + 1] = v3(x - 1.15, F + 3.7, z)
		end
		for i = 1, 14 do
			local a, d = rows[i], rows[i + 1]
			local along = CFrame.lookAt((a + d) / 2, d)
			b:box(v3(2.4, 0.4, (a - d).Magnitude + 0.12), 0.1, along, c(178, 112, 72))
			local p, q = back[i], back[i + 1]
			b:box(v3(0.34, 0.9, (p - q).Magnitude + 0.12), 0.1, CFrame.lookAt((p + q) / 2, q), c(190, 122, 78))
			if i % 3 == 2 then
				b:tube({ a + v3(-1, 0, 0), p }, 0.14, 6, vary(K.rib, 1.1))
			end
			if i == 2 or i == 7 or i == 13 then
				for _, e in { -0.8, 0.8 } do
					b:lathe(
						{ v2(0.16, 0), v2(0.24, 0.5), v2(0.16, 1), v2(0.24, 1.5) },
						8,
						cf(a.X + e, F, a.Z),
						vary(K.rib, 1.1)
					)
				end
			end
		end
	end)
	s:put("soft", function(b)
		-- the rug: rings of rags
		for i, r in { 6.4, 5.7, 4.9, 4.1, 3.2, 2.2, 1.2 } do
			b:lathe(
				{ v2(r, 0), v2(r - 0.05, 0.05 + i * 0.02), v2(0, 0.05 + i * 0.02) },
				34,
				cf(28.6, F, 5.5) * CFrame.new(),
				vary(({ K.coral, K.cream, K.teal, K.gold, PLUM, K.cream, K.coral })[i], 0.96)
			)
		end
		-- cushions, each from another sofa, and one blanket thrown over the end
		for i, q in Nook.BENCH do
			local x = 29.5 + ((q.Z - 5.5) / 6) ^ 2 * 1.3
			Carve.cushion(
				b,
				v3(2.1, 0.56, 2.2),
				cf(x, F + 2.02, q.Z) * ang(0, hash(i, 3) * 0.3, 0),
				({ OLIVE, K.coral, K.gold, K.teal })[i],
				4,
				16
			)
		end
		Carve.cushion(b, v3(1.7, 1.5, 0.6), cf(29.4, F + 3.2, 1.7) * ang(0.2, pi / 2 + 0.3, 0.2), PLUM, 4, 14)
		-- socks on the rail, one of them has a hole
		for i = 0, 3 do
			local o = cf(W) * ang(0, -pi / 2, 0) * cf(-3.5, 3.55, 0.9 - i * 0.62) * ang(0, pi / 2, 0)
			local col = ({ K.coral, K.coral, K.cream, K.teal })[i + 1]
			b:tube(
				{ o * v3(0, 0.1, 0.1), o * v3(0, -0.8, 0.12), o * v3(0, -1.05, 0.2), o * v3(0.42, -1.2, 0.22) },
				function(t)
					return 0.2 - t * 0.04
				end,
				7,
				{ col, col, K.cream, K.cream }
			)
		end
	end)
	s:lamp(W + v3(-2.6, 2.6, 0), 14, EMBER, 1.1)
	s:lamp(v3(33, F + 9, 5.5), 10, Hall.WARM, 0.35)
end

-- the fire itself: tongues that flicker behind the bars. Origin = the middle of the fire door, looking along +z
function Nook.fire(): MeshPart?
	local FLAME = {}
	for i = 0, 8 do
		FLAME[i + 1] = c(250, 176, 70):Lerp(c(214, 70, 22), i / 8)
	end
	return Craft.piece("Fire", "glow", function(b)
		Pane.lit(b, cf(0, 0, -0.1), 2, 1.8, { warm = c(226, 96, 34), lamp = v2(0, -0.6) })
		for i = 0, 6 do
			local x = -0.8 + i * 0.27
			local h = 0.7 + hash(i, 2) * 0.8
			b:tube(Mesh.curve({ v3(x, -0.85, 0), v3(x + 0.1, -0.5, 0.02), v3(x - 0.04, h - 0.9, 0) }, 4), function(t)
				return 0.2 * (1 - t) + 0.02
			end, 5, FLAME)
		end
	end)
end
Nook.FIRE = cf(Nook.STOVE) * ang(0, -pi / 2, 0) * cf(0, 2.95, 1.72)

-- a kettle; it dances when it boils. Origin = its foot
function Nook.kettle(): MeshPart?
	return Craft.piece("Kettle", "metal", function(b)
		b:lathe(
			{ v2(0.75, 0), v2(0.95, 0.2), v2(0.9, 0.8), v2(0.5, 1.2), v2(0.46, 1.26), v2(0.2, 1.4), v2(0, 1.42) },
			16,
			nil,
			c(204, 100, 72)
		)
		b:blob(Vector3.one * 0.26, 1, cf(0, 1.5, 0), K.brass)
		b:tube(Mesh.curve({ v3(0.8, 0.5, 0), v3(1.15, 0.7, 0), v3(1.35, 1.2, 0) }, 4), function(t)
			return 0.18 - t * 0.07
		end, 8, c(204, 100, 72))
		b:tube(
			Mesh.curve({ v3(-0.62, 0.95, 0), v3(-0.5, 1.9, 0), v3(0.5, 1.9, 0), v3(0.62, 0.95, 0) }, 5),
			0.09,
			6,
			c(60, 50, 56)
		)
	end)
end

-- ---------------------------------------------------------------- the small table, the photographs
local function corner(s: Set)
	local T = Nook.TABLE
	s:put("wood", function(b)
		-- a reel that once held cable
		b:lathe({
			v2(1.2, 0),
			v2(1.2, 0.3),
			v2(0.6, 0.34),
			v2(0.6, 1.7),
			v2(1.9, 1.74),
			v2(1.95, 1.8),
			v2(1.95, 2.02),
			v2(0, 2.02),
		}, 20, cf(T), c(206, 156, 106))
		for i, q in Nook.SEATS do
			local col = ({ K.pine, vary(K.teal, 1.1), K.pine, vary(K.coral, 0.96), K.pine, K.gold })[i]
			for k = 0, 2 do
				b:box(v3(1.5, 0.32, 1.5), 0.05, q * cf(0, -0.24 - k * 0.38, 0), vary(col, 0.9 + hash(i, k) * 0.2))
			end
		end
		-- the cork board
		b:box(v3(9.4, 6.4, 0.3), 0.12, Nook.PHOTOS * cf(0, 0, -0.24), K.cream)
	end)
	s:put("plaster", function(b)
		b:box(v3(8.6, 5.6, 0.2), 0.03, Nook.PHOTOS * cf(0, 0, -0.1), c(196, 146, 100))
	end, nil, { low = 0.96, high = 1.02, under = 0, grain = 0.1 })
	s:put("plain", function(b)
		-- cards: they do not know the rules. One plays with a bus ticket, one card stands in a mug
		for i = 0, 13 do
			local a, r = hash(i, 1) * 2 * pi, hash(i, 2) * 1.3
			b:box(
				v3(0.42, 0.03, 0.6),
				0.005,
				cf(T + v3(cos(a) * r, 2.05 + i * 0.012, sin(a) * r)) * ang(0, hash(i, 3) * 6, 0),
				if i % 3 == 0 then c(206, 92, 72) else c(244, 232, 206)
			)
		end
		for i = 0, 2 do
			b:box(
				v3(0.42, 0.6, 0.04),
				0.005,
				cf(T + v3(-0.1 + i * 0.2, 2.3, 0.3 - i * 0.22)) * ang(0.4 * (i % 2 * 2 - 1), 0.6 * i, 0),
				c(244, 232, 206)
			)
		end
		for i, q in Nook.SEATS do
			if i % 2 == 0 then
				local p = q * cf(0.5, 0.9, -1.6)
				b:lathe(
					{ v2(0.24, 0), v2(0.28, 0.5), v2(0.22, 0.5), v2(0.2, 0.36), v2(0, 0.36) },
					10,
					cf(p.X, F + 2.02, p.Z),
					({ K.coral, K.cream, K.teal })[i / 2]
				)
			end
		end
		-- pinned on the cork: old postcards. The photographs of the crew come beside them
		local at = Nook.PHOTOS
		for i, q in { { -3.4, 1.7, 0.1, 1 }, { 3.5, -1.7, -0.12, 2 }, { 3.3, 1.8, 0.07, 3 } } do
			local o = at * cf(q[1], q[2], 0.03) * ang(0, 0, q[3])
			b:box(v3(1.5, 1.1, 0.04), 0.01, o, c(246, 234, 208))
			b:box(
				v3(1.3, 0.9, 0.02),
				0.005,
				o * cf(0, 0, 0.03),
				({ c(120, 164, 176), c(236, 176, 110), c(150, 166, 102) })[i]
			)
			Pane.oval(b, 0.2, 0.1, 0.24, 0.24, o * cf(0, 0, 0.05), c(252, 226, 150), 0, 12)
			b:extrude(
				{ v2(-0.5, -0.4), v2(0.5, -0.4), v2(0, 0.06) },
				0.02,
				0.005,
				o * cf(-0.14, 0, 0.06),
				({ K.cream, K.coral, K.teal })[i]
			)
			b:blob(Vector3.one * 0.18, 1, o * cf(0, 0.44, 0.08), K.coral)
		end
	end)
	-- a cloth lampshade over the table, low, so that the corner is an island of light
	s:put("soft", function(b)
		local L = cf(T + v3(0, 7.6, 0))
		b:lathe(
			{ v2(1.7, 0), v2(1.72, 0.06), v2(1, 1.5), v2(0.24, 1.7), v2(0, 1.72) },
			22,
			L,
			{ K.cream, K.coral, K.coral, K.brass, K.brass }
		)
		for i = 0, 21 do
			local a = i / 22 * 2 * pi
			b:tube(
				{ L * v3(cos(a) * 1.7, 0.04, sin(a) * 1.7), L * v3(cos(a) * 1.72, -0.4, sin(a) * 1.72) },
				0.05,
				3,
				K.cream
			)
		end
		b:tube({ L * v3(0, 1.6, 0), L * v3(0, 24, 0) }, 0.06, 4, K.iron)
	end)
	s:put("glow", function(b)
		b:blob(v3(0.8, 0.8, 0.8), 1, cf(T + v3(0, 7.7, 0)), c(255, 214, 146))
		-- small bulbs along the cork board
		for i = 0, 8 do
			local x = -4.6 + i * 1.15
			b:blob(
				Vector3.one * 0.32,
				1,
				Nook.PHOTOS * cf(x, 3.4 + 0.34 * math.abs((i % 4) - 2) - 0.2, 0.3),
				c(255, 214, 146)
			)
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	s:lamp(T + v3(0, 6.6, 0), 9, Hall.WARM, 0.95)
	s:lamp((Nook.PHOTOS * cf(0, 2.6, 2.6)).Position, 7, Hall.WARM, 0.5)
end

-- ---------------------------------------------------------------- the thing under the sheet
Nook.STAGES = { stairs = 1, boat = 2, dive = 3, wings = 4 }
-- the cloth lies over something that nobody may see yet: you can make out steps, a dome, a fin
function Nook.cloth(kind: number): MeshPart?
	local function hidden(x: number, z: number): number
		if kind == 1 then
			-- four high steps that go up
			if math.abs(x) < 2.3 and math.abs(z) < 4.2 then
				return 1.9 + math.floor((z + 4.2) / 2.1) * 1.75
			end
		elseif kind == 2 then
			-- a funnel between two floats
			if v2(x, z).Magnitude < 1.3 then
				return 9
			elseif math.abs(math.abs(x) - 2.6) < 0.9 and math.abs(z) < 4 then
				return 4
			end
		elseif kind == 3 then
			-- a dome with a periscope
			local r = v2(x, z).Magnitude
			if math.abs(x - 1.4) < 0.4 and math.abs(z) < 0.4 then
				return 9.4
			elseif r < 3.4 then
				return 3 + math.sqrt(3.4 * 3.4 - r * r)
			end
		else
			if math.abs(z) < 0.8 and math.abs(x) < 4 then
				return 6 + math.abs(x) * 0.9
			end
		end
		return 0
	end
	-- a real cloth: 38 by 38 points, dropped on the thing and left to fall
	local N, SIZE, STEPS = 38, 15.4, 84
	local gap = SIZE / (N - 1)
	local px, py, pz = table.create(N * N, 0), table.create(N * N, 0), table.create(N * N, 0)
	local ox, oy, oz = table.create(N * N, 0), table.create(N * N, 0), table.create(N * N, 0)
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			local n = j * N + i + 1
			-- laid on a little askew, not quite flat: folds need something to begin with
			local x, z = (i / (N - 1) - 0.5) * SIZE, (j / (N - 1) - 0.5) * SIZE
			px[n] = x * 0.98 + z * 0.17 + sin(z * 1.7) * 0.05
			pz[n] = z * 0.98 - x * 0.17 + sin(x * 1.9) * 0.05
			py[n] = 11 + sin(x * 1.3 + z) * 0.12
			ox[n], oy[n], oz[n] = px[n], py[n], pz[n]
		end
	end
	local links: { number }, rest: { number } = {}, {}
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			for _, q in { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 }, { 2, 0 }, { 0, 2 } } do
				local a, d = i + q[1], j + q[2]
				if a < N and d >= 0 and d < N then
					table.insert(links, j * N + i + 1)
					table.insert(links, d * N + a + 1)
					table.insert(rest, gap * math.sqrt(q[1] * q[1] + q[2] * q[2]))
				end
			end
		end
	end
	for _ = 1, STEPS do
		for n = 1, N * N do
			local vx, vy, vz = (px[n] - ox[n]) * 0.96, (py[n] - oy[n]) * 0.96, (pz[n] - oz[n]) * 0.96
			ox[n], oy[n], oz[n] = px[n], py[n], pz[n]
			px[n] += vx
			py[n] += vy - 0.022
			pz[n] += vz
		end
		for _ = 1, 6 do
			for l = 1, #rest do
				local a, d = links[l * 2 - 1], links[l * 2]
				local dx, dy, dz = px[d] - px[a], py[d] - py[a], pz[d] - pz[a]
				local m = math.sqrt(dx * dx + dy * dy + dz * dz)
				local long = rest[l]
				-- cloth does not stretch, but it folds: pushing apart is weak
				local f = (m - long) / math.max(m, 0.001) * (if m > long then 0.5 else 0.12)
				px[a] += dx * f
				py[a] += dy * f
				pz[a] += dz * f
				px[d] -= dx * f
				py[d] -= dy * f
				pz[d] -= dz * f
			end
			for n = 1, N * N do
				local x, z = px[n], pz[n]
				local h = math.max(hidden(x, z), if x * x + z * z < 40 then 0 else -0.86) + 0.08
				if py[n] < h then
					-- beside a wall it is pushed out, on top it lies still
					if h - py[n] > 1 then
						local bx, bz, best = 0, 0, h - py[n]
						for _, q in { { 0.3, 0 }, { -0.3, 0 }, { 0, 0.3 }, { 0, -0.3 } } do
							local g = math.max(hidden(x + q[1], z + q[2]) + 0.08 - py[n], 0) + 0.3
							if g < best then
								bx, bz, best = q[1], q[2], g
							end
						end
						if bx ~= 0 or bz ~= 0 then
							px[n] += bx
							pz[n] += bz
							continue
						end
					end
					py[n] = h
					ox[n], oz[n] = px[n], pz[n]
				end
			end
			Craft.rest()
		end
	end
	-- iron out what the falling has left: every point goes half way to the middle of its four neighbours
	for _ = 1, 3 do
		for j = 1, N - 2 do
			for i = 1, N - 2 do
				local n = j * N + i + 1
				px[n] += ((px[n - 1] + px[n + 1] + px[n - N] + px[n + N]) / 4 - px[n]) * 0.5
				py[n] += ((py[n - 1] + py[n + 1] + py[n - N] + py[n + N]) / 4 - py[n]) * 0.5
				pz[n] += ((pz[n - 1] + pz[n + 1] + pz[n - N] + pz[n + N]) / 4 - pz[n]) * 0.5
			end
		end
	end
	return Craft.piece("Sheet", "soft", function(b)
		local canvas = c(214, 200, 172)
		local ids = {}
		for j = 0, N - 1 do
			for i = 0, N - 1 do
				local n = j * N + i + 1
				local col = canvas
				if i < 1 or j < 1 or i > N - 2 or j > N - 2 then
					col = K.coral
				elseif i >= 8 and i <= 12 and j >= 20 and j <= 24 then
					col = if i == 8 or i == 12 or j == 20 or j == 24 then K.cream else K.teal
				elseif i >= 24 and i <= 27 and j >= 9 and j <= 13 then
					col = if i == 24 or i == 27 or j == 9 or j == 13 then K.cream else K.gold
				elseif i % 12 == 6 then
					col = vary(canvas, 0.86) -- where the breadths are sewn together
				end
				ids[n] = b:vert(v3(px[n], py[n], pz[n]), vary(col, 0.97 + hash(i, j) * 0.06))
			end
			Craft.rest()
		end
		for j = 0, N - 2 do
			for i = 0, N - 2 do
				local n = j * N + i + 1
				Carve.face(
					b,
					ids[n],
					ids[n + 1],
					ids[n + N + 1],
					ids[n + N],
					v3((px[n] + px[n + 1]) * 0.12, 1, (pz[n] + pz[n + N]) * 0.12)
				)
			end
		end
	end, { low = 0.7, high = 1.04, under = 0.05, grain = 0.02 })
end

local function stand(s: Set)
	local at = cf(Nook.SHEET)
	s:put("wood", function(b)
		b:lathe({ v2(6.6, 0), v2(6.6, 0.7), v2(6.3, 0.9), v2(0, 0.9) }, 30, at, c(160, 112, 80))
		b:lathe({ v2(6.7, 0.28), v2(6.76, 0.4), v2(6.7, 0.56) }, 30, at, K.brass)
	end)
	s:put("soft", function(b)
		-- a rope around it on small brass posts
		for i = 0, 6 do
			local a0, a1 = pi * 0.55 + i * 0.3, pi * 0.55 + (i + 1) * 0.3
			local p, q = at * v3(cos(a0) * 8, 3, sin(a0) * 8), at * v3(cos(a1) * 8, 3, sin(a1) * 8)
			if i < 6 then
				b:tube(Mesh.curve({ p, (p + q) / 2 - v3(0, 0.7, 0), q }, 5), 0.14, 6, K.coral)
			end
			b:lathe(
				{ v2(0.6, 0), v2(0.5, 0.2), v2(0.13, 0.3), v2(0.13, 2.9), v2(0.3, 3.1), v2(0, 3.4) },
				10,
				cf(p.X, F, p.Z),
				K.brass
			)
		end
	end)
	Hall.gooseneck(s, Hall.right(F + 17.6, 27.5, 1), 5, K.coral, 1.7)
	s:lamp(Nook.SHEET + v3(-2, 12, 0), 14, Hall.WARM, 0.55)
end

-- ---------------------------------------------------------------- the last bay: coats, tyres, barrels
local function rest(s: Set)
	s:put("wood", function(b)
		for k = 0, 4 do
			b:box(
				v3(1.84, 8.4, 0.3),
				0.05,
				Hall.right(F + 6, 34.8 + k * 1.86, 0.75),
				vary(c(222, 184, 134), 0.9 + hash(k, 6) * 0.16)
			)
		end
		b:box(v3(9.6, 0.5, 1.4), 0.1, Hall.right(F + 10.4, 38.5, 1.2), K.rib)
		b:box(v3(8.4, 0.4, 1.8), 0.1, Hall.right(F + 1.7, 38.5, 1.9), c(178, 112, 72))
		for _, z in { 35.2, 41.8 } do
			b:box(v3(0.4, 1.6, 1.5), 0.08, Hall.right(F + 0.8, z, 1.9), K.rib)
		end
	end)
	s:put("plain", function(b)
		for i = 0, 2 do
			Hall.tyre(b, cf(21 + hash(i, 1) * 0.5, F + 0.8 + i * 1.6, 38 + hash(i, 2) * 0.5), 3, 1.6)
		end
		Hall.tyre(b, cf(26.2, F + 3, 41.6) * ang(1.32, 0, 0), 3, 1.6)
		for i, q in { { 16.4, 41, K.coral }, { 16.9, 37.2, K.teal } } do
			b:lathe({
				v2(1.4, 0),
				v2(1.6, 0.4),
				v2(1.6, 1.4),
				v2(1.5, 1.5),
				v2(1.6, 1.6),
				v2(1.6, 3),
				v2(1.4, 3.6),
				v2(0, 3.6),
			}, 16, cf(q[1] :: number, F, q[2] :: number), vary(q[3] :: Color3, 0.86 + i * 0.04))
		end
		-- a hat box and two caps above the coats
		for i, z in { 36, 38.4, 40.6 } do
			b:lathe(
				{ v2(0.9, 0), v2(0.9, 1), v2(0.96, 1), v2(0.96, 1.3), v2(0, 1.3) },
				16,
				Hall.right(F + 10.65, z, 1.6),
				({ K.coral, K.gold, K.teal })[i]
			)
		end
	end)
	Hall.gooseneck(s, Hall.right(F + 15, 38.5, 1), 3.6, K.teal, 1.4)
end

-- baskets of green that hang between the ribs
local function green(s: Set)
	s:put("leaf", function(b)
		for i, z in { -23.6, 11, 33 } do
			local at = v3(X1 - 3.4, F + 18.6, z)
			Yard.clump(b, at + v3(0, 0.5, 0), v3(3.4, 2.2, 3.4), c(74, 132, 92), 60, i * 7)
			for k = 0, 6 do
				local a = k / 7 * 2 * pi + i
				local o = v3(cos(a), 0, sin(a))
				local long = 2 + hash(k, i) * 3.4
				local path =
					Mesh.curve({ at + o * 1.2, at + o * 1.9 - v3(0, 0.9, 0), at + o * 1.8 - v3(0, long, 0) }, 4)
				b:tube(path, 0.05, 3, c(70, 112, 78))
				for j = 2, #path do
					for _, e in { -1, 1 } do
						local q = CFrame.lookAt(path[j], path[j] + o) * ang(0.5, 0, e * 0.9) * cf(e * 0.26, 0, 0)
						local col = vary(c(86, 146, 96), 0.84 + hash(j, k) * 0.36)
						local l1, l2 = b:vert(q * v3(-0.3, 0, 0), col), b:vert(q * v3(0, 0.03, 0.2), vary(col, 1.1))
						local l3, l4 =
							b:vert(q * v3(0.32, -0.06, 0), col), b:vert(q * v3(0, 0.03, -0.2), vary(col, 0.9))
						b:quad(l1, l2, l3, l4)
						b:quad(l1, l4, l3, l2)
					end
				end
			end
		end
	end)
	s:put("soft", function(b)
		for _, z in { -23.6, 11, 33 } do
			local at = v3(X1 - 3.4, F + 18.6, z)
			b:lathe(
				{ v2(0.5, -1.2), v2(1.1, -0.8), v2(1.36, 0.2), v2(1.2, 0.2), v2(0, 0) },
				14,
				cf(at),
				c(190, 128, 84)
			)
			for k = 0, 2 do
				local a = k / 3 * 2 * pi
				b:tube({ at + v3(cos(a) * 1.3, 0.2, sin(a) * 1.3), at + v3(0, 4.6, 0) }, 0.05, 4, K.cream)
			end
		end
	end)
end

function Nook.carve(s: Set)
	counter(s)
	bays(s)
	stove(s)
	corner(s)
	stand(s)
	rest(s)
	green(s)
end

return Nook
