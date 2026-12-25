--!strict
--[[ What the house lies about, night by night. The dolls and the footprints never lie: they are always the clue.

Lies.little(plan) -> { x, z }?      where the little house stands in the entrance hall: you are in it, and somebody looks in
Lies.rooms(plan) -> { number }      rooms that are another room when you look back
Lies.arrange(plan) -> plan          puts the lie of nights 1 to 3 into the plan. Server only, once, after Night.make
    night 1: plan.block, a crate in the first doorway. The little house has it too, and there you can lift it
    night 2: plan.loop "doors", night 3: plan.loop "mirrors": one more room, far away. Whoever goes home with the person
    stands in it instead, and only one way out of it is right
Lies.at(loop, x, z) -> number?      which exit of that room you stand in
Lies.into(passage, x, z) -> number?      how far you are in one
Lies.shuffle(count, not_, random) -> number      another exit. random = 0 to 1
]]
local Contract = require("../Contract")
local House = require("./House")

local Lies = {}
Lies.Half = 3.2 -- the table of the little house, from its middle to its edge
Lies.Deep = 9.5 -- a passage: a short hallway with a door at each end, the same before and behind the jump
Lies.Late = 1.5 -- seconds the one in the open mirror is behind you

local ROOMS: { [number]: number } = { [1] = 2 } -- how many rooms change

local function toYarn(plan: Contract.Night, x: number, z: number): number
	local best = math.huge
	for i = 2, #plan.route do
		local a, b = plan.route[i - 1], plan.route[i]
		local dx, dz = b.x - a.x, b.z - a.z
		local k = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
		best = math.min(best, math.sqrt((a.x + dx * k - x) ^ 2 + (a.z + dz * k - z) ^ 2))
	end
	return best
end

function Lies.little(plan: Contract.Night): { x: number, z: number }?
	if plan.night ~= 1 then
		return nil
	end
	local room = plan.rooms[1]
	local best: { x: number, z: number }?, worth = nil, 0
	-- far enough in that you stand between it and the front door: whoever looks in stands in the garden
	for x = room.x * 10 + Lies.Half + 1, (room.x + room.w) * 10 - Lies.Half - 1, 0.5 do
		for z = room.z * 10 + 11, (room.z + room.d) * 10 - Lies.Half - 1, 0.5 do
			local free = toYarn(plan, x, z) - 7.5 -- room to step aside for a doll
			for _, id in room.doors do
				local d = plan.doors[id]
				free = math.min(free, math.sqrt((d.x - x) ^ 2 + (d.z - z) ^ 2) - 8)
			end
			for _, it in room.items do
				free = math.min(free, math.sqrt((it.x - x) ^ 2 + (it.z - z) ^ 2) - 5.5)
			end
			for _, list in { plan.buttons, plan.traps } :: { any } do
				for _, o in list do
					free = math.min(free, math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) - 5)
				end
			end
			if free > worth then
				best, worth = { x = x, z = z }, free
			end
		end
	end
	return best
end

function Lies.rooms(plan: Contract.Night): { number }
	local most = ROOMS[plan.night] or 0
	local list: { number } = {}
	for i = #plan.route, 1, -1 do
		local p = plan.route[i]
		local r = House.roomAt(plan, p.x, p.z)
		if
			r
			and #list < most
			and r.kind ~= "hall"
			and r.kind ~= "entry"
			and r.kind ~= "court"
			and not table.find(list, r.id)
		then
			table.insert(list, r.id)
		end
	end
	return list
end

-- The doorway of the entrance hall that the yarn goes through.
local function first(plan: Contract.Night): Contract.Door?
	local best: Contract.Door?, near = nil, math.huge
	for _, id in plan.rooms[1].doors do
		local d = plan.doors[id]
		local far = toYarn(plan, d.x, d.z)
		if far < near then
			best, near = d, far
		end
	end
	return best
end

