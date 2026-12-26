-- Nika's family, the aliens and Greta (docs/kyuti-story.md): Sim/Kyuti told by Sim/Stories, with the names from Sim/Cast.
local Plain = require("./plain")
local Cast = require("../src/shared/Sim/Cast")
local Config = require("../src/shared/Config")
local Crews = require("../src/shared/Sim/Crews")
local Kyuti = require("../src/shared/Sim/Kyuti")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Stories = require("../src/shared/Sim/Stories")
local Town = require("../src/shared/Town")
local Trip = require("../src/shared/Sim/Trip")
local Papers = require("../src/shared/Sim/Papers")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")
local BusPlan = Plain.BusPlan
local NIKA, LANA, ELFI, JOSIE, BENNO = "kid_53", "kid_56", "kid_57", "kid_59", "kid_58"

local function done(but: { [string]: number }): { [string]: number }
	local all = table.clone(Profile.STORIES)
	for id, n in but do
		all[id] = n
	end
	return all
end
local function make(number: number, seed: number, players: number, env: any): (any, any, any)
	local order = { seed = seed, trip = number, players = players, parts = {} }
	local plan, secret = Plan.make(order)
	local crew = {}
	for i = 1, players do
		crew[i] = { user = i, animal = "bear", stripe = i, inside = true, at = BusPlan.IN }
	end
	local o = table.clone(env)
	o.bus, o.now, o.seed = BusPlan, 0, seed
	-- a kid that misses the bus changes the lines as well (tests/hatch.spec): here only the story does
	o.on = table.clone(Config.PART_B)
	o.on.hatch = false
	local before, was = Plan.make(order)
	return Trip.new(plan, secret, crew, o), before, was
end
-- a trip on which this step comes, everybody of it on board, the bus on its road
local function with(id: string, n: number, players: number, more: any?): any
	for number = 2, 40 do
		for seed = 1, 30 do
			local env = table.clone(more or {})
			env.stories = done({ [id] = n - 1 })
			local x = make(number, seed * 31, players, env)
			if x.tale and x.tale.id == id then
				return x
			end
		end
	end
	error(id .. n .. " comes on no trip")
end
local function rider(x: any, kid: string): any
	for _, r in x.riders do
		if r.rider.kid == kid and not r.alien then
			return r
		end
	end
	return nil
end
local function begin(x: any)
	Trip.legStart(x, x.tale.leg)
	x.troubleDone, x.dangerDone, x.quiet, x.wantAt = true, true, math.huge, math.huge
	for _, l in x.plan.legs do
		for _, w in l.stop.waiting do
			if x.actors and x.actors[w.rider.kid] and not x.riders[w.rider.id] then
				Trip.board(x, w, "walk")
				x.riders[w.rider.id].busy = x.t
			end
		end
	end
end
local function pass(x: any, seconds: number, each: ((any) -> ())?): { any }
	local all = {}
	for _ = 1, seconds / 0.1 do
		for i in x.members do
			x:act(i, "point", BusPlan.IN)
		end
		if x.phase == "road" then
			x.dist, x.lead = 20, 60
		end
		for _, e in x:step(0.1) do
			table.insert(all, e)
		end
		if each then
			each(x)
		end
	end
	return all
end
local function find(events: { any }, step: string, topic: string?): any
	for _, e in events do
		if e[1] == (topic or "story") and e[2].step == step then
			return e[2]
		end
	end
	return nil
end
local function said(events: { any }, line: string): boolean
	for _, e in events do
		if e[1] == "say" and e[2].line == line then
			return true
		end
	end
	return false
end
local function beside(x: any, user: number, how: string)
	local r = rider(x, NIKA)
	x.members[user].seat = if r.seat % 2 == 1 then r.seat + 1 else r.seat - 1
	x:act(user, "use", "story:" .. how)
	x.members[user].seat = nil
