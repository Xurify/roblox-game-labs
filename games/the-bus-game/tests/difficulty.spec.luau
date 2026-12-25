-- How hard the game is, played by simulated crews. Few runs, so the limits are wide: scripts/fair measures the real shares
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")

local function play(styles, seed, from, trips, tune)
	local caught = {}
	local r = Crews.play({
		bus = Plain.BusPlan,
		sample = Plain.Sample.plan,
		styles = styles,
		trips = trips,
		seed = seed,
		from = from,
		new = from == 1,
		tune = tune,
		hear = function(e, run)
			if e[1] == "caught" and e[2].on and e[2].done == 0 then
				local trip = run.trip.plan.trip
				caught[trip] = (caught[trip] or 0) + 1
			end
		end,
	})
	return r, caught
end

return function(t)
	for players = 1, 4 do
		t.test("careful crew of " .. players .. ": trips 1 to 3 are gentle, then the storm catches up", function()
			local early, late, done = 0, 0, 0
			for seed = 1, 6 do
				local r, caught = play(table.create(players, "careful"), seed * 53 + players, 1, 5)
				early += (caught[1] or 0) + (caught[2] or 0)
				late += (caught[4] or 0) + (caught[5] or 0)
				done += if r.trips == 5 then 1 else 0
			end
			t.eq(early, 0, "caught on trips 1 and 2")
			t.ok(late >= 3, "caught only " .. late .. " times on trips 4 and 5 of 6 runs")
			t.ok(done >= 3, "only " .. done .. " of 6 crews finished")
		end)
	end
	t.test("a careless pair gets over the first two trips, but not through the whole stage", function()
		local done = 0
		for seed = 1, 32 do
			local r = play({ "careless", "careless" }, seed * 59, 1, 5)
			t.ok(r.trips >= 2, "lost on trip " .. r.trips + 1 .. ", seed " .. seed)
			done += if r.trips == 5 then 1 else 0
		end
		t.ok(done <= 12, done .. " of 32 careless pairs finished") -- about one in four does
	end)
	t.test("alone on the boat the leaks leave time to drive", function()
		local n = 0
		local run = Run.new({ bus = Plain.BusPlan, sample = Plain.Sample.plan, seed = 7, now = 0 })
		local data = Profile.new()
		data.trips, data.reached = 5, 6
		run:join(1, data)
		run:place(1, Plain.BusPlan.DRIVER.Position)
		run:begin(6)
		run:act(1, "wheel", true)
		for _ = 1, 20 do
			run:step(0.1)
		end
		local trip = run.trip
		t.eq(trip.phase, "road")
		trip.mode, trip.water = "boat", "boat"
		for _ = 1, 1800 do
			-- the same open road for three minutes, and every leak corked at once
			trip.dist, trip.lead, trip.danger = 100, 100, nil
			for _, e in run:step(0.1) do
				n += if e[1] == "leak" and e[2].open then 1 else 0
			end
			table.clear(trip.leaks)
		end
		t.ok(n >= 1 and n <= 5, n .. " leaks in three minutes")
	end)
	t.test("a simulated run says when it only ran out of time, and has 20 minutes for each trip", function()
		local r = play({ "idle" }, 5, 1, 1)
		t.eq(r.trips, 0)
		t.eq(r.over, "time")
		t.near(r.at, 1200, 1)
	end)
end
