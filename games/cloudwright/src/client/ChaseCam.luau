--!strict
-- Flight camera: trails the ship on a lazy boom, swings out in turns, stretches with speed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ShipCarry = require(script.Parent.ShipCarry)
local Motion = require(script.Parent.Kit.Motion)

local ChaseCam = {
	-- Another shot (title, swing) owns the camera while this is true.
	paused = false,
}

local player = Players.LocalPlayer
local V = Vector3.new

local yaw, pitch = 0, 0
local lagYaw: number? = nil
local heave = 0
local zoom, zoomGoal = 1, 1
local dragging = false
local idle = 0
local owned = false
local blend = 1
local from = CFrame.new()
local focus: Vector3? = nil
local focusWeight = 0
-- 0..1, how far past her honest top speed the ship is running.
local rush = 0

local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- Leans the shot toward a point in the world for a while (nil releases it).
function ChaseCam.look(at: Vector3?)
	focus = at
end

-- Glide from wherever the camera is now into the chase view.
function ChaseCam.settle()
	local camera = workspace.CurrentCamera
	if camera then
		from = camera.CFrame
	end
	blend = 0
end

-- Off the helm or in another shot, the rush eases out instead of snapping the view.
local function calm(dt: number)
	if rush > 0 then
		rush = if rush < 0.01 then 0 else rush * math.exp(-dt * 6)
		Motion.setRush(rush * 13)
	end
end

local function release(camera: Camera)
	if owned then
		owned = false
		camera.CameraType = Enum.CameraType.Custom
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
		Motion.setFov(70, 0.4)
	end
end

function ChaseCam.goal(dt: number): CFrame?
	local pose, stats, state = ShipCarry.read()
	if not pose or not stats then
		return nil
	end
	local _, shipYaw = pose:ToOrientation()
	local speed = if state then state.speed else 0
	local k = math.clamp(speed / math.max(1, stats.maxSpeed), 0, 1)
	local last = lagYaw or shipYaw
	local gap = wrap(shipYaw - last)
	last += gap * (1 - math.exp(-dt * 2.6))
	lagYaw = last
	local over = math.clamp((speed / math.max(1, stats.maxSpeed) - 1) / 0.45, 0, 1)
	rush += (over - rush) * (1 - math.exp(-dt * (if over > rush then 3.5 else 1.6)))
	heave += (((if state then state.vy else 0) * 0.16) - heave) * (1 - math.exp(-dt * 3))
	Motion.setRush(rush * 13, if rush > 0.35 then 0.16 + rush * 0.1 else 0)
	zoom += (zoomGoal - zoom) * (1 - math.exp(-dt * 8))
	local dist = (stats.length * 0.98 + 17 + k * 5 + 3 - rush * 5) * zoom
	-- At full rush the lens drops toward the deck, so the cloud tops stream past.
	local tilt = math.clamp(0.34 - rush * 0.12 + pitch, -0.35, 1.25)
	-- Over the captain's shoulder: the bow and whatever lies ahead both stay in the open.
	local heading = last + yaw + 0.2
	local aim = pose.Position + V(0, stats.length * 0.17 + 3 + heave * 0.4, 0) + pose.LookVector * (stats.length * 0.32)
	local back = CFrame.Angles(0, heading, 0) * CFrame.Angles(-tilt, 0, 0)
	local eye = aim + back:VectorToWorldSpace(V(0, 0, dist))
	-- High and to starboard: the balloon sits left of centre, under the horizon, and the sky ahead is open.
	local side = back.RightVector * (stats.length * 0.2) + V(0, 5, 0)
	eye += side
	local want = aim + side + back.LookVector * 40
	if focus then
		focusWeight += (1 - focusWeight) * (1 - math.exp(-dt * 2.4))
	else
		focusWeight *= math.exp(-dt * 2)
	end
	if focus and focusWeight > 0.01 then
		local dir = (want - eye).Unit
		local to = (focus - eye).Unit
		-- Only ever a glance: the ship stays in frame.
		want = eye + dir:Lerp(to, 0.42 * focusWeight).Unit * 40
	end
	return CFrame.lookAt(eye, want) * CFrame.Angles(0, 0, math.clamp(gap, -0.5, 0.5) * 0.12)
end

function ChaseCam.start()
	UserInputService.InputBegan:Connect(function(io, used)
		if
			io.UserInputType == Enum.UserInputType.MouseButton2
			or (io.UserInputType == Enum.UserInputType.Touch and not used)
		then
			dragging = true
		end
	end)
	UserInputService.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton2 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			if owned then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(io, used)
		if not owned then
			return
		end
		if io.UserInputType == Enum.UserInputType.MouseWheel and not used then
			zoomGoal = math.clamp(zoomGoal - io.Position.Z * 0.12, 0.6, 2)
		elseif
			dragging
			and (
				io.UserInputType == Enum.UserInputType.MouseMovement
				or (io.UserInputType == Enum.UserInputType.Touch and not used)
			)
		then
			yaw = wrap(yaw - io.Delta.X * 0.0055)
			pitch = math.clamp(pitch + io.Delta.Y * 0.004, -0.6, 0.9)
			idle = 0
		end
	end)

	local stick = Vector2.zero
	UserInputService.InputChanged:Connect(function(io)
		if io.KeyCode == Enum.KeyCode.Thumbstick2 then
			local p = Vector2.new(io.Position.X, io.Position.Y)
			stick = if p.Magnitude > 0.18 then p else Vector2.zero
		end
	end)

	RunService:BindToRenderStep("CloudwrightChase", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = workspace.CurrentCamera
		if not camera or ChaseCam.paused then
			calm(dt)
			return
		end
		if not ShipCarry.isPiloting() then
			calm(dt)
			release(camera)
			return
		end
		dt = math.min(dt, 0.1)
		if stick.Magnitude > 0 then
			yaw = wrap(yaw - stick.X * dt * 2.4)
			pitch = math.clamp(pitch - stick.Y * dt * 1.6, -0.6, 0.9)
			idle = 0
		end
		if dragging and owned and UserInputService.MouseEnabled then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		end
		idle += dt
		if not dragging and idle > 1.6 then
			local ease = math.exp(-dt * 1.8)
			yaw *= ease
			pitch *= ease
		end
		local goal = ChaseCam.goal(dt)
		if not goal then
			return
		end
		if not owned then
			owned = true
			if blend >= 1 then
				from = camera.CFrame
				blend = 0
			end
			camera.CameraType = Enum.CameraType.Scriptable
			Motion.setFov(66, 0.6)
		end
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		if blend < 1 then
			blend = math.min(1, blend + dt / 1.3)
			local e = blend * blend * (3 - 2 * blend)
			goal = from:Lerp(goal, e)
		end
		camera.CFrame = goal
		camera.Focus = goal * CFrame.new(0, 0, -40)
	end)
end

return ChaseCam
