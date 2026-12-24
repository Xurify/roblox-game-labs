--!strict
-- Refusing a kid or fake at the bus door, and driving away as the safe choice.
local Plain = require("./plain")
local BusPlan = Plain.BusPlan
local Sample = Plain.Sample
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")

local AISLE = vector.create(0, 0, -4)

local function atStop(users: { number })
	local plan, secret = Sample.plan()
	local crew = {}
	for _, user in users do
		table.insert(crew, { user = user, animal = "bear", stripe = 1, at = AISLE, inside = true })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 7, parts = {}, small = {} })
	trip.wantAt = math.huge
	trip:wheel(users[1])
	local log = {}
	local function pass(seconds: number)
		local got = {}
		for _ = 1, math.ceil(seconds / 0.1) do
			for _, event in trip:step(0.1) do
				table.insert(log, event)
				table.insert(got, event)
			end
		end
		return got
	end
	pass(2) -- leave workshop -> road leg 1
	trip.dist = trip:length() - 2
	pass(2) -- arrive at stop 1 (shelter: real kids 1, 2; fake 3)
	assert(trip.phase == "stop", "expected stop phase, got " .. trip.phase)
	return trip, pass, log
end

local function heard(events: { any }, topic: string, predicate: ((any) -> boolean)?): any
	for _, event in events do
		if event[1] == topic and (not predicate or predicate(event[2])) then
			return event[2]
		end
	end
	return nil
end

return function(t: any)
	t.test("refused real kid never boards, is tracked as missed/complaint, and never ends the trip", function()
		local trip, pass = atStop({ 1 })
		trip:place(1, BusPlan.CARD_SPOTS[1])
		trip:act(1, "use", "stop:1")
		local events = pass(0.2)
		local refuse = heard(events, "refuse", function(d)
			return d.id == 1
		end)
		t.ok(refuse ~= nil, "refuse event sent")
		t.eq(refuse.fake, false, "real kid")
		t.eq(refuse.by, 1)
		t.eq(trip.riders[1], nil, "refused real kid is not on board")
		t.eq(trip.members[1].spitTill, nil, "real kid does not spit")
		t.ok(table.find(trip.missed, "kid_01") ~= nil, "real kid recorded in missed")
		t.ok(#(trip :: any).upset >= 1, "fair school complaint recorded")
		t.eq(trip.over, nil, "never ends the trip")

		-- Even waving again or sounding the horn never lets the refused kid board
		trip:act(1, "use", "wave:1")
		trip:place(1, AISLE)
		trip:wheel(1)
		trip:act(1, "use", "horn")
		pass(Tune.HORN + 2)
		t.eq(trip.phase, "road")
		t.eq(trip.riders[1], nil, "refused real kid still never boarded after horn")
	end)

	t.test("refused fake never boards, spits only on whoever pressed Stop, and drops its card", function()
		local trip, pass = atStop({ 1, 2, 3 })
		trip:place(1, BusPlan.CARD_SPOTS[3])
		trip:place(2, BusPlan.CARD_SPOTS[2])
		trip:place(3, AISLE)

		-- Too far away is rejected by the server
		trip:act(3, "use", "stop:3")
		t.eq(trip.spots[3] ~= nil, true, "out-of-reach player cannot stop card")
		t.eq(trip.members[3].spitTill, nil)

		-- Player 1 at the door presses Stop on the fake (id 3)
		trip:act(1, "use", "stop:3")
		local events = pass(0.2)
		local refuse = heard(events, "refuse", function(d)
			return d.id == 3
		end)
		t.ok(refuse ~= nil, "refuse event sent for fake")
		t.eq(refuse.fake, true)
		t.eq(refuse.by, 1)
		t.eq(trip.riders[3], nil, "refused fake never boards")
		t.eq(trip.aliens[1].mode, "gone", "refused fake leaves and is gone")
		t.eq(#trip:state().exposed, 0, "refused fake is not loose inside the bus")
		t.ok(trip.members[1].spitTill ~= nil and trip.members[1].spitTill > trip.t, "stopper gets spat on")
		t.eq(trip.members[2].spitTill, nil, "teammate does not get spat on")
		t.eq(trip.members[3].spitTill, nil, "distant teammate does not get spat on")
		t.ok(table.find(trip.cards, "kid_08") ~= nil, "fake drops the real kid's card")
		t.eq(trip.over, nil, "never ends the trip")
	end)

	t.test("driving away while kids and a fake are still outside: nobody spits, nobody boards", function()
		for _, users in { { 1 }, { 1, 2 } } do
			local trip, pass, log = atStop(users)
			-- Everyone stays inside; driver sits at the wheel and drives off without touching cards
			for _, user in users do
				trip:place(user, AISLE)
			end
			trip:wheel(users[1])
			pass(Tune.SHUT + 1.5)
			t.eq(trip.phase, "road", "bus drove away from stop")
			t.eq(next(trip.riders), nil, "nobody boarded when driving away")
			t.eq(trip.aliens[1].mode, "gone", "fake stayed behind")
			t.eq(#trip:state().exposed, 0, "no loose fake on board")
			t.eq(heard(log, "refuse"), nil, "nobody spat when driving away")
			for _, user in users do
				t.eq(trip.members[user].spitTill, nil, "no crew member spat on")
			end
		end
	end)
end
