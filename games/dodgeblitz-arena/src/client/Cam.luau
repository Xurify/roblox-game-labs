--!strict
-- The match camera: over the shoulder, locked to the mouse, leaning towards the ball that is coming at you.
-- In the clubhouse the normal Roblox camera takes over.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any

local Cam = {
	owner = "title", -- "title" | "menu" | "play": who drives the camera
	yaw = 0,
	pitch = -0.15,
	active = false, -- true while the match camera runs
	aimPoint = nil :: Vector3?, -- soft lock target
	ballPoint = nil :: Vector3?, -- incoming ball
	sensitivity = 1,
}

local player = Players.LocalPlayer
local focus = Vector3.zero
local fresh = true
local freezeUntil = 0
local freezeCF: CFrame? = nil
local idle = 0
local lean = Vector2.zero
local distance = 10
local dragId: InputObject? = nil
local dragLast = Vector3.zero
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

-- Holds the picture for an instant so a hit lands.
function Cam.freeze(seconds: number)
	freezeUntil = math.max(freezeUntil, os.clock() + seconds)
end

function Cam.face(dir: Vector3)
	Cam.yaw = math.atan2(-dir.X, -dir.Z)
	Cam.pitch = -0.15
	fresh = true
end

function Cam.look(): Vector3
	return CFrame.Angles(0, Cam.yaw, 0).LookVector
end

local function turn(dx: number, dy: number)
	Cam.yaw -= dx
	Cam.pitch = math.clamp(Cam.pitch - dy, -0.62, 0.42)
	if math.abs(dx) + math.abs(dy) > 0.0004 then
		idle = 0
	end
end

