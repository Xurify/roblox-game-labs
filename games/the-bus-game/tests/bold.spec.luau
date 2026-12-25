-- A fake that nobody finds gets bolder, and what gives it away (Sim/Bold, Sim/Tells)
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Tells = require("../src/shared/Sim/Tells")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan

local AISLE = vector.create(0, 0, 18)
-- on a long road without anything on it. Two kids in the row of the fake, which sits on seat 5
local function ride(users, number, o)
	o = o or {}
	local plan, secret = Plan.make({ seed = o.seed or 2, trip = number, players = #users, parts = {} })
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = AISLE })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5, tune = o.tune })
	local function pass(seconds, each)
		local out = {}
		for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
			trip.wantAt = math.huge
			if each then
				each()
			end
			for _, e in trip:step(0.1) do
				table.insert(out, { trip.t, e[1], e[2] })
			end
		end
		return out
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	assert(trip.phase == "road")
	local leg = plan.legs[1]
	leg.seconds, leg.bumps, leg.change = 400, {}, nil
	trip.lead = 110
	local school
	for _, l in plan.legs do
		if l.stop.kind == "school" then
			school = l.stop.waiting
		end
	end
	local a = trip.aliens[1]
	for _, w in school do
		local seat = if w.rider.id == a.id then 5 elseif trip.riders[99] then nil else #trip.riders + 6
		if seat == 5 then
			trip.riders[a.id] = { rider = w.rider, seat = 5, mood = 0.8, since = 0, busy = 0, alien = a }
			a.rider, a.mode, a.at = w.rider, "kid", BusPlan.SEATS[5].at.Position
			a.mischief, a.eye = trip.t + 1, 0
		elseif not trip.near then
			trip.near = w.rider.id
			trip.riders[w.rider.id] = { rider = w.rider, seat = 6, mood = 0.8, since = 0, busy = 0 }
		end
	end
	trip.quiet, trip.mess = 0, {} -- Lou's puddles and windows are work of their own
	trip.lullDone = true -- the quiet stretch is not on this road
	for _, w in trip.windows do
		w.open = false
	end
	return trip, pass, a
end
local function find(list, topic, ok)
	for _, e in list do
		if e[2] == topic and (not ok or ok(e[3])) then
			return e[3], e[1]
		end
	end
	return nil, nil
end
local steps = table.clone(Tune)
steps.BOLD_PRANK = 0

