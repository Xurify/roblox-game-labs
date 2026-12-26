--!strict
local Plain = require("./plain")
local Run = require("../src/shared/Sim/Run")
local Profile = require("../src/shared/Sim/Profile")
local Tune = require("../src/shared/Sim/Tune")
local P = Plain.BusPlan

local function duo(seed: number?): any
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = seed or 3, now = 0 })
	for _, user in { -1, -2 } do
		run:join(user, Profile.new())
		run:place(user, P.DRIVER.Position)
	end
	run:step(0.1)
	return run
end
local function road(): any
	local run = duo()
	run:act(-1, "wheel", true)
	for _ = 1, 20 do
		run:step(0.1)
	end
	assert(run.trip.phase == "road")
	return run.trip
end

return function(t: any)
	t.test("a friend joining the workshop cannot refill a mug already taken", function()
		local run = duo()
		local data = Profile.new()
		data.small.thermos = 1
		run:join(-3, data)
		run:place(-1, P.MUGS[1])
		run:act(-1, "use", "mug:1")
		t.eq(run.trip.members[-1].item, "cocoa")
		run:leave(-2)
		run:join(-2, Profile.new())
		t.eq(run.trip.members[-1].item, "cocoa")
		t.eq(run.trip.mugs[1], 0)
		t.eq(run.trip.mugs[2], 1)
	end)
	t.test("one workshop purchase, visible to a joining helper and cleared when the owner leaves", function()
		local run = duo()
		for _, o in run.list do
			o.data.coins = 300
			run:act(o.user, "buy", "lamps")
		end
		t.eq(run.list[1].data.coins, 60)
		t.eq(run.list[2].data.coins, 300)
		run:act(-1, "hold", "part:lamps", true)
		for _ = 1, 6 do
			run:step(0.1)
		end
		run:join(-3, Profile.new())
		local saw = false
		for _, e in run:step(0.1) do
			if e[1] == "state" and e[3] == -3 then
				local job = e[2].state.bolting.lamps
				saw = job.step == "carried" and job.carrier == -1
			end
		end
		t.ok(saw)
		run:act(-3, "hold", "part:lamps", true)
		run:step(0.1)
		t.eq(run.held, "lamps")
		run:leave(-1)
		t.eq(run.held, nil)
		t.eq(run.bolting.lamps, nil)
		t.eq(run.trip.parts.lamps, nil)
	end)
	t.test("a departing helper returns the buyer's part to the workshop", function()
		local run = duo()
		run.list[1].data.coins = 300
		run:act(-1, "buy", "lamps")
		run:act(-2, "hold", "part:lamps", true)
		for _ = 1, 5 do
			run:step(0.1)
		end
		t.eq(run.bolting.lamps.carrier, -2)
		run:leave(-2)
		t.eq(run.bolting.lamps.step, "bought")
		t.eq(run.bolting.lamps.carrier, nil)
		t.eq(run.list[1].data.coins, 60)
	end)
	t.test("the wheel can be taken while the legs still give way after a jump", function()
		for _, y in { 0, -0.3, -0.38, -0.9 } do
			local tr = road()
			tr:act(-1, "wheel", false)
			t.eq(tr.driver, nil)
			tr:place(-2, vector.create(P.DRIVER.Position.X + 3, y, P.DRIVER.Position.Z + 1))
			tr:act(-2, "wheel", true)
			t.eq(tr.driver, -2, "feet at " .. y)
		end
	end)
	t.test("too far from the wheel the server says no instead of nothing", function()
		local tr = road()
		tr:act(-1, "wheel", false)
		for _, at in { vector.create(0, 0, 20), vector.create(-2, P.GROUND, -16) } do
			tr:place(-2, at)
			tr.out = {}
			tr:act(-2, "wheel", true)
			t.eq(tr.driver, nil)
			local said = false
			for _, e in tr.out do
				said = said or (e[1] == "no" and e[2].job == "wheel" and e[3] == -2)
			end
			t.ok(said, "a no for whoever asked")
		end
	end)
	t.test("every request gets an answer, a dropped one a quiet no", function()
		local function answer(tr: any, ...): any
			tr.out = {}
			tr:act(-2, ...)
			t.eq(#tr.out, 1)
			local e = tr.out[1]
			t.eq(e[1], "no")
			t.eq(e[3], -2, "only for whoever asked")
			return e[2]
		end
		local tr = road()
		t.ok(answer(tr, "use", "wave:1").quiet, "nobody waits on the road")
		tr.members[-2].curled = true
		for _, ask in { { "wheel", true }, { "use", "blanket" }, { "hold", "up:-1", true } } do
			t.ok(answer(tr, table.unpack(ask)).quiet, "curled: " .. ask[1])
		end
		-- letting go is no request, and a hold that begins needs no no
		tr.members[-2].curled = false
		tr.out = {}
		tr:act(-2, "hold", "sing", true)
		tr:act(-2, "hold", "nothing", false)
		for _, e in tr.out do
			t.ok(e[1] ~= "no", "no refusal")
		end
	end)
	t.test("the wheel becomes available to a friend when the driver goes idle", function()
		local tr = road()
		tr:act(-2, "wheel", true)
		t.eq(tr.driver, -1)
		t.eq(tr:drive().relieve, nil)
		tr.driverSince = tr.t - Tune.ASLEEP_AT_WHEEL - 0.1
		t.eq(tr:drive().relieve, -1)
		t.eq(tr:state().relieve, -1)
		tr:act(-2, "wheel", true)
		t.eq(tr.driver, -2)
		t.eq(tr:drive().relieve, nil)
	end)
	t.test("a reset cannot leave a half-finished song for another friend", function()
		local tr = road()
		tr:act(-2, "hold", "sing", true)
		tr:step(0.1)
		t.ok(tr.holds.sing and tr.holds.sing.done > 0)
		tr:reset(-2)
		t.eq(tr.holds.sing, nil)
	end)
	t.test("friends drink their own mugs in full even when both start together", function()
		local tr = road()
		tr:wheel(nil)
		for _, u in { -1, -2 } do
			tr.members[u].item = "cocoa"
			tr:act(u, "hold", "drink", true)
		end
		for _ = 1, 12 do
			tr:step(0.1)
		end
		t.eq(tr.stats.mugs, 0)
		for _ = 1, 10 do
			tr:step(0.1)
		end
		t.eq(tr.stats.mugs, 2)
		t.eq(tr.members[-1].item, nil)
		t.eq(tr.members[-2].item, nil)
	end)
	t.test("the last six seconds of a trip cannot strand an incoming player without a body", function()
		local tr = road()
		tr:join({ user = -3, at = P.IN })
		t.ok(tr.members[-3].late)
		tr:arrive()
		local came = 0
		for _, e in tr:step(0.1) do
			if e[1] == "rope" and e[2].user == -3 then
				came += 1
			end
		end
		t.eq(came, 1)
		t.eq(tr.members[-3].late, nil)
	end)
	t.test("the player in the box cannot put the other friend in it too", function()
		local tr = road()
		tr:wheel(nil)
		for _, u in { -1, -2 } do
			tr:place(u, P.LOST_BOX.Position)
		end
		tr:act(-1, "use", "put:-2")
		tr:act(-2, "use", "put:-1")
		t.ok(tr.boxAt[-2])
		t.eq(tr.boxAt[-1], nil)
		for _ = 1, 25 do
			tr:step(0.1)
		end
		t.ok(tr.members[-2].hat)
		t.eq(next(tr.boxAt), nil)
	end)
	t.test("a reset frees the wheel, hands and helper, without granting extra courage", function()
		local tr = road()
		tr:reset(-1)
		t.eq(tr.driver, nil)
		tr:place(-2, P.DRIVER.Position)
		tr:act(-2, "wheel", true)
		t.eq(tr.driver, -2)
		tr:place(-1, P.BLANKETS.Position)
		tr:act(-1, "use", "blanket")
		tr:reset(-1)
		t.eq(tr.members[-1].item, nil)
		tr:test("courage", { -1, 110 })
		tr:reset(-1)
		t.ok(tr.members[-1].curled)
		t.eq(tr.members[-1].courage, 0)
	end)
	t.test("two hands on the same sleeper, then the carrier leaves and the friend takes over", function()
		local tr = road()
		tr:wheel(nil)
		tr.leg, tr.phase = 4, "stop"
		tr.queue, tr.spots = {}, {}
		tr.offAt, tr.boardAt, tr.extra, tr.since = tr.t, tr.t, 0, tr.t
		local r = {
			rider = tr.plan.legs[1].stop.waiting[2].rider,
			seat = 3,
			want = "asleep",
			up = true,
			busy = 0,
			mood = 0.9,
			since = 0,
		}
		tr.riders[2] = r
		-- both nudge it, then both want its hand
		for _, u in { -1, -2 } do
			tr:place(u, P.SEATS[3].at.Position)
			tr:act(u, "hold", "kid:2", true)
		end
		for _ = 1, 13 do
			tr:step(0.1)
		end
		t.eq(tr:state().riders[1].woke, true)
		for _, u in { -1, -2 } do
			tr:act(u, "hold", "kid:2", false)
			tr:act(u, "use", "take:2")
		end
		t.eq(tr.members[-1].item, "kid")
		t.eq(tr.members[-2].item, "kid", "the other paw")
		t.eq(tr:state().riders[1].arms, -1)
		t.eq(tr:state().riders[1].friend, -2)
		tr:leave(-1)
		t.eq(r.arms, -2, "the friend leads on")
		t.eq(r.friend, nil)
		tr:place(-2, P.FRONT_DOOR.Position)
		tr:act(-2, "use", "give")
		tr:act(-2, "use", "give")
		t.eq(#tr.home, 1)
		t.eq(tr.stats.carried, 1)
		t.eq(next(tr.riders), nil)
	end)
	t.test("joining at a stop gets exactly the remaining queue and occupied card spots", function()
		local tr = road()
		tr.dist = tr:length() - 1
		for _ = 1, 15 do
			tr:step(0.1)
		end
		t.eq(tr.phase, "stop")
		tr:place(-2, P.CARD_SPOTS[3])
		tr:act(-2, "use", "stop:3")
		tr:act(-2, "use", "wave:1")
		tr:join({ user = -3, at = P.IN })
		local s = tr:state()
		t.eq(#s.spots, 1)
		t.eq(s.spots[1].id, 2)
		t.eq(s.spots[1].spot, 2)
		t.eq(#s.riders, 1)
		t.eq(#s.exposed, 0)
		t.eq(s.cards[1], "kid_32")
	end)
	t.test("late arrival sees the wave, current hands, and the creature in them", function()
		local tr = road()
		local a = tr.aliens[1]
		a.mode, a.at = "pant", P.LOST_BOX.Position
		tr.waving = true
		tr:place(-2, a.at)
		tr:act(-2, "use", "grab:" .. a.id)
		tr:join({ user = -3, at = P.IN })
		local s = tr:state()
		t.ok(s.waving)
		t.eq(s.exposed[1].by, -2)
		t.eq(s.crew[2].item, "alien")
		tr:leave(-2)
		t.eq(tr:state().exposed[1].by, nil)
		tr:wheel(nil)
		tr:place(-1, P.THINGS[1])
		tr:act(-1, "use", "ext:101")
		t.eq(tr:state().crew[1].thing, 101)
	end)
	t.test("when a curled friend leaves, their helper goes back to the bench", function()
		local tr = road()
		tr.tune = setmetatable({ KIDS_HELP = true }, { __index = tr.tune }) :: any
		local r = { rider = tr.plan.legs[1].stop.waiting[1].rider, seat = 1, mood = 1, busy = 0, since = 0 }
		tr.riders[1] = r
		tr.wantAt = math.huge
		tr:test("courage", { -2, 110 })
		for _ = 1, 85 do
			tr:step(0.1)
		end
		t.eq(r.helps, -2)
		tr:leave(-2)
		t.eq(r.helps, nil)
		t.eq(tr:state().riders[1].helps, nil)
		t.eq(tr.over, nil)
	end)
	t.test("both copies of the shift report have one handwritten line and one payout", function()
		for seed = 1, 10 do
			local run = duo(seed)
			run.trip.coins = 27
			run.trip:arrive()
			local notes = {}
			for _, e in run:step(0.1) do
				if e[1] == "ticket" then
					table.insert(notes, e[2].remark.id)
				end
			end
			t.eq(#notes, 2)
			t.eq(notes[1], notes[2])
			run:step(0.1)
			for _, o in run.list do
				t.eq(o.data.coins, 27)
			end
		end
	end)
	t.test("two friends waving at the same rescue earn the same bonus as automatic boarding, once", function()
		local tr = road()
		tr.leg, tr.phase = 2, "stop"
		tr.spots = {}
		tr.spots[1] = { w = tr.plan.legs[2].stop.waiting[1], since = tr.t }
		tr:wheel(nil)
		local before = tr.lead
		for _, user in { -1, -2 } do
			tr:place(user, P.CARD_SPOTS[1])
			tr:act(user, "use", "wave:4")
		end
		t.eq(tr.coins, Tune.PAY.rescue)
		t.eq(tr.lead, before + Tune.RESCUE)
		t.eq(#tr.photos, 1)
		t.eq(#tr:state().riders, 1)
	end)
	t.test("the wheel, a full mug and an extinguisher each go to one friend", function()
		local run = duo()
		for _, user in { -2, -1 } do
			run:act(user, "wheel", true)
		end
		t.eq(run.trip.driver, -2)
		run:leave(-2)
		t.eq(run.trip.driver, nil)
		run:act(-1, "wheel", true)
		t.eq(run.trip.driver, -1)
		local tr = road()
		tr:wheel(nil)
		for _, job in { "mug:1", "ext:101" } do
			tr.mugs[1] = 1
			for _, u in { -1, -2 } do
				tr:place(u, if job == "mug:1" then P.MUGS[1] else P.THINGS[1])
				tr:act(u, "use", job)
			end
			t.eq(tr.members[-1].item, if job == "mug:1" then "cocoa" else "extinguisher")
			t.eq(tr.members[-2].item, nil)
		end
	end)
	t.test("boxing names the exact captive even if the observer has not seen its carrier move", function()
		local tr = road()
		local a = tr.aliens[1]
		a.mode, a.at = "pant", P.LOST_BOX.Position
		tr:place(-2, a.at)
		tr:act(-2, "use", "grab:" .. a.id)
		tr:act(-2, "use", "box")
		tr:act(-2, "use", "box")
		local got
		for _, e in tr:step(0.1) do
			if e[1] == "boxed" then
				got = e[2].id
			end
		end
		t.eq(got, a.id)
		t.eq(tr.boxed, 1)
		t.eq(tr.coins, Tune.PAY.box)
	end)
	t.test("trip 6 runs in boat mode with hull leaks that cork twice as fast while the driver holds steady", function()
		local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 7, now = 0 })
		for _, user in { -1, -2 } do
			local data = Profile.new()
			data.trips = 5
			data.reached = 6
			run:join(user, data)
			run:place(user, P.DRIVER.Position)
		end
		run:begin(6)
		t.eq(run.trip.plan.legs[1].change.to, "boat")
		t.eq(run.trip.plan.legs[2].water, "boat")
		t.eq(run.trip.plan.legs[2].stop.level, "boat")
		run:act(-1, "wheel", true)
		for _ = 1, 20 do
			run:step(0.1)
		end
		local tr = run.trip
		t.eq(tr.phase, "road")
		tr.mode, tr.water = "boat", "boat"
		tr.leaks = { 1 }
		tr.leakSince = { [1] = tr.t }
		tr:place(-2, P.LEAKS[1])
		tr:act(-2, "hold", "leak:1", true)
		local gotDuo = false
		for _ = 1, 14 do
			for _, e in run:step(0.1) do
				if e[1] == "duo" and e[2].tag == "boat_steady_cork" then
					gotDuo = true
				end
			end
		end
		t.eq(#tr.leaks, 0, "steady driver + helper corks leak in 1.2s")
		t.ok(gotDuo, "emits boat_steady_cork duo moment")
	end)
	t.test("steady driving pours cocoa faster and emits steady_pour when helper takes it", function()
		local tr = road()
		tr.speed = P.DRIVE
		tr:place(-2, P.MUGS[1])
		tr:act(-2, "use", "mug:1")
		for _ = 1, 20 do
			tr:step(0.1)
		end
		t.eq(tr.mugs[1], 1, "fills in <= 2s when driver holds steady")
		tr:act(-2, "use", "mug:1")
		local saw = false
		for _, e in tr:step(0.1) do
			if e[1] == "duo" and e[2].tag == "steady_pour" then
				saw = true
			end
		end
		t.ok(saw, "steady_pour duo moment emitted")
	end)
	t.test("job director caps routine wish overflow and fills empty cabin gaps quickly", function()
		local tr = road()
		for i = 1, 4 do
			tr.riders[i] = {
				rider = { id = i, kid = "kid_0" .. i, kind = "hare", look = i, home = "lantern" },
				seat = i,
				mood = 0.8,
				since = 0,
				busy = 0,
			} :: any
		end
		tr.wantAt = tr.t + 10
		-- Empty cabin (open = 1, drive only) accelerates next wish to <= 1.5s
		for _ = 1, 16 do
			tr:step(0.1)
		end
		t.ok(tr:openJobs() >= 2, "fills empty cabin quickly: open=" .. tr:openJobs())
		-- At 3+ open jobs, routine wishes pause so duo stays inside 1..2 jobs/player
		tr.riders[1].want = "cold"
		tr.riders[2].want = "thirsty"
		tr.riders[3].want = "scared"
		tr.wantAt = tr.t - 1
		tr:step(0.1)
		t.eq(tr.riders[4].want, nil, "throttles new routine wish at ceiling")
		-- Driving straight >20 s without steering still keeps the driver active so duo pacing never stalls
		local dUser, hUser = tr.driver :: number, if tr.order[1] == tr.driver then tr.order[2] else tr.order[1]
		for i = 1, 250 do
			if tr.phase == "road" then
				tr.dist = 10
			end
			if i % 50 == 0 then
				tr:place(hUser, P.IN + vector.create(if i % 100 == 0 then 1 else -1, 0, 0))
			end
			tr:step(0.1)
		end
		t.ok(tr.t - tr.members[dUser].last < 1, "steady straight driving refreshes driver activity")
		t.eq(tr:active(), 2, "steady straight driving keeps both crew members active")
	end)
end
