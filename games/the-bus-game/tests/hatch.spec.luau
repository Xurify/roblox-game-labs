--!nocheck
-- The round hatch at the back: a kid that missed the bus, what comes in when it stays open, the lock for the fish, and the cloth on the lever
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Town = require("../src/shared/Town")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")

local P, H = Plain.BusPlan, Tune.HATCH
local BACK = P.BACK_LOCK.Position

local function begin(seed, trip, players, best)
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = seed * 97, now = 0 })
	for n = 1, players or 1 do
		local d = Profile.new()
		d.trips, d.reached, d.best = 9, trip, best or 0
		run:join(n, d)
	end
	run:begin(trip)
	return run
end
-- a crew on the road on which somebody comes after them. The first one drives, the others stand at the back
local function late(players, trip)
	for seed = 1, 80 do
		local run = begin(seed, trip or 8, players)
		local t = run.trip
		if t.late and not t.plan.legs[t.late.leg].trouble and not (t.stations and t.stations[t.late.leg]) then
			local x = t.late
			run:step(0.1)
			run:place(1, P.DRIVER.Position)
			run:act(1, "wheel", true)
			t.leg = x.leg - 1
			t:legStart(x.leg)
			for n = 2, players do
				run:place(n, BACK)
			end
			return run, t, x
		end
	end
	error("nobody is late")
end
local function go(run, seconds, each)
	local heard = {}
	for _ = 1, math.round(seconds * 10) do
		for _, e in run:step(0.1) do
			table.insert(heard, e)
		end
		if each and each() then
			break
		end
	end
	return heard
end
local function find(heard, topic, step)
	for _, e in heard do
		if e[1] == topic and (step == nil or e[2].step == step) then
			return e[2]
		end
	end
	return nil
end
local function runs(run, t, x)
	local heard = go(run, 6, function()
		return x.step == "runs"
	end)
	return find(heard, "late", "runs"), heard
end
local function turn(run, user)
	run:act(user, "hold", "hatch", true)
	local heard = go(run, 2, function()
		return run.trip.hatch
	end)
	return find(heard, "hatch")
end
local function pull(run, t, who)
	for _, u in who do
		run:act(u, "hold", "pull", true)
	end
	local from = t.t
	go(run, 9, function()
		return t.late.step ~= "rope"
	end)
	return t.t - from
end
local function kids(plan)
	local list = {}
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			table.insert(list, w.rider.id)
		end
		for _, k in l.wave and l.wave.kids or {} do
			table.insert(list, k.wait.rider.id)
		end
	end
	table.sort(list)
	return table.concat(list, " ")
end

