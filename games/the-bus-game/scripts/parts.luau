--!nocheck
-- What each piece does to a crew: lune run scripts/parts <players> <from> [runs] [pieces that are off, a comma between them]
local args = require("@lune/process").args
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local Config = require("../src/shared/Config")
local players, from, runs = tonumber(args[1]) or 2, tonumber(args[2]) or 1, tonumber(args[3]) or 20
local on = table.clone(Config.PART_B)
for id in string.gmatch(args[4] or "", "%a+") do
	on[id] = false
end
local sum, done, trips, sec = {}, 0, 0, 0
for i = 1, runs do
	local last = nil
	local r = Crews.play({
		bus = Plain.BusPlan,
		sample = Plain.Sample.plan,
		styles = table.create(players, "careful"),
		trips = 5,
		seed = i * 37 + 9091,
		from = from,
		new = from == 1,
		on = on,
		each = function(run)
			if run.trip ~= last then
				last = run.trip
				trips += 1
				table.insert(sum, last.stats)
			end
		end,
	})
	done += if r.trips == 5 then 1 else 0
	for _, s in r.seconds do
		sec += s
	end
end
local all = {}
for _, s in sum do
	for k, v in s do
		all[k] = (all[k] or 0) + v
	end
end
local line = {}
for _, k in
	{
		"heated",
		"sweats",
		"fuses",
		"silly",
		"locks",
		"rolled",
		"stumbled",
		"returned",
		"rovers",
		"led",
		"frozen",
		"warmed",
		"iced",
		"wants",
		"gave",
		"caught",
	}
do
	table.insert(line, string.format("%s %.1f", k, (all[k] or 0) / trips))
end
print(
	string.format(
		"off: %s | finished %d of %d | a trip: %s",
		args[4] or "nothing",
		done,
		runs,
		table.concat(line, ", ")
	)
)
