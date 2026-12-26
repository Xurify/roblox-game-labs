--!nocheck
-- Trips without an end (docs/decisions-endless.md): big and quiet trips, what gets harder, who hands over what, the stories after
-- trip 20 and the record.
local Plain = require("./plain")
local Course = require("../src/shared/Sim/Course")
local Crews = require("../src/shared/Sim/Crews")
local Hand = require("../src/shared/Sim/Hand")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Record = require("../src/shared/Sim/Record")
local Rng = require("../src/shared/Sim/Rng")
local Run = require("../src/shared/Sim/Run")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Small = require("../src/shared/Sim/Small")
local Stories = require("../src/shared/Sim/Stories")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Twists = require("../src/shared/Sim/Twists")
local Words = require("../src/shared/Words")
local BusPlan = Plain.BusPlan
local DRIVE = BusPlan.DRIVE

return function(t)
	local function make(trip, seed, players, env)
		local plan, secret = Plan.make({ seed = seed, trip = trip, players = players or 1, parts = {} })
		local crew = {}
		for i = 1, players or 1 do
			crew[i] = { user = i, animal = "bear", stripe = i, inside = true, at = BusPlan.IN }
		end
		local o = table.clone(env or {})
		o.bus, o.now, o.seed = BusPlan, 0, seed
		return Trip.new(plan, secret, crew, o), plan, secret
	end
	local function run(number, datas)
		local r = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 11, now = 0 })
		for i, data in datas do
			data.trips, data.reached = math.max(1, data.trips), 61
			r:join(i, data)
			r:place(i, BusPlan.HAND)
		end
		r:begin((number - 1) // 5 * 5 + 1)
		r.number = number
		r:prepare()
		return r
	end
	local function steps(r, seconds, each)
		local all = {}
		for _ = 1, seconds * 10 do
			if each then
				each(r)
			end
			for _, e in r:step(0.1) do
				table.insert(all, e)
			end
		end
		return all
	end

	-- ------------------------------------------------------------ up and down
	t.test(
		"every fifth trip is a big one for ever, after 20 they take turns, and between two of them one is quiet",
		function()
			local last
			for trip = 1, 400 do
				local big = Course.big(trip)
				t.eq(big ~= nil, trip % 5 == 0, "trip " .. trip)
				if big and trip > 20 then
					t.ok(big ~= last, "the same one twice in a row")
					last = big
				end
			end
			for from = 5, 400, 5 do
				local n = 0
				for trip = from + 1, from + 4 do
					n += Course.quiet(trip) and 1 or 0
				end
				t.eq(n, 1, "quiet trips after " .. from)
			end
			local seen = {}
			for trip = 25, 40, 5 do
				seen[Course.big(trip)] = true
			end
			for _, big in { "ways", "marge", "nine", "boss" } do
				t.ok(seen[big], big .. " never comes")
				t.ok(Words.has("rad_big_" .. big), big)
			end
		end
	)
	-- lightning in the storm of this trip: 20 s at the kerb, and what it costs somebody who sits at the wheel
	local function struck(trip, seed)
		local x, plan = make(trip, seed, 2)
		for i, l in plan.legs do
			if l.wave then
				Trip.legStart(x, i)
				x.driver, x.speed = 1, DRIVE
				for _ = 1, 200 do
					x.lead, x.dist = 60, l.wave.from * x:length() + 1
					x.members[1].at = BusPlan.DRIVER.Position
					x:step(0.1)
				end
				t.ok(x.waving, "not in the storm")
			end
		end
		return x.members[1].courage < 100
	end
	t.test("a quiet trip has no danger and no twist. After trip 20 its storm is short, without lightning", function()
		for seed = 1, 30 do
			for _, trip in { 8, 13, 18, 23, 28, 43, 58 } do
				local _, plan, secret = make(trip, seed * 71, 2)
				t.eq(plan.quiet, true)
				t.eq(plan.twists, nil)
				local troubles, storm, dives = 0, nil, false
				for _, l in plan.legs do
					t.eq(l.danger, nil, "a danger")
					troubles += l.trouble and 1 or 0
					if l.wave then
						storm, dives = l.seconds, l.turn ~= nil
					end
				end
				t.ok(troubles <= 1, troubles .. " things on the road")
				t.eq(#secret.aliens, 2)
				if trip > 20 then
					-- the same storm on any other trip: 60 seconds, or 75 with a dive behind it
					t.ok(storm < (if dives then 75 else 60), "the storm is as long as ever")
				end
			end
		end
		for seed = 1, 6 do
			t.ok(struck(24, seed * 71), "nothing on an ordinary trip, so this proves nothing")
			t.eq(struck(23, seed * 71), false, "lightning")
		end
	end)

	-- ------------------------------------------------------------ the big ones
	t.test("every vehicle comes exactly on the big trip that is for it, the blimp takes turns on the others", function()
		for trip = 21, 200 do
			t.eq(#SkyWay.ways(trip) == 3, Course.big(trip) == "ways", "trip " .. trip)
		end
	end)
	t.test(
		"trip 25: sky, street, boat and submarine in one trip, always down on a street where the bus stands",
		function()
			for seed = 1, 60 do
				local _, plan = make(25, seed * 37, seed % 4 + 1)
				local ways, school, lands = {}, nil, {}
				for i, l in plan.legs do
					ways[l.water] = true
					school = l.stop.kind == "school" and i or school
					lands[l.land] = true
					if l.land == "SKY" then
						t.eq(#l.bumps, 0, "a hole in the air")
						t.ok(not l.trouble or l.trouble.id ~= "mud", "mud in the air")
						local streets = SkyWay.streets(l)
						t.eq(SkyWay.height(streets, l.seconds * DRIVE), 0, "it hangs above its stop")
						if l.change and l.change.to == "dry" then
							t.ok(
								l.change.at * l.seconds * DRIVE + 5 * DRIVE < l.seconds * DRIVE,
								"wheels before the stop"
							)
						end
					else
						t.ok(l.water ~= "air", "in the air over a normal road")
					end
					if l.danger and l.danger.id == "lanternfish" then
						t.eq(l.water, "dive", "a lantern fish out of the water")
					end
					t.ok(not (l.wave and l.water == "air"))
				end
				for _, way in { "dry", "air", "boat", "dive" } do
					t.ok(ways[way], "no " .. way .. ", seed " .. seed)
				end
				t.eq(plan.legs[school].stop.level, "air", "the school is up there")
				t.eq(plan.legs[school + 1].stop.level, "dry", "and on the next road it comes down")
				t.eq(plan.legs[#plan.legs].stop.kind, "workshop")
			end
		end
	)
	for _, players in { 1, 2, 4 } do
		t.test("simulated crews of " .. players .. " finish the big trips", function()
			for _, trip in { 25, 30, 35, 40 } do
				local won, runs = 0, 3
				for i = 1, runs do
					local modes = {}
					local r = Crews.play({
						bus = BusPlan,
						sample = Plain.Sample.plan,
						styles = table.create(players, "sharp"),
						trips = 1,
						seed = i * 71 + trip,
						from = trip,
						hear = function(e)
							if e[1] == "mode" and e[2].pull == "done" then
								modes[e[2].to] = true
							end
						end,
					})
					won += r.trips
					if trip == 25 and r.trips == 1 then
						t.ok(modes.air and modes.dry and modes.boat and modes.dive, "a vehicle was left out")
					end
				end
				t.ok(won >= 2, "trip " .. trip .. ": " .. won .. " of " .. runs)
			end
		end)
	end
	t.test("trip 35: the kids of bus nine get on with us, all of them real, and everybody has a seat", function()
		for seed = 1, 60 do
			local players = seed % 4 + 1
			local x, plan, secret = make(35, seed * 41, players)
			local on, stop, before = {}, nil, 0
			local fake = {}
			for _, a in secret.aliens do
				fake[a.rider] = true
			end
			for _, l in plan.legs do
				for _, k in l.wave and l.wave.kids or {} do
					on[k.wait.rider.id] = k.wait.rider
				end
				for _, w in l.stop.waiting do
					on[w.rider.id] = w.rider
				end
				if l.stop.nine then
					stop = l.stop
					t.eq(l.stop.kind, "rescue")
					for _, w in l.stop.waiting do
						t.ok(not fake[w.rider.id], "a fake on bus nine")
						t.eq(w.card.kid, w.rider.kid)
					end
				end
				local n = 0
				for id, r in on do
					n += 1
					if l.stop.kind == "lantern" or l.stop.home == r.home then
						on[id] = nil
					end
				end
				before = math.max(before, n)
			end
			t.ok(before <= 12, before .. " on 12 seats")
			t.eq(next(on), nil, "somebody is still on board at the end")
			t.ok(stop and #stop.waiting >= 2, "nobody comes over, seed " .. seed)
			t.ok(x.tune.PAY.rescue < Tune.PAY.rescue and x.tune.RESCUE < Tune.RESCUE, "five times the reward")
			t.eq(x.tune.PAY.kid, Tune.PAY.kid)
		end
	end)
	t.test(
		"trip 30: Marge says it herself, her count tells of a fake on board, and one cocoa warms everybody",
		function()
			local x, plan = make(30, 77, 2)
			t.eq(plan.big, "marge")
			t.eq(x.tale, nil, "nobody else has something to tell")
			t.ok(x:state().marge, "whoever joins later sees her")
			Trip.legStart(x, 2)
			for _, l in plan.legs do
				for _, w in l.stop.kind == "school" and l.stop.waiting or {} do
					Trip.board(x, w, "walk")
				end
			end
			local function count()
				x.out = {}
				Trip.PIECES.turns.leg(x)
				local n, by
				for _, e in x.out do
					n = e[1] == "marge" and e[2] or n
					by = e[1] == "say" and e[2] or by
				end
				return n, by
			end
			local real, fakes = 0, 0
			for _, r in x.riders do
				real += r.alien and 0 or 1
				fakes += r.alien and 1 or 0
			end
			t.eq(fakes, 1)
			local n, by = count()
			t.eq(n.n, real + 1)
			t.eq(n.odd, true)
			t.eq(by.by, "marge")
			for id, r in x.riders do
				x.riders[id] = if r.alien then nil else r
			end
			n = count()
			t.eq(n.n, real)
			t.eq(n.odd, false)
			-- her cocoa
			local m = x.members[1]
			m.item, m.courage, x.members[2].courage = "cocoa", 40, 40
			x:place(1, vector.create(0, 0, 20))
			x:act(1, "use", "marge")
			t.eq(m.item, "cocoa", "from the other end of the bus")
			x:place(1, BusPlan.IN)
			x:act(1, "use", "marge")
			t.eq(m.item, nil)
			t.ok(m.courage > 40 and x.members[2].courage > 40, "it warms everybody")
			m.item = "cocoa"
			x:act(1, "use", "marge")
			t.eq(m.item, "cocoa", "one is enough")
			-- the radio is quiet
			x.out = {}
			Trip.PIECES.gossip = nil
			x.lead, x.low, x.phase, x.driver, x.dist = 14, false, "road", 1, 20
			for _, e in x:step(0.1) do
				t.ok(e[1] ~= "say" or e[2].by ~= "radio", "she is on the radio and in the bus")
			end
		end
	)
	t.test("after trip 20 the boss comes only when it is his turn, and then he looks twice", function()
		for trip = 21, 80 do
			local x = make(trip, trip * 13, 1, { trainee = "driver" })
			t.eq(x.bossLeg ~= nil, trip % 20 == 0, "trip " .. trip)
		end
		for trip = 5, 20, 5 do
			t.ok(make(trip, trip * 13, 1, { trainee = "driver" }).bossLeg, "as always on trip " .. trip)
		end
		local on = 0
		for seed = 1, 4 do
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "sharp", "sharp" },
				trips = 1,
				seed = seed * 5,
				from = 40,
				hear = function(e)
					on += e[1] == "boss" and e[2].step == "on" and 1 or 0
				end,
			})
		end
		t.ok(on >= 6 and on <= 8, on .. " visits on four inspections")
		-- on some trips there is only one road free enough for him
		local twice = 0
		for seed = 1, 60 do
			local x = make(40, seed * 13, 1, { trainee = "driver" })
			local first = x.bossLeg
			x.leg, x.again, x.bossLeg = first, false, nil
			Trip.PIECES.boss.plan(x)
			twice += x.bossLeg and 1 or 0
		end
		t.ok(twice >= 40, "twice on " .. twice .. " of 60 trips")
	end)

	-- ------------------------------------------------------------ harder, one thing at a time
	t.test("from trip 26 on one thing gets harder after every big trip, and after the last one nothing more", function()
		local kinds = {}
		for i, step in Tune.LATE do
			t.eq(step.from, 21 + 5 * i, "right after a big trip")
			t.ok(Words.has(step.line))
			kinds[step.kind] = true
			if i > 1 then
				t.ok(#Course.steps(step.from, Tune) == #Course.steps(step.from - 1, Tune) + 1)
			end
		end
		t.ok(kinds.time and kinds.both and kinds.see, "more to see through, less time, two things at once")
		local last = Tune.LATE[#Tune.LATE].from
		-- the steps alone, without what is taken off for the pair of vehicles
		local bare = setmetatable({ WAY_LATE = {} }, { __index = Tune }) :: any
		for players = 1, 4 do
			local before = math.huge
			for _, trip in { 26, 41, 56 } do -- the pair with something taken off: it gets harder all the same
				t.eq(table.concat(SkyWay.ways(trip), "+"), "air+dive")
				local pace = Course.over(trip, Tune).pace(trip, players, 0)
				t.ok(pace < before, "easier again on trip " .. trip)
				before = pace
			end
			before = math.huge
			for trip = 22, last, 5 do
				local tune = Course.over(trip, bare)
				local pace = tune.pace(trip, players, 0)
				t.ok(pace <= before + 1e-9, "easier again on trip " .. trip)
				t.ok(tune.jobs(players, 0) >= Tune.jobs(players, 0))
				before = pace
			end
			local a, b = Course.over(last + 1, bare), Course.over(last + 201, bare)
			t.near(a.pace(last + 1, players, 0), b.pace(last + 201, players, 0), 1e-9, "it never stops getting harder")
			t.eq(a.jobs(players, 1), b.jobs(players, 1))
		end
		for trip = 1, 22 do
			if not Course.quiet(trip) then
				t.eq(Course.over(trip, Tune), Tune, "trip " .. trip .. " was changed")
			end
		end
	end)
	t.test(
		"a very good crew of four wins trip 57 about every other time, a normal one trip 24 nearly always",
		function()
			local function wins(style, trip, runs)
				local won = 0
				for i = 1, runs do
					won += Crews.play({
						bus = BusPlan,
						sample = Plain.Sample.plan,
						styles = table.create(4, style),
						trips = 1,
						seed = i * 53 + trip,
						from = trip,
					}).trips
				end
				return won
			end
			local won = wins("sharp", 57, 16)
			t.ok(won >= 4 and won <= 12, won .. " of 16") -- scripts/endless plays more of them
			t.ok(wins("careful", 24, 8) >= 7)
		end
	)
	t.test("the blimp and the submarine together are not harder in the end than the other pairs", function()
		local won = 0
		for i = 1, 21 do
			local trip = 56 + i % 3 * 3 -- 56, 59, 62
			t.eq(table.concat(SkyWay.ways(trip), "+"), "air+dive")
			won += Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = table.create(4, "sharp"),
				trips = 1,
				seed = i * 53 + trip,
				from = trip,
			}).trips
		end
		t.ok(won >= 7 and won <= 17, won .. " of 21") -- 4 without Tune.WAY_LATE
	end)
	t.test("the board at the depot tells the truth: each sign is what the trip will be", function()
		for seed = 1, 20 do
			local list = Twists.ahead(Rng, seed * 91, 22)
			t.eq(#list, 5)
			for i, sign in list do
				local plan = Plan.make({ seed = seed * 91, trip = 21 + i, players = 2, parts = {} })
				t.eq(sign.trip, 21 + i)
				t.eq(sign.big, plan.big)
				if plan.twists and not plan.big then
					t.eq(table.concat(sign.signs, " "), table.concat(plan.twists, " "))
				elseif plan.quiet then
					t.eq(sign.signs[1], "quiet")
				end
				t.ok(#sign.signs >= 1 and #sign.signs <= 2)
			end
		end
		t.eq(#run(4, { Profile.new() }).trip.plan.ahead, 5, "on every trip")
	end)

	-- ------------------------------------------------------------ somebody hands it over
	t.test("each new thing is held out once, only to those who do not have it, and taken where they stand", function()
		local ids = {}
		for _, g in Hand.LIST do
			t.ok(not ids[g.id], g.id .. " twice")
			t.ok(g.trip >= 1 and g.trip <= 20 and Words.has(g.line), g.id)
			ids[g.id] = true
		end
		local a, b = Profile.new(), Profile.new()
		b.given = { pump = true, pencils = true }
		local r = run(2, { a, b })
		local function held(user)
			r:hello(user)
			local id
			for _, e in r:step(0.01) do
				id = e[1] == "state" and e[3] == user and e[2].you.hand or id
			end
			return id
		end
		t.eq(held(1), "pump")
		t.eq(held(2), nil, "who has it is not asked again")
		r:place(1, vector.create(0, 0, 15))
		r:act(1, "use", "hand:take")
		t.eq(a.given.pump, nil, "from the back of the bus")
		r:place(1, BusPlan.HAND)
		r:act(1, "use", "hand:take")
		t.eq(a.given.pump, true)
		t.eq(held(1), "pencils", "then the next one")
		r:act(1, "use", "hand:take")
		r:act(1, "use", "hand:take")
		t.eq(held(1), nil)
		local back = Profile.read(a)
		t.ok(back.given.pump and back.given.pencils, "saved")
		t.eq(Profile.read({ v = 2, given = { nonsense = true, pump = 1 } }).given.nonsense, nil)
	end)
	t.test("whoever drives off without it has it all the same, and nobody waits", function()
		local data = Profile.new()
		local r = run(5, { data })
		r:place(1, BusPlan.DRIVER.Position)
		r:act(1, "wheel", true)
		local left
		steps(r, 6, function()
			left = left or r.trip.phase == "road" and r.now
		end)
		t.ok(left, "the bus left")
		t.ok(data.given.stamp and data.given.broom, "both are on the bus")
	end)

	-- ------------------------------------------------------------ stories
	t.test("one table for all stories: each has a first trip, a last one, somebody, and an end", function()
		local ids = {}
		for _, w in Small.WHEN do
			t.ok(w.till >= w.from and w.who ~= "" and w.last ~= "" and w.stays ~= "", w.id)
			ids[w.id] = true
		end
		for id, list in Stories.LIST do
			t.ok(ids[id] or #list == 0, id .. " is not in the table")
		end
		for id, list in Small.LIST do
			t.ok(#list >= 3 and #list <= 5, id)
			t.eq(Small.when(id).from > 20, true)
		end
	end)
	-- whole careers without driving: each trip is planned, and what is planned gets told
	local function career(seed, from, till, kept, each)
		for number = from, till do
			local x
			for dice = 0, Run.DRAWS do -- as Run.prepare does it
				x = make(number, seed * 7 + (number - 1) // 5 * 65 + dice * 7907, seed % 4 + 1, {
					stories = kept.stories,
					trainee = kept.trainee,
					choice = kept.choice,
					lastly = kept.lastly,
					fakes = number > 20 and "back" or nil,
				})
				if not Stories.waits(x) then
					break
				end
			end
			kept.lastly = nil
			if x.bossLeg and Stories.asks(x) then
				kept.trainee = "driver"
			elseif x.tale then
				local id, n = x.tale.id, x.tale.n
				kept.stories[id], kept.lastly = n, id
				kept.choice = id == "nika" and n == 4 and "keep" or kept.choice
				each(number, id, n)
			end
		end
	end
	t.test("Nika's story ends before trip 20, then the small ones follow one at a time and all of them end", function()
		local ends, late = {}, 0
		for seed = 1, 40 do
			local kept = { stories = { ira = 1 } }
			local open
			career(seed, 2, 75, kept, function(number, id, n)
				if id == "nika" and n == 6 then
					table.insert(ends, number)
				end
				if number > 20 and not Small.FAMILY[id] and not Small.BESIDE[id] then
					t.ok(not open or open == id, `{id} begins while {open} is not told`)
					open = if n < Stories.many(id) then id else nil
				end
				t.ok(not Small.LIST[id] or number > 20)
			end)
			for id in Small.LIST do
				late += (kept.stories[id] or 0) < 4 and 1 or 0
			end
		end
		table.sort(ends)
		t.eq(#ends, 40)
		t.ok(ends[20] <= 18, "half of the crews hear the end by trip " .. ends[20])
		t.ok(ends[36] <= 19, "nine of ten by trip " .. ends[36])
		t.eq(late, 0, "a small story without an end")
	end)
	t.test("when everything is told nothing begins again, and Marge has a line about them now and then", function()
		local all = table.clone(Profile.STORIES)
		local heard, trips = {}, 0
		for number = 41, 70 do
			local x = make(number, 500 + number // 5 * 65, 1, { stories = all, trainee = "driver", choice = "back" })
			t.eq(x.tale, nil, "a story again on trip " .. number)
			trips += 1
			for i = 3, #x.plan.legs - 1 do
				if x.tale == nil and Stories.free(x, i) and not x.gossip then
					Trip.legStart(x, i)
					x.driver, x.t, x.since, x.hushed, x.speech = 1, x.t + 10, x.t, false, 0
					x.out = {}
					Trip.PIECES.stories.step(x, 0.1)
					for _, e in x.out do
						if e[1] == "say" and string.sub(e[2].line, 1, 9) == "rad_told_" then
							heard[e[2].line] = (heard[e[2].line] or 0) + 1
						end
					end
				end
			end
		end
		local n, times = 0, 0
		for _, k in heard do
			n += 1
			times += k
		end
		t.ok(n >= 4, n .. " different ones")
		t.ok(times >= 6 and times < trips * 0.7, times .. " on " .. trips .. " trips")
		for _, line in Small.AFTER do
			t.ok(Words.has(line), line)
		end
	end)
	t.test("in the hall: Lou talks before the trip, and planning the trip again gives no second step", function()
		local data = Profile.new()
		data.stories = table.clone(Profile.STORIES)
		data.stories.boat = 0
		data.trainee, data.choice, data.fakes = "driver", "back", "back"
		local r = run(22, { data })
		for seed = 1, 20 do
			if r.trip.tale and r.trip.tale.id == "boat" then
				break
			end
			r.seed = seed * 31
			r:prepare()
		end
		t.eq(r.trip.tale.leg, 0)
		local said = {}
		for _, e in steps(r, 14) do
			said[e[1] == "say" and e[2].line or ""] = true
		end
		t.ok(said.st5_01 and said.st5_02, "his words")
		t.eq(data.stories.boat, 1, "saved")
		r:prepare() -- the driver takes the other road, or a friend joins
		t.eq(r.trip.tale, nil, "the next step comes on the next trip")
		r.number += 1
		r:prepare()
		t.eq(r.told == r.number, false)
	end)
	t.test("the furthest one on board counts, and nobody misses the end", function()
		local far, new = Profile.new(), Profile.new()
		far.stories = { boat = 3 }
		new.stories = {}
		t.eq(Stories.crew({ { data = far }, { data = new } }).steps.boat, 3)
		Stories.keep({ { user = 1, data = far }, { user = 2, data = new } }, {
			"story",
			{ step = "done", id = "boat", n = 4 },
		}, function() end)
		t.eq(far.stories.boat, 4)
		t.eq(new.stories.boat, 4)
	end)

	-- ------------------------------------------------------------ the record
	t.test("the record: mine, this crew's, and the furthest one on board is on the bus", function()
		t.eq(Record.key({ 5 }), nil, "alone there is only mine")
		t.eq(Record.key({ 5, 900, 31 }), Record.key({ 31, 5, 900 }), "whoever came first")
		t.ok(Record.key({ 5, 900 }) ~= Record.key({ 5, 901 }))
		t.ok(Record.key({ 1, 23 }) ~= Record.key({ 12, 3 }))
		local a, b = Profile.new(), Profile.new()
		a.best, b.best = 12, 34
		local r = run(7, { a, b })
		r.trip.finished = true
		r:step(0.1)
		local key = Record.key({ 1, 2 })
		t.eq(Record.best(a.crews, key), 7)
		t.eq(Record.best(b.crews, key), 7)
		r:hello(1)
		local you
		for _, e in r:step(0.01) do
			you = e[1] == "state" and e[3] == 1 and e[2].you or you
		end
		t.eq(you.record.best, 12)
		t.eq(you.record.crew, 7)
		t.eq(you.record.bus, 34)
		-- a worse evening changes nothing, a broken save stops nobody
		t.eq(Record.keep(a.crews, key, 3), false)
		t.eq(Record.best(a.crews, key), 7)
		t.eq(#Record.read({ "x", 4, "12:9", "12:4", "::", {} }), 1)
		for i = 1, 60 do
			Record.keep(a.crews, tostring(i), i)
		end
		t.eq(#a.crews, Record.MOST)
		t.eq(#Profile.read(a).crews, Record.MOST)
		t.eq(Profile.merge(a, b).crews[1] ~= nil, true)
	end)
	t.test("the slip at the end of a run has both", function()
		local a, b = Profile.new(), Profile.new()
		a.best, b.best = 9, 3
		a.crews = { Record.key({ 1, 2 }) .. ":6" }
		local r = run(4, { a, b })
		r:act(1, "wheel", true)
		r.trip:finish("storm")
		local slip
		for _, e in r:step(0.1) do
			slip = e[1] == "over" and e[3] == 1 and e[2] or slip
		end
		t.eq(slip.best, 9)
		t.eq(slip.crew, 6)
	end)
end
