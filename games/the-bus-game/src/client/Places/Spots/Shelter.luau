--!strict
--!native
--[[ Rain Shelter (plc_02), the first stop of the game. What you remember: a little wooden shelter that lives under an umbrella
as big as a house, patched in many places, with one warm lamp below it. On top of it a snail carries its lit house from one
side to the other. Behind it the land falls away, and far on the other side of the valley you see the town. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Bits = require(Places.Kit.Bits)
local Carve = require(Client.Road.Kit.Carve)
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

local WOOD, TRIM, IRON, BRASS = c(150, 104, 76), c(236, 220, 190), c(56, 68, 76), c(226, 168, 84)
local CORAL, CREAM, TEAL = c(206, 92, 70), c(238, 214, 170), c(74, 128, 130)

-- ---------------------------------------------------------------- the umbrella
local TOP = v3(0.6, 18.6, 0.6)
local WIDE, N = 12.4, 10
local TILT = ang(0.13, 0, -0.05) -- it leans to the road, so that you see the colours from above
-- a point of the cloth: a = angle in tenths of the round, r = 0 middle to 1 rim
local function cloth(a: number, r: number): Vector3
	local t = a / N * 2 * pi
	local f = (a % 1) - 0.5
	local mid = 1 - 4 * f * f -- 1 between two ribs
	local wide = WIDE * r * (1 - mid * 0.075 * r)
	local y = -6.4 * r ^ 1.9 - mid * 0.62 * r * (1 - r * 0.5) + (if r > 0.9 then mid * 0.5 * (r - 0.9) * 10 else 0)
	return TOP + TILT * v3(sin(t) * wide, y, cos(t) * wide)
end
Spot.cloth = cloth

function Spot.umbrella(s: Set)
	s:put("soft", function(b)
		local fine, rings = 6, 9
		for g = 0, N - 1 do
			local col = if g % 2 == 0 then CORAL else CREAM
			if g == 3 then
				col = TEAL
			end
			for skin = 0, 1 do
				local ids: { { number } } = {}
				for j = 0, rings do
					ids[j] = {}
					for i = 0, fine do
						local a = g + math.clamp(i / fine, 0.002, 0.998)
						local p = cloth(a, math.max(j / rings, 0.02)) - v3(0, skin * 0.1, 0)
						local k = 0.88 + noise(p.X * 0.22, p.Z * 0.22, g) * 0.24
						ids[j][i] = b:vert(
							p,
							if skin == 0
								then vary(col, k)
								else vary(col, 0.74 * k):Lerp(c(255, 176, 100), 0.2 * (1 - j / rings))
						)
					end
				end
				for j = 0, rings - 1 do
					for i = 0, fine - 1 do
						local out = v3(0, if skin == 0 then 1 else -1, 0)
						Carve.face(b, ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i], out)
					end
				end
			end
		end
	end, nil, { low = 0.9, high = 1.04, under = 0.06, grain = 0.03 })
	s:put("plain", function(b)
		-- patches, with stitches
		for i, q in
			{
				{ 0.5, 0.62, TEAL, 1.5 },
				{ 8.6, 0.72, c(222, 164, 62), 1.3 },
				{ 1.7, 0.8, CORAL, 1.1 },
				{ 9.4, 0.44, c(150, 170, 120), 1 },
				{ 6.5, 0.6, TEAL, 1.6 },
			}
		do
			local a, r, size = q[1] :: number, q[2] :: number, q[4] :: number
			local p = cloth(a, r)
			local out = (cloth(a, r + 0.04) - cloth(a, r - 0.04)):Cross(cloth(a + 0.04, r) - cloth(a - 0.04, r)).Unit
			if out.Y < 0 then
				out = -out
			end
			local at = CFrame.lookAt(p + out * 0.1, p + out * 2) * ang(0, 0, hash(i, 2) * 2)
			b:box(v3(size * 1.7, size * 1.4, 0.12), 0.05, at, q[3] :: Color3)
			for k = 0, 15 do
				local t = k / 16 * 4
				local e, f = math.floor(t), t % 1 - 0.38
				local x = if e == 0 then f elseif e == 1 then 0.5 elseif e == 2 then -f else -0.5
				local y = if e == 0 then 0.5 elseif e == 1 then -f elseif e == 2 then -0.5 else f
				b:box(
					v3(if e % 2 == 0 then 0.2 else 0.05, if e % 2 == 0 then 0.05 else 0.2, 0.05),
					0.01,
					at * cf(x * size * 1.5, y * size * 1.2, -0.08),
					c(250, 238, 214)
				)
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.04 })
	s:put("wood", function(b)
		-- ribs below the cloth, struts, and the pole: a whole tree, peeled
		for g = 0, N - 1 do
			local path, strut = {}, {}
			for i = 0, 8 do
				path[i + 1] = cloth(g, math.max(i / 8, 0.03)) - v3(0, 0.22, 0)
			end
			b:tube(path, 0.12, 5, WOOD)
			strut = { TOP + TILT * v3(0, -7.6, 0), cloth(g, 0.56) - v3(0, 0.3, 0) }
			b:tube(strut, 0.1, 4, WOOD)
			local tip = cloth(g, 1)
			b:blob(Vector3.one * 0.55, 1, cf(tip), BRASS)
		end
		b:tube(
			Mesh.curve(
				{ v3(-3.4, -1, -1), v3(-3.3, 6, -0.9), TOP + TILT * v3(0, -7.6, 0), TOP + TILT * v3(0, -0.2, 0) },
				4
			),
			function(t)
				return 0.62 - t * 0.28
			end,
			10,
			vary(WOOD, 1.16)
		)
		b:lathe({ v2(0.62, -0.6), v2(0.62, 0.6), v2(0, 0.6) }, 10, cf(TOP + TILT * v3(0, -7.7, 0)) * TILT, BRASS)
		b:lathe({ v2(1.3, -0.5), v2(1.1, 0.1), v2(0.5, 0.5), v2(0.32, 1.8), v2(0, 2.8) }, 12, cf(TOP) * TILT, BRASS)
	end)
