-- Trips 16 to 20, the town in the sky: the plan, the way through the air, the floating kids, the broken bus, pace and pay
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Stations = require("../src/shared/Sim/Stations")
local Town = require("../src/shared/Town")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")

-- what counts against a dead stretch: a kid helped, on board or home, something mended or cleaned, the lever, the little bus
local JOY = {}
for _, k in
	{
		"care",
		"boxed",
		"off",
		"board",
		"ticket",
		"clean",
		"mode",
		"wreck",
		"station",
		"trouble",
		"caught",
		"lamp",
		"duo",
	}
do
	JOY[k] = true
end
local DRIVE = Plain.BusPlan.DRIVE
local function each(f)
	for seed = 1, 40 do
		for trip = 16, 20 do
			local players = seed % 4 + 1
			local plan, secret = Plan.make({
				seed = seed * 37,
				trip = trip,
				players = players,
				parts = if seed % 2 == 0 then { seats = true } else {},
				road = if seed % 3 == 0 then "pay" else "easy",
			})
			f(plan, secret, if seed % 2 == 0 then 18 else 12)
		end
	end
end
local function play(styles, seed, trips, from, hear)
	return Crews.play({
		bus = Plain.BusPlan,
		sample = Plain.Sample.plan,
		styles = styles,
		trips = trips,
		seed = seed,
		from = from,
		parts = { seats = true },
		hear = hear or function() end,
	})
end

