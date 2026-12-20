--!strict
-- 3rd-person mech chase camera, garage orbit camera, soft lock-on aim assist
-- and unified PC / Touch / Gamepad controls streaming intents at 20 Hz.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent.UiKit)

local CameraDrive = {}

local localPlayer = Players.LocalPlayer
local driveRemote: UnreliableRemoteEvent? = nil

local mode = "pick"
local mechId: number? = nil
local garageFocus = Vector3.new(0, 6, 150)

local camYaw = 0
local camPitch = -0.32
local camDist = 34
local garageDist = 36
local shakeAmp = 0

local keysDown: { [Enum.KeyCode]: boolean } = {}
local mouseFire = false
local touchFire = false
local gamepadFire = false
local pendingBoost = false

local touchMove = Vector2.zero
local gamepadMove = Vector2.zero
local gamepadLook = Vector2.zero

local orbitDrag = false
local orbitTouch: InputObject? = nil
local lastDragPos = Vector2.zero

local touchControlsRoot: Frame? = nil
local crosshairFrame: Frame? = nil
local hitmarkerFrame: Frame? = nil
local hitmarkerUntil = 0
local hitmarkerBroke = false

local aimRayParams = RaycastParams.new()
aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
aimRayParams.IgnoreWater = true

function CameraDrive.shake(amp: number)
	shakeAmp = math.min(2.5, math.max(shakeAmp, amp))
end

function CameraDrive.flashHitmarker(broke: boolean)
	hitmarkerUntil = os.clock() + (if broke then 0.22 else 0.13)
	hitmarkerBroke = broke
end

function CameraDrive.setMode(newMode: string, newMechId: number?, padPos: Vector3?)
	mode = newMode
	mechId = newMechId
	if padPos then
		garageFocus = padPos + Vector3.new(0, 5, 0)
	end
	if newMode == "garage" then
		camPitch = -0.35
		camYaw = 0.6
	end
	local driving = newMode == "hub" or newMode == "match" or newMode == "raid" or newMode == "range"
	if touchControlsRoot then
		local showTouch = driving and UserInputService.TouchEnabled
		touchControlsRoot.Visible = showTouch
	end
	if crosshairFrame then
		crosshairFrame.Visible = driving
	end
end

function CameraDrive.setGarageFocus(pos: Vector3)
	garageFocus = pos + Vector3.new(0, 5, 0)
end

local function findMyMech(): Model?
	if mechId == nil then
		return nil
	end
	local folder = workspace:FindFirstChild("Mechs")
	if folder == nil then
		return nil
	end
	local m = folder:FindFirstChild("Mech" .. tostring(mechId))
	if m and m:IsA("Model") then
		return m
	end
	return nil
end

-- Soft lock-on: snaps aim toward the nearest enemy mech within a 7-degree cone around rayDir.
local function softLockTarget(origin: Vector3, rayDir: Vector3, myModel: Model): Vector3?
	local mechsFolder = workspace:FindFirstChild("Mechs")
	if mechsFolder == nil then
		return nil
	end
	local coneCos = math.cos(math.rad(7.5))
	local bestPos: Vector3? = nil
	local bestScore = -1
	for _, child in mechsFolder:GetChildren() do
		if child:IsA("Model") and child ~= myModel then
			local core = child.PrimaryPart or child:FindFirstChild("Core")
			if core and core:IsA("BasePart") then
				local toTarget = core.Position - origin
				local dist = toTarget.Magnitude
				if dist > 4 and dist < 420 then
					local dot = rayDir:Dot(toTarget.Unit)
					if dot >= coneCos then
						local score = dot - dist * 0.0004
						if score > bestScore then
							bestScore = score
							bestPos = core.Position
						end
					end
				end
			end
		end
	end
	return bestPos
end

