--!nocheck
-- Who stands still for too long, and why? What limits the strength of planned frights?
local Bots = require("../src/shared/Sim/Bots")
local Config = require("../src/shared/Config")
local Fright = require("../src/shared/Sim/Fright")
local Round = require("../src/shared/Sim/Round")
local n = 0
local sum, cnt = {}, 0
for seed = 1, 60 do
	local people = {}
	for f = 1, 2 do
		for _ = 1, 4 do
			table.insert(people, { name = "b", family = f, bot = true, skill = 0.6 })
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
	local since = {}
	while not r.over do
		Round.step(r, 0.05)
		for _, p in r.people do
			local key = p.cell .. math.floor(p.x / 3) .. "," .. math.floor(p.z / 3)
			if not since[p.id] or since[p.id][1] ~= key then
				since[p.id] = { key, r.t }
			elseif r.t - since[p.id][2] > 35 and not since[p.id][3] then
				since[p.id][3] = true
				n += 1
				if n < 12 then
					local m = p.mind
					local w = m.path[m.at]
					print(
						seed,
						string.format("%.0f", r.t),
						p.id,
						p.cell,
						string.format("%.1f %.1f", p.x, p.z),
						m.mode,
						m.thing or "",
						w and string.format("to %s %.1f %.1f %s", w.cell, w.x, w.z, w.door or "") or "no path",
						"carry",
						p.carry or ""
					)
				end
			end
		end
		Round.drain(r)
	end
end
print("stuck", n)
