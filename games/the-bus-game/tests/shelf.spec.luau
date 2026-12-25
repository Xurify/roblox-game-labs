--!strict
-- The kids' own things and the shelves over the windows (Sim/Shelf, Sim/Own)
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local CrewShelf = require("../src/shared/Sim/CrewShelf") :: any
local Follow = require("../src/shared/Sim/Follow")
local Guide = require("../src/client/Ui/Guide")
local Own = require("../src/shared/Sim/Own")
local Papers = require("../src/shared/Sim/Papers")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Rng = require("../src/shared/Sim/Rng")
local Run = require("../src/shared/Sim/Run")
local Town = require("../src/shared/Town")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local P = Plain.BusPlan
local S = Tune.SHELF
local AISLE = vector.create(0, 0, -4)

local function has(events: { any }, topic: string, ok: ((any) -> boolean)?): any
	for _, e in events do
		if e[1] == topic and (not ok or ok(e[2])) then
			return e[2]
		end
	end
	return nil
end
-- At the first stop of the first trip, called trip 20: the honest kids 1 and 2 and the fake 3 stand at the door.
-- deal = who brings what, kept = what lies there from before
local function stop(o: any): (any, (number) -> { any })
	local plan, secret = Plain.Sample.plan()
	plan.trip = o.trip or 20
	-- three houses
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			local home = ({ "fam_01", "fam_02", "fam_09" })[w.rider.id]
			w.rider.home = home or w.rider.home
			w.card.home = home
		end
	end
	local crew = {}
	for _, user in o.users or { 1, 2 } do
		table.insert(crew, { user = user, animal = "bear", stripe = 1, at = AISLE, inside = true })
	end
	local trip: any =
		Trip.new(plan, secret, crew, { bus = P, now = 0, seed = o.seed or 7, parts = {}, small = {}, kept = o.kept })
	trip.deal = o.deal or {}
	trip.wantAt = math.huge
	local function pass(seconds: number): { any }
		local got = {}
		for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do
			for _, e in trip:step(0.05) do
				table.insert(got, e)
			end
		end
		return got
	end
	trip:wheel(crew[1].user)
	pass(2)
	trip.dist = trip:length() - 2
	pass(2)
	assert(trip.phase == "stop")
	return trip, pass
end
local function letIn(trip: any, pass: (number) -> { any }, list: { number })
	local me = trip.order[1]
	trip:place(me, P.CARD_SPOTS[2])
	for _, id in list do
		trip:act(me, "use", "wave:" .. id)
		pass(1)
	end
	for _, m in trip.members do
		trip:place(m.user, AISLE)
	end
end
local function road(o: any): (any, (number) -> { any })
	local trip, pass = stop(o)
	letIn(trip, pass, o.list or { 1, 2, 3 })
	trip:wheel(trip.order[1])
	pass(9)
	assert(trip.phase == "road", trip.phase)
	for _, a in trip.aliens do
		a.mischief, a.eye = math.huge, math.huge
	end
	trip.leakAt, trip.lead, trip.dangerDone, trip.troubleDone = math.huge, 100, true, true
	trip.plan.legs[trip.leg].bumps = {}
	return trip, pass
end
local function beside(trip: any, user: number, at: any)
	trip:place(user, vector.create(math.clamp(at.X, -3, 3), 0, at.Z))
end
local function seat(trip: any, id: number): any
	return P.SEATS[trip.riders[id].seat].at.Position
end
local function thing(trip: any, what: string): any
	for _, th in trip.own do
		if th.what == what then
			return th
		end
	end
	return nil
end
local function use(trip: any, pass: (number) -> { any }, user: number, job: string): { any }
	trip:act(user, "use", job)
	return pass(S.EVERY + 0.05)
end
-- takes it, wherever it is, and puts it on this shelf
local function up(trip: any, pass: (number) -> { any }, user: number, th: any, n: number): { any }
	if trip.driver == user then
		trip:wheel(nil)
	end
	beside(trip, user, trip.PIECES.shelf.place(trip, th))
	use(trip, pass, user, "pick:" .. th.id)
	assert(trip.members[user].item == "own_" .. th.what, "it is in the paws")
	beside(trip, user, P.SHELVES[n])
	return use(trip, pass, user, "shelf:" .. n)
end
-- to the next stop, where everybody of this home gets off
local function arrive(trip: any, pass: (number) -> { any }, home: string): { any }
	local s = trip.plan.legs[trip.leg].stop
	s.kind, s.home, s.waiting, s.card = "home", home, {}, nil
	if not trip.driver then
		trip:wheel(trip.order[1])
	end
	trip.dist = trip:length() - 2
	trip.soonDone = true
	local got = pass(2)
	assert(trip.phase == "stop", trip.phase)
	return got
end

