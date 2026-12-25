--!strict
-- The cards, and "Check card" in the bus (Sim/Papers, Sim/Check)
local Plain = require("./plain")
local Papers = require("../src/shared/Sim/Papers")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Follow = require("../src/shared/Sim/Follow")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local P = Plain.BusPlan

local function everybody(plan: any, tell: (any, boolean) -> ())
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			tell(w, false)
		end
		for _, k in if l.wave then l.wave.kids else {} do
			tell(k.wait, true)
		end
	end
end
local function make(seed: number): (any, any)
	return Plan.make({ seed = seed * 29, trip = seed % 32 + 1, players = seed % 4 + 1, parts = {} })
end
local function has(events: { any }, topic: string, ok: (any) -> boolean): any
	for _, e in events do
		if e[1] == topic and ok(e[2]) then
			return e[2]
		end
	end
	return nil
end

-- on the road, everybody of the first stop on board: honest 1 and 2, the fake is 3
local function road(users: { number }?): (any, (number) -> { any })
	local plan, secret = Plain.Sample.plan()
	local crew = {}
	for _, user in users or { 1, 2 } do
		table.insert(crew, { user = user, animal = "bear", stripe = 1, at = vector.create(0, 0, -4), inside = true })
	end
	local trip: any = Trip.new(plan, secret, crew, { bus = P, now = 0, seed = 7, parts = {}, small = {} })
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
	pass(2)
	trip.dist = trip:length() - 2
	pass(2)
	assert(trip.phase == "stop")
	trip:place(1, P.CARD_SPOTS[2])
	for id = 1, 3 do
		trip:act(1, "use", "wave:" .. id)
		pass(1)
	end
	assert(trip.riders[3] and trip.riders[3].alien, "the fake is on board")
	for _, m in trip.members do
		trip:place(m.user, vector.create(0, 0, -4))
	end
	trip:wheel(1)
	pass(8)
	assert(trip.phase == "road", trip.phase)
	for _, a in trip.aliens do
		a.mischief, a.eye = math.huge, math.huge
	end
	trip.leakAt, trip.lead = math.huge, 100
	return trip, pass
end
local function beside(trip: any, user: number, id: number)
	local at = P.SEATS[trip.riders[id].seat].at.Position
	trip:place(user, vector.create(math.clamp(at.X, -3.9, 3.9), 0, at.Z))
end

