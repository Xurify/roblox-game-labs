--!strict
--!native
--[[ Dock: where the Kyutis' kids get off as long as the bus does not dive, trips 1 to 10 (docs/kyuti-story.md). What you remember: a
wooden walkway far out over the lake, a lamp at its end, a row of little hooks with glass bowls, and in the water, up to her
shoulders, somebody who waits. The water glows a little out there: their windows, far down.
Spot.JUMP is where a kid goes under. The bus stops at the same height on wheels and as a boat, so there is only one dock. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, exp = math.pi, math.sin, math.cos, math.exp
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set

Spot.flat = true -- no ledge at an upstairs window: there is no house
-- A hand under the boards, and above the meadow of the road: that one lies 0.56 under the bus stop and goes on below every
-- place. The lake once lay deeper than it, and one saw a yellow field instead of water
Spot.WATER = -0.38
Spot.EDGE = v3(-0.6, 0, -12.4)
Spot.JUMP = v3(-0.9, -4.6, -16.4)
Spot.HAND = cf(1.6, 0, 0.7) -- who is led to the door by the hand is given to her here
local MOTHER = cf(6.3, 0, -1.4) * ang(0, -0.62, 0)
local DEEP, HIGH = -7.4, -3.6 -- she comes up when the bus is there
local MID, WIDE, LONG = v3(4, 0, -36), 66, 43 -- the lake
local BOARD, POST, ROPE = c(186, 132, 92), c(122, 84, 66), c(232, 208, 158)

-- 0 on land, 1 far out
local function lake(x: number, z: number): number
	local dx, dz = (x - MID.X) / WIDE, (z - MID.Z) / LONG
	local r = math.sqrt(dx * dx + dz * dz) + math.noise(x * 0.05, z * 0.05, 4) * 0.12
	local k = math.clamp((1.04 - r) / 0.16, 0, 1)
	return k * k * (3 - 2 * k)
end
function Spot.land(): (number, number) -> number
	local land = Yard.land(26, 11, 1)
	return function(x, z)
		local k = lake(x, z)
		return land(x, z) * (1 - k) - 5 * k
	end
end

-- You walk on the boards and nowhere else: nobody walks on water (Places/init)
function Spot.shut(g: any)
	g:block(-62, -26, -3.9, 7.5)
	g:block(3.9, -26, 62, 7.5)
	g:block(-4, -26, 4, -12.6)
end

local function water(s: Set)
	-- the glow of their windows comes up through it
	local lit = { { 8, -21, 6 }, { 15, -25, 5 }, { 1, -27, 5 }, { 9, -31, 4.4 } }
	s:put("lake", function(b: Mesh.Builder)
		local ids: { { number } } = {}
		local x0, x1, z0, z1 = MID.X - WIDE - 6, MID.X + WIDE + 6, MID.Z - LONG - 6, 10
		local n, m = 56, 44
		for j = 0, m do
			ids[j] = {}
			for i = 0, n do
				-- closer together where one looks
				local x = x0 + (x1 - x0) * i / n
				local z = z1 + (z0 - z1) * (j / m) ^ 1.25
				local col = c(96, 160, 164):Lerp(c(44, 88, 128), math.clamp(lake(x, z) * 1.5 - 0.4, 0, 1))
				for _, q in lit do
					local d = ((x - q[1]) ^ 2 + (z - q[2]) ^ 2) / (q[3] * q[3])
					col = col:Lerp(c(255, 214, 128), 0.95 * exp(-d * 1.7))
				end
				ids[j][i] = b:vert(v3(x, Spot.WATER, z), vary(col, 0.97 + hash(i, j) * 0.06))
			end
		end
		for j = 0, m - 1 do
			for i = 0, n - 1 do
				b:quad(ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i])
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
end

local function walkway(s: Set)
	s:put("boards", function(b: Mesh.Builder)
		for i = 0, 15 do
			local z = 9 - i * 1.42
			b:box(
				v3(6.6 + hash(i, 1) * 0.5, 0.32, 1.32),
				0.07,
				cf((hash(i, 2) - 0.5) * 0.3, -0.17, z) * ang(0, (hash(i, 4) - 0.5) * 0.03, 0),
				vary(BOARD, 0.86 + hash(i, 3) * 0.28)
			)
		end
	end)
	s:put("wood", function(b: Mesh.Builder)
		for _, x in { -2.5, 2.5 } do
			b:box(v3(0.5, 0.5, 21), 0.1, cf(x, -0.55, -1.4), vary(POST, 0.9))
		end
		-- the posts: round, thick, a paler ring where the water stood
		for _, e in { -3.7, 3.7 } do
			for i = 0, 3 do
				local z = 7.4 - i * 6.6
				local high = if e < 0 or i == 3 then 2.5 else 0.5
				b:lathe(
					{
						v2(0.42, -6),
						v2(0.42, -0.4),
						v2(0.45, -0.3),
						v2(0.45, 0.02),
						v2(0.4, 0.12),
						v2(0.38, high),
						v2(0.24, high + 0.16),
						v2(0, high + 0.2),
					},
					12,
					cf(e, 0, z),
					{
						vary(POST, 0.8),
						vary(POST, 0.8),
						c(190, 160, 126),
						c(190, 160, 126),
						POST,
						POST,
						vary(POST, 1.2),
						vary(POST, 1.2),
					}
				)
			end
		end
		-- the bench, with its back to the reeds
		for _, z in { 2.1, 4.9 } do
			b:box(v3(1.1, 1.3, 0.3), 0.08, cf(-2.75, 0.62, z), POST)
			b:box(v3(0.26, 1.7, 0.3), 0.08, cf(-3.24, 1.9, z) * ang(0, 0, 0.12), POST)
		end
		for i = 0, 1 do
			b:box(v3(0.52, 0.18, 3.8), 0.06, cf(-2.48 - i * 0.58, 1.34, 3.5), vary(BOARD, 1.06 - i * 0.08))
			b:box(
				v3(0.16, 0.44, 3.8),
				0.06,
				cf(-3.22 - i * 0.07, 2 + i * 0.56, 3.5) * ang(0, 0, 0.12),
				vary(BOARD, 1 + i * 0.08)
			)
		end
	end)
	-- the rope on the side without the bench hangs low, so that nobody hides behind it
	s:put("soft", function(b: Mesh.Builder)
		for i = 0, 2 do
			local z0, z1 = 7.4 - i * 6.6, 0.8 - i * 6.6
			b:tube(
				Mesh.curve({
					v3(-3.7, 2.1, z0),
					v3(-3.74, 1.55, (z0 + z1) / 2),
					v3(-3.7, 2.1, z1),
				}, 6),
				0.11,
				7,
				ROPE
			)
			for _, z in { z0, z1 } do
				b:tube(
					Mesh.curve({
						v3(-3.3, 2.1, z),
						v3(-3.7, 2.16, z + 0.42),
						v3(-4.1, 2.1, z),
						v3(-3.7, 2.04, z - 0.42),
						v3(-3.3, 2.1, z),
					}, 4),
					0.1,
					6,
					ROPE
				)
			end
		end
	end)
end

-- a board with four little hooks. The bowl on the first one is Nika's spare
local function hooks(s: Set)
	s:put("wood", function(b: Mesh.Builder)
		for _, z in { -6.2, -2.4 } do
			b:box(v3(0.32, 4.6, 0.32), 0.08, cf(-3.1, 2.1, z), POST)
		end
		b:box(v3(0.24, 0.7, 4.8), 0.08, cf(-3.1, 4, -4.3), BOARD)
	end)
	s:put("soft", function(b: Mesh.Builder)
		for i, col in { c(244, 190, 72), c(120, 156, 206), c(214, 98, 84), c(178, 140, 214) } do
			local z = -2.7 - (i - 1) * 1.06
			b:blob(v3(0.14, 0.34, 0.34), 2, cf(-2.94, 4.02, z), col) -- each in its own color
			b:tube(
				Mesh.curve({ v3(-2.96, 3.8, z), v3(-2.6, 3.66, z), v3(-2.46, 3.9, z) }, 4),
				0.055,
				6,
				c(222, 172, 84)
			)
		end
		-- a towel, because somebody always forgets it
		b:box(v3(0.1, 1.5, 0.8), 0.05, cf(-2.62, 3.1, -5.9) * ang(0, 0, 0.05), c(248, 226, 190))
		b:box(v3(0.12, 0.2, 0.82), 0.04, cf(-2.64, 2.56, -5.9) * ang(0, 0, 0.05), c(214, 98, 84))
	end)
end

local function glassBowl(b: Mesh.Builder)
	b:lathe(
		{ v2(0.3, -0.62), v2(0.5, -0.5), v2(0.62, -0.1), v2(0.56, 0.3), v2(0.38, 0.5), v2(0.34, 0.5) },
		20,
		nil,
		c(206, 232, 240)
	)
end
local function ring(b: Mesh.Builder)
	b:lathe({ v2(0.34, 0.46), v2(0.42, 0.5), v2(0.42, 0.6), v2(0.34, 0.62) }, 20, nil, c(222, 172, 84))
	b:tube(Mesh.curve({ v3(-0.36, 0.56, 0), v3(0, 0.98, 0), v3(0.36, 0.56, 0) }, 5), 0.045, 6, c(222, 172, 84))
end

local function lamp(s: Set)
	local at = v3(3.7, 0, -12.4)
	s:put("wood", function(b: Mesh.Builder)
		b:box(v3(0.44, 9.4, 0.44), 0.1, cf(at + v3(0, 4.6, 0)), POST)
		b:box(v3(2.5, 0.36, 0.36), 0.08, cf(at + v3(-1, 9.2, 0)), POST)
		b:box(v3(0.24, 1.7, 0.24), 0.06, cf(at + v3(-0.62, 8.4, 0)) * ang(0, 0, -0.78), vary(POST, 0.9))
	end)
	s:put("metal", function(b: Mesh.Builder)
		b:tube({ at + v3(-1.9, 9.1, 0), at + v3(-1.9, 8.5, 0) }, 0.06, 6, c(60, 70, 78))
		b:lathe(
			{ v2(0.95, 8.1), v2(0.86, 8.3), v2(0.3, 8.62), v2(0, 8.7) },
			16,
			cf(at + v3(-1.9, 0, 0)),
			c(66, 122, 124)
		)
	end)
	s:put("glow", function(b: Mesh.Builder)
		b:blob(v3(1.15, 1.25, 1.15), 3, cf(at + v3(-1.9, 7.7, 0)), c(255, 214, 132))
	end, nil, { low = 1, high = 1, under = 0 })
	s:lamp(at + v3(-1.9, 7.4, 0), 18, Yard.LIGHT, 0.4)
	table.insert(s.posts, at + v3(-1.9, 7.2, 0))
end

-- a little rowing boat, tied to the dock
local function boat(s: Set)
	s:put("wood", function(b: Mesh.Builder)
		local at = cf(-9.4, Spot.WATER + 0.1, -8) * ang(0, 0.32, 0.03)
		local rings: { { Vector3 } }, cols: { Color3 } = {}, {}
		for i = 0, 10 do
			local t = i / 10
			local w = 1.65
				* math.sqrt(math.max(0.02, 1 - (t * 2 - 1) ^ 4))
				* (if t > 0.5 then 1 - (t - 0.5) * 0.5 else 1)
			local lift = (t * 2 - 1) ^ 2 * 0.55
			local r: { Vector3 } = {}
			-- outside down, inside up
			for k = 0, 8 do
				local a = pi * k / 8
				r[k + 1] = at * v3(-cos(a) * w, lift + 0.95 - sin(a) * 1.35, (t - 0.5) * 8.4)
			end
			for k = 0, 8 do
				local a = pi * (1 - k / 8)
				r[k + 10] = at * v3(-cos(a) * w * 0.86, lift + 0.98 - sin(a) * 1.05, (t - 0.5) * 8)
			end
			rings[i + 1], cols[i + 1] = r, vary(c(206, 98, 78), 0.94 + (i % 2) * 0.08)
		end
		b:loft(rings, cols)
		for _, z in { -1.7, 1.2 } do
			b:box(v3(2.7, 0.16, 0.8), 0.05, at * cf(0, 0.72, z), BOARD)
		end
		b:tube({ at * v3(-2.4, 1.2, -1.4), at * v3(1.5, 0.9, 1.9) }, 0.09, 6, BOARD)
		b:box(v3(0.12, 0.5, 1), 0.04, at * cf(-2.9, 1.24, -1.75) * ang(0, 0.8, 0), BOARD)
	end)
	s:put("soft", function(b: Mesh.Builder)
		b:tube(Mesh.curve({ v3(-8.2, 0.4, -4.2), v3(-6, -0.5, -3.4), v3(-4.1, 0.3, -5.6) }, 6), 0.08, 6, ROPE)
	end)
end

local function reeds(s: Set)
	local list = {}
	for i = 1, 46 do
		local side = if i % 2 == 0 then 1 else -1
		local x = side * (11 + hash(i, 2) * 26)
		local z = 3 - hash(i, 3) * 7 - math.abs(x) * 0.18
		if math.abs(x) > 8 then
			table.insert(list, v3(x, 0, z))
		end
	end
	s:put("leaf", function(b: Mesh.Builder)
		for i, p in list do
			local h = 3.2 + hash(i, 5) * 2.6
			local bend = v3((hash(i, 6) - 0.5) * 1.4, 0, (hash(i, 7) - 0.5) * 0.8)
			local green = c(122, 142, 66):Lerp(c(160, 158, 78), hash(i, 8))
			b:tube(Mesh.curve({ p + v3(0, -2, 0), p + v3(0, h * 0.4, 0), p + bend + v3(0, h, 0) }, 4), function(t)
				return 0.11 - 0.05 * t
			end, 5, green)
			local low = p + v3(0.4, -1.6, 0.2)
			b:tube(
				Mesh.curve({ low, low + v3(0.3, h * 0.4, 0), low + bend * 1.6 + v3(0.5, h * 0.72, 0) }, 4),
				function(t)
					return 0.12 * (1 - t) + 0.02
				end,
				4,
				vary(green, 1.1)
			)
			if i % 3 ~= 0 then
				b:blob(v3(0.42, 1.3, 0.42), 2, cf(p + bend * 0.86 + v3(0, h * 0.94, 0)), c(134, 84, 58))
			end
		end
		-- lily pads, two of them with a flower
		for i, q in
			{ { -14, -12, 2.4 }, { -18, -18, 1.8 }, { 13, -7, 2.2 }, { 17, -12, 1.7 }, { 21, -9, 2.3 }, { -21, -9, 2 } }
		do
			b:blob(
				v3(q[3], 0.14, q[3] * 0.92),
				2,
				cf(q[1], Spot.WATER + 0.06, q[2]),
				vary(c(118, 164, 84), 0.9 + hash(i, 4) * 0.2)
			)
			if i % 3 == 1 then
				for k = 0, 6 do
					b:blob(
						v3(0.34, 0.78, 0.2),
						2,
						cf(q[1], Spot.WATER + 0.36, q[2]) * ang(0, k / 7 * 2 * pi, 0) * cf(0, 0, 0.32) * ang(0.7, 0, 0),
						c(248, 178, 190)
					)
				end
				b:blob(v3(0.36, 0.36, 0.36), 2, cf(q[1], Spot.WATER + 0.42, q[2]), c(250, 214, 110))
			end
		end
	end)
	s:put("stone", function(b: Mesh.Builder)
		for i = 1, 15 do
			local side = if i % 2 == 0 then 1 else -1
			local x = side * (5.6 + hash(i, 11) * 30)
			local k = 1 + hash(i, 12) * 1.7
			b:blob(
				v3(k * 1.5, k, k * 1.2),
				2,
				cf(x, -0.1, 6.6 - math.abs(x) * 0.2 - hash(i, 13)) * ang(0, i, 0),
				vary(c(190, 178, 172), 0.82 + hash(i, 14) * 0.3)
			)
		end
	end)
end

-- the number of their house, painted by hand
local function number(s: Set, at: CFrame)
	s:put("plain", function(b: Mesh.Builder)
		local three = {
			v3(-0.42, 0.42, 0),
			v3(-0.16, 0.46, 0),
			v3(-0.1, 0.24, 0),
			v3(-0.3, 0.06, 0),
			v3(-0.06, -0.12, 0),
			v3(-0.14, -0.38, 0),
			v3(-0.44, -0.36, 0),
		}
		for i, p in three do
			three[i] = at * p
		end
		b:tube(Mesh.curve(three, 4), 0.065, 6, c(255, 246, 226))
		b:tube({ at * v3(0.12, 0.28, 0), at * v3(0.32, 0.46, 0), at * v3(0.32, -0.4, 0) }, 0.065, 6, c(255, 246, 226))
	end)
end

function Spot.carve(s: Set, colour: Color3, _: string)
	local land = Spot.land()
	Yard.ground(s, land, function(x, z): Color3?
		local k = lake(x, z)
		return if k > 0.02 then c(196, 172, 128):Lerp(c(86, 108, 104), k) else nil -- sand, then mud
	end)
	water(s)
	Yard.pavement(s, -46, 44, 5)
	walkway(s)
	hooks(s)
	lamp(s)
	boat(s)
	reeds(s)
	local box = cf(5.4, 0, 8.2)
	Yard.mailbox(s, box, colour)
	number(s, box * cf(0, 3.8, 1.14)) -- on the front of it, not in it
	Yard.post(s, v3(-20, 0, 10))
	Yard.tree(s, v3(30, 0, 3), { col = c(214, 150, 66), tall = 13, wide = 11, seed = 5 })
	Yard.tree(s, v3(-30, 0, 4), { col = c(140, 160, 72), tall = 12, wide = 10, seed = 8 })
	Yard.bush(s, v3(12.4, 0, 8.4), 1.5, nil, c(248, 206, 214), 3)
	Yard.bush(s, v3(-11, 0, 8.6), 1.7, nil, c(255, 236, 200), 4)
	Yard.grass(
		s,
		land,
		{ { -9, 8, 2.4 }, { 16, 7, 3 }, { -24, 7, 3 }, { 24, 8, 3 } },
		6,
		{ c(255, 236, 200), c(196, 170, 228) }
	)
	Yard.hills(s, land, { from = -84, houses = 7, trees = 34, seed = 41 })
end

function Spot.pieces(): { [string]: () -> MeshPart? }
	return {
		Glass = function()
			return Craft.piece("Glass", "glass", glassBowl)
		end,
		Ring = function()
			return Craft.piece("Ring", "metal", ring)
		end,
	}
end

function Spot.live(l: Live.Live)
	-- one bowl hangs here, the other hooks are empty: they are out. It turns a little in the wind
	local hook = cf(-2.44, 3, -2.7)
	local glass = l:hang("Glass", hook, { amp = 0.08 })
	if glass then
		glass.Transparency = 0.55
	end
	l:hang("Ring", hook, { amp = 0.08, phase = 0 })
	l:light(v3(8, -0.2, -20), 22, 0.9, false, c(255, 206, 128))
	-- their mother. Who has her kids beside her in the bowls down there needs none herself
	local f = l:figure("shark", 1, { grown = true, home = "fam_16" })
	l.family = f
	l.parents = if f then { f } else {}
	local up, wave = 0, 0
	local function stand(me: any)
		if f then
			local bob = 0.1 * sin(me.t * 1.5)
			me:stand(f, MOTHER * cf(0, DEEP + (HIGH - DEEP) * up + bob, 0) * ang(0.03 * sin(me.t * 1.1), 0, 0))
		end
	end
	local place = l :: any
	place.hide = function(me: any)
		stand(me)
	end
	place.greet = function(me: any)
		wave = 3
		if f then
			(f :: any):greet(3.2)
		end
		me.waved = f
	end
	table.insert(l.steps, function(me: any, dt: number)
		-- already at the door of the bus she looks out of the water, so nobody wonders whose stop this is
		up += ((if me.here then 1 else 0.55) - up) * (1 - exp(-dt * 2.2))
		wave = math.max(0, wave - dt)
		stand(me)
	end)
	place.edge, place.jump, place.hand = Spot.EDGE, Spot.JUMP, Spot.HAND
	stand(l)
end

return Spot
