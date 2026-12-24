--!strict
-- Taking a kid or fake by the hand (no grabbing/lifting) and opening/closing the glowing Lost & Found chest anytime.
local Plain = require("./plain")
local BusPlan = Plain.BusPlan
local Sample = Plain.Sample
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")

local AISLE = vector.create(0, 0, -4)

local function onRoad(users: { number })
	local plan, secret = Sample.plan()
	local crew = {}
	for _, user in users do
		table.insert(crew, { user = user, animal = "bear", stripe = 1, at = AISLE, inside = true })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 11, parts = {}, small = {} })
	trip.wantAt = math.huge
	trip:wheel(users[1])
	local function pass(seconds: number)
		local got = {}
		for _ = 1, math.ceil(seconds / 0.1) do
			for _, event in trip:step(0.1) do
				table.insert(got, event)
			end
		end
		return got
	end
	pass(2)
	trip:wheel(nil)
	return trip, pass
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
	t.test("prompt words use plain hand-hold and chest words, never Grab or alien", function()
		t.ok(not string.find(string.lower(Words.get("act_grab")), "grab", 1, true), "act_grab has no grab")
		t.ok(not string.find(string.lower(Words.get("act_carry")), "carry", 1, true), "act_carry has no carry")
		t.ok(not string.find(string.lower(Words.get("job_grab_alien")), "grab", 1, true), "job_grab_alien has no grab")
		t.eq(Words.get("act_lid_open"), "Open")
		t.eq(Words.get("act_lid_close"), "Close")
	end)

	t.test("taking an awake kid's hand lets you walk them to another seat", function()
		local trip, pass = onRoad({ 1 })
		trip.riders[1] = {
			rider = trip.plan.legs[1].stop.waiting[1].rider,
			seat = 1,
			mood = 0.8,
			since = 0,
			busy = 0,
		} :: any
		trip:place(1, BusPlan.SEATS[1].at.Position)
		trip:act(1, "use", "take:1")
		t.eq(trip.members[1].item, "kid")
		t.eq(trip.riders[1].arms, 1)

		trip:place(1, BusPlan.SEATS[4].at.Position)
		trip:act(1, "use", "seat:4")
		local events = pass(0.2)
		t.eq(trip.members[1].item, nil)
		t.eq(trip.riders[1].arms, nil)
		t.eq(trip.riders[1].seat, 4)
		t.ok(heard(events, "seat", function(d)
			return d.id == 1 and d.seat == 4
		end))
	end)

	t.test(
		"Lost & Found chest can be opened and closed anytime; opening with a fake inside risks escape after 4 s",
		function()
			local trip, pass = onRoad({ 1 })
			-- Empty chest opens and closes cleanly
			trip:place(1, BusPlan.LOST_BOX.Position)
			trip:act(1, "use", "lid")
			local e1 = pass(0.1)
			t.eq(trip.boxOpen, true)
			t.eq(trip:state().boxOpen, true)
			t.ok(heard(e1, "lid", function(d)
				return d.open == true
			end))
			trip:act(1, "use", "lid")
			pass(0.1)
			t.eq(trip.boxOpen, false)

			-- Lead a fake to the box
			local a = trip.aliens[1]
			a.mode, a.at = "pant", BusPlan.LOST_BOX.Position
			trip:act(1, "use", "grab:" .. a.id)
			t.eq(trip.members[1].item, "alien")
			trip:act(1, "use", "box")
			pass(0.2)
			t.eq(trip.boxed, 1)
			t.eq(trip.boxOpen, false)

			-- Open with fake inside, then shut before BOX_ESCAPE -> fake stays inside
			trip:act(1, "use", "lid")
			pass(Tune.BOX_ESCAPE * 0.5)
			t.eq(trip.boxed, 1)
			trip:act(1, "use", "lid")
			pass(Tune.BOX_ESCAPE)
			t.eq(trip.boxed, 1, "shutting quickly keeps the fake boxed")

			-- Open with fake inside and leave open past BOX_ESCAPE -> fake pops back out, trip never ends
			trip:act(1, "use", "lid")
			local e2 = pass(Tune.BOX_ESCAPE + 0.5)
			t.eq(trip.boxed, 0, "fake climbed back out")
			t.eq(trip.boxOpen, false)
			t.eq(a.mode, "pant", "escaped fake is loose to be led back in")
			t.eq(trip.over, nil, "never loses the trip")
			t.ok(heard(e2, "plop", function(d)
				return d.id == a.id
			end))
		end
	)
end
