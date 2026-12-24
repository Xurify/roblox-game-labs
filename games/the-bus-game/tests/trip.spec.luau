-- The rules of a trip, one by one. What a whole crew makes of them: tests/slow_fair.spec.luau
local Plain = require("./plain")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Plan = require("../src/shared/Sim/Plan")
local BusPlan = Plain.BusPlan

local AISLE = vector.create(0, 0, -2.5)
local function new(users, o)
	o = o or {}
	local plan, secret
	if o.trip then
		plan, secret = Plan.make({ seed = o.seed or 3, trip = o.trip, players = #users, parts = {} })
	else
		plan, secret = Plain.Sample.plan()
	end
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = AISLE })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5, parts = o.parts })
	local log = {}
	-- lets seconds pass, everybody stays where it stands. Gives back what was told
	local function pass(seconds, each)
		local new_ = {}
		for _ = 1, math.ceil(seconds / 0.1) do
			if each then
				each(trip)
			end
			for _, e in trip:step(0.1) do
				table.insert(log, e)
				table.insert(new_, e)
			end
		end
		return new_
	end
	return trip, pass, log
end
local function heard(list, topic, ok)
	for _, e in list do
		if e[1] == topic and (not ok or ok(e[2])) then
			return e[2]
		end
	end
	return nil
end
local function drive(trip, user)
	trip:place(user, BusPlan.DRIVER.Position)
	trip:act(user, "wheel", true)
end
-- everybody inside, somebody at the wheel, the first leg begins
local function go(users, o)
	local trip, pass, log = new(users, o)
	drive(trip, users[1])
	pass(3)
	assert(trip.phase == "road", "the gate opens, but it is " .. trip.phase)
	return trip, pass, log
end
local function fright(trip, user, by)
	trip:test("courage", { user, by })
end
-- two happy kids in the bus, without driving there. They wish for nothing
local function kids(trip, mood)
	trip.wantAt = math.huge
	trip.leg, trip.dist, trip.troubleDone = 4, 0, true -- a long way to the next stop
	for i, w in trip.plan.legs[1].stop.waiting do
		if i <= 2 then
			trip.riders[w.rider.id] =
				{ rider = w.rider, seat = i * 2 - 1, mood = mood or 0.8, since = 0, busy = 0 } :: any
		end
	end
end

