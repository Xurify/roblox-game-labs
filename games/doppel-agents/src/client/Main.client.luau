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

local Cast = require(script.Parent.Cast)
local Sounds = require(script.Parent.Ui.Sounds)
local Effects = require(script.Parent.Effects)
local Hud = require(script.Parent.Hud)
local Kit = script.Parent.Kit
local Screen = require(Kit.Screen)
local Cut = require(script.Parent.Ui.Cut)
local Tailor = require(script.Parent.Tailor)
local Lens = require(script.Parent.Lens)
local Title = require(script.Parent.Ui.Title)
local Shot = require(script.Parent.Shot)
local World = require(script.Parent.World)
local Doorway = require(script.Parent.World.Doorway)

Screen.hideCore()
Screen.closeChat()
local opened = false
Title.run(function(): number
	local progress = 0.06
	progress += if Tailor.ready then 0.34 else 0
	progress += if World.ready then 0.5 else 0
	progress += if World.ready and Cut.pending <= 0 then 0.1 else 0
	return progress
end, function()
	opened = true
end)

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

-- Build the play HUD before World.start so HUD papers and headline glyphs queue ahead of room textures.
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

task.spawn(World.start)
local worldFolder = workspace:WaitForChild("World", 20)
if worldFolder then
	Lens.install(worldFolder)
end

-- Nobody is walked off before their own first step.
local acted = false
local lastInputAt = os.clock()
task.spawn(function()
	while not opened do
		task.wait()
	end
	Shot.arrive(localPlayer)
	hud.begin()
end)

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
	World.mood(
		if blackoutActive
			then "blackout"
			elseif galaActive then "gala"
			elseif activeMapId == "observatory" then "night"
			else "evening"
	)
	local chase = state.chase
	Lens.hunt(if chase and typeof(chase.guard) == "Instance" and chase.stage ~= "spot" then chase.guard else nil)
	hud.updateState(state)
end)

Sounds.warm()
Cast.onStep = Sounds.step
Cast.onFlip = Sounds.flip

local unmasked: Model? = nil -- the last face shown to the whole party

remoteEvent.OnClientEvent:Connect(function(event)
	if type(event) == "table" and type(event.text) == "string" then
		if event.kind == "ghosted" or event.kind == "masktaken" then
			local crowd: { Model } = {}
			local guard: Model? = if event.kind == "masktaken" then unmasked else nil
			for m in Cast.actors do
				table.insert(crowd, m)
				if event.kind == "masktaken" then
					continue
				elseif m:GetAttribute("Alert") == "fooled" or (not guard and m:GetAttribute("Alert") ~= nil) then
					guard = m
				end
			end
			Effects.tableau(Players.LocalPlayer.Character, crowd, guard)
		end
		hud.showToast(event.text, event.color, event.kind)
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
	-- Whoever moved in the photograph gets a pencil ring instead of the usual glow.
	if type(payload) == "table" and payload.kind == "moved" then
		local model = payload.model
		if typeof(model) == "Instance" and model:IsA("Model") then
			hud.moved(model, if type(payload.duration) == "number" then payload.duration else 3)
		end
		return
	end
	if type(payload) == "table" and payload.kind == "mask" then
		local model = payload.model
		if typeof(model) == "Instance" and model:IsA("Model") then
			unmasked = model
			local glow = model:FindFirstChild("SpyPing")
			if glow then
				glow:Destroy()
			end
			hud.maskOff(model, payload.by == Players.LocalPlayer.UserId)
		end
		return
	end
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
		if hud.confirm() then
			return
		end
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
	elseif code == Enum.KeyCode.Q or code == Enum.KeyCode.ButtonL1 then
		remoteGadget:FireServer("accuse")
	elseif code == Enum.KeyCode.F or code == Enum.KeyCode.ButtonR2 then
		remoteFireLoud:FireServer()
	elseif code == Enum.KeyCode.Escape or code == Enum.KeyCode.ButtonB then
		hud.closeAll()
	elseif code == Enum.KeyCode.Tab or code == Enum.KeyCode.B or code == Enum.KeyCode.ButtonY then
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

RunService.RenderStepped:Connect(function(dt)
	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid and humanoid.MoveDirection.Magnitude > 0.05 then
		acted = true
		markInput()
		Doorway.step(humanoid, dt)
	elseif
		acted
		and not autopilotOn
		and not sprinting
		and (os.clock() - lastInputAt) >= Config.Movement.IdleBeforeAutopilot
	then
		autopilotOn = true
		remoteAutopilot:FireServer(true)
	end

	Cast.step(math.min(dt, 0.1))
	Effects.stepPings()
	Sounds.party(Cast.actors)
	hud.step(dt)
end)

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