local function computeAimPoint(cam: Camera, myModel: Model): Vector3
	local ray: Ray
	if UserInputService.TouchEnabled or gamepadMove.Magnitude > 0.05 or gamepadFire then
		local vp = cam.ViewportSize
		ray = cam:ViewportPointToRay(vp.X * 0.5, vp.Y * 0.46)
	else
		local mpos = UserInputService:GetMouseLocation()
		ray = cam:ViewportPointToRay(mpos.X, mpos.Y)
	end
	local locked = softLockTarget(ray.Origin, ray.Direction.Unit, myModel)
	if locked then
		return locked
	end
	local exclude: { Instance } = { myModel }
	local fx = workspace:FindFirstChild("ClientFx")
	if fx then
		table.insert(exclude, fx)
	end
	local wfx = workspace:FindFirstChild("WorldFx")
	if wfx then
		table.insert(exclude, wfx)
	end
	local deb = workspace:FindFirstChild("Debris")
	if deb then
		table.insert(exclude, deb)
	end
	aimRayParams.FilterDescendantsInstances = exclude
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, aimRayParams)
	if hit then
		return hit.Position
	end
	return ray.Origin + ray.Direction * 320
end

local function buildTouchControls(gui: ScreenGui)
	local root = Instance.new("Frame")
	root.Name = "TouchControls"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.ZIndex = 4
	root.Parent = gui
	touchControlsRoot = root

	-- Left virtual thumbstick pad (bottom-left, big & comfortable).
	local pad = UiKit.frame({
		name = "StickPad",
		size = UDim2.fromOffset(148, 148),
		pos = UDim2.new(0, 26, 1, -174),
		color = UiKit.Colors.Panel,
		alpha = 0.45,
		radius = 74,
		stroke = UiKit.Colors.Border,
		parent = root,
	})
	local knob = UiKit.frame({
		name = "Knob",
		size = UDim2.fromOffset(62, 62),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Amber,
		alpha = 0.2,
		radius = 31,
		stroke = UiKit.Colors.Text,
		parent = pad,
	})
	local stickTouch: InputObject? = nil
	local maxR = 46

	local function updateStick(pos: Vector3)
		local center = pad.AbsolutePosition + pad.AbsoluteSize * 0.5
		local delta = Vector2.new(pos.X - center.X, pos.Y - center.Y)
		local mag = delta.Magnitude
		if mag > maxR then
			delta = delta.Unit * maxR
		end
		knob.Position = UDim2.new(0.5, delta.X, 0.5, delta.Y)
		touchMove = Vector2.new(delta.X / maxR, delta.Y / maxR)
	end

	pad.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch and stickTouch == nil then
			stickTouch = input
			updateStick(input.Position)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input == stickTouch then
			updateStick(input.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == stickTouch then
			stickTouch = nil
			touchMove = Vector2.zero
			knob.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)

	-- Right-side thumb buttons (>= 72px).
	local fireBtn = UiKit.button({
		name = "FireBtn",
		text = "FIRE",
		size = UDim2.fromOffset(92, 92),
		pos = UDim2.new(1, -118, 1, -138),
		color = UiKit.Colors.Red,
		textColor = UiKit.Colors.Text,
		textSize = 20,
		radius = 46,
		stroke = UiKit.Colors.Gold,
		parent = root,
	})
	fireBtn.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			touchFire = true
		end
	end)
	fireBtn.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			touchFire = false
		end
	end)

	local boostBtn = UiKit.button({
		name = "BoostBtn",
		text = "BOOST",
		size = UDim2.fromOffset(72, 72),
		pos = UDim2.new(1, -206, 1, -110),
		color = UiKit.Colors.Cyan,
		textColor = UiKit.Colors.DarkText,
		textSize = 15,
		radius = 36,
		stroke = UiKit.Colors.Text,
		parent = root,
		onClick = function()
			pendingBoost = true
		end,
	})
	boostBtn.ZIndex = 5
end