function Lies.arrange(plan: Contract.Night): Contract.Night
	if plan.night == 1 then
		local d, little = first(plan), Lies.little(plan)
		if d and little and #plan.rooms[1].doors == 1 then
			local k = if d.a == 1 then -1.9 else 1.9 -- on this side of the wall, so that it can go up
			plan.block = { door = d.id, x = d.x + d.nx * k, z = d.z + d.nz * k, nx = d.nx, nz = d.nz, little = little }
		end
	elseif plan.night == 2 or plan.night == 3 then
		local doors = plan.night == 2
		local east = 0
		for _, r in plan.rooms do
			east = math.max(east, r.x + r.w)
		end
		local id = #plan.rooms + 1
		local room: Contract.Room = {
			id = id,
			kind = "entry",
			x = east + 60,
			z = 3,
			w = 5,
			d = 5, -- the passages take a cell at the south end, and in night 2 one at the north end
			doors = {},
			items = {},
			far = true,
		}
		table.insert(plan.rooms, room)
		local mid, z0, z1 = room.x * 10 + 25, room.z * 10, (room.z + room.d) * 10 - 10
		if doors then
			z0 += 10
		end
		local d = first(plan)
		local exits = {}
		for i = 1, if doors then 4 else 5 do
			exits[i] = if doors then { x = mid + (i - 2.5) * 11, z = z0 } else { x = mid + (i - 3) * 9, z = z0 + 11 }
		end
		-- night 2: on the wall between the doors. Night 3: on the other walls, so that the glass stays dark
		local at = if doors
			then {
				{ mid - 11, z0 + 0.7, 0 },
				{ mid, z0 + 0.7, 0 },
				{ mid + 11, z0 + 0.7, 0 },
				{ mid - 12, z1 - 0.7, 2 },
				{ mid + 12, z1 - 0.7, 2 },
			}
			else {
				{ mid - 24.3, z1 - 12, 1 },
				{ mid + 24.3, z1 - 12, 3 },
				{ mid - 12, z1 - 0.7, 2 },
				{ mid + 12, z1 - 0.7, 2 },
			}
		for _, l in at do
			table.insert(plan.lamps, {
				id = #plan.lamps + 1,
				room = id,
				x = l[1],
				y = 6.2,
				z = l[2],
				look = "wall",
				face = l[3],
			})
		end
		plan.loop = {
			kind = if doors then "doors" else "mirrors",
			room = id,
			exits = exits,
			x = mid,
			z = z1 - 5,
			entry = { x = mid, z = z1 + Lies.Deep, nx = 0, nz = -1 },
			from = if doors or not d
				then { x = plan.start.x, z = 0, nx = 0, nz = -1 }
				else {
					x = d.x,
					z = d.z,
					nx = if d.a == 1 then -d.nx else d.nx,
					nz = if d.a == 1 then -d.nz else d.nz,
				},
			gate = if doors or not d then nil else d.id,
		}
	end
	return plan
end

function Lies.at(loop: Contract.Loop, x: number, z: number): number?
	local wide, deep = 2.6, -4
	if loop.kind == "mirrors" then
		wide, deep = 3, 1.9
	end
	for i, e in loop.exits do
		if math.abs(x - e.x) < wide and z < e.z + deep then
			return i
		end
	end
	return nil
end

-- How far somebody is into a passage; nil beside it. p = where it begins, n points into it.
function Lies.into(p: Contract.Passage, x: number, z: number): number?
	local dx, dz = x - p.x, z - p.z
	local far = dx * p.nx + dz * p.nz
	return if math.abs(dx * p.nz - dz * p.nx) < 2.7 and far > -1 and far < Lies.Deep + 0.5 then far else nil
end

function Lies.shuffle(count: number, not_: number?, random: number): number
	if not not_ then
		return 1 + math.floor(random * count) % count
	end
	return (not_ - 1 + 1 + math.floor(random * (count - 1)) % (count - 1)) % count + 1
end

return Lies
