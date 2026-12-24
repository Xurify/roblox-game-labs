--!strict
-- The garage, the square and the gates, drawn like the valley they stand in: warm stone, wood, canvas and ivy
-- between the ribs of a giant that lay down here long ago. Importing this adds its shapes to Valley.Recipes.
local Craft = require(script.Parent.Parent.Kit.Craft)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Valley = require(script.Parent.Valley)

type B = Mesh.Builder
local V, at, rot = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local form, turn = Craft.form, Craft.turn
local relic, cushions, vine = Valley.relic, Valley.cushions, Valley.vine
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Home = {}
Home.Grass = rgb(122, 164, 78) -- grows between the stones
Home.Wood = rgb(104, 74, 54) -- sign boards
Home.Slate = rgb(48, 74, 78)
Home.Cream = rgb(255, 244, 214)
Home.Gold = rgb(255, 206, 84)
Home.Ink = rgb(52, 40, 38)

local STONE, STONE2 = rgb(244, 230, 196), rgb(214, 198, 164)
local ENAMEL, FADED = rgb(250, 240, 212), rgb(128, 194, 190)
local WOOD, WOOD2, WOOD3 = rgb(206, 158, 106), rgb(172, 124, 82), rgb(122, 86, 62)
local ROPE, CORAL, SUN = rgb(226, 200, 150), rgb(232, 132, 92), rgb(240, 188, 92)
local DOWN = rot(-pi / 2, 0, 0)

-- A squared timber that is a little thicker at its foot, and one that lies between two points.
local function post(b: B, x: number, y: number, z: number, h: number, w: number, c: Color3)
	form(b, at(x, y + h, z) * DOWN, { { 0, w, w }, { h, w * 1.14, w * 1.14 } }, c, { r = w * 0.24, bevel = w * 0.12 })
end
local function rail(b: B, p: Vector3, q: Vector3, w: number, h: number, c: Color3)
	form(b, CFrame.lookAt(p, q), { { 0, w, h }, { (q - p).Magnitude, w, h } }, c, {
		r = math.min(w, h) * 0.26,
		bevel = math.min(w, h) * 0.16,
	})
end
-- A row of boards along X, no two quite the same.
local function boards(b: B, cf: CFrame, w: number, h: number, d: number, n: number, r: Random)
	for i = 1, n do
		local y = (i - 0.5) / n * h - h / 2
		b:box(
			V(w + r:NextNumber(-0.5, 0.5), h / n - 0.08, d),
			0.12,
			cf * at(0, y, 0) * rot(0, 0, r:NextNumber(-0.006, 0.006)),
			WOOD2:Lerp(WOOD3, r:NextNumber(0.2, 0.9))
		)
	end
end
local function lantern(b: B, p: Vector3, s: number)
	turn(
		b,
		at(p + V(0, 1.1 * s, 0)),
		{ { 0.1, 0.5 * s }, { 0.4 * s, 0.4 * s }, { 1.2 * s, 0 }, { 1.0 * s, -0.16 * s } },
		14,
		CORAL
	)
	turn(b, at(p - V(0, 1.0 * s, 0)), { { 0.7 * s, 0.1 * s }, { 0.7 * s, -0.12 * s }, { 0.1, -0.3 * s } }, 14, WOOD3)
end

-- ---------------------------------------------------------------- the hall
local ARC = Mesh.curve({ V(43, -1, 0), V(47, 14, 0), V(43, 30, 0), V(29, 42, 0), V(8, 47, 0) }, 5)
local RIBS = { -66, -44, -22, 0, 22, 44, 66 }

