-- The control panel and what came with it: Sim/Panel, Silly, Lock, Loose, Rover, and the kid stiff with cold (Frozen).
-- Every case first makes sure that the thing itself has happened. scripts/undo.py takes each rule away and looks whether its case fails
local Plain = require("./plain")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Plan = require("../src/shared/Sim/Plan")
local Silly = require("../src/shared/Sim/Silly")
local Crews = require("../src/shared/Sim/Crews")
local Profile = require("../src/shared/Sim/Profile")
local BusPlan = Plain.BusPlan
local DT = 0.05

-- a bus on a long dry road without trouble, with kids on these seats who wish for nothing by themselves
local function ride(o)
	o = o or {}
	local users = o.users or { 1, 2 }
	local plan, secret = Plan.make({ seed = 3, trip = o.trip or 12, players = #users, parts = {} })
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = vector.create(0, 0, -2.5) })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = o.seed or 5, parts = o.parts })
	local log = {}
	local function pass(seconds, each)
		local new = {}
		for _ = 1, math.ceil(seconds / DT - 1e-6) do
			if each then
				each(trip)
			end
			for _, e in trip:step(DT) do
				table.insert(new, e)
				table.insert(log, e)
			end
		end
		return new
	end
	trip:place(1, BusPlan.DRIVER.Position)
	trip:act(1, "wheel", true)
	pass(3)
	assert(trip.phase == "road", "on the road")
	-- one leg that is as plain as can be
	trip.leg = 2
	plan.legs[2] = {
		land = "HILL",
		water = "dry",
		seconds = o.seconds or 400,
		seed = 1,
		bumps = o.bumps or {},
		stop = { kind = "lantern", place = "lantern", level = "dry", waiting = {}, seconds = 30 },
	}
	for k, v in o.leg or {} do
		plan.legs[2][k] = v
	end
	trip.water, trip.mode, trip.changeStep = "dry", "wheels", 0
	trip.dist, trip.troubleDone, trip.dangerDone, trip.lead = 0, o.leg == nil or o.leg.trouble == nil, true, 110
	trip.bumpNext, trip.waveNext, trip.soonDone, trip.roverAt = 1, 1, false, nil
	trip.wantAt, trip.leakAt, trip.fuel = math.huge, math.huge, 100
	for _, w in trip.windows do
		w.open = false
	end
	trip.mess = {}
	for i, seat in o.kids or { 1, 3, 5, 9 } do
		trip.riders[900 + i] = {
			rider = { id = 900 + i, kid = "kid_0" .. i, kind = "hare", look = 1, home = "fam_01" },
			seat = seat,
			mood = 0.7,
			since = 0,
			busy = 0,
		} :: any
	end
	pass(0.1)
	-- nothing happens by itself in these tests: the crew gets no chores for want of work
	local function still(t2)
		t2.emptyChoreAt, t2.wantAt, t2.leakAt, t2.quiet = math.huge, math.huge, math.huge, math.huge
	end
	local plainPass = pass
	pass = function(seconds, each)
		return plainPass(seconds, function(t2)
			still(t2)
			if each then
				each(t2)
			end
		end)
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
local function on(trip)
	local n = 0
	for _, h in trip.seatHeat do
		n += if h.on then 1 else 0
	end
	return n
end
-- the driver presses, as fast as a paw can
local function press(trip, pass, jobs, user)
	local all = {}
	for _, job in jobs do
		trip:act(user or 1, "use", job)
		for _, e in pass(Tune.PRESS_GAP + 0.1) do
			table.insert(all, e)
		end
	end
	return all
end