local function buildCrosshair(gui: ScreenGui)
	local ch = Instance.new("Frame")
	ch.Name = "Crosshair"
	ch.Size = UDim2.fromOffset(26, 26)
	ch.Position = UDim2.fromScale(0.5, 0.46)
	ch.AnchorPoint = Vector2.new(0.5, 0.5)
	ch.BackgroundTransparency = 1
	ch.Visible = false
	ch.ZIndex = 3
	ch.Parent = gui
	crosshairFrame = ch

	local dot = UiKit.frame({
		size = UDim2.fromOffset(4, 4),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Amber,
		alpha = 0,
		radius = 2,
		parent = ch,
	})
	dot.ZIndex = 4
	local ring = UiKit.frame({
		size = UDim2.fromOffset(22, 22),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Amber,
		alpha = 1,
		radius = 11,
		stroke = UiKit.Colors.Amber,
		parent = ch,
	})
	ring.ZIndex = 3

	local hm = UiKit.frame({
		name = "Hitmarker",
		size = UDim2.fromOffset(34, 34),
		pos = UDim2.fromScale(0.5, 0.46),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Gold,
		alpha = 1,
		radius = 17,
		stroke = UiKit.Colors.Gold,
		parent = gui,
	})
	hm.Visible = false
	hm.ZIndex = 4
	hitmarkerFrame = hm
end