local function ribs(b: B)
	for n, z in RIBS do
		for s = -1, 1, 2 do
			-- two of them broke off when it lay down
			local stop = if n == 2 and s > 0 then 0.55 elseif n == 6 and s < 0 then 0.7 else 1
			local path: { Vector3 }, tones: { Color3 } = {}, {}
			for i, p in ARC do
				local t = (i - 1) / (#ARC - 1)
				if t > stop then
					break
				end
				table.insert(path, V(p.X * s, p.Y, z + math.sin(t * 2.4) * 2.5))
				local band = (t > 0.24 and t < 0.32) or (t > 0.62 and t < 0.7)
				table.insert(tones, if band then FADED else ENAMEL:Lerp(STONE, (i % 3) / 3))
			end
			b:tube(path, function(t: number): number
				return 2.7 - 1.1 * t * stop
			end, 10, tones)
			-- it sinks into a block of old stone
			form(b, at(s * 43.5, 6.4, z) * DOWN, { { 0, 6.4, 6.8 }, { 3, 7.4, 8 }, { 7, 8, 9 } }, STONE2, {
				r = 1.4,
				bevel = 0.7,
				seg = 1,
			})
		end
	end
	for z = -72, 72, 9 do
		form(
			b,
			at(0, 48.4, z + 3.4),
			{ { 0, 8, 5 }, { 3.4, 9.4, 6 }, { 6.8, 8, 5 } },
			ENAMEL:Lerp(STONE2, (z % 18) / 24),
			{
				r = 1.4,
				bevel = 0.6,
				seg = 1,
			}
		)
	end
end
local function ribsGreen(b: B)
	for n, z in RIBS do
		for s = -1, 1, 2 do
			cushions(b, { { s * 42.6, 6.6, z + 1.4, 4.4, 1.4, 5 }, { s * 45, 6.2, z - 2.6, 3, 1.4, 3 } }, n * 3 + s)
			if (n + s) % 3 ~= 0 then
				vine(b, V(s * 41.4, 30.4, z + 1.8), V(-s, 0, 0), 9 + n % 3 * 2, n * 5 + s)
			end
			vine(b, V(s * 39.6, 6, z + 2), V(-s, 0, 0), 4.6, n * 7 + s)
		end
	end
	for i, z in { -58, -30, -8, 14, 36, 60 } do
		cushions(b, { { (i % 2 * 2 - 1) * 1.6, 51.6, z, 6, 1.6, 8 } }, i + 40)
	end
end

-- Canvas between the ribs, dyed in the colours of flowers.
local function sails(b: B)
	local function sail(z0: number, z1: number, s: number, from: number, to: number, c: Color3)
		local rows = 8
		for i = from, to - 1 do
			local p, q = ARC[i], ARC[i + 1]
			for r = 0, rows - 1 do
				local function spot(a: Vector3, t: number): Vector3
					local dip = math.sin(t * pi) * 2.6
					return V((a.X - dip * 0.35) * s, a.Y - dip, z0 + (z1 - z0) * t)
				end
				local v = {
					spot(p, r / rows),
					spot(p, (r + 1) / rows),
					spot(q, (r + 1) / rows),
					spot(q, r / rows),
				}
				local tone = if r % 2 == 0 then ENAMEL else c
				local f, k = {}, {}
				for j, x in v do
					f[j], k[j] = b:vert(x, tone), b:vert(x, tone)
				end
				b:quad(f[1], f[2], f[3], f[4])
				b:quad(k[4], k[3], k[2], k[1])
			end
		end
	end
	sail(-44, -22, -1, 11, 19, FADED)
	sail(0, 22, -1, 12, 21, CORAL)
	sail(22, 44, 1, 10, 19, FADED)
	sail(-22, 0, 1, 13, 21, SUN)
end

-- 90 x 160: a boardwalk down the middle, flagstones left and right with grass between them. Top at 1.1.
local function deck(b: B)
	local r = Random.new(4)
	for i = 0, 63 do
		b:box(
			V(17.6 + r:NextNumber(-0.7, 0.7), 0.5, 2.36),
			0.12,
			at(0, 0.86, -78.8 + i * 2.5) * rot(0, r:NextNumber(-0.008, 0.008), 0),
			WOOD:Lerp(WOOD2, r:NextNumber(0, 0.9))
		)
	end
	for s = -1, 1, 2 do
		local z = -79.6
		while z < 78 do
			local deep = math.min(r:NextNumber(7, 10), 79.8 - z)
			local x = 9.6
			while x < 44 do
				local w = math.min(r:NextNumber(7.4, 11.4), 45 - x)
				if w > 2.4 and deep > 2 then
					b:box(
						V(w - 0.5, 0.5, deep - 0.5),
						0.2,
						at(s * (x + w / 2), 0.82, z + deep / 2) * rot(0, r:NextNumber(-0.012, 0.012), 0),
						STONE:Lerp(STONE2, r:NextNumber(0, 1))
					)
				end
				x += w
			end
			z += deep
		end
	end
end

-- What stands behind a Mecha: a timber frame with its name board, shelves with paint, and a bench.
-- Origin on the floor under the Mecha, which faces -Z.
local function frame(b: B)
	local r = Random.new(11)
	for s = -1, 1, 2 do
		post(b, s * 8, 0, 6.4, 18, 1.5, WOOD)
		form(b, at(s * 8, 1.6, 6.4) * DOWN, { { 0, 2.6, 2.8 }, { 1.7, 3.2, 3.4 } }, STONE2, { r = 0.6, bevel = 0.3 })
		rail(b, V(s * 8, 12, 6.4), V(s * 4, 16.6, 6.4), 0.8, 0.8, WOOD2)
		-- rope, wound round the joint
		for i = 0, 3 do
			turn(b, at(s * 8, 15.6 + i * 0.34, 6.4), { { 1.12, -0.17 }, { 1.24, 0 }, { 1.12, 0.17 } }, 12, ROPE)
		end
		-- a loop of rope hangs from the beam
		b:tube(
			Mesh.curve({ V(s * 6.6, 16.4, 6), V(s * 6, 11, 5.4), V(s * 4.6, 10.6, 5.4), V(s * 3.6, 16.4, 6) }, 6),
			0.2,
			6,
			ROPE
		)
	end
	rail(b, V(-9.6, 17, 6.4), V(9.6, 17, 6.4), 1.5, 1.3, WOOD)
	boards(b, at(0, 19.7, 6.1), 13.8, 3.8, 0.7, 3, r)
	-- shelves with pots of paint
	for i = 0, 2 do
		b:box(V(5, 0.34, 2.2), 0.1, at(-4.6, 0.9 + i * 2.1, 7), WOOD2)
		for k = 0, 2 do
			local tone = ({ CORAL, FADED, SUN, ENAMEL, rgb(130, 92, 152) })[(i * 3 + k) % 5 + 1]
			local h = r:NextNumber(0.8, 1.3)
			turn(
				b,
				at(-6.1 + k * 1.5, 1.07 + i * 2.1, 6.9),
				{ { 0.5, 0 }, { 0.62, h * 0.4 }, { 0.5, h }, { 0.36, h + 0.12 } },
				12,
				tone
			)
		end
	end
	for s = -1, 1, 2 do
		post(b, -4.6 + s * 2.5, 0, 7, 6.4, 0.42, WOOD3)
	end
	-- the bench, a mallet and a lump of moss that nobody minds
	b:box(V(5.4, 0.5, 2.6), 0.14, at(4.4, 2.8, 7), WOOD)
	for s = -1, 1, 2 do
		post(b, 4.4 + s * 2, 0, 7, 2.6, 0.6, WOOD2)
	end
	rail(b, V(3.4, 3.3, 6.3), V(5.2, 3.3, 7.3), 0.24, 0.24, WOOD3)
	form(b, at(5.2, 3.5, 7.9), { { 0, 0.8, 0.9 }, { 1.3, 0.8, 0.9 } }, WOOD2, { r = 0.24, bevel = 0.12 })
end
local function frameGreen(b: B)
	vine(b, V(-8.1, 17.6, 5.4), V(0, 0, -1), 6.4, 31)
	cushions(b, { { 6.4, 21.8, 6.2, 3.4, 0.9, 1.6 }, { -8, 1.7, 5.4, 2.4, 0.7, 1.4 } }, 32)
end

-- The round stone a Mecha stands on, with a sun cut into it.
local function plate(b: B)
	turn(b, at(0, 0, 0), { { 8.3, 0 }, { 8.2, 0.24 }, { 7.9, 0.34 }, { 0, 0.34 } }, 36, STONE2)
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		b:box(V(2.6, 0.1, 1.5), 0.05, rot(0, a, 0) * at(0, 0.36, -6.6), STONE:Lerp(ENAMEL, i % 2))
		b:box(V(0.7, 0.1, 2.6), 0.05, rot(0, a + pi / 12, 0) * at(0, 0.36, -3.9), FADED:Lerp(STONE, 0.25))
	end
	turn(b, at(0, 0.34, 0), { { 2.3, 0 }, { 2.2, 0.08 }, { 0, 0.08 } }, 24, SUN:Lerp(STONE, 0.4))
end
local function lamp(b: B)
	lantern(b, V(0, -0.2, 0), 2)
	b:tube({ V(0, 2.8, 0), V(0, 27, 0) }, 0.12, 6, ROPE)
end
local function steps(b: B)
	for i = 1, 3 do
		b:box(V(3.4, 0.34, 1.2), 0.1, at(0, i * 0.8, -i * 0.9), WOOD:Lerp(WOOD2, i / 4))
	end
	for s = -1, 1, 2 do
		rail(b, V(s * 1.4, 0.2, 0.2), V(s * 1.4, 2.5, -2.8), 0.3, 0.3, WOOD3)
		post(b, s * 1.5, 0, -3, 4.6, 0.34, WOOD2)
		b:tube(Mesh.curve({ V(s * 1.5, 2.4, 0.1), V(s * 1.5, 2.9, -1.6), V(s * 1.5, 4.3, -3) }, 5), 0.12, 6, ROPE)
		post(b, s * 1.5, 0, 0.1, 2.5, 0.3, WOOD2)
	end
end

-- ---------------------------------------------------------------- the square, 104 x 84
local function paving(b: B)
	local r = Random.new(7)
	local ring = 17.6
	while ring < 66 do
		local deep = r:NextNumber(5, 6.6)
		local n = math.floor(2 * pi * ring / 7.4)
		local turnBy = r:NextNumber(0, 1)
		for i = 1, n do
			local cf = rot(0, (i + turnBy) / n * 2 * pi, 0) * at(0, 0.82, -ring)
			if math.abs(cf.X) < 48.6 and math.abs(cf.Z) < 38.6 then
				b:box(
					V(2 * pi * ring / n - 0.6, 0.5, deep - 0.6),
					0.2,
					cf * rot(0, r:NextNumber(-0.03, 0.03), 0),
					STONE:Lerp(STONE2, r:NextNumber(0, 1))
				)
			end
		end
		ring += deep
	end
	-- the round stone in the middle, where people gather: a flower
	turn(b, at(0, 0, 0), { { 14.4, 0.9 }, { 14.3, 1.2 }, { 13.8, 1.3 }, { 0, 1.3 } }, 48, STONE2)
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		b:box(V(4.6, 0.12, 2), 0.05, rot(0, a, 0) * at(0, 1.32, -11.8), ENAMEL:Lerp(STONE, i % 2))
		b:box(
			V(2, 0.12, 5.2),
			0.05,
			rot(0, a, 0) * at(0, 1.32, -7.4),
			if i % 2 == 0 then FADED else CORAL:Lerp(STONE, 0.3)
		)
	end
	turn(b, at(0, 1.3, 0), { { 3.8, 0 }, { 3.7, 0.1 }, { 0, 0.1 } }, 30, SUN:Lerp(STONE, 0.3))
end

local function gateStone(b: B)
	for s = -1, 1, 2 do
		for i = 0, 2 do
			local w = 4.6 - i * 0.3
			form(
				b,
				at(s * 9.4, 5 + i * 4.9, 0) * DOWN,
				{ { 0, w, w + 0.6 }, { 4.85, w + 0.2, w + 0.8 } },
				STONE:Lerp(STONE2, i * 0.4),
				{
					r = 0.7,
					bevel = 0.35,
					seg = 1,
				}
			)
		end
	end
end
local function gateGreen(b: B)
	vine(b, V(-9.4, 15, -2.4), V(0, 0, -1), 9, 3)
	vine(b, V(9.4, 15, 2.4), V(0, 0, 1), 8, 4)
	vine(b, V(9.8, 14.8, -2.4), V(0, 0, -1), 5, 5)
	cushions(b, { { -9.4, 15.1, 0.4, 5, 1.2, 4.6 }, { 9.6, 15, -0.4, 4.6, 1.3, 4.4 } }, 6)
end
local function gateWood(b: B)
	local r = Random.new(5)
	rail(b, V(-12, 15.9, 0), V(12, 15.9, 0), 1.6, 1.4, WOOD)
	for s = -1, 1, 2 do
		post(b, s * 9, 15.8, 0, 6, 1.1, WOOD2)
		rail(b, V(s * 7.4, 13.8, 0), V(s * 5, 15.4, 0), 0.8, 0.8, WOOD2)
	end
	boards(b, at(0, 18.6, 0), 20, 4.9, 2.3, 3, r)
	-- a small roof of shingles over the sign
	for s = -1, 1, 2 do
		for i = 0, 10 do
			b:box(
				V(2.1, 0.34, 2.8),
				0.1,
				at(-10.6 + i * 2.12, 21.9, s * 1.1) * rot(s * 0.5, 0, 0),
				CORAL:Lerp(WOOD3, r:NextNumber(0, 0.45))
			)
		end
	end
end

local function boardWood(b: B)
	local r = Random.new(8)
	for s = -1, 1, 2 do
		post(b, s * 13.4, -10, 0.2, 21, 1.8, WOOD)
		form(b, at(s * 13.4, -7.6, 0.2) * DOWN, { { 0, 3, 3.4 }, { 2.6, 3.8, 4.2 } }, STONE2, { r = 0.7, bevel = 0.4 })
	end
	for i = 0, 8 do
		b:box(V(2.9, 18, 0.8), 0.14, at(-12 + i * 3, 0, 0.7), WOOD2:Lerp(WOOD3, r:NextNumber(0.1, 0.8)))
	end
	rail(b, V(-15, 9.6, 0), V(15, 9.6, 0), 1.6, 1.3, WOOD)
	rail(b, V(-13, -9, 0), V(13, -9, 0), 1.4, 1, WOOD)
	for s = -1, 1, 2 do
		for i = 0, 14 do
			b:box(
				V(2.1, 0.36, 3),
				0.1,
				at(-14.7 + i * 2.1, 11.5, 0.2 + s * 1.2) * rot(s * 0.5, 0, 0),
				CORAL:Lerp(WOOD3, r:NextNumber(0, 0.45))
			)
		end
	end
end
local function boardGreen(b: B)
	vine(b, V(-13.4, 11, -1), V(0, 0, -1), 9, 14)
	cushions(b, { { 8, 12.5, 0, 6, 1.2, 3 }, { -13.4, -7.4, -1, 3.4, 0.8, 2 } }, 15)
end

-- The measuring pole: a mast with a band of paint for every five metres.
local function pole(b: B)
	form(b, at(0, -19.6, 0) * DOWN, { { 0, 4.6, 4.6 }, { 2.6, 5.8, 5.8 } }, STONE2, { r = 1, bevel = 0.5 })
	for i = 0, 8 do
		turn(
			b,
			at(0, -20 + i * 5, 0),
			{ { 0.95, 0 }, { 0.92, 4.86 }, { 0.8, 4.98 } },
			14,
			if i % 2 == 0 then ENAMEL else FADED
		)
	end
	for m = 0, 41 do
		b:box(V(if m % 5 == 0 then 2.6 else 1.5, 0.16, 0.5), 0.04, at(0.5, -20 + m, 0.9), WOOD3)
	end
	turn(b, at(0, 25, 0), { { 0.6, 0 }, { 1.2, 0.8 }, { 1.2, 1.4 }, { 0.6, 2.2 }, { 0.05, 2.5 } }, 14, SUN)
end

-- A lantern on a post, for the edge of the boardwalk and the square.
local function light(b: B)
	post(b, 0, 0, 0, 7.4, 0.6, WOOD2)
	rail(b, V(0, 7, 0.5), V(0, 7, -2), 0.4, 0.4, WOOD)
	lantern(b, V(0, 5.2, -1.7), 0.9)
end

type Row = { draw: (B) -> (), stone: boolean?, double: boolean? }
local function wooden(draw: (B) -> ()): (B) -> ()
	return function(b: B)
		draw(b)
		Craft.glaze(b, { low = 0.84, reach = 1.4, ao = 1 })
	end
end
for name, row in
	{
		homeRibs = { draw = relic(ribs, 0.34, 6, 2), stone = true },
		homeRibsGreen = { draw = ribsGreen, double = true },
		homeSails = { draw = sails },
		homeDeck = { draw = wooden(deck) },
		homeFrame = { draw = wooden(frame) },
		homeFrameGreen = { draw = frameGreen, double = true },
		homePlate = { draw = wooden(plate) },
		homeLamp = { draw = wooden(lamp) },
		homeSteps = { draw = wooden(steps) },
		homePaving = { draw = wooden(paving) },
		homeGate = { draw = relic(gateStone, 0.4, 9, 1.4), stone = true },
		homeGateWood = { draw = wooden(gateWood) },
		homeGateGreen = { draw = gateGreen, double = true },
		homeBoard = { draw = wooden(boardWood) },
		homeBoardGreen = { draw = boardGreen, double = true },
		homePole = { draw = wooden(pole) },
		homeLight = { draw = wooden(light) },
	} :: { [string]: Row }
do
	Valley.Recipes[name] = {
		draw = row.draw,
		smooth = 40,
		matt = true,
		double = row.double,
		texture = if row.stone then "stone" else nil,
		uv = if row.stone then 12 else nil,
	}
end

return Home
