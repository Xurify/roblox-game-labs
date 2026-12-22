--!strict
-- Client entry point: binds remotes, initializes FX, camera/controls, Garage builder,
-- HUD/modals and the Studio-only Tester Panel. Server stays strictly authoritative.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wait for Shared and Remotes with timeouts before requiring modules (no infinite yields).
ReplicatedStorage:WaitForChild("Shared", 10)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Instance
local Config = require(ReplicatedStorage.Shared.Config)
local driveRemote = Remotes:WaitForChild("Drive", 10) :: UnreliableRemoteEvent
local actionRemote = Remotes:WaitForChild("Action", 10) :: RemoteEvent
local testerRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent
local syncRemote = Remotes:WaitForChild("Sync", 10) :: RemoteEvent
local fxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local noticeRemote = Remotes:WaitForChild("Notice", 10) :: RemoteEvent

local CameraDrive = require(script.Parent.CameraDrive)
local Fx = require(script.Parent.Fx)
local GarageUI = require(script.Parent.GarageUI)
local HudUI = require(script.Parent.HudUI)
local Rig = require(script.Parent.Mech.Rig)
local Scene = require(script.Parent.Scene)
local TesterUI = require(script.Parent.TesterUI)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui", 10) :: PlayerGui

local gui = Instance.new("ScreenGui")
gui.Name = "ScrapTitansHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function sendAction(action: string, payload: { [string]: any }?)
	actionRemote:FireServer(action, payload)
end

task.spawn(Scene.start)
task.spawn(Rig.start)
Fx.init(gui, CameraDrive.shake, function() end)
CameraDrive.init(driveRemote)
CameraDrive.OnGrab = function()
	sendAction("grab")
end
GarageUI.init(gui, sendAction)
HudUI.init(gui, sendAction, TesterUI.toggle)
TesterUI.init(gui, testerRemote)

fxRemote.OnClientEvent:Connect(function(batch: any)
	Fx.handleBatch(batch)
end)

noticeRemote.OnClientEvent:Connect(function(kind: any, text: any)
	if type(kind) == "string" and type(text) == "string" then
		HudUI.pushToast(kind, text)
	end
end)

syncRemote.OnClientEvent:Connect(function(topic: any, data: any)
	if type(topic) ~= "string" or type(data) ~= "table" then
		return
	end
	local payload = data :: { [string]: any }
	if topic == "mode" then
		local mode = tostring(payload.mode or "hub")
		local mechId = if type(payload.mech) == "number" then payload.mech :: number else nil
		CameraDrive.setMode(mode, mechId)
		player:SetAttribute("Team", payload.team)
		if typeof(payload.at) == "Vector3" then
			Scene.setCenter(payload.at :: Vector3)
		end
		GarageUI.setVisible(mode == "garage")
		HudUI.setMode(mode)
	elseif topic == "profile" then
		HudUI.updateProfile(payload)
		GarageUI.updateProfile(payload)
		TesterUI.updateProfile(payload)
	elseif topic == "builder" then
		GarageUI.updateBuilder(payload)
		if typeof(payload.padPos) == "Vector3" then
			CameraDrive.setGarageFocus(payload.padPos :: Vector3)
		end
	elseif topic == "match" then
		HudUI.updateMatch(payload)
	elseif topic == "raid" then
		HudUI.updateRaid(payload)
	elseif topic == "telemetry" then
		HudUI.updateTelemetry(payload)
	elseif topic == "results" then
		HudUI.showResults(payload)
	elseif topic == "welcome" then
		HudUI.showWelcome(payload)
	end
end)

-- Ask server for an immediate snapshot in case client initialized after PlayerAdded.
sendAction("requestSync", nil)

print(string.format("[%s] client ready %s", Config.Title, Config.Build))
