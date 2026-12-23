--!strict
-- Shared modules for server services, resolved once with timeouts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Sim = Shared:WaitForChild("Sim", 10)

return {
	Config = require(Shared:WaitForChild("Config", 10)),
	Net = require(Shared:WaitForChild("Net", 10)),
	Rng = require(Sim:WaitForChild("Rng", 10)),
	Profile = require(Sim:WaitForChild("Profile", 10)),
	Progression = require(Sim:WaitForChild("Progression", 10)),
	Rewards = require(Sim:WaitForChild("Rewards", 10)),
	Mutations = require(Sim:WaitForChild("Mutations", 10)),
	Merchant = require(Sim:WaitForChild("Merchant", 10)),
	Trade = require(Sim:WaitForChild("Trade", 10)),
	Events = require(Sim:WaitForChild("Events", 10)),
	HunterBrain = require(Sim:WaitForChild("HunterBrain", 10)),
	Turns = require(Sim:WaitForChild("Turns", 10)),
	Shave = require(Sim:WaitForChild("Shave", 10)),
	Tickle = require(Sim:WaitForChild("Tickle", 10)),
	Boo = require(Sim:WaitForChild("Boo", 10)),
	PropBrain = require(Sim:WaitForChild("PropBrain", 10)),
}
