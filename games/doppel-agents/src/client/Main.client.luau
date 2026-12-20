--!strict
-- Client entry point: binds remotes, keyboard/gamepad/touch input, idle loiter autopilot,
-- procedural limb animation, lighting/pings and the mobile-first HUD.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
if not Shared then
	error("[Doppel Agents] Shared folder missing")
end
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Animator = require(script.Parent.Animator)
local Effects = require(script.Parent.Effects)
local Hud = require(script.Parent.Hud)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui", 10) :: PlayerGui

local remoteAction = Remotes.get(ReplicatedStorage, "Action")
local remoteSprint = Remotes.get(ReplicatedStorage, "Sprint")
local remoteAutopilot = Remotes.get(ReplicatedStorage, "Autopilot")
local remoteGadget = Remotes.get(ReplicatedStorage, "Gadget")
local remoteFireLoud = Remotes.get(ReplicatedStorage, "FireLoud")
local remoteMeta = Remotes.get(ReplicatedStorage, "Meta")
local remoteTrade = Remotes.get(ReplicatedStorage, "Trade")
local remoteTester = Remotes.get(ReplicatedStorage, "Tester")

local remoteState = Remotes.get(ReplicatedStorage, "State")
local remoteEvent = Remotes.get(ReplicatedStorage, "Event")
local remoteProfile = Remotes.get(ReplicatedStorage, "Profile")
local remoteTradeState = Remotes.get(ReplicatedStorage, "TradeState")
local remotePing = Remotes.get(ReplicatedStorage, "Ping")
local remoteResults = Remotes.get(ReplicatedStorage, "Results")

local hud = Hud.create(playerGui, {
	onAction = function()
		remoteAction:FireServer()
	end,
	onSprintToggle = function(active: boolean)
		remoteSprint:FireServer(active)
	end,
	onGadget = function(gadgetId: string)
		remoteGadget:FireServer(gadgetId)
	end,
	onLoud = function()
		remoteFireLoud:FireServer()
	end,
	onMeta = function(payload)
		remoteMeta:FireServer(payload)
	end,
	onTrade = function(payload)
		remoteTrade:FireServer(payload)
	end,
	onTester = function(payload)
		remoteTester:FireServer(payload)
	end,
})

local lastInputAt = os.clock()
local autopilotOn = false
local activeMapId = "glasshouse"
local galaActive = false
local blackoutActive = false
local sprinting = false

local function markInput()
	lastInputAt = os.clock()
	if autopilotOn then
		autopilotOn = false
		remoteAutopilot:FireServer(false)
	end
end

remoteState.OnClientEvent:Connect(function(state)
	if type(state) ~= "table" then
		return
	end
	activeMapId = state.mapId or activeMapId
	galaActive = state.gala == true
	blackoutActive = state.blackout == true
	Effects.stepLighting(activeMapId, galaActive, blackoutActive)
	hud.updateState(state)
end)

remoteEvent.OnClientEvent:Connect(function(event)
	if type(event) == "table" and type(event.text) == "string" then
		hud.showToast(event.text, event.color)
	end
end)

remoteProfile.OnClientEvent:Connect(function(profile)
	if type(profile) == "table" then
		hud.updateProfile(profile)
	end
end)

remoteTradeState.OnClientEvent:Connect(function(tradeState)
	if type(tradeState) == "table" then
		hud.updateTrade(tradeState)
	end
end)

remotePing.OnClientEvent:Connect(function(payload)
	Effects.showPing(payload)
end)

remoteResults.OnClientEvent:Connect(function(results)
	if type(results) == "table" then
		hud.showResults(results)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	markInput()
	local code = input.KeyCode
	if code == Enum.KeyCode.E or code == Enum.KeyCode.ButtonX then
		remoteAction:FireServer()
	elseif code == Enum.KeyCode.LeftShift or code == Enum.KeyCode.ButtonL3 then
		sprinting = true
		remoteSprint:FireServer(true)
	elseif code == Enum.KeyCode.One then
		remoteGadget:FireServer("tranq")
	elseif code == Enum.KeyCode.Two then
		remoteGadget:FireServer("decoy")
	elseif code == Enum.KeyCode.Three then
		remoteGadget:FireServer("tripwire")
	elseif code == Enum.KeyCode.Four then
		remoteGadget:FireServer("emp")
	elseif code == Enum.KeyCode.F or code == Enum.KeyCode.ButtonR2 then
		remoteFireLoud:FireServer()
	elseif code == Enum.KeyCode.Tab or code == Enum.KeyCode.B then
		hud.toggleDrawer()
	elseif code == Enum.KeyCode.F2 then
		hud.toggleTester()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		sprinting = false
		remoteSprint:FireServer(false)
	end
end)

local crowdFolder = workspace:FindFirstChild("Crowd") :: Folder?
RunService.RenderStepped:Connect(function(dt)
	if not crowdFolder then
		local found = workspace:FindFirstChild("Crowd")
		if found and found:IsA("Folder") then
			crowdFolder = found
		end
	end

	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid and humanoid.MoveDirection.Magnitude > 0.05 then
		markInput()
	elseif not autopilotOn and not sprinting and (os.clock() - lastInputAt) >= Config.Movement.IdleBeforeAutopilot then
		autopilotOn = true
		remoteAutopilot:FireServer(true)
	end

	Animator.step(math.min(dt, 0.1), crowdFolder, Players:GetPlayers())
	Effects.stepPings()
	hud.step()
end)

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
