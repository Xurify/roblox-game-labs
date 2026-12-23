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
local SHOULDER = Vector3.new(5, 2, 0)
local lastYaw = 0
local hands = 0 -- the player turned the lens himself until this moment

local things: { [BasePart]: boolean } = {}
local level: { [BasePart]: number } = {}
local want: { [BasePart]: boolean } = {}
local hollow: { [BasePart]: number } = {}
local flat: { [BasePart]: { Instance } } = {}
local flatHalf: { [BasePart]: number } = {}
local cages: { [BasePart]: boolean } = {}
local clock = 0

type WallInfo = {
	part: BasePart,
	pos: Vector3,
	axis: Vector3,
	along: Vector3,
	half: number,
	reach: number,
	halfY: number,
	rangeSq: number,
}
local walls: { WallInfo } = {}
local wallIndex: { [Instance]: number } = {}

local function addWall(inst: Instance)
	if not inst:IsA("BasePart") or wallIndex[inst] then
		return
	end
	local size = inst.Size
	local thinX = size.X < size.Z
	local cf = inst.CFrame
	local range = size.Magnitude / 2 + 30
	local info: WallInfo = {
		part = inst,
		pos = inst.Position,
		axis = if thinX then cf.RightVector else cf.LookVector,
		along = if thinX then cf.LookVector else cf.RightVector,
		half = (if thinX then size.X else size.Z) / 2,
		reach = (if thinX then size.Z else size.X) / 2,
		halfY = size.Y / 2 + 1,
		rangeSq = range * range,
	}
	local idx = #walls + 1
	walls[idx] = info
	wallIndex[inst] = idx
end

local function removeWall(inst: Instance)
	local idx = wallIndex[inst]
	if not idx then
		return
	end
	local last = #walls
	if idx ~= last then
		local moved = walls[last]
		walls[idx] = moved
		wallIndex[moved.part] = idx
	end
	walls[last] = nil
	wallIndex[inst] = nil
end

local function forget(part: BasePart)
	hollow[part] = nil
	flat[part] = nil
	flatHalf[part] = nil
	cages[part] = nil
	things[part] = nil
	level[part] = nil
	want[part] = nil
end

-- frame = the width of the posts of something you can see through the middle of, like a doorway.
function ClearView.add(part: BasePart, frame: number?): () -> ()
	things[part] = true
	hollow[part] = frame
	return function()
		forget(part)
	end
end

-- A wall only thins while it stands between the lens and somebody; `dress` is what hangs on it and goes with it.
function ClearView.wall(part: BasePart, dress: { Instance }): () -> ()
	things[part] = true
	flat[part] = dress
	flatHalf[part] = part.Size.X / 2
	return function()
		forget(part)
	end
end

-- Bars you may be sitting behind: they stay, unless the lens itself is among them.
function ClearView.cage(part: BasePart): () -> ()
	things[part] = true
	cages[part] = true
	return function()
		forget(part)
	end
end

-- Does the straight line from a to b pass through this box (grown by `pad`)?
function ClearView.crosses(cf: CFrame, half: Vector3, pad: number, a: Vector3, b: Vector3): boolean
	local o, e = cf:PointToObjectSpace(a), cf:PointToObjectSpace(b)
	local d = e - o
	local t0: number, t1: number = 0, 1
	for axis = 1, 3 do
		local from = if axis == 1 then o.X elseif axis == 2 then o.Y else o.Z
		local by = if axis == 1 then d.X elseif axis == 2 then d.Y else d.Z
		local h = pad + (if axis == 1 then half.X elseif axis == 2 then half.Y else half.Z)
		if math.abs(by) < 1e-5 then
			if math.abs(from) > h then
				return false
			end
		else
			local x, y = (-h - from) / by, (h - from) / by
			t0 = math.max(t0, math.min(x, y))
			t1 = math.min(t1, math.max(x, y))
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end

local function between(p: BasePart, pad: number, a: Vector3, b: Vector3): boolean
	local h, post = p.Size / 2, hollow[p]
	if not post then
		return ClearView.crosses(p.CFrame, h, pad, a, b)
	end
	local slim = Vector3.new(post / 2, h.Y, h.Z)
	local side = CFrame.new(h.X - post / 2, 0, 0)
	local crosses = ClearView.crosses
	return crosses(p.CFrame * side, slim, pad, a, b)
		or crosses(p.CFrame * side:Inverse(), slim, pad, a, b)
		or crosses(p.CFrame * CFrame.new(0, h.Y - post / 2, 0), Vector3.new(h.X, post / 2, h.Z), pad, a, b)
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
	if cages[p] then
		return near < 1.5
	end
	local face = toy - (toy - eye).Unit * 1.2
	if flat[p] then
		return near < 0.6 or between(p, 0.3, eye, face) or (villain ~= nil and between(p, 0.3, eye, villain))
	end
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
	-- close to the toy only what truly covers its face thins, so its neighbours on the floor stay solid
	return between(p, 0.5, eye, eye:Lerp(toy, 0.72))
		or between(p, 0, eye, face)
		-- and nothing between you and the one who is hunting you
		or (villain ~= nil and between(p, 0.8, eye, eye:Lerp(villain, 0.88)))
end

local function fade(p: BasePart, k: number)
	p.LocalTransparencyModifier = k
	local dress = flat[p]
	if dress then
		for _, d in dress do
			(d :: any).LocalTransparencyModifier = k
		end
	end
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
	local padReach = room * 0.6
	for _, w in walls do
		local wp = w.pos
		local dx, dy, dz = wp.X - toy.X, wp.Y - toy.Y, wp.Z - toy.Z
		if dx * dx + dy * dy + dz * dz > w.rangeSq then
			continue
		end
		local rel = at - wp
		if math.abs(rel:Dot(w.along)) > w.reach + padReach or math.abs(rel.Y) > w.halfY then
			continue
		end
		local mine, his = rel:Dot(w.axis), (toy - wp):Dot(w.axis)
		local side = if math.abs(his) > w.half then math.sign(his) else math.sign(mine)
		local short = w.half + room - mine * side
		if side ~= 0 and short > 0 and short < 8 then
			at += w.axis * side * short
		end
	end
	return at - eye
end

-- The same spot, with this much air between it and every wall beside it.
function ClearView.offWalls(at: Vector3, room: number): Vector3
	return at + away(at, at, room)
end

function ClearView.start()
	for _, inst in CollectionService:GetTagged("PP_Wall") do
		addWall(inst)
	end
	CollectionService:GetInstanceAddedSignal("PP_Wall"):Connect(addWall)
	CollectionService:GetInstanceRemovedSignal("PP_Wall"):Connect(removeWall)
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
		local ex, ey, ez = eye.X, eye.Y, eye.Z
		for p in things do
			-- a wall's middle can be far away while its end is beside you
			local lim = reach + (flatHalf[p] or 0)
			local pp = p.Position
			local dx, dy, dz = pp.X - ex, pp.Y - ey, pp.Z - ez
			if dx * dx + dy * dy + dz * dz < lim * lim and blocks(p, eye, toy) then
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
			fade(p, 0)
		elseif now ~= k then
			level[p] = now
			fade(p, now)
		end
	end
end

return ClearView
