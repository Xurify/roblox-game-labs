--!strict
-- Looking, walking and the one button. Roblox's own controls move you, so touch and gamepad work the way players know.
--   Hands.free(on)      you may walk and look, or not. Hands.isFree()
--   Hands.onUse         set once: E, X, or the thumb button
--   Hands.onDance       set once: Q, or Y on a gamepad
--   Hands.speed         look speed, 1 = Roblox's own
--   Hands.face(eye, to) looks from one place to another, in first person again
--   Hands.step(dt, walked)   once per frame before the picture: look speed, arrow keys, the head's small movement
--   Hands.body(on)      your own body with everything you wear: seen, or not (you look out of its head)
--   Hands.dance()       your own view of a dance: the head sways, both hands go up
--   Hands.root(), Hands.humanoid()
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Dance = require(script.Parent.Dance)
local Doll = require(script.Parent.Doll)

local Hands = {}
Hands.speed = 1
Hands.onUse = function() end
Hands.onDance = function() end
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
-- a key of its own: on Roblox E means "use this"
ContextActionService:BindAction("Dance", function(_, state)
	if state == Enum.UserInputState.Begin and free then
		Hands.onDance()
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)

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

local LEFT, RIGHT = { Enum.KeyCode.Left, Enum.KeyCode.KeypadFour }, { Enum.KeyCode.Right, Enum.KeyCode.KeypadSix }
local function held(keys: { Enum.KeyCode }): boolean
	for _, k in keys do
		if UserInputService:IsKeyDown(k) then
			return true
		end
	end
	return false
end

local danced: { number } = {}
local up: { { hand: BasePart, arm: BasePart, sleeve: BasePart } } = {}
local function sink()
	for _, h in up do
		h.hand:Destroy()
		h.arm:Destroy()
		h.sleeve:Destroy()
	end
	up = {}
end
local function limb(wide: number, color: Color3): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(1.6, wide, wide)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace
	return p
end
function Hands.dance()
	danced = { os.clock() }
	local c = player.Character
	local colors = c and c:FindFirstChildOfClass("BodyColors")
	sink()
	local skin = if colors then colors.RightArmColor3 else Color3.fromRGB(226, 178, 140)
	local shirt = if colors then colors.TorsoColor3 else skin
	for i = 1, 2 do
		local h = Doll.hand(skin)
		if h then
			h.Name = "Hand"
			h.Size *= 0.62
			h.Material = Enum.Material.SmoothPlastic
			h.CastShadow = false
			h.Parent = workspace
			up[i] = { hand = h, arm = limb(0.16, skin), sleeve = limb(0.22, shirt) }
		end
	end
end
-- how far the head leans, how high it hops
local function dancing(cam: Camera): (number, number)
	local t = os.clock()
	local k = Dance.at(danced, t)
	if k == 0 then
		sink()
		return 0, 0
	end
	local low = math.tan(math.rad(cam.FieldOfView / 2)) / math.tan(math.rad(33))
	local wide = low * math.min(1.5, cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)) / 1.5
	local s = math.sin(t * 11)
	for i, h in up do
		local side = if i == 1 then -1 else 1
		local o = (h.hand:GetAttribute("Offset") or Vector3.zero) :: Vector3
		local wrist = cam.CFrame
			* CFrame.new(side * 0.62 * wide, (-0.95 + 0.6 * k + side * s * 0.12) * low, -1.05)
			* CFrame.Angles(1.9, side * 0.2, side * (0.25 + s * 0.3))
		h.hand.CFrame = wrist * CFrame.new(o * 0.62)
		h.arm.CFrame = wrist * CFrame.new(0, 0.72, 0) * CFrame.Angles(0, 0, math.pi / 2)
		h.sleeve.CFrame = wrist * CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end
	if GuiService.ReducedMotionEnabled then
		return 0, 0
	end
	return Dance.own(t, k)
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
	local lean, hop = dancing(cam)
	local new = CFrame.new(at.Position) * CFrame.fromOrientation(pitch, yaw, lean)
	cam.CFrame = new
	last = new
	-- a head that moves a little with every step
	local go = math.clamp(walked / math.max(dt, 1e-3) / 12, 0, 1.2)
	bob += walked / 3.4 * math.pi
	sway += (go - sway) * math.min(1, dt * 8)
	local k = if GuiService.ReducedMotionEnabled then 0 else sway
	hum.CameraOffset = Vector3.new(math.cos(bob) * 0.05 * k, math.abs(math.sin(bob)) * 0.14 * k - 0.07 * k + hop, 0)
	cam.FieldOfView = Hands.FOV
end

return Hands
