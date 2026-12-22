--!strict
-- Client entry point: wires UI, controls, effects and server events.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local HudRemote = Remotes:WaitForChild("Hud", 10) :: RemoteEvent
local MetaRemote = Remotes:WaitForChild("Meta", 10) :: RemoteEvent

local Fx = require(script.Parent.Fx)
local Controls = require(script.Parent.Controls)
local Hud = require(script.Parent.Hud)
local Menus = require(script.Parent.Menus)
local TesterPanel = require(script.Parent.TesterPanel)
local World = require(script.Parent.World) :: any
local Athlete = require(script.Parent.Athlete) :: any
local BallArt = require(script.Parent.BallArt) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui", 10) :: PlayerGui

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

task.spawn(World.build)
BallArt.load()
BallArt.watch()
Athlete.init()
RunService:BindToRenderStep("Athletes", Enum.RenderPriority.Last.Value, function(dt)
	local clock = os.clock()
	Athlete.step(dt, clock)
	BallArt.step(dt, clock)
end)
RunService.RenderStepped:Connect(World.step)
Fx.onBanner = Hud.callout
Hud.onMenu = Menus.toggle
Hud.onTester = TesterPanel.toggle

Hud.init(playerGui)
Controls.init(playerGui)
Menus.init(playerGui)
TesterPanel.init(playerGui)

FxRemote.OnClientEvent:Connect(function(kind: string, data: any)
	Fx.handle(kind, data)
end)

HudRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "match" then
		Hud.onMatch(data)
	elseif kind == "kill" then
		Hud.kill(data)
	elseif kind == "announce" then
		Hud.announce(data)
	elseif kind == "toast" then
		Hud.toast(data)
	elseif kind == "results" then
		Hud.results(data)
	elseif kind == "openMenu" then
		Menus.toggle(data and data.tab)
	end
end)

MetaRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "state" then
		Hud.onMeta(data)
		Menus.onMeta(data)
	end
end)

MetaRemote:FireServer("sync")

RunService.RenderStepped:Connect(function(dt)
	Fx.step(dt)
	Controls.step()
	Hud.step()
end)

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
