--!strict
--!native
--[[ The kid that was left behind waits here (kind "rescue", at Apple Hill). What you remember: an old apple tree has bent down
over the kid, and in one of its branches hang an umbrella and a lantern, as if the tree held them. The kid stands on the
second card spot: 0, 0, 9 in this frame.
To the left stands a house where nobody opened, a year ago (Kit/DarkHouse). It is dark until Lana has hung a lamp on its door. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Bits = require(Places.Kit.Bits)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local DarkHouse = require(Places.Kit.DarkHouse)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set

local BARK, LEAF, APPLE = c(116, 84, 72), c(136, 148, 72), c(200, 62, 50)
local TWIG = v3(-1.2, 9.6, 8.2) -- here hang the umbrella and the lantern

Spot.HOUSE = cf(-19, 0, 0.4) * ang(0, 0.16, 0)
function Spot.land(): (number, number) -> number
	return Yard.land(22, 27, 1)
end

function Spot.tree(s: Set)
	s:put("wood", function(b)
		-- the trunk leans over like somebody who looks after a small one
		local spine = Mesh.curve({
			v3(9.4, -1, 0.6),
			v3(9.2, 3, 0.8),
			v3(10.4, 7.4, 1.4),
			v3(9, 12.4, 2.6),
			v3(5.4, 15.2, 4.4),
			v3(1.4, 14.4, 6.6),
			v3(-1.2, 11.8, 7.9),
			TWIG + v3(-0.1, 0.4, 0),
		}, 5)
		local rings, cols = {}, {}
		local up = Vector3.zAxis
		for i, p in spine do
			local t = (i - 1) / (#spine - 1)
			local d = (spine[math.min(i + 1, #spine)] - spine[math.max(i - 1, 1)]).Unit
			local at = CFrame.lookAt(p, p + d, up)
			up = at.UpVector
			local r = 2.1 * (1 - t) ^ 1.1 + 0.16 + math.exp(-t * 12) * 1.2
			local ring = Mesh.ring(at, r * 2, r * 2, 14)
			for k, q in ring do
				local a = k / 14 * 2 * pi
				ring[k] = p + (q - p) * (1 + sin(a * 4 + t * 9) * 0.1 + noise(a, t * 7) * 0.24)
			end
			rings[i], cols[i] = ring, vary(BARK, 0.9 + noise(t * 9, 1) * 0.26)
		end
		b:loft(rings, cols)
		for i = 0, 6 do
			local a = i / 7 * 2 * pi + 0.4
			local o = v3(cos(a), 0, sin(a) * 0.8)
			b:tube(
				Mesh.curve({
					v3(9.4, 1.4, 0.6) + o * 1.4,
					v3(9.4, 0.3, 0.6) + o * 3,
					v3(9.4, -0.5, 0.6) + o * (4.4 + hash(i, 1)),
				}, 4),
				function(t)
					return 0.7 - t * 0.5
				end,
				7,
				BARK
			)
		end
		for _, q in
			{
				{ v3(9.4, 11.6, 2.4), v3(13, 15, 1), v3(17.4, 16.6, -1), 0.8 },
				{ v3(8, 13.4, 3), v3(9.6, 18, 0), v3(12, 21.4, -3), 0.8 },
				{ v3(5, 15.2, 4.6), v3(3, 19, 2), v3(-1, 21, -1), 0.7 },
				{ v3(2, 14.7, 6.2), v3(-2.6, 16.6, 4.6), v3(-8, 16.8, 3), 0.5 },
			} :: { { any } }
		do
			local r = q[4] :: number
			b:tube(Mesh.curve({ q[1], q[2], q[3] }, 5), function(t)
				return r * (1 - t * 0.75)
			end, 7, BARK)
		end
	end, nil, { low = 0.74, high = 1.03, under = 0.26, grain = 0.2 })
	local b = Craft.new()
	for i, q in
		{
			{ 9, 21, -1, 12 },
			{ 16.6, 18.6, -1, 10 },
			{ 2.6, 21, 1, 11 },
			{ -4.4, 18.4, 3, 9 },
			{ 12, 25, -4, 10 },
			{ 4, 25.4, -3, 10 },
			{ -9.4, 16.6, 3, 6.6 },
			{ 20.6, 16.6, -2, 7 },
			{ 9.6, 17.8, 3.4, 7 },
			{ -2.6, 23.4, -1.6, 8 },
		}
	do
		Craft.rest()
		Yard.clump(
			b,
			v3(q[1], q[2], q[3]),
			v3(q[4], q[4] * 0.68, q[4]) * 1.12,
			LEAF:Lerp(if hash(i, 2) > 0.5 then c(206, 150, 60) else c(110, 138, 72), hash(i, 1) * 0.7),
			150,
			i * 3 + 2,
			1
		)
	end
	b:shade({ low = 0.66, high = 1.1, under = 0.3, grain = 0.08, tint = c(74, 84, 62) })
	s:lay("leaf", b)
	s:put("plain", function(f)
		for i = 1, 30 do
			local a, r = hash(i, 5) * 6.28, 5 + hash(i, 6) * 7
			local p = v3(6 + cos(a) * r * 0.92, 15.4 + hash(i, 7) * 5 - math.abs(cos(a)) * 0.6, 0.6 + sin(a) * r * 0.5)
			f:blob(Vector3.one * 0.85, 1, cf(p), vary(APPLE, 0.86 + hash(i, 8) * 0.24))
		end
		-- and some that have fallen
		for i = 1, 17 do
			local x, z = 2 + hash(i, 1) * 16 - 4, -2 + hash(i, 2) * 8.4
			f:blob(Vector3.one * (0.7 + hash(i, 3) * 0.2), 1, cf(x, 0.32, z), vary(APPLE, 0.8 + hash(i, 4) * 0.3))
		end
		-- a basket full of them
		f:lathe(
			{ v2(1, 0), v2(1.34, 1.2), v2(1.44, 1.24), v2(1.44, 1.4), v2(1.2, 1.4), v2(1.1, 0.9), v2(0, 0.9) },
			16,
			cf(5.4, 0, 4.6),
			c(196, 146, 88)
		)
		for i = 0, 9 do
			f:blob(
				Vector3.one * 0.82,
				1,
				cf(5.4 + cos(i * 2.4) * 0.62, 1.24 + (i % 3) * 0.22, 4.6 + sin(i * 2.4) * 0.62),
				vary(APPLE, 0.9 + hash(i, 9) * 0.2)
			)
		end
	end)
end

function Spot.yard(s: Set)
	local land = Spot.land()
	Yard.ground(s, land, function(x, z)
		return if (v2(x, z * 1.2) - v2(0, 9)).Magnitude < 4.4 then c(172, 146, 108) else nil
	end)
	Yard.pavement(s, -46, 44, 4.2, c(196, 180, 164))
	-- the wall of the orchard, with a gap where the gate stands open
	s:put("stone", function(b)
		for i = 0, 62 do
			for j = 0, 2 do
				local x = -46 + (i + (j % 2) * 0.5) * 1.46
				if x > -12.6 and x < -6.4 then
					continue
				end
				b:blob(
					v3(1.8, 0.98, 1.4),
					1,
					cf(x, 0.38 + j * 0.74 + land(x, -7), -7 + sin(i * 0.5) * 0.14),
					vary(c(172, 156, 150), 0.76 + hash(i, j) * 0.36),
					Mesh.rough(0.12, 2, i + j)
				)
			end
		end
	end)
	s:put("wood", function(b)
		-- the gate, one hinge is broken
		local at = cf(-6.4, 0, -7) * ang(0, 0.9, -0.05)
		for i = 0, 5 do
			b:box(
				v3(0.4, 3.6 - math.abs(i - 2.5) * -0.16, 0.2),
				0.05,
				at * cf(-0.4 - i * 1, 1.9, 0),
				vary(c(206, 190, 166), 0.86 + hash(i, 2) * 0.2)
			)
		end
		for _, y in { 0.9, 3 } do
			b:box(v3(5.8, 0.4, 0.24), 0.05, at * cf(-2.9, y, -0.16), c(196, 178, 152))
		end
		b:box(v3(5.9, 0.36, 0.22), 0.05, at * cf(-2.9, 1.95, -0.16) * ang(0, 0, 0.36), c(186, 168, 146))
		for _, x in { -12.8, -6.2 } do
			b:box(v3(0.9, 4.6, 0.9), 0.14, cf(x, 2.1, -7), c(150, 116, 92))
			b:lathe({ v2(0.75, 0), v2(0.55, 0.3), v2(0, 0.7) }, 8, cf(x, 4.4, -7), c(170, 130, 100))
		end
		-- a ladder in the tree
		local l = CFrame.lookAt(v3(16.6, 0, 5), v3(13.6, 14.6, 0)) * ang(-pi / 2, 0, 0)
		for _, e in { -0.9, 0.9 } do
			b:box(v3(0.24, 15.4, 0.34), 0.05, l * cf(e, 7.4, 0), c(206, 160, 104))
		end
		for i = 0, 9 do
			b:box(v3(1.9, 0.2, 0.26), 0.04, l * cf(0, 1 + i * 1.44, 0), c(190, 142, 92))
		end
		-- a log to sit on
		b:tube({ v3(-6.6, 0.8, 4.4), v3(-2.8, 0.75, 5) }, 0.85, 11, vary(BARK, 1.1))
	end)
	s:put("plain", function(b)
		-- a school bag and a small friend who sits on the log, too
		local at = cf(-3.6, 1.6, 4.9) * ang(0, 0.2, 0)
		b:blob(v3(1, 1.1, 0.9), 2, at * cf(0, 0.45, 0), c(206, 156, 104))
		b:blob(v3(0.86, 0.8, 0.8), 2, at * cf(0, 1.3, 0.06), c(206, 156, 104))
		for _, e in { -1, 1 } do
			b:blob(v3(0.32, 0.32, 0.2), 1, at * cf(e * 0.34, 1.66, 0), c(190, 138, 92))
			b:blob(v3(0.36, 0.36, 0.7), 1, at * cf(e * 0.3, 0.16, 0.5), c(206, 156, 104))
			b:blob(Vector3.one * 0.1, 1, at * cf(e * 0.16, 1.4, 0.46), c(40, 30, 34))
		end
		b:box(v3(1.7, 1.8, 0.9), 0.28, cf(3, 0.95, 6.8) * ang(-0.16, 0.5, 0), c(78, 132, 140))
		b:box(v3(1.6, 0.9, 0.3), 0.14, cf(3.2, 1.36, 7.24) * ang(-0.16, 0.5, 0), c(222, 164, 62))
	end)
	Yard.grass(
		s,
		land,
		{ { -8, 2, 3 }, { 14, 4.4, 3 }, { 22, 2, 4 }, { -18, 2, 4 }, { -28, 4, 4 }, { 33, 4, 4 }, { 3, -3, 3 } },
		6,
		{
			c(250, 240, 214),
			c(222, 150, 120),
		}
	)
	-- the orchard: rows of apple trees up the hill, a scarecrow of nobody we know
	for r = 0, 3 do
		for i = -2, 2 do
			local x, z = i * 17 + (r % 2) * 8 - 3, -22 - r * 15
			Yard.tree(s, v3(x, land(x, z) - 0.4, z), {
				tall = 9.5 + hash(i, r) * 2.4,
				wide = 9.5,
				col = if (i + r) % 3 == 0 then c(200, 132, 58) else c(136, 146, 70),
				seed = i * 5 + r * 11 + 40,
				leaves = 40,
				fruit = if r == 0 then APPLE else nil,
			})
		end
	end
	Yard.hills(s, land, { from = -86, houses = 4, trees = 30, seed = 19 })
end

function Spot.carve(s: Set, _: Color3, _: string)
	Spot.tree(s)
	Spot.yard(s)
	DarkHouse.put(s, Spot.HOUSE)
end

-- the umbrella that hangs in the tree: the hook of its handle is over the twig
function Spot.pieces(_: Color3, _: string): { [string]: () -> MeshPart? }
	return {
		Umbrella = function()
			return Craft.piece("Umbrella", "soft", function(b)
				-- opened, tied to the twig by its tip
				local n = 8
				for g = 0, n - 1 do
					local col = if g % 2 == 0 then c(210, 84, 66) else c(238, 214, 170)
					for skin = 0, 1 do
						local ids: { { number } } = {}
						for j = 0, 5 do
							ids[j] = {}
							for i = 0, 3 do
								local f = i / 3
								local a = (g + f) / n * 2 * pi
								local r = math.max(j / 5, 0.03)
								local mid = 1 - 4 * (f - 0.5) ^ 2
								local w = 3.5 * r * (1 - mid * 0.08 * r)
								ids[j][i] = b:vert(
									v3(sin(a) * w, -0.7 - 1.5 * r ^ 2 - mid * 0.18 * r - skin * 0.05, cos(a) * w),
									vary(col, (if skin == 0 then 1 else 0.8) * (0.94 + hash(g, j) * 0.1))
								)
							end
						end
						for j = 0, 4 do
							for i = 0, 2 do
								Carve.face(
									b,
									ids[j][i],
									ids[j][i + 1],
									ids[j + 1][i + 1],
									ids[j + 1][i],
									v3(0, if skin == 0 then 1 else -1, 0)
								)
							end
						end
					end
				end
				b:tube({ v3(0, 0, 0), v3(0, -5, 0) }, 0.07, 5, c(120, 84, 66))
				local hook = {}
				for i = 0, 8 do
					local a = i / 8 * pi
					hook[i + 1] = v3(0.32 - cos(a) * 0.32, -5 - sin(a) * 0.36, 0)
				end
				b:tube(hook, 0.11, 6, c(178, 74, 58))
			end)
		end,
		Lantern = Bits.lanternOf(1.1, c(255, 206, 128)),
		Iron = function()
			return Craft.piece("DoorIron", "soft", DarkHouse.iron)
		end,
		Flame = function()
			return Craft.piece("DoorFlame", "glow", DarkHouse.flame)
		end,
	}
end

function Spot.live(l: Live.Live)
	local hang = cf(TWIG + v3(-0.1, 1, 0)) * ang(0.14, 0.3, 0.1)
	l:hang("Umbrella", hang, { amp = 0.05, speed = 1.1 })
	l:hang("Lantern", cf(TWIG + v3(2.7, 2.7, -0.4)), { amp = 0.14 })
	l:light(TWIG + v3(2.7, 0.2, 0.2), 22, 1.6, true)
	l:light(v3(-1, 3.4, 11), 12, 0.35)
	l.inside = (Live.FRAME * cf(-9.6, 0, -10)).Position
	-- the lamp on the dark door. client/Stories calls it when she hangs it there
	local place = l :: any
	function place.lightUp(me: any)
		if me.lit then
			return
		end
		me.lit = true
		local hook = Spot.HOUSE * cf(DarkHouse.HOOK)
		me:hang("Iron", hook, { amp = 0.07, speed = 1.2, phase = 1 })
		me:hang("Flame", hook, { amp = 0.07, speed = 1.2, phase = 1 })
		me:light((hook * cf(0, -1.2, 0.7)).Position, 26, 1.8, true)
	end
	local town: any = l.plan and (l.plan :: any).town
	if town and town.lamp then
		place:lightUp()
	end
end

return Spot
