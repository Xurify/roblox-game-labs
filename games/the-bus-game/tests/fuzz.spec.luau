-- Friends come and go at any second, somebody presses everything at once, nobody drives: the trip always goes on, nothing is lost
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Profile = require("../src/shared/Sim/Profile")
local Rng = require("../src/shared/Sim/Rng")
local Run = require("../src/shared/Sim/Run")
local BusPlan = Plain.BusPlan

local function blankets(trip)
	local k = trip.rack
	if not k then
		return nil
	end
	local n = k.dry + #k.hang + #k.damp
	for _, r in trip.riders do
		n += if r.blanket and not r.copied then 1 else 0
	end
	for _, m in trip.members do
		n += if m.item == "blanket" or m.item == "wet" then 1 else 0
	end
	return n - k.most -- without what the kid in the costume has taken
end
-- every kid of the plan that got on is somewhere, once
local function kids(t, trip)
	local seen = {}
	for id, r in trip.riders do
		t.ok(not seen[id], "sits twice")
		seen[id] = true
		t.ok(r.seat >= 1 and r.seat <= #BusPlan.SEATS)
	end
	for _, h in trip.home do
		t.ok(not seen[h.id], "at home and on board")
		seen[h.id] = true
	end
	local seats = {}
	for _, r in trip.riders do
		t.ok(not seats[r.seat], "two on one seat")
		seats[r.seat] = true
	end
end
local JOBS = {
	"blanket",
	"mop",
	"broom",
	"rag",
	"rack",
	"box",
	"switch",
	"horn",
	"bell",
	"drink",
	"sing",
	"lever",
	"fire",
	"work:1",
	"work:2",
	"medicine",
}
local function job(rng, trip)
	local k = rng:int(1, 12)
	local any = rng:int(1, 30)
	if k == 1 then
		return "kid:" .. any
	elseif k == 2 then
		return ({ "grab:", "check:", "leave:" })[rng:int(1, 3)] .. any
	elseif k == 3 then
		return "damp:" .. rng:int(1, 14) + (if rng:chance(0.3) then 100 else 0)
	elseif k == 4 then
		return "window:" .. rng:int(0, 12)
	elseif k == 5 then
		return "curtain:" .. rng:int(1, 10)
	elseif k == 6 then
		return "mug:" .. rng:int(1, 3)
	elseif k == 7 then
		return "stop:" .. any
	elseif k == 8 then
		return "up:" .. rng:int(1, 4)
	elseif k == 9 then
		return "lamp:" .. rng:int(1, 10)
	elseif k == 10 then
		local th = trip.things[rng:int(1, #trip.things)]
		return "ext:" .. th.id
	end
	return JOBS[rng:int(1, #JOBS)]
end

return function(t)
	t.test(
		"coming, going and pressing everything at any second: nothing breaks, no kid and no blanket gets lost",
		function()
			for seed = 1, 24 do
				local rng = Rng.new(seed * 991)
				local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = seed, now = 0 })
				local data = {}
				for u = 1, 4 do
					data[u] = Profile.new()
					data[u].trips = seed % 2
				end
				run:join(1, data[1])
				run.number = (seed - 1) % 5 + 1
				run:prepare()
				local most, had = nil, nil
				for i = 1, 3600 do
					if rng:chance(0.004) then
						local u = rng:int(1, 4)
						if Run.one(run, u) then
							run:leave(u)
						else
							run:join(u, data[u])
						end
					end
					for u = 1, 4 do
						local m = run.trip.members[u]
						if m and rng:chance(0.3) then
							local z = -24 + rng:next() * 48
							local x = if rng:chance(0.1) then 16 else -7 + rng:next() * 14
							run:place(u, vector.create(x, if x > 9 then -1.5 else 0, z))
							run:feel(u, rng:next() * 2 - 1, rng:chance(0.3), rng:chance(0.3))
							run:act(u, "wheel", rng:chance(0.8))
							run:act(u, "use", job(rng, run.trip))
							run:act(u, "hold", job(rng, run.trip), rng:chance(0.8))
							if rng:chance(0.02) then
								run:act(u, "again")
							end
						end
					end
					run:step(0.1)
					local trip = run.trip
					if trip ~= had then
						had, most = trip, blankets(trip)
					end
					-- what the kid in the costume has in its bag is not lost
					local n = blankets(trip)
					t.eq(n, most, "a blanket too many or too few")
					if i % 10 == 0 then
						kids(t, trip)
					end
					for _, m in trip.members do
						t.ok(m.courage <= m.top and m.courage == m.courage)
					end
					t.ok(trip.lead == trip.lead and trip.lead <= 121)
				end
			end
		end
	)
	t.test(
		"everybody went to eat something: the bus leaves, drives, and at the tree the storm takes it. Nothing hangs",
		function()
			for users = 1, 4 do
				local r = Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					seed = users,
					styles = table.create(users, "idle"),
					trips = 1,
					from = 1,
					new = true,
					-- with strangers the bus leaves by itself after 90 s
					each = function(run)
						run:strangers(true)
					end,
				})
				t.ok(r.trips == 1 or r.over == "storm", "it hangs")
				t.ok(r.at < 900)
			end
		end
	)
	t.test("nobody ever takes the wheel: the bus stands and the storm ends the shift, nothing hangs", function()
		local home = 0
		for seed = 1, 6 do
			local r = Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 7,
				styles = { "careful", "careful" },
				trips = 1,
				from = 1,
				new = true,
				each = function(run)
					run:strangers(true)
					if run.trip.driver then
						run.trip:wheel(nil)
					end
				end,
			})
			home += r.trips
		end
		t.eq(home, 0)
	end)
end
