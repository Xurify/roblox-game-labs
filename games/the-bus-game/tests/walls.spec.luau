-- Walls: what stops you is where you see it, and the ways that have to stay free stay free. And: who opens the door
local Plain = require("./plain")
local Plan = require("../src/shared/Sim/Plan")
local Stations = require("../src/shared/Sim/Stations")
local Town = require("../src/shared/Town")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Walls = require("../src/shared/Sim/Walls")

local function p(x, y, z)
	return { X = x, Y = y, Z = z }
end
-- a wall of two triangles along x, from the height y0 to y1
local function wall(z, y0, y1)
	return { p(-10, y0, z), p(10, y0, z), p(10, y1, z), p(-10, y1, z) }, { 1, 2, 3, 1, 3, 4 }
end
local function floor()
	return Walls.new({ -10, -10, 10, 10 })
end
return function(t)
	t.test("a wall stops, a kerb and a sign high up do not", function()
		local g = floor()
		local a, f = wall(0, 0, 8)
		g:mark(a, f, 1, 5)
		t.ok(not g:reach(0, -6, 0, 6, 1), "walked through the wall")
		for _, h in { { 0, 0.5 }, { 6, 9 } } do
			local low = floor()
			local b, k = wall(0, h[1], h[2])
			low:mark(b, k, 1, 5)
			t.ok(low:reach(0, -6, 0, 6, 1), "stopped by something between " .. h[1] .. " and " .. h[2])
		end
	end)
	t.test("a way that has to be free goes through whatever stands there", function()
		local g = floor()
		local a, f = wall(0, 0, 8)
		g:mark(a, f, 1, 5)
		g:way(3, -6, 3, 6, 1.75)
		t.ok(g:reach(3, -6, 3, 6, 1), "the way is shut")
	end)
	t.test("the boxes cover every square that is shut, and only those", function()
		local g = floor()
		g:block(-6, -6, -2, 4)
		g:block(1, 1, 5, 2)
		g:block(-4, 0, -3, 1, false)
		local size, shut = 0, 0
		for _, r in g:boxes() do
			size += (r[3] - r[1]) * (r[4] - r[2])
		end
		for _, on in g.on do
			shut += if on then 0.25 else 0
		end
		t.eq(size, shut)
		t.eq(shut, 40 - 1 + 4)
	end)
	t.test("grown-ups are what their kids are", function()
		for trip = 1, 10 do
			for seed = 1, 20 do
				local plan = Plan.make({ seed = seed, trip = trip, players = 2, parts = {} })
				for _, leg in plan.legs do
					local stop = leg.stop
					local home = stop.home or (stop.kind == "lantern" and "lantern")
					if home then
						local kinds = Town.familyAt(home, plan, stop)
						t.ok(#kinds > 0, "nobody opens")
						for _, l in plan.legs do
							if l == leg then
								break
							end
							for _, w in l.stop.waiting do
								if w.rider.home == home then
									t.ok(
										table.find(kinds, w.rider.kind) ~= nil,
										home .. " has no grown-up " .. w.rider.kind
									)
								end
							end
						end
					end
				end
			end
		end
	end)
	t.test("the road knows every petrol station of the trip", function()
		local some = 0
		for seed = 1, 20 do
			for trip = 1, 12 do
				local plan, secret = Plan.make({ seed = seed * 13, trip = trip, players = 1, parts = {} })
				local crew = { { user = 1, animal = "bear", stripe = 1, at = vector.create(0, 1, 0) } }
				local real = Trip.new(plan, secret, crew, { bus = Plain.BusPlan, now = 0, seed = 5 }).stations
				local road = Stations.of(plan, Tune)
				for i in plan.legs do
					-- the visitor of trip 10 takes one away: the ground is free there, that harms nobody
					t.ok(real[i] == nil or real[i] == road[i], "leg " .. i .. " of trip " .. trip)
					some += if road[i] then 1 else 0
				end
			end
		end
		t.ok(some > 0, "no station at all")
	end)
end
