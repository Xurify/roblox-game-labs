--!strict
-- Injected only into a temporary lab copy for mid-trip join benchmarks.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

Players.PlayerAdded:Connect(function(player: Player)
	print("LAB_JOIN_ADDED " .. tostring(player.UserId) .. " " .. tostring(workspace:GetServerTimeNow()))
	if player.UserId == -2 then
		player.CharacterAdded:Once(function()
			print("LAB_JOIN_CHAR " .. tostring(player.UserId) .. " " .. tostring(workspace:GetServerTimeNow()))
		end)
	end
end)

local ev = Instance.new("RemoteEvent")
ev.Name = "DuoJoin"
ev:SetAttribute("Target", "join-land")
ev.OnServerEvent:Once(function()
	print("LAB_JOIN_ADD " .. tostring(workspace:GetServerTimeNow()))
	game:GetService("StudioTestService"):AddPlayers(1)
end)
ev.Parent = RS
