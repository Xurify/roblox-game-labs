--!strict
--[[ The camera. It never cuts: every part of the evening is one pose that runs into the next.
  Eye.home(roomOrigin)                    the pose in the bedroom
  Eye.look(dx, dy)  Eye.turn(x, y, dt)    mouse or thumb in points; stick or arrow keys -1..1
  Eye.glance(yaw, pitch)                  turns there by itself under a fold, until you look about
  Eye.dream(target, dt, ground, low) -> CFrame     behind you; low 0..1 = under a fold
  Eye.hug(from, tucker, k, side) -> CFrame      in its arms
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

function Eye.home(room: Vector3): CFrame
	local at = room + Vector3.new(-0.4, 7.4, 16.6)
	return CFrame.lookAt(at, room + Vector3.new(-0.4, 5.5, 0))
end

-- turns towards something by itself, until you look about yourself
local glance: { yaw: number, pitch: number, under: boolean }? = nil
function Eye.glance(yaw: number, pitch: number)
	glance = { yaw = Eye.yaw + (yaw - Eye.yaw + math.pi) % (2 * math.pi) - math.pi, pitch = pitch, under = false }
end
function Eye.look(dx: number, dy: number)
	if math.abs(dx) + math.abs(dy) > 1.5 then
		glance = nil
	end
	Eye.yaw -= dx * 0.0042 * Eye.speed
	Eye.pitch = math.clamp(Eye.pitch - dy * 0.0036 * Eye.speed, -1.15, 0.5)
end
function Eye.turn(x: number, y: number, dt: number)
	if math.abs(x) + math.abs(y) > 0.05 then
		glance = nil
	end
	Eye.yaw -= x * 2.6 * dt * Eye.speed
	Eye.pitch = math.clamp(Eye.pitch + y * 1.7 * dt * Eye.speed, -1.15, 0.5)
end

function Eye.reset(yaw: number)
	Eye.yaw, Eye.pitch, fresh = yaw, -0.2, true
end

function Eye.orbit(t: Vector3, dist: number): CFrame
	return CFrame.new(t) * CFrame.fromOrientation(Eye.pitch, Eye.yaw, 0) * CFrame.new(0, 0, dist)
end

local blankets: ((Vector3) -> number)? = nil
-- your body was put somewhere else: look there at once (Evening.join makes it one move)
function Eye.snap()
	fresh = true
end
function Eye.dream(t: Vector3, dt: number, ground: (Vector3) -> number, low: number): CFrame
	blankets = ground
	local g = glance
	if g then
		local k = 1 - math.exp(-dt * 3.2)
		Eye.yaw += (g.yaw - Eye.yaw) * k
		Eye.pitch += (g.pitch - Eye.pitch) * k
		g.under = g.under or low > 0.3
		if g.under and low < 0.2 or math.abs(g.yaw - Eye.yaw) < 0.01 then
			glance = nil
		end
	end
	target = if fresh then t else target:Lerp(t, 1 - math.exp(-dt * 14))
	fresh = false
	far += (Eye.far * (1 - 0.96 * low) - far) * math.min(1, dt * 6) -- under a fold you look out with your own eyes
	local from = target - Vector3.new(0, 0.6 * low, 0)
	local cf = Eye.orbit(from, far) -- pillows in the way get thin instead (Dreamland.veil), so the picture never jumps
	local y = ground(cf.Position) + 1.6 + 0.5 * low
	if cf.Y < y then -- over the blankets, not through them
		cf += Vector3.new(0, y - cf.Y, 0)
		cf = cf:Lerp(CFrame.lookAt(cf.Position, target), 1 - math.min(1, low * 2))
	end
	return cf
end

-- In its arms: seen from the front, a little from the side.
-- `side` 1 or -1: from its right or its left, wherever no pillow stands
function Eye.hug(from: CFrame, it: CFrame, k: number, side: number): CFrame
	local at = (it * CFrame.new(11 * side, 13, -25)).Position
	if blankets then -- never under the blankets
		at = Vector3.new(at.X, math.max(at.Y, blankets(at) + 5), at.Z)
	end
	return from:Lerp(CFrame.lookAt(at, (it * CFrame.new(0, 10, -4)).Position), k)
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
