--!strict
--!optimize 2
--!native
-- What Sim/Night builds a house from: rooms on a grid of 10 studs, what stands in them, lamps, windows, pictures. Studs
-- from the house's own corner. Which rooms there are and where the way goes is Night's job.
--   House.put / free / attach / shared (rooms on the grid), kindsOf, seat, dress (fill them)
--   House.roomAt(house, x, z), House.between(house, x0, z0, x1, z1): how many walls lie between
local Rng = require("./Rng")
local Rooms = require("./Rooms")
local Walk = require("./Walk")

local CELL = 10

export type Item = { what: string, x: number, z: number, face: number, y: number? } -- face: 0 n, 1 e, 2 s, 3 w (where its front looks)
export type Room = {
	id: number,
	kind: string,
	x: number, -- cells
	z: number,
	w: number,
	d: number,
	doors: { number },
	closed: boolean?, -- you cannot walk through it (courtyard)
	narrow: boolean?, -- a hall squeezed by tall furniture: one body wide
	island: Walk.Box?,
	islandWhat: string?,
	items: { Item },
}
export type Door = {
	id: number,
	a: number,
	b: number,
	x: number,
	z: number,
	nx: number, -- from a to b
	nz: number,
	style: string, -- "arch" (6 wide) or "open" (9 wide)
	wing: boolean, -- always false: nothing hangs in a doorway
}
export type Lamp = { id: number, room: number, x: number, y: number, z: number, look: string, face: number }
export type Window = { room: number, x: number, z: number, face: number, court: boolean }
export type Picture = { room: number, x: number, z: number, y: number, face: number, size: number }
export type House = {
	seed: number,
	floor: number,
	plan: string,
	mood: string,
	papers: { string },
	margin: number,
	rooms: { Room },
	doors: { Door },
	lamps: { Lamp },
	windows: { Window },
	pictures: { Picture },
	start: { room: number, x: number, z: number },
	tries: number,
}

local House = {}

type Draft = {
	rng: Rng.Rng,
	rooms: { Room },
	doors: { Door },
	grid: { [number]: number },
	floor: number,
}

local function cellKey(x: number, z: number): number
	return x * 1000 + z
end

local function at(d: Draft, x: number, z: number): number?
	return d.grid[cellKey(x, z)]
end

local function free(d: Draft, x: number, z: number, w: number, h: number): boolean
	if z < 0 then
		return false
	end
	for ix = x, x + w - 1 do
		for iz = z, z + h - 1 do
			if d.grid[cellKey(ix, iz)] then
				return false
			end
		end
	end
	return true
end

local function put(d: Draft, kind: string, x: number, z: number, w: number, h: number, wing: boolean?): Room
	local id = #d.rooms + 1
	local r: Room = { id = id, kind = kind, x = x, z = z, w = w, d = h, doors = {}, wing = wing == true, items = {} }
	for ix = x, x + w - 1 do
		for iz = z, z + h - 1 do
			assert(d.grid[cellKey(ix, iz)] == nil, "rooms overlap")
			d.grid[cellKey(ix, iz)] = id
		end
	end
	d.rooms[id] = r
	return r
end

local SIDES = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }

-- Places where a and b share a wall, one per cell.
local function shared(a: Room, b: Room): { { number } }
	local out: { { number } } = {}
	if a.z + a.d == b.z or b.z + b.d == a.z then
		local s = if a.z + a.d == b.z then 1 else -1
		local z = (if s == 1 then b.z else a.z) * CELL
		for x = math.max(a.x, b.x), math.min(a.x + a.w, b.x + b.w) - 1 do
			table.insert(out, { x * CELL + CELL / 2, z, 0, s })
		end
	elseif a.x + a.w == b.x or b.x + b.w == a.x then
		local s = if a.x + a.w == b.x then 1 else -1
		local x = (if s == 1 then b.x else a.x) * CELL
		for z = math.max(a.z, b.z), math.min(a.z + a.d, b.z + b.d) - 1 do
			table.insert(out, { x, z * CELL + CELL / 2, s, 0 })
		end
	end
	return out
end