return function(t: any)
	t.test(
		"500 plans: the card of an honest kid is always right, up to trip 11 the card of a fake never is",
		function()
			local honest, kinds, waves = 0, { photo = 0, colour = 0, number = 0 }, 0
			local sly = 0
			for seed = 1, 500 do
				local plan, secret = make(seed)
				local route, fakes, seen, mine = Papers.route(plan), {}, {}, 0
				for _, a in secret.aliens do
					fakes[a.rider] = a
				end
				everybody(plan, function(w, wave)
					t.eq(w.card.id, w.rider.id)
					local wrong = Papers.wrong(w.rider, w.card, route)
					local a = fakes[w.rider.id]
					if not a then
						honest += 1
						t.eq(next(wrong), nil, `seed {seed}, {w.rider.kid}: an honest card has a fault`)
						t.eq(w.card.number, nil)
						return
					end
					if a.fault == Papers.NONE then
						t.ok(
							plan.trip >= Tune.CLEVER_FROM and not a.real,
							`seed {seed}: a right card on trip {plan.trip}`
						)
						t.eq(next(wrong), nil, "nothing to be seen")
						sly += 1
						mine += 1
						t.ok(mine < 2, "one a trip is enough")
						return
					end
					t.ok(wrong[a.fault], `seed {seed}: the fault {a.fault} is to be seen`)
					if a.real then
						t.eq(w.card.kid, a.real, "it still has the card of the kid under the tree")
					else
						waves += 1
						local n = 0
						for _ in wrong do
							n += 1
						end
						-- a photo of somebody else has no other mistake: the house on it is the one of the cap
						t.eq(n, 1, "one mistake is enough")
					end
					t.ok(wave ~= (a.real ~= nil), "those with a stolen card stand at the door")
					kinds[a.fault] += 1
					for k in wrong do
						seen[k] = true
					end
				end)
				local n = 0
				for _ in seen do
					n += 1
				end
				t.ok(#secret.aliens - mine < 2 or n >= 2, `seed {seed}: only one kind of tell`)
			end
			t.ok(honest > 3000 and waves > 300, "enough of them")
			t.ok(sly > 40, "later fakes with a right card: " .. sly)
			for k, n in kinds do
				t.ok(n > 100, k .. " only " .. n .. " times")
			end
		end
	)
	t.test(
		"a fake that changes on the way has a wrong card or, on later trips, a right one, never the same twice",
		function()
			local sly = 0
			for seed = 1, 60 do
				local plan = make(seed)
				local rider: any
				everybody(plan, function(w)
					rider = rider or table.clone(w.rider)
				end)
				rider.id = 99
				for turn = 1, 3 do
					for _, last in Papers.FAULTS do
						local card, fault = Papers.copy(plan, 99, turn, rider, last)
						if fault == Papers.NONE then
							t.ok(plan.trip >= Tune.CLEVER_FROM, "too early for a right card")
							t.eq(next(Papers.wrong(rider, card, Papers.route(plan))), nil)
							local _, after = Papers.copy(plan, 99, turn + 1, rider, fault)
							t.ok(after ~= Papers.NONE, "not twice in a row")
							sly += 1
							continue
						end
						t.ok(Papers.wrong(rider, card, Papers.route(plan))[fault], fault)
						local again = Papers.copy(plan, 99, turn, rider, last)
						t.eq(
							again.kid .. tostring(again.home) .. tostring(again.number),
							card.kid .. tostring(card.home) .. tostring(card.number)
						)
					end
				end
			end
			t.ok(sly > 10, "right ones: " .. sly)
		end
	)
	t.test("a fake with a right card still gives itself away: it plays a prank and looks at the driver", function()
		local trip, pass = road()
		trip:test("fault", Papers.NONE)
		local r = trip.riders[3]
		t.eq(trip.aliens[1].fault, Papers.NONE)
		t.eq(next(Papers.wrong(r.rider, r.card, Papers.route(trip.plan))), nil)
		local a = trip.aliens[1]
		trip.quiet = 0
		a.mischief, a.eye = trip.t + 2, trip.t + 6
		local pranks, eyes = 0, 0
		for _, e in pass(40) do
			pranks += if e[1] == "mischief" then 1 else 0
			eyes += if e[1] == "eye" then 1 else 0
		end
		t.ok(pranks > 0 and eyes > 0, `{pranks} pranks, {eyes} looks`)
	end)
	t.test("the clients get no card before somebody has shown it", function()
		local cards, kids = 0, 0
		for seed = 1, 60 do
			local plan = make(seed)
			for i, l in Papers.public(plan).legs do
				if l.wave then
					t.eq(#l.wave.kids, #plan.legs[i].wave.kids)
					for k, kid in l.wave.kids do
						kids += 1
						cards += if kid.wait.card then 1 else 0
						t.eq(kid.wait.rider, plan.legs[i].wave.kids[k].wait.rider)
						t.ok(plan.legs[i].wave.kids[k].wait.card, "the server keeps it")
					end
				end
			end
		end
		t.ok(kids > 100)
		t.eq(cards, 0)
		local run: any = Run.new({ bus = P, sample = Plain.Sample.show, seed = 3, now = 0 })
		run:join(1, Profile.new())
		local state = has(run:step(0.1), "state", function()
			return true
		end)
		local found = false
		everybody(state.plan, function(w, wave)
			if wave then
				found = true
				t.eq(w.card, nil, "sent before anybody looked")
			end
		end)
		t.ok(found, "a plan with a wave was sent")
	end)
	t.test("nothing that is sent sets a fake apart before it is caught", function()
		local trip, pass = road()
		beside(trip, 1, 3)
		trip:wheel(nil)
		trip:act(1, "use", "check:3")
		local events = pass(1)
		beside(trip, 2, 1)
		trip:act(2, "use", "check:1")
		for _, e in pass(1) do
			table.insert(events, e)
		end
		local state = trip:state()
		t.eq(#state.checks, 2)
		t.eq(#state.exposed, 0)
		local TELLS =
			{ alien = true, fake = true, fault = true, real = true, known = true, turns = true, aliens = true }
		local function walk(x: any, path: string)
			if type(x) == "table" then
				for k, v in x do
					t.ok(not TELLS[k], path .. "." .. tostring(k) .. " is sent")
					walk(v, path .. "." .. tostring(k))
				end
			end
		end
		walk(state, "state")
		for _, e in events do
			walk(e[2], e[1])
		end
		-- the same fields for everybody
		local fields: { [string]: string } = {}
		for _, r in state.riders do
			local l = {}
			for k in r do
				table.insert(l, k)
			end
			for k in r.rider do
				table.insert(l, "rider." .. k)
			end
			table.sort(l)
			fields[r.rider.id] = table.concat(l, " ")
		end
		t.eq(fields[3], fields[1])
	end)
	t.test("Check card, then Grab: the fake is caught, and only by whoever looks at its card", function()
		local trip, pass = road()
		beside(trip, 1, 3)
		beside(trip, 2, 3)
		trip:wheel(nil)
		trip:act(2, "use", "grab:3")
		local got = pass(0.2)
		t.ok(
			has(got, "no", function(d)
				return d.job == "grab:3"
			end),
			"a no"
		)
		t.eq(trip.aliens[1].mode, "kid", "nobody grabs a kid in its seat without a look at its card")
		trip:act(1, "use", "check:3")
		trip:act(1, "use", "grab:3")
		got = pass(0.1)
		local shown = has(got, "check", function(d)
			return d.id == 3 and d.on
		end)
		t.eq(shown.by, 1)
		t.eq(shown.card.kid, "kid_32")
		t.eq(trip.aliens[1].mode, "kid", "the same press twice grabs nobody")
		pass(Tune.CHECK_LOOK)
		trip:act(2, "use", "grab:3")
		pass(0.1)
		t.eq(trip.aliens[1].mode, "kid", "the friend does not look at it")
		trip:act(1, "use", "grab:3")
		got = pass(0.1)
		t.ok(
			has(got, "plop", function(d)
				return d.id == 3 and d.by == 1
			end),
			"out of the disguise"
		)
		t.eq(next(trip.checks), nil)
		-- up and running it is grabbed as it is
		trip:act(2, "use", "check:3")
		pass(0.1)
		t.eq(next(trip.checks), nil, "a hopping fake has no card")
		for _ = 1, 400 do
			trip:place(2, trip.aliens[1].at)
			trip:act(2, "use", "grab:3")
			pass(0.05)
			if trip.aliens[1].mode == "held" then
				break
			end
		end
		t.eq(trip.aliens[1].mode, "held")
	end)
	t.test("an honest kid costs what it cost before, Leave costs nothing", function()
		local trip, pass = road()
		beside(trip, 1, 1)
		trip:wheel(nil)
		local m, r = trip.members[1], trip.riders[1]
		local mood, courage = r.mood, m.courage
		trip:act(1, "use", "check:1")
		pass(1)
		trip:act(1, "use", "leave:1")
		local got = pass(0.1)
		t.ok(has(got, "check", function(d)
			return d.id == 1 and not d.on and d.by == 1
		end))
		t.eq(trip.stats.wrong, 0)
		t.eq(m.courage, courage)
		t.eq(r.mood, mood)
		trip:act(1, "use", "check:1")
		pass(1)
		trip:act(1, "use", "grab:1")
		got = pass(0.1)
		t.ok(has(got, "wrong", function(d)
			return d.id == 1 and d.by == 1
		end))
		t.eq(trip.stats.wrong, 1)
		t.near(r.mood, mood - 0.3, 0.001)
		t.near(m.courage, courage - Tune.WRONG_COURAGE, 0.5)
		t.eq(next(trip.checks), nil)
	end)
	t.test(
		"every kid can be asked: stiff with cold, in a costume, packed at the door, on its way to the red button",
		function()
			local trip, pass = road()
			trip:wheel(nil)
			local r = trip.riders[1]
			local function shown(why: string)
				pass(Tune.CHECK_EVERY + 0.1)
				trip:act(1, "use", "check:1")
				t.ok(trip.checks[1] and trip.checks[1].id == 1, why)
				t.eq(
					next(Papers.wrong(r.rider, trip.checks[1].r.card, Papers.route(trip.plan))),
					nil,
					why .. ": it is right"
				)
				pass(0.3)
				t.ok(trip.checks[1], why .. ": it stays up")
				trip:act(1, "use", "leave:1")
			end
			beside(trip, 1, 1)
			r.frozen, r.froze, r.want = 25, trip.t, "frozen"
			shown("stiff with cold")
			r.frozen, r.want, r.iced = nil, nil, nil
			r.rider = table.clone(r.rider)
			r.rider.costume = true
			shown("in a costume")
			r.rider.costume = nil
			r.arms, r.packed, trip.packer = -1, true, 1
			trip:place(1, P.IN)
			shown("packed at the door")
			r.arms, r.packed, trip.packer = nil, nil, nil
			r.mood, r.busy, trip.riders[2].mood = 0.1, 0, 0.9
			trip.plan.legs[trip.leg].seconds = 300
			trip.dist, trip.danger, trip.soonDone = 0, nil, false
			trip:test("rover")
			t.ok(trip.rover and trip.rover.id == 1, "the bored kid is on its way")
			pass(1)
			trip:place(1, trip.rover.at)
			trip.checkedAt[1] = nil
			trip:act(1, "use", "check:1")
			t.ok(trip.checks[1], "on its way to the red button")
			pass(0.1)
			local at, left = trip.rover.at, trip.rover.till - trip.t
			pass(2)
			t.eq(trip.rover.at, at, "it stands still as long as somebody looks")
			trip:act(1, "use", "leave:1")
			pass(0.05)
			t.near(trip.rover.till - trip.t, left, 0.1, "and then goes on")
		end
	)
	t.test("a fake at the wheel or at the switches is grabbed without a look at its card", function()
		for _, how in { "bold", "fiddler" } do
			local trip, pass = road()
			trip:wheel(nil)
			local a = trip.riders[3].alien
			if how == "bold" then
				trip:test("bold", "wheel")
				t.ok(trip.plot and trip.plot.step == "front")
			else
				trip:test("fiddle")
				t.ok(trip.fiddler)
			end
			pass(1)
			trip:place(1, a.at)
			trip:act(1, "use", "grab:3")
			t.ok(a.mode ~= "kid", how .. ": still not caught")
		end
	end)
	t.test("refused: too far, full paws, a kid by the hand, asleep, too often, the driver", function()
		local trip, pass = road()
		trip:wheel(nil)
		local function refused(why: string)
			pass(Tune.CHECK_EVERY + 0.1)
			trip:act(1, "use", "check:3")
			local no = has(trip.out, "no", function(d)
				return d.job == "check:3" and not d.quiet
			end)
			pass(0.1)
			t.ok(no, why .. ": the server says no")
			t.eq(next(trip.checks), nil, why)
		end
		local at = P.SEATS[trip.riders[3].seat].at.Position
		trip:place(1, vector.create(0, 0, if at.Z > 0 then at.Z - 12 else at.Z + 12))
		refused("twelve studs away")
		beside(trip, 1, 3)
		for _, item in { "blanket", "cocoa", "mop", "extinguisher" } do
			trip.members[1].item = item
			refused(item)
		end
		trip.members[1].item = nil
		trip:act(1, "use", "take:1")
		beside(trip, 1, 1)
		trip:act(1, "use", "take:1")
		t.eq(trip.members[1].item, "kid")
		beside(trip, 1, 3)
		trip:act(1, "use", "check:3")
		pass(0.1)
		t.eq(next(trip.checks), nil, "a kid by the hand")
		trip:act(1, "use", "down")
		pass(0.1)
		beside(trip, 1, 3)
		trip.riders[3].want = "asleep"
		refused("asleep")
		trip.riders[3].want = nil
		trip:act(1, "use", "check:3")
		t.ok(trip.checks[1], "with empty paws beside it")
		trip:act(1, "use", "leave:3")
		trip:act(1, "use", "check:3")
		t.eq(trip.checks[1], nil, "not twice in the same moment")
		pass(1)
		trip:act(1, "use", "check:77")
		pass(0.1)
		t.eq(next(trip.checks), nil, "nobody has this number")
		trip:wheel(1)
		trip:act(1, "use", "check:3")
		pass(0.1)
		t.eq(next(trip.checks), nil, "at the wheel")
	end)
	t.test("it ends when you walk away for a second, take something, or leave the game", function()
		local trip, pass = road({ 1, 2, 3 })
		trip:wheel(nil)
		local function begin()
			pass(0.5)
			beside(trip, 1, 3)
			trip:act(1, "use", "check:3")
			t.ok(trip.checks[1])
			pass(0.3)
		end
		begin()
		local at = trip.members[1].at
		local away = vector.create(0, 0, if at.Z > 0 then at.Z - 14 else at.Z + 14)
		trip:place(1, away)
		pass(0.5)
		t.ok(trip.checks[1], "half a second is nothing")
		pass(0.7)
		t.eq(trip.checks[1], nil, "walked away")
		begin()
		trip:place(1, away)
		pass(0.6)
		beside(trip, 1, 3)
		pass(0.6)
		t.ok(trip.checks[1], "it came back in time")
		trip.members[1].item = "blanket"
		pass(0.1)
		t.eq(trip.checks[1], nil, "something in its paws")
		trip.members[1].item = nil
		-- several look at the same kid, and one who goes does not end it for the other
		begin()
		beside(trip, 2, 3)
		trip:act(2, "use", "check:3")
		pass(0.1)
		t.eq(#trip:state().checks, 2)
		trip:leave(1)
		pass(0.1)
		t.eq(#trip:state().checks, 1)
		t.eq(trip:state().checks[1].by, 2)
	end)
	t.test("where mischief has just happened everybody right there can be grabbed at once, honest or not", function()
		for _, id in { 1, 3 } do
			local trip, pass = road()
			trip:wheel(nil)
			beside(trip, 1, id)
			trip:act(1, "use", "grab:" .. id)
			pass(0.1)
			t.eq(trip.stats.wrong + trip.stats.right, 0, "not without a reason")
			trip.prankAt = { at = P.SEATS[trip.riders[id].seat].at.Position, till = trip.t + Tune.PRANK_OPEN }
			trip:act(1, "use", "grab:" .. id)
			pass(0.1)
			t.eq(trip.stats[if id == 3 then "right" else "wrong"], 1, "kid " .. id)
		end
		local trip, pass = road()
		trip.quiet = 0
		trip.aliens[1].mischief = 0
		local got = pass(1)
		t.ok(
			has(got, "mischief", function()
				return true
			end),
			"it did something"
		)
		t.ok(trip.prankAt.till > trip.t)
		trip.aliens[1].mischief = math.huge
		pass(Tune.PRANK_OPEN)
		trip:wheel(nil)
		beside(trip, 1, 3)
		trip:act(1, "use", "grab:3")
		pass(0.1)
		t.eq(trip.aliens[1].mode, "kid", "too late")
	end)
	t.test("whoever comes in sees the same looks as those who heard them", function()
		local trip, pass = road()
		trip:wheel(nil)
		local state = trip:state()
		beside(trip, 1, 3)
		beside(trip, 2, 1)
		trip:act(1, "use", "check:3")
		trip:act(2, "use", "check:1")
		for _, e in pass(0.5) do
			Follow.replay(state, e[1], e[2])
		end
		trip:act(2, "use", "leave:1")
		for _, e in pass(0.5) do
			Follow.replay(state, e[1], e[2])
		end
		t.eq(#state.checks, 1)
		t.eq(state.checks[1].id, trip:state().checks[1].id)
		t.eq(state.checks[1].card, trip:state().checks[1].card)
	end)
	t.test("the tester panel: a fake with each kind of wrong card", function()
		for _, on in { true, false } do
			for _, fault in Papers.FAULTS do
				local trip, pass = road()
				if not on then
					trip:wheel(nil)
					beside(trip, 1, 3)
					trip:act(1, "use", "check:3")
					pass(1)
					trip:act(1, "use", "grab:3")
					pass(0.1)
					trip.aliens[1].mode = "gone"
				end
				trip:test("fault", fault)
				pass(1)
				local r = trip.riders[3]
				t.ok(r and r.card, fault)
				t.ok(Papers.wrong(r.rider, r.card, Papers.route(trip.plan))[fault], fault)
			end
		end
	end)
end
