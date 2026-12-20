-- Wires Sim modules together the way the game does (dependency injection).
local D = {
	cfg = require("../../src/shared/Config"),
	Economy = require("../../src/shared/Sim/Economy"),
	Progression = require("../../src/shared/Sim/Progression"),
	ShipStats = require("../../src/shared/Sim/ShipStats"),
	Rng = require("../../src/shared/Sim/Rng"),
	WorldGen = require("../../src/shared/Sim/WorldGen"),
	SessionSim = require("../../src/shared/Sim/SessionSim"),
	Pacing = require("../../src/shared/Sim/Pacing"),
	Wallet = require("../../src/shared/Sim/Wallet"),
	Bazaar = require("../../src/shared/Sim/Bazaar"),
	WorldClock = require("../../src/shared/Sim/WorldClock"),
	BotBrain = require("../../src/shared/Sim/BotBrain"),
}
D.simDeps = {
	cfg = D.cfg,
	Economy = D.Economy,
	Progression = D.Progression,
	ShipStats = D.ShipStats,
	Rng = D.Rng,
	WorldGen = D.WorldGen,
}
return D
