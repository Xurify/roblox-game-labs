--!nocheck
-- Where a first session has its longest stretch without a success: lune run scripts/quiet <seed> <players>
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local args = require("@lune/process").args
local GOOD = { care = true, boxed = true, off = true, board = true, ticket = true }
local last, text, worst, lines = 0, {}, 0, ""
Crews.play({
	bus = Plain.BusPlan,
	sample = Plain.Sample.plan,
	styles = table.create(tonumber(args[2]) or 1, "careful"),
	trips = 3,
	seed = tonumber(args[1]) or 41,
	from = 1,
	new = true,
	hear = function(e, run)
		local k, d = e[1], e[2]
		if GOOD[k] or (k == "trouble" or k == "caught") and not d.on or k == "lamp" and d.on then
			if run.now - last > worst then
				worst, lines = run.now - last, table.concat(text, "\n")
			end
			last, text = run.now, {}
		end
		if k ~= "moods" and k ~= "courage" and k ~= "work" and k ~= "crew" and k ~= "lead" then
			local s = { string.format("trip %d leg %d %6.1f %s", run.trip.plan.trip, run.trip.leg, run.now, k) }
			for key, v in type(d) == "table" and d or {} do
				if type(v) ~= "table" then
					table.insert(s, key .. "=" .. tostring(v))
				end
			end
			table.insert(text, table.concat(s, " "))
		end
	end,
})
print(string.format("%.1f s without a success:\n%s", worst, lines))
