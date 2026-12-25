--!strict
-- A room that is another room when you look back. Every piece of it has a twin from the other room in the same place, and
-- they change places one by one, always while you are not looking. Nothing solid moves: only paint, paper and wood.
--   local s = Shift.new(built, ids)      yields; ids = Sim/Lies.rooms
--   s:step(cam, pos)                     pos = you in the house, or nil outside
--   s.turned                             how many pieces have changed so far
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local HouseSim = require(Shared.Sim.House)
local RoomsSim = require(Shared.Sim.Rooms)
local Build = require(script.Parent.House.Build)

local Shift = {}
Shift.__index = Shift
local v3, cf = Vector3.new, CFrame.new

local AFTER = 1.2 -- seconds in the room before it starts
local STAY = 5 -- and before it turns into the next one
local HIGH = 11

type Pair = { sets: { Instance? }, at: CFrame, half: Vector3, now: number }
type Room = { id: number, into: Instance, pairs: { Pair }, want: number, since: number, changed: number }
export type Shift = typeof(setmetatable({} :: { built: any, rooms: { Room }, turned: number, at: number }, Shift))

-- Whose colours it takes, and in which order.
local NEXT = {
	moss = { "plum", "petrol" },
	plum = { "petrol", "moss" },
	petrol = { "oxblood", "plum" },
	ink = { "moss", "plum" },
	ochre = { "petrol", "plum" },
} :: { [string]: { string } }

local function bounds(i: Instance): (CFrame?, Vector3?)
	if i:IsA("BasePart") then
		return i.CFrame, i.Size / 2
	elseif i:IsA("Model") then
		local at, size = i:GetBoundingBox()
		return at, size / 2
	end
	return nil, nil
end

-- Every low piece of furniture hangs from the ceiling as well.
local function overhead(built: any, room: any, from: { Instance }): { Instance }
	local list: { Instance } = {}
	local o = built.origin
	for _, it in room.items do
		local size = RoomsSim.items[it.what]
		if size.h < 4.6 then
			local mid = o + v3(it.x, 0, it.z)
			local turn = cf(mid + v3(0, HIGH, 0)) * CFrame.Angles(0, 0, math.pi) * cf(mid):Inverse()
			for _, i in from do
				local at, half = bounds(i)
				if
					at
					and half
					and at.Position.Y > o.Y + 0.15
					and at.Position.Y < o.Y + 4.8
					and math.abs(at.Position.X - mid.X) < 0.6
					and math.abs(at.Position.Z - mid.Z) < 0.6
					and math.max(half.X, half.Z) < 6
				then
					local twin = i:Clone()
					if twin:IsA("BasePart") then
						twin.CFrame = turn * twin.CFrame
						twin.CanCollide, twin.CanQuery = false, false
					elseif twin:IsA("Model") then
						twin:PivotTo(turn * twin:GetPivot())
					end
					for _, d in twin:GetDescendants() do
						if d:IsA("BasePart") then
							d.CanCollide, d.CanQuery = false, false
						end
					end
					table.insert(list, twin)
				end
			end
		end
	end
	return list
end

function Shift.new(built: any, ids: { number }): Shift
	local rooms: { Room } = {}
	for _, id in ids do
		local r
		for _, x in built.house.rooms do
			if x.id == id then
				r = x
			end
		end
		local into = built.rooms[id]
		if r and into then
			local looks: { { Instance } } = {}
			for i, mood in NEXT[built.house.mood] or NEXT.moss do
				looks[i] = Build.look(built, r, mood, i)
			end
			-- the furniture is carved a moment after it is placed
			task.wait(0.5)
			local own = into:GetChildren()
			local list: { Pair } = {}
			for i, twin in looks[1] do
				local a, other = own[i], looks[2][i]
				local at, half = bounds(twin)
				if a and other and at and half and a.ClassName == twin.ClassName and a.Name == twin.Name then
					table.insert(list, { sets = { a, twin, other }, at = at, half = half, now = 1 })
				end
			end
			for _, twin in overhead(built, r, looks[1]) do
				local at, half = bounds(twin)
				if at and half then
					table.insert(list, { sets = { nil, twin, nil } :: any, at = at, half = half, now = 1 })
				end
			end
			table.insert(rooms, { id = id, into = into, pairs = list, want = 1, since = 0, changed = 0 })
		end
	end
	return setmetatable({ built = built, rooms = rooms, turned = 0, at = os.clock() }, Shift) :: any
end

-- Certainly out of the picture: the whole box lies beyond one edge of it, with a little to spare.
local function unseen(cam: CFrame, tanX: number, tanY: number, at: CFrame, half: Vector3): boolean
	local rel = cam:ToObjectSpace(at)
	local left, right, over, under, behind = true, true, true, true, true
	for i = 0, 7 do
		local c = rel
			* v3(
				if i % 2 == 0 then half.X else -half.X,
				if i // 2 % 2 == 0 then half.Y else -half.Y,
				if i // 4 == 0 then half.Z else -half.Z
			)
		local deep = -c.Z
		left = left and c.X < -tanX * deep - 0.6
		right = right and c.X > tanX * deep + 0.6
		over = over and c.Y > tanY * deep + 0.6
		under = under and c.Y < -tanY * deep - 0.6
		behind = behind and deep < -0.2
	end
	return left or right or over or under or behind
end

function Shift.step(self: Shift, camera: Camera, pos: Vector3?)
	local t = os.clock()
	local dt = math.min(0.1, t - self.at)
	self.at = t
	local here = if pos and pos.Z > 0 then HouseSim.roomAt(self.built.house, pos.X, pos.Z) else nil
	local size = camera.ViewportSize
	local tanY = math.tan(math.rad(camera.FieldOfView / 2))
	local tanX = tanY * size.X / math.max(1, size.Y)
	for _, r in self.rooms do
		if here and here.id == r.id then
			r.since += dt
			if r.since > (if r.want == 1 and r.changed == 0 then AFTER else STAY) then
				r.since = 0
				r.want = r.want % 3 + 1
				r.changed += 1
			end
		end
		if r.changed > 0 then
			for _, p in r.pairs do
				if p.now ~= r.want and unseen(camera.CFrame, tanX, tanY, p.at, p.half) then
					local old, new = p.sets[p.now], p.sets[r.want]
					if new then
						new.Parent = r.into
					end
					if old and old ~= new then
						old.Parent = nil
					end
					p.now = r.want
					self.turned += 1
				end
			end
		end
	end
end

function Shift.destroy(self: Shift)
	for _, r in self.rooms do
		for _, p in r.pairs do
			for i = 1, 3 do
				local x = p.sets[i]
				if x then
					x:Destroy()
				end
			end
		end
	end
	table.clear(self.rooms)
end

return Shift