-- Puts a w x h room against `to`. Returns nil when there is no space. toward: only this side (1-4)
local function attach(d: Draft, to: Room, w: number, h: number, wing: boolean, sides: { number }): (Room?, number)
	for _, side in sides do
		local s = SIDES[side]
		local spots: { { number } } = {}
		if s[1] == 0 then
			local z = if s[2] == 1 then to.z + to.d else to.z - h
			for x = to.x - w + 1, to.x + to.w - 1 do
				if free(d, x, z, w, h) then
					table.insert(spots, { x, z })
				end
			end
		else
			local x = if s[1] == 1 then to.x + to.w else to.x - w
			for z = to.z - h + 1, to.z + to.d - 1 do
				if free(d, x, z, w, h) then
					table.insert(spots, { x, z })
				end
			end
		end
		if #spots > 0 then
			local p = d.rng:pick(spots)
			return put(d, "?", p[1], p[2], w, h, wing), side
		end
	end
	return nil, 0
end

local function centre(room: Room): Walk.Pt
	return { x = (room.x + room.w / 2) * CELL, z = (room.z + room.d / 2) * CELL }
end

local function island(room: Room)
	local what = Rooms.kinds[room.kind].island
	if not what then
		return
	end
	local it = Rooms.items[what]
	local w, h = it.w, it.d
	local turn = (room.w * CELL >= room.d * CELL) ~= (w >= h)
	if turn then
		w, h = h, w
	end
	if room.w * CELL - w < 10.8 or room.d * CELL - h < 10.8 then
		return
	end
	local c = centre(room)
	room.island = { x0 = c.x - w / 2, z0 = c.z - h / 2, x1 = c.x + w / 2, z1 = c.z + h / 2 }
	room.islandWhat = what
	table.insert(room.items, { what = what, x = c.x, z = c.z, face = if turn then 1 else 0 })
end

local function kinds(d: Draft)
	local r = d.rng
	local used: { [string]: number } = {}
	for _, room in d.rooms do
		if room.kind == "?" then
			local near: { [string]: boolean } = {}
			for _, did in room.doors do
				local o = d.doors[did]
				near[d.rooms[if o.a == room.id then o.b else o.a].kind] = true
			end
			local best, score = "storeroom", math.huge
			local big = room.w * room.d >= 20
			for _, k in Rooms.drawn do
				if Rooms.fits(k, room.w, room.d) then
					local s = (used[k] or 0) * 3 + (near[k] and 6 or 0) + r:next() * 2
					if big and (k == "dining" or k == "gallery" or k == "music") then
						s -= 4
					end
					if s < score then
						best, score = k, s
					end
				end
			end
			room.kind = best
			used[best] = (used[best] or 0) + 1
		end
	end
end

export type Lane = { a: Walk.Pt, b: Walk.Pt }

-- Every line a walker may take through a room. Furniture has to stay off these.
function House.lanes(house: any, room: any): { Lane }
	local pts: { Walk.Pt } = {}
	local lanes: { Lane } = {}
	for _, did in room.doors do
		local door = house.doors[did]
		local p = Walk.inside(room, door)
		table.insert(pts, p)
		table.insert(lanes, { a = { x = door.x, z = door.z }, b = p })
	end
	if house.start and house.start.room == room.id then
		table.insert(pts, house.start)
	end
	if house.key and house.key.room == room.id then
		table.insert(pts, house.key)
	end
	if #pts == 1 then
		local b = room.island
		table.insert(pts, if b then { x = b.x0 - 1.9, z = b.z0 - 1.9 } else centre(room))
	end
	for i = 1, #pts do
		for j = i + 1, #pts do
			local p = pts[i]
			for _, q in Walk.cross(room.island, p, pts[j]) do
				table.insert(lanes, { a = p, b = q })
				p = q
			end
		end
	end
	return lanes
end

-- Walls of a room, cell by cell: the inner face point, the direction it looks, what is behind it.
local function walls(d: Draft, room: Room): { { x: number, z: number, face: number, beyond: number? } }
	local out = {}
	for ix = room.x, room.x + room.w - 1 do
		local cx = ix * CELL + CELL / 2
		table.insert(out, { x = cx, z = room.z * CELL, face = 0, beyond = at(d, ix, room.z - 1) })
		table.insert(out, { x = cx, z = (room.z + room.d) * CELL, face = 2, beyond = at(d, ix, room.z + room.d) })
	end
	for iz = room.z, room.z + room.d - 1 do
		local cz = iz * CELL + CELL / 2
		table.insert(out, { x = room.x * CELL, z = cz, face = 1, beyond = at(d, room.x - 1, iz) })
		table.insert(out, { x = (room.x + room.w) * CELL, z = cz, face = 3, beyond = at(d, room.x + room.w, iz) })
	end
	return out
end

