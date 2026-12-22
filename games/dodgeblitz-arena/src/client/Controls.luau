--!strict
-- Turns input into intents. Hold to charge, let go to throw; everything is felt at once and checked by the server.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Action = Remotes:WaitForChild("Action", 10) :: RemoteEvent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Fx = require(Client:WaitForChild("Fx", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any

local CHARGE_SECONDS = 0.55
local FOV = 74

local Controls = {
	charge = 0, -- 0..1
	charging = false,
	lob = false,
	perk = "",
	dashReadyAt = 0,
	dashLength = Config.Fighter.DashCooldown,
	firstInput = nil :: number?,
	onEmpty = function() end, -- pressed throw with nothing in hand
	onAct = function(_what: string) end,
}

local player = Players.LocalPlayer
local held = false -- the throw button is down
local chargeFrom = 0
local fullPlayed = false
local lastCatch, lastThrow = 0, 0

local function me(): (Model?, BasePart?, Humanoid?)
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return c, if r and r:IsA("BasePart") then r else nil, h
end

local function holding(c: Model?): string
	return if c then tostring(c:GetAttribute("Holding") or "") else ""
end

-- True when the player is on court, on their feet and not in a menu.
function Controls.live(): boolean
	local c = player.Character
	return Cam.owner == "play" and c ~= nil and c:GetAttribute("InMatch") == true and c:GetAttribute("KO") ~= true
end

local function did(what: string)
	if not Controls.firstInput then
		Controls.firstInput = os.clock()
	end
	Controls.onAct(what)
end

local function startCharge()
	Controls.charging = true
	chargeFrom = os.clock()
	fullPlayed = false
	Athlete.charging = true
	Sound.play("charge")
end

local function stopCharge()
	Controls.charging = false
	Controls.charge = 0
	Athlete.charging = false
	Athlete.charge = 0
	Motion.setFov(FOV, 0.12)
end

function Controls.press()
	if not Controls.live() then
		return
	end
	held = true
	local c = player.Character
	if holding(c) == "" then
		Sound.play("uiNo", { vol = 0.5 })
		Controls.onEmpty()
	elseif not Controls.charging then
		startCharge()
	end
end

function Controls.release()
	held = false
	if not Controls.charging then
		return
	end
	local charge = Controls.charge
	stopCharge()
	local c, root = me()
	if not Controls.live() or not c or not root or holding(c) == "" then
		return
	end
	if os.clock() - lastThrow < Config.Fighter.ThrowCooldown then
		return
	end
	lastThrow = os.clock()
	local look = Cam.look()
	-- sidestepping while you let go of a strong throw bends it
	local vel = root.AssemblyLinearVelocity
	local side = Vector3.new(vel.X, 0, vel.Z):Dot(CFrame.lookAlong(Vector3.zero, look).RightVector)
	local style = if Controls.lob
		then "lob"
		elseif charge > 0.6 and side > 9 then "curveR"
		elseif charge > 0.6 and side < -9 then "curveL"
		else "straight"
	Fx.throwing(Fx.targetId)
	Fx.predictThrow(charge, c:GetAttribute("Heated") == true)
	Action:FireServer("throw", { dir = look, targetId = Fx.targetId, style = style, charge = charge })
	did("throw")
end

function Controls.catch()
	local now = os.clock()
	if not Controls.live() or now - lastCatch < 0.18 then
		return
	end
	lastCatch = now
	if Controls.charging then
		stopCharge()
	end
	Fx.predictCatch()
	Action:FireServer("catch", { at = workspace:GetServerTimeNow() })
	did("catch")
end

function Controls.dash()
	local now = os.clock()
	local c, root, hum = me()
	if not Controls.live() or not c or not root or not hum or c:GetAttribute("Carried") then
		return
	end
	if now < Controls.dashReadyAt then
		return
	end
	local length = Config.Fighter.DashCooldown * (if Controls.perk == "sprinter" then 0.65 else 1)
	Controls.dashLength = length
	Controls.dashReadyAt = now + length
	local dir = if hum.MoveDirection.Magnitude > 0.1 then hum.MoveDirection.Unit else Cam.look()
	root.AssemblyLinearVelocity = dir * (Config.Fighter.DashDistance / Config.Fighter.DashSeconds)
		+ Vector3.new(0, 8, 0)
	Athlete.act(Fx.me, "dash")
	Sound.play("dash")
	Motion.kickFov(7)
	Action:FireServer("dash", { dir = dir })
	did("dash")
end

function Controls.pass()
	local c = player.Character
	if not Controls.live() then
		return
	end
	if holding(c) == "" then
		Controls.onEmpty()
		return
	end
	stopCharge()
	Fx.predictThrow(0, false)
	Action:FireServer("throw", { pass = true, dir = Cam.look() })
	did("pass")
end

function Controls.fake()
	if Controls.live() and holding(player.Character) ~= "" then
		stopCharge()
		Action:FireServer("fake", { targetId = Fx.targetId })
		did("fake")
	end
end

function Controls.curl()
	if Controls.live() then
		stopCharge()
		Action:FireServer("curl", {})
		did("curl")
	end
end

function Controls.toggleLob()
	if Controls.live() then
		Controls.lob = not Controls.lob
		Sound.play("tick")
		did("lob")
	end
end

local BINDS: { [any]: string } = {
	[Enum.UserInputType.MouseButton1] = "throw",
	[Enum.KeyCode.ButtonR2] = "throw",
	[Enum.UserInputType.MouseButton2] = "catch",
	[Enum.KeyCode.F] = "catch",
	[Enum.KeyCode.ButtonL2] = "catch",
	[Enum.KeyCode.LeftShift] = "dash",
	[Enum.KeyCode.ButtonB] = "dash",
	[Enum.KeyCode.C] = "curl",
	[Enum.KeyCode.ButtonY] = "curl",
	[Enum.KeyCode.R] = "fake",
	[Enum.KeyCode.ButtonX] = "fake",
	[Enum.KeyCode.G] = "pass",
	[Enum.KeyCode.ButtonR1] = "pass",
	[Enum.KeyCode.Q] = "lob",
	[Enum.KeyCode.ButtonL1] = "lob",
}

function Controls.run(what: string)
	if what == "throw" then
		Controls.press()
	elseif what == "catch" then
		Controls.catch()
	elseif what == "dash" then
		Controls.dash()
	elseif what == "curl" then
		Controls.curl()
	elseif what == "fake" then
		Controls.fake()
	elseif what == "pass" then
		Controls.pass()
	elseif what == "lob" then
		Controls.toggleLob()
	end
end

local function bound(input: InputObject): string?
	return BINDS[input.UserInputType] or BINDS[input.KeyCode]
end

function Controls.init()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or GuiService.MenuIsOpen then
			return
		end
		local what = bound(input)
		if what then
			Controls.run(what)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if bound(input) == "throw" then
			Controls.release()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		held = false
		if Controls.charging then
			stopCharge()
		end
	end)
end

function Controls.step()
	local c = player.Character
	if Controls.charging then
		if holding(c) == "" or not Controls.live() then
			stopCharge()
			return
		end
		local k = math.clamp((os.clock() - chargeFrom) / CHARGE_SECONDS, 0, 1)
		Controls.charge = k
		Athlete.charge = k
		Motion.setFov(FOV - 9 * k * k)
		if k >= 1 and not fullPlayed then
			fullPlayed = true
			Sound.play("charged")
			Motion.shake(0.08)
		end
	elseif held and holding(c) ~= "" and Controls.live() then
		-- picked a ball up with the button already down
		startCharge()
	end
end

return Controls