return function(t)
	t.test(
		"nobody finds it: a lamp, then the kid beside it, then the wheel or the door, each with its sign 4 s before",
		function()
			local trip, pass, a = ride({ 1, 2 }, Tune.BOLD_FROM, { tune = steps })
			local log = pass(75)
			local sign, at = find(log, "bold", function(d)
				return d.step == "lamp"
			end)
			local dark, darkAt = find(log, "lamp", function(d)
				return not d.on
			end)
			t.ok(sign and dark, "no lamp went out")
			t.eq(dark.n, sign.n, "another lamp than the one that flickered")
			t.ok(darkAt - at >= 4 - 1e-6, "the lamp gave no time")
			t.ok(math.abs(BusPlan.LAMPS[sign.n].Z - BusPlan.SEATS[5].at.Position.Z) < 5, "not the lamp beside it")
			local whisper, from = find(log, "bold", function(d)
				return d.step == "scare"
			end)
			local scared, then_ = find(log, "want", function(d)
				return d.want == "scared"
			end)
			t.ok(whisper and scared, "nobody was scared")
			t.eq(whisper.to, scared.id)
			t.eq(whisper.id, a.id, "whoever looks sees who whispers")
			t.ok(from > darkAt and then_ - from >= 4 - 1e-6, "the whisper gave no time")
			local walk, walkAt = find(log, "bold", function(d)
				return d.step == "front" and not d.on
			end)
			local there, thereAt = find(log, "bold", function(d)
				return d.step == "front" and d.on
			end)
			t.ok(walk and there and walkAt > then_, "it never went to the front")
			t.ok(thereAt - walkAt >= 4 - 1e-6, "it was there at once")
			t.eq(there.what, "door", "somebody drives, so it takes the door")
		end
	)
	t.test("trips 1 and 2 only know the old pranks", function()
		for number = 1, 2 do
			local _, pass = ride({ 1, 2 }, number, { tune = steps })
			local log = pass(120)
			t.ok(find(log, "mischief"), "no mischief at all on trip " .. number)
			t.ok(not find(log, "bold"), "bold on trip " .. number)
		end
	end)
	t.test("at the wheel nobody can drive until somebody grabs it, then the wheel is free at once", function()
		local trip, pass, a = ride({ 1, 2 }, Tune.BOLD_FROM)
		trip:act(1, "wheel", false)
		trip:place(1, AISLE)
		a.mischief = math.huge
		t.ok(trip:test("bold", "wheel"))
		pass(1)
		t.ok(not trip.plot.on, "there before anybody could see it walk")
		pass(9)
		t.ok(trip.plot.on and trip.plot.what == "wheel", "it did not get to the wheel")
		trip:place(1, BusPlan.DRIVER.Position)
		trip:act(1, "wheel", true)
		t.eq(trip.driver, nil, "drove with a fake at the wheel")
		trip:act(1, "use", "grab:" .. a.id)
		t.eq(a.mode, "pant", "it was not grabbed")
		trip:act(1, "wheel", true)
		t.eq(trip.driver, 1, "the wheel is not free")
	end)
	t.test("somebody sits down at the wheel while it walks there: then it takes the door", function()
		local trip, pass = ride({ 1 }, Tune.BOLD_FROM)
		trip:act(1, "wheel", false)
		t.ok(trip:test("bold", "wheel"))
		pass(1)
		trip:act(1, "wheel", true)
		pass(9)
		t.eq(trip.driver, 1)
		t.eq(trip.plot.what, "door")
	end)
	t.test(
		"with a fake at the door a stop does not begin; grab it, the door opens and everybody gets off and on",
		function()
			local trip, pass, a = ride({ 1, 2 }, Tune.BOLD_FROM)
			a.mischief = math.huge
			t.ok(trip:test("bold", "door"))
			pass(9)
			t.ok(trip.plot.on)
			trip.dist = trip:length() - 60
			pass(6)
			t.eq(trip.phase, "stop")
			t.ok(not trip.door, "the door opened")
			local extra = trip.extra
			pass(20)
			t.eq(
				#(trip.queue or {}) + (if trip.spots[1] then 1 else 0),
				#trip.plan.legs[1].stop.waiting,
				"somebody got on"
			)
			t.ok(not trip.spots[1], "a card at a shut door")
			t.near(trip.extra - extra, 20, 0.5, "the stop lost its time")
			t.ok(not trip.hornAt, "the bus left without opening")
			trip:place(2, BusPlan.IN - vector.create(3, 0, 0))
			trip:act(2, "use", "grab:" .. a.id)
			pass(2)
			t.ok(trip.door, "the door stayed shut")
			t.ok(trip.spots[1], "nobody shows a card")
		end
	)
	t.test("grabbed while the lamp flickers: the lamp stays on. The storm: it lets go of the door", function()
		local trip, pass, a = ride({ 1, 2 }, Tune.BOLD_FROM)
		a.mischief = math.huge
		t.ok(trip:test("bold", "lamp"))
		pass(2)
		trip:place(2, BusPlan.SEATS[5].at.Position + vector.create(3, 0, 0))
		trip:act(2, "use", "check:" .. a.id) -- it sits there: first its card
		pass(0.8)
		trip:act(2, "use", "grab:" .. a.id)
		local log = pass(5)
		t.ok(
			find(log, "bold", function(d)
				return d.off
			end),
			"nobody told the lamp to stop flickering"
		)
		t.ok(not find(log, "lamp", function(d)
			return not d.on
		end), "it went out all the same")

		local other, go, b = ride({ 1, 2 }, Tune.BOLD_FROM)
		b.mischief = math.huge
		t.ok(other:test("bold", "door"))
		go(9)
		t.ok(other.plot.on)
		other.lead = -5
		go(1)
		t.eq(other.phase, "caught")
		t.eq(other.plot, nil)
		t.eq(other.riders[b.id].arms, nil, "it is still nowhere")
	end)
	t.test("an extinguisher goes back to being a kid before it walks", function()
		local trip, pass, a = ride({ 1, 2 }, Tune.BOLD_FROM, { tune = steps })
		trip.riders[a.id] = nil
		a.thing = { id = 100 + a.id * 10 + 1, kind = "extinguisher", spot = 7 }
		a.mode, a.at, a.bold, a.mischief = "thing", BusPlan.THINGS[7], 2, trip.t
		table.insert(trip.things, a.thing)
		local log = pass(1)
		t.ok(
			find(log, "change", function(d)
				return d.rider ~= nil
			end),
			"no change"
		)
		t.eq(a.mode, "kid")
		t.eq(a.bold, 2, "it forgot how bold it was")
	end)
	t.test("one plain sign on trips 1 to 6, two small ones on 7 to 11, none from 12 on, and never on a kid", function()
		t.eq(#Tells.of(1), 1)
		t.eq(#Tells.of(6), 1)
		t.eq(#Tells.of(7), 2)
		t.eq(#Tells.of(11), 2)
		t.eq(#Tells.of(12), 0)
		for number, want in { [2] = 1, [7] = 2, [12] = 0 } do
			local trip, pass, a = ride({ 1, 2 }, number)
			a.mischief = math.huge
			local seen, n = {}, 0
			for _, e in pass(100) do
				if e[2] == "slip" then
					t.eq(e[3].id, a.id, "a kid shows the sign of a fake")
					n += if seen[e[3].sign] then 0 else 1
					seen[e[3].sign] = true
				end
			end
			t.eq(n, want, "signs on trip " .. number)
			t.ok(trip.t > 100)
		end
	end)
	t.test("whole runs: every sign and every bold step belongs to a fake that sits there", function()
		local signs = 0
		for seed = 1, 4 do
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "careless", "careless" },
				trips = 3,
				from = if seed % 2 == 0 then 6 else 1,
				seed = seed * 71,
				hear = function(e, run)
					local d = e[2]
					if e[1] == "slip" or e[1] == "bold" and d.id and not d.off then
						signs += 1
						local fake = false
						for _, a in run.trip.aliens do
							fake = fake or a.id == d.id
						end
						t.ok(fake, "the sign of a fake on a kid")
					end
				end,
			})
		end
		t.ok(signs > 5, "only " .. signs .. " signs in 4 runs")
	end)
	t.test("the first trips with fish have only real fish", function()
		t.ok(not Tells.mayBeFake("goldfish", 12))
		t.ok(Tells.mayBeFake("goldfish", 13))
		t.ok(Tells.mayBeFake("hare", 1))
		for seed = 1, 60 do
			for number = 11, 12 do
				local plan, secret = Plan.make({ seed = seed * 17, trip = number, players = seed % 4 + 1, parts = {} })
				for _, l in plan.legs do
					for _, w in l.stop.waiting do
						for _, x in secret.aliens do
							t.ok(
								x.rider ~= w.rider.id or Tells.mayBeFake(w.rider.kind, number),
								"a false fish at the door"
							)
						end
					end
					for _, k in if l.wave then l.wave.kids else {} do
						for _, x in secret.aliens do
							t.ok(
								x.rider ~= k.wait.rider.id or Tells.mayBeFake(k.wait.rider.kind, number),
								"in the wave"
							)
						end
					end
				end
			end
		end
		for number, fake in { [12] = false, [13] = true } do
			local trip, _, a = ride({ 1, 2 }, number)
			trip.actors = nil -- no story today
			for id, r in trip.riders do
				if id ~= a.id then
					r.rider = table.clone(r.rider)
					r.rider.kind = "goldfish"
				end
			end
			Trip.copyNow(trip, a)
			t.eq(a.mode == "kid", fake, "a copy of a fish on trip " .. number)
		end
	end)
end