return function(t)
	t.test("the gate opens as soon as all are inside and somebody sits at the wheel", function()
		local trip, pass = new({ 1, 2 })
		pass(5)
		t.eq(trip.phase, "workshop")
		trip:place(2, vector.create(20, -1.5, 0))
		drive(trip, 1)
		pass(6)
		t.eq(trip.phase, "workshop", "one is still outside")
		trip:place(2, AISLE)
		pass(3)
		t.eq(trip.phase, "road")
	end)
	t.test("nobody at the wheel: the bus goes on by itself, for ever, and nobody loses anything by it", function()
		local trip, pass = go({ 1 })
		trip:act(1, "wheel", false)
		pass(4)
		t.near(trip.speed, BusPlan.AUTO, 1)
		local lead = trip.lead
		pass(3)
		-- only the storm itself comes closer
		t.near(trip.lead, lead + 3 * Tune.pace(1, 1, 0), 0.1)
	end)

	-- ------------------------------------------------------------ courage
	t.test("four frights and the hood snaps shut: no hands, no wheel, only pointing", function()
		local trip, pass = go({ 1, 2 })
		kids(trip)
		for _ = 1, 3 do
			fright(trip, 1, 25)
		end
		t.ok(not trip.members[1].curled)
		t.eq(trip.driver, 1)
		fright(trip, 1, 25)
		t.ok(trip.members[1].curled)
		t.eq(trip.driver, nil, "nobody drives, the bus goes on")
		trip:act(1, "wheel", true)
		t.eq(trip.driver, nil)
		trip:act(1, "use", "blanket")
		t.eq(trip.members[1].item, nil)
		trip:act(1, "point", AISLE)
		local list = pass(0.2)
		t.ok(heard(list, "point"), "pointing still works")
		t.ok(heard(list, "curl", function(d)
			return d.on and d.user == 1
		end))
	end)
	t.test("a friend opens the hood in 3 s: 50 left, and one button stays dark", function()
		local trip, pass = go({ 1, 2 })
		trip:place(1, AISLE)
		trip:place(2, AISLE)
		fright(trip, 1, 100)
		trip:act(2, "hold", "up:1", true)
		pass(2.7)
		t.ok(trip.members[1].curled)
		local list = pass(0.6)
		local d = heard(list, "curl")
		t.eq(d and d.by, 2)
		t.eq(trip.members[1].courage, 50)
		t.eq(trip.members[1].top, 80)
		-- again and again: 60, then 40, never less
		for _, top in { 60, 40, 40 } do
			fright(trip, 1, 100)
			trip:act(2, "hold", "up:1", true)
			pass(3.3)
			t.eq(trip.members[1].top, top)
			t.eq(trip.members[1].courage, math.min(50, top))
		end
	end)
	t.test("nobody comes: after 8 s a happy kid climbs down and does it, once per trip", function()
		local trip, pass = go({ 1 })
		kids(trip)
		trip:act(1, "wheel", false)
		trip:place(1, AISLE)
		fright(trip, 1, 100)
		local list = pass(7.5)
		t.ok(not heard(list, "help"), "not before 8 s")
		list = pass(7.5)
		local help, up = heard(list, "help"), heard(list, "curl", function(d)
			return not d.on
		end)
		t.ok(help and up, "it came")
		t.eq(up.kid, help.id)
		t.eq(trip.members[1].courage, 40)
		t.ok(trip.riders[help.id].helped)
		-- the second time it is another one, the third time nobody is left
		fright(trip, 1, 100)
		list = pass(15)
		t.ok(heard(list, "help") and heard(list, "help").id ~= help.id, "the other one")
		t.eq(trip.phase, "road")
		fright(trip, 1, 100)
		list = pass(4)
		t.eq(trip.phase, "over")
		t.eq(heard(list, "over").why, "courage")
	end)
	t.test("sulking, sleeping and false kids do not help", function()
		local trip, pass = go({ 1 })
		kids(trip, 0.4)
		fright(trip, 1, 100)
		pass(4)
		t.eq(trip.phase, "over")
	end)
	t.test("one of two is a ball: the run goes on, whatever the kids think", function()
		local trip, pass = go({ 1, 2 })
		fright(trip, 1, 100)
		pass(10, function()
			trip:feel(2, math.random() - 0.5, false, false)
		end)
		t.eq(trip.phase, "road")
		fright(trip, 2, 100)
		pass(4)
		t.eq(trip.phase, "over")
	end)
	t.test("cocoa, a scared kid, a song and a calm while bring it back, never above the top", function()
		local trip, pass = go({ 1, 2 })
		kids(trip)
		trip:act(1, "wheel", false)
		trip:place(1, AISLE)
		trip:place(2, AISLE)
		trip.members[1].courage, trip.members[2].courage = 30, 10
		trip:act(1, "hold", "drink", true)
		pass(2.2)
		t.eq(trip.members[1].courage, 30, "no mug, no courage")
		trip.members[1].item = "cocoa"
		trip:act(1, "hold", "drink", true)
		pass(2.2)
		t.near(trip.members[1].courage, 60, 1)
		t.eq(trip.members[1].item, nil)
		local r = trip.riders[1]
		r.want = "scared"
		trip:place(1, BusPlan.SEATS[r.seat].at.Position)
		trip:act(1, "hold", "kid:1", true)
		pass(2.2)
		t.near(trip.members[1].courage, 75, 1)
		trip:act(2, "hold", "sing", true)
		pass(4.2)
		t.near(trip.members[1].courage, 95, 1)
		t.near(trip.members[2].courage, 30, 1)
		trip:act(2, "hold", "sing", true)
		pass(4.2)
		t.near(trip.members[2].courage, 30, 1, "only once in a leg")
	end)
	t.test("lamps are only light: the nearest goes out, two at most, and all of them dark ends nothing", function()
		local trip, pass = go({ 1, 2 })
		pass(1)
		trip:loseLamp("danger", BusPlan.LAMPS[4])
		t.ok(not trip.lamps[4])
		trip:loseLamp("danger")
		t.ok(not trip.lamps[10], "without a place from the back")
		trip:loseLamp("danger")
		local n = 0
		for _, on in trip.lamps do
			n += if on then 0 else 1
		end
		t.eq(n, 2)
		for i = 1, 10 do
			trip.lamps[i] = false
		end
		trip:place(2, AISLE)
		trip.members[2].courage = 90
		pass(5)
		t.near(trip.members[2].courage, 90 - 5 * Tune.DARK, 1.5, "a dark row costs courage")
		t.eq(trip.phase, "road")
	end)
	t.test("who leaves and comes back is as brave as before, not braver", function()
		local trip, pass = go({ 1, 2 })
		fright(trip, 2, 100)
		trip:leave(2)
		trip:join({ user = 2, animal = "bear", stripe = 1, at = AISLE })
		pass(7)
		t.eq(trip.members[2].top, 80)
		t.eq(trip.members[2].courage, 50)
	end)

	-- ------------------------------------------------------------ come and go
	t.test("somebody who joins on the road is on board after 6 s", function()
		local trip, pass = go({ 1 })
		trip:join({ user = 2, animal = "goose", stripe = 2, at = AISLE })
		local list = pass(5.5)
		t.ok(not heard(list, "rope"))
		list = pass(1)
		t.eq(heard(list, "rope").how, "back")
		t.ok(trip.members[2].inside)
	end)
	t.test("the horn: 3 s, then whoever is outside flies in", function()
		local trip, pass = go({ 1, 2 })
		for _ = 1, 40 do
			if trip.phase ~= "stop" then
				pass(0.5)
			end
		end
		t.eq(trip.phase, "stop")
		trip:place(2, vector.create(19, -1.5, -16))
		drive(trip, 1)
		trip:act(1, "use", "horn")
		local list = pass(12)
		t.ok(heard(list, "horn"))
		t.eq(heard(list, "rope").user, 2)
		t.eq(trip.phase, "road")
		t.ok(trip.members[2].inside)
	end)
	t.test("trouble: one alone 20 s, two 10 s, a third changes nothing", function()
		for n, want in { 20, 10, 10 } do
			local users = {}
			for i = 1, n do
				users[i] = i
			end
			local trip, pass = go(users)
			trip.leg, trip.dist = 4, 0
			trip.troubleDone, trip.dangerDone = false, true
			trip.dist = 0.5 * trip:length() - 5
			pass(4)
			t.eq(trip.phase, "trouble")
			local began, done = trip.t, nil
			for i = 1, n do
				local h = BusPlan.HANDLES[(i - 1) % 2 + 1]
				trip:place(i, h)
				trip:act(i, "hold", "work:" .. (i - 1) % 2 + 1, true)
			end
			pass(22, function()
				done = done or (trip.work and trip.work.done >= 1 and trip.t - began) or nil
			end)
			t.near(done or 99, want, 0.4, n .. " at work")
		end
	end)
	t.test("broken words from a client change nothing", function()
		local trip, pass = go({ 1, 2 })
		for _, a in
			{
				5,
				true,
				"",
				":",
				"kid:",
				"kid:x",
				"lamp:99",
				"window:0",
				"mug:7",
				"up:1",
				"up:",
				"grab:t",
				"work:9",
				string.rep("a", 60),
			}
		do
			for _, topic in { "use", "hold", "point", "doubt", "wheel", "nothing", 4 } do
				trip:act(2, topic, a, true)
				trip:act(3, topic, a, true)
			end
		end
		trip:feel(2, 0 / 0, "x", 3)
		trip:feel(2, "a", nil, nil)
		pass(3)
		t.eq(trip.phase, "road")
		t.eq(trip.speed, trip.speed)
	end)
end
