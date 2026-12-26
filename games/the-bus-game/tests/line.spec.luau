-- The line in front of the school: where the kids wait, that nothing stands in their way, and that they move up
local Plain = require("./plain")
local Plan = require("../src/shared/Sim/Plan")
local Trip = require("../src/shared/Sim/Trip")
local carved = require("./carved")
local P = Plain.BusPlan

local MOST = 14 -- so many wait there at most
local STEPS = 51.2 -- here the steps of the school begin (Spots/School, STAIRS)
local function school(n)
	return { kind = "school", waiting = table.create(n, {}) }
end
-- from the world into the frame of a place (Places/Kit/Live, FRAME)
local function inYard(p)
	return p.Z + 16, 28 - p.X
end
local function apart(a, b)
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end
local function atSchool()
	for seed = 1, 50 do
		local plan, secret = Plan.make({ seed = seed, trip = 1, players = 1, parts = {} })
		local stop = plan.legs[1].stop
		if stop.kind == "school" and #stop.waiting >= 5 then
			local crew = { { user = 1, animal = "bear", stripe = 1, at = vector.create(0, 0, -4), inside = true } }
			local trip = Trip.new(plan, secret, crew, { bus = P, now = 0, seed = 5, parts = {}, small = {} })
			trip.wantAt = math.huge
			trip:wheel(1)
			local log = {}
			local function pass(seconds)
				for _ = 1, math.ceil(seconds * 10) do
					for _, e in trip:step(0.1) do
						table.insert(log, e)
					end
				end
			end
			pass(2)
			trip.dist = trip:length() - 2
			pass(4)
			assert(trip.phase == "stop", "not at the school but " .. trip.phase)
			return trip, stop, pass, log
		end
	end
	error("no school with five kids")
end

return function(t)
	t.test("the line has room for everybody who ever waits at the school", function()
		local most = 0
		for trip = 1, 40 do
			for seed = 1, 10 do
				local plan = Plan.make({
					seed = seed * 7,
					trip = trip,
					players = 4,
					parts = { seats = true, floor2 = true },
				})
				for _, leg in plan.legs do
					most = math.max(most, if leg.stop.kind == "school" then #leg.stop.waiting else 0)
				end
			end
		end
		t.ok(most > 8 and most <= MOST, "up to " .. most .. " kids wait")
	end)
	t.test("they stand on the path, one behind the other, apart from each other and before the steps", function()
		for n = 1, MOST do
			local stop = school(n)
			for i = 1, n do
				local at = P.linePlace(stop, i)
				t.eq(at.Y, P.GROUND)
				t.ok(math.abs(at.Z + 16) <= 1.5, "beside the path")
				t.ok(at.X >= P.STEP_OUT.Position.X + P.CLEAR, "too close to the door")
				t.ok(at.X < STEPS - 1.5, "on the steps")
				if i > 1 then
					local before = P.linePlace(stop, i - 1)
					t.ok(at.X - before.X > 2, "not behind the other")
					t.ok(apart(at, before) > 2.3, n .. " kids: " .. i .. " stands in the one before it")
					t.ok(n > 9 or math.abs(at.X - before.X - 3.2) < 0.01, "3.2 studs with up to nine")
				end
			end
		end
	end)
	t.test("the first three hold their cards at the head of the line, the rest stand right behind them", function()
		local stop = school(8)
		for spot = 1, 3 do
			t.eq(P.cardSpot(stop, spot), P.linePlace(stop, spot))
		end
		for i = 1, 5 do
			t.eq(P.queueSpot(stop, 3, i), P.linePlace(stop, 3 + i))
		end
		-- the other stops stay as they are
		local other = { kind = "shelter", waiting = { {}, {} } }
		t.eq(P.cardSpot(other, 1), P.CARD_SPOTS[1])
		t.eq(P.queueSpot(other, 3, 2), P.LINE_FROM + vector.create(P.LINE_GAP, 0, 0))
		t.eq(P.lineBack(other, P.CARD_SPOTS[1]), nil)
	end)
	t.test("who is let on or stopped leaves no gap: the others move up in their order", function()
		for _, what in { "wave", "stop" } do
			for from = 1, 3 do
				local trip, stop, pass, log = atSchool()
				local ids = {}
				for spot = 1, 3 do
					ids[spot] = trip.spots[spot].w.rider.id
					t.eq(ids[spot], stop.waiting[spot].rider.id)
				end
				trip:place(1, P.STEP_OUT.Position)
				trip:act(1, "use", what .. ":" .. ids[from])
				t.eq(trip.riders[ids[from]] ~= nil, what == "wave", "let on or not")
				local gone = table.remove(ids, from)
				t.eq(trip.spots[1].w.rider.id, ids[1], what .. " " .. from)
				t.eq(trip.spots[2].w.rider.id, ids[2], what .. " " .. from)
				t.eq(trip.spots[3], nil)
				table.clear(log)
				pass(1.2)
				local cards
				for _, e in log do
					cards = if e[1] == "cards" then e[2] else cards
				end
				t.ok(cards ~= nil and #cards.spots == 3, "the next one shows its card")
				t.eq(trip.spots[3].w.rider.id, stop.waiting[4].rider.id)
				for _, c in cards.spots do
					t.ok(c.id ~= gone, "it is still there")
				end
			end
		end
	end)
	t.test(
		"nothing in the yard is in the way: the places, the path, the way back and the way past the others",
		function()
			local yard = carved("School")
			local g = yard.walls
			local solid = 0
			for _ in g.on do
				solid += 1
			end
			t.ok(solid > 500, "the oak, the lamps and the fences are solid")
			local function free(p, r)
				local x, z = inYard(p)
				local s = 0.5
				for dx = -r, r, s do
					for dz = -r, r, s do
						local i, j = (x + dx - g.x0) // s, (z + dz - g.z0) // s
						if dx * dx + dz * dz <= r * r and g.on[j * g.w + i] then
							return false
						end
					end
				end
				return true
			end
			local function walk(from, points, what)
				for _, to in points do
					for k = 0, 40 do
						t.ok(free(from + (to - from) * (k / 40), 1), what)
					end
					from = to
				end
			end
			for x = 13.5, STEPS - 0.5, 0.5 do
				for z = -23, -9, 0.5 do
					t.ok(free(vector.create(x, -1.5, z), 0.25), "something stands in the opening, " .. x .. " " .. z)
				end
			end
			for _, n in { 3, 8, MOST } do
				local stop = school(n)
				for i = 1, n do
					local at = P.linePlace(stop, i)
					t.ok(free(at, 1.5), "place " .. i .. " of " .. n)
					walk(at, P.lineBack(stop, at), "the way back from place " .. i)
					if i <= 3 then
						local on = P.lineOn(stop, at)
						t.eq(#on > 0, i > 1, "only the first one walks straight on")
						table.insert(on, P.STEP_OUT.Position)
						walk(at, on, "the way to the bus from place " .. i)
					end
				end
			end
			-- a player gets from the door of the bus to the door of the school, and no further
			local ax, az = inYard(P.STEP_OUT.Position)
			local before, after = yard.spot.back + 7.5, yard.spot.back + 3
			t.ok(g:reach(ax, az, 0, before, 1), "the way to the door of the school is shut")
			yard.spot.shut(g)
			t.ok(g:reach(ax, az, 0, before, 1), "the door is shut too early")
			t.ok(not g:reach(ax, az, 0, after, 1), "walked into the hall")
		end
	)
end
