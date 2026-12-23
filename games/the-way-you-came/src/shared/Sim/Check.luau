--!strict
-- What the server believes. A step is fine when it is not faster than a run and ends inside a room you could
-- have walked into. Anything else is not written down.
local Check = {}

export type Spot = { x: number, z: number, t: number, room: number }

local MARGIN = 1.6

local function inside(room: any, x: number, z: number, grow: number): boolean
	return x >= room.x * 10 - grow
		and x <= (room.x + room.w) * 10 + grow
		and z >= room.z * 10 - grow
		and z <= (room.z + room.d) * 10 + grow
end

-- Returns the new room, or nil when the step cannot be real. `open(door)` tells whether a door lets you through.
function Check.step(
	house: any,
	last: Spot,
	x: number,
	z: number,
	t: number,
	run: number,
	open: (any) -> boolean
): number?
	local dt = math.max(t - last.t, 1 / 60)
	local d = math.sqrt((x - last.x) ^ 2 + (z - last.z) ^ 2)
	if d > run * 1.35 * dt + 2.5 then
		return nil
	end
	local room: any = house.rooms[last.room]
	local known = room ~= nil
	if known and inside(room, x, z, 0) then
		return room.id
	end
	if known then
		for _, id in room.doors do
			local door = house.doors[id]
			local other = house.rooms[if door.a == room.id then door.b else door.a]
			if inside(other, x, z, 0) then
				return if open(door) then other.id else nil
			end
		end
		if inside(room, x, z, MARGIN) then
			return room.id
		end
	end
	return nil
end

return Check