return function(t)
	-- ------------------------------------------------------------ one at a time
	t.test("the new things come one a trip, the heating first and never on trip 1", function()
		local froms = {}
		for _, k in { "HEAT", "MOTOR", "FUSE", "RED", "LOCK", "LOOSE", "ROVER", "FIDDLE" } do
			table.insert(froms, Tune[k .. "_FROM"])
		end
		t.ok(froms[1] >= 2, "trip 1 stays as it was")
		for i = 2, #froms do
			t.ok(froms[i] > froms[i - 1], "two new things on trip " .. froms[i])
		end
	end)
	t.test("a switch that is not there yet does nothing, and says so", function()
		for _, x in { { 1, "row:1" }, { 3, "shut" }, { 7, "red" }, { 8, "lock" } } do
			local trip, pass = ride({ trip = x[1] })
			trip.windows[4].open = true
			trip:act(1, "use", x[2])
			local e = pass(0.1)
			t.ok(
				heard(e, "no", function(d)
					return d.job == x[2]
				end),
				x[2] .. " on trip " .. x[1]
			)
			t.eq(on(trip), 0)
			t.ok(not trip.motor and not trip.silly and not trip.lock)
			local later, pass2 = ride({ trip = x[1] + 1 })
			later.windows[4].open, later.speed = true, BusPlan.DRIVE
			later:act(1, "use", x[2])
			t.ok(not heard(pass2(0.1), "no"), x[2] .. " on trip " .. x[1] + 1)
		end
	end)

	-- ------------------------------------------------------------ who may press
	t.test("the driver reaches the panel from the seat, a friend beside it too, nobody from the back", function()
		local trip, pass = ride()
		t.eq(trip.driver, 1)
		press(trip, pass, { "row:1" })
		t.eq(on(trip), 1, "the driver")
		trip:place(2, BusPlan.PANEL_STAND)
		press(trip, pass, { "row:2" }, 2)
		t.eq(on(trip), 2, "beside the driver")
		trip:place(2, vector.create(0, 0, -6))
		press(trip, pass, { "row:3" }, 2)
		t.eq(on(trip), 2, "from row 1")
		trip:act(1, "use", "blanket")
		t.eq(trip.members[1].item, nil, "the rest of the bus still asks the driver to get up")
	end)
	t.test("nobody presses faster than a paw can", function()
		local trip, pass = ride()
		for _ = 1, 10 do
			trip:act(1, "use", "row:1")
		end
		t.eq(on(trip), 1, "one of ten counts")
		pass(Tune.PRESS_GAP + 0.1)
		trip:act(1, "use", "row:1")
		t.eq(on(trip), 0)
	end)
	t.test("with a kid by the paw nobody presses a switch", function()
		local trip, pass = ride()
		trip:place(2, BusPlan.PANEL_STAND)
		trip.members[2].item, trip.members[2].itemId = "kid", 901
		trip:act(2, "use", "row:1")
		pass(0.1)
		t.eq(on(trip), 0)
	end)

	-- ------------------------------------------------------------ seat heating
	t.test("a heated row warms its cold kids in some seconds, a blanket at once, the other rows stay cold", function()
		local trip, pass = ride()
		trip.riders[901].want, trip.riders[902].want, trip.riders[903].want = "cold", "cold", "cold"
		press(trip, pass, { "row:1" }) -- seat 1 and 3 are in row 1, seat 5 in row 2
		local e = pass(3)
		t.ok(not heard(e, "care"), "not at once")
		e = pass(Tune.HEAT_UP + Tune.HEAT_CARE)
		t.ok(heard(e, "care", function(d)
			return d.id == 901 and d.item == "heat" and d.by == 1
		end))
		t.eq(trip.riders[901].want, nil)
		t.eq(trip.riders[902].want, nil)
		t.ok(trip.riders[901].mood > 0.9)
		t.eq(trip.riders[903].want, "cold", "row 2 was not heated")
		trip:place(2, BusPlan.SEATS[5].at.Position)
		trip.members[2].item = "blanket"
		trip:act(2, "use", "kid:903")
		t.eq(trip.riders[903].want, nil, "a blanket helps at once")
	end)
	t.test("a warm row that nobody needs makes its kids sweat; switched off they are fine again", function()
		local trip, pass = ride()
		press(trip, pass, { "row:1" })
		local e = pass(Tune.HEAT_NEED - 2)
		t.ok(not heard(e, "want"), "pleasant for a while")
		e = pass(4)
		t.ok(
			heard(e, "want", function(d)
				return d.want == "hot" and (d.id == 901 or d.id == 902)
			end),
			"one of row 1 sweats"
		)
		pass(Tune.HEAT_SWEAT + 1)
		t.eq(trip.riders[901].want, "hot")
		t.eq(trip.riders[902].want, "hot")
		t.eq(trip.riders[903].want, nil, "row 2 is not heated")
		press(trip, pass, { "row:1" })
		pass(Tune.HEAT_COOL + 1)
		t.eq(trip.riders[901].want, nil)
		t.eq(trip.riders[902].want, nil)
	end)
	t.test("while somebody in it is cold a row does not get too hot, and on the first trip with it never", function()
		local trip, pass = ride()
		press(trip, pass, { "row:1" })
		for _ = 1, 6 do
			trip.riders[901].want, trip.riders[901].since = "cold", trip.t
			trip.riders[901].heated = nil
			pass(Tune.HEAT_CARE + 2)
		end
		t.ok((trip.stats.heated or 0) >= 4, "it was warmed again and again")
		t.eq(trip.stats.sweats or 0, 0)
		local first, pass2 = ride({ trip = Tune.HEAT_FROM })
		press(first, pass2, { "row:1" })
		pass2(Tune.HEAT_NEED * 3)
		t.eq(on(first), 1, "it was on all the time")
		t.eq(first.stats.sweats or 0, 0, "trip 2 only shows the switch")
	end)
	t.test("nobody in a warm row wishes for a blanket, and the heater in front only dries", function()
		local cold, hot = { warm = 0, not_ = 0 }, 0
		for seed = 1, 60 do
			for _, warm in { false, true } do
				local trip, pass = ride({ kids = { 1 }, seed = seed })
				if warm then
					trip.seatHeat[1].on, trip.seatHeat[1].k = true, 1
				end
				trip.quiet = math.huge
				local e = pass(0.1, function(t2)
					t2.wantAt = 0
				end)
				local d = heard(e, "want")
				if d and d.want == "cold" then
					cold[if warm then "warm" else "not_"] += 1
				elseif d and d.want == "hot" then
					hot += 1
				end
			end
		end
		t.ok(cold.not_ > 10, "in a cold row they do: " .. cold.not_)
		t.eq(cold.warm, 0)
		t.eq(hot, 0, "row 1 is beside the heater")
	end)

	-- ------------------------------------------------------------ the window motor
	t.test("one button shuts every window with a motor, opens none and leaves the curtains", function()
		local trip, pass = ride()
		for n, w in trip.windows do
			w.open, w.curtain = true, n % 2 == 0
		end
		press(trip, pass, { "shut" })
		t.ok(trip.motor, "it runs")
		pass(1)
		local open = 0
		for _, w in trip.windows do
			open += if w.open then 1 else 0
		end
		t.ok(open > 0 and open < 10, "one after the other: " .. open)
		pass(Tune.MOTOR)
		for n, w in trip.windows do
			t.eq(w.open, false, "window " .. n)
			t.eq(w.curtain, n % 2 == 0, "curtain " .. n)
		end
		t.ok(not trip.motor)
		-- it rests: the next ones by hand
		trip.windows[2].open = true
		t.ok(heard(press(trip, pass, { "shut" }), "no"), "too soon")
		t.eq(trip.windows[2].open, true)
		pass(Tune.MOTOR_REST)
		press(trip, pass, { "shut" })
		pass(Tune.MOTOR)
		t.eq(trip.windows[2].open, false)
		t.ok(heard(press(trip, pass, { "shut" }), "no"), "all are shut: nothing opens")
		for _, w in trip.windows do
			t.eq(w.open, false)
		end
	end)
	t.test("held by the storm every window the motor shuts counts like one shut by hand", function()
		local trip, pass = ride()
		trip.lead = 0.01
		pass(0.6)
		t.eq(trip.phase, "caught")
		trip.stormAt = math.huge
		for n, w in trip.windows do
			w.open = n <= 3
		end
		local before = trip.done
		press(trip, pass, { "shut" })
		pass(Tune.MOTOR)
		t.eq(trip.done - before, 3)
	end)

	-- ------------------------------------------------------------ power and the fuse
	t.test("three things at once; the fourth blows the fuse, and everything is dark", function()
		local trip, pass = ride()
		press(trip, pass, { "row:1", "row:2", "row:3" })
		t.eq(on(trip), 3)
		t.eq(trip.fuse, nil)
		local e = press(trip, pass, { "row:4" })
		t.ok(heard(e, "fuse", function(d)
			return d.out and d.by == 1
		end))
		t.eq(on(trip), 0)
		t.ok(heard(press(trip, pass, { "row:1" }), "no"), "a dark switch does nothing")
		t.eq(on(trip), 0)
	end)
	t.test("the window motor takes power only while it runs", function()
		for _, wait_ in { false, true } do
			local trip, pass = ride()
			trip.windows[4].open = true
			press(trip, pass, { "row:1", "row:2", "shut" })
			t.ok(trip.motor)
			if wait_ then
				pass(Tune.MOTOR)
			end
			press(trip, pass, { "row:3" })
			t.eq(trip.fuse ~= nil, not wait_, "after it: " .. tostring(wait_))
		end
	end)
	t.test(
		"the fuse box is at the very back: one alone resets it, two twice as fast, and what was on comes back",
		function()
			t.ok(BusPlan.FUSE.Position.Z > BusPlan.ROW_Z[5] + 4, "behind the last row")
			local times = {}
			for hands = 1, 2 do
				local trip, pass = ride({ users = { 1, 2, 3 } })
				press(trip, pass, { "row:1", "row:4", "row:5", "row:2" })
				t.ok(trip.fuse)
				trip:act(2, "hold", "fuse", true)
				pass(Tune.FUSE_FIX + 1)
				t.ok(trip.fuse, "not from the middle of the bus")
				for u = 2, 1 + hands do
					trip:place(u, BusPlan.stand(BusPlan.FUSE.Position))
					trip:act(u, "hold", "fuse", true)
				end
				local from = trip.t
				while trip.fuse and trip.t - from < 10 do
					pass(DT)
				end
				times[hands] = trip.t - from
				t.eq(trip.fuse, nil)
				t.eq(on(trip), 3, "the three that were on, not the fourth")
				t.ok(trip.seatHeat[1].on and trip.seatHeat[4].on and trip.seatHeat[5].on)
			end
			t.near(times[1], Tune.FUSE_FIX, 0.2)
			t.near(times[2], Tune.FUSE_FIX / 2, 0.2)
		end
	)
	t.test("before the trip of the fuse a fourth switch only clicks", function()
		local trip, pass = ride({ trip = Tune.FUSE_FROM - 1 })
		local e = press(trip, pass, { "row:1", "row:2", "row:3", "row:4" })
		t.ok(heard(e, "no", function(d)
			return d.job == "row:4"
		end))
		t.eq(trip.fuse, nil)
		t.eq(on(trip), 3)
	end)
	t.test("the fourth power lamp from the shop makes room for four", function()
		local part = Profile.part("fuse4")
		t.ok(part and part.price > 200 and part.price < 280, "between the heater fan and the lamps")
		local trip, pass = ride({ parts = { fuse4 = true } })
		press(trip, pass, { "row:1", "row:2", "row:3", "row:4" })
		t.eq(on(trip), 4)
		t.eq(trip.fuse, nil)
		press(trip, pass, { "row:5" })
		t.ok(trip.fuse)
	end)

	-- ------------------------------------------------------------ the red button
	t.test("the red button does each of its silly things, one after the other, and costs and helps nothing", function()
		local trip, pass = ride()
		local seen, last = {}, nil
		for _ = 1, 24 do
			local lead, coins, mood, courage = trip.lead, trip.coins, trip.riders[901].mood, trip.members[1].courage
			local e = press(trip, pass, { "red" })
			local d = heard(e, "silly")
			t.ok(d and d.what and d.by == 1, "it does something")
			t.ok(d.what ~= last, "twice the same")
			last = d.what
			seen[d.what] = true
			t.ok(heard(press(trip, pass, { "red" }), "no"), "not before it is over")
			t.near(trip.lead, lead, 1.2, "lead")
			t.eq(trip.coins, coins)
			t.eq(trip.riders[901].mood, mood)
			t.eq(trip.members[1].courage, courage)
			pass(6)
			t.eq(trip.silly, nil)
		end
		for _, what in Silly({}).WHAT do
			t.ok(seen[what], what .. " never came")
		end
	end)
	t.test("the red button waits for the lever and for a danger, and gives way when one comes", function()
		for _, what in { "lever", "danger" } do
			local trip, pass = ride()
			local function comes()
				if what == "lever" then
					trip.pullTo, trip.pullTill = "boat", trip.t + 3
				else
					trip:test("danger", "tapper")
					t.ok(trip.danger, "the sign is there")
				end
			end
			press(trip, pass, { "red" })
			t.ok(trip.silly)
			comes()
			local e = pass(0.1)
			t.ok(
				heard(e, "silly", function(d)
					return d.what == nil
				end),
				"it stops for the " .. what
			)
			t.ok(heard(press(trip, pass, { "red" }), "no"))
			t.eq(trip.silly, nil)
		end
		-- and while the bus still changes after the lever
		local trip, pass = ride()
		trip.pullTo, trip.pullTill = "boat", trip.t + 0.2
		pass(1)
		t.eq(trip.pullTo, nil, "it was pulled")
		press(trip, pass, { "red" })
		t.eq(trip.silly, nil)
		pass(Tune.SILLY_AFTER_LEVER)
		press(trip, pass, { "red" })
		t.ok(trip.silly)
	end)

	-- ------------------------------------------------------------ stiff with cold
	t.test(
		"a frozen kid: its row or something warm thaws it, both together twice as fast, one alone in time",
		function()
			local took = {}
			for _, how in { "nothing", "row", "blanket", "cocoa", "both" } do
				local trip, pass = ride({ kids = { 9 }, users = { 1 } })
				trip:test("frozen")
				local r = trip.riders[901]
				t.ok(r.frozen, "it is stiff")
				local from = trip.t
				if how == "row" or how == "both" then
					trip.seatHeat[3].on, trip.seatHeat[3].k = true, 1
				end
				if how ~= "row" and how ~= "nothing" then
					trip:act(1, "wheel", false)
					trip:place(1, BusPlan.SEATS[9].at.Position)
					trip.members[1].item = if how == "cocoa" then "cocoa" else "blanket"
					trip:act(1, "use", "kid:901")
				end
				while r.frozen and not r.iced and trip.t - from < 60 do
					pass(DT)
				end
				took[how] = trip.t - from
				t.eq(r.iced == true, how == "nothing", how)
			end
			t.near(took.nothing, Tune.FROZEN_TIME, 0.3)
			t.near(took.row, Tune.THAW, 0.3)
			t.near(took.blanket, Tune.THAW, 0.3)
			t.near(took.cocoa, Tune.THAW, 0.3)
			t.near(took.both, Tune.THAW / 2, 0.3)
		end
	)
	t.test("one player alone who starts one of them within twelve seconds saves the kid", function()
		local trip, pass = ride({ kids = { 9 }, users = { 1 } })
		trip:test("frozen")
		pass(12)
		t.ok(trip.riders[901].frozen, "the clock runs")
		press(trip, pass, { "row:3" })
		pass(Tune.HEAT_UP + Tune.THAW)
		t.eq(trip.riders[901].frozen, nil)
		t.ok(not trip.riders[901].iced and trip.stats.warmed == 1)
	end)

	-- ------------------------------------------------------------ a fake at the panel
	local function withFake()
		local trip, pass = ride()
		local a = trip.aliens[1]
		a.mode, a.at = "kid", BusPlan.SEATS[13].at.Position
		a.rider = { id = a.id, kid = "kid_09", kind = "hare", look = 1, home = "fam_01" }
		trip.riders[a.id] = { rider = a.rider, seat = 11, mood = 0.7, since = 0, busy = 0, alien = a } :: any
		a.at = BusPlan.SEATS[11].at.Position
		a.eye, a.mischief = math.huge, math.huge
		return trip, pass, a
	end
	t.test("a fake that gets to the front turns the heating off or on, and goes back", function()
		for _, warm in { false, true } do
			local trip, pass, a = withFake()
			if warm then
				press(trip, pass, { "row:1", "row:2", "row:3" })
			end
			local before = on(trip)
			trip:test("fiddle")
			local e = pass(0.1)
			t.ok(heard(e, "fiddle", function(d)
				return d.step == "go" and d.id == a.id
			end) or trip.fiddler, "it gets up")
			local e2 = pass(6)
			local d = heard(e2, "fiddle", function(x)
				return x.step == "press"
			end)
			t.ok(d and trip.seatHeat[d.row].on == d.on, "it presses a switch")
			t.eq(on(trip), before + (if d.on then 1 else -1))
			t.eq(trip.fuse, nil, "never the fuse")
			pass(5)
			t.eq(trip.fiddler, nil, "it sits again")
		end
	end)
	t.test("caught on its way a fake changes nothing", function()
		local trip, pass, a = withFake()
		trip:test("fiddle")
		pass(1)
		t.ok(trip.fiddler and trip.fiddler.step == "go")
		trip:place(2, vector.create(0, 0, a.at.Z))
		trip:act(2, "use", "grab:" .. a.id)
		local e = pass(8)
		t.ok(a.mode ~= "kid", "it is out of its disguise")
		t.ok(not heard(e, "fiddle", function(x)
			return x.step == "press"
		end))
		t.eq(on(trip), 0)
	end)

	-- ------------------------------------------------------------ together with the bolder fakes and the sick kids
	-- it goes to the front the way Sim/Bold does it
	local function front(trip, pass, a, what)
		trip.PIECES.bold.test(trip, "bold", what)
		t.ok(trip.plot and trip.plot.id == a.id, "on its way")
		return pass(8)
	end
	t.test("a bold fake at the door plays with the heating, too, but not before its trip", function()
		for _, trips in { { Tune.FIDDLE_FROM, true }, { Tune.FIDDLE_FROM - 1, false } } do
			local trip, pass, a = withFake()
			trip.plan.trip = trips[1]
			local e = front(trip, pass, a, "door")
			t.ok(trip.plot and trip.plot.on, "it holds the door")
			local d = heard(e, "fiddle")
			t.eq(d ~= nil, trips[2], "trip " .. trips[1])
			if d then
				t.eq(d.step, "press")
				t.eq(d.id, a.id)
				t.eq(on(trip), 1, "one row is warm now")
			end
		end
	end)
	t.test("while the wheel is locked no fake sits down at it", function()
		local trip, pass, a = withFake()
		pass(3)
		press(trip, pass, { "lock" })
		trip:act(1, "wheel", false)
		t.ok(trip.lock and not trip.driver, "it rolls by itself")
		local e = front(trip, pass, a, "wheel")
		t.ok(trip.plot and trip.plot.on)
		t.eq(trip.plot.what, "door")
		t.ok(not heard(e, "bold", function(d)
			return d.on and d.what == "wheel"
		end))
	end)
	t.test("never two fakes on their way to the front", function()
		local trip, _, a = withFake()
		trip:test("fiddle")
		t.ok(trip.fiddler, "one is on its way")
		local other = { id = a.id + 1, mode = "kid", at = a.at }
		trip.tune = setmetatable({ BOLD_PRANK = 0 }, { __index = trip.tune })
		t.eq(trip.PIECES.bold.bolder(trip, other), true, "the other one waits")
		t.eq(trip.plot, nil)
		t.eq(other.bold, nil)
		trip.fiddler = nil
		trip.plot = { id = other.id, step = "front", what = "door" }
		trip:test("fiddle")
		t.eq(trip.fiddler, nil, "and the other way round")
	end)
	t.test("a warm seat does nothing for a sick kid", function()
		local trip, pass = ride()
		trip.riders[901].want, trip.riders[902].want = "sick", "cold"
		press(trip, pass, { "row:1" })
		pass(Tune.HEAT_UP + Tune.HEAT_CARE + 1)
		t.eq(trip.riders[902].want, nil, "the cold one beside it is warm")
		t.eq(trip.riders[901].want, "sick")
	end)
	t.test("after the wrong thing a cold kid shakes its head at the warm seat, too", function()
		local trip, pass = ride()
		trip.riders[901].want, trip.riders[902].want = "cold", "cold"
		press(trip, pass, { "row:1" })
		trip.riders[901].worse = trip.t + 20
		pass(Tune.HEAT_UP + Tune.HEAT_CARE + 1)
		t.eq(trip.riders[902].want, nil)
		t.eq(trip.riders[901].want, "cold", "not yet")
		pass(10)
		t.eq(trip.riders[901].want, nil, "now")
	end)
	t.test("a kid that a fake whispers to does not get up for the red button", function()
		local trip = ride({ kids = { 1 } })
		trip.plot = { id = 0, step = "scare", to = 901, till = math.huge }
		trip:test("rover")
		t.eq(trip.rover, nil)
		trip.plot = nil
		trip:test("rover")
		t.ok(trip.rover and trip.rover.id == 901)
	end)

	-- ------------------------------------------------------------ the wheel lock
	t.test("the locked wheel holds the bus for ten seconds without a driver, with a sign 3 s before the end", function()
		local trip, pass = ride()
		pass(4)
		trip:feel(1, 0.6, false, false)
		pass(0.5)
		trip:feel(1, 0, false, false)
		pass(0.1)
		local lane, dist, from = trip.x, trip.dist, trip.t
		t.ok(lane > 0.2, "in its lane")
		press(trip, pass, { "lock" })
		t.ok(trip.lock)
		trip:act(1, "wheel", false)
		t.eq(trip.driver, nil)
		local warned, over
		while trip.t - from < 16 do
			for _, e in pass(DT) do
				if e[1] == "lock" and e[2].left then
					warned = trip.t - from
				elseif e[1] == "lock" and e[2].seconds == 0 then
					over = over or trip.t - from
					t.near(trip.x, lane, 0.01, "it stays in its lane")
					t.near(trip.dist - dist, over * BusPlan.DRIVE, 12, "at full speed")
				end
			end
		end
		t.near(over or 0, Tune.LOCK, 0.4)
		t.near((over or 0) - (warned or 0), Tune.LOCK_WARN, 0.1)
		t.ok(trip.speed < 5, "nobody came back: it rolls out like always")
		t.eq(trip.phase, "road")
	end)
	t.test("back in time nothing happens, and whoever steers opens the lock", function()
		local trip, pass = ride()
		pass(4)
		press(trip, pass, { "lock" })
		trip:act(1, "wheel", false)
		pass(4)
		trip:act(1, "wheel", true)
		pass(8)
		t.eq(trip.lock, nil)
		t.ok(trip.speed > 40, "it never slowed down")
		pass(Tune.LOCK_AGAIN)
		press(trip, pass, { "lock" })
		t.ok(trip.lock)
		trip:feel(1, 1, false, false)
		pass(0.1)
		t.eq(trip.lock, nil)
	end)
	t.test("the wheel does not lock before anything that needs it", function()
		local near, far = 0.05, 0.9
		local cases = {
			clear = {},
			wave = { leg = { wave = { from = near, to = 0.3, kids = {} } } },
			lever = { leg = { change = { at = near, to = "boat" } } },
			turn = { leg = { turn = { at = near, to = "boat" } } },
			trouble = { leg = { trouble = { id = "tree", at = near, seed = 1 } } },
			danger = { leg = { danger = { id = "tapper", at = near, seed = 1 } } },
			stone = { bumps = { { at = near, x = 0.1 } } },
			["stone beside"] = { bumps = { { at = near, x = 0.8 } } },
			["far stone"] = { bumps = { { at = far, x = 0 } } },
			stop = { seconds = 9 },
		}
		local fine = { clear = true, ["stone beside"] = true, ["far stone"] = true }
		for name, o in cases do
			o.seconds = o.seconds or 100 -- the thing lies 5 s ahead
			local trip, pass = ride(o)
			if name == "danger" then
				trip.dangerDone = false
			end
			trip.speed = BusPlan.DRIVE
			press(trip, pass, { "lock" })
			t.eq(trip.lock ~= nil, fine[name] == true, name)
		end
		local trip, pass = ride()
		pass(4)
		trip:test("danger", "tapper")
		press(trip, pass, { "lock" })
		t.eq(trip.lock, nil, "with a danger on board")
		trip:place(2, BusPlan.PANEL_STAND)
		local other, pass2 = ride()
		pass2(4)
		other:place(2, BusPlan.PANEL_STAND)
		press(other, pass2, { "lock" }, 2)
		t.eq(other.lock, nil, "only at the wheel")
	end)

	-- ------------------------------------------------------------ what rolls into the aisle
	local function brake(trip, pass)
		trip.speed, trip.squeaked = BusPlan.DRIVE, false
		pass(0.1)
		trip:feel(1, 0, true, false)
		local e = pass(0.2)
		trip:feel(1, 0, false, false)
		return e
	end
	t.test("a hard brake with kids on board sends something into the aisle, driving gently does not", function()
		local trip, pass = ride()
		pass(6)
		t.eq(#trip.loose, 0, "full speed, straight on")
		local d = heard(brake(trip, pass), "roll")
		t.ok(d and trip.riders[d.owner], "somebody's")
		t.eq(#trip.loose, 1)
		local empty, pass2 = ride({ kids = {} })
		pass2(6)
		t.ok(not heard(brake(empty, pass2), "roll"), "nobody on board")
		t.ok(empty.squeaked, "but it was a hard brake")
	end)
	t.test("steering hard does it, too; going round one stone does not", function()
		local trip, pass = ride()
		pass(6)
		trip:feel(1, 1, false, false)
		pass(0.6)
		trip:feel(1, 0, false, false)
		pass(2)
		t.ok(trip.x > 0.7, "round a stone")
		t.eq(#trip.loose, 0)
		trip:feel(1, -1, false, false)
		pass(1.3)
		trip:feel(1, 0, false, false)
		t.eq(#trip.loose, 1, "from one side to the other")
	end)
	t.test("three at most, never in the middle, never two on one spot", function()
		local places = 0
		for seed = 1, 12 do
			local trip, pass = ride({ seed = seed, kids = { 1, 3, 5, 7, 9, 11 } })
			pass(6)
			for _ = 1, 6 do
				trip.looseAt = 0
				brake(trip, pass)
				pass(2)
			end
			t.eq(#trip.loose, Tune.LOOSE_MOST)
			for i, x in trip.loose do
				places += 1
				t.ok(math.abs(x.at.X) >= 1.4, "one walks past it")
				t.ok(math.abs(x.at.X) <= BusPlan.AISLE_X, "in the aisle")
				for k = i + 1, #trip.loose do
					local o = trip.loose[k].at
					t.ok(math.abs(o.Z - x.at.Z) + math.abs(o.X - x.at.X) > 2.9, "two in one place")
				end
			end
		end
		t.ok(places >= 30)
	end)
	t.test("who steps on it stumbles for a moment, once; picked up and given back it makes its owner happy", function()
		local trip, pass = ride()
		pass(6)
		brake(trip, pass)
		local x = trip.loose[1]
		trip:place(2, x.at)
		local e = pass(0.1)
		local sat = heard(e, "sat", function(d)
			return d.users[1] == 2 and d.on == x.id
		end)
		t.ok(sat and sat.seconds < 1.2)
		t.ok(not heard(pass(3), "sat"), "not again and again")
		trip:place(2, vector.create(0, 0, x.at.Z))
		trip:act(2, "use", "pick:" .. x.id)
		t.eq(trip.members[2].item, "own_" .. x.what)
		t.eq(#trip.loose, 0)
		local r, mood = trip.riders[x.owner], trip.riders[x.owner].mood
		trip:place(2, BusPlan.SEATS[r.seat].at.Position)
		trip:act(2, "use", "own:" .. x.owner)
		t.eq(trip.members[2].item, nil)
		t.ok(r.mood > mood)
	end)
	t.test("put down for something else it lies in the aisle again, and it goes home with its owner", function()
		local trip, pass = ride()
		pass(6)
		brake(trip, pass)
		local x = trip.loose[1]
		trip:place(2, vector.create(0, 0, x.at.Z))
		trip:act(2, "use", "pick:" .. x.id)
		t.ok(trip.owns[2])
		trip:place(2, vector.create(-2, 0, BusPlan.BLANKETS.Position.Z))
		trip:act(2, "use", "blanket")
		t.eq(trip.members[2].item, "blanket")
		t.eq(#trip.loose, 1)
		trip.riders[x.owner] = nil
		t.ok(heard(pass(0.1), "rolled"))
		t.eq(#trip.loose, 0)
	end)

	-- ------------------------------------------------------------ the kid that does not stay seated
	t.test("a bored kid walks to the front, presses the red button and goes back by itself", function()
		local trip, pass = ride()
		trip.riders[904].mood = 0.4
		trip:test("rover")
		t.ok(trip.rover and trip.rover.id == 904, "the one with the longest face")
		local steps, silly, coins, mood = {}, nil, trip.coins, trip.riders[904].mood
		for _, e in pass(30) do
			if e[1] == "rover" then
				table.insert(steps, e[2].step)
			elseif e[1] == "silly" and e[2].what then
				silly = e[2]
			end
		end
		t.eq(table.concat(steps, " "), "go reach press back home")
		t.ok(silly and silly.id == 904)
		t.eq(trip.rover, nil)
		t.eq(trip.riders[904].seat, 9)
		t.eq(trip.riders[904].mood, mood)
		t.eq(trip.coins, coins, "it costs nothing")
	end)
	t.test("take its paw and it walks back with you, and nothing is pressed", function()
		local trip, pass = ride()
		trip:test("rover")
		local x = trip.rover
		pass(2)
		trip:act(2, "use", "paw:" .. x.id)
		if x.step ~= "led" then
			trip:place(2, vector.create(0, 0, 14))
			trip:act(2, "use", "paw:" .. x.id)
			t.ok(x.step ~= "led", "not from far away")
			trip:place(2, x.at)
			trip:act(2, "use", "paw:" .. x.id)
		end
		t.eq(x.step, "led")
		t.eq(trip.members[2].item, "kid")
		pass(1)
		local seat = trip.riders[x.id].seat
		trip:place(2, vector.create(0, 0, BusPlan.SEATS[seat].at.Position.Z + 12))
		pass(0.5)
		t.eq(trip.members[2].item, "kid", "still on the way")
		trip:place(2, BusPlan.stand(BusPlan.SEATS[seat].at.Position))
		local e = pass(0.1)
		t.ok(heard(e, "lay", function(d)
			return d.how == "seat" and d.id == x.id
		end))
		t.eq(trip.members[2].item, nil)
		t.eq(trip.rover, nil)
		t.ok(not heard(pass(15), "silly"))
	end)
	t.test("when a danger comes the kid sits down, and grabbing it costs nobody anything", function()
		local trip, pass = ride()
		trip:test("rover")
		local x = trip.rover
		pass(8)
		t.eq(x.step, "reach")
		trip:place(2, BusPlan.PANEL_STAND)
		trip:act(2, "use", "grab:" .. x.id)
		t.eq(trip.stats.wrong, 0)
		trip:test("danger", "tapper")
		pass(0.1)
		t.eq(x.step, "back")
	end)

	-- ------------------------------------------------------------ for everybody the same
	t.test("whoever joins late sees the whole panel as it is", function()
		local trip, pass = ride()
		pass(6)
		press(trip, pass, { "row:2", "row:4", "red", "lock" })
		brake(trip, pass)
		trip:test("rover")
		local s = trip:state()
		t.ok(s.panel.rows[2] and s.panel.rows[4] and not s.panel.rows[1])
		t.eq(s.panel.used, 2)
		t.ok(s.silly.what and s.silly.seconds > 0)
		t.eq(#s.loose, 1)
		t.ok(s.rover.id)
		trip.fuse = { rows = {} }
		t.eq(trip:state().panel.out, true)
	end)
	t.test("switched off in Config the pieces leave the game as it was", function()
		local off = table.clone(require("../src/shared/Config").PART_B)
		for _, id in { "panel", "silly", "lock", "loose", "rover" } do
			off[id] = false
		end
		local topics = {}
		local r = Crews.play({
			bus = BusPlan,
			sample = Plain.Sample.plan,
			styles = { "careful", "careful" },
			trips = 3,
			seed = 77,
			from = 6,
			on = off,
			hear = function(e)
				topics[e[1]] = true
			end,
		})
		t.ok(r.trips >= 1)
		for _, topic in { "panel", "fuse", "silly", "lock", "roll", "rover", "fiddle", "lean" } do
			t.eq(topics[topic], nil, topic)
		end
	end)
	t.test("in whole trips fakes play with the heating, and somebody sees who it was", function()
		local pressed, caught, last = 0, 0, {}
		for seed = 1, 24 do
			if pressed >= 4 and caught >= 1 then
				break
			end
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "careful", "careful" },
				trips = 3,
				seed = seed * 31,
				from = 13,
				hear = function(e)
					if e[1] == "fiddle" and e[2].step == "press" then
						pressed += 1
						last[e[2].id] = true
					elseif e[1] == "plop" and last[e[2].id] then
						caught += 1
						last = {}
					elseif e[1] == "state" then
						last = {}
					end
				end,
			})
		end
		t.ok(pressed >= 4, "only " .. pressed .. " times")
		t.ok(caught >= 1, "it gave nobody away")
	end)
	for players = 1, 4 do
		t.test("careful crews of " .. players .. " use all of it, and nobody is stuck", function()
			local n, trips = {}, 0
			for seed = 1, 5 do
				local r = Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					styles = table.create(players, "careful"),
					trips = 5,
					seed = seed * 71 + players,
					from = 11,
					hear = function(e)
						local d = e[2]
						local k = if e[1] == "care" and (d.item == "heat" or d.item == "own")
							then d.item
							elseif e[1] == "rover" or e[1] == "fiddle" then e[1] .. d.step
							elseif e[1] == "lock" and d.by then "lock"
							else e[1]
						n[k] = (n[k] or 0) + 1
					end,
				})
				trips += r.trips
			end
			for _, k in { "heat", "own", "roll", "lock", "rovergo", "roverhome", "silly" } do
				t.ok((n[k] or 0) >= 1, k .. " never happened in " .. trips .. " trips")
			end
			t.ok(n.roverhome >= n.rovergo * 0.7, n.rovergo .. " got up, " .. n.roverhome .. " sat down again")
		end)
	end
end
