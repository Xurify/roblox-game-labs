-- The last four switches of the panel (Sim/Cockpit): headlights, wipers, door lock, radio
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan
local v3 = vector.create
local K = Tune.COCKPIT

-- a long empty road, somebody at the wheel. Trip 29: all four are there and nothing of them is new
local function ride(number, users, seed)
	users = users or { 1 }
	local plan, secret = Plan.make({ seed = seed or 4, trip = number or 29, players = #users, parts = {} })
	local crew = {}
	for i, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = i, at = v3(0, 0, 0) })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
	local log = {}
	local lead = 110
	local function pass(seconds, each)
		for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
			trip.wantAt, trip.lead = math.huge, lead
			if each then
				each()
			end
			for _, e in trip:step(0.1) do
				table.insert(log, { trip.t, e[1], e[2], e[3] })
			end
		end
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	local leg = plan.legs[1]
	leg.seconds, leg.bumps, leg.change, leg.turn, leg.danger, leg.trouble, leg.water =
		400, {}, nil, nil, nil, nil, "dry"
	trip.cockpit.dims, trip.cockpit.splashes, trip.cockpit.runLeg = {}, {}, nil
	return trip, pass, log, function(k)
		lead = k
	end
end
local function press(trip, pass, id, user)
	trip:act(user or 1, "use", id)
	pass(Tune.PRESS_GAP + 0.1)
end
local function count(log, topic, ok)
	local n = 0
	for _, e in log do
		n += if e[2] == topic and (not ok or ok(e[3])) then 1 else 0
	end
	return n
end
local function lines(log)
	local list = {}
	for _, e in log do
		if e[2] == "say" then
			list[e[3].line] = true
		end
	end
	return list
end

