-- Client entry point: input, camera, UI and effects. The server stays authoritative.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10))

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
