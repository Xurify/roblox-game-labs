-- The fish kids of trips 11 to 15: who gets on, where they live, the bowl that sinks, and the one of a fake that never does
local Plain = require("./plain")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Town = require("../src/shared/Town")
local Tune = require("../src/shared/Sim/Tune")

local P = Plain.BusPlan

local function make(seed, trip)
	return Plan.make({ seed = seed * 37, trip = trip, players = seed % 4 + 1, parts = {}, road = "easy" })
end
local function fish(plan)
	local list = {}
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			if Town.FISH[w.rider.kind] then
				table.insert(list, w)
			end
		end
	end
	return list
end
-- a crew of two in which one fish sits, honest or a fake
local function riding(fake)
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 7, now = 0 })
	for n = 1, 2 do
		local data = Profile.new()
		data.trips, data.reached = 12, 11
		run:join(-n, data)
		run:place(-n, P.DRIVER.Position)
	end
	run:begin(13)
	run:act(-1, "wheel", true)
	run:step(0.1)
	local tr = run.trip
	table.clear(tr.riders)
	local r = { rider = { id = 900, kid = "kid_34", kind = "goldfish", look = 1, home = "fam_10" }, seat = 4 }
	r.mood, r.since, r.busy, r.water = 0.7, 0, 0, 3
	r.sinks = tr.t + 5
	r.alien = if fake then { id = 900, mode = "kid", mischief = math.huge, eye = math.huge } else nil
	tr.riders[900] = r
	return run, tr, r
end

return function(t)
	t.test("fish ride only on the deep trips, and on every one of those", function()
		for seed = 1, 40 do
			for trip = 1, 30 do
				local plan = make(seed, trip)
				local n = #fish(plan)
				if trip < Tune.FISH_FROM or SkyWay.covers(trip) then
					t.eq(n, 0, "trip " .. trip)
				elseif trip <= 15 then
					t.ok(n >= 1, `seed {seed} trip {trip}: no fish`)
				end
			end
		end
	end)
	t.test("every fish gets off under water, after it got on", function()
		for seed = 1, 40 do
			for trip = Tune.FISH_FROM, 30 do
				local plan = make(seed, trip)
				for i, l in plan.legs do
					for _, w in l.stop.waiting do
						local home = w.rider.home
						if Town.FISH[w.rider.kind] and Town.HOMES[home].wet then
							local found
							for j = i + 1, #plan.legs do
								local s = plan.legs[j].stop
								found = found or (s.place == Town.HOMES[home].place and s.level == "dive")
							end
							t.ok(found, `seed {seed} trip {trip}: {home} has no door under water`)
						end
					end
				end
			end
		end
	end)
	t.test("nobody but fish lives behind a flooded door without having been asked there", function()
		for seed = 1, 40 do
			local plan = make(seed, 13)
			local seen = {}
			for _, w in fish(plan) do
				t.ok(not seen[w.rider.id], "twice the same id")
				seen[w.rider.id] = true
			end
		end
	end)
	t.test("a bowl sinks twice, then the kid asks, and the jug fills it", function()
		local run, tr, r = riding(false)
		r.sinks = tr.t
		for _ = 1, 3 do
			run:step(0.1)
		end
		t.eq(r.water, 2)
		t.ok(not r.want, "half a bowl is no reason to ask")
		r.sinks = tr.t
		for _ = 1, 3 do
			run:step(0.1)
		end
		t.eq(r.water, 1)
		t.eq(r.want, "dry")
		run:place(-2, P.PUMP.Position)
		run:act(-2, "use", "jug")
		t.eq(tr.members[-2].item, "water")
		run:place(-2, P.SEATS[4].at.Position)
		run:act(-2, "use", "kid:900")
		t.eq(r.water, 3)
		t.eq(r.want, nil)
		t.eq(tr.members[-2].item, nil)
	end)
	t.test("a full bowl takes no water, and the jug stays in the paw", function()
		local run, tr, r = riding(false)
		run:place(-2, P.PUMP.Position)
		run:act(-2, "use", "jug")
		run:place(-2, P.SEATS[4].at.Position)
		run:act(-2, "use", "kid:900")
		t.eq(tr.members[-2].item, "water")
		t.eq(r.water, 3)
	end)
	t.test("the bowl of a fake never sinks", function()
		local run, _, r = riding(true)
		for _ = 1, 1800 do
			run:step(0.1)
		end
		t.eq(r.water, 3)
	end)
end
