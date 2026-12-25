-- The balloon: its fire, holes, sand, its room on the road, all four vehicles from trip 21 on, and where "Again" begins
local Plain = require("./plain")
local Balloon = require("../src/shared/Sim/Balloon")
local Crews = require("../src/shared/Sim/Crews")
local Guide = require("../src/client/Ui/Guide")
local Follow = require("../src/shared/Sim/Follow")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Stations = require("../src/shared/Sim/Stations")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local P, B = Plain.BusPlan, Tune.BLIMP

-- a trip in the air, on a road, one at the wheel. Nothing else happens
local function fly(number, crew, on)
	local plan, secret = Plan.make({ seed = 7, trip = number, players = crew, parts = {} })
	for _, l in plan.legs do
		l.trouble, l.danger = nil, nil
	end
	plan.legs[1].change = { at = 0, to = "air" }
	plan.legs[1].seconds = 2000
	local list = {}
	for i = 1, crew do
		list[i] = { user = i, animal = "bear", stripe = i, at = P.DRIVER.Position, inside = true }
	end
	local tr = Trip.new(
		plan,
		secret,
		list,
		{ bus = P, now = 0, seed = 5, parts = {}, small = {}, paint = "sun", lead = 100, on = on }
	)
	tr:act(1, "wheel", true)
	for _ = 1, 100 do
		tr:step(0.1)
		if tr.phase == "road" then
			break
		end
	end
	tr:step(0.1)
	tr:act(1, "hold", "lever", true)
	for _ = 1, 20 do
		tr:step(0.1)
	end
	assert(tr.mode == "air" and tr.blimp, "it does not fly")
	return tr
end
local function run(tr, seconds, each)
	local events = {}
	for _ = 1, seconds * 10 do
		if tr.driver == 1 then
			tr:feel(1, 0, false, false)
		end
		for _, e in tr:step(0.1) do
			table.insert(events, e)
		end
		if each and each() then
			break
		end
	end
	return events
end
local function said(events, what)
	for _, e in events do
		if e[1] == "blimp" and e[2].what == what then
			return e[2]
		end
	end
	return nil
end

