--!strict
-- See-through scenery. The stock camera jumps into your neck whenever a wall gets behind you, and a lot full of
-- painted flats does that all fight long. Any single set piece between the lens and the player ghosts instead, which
-- the stock camera then ignores. Floors and whole buildings still stop the lens.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Lens = {}

local GHOST = 0.72
local REACH = 15
local BIGGEST = 34
local ghosts: { [BasePart]: number } = {}

local function eligible(part: Instance, normal: Vector3): boolean
	if not part:IsA("BasePart") or part:IsA("Terrain") or not part.Anchored or math.abs(normal.Y) > 0.7 then
		return false
	end
	return math.max(part.Size.X, part.Size.Y, part.Size.Z) <= BIGGEST
end

local function sweep()
	local cam = Workspace.CurrentCamera
	local ch = Players.LocalPlayer.Character
	local head = ch and ch:FindFirstChild("Head")
	if not cam or not ch or not (head and head:IsA("BasePart")) or cam.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local skip: { Instance } = { ch }
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local now = os.clock()
	local back = -cam.CFrame.LookVector * REACH
	local side = cam.CFrame.RightVector * 1.4
	for _, from in { head.Position, head.Position + side, head.Position - side } do
		for _ = 1, 6 do
			params.FilterDescendantsInstances = skip
			local hit = Workspace:Raycast(from, back, params)
			if not hit or not eligible(hit.Instance, hit.Normal) then
				break
			end
			local part = hit.Instance :: BasePart
			ghosts[part] = now
			table.insert(skip, part)
		end
	end
end

-- The control room looks down from a crane: anything that hides a contestant ghosts for as long as it does.
function Lens.through(target: Vector3, skip: { Instance })
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local from = cam.CFrame.Position
	for _ = 1, 5 do
		params.FilterDescendantsInstances = skip
		local hit = Workspace:Raycast(from, target - from, params)
		if not hit or not hit.Instance:IsA("BasePart") or hit.Instance:IsA("Terrain") then
			return
		end
		local part = hit.Instance :: BasePart
		if part.Anchored and math.max(part.Size.X, part.Size.Z) < 90 then
			ghosts[part] = os.clock() + 0.3
		end
		table.insert(skip, part)
	end
end

function Lens.init()
	local clock = 0
	RunService.RenderStepped:Connect(function(dt)
		clock += dt
		if clock > 0.06 then
			clock = 0
			sweep()
		end
		local now = os.clock()
		for part, seen in ghosts do
			local want = if now - seen < 0.25 then GHOST else 0
			local at = part.LocalTransparencyModifier
			at += math.clamp(want - at, -dt * 4, dt * 9)
			part.LocalTransparencyModifier = at
			if not part.Parent or (want == 0 and at <= 0) then
				ghosts[part] = nil
			end
		end
	end)
end

return Lens
