--!nocheck
-- Trips without an end (docs/decisions-endless.md).
--   lune run scripts/endless sheet [seeds]                what trips 1 to 60 hold
--   lune run scripts/endless bots [runs] [part] [parts] [players] [style] [trips] [late storm]   how many crews finish one trip, begun with a full lead
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Trip = require("../src/shared/Sim/Trip")
local args = process.args

local function mean(map, key, n)
	return (map[key] or 0) / n
end
if args[1] == "sheet" then
	local seeds = tonumber(args[2]) or 40
	print(
		"trip | big | way | kids | fakes | dangers | troubles | twists | boss | min of road | names of the twists of seed 1"
	)
	for trip = 1, 60 do
		local s, ways, first = {}, {}, ""
		local function add(k, v)
			s[k] = (s[k] or 0) + v
		end
		for seed = 1, seeds do
			local plan, secret = Plan.make({ seed = seed * 977, trip = trip, players = 2, parts = {} })
			local x = Trip.new(plan, secret, { { user = 1, animal = "bear", stripe = 1 } }, {
				bus = Plain.BusPlan,
				now = 0,
				seed = seed,
				stories = { trainee = 3 },
				trainee = "driver",
			})
			add("fakes", #secret.aliens)
			for _, l in x.plan.legs do
				add("seconds", l.seconds)
				add("dangers", if l.danger then 1 else 0)
				add("troubles", if l.trouble then 1 else 0)
				add("kids", #l.stop.waiting + (if l.wave then #l.wave.kids else 0))
				ways[l.water] = true
			end
			add("boss", if x.bossLeg then 1 else 0)
			add("twists", #(plan.twists or {}))
			first = if seed == 1 then table.concat(plan.twists or {}, "+") else first
		end
		local way = {}
		for _, w in { "dry", "boat", "dive", "air" } do
			if ways[w] then
				table.insert(way, w)
			end
		end
		print(
			string.format(
				"%d | %s | %s | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f | %s",
				trip,
				if trip % 5 == 0 then "storm" else "",
				table.concat(way, " "),
				mean(s, "kids", seeds) - mean(s, "fakes", seeds),
				mean(s, "fakes", seeds),
				mean(s, "dangers", seeds),
				mean(s, "troubles", seeds),
				mean(s, "twists", seeds),
				mean(s, "boss", seeds),
				mean(s, "seconds", seeds) / 60,
				first
			)
		)
	end
	return
end

local runs, part, parts = tonumber(args[2]) or 40, tonumber(args[3]) or 0, tonumber(args[4]) or 1
-- tries another strength of the late storm and its minute (Tune.LATE_CREW, STORM_CREW) without changing it
local Tune = require("../src/shared/Sim/Tune")
local late = tonumber(args[8])
local tune = if late
	then setmetatable(
		{ LATE_CREW = table.create(4, late), STORM_CREW = table.create(4, tonumber(args[9]) or 0) },
		{ __index = Tune }
	)
	else nil
local onlyN, onlyStyle, onlyTrips = args[5] or "", args[6] or "", args[7] or ""
local n = 0
for _, players in { 1, 4 } do
	for _, style in { "careless", "careful", "sharp" } do
		for _, trip in if onlyTrips ~= "" then string.split(onlyTrips, ",") else { "21", "30", "40", "60" } do
			if onlyN ~= "" and onlyN ~= tostring(players) or onlyStyle ~= "" and onlyStyle ~= style then
				continue
			end
			n += 1
			if n % parts ~= part then
				continue
			end
			trip = tonumber(trip)
			local won, caught, lead, seconds = 0, 0, 0, 0
			for i = 1, runs do
				local r = Crews.play({
					bus = Plain.BusPlan,
					sample = Plain.Sample.plan,
					styles = table.create(players, style),
					trips = 1,
					seed = i * 37 + trip,
					from = trip,
					tune = tune,
				})
				won += r.trips
				caught += r.caught
				lead += r.leads[1] or 0
				seconds += r.seconds[1] or 0
			end
			print(
				string.format(
					"%d | %-8s | %d | won %d%% | caught %.2f | lead left %.0f | %.1f min",
					players,
					style,
					trip,
					won / runs * 100,
					caught / runs,
					lead / math.max(won, 1),
					seconds / math.max(won, 1) / 60
				)
			)
		end
	end
end
