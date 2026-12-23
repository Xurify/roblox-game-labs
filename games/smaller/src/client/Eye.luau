--!strict
-- The camera behind you, at every size. It never goes through a wall, comes closer at once and backs off slowly.
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Size = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.Size)

local Eye = {
	yaw = math.pi / 2,
	pitch = -0.12,
	near = 1, -- share of the full distance right now
	gap = 1, -- how close the camera is to the body, in body heights
	shake = 0,
}
local feetY: number? = nil
local view = RaycastParams.new()
view.FilterType = Enum.RaycastFilterType.Include
view.FilterDescendantsInstances = {}

function Eye.see(list: { Instance })
	view.FilterDescendantsInstances = list
end
function Eye.turn(dx: number, dy: number)
	Eye.yaw = (Eye.yaw - dx) % (2 * math.pi)
	Eye.pitch = math.clamp(Eye.pitch - dy, -1.25, 0.9)
end
function Eye.jump()
	feetY = nil
	Eye.near = 1
end

-- feet = where you stand, h = your size
function Eye.step(feet: Vector3, h: number, dt: number, smooth: boolean)
	local cam = Workspace.CurrentCamera
	local dist, high, side = Size.camera(h)
	-- steps are walked up smoothly; a fall and the wagon are followed at once
	local y = feetY or feet.Y
	if smooth and math.abs(feet.Y - y) < h * 1.2 then
		y += (feet.Y - y) * (1 - math.exp(-16 * dt))
	else
		y += (feet.Y - y) * (1 - math.exp(-30 * dt))
	end
	feetY = y
	local rot = CFrame.Angles(0, Eye.yaw, 0) * CFrame.Angles(Eye.pitch, 0, 0)
	local pivot = Vector3.new(feet.X, y + high, feet.Z)
	local r = math.clamp(h * 0.09, 0.3, 2.5)
	-- first to the side, then back
	local over = rot.RightVector * side
	if side > 0.05 then
		local hit = Workspace:Spherecast(pivot, r, over, view)
		if hit then
			over = over.Unit * math.max(0, hit.Distance - 0.05)
		end
	end
	local from = pivot + over
	local back = -rot.LookVector * dist
	local hit = Workspace:Spherecast(from, r, back, view)
	local want = if hit then math.max(0.06, (hit.Distance - 0.05) / dist) else 1
	if want < Eye.near then
		Eye.near += (want - Eye.near) * (1 - math.exp(-40 * dt))
		Eye.near = math.min(Eye.near, want + 0.12)
	else
		Eye.near += (want - Eye.near) * (1 - math.exp(-5 * dt))
	end
	local at = from + back * Eye.near
	Eye.gap = (at - (feet + Vector3.new(0, h * 0.6, 0))).Magnitude / h
	Eye.shake = math.max(0, Eye.shake - dt * 2.5)
	local s = Eye.shake * h * 0.03
	local t = os.clock() * 31
	at += Vector3.new(math.sin(t), math.sin(t * 1.3), math.cos(t * 0.9)) * s
	cam.CFrame = CFrame.new(at) * rot
	cam.Focus = CFrame.new(feet)
	cam.FieldOfView = 70 + 6 * Size.down(h)
end

return Eye
