-- Shared spec wiring: every Sim module, injected the same way the server injects them.
local Config = require("../src/shared/Config")
local deps = {
	Rng = require("../src/shared/Sim/Rng"),
	Economy = require("../src/shared/Sim/Economy"),
	Loot = require("../src/shared/Sim/Loot"),
	Director = require("../src/shared/Sim/Director"),
	Hangar = require("../src/shared/Sim/Hangar"),
	Voyage = require("../src/shared/Sim/Voyage"),
	Campaign = require("../src/shared/Sim/Campaign"),
	Merchant = require("../src/shared/Sim/Merchant"),
	Pacing = require("../src/shared/Sim/Pacing"),
	Clock = require("../src/shared/Sim/Clock"),
	Trading = require("../src/shared/Sim/Trading"),
	Season = require("../src/shared/Sim/Season"),
	Wreck = require("../src/shared/Sim/Wreck"),
	RateLimit = require("../src/shared/Sim/RateLimit"),
}
return { Config = Config, deps = deps }