local function angle(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

local wasActive = false
local lens = 52
local cachedChar: Model? = nil
local cachedRoot: BasePart? = nil
local cachedHum: Humanoid? = nil
local athletesFolder: Instance? = nil
local filterList: { Instance } = {}

function Cam.step(dt: number)
	local camera = workspace.CurrentCamera
	local char = player.Character
	if char ~= cachedChar then
		cachedChar = char
		cachedRoot = nil
		cachedHum = nil
	end
	if char then
		if not cachedRoot or cachedRoot.Parent ~= char then
			cachedRoot = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		end
		if not cachedHum or cachedHum.Parent ~= char then
			cachedHum = char:FindFirstChildOfClass("Humanoid")
		end
	end
	local root = cachedRoot
	local hum = cachedHum
	local inMatch = char ~= nil and char:GetAttribute("InMatch") == true
	Cam.active = Cam.owner == "play" and inMatch and root ~= nil
	if hum and hum.AutoRotate ~= not inMatch then
		hum.AutoRotate = not inMatch
	end
	if Cam.owner ~= "play" then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = true
		end
		wasActive = false
		return
	end
	if not Cam.active or not root then
		if wasActive or camera.CameraType == Enum.CameraType.Scriptable then
			wasActive = false
			fresh = true
			camera.CameraType = Enum.CameraType.Custom
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
			Motion.setFov(70, 0.3)
			if root then
				-- open the clubhouse looking across the deck at the gate and the court
				camera.CFrame =
					CFrame.lookAt(root.Position + Vector3.new(0, 6, -14), root.Position + Vector3.new(0, 3, 12))
			end
		end
		return
	end
	if not wasActive then
		wasActive = true
		camera.CameraType = Enum.CameraType.Scriptable
		lens = camera.FieldOfView
		local toCentre = Vector3.new(-root.Position.X, 0, 0)
		if workspace:GetAttribute("Skyway") then
			toCentre = root.CFrame.LookVector
		end
		if toCentre.Magnitude > 1 then
			Cam.face(root.CFrame.LookVector)
		end
	end
	local mouse = UserInputService.MouseEnabled and not UserInputService.TouchEnabled
	if mouse and not GuiService.MenuIsOpen then
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
		if UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = false
		end
		local d = UserInputService:GetMouseDelta()
		turn(d.X * 0.0042 * Cam.sensitivity, d.Y * 0.0036 * Cam.sensitivity)
	end
	if UserInputService.GamepadEnabled then
		for _, s in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if s.KeyCode == Enum.KeyCode.Thumbstick2 then
				local p = s.Position
				if p.Magnitude > 0.16 then
					turn(p.X * math.abs(p.X) * 3.4 * dt, -p.Y * math.abs(p.Y) * 2.2 * dt)
				end
			end
		end
	end

	-- drift back to the rival you are locked on when the stick or mouse is quiet
	idle += dt
	local aim = Cam.aimPoint
	if aim and idle > (if mouse then 0.5 else 0.12) then
		local d = aim - root.Position
		local want = math.atan2(-d.X, -d.Z)
		local strength = if mouse then 1.5 else 3.4
		Cam.yaw += angle(Cam.yaw, want) * math.min(dt * strength, 1)
		Cam.pitch += (-0.15 - Cam.pitch) * math.min(dt * strength * 0.6, 1)
	end

	-- lean a few degrees towards an incoming ball
	local wantLean = Vector2.zero
	local ball = Cam.ballPoint
	if ball then
		local d = ball - root.Position
		if d.Magnitude > 6 then
			local off = angle(Cam.yaw, math.atan2(-d.X, -d.Z))
			wantLean = Vector2.new(math.clamp(off * 0.3, -0.24, 0.24), math.clamp(d.Y * 0.006, -0.04, 0.09))
		end
	end
	lean = lean:Lerp(wantLean, math.min(dt * 6, 1))

	local vel = root.AssemblyLinearVelocity
	local goal = root.Position + Vector3.new(vel.X, 0, vel.Z) * 0.045
	if fresh or (goal - focus).Magnitude > 30 then
		focus = goal
		fresh = false
	else
		focus = focus:Lerp(goal, 1 - math.exp(-dt * 16))
	end

	-- a longer lens from the back of the court, so a far rival still reads as a person
	local far = if aim then (aim - root.Position).Magnitude else 40
	local wantLens = math.clamp(52 - (far - 44) * 0.26, 39, 52)
	lens += (wantLens - lens) * math.min(dt * 3, 1)
	Motion.setFov(lens)

	local ko = char ~= nil and char:GetAttribute("KO") == true
	local rot = CFrame.Angles(0, Cam.yaw + lean.X, 0) * CFrame.Angles(Cam.pitch + lean.Y, 0, 0)
	local pivot = CFrame.new(focus + Vector3.new(0, if ko then 4 else 2.5, 0)) * rot
	local wantDistance = (if ko then 19 else 13.6) * (1 + (52 - math.min(lens, 52)) * 0.014)
	local open = wantDistance
	if not athletesFolder or not athletesFolder.Parent then
		athletesFolder = workspace:FindFirstChild("Athletes")
	end
	if filterList[1] ~= char or filterList[2] ~= athletesFolder then
		filterList[1] = char :: Instance
		filterList[2] = athletesFolder :: Instance
		params.FilterDescendantsInstances = filterList
	end
	local eye = (pivot * CFrame.new(3.3, 1.5, wantDistance)).Position
	local from = pivot.Position
	local hit = workspace:Raycast(from, eye - from, params)
	if hit and not hit.Instance:FindFirstAncestorOfClass("Model") then
		wantDistance = math.max((hit.Position - from).Magnitude - 0.8, 3.5)
	end
	distance += (wantDistance - distance) * math.min(dt * (if wantDistance < distance then 18 else 5), 1)
	-- backed against the fence: rise and look down instead of filling the frame with a head
	local squeeze = math.clamp((open - distance) / open, 0, 1)
	local cf = pivot * CFrame.new(3.3, 1.5 + squeeze * 7, distance) * CFrame.Angles(-squeeze * 0.42, 0, 0)

	if os.clock() < freezeUntil then
		freezeCF = freezeCF or cf
		camera.CFrame = freezeCF :: CFrame
	else
		freezeCF = nil
		camera.CFrame = cf
	end
	camera.Focus = CFrame.new(focus)

	if not ko and char and char:GetAttribute("Carried") ~= true and char:GetAttribute("Curled") ~= true then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, Cam.yaw, 0)
	end
end

function Cam.init()
	RunService:BindToRenderStep("MatchCamera", Enum.RenderPriority.Camera.Value + 2, Cam.step)
	-- one finger drags the view; buttons and the thumbstick are "processed" and never get here
	UserInputService.TouchStarted:Connect(function(input, processed)
		local w = workspace.CurrentCamera.ViewportSize.X
		if not processed and not dragId and input.Position.X > w * 0.4 then
			dragId, dragLast = input, input.Position
		end
	end)
	UserInputService.TouchMoved:Connect(function(input)
		if input == dragId and Cam.active then
			local d = input.Position - dragLast
			dragLast = input.Position
			turn(d.X * 0.0075, d.Y * 0.005)
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == dragId then
			dragId = nil
		end
	end)
end

return Cam
