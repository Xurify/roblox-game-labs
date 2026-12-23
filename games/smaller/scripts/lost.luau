-- lune run scripts/lost <rounds> <seed0>: any keys for a while, then: is there still a way to the door? Every second one
-- carries the clock, the heaviest thing.
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local n, s0 = tonumber(process.args[1]) or 40, tonumber(process.args[2]) or 1
local worst, bad = 0, {}
for i = s0, s0 + n - 1 do
	local r = Bots.play(
		i,
		{ preps = {}, hurry = 1, dodge = 0, random = 15 + (i * 37) % 120 },
		if i % 2 == 0 then "clock" else "lamp"
	)
	worst = math.max(worst, r.t)
	if not r.inTown then
		table.insert(bad, `{i}: {r.at[1]},{r.at[2]},{r.at[3]} h{r.at[4]}`)
	end
end
print("worst", worst, "stuck", #bad, table.concat(bad, "  "))