end
-- off the bus and into the farm
local function atFarm(x: any)
	local leg = x.tale.leg
	x.phase, x.leg, x.since = "stop", leg, x.t
	x.queue, x.spots, x.offAt, x.boardAt, x.extra, x.chores = {}, {}, math.huge, x.t, 0, 0
	for _, kid in x.tale.step.off do
		local r = rider(x, kid)
		if r then
			x.riders[r.rider.id] = nil
		end
		table.insert(x.home, { id = if r then r.rider.id else 0, kid = kid })
	end
end

return function(t, ctx)
	-- ------------------------------------------------------------ who rides
	t.test("a story only gives names: roads, stops, fakes and how many get on and off stay what they were", function()
		local changed, stories = 0, 0
		for seed = ctx.part + 1, 60 do
			for number = 2, 26 do
				local kept = {
					lana = seed % 6,
					nika = seed % 7,
					greta = seed % 4,
					sky = seed % 6,
					ira = 5,
					park = 5,
					trainee = 3,
				}
				local x, plain, secret = make(
					number,
					seed * 97,
					1 + seed % 4,
					{ stories = kept, choice = if seed % 7 > 3 then "keep" else nil }
				)
				stories += if x.tale and x.tale.cast then 1 else 0
				local name = `seed {seed}, trip {number}`
				local off, was = {}, {}
				local kinds: { [string]: string }, twice = {}, {}
				local all, old = {}, {}
				Cast.each(x.plan, function(w)
					table.insert(all, w)
				end)
				Cast.each(plain, function(w)
					table.insert(old, w)
				end)
				t.eq(#all, #old, name)
				local fakes = {}
				for i, a in x.aliens do
					t.eq(a.id, secret.aliens[i].rider, name .. ": the same riders are fakes")
					fakes[a.id] = a
				end
				local names = {}
				for i, w in all do
					local o = old[i]
					t.eq(w.rider.id, o.rider.id, name)
					t.eq(
						w.card.kid == w.rider.kid,
						o.card.kid == o.rider.kid,
						name .. ": a true card stays true, a false one false"
					)
					t.eq(w.card.alive, o.card.alive)
					t.eq(w.rider.costume, o.rider.costume)
					t.eq(w.rider.kind, x.plan.all or Town.KIDS[w.rider.kid].kind, name)
					t.eq(kinds[w.rider.kid] or w.rider.kind, w.rider.kind)
					kinds[w.rider.kid] = w.rider.kind
					if not fakes[w.rider.id] then
						-- (the class trip has real twins)
						local twins = x.plan.twists and table.find(x.plan.twists, "class")
						t.ok(not twice[w.rider.kid] or twins, name .. ": two real kids are called " .. w.rider.kid)
						twice[w.rider.kid] = true
					end
					-- the same two who shared a name still share one
					t.eq(
						names[o.rider.kid] or w.rider.kid,
						w.rider.kid,
						name .. ": a copy still looks like the same kid"
					)
					names[o.rider.kid] = w.rider.kid
					changed += if w.rider.kid ~= o.rider.kid then 1 else 0
					local clear = (o.card.home or Town.KIDS[o.card.kid].home) == o.rider.home
					if w.card.kid == w.rider.kid and clear then
						t.eq(
							w.card.home or Town.KIDS[w.card.kid].home,
							w.rider.home,
							name .. ": the card says where it gets off"
						)
					end
				end
				local sum = 0
				for i, l in x.plan.legs do
					local o = plain.legs[i]
					-- (the quiet stretch may borrow a few seconds from another road, and the story moves it)
					t.ok(l.seconds - o.seconds <= Tune.LULL_BORROWS + 1e-6, name)
					sum += l.seconds - o.seconds
					t.eq(l.stop.kind, o.stop.kind, name)
					t.eq(l.stop.level, o.stop.level, name)
					-- (some roads lose their danger to the boss or a gas station)
					t.ok(not l.danger or l.danger.id == o.danger.id, name)
					if l.stop.card then
						t.eq(l.stop.waiting[1].card.kid, l.stop.card, "the kid in the rain has the name on the card")
					end
					if l.stop.home then
						local n, m = 0, 0
						for k, w in all do
							n += if w.rider.home == l.stop.home then 1 else 0
							m += if old[k].rider.home == o.stop.home then 1 else 0
						end
						table.insert(off, n)
						table.insert(was, m)
						t.eq(l.stop.place, Town.HOMES[l.stop.home].place)
					end
				end
				t.near(sum, 0, 1e-6, name .. ": the trip is as long as before")
				table.sort(off)
				table.sort(was)
				t.eq(table.concat(off, " "), table.concat(was, " "), name .. ": as many at every door")
				-- whoever looks at a card sees the same as without the story: nothing wrong with a kid, something wrong with a fake
				local route = Papers.route(x.plan)
				for _, w in all do
					local wrong = Papers.wrong(w.rider, w.card, route)
					local a = fakes[w.rider.id]
					t.eq(next(wrong) ~= nil, a ~= nil and a.fault ~= "none", `{name}: the card of {w.rider.kid}`)
				end
				-- the kids of the story are real
				for _, a in x.aliens do
					for _, w in all do
						if w.rider.id == a.id and x.actors then
							t.ok(
								not x.actors[w.rider.kid] and not x.actors[w.card.kid],
								name .. ": a fake has the name of a story kid"
							)
						end
					end
				end
				for kid in x.actors or {} do
					t.ok(twice[kid], name .. ": " .. kid .. " does not ride")
				end
			end
		end
		t.ok(changed > 500 and stories > 200, `{changed} other names, {stories} stories`)
	end)
	t.test("the bus stops at the dock on many of the first ten trips, on the first one too, and never later", function()
		local n, trips = 0, 0
		for seed = 1, 40 do
			for number = 2, 24 do
				local x = make(number, seed * 17, 2, { stories = done({}) })
				local here, nika, lana = false, false, false
				for _, l in x.plan.legs do
					if l.stop.home == Kyuti.LAKE then
						here = true
						t.ok(number <= 10 or l.stop.level == "dive", "a dock on trip " .. number)
					end
				end
				Cast.each(x.plan, function(w)
					nika, lana = nika or w.rider.kid == NIKA, lana or w.rider.kid == LANA
				end)
				t.ok(nika or not lana, "Lana rides without Nika on trip " .. number)
				if number <= 10 then
					n += if here then 1 else 0
					trips += 1
				end
			end
		end
		t.ok(n > trips * 0.45 and n < trips * 0.9, n .. " of " .. trips)
		local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 5, now = 0 })
		run:join(1, Profile.new())
		local first = {}
		for _, l in run.trip.plan.legs do
			first[l.stop.home or l.stop.kind] = true
		end
		t.ok(first[Kyuti.LAKE], "on the first evening")
	end)
	t.test("trip 1: their mother calls both by name, then she says something to the crew", function()
		for seed = 1, 4 do
			local names, hint = nil, nil
			local n = 0
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "careful", "careful" },
				trips = 1,
				seed = seed * 43,
				hear = function(e)
					n += 1
					if e[1] == "say" and e[2].line == "fam_shk_03" then
						names = n
					elseif e[1] == "say" and e[2].line == "fam_shk_04" then
						hint = n
					end
				end,
			})
			t.ok(names and hint and names < hint, `seed {seed}: {names}, {hint}`)
		end
	end)
	t.test(
		"above the water Nika is a kid like the others: she wishes what they wish, and her bowl never sinks",
		function()
			local seen = 0
			for seed = 1, 60 do
				local x = make(2 + seed % 9, seed * 13, 2, { stories = done({}) })
				t.eq(x.jug, false, "no jug")
				for _, l in x.plan.legs do
					for _, w in l.stop.waiting do
						if w.rider.kind == "shark" then
							local r = Trip.board(x, w, "walk")
							if r then
								seen += 1
								t.eq(r.water, nil)
							end
						end
					end
				end
			end
			t.ok(seen > 20)
		end
	)

	-- ------------------------------------------------------------ helping Nika
	t.test("the place beside Nika stays free until she has been heard", function()
		local x = with("nika", 1, 2)
		local waiting = {}
		Cast.each(x.plan, function(w)
			table.insert(waiting, w)
		end)
		-- she gets on first, then everybody else
		table.sort(waiting, function(a, b)
			return (a.rider.kid == NIKA and 0 or 1) * 1000 + a.rider.id
				< (b.rider.kid == NIKA and 0 or 1) * 1000 + b.rider.id
		end)
		local n = 0
		for i, w in waiting do
			if i <= 10 and Trip.board(x, w, "walk") then
				n += 1
			end
		end
		t.ok(n >= 6, n .. " on board")
		local s = rider(x, NIKA).seat
		for _, r in x.riders do
			t.ok(r.seat ~= (if s % 2 == 1 then s + 1 else s - 1), "somebody sits there")
		end
	end)
	t.test("only who sits beside her can say something, each once, and she shows what she leans to", function()
		local x = with("nika", 1, 3)
		begin(x)
		pass(x, 1.4)
		t.eq(x.story.ask, "talk")
		x:place(1, BusPlan.SEATS[rider(x, NIKA).seat].at.Position)
		x:act(1, "use", "story:give")
		t.eq(x.lean, 0, "standing beside her is not enough")
		beside(x, 1, "give")
		beside(x, 1, "give")
		t.eq(x.lean, 1)
		local events = pass(x, 0.3)
		t.ok(said(events, "ky_nika_02"), "she answers with a reason")
		t.eq(find(events, "lean").lean, 1, "and everybody sees it")
		beside(x, 2, "keep")
		beside(x, 3, "keep")
		t.eq(x.lean, -1, "friends may disagree")
		events = pass(x, 5)
		local told = find(events, "done")
		t.ok(told, "everybody has said something: she has heard enough")
		t.eq(told.lean, -1)
	end)
	t.test("nobody says anything: she keeps it and asks again on a later trip", function()
		local data = Profile.new()
		data.stories = done({ nika = 0 })
		local x = with("nika", 1, 1)
		begin(x)
		local events = pass(x, 16)
		for _, e in events do
			Stories.keep({ { user = 1, data = data } }, e, function() end)
		end
		t.ok(find(events, "on") and find(events, "off"))
		t.eq(x.lean, 0)
		t.eq(x.stories.nika, 0)
		t.eq(data.stories.nika, 0)
		t.eq(data.choice, nil)
		local again = false
		for seed = 1, 30 do
			local y = make(11, seed * 31, 1, { stories = data.stories })
			again = again or y.tale ~= nil and y.tale.id == "nika" and y.tale.n == 1
		end
		t.ok(again, "the same question")
	end)
	-- what she wants, how the driver steers, what comes of it
	local FORK = {
		{ 2, "farm", "back" },
		{ 2, "on", "keep" },
		{ -2, "on", "keep" },
		{ -2, "farm", "back" },
		{ 0, "farm", "back" },
		{ 0, "on", "keep" },
		{ 6, "on", "back" }, -- very sure: then the driver does not change her mind
		{ -6, "farm", "keep" },
	}
	t.test(
		"the fork: she says what she wants, the driver steers, and she says it once when he takes the other road",
		function()
			for _, q in FORK do
				local lean, road, how = q[1], q[2], q[3]
				local name = `she leans {lean}, the bus goes {road}`
				local x = with("nika", 4, 1, { lean = lean })
				begin(x)
				x.driver = 1
				local events = pass(x, 5, function()
					x.driver = 1
					x:feel(1, if road == "farm" and x.story and x.story.ask == "fork" then -1 else 0, false, false)
				end)
				t.ok(
					said(events, if lean > 0 then "ky_fork_01" elseif lean < 0 then "ky_fork_02" else "ky_fork_03"),
					name
				)
				t.eq(find(events, "fork").road, road, name)
				t.eq(x.choice, how, name)
				local against = lean > 0 and road == "on" or lean < 0 and road == "farm"
				t.eq(said(events, "ky_fork_04") or said(events, "ky_fork_05"), against, name .. ": she complains")
				t.eq(find(events, "done"), nil, name .. ": not told yet")
				if how == "back" then
					t.eq(x.tale.step.at, "farm")
					atFarm(x)
					events = pass(x, 8)
					t.ok(said(events, "ky_farm_01") and said(events, "ky_farm_02"), name)
				else
					table.move(pass(x, 9), 1, 999, #events + 1, events)
					t.ok(said(events, "ky_ride_01") and said(events, "ky_ride_04"), name)
				end
				t.eq((find(events, "done") or {}).choice, how, name)
				t.eq(x.stories.nika, 4, name)
			end
		end
	)
	t.test("the bus drives off before the farm scene: nothing is decided, the fork comes again", function()
		local x = with("nika", 4, 1, { lean = 3 })
		begin(x)
		pass(x, 5, function()
			x.driver = 1
			x:feel(1, if x.story then -1 else 0, false, false)
		end)
		t.eq(x.choice, "back")
		atFarm(x)
		pass(x, 1.6)
		t.ok(x.story, "it has begun")
		x.phase = "road"
		local events = pass(x, 0.3)
		t.eq(find(events, "off").done, false)
		t.eq(x.choice, nil)
		t.eq(x.stories.nika, 3)
	end)
	t.test("both answers lead to Benno's door, and so does a crew that never helped her", function()
		for _, how in { "back", "keep", "never" } do
			local steps = done({ nika = if how == "never" then 0 else 4, benno = 0 })
			local choice = if how == "never" then nil else how
			if choice then
				for n = 5, 6 do
					local x = with("nika", n, 1, { choice = choice })
					local step = x.tale.step
					t.eq(step, Stories.step("nika", n, choice), "its own way there")
					if step.at == "farm" then
						atFarm(x)
						x.troubleDone, x.dangerDone = true, true
					else
						begin(x)
					end
					local events = pass(x, 14)
					t.ok(find(events, "done"), how .. " " .. n)
					t.ok(said(events, if n == 5 then "ky_song_02" else "ky_told_01"), how .. " " .. n)
				end
			end
			-- trip 20: whatever the lever says, somebody calls him
			for _, lever in { "back", "ship" } do
				local x = make(20, 311, 1, { stories = steps, choice = choice })
				t.ok(x:test("fakes", lever))
				x.phase, x.since, x.greeted = "stop", x.t, true
				x.queue, x.spots, x.offAt, x.boardAt, x.extra, x.chores = {}, {}, x.t, x.t, 0, 0
				local events = pass(x, 20)
				t.eq(find(events, "chosen", "wreck").how, lever)
				t.ok(
					said(events, "t20_call_02") and said(events, "t20_call_03"),
					how .. ", " .. lever .. ": he is called and answers"
				)
				t.eq(said(events, "t20_call_01"), how == "keep", "who has kept it calls together with Elfi")
				t.eq(find(events, "guests").benno, true, "and he gets on our bus")
			end
			-- and home
			local met = 0
			for seed = 1, 20 do
				local x = make(21 + seed % 4, seed * 37, 1, { stories = steps, choice = choice, fakes = "ship" })
				if not x.tale or x.tale.id ~= "benno" then
					continue
				end
				met += 1
				t.eq(x.plan.town.away, BENNO, "nobody else plays him at his door")
				atFarm(x)
				local events = pass(x, 10)
				t.ok(said(events, "ky_benno_02"), how)
				t.eq(x.stories.benno, 1)
				t.eq(
					make(27, seed, 1, { stories = x.stories, choice = choice }).plan.town.away,
					nil,
					"and then he lives there"
				)
			end
			t.ok(met > 5, how .. ": " .. met)
		end
	end)
	t.test("before he has come home he sits on no seat, and never before trip 21", function()
		for seed = 1, 60 do
			for number = 2, 24 do
				local x = make(number, seed * 7, 1 + seed % 4, { stories = done({ benno = 0 }) })
				Cast.each(x.plan, function(w)
					t.ok(w.rider.kid ~= BENNO, "Benno on trip " .. number)
				end)
			end
		end
	end)
	t.test("whoever begins again at trip 1 can help her once more; the other stories stay told", function()
		local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 5, now = 0 })
		local data = Profile.new()
		data.trips, data.stories, data.choice, data.lean = 30, done({}), "keep", -3
		run:join(1, data)
		run:begin(6)
		t.eq(data.stories.nika, 6)
		run:begin(1)
		t.eq(data.stories.nika, 0)
		t.eq(data.stories.lana, 5)
		t.eq(data.choice, nil)
		t.eq(run.trip.lean, 0)
	end)

	-- ------------------------------------------------------------ the sky
	t.test(
		"a sighting: news for the whole crew, on a road where nothing else is, and the bus drives on as if nothing were there",
		function()
			local seen = 0
			for seed = 1, 60 do
				for n = 1, 4 do
					local x = make(Kyuti.LIST.sky[n].from + seed % 3, seed * 41, 4, { stories = done({ sky = n - 1 }) })
					if not x.tale then
						continue
					end
					t.eq(x.tale.id, "sky")
					seen += 1
					local l = x.plan.legs[x.tale.leg]
					t.ok(not l.wave and not l.danger and not l.trouble and not l.change, "beside something")
					if seed % 10 == 1 then
						begin(x)
						local shadow = make(x.plan.trip, seed * 41, 4, { stories = done({}) })
						x.driver, shadow.driver = 1, 1
						Trip.legStart(shadow, x.leg)
						shadow.troubleDone, shadow.dangerDone, shadow.quiet = true, true, math.huge
						local events = {}
						for _ = 1, 90 do
							for _, y in { x, shadow } do
								for i in y.members do
									y:act(i, "point", BusPlan.IN)
								end
								y:feel(1, 0.1, false, false)
								for _, e in y:step(0.1) do
									if y == x then
										table.insert(events, e)
									end
								end
							end
							t.near(x.dist, shadow.dist, 1e-6, "slower than without it")
							t.near(x.x, shadow.x, 1e-6, "pushed aside")
						end
						t.near(x.lead, shadow.lead, 1e-6, "it costs time")
						local on
						for _, e in events do
							on = if e[1] == "story" and e[2].step == "on" then e else on
						end
						t.ok(on and on[3] == nil, "for everybody on board")
						t.ok(find(events, "done"), "seen")
						for _, m in x.members do
							t.eq(m.courage, 100, "and nobody is afraid")
						end
					end
				end
			end
			t.ok(seen > 100)
		end
	)
	t.test("nothing of a story falls into the quiet stretch", function()
		local x = make(6, 41, 1, { stories = done({ sky = 1 }) })
		for i in x.plan.legs do
			x.lull = { leg = i }
			t.ok(not Stories.free(x, i) and not Stories.free(x, i, true))
			t.ok(Stories.place(x, "road") ~= i, "leg " .. i)
		end
	end)
	t.test("whoever has seen it can tell Marge, the boss or June, once, and nobody believes a word", function()
		for n = 1, 5 do
			local x = make(4, 77, 2, { stories = done({}), saw = n })
			x:place(1, BusPlan.MARGE)
			x:act(1, "use", "story:tell")
			local first = pass(x, 0.3)
			t.eq(find(first, "tell").to, "marge")
			t.ok(not said(first, Kyuti.TELL.marge[n]), "she thinks about it")
			t.ok(said(pass(x, 4), Kyuti.TELL.marge[n]))
			x:act(1, "use", "story:tell")
			t.eq(find(pass(x, 0.3), "tell"), nil, "only once")
		end
		for i = 2, 5 do
			t.ok(Kyuti.SLOW[i] > Kyuti.SLOW[i - 1], "a little slower every time")
		end
		local after = make(22, 77, 1, { stories = done({}), saw = 5, fakes = "ship" })
		after:place(1, BusPlan.MARGE)
		after:act(1, "use", "story:tell")
		local events = pass(after, 5)
		t.eq(after.members[1].item, "cocoa", "after trip 20 she pours one")
		t.ok(not said(events, "ky_tell_m5"), "and says nothing")
		local far = make(4, 77, 1, { stories = done({}), saw = 1 })
		far:place(1, BusPlan.IN)
		far:act(1, "use", "story:tell")
		t.eq(find(pass(far, 0.3), "tell"), nil, "not from the bus")
		local boss = make(5, 77, 1, { stories = done({}), saw = 1 })
		boss.phase, boss.boss = "road", { at = BusPlan.IN, says = {}, step = "on", since = 0, came = 0 }
		boss:place(1, BusPlan.IN)
		Trip.PIECES.stories.use(boss, boss.members[1], "story", nil, "tell")
		t.eq(boss.sworn.line, "ky_tell_b1")
	end)

	-- ------------------------------------------------------------ saves
	t.test("old and broken saves: what was decided stays decided, and nonsense stops nobody", function()
		local function read(raw: any): any
			raw.v = 2
			return Profile.read(raw)
		end
		t.eq(read({ fakes = "stay" }).fakes, "stay")
		t.eq(read({ fakes = "home" }).fakes, "home")
		t.eq(Stories.rideAlong("stay"), true)
		t.eq(Stories.rideAlong("home"), false, "they had flown home")
		t.eq(read({ fakes = "eaten" }).fakes, nil)
		t.eq(read({ stories = { ira = 3 } }).lean, 0)
		t.eq(read({ stories = { nika = 2 }, lean = 0 / 0, choice = "back" }).choice, nil, "not decided yet")
		t.eq(read({ stories = { nika = 2 }, lean = 0 / 0 }).lean, 0)
		t.eq(read({ stories = { nika = 2 }, lean = "x" }).lean, 0)
		t.eq(read({ stories = { nika = 5 }, lean = 99, choice = 7 }).choice, "keep")
		t.eq(read({ stories = { nika = 99, lana = -4, sky = "x" } }).stories.nika, 6)
		local d = read({ stories = { nika = 4, sky = 2 }, lean = 3, choice = "back" })
		t.eq(d.choice, "back")
		t.eq(d.lean, 3)
		local both = Profile.merge(d, read({ stories = { nika = 1 }, lean = -1 }))
		t.eq(both.choice, "back", "the one who has heard more")
		-- a crew: the furthest one knows how it went
		local kept = Stories.crew({ { data = read({ stories = { nika = 2 }, lean = -2 }) }, { data = d } })
		t.eq(kept.choice, "back")
		t.eq(kept.lean, 3)
	end)
	t.test("what is told is saved for everybody on board, with what she leans to", function()
		local one, two = Profile.new(), Profile.new()
		local list = { { user = 1, data = one }, { user = 2, data = two } }
		Stories.keep(
			list,
			{ "story", { step = "done", id = "nika", n = 4, lean = 2, choice = "back" } },
			function() end
		)
		for _, d in { one, two } do
			t.eq(Profile.read(d).choice, "back")
			t.eq(d.lean, 2)
		end
	end)

	-- ------------------------------------------------------------ words
	t.test("every line exists and is short; whatever a fake may say as well has no contraction", function()
		for id, text in Words.LINE do
			if string.match(id, "^ky_") then
				local _, n = string.gsub(text, "%S+", "")
				t.ok(n <= 8, id .. " has " .. n .. " words")
			elseif string.match(id, "^k_elfi") or string.match(id, "^k_josie") then
				t.eq(string.find(text, "'"), nil, id)
			end
		end
		for _, list in { Kyuti.TELL.marge, Kyuti.TELL.boss, Kyuti.TELL.june, Kyuti.TOWN.radio, Kyuti.TOWN.june } do
			for _, id in list do
				t.ok(Words.has(id), id)
			end
		end
	end)
	t.test("Josie makes it a little bigger every time, Elfi waits a little longer, and one day it is over", function()
		local last, lines = 0, {}
		for n = 0, 5 do
			local claim, answer, slow = Kyuti.claim(n, nil, 12)
			t.ok(claim and Words.has(claim))
			t.ok(not answer or Words.has(answer))
			t.ok(slow >= last)
			last = slow
			lines[answer or "first"] = true
		end
		t.ok(lines.first and lines.k_josie_06 and lines.k_josie_07)
		t.eq(Kyuti.claim(6, "keep", 12), nil)
		t.eq(Kyuti.claim(0, nil, 9), nil, "the first trips are Lana's")
	end)

	t.test(
		"no function of Folk has the name of something a figure keeps: every figure would find the function there",
		function()
			local fs = require("@lune/fs")
			local kept, functions = {}, {}
			local function read(dir: string)
				for _, name in fs.readDir(dir) do
					local path = dir .. "/" .. name
					if name == "Night" then
						continue -- the passengers of the old night game are something else
					elseif fs.isDir(path) then
						read(path)
					else
						local text = fs.readFile(path)
						for field in string.gmatch(text, "if self%.(%a+) then") do
							kept[field] = true
						end
						for name_ in string.gmatch(text, "\nfunction Folk%.(%a+)%(") do
							functions[name_] = true
						end
					end
				end
			end
			read("src/client/Folk")
			t.ok(kept.radio and functions.humAt, "the search finds something")
			for name in functions do
				t.ok(not kept[name], "Folk." .. name .. " hides self." .. name)
			end
		end
	)

	t.test("the tester panel: every button of the story leads to its step, and it begins", function()
		local text = require("@lune/fs").readFile("src/client/Tester.luau")
		local buttons = 0
		for value in string.gmatch(text, '"step", "([^"]+)"') do
			buttons += 1
			local q = string.split(value, " ")
			local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 7, now = 0 })
			local data = Profile.new()
			data.trips = 1
			run:join(1, data)
			t.ok(run:show(q[1], tonumber(q[2]), tonumber(q[3]), q[4]), value .. ": no such trip")
			t.eq(next(data.stories), nil, value .. ": nothing is saved yet")
			local on
			for _ = 1, 260 do
				run:act(1, "point", BusPlan.IN)
				run.trip.lead = 60
				for _, e in run:step(0.05) do
					on = if e[1] == "story" and e[2].step == "on" then e[2] else on
				end
			end
			t.ok(on and on.id == q[1] and on.n == tonumber(q[2]), value .. " did not begin")
			t.eq(on.back, if q[4] == "back" then true else nil, value)
		end
		t.ok(buttons >= 20, buttons .. " buttons")
	end)
	-- ------------------------------------------------------------ whole evenings
	for _, players in { 1, 3 } do
		t.test("simulated crews, " .. players .. " on board, live through the whole story by themselves", function()
			local data = Profile.new()
			data.trips, data.trainee = 0, "driver"
			data.stories = { trainee = 3, ira = 5, park = 5 }
			local most, trips = 0, 0
			for stage = 1, 41, 5 do
				local ready = false
				local now, count = nil, 0
				Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					styles = table.create(players, "careful"),
					trips = 5,
					tales = true,
					seed = 11 + stage * 3 + players,
					from = stage,
					new = stage == 1,
					each = function(run: any)
						if not ready then
							ready = true
							for _, o in run.list do
								o.data.stories, o.data.trainee, o.data.fakes = data.stories, data.trainee, data.fakes
								o.data.lean, o.data.choice = data.lean, data.choice
							end
							run:prepare()
						end
						local x = run.trip
						x.lead = math.max(x.lead, 60)
						local one = run.list[1].data
						data.fakes, data.lean, data.choice = one.fakes, one.lean, one.choice
						if now ~= x then
							now, count = x, 0
							trips += 1
						end
					end,
					hear = function(e)
						if e[1] == "story" and e[2].step == "on" and not e[2].part then
							count += 1
							most = math.max(most, count)
						end
					end,
				} :: any)
			end
			t.eq(most, 1, "at most one a trip")
			t.ok(trips > 40)
			for id in Kyuti.LIST do
				t.ok(
					(data.stories[id] or 0) >= (if id == "nika" then 4 else Profile.STORIES[id] - 1),
					id .. " " .. tostring(data.stories[id])
				)
			end
			t.ok(data.choice, "she has decided")
			t.ok(data.fakes, "so has the crew on trip 20")
			t.eq(data.stories.benno, 1, "Benno is at home")
		end)
	end
	t.eq(Tune.FISH_FROM, 11)
end
