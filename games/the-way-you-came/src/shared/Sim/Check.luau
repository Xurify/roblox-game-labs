--!strict
--[[ What the server believes. A step is fine when it is not faster than walking and ends in a room you could have walked
into. Anything else is not written down.

Check.step(night, last, x, z, t, speed, open, front) -> room?
  last.room 0 = the porch; open(door) = may one walk through this doorway; front = is the front door open
]]
local Check = {}

export type Spot = { x: number, z: number, t: number, room: number }

local MARGIN = 1.6
local FRONT = 4.6 -- half the front door, and a little

local function inside(room: any, x: number, z: number, grow: number): boolean
	return x >= room.x * 10 - grow
		and x <= (room.x + room.w) * 10 + grow
		and z >= room.z * 10 - grow
		and z <= (room.z + room.d) * 10 + grow
end

function Check.step(
	house: any,
	last: Spot,
	x: number,
	z: number,
	t: number,
	speed: number,
	open: (any) -> boolean,
	front: boolean
): number?
	local dt = math.max(t - last.t, 1 / 60)
	local d = math.sqrt((x - last.x) ^ 2 + (z - last.z) ^ 2)
	if d > speed * 1.35 * dt + 2.5 then
		return nil
	end
	local through = front and math.abs(x - house.start.x) < FRONT
	if last.room == 0 then
		if z < 0 then
			return if z > -60 and math.abs(x - house.start.x) < 60 then 0 else nil
		end
		return if through and z < 8 then 1 else nil
	end
	local room: any = house.rooms[last.room]
	if not room then
		return nil
	end
	if last.room == 1 and z < 0 and through then
		return 0
	end
	if inside(room, x, z, 0) then
		return room.id
	end
	for _, id in room.doors do
		local door = house.doors[id]
		local other = house.rooms[if door.a == room.id then door.b else door.a]
		if inside(other, x, z, 0) then
			return if open(door) then other.id else nil
		end
	end
	return if inside(room, x, z, MARGIN) then room.id else nil
end

return Check
