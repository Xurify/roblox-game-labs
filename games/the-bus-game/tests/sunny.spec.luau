-- The quiet trip, once in a run (Sim/Sunny): sun, puddles, open windows, nothing that goes wrong
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Sunny = require("../src/shared/Sim/Sunny")
local Town = require("../src/shared/Town")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan

local function run(stage, number)
	local r = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 11, now = 0 })
	local data = Profile.new()
	data.trips, data.reached, data.best = 1, 21, 30
	r:join(1, data)
	r:begin(stage)
	r.number = number
	r:prepare()
	return r
end
local function play(seed, styles, from, trips, hear, each)
	return Crews.play({
		bus = BusPlan,
		sample = Plain.Sample.plan,
		seed = seed,
		styles = styles,
		trips = trips,
		from = from,
		hear = hear,
		each = each,
	})
end

return function(t)
	t.test("once in every run that gets there, on a trip from 6 on that has nothing new", function()
		for _, stage in { 1, 6, 11, 16, 21 } do
			local n, at = 0, 0
			for number = stage, stage + 30 do
				if run(stage, number).trip.plan.sunny then
					n, at = n + 1, number
				end
			end
			t.eq(n, 1, "a run from trip " .. stage)
			t.ok(at >= 6 and at >= stage, "trip " .. at)
			for key, value in Tune do
				t.ok(
					not (string.match(key, "_FROM$") and key ~= "FAKES_FROM" and value == at),
					key .. " on trip " .. at
				)
			end
			for _, step in Tune.LATE do
				t.ok(step.from ~= at)
			end
		end
	end)
	t.test("no fake, no danger, no storm, no trouble, nothing under water, and a bed for everybody", function()
		for seed = 1, 60 do
			for players = 1, 4 do
				local plan, secret = Sunny.plan({ seed = seed * 13, trip = 13, players = players, parts = {} })
				t.eq(#secret.aliens, 0)
				local doors, kids = {}, {}
				for i, l in plan.legs do
					t.ok(not (l.danger or l.trouble or l.wave or l.change or l.turn), "leg " .. i)
					t.eq(l.water, "dry")
					t.ok(#l.puddles > 0, "no puddle on leg " .. i)
					if l.stop.home then
						t.ok(not doors[l.stop.home], "the same door twice")
						t.ok(not Town.HOMES[l.stop.home].wet)
						doors[l.stop.home] = i
					end
				end
				t.eq(plan.legs[#plan.legs].stop.kind, "workshop")
				t.eq(plan.legs[#plan.legs - 1].stop.kind, "lantern")
				local waiting = plan.legs[1].stop.waiting
				t.ok(#waiting >= 5 and #waiting <= 12, #waiting .. " kids")
				for _, w in waiting do
					t.ok(not kids[w.rider.kid], "twice: " .. w.rider.kid)
					kids[w.rider.kid] = true
					t.ok(w.rider.home == "lantern" or doors[w.rider.home], "nobody takes it home")
					t.eq(w.card.kid, w.rider.kid)
				end
				for home in doors do
					local any = false
					for _, w in waiting do
						any = any or w.rider.home == home
					end
					t.ok(any, "a stop for nobody")
				end
			end
		end
	end)
	t.test("about two thirds of an ordinary trip, for one and for two", function()
		for _, styles in { { "careful" }, { "careful", "careful" } } do
			local short, long, n = 0, 0, 0
			for seed = 1, 6 do
				local r = play(seed * 71, styles, 11, 4)
				if r.seconds[4] then
					n += 1
					short += r.seconds[3]
					long += (r.seconds[1] + r.seconds[2] + r.seconds[4]) / 3
				end
			end
			t.ok(n >= 3, "too few came so far: " .. n)
			local k = short / long
			t.ok(k > 0.5 and k < 0.78, `{#styles} players: {math.floor(k * 100)} % of the others`)
		end
	end)
	t.test("the storm waits: the lead is what it was, and it never comes nearer", function()
		local before, least, after = nil, 1e9, nil
		play(5, { "careful", "careful" }, 11, 4, nil, function(r)
			local trip = r.trip
			if trip.plan.sunny then
				if trip.phase == "workshop" and not trip.finished then
					before = r.lead
				elseif trip.phase ~= "workshop" then
					least = math.min(least, trip.lead)
					t.ok(trip.phase ~= "caught")
				end
			elseif before and trip.plan.trip == 14 and not after then
				after = r.lead
			end
		end)
		t.eq(least, Tune.LEAD_MOST)
		t.near(after, before, 0.01, "neither won nor lost")
	end)
	t.test("nobody is cold, scared or cross, nothing breaks, and the kids hum", function()
		local hums, splashes, bad, said, wants = 0, 0, {}, {}, 0
		local fuel = {}
		for seed = 1, 5 do
			play(seed * 31, { "careful", "careful" }, 11, 3, function(e, r)
				if not r.trip.plan.sunny then
					return
				end
				local topic, d = e[1], e[2]
				if topic == "hum" and d.on then
					hums += 1
				elseif topic == "splash" then
					splashes += 1
				elseif topic == "want" and d.want then
					wants += 1
					if table.find({ "cold", "hot", "sick", "scared", "fight", "frozen", "dry", "toilet" }, d.want) then
						bad[d.want] = true
					end
				elseif
					topic == "danger"
					or topic == "trouble"
					or topic == "mischief"
					or topic == "scare" and d.why ~= "wrong" -- grabbing a real kid is the crew's own mistake
					or topic == "station"
					or topic == "broken" and d.on
					or topic == "leak"
					or topic == "mess" and d.what == "paws" -- outside it is dry
				then
					bad[topic .. " " .. tostring(d.why or d.id or d.step)] = true
				elseif topic == "say" then
					said[string.match(d.line, "^%a+_?%a*") or d.line] = true
				end
			end, function(r)
				if r.trip.plan.sunny then
					fuel[seed] = fuel[seed] or r.trip.fuel
					t.eq(r.trip.fuel, fuel[seed], "it needs no gas")
				end
			end)
		end
		t.eq(next(bad), nil, "today: " .. tostring(next(bad)))
		t.ok(hums >= 5, "they hummed " .. hums .. " times")
		t.ok(splashes >= 10, splashes .. " splashes")
		t.ok(wants >= 5, "nothing at all to do: " .. wants)
		for _, line in { "qui_radio", "qui_susp", "qui_kid", "qui_fam", "qui_end" } do
			t.ok(said[line], "nobody said " .. line)
		end
	end)
	t.test("a puddle splashes for whoever steers into it, not for whoever drives past", function()
		for _, into in { true, false } do
			local plan, secret = Sunny.plan({ seed = 3, trip = 13, players = 1, parts = {} })
			local crew = { { user = 1, animal = "bear", stripe = 1, at = vector.create(0, 0, 0) } }
			local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
			plan.legs[1].seconds, plan.legs[1].puddles = 60, { { at = 0.4, x = 0.5 } }
			trip:place(1, BusPlan.DRIVER.Position)
			trip:act(1, "wheel", true)
			local n = 0
			for _ = 1, 350 do
				trip.x = if into then 0.5 else -0.5
				for _, e in trip:step(0.1) do
					n += if e[1] == "splash" then 1 else 0
				end
			end
			t.eq(n, if into then 1 else 0)
			for i = 1, 10 do
				t.ok(trip.windows[i].open, "window " .. i .. " is shut")
			end
		end
	end)
	t.test("the big story rests on that day, only the calm small ones may have a moment", function()
		-- a crew that has seen nothing yet, and one that has seen the big story to its end
		local LEFT = { lana = 5, nika = 6, greta = 3, sky = 5, benno = 1, ira = 3 }
		local seen = 0
		for _, case in { { 13, {} }, { 23, LEFT } } do
			for seed = 1, 40 do
				local plan, secret = Sunny.plan({ seed = seed * 13, trip = case[1], players = 2, parts = {} })
				local crew = { { user = 1, animal = "bear", stripe = 1, at = vector.create(0, 0, 0) } }
				local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5, stories = case[2] })
				if trip.tale then
					seen += if case[1] == 23 then 1 else 0
					t.ok(table.find({ "ira", "park", "rory" }, trip.tale.id), "today: " .. trip.tale.id)
				end
			end
		end
		t.ok(seen > 5, "hardly ever: " .. seen)
	end)
	t.test("whoever gets on brings no wet paws, on every other trip some do", function()
		for _, sunny in { true, false } do
			local paws = 0
			for seed = 1, 20 do
				local plan, secret = Sunny.plan({ seed = seed, trip = 13, players = 1, parts = {} })
				plan.sunny = sunny or nil
				local crew = { { user = 1, animal = "bear", stripe = 1, at = vector.create(0, 0, 0) } }
				local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
				trip.phase, trip.leg, trip.mess = "stop", #plan.legs - 1, {}
				trip.PIECES.mess.boarded(trip, { rider = plan.legs[1].stop.waiting[1].rider, seat = 1, mood = 0.7 })
				for _, m in trip.mess do
					paws += if m.what == "paws" then 1 else 0
				end
			end
			t.eq(paws > 0, not sunny, paws .. " times")
		end
	end)
	t.test("every other trip is made as before", function()
		local a = Plan.make({ seed = 9, trip = 13, players = 2, parts = {} })
		t.eq(a.sunny, nil)
		t.eq(run(11, 12).trip.plan.sunny, nil)
	end)
end
