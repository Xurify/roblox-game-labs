--!nocheck
local process = require("@lune/process")
local deps = {
	Config = require("../src/shared/Config"),
	Combat = require("../src/shared/Sim/Combat"),
	BotBrain = require("../src/shared/Sim/BotBrain"),
	Rng = require("../src/shared/Sim/Rng"),
}
local MatchSim = require("../src/shared/Sim/MatchSim")
local every = tonumber(process.args[2]) or 3
local r = MatchSim.run(deps, {
	seed = tonumber(process.args[1]) or 7,
	debug = function(line)
		local t = tonumber(line:match("t=(%d+)"))
		if t % every == 0 then
			print(line)
		end
	end,
})
print(r.winner, r.reason, r.duration, r.firstContact)