return function(t)
	t.test(
		"about once in three or four trips from trip 4 on, never with a danger, a storm, a dive or in the air",
		function()
			local n, all = 0, 0
			for seed = 1, 60 do
				for trip = 1, 25 do
					local trip_ = begin(seed, trip).trip
					local x = trip_.late
					if trip < 4 or trip >= 11 then
						t.eq(x, nil, "trip " .. trip)
					else
						all += 1
						n += if x then 1 else 0
					end
					if x then
						local l = trip_.plan.legs[x.leg]
						t.ok(not (l.danger or l.wave or l.change or l.turn), "something else is on that road")
						t.ok(l.water ~= "dive" and l.water ~= "air")
						t.ok(x.leg ~= trip_.lullLeg and x.leg ~= trip_.bossLeg, "the quiet stretch, the boss")
					end
				end
			end
			t.ok(n / all > 1 / 4.5 and n / all < 1 / 2.8, `{n} of {all}`)
		end
	)
	t.test("it is a kid of the plan: nobody comes on top, and it can still get home from where it waits", function()
		local seen = 0
		for seed = 1, 160 do
			for trip = 4, 10 do
				local run = begin(seed, trip)
				local plan, x = run.trip.plan, run.trip.late
				if x then
					seen += 1
					local same = Plan.make({
						seed = run.seed + run.stage * 13,
						trip = trip,
						players = 1,
						parts = {},
						road = run.road,
					})
					t.eq(kids(plan), kids(same))
					t.ok(table.find(plan.legs[x.stop].stop.waiting, x.w), "it stands there if nobody pulls")
					t.eq(plan.legs[x.stop].stop.kind, "home", "the bus always stops there")
					local home = false
					for i = x.stop + 1, #plan.legs do
						local s = plan.legs[i].stop
						home = home or s.home == x.w.rider.home or s.kind == "lantern"
					end
					t.ok(home, "its door comes later")
					local kid = x.w.rider.kid
					t.ok(kid ~= "kid_57" and kid ~= "kid_59", "Elfi and Josie come together")
				end
			end
		end
		t.ok(seen > 40, "only " .. seen)
	end)
	t.test("the wheel opens it, only then the rope flies, and then it is on board", function()
		local run, trip, x = late(2)
		t.ok(runs(run, trip, x), "it calls")
		run:act(2, "use", "rope")
		go(run, 0.2)
		t.eq(x.step, "runs", "no rope through a shut hatch")
		run:act(2, "hold", "pull", true)
		go(run, 0.3)
		t.eq(x.step, "runs")
		t.ok(turn(run, 2).open)
		run:act(2, "hold", "hatch", true)
		go(run, 1.6)
		t.ok(trip.hatch, "nobody shuts it while somebody is out there")
		run:act(2, "use", "rope")
		go(run, 0.2)
		t.eq(x.step, "rope")
		pull(run, trip, { 2 })
		t.eq(x.step, "in")
		local r = trip.riders[x.w.rider.id]
		t.ok(r and r.mood > 0.8, "on board and glad")
		t.ok(not table.find(trip.plan.legs[x.stop].stop.waiting, x.w), "and not a second time at the stop")
		t.ok(trip.hatch, "it stays open until somebody shuts it")
	end)
	t.test("one alone pulls slowly, two pull in half the time", function()
		local took = {}
		for n = 1, 2 do
			local run, trip, x = late(3)
			runs(run, trip, x)
			turn(run, 2)
			run:act(2, "use", "rope")
			go(run, 0.2)
			took[n] = pull(run, trip, if n == 1 then { 2 } else { 2, 3 })
			t.eq(x.step, "in")
		end
		t.near(took[1], H.PULL, 0.3)
		t.near(took[2], H.PULL / 2, 0.3)
	end)
	t.test("alone behind the wheel: get up, the bus rolls out, and there is time for all of it", function()
		local run, trip, x = late(1)
		runs(run, trip, x)
		run:act(1, "wheel", false)
		go(run, 6) -- a slow one, all the way to the back
		run:place(1, BACK)
		t.ok(turn(run, 1))
		run:act(1, "use", "rope")
		go(run, 0.2)
		pull(run, trip, { 1 })
		t.eq(x.step, "in")
	end)
	t.test("nobody does anything: it stays shut, the kid waits at the stop, a bit sad, and that is all", function()
		local run, trip, x = late(2)
		runs(run, trip, x)
		local lead, courage = 0, trip.members[2].courage
		local heard = go(run, 60, function()
			return trip.phase == "stop"
		end)
		t.ok(find(heard, "late", "left"), "it gave up")
		t.eq(find(heard, "hatch"), nil, "nothing opens by itself")
		for _, e in heard do
			if e[1] == "lead" and e[2].why ~= "bump" and e[2].why ~= "clean" then
				lead += math.min(0, e[2].by)
			end
			t.ok(e[1] ~= "over" and e[1] ~= "miss")
		end
		t.eq(lead, 0, "no seconds")
		t.eq(trip.members[2].courage, courage, "no courage")
		t.eq(x.w.candyMood, H.SAD)
		trip:legStart(x.stop)
		trip.dist = trip:length() - 5
		go(run, 8, function()
			return trip.phase == "stop"
		end)
		go(run, 3)
		local there = false
		for _, c in trip.spots do
			there = there or c.w == x.w
		end
		t.ok(there or table.find(trip.queue, x.w), "it stands at the next stop")
	end)
	t.test("its legs last for a while, longer when the bus is slow", function()
		local took = {}
		for n, slow in { false, true } do
			local run, trip, x = late(2)
			trip.plan.legs[trip.leg].seconds = 200
			runs(run, trip, x)
			local from = trip.t
			if slow then
				run:feel(1, 0, true, false)
			end
			go(run, 100, function()
				return x.step == "left"
			end)
			t.eq(trip.phase, "road")
			took[n] = trip.t - from
		end
		t.near(took[1], H.TIME, 4)
		t.ok(took[2] > took[1] * 1.7, took[2] .. " s")
	end)
	t.test("left open the last row gets cold and it rains in. Shut in time nothing happens", function()
		for _, case in
			{
				{ true, 9, {} },
				{ false, 9, {} },
				{ true, 17, { seats = true } },
				{ true, 5, {} },
				{ true, 9, { seats = true } },
			}
		do
			local open, seat, parts = case[1], case[2], case[3]
			local run, trip, x = late(2)
			x.step = "in" -- only the hatch
			trip.dist = 0
			trip.plan.legs[trip.leg].seconds = 90
			trip.parts = parts
			local cold = open and P.SEATS[seat].row == (if parts.seats then P.ROWS else 3)
			trip.riders = {
				[901] = {
					rider = { id = 901, kid = "kid_05", kind = "hare", look = 1, home = "lantern" },
					seat = seat,
					mood = 0.7,
					since = 0,
					busy = 0,
				},
			}
			trip.mess, trip.wantAt, trip.emptyChoreAt = {}, 1e9, 1e9
			local colder = nil
			turn(run, 2)
			run:act(2, "hold", "hatch", false)
			trip.riders[901].want = nil
			if not open then
				run:act(2, "hold", "hatch", true)
				go(run, 2, function()
					return not trip.hatch
				end)
				t.eq(trip.hatch, false)
			end
			local heard = go(run, H.WET + 3, function()
				trip.wantAt = 1e9 -- no other wish
			end)
			for _, e in heard do
				if e[1] == "want" and e[2].want == "cold" then
					colder = "cold"
				end
			end
			t.eq(colder, if cold then "cold" else nil, "seat " .. seat)
			t.eq(#trip.mess > 0, open, "a puddle")
		end
	end)
	t.test("under water and in the air it cannot be opened, and before a dive it falls shut", function()
		local run, trip, x = late(2)
		x.step = "in"
		turn(run, 2)
		t.ok(trip.hatch)
		trip.pullTo, trip.pullTill = "dive", trip.t + 5
		t.ok(find(go(run, 0.2), "hatch").open == false)
		trip.pullTo, trip.water = nil, "dive"
		run:act(2, "hold", "hatch", true)
		t.eq(find(go(run, 2), "hatch"), nil, "not even for a moment")
	end)
	t.test("a fake in the last row may open it, one in front does not", function()
		for _, seat in { 9, 1 } do
			local run, trip, x = late(2)
			x.leg = 99
			local fake = { id = 5, mode = "kid", at = P.SEATS[seat].at.Position }
			local opened = false
			for _ = 1, 80 do
				opened = opened or trip.PIECES.hatch.fiddle(trip, fake) == true
			end
			t.eq(opened, seat == 9)
			t.eq(trip.hatch, seat == 9)
		end
	end)
	t.test("the lock at the back is only for whoever lives behind a door of fish, and only under water", function()
		local run = begin(3, 13, 1)
		local trip = run.trip
		local fish, lana, hare =
			{ kind = "goldfish", kid = "kid_34", home = "fam_10" },
			{ kind = "hare", kid = "kid_56", home = "fam_16" },
			{ kind = "hare", kid = "kid_05", home = "fam_02" }
		local lock = trip.PIECES.hatch.lock
		trip.water = "dive"
		t.eq(lock(trip, fish, "fam_10"), true)
		t.eq(lock(trip, lana, "fam_16"), true, "Lana and her bowl")
		t.eq(lock(trip, hare, "fam_02"), false)
		t.eq(lock(trip, fish, "lantern"), false, "that house stands on dry floor")
		trip.water = "boat"
		t.eq(lock(trip, fish, "fam_10"), false)
	end)
	t.test(
		"under water whoever lives among the fish swims out at the back, everybody else walks through the door",
		function()
			local wet, dry, led = 0, 0, 0
			for seed = 1, 6 do
				local homes = {}
				Crews.play({
					bus = P,
					sample = Plain.Sample.plan,
					seed = seed * 41,
					styles = { "careful", "careful" },
					trips = 1,
					from = 14, -- 13 is the sunny day
					hear = function(e, run)
						local d = e[2]
						if e[1] == "board" then
							homes[d.rider.id] = d.rider
						elseif e[1] == "off" and homes[d.id] then
							local rider, home = homes[d.id], Town.HOMES[d.home]
							local fish = home and home.wet and (Town.FISH[rider.kind] or Town.airy(rider))
							if d.how == "lock" then
								wet += 1
								t.ok(fish and run.trip.water == "dive", rider.kid .. " at " .. d.home)
							elseif fish and run.trip.water == "dive" then
								led += 1
							else
								dry += 1
							end
						end
					end,
				})
			end
			t.ok(wet >= 6, "only " .. wet .. " swam")
			t.ok(dry > 10, "only " .. dry .. " walked")
			t.ok(led < wet, "led by the paw or asleep: " .. led)
		end
	)
	t.test("simulated crews need a human time for it, and careful ones get everybody in", function()
		local n, took, left, from = 0, 0, 0, 0
		for seed = 1, 8 do
			Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				seed = seed * 71,
				styles = { "careful", "careful" },
				trips = 2,
				from = 7,
				hear = function(e, run)
					if e[1] == "late" and e[2].step == "runs" then
						from = run.now
					elseif e[1] == "late" and e[2].step == "in" then
						n += 1
						took += run.now - from
						t.ok(run.now - from > 5, "faster than anybody")
					elseif e[1] == "late" and e[2].step == "left" then
						left += 1
					end
				end,
			})
		end
		t.ok(n >= 3, "only " .. n)
		t.ok(took / n < 17, "slow: " .. took / n)
		t.ok(left <= n / 3, left .. " left behind")
	end)
	t.test("a screen knows who comes and whether it is open, also for somebody who joins in the middle", function()
		local run, trip, x = late(2)
		local state = trip:state()
		t.eq(state.hatch, false)
		local function hear(list)
			for _, e in list do
				if e[1] == "late" or e[1] == "hatch" then
					Follow.replay(state, e[1], e[2])
				end
			end
		end
		hear(go(run, 4, function()
			return x.step == "runs"
		end))
		t.eq(state.late.id, x.w.rider.id)
		t.eq(trip:state().late.id, x.w.rider.id)
		run:act(2, "hold", "hatch", true)
		hear(go(run, 1.5))
		t.eq(state.hatch, true)
		run:act(2, "use", "rope")
		hear(go(run, 0.2))
		t.eq(state.late.step, "rope")
	end)
	t.test("what the kid and the buttons say is short", function()
		for n = 1, 8 do
			local _, words = string.gsub(Words.get("k_late_0" .. n), "%S+", "")
			t.ok(words >= 2 and words <= 8)
		end
		for _, id in { "act_hatch_open", "act_hatch_shut", "act_rope_throw", "act_rope_pull" } do
			t.ok(Words.has(id), id)
		end
	end)
	t.test(
		"the cloth lies on the lever until the water comes for the first time, and somebody pulls it off once",
		function()
			local run = begin(3, 3, 2)
			local trip = run.trip
			t.eq(trip:state().cloth, true)
			run:step(0.1)
			run:place(1, P.DRIVER.Position)
			run:act(1, "wheel", true)
			trip:legStart(2)
			t.eq(find(go(run, 3), "cloth"), nil, "nobody touches it before")
			trip.pullTo, trip.pullTill = "boat", trip.t + 5
			run:place(2, P.LEVER.Position)
			run:act(2, "hold", "lever", true)
			local heard = go(run, 4)
			local off = 0
			for _, e in heard do
				off += if e[1] == "cloth" then 1 else 0
			end
			t.eq(off, 1)
			t.eq(find(heard, "cloth").by, 2)
			t.eq(trip:state().cloth, false)
			run:begin(1)
			t.eq(run.trip:state().cloth, false, "this crew knows it now")
			t.eq(begin(3, 1, 1).trip:state().cloth, true)
			t.eq(begin(3, 1, 1, 3).trip:state().cloth, false, "so does whoever has finished trip 3 before")
			t.eq(begin(3, 6, 1).trip:state().cloth, false)
		end
	)
end
