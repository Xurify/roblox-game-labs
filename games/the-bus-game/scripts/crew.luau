--!nocheck
-- One run of a simulated crew, told word by word: lune run scripts/crew careful,careful [trips] [seed] [first trip] [quiet]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local process = require("@lune/process")
local a = process.args
local SILENT = {
	moods = true,
	work = true,
	state = true,
	carry = true,
	say = true,
	mug = true,
	shop = true,
	crew = true,
	courage = true,
}
local from = tonumber(a[4]) or 1
local r = Crews.play({
	bus = Plain.BusPlan,
	sample = Plain.Sample.plan,
	styles = string.split(a[1] or "careful,careful", ","),
	trips = tonumber(a[2]) or 5,
	seed = tonumber(a[3]) or 31,
	from = from,
	new = from == 1,
	gaps = function(run, user, seconds)
		print(
			string.format(
				"%.1f GAP %d %.1f s in %s%d of trip %d, driver %s",
				run.now,
				user,
				seconds,
				run.trip.phase,
				run.trip.leg,
				run.trip.plan.trip,
				tostring(run.trip.driver)
			)
		)
	end,
	hear = function(e, run)
		if SILENT[e[1]] or a[5] then
			return
		end
		local s = {}
		for k, v in e[2] do
			table.insert(
				s,
				tostring(k)
					.. "="
					.. (if type(v) == "table" then (v.id and "#" .. v.id or "{}") else tostring(v):sub(1, 8))
			)
		end
		table.sort(s)
		print(string.format("%.1f L%.0f %s %s", run.now, run.trip.lead, e[1], table.concat(s, " ")))
	end,
})
for k, v in r do
	if type(v) == "table" then
		local s = {}
		for i, x in v do
			table.insert(
				s,
				(if type(i) == "number" then "" else i .. "=")
					.. (if type(x) == "number" then string.format("%.4g", x) else tostring(x))
			)
		end
		v = table.concat(s, " ")
	end
	print(k, v)
end
