-- Server entry point: build the world, create remotes, start systems.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
