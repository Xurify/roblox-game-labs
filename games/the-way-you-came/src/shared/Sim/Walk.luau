--!strict
--!optimize 2
--!native
-- Walking through a house without the engine: routes, timed walks, and how much time is left before you
-- would meet the one behind you. The generator uses it to refuse houses that cannot be finished.
export type Pt = { x: number, z: number }
export type Box = { x0: number, z0: number, x1: number, z1: number }
export type Way = { x: number, z: number, wait: number? }
export type Step = { x: number, z: number, t: number }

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

-- Turns a route into positions every `dt` seconds.
function Walk.timed(from: Pt, ways: { Way }, speed: number, dt: number, t0: number?): { Step }
	local t = t0 or 0
	local out: { Step } = { { x = from.x, z = from.z, t = t } }
	local at, carry = from, 0
	local function stay(s: number)
		local n = s + carry
		while n >= dt do
			n -= dt
			t += dt
			table.insert(out, { x = at.x, z = at.z, t = t })
		end
		carry = n
	end
	for _, w in ways do
		local d = dist(at, w)
		local need = d / speed
		local used = dt - carry
		while used <= need do
			local k = used / need
			t += dt
			table.insert(out, { x = at.x + (w.x - at.x) * k, z = at.z + (w.z - at.z) * k, t = t })
			used += dt
		end
		carry = need - (used - dt)
		at = w
		if w.wait then
			stay(w.wait)
		end
	end
	return out
end

-- Seconds to spare. For every place you pass twice, `delay` minus the time between the two visits: how much
-- longer you could have taken (or how much earlier you could have come) before touching it. Capped at `cap`.
-- Stops early once it is below `least`.
function Walk.slack(steps: { Step }, delay: number, touch: number, cap: number, least: number?): number
	local best = cap
	local size = touch
	local grid: { [number]: { number } } = {}
	for j, s in steps do
		local gx, gz = s.x // size, s.z // size
		for ix = gx - 1, gx + 1 do
			for iz = gz - 1, gz + 1 do
				local cell = grid[ix * 4096 + iz]
				if cell then
					for k = #cell, 1, -1 do
						local i = cell[k]
						local o = steps[i]
						local gap = math.abs(delay - (s.t - o.t))
						if gap < best and (s.x - o.x) ^ 2 + (s.z - o.z) ^ 2 < touch * touch then
							best = gap
							if least and gap < least then
								return gap
							end
						end
					end
				end
			end
		end
		local key = gx * 4096 + gz
		local cell = grid[key]
		if not cell then
			cell = {}
			grid[key] = cell
		end
		table.insert(cell, j)
	end
	return best
end

export type Run = { steps: { Step }, slack: number, time: number, keyAt: number }

-- A calm player who knows the way: start, key, stairs, at walking speed. Tries a few ways round and keeps
-- the one with the most time to spare. nil when the house has no way at all.
function Walk.solve(house: any, speed: number, delay: number, touch: number, least: number?): Run?
	local from = house.start
	local key, exit = house.key, house.exit
	local out = Walk.route(house, from.room, from, key.room, key)
	if not out then
		return nil
	end
	local best: Run? = nil
	local bans: { { [number]: number } } = { {} }
	-- second try: stay off the doors used on the way in
	local avoid: { [number]: number } = {}
	for _, id in out.doors do
		if not house.doors[id].wing then
			avoid[id] = 160
		end
	end
	table.insert(bans, avoid)
	local outs = { out }
	local other = Walk.route(house, from.room, from, key.room, key, avoid)
	if other then
		table.insert(outs, other)
	end
	for i, o in outs do
		for b, ban in bans do
			if i == 2 and b == 2 then
				continue -- both detours at once is the first pair walked backwards
			end
			local back = Walk.route(house, key.room, key, exit.room, exit, ban)
			if back then
				local ways = table.clone(o.ways)
				ways[#ways] = { x = key.x, z = key.z, wait = 1.5 }
				local there = o.length / speed
				table.move(back.ways, 1, #back.ways, #ways + 1, ways)
				local steps = Walk.timed(from, ways, speed, 0.25)
				local slack = Walk.slack(steps, delay, touch, 40, least)
				if best == nil or slack > (best :: Run).slack then
					best = { steps = steps, slack = slack, time = steps[#steps].t, keyAt = there }
				end
			end
		end
	end
	return best
end

return Walk
