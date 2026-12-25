--!strict
-- What is left behind in the bus (Sim/Mess), and that nobody ever sits on anything
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Mess = require("../src/shared/Sim/Mess") :: any
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Trip = require("../src/shared/Sim/Trip") :: any
local Tune = require("../src/shared/Sim/Tune")
local P = Plain.BusPlan
local M = Tune.MESS
local AISLE = vector.create(0, 0, -4)

local function has(events: { any }, topic: string, ok: ((any) -> boolean)?): any
	for _, e in events do
		if e[1] == topic and (not ok or ok(e[2])) then
			return e[2]
		end
	end
	return nil
end
local function kid(id: number): any
	return { rider = { id = id, kid = "kid_12", kind = "fox", look = 1, home = "fam_03" }, card = {} }
end
-- on the road, nobody on board, and nothing happens by itself
local function road(o: any): (any, (number) -> { any })
	local plan, secret = Plain.Sample.plan()
	plan.trip = o.trip or 5
	secret.aliens = {}
	local crew = {}
	for _, user in o.users or { 1, 2 } do
		table.insert(crew, { user = user, animal = "bear", stripe = 1, at = AISLE, inside = true })
	end
	local trip: any = Trip.new(plan, secret, crew, {
		bus = P,
		now = 0,
		seed = o.seed or 7,
		parts = o.parts or {},
		small = {},
		dirt = o.dirt,
	})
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
	trip:wheel(1)
	pass(2.5)
	assert(trip.phase == "road", trip.phase)
	local l = trip.plan.legs[trip.leg]
	l.seconds, l.trouble, l.danger, l.wave, l.change, l.bumps = 900, nil, nil, nil, nil, {}
	trip.troubleDone, trip.dangerDone, trip.leakAt, trip.emptyChoreAt = true, true, math.huge, math.huge
	trip.chores, trip.lead = 0, 100
	-- what the first road brings by itself is not what is tested here
	for i = #trip.mess, 1, -1 do
		if not trip.mess[i].old then
			table.remove(trip.mess, i)
		end
	end
	for _, w in trip.windows do
		w.open = false
	end
	return trip, pass
end
local function spots(n: number): { any }
	local list = {}
	for i = 1, n do
		table.insert(list, { id = i, what = "crumbs", at = vector.create(0, 0, -10 + i * 3) })
	end
	return list
end
-- a crew of one or more in the workshop before trip `number`
local function run(number: number, dirt: { string }?, users: number?): (any, any)
	local r: any = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 5, now = 0 })
	local data = Profile.new()
	data.trips, data.reached, data.dirt = 9, 21, dirt or {}
	r:join(1, data)
	for u = 2, users or 1 do
		r:join(u, Profile.new())
	end
	r.number = number
	r:prepare()
	return r, data
end
-- the trip is over, as if the bus had just come in
local function home(r: any)
	r.trip:arrive()
	return r:step(0.05)
end

-- every kind of thing that can lie on a seat. The last one stands for whatever is built next: it only says `blocks`
local KINDS: { [string]: (any, number) -> () -> () } = {
	case = function(trip, n)
		trip.sketch.case = { at = "seat", seat = n }
		return function()
			trip.sketch.case = { at = "home" }
		end
	end,
	own = function(trip, n)
		local th = { id = 1900, what = "kite", big = true, where = "seat", n = n, askAt = math.huge, owner = 1 }
		table.insert(trip.own, th)
		return function()
			th.where, th.n = "shelf", 1
		end
	end,
	damp = function(trip, n)
		trip.rack.damp = { n }
		return function()
			trip.rack.damp = {}
		end
	end,
	sticky = function(trip, n)
		trip.mess = { { id = 900, what = "sticky", at = P.SEATS[n].at.Position, seat = n } }
		return function()
			trip.mess = {}
		end
	end,
	later = function(trip, n)
		local piece = trip.PIECES.kind
		local old = piece.blocks
		piece.blocks = function(self: any, taken: any)
			if self == trip then
				taken[n] = "later"
			end
		end
		return function()
			piece.blocks = old
		end
	end,
}

