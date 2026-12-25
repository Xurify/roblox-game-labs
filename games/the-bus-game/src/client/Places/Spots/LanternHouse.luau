--!strict
--!native
--[[ Lantern House (plc_03): the home of many kids. What you remember: the house IS a lantern. A tower with eight sides of
glass, iron ribs and a bell-shaped roof with a ring, and on the glass you see the shadows of the stairs and of kids who go up
to bed. Around it stand houses that were added one after the other, with a light in every window. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Bits = require(Places.Kit.Bits)
local Block = require(Places.Kit.Block)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Marks = require(Places.Kit.Marks)
local Pane = require(Places.Kit.Pane)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local IRON, IRON2, BRASS = c(56, 72, 82), c(74, 94, 100), c(226, 168, 84)
local PLASTER, BEAM, TRIM = c(226, 200, 160), c(104, 68, 54), c(240, 226, 200)
local SLATE = { c(78, 88, 120), c(92, 98, 132), c(66, 78, 106), c(104, 96, 126) }
local RUST = { c(150, 78, 62), c(170, 92, 68), c(132, 66, 60) }

-- the tower: eight sides, one of them looks at the bus. R(y) = distance of the corners from the middle
local MID = v3(0, 0, -10.4)
local FOOT, SILL, EAVE = 11.2, 12.4, 35
local function corner(k: number, r: number, y: number): Vector3
	local a = (k + 0.5) / 8 * 2 * pi + pi / 2
	return MID + v3(cos(a) * r, y, sin(a) * r)
end
local function radius(y: number): number
	return 10.2 + 2.6 * Yard.smooth(SILL, EAVE, y)
end
-- the frame of side k at height y: x along the side, z out of it. Side 0 looks at the bus
local function side(k: number, y: number): CFrame
	local a, d = corner(k, radius(y), y), corner(k - 1, radius(y), y)
	local up = (corner(k, radius(y + 1), y + 1) + corner(k - 1, radius(y + 1), y + 1)) / 2 - (a + d) / 2
	local x = (d - a).Unit
	return CFrame.fromMatrix((a + d) / 2, x, up.Unit, x:Cross(up.Unit))
end
Spot.side = side
Spot.width = function(y: number): number
	return (corner(0, radius(y), y) - corner(-1, radius(y), y)).Magnitude
end

function Spot.land(): (number, number) -> number
	return Yard.land(17, 21, -0.4)
end

function Spot.tower(s: Set)
	-- the ground floor: stones, and the way in
	for k = -3, 4 do
		local w = (corner(k, FOOT, 0) - corner(k - 1, FOOT, 0)).Magnitude
		local a, d = corner(k, FOOT, 0), corner(k - 1, FOOT, 0)
		local x = (d - a).Unit
		local at = CFrame.fromMatrix((a + d) / 2, x, Vector3.yAxis, x:Cross(Vector3.yAxis))
		s:put("stone", function(b)
			local rows = 9
			for j = 0, rows - 1 do
				local h = 11 / rows
				local n = 6
				for i = 0, n do
					local l = w / n
					local mid = -w / 2 + (i + (if j % 2 == 0 then 0.5 else 0)) * l
					if mid > w / 2 + 0.1 then
						continue
					end
					local y = (j + 0.5) * h
					if k == 0 and math.abs(mid) < 2.3 + l * 0.4 and y < 8.6 then
						continue
					end
					local t = hash(i * 3 + j, k * 7)
					House.board(
						b,
						at * cf(mid, y, -0.36 + t * 0.12) * ang((t - 0.5) * 0.03, 0, 0),
						l - 0.12,
						h - 0.12,
						0.9,
						vary(c(158, 144, 146), 0.8 + t * 0.26)
					)
				end
			end
		end, nil, { low = 0.8, high = 1.04, under = 0.2, grain = 0.05 })
		if k == 1 or k == -1 then
			table.insert(s.panes, { at * cf(0, 5.4, 0.8), 2.6, 3.8 })
			s:put("wood", function(b)
				b:box(v3(3.4, 4.6, 0.6), 0.16, at * cf(0, 5.4, 0.1), IRON)
			end)
			s:put("glow", function(b)
				Pane.lit(b, at * cf(0, 5.4, 0.45), 2.6, 3.8, { who = if k == 1 then "cat" else "mouse", seed = k + 4 })
			end, nil, { low = 1, high = 1, under = 0, grain = 0 })
			s:put("metal", function(b)
				b:box(v3(0.14, 3.8, 0.14), 0.02, at * cf(0, 5.4, 0.5), IRON)
				b:box(v3(2.6, 0.14, 0.14), 0.02, at * cf(0, 5.8, 0.5), IRON)
			end)
		end
	end
	-- two iron rings: under the glass and over it
	s:put("metal", function(b)
		for _, q in { { 10.9, 11.9, 1.3 }, { 12.2, 10.9, 0.5 }, { EAVE + 0.3, 13.6, 1.4 }, { 23.4, 11.9, 0.55 } } do
			local rows: { { number } } = {}
			for j, e in { { -0.5, 0 }, { -0.3, 0.3 }, { 0.3, 0.3 }, { 0.5, 0 } } do
				rows[j] = {}
				for k = 0, 7 do
					rows[j][k] = b:vert(corner(k, q[2] + e[2], q[1] + e[1] * q[3]), IRON2)
				end
			end
			for j = 1, 3 do
				for k = 0, 7 do
					local m = (k + 1) % 8
					local out = corner(k, 1, 0) + corner(m, 1, 0) - MID * 2
					Carve.face(b, rows[j][k], rows[j][m], rows[j + 1][m], rows[j + 1][k], out)
				end
			end
		end
		-- the ribs at the corners, and thin bars in the glass
		for k = 0, 7 do
			local path = {}
			for i = 0, 6 do
				local y = 11 + (EAVE - 11) * i / 6
				path[i + 1] = corner(k, radius(y) + 0.1, y)
			end
			b:tube(path, 0.46, 6, IRON)
			b:blob(Vector3.one * 1.5, 1, cf(corner(k, 14.3, EAVE + 0.2)), BRASS)
			-- brackets like curls under the roof
			b:tube(
				Mesh.curve({
					corner(k, radius(EAVE - 5) + 0.2, EAVE - 5),
					corner(k, 14, EAVE - 3.4),
					corner(k, 15.2, EAVE - 0.6),
				}, 3),
				0.2,
				5,
				IRON
			)
		end
		for k = -2, 2 do
			for _, x in { -0.25, 0.25 } do
				local path = {}
				for i = 0, 4 do
					local y = SILL + (EAVE - SILL) * i / 4
					path[i + 1] = side(k, y) * v3(x * Spot.width(y), 0, 0.02)
				end
				b:tube(path, 0.11, 4, IRON)
			end
			for _, y in { 17.6, 29 } do
				local w = Spot.width(y) / 2
				b:tube({ side(k, y) * v3(-w, 0, 0), side(k, y) * v3(w, 0, 0) }, 0.11, 4, IRON)
			end
		end
	end)
	-- the glass: it glows from a big flame in the middle, the light is nowhere the same
	s:put("glow", function(b)
		local flame = MID + v3(0, 22.5, 0)
		for k = -3, 4 do
			local n, m = 8, 12
			local ids: { { number } } = {}
			for j = 0, m do
				ids[j] = {}
				local y = SILL + (EAVE - SILL) * j / m
				local w = Spot.width(y)
				for i = 0, n do
					local p = side(k, y) * v3((i / n - 0.5) * w, 0, -0.3)
					local d = (p - flame).Magnitude - 11
					local e = math.abs(i / n - 0.5) * 2
					local t = math.clamp(1.02 - d * 0.1 - e * e * 0.2, 0.24, 1)
					ids[j][i] = b:vert(p, Color3.new(0.6 + t * 0.4, 0.2 + t * 0.56, 0.06 + t * t * 0.36))
				end
			end
			for j = 0, m - 1 do
				for i = 0, n - 1 do
					Carve.face(
						b,
						ids[j][i],
						ids[j][i + 1],
						ids[j + 1][i + 1],
						ids[j + 1][i],
						side(k, 20):VectorToWorldSpace(Vector3.zAxis)
					)
				end
			end
		end
		-- shadows on the glass: stairs that wind up from side to side, and who lives here
		local DARK = c(150, 78, 34)
		for k = -2, 2 do
			local from = 13.4 + (k + 2) * 3.4
			local steps = 8
			for i = 0, steps - 1 do
				local x0, x1 = -0.5 + i / steps, -0.5 + (i + 1) / steps
				local y = from + (i + 0.5) / steps * 3.4
				local w = Spot.width(y)
				local at = side(k, y) * cf(0, 0, -0.2)
				Pane.flat(b, {
					v2(x0 * w, -0.75),
					v2(x1 * w, -0.35),
					v2(x1 * w, 0.21),
					v2(x0 * w, 0.21),
				}, at, DARK)
				Pane.flat(b, {
					v2((x0 + 0.04) * w, 0.2),
					v2((x0 + 0.055) * w, 0.2),
					v2((x0 + 0.055) * w, 2.1),
					v2((x0 + 0.04) * w, 2.1),
				}, at, DARK)
			end
			local a, d =
				side(k, from + 2.2) * v3(-0.5 * Spot.width(from), 0, -0.18),
				side(k, from + 5.6) * v3(0.5 * Spot.width(from + 3), 0, -0.18)
			b:tube({ a, d }, 0.13, 4, DARK)
		end
		-- shelves of beds on the upper floor
		for _, q in
			{ { -1, 28.4, "owl", -0.18 }, { 1, 18, "frog", 0.2 }, { 0, 28.6, "fox", 0.1 }, { 1, 30.2, "mouse", -0.1 } }
		do
			local k, y = q[1] :: number, q[2] :: number
			local w = Spot.width(y)
			Pane.who(b, side(k, y) * cf((q[4] :: number) * w, 0, -0.16), q[3] :: string, 1.25, DARK)
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	-- the roof: a bell of eight sheets, a cap with holes, a ring to carry it by
	s:put("metal", function(b)
		local line = {
			{ EAVE + 0.4, 15.8 },
			{ EAVE + 1.1, 15.9 },
			{ EAVE + 3.6, 11.6 },
			{ EAVE + 7, 7.4 },
			{ EAVE + 10.6, 4.6 },
			{ EAVE + 12.4, 4 },
		}
		local last: { [number]: number }? = nil
		for j, q in line do
			local row: { [number]: number } = {}
			for k = 0, 7 do
				row[k] = b:vert(corner(k, q[2], q[1]), vary(IRON2, if j == 1 then 0.7 else 0.95 + j * 0.03))
			end
			if last then
				for k = 0, 7 do
					local m = (k + 1) % 8
					local out = corner(k, 1, 1) + corner(m, 1, 1) - MID * 2
					Carve.face(b, last[k], last[m], row[m], row[k], out)
				end
			end
			last = row
		end
		-- the underside, warm from the glass
		local a: { [number]: number }, d: { [number]: number } = {}, {}
		for k = 0, 7 do
			a[k], d[k] =
				b:vert(corner(k, 15.8, EAVE + 0.4), c(150, 110, 80)),
				b:vert(corner(k, 12, EAVE + 0.5), c(236, 170, 100))
		end
		for k = 0, 7 do
			local m = (k + 1) % 8
			Carve.face(b, a[k], a[m], d[m], d[k], v3(0, -1, 0))
		end
		for k = 0, 7 do
			local path = {}
			for i = 2, #line do
				path[i - 1] = corner(k, line[i][2] + 0.1, line[i][1] + 0.1)
			end
			b:tube(path, 0.3, 5, IRON)
		end
		b:lathe({
			v2(4.2, EAVE + 12.2),
			v2(4.4, EAVE + 13),
			v2(2.9, EAVE + 13.4),
			v2(2.7, EAVE + 15.2),
			v2(3.5, EAVE + 15.5),
			v2(3.2, EAVE + 16.2),
			v2(1.4, EAVE + 17.2),
			v2(0.7, EAVE + 17.6),
			v2(0, EAVE + 17.7),
		}, 16, cf(MID), IRON2)
		local ring = {}
		for i = 0, 22 do
			local t = i / 22 * 2 * pi
			ring[i + 1] = MID + v3(sin(t) * 3.1, EAVE + 20.4 - cos(t) * 3.1, 0)
		end
		b:tube(ring, 0.42, 8, BRASS)
	end)
	s:put("glow", function(b)
		-- holes in the cap
		for i = 0, 7 do
			local t = i / 8 * 2 * pi
			b:blob(
				v3(0.9, 0.9, 0.4),
				1,
				cf(MID + v3(sin(t) * 2.76, EAVE + 14.3, cos(t) * 2.76)) * ang(0, t, 0),
				c(255, 206, 128)
			)
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
end

-- the way in: a little roof on two posts, boots of everybody in a row
function Spot.porch(s: Set)
	local z = MID.Z + FOOT * cos(pi / 8)
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			b:box(v3(0.7, 8.4, 0.9), 0.12, cf(e * 2.75, 4.2, z + 0.2), TRIM)
			b:tube(
				Mesh.curve({ v3(e * 4, 8.2, z), v3(e * 4.1, 9.2, z + 1.4), v3(e * 4, 10, z + 3.2) }, 4),
				0.24,
				6,
				BEAM
			)
		end
		b:box(v3(6.2, 0.8, 1), 0.16, cf(0, 8.4, z + 0.2), TRIM)
		for _, e in { -1, 1 } do
			for j = 0, 3 do
				for i = 0, 3 do
					House.tile(
						b,
						cf(e * (0.6 + i * 1.15), 12.1 - i * 0.62 + 0.1, z + 0.4 + j * 0.95)
							* ang(0, 0, -e * 0.5)
							* ang(0.02, 0, 0),
						1.3,
						1.15,
						0.26,
						vary(SLATE[1 + (i + j) % 4], 0.86 + hash(i, j) * 0.3),
						true
					)
				end
			end
		end
		b:box(v3(5.4, 0.5, 2), 0.16, cf(0, 0.1, z + 1), c(176, 156, 150))
	end)
	s:put("plain", function(b)
		-- boots: twelve pairs, from big to very small
		local cols = { c(222, 160, 56), c(188, 66, 56), c(64, 120, 126), c(96, 140, 74), c(150, 92, 130) }
		for i = 0, 7 do
			local k = 1 - i * 0.075
			for _, e in { -0.17, 0.17 } do
				local at = cf(-3.7 - i * 0.92 + e * 1.4, 0, z + 0.5 - i * 0.32)
					* ang(0, pi / 2 + 0.24, 0)
					* ang(0, hash(i, 2) * 0.4, 0)
				b:lathe({
					v2(0.2 * k, 0),
					v2(0.24 * k, 0.2),
					v2(0.19 * k, 0.6 * k),
					v2(0.25 * k, 1.1 * k),
					v2(0.16 * k, 1.1 * k),
				}, 8, at, cols[1 + i % 5])
				b:blob(v3(0.72, 0.4, 0.4) * k, 1, at * cf(-0.26 * k, 0.17, 0), cols[1 + i % 5])
			end
		end
	end)
	House.hall(s, cf(0, 0, z - 0.6), c(214, 150, 84), c(198, 132, 76), {
		c(222, 160, 56),
		c(188, 66, 56),
		c(64, 120, 126),
		c(222, 160, 56),
	})
	return z
end

function Spot.wings(s: Set)
	local function win(who: string?, seed: number, more: { [string]: any }?): any
		local o: { [string]: any } = { frame = TRIM, pane = { who = who, seed = seed }, seed = seed }
		for k, v in more or {} do
			o[k] = v
		end
		return o
	end
	local m = s:mark()
	-- left: long and low, half timbered, two rows of windows
	Block.new(s, cf(-23.5, 0, -7) * ang(0, 0.1, 0), {
		w = 24,
		h = 16,
		d = 15,
		peak = 11,
		along = true,
		skin = "plaster",
		wall = PLASTER,
		trim = TRIM,
		beams = BEAM,
		roof = SLATE,
		round = true,
		front = {
			{ -8, 4.9, 3.4, 3.8, win("hare", 1, { box = true, bloom = c(206, 90, 74), shutter = c(70, 116, 112) }) },
			{ 0, 4.9, 3.4, 3.8, win(nil, 2, { box = true, bloom = c(240, 210, 120), shutter = c(70, 116, 112) }) },
			{
				7.2,
				4.9,
				3.4,
				3.8,
				win("duckling", 3, { box = true, bloom = c(206, 90, 74), shutter = c(70, 116, 112) }),
			},
			{ -8, 12, 3, 3.6, win(nil, 4) },
			{ 0, 12, 3, 3.6, win("cat", 5) },
			{ 7.2, 12, 3, 3.6, win("hedgehog", 6) },
		},
		left = { { 0, 5, 3, 3.8, win("owl", 7) }, { 0, 12, 3, 3.6, win(nil, 8) }, { 0, 20, 2.4, 3, win("mouse", 9) } },
	})
	-- its dormers
	for i, x in { -30.5, -22 } do
		Block.new(s, cf(x, 16.6, -8.6 - (if i == 1 then -0.7 else 0)) * ang(0, 0.1, 0), {
			w = 4.6,
			h = 4,
			d = 7,
			peak = 3,
			skin = "plaster",
			wall = PLASTER,
			trim = TRIM,
			roof = SLATE,
			base = 0,
			thin = 0.5,
			over = 0.6,
			front = { { 0, 2.3, 2.4, 2.6, win(if i == 1 then "fox" else "frog", 10 + i, { sill = false }) } },
		})
	end
	-- right: thin and tall, leans a little towards the lantern
	Block.new(s, cf(17.5, 0, -6), {
		w = 12.5,
		h = 22,
		d = 16,
		peak = 9.5,
		wall = c(188, 122, 88),
		trim = TRIM,
		roof = RUST,
		round = true,
		front = {
			{ -2.9, 5, 3, 3.8, win("fox", 13, { box = true, bloom = c(240, 210, 120), shutter = c(64, 84, 104) }) },
			{ 2.9, 5, 3, 3.8, win(nil, 14, { box = true, bloom = c(150, 170, 206), shutter = c(64, 84, 104) }) },
			{ -2.9, 12, 2.8, 3.6, win(nil, 15) },
			{ 2.9, 12, 2.8, 3.6, win("hare", 16) },
			{ 0, 19.4, 3, 3.6, win("cat", 17) },
			{ 0, 25.8, 2.2, 2.6, win("owl", 18, { sill = false }) },
		},
		right = {
			{ -4, 5, 2.8, 3.6, win(nil, 19) },
			{ 3, 5, 2.8, 3.6, win("mouse", 20) },
			{ -4, 13, 2.8, 3.6, win("frog", 21) },
			{ 3, 13, 2.8, 3.6, win(nil, 22) },
		},
	})
	-- far right: a low house with a balcony of washing
	Block.new(s, cf(32.5, 0, -10) * ang(0, -0.14, 0), {
		w = 16,
		h = 12.5,
		d = 13,
		peak = 9,
		along = true,
		skin = "plaster",
		wall = c(202, 176, 150),
		trim = TRIM,
		beams = BEAM,
		roof = SLATE,
		round = true,
		front = {
			{ -4.6, 4.8, 3, 3.6, win("hedgehog", 23, { box = true, bloom = c(206, 90, 74) }) },
			{ 1.4, 4.8, 3, 3.6, win("mouse", 24) },
			{ 5.6, 4.8, 2.6, 3.6, win(nil, 25) },
			{ -4.6, 10, 2.6, 2.6, win(nil, 26) },
			{ 1.4, 10, 2.6, 2.6, win("duckling", 27) },
		},
		right = { { 0, 5, 3, 3.6, win(nil, 28) }, { 0, 14, 2.4, 3, win("fox", 29) } },
	})
	s:warp(function(p)
		-- everything leans to the lantern, the higher the more
		local k = math.max(0, p.Y - 8) / 24
		local to = math.clamp(-p.X / 20, -1, 1)
		return v3(
			p.X + to * k * k * 1.5 + sin(p.Y * 0.2 + p.X * 0.1) * 0.24,
			p.Y + sin(p.X * 0.21) * 0.3 * math.min(p.Y / 14, 1),
			p.Z + k * 0.4
		)
	end, m)
	Block.chimney(s, cf(-28, 22, -14), 9, 2.3, -0.9)
	Block.chimney(s, cf(19.4, 26, -14), 9, 2, 1)
	Block.chimney(s, cf(35, 17, -17), 8.4, 2, 0.6)
end
Spot.SMOKE = { v3(-28.9, 32.6, -14), v3(20.4, 36.6, -14), v3(35.6, 27, -17) }

-- the garden: lamps along the way, two old trees with strings of lanterns, a swing
Spot.TREES = { v3(-43, 0, 0), v3(41, 0, -4) }
function Spot.yard(s: Set)
	local land = Spot.land()
	Yard.ground(s, land, function(x, z)
		-- the path is worn
		local d = math.abs(x + sin(z * 0.4) * 0.5)
		return if d < 3.4 and z > -1 and z < 10 then c(150, 134, 92) else nil
	end)
	Yard.pavement(s, -46, 44, 6.6, c(186, 172, 160))
	Yard.stones(s, { v3(0, 0.02, 8), v3(0.4, 0.02, 5), v3(0, 0.02, 2.4) }, 4.6)
	-- low walls with a lantern on every pillar
	s:put("stone", function(b)
		for _, e in { -1, 1 } do
			for i = 0, 27 do
				for j = 0, 1 do
					local x = e * (7.4 + (i + j * 0.5) * 1.18)
					b:blob(
						v3(1.5, 1.05, 1.3),
						1,
						cf(x, 0.4 + j * 0.8, 7.2 + sin(i * 0.4) * 0.12),
						vary(c(166, 152, 152), 0.74 + hash(i, j + e) * 0.4),
						Mesh.rough(0.12, 2, i)
					)
				end
			end
			for _, x in { 6.4, 17.6, 28.8, 40 } do
				b:box(v3(1.7, 3, 1.7), 0.2, cf(e * x, 1.3, 7.2), c(170, 154, 150))
				b:box(v3(2.1, 0.4, 2.1), 0.14, cf(e * x, 2.95, 7.2), c(196, 180, 168))
			end
		end
	end)
	local function lamp(at: Vector3, k: number)
		s:put("metal", function(b)
			b:lathe({ v2(0.5, 0), v2(0.5, 0.16), v2(0.36, 0.2) }, 8, nil, IRON)
			for i = 0, 3 do
				local a = i / 4 * 2 * pi + pi / 4
				b:tube({ v3(cos(a) * 0.4, 0.1, sin(a) * 0.4), v3(cos(a) * 0.46, 1.3, sin(a) * 0.46) }, 0.05, 4, IRON)
			end
			b:lathe({ v2(0.72, 1.25), v2(0.66, 1.4), v2(0.2, 1.85), v2(0.14, 2.1), v2(0, 2.12) }, 8, nil, IRON)
		end, cf(at) * CFrame.new() * ang(0, hash(at.X, 2), 0))
		s:put("glow", function(b)
			b:lathe(
				{ v2(0.3, 0.14), v2(0.38, 0.6), v2(0.34, 1.26) },
				8,
				cf(at),
				{ c(255, 190, 100), c(255, 222, 156), c(244, 170, 90) }
			)
		end, nil, { low = 1, high = 1, under = 0, grain = 0 })
		s:lamp(at + v3(0, 0.8, 0), 6 * k, House.WARM, 0.5)
	end
	for _, e in { -1, 1 } do
		for _, x in { 6.4, 17.6, 28.8, 40 } do
			lamp(v3(e * x, 3.15, 7.2), 1.4)
		end
		lamp(v3(e * 3.6, 0, 5.2), 1)
	end
	table.insert(s.posts, v3(-6.4, 5, 8.4))
	table.insert(s.posts, v3(6.4, 5, 8.4))
	-- masts for the strings of lanterns
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			for _, x in { 17.6, 40 } do
				b:tube({ v3(e * x, 3, 6.6), v3(e * x, 8, 6.7), v3(e * x, 12.8, 7.1) }, function(t)
					return 0.26 - t * 0.1
				end, 7, BEAM)
				b:blob(Vector3.one * 0.7, 1, cf(e * x, 13, 7.1), BRASS)
			end
		end
	end)
	for i, at in Spot.TREES do
		Yard.tree(s, at, {
			tall = 20,
			wide = 17,
			col = if i == 1 then c(196, 128, 58) else c(178, 144, 62),
			seed = 31 + i * 5,
			leaves = 130,
		})
	end
	Yard.bush(s, v3(-9.4, 0, 2.6), 1.8, c(92, 124, 74), c(240, 214, 160), 3)
	Yard.bush(s, v3(10.6, 0, 1.6), 2, c(92, 124, 74), c(206, 100, 84), 4)
	Yard.bush(s, v3(-37, 0, 1), 2.2, nil, c(206, 100, 84), 5)
	Yard.bush(s, v3(31, 0, 2.4), 1.7, nil, c(240, 214, 160), 6)
	Yard.grass(s, land, {
		{ -13, 4, 3 },
		{ 14, 4.4, 3 },
		{ -27, 3, 4 },
		{ 34, 4, 4 },
		{ -40, 3, 3 },
		{ 26, 1, 2.4 },
	}, 6, { c(250, 236, 206), c(240, 190, 90) })
	-- an open gate, a barrow of pumpkins, a ball
	s:put("plain", function(b)
		for _, q in { { 12.6, 1.4, 1.1 }, { 14.2, 1.6, 0.8 }, { 13.3, 2.9, 0.7 }, { -30, 4.4, 1 }, { -31.6, 4, 0.7 } } do
			b:blob(v3(2.2, 1.6, 2.2) * q[3], 2, cf(q[1], 0.7 * q[3], q[2]), c(214, 116, 48), function(d)
				return 0.94 + math.abs(cos(math.atan2(d.Z, d.X) * 4)) * 0.1
			end)
			b:tube({ v3(q[1], 1.3 * q[3], q[2]), v3(q[1] + 0.2, 1.9 * q[3], q[2]) }, 0.13 * q[3], 5, c(98, 120, 62))
		end
		b:blob(Vector3.one * 1.3, 2, cf(-8.2, 0.65, 5.4), c(188, 66, 56))
	end)
	Yard.hills(s, land, { from = -60, houses = 5, trees = 46, seed = 5 })
	for i, q in { { -62, -26, 0.24 }, { 64, -24, -0.2 } } do
		Yard.neighbour(s, cf(q[1], land(q[1], q[2]) - 0.6, q[2]) * ang(0, q[3], 0), {
			wall = if i == 1 then c(176, 160, 150) else c(196, 150, 116),
			roof = c(96, 92, 120),
			w = 18,
			h = 16,
			seed = i * 9,
		})
	end
end

function Spot.carve(s: Set, amber: Color3, mark: string)
	Spot.tower(s)
	Spot.porch(s)
	Spot.wings(s)
	Spot.yard(s)
	Yard.mailbox(s, cf(-4.1, 0, 8.8), amber, mark)
end

-- a string of lanterns between two points that hangs through: one mesh, it swings around the line between its ends
local function string_(a: Vector3, d: Vector3, sag: number, n: number, glow: boolean): MeshPart?
	return Craft.piece(if glow then "StringLit" else "String", if glow then "glow" else "metal", function(b)
		local l = (d - a).Magnitude
		local function at(t: number): Vector3
			return v3((t - 0.5) * l, -sag * 4 * t * (1 - t), 0)
		end
		if not glow then
			local path = {}
			for i = 0, 18 do
				path[i + 1] = at(i / 18)
			end
			b:tube(path, 0.07, 4, IRON)
		end
		for i = 1, n do
			local p = at(i / (n + 1))
			local k = 0.8 + hash(i, l) * 0.5
			if glow then
				b:blob(
					v3(1.15, 1.2 + (i % 2) * 0.35, 1.15) * k,
					1,
					cf(p - v3(0, 0.95 * k, 0)),
					({ c(255, 196, 104), c(250, 164, 92), c(255, 220, 150) })[1 + i % 3]
				)
			else
				b:lathe({ v2(0.34 * k, 0), v2(0.1 * k, 0.14), v2(0, 0.3) }, 6, cf(p - v3(0, 0.42 * k, 0)), IRON)
				b:lathe({ v2(0.16 * k, 0), v2(0.3 * k, 0.1), v2(0, 0.12) }, 6, cf(p - v3(0, 1.72 * k, 0)), BRASS)
			end
		end
	end)
end
Spot.STRINGS = {
	{ v3(-9.4, 32, -4), v3(-17.6, 12.4, 7.2), 3.6, 6 },
	{ v3(9.4, 32, -4), v3(17.6, 12.4, 7.2), 3.6, 6 },
	{ v3(-17.6, 12.4, 7.2), v3(-40, 11.4, 7.2), 3, 7 },
	{ v3(17.6, 12.4, 7.2), v3(40, 11.4, 7.2), 3, 7 },
}

function Spot.pieces(amber: Color3, mark: string): { [string]: () -> MeshPart? }
	local list: { [string]: () -> MeshPart? } = {
		Door = function()
			return House.leaf(amber, TRIM, Marks.of(mark))
		end,
		Lantern = Bits.lanternOf(1.5, c(255, 206, 128)),
		Shield = function()
			return Bits.shield(amber, Marks.of(mark))
		end,
		Swing = function()
			return Craft.piece("Swing", "wood", function(b)
				for _, e in { -1.1, 1.1 } do
					b:tube({ v3(e, 0, 0), v3(e, -10.4, 0) }, 0.08, 5, c(214, 190, 140))
				end
				b:box(v3(3, 0.28, 1.1), 0.08, cf(0, -10.5, 0), c(170, 92, 66))
			end)
		end,
		-- somebody on the way up to bed
		Climber = function()
			return Craft.piece("Climber", "glow", function(b)
				Pane.who(b, CFrame.identity, "hare", 1.3, c(150, 78, 34))
			end)
		end,
	}
	for i, q in Spot.STRINGS do
		list["String" .. i] = function()
			return string_(q[1] :: Vector3, q[2] :: Vector3, q[3] :: number, q[4] :: number, false)
		end
		list["StringLit" .. i] = function()
			return string_(q[1] :: Vector3, q[2] :: Vector3, q[3] :: number, q[4] :: number, true)
		end
	end
	return list
end

function Spot.live(l: Live.Live)
	local z = MID.Z + FOOT * cos(pi / 8)
	l:leaf(cf(-2.3, 0.35, z - 0.35))
	l:hang("Lantern", cf(0, 11.2, z + 3), { amp = 0.1 })
	l:light(v3(0, 8, z + 3.4), 18, 0.9)
	l:light(v3(0, 21, 9), 40, 0.45)
	Bits.arm(l, cf(-7.6, 11.2, 9.2))
	for i, q in Spot.STRINGS do
		local a, d = q[1] :: Vector3, q[2] :: Vector3
		local mid = CFrame.fromMatrix((a + d) / 2, (d - a).Unit, Vector3.yAxis)
		local o: Live.Hang = { amp = 0.09, axis = v3(1, 0, 0), speed = 0.8 + i * 0.07, phase = i * 1.3 }
		l:hang("String" .. i, mid, o)
		l:hang("StringLit" .. i, mid, o)
	end
	l:hang("Swing", cf(-37.4, 12.6, 1.4), { amp = 0.16, axis = v3(1, 0, 0), speed = 1.5 })
	for i, at in Spot.SMOKE do
		l:smoke(at, 0.9 + i * 0.1)
	end
	l:people()
	-- the shadow on the glass goes up the stairs, side by side, waits at the top and comes again
	local who = l:set("Climber", cf(0, 20, 0))
	if who then
		local off = cf(who:GetAttribute("Offset") :: Vector3)
		table.insert(l.steps, function(self: Live.Live)
			local t = (self.t * 0.1) % 1.25
			local along = math.clamp(t, 0, 1) * 5
			local k = math.min(math.floor(along), 4)
			local f = along - k
			local y = 13.9 + along * 3.4
			local w = Spot.width(y) - 1.6
			local hop = math.abs(sin(along * 8 * pi)) * 0.16
			who.CFrame = self:at(side(k - 2, y + hop) * cf((f - 0.5) * w, 0, -0.14)) * off
			who.Transparency = if t >= 1 then 1 else 0
		end)
	end
end

return Spot
