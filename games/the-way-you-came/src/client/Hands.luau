--!strict
-- Looking, walking, running, using. Roblox's own controls move you, so touch and gamepad work the way players know.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)

local Hands = {}
Hands.running = false
Hands.onUse = function() end

local player = Players.LocalPlayer
local controls: any = nil
task.spawn(function()
	local scripts = player:WaitForChild("PlayerScripts", 20)
	local module = scripts and scripts:WaitForChild("PlayerModule", 20)
	if module then
		local ok, c = pcall(function()
			return (require :: any)(module):GetControls()
		end)
		if ok then
			controls = c
		end
	end
end)

local free = false
function Hands.free(on: boolean)
	free = on
	if controls then
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end
	UserInputService.MouseIconEnabled = not on
end
function Hands.isFree(): boolean
	return free
end

local function use(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	if state == Enum.UserInputState.Begin and free then
		Hands.onUse()
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end
local function run(_: string, state: Enum.UserInputState): Enum.ContextActionResult
	Hands.running = state == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Pass
end
ContextActionService:BindAction("Use", use, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonA)
ContextActionService:BindAction(
	"Run",
	run,
	false,
	Enum.KeyCode.LeftShift,
	Enum.KeyCode.RightShift,
	Enum.KeyCode.ButtonL3,
	Enum.KeyCode.ButtonL2
)

function Hands.root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function Hands.humanoid(): Humanoid?
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

-- Arrow keys turn your head, for people without a mouse at hand.
local turning = 0
local LEFT, RIGHT = { Enum.KeyCode.Left, Enum.KeyCode.KeypadFour }, { Enum.KeyCode.Right, Enum.KeyCode.KeypadSix }
local function held(keys: { Enum.KeyCode }): boolean
	for _, k in keys do
		if UserInputService:IsKeyDown(k) then
			return true
		end
	end
	return false
end
RunService:BindToRenderStep("Head", Enum.RenderPriority.Camera.Value - 1, function(dt)
	local want = (if held(LEFT) then 1 else 0) - (if held(RIGHT) then 1 else 0)
	turning += (want * 2.4 - turning) * math.min(1, dt * 14)
	if free and math.abs(turning) > 0.01 then
		local cam = workspace.CurrentCamera
		cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.Angles(0, turning * dt, 0) * cam.CFrame.Rotation
	end
end)

local bob, sway = 0, 0
-- Walking pace, and a head that moves a little with every step. walked: studs since the last frame.
function Hands.step(dt: number, walked: number)
	local hum = Hands.humanoid()
	if not hum then
		return
	end
	local want = if Hands.running then Config.Run else Config.Walk
	if hum.WalkSpeed ~= want then
		hum.WalkSpeed = want
	end
	local speed = walked / math.max(dt, 1e-3)
	local go = math.clamp(speed / Config.Walk, 0, 1.5)
	bob += walked / 3.4 * math.pi
	sway += (go - sway) * math.min(1, dt * 8)
	hum.CameraOffset = Vector3.new(math.cos(bob) * 0.05 * sway, math.abs(math.sin(bob)) * 0.14 * sway - 0.07 * sway, 0)
	local cam = workspace.CurrentCamera
	local fov = if Hands.running and speed > 10 then 71 else 66
	if math.abs(cam.FieldOfView - fov) > 0.05 then
		cam.FieldOfView += (fov - cam.FieldOfView) * math.min(1, dt * 5)
	end
end

return Hands
