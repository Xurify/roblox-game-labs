--!strict
-- Server entry point: remotes, who comes and goes, and the clock. The game itself is in Trip.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Trip = require(script.Parent.Trip)

Players.CharacterAutoLoads = false
-- friends walk through each other, the aisle is narrow
PhysicsService:RegisterCollisionGroup("People")
PhysicsService:CollisionGroupSetCollidable("People", "People", false)

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local ask = Instance.new("RemoteEvent") -- client: what I would like to do
ask.Name = "Ask"
ask.Parent = folder
local say = Instance.new("RemoteEvent") -- server: what happened
say.Name = "Tell"
say.Parent = folder
local feel = Instance.new("UnreliableRemoteEvent") -- client: steering and camera, ten times a second
feel.Name = "Feel"
feel.Parent = folder
local drive = Instance.new("UnreliableRemoteEvent") -- server: where the bus is on its road
drive.Name = "Drive"
drive.Parent = folder

Trip.start(function(topic, data)
	say:FireAllClients(topic, data)
end, function(player, topic, data)
	say:FireClient(player, topic, data)
end, function(data)
	drive:FireAllClients(data)
end)
folder.Parent = ReplicatedStorage

local function ghost(c: Model)
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "People"
		end
	end
	c.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = "People"
		end
	end)
end

local spent: { [Player]: { n: number, t: number } } = {}
local function allowed(player: Player, most: number): boolean
	local s = spent[player]
	if not s or os.clock() - s.t > 1 then
		s = { n = 0, t = os.clock() }
		spent[player] = s
	end
	s.n += 1
	return s.n <= most
end

ask.OnServerEvent:Connect(function(player: Player, topic: any, a: any, b: any)
	if not allowed(player, 40) then
		return
	end
	if topic == "test" then
		if RunService:IsStudio() then
			Trip.testing(player, a, b)
		end
	else
		Trip.act(player, topic, a, b)
	end
end)
feel.OnServerEvent:Connect(function(player: Player, steer: any, cf: any, w: any, h: any)
	Trip.feel(player, steer, cf, w, h)
end)

local function join(player: Player)
	player.CharacterAdded:Connect(ghost)
	Trip.join(player)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	spent[player] = nil
	Trip.leave(player)
end)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		Trip.leave(p)
	end
	task.wait(1)
end)
RunService.Heartbeat:Connect(Trip.step)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
