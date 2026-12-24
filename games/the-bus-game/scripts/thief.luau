--!nocheck
-- How much of what the kid in the costume takes comes back: lune run scripts/thief [runs] [seconds to the door]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local Tune = require("../src/shared/Sim/Tune")
local args = require("@lune/process").args
Tune.SNEAK = tonumber(args[2]) or Tune.SNEAK
for _, crew in
	{ { "careful" }, { "careful", "careful" }, { "careless" }, { "careless", "careless" }, { "random", "random" } }
do
	local taken, back = 0, 0
	for seed = 1, tonumber(args[1]) or 40 do
		Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = crew,
			trips = 4,
			seed = seed * 31 + 2,
			from = 1,
			new = true,
			hear = function(e)
				taken += if e[1] == "take" then 1 else 0
				back += if e[1] == "back" then 1 else 0
			end,
		})
	end
	print(
		string.format(
			"%-9s x%d  taken %d, back %d %%",
			crew[1],
			#crew,
			taken,
			math.round(100 * back / math.max(1, taken))
		)
	)
end
