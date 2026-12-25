--!strict
-- A crew that needs long for its first way out of the storm gets easier ones on trips 1 to 5; a quick crew gets nothing
local Plain = require("./plain")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune") :: any
local P = Plain.BusPlan

-- caught on this trip, and out again after so many seconds. Returns what the storm asked for and the lead afterwards
local function out(trip: any, seconds: number): (number, number)
	trip.lead = -5
	trip:step(0.05)
	assert(trip.phase == "caught", trip.phase)
	local need = trip.need
	for _ = 1, seconds / 0.05 do
		trip.done = 0
		trip:step(0.05)
	end
	trip.done = need
	trip:step(0.05)
	assert(trip.phase ~= "caught", "still caught")
	return need, trip.lead
end
local function road(number: number, env: any?): any
	local plan, secret = Plain.Sample.plan()
	plan.trip = number
	local crew = { { user = 1, animal = "bear", stripe = 1, at = vector.create(0, 0, -4), inside = true } }
	local with = { bus = P, now = 0, seed = 7, parts = {}, small = {} } :: any
	for k, v in env or {} do
		with[k] = v
	end
	local trip: any = Trip.new(plan, secret, crew, with)
	trip.wantAt = math.huge
	trip:wheel(1)
	for _ = 1, 60 do
		trip:step(0.05)
	end
	assert(trip.phase == "road", trip.phase)
	return trip
end

return function(t: any)
	t.test("slow the first time: more lead at once, and the next ways out ask for less", function()
		local trip = road(4)
		local first, lead = out(trip, Tune.LEARNS + 3)
		t.eq(first, Tune.JOBS[1][1])
		t.near(lead, Tune.FREE_LEARNS, 2)
		local second = out(trip, 5)
		t.eq(second, Tune.JOBS_LEARNS[1][2])
		t.ok(second < Tune.JOBS[1][2], "it is not less")
		-- the next trip knows it, the next stage does not
		t.eq(out(road(5, { caught = 2, learns = trip.learns }), 5), Tune.JOBS_LEARNS[1][3])
		t.eq(out(road(6, { caught = 2, learns = trip.learns }), 5), Tune.JOBS[1][3])
	end)
	t.test("quick the first time: nothing changes, also when a later one takes long", function()
		local trip = road(4)
		local _, lead = out(trip, Tune.LEARNS - 10)
		t.near(lead, Tune.FREE, 2)
		t.eq(out(trip, Tune.LEARNS + 3), Tune.JOBS[1][2])
		t.eq(out(trip, 5), Tune.JOBS[1][3])
	end)
	t.test("on the trip of the second bus one storm is enough", function()
		local _, lead = out(road(20), 5)
		t.near(lead, Tune.FREE_LAST, 2)
		t.ok(lead > Tune.FREE + 20)
	end)
end
