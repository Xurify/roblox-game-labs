--!strict
-- Server entry point: build the world, wire profiles, meta, voyage sim and tester panel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local World = require(script.Parent.World)
local Profiles = require(script.Parent.Profiles)
local MetaService = require(script.Parent.MetaService)
local MatchService = require(script.Parent.MatchService)
local TesterService = require(script.Parent.TesterService)

World.build()
Profiles.init()
Profiles.autosave()
MetaService.init()
MatchService.init()
TesterService.init()

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
