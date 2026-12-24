-- Candy jar any time: take from jar in any phase, hand to kids on the bus or at a stop, jar limits & refill, fake reaction, 1-4 players
local Plain = require("./plain")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Follow = require("../src/shared/Sim/Follow")
local BusPlan = Plain.BusPlan

local function makeTrip(players: number, parts: { [string]: boolean }?)
	local plan, secret = Plain.Sample.show()
	local crew = {}
	for user = 1, players do
		table.insert(crew, { user = user, animal = "bear", stripe = user, at = vector.create(2.5, 0, -19.5) })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 10, seed = 7, parts = parts })
	for user = 1, players do
		trip:place(user, vector.create(2.5, 0, -19.5))
	end
	return trip
end

local function drainEvents(trip: any): { any }
	local out = trip.out
	trip.out = {}
	return out
end

local function findEvent(events: { any }, topic: string): any
	for i = #events, 1, -1 do
		if events[i][1] == topic then
			return events[i][2]
		end
	end
	return nil
end

return function(t)
	t.test(
		"take candy from the jar in every trip phase (workshop, stop, road moving/stopped, trouble, caught)",
		function()
			local trip = makeTrip(1)
			local jarStand = vector.create(2.5, 0, -19.5)
			for _, case in
				{
					{ phase = "workshop", speed = 0 },
					{ phase = "stop", speed = 0 },
					{ phase = "road", speed = 0 },
					{ phase = "road", speed = 46 },
					{ phase = "trouble", speed = 0 },
					{ phase = "caught", speed = 15 },
				}
			do
				trip.phase = case.phase
				trip.speed = case.speed
				trip:place(1, jarStand)
				local before = (trip :: any).candy
				trip:act(1, "use", "jar")
				t.eq(trip.members[1].item, "candy", "took candy in " .. case.phase .. " speed=" .. case.speed)
				t.eq((trip :: any).candy, before - 1, "jar count decremented in " .. case.phase)
				-- Put candy back into the jar
				trip:act(1, "use", "jar")
				t.eq(trip.members[1].item, nil, "put candy back in " .. case.phase)
				t.eq((trip :: any).candy, before, "jar count restored in " .. case.phase)
			end
		end
	)

	t.test("server validates distance, wall line-of-sight, and held candy", function()
		local trip = makeTrip(1)
		trip.phase = "road"
		trip.door = false
		trip.riders[1] = {
			rider = { id = 1, kid = "kid_01", kind = "hare", look = 1, home = "fam_01" },
			seat = 1,
			mood = 0.5,
			since = 0,
			busy = 0,
		} :: any

		-- Cannot take from jar when far away in the back of the bus
		trip:place(1, vector.create(0, 0, 15))
		trip:act(1, "use", "jar")
		t.eq(trip.members[1].item, nil, "refused jar from back of bus")
		t.eq((trip :: any).candy, Tune.CANDY)

		-- Cannot grab candy through the front windscreen from outside
		trip:place(1, vector.create(2.8, -1.5, -25.2))
		trip:act(1, "use", "jar")
		t.eq(trip.members[1].item, nil, "refused jar through windscreen")
		t.eq((trip :: any).candy, Tune.CANDY)

		-- Cannot hand candy to a kid without holding a candy
		trip:place(1, BusPlan.SEATS[1].at.Position + vector.create(3, 0, 0))
		trip:act(1, "use", "candy:1")
		t.eq(trip.riders[1].mood, 0.5, "refused candy hand-off when empty-handed")
		t.eq((trip :: any).candy, Tune.CANDY)

		-- Take a candy properly, then try handing from too far away
		trip:place(1, vector.create(2.5, 0, -19.5))
		trip:act(1, "use", "jar")
		t.eq(trip.members[1].item, "candy")
		trip:place(1, vector.create(0, 0, 18))
		trip:act(1, "use", "candy:1")
		t.eq(trip.members[1].item, "candy", "still holding candy when kid out of reach")
		t.eq(trip.riders[1].mood, 0.5, "mood unchanged when out of reach")

		-- Sitting at the wheel returns held candy to the jar cleanly
		trip:place(1, vector.create(-4, 0, -17))
		trip:act(1, "wheel", true)
		t.eq(trip.members[1].item, nil)
		t.eq((trip :: any).candy, Tune.CANDY, "returning to wheel puts candy back in jar")
	end)

	t.test(
		"handing candy helps matching wishes, gives a small lift otherwise, and keeps candy_calm duo working",
		function()
			local trip = makeTrip(2)
			trip.phase = "road"
			trip.speed = 40
			trip.driver = 2
			trip.riders[1] = {
				rider = { id = 1, kid = "kid_01", kind = "hare", look = 1, home = "fam_01" },
				seat = 1,
				mood = 0.5,
				want = "scared",
				since = 0,
				busy = 0,
			} :: any
			trip.riders[2] = {
				rider = { id = 2, kid = "kid_02", kind = "fox", look = 2, home = "fam_01" },
				seat = 2,
				mood = 0.5,
				want = "cold",
				since = 0,
				busy = 0,
			} :: any
			trip.riders[3] = {
				rider = { id = 3, kid = "kid_03", kind = "hedgehog", look = 3, home = "fam_02" },
				seat = 3,
				mood = 0.5,
				gripes = { "dark" },
				since = 0,
				busy = 0,
			} :: any

			-- 1. Matching wish ("scared"): clears wish and gives full Tune.CARE lift
			trip:place(1, vector.create(2.5, 0, -19.5))
			trip:act(1, "use", "jar")
			trip:place(1, BusPlan.SEATS[1].at.Position + vector.create(3, 0, 0))
			drainEvents(trip)
			trip:act(1, "use", "candy:1")
			t.eq(trip.members[1].item, nil)
			t.eq(trip.riders[1].want, nil, "candy calms a scared kid")
			t.near(trip.riders[1].mood, 0.5 + Tune.CARE, 0.001)

			-- 2. Non-matching wish ("cold"): small mood lift, physical wish stays so blankets still matter
			trip:place(1, vector.create(2.5, 0, -19.5))
			trip:act(1, "use", "jar")
			trip:place(1, BusPlan.SEATS[2].at.Position + vector.create(3, 0, 0))
			trip:act(1, "use", "candy:2")
			t.eq(trip.riders[2].want, "cold", "cold kid still needs a blanket")
			t.near(trip.riders[2].mood, 0.5 + Tune.CANDY_MOOD, 0.001)

			-- Repeat candy on same kid gives smaller lift
			trip:place(1, vector.create(2.5, 0, -19.5))
			trip:act(1, "use", "jar")
			trip:place(1, BusPlan.SEATS[2].at.Position + vector.create(3, 0, 0))
			trip:act(1, "use", "candy:2")
			t.near(trip.riders[2].mood, 0.5 + Tune.CANDY_MOOD + Tune.CANDY_REPEAT_MOOD, 0.001)

			-- 3. Complaining kid while moving with another player driving triggers candy_calm duo moment
			trip:place(1, vector.create(2.5, 0, -19.5))
			trip:act(1, "use", "jar")
			trip:place(1, BusPlan.SEATS[3].at.Position + vector.create(-3, 0, 0))
			drainEvents(trip)
			trip:act(1, "use", "candy:3")
			local events = drainEvents(trip)
			t.eq(#(trip.riders[3].gripes or {}), 0, "complaint forgiven")
			t.eq(trip.riders[3].sweet, true)
			local duo = findEvent(events, "duo")
			t.ok(duo ~= nil and duo.tag == "candy_calm", "candy_calm duo moment still fires")
		end
	)

	t.test("handing candy to a waiting kid at a stop boosts their mood on boarding, and flags fakes", function()
		local trip = makeTrip(1)
		trip.phase = "stop"
		trip.leg = 1
		trip.door = true
		local fakeId = trip.aliens[1].id
		local honestWait = {
			rider = { id = 901, kid = "kid_05", kind = "duckling", look = 1, home = "fam_01" },
			card = {},
		}
		local fakeWait = {
			rider = { id = fakeId, kid = "kid_06", kind = "hare", look = 2, home = "fam_01" },
			card = {},
		}
		trip.spots = {
			[1] = { w = honestWait, since = 0, stopped = false },
			[2] = { w = fakeWait, since = 0, stopped = false },
		}
		trip.queue = {}

		-- Take candy inside, walk out through open door to card spot 1 (honest kid)
		trip:place(1, vector.create(2.5, 0, -19.5))
		trip:act(1, "use", "jar")
		trip:place(1, BusPlan.CARD_SPOTS[1] + vector.create(-2, 0, 0))
		drainEvents(trip)
		trip:act(1, "use", "candy:901")
		local evHonest = findEvent(drainEvents(trip), "candy")
		t.ok(evHonest ~= nil and evHonest.fake == false, "honest waiting kid reacted normally")
		t.eq(trip.members[1].item, nil)
		-- Wave honest kid on board and check mood boost carried over
		trip:act(1, "use", "wave:901")
		t.ok(trip.riders[901] ~= nil, "waiting kid boarded")
		t.near(trip.riders[901].mood, 0.7 + Tune.CANDY_MOOD, 0.001)

		-- Take another candy and hand to fake waiting at spot 2
		trip:place(1, vector.create(2.5, 0, -19.5))
		trip:act(1, "use", "jar")
		trip:place(1, BusPlan.CARD_SPOTS[2] + vector.create(-2, 0, 0))
		drainEvents(trip)
		trip:act(1, "use", "candy:" .. fakeId)
		local evFake = findEvent(drainEvents(trip), "candy")
		t.ok(evFake ~= nil and evFake.fake == true, "fake at stop flagged for greedy gobble")
	end)

	t.test("fake seated on the bus reacts with fake=true and jar limits/slow refill work across 4 players", function()
		local trip = makeTrip(4)
		-- Leave workshop normally so leg 1 road state is fully initialized
		trip:place(2, vector.create(-4, 0, -17))
		trip:act(2, "wheel", true)
		for _ = 1, 25 do
			trip:step(0.2)
			if trip.phase == "road" then
				break
			end
		end
		trip:act(2, "wheel", false)
		t.eq(trip.phase, "road")
		local fakeAlien = trip.aliens[1]
		trip.riders[fakeAlien.id] = {
			rider = { id = fakeAlien.id, kid = "kid_01", kind = "hare", look = 1, home = "fam_01" },
			seat = 1,
			mood = 0.6,
			alien = fakeAlien,
			since = 0,
			busy = 0,
		} :: any

		-- Four players each take a candy from the 5-candy jar -> 1 left in jar
		for user = 1, 4 do
			trip:place(user, vector.create(2.5, 0, -19.5))
			trip:act(user, "use", "jar")
			t.eq(trip.members[user].item, "candy", "player " .. user .. " holds candy")
		end
		t.eq((trip :: any).candy, Tune.CANDY - 4)

		-- Holding candies in paws does not let refill exceed cap (4 held + 1 in jar == 5 cap)
		for _ = 1, (Tune.CANDY_BACK + 5) * 2 do
			trip:step(0.5)
		end
		t.eq((trip :: any).candy, Tune.CANDY - 4, "total candies in jar + paws never exceeds cap")

		-- Player 1 hands candy to disguised fake -> fake=true, 4 total left -> starts slow refill
		trip:place(1, BusPlan.SEATS[1].at.Position + vector.create(3, 0, 0))
		drainEvents(trip)
		trip:act(1, "use", "candy:" .. fakeAlien.id)
		local ev = findEvent(drainEvents(trip), "candy")
		t.ok(ev ~= nil and ev.fake == true, "seated fake flagged for greedy gobble")
		t.eq(fakeAlien.known, true)

		-- Drain the remaining candy from the jar by player 1
		trip:place(1, vector.create(2.5, 0, -19.5))
		trip:act(1, "use", "jar")
		t.eq((trip :: any).candy, 0, "jar is now empty")
		-- Handing it out and trying to grab when jar is empty fails
		trip:place(1, BusPlan.SEATS[1].at.Position + vector.create(3, 0, 0))
		trip:act(1, "use", "candy:" .. fakeAlien.id)
		trip:place(1, vector.create(2.5, 0, -19.5))
		trip:act(1, "use", "jar")
		t.eq(trip.members[1].item, nil, "empty jar refuses take")

		-- After Tune.CANDY_BACK seconds, exactly 1 candy refills
		local state = trip:state()
		t.eq(state.candy, 0)
		for _ = 1, (Tune.CANDY_BACK + 2) * 2 do
			local stepEvents = trip:step(0.5)
			for _, e in stepEvents do
				if not e[3] then
					Follow.replay(state, e[1], e[2])
				end
			end
		end
		t.eq((trip :: any).candy, 1, "one candy refilled after CANDY_BACK seconds")
		t.eq(state.candy, 1, "Follow synced refilled jar count")
	end)
end
