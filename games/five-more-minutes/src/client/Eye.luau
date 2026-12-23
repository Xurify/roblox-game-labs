--!strict
--[[ The camera. It never cuts: every part of the evening is one pose that runs into the next.
  Eye.home(roomOrigin)                    the pose in the bedroom
  Eye.look(dx, dy)  Eye.turn(x, y, dt)    mouse or thumb in points; stick or arrow keys -1..1
  Eye.dream(target, dt, ground, low) -> CFrame     behind you; low 0..1 = under a fold
  Eye.fall(from, bed, k, land) -> CFrame  Eye.rise(from, body, home, k) -> CFrame
  Eye.hug(from, tucker, k) -> CFrame      in its arms
  Eye.set(cframe, fov, shake) ]]
local Eye = {}

Eye.yaw = 0
Eye.pitch = -0.2
Eye.far = 15
Eye.speed = 1
Eye.FOV = 62
Eye.HOME = 50

local target = Vector3.zero
local fresh = true
local far = 15
local near = 15
local filter = RaycastParams.new()
filter.FilterType = Enum.RaycastFilterType.Include

function Eye.home(room: Vector3): CFrame
	local at = room + Vector3.new(-0.4, 7.2, 16.4)
	return CFrame.lookAt(at, room + Vector3.new(-0.4, 5.1, 0))
end

function Eye.look(dx: number, dy: number)
	Eye.yaw -= dx * 0.0042 * Eye.speed
	Eye.pitch = math.clamp(Eye.pitch - dy * 0.0036 * Eye.speed, -1.15, 0.5)
end
function Eye.turn(x: number, y: number, dt: number)
	Eye.yaw -= x * 2.6 * dt * Eye.speed
	Eye.pitch = math.clamp(Eye.pitch + y * 1.7 * dt * Eye.speed, -1.15, 0.5)
end

function Eye.reset(yaw: number)
	Eye.yaw, Eye.pitch, fresh = yaw, -0.2, true
end

function Eye.orbit(t: Vector3, dist: number): CFrame
	return CFrame.new(t) * CFrame.fromOrientation(Eye.pitch, Eye.yaw, 0) * CFrame.new(0, 0, dist)
end

function Eye.dream(t: Vector3, dt: number, ground: (Vector3) -> number, low: number, walls: Instance): CFrame
	target = if fresh then t else target:Lerp(t, 1 - math.exp(-dt * 14))
	fresh = false
	far += (Eye.far * (1 - 0.35 * low) - far) * math.min(1, dt * 4)
	local from = target - Vector3.new(0, 1.2 * low, 0)
	local cf = Eye.orbit(from, far)
	filter.FilterDescendantsInstances = { walls }
	local hit = workspace:Spherecast(from, 0.8, cf.Position - from, filter)
	near = if hit then math.min(near, math.max(hit.Distance, 7)) else near + (far - near) * math.min(1, dt * 3)
	cf = Eye.orbit(from, math.min(near, far))
	local y = ground(cf.Position) + 1.6
	if cf.Y < y then -- over the blankets, not through them
		cf += Vector3.new(0, y - cf.Y, 0)
		cf = CFrame.lookAt(cf.Position, target)
	end
	return cf
end

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- From the clock over the bed, down with it, and out to where you walk from.
function Eye.fall(from: CFrame, bed: Vector3, k: number): CFrame
	local turn = math.sin(smooth(k) * math.pi) * 0.7
	local wide = 15 + 13 * math.sin(math.clamp((k - 0.15) / 0.85, 0, 1) * math.pi)
	-- first straight down on you, then out over the land, then behind you
	local pitch = -1.0 + 0.8 * smooth((k - 0.12) / 0.6)
	local cf = CFrame.new(bed + Vector3.new(0, 2.5, 0))
		* CFrame.fromOrientation(pitch, turn, 0)
		* CFrame.new(0, 0, wide)
	return from:Lerp(cf, smooth(k / 0.24))
end

-- In its arms: seen from the front, a little from the side.
-- `side` 1 or -1: from its right or its left, wherever no pillow stands
function Eye.hug(from: CFrame, it: CFrame, k: number, side: number): CFrame
	local at = it * CFrame.new(9 * side, 11, -20)
	return from:Lerp(CFrame.lookAt(at.Position, (it * CFrame.new(0, 7.5, -3)).Position), k)
end

-- Up with you towards the light, and back to the clock.
-- goes up with you and looks down: the whole land gets as small as the blanket on your bed. `lift` = how far you have come
function Eye.rise(from: CFrame, lift: Vector3, body: Vector3, home: CFrame, k: number): CFrame
	local look = CFrame.new(body + Vector3.new(0, 1.5, 0))
		* CFrame.fromOrientation(-0.2 - 0.8 * smooth(k / 0.4), Eye.yaw * (1 - smooth(k / 0.5)), 0)
		* CFrame.new(0, 0, 15 + 7 * math.sin(math.clamp(k / 0.58, 0, 1) * math.pi))
	local cf = (from + lift):Lerp(look, smooth(k / 0.3))
	return cf:Lerp(home, smooth((k - 0.56) / 0.4))
end

function Eye.set(cf: CFrame, fov: number, shake: number)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	if shake > 0 then
		local t = os.clock() * 31
		cf *= CFrame.Angles(
			math.noise(t, 1) * 0.02 * shake,
			math.noise(t, 2) * 0.02 * shake,
			math.noise(t, 3) * 0.02 * shake
		)
	end
	cam.CFrame = cf
	cam.FieldOfView = fov
end

return Eye
