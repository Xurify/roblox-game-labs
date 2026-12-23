--!strict
--!optimize 2
--!native
-- Walking through a house without the engine: the shortest way from room to room, round what stands there.
export type Pt = { x: number, z: number }
export type Box = { x0: number, z0: number, x1: number, z1: number }
export type Way = { x: number, z: number, wait: number? }

local Walk = {}

local ROUND = 1.9 -- how far a walker keeps from furniture in the middle of a room

-- Does the line p-q pass through the box?
function Walk.hits(p: Pt, q: Pt, b: Box, grow: number): boolean
	local x0, z0, x1, z1 = b.x0 - grow, b.z0 - grow, b.x1 + grow, b.z1 + grow
	local t0: number = 0
	local t1: number = 1
	local dx, dz = q.x - p.x, q.z - p.z
	if math.abs(dx) < 1e-9 then
		if p.x <= x0 or p.x >= x1 then
			return false
		end
	else
		local a, c = (x0 - p.x) / dx, (x1 - p.x) / dx
		t0 = math.max(t0, math.min(a, c))
		t1 = math.min(t1, math.max(a, c))
	end
	if math.abs(dz) < 1e-9 then
		if p.z <= z0 or p.z >= z1 then
			return false
		end
	else
		local a, c = (z0 - p.z) / dz, (z1 - p.z) / dz
		t0 = math.max(t0, math.min(a, c))
		t1 = math.min(t1, math.max(a, c))
	end
	return t1 - t0 > 1e-6
end

local function dist(a: Pt, b: Pt): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Way from p to q inside one room, round the island if there is one. Excludes p, includes q.
function Walk.cross(island: Box?, p: Pt, q: Pt): ({ Pt }, number)
	if not island or not Walk.hits(p, q, island, ROUND - 0.2) then
		return { q }, dist(p, q)
	end
	local g = ROUND
	local c = {
		{ x = island.x0 - g, z = island.z0 - g },
		{ x = island.x1 + g, z = island.z0 - g },
		{ x = island.x1 + g, z = island.z1 + g },
		{ x = island.x0 - g, z = island.z1 + g },
	}
	local best: { Pt }, bestLen = { q }, math.huge
	for i = 1, 4 do
		if not Walk.hits(p, c[i], island, ROUND - 0.2) then
			for dir = -1, 1, 2 do
				local path: { Pt } = {}
				local len, at, k = 0, p, i
				for _ = 1, 4 do
					len += dist(at, c[k])
					at = c[k]
					table.insert(path, at)
					if not Walk.hits(at, q, island, ROUND - 0.2) then
						len += dist(at, q)
						table.insert(path, q)
						if len < bestLen then
							best, bestLen = path, len
						end
						break
					end
					k = (k - 1 + dir) % 4 + 1
				end
			end
		end
	end
	return best, bestLen
end

function Walk.inset(room: any): number
	return if math.min(room.w, room.d) == 1 then 5 else 3.6
end

-- The spot just inside a door.
function Walk.inside(room: any, door: any): Pt
	local n = Walk.inset(room)
	local s = if door.a == room.id then -1 else 1
	return { x = door.x + door.nx * n * s, z = door.z + door.nz * n * s }
end

export type Route = { ways: { Way }, doors: { number }, length: number }

-- Shortest way between two spots. cost[doorId] is added to a door, to push a walker onto another way round.
function Walk.route(house: any, fromRoom: number, from: Pt, toRoom: number, to: Pt, cost: { [number]: number }?): Route?
	local rooms, doors = house.rooms, house.doors
	local best: { [number]: number } = {}
	local prev: { [number]: number } = {}
	local done: { [number]: boolean } = {}
	local open: { number } = {}
	local function relax(id: number, d: number, by: number)
		local c = cost and cost[id] or 0
		if d + c < (best[id] or math.huge) then
			if best[id] == nil then
				table.insert(open, id)
			end
			best[id] = d + c
			prev[id] = by
		end
	end
	if fromRoom == toRoom then
		local path, len = Walk.cross(rooms[fromRoom].island, from, to)
		return { ways = path :: any, doors = {}, length = len }
	end
	for _, id in rooms[fromRoom].doors do
		local e = Walk.inside(rooms[fromRoom], doors[id])
		local _, l = Walk.cross(rooms[fromRoom].island, from, e)
		relax(id, l + Walk.inset(rooms[fromRoom]), 0)
	end
	local goal, goalLen = 0, math.huge
	while #open > 0 do
		local bi = 1
		for i = 2, #open do
			if best[open[i]] < best[open[bi]] then
				bi = i
			end
		end
		local id = open[bi]
		open[bi] = open[#open]
		open[#open] = nil
		done[id] = true
		local bd = best[id]
		if bd >= goalLen then
			break
		end
		local door = doors[id]
		for _, rid in { door.a, door.b } do
			local room = rooms[rid]
			local e = Walk.inside(room, door)
			local inset = Walk.inset(room)
			if rid == toRoom then
				local _, l = Walk.cross(room.island, e, to)
				if bd + inset + l < goalLen then
					goal, goalLen = id, bd + inset + l
				end
			end
			if not room.closed then
				for _, nid in room.doors do
					if not done[nid] then
						local _, l = Walk.cross(room.island, e, Walk.inside(room, doors[nid]))
						relax(nid, bd + inset * 2 + l, id)
					end
				end
			end
		end
	end
	if goal == 0 then
		return nil
	end
	local list: { number } = {}
	local id = goal
	while id ~= 0 do
		table.insert(list, 1, id)
		id = prev[id]
	end
	local ways: { Way } = {}
	local at, room = from, fromRoom
	local length = 0
	local function go(p: Pt, wait: number?)
		length += dist(at, p)
		table.insert(ways, { x = p.x, z = p.z, wait = wait })
		at = p
	end
	for _, did in list do
		local door = doors[did]
		for _, p in Walk.cross(rooms[room].island, at, Walk.inside(rooms[room], door)) do
			go(p)
		end
		if door.style == "door" then
			ways[#ways].wait = 0.6 -- the time it takes to open it
		end
		go({ x = door.x, z = door.z })
		room = if door.a == room then door.b else door.a
		go(Walk.inside(rooms[room], door))
	end
	for _, p in Walk.cross(rooms[room].island, at, to) do
		go(p)
	end
	return { ways = ways, doors = list, length = length }
end

return Walk
