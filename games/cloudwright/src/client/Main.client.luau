--!strict
-- Cloudwright client entry point.
-- Wires ship-local dead reckoning & kinematic carry, FX, mobile-first HUD,
-- unified touch/keyboard/gamepad input, and the Studio-only Tester Panel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local StateRemote = Remotes:WaitForChild("State", 10) :: RemoteEvent
local MarketRemote = Remotes:WaitForChild("Market", 10) :: RemoteEvent
local AnnounceRemote = Remotes:WaitForChild("Announce", 10) :: RemoteEvent

local ChaseCam = require(script.Parent.ChaseCam)
local Beasts = require(script.Parent.Beasts)
local Shoals = require(script.Parent.Shoals)
local Fleet = require(script.Parent.Fleet)
local Things = require(script.Parent.Things)
local Lanterns = require(script.Parent.Lanterns)
local Screen = require(script.Parent.Kit.Screen)
local Sounds = require(script.Parent.Sounds)
local ShipCarry = require(script.Parent.ShipCarry)
local Fx = require(script.Parent.Fx)
local Input = require(script.Parent.Input)
local Hud = require(script.Parent.Hud)
local Guide = require(script.Parent.Guide)
local Leap = require(script.Parent.Leap)
local Swing = require(script.Parent.Swing)
local TesterPanel = require(script.Parent.TesterPanel)
local Title = require(script.Parent.Title)

Input.onToggleHangar = function()
	Hud.toggleDesk()
end
Input.onToggleBazaar = function()
	Hud.toggleTab("bazaar")
end
Input.onClose = function()
	Hud.close()
end

Screen.hideCore()
Screen.closeChat()
ShipCarry.start()
Sounds.start()
Fx.start()
Fleet.start()
Things.start()
Lanterns.start()
Beasts.start()
Shoals.start()
ChaseCam.start()
Hud.start()
Fx.onLeap = Leap.play
Input.start()
Swing.start()
Guide.start()
TesterPanel.start()
task.spawn(Title.play)

StateRemote.OnClientEvent:Connect(function(state: any)
	if type(state) ~= "table" then
		return
	end
	if type(state.shipId) == "string" then
		ShipCarry.setOwnShipId(state.shipId)
	end
	Fx.setSurge(state.surgeActive == true)
	Hud.updateState(state)
	Input.updateState(state)
	Swing.update(state)
	Guide.update(state)
end)

MarketRemote.OnClientEvent:Connect(function(market: any)
	if type(market) == "table" then
		Hud.updateMarket(market)
	end
end)

AnnounceRemote.OnClientEvent:Connect(function(payload: any)
	if type(payload) == "table" and type(payload.text) == "string" then
		local color = if typeof(payload.color) == "Color3" then payload.color else nil
		Hud.announce(payload.text, color)
	end
end)

print(string.format("[%s] client ready %s", Config.Title, Config.Build))
