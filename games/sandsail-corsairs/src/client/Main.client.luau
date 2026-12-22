--!strict
-- Client entry point: connects remotes, builds UI & FX, maps keyboard/gamepad/touch inputs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = Remotes:WaitForChild("Intent", 10) :: RemoteEvent
local State = Remotes:WaitForChild("State", 10) :: RemoteEvent
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local Announce = Remotes:WaitForChild("Announce", 10) :: RemoteEvent
local Zip = Remotes:WaitForChild("Zip", 10) :: RemoteEvent
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local TesterUi = require(script.Parent.TesterUi)
local Scene = require(script.Parent.Look.Scene)

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "SandsailHud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui", 10)

local toggleTester = TesterUi.create(gui, TesterRemote)

local touchSteer = { throttle = 0, steer = 0, active = false }
local inVoyage = false

local function send(action: string, payload: any?)
	Intent:FireServer(action, payload)
end

Hud.create(gui, {
	send = send,
	setSteer = function(th: number, st: number)
		touchSteer.throttle = th
		touchSteer.steer = st
		touchSteer.active = (th ~= 0 or st ~= 0)
		if touchSteer.active then
			send("steer", { throttle = th, steer = st })
		end
	end,
	toggleTester = toggleTester,
})

Fx.start()
task.spawn(Scene.start)

State.OnClientEvent:Connect(function(payload: any)
	if typeof(payload) == "table" then
		inVoyage = payload.voyage ~= nil
		Hud.setState(payload)
	end
end)

FxRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "toast" and typeof(data) == "table" then
		Hud.toast(tostring(data.text or ""), data.tone)
	elseif kind == "panel" and typeof(data) == "table" and typeof(data.name) == "string" then
		Hud.openPanel(data.name)
	elseif kind == "haul" and typeof(data) == "table" then
		Hud.showHaul(data)
	elseif kind == "levelup" and typeof(data) == "table" then
		local msg = string.format("RENOWN %d!", tonumber(data.level) or 2)
		if data.unlock then
			msg ..= " Unlocked: " .. tostring(data.unlock)
		end
		Hud.announce(msg, "gold")
	else
		Fx.handle(kind, data)
	end
end)

Announce.OnClientEvent:Connect(function(data: any)
	if typeof(data) == "table" and typeof(data.text) == "string" then
		Hud.announce(data.text, data.tone)
	end
end)

Zip.OnClientEvent:Connect(function(data: any)
	Fx.zipToShip(data)
end)

-- Keyboard & Gamepad shortcuts
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if input.KeyCode == Enum.KeyCode.F2 and RunService:IsStudio() then
		toggleTester()
		return
	end
	if input.KeyCode == Enum.KeyCode.Escape then
		Hud.closePanel()
		return
	end
	if processed then
		return
	end
	local kc = input.KeyCode
	if kc == Enum.KeyCode.F or kc == Enum.KeyCode.ButtonR2 then
		send("fire", {})
	elseif
		kc == Enum.KeyCode.Q
		or kc == Enum.KeyCode.ButtonX
		or (input.UserInputType == Enum.UserInputType.MouseButton1 and inVoyage)
	then
		send("strike", nil)
	elseif kc == Enum.KeyCode.G then
		send("grapple", nil)
	elseif kc == Enum.KeyCode.B then
		send("breach", nil)
	elseif kc == Enum.KeyCode.H then
		send("autopilot", nil)
	elseif kc == Enum.KeyCode.C then
		send("emote", nil)
	end
end)

-- Continuous helm steering feed when holding touch pad or arrow keys
local steerAccum = 0
RunService.Heartbeat:Connect(function(dt: number)
	if not inVoyage then
		return
	end
	steerAccum += dt
	if steerAccum < 0.1 then
		return
	end
	steerAccum = 0
	if touchSteer.active then
		send("steer", { throttle = touchSteer.throttle, steer = touchSteer.steer })
		return
	end
	local th = 0
	local st = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.Up) then
		th = 1
	elseif UserInputService:IsKeyDown(Enum.KeyCode.Down) then
		th = -0.4
	end
	-- Right-handed XZ plane: heading+ turns left (+Z -> +X), heading- turns right
	if UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		st = 1
	elseif UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		st = -1
	end
	if th ~= 0 or st ~= 0 then
		send("steer", { throttle = th, steer = st })
	end
end)

print(string.format("[%s] client ready %s", Config.Title, Config.Build))
