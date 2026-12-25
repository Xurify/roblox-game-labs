-- The rules of a trip, one by one. What a whole crew makes of them: tests/slow_fair.spec.luau
local Plain = require("./plain")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Plan = require("../src/shared/Sim/Plan")
local Star = require("../src/shared/Sim/Star")
local Guide = require("../src/client/Ui/Guide")
local BusPlan = Plain.BusPlan

local AISLE = vector.create(0, 0, -2.5)
local function new(users, o)
	o = o or {}
	local plan, secret
	if o.trip then
		plan, secret = Plan.make({ seed = o.seed or 3, trip = o.trip, players = #users, parts = {} })
	else
		plan, secret = Plain.Sample.show()
	end
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = AISLE })
	end
	local trip = Trip.new(plan, secret, crew, {
		bus = BusPlan,
		now = 0,
		seed = 5,
		parts = o.parts,
		leaveAt = o.leaveAt,
		after = o.after,
		homes = o.homes,
	})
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
	while trip.plan.legs[trip.leg].seconds < 18 or trip.plan.legs[trip.leg].wave do
		trip.leg = if trip.leg == 4 then 3 else trip.leg + if trip.leg == 3 then 2 else 1
	end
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
	t.test("the gate waits for a computer that still builds the town, but never for ever", function()
		local trip, pass = new({ 1 })
		trip.unbuilt = true
		drive(trip, 1)
		pass(10)
		t.eq(trip.phase, "workshop", "nobody drives into nothing")
		trip.unbuilt = false
		pass(1)
		t.eq(trip.phase, "road")
		trip, pass = new({ 1 })
		trip.unbuilt = true
		drive(trip, 1)
		pass(Tune.TOWN_WAIT + 4)
		t.eq(trip.phase, "road", "stuck in the hall")
	end)
	t.test("a button that is shown is never refused: windows and curtains from every place in the aisle", function()
		local trip = new({ 1 })
		local places = 0
		for n, w in BusPlan.WINDOWS do
			local at = w.at.Position
			for x = -4, 4, 0.5 do
				for z = -19, 19, 0.5 do
					-- the way Hands.luau measures it: the middle of the body is 3 above the floor
					local d = vector.create(at.X - x, (at.Y - 3) * 0.4, at.Z - z)
					if vector.magnitude(d) < 7.6 then -- WINDOW_REACH in Ride.luau
						places += 1
						trip:place(1, vector.create(x, 0, z))
						trip.windows[n].open = true
						trip:act(1, "use", "window:" .. n)
						t.ok(not trip.windows[n].open, `window {n} cannot be shut from {x}, {z}`)
						local was = trip.windows[n].curtain
						trip:act(1, "use", "curtain:" .. n)
						t.ok(trip.windows[n].curtain ~= was, `curtain {n} cannot be moved from {x}, {z}`)
					end
				end
			end
		end
		t.ok(places > 300, "the test stood nowhere")
	end)
	t.test("nobody at the wheel: the bus rolls out and stands, and the storm comes a little closer", function()
		local trip, pass = go({ 1 })
		trip:act(1, "wheel", false)
		pass(4)
		t.near(trip.speed, 0, 0.1)
		local lead, at = trip.lead, trip.dist
		pass(3)
		t.near(trip.dist, at, 0.1)
		t.near(trip.lead, lead + 3 * (Tune.pace(1, 1, 0) + Tune.PARKED), 0.1)
	end)

	t.test("the sign with the next step follows what the server tells, not only the first snapshot", function()
		local trip, pass, log = go({ 1 })
		trip.wantAt = math.huge
		local seen = trip:state() -- what a screen knows: one snapshot, then only news
		local read = 0
		local function sign()
			while read < #log do
				read += 1
				local e = log[read]
				if e[1] == "phase" then
					for k, v in e[2] do
						seen[k] = v
					end
				elseif e[1] == "crew" then
					seen.crew = e[2].list
				elseif e[1] == "cards" then
					seen.spots, seen.waiting = e[2].spots, e[2].waiting
				elseif e[1] == "wheel" then
					seen.driver = e[2].user
				end
			end
			return (Guide.pick(seen, trip.plan, 1, {}, BusPlan))
		end
		for _ = 1, 900 do
			pass(0.1)
			if trip.phase == "stop" then
				break
			end
		end
		t.eq(trip.phase, "stop")
		trip:act(1, "wheel", false)
		pass(3)
		t.eq(sign(), "job_let_on")
		trip:place(1, vector.create(-12, -1.5, 0))
		pass(0.2)
		t.eq(sign(), "job_let_on", "outside, beside the kids")
		t.eq(seen.crew[1].inside, false)
		trip:place(1, AISLE)
		pass(0.2)
		sign()
		t.eq(seen.crew[1].inside, true, "back inside")
	end)

	-- ------------------------------------------------------------ the owner's first playtest (docs/playtest-1.md)
	t.test("kids wait with their cards until somebody lets them on, for as long as it takes", function()
		local trip, pass, log = go({ 1 })
		trip.wantAt = math.huge
		trip.troubleDone, trip.dangerDone, trip.danger = true, true, nil
		trip.lead = 110
		trip.dist = trip:length() - 4
		pass(3)
		t.eq(trip.phase, "stop")
		pass(20)
		t.eq(next(trip.riders), nil, "nobody gets on alone")
		trip:place(1, BusPlan.STEP_OUT.Position)
		local let = 0
		for _ = 1, 60 do
			for spot = 1, 3 do
				local c = trip.spots[spot]
				if c then
					trip:act(1, "use", "wave:" .. c.w.rider.id)
					let += 1
				end
			end
			pass(0.5)
		end
		t.ok(let > 0 and next(trip.riders) ~= nil, "they are on")
		t.eq(trip.phase, "stop", "the bus waits for me")
		trip:place(1, AISLE)
		pass(5)
		t.eq(trip.phase, "stop", "and for a driver")
		trip:wheel(1)
		pass(Tune.SHUT + 2)
		t.eq(trip.phase, "road")
		t.ok(not heard(log, "rope", function(d)
			return d.user == 1 and d.from ~= nil
		end), "nobody had to run after the bus")
	end)
	t.test("alone I pull myself together once a trip, the second time the shift is over", function()
		local trip, pass = go({ 1 })
		kids(trip)
		trip:act(1, "wheel", false)
		trip:place(1, AISLE)
		fright(trip, 1, 100)
		pass(10)
		t.ok(trip.members[1].curled and trip.phase == "road", "it waits for me")
		for _ = 1, 60 do
			trip:act(1, "hold", "up:1", true)
			pass(0.1)
		end
		t.ok(not trip.members[1].curled, "up again")
		fright(trip, 1, 100)
		pass(4)
		t.eq(trip.phase, "over")
	end)
	t.test("foam runs out and comes back on its hook, so does the cocoa", function()
		local trip, pass, log = go({ 1 })
		kids(trip)
		trip:act(1, "wheel", false)
		trip:place(1, BusPlan.THINGS[1])
		trip:act(1, "use", "ext:101")
		t.eq(trip.members[1].item, "extinguisher")
		trip:act(1, "use", "spray:1")
		t.ok(heard(pass(0.1), "spray"))
		pass(Tune.FOAM_LASTS + 0.5)
		t.near(trip.charge[101], 0, 0.02)
		t.ok(not trip.members[1].spraying)
		trip:act(1, "use", "ext:101")
		pass(Tune.FOAM_BACK + 1)
		t.near(trip.charge[101], 1, 0.02)
		trip:place(1, BusPlan.MUGS[1])
		trip.cups, trip.mugs = 1, { 0, 0 }
		trip:act(1, "use", "mug:1")
		trip:act(1, "use", "mug:2")
		pass(4)
		t.eq(trip.mugs[1], 1)
		t.eq(trip.mugs[2], 0, "nothing left for a second one")
		t.ok(heard(log, "charge"))
	end)
	t.test("a puddle goes away without a mop, with one it is quicker", function()
		local took = {}
		for i, with in { false, true } do
			local trip, pass = go({ 1 })
			kids(trip)
			trip:act(1, "wheel", false)
			trip.mess = { { id = 7, at = vector.create(0, 0, 4) } } :: any
			trip:place(1, vector.create(0, 0, 3))
			trip.members[1].item = if with then "mop" else nil
			local from = trip.t
			while #trip.mess > 0 and trip.t < from + 9 do
				trip:act(1, "hold", "mess:7", true)
				pass(0.1)
			end
			took[i] = trip.t - from
		end
		t.ok(took[1] < 3 and took[2] < took[1], took[1] .. " and " .. took[2])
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
	t.test("with the switch KIDS_HELP on: after 8 s a happy kid climbs down and does it, once per trip", function()
		local trip, pass = go({ 1 })
		trip.tune = setmetatable({ KIDS_HELP = true, ALONE_UP = 0 }, { __index = Tune }) :: any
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
		trip.tune = setmetatable({ KIDS_HELP = true, ALONE_UP = 0 }, { __index = Tune }) :: any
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
	t.test(
		"the horn: the door stays open 3 s, then whoever is outside runs after the bus and comes in at the back",
		function()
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
			local list = pass(2.8)
			t.eq(heard(list, "horn").seconds, 3)
			t.ok(trip.door, "still open")
			t.eq(trip.phase, "stop")
			list = pass(9)
			t.eq(heard(list, "rope").user, 2)
			t.eq(heard(list, "rope").how, "back")
			t.eq(trip.phase, "road")
			t.ok(trip.members[2].inside)
		end
	)
	t.test("the horn works any time and hurries nobody when everybody is inside", function()
		local trip, pass = go({ 1 })
		drive(trip, 1)
		pass(1)
		t.eq(trip.phase, "road")
		trip:act(1, "use", "horn")
		t.eq(heard(pass(0.1), "horn").seconds, 0, "on the road")
		trip:act(1, "use", "horn")
		t.ok(not heard(pass(0.1), "horn"), "not twice in one breath")
		pass(1)
		trip:act(1, "use", "horn")
		t.ok(heard(pass(0.1), "horn"), "and again")
		for _ = 1, 60 do
			if trip.phase ~= "stop" then
				pass(0.5)
			end
		end
		trip:place(1, BusPlan.DRIVER.Position)
		trip:act(1, "use", "horn")
		t.eq(heard(pass(0.1), "horn").seconds, 0, "at a stop, standing beside the wheel")
		t.eq(trip.hornAt, nil, "no kid is left behind for it")
		trip:place(1, AISLE)
		pass(1)
		trip:act(1, "use", "horn")
		t.ok(not heard(pass(0.1), "horn"), "not from the aisle")
	end)
	t.test("home: the bus stands before the shut gate, then rolls in through the middle", function()
		local trip, pass = go({ 1 })
		drive(trip, 1)
		local n = #trip.plan.legs
		trip.leg, trip.phase, trip.dist, trip.speed, trip.troubleDone, trip.dangerDone = n, "road", 0, 46, true, true
		trip.plan.legs[n].bumps = {}
		local length = trip.plan.legs[n].seconds * BusPlan.DRIVE
		trip.dist = length - 300
		local stood, far, off = 0, 0, 0
		for _ = 1, 400 do
			if trip.phase == "road" then
				trip.members[1].steer = 1
				local before, at = trip.dist, trip.t
				pass(0.05)
				if
					trip.phase == "road"
					and math.abs(length - Tune.GATE - trip.dist) < 1
					and trip.dist - before < 0.01
				then
					stood += trip.t - at
				end
				if trip.dist > length - Tune.GATE + 2 then
					off = math.max(off, math.abs(trip.x))
				end
				far = math.max(far, trip.dist)
			end
		end
		t.ok(stood > Tune.GATE_OPENS - 0.4, "stood " .. stood)
		t.ok(off < 0.35, "no wall is touched: " .. off)
		t.eq(trip.phase, "workshop")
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

	-- ------------------------------------------------------------ blankets and the drying rack
	local function blankets(trip)
		local k = trip.rack
		local n = k.dry + #k.hang + #k.damp
		for _, r in trip.riders do
			n += if r.blanket and not r.copied then 1 else 0
		end
		for _, m in trip.members do
			n += if m.item == "blanket" or m.item == "wet" then 1 else 0
		end
		return n
	end
	t.test("trips 1 and 2: the pile never ends; from trip 3 on there are 3 to 6 blankets", function()
		t.eq(new({ 1 }).rack, nil)
		t.eq(new({ 1, 2 }, { trip = 2 }).rack, nil)
		for n, most in { 3, 4, 5, 6 } do
			local users = {}
			for u = 1, n do
				table.insert(users, u)
			end
			t.eq(new(users, { trip = 3 }).rack.dry, most)
		end
	end)
	t.test("a blanket gets damp on a kid, is hung up and is back on the pile, dry, by itself", function()
		local trip, pass = go({ 1, 2 }, { trip = 4 })
		kids(trip)
		local id = next(trip.riders)
		local r = trip.riders[id]
		local seat = BusPlan.SEATS[r.seat].at.Position
		trip:place(2, BusPlan.BLANKETS.Position)
		trip:act(2, "use", "blanket")
		t.eq(trip.rack.dry, 3)
		r.want, r.since = "cold", trip.t
		trip:place(2, seat)
		trip:act(2, "use", "kid:" .. id)
		t.eq(r.want, nil)
		t.ok(r.blanket)
		trip.dangerDone, trip.troubleDone = true, true
		pass(24)
		t.ok(r.blanket)
		pass(1.5)
		t.ok(not r.blanket, "kicked off")
		t.eq(#trip.rack.damp, 1)
		local n = trip.rack.damp[1]
		t.ok(n ~= r.seat, "it does not lie under the kid that has kicked it off")
		trip:act(2, "use", "damp:" .. n)
		t.eq(trip.members[2].item, "wet")
		r.want, r.since = "cold", trip.t
		trip:act(2, "use", "kid:" .. id)
		t.eq(r.want, "cold", "a damp one warms nobody")
		trip:place(2, trip.rackAt)
		trip:act(2, "use", "rack")
		t.eq(#trip.rack.hang, 1)
		t.eq(blankets(trip), 4)
		pass(19)
		t.eq(#trip.rack.hang, 1)
		pass(1.5)
		t.eq(#trip.rack.hang, 0)
		t.eq(trip.rack.dry, 4)
		-- the last ones are gone: nobody gets one out of nothing
		trip.rack.dry = 0
		trip:place(2, BusPlan.BLANKETS.Position)
		trip:act(2, "use", "blanket")
		t.eq(trip.members[2].item, nil)
	end)
	t.test(
		"three on the rack, five on the bigger one; empty paws push them out of the mirror for ten seconds",
		function()
			for places, parts in { [3] = {}, [5] = { rack5 = true } } do
				local trip, pass = go({ 1, 2 }, { trip = 4, parts = parts })
				trip:place(2, trip.rackAt)
				for _ = 1, places do
					trip.members[2].item = "wet"
					trip:act(2, "use", "rack")
				end
				t.eq(#trip.rack.hang, places)
				trip.members[2].item = "wet"
				trip:act(2, "use", "rack")
				t.eq(#trip.rack.hang, places, "full")
				trip.members[2].item = nil
				trip:act(2, "use", "rack")
				t.ok(trip:state(2).rack.aside)
				pass(10.3)
				t.ok(not trip:state(2).rack.aside)
			end
		end
	)
	t.test("the tester panel: every button of it does something", function()
		for _, x in
			{
				{ "alien", "copy" },
				{ "mischief" },
				{ "danger", "tapper" },
				{ "want", "cold" },
				{ "lamp" },
				{ "lead", 10 },
				{ "dry", 0 },
				{ "damp" },
				{ "trouble", "mud" },
				{ "wave" },
				{ "skip" },
			}
		do
			local trip, pass = go({ 1, 2 }, { trip = 4 })
			kids(trip)
			trip.dangerDone = true
			t.ok(trip:test(x[1], x[2]), x[1])
			pass(2)
			if x[1] == "wave" then
				t.ok(trip.waving, "the wave has begun")
			elseif x[1] == "trouble" then
				pass(12)
				t.eq(trip.phase, "trouble")
			end
		end
	end)
	-- ------------------------------------------------------------ the break at Lou's
	t.test("among friends the break has no end, with a stranger it is 90 s; the horn calls who dawdles", function()
		local trip, pass = new({ 1, 2 })
		trip:place(2, vector.create(20, -1.5, 0))
		drive(trip, 1)
		pass(200)
		t.eq(trip.phase, "workshop")
		trip:act(1, "use", "horn")
		pass(5)
		t.eq(trip.phase, "road")
		t.ok(trip.members[2].inside)
		local other, wait = new({ 1, 2 }, { leaveAt = 90 })
		other:place(2, vector.create(20, -1.5, 0))
		wait(89)
		t.eq(other.phase, "workshop")
		wait(4)
		t.eq(other.phase, "road", "also with nobody at the wheel")
	end)
	t.test("the drawing: who helped in the most ways, and not the same one twice when it is close", function()
		local helps = {
			[1] = { driver = 200 },
			[2] = { blankets = 4, cocoa = 3, comfort = 1 },
			[3] = { blankets = 9 },
		}
		local star, thanks = Star.pick(helps, { 1, 2, 3, 4 })
		t.eq(star.user, 2)
		t.eq(star.what, "blankets")
		t.eq(thanks["1"], "driver")
		t.eq(thanks["2"], nil)
		t.eq(thanks["4"], "passenger", "never nothing, never a bad word")
		helps[3].cocoa = 2
		t.eq(Star.pick(helps, { 1, 2, 3 }, { user = 2, what = "blankets" }).user, 3)
		t.eq(Star.pick(helps, { 2 }, { user = 2, what = "blankets" }).what, "cocoa", "alone: another drawing")
	end)
	-- ------------------------------------------------------------ carry them home (docs/what-connects.md, number 1)
	-- the bus stands at the first home, one kid that lives there is asleep on its seat
	local function sleeper(users)
		local trip, pass, log = go(users, { trip = 4 })
		trip.wantAt = math.huge
		local at
		for i, l in trip.plan.legs do
			at = at or (if l.stop.kind == "home" and not l.wave then i else nil)
		end
		trip.riders = {}
		local home = trip.plan.legs[at].stop.home
		trip.riders[90] = {
			rider = { id = 90, kid = "kid_09", kind = "hare", look = 1, home = home },
			seat = 6,
			mood = 0.7,
			since = 0,
			busy = 0,
			want = "asleep",
		} :: any
		trip.leg, trip.troubleDone, trip.dangerDone, trip.danger = at, true, true, nil
		trip.dist = trip:length() - 4
		pass(2)
		assert(trip.phase == "stop", "it is " .. trip.phase)
		return trip, pass, log
	end
	local function nudge(trip, pass, user)
		trip:act(user, "hold", "kid:90", true)
		pass(Tune.WAKE + 0.3)
		trip:act(user, "hold", "kid:90", false)
		assert(trip.riders[90].woke, "it did not wake")
	end
	t.test("a kid asleep at its stop: nudge it, take its hand, walk it to the grown-up at its door", function()
		local trip, pass = sleeper({ 1 })
		pass(6)
		t.eq(#trip.home, 0, "nobody wakes it")
		trip:place(1, BusPlan.SEATS[6].at.Position)
		trip:act(1, "use", "take:90")
		t.eq(trip.members[1].item, nil, "first it has to wake up")
		nudge(trip, pass, 1)
		pass(3)
		t.eq(#trip.home, 0, "woken, it still needs a hand")
		trip:act(1, "use", "take:90")
		t.ok(heard(pass(0.1), "lift", function(d)
			return d.id == 90 and d.by == 1
		end))
		trip:act(1, "wheel", true)
		trip:act(1, "use", "blanket")
		t.eq(trip.members[1].item, "kid", "its hand is in mine")
		trip:place(1, BusPlan.STEP_OUT.Position)
		trip:act(1, "use", "give")
		t.eq(#trip.home, 0, "not from the bus door")
		trip.members[1].courage = 50
		trip:place(1, BusPlan.FRONT_DOOR.Position)
		trip:act(1, "use", "give")
		local e = pass(0.1)
		t.ok(heard(e, "lay", function(d)
			return d.how == "door"
		end))
		t.ok(heard(e, "off"), "home")
		t.ok(heard(e, "say", function(d)
			return string.sub(d.line, 1, 8) == "slp_home"
		end))
		t.eq(#trip.home, 1)
		t.eq(trip.members[1].courage, 60)
	end)
	t.test("let go in the rain it is cross and walks home by itself; let go inside it waits for a hand", function()
		local trip, pass = sleeper({ 1 })
		trip:place(1, BusPlan.SEATS[6].at.Position)
		nudge(trip, pass, 1)
		trip:act(1, "use", "take:90")
		trip:act(1, "use", "down")
		t.eq(trip.riders[90].woke, true)
		t.eq(#trip.home, 0)
		trip:act(1, "use", "take:90")
		trip:place(1, BusPlan.STEP_OUT.Position)
		trip:act(1, "use", "down")
		t.ok(heard(pass(0.1), "lay", function(d)
			return d.how == "rain" and d.home
		end))
		t.ok(trip.riders[90].mood <= 0.3)
		pass(3)
		t.eq(#trip.home, 1)
		t.eq(trip.home[1].happy, false)
	end)
	t.test(
		"nobody walks it out: the bus waits a little longer, then it sleeps on to Lantern House. A friend who leaves lets go",
		function()
			local trip, pass, log = sleeper({ 1, 2 })
			trip:place(1, BusPlan.SEATS[6].at.Position)
			nudge(trip, pass, 1)
			trip:act(1, "use", "take:90")
			trip:leave(1)
			t.eq(trip.riders[90].arms, nil)
			trip:place(2, AISLE)
			pass(Tune.FETCH)
			trip:wheel(2)
			local leg = trip.leg
			pass(Tune.PATIENCE + 16 + Tune.CARRY_TIME + Tune.HORN)
			t.eq(trip.leg, leg + 1, "the bus goes on")
			t.ok(heard(log, "stays"))
			t.eq(trip.riders[90].want, "asleep")
			t.eq(trip.riders[90].woke, nil)
		end
	)
	t.test("woken, but nobody takes its hand before the bus has to go: it rides on and falls asleep again", function()
		local trip, pass, log = sleeper({ 1 })
		trip:place(1, BusPlan.SEATS[6].at.Position)
		nudge(trip, pass, 1)
		trip:place(1, AISLE)
		trip:wheel(1)
		trip:act(1, "use", "horn")
		pass(Tune.HORN + 3)
		t.eq(trip.phase, "stop", "the horn leaves no kid behind")
		pass(Tune.PATIENCE + 16 + Tune.CARRY_TIME + Tune.HORN)
		t.eq(trip.phase, "road")
		t.ok(heard(log, "stays"))
		t.eq(trip.riders[90].want, "asleep")
		t.eq(trip.riders[90].up, nil)
	end)
	for players = 1, 4 do
		t.test(
			"a crew of "
				.. players
				.. " wakes and walks nearly every sleeper home, and meets one on trip 1 and one on trip 2",
			function()
				local slept, walked = 0, 0
				for seed = 1, 6 do
					local met = {}
					require("../src/shared/Sim/Crews").play({
						bus = BusPlan,
						sample = Plain.Sample.plan,
						styles = table.create(players, "careful"),
						trips = 4,
						seed = seed * 17 + players,
						from = 1,
						new = true,
						hear = function(e, run)
							if e[1] == "want" and e[2].want == "asleep" then
								slept += 1
								met[run.trip.plan.trip] = true
							elseif e[1] == "lay" and e[2].how == "door" then
								walked += 1
							end
						end,
					})
					t.ok(met[1] and met[2], "nobody asleep on trip 1 or 2")
				end
				t.ok(walked >= slept * 0.8, players .. " players walked " .. walked .. " of " .. slept)
			end
		)
	end
	-- ------------------------------------------------------------ the kid in the costume (docs/wear.md, part 3)
	t.test("the kid in the costume: hold out a paw and the thing is back; nobody says a word and it is gone", function()
		for _, what in { "lamp", "mug", "blankets" } do
			for _, asked in { true, false } do
				local trip, pass, log = go({ 1 }, { trip = 4 })
				kids(trip)
				for _, r in trip.riders do
					r.seat = 5
					break
				end
				local before = trip:state()
				before = { lamps = #before.lamps, things = #before.things, dry = before.rack.dry }
				t.ok(trip:test("steal", what))
				local d = heard(pass(0.1), "take")
				t.eq(d.what, what)
				t.eq(#trip:state().missing, 1)
				t.eq(trip:state().missing[1].id, d.id)
				if what == "lamp" then
					t.eq(trip.lamps[d.n], false)
					trip:place(1, BusPlan.LAMPS[d.n])
					trip:act(1, "hold", "lamp:" .. d.n, true)
					pass(4)
					t.eq(trip.lamps[d.n], false, "there is no lamp to light")
				elseif what == "mug" then
					trip:place(1, BusPlan.MUGS[d.n])
					trip:act(1, "use", "mug:" .. d.n)
					pass(4)
					t.eq(trip.mugs[d.n], 0)
				end
				local r = trip.riders[d.id]
				if asked then
					trip:act(1, "wheel", false)
					trip:place(1, BusPlan.SEATS[r.seat].at.Position)
					trip:act(1, "use", "bag:" .. d.id)
					t.ok(heard(pass(0.1), "back", function(b)
						return b.what == what and b.by == 1
					end))
					t.eq(#trip.missing, 0)
					t.eq(#trip.things, before.things)
					t.eq(trip.rack.dry, before.dry)
					trip:act(1, "use", "bag:" .. d.id)
					t.ok(not heard(pass(0.1), "empty"), "not twice at once")
					pass(5)
					trip:act(1, "use", "bag:" .. d.id)
					t.ok(heard(pass(0.1), "empty"), "only sweets now")
				else
					local home = trip.plan.legs[trip.leg].stop
					home.kind, home.home = "home", r.rider.home
					trip.troubleDone, trip.dangerDone, trip.waveNext = true, true, 99
					trip.dist = trip:length() - 4
					pass(3)
					t.eq(trip.phase, "stop")
					t.ok(heard(log, "sneak", function(b)
						return b.id == d.id and b.seconds == Tune.SNEAK
					end))
					pass(Tune.SNEAK + 2)
					t.ok(heard(log, "lost"))
					t.eq(trip.missing[1].id, nil)
				end
			end
		end
	end)
	t.test("what it took is missing on the next trip, too, and back when a new run begins", function()
		local Run = require("../src/shared/Sim/Run")
		local Profile = require("../src/shared/Sim/Profile")
		local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 3, now = 0 })
		run:join(1, Profile.new())
		run.number = 4
		run.missing = { { what = "lamp", n = 7 }, { what = "mug", n = 2 } }
		run:prepare()
		local s = run.trip:state()
		t.eq(s.lamps[7], false)
		t.eq(#s.things, 1)
		t.eq(#s.missing, 2)
		run:begin(1)
		t.eq(#run.trip:state().missing, 0)
		t.eq(run.trip:state().lamps[7], true)
	end)
	t.test("a lost trip that begins again is told as a new one, also when everything else is the same", function()
		local Run = require("../src/shared/Sim/Run")
		local Profile = require("../src/shared/Sim/Profile")
		local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 3, now = 0 })
		run:join(1, Profile.new())
		local function last()
			local found
			for _, e in run:step(0.1) do
				if e[1] == "state" then
					found = e[2].state
				end
			end
			return found
		end
		local before = last()
		t.ok(before, "whoever joins is told everything")
		run.trip:finish("storm")
		for _ = 1, 12 do
			run:step(0.1)
		end
		run:act(1, "again")
		local after = last()
		t.ok(after, "and so is whoever begins again")
		t.eq(after.phase, "workshop")
		t.ok(after.begun ~= before.begun, "the client could not tell the new trip from the lost one")
		t.eq(next(after.riders), nil, "nobody of the lost trip is still on board")
	end)
	-- ------------------------------------------------------------ fresh air
	t.test("a kid that is too hot is happy as soon as somebody opens the window of its row", function()
		local trip, pass = go({ 1 })
		trip:act(1, "wheel", false) -- whoever drives has no hand free
		kids(trip, 0.5)
		trip.chores = 0
		for i = 1, 10 do
			trip.windows[i].open = false
		end
		local id, r = next(trip.riders)
		r.want, r.since = "hot", trip.t
		local row = BusPlan.SEATS[r.seat].row
		local other = row % 5 + 1
		trip:place(1, vector.create(-4, 0, BusPlan.ROW_Z[other]))
		trip:act(1, "use", "window:" .. other)
		t.eq(trip.riders[id].want, "hot", "the wrong window does not help")
		trip:place(1, vector.create(-4, 0, BusPlan.ROW_Z[row]))
		trip:act(1, "use", "window:" .. row)
		t.eq(trip.riders[id].want, nil)
		t.ok(trip.riders[id].mood > 0.5)
		-- pleasant for a while, then it is a draught
		local mood = trip.riders[id].mood
		pass(10)
		t.near(trip.riders[id].mood, mood, 0.001)
		pass(30)
		t.ok(trip.riders[id].mood < mood, "a window that stays open costs nothing")
	end)
	t.test("no window is opened in the storm: shutting it again would be a job for nothing", function()
		local trip = go({ 1 })
		trip:act(1, "wheel", false)
		trip.phase = "caught"
		trip:place(1, vector.create(-4, 0, BusPlan.ROW_Z[3]))
		trip:act(1, "use", "window:3")
		t.eq(trip.windows[3].open, false)
	end)
	t.test("somebody of the crew sits down, and gets up for a kid that needs the last place", function()
		local trip, pass = go({ 1, 2 })
		trip:act(1, "wheel", false)
		local at = BusPlan.SEATS[3].at.Position
		trip:place(1, at)
		trip:act(1, "use", "seat:15")
		t.eq(trip.members[1].seat, nil, "that bench is still folded up")
		trip:act(1, "use", "seat:3")
		t.eq(trip.members[1].seat, 3)
		trip:place(2, at)
		trip:act(2, "use", "seat:3")
		t.eq(trip.members[2].seat, nil, "one on each place")
		trip.members[1].courage = 50
		pass(2)
		t.ok(trip.members[1].courage > 50.5, "sitting is a rest")
		trip:act(1, "use", "stand")
		t.eq(trip.members[1].seat, nil)
		trip:act(1, "use", "seat:3")
		trip:act(1, "wheel", false)
		t.eq(trip.members[1].seat, 3)
		trip:place(1, vector.create(0, 0, 15))
		t.eq(trip.members[1].seat, nil, "whoever is somewhere else does not sit")
	end)
	t.test("a tall body on a seat hangs below the floor and is still on the bus", function()
		local trip, pass = go({ 1 })
		kids(trip)
		t.eq(trip.phase, "road")
		trip:act(1, "wheel", false)
		local n = 12
		local used = {}
		for _, r in trip.riders do
			used[r.seat] = true
		end
		while used[n] do
			n -= 1
		end
		local at = BusPlan.SEATS[n].at.Position
		trip:place(1, vector.create(at.X, 0, at.Z))
		trip:act(1, "use", "seat:" .. n)
		t.eq(trip.members[1].seat, n)
		trip:place(1, vector.create(at.X, -1.4, at.Z))
		t.ok(trip.members[1].inside)
		t.ok(not heard(pass(3), "rope"), "nobody pulls in who sits on the bus")
		t.eq(trip.members[1].seat, n)
		trip:act(1, "use", "stand")
		trip:place(1, vector.create(14, -1.5, 0))
		t.ok(not trip.members[1].inside, "beside the bus is outside")
		t.ok(heard(pass(2), "rope"), "who is left on the road is still fetched")
	end)
	-- ------------------------------------------------------------ harmless accidents (docs/what-connects.md, number 4)
	t.test("foam, box and brake: a laugh, never courage, never twice within 10 s", function()
		local trip, pass = go({ 1, 2, 3 }, { trip = 4 })
		kids(trip)
		trip:place(2, BusPlan.THINGS[1])
		trip:place(3, BusPlan.THINGS[1])
		trip:act(2, "use", "foam:3")
		t.ok(not heard(pass(0.1), "foam"), "without an extinguisher nothing comes out")
		trip:act(2, "use", "ext:101")
		trip:act(2, "use", "foam:3")
		trip:act(2, "use", "foam:3")
		local n = 0
		for _, e in pass(0.1) do
			n += if e[1] == "foam" then 1 else 0
		end
		t.eq(n, 1, "once")
		pass(6)
		trip:act(2, "use", "foam:3")
		t.ok(not heard(pass(0.1), "foam"), "not again so soon")
		-- into the box
		pass(5)
		local box = BusPlan.LOST_BOX.Position
		trip:act(2, "use", "ext:0")
		trip:place(2, AISLE)
		trip:place(3, AISLE)
		trip:act(2, "use", "put:3")
		t.ok(not heard(pass(0.1), "inbox"), "too far from the box")
		trip:place(2, box - trip.right * 4)
		trip:place(3, box - trip.right * 5)
		trip:act(2, "use", "put:3")
		t.ok(heard(pass(0.1), "inbox", function(d)
			return d.user == 3 and d.by == 2
		end))
		t.ok(heard(pass(Tune.IN_BOX), "outbox"))
		t.eq(trip.members[3].hat, true)
		-- the brake: the driver and whoever stands in the door stay on their feet
		trip.dist = 100 -- a short road would end while they wait
		pass(11)
		trip:feel(2, 0, false, true)
		trip:act(3, "point", AISLE)
		trip.speed, trip.squeaked = 46, false
		trip.troubleDone, trip.dangerDone, trip.dist = true, true, 100
		trip:feel(1, 0, true, false)
		local d = heard(pass(0.1), "sat")
		t.ok(d and #d.users == 1 and d.users[1] == 3)
		for u = 1, 3 do
			t.eq(trip.members[u].courage, 100, "nobody loses courage")
		end
	end)
	-- ------------------------------------------------------------ the kinder answers (docs/what-connects.md, number 3)
	t.test("a blanket for the Tapper, a cocoa for the Hitchhiker, a mug under the fire", function()
		local trip, pass = go({ 1, 2 }, { trip = 4 })
		kids(trip)
		pass(1)
		trip:test("danger", "tapper")
		pass(Tune.SIGN + 0.2)
		local n = trip.danger.n
		trip:place(2, BusPlan.WINDOWS[n].at.Position)
		trip:act(2, "use", "kind:tapper")
		t.ok(not heard(pass(0.1), "kind"), "empty paws give nothing")
		trip.members[2].item = "blanket"
		trip:act(2, "use", "kind:tapper")
		local e = pass(0.1)
		t.ok(heard(e, "kind", function(d)
			return d.id == "tapper" and d.by == 2
		end))
		t.ok(heard(e, "danger", function(d)
			return d.step == "right"
		end))
		t.eq(trip.members[2].item, nil, "the blanket is his now")
		-- the next time he only taps the song: nobody has to do anything
		pass(2)
		trip.members[1].courage = 50
		trip:test("danger", "tapper")
		e = pass(Tune.SIGN + Tune.TAP_SONG + 1)
		t.ok(heard(e, "danger", function(d)
			return d.step == "here" and d.kind == true
		end))
		t.ok(heard(e, "danger", function(d)
			return d.step == "right"
		end))
		t.ok(not heard(e, "danger", function(d)
			return d.step == "wrong"
		end))
		t.ok(
			heard(e, "brave", function(d)
				return d.user == 1 and d.why == "song"
			end),
			"a song makes braver"
		)
		-- a mug under the burning machine
		trip:test("danger", "fire")
		pass(Tune.SIGN + 0.2)
		trip:place(2, BusPlan.TEA.Position)
		trip:act(2, "use", "kind:fire")
		pass(0.1)
		t.eq(trip.members[2].item, "cocoa")
		local id, r = next(trip.riders)
		trip:place(2, BusPlan.SEATS[r.seat].at.Position)
		trip:act(2, "use", "kid:" .. id)
		t.ok(heard(pass(0.1), "kind", function(d)
			return d.id == "burnt"
		end))
		t.ok(trip.danger ~= nil, "it still has to be put out")
	end)
	t.test("the Hitchhiker who got a cocoa warns of what lies ahead", function()
		local trip, pass = go({ 1, 2 }, { trip = 4 })
		kids(trip)
		pass(1)
		trip:test("befriend", "hitchhiker")
		trip.dist, trip.troubleDone = 60, true
		trip:test("danger", "hitchhiker")
		local said, wrong = false, false
		for _ = 1, 400 do
			trip:feel(1, 0, false, false)
			for _, e in pass(0.05) do
				said = said or e[1] == "say" and string.find(e[2].line, "^dng_hit_kind_%d") ~= nil
				wrong = wrong or e[1] == "danger" and e[2].step == "wrong"
			end
		end
		t.ok(said, "his sign says something")
		t.ok(not wrong)
	end)
	-- ------------------------------------------------------------ stiff with cold (docs/what-connects.md, number 2)
	-- Changed on 25 December 2026, the owner's idea of the control panel: nobody carries the kid to the heater any more, and the
	-- block of ice is no longer thrown out of the door. Before, this test took it by "take", "heat" and "toss"; those three do
	-- nothing for a frozen kid now. It thaws where it sits: one warm thing 10 s, two of them half of it. More: panel.spec
	t.test(
		"a frozen kid thaws in its seat with something warm, or it is a block of ice that takes twice as long",
		function()
			for _, late in { false, true } do
				local trip, pass = go({ 1, 2 }, { trip = 4 })
				kids(trip)
				pass(0.5)
				trip:test("frozen")
				local d = heard(pass(0.1), "frozen")
				t.ok(d ~= nil, "one gets stiff")
				local r = trip.riders[d.id]
				t.eq(r.want, "frozen")
				local coins = trip.coins
				if late then
					local e = pass(Tune.FROZEN_TIME + 0.5)
					t.ok(heard(e, "thaw", function(x)
						return x.late and #x.caught <= 2
					end))
					t.ok(r.iced, "one block of ice")
				end
				trip:place(2, BusPlan.SEATS[r.seat].at.Position)
				trip:act(2, "use", "take:" .. d.id)
				pass(0.1)
				t.eq(trip.members[2].item, nil, "nobody carries it")
				trip.members[2].item = "blanket"
				trip:act(2, "use", "kid:" .. d.id)
				t.eq(trip.members[2].item, nil, "the blanket lies on it")
				local e = pass(Tune.THAW - 0.5)
				t.ok(not heard(e, "thaw"), "slowly")
				if late then
					t.ok(not heard(pass(Tune.THAW * (Tune.THAW_ICE - 1)), "thaw"), "ice takes longer")
				end
				e = pass(1)
				t.ok(heard(e, "thaw", function(x)
					return x.by == 2 and not x.late
				end))
				t.eq(r.want, nil)
				t.eq(r.iced, nil)
				t.ok(trip.coins > coins)
				t.ok(trip.riders[d.id] ~= nil, "it is still on board")
				if not late then
					t.ok(not heard(pass(26), "sneeze"))
				end
			end
		end
	)
	-- ------------------------------------------------------------ the needle and the gas stations (docs/wear.md, part 2)
	t.test("a danger hides the sign of a gas station, but not when the tank would not last another trip", function()
		for _, fuel in { 80, 30 } do
			local trip, pass = go({ 1, 2 }, { trip = 4 })
			kids(trip)
			trip.troubleDone, trip.dangerDone = true, true
			trip:test("fuel", fuel)
			trip.stations = { [trip.leg] = 0.7 }
			trip.dist = trip:length() * 0.7 - Tune.STATION_SIGN * BusPlan.DRIVE + 20
			trip:test("danger", "tapper")
			trip:feel(1, 1, false, false)
			local e = pass(1)
			t.ok(trip.danger, "the danger is there")
			local sign = heard(e, "station", function(d)
				return d.step == "sign"
			end)
			t.eq(sign ~= nil, fuel == 30, "sign with a tank of " .. fuel)
			if sign then
				t.ok(heard(pass(12), "station", function(d)
					return d.step == "in"
				end))
				t.eq(trip.danger, nil, "it does not come along")
			end
		end
	end)
	t.test("steer right and the bus turns in, the nozzle fills, forget it and it runs over", function()
		for _, how in { "in", "passed", "spill" } do
			local trip, pass = go({ 1, 2 }, { trip = 4 })
			kids(trip)
			trip.troubleDone, trip.dangerDone = true, true
			trip:test("fuel", 30)
			trip.dist = 40
			trip:test("station")
			local sign, came, gone = false, false, false
			for _ = 1, 260 do
				trip:feel(1, if how == "passed" then -1 else 1, false, false)
				for _, e in pass(0.05) do
					if e[1] == "station" then
						sign = sign or e[2].step == "sign"
						came = came or e[2].step == "in"
						gone = gone or e[2].step == "passed"
					end
				end
				if came or gone then
					break
				end
			end
			t.ok(sign, "a sign comes first")
			t.eq(gone, how == "passed")
			t.eq(came, how ~= "passed")
			if came then
				t.eq(trip.phase, "trouble")
				trip:place(2, BusPlan.PETROL)
				trip:act(2, "use", "nozzle")
				if how == "in" then
					pass(Tune.FILL + 0.3)
					t.eq(trip.fuel, 100)
					trip:act(2, "use", "nozzle")
					t.ok(not heard(pass(0.1), "station", function(d)
						return d.step == "spill"
					end))
				else
					t.ok(heard(pass(Tune.FILL + Tune.SPILL_AFTER + 0.3), "station", function(d)
						return d.step == "spill"
					end))
				end
				trip:place(2, AISLE)
				trip:wheel(1)
				pass(12)
				t.eq(trip.phase, "road", "and on it goes")
			end
		end
	end)
	t.test("an empty tank coughs along, never stands still, and turns in by itself", function()
		local trip, pass = go({ 1, 2 }, { trip = 4 })
		kids(trip)
		trip.troubleDone, trip.dangerDone = true, true
		trip:test("fuel", 0)
		trip.dist = 40
		trip:test("station")
		pass(3)
		t.ok(trip.speed > 10 and trip.speed <= BusPlan.SLOW + 0.1, "coughs at " .. trip.speed)
		pass(16)
		t.eq(trip.phase, "trouble")
		t.eq(trip.work and trip.work.id, "petrol")
	end)
	-- ------------------------------------------------------------ the bus itself breaks (docs/wear.md, part 4)
	t.test("a flat tire: it limps, the pedal pulls over, two at the wheel, and on at full speed", function()
		local trip, pass = go({ 1, 2 }, { trip = 4 })
		kids(trip)
		trip.troubleDone, trip.dangerDone, trip.stations = true, true, {}
		trip.dist = 40
		trip:test("break", "tyre")
		t.ok(heard(pass(0.1), "broken", function(d)
			return d.on and d.id == "tyre"
		end))
		pass(4)
		t.near(trip.speed, BusPlan.DRIVE * Tune.LIMP, 1)
		for _ = 1, 40 do
			trip:feel(1, 0, true, false)
			pass(0.05)
			if trip.phase == "trouble" then
				break
			end
		end
		t.eq(trip.phase, "trouble")
		t.eq(trip.work and trip.work.id, "tyre")
		local since = trip.t
		for u = 1, 2 do
			trip:place(u, BusPlan.FIX.tyre[u])
			trip:act(u, "hold", "work:" .. u, true)
		end
		while trip.work and trip.work.done < 1 and trip.t < since + 30 do
			for u = 1, 2 do
				trip:act(u, "hold", "work:" .. u, true)
			end
			pass(0.1)
		end
		t.near(trip.t - since, Tune.FIX_TIME / 2, 1.5)
		for u = 1, 2 do
			trip:place(u, AISLE)
		end
		pass(3)
		t.eq(trip.phase, "trouble", "it waits for a driver")
		trip:wheel(1)
		pass(3)
		t.eq(trip.phase, "road")
		t.eq(trip.broken, nil)
	end)
	-- ------------------------------------------------------------ the boss and Benno (docs/people.md)
	t.test(
		"the boss looks at three real things, a check pays, a cross costs nothing, and Benno's fate is decided once",
		function()
			for _, how in { "dark", "cocoa", "point", "nothing" } do
				local trip, pass = go({ 1, 2 }, { trip = if how == "dark" then 5 else 10 })
				kids(trip)
				trip.stories.trainee = 3 -- the boss only asks about somebody they have met
				trip.troubleDone, trip.dangerDone, trip.stations, trip.nail = true, true, {}, nil
				trip.bossLeg = trip.leg
				trip.plan.legs[trip.leg].wave = nil
				trip.dist = 0
				if how == "dark" then
					trip.lamps[4] = false
				end
				local boss = trip.bossLeg
				trip:test("ride")
				t.eq(trip.boss ~= nil, true, "he is on board, leg " .. boss)
				local coins, ticks, crosses, fate = trip.coins, 0, 0, nil
				for step = 1, 640 do
					trip.dist = math.min(trip.dist, 300)
					if how == "cocoa" and step == 170 then
						trip.members[2].item = "cocoa"
						trip:place(2, trip.boss.at)
						trip:act(2, "use", "boss")
					elseif how == "point" and step == 170 then
						trip.members[2].item = nil
						trip:act(2, "use", "trainee")
					end
					for _, e in pass(0.05) do
						if e[1] == "boss" and e[2].step == "check" then
							ticks += if e[2].ok then 1 else 0
							crosses += if e[2].ok then 0 else 1
						elseif e[1] == "trainee" and (e[2].step == "driver" or e[2].step == "boss") then
							t.eq(fate, nil, "only once")
							fate = e[2].step
						end
					end
				end
				t.eq(ticks + crosses, 3, how)
				t.ok(trip.coins >= coins + ticks * Tune.BOSS_TICK)
				if how == "dark" then
					t.ok(crosses >= 1, "a dark lamp is a cross")
					t.eq(fate, nil)
				else
					t.eq(fate, if how == "point" then "boss" else "driver", how)
				end
			end
		end
	)
	t.test(
		"praise, then something moves: another thing after every trip, and the first break of a run is quiet",
		function()
			local seen = {}
			for after = 0, 4 do
				local _, pass = new({ 1 }, { trip = after + 1, after = if after > 0 then after else nil, homes = 4 })
				local e = pass(30)
				local d = heard(e, "moves")
				t.eq(d ~= nil, after > 0)
				if d then
					t.ok(seen[after - 1] ~= d.what)
					seen[after] = d.what
					t.ok(heard(e, "ready"))
				end
			end
		end
	)
	-- ------------------------------------------------------------ a kid who has had enough (docs/wear.md, part 5)
	t.test(
		"forgotten twice it stands at the door: a paw or a cocoa keeps it, otherwise it walks and comes back",
		function()
			for _, how in { "paw", "cocoa", "kerb", "past" } do
				local trip, pass = go({ 1, 2 }, { trip = 4 })
				kids(trip)
				trip.troubleDone, trip.dangerDone, trip.stations, trip.nail = true, true, {}, nil
				trip:test("packs")
				local d = heard(pass(0.1), "packs")
				t.ok(d and d.on, how)
				local r = trip.riders[d.id]
				trip:place(2, BusPlan.IN)
				if how == "paw" then
					for _ = 1, 26 do
						trip:act(2, "hold", "stay:" .. d.id, true)
						pass(0.1)
					end
					t.eq(r.arms, 2, "talked round, it walks back on that paw")
					trip:place(2, BusPlan.SEATS[r.seat].at.Position)
					pass(0.1)
				elseif how == "cocoa" then
					trip.members[2].item = "cocoa"
					trip:act(2, "use", "stay:" .. d.id)
					pass(0.1)
				else
					trip:test("leaves")
					t.ok(heard(pass(0.1), "walker"), "it walks")
					local came
					for _ = 1, 500 do
						local ahead = trip.walker and trip.walker.at - trip.dist or -99
						trip:feel(
							1,
							if how == "kerb" then 1 else -1,
							how == "kerb" and ahead < 60 and ahead > -14,
							false
						)
						for _, e in pass(0.05) do
							if e[1] == "walker" and e[2].step ~= "off" then
								came = came or e[2].step
							end
						end
						if came then
							break
						end
					end
					t.eq(came, if how == "kerb" then "in" else "missed")
					if how == "past" then
						trip.dist = trip:length() - 60
						t.ok(heard(pass(14), "walker", function(x)
							return x.step == "waits"
						end))
					end
				end
				t.eq(r.arms, nil, how .. ": back on its seat")
				local isHome = false
				for _, k in trip.home do
					isHome = isHome or k.id == d.id
				end
				t.ok(trip.riders[d.id] ~= nil or isHome, "nobody is lost")
			end
		end
	)
	t.test("three kids pulled in at full speed jam the door; pushed and pulled it shuts again", function()
		local trip, pass = go({ 1, 2 }, { trip = 9 })
		kids(trip)
		trip.troubleDone, trip.dangerDone, trip.stations, trip.nail = true, true, {}, nil
		trip.dist, trip.speed = 60, BusPlan.DRIVE
		for _ = 1, Tune.JAM_KNOCKS do
			require("../src/shared/Sim/Trip").PIECES.tyre.landed(trip)
		end
		t.eq(trip.broken, "door")
		t.ok(
			heard(pass(6), "want", function(d)
				return d.want == "cold"
			end),
			"the wind comes in"
		)
		for _ = 1, 40 do
			trip:feel(1, 0, true, false)
			pass(0.05)
			if trip.phase == "trouble" then
				break
			end
		end
		for _ = 1, 230 do
			trip:place(1, BusPlan.FIX.door[1])
			trip:act(1, "hold", "work:1", true)
			pass(0.1)
			if trip.work == nil or trip.work.done >= 1 then
				break
			end
		end
		trip:place(1, AISLE)
		trip:place(2, AISLE)
		trip:wheel(1)
		pass(3)
		t.eq(trip.broken, nil, "one alone can do it")
		t.eq(trip.phase, "road")
	end)
end
