--!strict
-- How often do parents call? lune run scripts/calls <players> <runs> <from trip>. Careful crews, five trips each
local process = require("@lune/process")
local BusPlan = require("../tests/plain").BusPlan
local Plain = require("../tests/plain")
local Config = require("../src/shared/Config")
Config.PART_B.calls = true
local a = process.args
local players, runs, from = tonumber(a[1]) or 1, tonumber(a[2]) or 20, tonumber(a[3]) or 1
local calls, sweets, fired, trips, told = 0, 0, 0, 0, {}
local home = 0
for seed = 1, runs do
	require("../src/shared/Sim/Crews").play({
		bus = BusPlan,
		sample = Plain.Sample.plan,
		styles = table.create(players, a[4] or "careful"),
		trips = 5,
		seed = seed * 31 + players,
		from = from,
		hear = function(e: any)
			local d = e[2]
			if e[1] == "call" and not d.less then
				calls += 1
				told[d.what] = (told[d.what] or 0) + 1
			elseif e[1] == "candy" then
				sweets += 1
			elseif e[1] == "off" then
				home += 1
			elseif e[1] == "over" and d.why == "fired" then
				fired += 1
			elseif e[1] == "phase" and d.phase == "workshop" then
				trips += 1
			end
		end,
	} :: any)
end
local why = {}
for k, n in told do
	table.insert(why, k .. " " .. n)
end
print(
	string.format(
		"%d players from trip %d: %.2f calls a trip, %.2f candies, fired %d of %d runs, %d kids home | %s",
		players,
		from,
		calls / trips,
		sweets / trips,
		fired,
		runs,
		home,
		table.concat(why, ", ")
	)
)
