--!strict
-- Looking, walking and the one button. Roblox's own controls move you, so touch and gamepad work the way players know.
--   Hands.free(on)      you may walk and look, or not. Hands.isFree()
--   Hands.onUse         set once: E, X, or the thumb button
--   Hands.speed         look speed, 1 = Roblox's own
--   Hands.face(eye, to) looks from one place to another, in first person again
--   Hands.step(dt, walked)   once per frame before the picture: look speed, arrow keys, the head's small movement
--   Hands.peek(cframe or nil)  your eyes are there and turn only a little (in a wardrobe)
--   Hands.body(on)      your own body with everything you wear: seen, or not (you look out of its head)
--   Hands.root(), Hands.humanoid()
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Hands = {}
Hands.speed = 1
Hands.onUse = function() end
Hands.FOV = 66

local player = Players.LocalPlayer
local controls: any = nil
local free = false
task.spawn(function()
	local scripts = player:WaitForChild("PlayerScripts", 20)
	local module = scripts and scripts:WaitForChild("PlayerModule", 20)
	if module then
		local ok, c = pcall(function()
			return (require :: any)(module):GetControls()
		end)
		if ok then
			controls = c
			if not free then
				controls:Disable()
			end
		end
	end
end)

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

ContextActionService:BindAction("Use", function(_, state)
	if state == Enum.UserInputState.Begin and free then
		Hands.onUse()
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonA)

function Hands.root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function Hands.humanoid(): Humanoid?
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

-- Roblox hides your body in first person, but not what we hang on it, and forgets to show it when the camera leaves.
function Hands.body(on: boolean)
	local c = player.Character
	if c then
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = if on then 0 else 1
			end
		end
	end
end

local last: CFrame? = nil -- where the head pointed after the last frame
function Hands.face(eye: Vector3, to: Vector3)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = Hands.FOV
	local hum = Hands.humanoid()
	if hum then
		cam.CameraSubject = hum
	end
	cam.CFrame = CFrame.lookAt(eye, to)
	last = nil
end

-- In a wardrobe: your eyes are at `eye`, and your head turns only a little.
local peek: CFrame? = nil
function Hands.peek(eye: CFrame?)
	if peek ~= eye then
		peek = eye
		local cam = workspace.CurrentCamera
		if eye then
			cam.CFrame = eye
		end
		last = nil
	end
end
local PEEK_YAW, PEEK_PITCH = math.rad(26), math.rad(9)

local LEFT, RIGHT = { Enum.KeyCode.Left, Enum.KeyCode.KeypadFour }, { Enum.KeyCode.Right, Enum.KeyCode.KeypadSix }
local function held(keys: { Enum.KeyCode }): boolean
	for _, k in keys do
		if UserInputService:IsKeyDown(k) then
			return true
		end
	end
	return false
end

local turning = 0
local bob, sway = 0, 0
function Hands.step(dt: number, walked: number)
	local cam = workspace.CurrentCamera
	local hum = Hands.humanoid()
	if not free or not hum or cam.CameraType ~= Enum.CameraType.Custom then
		last = nil
		return
	end
	-- arrow keys turn your head, for people without a mouse at hand
	local want = (if held(LEFT) then 1 else 0) - (if held(RIGHT) then 1 else 0)
	turning += (want * 2.4 - turning) * math.min(1, dt * 14)
	local at = cam.CFrame
	local pitch, yaw = at:ToOrientation()
	local was = last
	if was and Hands.speed ~= 1 then
		-- mouse, thumb and stick alike: a little more or less of what the camera just turned
		local p0, y0 = was:ToOrientation()
		local dy = (yaw - y0 + math.pi) % (2 * math.pi) - math.pi
		if math.abs(dy) < 1.2 then
			yaw = y0 + dy * Hands.speed
			pitch = math.clamp(p0 + (pitch - p0) * Hands.speed, -1.35, 1.35)
		end
	end
	yaw += turning * dt
	local hole = peek
	if hole then
		local _, middle = hole:ToOrientation()
		local off = (yaw - middle + math.pi) % (2 * math.pi) - math.pi
		off = math.clamp(off, -PEEK_YAW, PEEK_YAW)
		pitch = math.clamp(pitch, -PEEK_PITCH, PEEK_PITCH)
		local air = if GuiService.ReducedMotionEnabled then 0 else math.sin(os.clock() * 2.1) * 0.025
		-- the head goes with the look, so that the gaps stay in front of your eyes
		local eye = hole * CFrame.new(-math.sin(off) * 0.35, air, 0)
		local seen = CFrame.new(eye.Position) * CFrame.fromOrientation(pitch, middle + off, 0)
		cam.CFrame = seen
		cam.FieldOfView = Hands.FOV
		last = seen
		return
	end
	local new = CFrame.new(at.Position) * CFrame.fromOrientation(pitch, yaw, 0)
	cam.CFrame = new
	last = new
	-- a head that moves a little with every step
	local go = math.clamp(walked / math.max(dt, 1e-3) / 12, 0, 1.2)
	bob += walked / 3.4 * math.pi
	sway += (go - sway) * math.min(1, dt * 8)
	local k = if GuiService.ReducedMotionEnabled then 0 else sway
	hum.CameraOffset = Vector3.new(math.cos(bob) * 0.05 * k, math.abs(math.sin(bob)) * 0.14 * k - 0.07 * k, 0)
	cam.FieldOfView = Hands.FOV
end

return Hands
