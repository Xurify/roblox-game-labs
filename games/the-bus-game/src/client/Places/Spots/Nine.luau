--!strict
--!native
--[[ Bus nine has broken down here (a rescue stop with `nine`, trips 35, 55 and so on). It is the second bus of trip 20, washed and in
service again. A flap in its side is open and steams, tools lie in the grass, and its kids walk over to us: they wait at the usual spots. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Craft = require(Places.Kit.Craft)
local Live = require(Places.Kit.Live)
local Wreck = require(script.Parent.Wreck)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi = math.pi
type Set = Craft.Set

local WOOD, TIN, CORAL, TEAL, DARK = c(178, 126, 84), c(170, 176, 184), c(214, 92, 72), c(64, 112, 118), c(58, 52, 62)
-- where it stands: beside the street behind the kids, its door to us. In the frame of the place
local AT = Live.FRAME:Inverse() * cf(43.4, -1.5, -20.5)
local SIDE = -7.24
local FLAP = v3(SIDE, 3.7, 4.2) -- on the bus, low on the side we see

function Spot.carve(s: Set, _: Color3, _: string)
	local land = Yard.land(20, 41, 0.6)
	Yard.ground(s, land, function(x: number, z: number): Color3
		-- two tracks where it rolled off the street
		local track = math.min(math.abs(x + 9.6), math.abs(x - 10.4)) < 1.3 and z > -24
		return if track then c(146, 122, 92) else c(150, 164, 104)
	end)
	s:put("wood", function(b)
		-- a box of tools and a plank under it
		local at = cf(10.4, 0, 1.2) * ang(0, 0.3, 0)
		b:box(v3(2.8, 1.1, 1.5), 0.12, at * cf(0, 0.55, 0), CORAL)
		b:tube({ at * v3(-1, 1.1, 0), at * v3(-0.9, 1.8, 0), at * v3(0.9, 1.8, 0), at * v3(1, 1.1, 0) }, 0.1, 6, WOOD)
		b:box(v3(0.4, 0.14, 2.6), 0.05, cf(7.4, 0.1, 2.2) * ang(0, 0.7, 0), TIN)
		b:lathe(
			{ v2(0.46, -0.1), v2(0.46, 0.1), v2(0.2, 0.1), v2(0.2, -0.1), v2(0.46, -0.1) },
			6,
			cf(6.6, 0.12, 1.2),
			TIN
		)
		-- a warning triangle on its foot, at the edge of the street
		local sign = cf(-15, 0, 9) * ang(0, -0.5, 0)
		for i = 0, 2 do
			local a, d = pi / 2 + i * 2 * pi / 3, pi / 2 + (i + 1) * 2 * pi / 3
			b:tube({
				sign * v3(math.cos(a) * 1.3, 1.5 + math.sin(a) * 1.3, 0),
				sign * v3(math.cos(d) * 1.3, 1.5 + math.sin(d) * 1.3, 0),
			}, 0.17, 6, CORAL)
		end
		b:tube({ sign * v3(-1, 0.1, -0.5), sign * v3(1, 0.1, 0.5) }, 0.12, 6, DARK)
	end)
	Yard.grass(
		s,
		land,
		{ { -22, 3, 4 }, { 22, 3, 4 }, { 30, -4, 4 }, { -31, -3, 4 }, { 16, 6, 3 } },
		6,
		{ c(250, 244, 220), c(240, 200, 120) }
	)
	Yard.hills(s, land, { from = -70, houses = 3, trees = 26, seed = 53 })
end

function Spot.pieces(_: Color3, _: string): { [string]: () -> MeshPart? }
	local list = Wreck.washed()
	list.Flap = function()
		return Craft.piece("Flap", "soft", function(b)
			local hole = cf(FLAP)
			b:box(v3(0.12, 2.6, 4.4), 0.05, hole * cf(-0.02, 0, 0), DARK)
			-- the lid stands up on its hinge, on a stick
			local lid = hole * cf(0, 1.4, 0) * ang(0, 0, -1.15)
			b:box(v3(0.2, 2.7, 4.6), 0.08, lid * cf(-0.1, -1.35, 0), TEAL)
			b:tube({ hole * v3(-0.1, -1, 1.7), lid * v3(-0.2, -2.3, 1.7) }, 0.07, 6, WOOD)
			-- what is behind it: a hose, a belt, two round things
			b:lathe(
				{ v2(0, 0), v2(0.7, 0.04), v2(0.7, 0.24), v2(0, 0.3) },
				18,
				hole * cf(-0.05, 0.1, -1.1) * ang(0, 0, pi / 2),
				TIN
			)
			b:lathe(
				{ v2(0, 0), v2(0.46, 0.04), v2(0.46, 0.24), v2(0, 0.3) },
				18,
				hole * cf(-0.05, -0.4, 0.5) * ang(0, 0, pi / 2),
				CORAL
			)
			b:tube(
				Mesh.curve({ hole * v3(-0.1, 0.8, 1.7), hole * v3(-0.4, 0.2, 1.3), hole * v3(-0.3, -0.7, 1.5) }, 5),
				0.13,
				7,
				c(210, 170, 90)
			)
		end, { low = 0.86, high = 1.05, under = 0.15, grain = 0.03 })
	end
	return list
end

function Spot.live(l: Live.Live)
	for _, name in { "Body", "Trim", "Frames", "Flap" } do
		l:set(name, AT)
	end
	local panes = l:set("Panes", AT)
	if panes then
		panes.Color = c(190, 176, 150)
	end
	for _, e in { -1, 1 } do
		l:set("Lamp", AT * cf(e * 4.8, 4.6, -18.3))
		local bulb = l:set("Bulb", AT * cf(e * 4.8, 4.6, -18.3))
		if bulb then
			bulb.Color = c(150, 138, 110)
		end
		for _, z in { -9.6, 10.4 } do
			l:set("Wheel", AT * cf(e * 7.1, 2.2, z))
		end
	end
	l:light((AT * cf(SIDE - 6, 8, -4)).Position, 24, 0.7)
	l:light((AT * cf(SIDE - 6, 7, 9)).Position, 20, 0.6)
	l:smoke((AT * cf(FLAP + v3(-0.6, 1.4, 0))).Position, 1.1)
	l.inside = (Live.FRAME * AT).Position
end

return Spot