end

-- ---------------------------------------------------------------- the shelter below it
function Spot.hut(s: Set)
	local W, D, H = 12, 6.2, 8.2 -- open to the road, its back at z = -4
	local at = cf(0, 0, -4)
	s:put("wood", function(b)
		for i = 0, 11 do
			b:box(
				v3(W + 1, 0.3, 0.56),
				0.06,
				at * cf((hash(i, 1) - 0.5) * 0.3, 0.15, 0.4 + i * 0.6),
				vary(c(178, 128, 92), 0.84 + hash(i, 2) * 0.3)
			)
		end
		-- back wall: boards of different widths with a window, all a little crooked
		House.clap(b, at, 0.4, H, function(y)
			return -W / 2 - y * 0.02, W / 2 + y * 0.02
		end, { { -3.4, 3.4, 3.9, 7 } }, c(120, 150, 138), 0.92)
		House.clap(b, at * ang(0, pi, 0), 0.4, H, function()
			return -W / 2, W / 2
		end, { { -3.4, 3.4, 3.9, 7 } }, c(120, 150, 138), 1.6)
		for _, e in { -1, 1 } do
			-- sides: low, with an opening you look through
			local side = at * cf(e * W / 2, 0, D / 2) * ang(0, e * pi / 2, 0)
			for f = 0, 1 do
				House.clap(b, side * ang(0, f * pi, 0), 0.4, 3.4, function()
					return -D / 2, D / 2
				end, {}, c(120, 150, 138), 0.92)
			end
			b:box(v3(0.7, 0.4, D + 0.7), 0.1, at * cf(e * W / 2, 3.6, D / 2), TRIM)
			for _, z in { 0, D } do
				b:box(v3(0.62, H + 0.6, 0.62), 0.1, at * cf(e * W / 2, H / 2, z) * ang(0, 0, e * -0.02), TRIM)
			end
			b:tube(
				Mesh.curve(
					{ at * v3(e * W / 2, 6, D), at * v3(e * (W / 2 - 1), 7.6, D), at * v3(e * (W / 2 - 2.8), 8.2, D) },
					3
				),
				0.2,
				6,
				TRIM
			)
		end
		-- the window: a frame with four panes
		b:box(v3(7.4, 0.36, 0.6), 0.08, at * cf(0, 7.1, 0), TRIM)
		b:box(v3(7.8, 0.36, 0.9), 0.08, at * cf(0, 3.8, 0.1), TRIM)
		for _, x in { -3.5, 0, 3.5 } do
			b:box(v3(0.3, 3.2, 0.4), 0.06, at * cf(x, 5.5, 0), TRIM)
		end
		b:box(v3(7, 0.16, 0.2), 0.03, at * cf(0, 5.6, 0), TRIM)
		-- a roof of its own: old shingles, low, under the umbrella
		for _, e in { -1, 1 } do
			House.shingles(
				b,
				at * cf(0, 0, D / 2) * (if e > 0 then CFrame.identity else ang(0, pi, 0)),
				{ v2(H - 0.2, D / 2 + 1.3), v2(H + 1.1, D / 4 + 0.3), v2(H + 1.9, 0) },
				-W / 2 - 1,
				W / 2 + 1,
				{ c(150, 92, 78), c(132, 84, 80), c(168, 104, 82) },
				{ round = true, row = 1.1, wide = 1.1, moss = 0.32 }
			)
		end
		b:box(v3(W + 0.6, 0.5, 0.5), 0.1, at * cf(0, H - 0.1, D), TRIM)
		-- the bench, with a back
		for i = 0, 2 do
			b:box(v3(9.6, 0.22, 0.56), 0.07, at * cf(0, 1.9, 0.9 + i * 0.62), vary(c(196, 134, 88), 0.92 + i * 0.06))
		end
		for _, x in { -4.2, 0, 4.2 } do
			b:box(v3(0.4, 1.8, 1.7), 0.1, at * cf(x, 0.9, 1.5), WOOD)
		end
	end, nil, { low = 0.8, high = 1.03, under = 0.24, grain = 0.06 })
	s:put("soft", function(b)
		Carve.cushion(b, v3(2.6, 0.5, 1.7), at * cf(-3, 2.2, 1.5) * ang(0, 0.1, 0), CORAL, 4, 14)
		Carve.cushion(b, v3(2.4, 0.5, 1.7), at * cf(2.7, 2.2, 1.5) * ang(0, -0.14, 0), c(222, 164, 62), 4, 14)
		Carve.cushion(b, v3(1.9, 1.7, 0.5), at * cf(4.1, 3, 0.8) * ang(-0.24, -0.3, 0.1), TEAL, 4, 14)
		-- boots with flowers in them
		for i, q in { { -5.4, 7.2 }, { -4.6, 7.5 }, { 5.2, 7.3 } } do
			local col = if i == 3 then CORAL else c(222, 164, 62)
			b:lathe(
				{ v2(0.34, 0), v2(0.4, 0.3), v2(0.32, 0.9), v2(0.42, 1.7), v2(0.3, 1.7) },
				9,
				at * cf(q[1], 0.3, q[2]),
				col
			)
			b:blob(v3(0.7, 0.6, 1.1), 1, at * cf(q[1], 0.56, q[2] + 0.4), col)
		end
	end)
	House.flowers(s, at * cf(-5, 2, 7.3), 1.3, c(240, 232, 214), 3)
	House.flowers(s, at * cf(5.2, 2, 7.3), 0.8, c(150, 170, 214), 5)
	s:lamp(at * v3(0, 7, 3.2), 13, House.WARM, 0.7)
	-- the stop: a pole with an enamel plate, and a bus on it
	s:put("metal", function(b)
		local p = v3(8.4, 0, 8.6)
		b:lathe({ v2(0.6, 0), v2(0.6, 0.3), v2(0.2, 0.6), v2(0.16, 9), v2(0.3, 9.1), v2(0, 9.4) }, 9, cf(p), IRON)
		b:tube(Mesh.curve({ p + v3(0, 8.6, 0), p + v3(0, 9.2, 0.8), p + v3(0, 8.7, 1.7) }, 4), 0.09, 5, IRON)
	end)
