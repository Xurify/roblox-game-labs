--!strict
-- ClearView: whatever stands between the lens and the player's own toy, or leans into the lens, thins out,
-- and the lens itself keeps a step away from the walls, on the toy's side of them.
-- When the Collector leans over a sneezing toy the lens swings round until both are in the picture, and the
-- Collector's own player looks past his shoulder instead of at his back.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local ClearView = {}

local ROOM = 2.8 -- studs of air between a wall and the lens
local focus: Vector3? = nil
local offset = Vector3.zero
local villain: Vector3? = nil
local shoulder = false
local SHOULDER = Vector3.new(4.2, 1.6, 0)
local lastYaw = 0
local hands = 0 -- the player turned the lens himself until this moment

local things: { [BasePart]: boolean } = {}
local level: { [BasePart]: number } = {}
local want: { [BasePart]: boolean } = {}
local hollow: { [BasePart]: number } = {}
local clock = 0

-- frame = the width of the posts of something you can see through the middle of, like a doorway.
function ClearView.add(part: BasePart, frame: number?): () -> ()
	things[part] = true
	hollow[part] = frame
	return function()
		hollow[part] = nil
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
	local post = hollow[p]
	if post and math.abs(l.X) < h.X - post and l.Y < h.Y - post then
		x = math.min(h.X - post - math.abs(l.X), h.Y - post - l.Y)
	end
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
	-- and nothing between you and the one who is hunting you
	if villain then
		for i = 1, 8 do
			if gap(p, eye:Lerp(villain, i / 8 * 0.8)) < 0.8 then
				return true
			end
		end
	end
	return false
end

-- Turns the lens about the toy until the Collector stands beside it, not behind the lens or behind the toy.
local function swing(camera: Camera, toy: Vector3, him: Vector3, dt: number)
	local look = camera.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local turned = math.abs((yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi)
	if turned > 0.004 then
		hands = os.clock() + 1.2
	end
	local to = him - toy
	if os.clock() > hands and to.X * to.X + to.Z * to.Z > 4 then
		local off = (math.atan2(-to.X, -to.Z) - yaw + math.pi) % (2 * math.pi) - math.pi
		local side = if off >= 0 then 1 else -1
		-- 14 to 34 degrees off the middle is a picture of two
		local wrong = off - side * math.clamp(math.abs(off), math.rad(14), math.rad(34))
		local by = math.clamp(wrong * math.min(1, dt * 5), -1.9 * dt, 1.9 * dt)
		local spin = CFrame.Angles(0, by, 0)
		local rel = camera.CFrame.Position - toy
		camera.CFrame = CFrame.new(toy + spin:VectorToWorldSpace(rel)) * spin * camera.CFrame.Rotation
		look = camera.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
	end
	lastYaw = yaw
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
		local free = camera.CameraType == Enum.CameraType.Custom
		local him = villain
		if free and toy and him then
			swing(camera, toy, him, dt)
		else
			local look = camera.CFrame.LookVector
			lastYaw = math.atan2(-look.X, -look.Z)
		end
		local goal = Vector3.zero
		if free and toy then
			local eye = camera.CFrame.Position
			local side = if shoulder and (eye - toy).Magnitude > 5
				then camera.CFrame:VectorToWorldSpace(SHOULDER)
				else Vector3.zero
			goal = side + away(eye + side, toy, ROOM)
		end
		offset = offset:Lerp(goal, math.min(1, dt * 10))
		if toy and offset.Magnitude > 0.01 then
			camera.CFrame += offset
		end
	end)
end

-- toy = nil gives everything back.
function ClearView.step(eye: Vector3, toy: Vector3?, dt: number, him: Vector3?, over: boolean?)
	focus = toy
	villain = him
	shoulder = over == true
	clock -= dt
	if toy == nil then
		table.clear(want)
	elseif clock <= 0 then
		clock = 0.1
		table.clear(want)
		local reach = math.max((toy - eye).Magnitude, if him then (him - eye).Magnitude else 0) + 14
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
