--!strict
-- Client entry point: mount UI, bind remotes, controls, FX, Haven prompts and Tester Panel.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Instance

local CastRemote = Remotes:WaitForChild("Cast", 10) :: RemoteEvent
local DashRemote = Remotes:WaitForChild("Dash", 10) :: RemoteEvent
local RequestRemote = Remotes:WaitForChild("Request", 10) :: RemoteEvent
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State", 10) :: RemoteEvent
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local NotifyRemote = Remotes:WaitForChild("Notify", 10) :: RemoteEvent
local MatchRemote = Remotes:WaitForChild("Match", 10) :: RemoteEvent

local FX = require(script.Parent.FX)
local Controls = require(script.Parent.Controls)
local HUD = require(script.Parent.HUD)
local Panels = require(script.Parent.Panels)
local TesterPanel = require(script.Parent.TesterPanel)
local Scenery = require(script.Parent.Scenery)

local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui", 10) :: PlayerGui

local gui = Instance.new("ScreenGui")
gui.Name = "CatalystIslesHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

task.spawn(Scenery.start, function(_k: number) end)
FX.start()
HUD.init(gui)
Panels.init(gui, RequestRemote)
TesterPanel.init(gui, TesterRemote)
Controls.start(CastRemote, DashRemote)

HUD.onOpenTab = function(tab: string)
	Panels.open(tab)
end
HUD.onToggleTester = function()
	TesterPanel.toggle()
end
HUD.onLeaveMatch = function()
	RequestRemote:FireServer("leave_match", {})
end

Controls.onTogglePanel = function(tab: string)
	Panels.open(tab)
end
Controls.onToggleTester = function()
	TesterPanel.toggle()
end
Controls.isModalOpen = function(): boolean
	return Panels.isOpen()
end

-- Haven station ProximityPrompts open the corresponding panel tab.
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
	if player ~= LocalPlayer then
		return
	end
	local name = prompt.Name
	if name == "Merchant" then
		Panels.open("haven", "merchant")
	elseif name == "Relic Forge" then
		Panels.open("haven", "forge")
	elseif name == "Relic Exchange" then
		Panels.open("haven", "trade")
	elseif name == "Archipelago" then
		Panels.open("modes")
	end
end)

StateRemote.OnClientEvent:Connect(function(state: any)
	if type(state) == "table" then
		HUD.setState(state)
		Panels.setState(state)
		TesterPanel.setState(state)
	end
end)

FxRemote.OnClientEvent:Connect(function(payload: any)
	FX.handle(payload)
end)

NotifyRemote.OnClientEvent:Connect(function(payload: any)
	if type(payload) == "table" then
		HUD.notify(payload)
	end
end)

MatchRemote.OnClientEvent:Connect(function(payload: any)
	if type(payload) == "table" then
		HUD.setMatch(payload)
	end
end)

RequestRemote:FireServer("sync", {})
print(`[{Config.Title}] client ready {Config.Build}`)