end

function Spot.land(): (number, number) -> number
	local base = Yard.land(0, 6, 0)
	return function(x, z)
		-- a meadow, then the valley, then the hills on the other side
		local down = Yard.smooth(-12, -74, z)
		local up = Yard.smooth(-92, -170, z)
		return base(x, z) * 0.6 - down * 15 + up * 46 + Yard.smooth(30, 90, math.abs(x)) * down * 9
	end
end
function Spot.yard(s: Set)
	local land = Spot.land()
	Yard.ground(s, land, function(x, z)
		return if math.abs(x) < 9 and z > 1.5 and z < 9 then c(172, 146, 112) else nil
	end)
	Yard.pavement(s, -34, 32, 4.6, c(196, 180, 164))
	-- a lake at the bottom of the valley: the last light lies in it
	s:put("water", function(b)
		b:sheet(230, 46, 22, 6, function(x, z)
			return 0, c(206, 170, 158):Lerp(c(250, 206, 150), math.clamp(0.5 + noise(x * 0.05, z * 0.2) * 1.4, 0, 1))
		end, cf(-4, -13.2, -84))
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	-- puddles in front of the shelter
	s:put("water", function(b)
		for i, q in { { -7.6, 9.6, 2.3 }, { 6.2, 6, 1.6 }, { -12, 6.2, 1.9 } } do
			local pts = {}
			local mid = b:vert(v3(q[1], 0.05, q[2]), c(126, 112, 134))
			for k = 0, 31 do
				local a = k / 32 * 2 * pi
				local r = q[3] * (0.86 + noise(cos(a) * 1.3 + i, sin(a) * 1.3) * 0.8)
				pts[k + 1] = b:vert(v3(q[1] + cos(a) * r * 1.4, 0.05, q[2] + sin(a) * r * 0.75), c(112, 96, 108))
			end
			for k = 1, 32 do
				Carve.tri(b, mid, pts[k], pts[k % 32 + 1], Vector3.yAxis)
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	-- a fence of split rails that runs along the edge of the meadow, bags somebody left, milk churns
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			for i = 0, 5 do
				local x = e * (10.5 + i * 5.4)
				local y = land(x, -5)
				b:box(
					v3(0.6, 3.6, 0.6),
					0.12,
					cf(x, y + 1.6, -5) * ang(0, 0, (hash(i, e) - 0.5) * 0.2),
					vary(WOOD, 0.9 + hash(i, 2) * 0.3)
				)
				if i < 5 then
					for _, h in { 1.4, 2.7 } do
						b:tube({
							v3(x, y + h, -4.7),
							v3(x + e * 2.7, y + h + (hash(i, h) - 0.5) * 0.4, -4.66),
							v3(x + e * 5.4, y + h, -4.7),
						}, 0.2, 6, vary(WOOD, 0.8 + hash(h, i) * 0.4))
					end
				end
			end
		end
	end)
	s:put("plain", function(b)
		local function case(at: CFrame, size: Vector3, col: Color3)
			b:box(size, 0.18, at * cf(0, size.Y / 2, 0), col)
			for _, x in { -0.3, 0.3 } do
				b:box(v3(0.24, size.Y + 0.08, size.Z + 0.08), 0.04, at * cf(size.X * x, size.Y / 2, 0), vary(col, 0.66))
			end
			b:tube({
				at * v3(-0.4, size.Y, 0),
				at * v3(-0.3, size.Y + 0.36, 0),
				at * v3(0.3, size.Y + 0.36, 0),
				at * v3(0.4, size.Y, 0),
			}, 0.08, 5, vary(col, 0.6))
		end
		case(cf(7.3, 0, 4.2) * ang(0, 0.3, 0), v3(3, 1.9, 1.2), c(150, 92, 66))
		case(cf(7.2, 1.9, 4.1) * ang(0, -0.1, 0), v3(2.3, 1.4, 1), c(74, 118, 120))
		case(cf(9.5, 0, 3) * ang(0, 1.2, 0), v3(1.9, 1.3, 0.9), c(206, 150, 72))
	end)
	s:put("metal", function(b)
		for i, q in { { -9.4, 3.4, 1 }, { -11, 2.6, 0.84 } } do
			local k = q[3]
			b:lathe({
				v2(0.95 * k, 0),
				v2(1 * k, 0.2),
				v2(1 * k, 2 * k),
				v2(0.6 * k, 2.7 * k),
				v2(0.6 * k, 3.1 * k),
				v2(0.8 * k, 3.15 * k),
				v2(0.8 * k, 3.4 * k),
				v2(0, 3.5 * k),
			}, 16, cf(q[1], 0, q[2]), vary(c(166, 172, 178), 0.9 + i * 0.05))
		end
	end)
	Yard.grass(s, land, {
		{ -14, 1, 3.4 },
		{ 14, 1, 3.4 },
		{ -8.6, -2, 1.6 },
		{ 8.6, -1.4, 1.6 },
		{ -22, 3, 4 },
		{ 23, 3, 4 },
		{ -16, -9, 5 },
		{ 16, -9, 5 },
		{ 0, -10, 5 },
	}, 5, { c(250, 240, 214), c(222, 150, 120), c(170, 160, 214) })
	Yard.bush(s, v3(-15.6, 0, -2), 2, c(120, 142, 76), c(240, 214, 160), 3)
	Yard.bush(s, v3(18.4, 0, -2.6), 2.4, c(132, 146, 72), c(206, 100, 84), 4)
	-- poplars and willows, thin, down the slope: they make the valley deep
	for i, q in
		{ { -30, -20, 19 }, { -36, -30, 22 }, { 32, -22, 18 }, { 41, -36, 23 }, { 26, -48, 17 }, { -22, -58, 18 } }
	do
		Yard.tree(s, v3(q[1], land(q[1], q[2]) - 0.4, q[2]), {
			tall = q[3],
			wide = q[3] * 0.52,
			col = ({ c(178, 150, 66), c(140, 142, 74), c(204, 124, 62) })[1 + i % 3],
			seed = i * 3,
			leaves = 60,
		})
	end
	Yard.hills(s, land, { from = -104, houses = 16, trees = 60, seed = 17 })
end

function Spot.carve(s: Set, _: Color3, _: string)
	Spot.umbrella(s)
	Spot.hut(s)
	Spot.yard(s)
end

function Spot.pieces(_: Color3, _: string): { [string]: () -> MeshPart? }
	return {
		Lantern = Bits.lanternOf(1.25, c(255, 206, 128)),
		Plate = function()
			return Craft.piece("Plate", "plain", function(b)
				b:tube({ v3(0, 0, 0), v3(0, -0.4, 0) }, 0.05, 4, IRON)
				b:lathe(
					{ v2(1.5, -0.1), v2(1.6, 0), v2(1.5, 0.1), v2(0, 0.1) },
					26,
					cf(0, -1.95, 0) * ang(0, 0, pi / 2),
					c(46, 92, 104)
				)
				b:lathe({ v2(1.5, -0.1), v2(0, -0.1) }, 26, cf(0, -1.95, 0) * ang(0, 0, pi / 2), c(46, 92, 104))
				for _, e in { -1, 1 } do
					local at = cf(e * 0.14, -1.9, 0) * ang(0, e * pi / 2, 0)
					local ring = {}
					for i = 0, 24 do
						local a = i / 24 * 2 * pi
						ring[i + 1] = at * v3(cos(a) * 1.32, sin(a) * 1.32, 0)
					end
					b:tube(ring, 0.06, 4, TRIM)
					b:box(v3(1.7, 1.1, 0.12), 0.05, at * cf(0, 0.08, 0), c(240, 186, 70))
					for x = -1, 1 do
						b:box(v3(0.4, 0.38, 0.06), 0.02, at * cf(x * 0.52, 0.26, 0.08), c(46, 92, 104))
					end
					for _, x in { -0.5, 0.5 } do
						b:blob(v3(0.42, 0.42, 0.16), 1, at * cf(x, -0.52, 0.04), TRIM)
					end
				end
			end, { low = 1, high = 1, under = 0.05, grain = 0.02 })
		end,
		-- the snail: its shell is a house with a round window
		Snail = function()
			return Craft.piece("Snail", "soft", function(b)
				local skin = c(226, 178, 138)
				b:tube(
					Mesh.curve(
						{ v3(0, 0.24, -2), v3(0, 0.36, -0.6), v3(0, 0.46, 0.9), v3(0, 1.2, 1.7), v3(0, 1.7, 1.9) },
						4
					),
					function(t)
						return 0.16 + sin(t * pi) ^ 0.6 * 0.38
					end,
					9,
					skin
				)
				for _, e in { -0.24, 0.24 } do
					b:tube({ v3(e * 0.6, 1.8, 1.9), v3(e * 1.6, 2.7, 2.2) }, 0.07, 5, skin)
					b:blob(Vector3.one * 0.26, 1, cf(e * 1.66, 2.8, 2.24), c(50, 36, 40))
				end
				-- the shell winds in
				local path = {}
				for i = 0, 40 do
					local t = i / 40
					local a = t * 4.4 * pi + 0.6
					local r = 1.55 * (1 - t) ^ 0.8
					path[i + 1] = v3((t - 0.3) * 0.5, 1.9 + sin(a) * r * 0.9, -0.5 - cos(a) * r)
				end
				b:tube(path, function(t)
					return 0.86 * (1 - t) ^ 0.7 + 0.1
				end, 10, CORAL)
				for i, p in b.p do
					if b.c[i] == CORAL then
						-- pale stripes that run around the winding
						local a = math.atan2(p.Y - 1.9, p.Z + 0.5)
						b.c[i] = if math.floor(a * 3.2 + 20) % 2 == 0 then CORAL else CREAM
					end
				end
				b:box(v3(0.5, 1, 0.5), 0.08, cf(0, 4, -0.8), c(168, 100, 82))
				b:lathe(
					{ v2(0.5, 0), v2(0.5, 0.14), v2(0.36, 0.14) },
					14,
					cf(0.86, 1.8, -0.3) * ang(0, 0, -pi / 2),
					TRIM
				)
			end)
		end,
		SnailLit = function()
			return Craft.piece("SnailLit", "glow", function(b)
				b:lathe({ v2(0.38, 0.08), v2(0, 0.08) }, 14, cf(0.9, 1.8, -0.3) * ang(0, 0, -pi / 2), c(255, 206, 128))
				b:lathe({ v2(0.38, 0.08), v2(0, 0.08) }, 14, cf(-0.9, 1.8, -0.3) * ang(0, 0, pi / 2), c(255, 206, 128))
			end)
		end,
		Drop = function()
			return Craft.piece("Drop", "water", function(b)
				b:blob(v3(0.16, 0.42, 0.16), 1, nil, c(214, 226, 236))
			end)
		end,
	}
end

function Spot.live(l: Live.Live)
	l:hang("Lantern", cf(1, 7.7, -0.2), { amp = 0.13 })
	l:light(v3(0, 5.6, 0), 24, 1.6, true)
	l:light(v3(0, 9.6, 7), 20, 0.5)
	l:hang("Plate", cf(8.4, 8.8, 10.2), { amp = 0.08, axis = v3(1, 0, 0) })
	l.inside = (Live.FRAME * cf(0, 0, 0)).Position
	-- the snail crosses the umbrella and comes back
	local snail, lit = l:set("Snail", cf(TOP)), l:set("SnailLit", cf(TOP))
	if snail and lit then
		local off, off2 = cf(snail:GetAttribute("Offset") :: Vector3), cf(lit:GetAttribute("Offset") :: Vector3)
		table.insert(l.steps, function(self: Live.Live)
			local t = self.t * 0.012 + 0.3
			local a = 9.1 + (math.abs((t % 2) - 1)) * 1.9
			local way = if t % 2 < 1 then -1 else 1
			local p, q, o = cloth(a % N, 0.5), cloth((a + way * 0.06) % N, 0.5), cloth(a % N, 0.56)
			local out = (q - p):Cross(o - p)
			if out.Y < 0 then
				out = -out
			end
			local at = CFrame.lookAt(p, p - (q - p), out)
			snail.CFrame = self:at(at) * off
			lit.CFrame = self:at(at) * off2
		end)
	end
	-- it still drips from the rim, one drop after the other
	for i = 1, 8 do
		local p = l:set("Drop", cf(0, 10, 0))
		if p then
			local from = cloth(({ 0, 1, 9, 2, 8, 0.02, 9.98, 1.02 })[i] % N, 1.02)
			local off = cf(p:GetAttribute("Offset") :: Vector3)
			table.insert(l.steps, function(self: Live.Live)
				local t = (self.t * 0.62 + i * 0.37) % 1.6
				local y = from.Y - 0.3 - 32 * math.max(0, t - 0.5) ^ 2
				p.Transparency = if y < 0 then 1 else 0.2
				p.CFrame = self:at(cf(from.X, math.max(y, 0), from.Z)) * off
			end)
		end
	end
end

return Spot
