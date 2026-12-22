-- Shared wiring for specs: the real Sim modules with their dependencies injected.
local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local Combat = require("../src/shared/Sim/Combat")
local BotBrain = require("../src/shared/Sim/BotBrain")

local Quarry = require("../src/shared/Sim/Quarry")

local matchDeps = { Config = Config, Combat = Combat, BotBrain = BotBrain, Rng = Rng, Quarry = Quarry }

return {
	Config = Config,
	Rng = Rng,
	Combat = Combat,
	BotBrain = BotBrain,
	Catalog = require("../src/shared/Sim/Catalog"),
	Economy = require("../src/shared/Sim/Economy"),
	Mutation = require("../src/shared/Sim/Mutation"),
	Trade = require("../src/shared/Sim/Trade"),
	WorldClock = require("../src/shared/Sim/WorldClock"),
	Session = require("../src/shared/Sim/Session"),
	Pacing = require("../src/shared/Sim/Pacing"),
	MatchSim = require("../src/shared/Sim/MatchSim"),
	Quarry = Quarry,
	MatchDeps = matchDeps,
}