function CameraDrive.init(gui: ScreenGui, driveEv: UnreliableRemoteEvent)
	driveRemote = driveEv
	buildTouchControls(gui)
	buildCrosshair(gui)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			keysDown[input.KeyCode] = true
			if not gameProcessed and (input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.E) then
				pendingBoost = true
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			if not gameProcessed and mode ~= "garage" and mode ~= "pick" and mode ~= "results" then
				mouseFire = true
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			orbitDrag = true
			lastDragPos = Vector2.new(input.Position.X, input.Position.Y)
		elseif input.UserInputType == Enum.UserInputType.Touch then
			if not gameProcessed and orbitTouch == nil then
				orbitTouch = input
				lastDragPos = Vector2.new(input.Position.X, input.Position.Y)
			end
		elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
			if input.KeyCode == Enum.KeyCode.ButtonR2 then
				gamepadFire = true
			elseif input.KeyCode == Enum.KeyCode.ButtonL2 or input.KeyCode == Enum.KeyCode.ButtonA then
				pendingBoost = true
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			keysDown[input.KeyCode] = nil
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			mouseFire = false
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			orbitDrag = false
		elseif input == orbitTouch then
			orbitTouch = nil
		elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
			if input.KeyCode == Enum.KeyCode.ButtonR2 then
				gamepadFire = false
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement and orbitDrag then
			local cur = Vector2.new(input.Position.X, input.Position.Y)
			local delta = cur - lastDragPos
			lastDragPos = cur
			camYaw -= delta.X * 0.006
			camPitch = math.clamp(camPitch - delta.Y * 0.005, -1.1, -0.08)
		elseif input == orbitTouch then
			local cur = Vector2.new(input.Position.X, input.Position.Y)
			local delta = cur - lastDragPos
			lastDragPos = cur
			camYaw -= delta.X * 0.0065
			camPitch = math.clamp(camPitch - delta.Y * 0.0055, -1.1, -0.08)
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			if mode == "garage" then
				garageDist = math.clamp(garageDist - input.Position.Z * 3, 18, 65)
			else
				camDist = math.clamp(camDist - input.Position.Z * 3, 20, 56)
			end
		elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
			if input.KeyCode == Enum.KeyCode.Thumbstick1 then
				local v = Vector2.new(input.Position.X, -input.Position.Y)
				gamepadMove = if v.Magnitude > 0.15 then v else Vector2.zero
			elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
				local v = Vector2.new(input.Position.X, input.Position.Y)
				gamepadLook = if v.Magnitude > 0.15 then v else Vector2.zero
			end
		end
	end)

	local nextSend = 0
	RunService.RenderStepped:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		if cam == nil then
			return
		end
		cam.CameraType = Enum.CameraType.Scriptable

		-- Keyboard Q/E gentle orbit in garage or combat + gamepad right stick.
		if keysDown[Enum.KeyCode.Q] then
			camYaw += dt * 1.8
		end
		if keysDown[Enum.KeyCode.R] and mode == "garage" then
			camYaw -= dt * 1.8
		end
		if gamepadLook.Magnitude > 0 then
			camYaw -= gamepadLook.X * dt * 2.4
			camPitch = math.clamp(camPitch + gamepadLook.Y * dt * 1.5, -1.1, -0.08)
		end

		-- Hitmarker update.
		if hitmarkerFrame then
			local now = os.clock()
			if now < hitmarkerUntil then
				hitmarkerFrame.Visible = true
				local stroke = hitmarkerFrame:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Color = if hitmarkerBroke then UiKit.Colors.Gold else UiKit.Colors.Text
				end
			else
				hitmarkerFrame.Visible = false
			end
		end

		-- Camera shake decay.
		local shakeOffset = Vector3.zero
		if shakeAmp > 0.01 then
			shakeOffset = Vector3.new((math.random() * 2 - 1) * shakeAmp, (math.random() * 2 - 1) * shakeAmp, 0)
			shakeAmp = math.max(0, shakeAmp - dt * 5.5)
		end

		-- Crosshair follows mouse on desktop.
		if crosshairFrame and crosshairFrame.Visible then
			if UserInputService.TouchEnabled then
				crosshairFrame.Position = UDim2.fromScale(0.5, 0.46)
				if hitmarkerFrame then
					hitmarkerFrame.Position = UDim2.fromScale(0.5, 0.46)
				end
			else
				local mpos = UserInputService:GetMouseLocation()
				crosshairFrame.Position = UDim2.fromOffset(mpos.X, mpos.Y)
				if hitmarkerFrame then
					hitmarkerFrame.Position = UDim2.fromOffset(mpos.X, mpos.Y)
				end
			end
		end

		if mode == "garage" then
			local rot = CFrame.fromOrientation(camPitch, camYaw, 0)
			local offset = rot:VectorToWorldSpace(Vector3.new(0, 0, garageDist))
			cam.CFrame = CFrame.lookAt(garageFocus + offset, garageFocus)
			return
		end

		local myModel = findMyMech()
		if myModel == nil then
			-- Orbit overview of the Hub Plaza while picking starter or viewing results.
			local t = os.clock() * 0.14
			local pos = Vector3.new(math.cos(t) * 120, 68, math.sin(t) * 120)
			cam.CFrame = CFrame.lookAt(pos, Vector3.new(0, 8, -20))
			return
		end
		local core = myModel.PrimaryPart or myModel:FindFirstChild("Core")
		if core == nil or not core:IsA("BasePart") then
			return
		end

		local target = core.Position + Vector3.new(0, 4.5, 0)
		local rot = CFrame.fromOrientation(camPitch, camYaw, 0)
		local desiredPos = target + rot:VectorToWorldSpace(Vector3.new(0, 0, camDist))
		local camCf = CFrame.lookAt(desiredPos + shakeOffset, target)
		cam.CFrame = cam.CFrame:Lerp(camCf, math.clamp(dt * 14, 0, 1))

		-- Send drive intent at 20 Hz.
		local now = os.clock()
		if now >= nextSend and driveRemote then
			nextSend = now + 0.05
			local kx = (if keysDown[Enum.KeyCode.D] or keysDown[Enum.KeyCode.Right] then 1 else 0)
				- (if keysDown[Enum.KeyCode.A] or keysDown[Enum.KeyCode.Left] then 1 else 0)
			local kz = (if keysDown[Enum.KeyCode.S] or keysDown[Enum.KeyCode.Down] then 1 else 0)
				- (if keysDown[Enum.KeyCode.W] or keysDown[Enum.KeyCode.Up] then 1 else 0)
			local lx = math.clamp(kx + touchMove.X + gamepadMove.X, -1, 1)
			local lz = math.clamp(kz + touchMove.Y + gamepadMove.Y, -1, 1)

			-- Transform local stick/WASD vector into world XZ using camera yaw.
			local yawCf = CFrame.fromOrientation(0, camYaw, 0)
			local worldMove = yawCf:VectorToWorldSpace(Vector3.new(lx, 0, lz))
			local aimPos = computeAimPoint(cam, myModel)
			local firing = mouseFire or touchFire or gamepadFire or (keysDown[Enum.KeyCode.Space] == true)
			local boost = pendingBoost
			pendingBoost = false
			driveRemote:FireServer(worldMove.X, worldMove.Z, aimPos, firing, boost)
		end
	end)
end

local _ = localPlayer
return CameraDrive
