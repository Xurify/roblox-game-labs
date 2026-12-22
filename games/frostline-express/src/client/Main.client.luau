--!strict
-- Client entry point: wires UI, scrolling scenery, remotes, and keyboard/gamepad shortcuts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local function hidePlayerList()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
end
hidePlayerList()
task.defer(hidePlayerList)

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder

local Snapshot = Remotes:WaitForChild("Snapshot", 10) :: RemoteEvent
local Notice = Remotes:WaitForChild("Notice", 10) :: RemoteEvent
local ProfileSync = Remotes:WaitForChild("ProfileSync", 10) :: RemoteEvent
local Action = Remotes:WaitForChild("Action", 10) :: RemoteEvent
local MetaAction = Remotes:WaitForChild("MetaAction", 10) :: RemoteEvent

local Scenery = require(script.Parent.Scenery)
local UI = require(script.Parent.UI)

UI.start(Scenery)
Scenery.init()

Snapshot.OnClientEvent:Connect(function(snap: any)
	if type(snap) == "table" then
		UI.applySnapshot(snap)
		Scenery.applySnapshot(snap)
	end
end)

ProfileSync.OnClientEvent:Connect(function(profile: any)
	if type(profile) == "table" then
		UI.applyProfile(profile)
	end
end)

Notice.OnClientEvent:Connect(function(kind: any, text: any, data: any)
	if type(kind) == "string" and type(text) == "string" then
		UI.notice(kind, text, data)
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	local code = input.KeyCode
	if code == Enum.KeyCode.F2 and RunService:IsStudio() then
		UI.toggleOverlay("Tester")
	elseif code == Enum.KeyCode.P or code == Enum.KeyCode.DPadUp then
		UI.toggleOverlay("Ping")
	elseif code == Enum.KeyCode.M or code == Enum.KeyCode.Tab or code == Enum.KeyCode.DPadRight then
		UI.toggleOverlay("Manifest")
	elseif code == Enum.KeyCode.H or code == Enum.KeyCode.DPadLeft then
		UI.toggleOverlay("Hub")
	elseif code == Enum.KeyCode.Q or code == Enum.KeyCode.ButtonY then
		Action:FireServer("Ability")
	elseif code == Enum.KeyCode.F or code == Enum.KeyCode.ButtonB then
		Action:FireServer("Strike")
	end
end)

MetaAction:FireServer("Sync")

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
