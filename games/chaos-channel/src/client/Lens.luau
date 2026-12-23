--!strict
-- See-through scenery. The stock camera jumps into your neck whenever a wall gets behind you, and a lot full of
-- painted flats does that all fight long. Any single set piece between the lens and the player ghosts instead, which
-- the stock camera then ignores. Floors and whole buildings still stop the lens.
-- A dressed prop is two things: an invisible collider the rays can hit and the mesh the player sees. Lens.cover ties
-- them together, so the mesh ghosts and the collider stays invisible.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Lens = {}

local GHOST = 0.8
local BIGGEST = 34
local NEAR = 4
local ghosts: { [BasePart]: number } = {}
local levels: { [BasePart]: number } = {}
local covers: { [BasePart]: { Instance } } = {}

-- The meshes and painted signs that dress an invisible collider.
function Lens.cover(collider: BasePart, dressing: { Instance })
	covers[collider] = dressing
	collider.Destroying:Once(function()
		covers[collider] = nil
	end)
end

local function eligible(part: Instance, normal: Vector3): boolean
	if not part:IsA("BasePart") or part:IsA("Terrain") or not part.Anchored then
		return false
	end
	if covers[part] then
		return true
	end
	if math.abs(normal.Y) > 0.7 or (part.LocalTransparencyModifier >= 1 and not levels[part]) then
		return false
	end
	return math.max(part.Size.X, part.Size.Y, part.Size.Z) <= BIGGEST
end

local function paint(part: BasePart, level: number)
	local dressing = covers[part]
	if not dressing then
		part.LocalTransparencyModifier = level
		return
	end
	for _, d in dressing do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = level
		elseif d:IsA("TextLabel") then
			d.TextTransparency = level
		end
	end
end

local sweepParams = RaycastParams.new()
sweepParams.FilterType = Enum.RaycastFilterType.Exclude
sweepParams.RespectCanCollide = true

local throughParams = RaycastParams.new()
throughParams.FilterType = Enum.RaycastFilterType.Exclude

local function sweep()
	local cam = Workspace.CurrentCamera
	local ch = Players.LocalPlayer.Character
	local head = ch and ch:FindFirstChild("Head")
	if not cam or not ch or not (head and head:IsA("BasePart")) or cam.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local skip: { Instance } = { ch }
	local now = os.clock()
	local eye, right = cam.CFrame.Position, cam.CFrame.RightVector
	-- the player, both shoulders, and the ground either side of them where the fight is
	for _, x in { 0, 1.4, -1.4, 5, -5 } do
		local from = head.Position + right * x
		for _ = 1, 6 do
			sweepParams.FilterDescendantsInstances = skip
			local hit = Workspace:Raycast(from, eye - from, sweepParams)
			if not hit or not eligible(hit.Instance, hit.Normal) then
				break
			end
			local part = hit.Instance :: BasePart
			ghosts[part] = now
			table.insert(skip, part)
		end
	end
	-- and whatever the lens is standing in or brushing against
	for _, part in Workspace:GetPartBoundsInRadius(eye, NEAR) do
		if covers[part] then
			ghosts[part] = now
		end
	end
end

-- The control room looks down from a crane: anything that hides a contestant ghosts for as long as it does.
function Lens.through(target: Vector3, skip: { Instance })
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local from = cam.CFrame.Position
	for _ = 1, 5 do
		throughParams.FilterDescendantsInstances = skip
		local hit = Workspace:Raycast(from, target - from, throughParams)
		if not hit or not hit.Instance:IsA("BasePart") or hit.Instance:IsA("Terrain") then
			return
		end
		local part = hit.Instance :: BasePart
		local shown = covers[part] ~= nil or levels[part] ~= nil or part.LocalTransparencyModifier < 1
		if part.Anchored and shown and math.max(part.Size.X, part.Size.Z) < 90 then
			ghosts[part] = os.clock() + 0.3
		end
		table.insert(skip, part)
	end
end

-- Toe to toe the lens climbs two studs, so the fight is seen over the player's shoulder and not through it.
local LIFT, CLOSE = 2, 13
local lift, wanted = 0, 0
local lastCh: Model? = nil
local lastHum: Humanoid? = nil
local writtenLift = 0
local function crowded(): boolean
	local me = Players.LocalPlayer
	local mine = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if me:GetAttribute("InMatch") ~= true or not (mine and mine:IsA("BasePart")) then
		return false
	end
	local stage = Workspace:FindFirstChild("MatchRuntime")
	for _, m in if stage then stage:GetChildren() else {} do
		local r = m:GetAttribute("ContestantId") and m:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") and (r.Position - mine.Position).Magnitude < CLOSE then
			return true
		end
	end
	return false
end

local function raise(dt: number)
	local ch = Players.LocalPlayer.Character
	if ch ~= lastCh then
		lastCh = ch
		lastHum = if ch then ch:FindFirstChildOfClass("Humanoid") else nil
		writtenLift = -1
	end
	local hum = lastHum
	if hum and (math.abs(lift - wanted) > 1e-4 or math.abs(lift - writtenLift) > 1e-4) then
		lift += (wanted - lift) * math.min(1, dt * 3)
		if math.abs(lift - wanted) <= 1e-4 then
			lift = wanted
		end
		writtenLift = lift
		hum.CameraOffset = Vector3.new(0, lift, 0)
	end
end

function Lens.init()
	local clock, look = 0, 0
	RunService.RenderStepped:Connect(function(dt)
		look += dt
		if look > 0.3 then
			look = 0
			wanted = if crowded() then LIFT else 0
		end
		raise(dt)
		clock += dt
		if clock > 0.06 then
			clock = 0
			sweep()
		end
		if next(ghosts) == nil then
			return
		end
		local now = os.clock()
		for part, seen in ghosts do
			local want = if now - seen < 0.25 then GHOST else 0
			local prev = levels[part] or 0
			local at = prev + math.clamp(want - prev, -dt * 4, dt * 9)
			if at ~= prev or levels[part] == nil then
				levels[part] = at
				paint(part, at)
			end
			if not part.Parent or (want == 0 and at <= 0) then
				ghosts[part] = nil
				levels[part] = nil
			end
		end
	end)
end

return Lens
