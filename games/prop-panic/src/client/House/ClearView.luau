--!strict
-- ClearView: whatever stands between the lens and the player's own toy, or leans into the lens, thins out,
-- and the lens itself keeps a step away from the walls, on the toy's side of them.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local ClearView = {}

local ROOM = 2.8 -- studs of air between a wall and the lens
local focus: Vector3? = nil
local offset = Vector3.zero

local things: { [BasePart]: boolean } = {}
local level: { [BasePart]: number } = {}
local want: { [BasePart]: boolean } = {}
local clock = 0

function ClearView.add(part: BasePart): () -> ()
	things[part] = true
	return function()
		things[part] = nil
		level[part] = nil
		want[part] = nil
	end
end

local function gap(p: BasePart, at: Vector3): number
	local l, h = p.CFrame:PointToObjectSpace(at), p.Size / 2
	local x = math.max(math.abs(l.X) - h.X, 0)
	local y = math.max(math.abs(l.Y) - h.Y, 0)
	local z = math.max(math.abs(l.Z) - h.Z, 0)
	return math.sqrt(x * x + y * y + z * z)
end

local function blocks(p: BasePart, eye: Vector3, toy: Vector3): boolean
	local near = gap(p, eye)
	if near < 3.4 then
		return true
	end
	-- small things halfway to the toy look enormous and hide the floor in front of it
	local to = toy - eye
	local far = to.Magnitude
	if near < far * 0.62 and math.max(p.Size.X, p.Size.Z) < 9 then
		local rel = p.Position - eye
		local along = rel:Dot(to.Unit)
		if along > 0 and (rel - to.Unit * along).Magnitude < along * 0.75 + 1 then
			return true
		end
	end
	for i = 1, 6 do
		-- stop short of the toy, so its neighbours on the floor stay solid
		if gap(p, eye:Lerp(toy, i / 6 * 0.72)) < 0.5 then
			return true
		end
	end
	return false
end

-- How far to move the lens so that no wall fills the picture.
local function away(eye: Vector3, toy: Vector3, room: number): Vector3
	local at = eye
	for _, wall in CollectionService:GetTagged("PP_Wall") do
		if not wall:IsA("BasePart") or (wall.Position - toy).Magnitude > wall.Size.Magnitude / 2 + 30 then
			continue
		end
		local size = wall.Size
		local thinX = size.X < size.Z
		local axis = if thinX then wall.CFrame.RightVector else wall.CFrame.LookVector
		local along = if thinX then wall.CFrame.LookVector else wall.CFrame.RightVector
		local half = (if thinX then size.X else size.Z) / 2
		local reach = (if thinX then size.Z else size.X) / 2 + room * 0.6
		local rel = at - wall.Position
		if math.abs(rel:Dot(along)) > reach or math.abs(rel.Y) > size.Y / 2 + 1 then
			continue
		end
		local mine, his = rel:Dot(axis), (toy - wall.Position):Dot(axis)
		local side = if math.abs(his) > half then math.sign(his) else math.sign(mine)
		local short = half + room - mine * side
		if side ~= 0 and short > 0 and short < 8 then
			at += axis * side * short
		end
	end
	return at - eye
end

-- The same spot, with this much air between it and every wall beside it.
function ClearView.offWalls(at: Vector3, room: number): Vector3
	return at + away(at, at, room)
end

function ClearView.start()
	RunService:BindToRenderStep("ClearView", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local camera = workspace.CurrentCamera
		local toy = focus
		local goal = if toy and camera.CameraType == Enum.CameraType.Custom
			then away(camera.CFrame.Position, toy, ROOM)
			else Vector3.zero
		offset = offset:Lerp(goal, math.min(1, dt * 10))
		if toy and offset.Magnitude > 0.01 then
			camera.CFrame += offset
		end
	end)
end

-- toy = nil gives everything back.
function ClearView.step(eye: Vector3, toy: Vector3?, dt: number)
	focus = toy
	clock -= dt
	if toy == nil then
		table.clear(want)
	elseif clock <= 0 then
		clock = 0.1
		table.clear(want)
		local reach = (toy - eye).Magnitude + 14
		for p in things do
			if (p.Position - eye).Magnitude < reach and blocks(p, eye, toy) then
				want[p] = true
				level[p] = level[p] or 0
			end
		end
	end
	for p, k in level do
		local goal = if want[p] then 0.86 else 0
		local now = k + (goal - k) * math.min(1, dt * 9)
		if goal == 0 and now < 0.02 then
			level[p] = nil
			p.LocalTransparencyModifier = 0
		else
			level[p] = now
			p.LocalTransparencyModifier = now
		end
	end
end

return ClearView
