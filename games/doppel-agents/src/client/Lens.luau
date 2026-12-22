--!strict
-- Keeps the play camera on the player's side of walls and columns. The real colliders are invisible on
-- the client, and Roblox's own camera only stops at things it can see.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Motion = require(script.Parent.Kit.Motion)

local Lens = {}
local OPEN = 24 -- studs of clear floor ahead that count as a way out
local HANDS_OFF = 1.2 -- seconds after the player last turned the camera
local PAD = 0.5
local pulled: number? = nil
local hunter: Model? = nil
local hunted = false
local handled, thought = 0, 0
local swing: number? = nil

UserInputService.InputChanged:Connect(function(input)
	local kind = input.UserInputType
	if
		(kind == Enum.UserInputType.MouseMovement and UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default)
		or kind == Enum.UserInputType.Touch
		or (input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.2)
	then
		handled = os.clock()
	end
end)

-- Somebody is after you (or nobody any more): the lens widens, and looks for the way out.
function Lens.hunt(guard: Model?)
	hunter = guard
	if (guard ~= nil) ~= hunted then
		hunted = guard ~= nil
		swing = nil
		Motion.setFov(if hunted then 78 else 70, if hunted then 0.35 else 0.9)
	end
end

local function turn(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

-- In a chase, a view that ends at a wall turns to the longest open floor, away from the guard.
-- The player's own hand on the camera always wins.
local function wayOut(cam: Camera, root: BasePart, params: RaycastParams, dt: number)
	local now = os.clock()
	if not hunter or now - handled < HANDS_OFF or GuiService.ReducedMotionEnabled then
		swing = nil
		return
	end
	local pitch, yaw = cam.CFrame:ToEulerAnglesYXZ()
	if now - thought > 0.3 then
		thought = now
		local eye = root.Position + Vector3.new(0, 1.9, 0)
		local function clearance(a: number): number
			local hit = workspace:Raycast(eye, Vector3.new(-math.sin(a), 0, -math.cos(a)) * 60, params)
			return if hit then hit.Distance else 60
		end
		local ahead = clearance(yaw)
		if ahead >= OPEN then
			swing = nil
		elseif not swing or clearance(swing) < OPEN then
			local chaser = hunter:FindFirstChild("HumanoidRootPart")
			local away = if chaser and chaser:IsA("BasePart") then chaser.Position - eye else Vector3.zero
			local best, score = nil :: number?, ahead + 10
			for i = 1, 15 do
				local a = yaw + i * math.pi / 8
				local value = clearance(a) - math.abs(turn(yaw, a)) * 5
				if away.Magnitude > 1 and math.abs(turn(a, math.atan2(-away.X, -away.Z))) < 0.7 then
					value -= 30
				end
				if value > score then
					best, score = a, value
				end
			end
			swing = best
		end
	end
	if swing then
		local left = turn(yaw, swing)
		local step = math.clamp(left * (1 - math.exp(-dt * 4)), -2.4 * dt, 2.4 * dt)
		local level = pitch + (math.clamp(pitch, -0.3, 0.1) - pitch) * (1 - math.exp(-dt * 3))
		local focus = root.Position + Vector3.new(0, 1.9, 0)
		local far = (cam.CFrame.Position - focus).Magnitude
		local rotation = CFrame.fromEulerAnglesYXZ(level, yaw + step, 0)
		cam.CFrame = CFrame.new(focus - rotation.LookVector * far) * rotation
		if math.abs(left) < 0.06 then
			swing = nil
		end
	end
end

-- A column right beside the lens turns to tracing paper instead of filling half the picture.
local function clear(eye: Vector3, dt: number)
	for _, c in CollectionService:GetTagged("Column") do
		if c:IsA("BasePart") then
			local d = eye - c.Position
			local near = Vector2.new(d.X, d.Z).Magnitude
			local want = if math.abs(d.Y) < c.Size.Y / 2 + 2 then math.clamp((7.5 - near) / 3, 0, 1) * 0.85 else 0
			local now = c.LocalTransparencyModifier
			if math.abs(want - now) > 0.01 then
				c.LocalTransparencyModifier = now + (want - now) * (1 - math.exp(-dt * 9))
			end
		end
	end
end

function Lens.install(world: Instance)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world }
	params.RespectCanCollide = true
	RunService:BindToRenderStep("PlayLens", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (cam and root and root:IsA("BasePart")) or cam.CameraType ~= Enum.CameraType.Custom then
			pulled = nil
			return
		end
		wayOut(cam, root, params, dt)
		local focus = root.Position + Vector3.new(0, 1.9, 0)
		local out = cam.CFrame.Position - focus
		local far = out.Magnitude
		if far < 1.5 then
			return
		end
		local hit = workspace:Spherecast(focus, PAD, out, params)
		local want = if hit then math.max(1.5, hit.Distance) else far
		local now = pulled or far
		-- In at once, out gently, so passing a column does not make the view pump.
		now = if want < now then want else now + (want - now) * (1 - math.exp(-dt * 5))
		pulled = now
		if now < far - 0.02 then
			cam.CFrame = cam.CFrame.Rotation + (focus + out.Unit * now)
		end
		clear(cam.CFrame.Position, dt)
	end)
end

return Lens
