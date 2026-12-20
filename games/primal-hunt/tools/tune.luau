--!nocheck
-- Balance probe: `lune run tools/tune [count] [mode]` prints bot-vs-bot match stats.
local process = require("@lune/process")
local deps = {
	Config = require("../src/shared/Config"),
	Combat = require("../src/shared/Sim/Combat"),
	BotBrain = require("../src/shared/Sim/BotBrain"),
	Rng = require("../src/shared/Sim/Rng"),
}
local MatchSim = require("../src/shared/Sim/MatchSim")
local n = tonumber(process.args[1]) or 300
local mode = process.args[2]
local t0 = os.clock()
local s = MatchSim.batch(deps, n, 1, { mode = mode, species = process.args[3] })
print(
	string.format(
		"n=%d monsterWin=%.3f contact45=%.3f median=%.0fs p10=%.0f p90=%.0f  %.2fs",
		n,
		s.monsterWinRate,
		s.contactRate,
		s.medianDuration,
		s.p10,
		s.p90,
		os.clock() - t0
	)
)
for k, v in s.reasons do
	print("  reason", k, v)
end
print("  stages", s.stages[1], s.stages[2], s.stages[3])