return function(t)
	t.test("one new switch a trip: before its trip it is not there", function()
		for id, from in
			{ head = Tune.HEAD_FROM, wipers = Tune.WIPERS_FROM, bolt = Tune.BOLT_FROM, radio = Tune.RADIO_FROM }
		do
			for _, number in { from - 1, from } do
				local trip, pass = ride(number)
				press(trip, pass, id)
				local c = trip.cockpit
				local on = c.head or c.wipers ~= nil or c.bolt or c.radio ~= nil
				t.eq(on, number == from, `{id} on trip {number}`)
				t.eq(trip:state().panel.more.has[id], number == from)
			end
		end
	end)
	t.test("the headlights take one of the lamps, and the one too many blows the fuse", function()
		local trip, pass = ride()
		press(trip, pass, "head")
		t.eq(trip.PIECES.panel.used(trip), 1)
		press(trip, pass, "row:1")
		press(trip, pass, "row:2")
		t.eq(trip.fuse, nil)
		press(trip, pass, "wipers")
		t.ok(trip.fuse, "four of three")
		t.eq(trip.cockpit.head, false, "dark")
		trip:place(1, BusPlan.FUSE.Position)
		trip:act(1, "wheel", false)
		trip:act(1, "hold", "fuse", true)
		pass(Tune.FUSE_FIX + 0.5)
		t.eq(trip.fuse, nil)
		t.eq(trip.cockpit.head, true, "it comes back with the fuse")
		t.eq(trip.cockpit.wipers, nil)
	end)
	t.test("a dark stretch: slower without lights, and one kid is scared. With them nothing happens", function()
		for _, lit in { true, false } do
			local trip, pass = ride()
			local kid = { id = 50, kid = "kid_03", kind = "hare", look = 22, home = "lantern" }
			pass(4)
			trip.riders[50] =
				{ rider = kid, seat = 5, mood = 0.7, since = 0, busy = 0, card = { id = 50, kid = "kid_03" } }
			if lit then
				press(trip, pass, "head")
			end
			trip:test("dim")
			local slow, scared = 99, false
			pass(K.DIM - 0.5, function()
				slow = math.min(slow, trip.speed)
				scared = scared or trip.riders[50].want == "scared"
			end)
			if lit then
				t.ok(trip.speed > BusPlan.DRIVE - 1 and not scared, "with lights as always")
			else
				t.near(trip.speed, BusPlan.DRIVE * K.BLIND, 0.5)
				t.ok(scared, "somebody is afraid of the dark")
			end
			t.ok(slow > BusPlan.DRIVE * 0.5, "it never stands still")
			pass(3)
			t.ok(trip.speed > BusPlan.DRIVE - 1, "and after it as fast as before")
		end
	end)
	t.test("broken headlamps give no light, whatever the switch says", function()
		local trip = ride()
		trip.cockpit.head = true
		t.ok(trip.PIECES.cockpit.lit(trip))
		trip.broken = "lamps"
		t.ok(not trip.PIECES.cockpit.lit(trip))
	end)
	t.test(
		"the wipers clean the windscreen and stop by themselves. Rain and splashes make it dirty, never all at once",
		function()
			local trip, pass, log, lead = ride()
			trip:test("splash")
			t.near(trip.cockpit.dirt, K.SPLASH, 0.01)
			pass(5)
			t.near(trip.cockpit.dirt, K.SPLASH, 0.01, "it does not dry by itself")
			press(trip, pass, "wipers")
			t.eq(trip.PIECES.panel.used(trip), 1)
			pass(K.WIPE + 0.5)
			t.eq(trip.cockpit.dirt, 0)
			t.eq(trip.cockpit.wipers, nil, "they still run")
			t.eq(trip.PIECES.panel.used(trip), 0)
			lead(20)
			pass(K.RAIN * 2)
			t.ok(trip.cockpit.dirt > 0.5 and trip.cockpit.dirt <= K.DIRT_RAIN + 0.01, "rain: " .. trip.cockpit.dirt)
			t.ok(count(log, "screen") < 40, "told too often")
		end
	)
	t.test("a fake runs after the bus: a locked door keeps it out, an open one lets it in", function()
		for _, shut in { true, false } do
			local trip, pass, log = ride()
			local before = #trip.aliens
			trip:test("runner")
			pass(1)
			t.eq(
				count(log, "runner", function(d)
					return d.step == "runs"
				end),
				1
			)
			if shut then
				press(trip, pass, "bolt")
			end
			pass(K.RUNS + 1)
			t.eq(#trip.aliens - before, if shut then 0 else 1)
			t.eq(
				count(log, "runner", function(d)
					return d.step == (if shut then "out" else "in")
				end),
				1
			)
			if not shut then
				t.ok(trip.aliens[#trip.aliens].known, "everybody has seen it")
				pass(30)
				t.eq(trip.aliens[#trip.aliens].mode, "thing", "it hides")
			end
		end
	end)
	t.test("a locked door stays shut at a stop until somebody unlocks it, and never for ever", function()
		for _, helps in { true, false } do
			local trip, pass, log = ride()
			press(trip, pass, "bolt")
			local leg = trip.plan.legs[1]
			trip.dist = trip:length() - 30
			local opened = nil
			pass(12, function()
				if trip.phase == "stop" then
					opened = opened or (trip.door and trip.t - trip.since) or nil
				end
			end)
			-- (the first run only finds out how long it takes by itself)
			if not helps then
				t.ok(opened, "it never opened")
				t.near(opened, K.BOLT_WAIT, 1)
				t.eq(trip.cockpit.bolt, false)
			else
				local other, pass2 = ride()
				press(other, pass2, "bolt")
				other.dist = other:length() - 30
				while other.phase ~= "stop" do
					pass2(0.1)
				end
				pass2(1)
				t.eq(other.door, false, "kids cannot get on or off")
				t.eq(#other:state().spots, 0)
				press(other, pass2, "bolt")
				t.eq(other.door, true)
				press(other, pass2, "bolt")
				t.eq(other.cockpit.bolt, false, "and nobody shuts it in front of the kids")
			end
			t.ok(leg and log)
		end
	end)
	t.test("the radio: first what comes, then music that cheers up, then it rests", function()
		local trip, pass, log = ride()
		local kid = { id = 50, kid = "kid_03", kind = "hare", look = 22, home = "lantern" }
		trip.riders[50] = { rider = kid, seat = 5, mood = 0.3, since = 0, busy = 0, card = { id = 50, kid = "kid_03" } }
		press(trip, pass, "radio")
		pass(K.RADIO + 1)
		local heard = 0
		for line in lines(log) do
			heard += if string.sub(line, 1, 4) == "wth_" then 1 else 0
		end
		t.eq(heard, 1)
		t.near(trip.riders[50].mood, 0.3 + K.RADIO * K.RADIO_CHEER, 0.03)
		t.eq(trip.cockpit.radio, nil)
		press(trip, pass, "radio")
		t.eq(trip.cockpit.radio, nil, "it rests")
		pass(K.RADIO_REST)
		press(trip, pass, "radio")
		t.ok(trip.cockpit.radio)
		trip.riders[50].mood = 0.9
		pass(3)
		t.eq(trip.riders[50].mood, 0.9, "it makes nobody sadder")
	end)
	t.test("the weather report is true", function()
		local seen = {}
		for seed = 1, 30 do
			local trip, pass, log = ride(29, { 1 }, seed)
			local legs = trip.plan.legs
			trip.cockpit.dims = { [seed % 4 + 1] = { from = 0.3, to = 0.5 } }
			for i = 1, #legs - 2 do
				trip.leg, trip.dist = i, 0
				trip.cockpit.radio, trip.cockpit.radioAt = nil, 0
				table.clear(log)
				trip:act(1, "use", "radio")
				for _, e in trip:step(0.3) do
					if e[1] == "say" and string.sub(e[2].line, 1, 4) == "wth_" then
						local line = string.sub(e[2].line, 5)
						seen[line] = true
						local a, b = legs[i], legs[i + 1]
						local dims = trip.cockpit.dims
						if line == "dark" then
							t.ok(dims[i] or dims[i + 1], "it does not get dark")
						elseif line == "odd" then
							t.ok(a.danger or b.danger, "nothing odd there")
						elseif line == "storm" then
							t.ok(a.wave or b.wave)
						elseif line == "clear" then
							t.ok(not (a.danger or b.danger or a.wave or b.wave or a.trouble or b.trouble))
							t.ok(not (dims[i] or dims[i + 1]), "it gets dark, and nobody said so")
						end
					end
				end
				trip.cockpit.radio = nil
			end
			t.ok(pass)
		end
		t.ok(seen.odd and seen.storm and seen.block and seen.dark, "hardly anything is ever said")
	end)
	t.test("simulated crews use all four, blow no more fuses for it and are not stuck at a door", function()
		local used, waits, stops = {}, 0, 0
		for seed = 1, 5 do
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 53,
				styles = if seed % 2 == 0 then { "careful" } else { "careful", "careful" },
				trips = 4,
				from = 26,
				each = function(run, dt)
					local trip = run.trip
					if trip.phase == "stop" then
						stops += dt
						waits += if trip.cockpit.bolt then dt else 0
					end
				end,
				hear = function(e)
					if e[1] == "panel" then
						for _, id in { "head", "wipers", "bolt", "radio" } do
							used[id] = used[id] or e[2].more[id]
						end
					end
				end,
			})
		end
		t.ok(used.head and used.wipers and used.radio, `head {used.head} wipers {used.wipers} radio {used.radio}`)
		t.ok(used.bolt, "nobody ever locked the door")
		t.ok(waits / math.max(stops, 1) < 0.04, `at a shut door {waits} of {stops} s`)
	end)
end