local FACE = { [0] = { 0, 1 }, [1] = { 1, 0 }, [2] = { 0, -1 }, [3] = { -1, 0 } }
House.face = FACE

-- What a night adds to a floor: spots in a room that must stay free, wall spots that are taken, one wide free lane.
export type Extra = {
	points: { [number]: { Walk.Pt } }, -- by room: treasure, lever, traps
	keep: { Walk.Pt }, -- wall spots nothing may be put on
	route: { Walk.Pt }, -- the yarn: two bodies must fit past each other on it
}

-- Windows, furniture, lamps, pictures. Nothing here changes a route.
local function dress(d: Draft, house: House, extra: Extra?)
	local r = d.rng
	local WALL = 0.5
	for _, room in d.rooms do
		if room.closed or room.narrow then
			continue
		end
		local kind = Rooms.kinds[room.kind]
		local lanes = House.lanes(house, room)
		local wide: { Lane } = {}
		if extra then
			for _, p in extra.points[room.id] or {} do
				table.insert(wide, { a = p, b = p })
				for _, did in room.doors do
					local e = Walk.inside(room, d.doors[did])
					local last = e
					for _, q in Walk.cross(room.island, e, p) do
						table.insert(lanes, { a = last, b = q })
						last = q
					end
				end
			end
			if room.kind ~= "hall" then
				for i = 2, #extra.route do
					table.insert(wide, { a = extra.route[i - 1], b = extra.route[i] })
				end
			end
		end
		local spots = walls(d, room)
		local taken: { [any]: string } = {}
		local solid: { Walk.Box } = {}
		if room.island then
			local b = room.island
			table.insert(solid, { x0 = b.x0 - 3, z0 = b.z0 - 3, x1 = b.x1 + 3, z1 = b.z1 + 3 })
		end
		for _, did in room.doors do
			local door = d.doors[did]
			for _, s in spots do
				if math.abs(s.x - door.x) < 1 and math.abs(s.z - door.z) < 1 then
					taken[s] = "door"
				end
			end
		end
		if extra then
			for _, s in spots do
				for _, p in extra.keep do
					if math.abs(s.x - p.x) + math.abs(s.z - p.z) < 4 then
						taken[s] = "door"
					end
				end
			end
		end
		if room.kind == "entry" then
			for _, s in spots do
				if s.face == 0 and math.abs(s.x - house.start.x) < 6 then
					taken[s] = "door"
				end
			end
		end
		for _, s in spots do
			local b = s.beyond and d.rooms[s.beyond]
			local court = b ~= nil and b.kind == "court"
			if not taken[s] and (b == nil or court) and s.face ~= 0 or (court and not taken[s]) then
				if court or room.kind == "bay" or r:chance(kind.windows) then
					taken[s] = "window"
					table.insert(house.windows, { room = room.id, x = s.x, z = s.z, face = s.face, court = court })
				end
			end
		end
		local function clear(b: Walk.Box): boolean
			for _, l in lanes do
				if Walk.hits(l.a, l.b, b, 1.5) then
					return false
				end
			end
			for _, l in wide do
				if Walk.hits(l.a, l.b, b, 3.6) then
					return false
				end
			end
			for _, o in solid do
				if b.x0 < o.x1 and b.x1 > o.x0 and b.z0 < o.z1 and b.z1 > o.z0 then
					return false
				end
			end
			return true
		end
		local lit = false
		local function lamp(x: number, y: number, z: number, look: string, face: number)
			lit = true
			table.insert(
				house.lamps,
				{ id = #house.lamps + 1, room = room.id, x = x, y = y, z = z, look = look, face = face }
			)
		end
		if room.kind == "entry" and house.floor == 1 then
			-- the first thing within reach, beside the way out: nobody has to be told that lamps can be switched on
			for _, did in room.doors do
				local door = d.doors[did]
				for _, s in spots do
					local along = math.abs(s.x - door.x) + math.abs(s.z - door.z)
					if not lit and s.face ~= 0 and not taken[s] and math.abs(along - CELL) < 1 then
						local f = FACE[s.face]
						taken[s] = "lamp"
						lamp(
							door.x + math.sign(s.x - door.x) * 6 + f[1] * 0.7,
							6.2,
							door.z + math.sign(s.z - door.z) * 6 + f[2] * 0.7,
							"wall",
							s.face
						)
					end
				end
			end
		end
		local function place(what: string): boolean
			local it = Rooms.items[what]
			local list = r:shuffle(table.clone(spots))
			for _, s in list do
				if taken[s] == "door" or (taken[s] == "window" and it.h > 3.6) then
					continue
				end
				local f = FACE[s.face]
				for try = 1, 3 do
					local shift = if try == 1 then 0 else (r:next() - 0.5) * 5
					local along = shift
					local cx = s.x + f[1] * (WALL + it.d / 2) + f[2] * along
					local cz = s.z + f[2] * (WALL + it.d / 2) + f[1] * along
					local hx = if f[1] ~= 0 then it.d / 2 else it.w / 2
					local hz = if f[1] ~= 0 then it.w / 2 else it.d / 2
					local b = { x0 = cx - hx, z0 = cz - hz, x1 = cx + hx, z1 = cz + hz }
					-- stay inside this room
					if
						b.x0 >= room.x * CELL + WALL - 0.01
						and b.x1 <= (room.x + room.w) * CELL - WALL + 0.01
						and b.z0 >= room.z * CELL + WALL - 0.01
						and b.z1 <= (room.z + room.d) * CELL - WALL + 0.01
						and clear(b)
					then
						-- nothing tall in front of a window or a door next to this spot
						local bad = false
						for _, o in spots do
							if o.face == s.face and taken[o] and (taken[o] == "door" or it.h > 3.6) then
								local gap = math.abs(o.x - cx) * math.abs(f[2]) + math.abs(o.z - cz) * math.abs(f[1])
								if gap < it.w / 2 + 3.2 then
									bad = true
								end
							end
						end
						if not bad then
							table.insert(room.items, { what = what, x = cx, z = cz, face = s.face })
							table.insert(solid, { x0 = b.x0 - 0.3, z0 = b.z0 - 0.3, x1 = b.x1 + 0.3, z1 = b.z1 + 0.3 })
							for _, o in spots do
								if o.face == s.face and not taken[o] then
									local gap = math.abs(o.x - cx) * math.abs(f[2])
										+ math.abs(o.z - cz) * math.abs(f[1])
									if gap < it.w / 2 + 2 then
										taken[o] = if it.h > 5 then "tall" else "low"
									end
								end
							end
							if it.lamp and (not lit or r:chance(0.3)) then
								local side = (it.w / 2 - 0.9) * (if r:chance(0.5) then 1 else -1)
								lamp(cx + f[2] * side, it.h, cz + f[1] * side, "table", s.face)
							end
							return true
						end
					end
				end
			end
			return false
		end
		local area = room.w * room.d
		if room.kind == "hall" then
			-- wall lamps down the hall, then something at the far ends to look at
			local long = math.max(room.w, room.d)
			local horizontal = room.w >= room.d
			local step = 3
			local n = math.max(1, math.floor(long / step + 0.5))
			for i = 1, n do
				local want = (i - 0.5) / n * long * CELL + (if horizontal then room.x else room.z) * CELL
				local best, gap = nil, 9
				for _, s in spots do
					if (s.face == 0 or s.face == 2) == horizontal and not taken[s] then
						local g = math.abs((if horizontal then s.x else s.z) - want)
							+ (if (s.face >= 2) == (i % 2 == 0) then 0 else 2)
						if g < gap then
							best, gap = s, g
						end
					end
				end
				if best then
					local f = FACE[best.face]
					taken[best] = "lamp"
					lamp(best.x + f[1] * 0.7, 6.2, best.z + f[2] * 0.7, "wall", best.face)
				end
			end
			for _ = 1, math.max(1, long // 5) do
				place(r:pick(kind.wall))
			end
		else
			local n = math.min(math.max(area // 1.6, 3), #kind.wall)
			for i, what in kind.wall do
				if i <= n then
					place(what)
				end
			end
			if area >= 20 and #kind.wall > 0 then -- the great rooms repeat themselves along the walls
				for i = 1, 8 do
					place(kind.wall[(i - 1) % #kind.wall + 1])
				end
			end
		end
		if not lit then
			for _, s in r:shuffle(table.clone(spots)) do
				local f = FACE[s.face]
				if not taken[s] then
					taken[s] = "lamp"
					lamp(s.x + f[1] * 0.7, 6.2, s.z + f[2] * 0.7, "wall", s.face)
					break
				end
			end
		end
		if not lit then
			-- every wall is a door or a window: stand a lamp in a corner, at worst on the edge of a walk
			for _, near in { 1.5, 0 } do
				for _, c in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
					local m = centre(room)
					local x, z = m.x + c[1] * (room.w * CELL / 2 - 1.9), m.z + c[2] * (room.d * CELL / 2 - 1.9)
					local box = { x0 = x - 0.9, z0 = z - 0.9, x1 = x + 0.9, z1 = z + 0.9 }
					local ok = near > 0 and clear(box)
					if near == 0 then
						ok = true
						for _, o in solid do
							if box.x0 < o.x1 and box.x1 > o.x0 and box.z0 < o.z1 and box.z1 > o.z0 then
								ok = false
							end
						end
						for _, l in lanes do
							if Walk.hits(l.a, l.b, box, 1.2) then
								ok = false
							end
						end
					end
					if ok and not lit then
						lamp(x, 5.6, z, "floor", 0)
						table.insert(solid, { x0 = x - 1, z0 = z - 1, x1 = x + 1, z1 = z + 1 })
					end
				end
			end
		end
		local hang = if room.kind == "gallery" then 9 elseif room.kind == "hall" then 2 else 1
		for _, s in r:shuffle(table.clone(spots)) do
			if hang > 0 and (not taken[s] or taken[s] == "low") then
				hang -= 1
				local f = FACE[s.face]
				taken[s] = "picture"
				table.insert(house.pictures, {
					room = room.id,
					x = s.x + f[1] * 0.55,
					z = s.z + f[2] * 0.55,
					y = 6.4,
					face = s.face,
					size = 2.6 + r:next() * 1.4,
				})
			end
		end
	end
end

-- Which room a spot is in, or nil. Coordinates in studs.
function House.roomAt(house: any, x: number, z: number): any
	for _, room in house.rooms do
		if
			x >= room.x * CELL
			and x < (room.x + room.w) * CELL
			and z >= room.z * CELL
			and z < (room.z + room.d) * CELL
		then
			return room
		end
	end
	return nil
end

-- Half the width you can pass through.
function House.gap(look: string): number
	return if look == "open" then 4.5 elseif look == "arch" then 3 else 2.2
end

-- A wardrobe you can hide in: x, z = the middle of its back on the wall, face = where its doors look. Its own four sides count
-- as a wall: in there nobody sees you, touches you or breaks you, except whoever is in there, too.
export type Wardrobe = { id: number, x: number, z: number, face: number, room: number }
local HALF, DEEP = 2.3, 3.9
function House.isIn(w: Wardrobe, x: number, z: number): boolean
	local f = House.face[w.face]
	local out = (x - w.x) * f[1] + (z - w.z) * f[2]
	return out > 0 and out < DEEP and math.abs((x - w.x) * f[2]) + math.abs((z - w.z) * f[1]) < HALF
end

-- How many walls and shut doors lie on the straight line between two spots. 0 means you could see one from the other.
-- shut(doorId) says whether a door is closed.
function House.between(house: any, x0: number, z0: number, x1: number, z1: number, shut: ((number) -> boolean)?): number
	local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
	local n = math.max(1, math.ceil(len / 0.8))
	local room = House.roomAt(house, x0, z0)
	local count = 0
	for _, w in house.wardrobes or {} do
		if House.isIn(w, x0, z0) ~= House.isIn(w, x1, z1) then
			count += 1
		end
	end
	for i = 1, n do
		local k = i / n
		local x, z = x0 + (x1 - x0) * k, z0 + (z1 - z0) * k
		if
			room
			and x >= room.x * CELL
			and x < (room.x + room.w) * CELL
			and z >= room.z * CELL
			and z < (room.z + room.d) * CELL
		then
			continue
		end
		local other = House.roomAt(house, x, z)
		if other == room then
			continue
		end
		local through = false
		if room and other then
			for _, id in room.doors do
				local d = house.doors[id]
				if
					(d.a == other.id or d.b == other.id)
					and math.abs((x - d.x) * d.nz) + math.abs((z - d.z) * d.nx) < House.gap(d.style)
				then
					through = d.style ~= "door" or not (shut and shut(id))
				end
			end
			if not through and (room.kind == "court" or other.kind == "court") then
				through = room.kind == other.kind
				local inner = if room.kind == "court" then other else room
				for _, w in house.windows do
					if w.room == inner.id and w.court and math.abs(w.x - x) + math.abs(w.z - z) < 5 then
						through = true
					end
				end
			end
		end
		if not through then
			count += 1
		end
		room = other
	end
	return count
end

House.centre = centre
House.shared = shared
House.put = put
House.free = free
House.attach = attach
House.kindsOf = kinds
House.seat = island
House.dress = dress
return House
