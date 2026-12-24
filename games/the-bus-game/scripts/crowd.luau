--!nocheck
-- Where three or more of a crew of four stand at one spot: lune run scripts/crowd [runs] [why]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local process = require("@lune/process")
local at, runs = {}, tonumber(process.args[1]) or 8
for i = 1, runs do
	local n = 0
	Crews.play({
		bus = Plain.BusPlan,
		sample = Plain.Sample.plan,
		styles = { "careful", "careful", "careful", "careful" },
		trips = 5,
		seed = i * 71,
		from = 1,
		new = true,
		each = function(run, _, bots)
			n += 1
			if n % 5 ~= 0 or run.trip.phase == "workshop" then
				return
			end
			for _, m in run.trip.members do
				local c = 0
				for _, o in run.trip.members do
					if m.at and o.at and vector.magnitude(m.at - o.at) < 2.5 then
						c += 1
					end
				end
				if c > 2 then
					local k = string.format("%s %d,%d", run.trip.phase, m.at.X // 4 * 4, m.at.Z // 4 * 4)
					if process.args[2] and bots then
						local l = {}
						for _, b in bots do
							if vector.magnitude(m.at - b.at) < 2.5 then
								table.insert(l, (string.gsub(tostring(b.task), "%d+", "")))
							end
						end
						table.sort(l)
						k ..= " " .. table.concat(l, "+")
					end
					at[k] = (at[k] or 0) + 0.5
				end
			end
		end,
	})
end
local l = {}
for k, v in at do
	table.insert(l, { k, v / runs / 5 })
end
table.sort(l, function(a, b)
	return a[2] > b[2]
end)
for i = 1, math.min(12, #l) do
	print(l[i][1], string.format("%.1f s a trip", l[i][2]))
end
