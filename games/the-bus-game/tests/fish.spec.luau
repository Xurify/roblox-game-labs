-- The fish kids of trips 11 to 15: who gets on, where they live, the bowl that sinks, and the one of a fake that never does
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow")
local Guide = require("../src/client/Ui/Guide")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Rng = require("../src/shared/Sim/Rng")
local Run = require("../src/shared/Sim/Run")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Town = require("../src/shared/Town")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")

local P = Plain.BusPlan
local t_ -- the test runner, for the fixture

local function make(seed, trip)
	return Plan.make({ seed = seed * 37, trip = trip, players = seed % 4 + 1, parts = {}, road = "easy" })
end
local function fish(plan)
	local list = {}
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			if Town.FISH[w.rider.kind] then
				table.insert(list, w)
			end
		end
		-- a fish family at the end of the storm may have all its kids out there
		for _, k in l.wave and l.wave.kids or {} do
			if Town.FISH[k.wait.rider.kind] then
				table.insert(list, k.wait)
			end
		end
	end
	return list
end
-- a crew of two in which one fish sits, honest or a fake
local function riding(fake)
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 7, now = 0 })
	for n = 1, 2 do
		local data = Profile.new()
		data.trips, data.reached = 13, 11
		run:join(-n, data)
		run:place(-n, P.DRIVER.Position)
	end
	run:begin(14) -- 13 is the sunny day
	run:act(-1, "wheel", true)
	for _ = 1, 20 do
		run:step(0.1) -- out of the workshop: before that nobody wants anything
	end
	local tr = run.trip
	t_.eq(tr.phase, "road")
	table.clear(tr.riders)
	local r = { rider = { id = 900, kid = "kid_34", kind = "goldfish", look = 1, home = "fam_10" }, seat = 4 }
	r.mood, r.since, r.busy, r.water = 0.7, 0, 0, 3
	r.sinks = tr.t + 5
	r.alien = if fake then { id = 900, mode = "kid", mischief = math.huge, eye = math.huge } else nil
	tr.riders[900] = r
	return run, tr, r
end

-- all that happens in the next steps, and what of it is called this
local function heard(tr, topic, steps)
	local list = {}
	for _ = 1, steps or 1 do
		for _, e in tr:step(0.1) do
			if e[1] == topic then
				table.insert(list, e[2])
			end
		end
	end
	return list
end
local function pour(run, tr)
	run:place(-2, P.PUMP.Position)
	run:act(-2, "use", "jug")
	t_.eq(tr.members[-2].item, "water")
	run:place(-2, P.SEATS[4].at.Position)
	tr:act(-2, "use", "kid:900")
end

