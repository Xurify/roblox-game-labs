-- The stories (Sim/Stories; more about Nika's family in kyuti.spec) and how trip 20 ends (Sim/Fakes).
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Small = require("../src/shared/Sim/Small")
local Stories = require("../src/shared/Sim/Stories")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")
local BusPlan = Plain.BusPlan
local SPOTS = Stories.spots(BusPlan)
local STOPS = { school = true, lantern = true, dock = true, farm = true, rescue = true }
-- everything told but this story, which is at step n
local function upTo(id: string, n: number): { [string]: number }
	local all = table.clone(Profile.STORIES)
	all[id] = n - 1
	return all
end

return function(t, ctx)
	local function trip(n: number, seed: number, players: number, env: any?): any
		local plan, secret = Plan.make({ seed = seed, trip = n, players = players, parts = {} })
		local crew = {}
		for i = 1, players do
			table.insert(crew, { user = i, animal = "bear", stripe = i, inside = true, at = BusPlan.IN })
		end
		local o = table.clone(env or {})
		o.bus, o.now, o.seed = BusPlan, 0, seed
		return Trip.new(plan, secret, crew, o)
	end
	-- to the place of the step, with nobody else in the way
	local function goTo(x: any, leg: number)
		x.phase, x.leg, x.since, x.dist = "stop", leg, x.t, 0
		x.queue, x.spots, x.offAt, x.boardAt, x.extra, x.chores = {}, {}, x.t, x.t, 0, 0
		x.troubleDone, x.dangerDone, x.danger, x.quiet = true, true, nil, math.huge
		x.bumpNext, x.waveNext, x.changeStep, x.slowFree = 99, 1, 0, 0
		local step = x.tale.step
		if step.at == "hall" then
			x.phase = "workshop"
			return
		elseif STOPS[step.at] then
			x.phase = "stop"
		else
			x.phase = "road"
		end
		-- the kids of the step are on board, or have just got off
		for _, l in x.plan.legs do
			for _, w in l.stop.waiting do
				local kid = w.rider.kid
				if x.actors and x.actors[kid] and not x.riders[w.rider.id] then
					Trip.board(x, w, "walk")
					x.riders[w.rider.id].busy = x.t
					if step.at == "dock" or step.off and table.find(step.off, kid) then
						x.riders[w.rider.id] = nil
						table.insert(x.home, { id = w.rider.id, kid = kid })
					end
				end
			end
		end
	end
	local function pass(x: any, seconds: number, each: ((any) -> ())?): { any }
		local all = {}
		for _ = 1, seconds / 0.1 do
			for i in x.members do
				x:act(i, "point", BusPlan.IN) -- nobody is asleep in front of the screen
			end
			if x.phase == "road" then
				-- it drives, and never gets there. After trip 20 most roads have a lever first: then it is past that
				local l = x.plan.legs[x.leg]
				x.dist = if x.plan.trip > 20 and (l.change or l.turn) then x:length() - 11 * BusPlan.DRIVE else 20
				x.pullTo, x.lead = nil, 60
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
	local function find(events: { any }, topic: string, step: string): any
		for _, e in events do
			if e[1] == topic and e[2].step == step then
				return e[2]
			end
		end
		return nil
	end
	-- a trip on which this step comes
	local function with(id: string, n: number, players: number, first: number?): any
		for number = first or 2, 26 do
			for seed = 1, 40 do
				local x =
					trip(number, seed * 31, players, { stories = upTo(id, n), choice = if n > 4 then "keep" else nil })
				if x.tale and x.tale.id == id then
					t.eq(x.tale.n, n, id .. ": the next step")
					return x
				end
			end
		end
		error(id .. " " .. n .. " comes on no trip")
	end
	local function answer(x: any)
		local ask = x.story and x.story.ask
		if ask == "left" then
			x.driver = 1
			x:feel(1, -1, false, false)
		elseif ask then
			if ask == "slow" or ask == "fork" then
				x.driver = 1
				x:feel(1, if ask == "fork" then -1 else 0, ask == "slow", false)
				return
			end
			x.driver = nil
			if ask == "dark" then
				if x.lit then
					x:place(1, BusPlan.LIGHT_SWITCH.Position)
					x:act(1, "use", "switch")
				end
			elseif ask == "talk" then
				for i in x.members do
					for _, r in x.riders do
						if r.rider.kid == "kid_53" and not x.story.said[i] and i <= 2 then
							x.members[i].seat = if r.seat % 2 == 1 then r.seat + 1 else r.seat - 1
							x:act(i, "use", "story:give")
							x.members[i].seat = nil
						end
					end
				end
			else
				x:place(1, Stories.where(x, ask))
				x:act(1, "use", "story:" .. (if ask == "visit" then "ride" else ask))
			end
		end
	end

	t.test("the lists agree, and every line of a story is written", function()
		for id, n in Profile.STORIES do
			t.eq(#Stories.LIST[id], n, id)
		end
		for id, list in Stories.LIST do
			for _, step in list do
				for _, l in step.says do
					t.ok(Words.has(l[2]), id .. " " .. l[2])
				end
				for _, l in step.after or {} do
					t.ok(Words.has(l[2]), id .. " " .. l[2])
				end
				local last = if step.ask then step.ask[2] + Stories.TAIL else step.long
				t.ok(math.max(last, step.long) < 15, id .. ": 15 s at most")
				for _, more in { step.back or false, step.farm or false, step.on or false } do
					for _, l in if more then more.says else {} do
						t.ok(Words.has(l[2]), id .. " " .. l[2])
					end
				end
			end
		end
		for _, line in
			{
				"cap_run_07",
				"cap_run_08",
				"cap_run_09",
				"cap_run_11",
				"cap_run_12",
				"cap_run_31",
				"cap_run_32",
				"t20_rad_next",
			}
		do
			t.ok(Words.has(line), line)
		end
	end)

	t.test(
		"at most one step a trip, not on every trip, and never beside a danger, a repair, the storm or the boss",
		function()
			local some, none = 0, 0
			for seed = ctx.part + 1, 60, ctx.parts do
				-- with six parts seed % 6 would be the same all through a part. Split finer, a part has only a few seeds, and the
				-- parts together see every stage
				local far = if ctx.parts < 9 then seed // ctx.parts else seed
				for number = 2, 26 do
					local stories = {
						trainee = far % 4,
						ira = far % 5,
						park = far % 5,
						nika = far % 7,
						lana = far % 6,
						sky = far % 6,
					}
					local x = trip(number, seed * 97, 1 + seed % 4, { stories = stories })
					if not x.tale then
						none += 1
						continue
					end
					some += 1
					if x.tale.leg == 0 then
						t.eq(Stories.LIST[x.tale.id][x.tale.n].at, "hall")
						continue -- before the bus leaves nothing can happen
					end
					local l, i = x.plan.legs[x.tale.leg], x.tale.leg
					local at = Stories.LIST[x.tale.id][x.tale.n].at
					t.ok(not l.wave and x.bossLeg ~= i and number ~= 20, "the storm, the boss or trip 20")
					if at == "road" or at == "boat" or at == "school" then
						t.ok(not l.danger and not l.trouble, "a danger or a repair")
						t.ok(not (x.stations and x.stations[i]), "a petrol station")
					end
					if at == "boat" then
						t.eq(l.water, "boat")
					end
				end
			end
			t.ok(none > some * 0.1 and some > none, some .. " trips with a step, " .. none .. " without")
		end
	)

	t.test("whatever suddenly happens ends the step, and nothing is lost", function()
		for _, what in { "danger", "waving", "boss" } do
			local x = with("ira", 2, 1)
			goTo(x, x.tale.leg)
			local first = pass(x, 1.5)
			t.ok(find(first, "story", "on"), "it has begun")
			x[what] = if what == "waving" then true else { id = "test", step = "sign", since = x.t, says = {} }
			local out = {}
			Trip.PIECES.stories.step(x, 0.1)
			for _, e in x.out do
				table.insert(out, e)
			end
			t.eq((find(out, "story", "off") or {}).done, false, what)
			t.eq(x.story, nil)
			t.eq(x.stories.ira, 1, "it comes again")
		end
	end)

	t.test("every step can be told to the end, by one alone and by four", function()
		for _, players in { 1, 4 } do
			for id, list in Stories.LIST do
				for n, step in list do
					if step.at == "shelter" then
						continue -- the first trip: below
					end
					local x = with(id, n, players)
					goTo(x, x.tale.leg)
					local began, ended
					local events = pass(x, 20, function()
						answer(x)
						if x.tale and x.tale.more and x.phase == "road" then
							goTo(x, x.tale.leg) -- she gives it back at the farm
							for _, kid in x.tale.step.off do
								for id, r in x.riders do
									if r.rider.kid == kid then
										x.riders[id] = nil
										table.insert(x.home, { id = id, kid = kid })
									end
								end
							end
						end
						began = began or (x.story and x.t)
						ended = ended or (began and not x.story and x.t)
					end)
					t.ok(find(events, "story", "done"), id .. " " .. n .. " was not told")
					t.eq(x.stories[id], n)
					t.ok(ended - began < 15, id .. " " .. n .. " took " .. ended - began)
				end
			end
		end
	end)

	t.test("whoever does nothing gets the same step again; what needs no answer is told anyway", function()
		for id, list in Stories.LIST do
			for n, step in list do
				if step.at == "shelter" then
					continue
				end
				local x = with(id, n, 1)
				goTo(x, x.tale.leg)
				local events = pass(x, 17)
				t.ok(find(events, "story", "off"), id .. " " .. n .. " never ended")
				-- (whoever does nothing at the fork drives on, and that is an answer)
				t.eq(x.stories[id], if step.needs and not step.order then n - 1 else n, id .. " " .. n)
			end
		end
	end)

	t.test("the first trip: Ira and Tessa speak at the shelter, only to a crew that is new", function()
		local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 5, now = 0 })
		run:join(1, Profile.new())
		t.eq(run.trip.tale.id, "ira")
		t.eq(run.trip.plan.legs[run.trip.tale.leg].stop.kind, "shelter")
	end)

	t.test(
		"nobody sees two of Ira: on a trip with the two nobody else has their name, and the fake card still fits",
		function()
			local seen = 0
			for seed = 1, 60 do
				local x = trip(22, seed * 53, 2, { stories = upTo("ira", 2) })
				local plain = Plan.make({ seed = seed * 53, trip = 22, players = 2, parts = {} })
				if not x.tale then
					continue
				end
				seen += 1
				local kids, waits = {}, {}
				for i, l in x.plan.legs do
					local list = table.clone(l.stop.waiting)
					for _, k in if l.wave then l.wave.kids else {} do
						table.insert(list, k.wait)
					end
					t.eq(#l.stop.waiting, #plain.legs[i].stop.waiting)
					for _, w in list do
						kids[w.rider.kid], kids[w.card.kid] = true, true
						table.insert(waits, w)
					end
					if l.stop.card then
						t.eq(l.stop.waiting[1].card.kid, l.stop.card, "the kid in the rain has the name on the card")
					end
				end
				t.ok(not kids.kid_01 and not kids.kid_02, "a second Ira or Tessa")
				for _, a in x.aliens do
					for _, w in waits do
						if a.real and w.rider.id == a.id then
							t.eq(w.card.kid, a.real, "whose card it is")
						end
					end
				end
				-- as many different kids as before: no two were made one
				local before, after = {}, 0
				for _, l in plain.legs do
					for _, w in l.stop.waiting do
						before[w.rider.kid] = true
					end
					for _, k in if l.wave then l.wave.kids else {} do
						before[k.wait.rider.kid] = true
					end
				end
				local now = {}
				for _, w in waits do
					now[w.rider.kid] = true
				end
				for _ in before do
					after += 1
				end
				for _ in now do
					after -= 1
				end
				t.eq(after, 0)
			end
			t.ok(seen > 20)
		end
	)

	-- the plans of a whole career: who answers everything hears everything
	-- (since the story of Nika's family there is more to tell than 25 trips can hold: how fast it goes is in scripts/stories.luau)
	t.test(
		"a crew that plays 50 trips and answers hears every step of Ira's and Mrs. Park's stories, whatever the seed",
		function()
			local late = 0
			for seed = 1, 120 do
				local kept: any = { trainee = nil, stories = upTo("ira", 2) } -- the first trip tells one
				kept.stories.park, kept.stories.trainee = 0, 0
				for number = 2, 50 do
					local plan_ = seed * 7 + (number - 1) // 5 * 5 * 13
					local x = trip(number, plan_, 1 + seed % 4, { stories = kept.stories, trainee = kept.trainee })
					if x.bossLeg and Stories.asks(x) then
						t.eq(x.tale, nil, "the decision is the step of this trip")
						kept.trainee = "driver"
					elseif x.tale then
						kept.stories[x.tale.id] = x.tale.n
					end
					if number == 20 then
						t.ok(kept.trainee, "the boss has asked before trip 20")
					end
				end
				for _, id in { "ira", "park" } do
					late += if (kept.stories[id] or 0) < Profile.STORIES[id] then 1 else 0
				end
			end
			t.eq(late, 0, "stories without an end")
		end
	)

	-- the same with simulated crews in real trips: is there time for the words, and does the bus wait for nobody?
	for _, players in { 1, 2 } do
		t.test(
			"30 real trips, "
				.. players
				.. " on board: every step of the small stories gets told, and Benno's fate is decided",
			function()
				local data = Profile.new()
				data.trips = 5
				-- Nika's family has its own career in kyuti.spec, the three of Sim/Small in endless.spec
				data.stories = upTo("ira", 2)
				data.stories.park, data.stories.trainee = 0, 0
				for stage = 11, 36, 5 do
					local ready = false
					Crews.play({
						bus = BusPlan,
						sample = Plain.Sample.plan,
						styles = table.create(players, "careful"),
						trips = 5,
						seed = 40 + stage + players,
						from = stage,
						new = false,
						each = function(run: any)
							if not ready then
								ready = true
								for _, o in run.list do
									o.data.stories, o.data.trainee, o.data.fakes =
										data.stories, data.trainee, data.fakes
								end
								run:prepare()
							end
							local x = run.trip
							x.lead = math.max(x.lead, 60) -- this is about the stories, not about the storm
							local ask = x.story and x.story.ask
							if ask and ask ~= "left" then
								x:place(
									1,
									if ask == "visit"
										then SPOTS.door
										elseif ask == "battery" then SPOTS.ira
										else SPOTS.tray
								)
								x:act(1, "use", "story:" .. (if ask == "visit" then "ride" else ask))
							elseif ask and x.driver then
								x:feel(x.driver, -1, false, false)
							end
							local one = run.list[1].data
							data.trainee, data.fakes = one.trainee, one.fakes
						end,
					} :: any)
				end
				for id, n in Profile.STORIES do
					-- (the three of Sim/Small begin after trip 20: tests/endless.spec)
					if (id == "ira" or id == "park") and not Small.LIST[id] then
						t.eq(data.stories[id], n, id)
					end
				end
				t.ok(data.trainee and data.fakes, "both decisions")
			end
		)
	end

	t.test(
		"the boss asks about Benno on trip 10 when he has been met, on trip 15 in any case, never from 20 on",
		function()
			for number = 5, 40, 5 do
				for visits = 0, 3 do
					local x = trip(number, 77, 1, { stories = { trainee = visits } })
					t.eq(Stories.asks(x), number == 15 or number == 10 and visits >= 1, number .. ", " .. visits)
				end
				t.eq(Stories.asks(trip(number, 77, 1, { trainee = "boss", stories = { trainee = 3 } })), false)
			end
		end
	)

	-- ------------------------------------------------------------ Benno in disguise (docs/kyuti-story.md)
	local function names(x: any): { [string]: boolean }
		local here = {}
		for _, l in x.plan.legs do
			for _, w in l.stop.waiting do
				here[w.rider.kid] = true
			end
			for _, k in if l.wave then l.wave.kids else {} do
				here[k.wait.rider.kid] = true
			end
		end
		return here
	end
	t.test("in disguise he never meets his sisters: not at the door, not beside the boss, not as a helper", function()
		local seen, helped, asked, plain = 0, 0, 0, 0
		for number = 2, 19 do
			for seed = 1, 40 do
				local told = { lana = 5, nika = 6, sky = 5, greta = 3 }
				for _, how in { "none", "driver", "boss" } do
					local x =
						trip(number, seed * 31, 2, { stories = told, trainee = if how == "none" then nil else how })
					local here = names(x)
					local sisters = here.kid_57 or here.kid_59 or false
					plain += if sisters then 1 else 0
					local tale = x.tale ~= nil and x.tale.id == "trainee"
					local asks = x.bossLeg ~= nil and Stories.asks(x)
					seen += if tale then 1 else 0
					asked += if asks then 1 else 0
					helped += if x.helper then 1 else 0
					t.ok(
						not (sisters and (tale or asks or x.helper)),
						`trip {number}, seed {seed}, {how}: he meets a sister`
					)
				end
			end
		end
		t.ok(
			seen > 50 and asked > 20 and helped > 200,
			`{seen} at the door, {asked} times asked, {helped} times helping`
		)
		t.ok(plain > 50, "on other trips they do ride")
	end)
	t.test("on trip 20 he is with the others, then he is brought home, and only then he helps again", function()
		local after = 0
		for seed = 1, 40 do
			t.eq(trip(20, seed * 7, 1, { trainee = "driver", stories = { benno = 0 } }).helper, false)
			t.eq(trip(23, seed * 7, 1, { trainee = "driver", stories = { benno = 0 } }).helper, false)
			local x = trip(23, seed * 7, 1, { trainee = "driver", stories = { benno = 1 } })
			after += if x.helper then 1 else 0
			t.ok(not (x.helper and names(x).kid_58), "there are two of him")
		end
		t.ok(after > 20, "he helps again")
	end)
	t.test("a save that knew him as Nikita keeps what was decided", function()
		local d = Profile.read({ v = 2, nikita = "boss", stories = { nikita = 2, rory = 1 } })
		t.eq(d.trainee, "boss")
		t.eq(d.stories.trainee, 2)
		t.eq((d.stories :: any).nikita, nil)
		t.eq((d.stories :: any).rory, nil)
		t.eq(Profile.read(d).trainee, "boss", "and again")
		t.eq(Profile.read({ v = 2, nikita = "king" }).trainee, nil)
	end)
	t.test(
		"one thread at a time: Lana to about trip 10, Elfi from then on, and what was missed after trip 20",
		function()
			local function many(id: string): number
				return #Stories.LIST[id]
			end
			for number = 2, 45 do
				for seed = 1, 25 do
					-- everything is still open, so every story would like to come
					local x = trip(
						number,
						seed * 53,
						1 + seed % 4,
						{ stories = { ira = 1, lana = seed % 5, nika = seed % 4 } }
					)
					local id = x.tale and x.tale.id
					if id and not Small.BESIDE[id] then
						local want = if number < 10 or number > 20 and number % 2 == 0 then "lana" else "nika"
						t.eq(id, want, "trip " .. number)
					end
				end
			end
			t.eq(Small.thread(9, { lana = 5 }, many), nil, "Elfi waits for trip 10")
			t.eq(Small.thread(15, { nika = 6, lana = 2 }, many), "lana")
			t.eq(Small.thread(15, { nika = 6, lana = 5 }, many), nil, "Greta and the small ones wait for trip 21")
			t.eq(Small.thread(25, { nika = 6, lana = 5 }, many), "greta")
			-- a crew that never does Lana's last step still hears the rest
			t.eq(Small.thread(25, { nika = 6, lana = 4 }, many), "lana")
			t.eq(Small.thread(26, { nika = 6, lana = 4 }, many), "greta")
			t.eq(Small.thread(26, { nika = 6, lana = 4, greta = 3 }, many), "boat")
			t.eq(Small.thread(25, { nika = 6, lana = 5, greta = 3 }, many), "boat")
		end
	)
	t.test(
		"Elfi's thread is told by trip 19: when a step has no room, another trip of the same number is drawn",
		function()
			for seed = 1, 12 do
				local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = seed * 17, now = 0 })
				local data = Profile.new()
				data.trips, data.trainee = 9, "driver"
				data.stories = { lana = 5, ira = 1 }
				run:join(1, data)
				for number = 10, 19 do
					run.stage, run.number = (number - 1) // 5 * 5 + 1, number
					run:prepare()
					local x = run.trip
					t.eq(x.plan.trip, number)
					if x.tale then
						data.stories[x.tale.id] = x.tale.n
						x.lastly, x.finished = x.tale.id, true
						data.choice = if x.tale.id == "nika" and x.tale.n == 4 then "keep" else data.choice
					else
						x.lastly, x.finished = nil, true
					end
				end
				t.eq(data.stories.nika, 6, "seed " .. seed)
			end
		end
	)

	t.test("a save from before the stories loads, a broken one stops nobody, and nothing of it gets lost", function()
		local old = Profile.new() :: any
		old.stories, old.fakes, old.trainee, old.coins = nil, nil, "driver", 41
		local d = Profile.read(old)
		t.eq(d.coins, 41)
		t.eq(d.trainee, "driver")
		t.eq(next(d.stories), nil)
		t.eq(d.v, 2)
		local bad = Profile.read({ v = 2, stories = { ira = 99, park = "x", nobody = 3, [2] = 1 }, fakes = "eaten" })
		t.eq(bad.stories.ira, 5)
		t.eq(bad.stories.park, 0)
		t.eq(bad.stories.nobody, nil)
		t.eq(bad.fakes, nil)
		local a, b = Profile.new(), Profile.new()
		a.stories, b.stories = { ira = 3, park = 1 }, { ira = 1, trainee = 2 }
		b.fakes = "stay"
		local both = Profile.merge(a, b)
		t.eq(both.stories.ira, 3)
		t.eq(both.stories.park, 1)
		t.eq(both.stories.trainee, 2)
		t.eq(both.fakes, "stay")
		t.eq(Profile.read(both).stories.ira, 3, "saved and loaded")
	end)

	t.test("a step is saved at once for everybody on board, also when the run is lost afterwards", function()
		local run = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 5, now = 0 })
		local one, two = Profile.new(), Profile.new()
		one.trips, one.stories.park = 3, 2
		run:join(1, one)
		run:join(2, two)
		t.eq(run.trip.stories.park, 2, "the crew is as far as the one who is furthest")
		local saved = {}
		run.changed = function(user)
			saved[user] = true
		end
		table.insert(run.trip.out, { "story", { step = "done", id = "park", n = 3 } })
		table.insert(run.trip.out, { "trainee", { step = "boss" } })
		table.insert(run.trip.out, { "wreck", { step = "chosen", how = "stay" } })
		run:step(0.05)
		for user, d in { one, two } do
			t.eq(d.stories.park, 3)
			t.eq(d.trainee, "boss")
			t.eq(d.fakes, "stay")
			t.ok(saved[user], "to be saved")
		end
		run:begin(1)
		t.eq(run.trip.stories.park, 3)
		t.eq(run.trip.trainee, "boss")
	end)

	t.test("whoever joins in the middle of a step sees what the others see", function()
		local tested = 0
		for _, step in
			{ { "trainee", 1 }, { "ira", 2 }, { "park", 2 }, { "nika", 1 }, { "nika", 4 }, { "lana", 3 }, { "sky", 3 } }
		do
			local x = with(step[1], step[2], 2)
			local first = x:state()
			goTo(x, x.tale.leg)
			for i, seconds in { 0.6, 2, 3, 2, 12 } do
				-- first they only look, so that the question is open for a while
				for _, e in pass(x, seconds, if i > 3 then answer else nil) do
					Follow.replay(first, e[1], e[2])
				end
				local now = x:state()
				tested += if now.story and now.story.ask then 1 else 0
				t.eq(now.story and now.story.id, first.story and first.story.id)
				t.eq(now.story and now.story.ask, first.story and first.story.ask)
				t.eq(now.story and now.story.how, first.story and first.story.how)
				t.eq(now.aboard, first.aboard)
				t.eq(now.guests, first.guests)
				for _, k in { "lean", "choice", "saw" } do
					t.eq(now[k], first[k], k)
				end
				t.eq(now.story and now.story.part, first.story and first.story.part)
				for id, n in now.stories do
					t.eq(first.stories[id], n, id)
				end
			end
		end
		t.ok(tested >= 3, "the question was open " .. tested .. " times")
	end)

	t.test("what hangs in the bus and at Lou's follows from what was told", function()
		local function list(l: { string }): string
			return table.concat(l, " ")
		end
		t.eq(list(Stories.things({}, nil)), "")
		t.eq(list(Stories.things({ park = 3 }, nil)), "tape buttons knitting")
		t.eq(list(Stories.things({ park = 4, ira = 4 }, "driver")), "scarf umbrella lantern cap")
		t.eq(list(Stories.things({}, "boss")), "pencil")
		t.eq(list(Stories.photos({ park = 5, ira = 5 }, "boss", "stay")), "cap_run_07 cap_run_08 cap_run_09 cap_run_12")
		t.eq(list(Stories.photos({ park = 4, ira = 4 }, nil, "home")), "cap_run_11")
		t.eq(list(Stories.photos({}, nil, "ship")), "cap_run_31")
		t.eq(list(Stories.photos({}, nil, "back")), "cap_run_32")
		t.eq(list(Stories.things({ lana = 4, greta = 3 }, nil)), "family ship")
	end)

	-- ------------------------------------------------------------ trip 20
	local function wreck(players: number): any
		local x = trip(20, 311, players, { stories = {} })
		for i, l in x.plan.legs do
			if l.stop.kind == "wreck" then
				x.phase, x.leg, x.since = "stop", i, x.t
			end
		end
		x.queue, x.spots, x.offAt, x.boardAt, x.extra, x.chores = {}, {}, x.t, x.t, 0, 0
		x.troubleDone, x.dangerDone, x.quiet, x.lead = true, true, math.huge, 60
		pass(x, 0.3)
		x.wreck.done, x.coins = { 1, 1, 1 }, 0
		pass(x, 0.3)
		t.eq(x.wreck.step, "choose")
		return x
	end
	local function pull(x: any, users: { number }, n: number)
		for _, u in users do
			x:place(u, BusPlan.IN)
			x:act(u, "hold", "fakes:" .. n, true)
		end
	end
	t.test("trip 20: one lever or the other, both pay the same, and it is remembered", function()
		local pay = {}
		for n, how in { "back", "ship" } do
			for _, players in { 1, 4 } do
				local x = wreck(players)
				local all = {}
				for i = 1, players do
					all[i] = i
				end
				pull(x, all, n)
				local before = x.lead
				local events = pass(x, 3.6)
				t.eq((find(events, "wreck", "chosen") or {}).how, how, "with " .. players)
				t.eq(x.fakes, how)
				for _, e in pass(x, 16) do
					table.insert(events, e)
				end
				t.eq(x.wreck.step, "gone")
				t.eq(find(events, "wreck", "flies") ~= nil, how == "ship", "it flies only when they go")
				pay[how .. players] = { x.coins, #x.photos, math.floor(x.lead - before) }
			end
		end
		for _, players in { 1, 4 } do
			for k = 1, 3 do
				t.eq(pay["back" .. players][k], pay["ship" .. players][k], "the same for both")
			end
			t.ok(pay["back" .. players][1] > 0)
		end
	end)
	t.test("trip 20: only together. One paw of four, or two levers at once, move nothing", function()
		local x = wreck(4)
		pull(x, { 1 }, 1)
		t.eq(find(pass(x, 6), "wreck", "chosen"), nil)
		pull(x, { 2, 3, 4 }, 2)
		t.eq(find(pass(x, 6), "wreck", "chosen"), nil)
		pull(x, { 1 }, 2)
		t.eq(find(pass(x, 4), "wreck", "chosen").how, "ship")
	end)
	t.test("trip 20: with nobody at the levers it ends all the same: they leave, as they always did", function()
		local x = wreck(2)
		t.eq(find(pass(x, 50), "wreck", "chosen").how, "ship")
	end)
	t.test("who stayed rides along later, as a guest and never as a passenger", function()
		local rode, trips = 0, 0
		for seed = 1, 30 do
			local x =
				trip(22, seed * 11, 2, { fakes = if seed % 2 == 0 then "stay" else "back", stories = upTo("ira", 1) })
			local home =
				trip(22, seed * 11, 2, { fakes = if seed % 2 == 0 then "home" else "ship", stories = upTo("ira", 1) })
			t.eq(home.friendly, 0)
			t.eq(#x.aliens, #home.aliens, "as many fakes to find as before")
			trips += 1
			rode += if x.friendly > 0 then 1 else 0
			t.ok(x.friendly <= 2)
			if x.friendly > 0 then
				for i, l in x.plan.legs do
					if l.stop.kind == "school" then
						x.tale = nil
						x.phase, x.leg, x.since = "stop", i, x.t
						x.queue, x.spots, x.offAt, x.boardAt, x.extra, x.chores = {}, {}, x.t, x.t, 0, 0
					end
				end
				t.eq((find(pass(x, 4), "story", "guests") or {}).n, x.friendly)
				t.eq(next(x.riders), nil, "no seat, no card, no rider")
			end
		end
		t.ok(rode > trips * 0.25 and rode < trips * 0.75, rode .. " of " .. trips)
	end)
	t.test("the news of a story never names a passenger", function()
		for id, list in Stories.LIST do
			for n, step in list do
				if step.at == "shelter" then
					continue
				end
				local x = with(id, n, 1)
				goTo(x, x.tale.leg)
				for _, e in pass(x, 17, answer) do
					if e[1] == "story" then
						for k in e[2] do
							t.ok(
								table.find({
									"step",
									"id",
									"n",
									"what",
									"how",
									"by",
									"done",
									"part",
									"back",
									"more",
									"road",
									"wish",
									"choice",
									"lean",
								}, k),
								k
							)
						end
					end
				end
			end
		end
	end)
end
