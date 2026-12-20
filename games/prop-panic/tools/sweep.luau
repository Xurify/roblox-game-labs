--!nocheck
-- Balance sweep: `lune run tools/sweep <findScale>` prints win rates for the base, rookie and 2-hunter cases.
local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local RoundSim = require("../src/shared/Sim/RoundSim")
local process = require("@lune/process")
local scale = tonumber(process.args[1]) or 1
local b = Config.Balance
b.FindHidden *= scale
b.FindWinding *= scale
b.FindMoving *= scale
b.FindRescuing *= scale
local r = RoundSim.batch(Config, 1000, Rng.new(20261219))
local rk = RoundSim.batch(Config, 1000, Rng.new(20261219), { rookie = true })
local two = RoundSim.batch(Config, 1000, Rng.new(20261219), { hunters = 2 })
print(scale, r.propWinRate, r.medianDuration, r.meanKeys, "rookie", rk.propWinRate, "two", two.propWinRate)
