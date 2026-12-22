--!strict
-- Client entry point: boots UI/FX/controls, wires remotes and hub ProximityPrompts.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local _ = Shared:WaitForChild("Config", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = Remotes:WaitForChild("Intent", 10) :: RemoteEvent
local Sync = Remotes:WaitForChild("Sync", 10) :: RemoteEvent

local Controls = require(script.Parent.Controls)
local DirectorView = require(script.Parent.DirectorView)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Tester = require(script.Parent.Tester)
local Cast = require(script.Parent.Cast.Cast)
local Show = require(script.Parent.Set.Show)
local Live = require(script.Parent.Live.Live)
local Mood = require(script.Parent.Set.Mood)
local Sets = require(script.Parent.Set.Sets)

local player = Players.LocalPlayer

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local function send(action: string, payload: any?)
	Intent:FireServer(action, payload or {})
end

Mood.init()
task.spawn(function()
	Sets.build()
	Cast.start(Sets.templates)
	Show.build()
	Live.start(Sets.templates)
	Mood.paintSky()
	player:SetAttribute("SetReady", true)
end)
RunService.Heartbeat:Connect(function()
	local cam = workspace.CurrentCamera
	if cam then
		local at = cam.CFrame.Position
		Mood.set(if at.Z > 450 then "Backlot" elseif at.X > 450 then "Marsh" else "Hub")
	end
end)

Fx.init()
Hud.init(send, Panels.open, Tester.toggle)
Controls.init(send)
Panels.init(send)
DirectorView.init(send)
Tester.init(send)

local function syncRole()
	local inMatch = player:GetAttribute("InMatch") == true
	local isDir = player:GetAttribute("IsDirector") == true
	local elim = player:GetAttribute("Eliminated") == true
	Hud.setRole(inMatch, isDir)
	Controls.setActive(inMatch and not isDir and not elim)
	DirectorView.setActive(isDir, nil)
end

player:GetAttributeChangedSignal("InMatch"):Connect(syncRole)
player:GetAttributeChangedSignal("IsDirector"):Connect(syncRole)
player:GetAttributeChangedSignal("Eliminated"):Connect(syncRole)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local panelId = prompt:GetAttribute("Panel")
	if type(panelId) == "string" then
		Panels.open(panelId)
	end
end)

Sync.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "profile" then
		Hud.updateProfile(data)
		Panels.updateProfile(data)
	elseif kind == "match" then
		Hud.updateMatch(data)
		Show.match(data)
		Live.match(data)
		if player:GetAttribute("IsDirector") == true and data.arenaCenter then
			DirectorView.setActive(true, data.arenaCenter)
		end
	elseif kind == "hud" then
		Hud.updateCombat(data)
	elseif kind == "director" then
		DirectorView.update(data)
	elseif kind == "results" then
		Hud.showResults(data)
	elseif kind == "swing" then
		Cast.swing(data.model)
	elseif kind == "toast" then
		Fx.toast(data.text, data.color)
	elseif kind == "announce" then
		Fx.announce(data.text, data.color)
	elseif kind == "hit" then
		Fx.hit(data)
	elseif kind == "lootPop" then
		if typeof(data.pos) == "Vector3" then
			Fx.popup(data.pos, data.text, Color3.fromRGB(255, 224, 102))
		end
	elseif kind == "crate" then
		Fx.toast(`Pulled {data.label} ({data.rarity})!`, "gold")
	elseif kind == "levelUp" then
		Fx.announce(`LEVEL UP! Reached Level {data.level}!`, "gold")
	elseif kind == "trade" then
		Panels.updateTrade(data)
	elseif kind == "tradeInvite" then
		Fx.toast(`{data.from} invited you to swap outfits!`, "cyan")
		send("tradeAccept", { userId = data.userId })
	end
end)

syncRole()
send("requestProfile", {})

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
