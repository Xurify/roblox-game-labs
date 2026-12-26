-- Trips 11 to 15: the boat, the roofs, the dive. The plan is one a bus can really drive, windows and lights are jobs for one,
-- nobody waits long for the next good thing, and the money holds over 28 days
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Stations = require("../src/shared/Sim/Stations")
local Tune = require("../src/shared/Sim/Tune")

local P = Plain.BusPlan
local DIVE = P.CHANGE_DIVE

local function plans(from, to, each)
	for seed = 1, 40 do
		for trip = from, to do
			for _, road in { "easy", "pay" } do
				each(
					Plan.make({ seed = seed * 37, trip = trip, players = seed % 4 + 1, parts = {}, road = road }),
					trip,
					road
				)
			end
		end
	end
end
-- a crew of two on the road of trip 14, under water
local function under(players: number?)
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 7, now = 0 })
	for n = 1, players or 2 do
		local data = Profile.new()
		data.trips, data.reached = 12, 11
		run:join(-n, data)
		run:place(-n, P.DRIVER.Position)
	end
	run:begin(14) -- 13 is the sunny day
	run:act(-1, "wheel", true)
	for _ = 1, 20 do
		run:step(0.1)
	end
	return run, run.trip
end

return function(t)
	t.test("trips 1 to 10 never go deeper than the boat", function()
		plans(1, 10, function(plan)
			for _, l in plan.legs do
				t.ok(l.water ~= "dive" and l.water ~= "roofs" and l.stop.level ~= "dive" and not l.turn)
				t.ok(not l.danger or l.danger.id ~= "lanternfish")
			end
		end)
	end)
	t.test(
		"trips 11 to 15 and 21 to 30: every road begins where the last one ended, and every change has its time",
		function()
			plans(11, 30, function(plan, trip)
				if SkyWay.covers(trip) then
					return -- sky.spec
				end
				local level, roofs, dives = "dry", 0, 0
				for i, l in plan.legs do
					t.eq(l.water, level, "trip " .. trip .. " leg " .. i)
					local last = 0
					for _, x in { l.change or false, l.turn or false } do
						if x then
							t.ok(x.at > last and x.at < 1)
							last = x.at
							if x.to ~= level then
								dives += if x.to == "dive" then 1 else 0
								roofs += if x.to == "roofs" then 1 else 0
								-- the lever goes by itself at the latest, and then the bus has to be down before the stop
								local quiet = level ~= "dry" and level ~= "dive" and x.to ~= "dry" and x.to ~= "dive"
								local wait_ = if quiet then 0 elseif x.to == "dive" then Tune.DIVE_LEVER else Tune.LEVER
								local long = if x.to == "dive" or level == "dive" then DIVE else P.CHANGE
								local left = (1 - x.at) * l.seconds
								t.ok(left >= wait_ + long, x.to .. " on trip " .. trip .. " has only " .. left .. " s")
								if x == l.change and l.turn then
									t.ok(
										(l.turn.at - x.at) * l.seconds >= wait_ + long,
										"the second change comes too soon"
									)
								end
							end
							level = x.to
							t.ok(not l.trouble and not l.danger, "nothing else on a road with a lever")
						end
					end
					t.eq(level, l.stop.level, "trip " .. trip .. " stop " .. i)
					-- a trip that never goes under has the people of the road
					if l.danger and Plan.deep(trip) then
						local down = { lanternfish = true, eye = true, light = true, fire = true, boots = true }
						t.ok(down[l.danger.id], l.danger.id .. " under water")
						t.eq(l.water, "dive")
					end
					if l.wave and l.water ~= "air" then -- a storm in the air needs no lever (sky.spec)
						t.ok((l.wave.from - 0.02) * l.seconds >= Tune.LEVER + 6, "the storm begins when the bus is up")
						t.ok(l.turn.at >= l.wave.to, "it dives after the storm")
					end
				end
				t.eq(level, "dry", "home to Lou on wheels")
				t.ok(roofs >= 1 or SkyWay.visits(trip), "roofs on every trip that begins on the water")
				t.ok(
					if trip < 12 then dives == 1 elseif trip < 21 then dives >= 2 else (dives >= 1) == Plan.deep(trip),
					"trip " .. trip .. " dives " .. dives .. " times"
				)
			end)
		end
	)
	-- (trip 13 had the fish too, until every third trip of five became a quiet one: Sim/Course)
	t.test("11 is one dive, from 13 on every stop is under water, and the fish comes on 11", function()
		plans(11, 15, function(plan, trip, road)
			local fish = false
			for i = 1, #plan.legs - 1 do
				local l = plan.legs[i]
				t.ok(trip < 13 or l.stop.level == "dive")
				t.ok(trip > 12 or l.stop.level == (if l.stop.kind == "school" then "boat" else l.stop.level))
				fish = fish or l.danger ~= nil and l.danger.id == "lanternfish"
			end
			t.ok(fish or trip ~= 11, "no fish on trip " .. trip .. " " .. road)
			t.ok(not fish or trip ~= 13, "a fish on the quiet trip")
			for i in Stations.of(plan, Tune) do
				t.ok(not plan.legs[i].change and not plan.legs[i].turn, "no gas station where the lever is pulled")
			end
		end)
	end)
	t.test("a dive: windows go open, nobody opens one under water, and one that stays open lets water in", function()
		local _, tr = under()
		tr.plan.legs[1].change = { at = 0, to = "dive" }
		tr.changeStep = 0
		for _ = 1, 4 do
			tr:step(0.1)
		end
		t.eq(tr.pullTo, "dive")
		local open = {}
		for n, w in tr.windows do
			if w.open then
				table.insert(open, n)
			end
		end
		t.ok(#open >= 2 and #open <= 4, #open .. " windows to shut")
		for i = 2, #open do
			tr:place(-2, P.WINDOWS[open[i]].at.Position)
			tr:act(-2, "use", "window:" .. open[i])
			t.ok(not tr.windows[open[i]].open)
			tr:act(-2, "use", "window:" .. open[i])
			t.ok(not tr.windows[open[i]].open, "it cannot be opened again")
		end
		tr:pull()
		t.eq(tr.mode, "dive")
		t.eq(tr.water, "dive")
		for _ = 1, 40 do
			tr:step(0.1)
		end
		t.ok(#tr.mess >= 1, "the open window makes a puddle")
	end)
	t.test("the Lantern Fish: dark for three seconds and it swims on, light and it takes one lamp", function()
		for _, dark in { true, false } do
			local _, tr = under(1)
			tr.mode, tr.water = "dive", "dive"
			tr:test("danger", "lanternfish")
			local ends
			local lamps = 0
			for i = 1, 200 do
				if i == 60 and dark then
					tr:act(-1, "wheel", false) -- the switch is behind the driver
					tr:place(-1, P.IN)
					tr:act(-1, "use", "switch")
					t.ok(not tr.lit)
				end
				for _, e in tr:step(0.1) do
					if e[1] == "danger" and (e[2].step == "right" or e[2].step == "wrong") then
						ends = e[2].step
					elseif e[1] == "lamp" and not e[2].on then
						lamps += 1
					end
				end
				if ends then
					break
				end
			end
			t.eq(ends, if dark then "right" else "wrong")
			t.eq(lamps, if dark then 0 else 1)
			for _ = 1, 30 do
				tr:step(0.1)
			end
			t.ok(tr.lit, "the light is on again by itself")
		end
	end)
	t.test("crews of 1 to 4 play trips 11 to 15: no dead stretch over 45 s, and they come home", function()
		for players = 1, 4 do
			local home, all, dives, seals = 0, 0, 0, 0
			for seed = 1, 4 do
				local r = Crews.play({
					bus = P,
					sample = Plain.Sample.plan,
					styles = table.create(players, "careful"),
					trips = 5,
					seed = seed * 47 + players,
					from = 11,
					new = false,
					hear = function(e)
						if e[1] == "ticket" then
							home += 1
						elseif e[1] == "mode" and e[2].pull == "done" and e[2].to == "dive" then
							dives += 1
						elseif e[1] == "window" and not e[2].open and e[2].by then
							seals += 1
						end
					end,
				})
				all += 1
				t.ok(r.dead <= 45, players .. " players: nothing to do for " .. r.dead .. " s")
			end
			t.ok(home / all >= 2, players .. " players finish " .. home .. " trips in " .. all .. " runs")
			t.ok(dives >= 8 and seals >= dives, dives .. " dives, " .. seals .. " windows shut")
		end
	end)
	t.test("28 days that go down to trip 15: money stays above zero and does not run away", function()
		local function pays(trip, seed)
			local plan = Plan.make({ seed = seed, trip = trip, players = 2, parts = {} })
			local kids, coins = {}, 2 * Tune.PAY.box
			for _, l in plan.legs do
				coins += if l.stop.kind == "rescue" then Tune.PAY.rescue else 0
				for _, w in l.stop.waiting do
					table.insert(kids, w.rider.kid)
				end
				for _, k in if l.wave then l.wave.kids else {} do
					table.insert(kids, k.wait.rider.kid)
				end
			end
			return coins + math.floor((#kids - 2) * (Tune.PAY.kid + Tune.PAY.happy * 0.7)), kids
		end
		local function mean(from, to)
			local all = 0
			for seed = 1, 40 do
				for trip = from, to do
					all += pays(trip, seed)
				end
			end
			return all / 40 / (to - from + 1)
		end
		local boat, deep = mean(6, 10), mean(11, 15)
		t.ok(deep >= boat * 0.95 and deep <= boat * 1.35, "a deep trip pays " .. deep .. ", a boat trip " .. boat)
		for _, who in { { 3, "casual" }, { 20, "heavy" } } do
			local data, done = Profile.new(), nil
			local met, trip = {}, 0
			for day = 1, 28 do
				for n = 1, who[1] do
					trip = trip % 15 + 1
					local coins, kids = pays(trip, day * 100 + n)
					Profile.earn(data, coins, kids)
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
				done = done or (if open == 0 then day else nil)
			end
			t.ok(not done or who[2] == "heavy" and done >= 14, who[2] .. " has everything on day " .. tostring(done))
		end
	end)
end
