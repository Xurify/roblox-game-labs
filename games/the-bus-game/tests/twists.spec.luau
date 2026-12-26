-- The twists from trip 21 on: the same on every machine, each one can be finished alone, and none of them breaks the shop
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Rng = require("../src/shared/Sim/Rng")
local Town = require("../src/shared/Town")
local Tune = require("../src/shared/Sim/Tune")
local Twist = require("../src/shared/Sim/Twist")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Twists = require("../src/shared/Sim/Twists")
local Words = require("../src/shared/Words")
local BusPlan = Plain.BusPlan

-- a table as one line of text, always in the same order
local function text(x)
	if type(x) ~= "table" then
		return tostring(x)
	end
	local list = {}
	for k, v in x do
		table.insert(list, tostring(k) .. "=" .. text(v))
	end
	table.sort(list)
	return "{" .. table.concat(list, ",") .. "}"
end
local function make(seed, trip, players, twist)
	return Plan.make({ seed = seed, trip = trip, players = players or 1, parts = {}, twist = twist })
end
-- one trip of one careful player with this twist
local function play(id, seed, players, each, tune)
	local last
	local r = Crews.play({
		bus = BusPlan,
		sample = Plain.Sample.plan,
		styles = table.create(players or 1, "careful"),
		trips = 1,
		seed = seed,
		from = 21,
		tune = tune,
		each = function(run)
			if run.twist ~= id then
				run.twist = id
				run:prepare()
			end
			last = run.trip.plan.trip == 21 and run.trip or last
			if each and last == run.trip then
				each(run)
			end
		end,
	})
	return r, last
end