return function(t: any)
	t.test("something big blocks the place beside its kid until it lies on a shelf, and the kid says so", function()
		local trip, pass = road({ deal = { [1] = "kite" } })
		local th, r = thing(trip, "kite"), trip.riders[1]
		t.eq(th.where, "seat")
		t.eq(math.abs(th.n - r.seat), 1, "right beside it")
		t.eq(P.SEATS[th.n].bench, P.SEATS[r.seat].bench, "on the same bench")
		t.eq(r.want, "shelf", "its wish")
		-- nobody sits on it, neither of the crew nor a kid
		beside(trip, 2, P.SEATS[th.n].at.Position)
		use(trip, pass, 2, "seat:" .. th.n)
		t.eq(trip.members[2].seat, nil)
		local got = up(trip, pass, 2, th, 3)
		t.eq(th.where, "shelf")
		t.eq(th.n, 3)
		t.eq(trip.members[2].item, nil)
		t.eq(r.want, nil, "it is happy")
		t.ok(has(got, "care"), "and says so")
		local n = if r.seat % 2 == 1 then r.seat + 1 else r.seat - 1
		beside(trip, 2, P.SEATS[n].at.Position)
		use(trip, pass, 2, "seat:" .. n)
		t.eq(trip.members[2].seat, n, "and the place is free")
	end)
	t.test("nobody listens: the wish stops for a while, comes back, and costs nobody any courage", function()
		local trip, pass = road({ deal = { [1] = "ring" } })
		t.eq(trip.riders[1].want, "shelf")
		local sad = trip.sad
		pass(S.ASK + 1)
		t.eq(trip.riders[1].want, nil)
		t.eq(trip.sad, sad)
		trip.dist = 0
		pass(S.ASK_AGAIN + 1)
		t.eq(trip.riders[1].want, "shelf", "again")
	end)
	t.test("the bus is full: the kid stands inside, the bus drives, and it sits down when the thing is up", function()
		local trip, pass = stop({ deal = { [1] = "pack" } })
		letIn(trip, pass, { 1 })
		-- everything else is taken
		local blocks = thing(trip, "pack").n
		for n = 1, 12 do
			if n ~= blocks and n ~= trip.riders[1].seat then
				trip.riders[100 + n] = {
					rider = { id = 100 + n, kid = "kid_01", home = "lantern", kind = "hare", look = 1 },
					seat = n,
					mood = 0.7,
					since = 0,
					busy = 0,
				}
			end
		end
		letIn(trip, pass, { 2 })
		local r = trip.riders[2]
		t.ok(r, "it is in")
		t.eq(r.seat, blocks, "this place will be its own")
		t.eq(r.stands, true)
		t.eq(trip:state().shelf.stands[1], 2, "everybody sees it stand")
		-- the fake as well: there is really no place left, so nobody is on a lap
		letIn(trip, pass, { 3 })
		t.eq(trip.riders[3], nil, "no room for one more")
		trip.spots, trip.queue = {}, {}
		trip:wheel(1)
		pass(6)
		t.eq(trip.phase, "road", "the bus drives all the same")
		t.eq(r.stands, true, "still")
		up(trip, pass, 2, thing(trip, "pack"), 2)
		pass(0.1)
		t.eq(r.stands, nil, "it sits")
		t.eq(#trip:state().shelf.stands, 0)
	end)
	t.test("whoever stands takes any other place that gets free", function()
		local trip, pass = road({ deal = { [1] = "pack" }, list = { 1, 2 } })
		local r = trip.riders[2]
		r.seat = thing(trip, "pack").n
		local got = pass(0.1)
		t.eq(r.stands, nil)
		t.ok(r.seat ~= thing(trip, "pack").n, "another one")
		t.eq((has(got, "seat") or {}).seat, r.seat, "and it is told")
	end)
	t.test("one thing on each shelf, only within reach, and nothing big goes back to its kid on the way", function()
		local trip, pass = road({ deal = { [1] = "kite", [2] = "ring" } })
		up(trip, pass, 2, thing(trip, "kite"), 2)
		local ring = thing(trip, "ring")
		beside(trip, 2, P.SEATS[ring.n].at.Position)
		use(trip, pass, 2, "pick:" .. ring.id)
		beside(trip, 2, P.SHELVES[2])
		use(trip, pass, 2, "shelf:2")
		t.eq(ring.where, "paw", "that one is full")
		use(trip, pass, 2, "shelf:5")
		t.eq(ring.where, "paw", "out of reach")
		beside(trip, 2, seat(trip, 2))
		t.ok(has(use(trip, pass, 2, "own:2"), "shrug"), "not yet")
		t.eq(ring.where, "paw")
	end)
	t.test("somebody who hugs a teddy is not so easily frightened", function()
		local calm = 0
		for seed = 1, 60 do
			local trip = road({ deal = { [1] = "teddy" }, seed = seed })
			t.eq(thing(trip, "teddy").where, "lap")
			trip.riders[1].want = nil
			trip.waving = true
			for _, id in { 2, 3 } do
				trip.riders[id].busy = math.huge
			end
			-- the wave frightens somebody, and only the first one can be
			trip.wantAt = 0
			trip.plan.legs[trip.leg].wave = nil
			-- nothing else to do, so that there is a wish at once
			trip.mess, trip.leaks, trip.rack.damp = {}, {}, {}
			for _, w in trip.windows do
				w.open = false
			end
			trip:step(0.05)
			calm += if trip.riders[1].want == "scared" then 0 else 1
		end
		t.ok(calm >= 15 and calm <= 45, calm .. " of 60 stayed calm")
	end)
	t.test("a scared kid is calm when it gets its teddy back, and sitting beside it still works, too", function()
		for _, way in { "teddy", "sit" } do
			local trip, pass = road({ deal = { [1] = "teddy" } })
			up(trip, pass, 2, thing(trip, "teddy"), 4)
			t.eq(thing(trip, "teddy").where, "shelf")
			trip.riders[1].want, trip.riders[1].since = "scared", trip.t
			trip.members[2].courage = 50
			if way == "teddy" then
				local th = thing(trip, "teddy")
				beside(trip, 2, P.SHELVES[4])
				use(trip, pass, 2, "pick:" .. th.id)
				beside(trip, 2, seat(trip, 1))
				use(trip, pass, 2, "own:1")
				t.eq(th.where, "lap")
			else
				beside(trip, 2, seat(trip, 1))
				trip:act(2, "hold", "kid:1", true)
				pass(Tune.SIT + 0.2)
			end
			t.eq(if trip.riders[1].want == "scared" then "scared" else "calm", "calm", way)
			t.ok(trip.members[2].courage > 60, way .. ": it makes me brave as well")
		end
	end)

	-- ------------------------------------------------------------ driving
	local function shelved(o: any?): (any, (number) -> { any }, any)
		local trip, pass = road({ deal = { [1] = "pack" }, trip = o and o.trip })
		up(trip, pass, 2, thing(trip, "pack"), 7)
		trip:wheel(1)
		pass(3)
		trip.dist = 0
		assert(trip.speed > 40, "at full speed")
		return trip, pass, thing(trip, "pack")
	end
	local WILD: { [string]: (any, (number) -> { any }) -> () } = {
		brake = function(trip, pass)
			trip:feel(1, 0, true, false)
			pass(0.7)
			trip:feel(1, 0, false, false)
		end,
		bump = function(trip, pass)
			trip.plan.legs[trip.leg].bumps = { { at = (trip.dist + 20) / trip:length(), x = trip.x } }
			trip.bumpNext, trip.water = 1, "dry"
			pass(0.6)
		end,
		turn = function(trip, pass)
			trip:feel(1, -1, false, false)
			pass(1)
			trip:feel(1, 1, false, false)
			pass(1.2)
			trip:feel(1, 0, false, false)
		end,
	}
	for what, drive in WILD do
		t.test("wild driving shakes one thing down, and everybody sees it wobble before: " .. what, function()
			local trip, pass, th = shelved()
			drive(trip, pass)
			t.ok(th.falls, "it wobbles")
			t.eq(th.where, "shelf", "but it is still up")
			local shown = trip:state().shelf.list[1]
			t.eq(shown.shaky, true, "to be seen")
			pass(S.WOBBLE + 0.1)
			t.eq(th.where, "floor")
			t.ok(math.abs(th.at.X) < P.AISLE_X, "in the aisle")
			-- up again it goes
			trip:wheel(nil)
			up(trip, pass, 2, th, 8)
			t.eq(th.n, 8)
		end)
	end
	t.test("whoever takes it while it wobbles has saved it", function()
		local trip, pass, th = shelved()
		WILD.brake(trip, pass)
		beside(trip, 2, P.SHELVES[7])
		use(trip, pass, 2, "pick:" .. th.id)
		pass(S.WOBBLE + 1)
		t.eq(th.where, "paw")
	end)
	t.test("careful driving never drops anything: a short pedal, around every bump, slowly to a stand", function()
		local trip, pass, th = shelved()
		local slowest = 99
		for i = 1, 12 do
			trip.dist = 0
			trip:feel(1, if i % 2 == 0 then 1 else -1, false, false)
			pass(0.55)
			trip:feel(1, 0, false, false)
			pass(0.3)
			-- easing off: down to walking pace in more than one go
			for _ = 1, 9 do
				trip:feel(1, 0, true, false)
				pass(0.25)
				slowest = math.min(slowest, trip.speed)
				trip:feel(1, 0, false, false)
				pass(0.2)
			end
			pass(1.5)
		end
		t.ok(slowest < S.SLOW, "as slow as with a hard brake, only later")
		t.eq(th.where, "shelf")
		t.eq(trip.stats.fell, nil)
	end)
	t.test("nothing falls before the trip on which it is new, and nothing in the storm wave", function()
		local trip, pass, th = shelved({ trip = S.FALL_FROM - 1 })
		WILD.brake(trip, pass)
		t.eq(th.falls, nil)
		trip, pass, th = shelved()
		trip.waving = true
		trip.PIECES.shelf.bump(trip)
		t.eq(th.falls, nil, "in the wave everybody has to brake")
	end)

	-- ------------------------------------------------------------ getting off
	t.test("at its stop a kid waits for its thing, and goes with it", function()
		local trip, pass = road({ deal = { [1] = "kite" }, list = { 1, 2 } })
		local th = thing(trip, "kite")
		up(trip, pass, 2, th, 6)
		trip:wheel(nil)
		arrive(trip, pass, trip.riders[1].rider.home)
		pass(2)
		t.ok(trip.riders[1], "it has not left")
		t.eq(trip.riders[1].want, "mine")
		beside(trip, 2, P.SHELVES[6])
		use(trip, pass, 2, "pick:" .. th.id)
		beside(trip, 2, seat(trip, 1))
		use(trip, pass, 2, "own:1")
		local got = pass(1.5)
		t.eq(trip.riders[1], nil, "home")
		t.eq(thing(trip, "kite"), nil, "with its kite")
		t.eq(has(got, "forgot"), nil)
	end)
	t.test("one paw holds the kid, the other one takes its thing from the shelf, and only that", function()
		local trip, pass = road({ deal = { [1] = "kite", [2] = "ring" }, users = { 1 } })
		up(trip, pass, 1, thing(trip, "kite"), 1)
		up(trip, pass, 1, thing(trip, "ring"), 2)
		local ring, kite = thing(trip, "ring"), thing(trip, "kite")
		arrive(trip, pass, trip.riders[1].rider.home)
		beside(trip, 1, seat(trip, 1))
		trip.riders[1].want = nil
		trip:act(1, "use", "take:1")
		pass(0.1)
		t.eq(trip.members[1].item, "kid")
		beside(trip, 1, P.SHELVES[2])
		use(trip, pass, 1, "pick:" .. ring.id)
		t.eq(ring.where, "shelf", "that is not its own")
		beside(trip, 1, P.SHELVES[1])
		use(trip, pass, 1, "pick:" .. kite.id)
		t.eq(kite.where, "lap")
		t.eq(trip.members[1].item, "kid", "still by the paw")
		trip:place(1, P.FRONT_DOOR.Position)
		trip:act(1, "use", "give")
		local got = pass(0.2)
		t.ok(has(got, "off"), "home")
		t.eq(has(got, "forgot"), nil)
		t.eq(thing(trip, "kite"), nil)
	end)
	t.test("forgotten: the kid still gets home, a little less happy, and the thing stays", function()
		local trip, pass = road({ deal = { [1] = "kite" } })
		up(trip, pass, 2, thing(trip, "kite"), 6)
		trip:wheel(nil)
		trip.riders[1].mood = 0.7
		local got = arrive(trip, pass, trip.riders[1].rider.home)
		for _, e in pass(S.OFF_WAIT + 3) do
			table.insert(got, e)
		end
		t.eq(trip.riders[1], nil, "home")
		t.eq(#trip.home, 1)
		t.eq(trip.home[1].happy, false)
		local kid = trip.home[1].kid
		local f = has(got, "forgot")
		t.ok(f and f.kid == kid and f.what == "kite" and f.keeper == 1, "told once, to be saved")
		t.eq(thing(trip, "kite").where, "shelf")
		t.eq(trip.over, nil)
	end)
	t.test("the number counts: another kid shakes its head, a brother may take it", function()
		local trip, pass = road({ deal = { [1] = "teddy", [2] = "satchel" } })
		local teddy, bag = thing(trip, "teddy"), thing(trip, "satchel")
		up(trip, pass, 2, bag, 5)
		up(trip, pass, 2, teddy, 4)
		beside(trip, 2, P.SHELVES[4])
		use(trip, pass, 2, "pick:" .. teddy.id)
		beside(trip, 2, seat(trip, 2))
		t.ok(has(use(trip, pass, 2, "own:2"), "shrug"), "not mine")
		t.eq(teddy.where, "paw")
		-- now they live in the same house
		trip.riders[2].rider.home = trip.riders[1].rider.home
		bag.home = teddy.home
		use(trip, pass, 2, "own:2")
		t.eq(teddy.where, "lap")
		t.eq(teddy.n, 2)
		t.eq(bag.owner, 1, "so the other one is for its brother")
	end)

	-- ------------------------------------------------------------ kept for the next time
	t.test("what was forgotten lies there on a later trip, and is given back for a small thank-you", function()
		local kid = Plain.Sample.plan().legs[1].stop.waiting[1].rider.kid
		Town.KIDS[kid].home, Town.KIDS[kid].was = "fam_01", Town.KIDS[kid].home
		local trip, pass = road({ kept = { { kid = kid, what = "teddy", user = 1 } }, list = { 1, 2 } })
		local th = thing(trip, "teddy")
		Town.KIDS[kid].home = Town.KIDS[kid].was
		t.eq(th.where, "shelf")
		t.eq(th.owner, 1)
		pass(3)
		t.eq(trip.riders[1].want, "mine", "it has seen it")
		local coins = trip.coins
		beside(trip, 2, P.SHELVES[th.n])
		use(trip, pass, 2, "pick:" .. th.id)
		beside(trip, 2, seat(trip, 1))
		local got = use(trip, pass, 2, "own:1")
		t.eq((has(got, "thanks") or {}).kid, kid)
		t.eq(trip.coins, coins + S.THANKS)
		t.eq(th.where, "lap")
		t.eq(trip.riders[1].want, nil)
	end)
	t.test("the save keeps it: once, also with friends; old saves load, broken ones too", function()
		local old = Profile.new() :: any
		old.kept = nil
		old.coins = 12
		local d = Profile.read(old)
		t.eq(d.coins, 12)
		t.eq(next(d.kept), nil)
		d = Profile.read({ v = 2, kept = { kid_01 = "kite", kid_99 = "kite", kid_02 = "car", [3] = "kite" } })
		t.eq(d.kept.kid_01, "kite")
		t.eq(d.kept.kid_99, nil)
		t.eq(d.kept.kid_02, nil)
		t.eq(Profile.merge(d, Profile.new()).kept.kid_01, "kite")

		local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 3, now = 0 })
		local a, b = Profile.new(), Profile.new()
		a.trips, b.trips = 5, 5
		local saved = {}
		run.changed = function(user: number)
			saved[user] = true
		end
		run:join(1, a)
		run:join(2, b)
		table.insert(run.trip.out, { "forgot", { kid = "kid_01", what = "ring", keeper = 1 } } :: any)
		run:step(0.05)
		t.eq(a.kept.kid_01, "ring")
		t.eq(b.kept.kid_01, nil, "only one of them has it")
		t.eq(saved[1], true)
		run.number = 6
		run:prepare()
		t.ok(thing(run.trip, "ring"), "there it lies")
		-- it goes with the one who keeps it
		run.trip.phase = "road"
		run:leave(1)
		t.eq(thing(run.trip, "ring"), nil)
		run.trip.phase = "workshop"
		run:join(1, a)
		table.insert(run.trip.out, { "thanks", { kid = "kid_01", id = 1 } } :: any)
		run:step(0.05)
		t.eq(a.kept.kid_01, nil, "given back")
	end)

	-- ------------------------------------------------------------ tools
	t.test("a blanket and the extinguisher can be parked, everybody finds them there, and none is lost", function()
		local trip, pass = road({})
		local dry = trip.rack.dry
		trip:place(2, P.BLANKETS.Position)
		use(trip, pass, 2, "blanket")
		beside(trip, 2, P.SHELVES[2])
		use(trip, pass, 2, "shelf:2")
		t.eq(thing(trip, "blanket").where, "shelf")
		t.eq(trip.rack.dry, dry - 1)
		use(trip, pass, 2, "pick:" .. thing(trip, "blanket").id)
		t.eq(trip.members[2].item, "blanket")
		t.eq(thing(trip, "blanket"), nil)
		trip:place(2, P.THINGS[1])
		use(trip, pass, 2, "ext:101")
		beside(trip, 2, P.SHELVES[2])
		use(trip, pass, 2, "shelf:2")
		t.eq(trip.members[2].item, nil)
		t.eq(trip.things[1].at, P.SHELVES[2], "whoever looks for it is told where")
		trip:place(2, P.THINGS[1])
		use(trip, pass, 2, "ext:101")
		t.eq(trip.members[2].item, nil, "it is not at its hook")
		beside(trip, 2, P.SHELVES[2])
		use(trip, pass, 2, "ext:101")
		t.eq(trip.members[2].item, "extinguisher", "the same job works up there")
		t.eq(trip.things[1].at, nil)
		-- with it the fire goes out
		trip:test("danger", "fire")
		trip:place(2, P.TEA.Position)
		trip.danger.step = "here"
		trip:act(2, "hold", "fire", true)
		pass(Tune.SPRAY + 0.3)
		t.eq(trip.danger, nil)
		-- cocoa is not put up
		trip.members[2].item = "cocoa"
		beside(trip, 2, P.SHELVES[3])
		use(trip, pass, 2, "shelf:3")
		t.eq(trip.members[2].item, "cocoa")
	end)

	-- ------------------------------------------------------------ the trick
	t.test("what rolls down the aisle has the same jobs: numbers that are not from a shelf are left to it", function()
		local trip = road({ deal = { [1] = "kite" } })
		local shelf, m = trip.PIECES.shelf, trip.members[2]
		t.ok(thing(trip, "kite").id > 1000, "no number of theirs")
		t.eq(shelf.use(trip, m, "pick", 1), nil)
		t.eq(shelf.use(trip, m, "own", 1), nil, "nothing from here in the paws")
		t.eq(shelf.use(trip, m, "pick", thing(trip, "kite").id), true)
	end)
	t.test("a fake points at something with a number that is not on his card. An honest kid never does", function()
		local trip, pass = road({ deal = { [1] = "kite" } })
		local th, fake = thing(trip, "kite"), trip.riders[3]
		up(trip, pass, 2, th, 6)
		trip:wheel(1)
		trip.dist = 0
		local got = pass(S.CLAIM_AFTER + 5)
		local claim = has(got, "want", function(d)
			return d.want == "mine"
		end)
		t.eq(claim and claim.id, 3, "only the fake")
		local card = fake.card or Papers.honest(fake.rider)
		t.ok(Town.HOMES[th.home].number ~= Papers.number(card), "not the number on his card")
		t.ok(th.home ~= fake.rider.home, "nor the one on his cap")
		-- whoever believes him gives it away. When he is caught it lies there again
		trip:wheel(nil)
		beside(trip, 2, P.SHELVES[6])
		use(trip, pass, 2, "pick:" .. th.id)
		beside(trip, 2, seat(trip, 3))
		use(trip, pass, 2, "own:3")
		t.eq(th.where, "lap")
		t.eq(th.n, 3)
		t.eq(th.owner, 1, "it still belongs to the other one")
		trip:act(2, "use", "check:3")
		pass(1)
		trip:act(2, "use", "grab:3")
		pass(0.1)
		t.eq(th.where, "floor")
	end)
	t.test("honest kids: in 200 trips nobody wants something with another number", function()
		local asked = 0
		for seed = 1, 200 do
			local plan, secret =
				Plan.make({ seed = seed * 31, trip = 17 + seed % 9, players = seed % 4 + 1, parts = {} })
			local trip: any = Trip.new(plan, secret, { { user = 1, inside = true, at = AISLE } }, {
				bus = P,
				seed = seed,
				kept = {
					{
						kid = plan.legs[2].stop.waiting[1] and plan.legs[2].stop.waiting[1].rider.kid or "kid_01",
						what = "teddy",
						user = 1,
					},
				},
			})
			trip.phase = "road"
			trip.leg = 1
			for _, l in plan.legs do
				if l.stop.kind == "school" then
					for i, w in l.stop.waiting do
						if i <= 10 then
							Trip.PIECES.shelf.boarded(trip, { rider = w.rider, seat = i, busy = 0, mood = 0.7 })
							trip.riders[w.rider.id] =
								{ rider = w.rider, card = w.card, seat = i, mood = 0.7, busy = 0, since = 0 }
						end
					end
				end
			end
			for _, th in trip.own do
				local r = th.owner and trip.riders[th.owner]
				if r then
					asked += 1
					t.eq(th.home, r.rider.home, "seed " .. seed)
				end
			end
		end
		t.ok(asked > 200, "only " .. asked)
	end)

	-- ------------------------------------------------------------ which trip brings what
	t.test("one new thing at a time: trips 1 to 6 have none, 7 has one, and never more than three", function()
		local news = { S.BIG_FROM, S.OWN_FROM, S.FALL_FROM, S.PARK_FROM, S.TRICK_FROM }
		for i, trip in news do
			t.ok(i == 1 or trip > news[i - 1], "one after the other")
		end
		t.ok(S.KEPT_FROM > 2, "trips 1 and 2 stay calm")
		local most = { 0, 0, 0, 0 }
		for seed = 1, 400 do
			local trip, players = seed % 25 + 1, seed % 4 + 1
			local plan, secret = Plan.make({ seed = seed * 17, trip = trip, players = players, parts = {} })
			local deal = Own.deal(plan, secret, players, {}, S)
			local again = Own.deal(plan, secret, players, {}, S)
			local big, small, fakes = 0, 0, {}
			for _, a in secret.aliens do
				fakes[a.rider] = true
			end
			for _, l in plan.legs do
				for _, w in l.stop.waiting do
					if deal[w.rider.id] then
						t.eq(w.rider.home, Town.KIDS[w.rider.kid].home, "not while it lives with friends")
					end
				end
			end
			for id, what in deal do
				t.eq(again[id], what, "the same seed")
				t.ok(not fakes[id], "a fake brings nothing")
				big += if Own.IS[what] == "big" then 1 else 0
				small += if Own.IS[what] == "small" then 1 else 0
			end
			if trip < S.BIG_FROM then
				t.eq(next(deal), nil, "trip " .. trip)
			elseif trip == S.BIG_FROM then
				t.eq(big, 1)
				t.eq(small, 0)
			end
			t.ok(trip % 5 ~= 0 or big == 0, "the boss and the big storm are enough")
			if table.find(plan.twists or {}, "bags") then
				t.eq(small, 0, "every lap has a bag today")
			end
			most[players] = math.max(most[players], big)
		end
		t.eq(most[1], 1, "alone")
		t.ok(most[2] == 2 and most[4] == 3, "with friends")
	end)

	t.test("never more big things on the bus than allowed, together with the forgotten ones", function()
		local full = 0
		for seed = 1, 120 do
			local players = seed % 4 + 1
			local plan, secret = Plan.make({ seed = seed * 13, trip = 17 + seed % 3, players = players, parts = {} })
			local kept = {}
			for i, kid in { "kid_01", "kid_02", "kid_03", "kid_04" } do
				if i <= seed % 5 then
					kept[i] = { kid = kid, what = Own.BIG[i % 3 + 1], user = 1 }
				end
			end
			local trip: any = Trip.new(
				plan,
				secret,
				{ { user = 1, inside = true, at = AISLE } },
				{ bus = P, seed = seed, kept = kept }
			)
			local big = 0
			for _, what in trip.deal do
				big += if Own.IS[what] == "big" then 1 else 0
			end
			for _, th in trip.own do
				big += if th.big then 1 else 0
			end
			t.ok(big <= S.BIG_MOST[players], big .. " for " .. players)
			full += if big == S.BIG_MOST[players] then 1 else 0
		end
		t.ok(full > 40, "they do come")
	end)

	-- ------------------------------------------------------------ nothing lost, nothing doubled
	local function whole(trip: any)
		local seats, shelves, ids = {}, {}, {}
		for _, th in trip.own do
			t.ok(not ids[th.id], "twice in the list")
			ids[th.id] = true
			if th.where == "seat" then
				t.ok(not seats[th.n], "two on one seat")
				seats[th.n] = true
			elseif th.where == "shelf" then
				t.ok(not shelves[th.n] and P.SHELVES[th.n], "two on one shelf")
				shelves[th.n] = true
			elseif th.where == "floor" then
				t.ok(math.abs(th.at.X) <= P.AISLE_X and math.abs(th.at.Z) < 22, "somewhere nobody finds it")
			elseif th.where == "paw" then
				local m = trip.members[th.by]
				t.ok(m and m.item == "own_" .. th.what and m.itemId == th.id, "in no paw")
			end
		end
		for _, m in trip.members do
			t.ok(string.sub(m.item or "", 1, 4) ~= "own_" or ids[m.itemId], "a thing in the paw that does not exist")
		end
		for _, r in trip.riders do
			t.ok(not seats[r.seat] or r.stands or r.up or r.arms or trip.t - (r.busy or 0) < 1, "sits on it")
		end
	end
	t.test("pressing everything, coming, leaving, curling up: no thing gets lost or doubled", function()
		local handled = { forgot = 0, thanks = 0, up = 0, fell = 0, parked = 0 }
		for seed = 1, 16 do
			local rng = Rng.new(seed * 733)
			local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = seed * 5, now = 0 })
			local data = {}
			for u = 1, 4 do
				data[u] = Profile.new()
				data[u].trips = 9
			end
			run:join(1, data[1])
			run:join(2, data[2])
			run.number = S.TRICK_FROM + seed % 8
			run:prepare()
			-- somebody of today has forgotten a ring before
			for _, l in run.trip.plan.legs do
				for _, w in if l.stop.kind == "school" then l.stop.waiting else {} do
					if next(data[1].kept) == nil and Town.KIDS[w.rider.kid].home == w.rider.home then
						data[1].kept[w.rider.kid] = "ring"
					end
				end
			end
			run:prepare()
			local trip, blankets = nil, nil
			for i = 1, 3000 do
				if rng:chance(0.003) then
					local u = rng:int(1, 4)
					if Run.one(run, u) then
						run:leave(u)
					else
						run:join(u, data[u])
					end
				end
				-- somebody lets them in, one after the other
				local first = run.trip.order[1]
				if first and run.trip.phase == "stop" and i % 8 == 0 then
					local now = run.trip
					run:place(first, P.CARD_SPOTS[2])
					for spot = 1, 3 do
						if now.spots[spot] then
							run:act(first, "use", "wave:" .. now.spots[spot].w.rider.id)
						end
					end
					run:place(first, AISLE)
				end
				for u = 1, 4 do
					local m = run.trip.members[u]
					if not m or not rng:chance(0.4) then
						continue
					end
					local now = run.trip
					local shelf, own = rng:int(1, 9), now.own[rng:int(1, math.max(1, #now.own))]
					local at = own and now.PIECES.shelf.place(now, own)
					if rng:chance(0.5) and at and not m.item then
						beside(now, u, at)
						run:act(u, "use", "pick:" .. own.id)
					elseif string.sub(m.item or "", 1, 4) == "own_" and rng:chance(0.4) then
						for id, r in now.riders do
							beside(now, u, P.SEATS[r.seat].at.Position)
							run:act(u, "use", "own:" .. id)
							break
						end
					else
						beside(now, u, P.SHELVES[shelf])
						run:act(u, "use", "shelf:" .. shelf)
					end
					local other = rng:int(1, 60)
					if other == 1 then
						run:place(u, P.BLANKETS.Position)
						run:act(u, "use", "blanket")
					elseif other == 2 then
						run:place(u, P.THINGS[1])
						run:act(u, "use", "ext:101")
					elseif other == 3 and rng:chance(0.1) then
						now:test("courage", { u, 200 })
					elseif other == 5 and now.phase == "road" then
						now:test("shelf", "falls")
					elseif other == 6 then
						now:test("skip")
						now.lead = 90
					elseif other == 5 and now.phase == "road" then
						now:test("shelf", "falls")
					elseif other == 6 then
						now:test("skip")
						now.lead = 90
					elseif other == 4 then
						run:place(u, P.CARD_SPOTS[2])
						for spot = 1, 3 do
							if now.spots and now.spots[spot] then
								run:act(u, "use", "wave:" .. now.spots[spot].w.rider.id)
							end
						end
					end
					run:act(u, "wheel", rng:chance(0.8))
					run:act(u, "hold", "up:" .. rng:int(1, 4), true)
					run:feel(u, rng:next() * 2 - 1, rng:chance(0.2), false)
				end
				for _, e in run:step(0.1) do
					if handled[e[1]] then
						handled[e[1]] += 1
					end
				end
				if run.trip.over then
					run:act(run.list[1] and run.list[1].user or 1, "again")
				end
				if run.trip ~= trip then
					trip, blankets = run.trip, nil
				end
				whole(trip)
				local n, ext = 0, 0
				for _, th in trip.own do
					n += if th.what == "blanket" then 1 else 0
					ext += if th.ext == 101 then 1 else 0
				end
				handled.parked = math.max(handled.parked, n + ext)
				for _, m in trip.members do
					n += if m.item == "blanket" or m.item == "wet" then 1 else 0
					ext += if m.item == "extinguisher" and m.itemId == 101 then 1 else 0
				end
				for _, r in trip.riders do
					n += if r.blanket and not r.copied then 1 else 0
				end
				t.ok(ext <= 1, "two extinguishers")
				if trip.rack then
					n += trip.rack.dry + #trip.rack.hang + #trip.rack.damp - trip.rack.most
					blankets = blankets or n
					t.eq(n, blankets, "a blanket too many or too few")
				end
				handled.up = math.max(handled.up, trip.stats.up or 0)
				handled.fell = math.max(handled.fell, trip.stats.fell or 0)
				-- nobody keeps the same thing twice
				local keeps = {}
				for u = 1, 4 do
					for kid in data[u].kept do
						t.ok(not keeps[kid], "saved twice")
						keeps[kid] = true
					end
				end
			end
		end
		for what, n in handled do
			t.ok(n > 0, "never seen: " .. what)
		end
	end)
	t.test("whoever comes in late sees the same as those who heard it all", function()
		local trip, pass = road({ deal = { [1] = "kite", [2] = "teddy" } })
		local state = trip:state()
		trip:act(2, "use", "nothing")
		beside(trip, 2, P.SEATS[thing(trip, "kite").n].at.Position)
		trip:act(2, "use", "pick:" .. thing(trip, "kite").id)
		for _, e in pass(1) do
			Follow.replay(state, e[1], e[2])
		end
		local new = trip:state()
		t.eq(#state.shelf.list, #new.shelf.list)
		t.eq(state.shelf.list[1].where, "paw")
		t.eq(new.shelf.list[1].by, 2)
		for i, th in new.shelf.list do
			t.eq(state.shelf.list[i].where, th.where)
			t.eq(state.shelf.list[i].by, th.by)
		end
		for _, m in state.crew do
			t.eq(m.item, if m.user == 2 then "own_kite" else nil)
		end
		trip:leave(2)
		pass(0.1)
		t.eq(thing(trip, "kite").where, "floor", "the connection is gone, the kite is not")
	end)
	t.test("the next step says it, and points at an empty shelf, then at the kid", function()
		local trip, pass = road({ deal = { [1] = "kite", [2] = "teddy" } })
		trip:wheel(1)
		pass(0.1)
		local kite = thing(trip, "kite")
		local id, at = Guide.pick(trip:state(), trip.plan, 2, {}, P)
		t.eq(id, "job_shelf")
		t.eq(at, seat(trip, 1))
		beside(trip, 2, P.SEATS[kite.n].at.Position)
		use(trip, pass, 2, "pick:" .. kite.id)
		local _, to = Guide.pick(trip:state(), trip.plan, 2, {}, P)
		t.ok(table.find(P.SHELVES, to), "a shelf")
		-- what a fake says is no next step: the number tells
		trip:test("shelf", "claim")
		trip.riders[1].want, trip.riders[2].want = nil, nil
		t.eq(trip.riders[3].want, "mine")
		t.eq(Guide.pick(trip:state(), trip.plan, 2, {}, P), nil)
	end)
	t.test("simulated crews: every screen has the same shelves as the server, on real trips", function()
		local seen: any, trip: any, lag, checks = nil, nil, 0, 0
		local function text(s: any): string
			local out = {}
			for _, th in s.shelf.list do
				table.insert(out, `{th.id}{th.what}{th.where}{th.n}{th.by}{th.owner}{th.shaky}`)
			end
			table.sort(s.shelf.stands)
			return table.concat(out, " ") .. "|" .. table.concat(s.shelf.stands, " ")
		end
		local done = {}
		-- a careless one is on board: with the storm far away they still get through all three trips
		local far = setmetatable({ LEAD = 500, LEAD_MOST = 500 }, { __index = Tune })
		for seed = 1, 3 do
			local r = Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				seed = seed * 41,
				styles = { "careful", "careless", "careful" },
				trips = 3,
				from = 16,
				tune = far,
				each = function(run)
					if run.trip ~= trip then
						trip, seen, lag = run.trip, run.trip:state(), 0
						return
					end
					checks += 1
					lag = if text(trip:state()) == text(seen) then 0 else lag + 1
					t.ok(lag <= 2, "another picture than the server has: " .. text(trip:state()) .. " / " .. text(seen))
				end,
				hear = function(e, run)
					if seen and run.trip == trip and not e[3] then
						Follow.replay(seen, e[1], e[2])
						if e[1] == "care" and e[2].item == "own" then
							done.care = (done.care or 0) + 1
						end
					end
				end,
			})
			t.eq(r.trips, 3)
		end
		t.ok(checks > 1000 and (done.care or 0) > 5, "they did it")
	end)
	t.test("the shelf and the window below it never answer for each other", function()
		-- how Hands chooses: the direction of the look, and the weight of the prompt
		local function score(eye: any, look: any, at: any, near: number): number
			return vector.dot(vector.normalize(at - eye), look) + near
		end
		local tried = 0
		for n, shelf in P.SHELVES do
			local up = shelf + vector.create(0, S.PROMPT.HIGH, 0)
			local window = P.WINDOWS[n].at.Position
			local side = if shelf.X < 0 then -1 else 1
			for x = -1, 3, 0.5 do
				for z = -2.5, 2.5, 0.5 do
					local eye = vector.create(side * x, 5.4, shelf.Z + z)
					local feet = vector.create(side * x, 3, shelf.Z + z)
					local far = vector.magnitude((up - feet) * vector.create(1, 0.4, 1))
					if far > S.PROMPT.RANGE then
						continue
					end
					tried += 1
					local toShelf, toWindow = vector.normalize(up - eye), vector.normalize(window - eye)
					-- the open one asks loudest (0.08), the curtain and the pane are the quietest prompt of all (-0.12)
					for _, near in { 0.08, -0.12 } do
						t.ok(
							score(eye, toShelf, up, S.PROMPT.NEAR) > score(eye, toShelf, window, near),
							"I mean the shelf"
						)
						t.ok(
							score(eye, toWindow, window, near) > score(eye, toWindow, up, S.PROMPT.NEAR),
							"I mean the window"
						)
					end
				end
			end
		end
		t.ok(tried > 400, "from " .. tried .. " places")
		-- from the middle of its own row everybody reaches it, with the server's measure as well
		for n, shelf in P.SHELVES do
			local stand = P.stand(shelf)
			local far =
				vector.magnitude((shelf + vector.create(0, S.PROMPT.HIGH - 3, 0) - stand) * vector.create(1, 0.4, 1))
			t.ok(far < S.PROMPT.RANGE - 1, "shelf " .. n)
		end
	end)
	t.test("a simulated player who wants to give something to a kid that has just got off does nothing", function()
		local trip, pass = road({ deal = { [2] = "teddy" } })
		beside(trip, 2, seat(trip, 2))
		use(trip, pass, 2, "pick:" .. thing(trip, "teddy").id)
		local bot = { user = 2, bus = P, at = trip.members[2].at, style = {}, crew = {} }
		local plans, went = {}, 0
		CrewShelf.tasks(bot, trip, trip.members[2], function(_, _, _, run)
			table.insert(plans, run)
		end, {
			go = function()
				went += 1
			end,
			act = function() end,
			sleep = function() end,
		})
		t.eq(#plans, 1, "it wants to give it back")
		plans[1]()
		t.eq(went, 1)
		local id = thing(trip, "teddy").owner
		trip.riders[id] = nil
		plans[1]()
		t.eq(went, 1, "nobody there any more")
	end)
	t.test("the tester panel has all five", function()
		for value, ok in
			{
				big = function(trip: any)
					return trip.own[1].where == "seat"
				end,
				falls = function(trip: any)
					return trip.own[1].falls ~= nil
				end,
				teddy = function(trip: any)
					return trip.own[1].where == "shelf" and trip.riders[trip.own[1].owner].want == "scared"
				end,
				claim = function(trip: any)
					return trip.riders[3].want == "mine"
				end,
				kept = function(trip: any)
					return trip.own[1].kept == true
				end,
			}
		do
			local trip = road({ trip = 1 })
			trip:test("shelf", value)
			t.ok(ok(trip), value)
		end
	end)
end