return function(t)
	t.test("the fire burns down, low makes the bus slow and costs a little, and one alone fills it again", function()
		local tr = fly(16, 2)
		t.ok(tr.blimp.heat > 0.9)
		run(tr, 5)
		t.ok(tr.speed > 45, "full speed with a full fire")
		tr.blimp.heat = B.LOW * 0.5
		run(tr, 3)
		t.near(tr.speed, P.DRIVE * B.SLOW, 0.5, "slow with a low one")
		t.eq(tr.phase, "road", "it never falls down")
		tr.blimp.heat = 0
		run(tr, 5)
		t.eq(tr.phase, "road")
		t.ok(tr.speed > 30, "it never stands still")
		tr:place(2, P.BURNER)
		tr:act(2, "hold", "burner", true)
		local e = said(run(tr, B.FEED + 0.3), "fed")
		t.ok(e and e.by == 2, "nobody fed it")
		t.ok(tr.blimp.heat > 0.9)
		run(tr, 3)
		t.ok(tr.speed > 45, "and it is fast again")
	end)
	t.test("the low fire costs the lead, measured beside the same road with a full one", function()
		local left = {}
		for i, heat in { 1, 0.1 } do
			local tr = fly(16, 1)
			local from = tr.lead
			for _ = 1, 50 do
				tr.blimp.heat = heat
				tr:step(0.1)
			end
			left[i] = tr.lead - from
		end
		t.ok(left[1] - left[2] > -B.LOW_LEAD * 4, "it costs " .. left[1] - left[2])
		t.ok(left[1] - left[2] < 3, "a little of the lead, not " .. left[1] - left[2])
	end)
	t.test("an open seam eats the fire; two sew it twice as fast as one, and one can do it alone", function()
		local took = {}
		for n = 1, 2 do
			local tr = fly(17, 3)
			local calm = tr.blimp.heat
			run(tr, 4)
			calm -= tr.blimp.heat
			tr:test("blimp", "hole")
			local open = tr.blimp.heat
			run(tr, 4)
			open -= tr.blimp.heat
			t.ok(calm > 0 and open > calm * 2, "it burns down no faster")
			for i = 2, n + 1 do
				tr:place(i, P.HATCH)
				tr:act(i, "hold", "sew", true)
			end
			local since = tr.t
			run(tr, 12, function()
				return not tr.blimp.hole
			end)
			t.eq(tr.blimp.hole, false, "it is still open")
			took[n] = tr.t - since
		end
		t.near(took[1], B.SEW, 0.3)
		t.near(took[2], B.SEW / 2, 0.3)
	end)
	t.test("too heavy: slow until the sand is off, the sand gets less, and what kids own stays", function()
		local tr = fly(18, 2)
		run(tr, 4)
		local before = #tr:state().shelf.list
		tr:test("blimp", "heavy")
		local need = tr.blimp.heavy
		t.ok(need >= 1)
		run(tr, 2)
		t.near(tr.speed, P.DRIVE * B.SLOW, 0.5)
		tr:place(2, P.HATCH)
		for _ = 1, need do
			tr:act(2, "hold", "sack", true)
			run(tr, B.THROW + 0.2)
		end
		t.eq(tr.blimp.heavy, 0)
		t.eq(tr.sacks, B.SACKS - need)
		t.eq(#tr:state().shelf.list, before)
		run(tr, 3)
		t.ok(tr.speed > 45, "light again")
		-- nobody comes: the wind lets go by itself
		tr:test("blimp", "heavy")
		run(tr, B.GUST + 1)
		t.eq(tr.blimp.heavy, 0, "for ever")
		t.eq(B.SACKS, P.SACKS, "as many as one sees on the roof")
	end)
	t.test(
		"a hole or a gust begins by itself, but never the second one beside the first, and none with a low fire",
		function()
			local fresh = fly(18, 4)
			fresh.blimpAt = 0
			local events = run(fresh, 1)
			t.ok(said(events, "hole") or said(events, "heavy"), "nothing ever begins")
			for _, first in { "hole", "heavy" } do
				local tr = fly(18, 4)
				run(tr, 3)
				tr:test("blimp", first)
				for _ = 1, 100 do
					tr.blimp.heat, tr.blimpAt = 1, 0
					-- everybody is awake and nothing else is open, so only this rule can hold the second one back
					table.clear(tr.mess)
					for n = 1, 10 do
						tr.windows[n].open = false
					end
					for _, m in tr.members do
						m.did, m.last = tr.t, tr.t
					end
					tr:step(0.1)
					t.ok(not (tr.blimp.hole and tr.blimp.heavy > 0), "both after a " .. first)
				end
				tr:test("blimp", "full")
				for _ = 1, 100 do
					tr.blimp.heat, tr.blimpAt = B.LOW * 0.9, 0
					tr:step(0.1)
				end
				t.ok(not tr.blimp.hole and tr.blimp.heavy == 0, "with a low fire")
			end
		end
	)
	t.test("the server asks where one stands and what there is to do", function()
		local tr = fly(17, 2)
		tr.blimp.heat = 0.5
		tr:place(2, P.IN)
		tr:act(2, "hold", "burner", true)
		run(tr, 4)
		t.ok(tr.blimp.heat < 0.5, "fed from the door")
		tr:place(2, P.HATCH)
		tr:act(2, "hold", "sew", true)
		tr:act(2, "hold", "sack", true)
		t.eq(tr.holds.sew, nil, "nothing to sew")
		t.eq(tr.holds.sack, nil, "nothing to throw")
		tr.blimp.heat = 1
		tr:place(2, P.BURNER)
		tr:act(2, "hold", "burner", true)
		t.eq(tr.holds.burner, nil, "it is full")
	end)
	t.test("on wheels there is no fire, and the picture of whoever plays follows every word", function()
		local tr = fly(17, 2)
		local mine = tr:state()
		tr:test("blimp", "hole")
		for _, e in run(tr, 20) do
			Follow.replay(mine, e[1], e[2])
		end
		t.eq(mine.blimp.hole, true)
		t.near(mine.blimp.heat, tr.blimp.heat, 0.06)
		tr:test("blimp", "full")
		tr:test("blimp", "heavy")
		tr:place(2, P.HATCH)
		tr:act(2, "hold", "sack", true)
		for _, e in run(tr, B.THROW + 0.2) do
			Follow.replay(mine, e[1], e[2])
		end
		t.eq(mine.sacks, tr.sacks)
		t.eq(mine.sacks, B.SACKS - 1)
		tr.pullTo = "dry"
		tr:pull()
		for _, e in run(tr, 1) do
			Follow.replay(mine, e[1], e[2])
		end
		t.eq(tr.mode, "wheels")
		t.eq(tr.blimp, nil)
		t.eq(mine.blimp, nil)
		t.eq(Guide.FIRE_LOW, B.LOW)
	end)
	t.test("careful crews: holes and gusts come and are answered, one at a time, never in a danger", function()
		local holes, sewn, gusts, thrown, fed, both, trips, low, all = 0, 0, 0, 0, 0, 0, 0, 0, 0
		for players = 1, 4 do
			for seed = 1, 2 do
				Crews.play({
					bus = P,
					sample = Plain.Sample.plan,
					styles = table.create(players, "careful"),
					trips = 2,
					seed = seed * 83 + players,
					from = 16,
					parts = { seats = true },
					each = function(r, dt)
						local b = r.trip.blimp
						if b then
							both += if b.hole and b.heavy > 0 then 1 else 0
							low += if b.heat < B.LOW then dt else 0
							all += dt
						end
					end,
					hear = function(e, r)
						if e[1] == "blimp" then
							local what = e[2].what
							holes += if what == "hole" then 1 else 0
							sewn += if what == "sewn" then 1 else 0
							gusts += if what == "heavy" then 1 else 0
							thrown += if (what == "light" or what == "sack") and e[2].by then 1 else 0
							fed += if what == "fed" then 1 else 0
							if what == "hole" or what == "heavy" then
								t.ok(r.trip.plan.trip >= B.HOLES, "too early for that")
								t.ok(not r.trip.danger and not r.trip.waving, "in the middle of something")
							end
						elseif e[1] == "ticket" and e[3] == 1 then
							trips += 1
						end
					end,
				})
			end
		end
		t.ok(trips >= 8, "only " .. trips)
		t.ok(fed / trips >= 1, fed .. " times fed in " .. trips .. " trips")
		t.ok(holes >= 4 and sewn / holes > 0.8, sewn .. " of " .. holes .. " sewn")
		t.eq(both, 0, "a hole and a gust together")
		t.ok(low / all < 0.25, "low for " .. low / all .. " of the time")
	end)
	t.test("careful crews throw the sand", function()
		local gusts, thrown = 0, 0
		for players = 1, 4 do
			Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				styles = table.create(players, "careful"),
				trips = 1,
				seed = 40 + players,
				from = 16,
				tune = setmetatable(
					{ BLIMP = setmetatable({ HOLES = 1, SAND = 1 }, { __index = B }) },
					{ __index = Tune }
				),
				hear = function(e)
					if e[1] == "blimp" then
						gusts += if e[2].what == "heavy" then 1 else 0
						thrown += if e[2].what == "light" and e[2].by then 1 else 0
					end
				end,
			})
		end
		t.ok(gusts >= 3, "only " .. gusts .. " gusts")
		t.ok(thrown / gusts > 0.7, thrown .. " of " .. gusts)
	end)

	t.test(
		"the balloon goes through nothing: ducked it fits into every road, and it is flat before a bridge or a stop",
		function()
			local E = Balloon.EDGE
			local function top(k, room)
				local _, sy, _, y = Balloon.shape(k, room)
				return y + (Balloon.HIGH + E) * sy
			end
			for k = 0, 1, 0.02 do
				local sx, sy, _, y = Balloon.shape(k, 0)
				t.ok(top(k, 0) <= P.CLEAR_HIGH + 0.1, "ducked it is " .. top(k, 0) .. " high at " .. k)
				t.ok((Balloon.WIDE + E) * sx <= P.CLEAR_WIDE / 2, "too wide")
				t.ok(y - (Balloon.HIGH + E) * sy > 17.5, "it lies in the luggage")
				for room = 0, 1, 0.1 do
					t.ok((Balloon.WIDE + E) * Balloon.shape(k, room) <= P.CLEAR_WIDE / 2 + 0.2, "too wide for a street")
				end
			end
			t.ok(top(1, 1) > 38, "a proud balloon")
			local bridges, stops, high = 0, 0, 0
			for seed = 1, 30 do
				for _, trip in { 16, 18, 20, 22, 23 } do
					local plan = Plan.make({ seed = seed, trip = trip, players = 2, parts = {} })
					for i, l in plan.legs do
						if l.land ~= "SKY" or i == 1 then
							continue
						end
						local long = l.seconds * P.DRIVE
						local way = SkyWay.streets(l, Stations.of(plan, Tune)[i])
						for s = 0, long, 6 do
							local room = SkyWay.spread(way, s)
							high = math.max(high, room)
							if top(1, room) <= P.CLEAR_HIGH + 0.4 then
								continue
							end
							local _, _, sz, _, z = Balloon.shape(1, room)
							local nose, tail = s - z + Balloon.LONG / 2 * sz, s - z - Balloon.LONG / 2 * sz
							if l.wave and l.bridge then
								-- client/Storm: it is 112 long, in the middle of its piece of street
								local b = l.wave.to * long + 92
								bridges += 1
								t.ok(nose < b - 56 or tail > b + 56, "in the bridge on trip " .. trip)
							end
							if not l.change then
								stops += 1
								t.ok(nose < long - P.LENGTH / 2, "in the houses of the stop on trip " .. trip)
							end
						end
					end
				end
			end
			t.ok(bridges > 100 and stops > 100 and high > 0.99, "it was never looked at")
		end
	)
	t.test("a low fire flies lower, and still over every street", function()
		local way = SkyWay.streets({ seconds = 40 })
		local full, none = SkyWay.height(way, 920, 1), SkyWay.height(way, 920, 0)
		t.near(full, SkyWay.HIGH, 0.1)
		t.ok(none < full * 0.7 and none > 8, "at " .. none)
		t.eq(SkyWay.height(way, 10, 1), 0)
		t.eq(SkyWay.height(way, 10, 0), 0)
	end)
	t.test("the hop to the little bus on trip 20 has no gas station and nothing breaks there", function()
		for seed = 1, 60 do
			local plan, secret = Plan.make({ seed = seed, trip = 20, players = seed % 4 + 1, parts = {} })
			local hop
			for i, l in plan.legs do
				hop = if l.stop.kind == "wreck" then i else hop
			end
			t.ok(hop, "no little bus")
			t.eq(Stations.of(plan, Tune)[hop], nil, "a gas station on the hop")
			local tr = Trip.new(plan, secret, { { user = 1, animal = "bear", stripe = 1 } }, {
				bus = P,
				now = 0,
				seed = seed,
				parts = {},
				small = {},
				paint = "sun",
			})
			t.ok(not tr.nail or tr.nail.leg ~= hop, "it breaks down on the hop")
		end
	end)
	t.test("trip 20: whoever sits at the wheel holds the lever as well, so nobody waits for the driver", function()
		for players = 2, 4 do
			local since, took = nil, nil
			Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				styles = table.create(players, "careful"),
				trips = 1,
				seed = 61 + players,
				from = 20,
				parts = { seats = true },
				hear = function(e, r)
					if e[1] == "wreck" and e[2].step == "choose" then
						since = r.now
					elseif e[1] == "wreck" and e[2].step == "chosen" then
						took = r.now - since
					end
				end,
			})
			t.ok(took, "nothing was decided")
			t.ok(took < 16, players .. " of them took " .. took .. " s")
		end
	end)

	t.test(
		"from trip 21 on three vehicles a trip, all four within any three trips, never the same two in a row",
		function()
			local last
			for trip = 21, 50 do
				for seed = 1, 12 do
					local plan = Plan.make({ seed = seed * 31, trip = trip, players = seed % 4 + 1, parts = {} })
					local seen, water = {}, "dry"
					for i, l in plan.legs do
						t.eq(l.water, water, "trip " .. trip .. " road " .. i .. " begins somewhere else")
						local flying = l.water == "air" or l.change ~= nil and l.change.to == "air"
						t.eq(
							l.land == "SKY",
							flying,
							"trip " .. trip .. " road " .. i .. ": sky without flying, or the other way"
						)
						for _, c in { l.change or false, l.turn or false } do
							water = if c then c.to else water
							seen[water] = true
						end
						if l.change or l.turn then
							t.ok(not l.trouble and not l.danger, "something else on a road with a lever")
						end
						t.ok(
							not (l.wave and l.change and (l.change.to == "air" or l.water == "air")),
							"it lands in the storm"
						)
						water = l.stop.level
					end
					t.eq(water, "dry", "home on its wheels")
					local ways = SkyWay.ways(trip)
					for _, w in { "air", "boat", "dive" } do
						local due = table.find(ways, w) ~= nil
						-- on the way down and up it is a boat for a moment
						if due or w ~= "boat" then
							t.eq(seen[w] == true, due, "trip " .. trip .. ": " .. w)
						end
					end
				end
				local ways = table.concat(SkyWay.ways(trip), " ")
				t.ok(ways ~= last, "the same as last time")
				last = ways
				local three = {}
				for n = trip, trip + 2 do
					for _, w in SkyWay.ways(n) do
						three[w] = true
					end
				end
				t.ok(three.air and three.boat and three.dive, "somebody is missing after trip " .. trip)
			end
		end
	)
	t.test("careful crews can finish each of the three kinds of trip", function()
		for trip = 21, 23 do
			local done = 0
			for seed = 1, 4 do
				local r = Crews.play({
					bus = P,
					sample = Plain.Sample.plan,
					styles = { "careful", "careful", "careful" },
					trips = 1,
					seed = seed * 17 + trip,
					from = 21,
					parts = { seats = true },
					tune = Tune,
					each = function(run_)
						if run_.number ~= trip then
							run_.number = trip
							run_:prepare()
						end
					end,
				})
				done += r.trips
			end
			t.ok(done >= 2, "trip " .. trip .. ": " .. done .. " of 4")
		end
	end)

	t.test("again: the first trip of the stage the crew was in when it lost, wherever the run began", function()
		for _, c in
			{ { 1, 3, 1 }, { 1, 8, 6 }, { 6, 8, 6 }, { 6, 13, 11 }, { 1, 20, 16 }, { 16, 21, 21 }, { 11, 34, 21 } }
		do
			local run_ = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 3, now = 0 })
			local data = Profile.new()
			data.trips, data.reached = 9, 21
			run_:join(1, data)
			run_:begin(c[1])
			run_.number = c[2]
			run_:prepare()
			t.eq(run_.trip.plan.trip, c[2])
			run_.trip:finish("storm")
			run_:step(0.1)
			t.eq(run_.trip.phase, "over")
			run_:act(1, "again")
			t.eq(run_.trip.phase, "over", "too fast")
			for _ = 1, 15 do
				run_:step(0.1)
			end
			run_:act(1, "again")
			t.eq(run_.trip.phase, "workshop")
			t.eq(run_.number, c[3], "lost on trip " .. c[2] .. " in a run from " .. c[1])
			t.eq(run_.trip.plan.trip, c[3])
			t.eq(run_.lead, Tune.LEAD, "with a full lead")
		end
	end)
end
