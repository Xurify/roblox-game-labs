-- Something on the roof works loose (Sim/Roof): up through the hatch and tie it down, or it falls off and comes back
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow")
local Plan = require("../src/shared/Sim/Plan")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Sunny = require("../src/shared/Sim/Sunny")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan
local v3 = vector.create
local R = Tune.ROOF

local function made(number, seed, users)
	local plan, secret = Plan.make({ seed = seed, trip = number, players = #users, parts = {} })
	local crew = {}
	for i, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = i, at = v3(0, 0, 0) })
	end
	return Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 }), plan
end
-- on a long empty road with a kid on board, and the suitcase has just begun to knock. User 1 drives
local function ride(users, what)
	local trip, plan = made(10, 4, users)
	trip.roofLeg = nil
	local log = {}
	local function pass(seconds, each)
		for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
			trip.wantAt, trip.lead = math.huge, 110
			if each then
				each()
			end
			for _, e in trip:step(0.1) do
				table.insert(log, { trip.t, e[1], e[2] })
			end
		end
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	local leg = plan.legs[1]
	leg.seconds, leg.bumps, leg.change, leg.turn, leg.danger, leg.trouble, leg.water =
		400, {}, nil, nil, nil, nil, "dry"
	local r = { rider = { id = 70, kid = "kid_01", kind = "cat", look = 1, home = "fam_01" }, seat = 4 }
	r.mood, r.since, r.busy = 0.7, 0, math.huge
	trip.riders[70] = r
	trip:test("roof", what or "case")
	pass(0.1)
	return trip, pass, log, r
end
-- the road ends here, and the bus drives up to the stop
local function arrives(trip, pass)
	trip.plan.legs[1].seconds = trip.dist / BusPlan.DRIVE + 1
	for _ = 1, 300 do
		if trip.phase == "stop" then
			return
		end
		pass(0.1)
	end
	error("it never stops")
end
local function steps(log)
	local list = {}
	for _, e in log do
		if e[2] == "roof" then
			table.insert(list, e[3].step)
		end
	end
	return table.concat(list, " ")
end
-- so long until these have tied it down, all of them at the hatch from the beginning on
local function ties(users)
	local all = { 1 }
	for _, u in users do
		table.insert(all, u)
	end
	local trip, pass, log = ride(all)
	local from = trip.t
	for _, u in users do
		trip:place(u, BusPlan.HATCH)
		trip:act(u, "hold", "strap", true)
	end
	while trip.strap and trip.t < from + 60 do
		pass(0.1)
	end
	return trip.t - from, log, trip
end

