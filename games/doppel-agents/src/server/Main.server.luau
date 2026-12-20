--!strict
-- Server entry point: build the world, wire remotes and boot GameService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GameService = require(script.Parent.GameService)

GameService.init()
print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
