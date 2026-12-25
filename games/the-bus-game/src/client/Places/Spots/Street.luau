--!strict
--!native
--[[ Street: ten more family houses, one carver. All have the same plan behind the wall (door, upper door for the boat, hatch
under the roof), so everything that knows a house works with them. What you remember of each:
  candle  the Gomez family, snow foxes, Brick Yard     tall and narrow, its chimney is a burning candle
  anchor  the Tanners, ducklings, West Pier            a boat house: broad barn roof, a rowing boat, posts with rope
  kite    the Reyes family, hares, Mill Bend           a windmill, its four sails turn
  key     the Lunds, snow foxes, North Gate            a gate tower with a pointed hat, the old town wall on both sides
  acorn   the Marlows, hedgehogs, Old Bakery           a roof like a loaf of bread, a striped awning, an oven that smokes
  bell    the Dunns, cats, Mill Bend                   two round ears on the roof, a chimney like a tail, a brass bell, a ball of wool
  cheese  the Satos, mice, Brick Yard                  a yellow house full of round holes, two big round ears, tiny laundry
  moon    the Pryors, owls, Cedar Lane                 a tall violet hat with a lit moon on top, a branch to sit on
  leaf    the Okafors, frogs, North Gate               a low round roof of green with two lit eyes, a pond with lily pads
  daisy   the Buckleys, cows, Apple Hill               a red barn with a silo and hay; Elfi's walkie-talkie stands on a window sill ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Bits = require(Places.Kit.Bits)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Marks = require(Places.Kit.Marks)
local Yard = require(Places.Kit.Yard)
local Walkie = require(Client.Folk.Walkie)

local Street = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type Style = {
	wall: Color3,
	trim: Color3,
	wide: number, -- half the width at the ground
	lean: number?, -- how much narrower it is per stud of height
	deep: number,
	line: { Vector2 }, -- the roof from the eave up: height, half width
	win: number, -- how far the windows are from the middle
	roof: (Color3) -> { Color3 },
	round: boolean?,
	stone: boolean?,
	row: number?,
	seed: number,
	rise: number,
	paper: { Color3 },
	smoke: { Vector3 },
	more: (s: Set, colour: Color3, style: Style) -> (),
	near: { { any } }, -- the houses of its street
}

local HUB = v3(0, 30.6, 3) -- where the sails of the mill turn

local SILL = cf(7.8, 2.86, 0.5) * ang(0, pi - 0.3, 0)

local function curve(list: { Vector2 }, y: number): number
	for i = 1, #list - 1 do
		local a, b = list[i], list[i + 1]
		if y <= b.X then
			return a.Y + (b.Y - a.Y) * math.clamp((y - a.X) / math.max(b.X - a.X, 0.01), 0, 1)
		end
	end
	return 0
end

local STYLE: { [string]: Style } = {}

STYLE.candle = {
	wall = c(202, 122, 92),
	trim = c(252, 238, 212),
	wide = 9.4,
	deep = 21,
	line = { v2(20.5, 10.7), v2(21.8, 9.6), v2(38, 0) },
	win = 5.7,
	row = 0.6,
	seed = 31,
	rise = 40,
	roof = function(k)
		return { k, vary(k, 0.82), vary(k, 1.18), c(108, 84, 92) }
	end,
	paper = { c(236, 206, 164), c(222, 178, 128) },
	smoke = {},
	near = {
		{ -36, -6, 0.1, c(196, 120, 96), c(92, 80, 100), 17, 21 },
		{ 38, -5, -0.08, c(222, 160, 116), c(120, 84, 78), 16, 20 },
		{ 60, -30, -0.3, c(206, 136, 104), c(86, 92, 112), 17, 18 },
		{ -62, -28, 0.3, c(232, 196, 150), c(130, 80, 74), 17, 19 },
	},
	more = function(s: Set, colour: Color3, style: Style)
		-- the chimney: wax that has run down, a wick, a flame
		s:put("soft", function(b: Mesh.Builder)
			b:lathe(
				{ v2(1.75, 27), v2(1.7, 41), v2(1.95, 42), v2(1.6, 42.7), v2(0.9, 42.3), v2(0, 42.1) },
				20,
				cf(-4.6, 0, -8),
				style.trim
			)
			for i = 0, 7 do
				local a = i / 8 * 2 * pi
				local low = 38.4 - hash(i, 5) * 5
				b:tube({
					v3(-4.6 + cos(a) * 1.72, 42, -8 + sin(a) * 1.72),
					v3(-4.6 + cos(a) * 1.82, low, -8 + sin(a) * 1.82),
				}, 0.34, 7, vary(style.trim, 0.97))
				b:blob(v3(0.9, 1.1, 0.9), 1, cf(-4.6 + cos(a) * 1.84, low, -8 + sin(a) * 1.84), style.trim)
			end
			b:tube({ v3(-4.6, 42, -8), v3(-4.5, 43.4, -8) }, 0.12, 5, c(70, 52, 48))
		end)
		s:put("glow", function(b: Mesh.Builder)
			b:lathe(
				{ v2(0, 43), v2(0.7, 43.7), v2(0.86, 44.4), v2(0.5, 45.6), v2(0.12, 46.8), v2(0, 47) },
				14,
				cf(-4.6, 0, -8),
				c(255, 186, 84)
			)
		end, nil, { low = 1, high = 1, under = 0 })
		-- pale corner stones
		s:put("stone", function(b: Mesh.Builder)
			for _, e in { -1, 1 } do
				for i = 0, 15 do
					local w = if i % 2 == 0 then 1.5 else 1
					b:box(v3(w, 1.18, 0.5), 0.08, cf(e * (style.wide - w / 2 + 0.2), 1.2 + i * 1.24, 0.12), style.trim)
				end
			end
		end)
		-- bricks from the yard, stacked beside the path
		s:put("stone", function(b: Mesh.Builder)
			for y = 0, 3 do
				for x = 0, 4 - y do
					for z = 0, 1 do
						b:box(
							v3(1.3, 0.6, 0.8),
							0.07,
							cf(8.4 + x * 1.4 + y * 0.7, 0.3 + y * 0.62, 3 + z * 0.9)
								* ang(0, (hash(x, y) - 0.5) * 0.1, 0),
							vary(c(202, 112, 84), 0.84 + hash(x + z, y) * 0.3)
						)
					end
				end
			end
		end)
		Yard.fence(s, v3(4.2, 0, 6.7), v3(17, 0, 6.7), vary(colour, 1.2), 2.6)
	end,
}

STYLE.anchor = {
	wall = c(238, 240, 226),
	trim = c(250, 246, 232),
	wide = 11.8,
	deep = 21,
	line = { v2(16.6, 13.2), v2(17.6, 12.2), v2(26.4, 8.8), v2(33.6, 0) },
	win = 7,
	seed = 37,
	rise = 30,
	roof = function(k)
		return { k, vary(k, 0.86), vary(k, 1.12), c(74, 112, 134) }
	end,
	paper = { c(176, 212, 214), c(150, 194, 200) },
	smoke = { v3(6.4, 37.4, -12) },
	near = {
		{ -38, -7, 0.12, c(226, 226, 208), c(70, 108, 128), 19, 17 },
		{ 41, -5, -0.1, c(236, 204, 150), c(78, 96, 120), 18, 16 },
		{ 62, -32, -0.3, c(214, 228, 224), c(150, 90, 78), 18, 16 },
	},
	more = function(s: Set, colour: Color3, style: Style)
		-- a life ring under the ridge
		s:put("soft", function(b: Mesh.Builder)
			for i = 0, 23 do
				local a, z = i / 24 * 2 * pi, (i + 1.04) / 24 * 2 * pi
				b:tube(
					{ v3(cos(a) * 1.7, 22 + sin(a) * 1.7, 0.6), v3(cos(z) * 1.7, 22 + sin(z) * 1.7, 0.6) },
					0.42,
					9,
					if i // 3 % 2 == 0 then c(214, 84, 66) else style.trim
				)
			end
		end)
		-- the rowing boat lies on two logs, upside down
		s:put("wood", function(b: Mesh.Builder)
			local rings = {}
			for i = 0, 10 do
				local t = i / 10
				local k = math.max(0.08, sin((0.06 + t * 0.88) * pi) ^ 0.6)
				rings[i + 1] =
					Mesh.ring(cf(0, 0.9, (t - 0.5) * 9) * cf(0, 0, 0), 3.8 * k, 2.3 * (0.5 + k * 0.5), 18, 2.4)
			end
			local from = #b.p
			b:loft(rings, vary(colour, 1.1))
			for i = from + 1, #b.p do
				-- flat where it lies, a keel on top
				local p = b.p[i]
				b.p[i] = v3(p.X, math.max(p.Y, 0.62), p.Z)
			end
			b:box(v3(0.24, 0.4, 8.2), 0.06, cf(0, 2.05, 0), style.trim)
			for _, z in { -2.4, 2.4 } do
				b:lathe(
					{ v2(0, -2.4), v2(0.4, -2.4), v2(0.4, 2.4), v2(0, 2.4) },
					10,
					cf(0, 0.36, z) * ang(0, 0, pi / 2),
					c(150, 106, 74)
				)
			end
		end, cf(13.4, 0, 1.6) * ang(0, 1.2, 0))
		-- posts with rope along the pavement
		s:put("wood", function(b: Mesh.Builder)
			local last: Vector3? = nil
			for i, x in { -17, -12.6, -8.4, -4.4 } do
				b:lathe(
					{ v2(0.55, 0), v2(0.5, 2.6), v2(0.62, 2.7), v2(0.62, 3), v2(0, 3.1) },
					12,
					cf(x, 0, 6.6) * ang(0, i, 0),
					c(156, 116, 84)
				)
				local top = v3(x, 2.3, 6.6)
				if last then
					local mid = (last + top) / 2 - v3(0, 0.9, 0)
					b:tube(Mesh.curve({ last, mid, top }, 5), 0.15, 6, c(230, 206, 160))
				end
				last = top
			end
		end)
	end,
}

STYLE.kite = {
	wall = c(248, 232, 204),
	trim = c(255, 246, 226),
	wide = 11.4,
	lean = 0.12,
	deep = 19,
	line = { v2(27, 9.4), v2(28.4, 8.9), v2(31.8, 7.6), v2(34.8, 5), v2(36.6, 0) },
	win = 6.3,
	seed = 41,
	rise = 44,
	round = true,
	roof = function(k)
		return { k, vary(k, 0.84), vary(k, 1.2), c(178, 104, 128) }
	end,
	paper = { c(236, 200, 214), c(220, 176, 194) },
	smoke = { v3(-6.2, 33.6, -13) },
	near = {
		{ -40, -8, 0.12, c(226, 198, 150), c(120, 96, 126), 19, 17 },
		{ 42, -8, -0.1, c(206, 214, 180), c(150, 88, 92), 18, 17 },
	},
	more = function(s: Set, colour: Color3, style: Style)
		-- a ring of beams under the cap, a round platform with a rail over the ground floor
		s:put("wood", function(b: Mesh.Builder)
			b:box(v3(19.6, 0.7, 0.7), 0.1, cf(0, 26.8, 0.2), style.trim)
			b:lathe(
				{ v2(0, 0), v2(0.9, 0), v2(0.9, 1.3), v2(0.62, 1.7), v2(0, 1.7) },
				16,
				cf(HUB - v3(0, 0, 2.6)) * ang(pi / 2, 0, 0),
				c(120, 82, 66)
			)
		end)
		-- sacks of flour and a millstone
		s:put("soft", function(b: Mesh.Builder)
			for i, q in { { 8.6, 3.4, 1 }, { 10.6, 2.8, 0.92 }, { 9.5, 4.8, 0.84 } } do
				local k = q[3] :: number
				b:blob(
					v3(1.9, 2.3, 1.6) * k,
					2,
					cf(q[1] :: number, 1.05 * k, q[2] :: number) * ang(0, i, 0),
					c(240, 224, 190)
				)
				b:blob(v3(0.8, 0.7, 0.7) * k, 1, cf(q[1] :: number, 2.3 * k, q[2] :: number), c(228, 208, 170))
			end
		end)
		s:put("stone", function(b: Mesh.Builder)
			b:lathe(
				{ v2(0.5, -0.45), v2(2.3, -0.45), v2(2.4, 0), v2(2.3, 0.45), v2(0.5, 0.45), v2(0.5, -0.45) },
				26,
				cf(-9.4, 2.1, 2.2) * ang(pi / 2 - 0.26, 0, 0),
				c(190, 182, 178)
			)
		end)
		Yard.fence(s, v3(-4.2, 0, 6.7), v3(-17, 0, 6.7), vary(colour, 1.25), 2.4)
		Yard.fence(s, v3(4.2, 0, 6.7), v3(17, 0, 6.7), vary(colour, 1.25), 2.4)
	end,
}

STYLE.key = {
	wall = c(202, 200, 196),
	trim = c(240, 232, 214),
	wide = 10.2,
	deep = 19,
	line = { v2(28, 12), v2(29.4, 11), v2(33, 7.2), v2(44, 0) },
	win = 6.2,
	stone = true,
	seed = 43,
	rise = 38,
	roof = function(k)
		return { k, vary(k, 0.84), vary(k, 1.16), c(92, 108, 140) }
	end,
	paper = { c(178, 196, 214), c(156, 176, 200) },
	smoke = { v3(5.4, 41.6, -11) },
	near = {
		{ -52, -26, 0.2, c(214, 206, 190), c(80, 100, 128), 18, 18 },
		{ 54, -26, -0.2, c(230, 210, 170), c(140, 88, 78), 18, 17 },
	},
	more = function(s: Set, colour: Color3, style: Style)
		-- the old town wall on both sides, teeth on top, ivy
		s:put("stone", function(b: Mesh.Builder)
			for _, e in { -1, 1 } do
				for x = 0, 9 do
					for y = 0, 5 do
						local w = 2.4
						b:box(
							v3(w - 0.06, 1.7, 2.6),
							0.16,
							cf(e * (style.wide + 1.4 + x * w + (y % 2) * 0.5), 0.8 + y * 1.72, -7),
							vary(style.wall, 0.78 + hash(x * e, y) * 0.26)
						)
					end
					if x % 2 == 0 then
						b:box(
							v3(2.2, 2, 2.6),
							0.16,
							cf(e * (style.wide + 1.6 + x * 2.4), 11.8, -7),
							vary(style.wall, 0.92)
						)
					end
				end
			end
			-- a ledge on brackets under the hat
			b:box(v3(21.6, 0.9, 1.4), 0.12, cf(0, 27.6, 0.5), style.trim)
			for i = -4, 4 do
				b:box(v3(0.8, 1.4, 1), 0.12, cf(i * 2.4, 26.5, 0.4), style.trim)
			end
		end)
		s:put("wood", function(b: Mesh.Builder)
			-- a flag on the hat
			b:tube({ v3(0, 43.4, -9.5), v3(0, 49, -9.5) }, 0.16, 6, c(120, 90, 72))
			b:extrude({ v2(0, 0), v2(4.2, 1), v2(0, 2.2) }, 0.14, 0.03, cf(0.1, 46.6, -9.5), colour)
		end)
		s:put("leaf", function(b: Mesh.Builder)
			for i = 0, 22 do
				local e = if i % 2 == 0 then -1 else 1
				Yard.clump(
					b,
					v3(e * (12 + hash(i, 2) * 14), 2 + hash(i, 3) * 7, -5.6),
					v3(2.2, 1.8, 0.7),
					vary(c(98, 142, 84), 0.8 + hash(i, 4) * 0.4),
					12,
					i
				)
			end
		end)
	end,
}

local function loaf(): { Vector2 }
	local out = { v2(16.4, 13.4), v2(17.6, 12.7) }
	for i = 1, 9 do
		local a = i / 9 * pi / 2
		table.insert(out, v2(17.6 + sin(a) * 16, cos(a) ^ 0.72 * 12.7))
	end
	return out
end
STYLE.acorn = {
	wall = c(250, 226, 176),
	trim = c(255, 244, 218),
	wide = 11.8,
	deep = 21,
	line = loaf(),
	win = 6.9,
	seed = 47,
	rise = 34,
	round = true,
	roof = function(k)
		return { k, vary(k, 0.86), vary(k, 1.16), c(206, 142, 78) }
	end,
	paper = { c(246, 214, 160), c(234, 192, 132) },
	smoke = { v3(8.4, 39.4, -8), v3(9, 39.6, -8.6) },
	near = {
		{ -38, -6, 0.12, c(236, 190, 140), c(140, 92, 76), 19, 17 },
		{ 41, -5, -0.1, c(214, 206, 170), c(108, 120, 92), 18, 17 },
		{ -64, -32, 0.3, c(240, 210, 160), c(98, 92, 116), 18, 17 },
	},
	more = function(s: Set, colour: Color3, style: Style)
		-- an awning over each shop window
		s:put("soft", function(b: Mesh.Builder)
			for _, e in { -1, 1 } do
				for i = 0, 6 do
					b:box(
						v3(0.76, 0.16, 2.7),
						0.05,
						cf(e * style.win - 2.28 + i * 0.76, 7.9, 1.3) * ang(0.42, 0, 0),
						if i % 2 == 0 then colour else style.trim
					)
					b:blob(
						v3(0.76, 0.8, 0.16),
						1,
						cf(e * style.win - 2.28 + i * 0.76, 7.3, 2.52),
						if i % 2 == 0 then colour else style.trim
					)
				end
			end
		end)
		-- the chimney of the oven
		s:put("stone", function(b: Mesh.Builder)
			local path = {}
			for i = 0, 20 do
				path[i + 1] = cf(8.4, 22 + i * 0.84, -8) * ang(0, 0, sin(i * 0.3) * 0.03)
			end
			House.stack(b, path, function(t)
				return v2(3 - t * 0.6, 3 - t * 0.6)
			end, { c(206, 128, 92), c(190, 108, 80), c(222, 146, 104) }, style.trim)
		end)
		-- a basket of loaves on a small table
		s:put("wood", function(b: Mesh.Builder)
			b:box(v3(4.4, 0.3, 2), 0.08, cf(10.2, 2.3, 3.8), c(168, 112, 72))
			for _, x in { 8.4, 12 } do
				for _, z in { 3.1, 4.5 } do
					b:box(v3(0.3, 2.2, 0.3), 0.05, cf(x, 1.1, z), c(150, 98, 64))
				end
			end
		end)
		s:put("soft", function(b: Mesh.Builder)
			for i = 0, 5 do
				b:blob(
					v3(1.5, 0.8, 0.8),
					2,
					cf(8.8 + (i % 3) * 1.4, 2.85, 3.4 + (i // 3) * 0.9) * ang(0, hash(i, 1) * 0.6, 0),
					vary(c(222, 156, 84), 0.86 + hash(i, 2) * 0.26)
				)
			end
		end)
	end,
}

-- a round window that glows, in a thick frame, looks to the street
local function port(s: Set, x: number, y: number, z: number, r: number, frame: Color3)
	s:put("glow", function(b: Mesh.Builder)
		b:lathe({ v2(r, 0), v2(r * 0.8, 0.12), v2(0, 0.16) }, 24, cf(x, y, z) * ang(pi / 2, 0, 0), c(255, 206, 122))
	end, nil, { low = 1, high = 1, under = 0 })
	s:put("wood", function(b: Mesh.Builder)
		local ring = {}
		for i = 0, 24 do
			local a = i / 24 * 2 * pi
			ring[i + 1] = v3(x + cos(a) * r, y + sin(a) * r, z + 0.1)
		end
		b:tube(ring, r * 0.13, 7, frame)
		b:box(v3(r * 1.9, 0.16, 0.16), 0.04, cf(x, y, z + 0.2), frame)
		b:box(v3(0.16, r * 1.9, 0.16), 0.04, cf(x, y, z + 0.2), frame)
	end)
end
-- two thick ears that stand on a roof. peak: how high the corner on top is, 0 = a round ear; every corner is round
local function ears(s: Set, x: number, y: number, z: number, wide: number, peak: number, col: Color3, lining: Color3)
	local function outline(k: number): { Vector2 }
		local r = wide * 0.5 * (if peak > 0 then 0.42 else 1)
		local half = if peak > 0 then wide * 0.5 - r else 0
		local pts = {}
		for i = 0, 35 do
			local a = i / 36 * 2 * pi
			local d = v2(cos(a), sin(a))
			local at = v2(half, 0)
			for _, q in { v2(-half, 0), v2(0, peak) } do
				at = if q:Dot(d) > at:Dot(d) then q else at
			end
			pts[i + 1] = (at + d * r) * k
		end
		return pts
	end
	s:put("wood", function(b: Mesh.Builder)
		for _, e in { -1, 1 } do
			local at = cf(e * x, y, z) * ang(0, 0, -e * 0.38)
			b:extrude(outline(1), 1.5, 0.45, at, col)
			b:extrude(outline(0.62), 0.5, 0.2, at * cf(0, peak * 0.1, 0.68), lining)
		end
	end)
end

STYLE.bell = {
	wall = c(250, 234, 222),
	trim = c(255, 248, 236),
	wide = 11,
	deep = 20,
	line = { v2(22, 12.6), v2(23.4, 11.6), v2(28.6, 8.6), v2(33, 5), v2(35, 0) },
	win = 6.6,
	seed = 53,
	rise = 34,
	round = true,
	roof = function(k)
		return { k, vary(k, 0.86), vary(k, 1.14), c(196, 120, 128) }
	end,
	paper = { c(244, 212, 216), c(230, 186, 194) },
	smoke = {},
	near = {
		{ -39, -7, 0.12, c(236, 206, 168), c(118, 98, 128), 19, 17 },
		{ 42, -7, -0.1, c(212, 218, 190), c(160, 98, 100), 18, 17 },
	},
	more = function(s: Set, colour: Color3, style: Style)
		ears(s, 7.4, 30.4, 0.2, 7.6, 4.6, vary(colour, 0.94), c(250, 214, 208))
		-- the chimney goes up like a tail and rolls in at its end
		s:put("soft", function(b: Mesh.Builder)
			b:tube(
				Mesh.curve({
					v3(8.4, 22, -13),
					v3(10.4, 30, -13),
					v3(9.6, 37, -13),
					v3(11, 42.6, -13),
					v3(14.6, 44, -13),
					v3(16.6, 41.4, -13),
					v3(14.6, 39.6, -13),
				}, 6),
				function(t)
					return (1.5 - 0.5 * t) * math.sqrt(math.max(0.04, 1 - math.clamp((t - 0.94) / 0.06, 0, 1) ^ 2))
				end,
				14,
				vary(colour, 1.1)
			)
		end)
		-- a brass bell over the hatch, on a bracket
		s:put("wood", function(b: Mesh.Builder)
			b:box(v3(0.5, 0.5, 3), 0.1, cf(0, 32.2, 1.2), style.trim)
		end)
		s:put("soft", function(b: Mesh.Builder)
			b:lathe({
				v2(0, 0),
				v2(1.4, 0),
				v2(1.55, 0.2),
				v2(1.1, 0.8),
				v2(0.95, 1.7),
				v2(0.6, 2.3),
				v2(0, 2.5),
			}, 20, cf(0, 29.4, 2.2), c(240, 180, 72))
			b:blob(v3(0.7, 0.7, 0.7), 2, cf(0, 29.3, 2.2), c(176, 98, 54))
		end)
		-- a ball of wool as high as a kid, its thread runs to the door
		s:put("soft", function(b: Mesh.Builder)
			local mid = v3(9.6, 1.5, 3.6)
			b:blob(v3(3, 3, 3), 3, cf(mid), c(222, 104, 92))
			for i = 0, 6 do
				local turn = ang(i * 0.9, i * 1.7, i * 0.5)
				local ring = {}
				for k = 0, 24 do
					local a = k / 24 * 2 * pi
					ring[k + 1] = mid + turn * v3(cos(a) * 1.5, sin(a) * 1.5, 0)
				end
				b:tube(ring, 0.1, 5, vary(c(222, 104, 92), 0.86 + i % 3 * 0.12))
			end
			b:tube(
				Mesh.curve(
					{ v3(8.4, 0.16, 4), v3(6.4, 0.14, 5), v3(5, 0.14, 3.6), v3(3.6, 0.14, 4.2), v3(2.9, 0.14, 2) },
					5
				),
				0.1,
				5,
				c(222, 104, 92)
			)
		end)
		Yard.fence(s, v3(-4.2, 0, 6.7), v3(-17, 0, 6.7), vary(colour, 1.15), 2.4)
	end,
}

STYLE.cheese = {
	wall = c(250, 208, 106),
	trim = c(255, 246, 224),
	wide = 11.4,
	deep = 20,
	line = { v2(20, 13), v2(21.2, 12), v2(28.8, 7.4), v2(32.6, 0) },
	win = 6.8,
	seed = 59,
	rise = 30,
	round = true,
	roof = function(_)
		return { c(214, 112, 82), c(198, 96, 72), c(228, 134, 98), c(236, 214, 178) }
	end,
	paper = { c(248, 226, 180), c(236, 204, 148) },
	smoke = { v3(5.6, 35, -13) },
	near = {
		{ -38, -6, 0.1, c(204, 126, 98), c(92, 84, 104), 17, 20 },
		{ 40, -5, -0.08, c(228, 172, 126), c(124, 88, 80), 17, 19 },
		{ 62, -30, -0.3, c(210, 142, 108), c(88, 94, 114), 17, 18 },
	},
	more = function(s: Set, _: Color3, style: Style)
		ears(s, 9.4, 29.6, 0, 8.4, 0, c(206, 184, 172), c(246, 190, 180))
		-- the holes in the cheese: shallow round dents with a soft rim
		s:put("soft", function(b: Mesh.Builder)
			for _, h in
				{
					{ -10, 10.6, 0.8 },
					{ -3.6, 9.6, 0.7 },
					{ 4, 10.9, 1 },
					{ 9.8, 9.8, 0.75 },
					{ -9.9, 18.8, 0.75 },
					{ -3.4, 20.6, 1.1 },
					{ 3.9, 21.2, 0.7 },
					{ 9.4, 19.2, 0.9 },
					{ -4.6, 25, 0.8 },
					{ 4.8, 25.2, 1.05 },
					{ 10.2, 1.9, 0.55 },
					{ -3.7, 2.4, 0.6 },
				}
			do
				local at = cf(h[1], h[2], 0.2) * ang(pi / 2, 0, 0)
				local r = h[3]
				b:lathe({ v2(r * 1.14, 0), v2(r * 1.05, 0.14), v2(r * 0.9, 0.06), v2(0, 0.02) }, 18, at, {
					c(252, 220, 130),
					c(252, 220, 130),
					c(214, 154, 62),
					c(196, 134, 50),
				})
			end
		end)
		-- a washing line between two poles
		s:put("wood", function(b: Mesh.Builder)
			for _, x in { 7.4, 16.8 } do
				b:tube({ v3(x, -0.4, 4.8), v3(x, 6.4, 4.8) }, 0.2, 7, c(156, 112, 80))
				b:blob(v3(0.6, 0.6, 0.6), 1, cf(x, 6.5, 4.8), c(156, 112, 80))
			end
		end)
		Yard.washing(s, v3(7.4, 6.2, 4.8), v3(16.8, 6.2, 4.8), {
			c(214, 92, 76),
			c(246, 232, 200),
			c(98, 146, 176),
			c(110, 156, 92),
		})
		Yard.fence(s, v3(-4.2, 0, 6.7), v3(-17, 0, 6.7), style.trim, 1.8)
	end,
}

STYLE.moon = {
	wall = c(212, 200, 226),
	trim = c(250, 242, 232),
	wide = 9.8,
	lean = 0.06,
	deep = 19,
	line = { v2(27.4, 11), v2(28.8, 10), v2(33, 6.8), v2(39, 3.4), v2(46, 0) },
	win = 5.9,
	seed = 61,
	rise = 42,
	round = true,
	roof = function(k)
		return { k, vary(k, 0.84), vary(k, 1.16), c(74, 78, 134) }
	end,
	paper = { c(202, 188, 222), c(180, 164, 206) },
	smoke = { v3(-5.6, 40, -13) },
	near = {
		{ -40, -8, 0.12, c(232, 206, 170), c(110, 92, 132), 18, 18 },
		{ 42, -6, -0.1, c(218, 212, 196), c(140, 92, 92), 18, 17 },
		{ -62, -30, 0.3, c(236, 200, 158), c(98, 100, 128), 17, 18 },
	},
	more = function(s: Set, _: Color3, style: Style)
		-- the moon on the tip of the hat
		s:put("wood", function(b: Mesh.Builder)
			b:tube({ v3(0, 45.4, -1), v3(0, 48.6, -1) }, 0.26, 7, c(120, 90, 72))
		end)
		s:put("glow", function(b: Mesh.Builder)
			local arc = {}
			for i = 0, 22 do
				local a = pi * (0.32 + i / 22 * 1.36)
				arc[i + 1] = v3(0.9 + cos(a) * 2.7, 51 + sin(a) * 2.8, -1)
			end
			b:tube(arc, function(t)
				return 0.2 + 0.72 * sin(t * pi)
			end, 14, c(255, 216, 118))
		end, nil, { low = 1, high = 1, under = 0 })
		-- brass stars, nailed to the front
		s:put("soft", function(b: Mesh.Builder)
			for i, q in { { -7.6, 22.4 }, { 7.4, 23.4 }, { -3.9, 25.6 }, { 4.2, 21 }, { 2.9, 31 }, { -3.2, 32.6 } } do
				local pts = {}
				for k = 0, 9 do
					local a = pi / 2 + k / 10 * 2 * pi
					local r = if k % 2 == 0 then 0.62 else 0.32
					pts[k + 1] = v2(cos(a) * r, sin(a) * r)
				end
				b:extrude(pts, 0.2, 0.06, cf(q[1], q[2], 0.45) * ang(0, 0, i * 0.4), c(246, 206, 112))
			end
		end)
		-- a branch grows out beside the upper door: here they sit in the evening
		s:put("wood", function(b: Mesh.Builder)
			b:tube(
				Mesh.curve({ v3(8.8, 10.4, -1), v3(10.8, 11.6, 1), v3(13.6, 11.8, 2), v3(16.6, 13, 2.4) }, 6),
				function(t)
					return 0.72 - 0.36 * t
				end,
				10,
				c(134, 98, 78)
			)
			b:tube(
				Mesh.curve({ v3(13.4, 11.8, 2), v3(14.4, 13.4, 1.6), v3(14.2, 15, 1.4) }, 4),
				0.26,
				7,
				c(134, 98, 78)
			)
		end)
		s:put("leaf", function(b: Mesh.Builder)
			for i, q in { { 16.8, 13.6, 2.4, 1.9 }, { 14.2, 15.6, 1.4, 2.1 }, { 11.6, 12.6, 1.4, 1.2 } } do
				Yard.clump(b, v3(q[1], q[2], q[3]), v3(q[4], q[4] * 0.8, q[4]), c(150, 166, 92), 16, i + 4)
			end
		end)
		Yard.fence(s, v3(-4.2, 0, 6.7), v3(-17, 0, 6.7), style.trim, 2.4)
	end,
}

STYLE.leaf = {
	wall = c(238, 240, 206),
	trim = c(255, 248, 228),
	wide = 12,
	deep = 21,
	line = { v2(17, 14.2), v2(18.4, 13.4), v2(23, 12), v2(28, 9), v2(31.4, 5), v2(32.8, 0) },
	win = 7.1,
	seed = 67,
	rise = 30,
	round = true,
	roof = function(k)
		return { vary(k, 1.1), k, vary(k, 1.3), c(116, 166, 92) }
	end,
	paper = { c(206, 226, 190), c(180, 208, 166) },
	smoke = { v3(4, 35.4, -14) },
	near = {
		{ -50, -24, 0.2, c(214, 210, 192), c(84, 108, 124), 18, 18 },
		{ 52, -24, -0.2, c(232, 214, 174), c(136, 92, 80), 18, 17 },
	},
	more = function(s: Set, colour: Color3, style: Style)
		-- two round domes on the roof, a lit window in each: the house looks at the street
		s:put("wood", function(b: Mesh.Builder)
			for _, e in { -1, 1 } do
				b:blob(v3(8, 7.6, 7), 3, cf(e * 7.6, 28.6, -2.4), vary(colour, 1.16))
			end
		end)
		for _, e in { -1, 1 } do
			port(s, e * 7.6, 28.8, 1, 2, style.trim)
		end
		-- a pond in the front garden with lily pads and one flower
		s:put("soft", function(b: Mesh.Builder)
			b:blob(v3(8, 0.2, 4.6), 3, cf(11, 0.1, 3.4), c(104, 168, 184))
			for i, q in { { 9.4, 3, 0.9 }, { 11.6, 4.4, 0.75 }, { 12.8, 2.6, 1 } } do
				b:blob(v3(q[3] * 2, 0.1, q[3] * 1.8), 2, cf(q[1], 0.26, q[2]) * ang(0, i, 0), c(124, 176, 92))
			end
			for i = 0, 5 do
				local a = i / 6 * 2 * pi
				b:blob(
					v3(0.34, 0.7, 0.2),
					2,
					cf(12.8, 0.5, 2.6) * ang(0, a, 0) * cf(0, 0, 0.26) * ang(0.6, 0, 0),
					c(248, 190, 202)
				)
			end
			b:blob(v3(0.3, 0.3, 0.3), 2, cf(12.8, 0.54, 2.6), c(250, 214, 110))
		end)
		s:put("stone", function(b: Mesh.Builder)
			for i = 0, 17 do
				local a = i / 18 * 2 * pi
				b:blob(
					v3(1.2, 0.6, 0.9),
					1,
					cf(11 + cos(a) * 4.1, 0.16, 3.4 + sin(a) * 2.4) * ang(0, -a, 0),
					vary(c(196, 188, 178), 0.84 + hash(i, 3) * 0.3)
				)
			end
		end)
		-- a big leaf for a roof over the shop windows below
		s:put("soft", function(b: Mesh.Builder)
			for _, e in { -1, 1 } do
				local at = cf(e * style.win, 8.4, 1.2) * ang(0.36, 0, 0)
				b:blob(v3(6, 0.3, 3.4), 3, at, c(120, 172, 90))
				b:tube({ at * v3(-2.7, 0.16, 0), at * v3(2.7, 0.16, 0) }, 0.09, 5, c(206, 226, 152))
			end
		end)
	end,
}

STYLE.daisy = {
	wall = c(184, 88, 70),
	trim = c(255, 244, 222),
	wide = 11.6,
	deep = 22,
	-- a barn: steep below, flat above
	line = { v2(19.6, 13.2), v2(20.6, 12.4), v2(27.6, 9), v2(32.6, 0) },
	win = 6.8,
	seed = 71,
	rise = 30,
	roof = function(_)
		return { c(112, 96, 104), c(98, 84, 94), c(126, 108, 112), c(140, 118, 114) }
	end,
	paper = { c(250, 226, 178), c(236, 202, 146) },
	smoke = { v3(5.2, 33.6, -13) },
	near = {
		{ -50, -26, 0.2, c(236, 212, 168), c(120, 92, 98), 17, 15 },
		{ 58, -28, -0.24, c(214, 206, 180), c(150, 88, 76), 18, 15 },
	},
	more = function(s: Set, _: Color3, style: Style)
		-- white boards crossed over the wall between the windows, as on every barn
		s:put("wood", function(b: Mesh.Builder)
			for _, e in { -1, 1 } do
				local x0, x1 = e * 9.05, e * 11.2
				b:box(v3(math.abs(x1 - x0) + 0.4, 0.42, 0.4), 0.08, cf((x0 + x1) / 2, 18.6, 0.24), style.trim)
				for _, y in { { 1.8, 9.8 }, { 10.8, 18.2 } } do
					for _, f in { -1, 1 } do
						local a = v3(x0, if f > 0 then y[1] else y[2], 0.2)
						local z = v3(x1, if f > 0 then y[2] else y[1], 0.2)
						b:box(
							v3(0.36, 0.3 + f * 0.05, (z - a).Magnitude),
							0.06,
							CFrame.lookAt((a + z) / 2, z),
							style.trim
						)
					end
				end
			end
			b:box(v3(4.4, 0.7, 0.36), 0.08, cf(6.8, 2.3, 0.1), style.trim) -- under the sill, where other houses have flowers
			-- the beam over the hayloft, with its wheel and rope
			b:box(v3(0.7, 0.7, 4.4), 0.12, cf(0, 30.2, 1.7), c(150, 108, 78))
			b:lathe(
				{ v2(0, -0.2), v2(0.6, -0.2), v2(0.46, 0), v2(0.6, 0.2), v2(0, 0.2) },
				16,
				cf(0, 29.4, 3.4) * ang(0, 0, pi / 2),
				c(120, 96, 84)
			)
			b:tube({ v3(0, 29.4, 3.9), v3(0.1, 25.4, 3.9) }, 0.09, 6, c(226, 200, 150))
		end)
		-- the silo: a round tower with a cap like a boiled egg
		s:put("wood", function(b: Mesh.Builder)
			local at = cf(17.4, 0, -11)
			b:lathe({ v2(4.3, -0.6), v2(4.3, 25), v2(4.6, 25.3), v2(4.6, 26), v2(4.2, 26.2) }, 24, at, c(238, 222, 194))
			for i = 0, 4 do
				b:lathe(
					{ v2(4.34, 3 + i * 5), v2(4.52, 3.2 + i * 5), v2(4.52, 3.7 + i * 5), v2(4.34, 3.9 + i * 5) },
					24,
					at,
					c(196, 172, 150)
				)
			end
			b:lathe(
				{ v2(4.3, 26), v2(4.1, 27.8), v2(3.3, 29.6), v2(1.8, 31), v2(0.5, 31.5), v2(0.4, 32.4), v2(0, 32.7) },
				24,
				at,
				c(126, 108, 112)
			)
		end)
		-- hay: one big roll and two bales
		s:put("soft", function(b: Mesh.Builder)
			local gold = c(232, 188, 96)
			local roll = cf(12.6, 2, 3.4) * ang(0, 0.35, 0) * ang(pi / 2, 0, 0)
			b:lathe(
				{ v2(0, -1.5), v2(1.8, -1.5), v2(2.05, -1.2), v2(2.05, 1.2), v2(1.8, 1.5), v2(0, 1.5) },
				24,
				roll,
				gold
			)
			for _, y in { -0.7, 0.7 } do
				b:lathe({ v2(2.03, y - 0.1), v2(2.12, y), v2(2.03, y + 0.1) }, 24, roll, c(250, 236, 200))
			end
			local curl = {}
			for i = 0, 40 do
				local a = i / 40 * 5 * pi
				curl[i + 1] = roll * v3(cos(a) * (0.2 + i * 0.037), 1.52, sin(a) * (0.2 + i * 0.037))
			end
			b:tube(curl, 0.07, 5, vary(gold, 0.8))
			for i, q in { { -11.2, 0.8, 3.6, 0.1 }, { -10.9, 2.36, 3.5, -0.16 } } do
				local at = cf(q[1], q[2], q[3]) * ang(0, q[4], 0)
				b:box(v3(3.2, 1.55, 1.7), 0.24, at, vary(gold, 1.06 - i * 0.06))
				for _, x in { -0.8, 0.8 } do
					b:box(v3(0.12, 1.6, 1.75), 0.04, at * cf(x, 0, 0), c(214, 98, 82))
				end
			end
		end)
		-- two milk cans beside the door
		s:put("metal", function(b: Mesh.Builder)
			for _, q in { { 4.4, 2.2, 1 }, { 5.7, 2.6, 0.84 } } do
				b:lathe({
					v2(0, 0),
					v2(0.62, 0),
					v2(0.66, 0.12),
					v2(0.66, 1.3),
					v2(0.36, 1.8),
					v2(0.36, 2.1),
					v2(0.48, 2.16),
					v2(0.44, 2.34),
					v2(0, 2.42),
				}, 18, cf(q[1], 0, q[2]), vary(c(206, 210, 214), q[3]))
			end
		end)
		-- a daisy as big as a wheel over the hatch
		s:put("soft", function(b: Mesh.Builder)
			for i = 0, 8 do
				b:blob(
					v3(0.62, 1, 0.26),
					2,
					cf(0, 22.2, 0.5) * ang(0, 0, i / 9 * 2 * pi) * cf(0, 0.86, 0),
					c(255, 246, 232)
				)
			end
			b:blob(v3(0.96, 0.96, 0.5), 3, cf(0, 22.2, 0.6), c(242, 184, 66))
		end)
		Yard.fence(s, v3(-4.2, 0, 6.7), v3(-17, 0, 6.7), style.trim, 2.6)
		Yard.fence(s, v3(15.6, 0, 6.7), v3(24, 0, 6.7), style.trim, 2.6)
	end,
}

-- The fish moved into somebody's house, so they have none of their own: the bakery, a boat house, a tower, a narrow house with a cellar. The mark on the door is theirs
local LIKE: { [string]: string } = { bread = "acorn", shell = "anchor", clock = "key", mitten = "candle" }
local function shapeOf(mark: string): string
	return LIKE[mark] or mark
end

Street.SILL = SILL
function Street.land(): (x: number, z: number) -> number
	return Yard.land(40, 3, 2)
end

function Street.carve(s: Set, colour: Color3, name: string)
	local mark = shapeOf(name)
	local q = STYLE[mark] or STYLE.candle
	local lean = q.lean or 0
	local eave, top = q.line[1].X, q.line[#q.line].X
	local wallTop = eave + 1
	local function edge(y: number): (number, number)
		local w = if y <= wallTop then q.wide - lean * y else math.min(q.wide - lean * y, curve(q.line, y) - 0.35)
		return -math.max(w, 0), math.max(w, 0)
	end
	local W = q.win
	local win = { { -W, 4.7, 3.7, 4 }, { W, 4.7, 3.7, 4 }, { -W * 0.98, 14.8, 3, 4 }, { W * 0.98, 14.8, 3, 4 } }
	local holes = { { -2.3, 2.3, 0, 7.6 }, { -1.9, 1.9, 12, 18.4 }, { -1.5, 1.5, 24, 28 } }
	if mark == "anchor" then
		holes[3] = { -1.5, 1.5, 24.8, 28.2 } -- the ring hangs below it
	end
	for _, h in win do
		table.insert(holes, { h[1] - h[3] / 2, h[1] + h[3] / 2, h[2] - h[4] / 2, h[2] + h[4] / 2 })
	end
	-- walls
	s:put(if q.stone then "stone" else "wood", function(b: Mesh.Builder)
		local function wall(at: CFrame, y0: number, y1: number, e: (number) -> (number, number), h: { House.Hole })
			if q.stone then
				House.skin(b, at, y0, y1, e, h, function(x, y)
					-- courses of big stones
					local row = math.floor(y / 1.7)
					local col = math.floor((x + (row % 2) * 1.3) / 2.6)
					return vary(q.wall, 0.82 + hash(row, col) * 0.24)
				end, 0.85)
			else
				House.clap(b, at, y0, y1, e, h, q.wall, q.row)
			end
		end
		wall(CFrame.identity, 1.1, top - 0.7, edge, holes)
		for _, e in { -1, 1 } do
			-- the side leans with the front
			local turn = ang(0, 0, e * math.atan(lean))
			wall(cf(e * q.wide, 0, -q.deep / 2) * turn * ang(0, e * pi / 2, 0), 1.1, eave, function()
				return -q.deep / 2, q.deep / 2
			end, {})
			b:box(v3(0.7, eave, 0.7), 0.1, cf(e * q.wide, 0, 0.12) * turn * cf(0, eave / 2, 0), q.trim)
		end
		local a, z = edge(10.3)
		b:box(v3(z - a + 0.5, 0.6, 0.55), 0.1, cf(0, 10.3, 0.16), q.trim)
	end, nil, { low = 0.94, high = 1.03, under = 0.16, grain = 0.05 })
	-- a base of field stones
	s:put("stone", function(b: Mesh.Builder)
		for side = -1, 1 do
			local long = if side == 0 then q.wide * 2 else q.deep
			local at = if side == 0 then cf(-q.wide, 0, 0.1) else cf(side * (q.wide + 0.1), 0, 0) * ang(0, pi / 2, 0)
			local x, k = 0, 0
			while x < long do
				k += 1
				local w = math.min(1.1 + hash(k, side + q.seed) * 1.3, long - x)
				local mid = x + w / 2
				if not (side == 0 and math.abs(mid - q.wide) < 2.6) and w > 0.2 then
					b:box(
						v3(w - 0.07, 1.25, 0.7),
						0.16,
						at * cf(mid, 0.55, 0),
						vary(c(190, 178, 172), 0.8 + hash(k, 4) * 0.3)
					)
				end
				x += w
			end
		end
	end)
	-- the roof
	s:put("wood", function(b: Mesh.Builder)
		for _, e in { -1, 1 } do
			House.shingles(
				b,
				cf(0, 0, -q.deep / 2) * ang(0, e * pi / 2, 0),
				q.line,
				-q.deep / 2 - 1.5,
				q.deep / 2 + 1.5,
				q.roof(colour),
				{ round = q.round, row = 1.5, wide = 1.5, moss = 0.1 }
			)
			-- a board along the front edge
			for i = 1, #q.line - 1 do
				local p, r = q.line[i], q.line[i + 1]
				local from, to = v3(e * p.Y, p.X - 0.1, 1.4), v3(e * r.Y, r.X - 0.1, 1.4)
				b:box(v3(0.42, 0.85, (from - to).Magnitude + 0.35), 0.1, CFrame.lookAt((from + to) / 2, to), q.trim)
			end
		end
		for i = 0, math.floor((q.deep + 2) / 2.08) do
			b:box(v3(1, 0.5, 2.1), 0.2, cf(0, top + 0.15, 1.2 - i * 2.08), vary(colour, 0.8 + hash(i, 1) * 0.2))
		end
	end, nil, { low = 0.82, high = 1.08, under = 0.3, grain = 0.06 })
	-- windows with rooms
	local rooms = { "kitchen", "books", "beds", "plain" }
	for i, w in win do
		House.window(s, cf(w[1], w[2], 0), w[3], w[4], {
			frame = q.trim,
			shutter = if mark == "acorn" and i <= 2 then nil else colour,
			box = i <= 2 and mark ~= "acorn" and not (mark == "daisy" and i == 2), -- there stands the walkie-talkie
			bloom = if i == 1 then vary(colour, 1.4) else c(255, 236, 200),
			curtain = if i ~= 1 then vary(q.paper[1], 1.06) else nil,
			room = { kind = rooms[(i + q.seed) % 4 + 1], wall = q.paper[1], two = q.paper[2], seed = q.seed + i },
			seed = q.seed + i,
		})
	end
	House.window(s, cf(0, 15.2, 0), 3.8, 6.4, {
		frame = q.trim,
		shutter = if mark == "key" then nil else colour,
		curtain = vary(q.paper[1], 1.08),
		sill = false,
		room = { kind = "beds", wall = q.paper[1], two = q.paper[2] },
	})
	local hatch = holes[3]
	House.window(s, cf(0, (hatch[3] + hatch[4]) / 2, 0), 3, hatch[4] - hatch[3], {
		frame = q.trim,
		room = { kind = "plain", wall = q.paper[2], dim = 0.9 },
		sill = true,
	})
	-- a little balcony under the upper door: in the boat you step onto it
	s:put("wood", function(b: Mesh.Builder)
		b:box(v3(5.6, 0.36, 1.7), 0.08, cf(0, 11.8, 0.9), q.trim)
		for _, e in { -1, 1 } do
			b:tube(
				Mesh.curve({ v3(e * 2.3, 11.6, 1.5), v3(e * 2.3, 10.8, 0.7), v3(e * 2.3, 10, 0.2) }, 4),
				0.16,
				6,
				q.trim
			)
		end
	end)
	House.hall(
		s,
		CFrame.identity,
		q.paper[1],
		q.paper[2],
		{ colour, vary(colour, 1.3), c(250, 190, 90), c(120, 160, 140) }
	)
	-- the frame of the door and a hood: pointed or round
	s:put("wood", function(b: Mesh.Builder)
		for _, e in { -1, 1 } do
			b:box(v3(0.6, 7.9, 0.8), 0.12, cf(e * 2.6, 3.95, 0.16), q.trim)
			b:tube(
				Mesh.curve({ v3(e * 2.7, 6.3, 0.3), v3(e * 2.7, 7.3, 1.4), v3(e * 2.7, 8.5, 2.5) }, 5),
				0.2,
				6,
				q.trim
			)
			if not q.round then
				b:box(
					v3(3.9, 0.3, 3.2),
					0.08,
					cf(e * 1.72, 9.15, 1.45) * ang(0, 0, -e * 0.42),
					if e < 0 then colour else vary(colour, 0.9)
				)
			end
		end
		if q.round then
			for i = 0, 8 do
				local a = (0.06 + i / 8 * 0.88) * pi
				b:box(
					v3(1.36, 0.26, 3),
					0.08,
					cf(-cos(a) * 3.4, 8.2 + sin(a) * 1.7, 1.45) * ang(0, 0, pi / 2 - a),
					if i % 2 == 0 then colour else q.trim
				)
			end
		end
		b:box(v3(5.8, 0.7, 0.8), 0.12, cf(0, 7.95, 0.16), q.trim)
		b:box(v3(5, 0.24, 1.8), 0.05, cf(0, 0.02, 0.5), c(214, 190, 160))
	end)
	q.more(s, colour, q)
	-- the garden and the street behind it
	local land = Street.land()
	Yard.ground(s, land)
	Yard.pavement(s, -46, 44, 6.6)
	Yard.stones(s, { v3(0, 0.02, 8), v3(0.5, 0.02, 5), v3(0, 0.02, 1.8) }, 4.2)
	Yard.mailbox(s, cf(-4.9, 0, 7.4), colour, name) -- not `mark`: that is only whose walls it borrows
	Yard.post(s, v3(19, 0, 10))
	Yard.post(s, v3(-22, 0, 10))
	local green, gold = c(140, 160, 72), c(214, 150, 66)
	Yard.tree(s, v3(26, 0, -4), { col = if q.seed % 4 < 2 then green else gold, tall = 14, wide = 11, seed = q.seed })
	Yard.tree(
		s,
		v3(-24, 0, -3),
		{ col = if q.seed % 4 < 2 then gold else green, tall = 12, wide = 10, seed = q.seed + 3 }
	)
	Yard.bush(s, v3(-14.6, 0, 1), 1.7, nil, vary(colour, 1.4), q.seed)
	Yard.bush(s, v3(16.8, 0, -1.5), 1.8, nil, c(255, 236, 200), q.seed + 1)
	Yard.grass(s, land, { { -10, 5, 2 }, { 20, 2, 4 }, { -20, 3, 4 }, { 26, 7, 2.4 }, { -28, 6, 3 } }, 6, {
		c(255, 236, 200),
		vary(colour, 1.4),
	})
	for i, n in q.near do
		local x, z = n[1] :: number, n[2] :: number
		Yard.neighbour(s, cf(x, land(x, z) - 0.6, z) * ang(0, n[3] :: number, 0), {
			wall = n[4] :: Color3,
			roof = n[5] :: Color3,
			w = n[6] :: number,
			h = n[7] :: number,
			seed = q.seed + i * 3,
		})
	end
	Yard.hills(s, land, { from = -66, houses = 8, trees = 40, seed = q.seed })
end

-- ---------------------------------------------------------------- what moves
function Street.pieces(colour: Color3, name: string): { [string]: () -> MeshPart? }
	local mark = name
	local q = STYLE[shapeOf(mark)] or STYLE.candle
	local list: { [string]: () -> MeshPart? } = {
		Door = function()
			return House.leaf(colour, q.trim, Marks.of(mark))
		end,
		Lantern = Bits.lantern,
		Shield = function()
			return Bits.shield(colour, Marks.of(mark))
		end,
	}
	if mark == "daisy" then
		function list.WalkieNika()
			return Craft.piece("WalkieNika", "plain", function(b)
				Walkie.carve(b, true)
			end)
		end
		function list.Walkie()
			return Craft.piece("Walkie", "plain", function(b)
				Walkie.carve(b, false)
			end)
		end
	end
	if name == "mitten" then
		-- the dock, seen from below: its posts, its boards against the light, and the lamp (Spots/Dock)
		function list.Above()
			return Craft.piece("Above", "wood", function(b)
				for _, x in { 14, 21 } do
					for i = 0, 2 do
						b:box(v3(0.9, 37, 0.9), 0.16, cf(x, 18, 11 - i * 8), c(98, 74, 66))
					end
				end
				for i = 0, 15 do
					b:box(
						v3(7.6, 0.4, 1.4),
						0.08,
						cf(17.5, 36.6, 13 - i * 1.5),
						vary(c(150, 108, 82), 0.86 + hash(i, 3) * 0.24)
					)
				end
				b:lathe({ v2(0, 34), v2(1.4, 34.4), v2(2.2, 35.4), v2(0, 35.8) }, 16, cf(9, 0, 2), c(176, 84, 70)) -- the boat
			end)
		end
		function list.AboveLamp()
			return Craft.piece("AboveLamp", "glow", function(b)
				b:blob(v3(2.6, 2.6, 2.6), 3, nil, c(255, 214, 132))
			end)
		end
	end
	if mark == "kite" then
		list.Sails = function()
			return Craft.piece("Sails", "wood", function(b)
				b:lathe({ v2(0, -0.5), v2(0.9, -0.5), v2(0.9, 0.4), v2(0, 0.7) }, 16, ang(pi / 2, 0, 0), c(120, 82, 66))
				for k = 0, 3 do
					local at = ang(0, 0, k * pi / 2)
					b:box(v3(0.42, 11.6, 0.36), 0.08, at * cf(0, 5.8, 0), c(138, 96, 74))
					for i = 0, 6 do
						b:box(v3(2.5, 0.16, 0.18), 0.04, at * cf(1.4, 2.8 + i * 1.4, 0.1), c(138, 96, 74))
					end
					b:box(v3(0.16, 8.8, 0.18), 0.04, at * cf(2.6, 7, 0.1), c(138, 96, 74))
					b:box(
						v3(2.1, 8.2, 0.1),
						0.03,
						at * cf(1.42, 7, -0.06),
						if k % 2 == 0 then c(255, 244, 220) else colour:Lerp(c(255, 244, 220), 0.35)
					)
				end
			end)
		end
	end
	return list
end

function Street.live(l: Live.Live)
	local mark = if l.home then shapeOf(l.home.mark) else "candle"
	l:leaf(cf(-2.3, 0.05, -0.1))
	l:hang("Lantern", cf(3.9, 7.4, 1.1), { amp = 0.12 })
	l:light(v3(3.9, 6.2, 1.6), 17, 0.8)
	Bits.arm(l, cf(6.4, 11.2, 6.7))
	for i, at in (STYLE[mark] or STYLE.candle).smoke do
		l:smoke(at, if i == 1 then 1 else 0.7)
	end
	if mark == "candle" then
		l:light(v3(-4.6, 45, -6.4), 22, 0.9)
	elseif mark == "moon" then
		l:light(v3(0, 51, 1), 22, 0.8)
	elseif mark == "daisy" then
		-- Elfi's own. Every evening it stands there and says nothing
		l:set("Walkie", SILL)
		local place = l :: any
		function place.sill(me: any): Vector3
			return me:at(SILL).Position + v3(0, 0.4, 0)
		end
		local town: any = l.plan and (l.plan :: any).town
		if town and town.sill == 2 then
			-- both of them, side by side: she has got the other one back and does not touch it
			local other = l.pieces.WalkieNika
			if other then
				l:set("WalkieNika", SILL * cf(0.62, 0, 0.04) * ang(0, 0.3, 0))
			end
		end
		l:light(v3(0, 26, 3.4), 20, 0.7)
	elseif mark == "kite" then
		-- the wind turns the sails, slowly and never quite evenly
		local part = l:set("Sails", cf(HUB))
		if part then
			local off = cf(HUB):Inverse() * l:at(CFrame.identity):Inverse() * part.CFrame
			local turned = 0.4
			table.insert(l.steps, function(me: any, dt: number)
				turned -= dt * (0.34 + 0.1 * sin(me.t * 0.5))
				part.CFrame = me:at(cf(HUB) * ang(0, 0, turned)) * off
			end)
		end
	end
	if l.stop.level == "dive" and l.pieces.Above then
		l:set("Above", CFrame.identity)
		l:set("AboveLamp", cf(17, 41, -8))
		l:light(v3(17, 33, -8), 40, 1.3, false, c(255, 220, 160))
	end
	l:people()
end

return Street