return function(t)
	t.test("one ties it down alone, two in half the time, and a third does not make it faster", function()
		local one, log, trip = ties({ 2 })
		t.near(one, R.TIE, 0.4)
		t.eq(steps(log), "loose tied")
		t.eq(trip.stats.roofTied, 1)
		t.near(ties({ 2, 3 }), R.TIE / 2, 0.4)
		t.near(ties({ 2, 3, 4 }), R.TIE / 2, 0.4)
	end)
	t.test("nobody comes: it falls off, its owner is sad, and at the next stop it is back with both", function()
		local trip, pass, log, r = ride({ 1 })
		local was = r.mood
		t.eq(trip.strap.owner, 70)
		pass(R.TIME - 1)
		t.eq(steps(log), "loose")
		pass(2)
		t.eq(steps(log), "loose fell")
		t.near(r.mood, was - R.SAD, 0.03)
		local before = r.mood
		arrives(trip, pass)
		t.eq(steps(log), "loose fell")
		pass(R.BACK + 3)
		t.eq(steps(log), "loose fell back")
		t.eq(trip.strap, nil)
		t.near(r.mood, before + R.SAD, 0.03)
		local said = false
		for _, e in log do
			said = said or e[2] == "say" and string.match(e[3].line, "^roof_back_%d$") ~= nil
		end
		t.ok(said, "nobody says what it is")
	end)
	t.test("it waits while somebody holds it, and while the bus stands", function()
		local trip, pass = ride({ 1, 2 })
		local left = trip.strap.left
		trip:place(2, BusPlan.HATCH)
		trip:act(2, "hold", "strap", true)
		pass(3)
		t.near(trip.strap.left, left, 0.21)
		trip:act(2, "hold", "strap", false)
		arrives(trip, pass)
		left = trip.strap.left
		t.ok(left < R.TIME - 0.5, "it does not slide")
		pass(3)
		t.eq(trip.phase, "stop")
		t.eq(trip.strap.left, left)
	end)
	t.test("it begins only when there is a free paw, and whoever ties it down wins back the time", function()
		for _, busy in { true, false } do
			local trip, pass = ride({ 1, 2 })
			trip.strap = nil
			local jobs = trip.openJobs
			trip.leg, trip.roofLeg = 1, 1
			trip.riders, trip.mess, trip.leaks = {}, {}, {}
			for _, m in trip.members do
				m.did, m.last = trip.t, trip.t
			end
			for _, w in trip.windows do
				w.open = false
			end
			for i = 1, if busy then 6 else 0 do
				trip.leaks[i] = i
			end
			pass(R.AFTER)
			t.eq(trip.strap == nil, busy, jobs(trip) .. " jobs are open")
		end
		local _, log = ties({ 2 })
		local won = 0
		for _, e in log do
			won += if e[2] == "lead" and e[3].why == "clean" then e[3].by else 0
		end
		t.ok(won > 0, "it only costs time")
	end)
	t.test("at the end of the trip the garage ties down what still knocks: only what fell comes back wet", function()
		for _, fell in { true, false } do
			local trip = ride({ 1 })
			if fell then
				trip:test("roof", "falls")
			end
			trip:step(0.01)
			local last
			trip.PIECES.roof.ends(trip)
			for _, e in trip:step(0.01) do
				last = if e[1] == "roof" then e[2].step else last
			end
			t.eq(last, if fell then "back" else "tied")
			t.eq(trip.strap, nil)
		end
	end)
	t.test("before a dive or a climb it goes at once, and under water nobody goes through the hatch", function()
		for _, to in { "dive", "air" } do
			local trip, pass, log = ride({ 1 })
			trip.water = to
			pass(0.1)
			t.eq(steps(log), "loose fell", to)
			local job = trip.PIECES.roof.hold(trip, trip.members[1], "strap")
			t.eq(job[1], 0)
		end
	end)
	t.test(
		"only on a road nobody else wants, above water, from its trip on, not with the balloon on the roof",
		function()
			local n, trips = 0, 0
			for number = 1, 40 do
				for seed = 1, 12 do
					local trip, plan = made(number, seed * 17, { 1, 2 })
					local i = trip.roofLeg
					if number < R.FROM or SkyWay.visits(number) then
						t.eq(i, nil, "trip " .. number)
					else
						trips += 1
					end
					if i then
						n += 1
						local l = plan.legs[i]
						t.ok(not (l.danger or l.wave or l.change or l.turn), "trip " .. number)
						t.ok(l.water ~= "dive" and l.water ~= "air" and l.stop.level ~= "dive")
						t.ok(i ~= trip.lullLeg and i ~= trip.bossLeg and not (trip.late and trip.late.leg == i))
						t.ok(i < #plan.legs, "there is no stop after it")
					end
				end
			end
			t.ok(n > trips * 0.1 and n < trips * 0.7, `{n} of {trips} trips`)
			local plan, secret = Sunny.plan({ seed = 3, trip = 13, players = 1, parts = {} })
			for seed = 1, 20 do
				plan.seed = seed
				local crew = { { user = 1, animal = "bear", stripe = 1, at = v3(0, 0, 0) } }
				t.eq(Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = seed }).roofLeg, nil)
			end
		end
	)
	t.test("a screen knows what is loose, also for somebody who joins in the middle", function()
		local trip, pass, log = ride({ 1 }, "ladder")
		local state = {}
		for _, e in log do
			if e[2] == "roof" then
				Follow.hear(state, "roof", e[3])
			end
		end
		local now = trip:state().roof
		t.eq(state.roof.what, "ladder")
		t.eq(now.what, "ladder")
		t.eq(now.side, state.roof.side)
		t.eq(now.owner, nil, "a ladder belongs to the bus")
		pass(R.TIME + 1)
		t.eq(trip:state().roof.step, "fell")
	end)
	t.test("simulated crews tie down most of them, and nothing is ever lost", function()
		for _, styles in { { "careful" }, { "careful", "careful", "careful" }, { "random", "random" } } do
			local count = { loose = 0, tied = 0, fell = 0, back = 0 }
			for seed = 1, 10 do
				Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					seed = seed * 19,
					styles = styles,
					trips = 4,
					from = 6,
					hear = function(e)
						if e[1] == "roof" then
							count[e[2].step] += 1
						end
					end,
				})
			end
			local all = `{#styles}: {count.loose} loose, {count.tied} tied, {count.fell} fell, {count.back} back`
			t.ok(count.loose >= 4, all)
			t.ok(styles[1] == "random" or count.tied >= count.loose * 0.5, all)
			t.eq(count.back, count.fell, all)
		end
	end)
end