return function(t)
	t_ = t
	t.test("fish ride only on the deep trips, and on every one of those", function()
		for seed = 1, 40 do
			for trip = 1, 30 do
				local plan = make(seed, trip)
				local n = #fish(plan)
				if trip < Tune.FISH_FROM or SkyWay.covers(trip) then
					t.eq(n, 0, "trip " .. trip)
				elseif trip <= 15 then
					t.ok(n >= 1, `seed {seed} trip {trip}: no fish`)
				end
			end
		end
	end)
	t.test("every fish gets off under water, after it got on", function()
		for seed = 1, 40 do
			for trip = Tune.FISH_FROM, 30 do
				local plan = make(seed, trip)
				for i, l in plan.legs do
					for _, w in l.stop.waiting do
						local home = w.rider.home
						if Town.FISH[w.rider.kind] and Town.HOMES[home].wet then
							local found
							for j = i + 1, #plan.legs do
								-- whoever has missed its own door sleeps at Lantern House, like every kid
								local s = plan.legs[j].stop
								found = found or (s.home == home or s.kind == "lantern") and s.level == "dive"
							end
							t.ok(found, `seed {seed} trip {trip}: {home} has no door under water`)
						end
					end
				end
			end
		end
	end)
	t.test(
		"nobody but fish and Lana lives behind a door of fish without having been asked there, and no id comes twice",
		function()
			for seed = 1, 40 do
				local seen = {}
				for _, l in make(seed, 13).legs do
					for _, w in l.stop.waiting do
						local r = w.rider
						t.ok(not seen[r.id], "twice the same id")
						seen[r.id] = true
						local lives = Town.KIDS[r.kid].home == r.home
						if lives and Town.HOMES[r.home].wet and not Town.FISH[r.kind] then
							t.eq(r.kid, "kid_56", "nobody else who is no fish lives there")
						elseif Town.HOMES[r.home].wet and not Town.FISH[r.kind] then
							t.eq(w.card.home, r.home, "a friend, and the card says so")
						end
					end
				end
			end
		end
	)
	t.test("a bowl sinks twice, then the kid asks, and the jug fills it", function()
		local run, tr, r = riding(false)
		r.sinks = tr.t
		for _ = 1, 3 do
			run:step(0.1)
		end
		t.eq(r.water, 2)
		t.ok(not r.want, "half a bowl is no reason to ask")
		r.sinks = tr.t
		for _ = 1, 3 do
			run:step(0.1)
		end
		t.eq(r.water, 1)
		t.eq(r.want, "dry")
		run:place(-2, P.PUMP.Position)
		run:act(-2, "use", "jug")
		t.eq(tr.members[-2].item, "water")
		run:place(-2, P.SEATS[4].at.Position)
		run:act(-2, "use", "kid:900")
		t.eq(r.water, 3)
		t.eq(r.want, nil)
		t.eq(tr.members[-2].item, nil)
	end)
	t.test("a full bowl runs over: honest and fake both take the jug, and only the water of a fake floats", function()
		for _, fake in { false, true } do
			local run, tr, r = riding(fake)
			local before = #tr.mess
			pour(run, tr)
			t.eq(tr.members[-2].item, nil, "the jug is used up")
			local seen = { care = 0, odd = 0, water = 0, no = 0 }
			for _, e in tr:step(0.1) do
				if seen[e[1]] and (e[2].id == 900 or e[1] == "no") then
					seen[e[1]] += 1
				end
			end
			t.eq(seen.no, 0, "never a silent no")
			t.eq(seen.odd, if fake then 1 else 0)
			t.eq(seen.care, if fake then 0 else 1)
			t.eq(seen.water, if fake then 0 else 1)
			t.eq(#tr.mess - before, if fake then 0 else 1, "puddles")
			t.eq(r.water, 3)
		end
	end)
	t.test("the bowl of a fake never sinks, in the time in which an honest one asks", function()
		for _, fake in { false, true } do
			local _, tr = riding(fake)
			local levels = {}
			tr.wantAt = math.huge
			for _, d in heard(tr, "water", 1300) do
				if d.id == 900 then
					table.insert(levels, d.level)
				end
				if #levels == 2 then
					break
				end
			end
			t.eq(table.concat(levels, " "), if fake then "" else "2 1")
		end
	end)
	t.test("a copy of a kid whose bowl is half empty has a full one, and nothing else is different", function()
		local _, tr, r = riding(false)
		r.water = 2
		r.busy = 0
		local a = tr.aliens[1]
		a.turns, a.turn, a.at, a.mode = { "copy", "thing" }, 0, P.SEATS[4].at.Position, "own"
		tr:become(a)
		local honest, fake
		for _, x in tr:state().riders do
			if x.rider.id == 900 then
				honest = x
			elseif x.rider.id == a.id then
				fake = x
			end
		end
		t.eq(honest.water, 2)
		t.eq(fake.water, 3)
		t.eq(fake.rider.kind, "goldfish")
		for key in fake do
			t.ok(honest[key] ~= nil, "only a fake has " .. key)
		end
		for key in honest do
			t.ok(fake[key] ~= nil, "only an honest one has " .. key)
		end
		local told
		for _, e in tr:step(0.1) do
			if e[1] == "change" then
				told = e[2]
			end
		end
		for key in told do
			t.ok(key == "id" or key == "seat" or key == "rider", "change tells " .. key)
		end
	end)
	t.test(
		"the screen follows: the news of a bowl changes the state, and the next step is the pump, then the kid",
		function()
			local _, tr, r = riding(false)
			r.water, r.sinks = 2, tr.t
			local state = tr:state()
			table.clear(state.riders)
			table.insert(state.riders, { rider = r.rider, seat = 4, mood = 0.7, water = 2 })
			for _ = 1, 3 do
				for _, e in tr:step(0.1) do
					if e[1] == "water" or e[1] == "want" then
						Follow.replay(state, e[1], e[2])
					end
				end
			end
			t.eq(state.riders[1].water, 1)
			t.eq(state.riders[1].want, "dry")
			state.windows, state.leaks, state.exposed = {}, {}, {}
			local id, at = Guide.pick(state, tr.plan, -2, {}, P)
			t.eq(id, "act_bowl_fill")
			t.eq(at, P.PUMP.Position)
			for _, m in state.crew do
				m.item = if m.user == -2 then "water" else nil
			end
			id, at = Guide.pick(state, tr.plan, -2, {}, P)
			t.eq(id, "act_bowl_fill")
			t.eq(at, P.SEATS[4].at.Position)
		end
	)
	t.test("the bowls wait while somebody chases a fake or nobody is inside", function()
		for _, chase in { true, false } do
			local run, tr, r = riding(false)
			r.sinks = tr.t + 1
			if chase then
				tr.aliens[1].mode, tr.aliens[1].next, tr.aliens[1].at = "tired", math.huge, P.IN
			else
				tr.lookAt = math.huge -- nobody ropes them back in for this half second
				for n = 1, 2 do
					run:place(-n, P.STEP_OUT.Position)
					t.ok(not tr.members[-n].inside)
				end
			end
			for _ = 1, 5 do
				tr:step(0.1)
			end
			t.near(r.sinks - tr.t, 1, 0.15, "seconds left")
			t.eq(r.water, 3)
		end
	end)
	t.test("nobody comes: the kid gives up and asks again, and its bowl never goes below the last inch", function()
		local _, tr, r = riding(false)
		r.water, r.sinks = 2, tr.t
		tr.wantAt = math.huge
		local asked, gave = 0, 0
		for _, d in heard(tr, "want", 700) do
			if d.id == 900 then
				asked += if d.want == "dry" then 1 else 0
				gave += if d.gave then 1 else 0
			end
		end
		t.ok(asked >= 1 and gave >= 1, asked .. " asked, " .. gave .. " gave up")
		t.eq(r.water, 1)
	end)
	t.test("the jug is only there when fish ride, and never for the twist where all are hedgehogs", function()
		for trip = 1, 30 do
			local plan = make(3, trip)
			t.eq(Town.wet(plan), #fish(plan) > 0, "trip " .. trip)
		end
		t.ok(not Town.wet(Plan.make({ seed = 9, trip = 22, players = 2, parts = {}, twist = "hedgehogs" })))
		local run, tr = riding(false)
		tr.jug = false
		run:place(-2, P.PUMP.Position)
		run:act(-2, "use", "jug")
		t.eq(tr.members[-2].item, nil)
	end)
	t.test("fish are not asked whether they are cold or thirsty, only a storm frightens them", function()
		for seed = 1, 6 do
			for _, fake in { false, true } do
				local _, tr, r = riding(fake)
				tr.rng = Rng.new(seed)
				r.sinks = if fake then nil else math.huge
				for _, d in heard(tr, "want", 250) do
					t.ok(d.id ~= 900 or d.want ~= "cold" and d.want ~= "thirsty" and d.want ~= "hot", d.want)
				end
			end
		end
	end)
	t.test(
		"what fish say: land only on dry land, spikes only beside a hedgehog, the kitchen only behind a flooded door",
		function()
			local seen = {}
			local function hear(tr, e)
				local id = e[1] == "say" and e[2].line
				if not id or not (string.find(id, "^f_") or string.find(id, "^fam_fsh")) then
					return
				end
				t.ok(Words.has(id), id .. " is not in Words")
				local kind = string.match(id, "^(f_%a+)") or "fam_fsh"
				seen[kind] = (seen[kind] or 0) + 1
				seen[id] = true
				if kind == "f_land" then
					t.eq(tr.water, "dry", id)
				elseif id == "f_ride_02" then
					local me = tr.riders[e[2].by]
					local beside = false
					for _, r in tr.riders do
						beside = beside or (r.seat - 1) // 2 == (me.seat - 1) // 2 and r.rider.kind == "hedgehog"
					end
					t.ok(beside, "no hedgehog beside it")
				elseif id == "f_ride_03" or id == "f_ride_04" or id == "f_ride_05" then
					t.eq(tr.water, "dive", id)
				elseif kind == "fam_fsh" then
					t.ok(Town.HOMES[tr.plan.legs[tr.leg].stop.home].wet, "a kitchen of fish")
				end
				if type(e[2].by) == "number" then
					local r = tr.riders[e[2].by]
					t.ok(not r or Town.FISH[r.rider.kind], id .. " by a " .. (r and r.rider.kind or "?"))
				end
			end
			for seed = 1, 6 do
				local run
				Crews.play({
					bus = P,
					sample = Plain.Sample.plan,
					styles = { "careful", "careful" },
					trips = 2,
					seed = seed * 13,
					from = if seed % 2 == 0 then 21 else 13,
					new = false,
					each = function(now)
						run = now
					end,
					hear = function(e)
						if run then
							hear(run.trip, e)
						end
					end,
				})
			end
			for _, kind in { "f_dry", "f_land", "f_ride", "fam_fsh" } do
				t.ok((seen[kind] or 0) > 0, "nobody ever said " .. kind)
			end
		end
	)
	t.test("an honest fish and a fake say the same small things", function()
		local said = {}
		for i, fake in { false, true } do
			said[i] = {}
			for seed = 1, 40 do
				local _, tr, r = riding(fake)
				tr.rng, tr.water, tr.mode = Rng.new(seed), if seed % 2 == 0 then "dry" else "dive", "wheels"
				r.sinks, tr.chatAt, tr.wantAt = if fake then nil else math.huge, tr.t, math.huge
				for _, d in heard(tr, "say", 10) do
					if d.by == 900 then
						said[i][d.line] = true
					end
				end
			end
		end
		t.ok(next(said[1]) ~= nil, "nothing was said")
		for i = 1, 2 do
			for id in said[i] do
				t.ok(said[3 - i][id], id .. " is only said by " .. (if i == 1 then "honest ones" else "fakes"))
				t.ok(not string.find(Words.get(id), "'", 1, true), id .. ": a fake never says it's")
			end
		end
	end)
	t.test("crews fetch water, on trips 11 to 15 with one to four players", function()
		local given, asked = 0, 0
		for players = 1, 4 do
			local r = Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				styles = table.create(players, "careful"),
				trips = 2,
				seed = 61 + players,
				from = 11,
				new = false,
				hear = function(e)
					given += if e[1] == "care" and e[2].item == "water" then 1 else 0
					asked += if e[1] == "want" and e[2].want == "dry" then 1 else 0
				end,
			})
			t.ok(r.dead <= 45, players .. " players: nothing to do for " .. r.dead .. " s")
		end
		t.ok(asked >= 4, asked .. " asked")
		t.ok(given >= asked * 0.5, given .. " of " .. asked .. " bowls filled")
	end)
end