return function(t: any)
	-- ------------------------------------------------------------ 1. nobody sits on a thing
	t.test(
		"every kind of thing on every seat of a full bus: nobody sits on it, and it is free as soon as it is gone",
		function()
			local tried = 0
			for kind, put in KINDS do
				for n = 1, 18 do
					local trip, pass = road({ parts = { seats = true } })
					local gone = put(trip, n)
					-- seventeen kids for the seventeen other places
					for id = 1, 17 do
						local r = Trip.board(trip, kid(id), "wave")
						t.ok(r, `{kind} on {n}: kid {id} gets on`)
						t.ok(r.seat ~= n, `{kind} on {n}: kid {id} sits on it`)
					end
					-- nobody of the crew either
					trip:place(2, P.SEATS[n].at.Position)
					trip:act(2, "use", "seat:" .. n)
					t.eq(trip.members[2].seat, nil, `{kind} on {n}: one of the crew sits on it`)
					-- the last kid gets that place and stands beside it. The bus drives all the same
					local last = Trip.board(trip, kid(18), "wave")
					t.eq(last and last.seat, n, `{kind} on {n}: the last kid waits for that place`)
					local before = trip.dist
					pass(5)
					t.eq(last.stands, true, `{kind} on {n}: it stands`)
					t.ok(trip.dist > before + 50, "the bus drives")
					gone()
					pass(0.2)
					t.eq(last.stands, nil, `{kind} on {n}: now it sits`)
					t.eq(last.seat, n)
					tried += 1
				end
			end
			t.eq(tried, 5 * 18)
		end
	)
	t.test("a damp blanket never lands on a kid, on one of the crew, or on something else", function()
		local trip = road({})
		for id = 1, 11 do
			Trip.board(trip, kid(id), "wave")
		end
		local free = trip:openSeats()[1]
		local on: { [number]: boolean } = {}
		for _ = 1, 4 do
			local n = trip:dampPlace(P.SEATS[free].at.Position)
			t.ok(not on[n], "two in one place")
			on[n] = true
			for _, r in trip.riders do
				t.ok(r.seat ~= n, "under a kid")
			end
			local at = P.damp(n)
			t.ok(n == free or math.abs(at.X) < P.AISLE_X and at.Y == 0, "in the aisle")
			table.insert(trip.rack.damp, n)
		end
		t.ok(on[free], "the free seat is used first")
	end)
	t.test("the drawing box lies beside its kid, and on its lap as soon as somebody needs the place", function()
		local trip = road({})
		local r = Trip.board(trip, kid(1), "wave")
		local beside = if r.seat % 2 == 1 then r.seat + 1 else r.seat - 1
		t.eq(trip:boxPlace(r), beside)
		t.ok(table.find(trip:openSeats(), beside), "the place counts as free")
		trip:place(2, P.SEATS[beside].at.Position)
		trip:act(2, "use", "seat:" .. beside)
		t.eq(trip.members[2].seat, beside, "whoever needs it sits down at once")
		t.eq(trip:boxPlace(r), nil, "on the lap")
		trip:act(2, "use", "stand")
		t.eq(trip:boxPlace(r), beside)
		KINDS.sticky(trip, beside)
		t.eq(trip:boxPlace(r), nil, "not into something sticky")
	end)

	-- ------------------------------------------------------------ 2. it stays
	t.test("what lies about is there on the next trip, with the same number, and in the save", function()
		local r, data = run(Tune.MESS.FROM)
		local trip = r.trip
		trip.phase = "road"
		trip.PIECES.mess.lay(trip, "cocoa", vector.create(1, 0, 3))
		trip.PIECES.mess.lay(trip, "sticky", nil, 5)
		trip.phase = "workshop"
		r:step(0.05)
		t.eq(#data.dirt, 2, "saved at once")
		home(r)
		t.eq(r.number, Tune.MESS.FROM + 1)
		t.ok(r.trip ~= trip, "a new trip")
		t.eq(#r.trip.mess, 2)
		t.eq(r.trip.mess[1].id, trip.mess[1].id)
		t.eq(r.trip.mess[2].seat, 5)
		t.eq(r.trip:state().mess[1].what, "cocoa")
		-- they leave, and come back into another bus
		local later = run(Tune.MESS.FROM, Profile.read(data).dirt)
		t.eq(#later.trip.mess, 2)
		t.eq(later.trip.mess[1].what, "cocoa")
		t.near(later.trip.mess[1].at.Z, 3, 0.06)
		t.eq(later.trip.mess[2].seat, 5)
	end)
	t.test("the road is changed or a friend comes: the same spots, the same numbers", function()
		local r = run(Tune.MESS.FROM, { "paws:10:-110", "sticky:3" })
		local ids = { r.trip.mess[1].id, r.trip.mess[2].id }
		r:join(2, Profile.new())
		t.eq(#r.trip.mess, 2)
		t.eq(r.trip.mess[1].id, ids[1])
		t.eq(r.trip.mess[2].id, ids[2])
	end)
	t.test("never more than eight, and never two in one place", function()
		local trip = road({})
		for i = 1, 40 do
			trip.PIECES.mess.lay(trip, if i % 3 == 0 then "cocoa" else "wrapper", vector.create(1, 0, 4))
			t.ok(#trip.mess <= 8, "spots: " .. #trip.mess)
		end
		t.eq(#trip.mess, 8)
		t.eq(M.MOST, 8)
		for i, a in trip.mess do
			for k = i + 1, #trip.mess do
				t.ok(math.abs(a.at.Z - trip.mess[k].at.Z) > 1.5, "one in the other")
			end
		end
		local loaded = {}
		for i = 1, 30 do
			table.insert(loaded, "crumbs:0:" .. i)
		end
		t.eq(#Profile.read({ v = 2, dirt = loaded }).dirt, 8, "a save can not bring more")
	end)
	t.test("trips 1 and 2 leave nothing: Lou has cleaned, and says when it was the last time", function()
		for number, line in { "mch_mop_1", "mch_mop_2" } do
			local r, data = run(number)
			r.trip.phase = "road"
			t.eq(r.trip.PIECES.mess.lay(r.trip, "wrapper", AISLE), nil, "only puddles")
			t.ok(r.trip.PIECES.mess.lay(r.trip, "water", AISLE))
			r.trip.phase = "workshop"
			home(r)
			t.eq(#r.trip.mess, 0)
			t.eq(#data.dirt, 0)
			local said = nil
			for _ = 1, 200 do
				said = said or has(r:step(0.05), "say", function(d)
					return d.line == line
				end)
			end
			t.ok(said, line)
		end
	end)
	t.test("an old mess, and a crew that begins with trip 1 again: Lou has cleaned", function()
		local r, data = run(1, { "crumbs:0:40" })
		t.eq(#r.trip.mess, 0)
		t.eq(#data.dirt, 1, "until it drives they may still choose another stage")
		r:place(1, P.DRIVER.Position)
		r:act(1, "wheel", true)
		for _ = 1, 60 do
			r:step(0.05)
		end
		t.eq(r.trip.phase, "road")
		t.eq(#data.dirt, 0)
	end)
	t.test("a lost trip gives the bus back clean", function()
		local r, data = run(6, { "paws:10:-110", "crumbs:0:40" })
		t.eq(#r.trip.mess, 2)
		r.trip:finish("storm")
		r:step(0.05)
		t.eq(#data.dirt, 0)
		r:step(2)
		r:act(1, "again")
		t.eq(#r.trip.mess, 0)
	end)
	t.test("it comes from what happened: candy, a sneeze, a backpack, rain", function()
		local seen: { [string]: number } = {}
		for seed = 1, 25 do
			local trip, pass = road({ seed = seed })
			trip.plan.seed = seed
			local r = Trip.board(trip, kid(1), "wave")
			trip.PIECES.mess.new(trip, nil, {})
			trip.PIECES.mess.sweets(trip, r)
			pass(6)
			for _, m in trip.mess do
				seen[m.what] = (seen[m.what] or 0) + 1
			end
			trip.mess = {}
			local seat = r.seat
			trip.PIECES.mess.out(trip, r)
			for _, m in trip.mess do
				t.eq(m.seat, seat, "where it sat")
				seen[m.what] = (seen[m.what] or 0) + 1
			end
		end
		t.ok(seen.wrapper and seen.wrapper > 8, "the paper")
		t.ok(seen.sticky and seen.sticky >= 1, "the candy on the seat")
		t.ok(seen.sticky < seen.wrapper, "not every time")
		local trip = road({})
		local r = Trip.board(trip, kid(1), "wave")
		trip.PIECES.mess.sneezed(trip, r)
		trip.PIECES.mess.sneezed(trip, r)
		trip.PIECES.mess.fell(trip, { what = "pack", at = AISLE })
		trip.PIECES.mess.fell(trip, { what = "kite", at = AISLE })
		t.eq(#trip.mess, 2)
		t.eq(trip.mess[1].what, "tissue")
		t.eq(trip.mess[2].what, "crumbs")
	end)

	-- ------------------------------------------------------------ 3. cleaning
	t.test(
		"in the workshop everybody can clean: the right tool is quicker, two are quicker, and it is gone for good",
		function()
			local function took(users: number, item: string?): number
				local r, data = run(5, { "paws:10:-110" }, users)
				local m = r.trip.mess[1]
				for u = 1, users do
					r:place(u, m.at)
					r.trip.members[u].item = item
					r:act(u, "hold", "mess:" .. m.id, true)
				end
				local from, events = r.now, {}
				while #r.trip.mess > 0 and r.now < from + 9 do
					for _, e in r:step(0.05) do
						table.insert(events, e)
					end
				end
				local d = has(events, "clean")
				t.ok(d and d.last, "the last one is told")
				t.ok(
					has(events, "say", function(q)
						return string.sub(q.line, 1, 10) == "mch_clean_"
					end),
					"Lou has a word for it"
				)
				t.eq(#data.dirt, 0, "not in the save either")
				t.eq(r.trip.phase, "workshop")
				return r.now - from
			end
			t.near(took(1, "mop"), M.TOOL * M.DRIED, 0.11)
			t.near(took(1, nil), M.PAWS_ONLY * M.DRIED, 0.11)
			t.near(took(1, "broom"), M.PAWS_ONLY * M.DRIED, 0.11, "the wrong one is as good as none")
			t.near(took(2, "mop"), M.TOOL * M.DRIED / 2, 0.11)
		end
	)
	t.test("nothing is locked: the bus drives off dirty, but not while somebody is wiping", function()
		local r = run(5, { "paws:10:-110", "crumbs:0:40" }, 2)
		r:place(2, r.trip.mess[1].at)
		r:place(1, P.DRIVER.Position)
		r:act(1, "wheel", true)
		r:act(2, "hold", "mess:" .. r.trip.mess[1].id, true)
		for _ = 1, 120 do
			r:step(0.05)
		end
		t.eq(r.trip.ropeAt, nil, "it waits for the paw that wipes")
		for _ = 1, 90 do
			r:step(0.05)
		end
		t.eq(r.trip.phase, "road")
		local old = 0
		for _, m in r.trip.mess do
			old += if m.old then 1 else 0
		end
		t.eq(old, 1, "what nobody wiped is still there")
	end)

	-- ------------------------------------------------------------ 4. what it does
	t.test("clean, messy, filthy: how kids get on, and what they say", function()
		local mood = {}
		for _, n in { 0, 1, 2, 4, 5, 8 } do
			local trip, pass = road({ dirt = spots(n) })
			local r = Trip.board(trip, kid(1), "wave")
			mood[n] = r.mood
			local said = has(pass(4), "say", function(d)
				return string.sub(d.line, 1, 7) == "k_mess_"
			end)
			t.eq(said ~= nil, n >= 2, n .. " spots: somebody says so")
		end
		t.ok(mood[0] > mood[2] and mood[1] == mood[0], "a clean bus is a nice one")
		t.eq(mood[2], mood[4])
		t.ok(mood[5] < mood[4] and mood[8] == mood[5], "a filthy one is not")
		-- once wiped, everything is right at once
		local trip = road({ dirt = spots(8) })
		trip.mess = {}
		t.eq(Trip.board(trip, kid(1), "wave").mood, mood[0])
	end)
	t.test("a filthy bus never costs more than 15 % of the pay, and only for the kids who rode in it", function()
		for coins = 0, 400 do
			for all = 1, 12 do
				local cut = Mess.cut(coins, { all, all }, Tune)
				t.ok(cut >= 0 and cut <= coins * 0.15, `{cut} of {coins}`)
			end
		end
		t.eq(Mess.cut(100, { 4, 4 }, Tune), 15)
		t.eq(Mess.cut(100, { 4, 2 }, Tune), 7)
		t.eq(Mess.cut(100, { 4, 0 }, Tune), 0)
		t.eq(Mess.cut(100, { 0, 0 }, Tune), 0)
		local trip = road({ dirt = spots(8) })
		for id = 1, 6 do
			Trip.board(trip, kid(id), "wave")
		end
		for id = 1, 6 do
			trip:goHome(trip.riders[id], "fam_03")
		end
		local before = trip.coins
		t.ok(before > 0)
		trip:arrive()
		t.eq(trip.coins, before - math.floor(before * 0.15))
	end)
	t.test("parents grumble and Marge calls once; it is no call for the record and ends no run", function()
		local grumbled, called = 0, 0
		for seed = 1, 12 do
			local trip, pass = road({ dirt = spots(8), seed = seed })
			trip.plan.seed = seed
			trip.PIECES.mess.new(trip, nil, { dirt = {} })
			trip.calls = Tune.CALLS_FIRED - 1
			for id = 1, 10 do
				Trip.board(trip, kid(id), "wave")
			end
			for id = 1, 10 do
				trip:goHome(trip.riders[id], "fam_03")
			end
			local calls = 0
			for _, e in pass(60) do
				if e[1] == "say" and string.sub(e[2].line, 1, 10) == "rad_dirty_" then
					calls += 1
				elseif e[1] == "complain" then
					grumbled += 1
				end
			end
			t.ok(calls <= 1, "once")
			called += calls
			t.eq(trip.calls, Tune.CALLS_FIRED - 1)
			t.eq(trip.over, nil)
		end
		t.ok(grumbled > 12, "grumbled: " .. grumbled)
		t.ok(called >= 10, "called: " .. called)
	end)
	t.test("wet boots alone are never the last call", function()
		local trip, pass = road({})
		trip.calls = Tune.CALLS_FIRED - 1
		trip.upset, trip.upsetAt = { { what = "mess", home = "fam_03" } }, 0
		local got = pass(8)
		t.ok(
			has(got, "say", function(d)
				return string.sub(d.line, 1, 14) == "rad_call_mess_"
			end),
			"Marge says it"
		)
		t.eq(trip.over, nil)
		trip.upset, trip.upsetAt = { { what = "cold", home = "fam_03" } }, 0
		pass(8)
		t.eq(trip.over, "fired", "anything else still is")
	end)
	t.test("with a filthy floor the boss looks there first, and only once", function()
		for trip_ = 5, 20, 5 do
			for _, n in { 0, 8 } do
				local trip, pass = road({ trip = trip_, dirt = spots(n) })
				trip.trainee = "boss"
				trip:test("ride")
				trip.boss.asks = false
				local list = {}
				for _, e in pass(22) do
					if e[1] == "boss" and e[2].step == "check" then
						table.insert(list, e[2].what)
					end
				end
				t.eq(#list, 3)
				t.ok(list[1] ~= list[2] and list[2] ~= list[3] and list[1] ~= list[3], table.concat(list, " "))
				if n == 8 then
					t.eq(list[1], "pud")
				end
			end
		end
	end)
	t.test("old spots are nobody's emergency: no wet boots, no job on the list", function()
		local trip, pass = road({ dirt = { { id = 1, what = "cocoa", at = vector.create(-2, 0, -8) } } })
		local r = Trip.board(trip, kid(1), "wave")
		r.seat = 2
		local jobs = trip:openJobs()
		-- the lamps of this road do not count here
		trip.lit, trip.lamps = true, table.create(10, true)
		pass(40)
		t.ok(not table.find(r.gripes or {}, "mess"), "an old one")
		r.gripes = {}
		trip.mess[1].old = nil
		r.want, r.arms, r.bothered = nil, nil, nil
		t.eq(trip:openJobs(), jobs + 1)
		pass(40)
		t.ok(table.find(r.gripes or {}, "mess"), "a puddle of today is")
	end)
	t.test("whoever of the crew runs out into the rain brings prints back in, once a stop", function()
		for _, rain in { true, false } do
			local trip = road({})
			trip.plan.legs[trip.leg + 1] = trip.plan.legs[trip.leg]
			trip.lead = if rain then 20 else 100
			trip.phase, trip.members[2].inside = "stop", false
			trip.PIECES.mess.step(trip)
			trip.members[2].inside = true
			trip.leg += 1
			trip.PIECES.mess.leg(trip)
			trip.PIECES.mess.leg(trip)
			t.eq(#trip.mess, if rain then 1 else 0)
			t.eq(trip.mess[1] and trip.mess[1].what, if rain then "paws" else nil)
		end
	end)
	t.test("a kid walks round what lies in the aisle, and nowhere into a bench", function()
		local list = {}
		for i = 1, 8 do
			table.insert(list, { id = i, what = "water", at = vector.create((i % 3 - 1) * 2, 0, -13 + i * 3.4) })
		end
		for n = 1, 12 do
			local way = P.way(n)
			local round = Mess.around(way, list, vector.create)
			t.eq(round[1], way[1])
			t.eq(round[#round], way[#way])
			for i = 2, #round do
				local a, b = round[i - 1], round[i]
				t.ok(math.abs(b.X) <= 2.4 or b == way[#way] or b == way[2] or b == way[1], "x " .. b.X)
				for _, m in list do
					if b.Z == m.at.Z and i < #round - 1 then
						t.ok(math.abs(b.X - m.at.X) > 1.6, "through it")
					end
				end
				t.ok(a.Z <= b.Z + 1e-3 or i <= 3 or i == #round, "it never turns back")
			end
		end
		t.ok(#Mess.around(P.way(9), list, vector.create) > #P.way(9), "it does go round")
		t.eq(#Mess.around(P.way(9), {}, vector.create), #P.way(9))
	end)

	-- ------------------------------------------------------------ saves
	t.test("old and broken saves load, and a session without its save adds nothing wrong", function()
		t.eq(#Profile.read({ v = 2, coins = 5 }).dirt, 0, "an old one")
		for _, raw in
			{
				5,
				"cocoa:1:1",
				{ 5, true, {} },
				{ "gold:1:1", "cocoa", "cocoa:x:1", "sticky:999", "cocoa:1:1:1", "cocoa:nan:1", string.rep("9", 60) },
			} :: { any }
		do
			t.eq(#Profile.read({ v = 2, dirt = raw }).dirt, 0)
		end
		-- texts that look right and are nowhere
		local r = run(5, { "cocoa:9999:0", "sticky:99", "sticky:15", "crumbs:0:40" })
		t.eq(#r.trip.mess, 1, "seat 15 is folded up, the others are not in this bus")
		local d = Profile.merge({ v = 2, trips = 3, dirt = { "crumbs:0:40" } }, Profile.new())
		t.eq(#d.dirt, 1)
		local s = Profile.new()
		s.trips = 1
		t.eq(#Profile.merge({ v = 2, trips = 3, dirt = { "crumbs:0:40" } }, s).dirt, 0, "it has cleaned since")
	end)
	t.test("whole runs: never nine, never anybody on anything", function()
		local most, kept = 0, 0
		for seed = 1, 3 do
			Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				styles = if seed == 2 then { "careful", "careless" } else { "careless", "careless" },
				trips = 4,
				from = 6,
				seed = seed * 71,
				each = function(r_)
					local trip = r_.trip :: any
					most = math.max(most, #trip.mess)
					local under = trip:lies()
					for _, r in trip.riders do
						t.ok(
							not under[r.seat] or r.stands or r.up or r.arms or trip.t - r.busy < 1,
							"somebody sits on something"
						)
					end
				end,
				hear = function(e, r_)
					if e[1] == "phase" and e[2].phase == "road" and e[2].leg == 1 then
						for _, m in r_.trip.mess :: { any } do
							kept += if m.old then 1 else 0
						end
					end
				end,
			})
		end
		t.ok(most <= 8 and most > 2, "most: " .. most)
		t.ok(kept > 0, "something was still there on the next trip")
	end)
end