return function(t)
	t.test(
		"a trip in the air is a whole trip: seats, card before rescue, every kid gets home, wheels at Lou's",
		function()
			each(function(plan, secret, seats)
				local on, card, rescue = {}, nil, nil
				for i, l in plan.legs do
					t.eq(l.land, "SKY")
					t.eq(#l.bumps, 0, "holes in the air")
					t.ok(not l.trouble or l.trouble.id ~= "mud", "mud in the air")
					t.ok(l.seconds <= 75)
					for _, w in l.stop.waiting do
						on[w.rider.id] = w.rider
						card = if w.card.kid ~= w.rider.kid then i else card
					end
					for _, k in if l.wave then l.wave.kids else {} do
						on[k.wait.rider.id] = k.wait.rider
					end
					rescue = if l.stop.kind == "rescue" then i else rescue
					local n = 0
					for id, r in on do
						n += 1
						if l.stop.kind == "home" and r.home == l.stop.home or l.stop.kind == "lantern" then
							on[id] = nil
						end
					end
					t.ok(n <= seats, n .. " on board of " .. seats)
				end
				t.eq(next(on), nil, "somebody is still on board at the end")
				t.ok(card and rescue and card < rescue)
				t.ok(Town.KIDS[secret.aliens[1].real] ~= nil)
				-- the lever twice: the balloon after the workshop, wheels before it
				t.eq(plan.legs[1].change.to, "air")
				t.eq(plan.legs[#plan.legs].change.to, "dry")
				for i = 2, #plan.legs - 1 do
					t.eq(plan.legs[i].change, nil)
					t.eq(plan.legs[i].water, "air")
					t.eq(plan.legs[i].stop.level, "air")
				end
			end)
		end
	)
	t.test("the broken bus of the fakes is only on trip 20, after the last kid is home", function()
		each(function(plan)
			for i, l in plan.legs do
				t.eq(l.stop.kind == "wreck", plan.trip == 20 and i == #plan.legs - 1)
			end
			t.eq(plan.legs[#plan.legs - (if plan.trip == 20 then 2 else 1)].stop.kind, "lantern")
		end)
	end)
	t.test("trips 1 to 15, and every third from 21 on, know nothing of the air", function()
		for seed = 1, 20 do
			for _, trip in { 1, 3, 5, 6, 10, 11, 15, 21, 24, 27, 30 } do
				for _, l in Plan.make({ seed = seed, trip = trip, players = 2, parts = {} }).legs do
					t.ok(l.land ~= "SKY" and l.water ~= "air" and l.stop.level ~= "air" and l.stop.kind ~= "wreck")
				end
			end
		end
	end)
	t.test("wherever the bus stands or a kid waits it is down at a street, and the balloon ducks at a stop", function()
		local flown, all = 0, 0
		each(function(plan)
			local stations = Stations.of(plan, Tune)
			for i, l in plan.legs do
				local long = l.seconds * DRIVE
				local way = SkyWay.streets(l, stations[i])
				local function down(at, what)
					t.ok(SkyWay.height(way, at) < 0.01, what .. " in the air on leg " .. i)
				end
				down(0, "start")
				down(long, "stop")
				t.ok(SkyWay.spread(way, long) < 0.3, "the balloon in the houses")
				if l.trouble then
					down(l.trouble.at * long, "trouble")
				end
				if stations[i] then
					down(stations[i] * long, "station")
				end
				if l.danger and l.danger.id == "hitchhiker" then
					-- Sim/Trip puts it 330 studs further on than its sign
					down(l.danger.at * long + 330, "hitchhiker")
				end
				for _, k in if l.wave then l.wave.kids else {} do
					down(k.at * long, "kid at the curb")
				end
				if l.change then
					-- also when nobody pulls: it changes by itself 5 s later, and until then there is a street
					if l.change.to == "air" then
						down(l.change.at * long + 5 * DRIVE, "late lever")
					else
						down(l.change.at * long, "wheels")
						t.ok(l.change.at * long + 5 * DRIVE < long, "wheels before the workshop")
					end
				end
				local last = 0
				for s = 0, long, 5 do
					local h = SkyWay.height(way, s)
					t.ok(math.abs(h - last) < 1.2, "a step in the air")
					last = h
					flown += if h > 3 then 1 else 0
					all += 1
				end
			end
		end)
		t.ok(flown / all > 0.35, "it flies only " .. flown / all .. " of the way")
	end)
	for players = 1, 4 do
		t.test(
			"careful crews of " .. players .. ": no dead stretch over 45 s, and floating kids are pulled down",
			function()
				local up, down, trips, quiet = 0, 0, 0, 0
				local long: { number } = {}
				for seed = 1, 12 do
					local last = 0
					local r = play(table.create(players, "careful"), seed * 61 + players, 5, 16, function(e, run)
						-- something went well, or something new began
						local mended = e[1] == "blimp" and e[2].by ~= nil -- fed, sewn or lighter again
						if JOY[e[1]] or mended or (e[1] == "danger" and e[2].step == "right") then
							quiet = math.max(quiet, run.now - last)
							last = run.now
						end
						up += if e[1] == "want" and e[2].want == "aloft" then 1 else 0
						down += if e[1] == "care" and e[2].item == "aloft" then 1 else 0
					end)
					t.ok(r.dead <= 45, "nothing at all for " .. r.dead .. " s")
					-- stricter than the 45 s rule above, which also counts bad news
					t.ok(quiet <= 50, "nothing nice for " .. quiet .. " s")
					trips += r.trips
					for _, s in r.seconds do
						table.insert(long, s)
					end
				end
				t.ok(trips >= 5, "only " .. trips .. " trips")
				t.ok(up / trips >= 1.5, up .. " floated in " .. trips .. " trips")
				t.ok(up / trips <= 14, up .. " floated in " .. trips .. " trips")
				t.ok(down / up >= 0.7, "pulled down " .. down .. " of " .. up)
				-- The longest of twenty trips is the one with two storms, and the seed decides whether there is one (#50 found the
				-- same). So: what is usual, one in twenty above the limit, and an end to it
				table.sort(long)
				-- 580 and not 560: trip 20 is the last one of the story, with the storm bear, and two careful players need up to 570 s
				local limit = if players == 1 then 800 else 580
				local usual, most = long[(#long + 1) // 2], long[#long]
				t.ok(usual < limit * 0.85, "usually " .. usual .. " s")
				t.ok((long[#long - #long // 20] or most) < limit, "too many long trips, up to " .. most .. " s")
				t.ok(most < (if players == 1 then 896 else 627), "a trip of " .. most .. " s")
			end
		)
	end
	t.test(
		"the second bus: the ship leaves or the kids get on, with help or without, and nobody drives off before",
		function()
			for players = 1, 4 do
				for _, style in { "careful", "careless" } do
					local seen, flies, mended, left = false, false, 0, nil
					local r = play(table.create(players, style), 900 + players * 7, 1, 20, function(e, run)
						local topic, d = e[1], e[2]
						if topic == "wreck" then
							seen = true
							flies = flies or d.step == "flies" or d.step == "stays"
							mended += if d.step == "mended" then 1 else 0
						elseif topic == "phase" and d.phase == "road" and seen and not left then
							left = flies
						end
						_ = run
					end)
					if r.trips >= 1 then
						t.ok(seen and flies, "nothing was decided")
						t.eq(mended, 3)
						t.eq(left, true, "they drove off before")
					end
				end
			end
		end
	)
	t.test("28 days in the air: pay is fair, never below zero, and it does not run away", function()
		-- what trips 16 to 20 pay beside trips 6 to 10, which are the same trips on the water
		local function pays(trip, seed)
			local plan = Plan.make({ seed = seed, trip = trip, players = 2, parts = { seats = true } })
			local kids, coins = {}, 0
			for _, l in plan.legs do
				for _, w in l.stop.waiting do
					table.insert(kids, w.rider.kid)
				end
				for _, k in if l.wave then l.wave.kids else {} do
					table.insert(kids, k.wait.rider.kid)
				end
				coins += if l.stop.kind == "rescue" then Tune.PAY.rescue else 0
				coins += if l.stop.kind == "wreck" then Tune.PAY.wreck + 3 * Tune.PAY.mend else 0
			end
			return coins + 2 * Tune.PAY.box + (#kids - 2) * (Tune.PAY.kid + Tune.PAY.happy * 0.7), kids
		end
		local sky, dry, big, usual = 0, 0, 0, 0
		for seed = 1, 60 do
			for n = 1, 5 do
				sky += pays(15 + n, seed)
				dry += pays(n, seed)
			end
			big += pays(20, seed)
			usual += pays(19, seed)
		end
		t.ok(sky / dry > 1 and sky / dry < 1.9, "the sky pays " .. sky / dry .. " times trips 1 to 5")
		t.ok(big / usual < 1.6, "trip 20 pays " .. big / usual .. " times trip 19")
		for _, who in { { 3, "casual" }, { 20, "heavy" } } do
			local data, met, all = Profile.new(), {}, nil
			for day = 1, 28 do
				for n = 1, who[1] do
					-- two hours a day are a whole run, 1 to 20; twenty minutes begin where the crew has got to
					local trip = if who[1] == 20 then n else 15 + ((day - 1) * 3 + n - 1) % 5 + 1
					local coins, kids = pays(trip, day * 100 + n)
					Profile.earn(data, math.floor(coins), kids)
					for _, kid in kids do
						met[kid] = true
					end
					for _, p in Profile.PARTS do
						if p.id ~= "paint" and not p.small then
							Profile.buy(data, p.id, Plan.ROUND)
						end
					end
					t.ok(data.coins >= 0)
				end
				local open = 0
				for kid in met do
					open += if Profile.marks(data, kid) < #Profile.MARKS then 1 else 0
				end
				all = if open == 0 then all or day else all
			end
			if who[2] == "heavy" then
				t.ok(not all or all > 14, "everything done on day " .. tostring(all))
			else
				t.eq(all, nil, "a next goal on day 28")
			end
		end
	end)
	t.test("a bus that breaks down in the air always stands on a street", function()
		each(function(plan)
			local stations = Stations.of(plan, Tune)
			for i = 2, #plan.legs - 1 do
				local leg = plan.legs[i]
				local streets = SkyWay.streets(leg, stations[i])
				for d = 0, leg.seconds * DRIVE - 120, 45 do
					local way, new = SkyWay.raise(streets, d)
					local now = way or streets
					t.eq(SkyWay.height(now, d), 0, "it hangs above the street")
					t.eq(SkyWay.spread(now, d), 0, "upright where people walk")
					for _, off in { -40, -20, 0, 20, 40 } do
						local ground = false
						for _, q in now do
							ground = ground or q.solid and d + off >= q.from and d + off <= q.to
						end
						t.ok(ground, "nothing to walk on")
					end
					if new then
						t.ok(new.to > new.from and new.to - new.from <= 2 * SkyWay.STAND)
					end
				end
			end
		end)
	end)
	t.test("every word of the sky exists", function()
		for _, id in
			{
				"act_lever_blimp",
				"act_burner",
				"act_sew",
				"act_sack",
				"urg_burner",
				"urg_sew",
				"urg_sack",
				"act_aloft",
				"act_mend",
				"job_mend",
				"urg_aloft",
				"plc_16",
				"t20_rad_01",
				"t20_rad_02",
				"t20_aln_01",
				"t20_aln_02",
				"t20_end_a1",
				"t20_end_a2",
			}
		do
			t.ok(Words.has(id), id)
		end
	end)
end