return function(t)
	-- how many a trip has, since quiet and big trips take turns (Sim/Course): none on a quiet one, one less on a big one
	local function many(trip)
		if trip < 21 or trip % 5 == 3 then
			return 0
		end
		return (trip < 30 and 1 or 2) - (trip % 5 == 0 and 1 or 0)
	end
	t.test("the seed picks the same twist everywhere, none before trip 21, two from trip 30", function()
		for seed = 1, 60 do
			local before
			local cards = {}
			for trip = 1, 60 do
				local ids = Twists.pick(Rng, seed * 131, trip)
				t.eq(#ids, many(trip), "how many on trip " .. trip)
				t.eq(table.concat(ids, " "), table.concat(Twists.pick(Rng, seed * 131, trip), " "), "asked twice")
				if ids[2] then
					t.ok(Twists.together(ids[1], ids[2]), ids[1] .. " and " .. ids[2])
				end
				if ids[1] then
					t.ok(ids[1] ~= before, "twice in a row: " .. ids[1])
					before = ids[1]
					table.insert(cards, ids[1])
				end
			end
			-- nobody sees one again before all the others have been there
			local seen = {}
			for i = 1, #Twists.LIST do
				t.ok(not seen[cards[i]], cards[i] .. " again too soon")
				seen[cards[i]] = true
			end
		end
	end)

	t.test("the whole plan is the same on every machine, and says which twists it has", function()
		for seed = 1, 12 do
			for _, trip in { 21, 23, 26, 30, 41 } do
				local a, sa = make(seed * 17, trip, 2)
				local b, sb = make(seed * 17, trip, 2)
				t.eq(text(a), text(b), "plan")
				t.eq(text(sa), text(sb), "secret")
				t.eq(#(a.twists or {}), many(trip), "twists in the plan")
			end
			t.eq(make(seed * 17, 20).twists, nil, "no twist on trip 20")
		end
	end)

	t.test("every twist leaves a seat for every kid and says what it is on the radio", function()
		for _, x in Twists.LIST do
			t.ok(Words.has(x.line), x.line)
			for seed = 1, 25 do
				for players = 1, 4 do
					local plan = make(seed * 53, 21, players, x.id)
					local aboard, most = 0, 0
					local ids = {}
					local homes = {}
					for _, leg in plan.legs do
						local stop = leg.stop
						-- who lives here gets off first
						if stop.home or stop.kind == "lantern" then
							local h = stop.home or "lantern"
							aboard -= stop.kind == "lantern" and aboard or homes[h] or 0
							homes[h] = 0
						end
						for _, w in stop.waiting do
							t.ok(not ids[w.rider.id], x.id .. ": two riders with one id")
							ids[w.rider.id] = true
							aboard += 1
							homes[w.rider.home] = (homes[w.rider.home] or 0) + 1
						end
						most = math.max(most, aboard)
					end
					t.ok(most <= #BusPlan.open({}), x.id .. ": " .. most .. " kids")
				end
			end
		end
	end)

	t.test("one careful player alone finishes a trip with every twist, and gets paid like without one", function()
		local plain = 0
		local runs = 4
		for i = 1, runs do
			plain += play("", (i + 2) * 97).coins / runs
		end
		for _, x in Twists.LIST do
			local coins = 0
			for i = 1, runs do
				local r = play(x.id, (i + 2) * 97)
				t.eq(r.trips, 1, x.id .. " was not finished, seed " .. i)
				coins += r.coins / runs
			end
			local k = coins / plain
			t.ok(k > 0.65 and k < 1.5, string.format("%s pays %.0f, a trip without a twist %.0f", x.id, coins, plain))
		end
	end)

	t.test("power cut: nobody is fired for the dark, and alone the lamps last longest", function()
		local burns = Twist.TUNE.BURNS
		for n = 2, 4 do
			t.ok(burns[n] < burns[n - 1], n .. " players light more often than " .. n - 1)
		end
		-- on these seeds five parents called because their kids had sat in the dark, and the trip was lost at the last stop
		-- the storm is far away, so nothing but those calls can end the trip
		local far = setmetatable({ LEAD = 500, LEAD_MOST = 500 }, { __index = Tune })
		for _, i in { 20, 24, 26, 39, 50, 51, 61, 91 } do
			t.eq(play("dark", i * 97, 1, nil, far).trips, 1, "lost, seed " .. i)
		end
	end)

	t.test("bags: brothers and sisters never keep one alone from finishing", function()
		for _, i in { 9, 25, 27, 38, 43, 49, 62 } do
			t.eq(play("bags", i * 97).trips, 1, "lost, seed " .. i)
		end
	end)

	t.test("two twists at once can be finished alone as well", function()
		-- since the late trips get harder in steps (Tune.LATE) one alone may lose trip 36 to the storm. This is about the twists, so it
		-- is far away here, as for the power cut above
		local far = setmetatable({ LEAD = 500, LEAD_MOST = 500 }, { __index = Tune })
		for seed = 1, 6 do
			local r = Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "careful" },
				trips = 1,
				seed = seed * 41,
				tune = far,
				from = 30 + seed,
			})
			t.eq(r.trips, 1, "trip " .. 30 + seed)
		end
	end)

	t.test("bags: nobody starts with one from the own house, and all of them find their kid", function()
		local all, right, held, lost = 0, 0, 0, 0
		for seed = 1, 4 do
			local first
			local _, trip = play("bags", seed * 59, 1, function(run)
				local now = run.trip
				-- a bag in a paw always has a kid that waits for it, else you carry it for nothing
				for _, owner in now.bagIn or {} do
					local home, waits = now.bagHome[owner], false
					for id, r in now.riders do
						local has = now.laps[id]
						if not r.alien and r.rider.home == home and (not has or now.bagHome[has] ~= home) then
							waits = true
						end
					end
					held += 1
					lost += waits and 0 or 1
				end
				if now.laps and not first then
					first = {}
					local homes, n, most, wrong = {}, 0, 0, 0
					for id, owner in now.laps do
						local r, o = now.riders[id].rider, now.riders[owner].rider
						if not now.riders[id].alien then
							n += 1
							homes[r.home] = (homes[r.home] or 0) + 1
							most = math.max(most, homes[r.home])
							wrong += o.home ~= r.home and 1 or 0
						end
					end
					first = { n = n, most = most, wrong = wrong }
				end
			end)
			t.ok(first and first.n > 2, "bags in the bus")
			if first.most * 2 <= first.n then
				t.eq(first.wrong, first.n, "all of them are wrong")
			end
			all += first.wrong
			right += trip.stats.bags or 0
		end
		t.ok(held > 0, "somebody carried one")
		t.eq(lost, 0, "steps with a bag nobody waits for, of " .. held)
		t.ok(right > all * 0.5, right .. " of " .. all .. " came right")
	end)

	t.test(
		"from trip 21 on every trip has wheels and two more (25: all three), in this order, and lands on its wheels between them",
		function()
			for seed = 1, 40 do
				for trip = 21, 35 do
					local seen = {}
					for _, l in make(seed * 53, trip, 1).legs do
						if l.water ~= seen[#seen] and l.water ~= "roofs" then
							table.insert(seen, l.water)
						end
					end
					local ways = SkyWay.ways(trip)
					local want = "dry "
						.. ways[1]
						.. (if ways[1] == "air" then " dry " else " ")
						.. table.concat(ways, " ", 2)
					t.eq(table.concat(seen, " "), want, "trip " .. trip)
				end
			end
		end
	)

	-- Changed on 25 December 2026: it counted every window that was open when a gust began, also one a kid had just opened for
	-- its last look before the dive, so it depended on when the bot got round to that one. Now the bus is held in both states
	-- through many gusts, with every window shut before each of them, and what is open right after it was the gust
	t.test("wind: under water it pushes the bus and opens no window", function()
		local gusts, opened, pushed = { [true] = 0, [false] = 0 }, { [true] = 0, [false] = 0 }, 0
		for _, below in { true, false } do
			play("wind", 97, 1, function(run)
				local now = run.trip
				if now.phase ~= "road" or now.waving or now.plan.trip ~= 21 then
					return
				end
				now.mode, now.pullTo = if below then "dive" else "wheels", nil
				if now.gust and now.gust ~= now.seenGust then
					now.seenGust = now.gust
					gusts[below] += 1
					for _, w in now.windows do
						opened[below] += w.open and 1 or 0
					end
				end
				if now.gust and now.lastX and math.abs(now.x - now.lastX) > 0.01 then
					pushed += 1
				end
				now.lastX = now.x
				for _, w in now.windows do
					w.open = false
				end
			end)
		end
		t.ok(gusts[true] >= 5, "gusts under water: " .. gusts[true])
		t.eq(opened[true], 0, "windows the gusts opened under water")
		t.ok(opened[false] >= gusts[false] * 0.5, "above it they do: " .. opened[false] .. " of " .. gusts[false])
		t.ok(pushed > 10, "it pushes")
	end)

	t.test("hedgehogs: every kid and every fake is one, and the cards say the same as the kids", function()
		local plan = make(77, 21, 2, "hedgehogs")
		t.eq(plan.all, "hedgehog")
		for _, leg in plan.legs do
			for _, w in leg.stop.waiting do
				t.eq(w.rider.costume and "hedgehog" or w.rider.kind, "hedgehog", "kid")
			end
		end
		Town.all = plan.all
		t.eq(Town.kind("kid_01"), "hedgehog", "on the card")
		t.eq(Town.family("fam_01", {})[1], "hedgehog", "at home")
		Town.all = nil
		t.eq(Town.kind("kid_01"), Town.KIDS.kid_01.kind, "and on the next trip not any more")
	end)

	t.test("the tester panel can force every twist, two of them, or none", function()
		for _, x in Twists.LIST do
			t.eq(make(5, 21, 1, x.id).twists[1], x.id)
			t.eq(make(5, 6, 1, x.id).twists[1], x.id, "also on an early trip")
		end
		t.eq(#make(5, 21, 1, "cake+fog").twists, 2)
		t.eq(#(make(5, 21, 1, "").twists or {}), 0)
		t.eq(Twists.read("no such thing"), nil)
	end)
end
