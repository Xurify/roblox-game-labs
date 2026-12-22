--!strict
-- Cloudwright client entry point.
-- Wires ship-local dead reckoning & kinematic carry, FX, mobile-first HUD,
-- unified touch/keyboard/gamepad input, and the Studio-only Tester Panel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local StateRemote = Remotes:WaitForChild("State", 10) :: RemoteEvent
local MarketRemote = Remotes:WaitForChild("Market", 10) :: RemoteEvent
local AnnounceRemote = Remotes:WaitForChild("Announce", 10) :: RemoteEvent

local ChaseCam = require(script.Parent.ChaseCam)
local Beasts = require(script.Parent.Beasts)
local Env = require(script.Parent.Env)
local Fleet = require(script.Parent.Fleet)
local Things = require(script.Parent.Things)
local Screen = require(script.Parent.Kit.Screen)
local Sounds = require(script.Parent.Sounds)
local ShipCarry = require(script.Parent.ShipCarry)
local Fx = require(script.Parent.Fx)
local Input = require(script.Parent.Input)
local Hud = require(script.Parent.Hud)
local TesterPanel = require(script.Parent.TesterPanel)

Input.onToggleHangar = function()
	Hud.toggleTab("hangar")
end
Input.onToggleBazaar = function()
	Hud.toggleTab("bazaar")
end

Screen.hideCore()
Screen.closeChat()
-- Roblox prints a chat-command hint over the sky at join; keep the window away until it has expired.
task.spawn(function()
	local window = TextChatService:WaitForChild("ChatWindowConfiguration", 10)
	if window and window:IsA("ChatWindowConfiguration") then
		window.Enabled = false
		task.wait(25)
		window.Enabled = true
		Screen.closeChat()
	end
end)
ShipCarry.start()
Sounds.start()
Fx.start()
Fleet.start()
Things.start()
Beasts.start()
ChaseCam.start()
task.spawn(Env.build, function() end)
Hud.start()
Input.start()
TesterPanel.start()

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
