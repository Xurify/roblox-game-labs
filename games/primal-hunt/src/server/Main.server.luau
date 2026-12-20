--!strict
-- Server entry point: builds Emberwood Lodge & Hunt Arena, binds remotes, runs MatchHost
-- and LodgeService, and guarantees clean safe saves on shutdown.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Remotes = assert(ReplicatedStorage:WaitForChild("Remotes", 10), "Missing Remotes")
local ActionRemote = assert(Remotes:WaitForChild("Action", 10), "Missing Action") :: RemoteEvent
local PushRemote = assert(Remotes:WaitForChild("Push", 10), "Missing Push") :: RemoteEvent
local SnapshotRemote = assert(Remotes:WaitForChild("Snapshot", 10), "Missing Snapshot") :: UnreliableRemoteEvent

local World = require(script.Parent:WaitForChild("World", 10))
local MatchHost = require(script.Parent:WaitForChild("MatchHost", 10))
local LodgeService = require(script.Parent:WaitForChild("LodgeService", 10))

local worldHandles = World.build(Config)
LodgeService.init(worldHandles, PushRemote)
MatchHost.init(worldHandles, PushRemote, SnapshotRemote, LodgeService.getProfile, LodgeService.pushProfile)

ActionRemote.OnServerEvent:Connect(function(player: Player, msg: any)
	LodgeService.handleAction(player, msg)
end)

Players.PlayerAdded:Connect(function(player: Player)
	LodgeService.onPlayerAdded(player)
end)
for _, player in Players:GetPlayers() do
	LodgeService.onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	LodgeService.onPlayerRemoving(player)
end)

game:BindToClose(function()
	LodgeService.saveAll()
end)

local benchAccum = 0
RunService.Heartbeat:Connect(function(dt: number)
	MatchHost.step(dt)
	benchAccum += dt
	if benchAccum >= 1 then
		LodgeService.tick(benchAccum)
		benchAccum = 0
	end
end)

print(string.format("[%s] server ready %s", Config.Title, Config.Build))
