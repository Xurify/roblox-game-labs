--!strict
-- Server entry point: build the world, wire players, run Match and Meta ticks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local Data = require(script.Parent.Data)
local Match = require(script.Parent.Match)
local Meta = require(script.Parent.Meta)
local Tester = require(script.Parent.Tester)
local World = require(script.Parent.World)

World.build()
Match.init()
Tester.register()

local function onCharacter(player: Player, _char: Model)
	task.defer(function()
		if player.Parent ~= Players then
			return
		end
		Meta.dress(player)
		if not player:GetAttribute("InMatch") and World.spawn then
			local char = player.Character
			if char then
				char:PivotTo(World.spawn.CFrame + Vector3.new(0, 4, 0))
			end
		end
	end)
end

local function onJoin(player: Player)
	Data.load(player)
	player:SetAttribute("InMatch", false)
	player:SetAttribute("IsDirector", false)
	player:SetAttribute("Eliminated", false)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
	Meta.checkDaily(player)
	Meta.push(player)
	Meta.previously(player)
end

Players.PlayerAdded:Connect(onJoin)
for _, pl in Players:GetPlayers() do
	task.spawn(onJoin, pl)
end

Players.PlayerRemoving:Connect(function(player)
	Match.onLeave(player)
	Meta.onLeave(player)
	Data.release(player)
end)

game:BindToClose(function()
	for _, pl in Players:GetPlayers() do
		Data.save(pl)
	end
end)

local metaTimer = 0
RunService.Heartbeat:Connect(function(dt)
	Match.step(dt)
	metaTimer += dt
	if metaTimer >= 0.5 then
		metaTimer = 0
		Meta.tick()
		local spawn = World.spawn
		if spawn then
			for _, pl in Players:GetPlayers() do
				if not pl:GetAttribute("InMatch") then
					local char = pl.Character
					local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
					if root and root.Position.Y < -120 and char then
						char:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
					end
				end
			end
		end
	end
end)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
