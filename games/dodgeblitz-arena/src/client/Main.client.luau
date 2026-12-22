--!strict
-- Client entry point: opening, world, athletes, HUD, menus and server events.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Client = script.Parent :: Instance
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local HudRemote = Remotes:WaitForChild("Hud", 10) :: RemoteEvent
local MetaRemote = Remotes:WaitForChild("Meta", 10) :: RemoteEvent

local function part(name: string): any
	return require(Client:WaitForChild(name, 10) :: ModuleScript) :: any
end
local Screen = require((Client:WaitForChild("Kit", 10) :: Folder):WaitForChild("Screen", 10) :: ModuleScript) :: any
local Cam = part("Cam")
local Title = part("Title")
local World = part("World")
local Athlete = part("Athlete")
local BallArt = part("BallArt")
local Images = part("Images")
local Sound = part("Sound")
local Fx = part("Fx")
local Controls = part("Controls")
local Hud = part("Hud")
local Results = part("Results")
local Menus = part("Menus")
local Versus = part("Versus")
local TesterPanel = part("TesterPanel")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui", 10) :: PlayerGui

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
Screen.hideCore()
Screen.closeChat()

Cam.init()
task.spawn(World.build)
task.spawn(Images.preload)
BallArt.load()
BallArt.watch()
Athlete.init()
RunService:BindToRenderStep("Athletes", Enum.RenderPriority.Last.Value, function(dt)
	local clock = os.clock()
	Athlete.step(dt, clock)
	BallArt.step(dt, clock)
end)
RunService.RenderStepped:Connect(World.step)

Hud.init()
Controls.init()
Menus.init(playerGui)
TesterPanel.init(playerGui)
Hud.onMenu = Menus.toggle
Sound.startMusic()
task.spawn(Title.run)

FxRemote.OnClientEvent:Connect(function(kind: string, data: any)
	Fx.handle(kind, data)
end)

HudRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "match" then
		Hud.onMatch(data)
		if data.phase == "live" and Results.open then
			Results.close()
		end
	elseif kind == "kill" then
		Hud.kill(data)
	elseif kind == "announce" then
		Hud.announce(data)
	elseif kind == "toast" then
		if Menus.open then
			Menus.toast(data)
		else
			Hud.toast(data)
		end
	elseif kind == "results" then
		Menus.close()
		Versus.close()
		Results.show(data)
	elseif kind == "versus" then
		Menus.close()
		Results.close()
		Versus.show(data)
	elseif kind == "openMenu" then
		Menus.toggle(data and data.tab)
	end
end)

MetaRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "state" then
		Hud.onMeta(data)
		Menus.onMeta(data)
		Results.meta = data
	elseif kind == "loot" then
		Menus.loot(data)
	end
end)

MetaRemote:FireServer("sync")

RunService.RenderStepped:Connect(function(dt)
	Fx.step(dt)
	Controls.step()
	Hud.step()
end)

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
