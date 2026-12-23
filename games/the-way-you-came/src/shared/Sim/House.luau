--!strict
--!optimize 2
--!native
-- Builds one floor from a seed. Everything is in studs from the floor's own corner; the way in is always at
-- z = 0 and nothing lies south of it, so floors can be stacked on top of a staircase.
-- plan -> halls -> stairs near the start -> a wing with one way in and the key at its end -> side rooms -> furniture
local Rng = require("./Rng")
local Rooms = require("./Rooms")
local Walk = require("./Walk")

local CELL = 10
local STAIR_W, STAIR_D, STAIR_TOP = 3, 4, 26

export type Item = { what: string, x: number, z: number, face: number, y: number? } -- face: 0 n, 1 e, 2 s, 3 w (where its front looks)
export type Room = {
	id: number,
	kind: string,
	x: number, -- cells
	z: number,
	w: number,
	d: number,
	doors: { number },
	wing: boolean,
	closed: boolean?, -- you cannot walk through it (courtyard, stairs)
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
	style: string, -- door, arch, open
	wing: boolean, -- the only way into a wing, or inside it
	lock: string?, -- "stairs" needs the key, "bolt" opens from side b only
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
	finds: { { room: number, x: number, z: number } },
	start: { room: number, x: number, z: number },
	key: { room: number, x: number, z: number },
	exit: { room: number, x: number, z: number },
	stair: { x: number, z: number, topX: number, topZ: number },
	solved: Walk.Run,
	tries: number,
}

local House = {}
House.Stair = { w = STAIR_W * CELL, d = STAIR_D * CELL, topX = STAIR_TOP }
House.plans = { "court", "spine", "twin", "suite", "cross", "great" }

-- What is asked of a floor. Margin: seconds a calm walker has to spare. Trip: seconds in and out of the dead end.
function House.want(floor: number): { margin: number, trip: number, rooms: number, size: number }
	local s = math.clamp((floor - 1) / 20, 0, 1)
	local margin = math.max(8, 30 - 1.1 * (floor - 1))
	return {
		margin = margin,
		trip = math.min(60 - margin - 1, 15 + 1.7 * (floor - 1)),
		rooms = math.floor(4 + 16 * s),
		size = s,
	}
end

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

-- pick: "mid" for the middle of the shared wall, "any" for a random spot, or a number: the spot nearest that coordinate
local function link(d: Draft, a: Room, b: Room, style: string, pick: any): Door?
	local spots = shared(a, b)
	if a.kind == "stairwell" or b.kind == "stairwell" then
		-- the steps run along the north wall, so no door there
		local st = if a.kind == "stairwell" then a else b
		local keep: { { number } } = {}
		for _, s in spots do
			if s[2] < (st.z + st.d - 1) * CELL then
				table.insert(keep, s)
			end
		end
		spots = keep
	end
	if #spots == 0 then
		return nil
	end
	local s: { number } = spots[(#spots + 1) // 2]
	if pick == "any" then
		s = d.rng:pick(spots) :: any
	elseif type(pick) == "number" then
		for _, o in spots do
			local va, vb = if o[3] ~= 0 then o[2] else o[1], if s[3] ~= 0 then s[2] else s[1]
			if math.abs(va - pick) < math.abs(vb - pick) then
				s = o
			end
		end
	end
	local id = #d.doors + 1
	local door: Door = {
		id = id,
		a = a.id,
		b = b.id,
		x = s[1],
		z = s[2],
		nx = s[3],
		nz = s[4],
		style = style,
		wing = a.wing or b.wing,
	}
	d.doors[id] = door
	table.insert(a.doors, id)
	table.insert(b.doors, id)
	return door
end

local function style(d: Draft, a: Room, b: Room): string
	local halls = (a.kind == "hall" and 1 or 0) + (b.kind == "hall" and 1 or 0)
	if halls == 2 then
		return "open"
	end
	return if d.rng:chance(if halls == 1 then 0.62 else 0.45) then "door" else "arch"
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

local function hall(d: Draft, x: number, z: number, w: number, h: number): Room
	return put(d, "hall", x, z, w, h)
end

type Plan = (d: Draft, k: number) -> (Room, { Room }) -- start room, rooms the wing may grow from

local plans: { [string]: Plan } = {}

-- Halls round a courtyard: you see across to where you were.
plans.court = function(d: Draft, k: number): (Room, { Room })
	local r = d.rng
	local w, h = 5 + r:int(0, 1) + math.floor(4 * k), 4 + r:int(0, 1) + math.floor(4 * k)
	local s = put(d, "entry", 0, 0, 2, 2)
	local x0 = -r:int(1, w - 1)
	local south = hall(d, x0, 2, w + 2, 1)
	local north = hall(d, x0, 3 + h, w + 2, 1)
	local west = hall(d, x0, 3, 1, h)
	local east = hall(d, x0 + w + 1, 3, 1, h)
	local c = put(d, "court", x0 + 1, 3, w, h)
	c.closed = true
	link(d, s, south, "arch", "any")
	for _, side in { west, east } do
		link(d, south, side, "open", "mid")
		link(d, side, north, "open", "mid")
	end
	return s, { north, west, east }
end

-- One very long hall with a row of rooms beside it that open into each other.
plans.spine = function(d: Draft, k: number): (Room, { Room })
	local r = d.rng
	local len = 8 + r:int(0, 2) + math.floor(7 * k)
	local s = put(d, "entry", 0, 0, 2, 2)
	local x = r:int(0, 1)
	local long = hall(d, x, 2, 1, len)
	link(d, s, long, "arch", "any")
	local left = r:chance(0.5)
	local z = 2 + r:int(0, 1)
	local before: Room? = nil
	local row: { Room } = {}
	while z < 2 + len - 1 do
		local w, h = r:int(2, 3), r:int(2, 4)
		h = math.min(h, 2 + len - z)
		if h < 2 then
			break
		end
		local room = put(d, "?", if left then x - w else x + 1, z, w, h)
		if before then
			link(
				d,
				before,
				room,
				if r:chance(0.4) then "door" else "arch",
				(if left then x - 1 else x + 1) * CELL + CELL / 2
			)
		end
		table.insert(row, room)
		before = room
		z += h
	end
	for i, room in row do
		if i == 1 or i == #row or r:chance(0.35) then
			link(d, room, long, if r:chance(0.6) then "door" else "arch", "any")
		end
	end
	return s, { row[#row], long, row[math.max(1, #row - 1)] }
end

-- Two long halls side by side, joined at both ends and once in between.
plans.twin = function(d: Draft, k: number): (Room, { Room })
	local r = d.rng
	local gap, len = r:int(3, 4), 7 + r:int(0, 2) + math.floor(6 * k)
	local s = put(d, "entry", 0, 0, 2, 2)
	local x0 = -r:int(0, 2)
	local a = hall(d, x0, 2, 1, len)
	local b = hall(d, x0 + gap + 1, 2, 1, len)
	local low = hall(d, x0 + 1, 2, gap, 1)
	local high = hall(d, x0 + 1, 1 + len, gap, 1)
	link(d, s, if x0 == 0 and r:chance(0.5) then a else low, "arch", "any")
	link(d, a, low, "open", "mid")
	link(d, low, b, "open", "mid")
	link(d, a, high, "open", "mid")
	link(d, high, b, "open", "mid")
	local z = 3
	local last = 1 + len
	while z < last do
		local h = math.min(r:int(2, 4), last - z)
		if last - z - h == 1 then
			h += 1
		end
		local room = put(d, "?", x0 + 1, z, gap, h)
		link(d, room, a, style(d, room, a), "any")
		if r:chance(0.6) then
			link(d, room, b, style(d, room, b), "any")
		end
		z += h
	end
	return s, { high, b, a }
end

-- No halls at all: room behind room, the doorways in line.
plans.suite = function(d: Draft, k: number): (Room, { Room })
	local r = d.rng
	local nx, nz = r:int(2, 3), 3 + math.floor(2 * k + r:next())
	local ws, hs = {}, {}
	for i = 1, nx do
		ws[i] = r:int(2, 3)
	end
	for i = 1, nz do
		hs[i] = r:int(2, 3)
	end
	hs[1] = 2
	local cells: { { Room } } = {}
	local x = 0
	for i = 1, nx do
		cells[i] = {}
		local z = 0
		for j = 1, nz do
			cells[i][j] = put(d, if i == 1 and j == 1 then "entry" else "?", x, z, ws[i], hs[j])
			z += hs[j]
		end
		x += ws[i]
	end
	for i = 1, nx do
		for j = 1, nz do
			if j < nz then
				link(d, cells[i][j], cells[i][j + 1], if r:chance(0.3) then "door" else "arch", "mid")
			end
			if i < nx and (j == 1 or j == nz or r:chance(0.55)) then
				link(d, cells[i][j], cells[i + 1][j], if r:chance(0.4) then "door" else "arch", "mid")
			end
		end
	end
	return cells[1][1], { cells[nx][nz], cells[1][nz], cells[nx][nz - 1] }
end

-- Two halls that cross, with rooms in the corners that let you cut through.
plans.cross = function(d: Draft, k: number): (Room, { Room })
	local r = d.rng
	local up, side = 3 + r:int(0, 1) + math.floor(2 * k), 3 + r:int(0, 1) + math.floor(3 * k)
	local s = put(d, "entry", 0, 0, 2, 2)
	local x = r:int(0, 1)
	local south = hall(d, x, 2, 1, up)
	local mid = hall(d, x - side, 2 + up, side * 2 + 1, 1)
	local north = hall(d, x, 3 + up, 1, up + 1)
	link(d, s, south, "arch", "any")
	link(d, south, mid, "open", "mid")
	link(d, mid, north, "open", "mid")
	for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local w, h = r:int(2, 3), math.min(3, up)
		local rx = if q[1] < 0 then x - w else x + 1
		local rz = if q[2] < 0 then 2 + up - h else 3 + up
		if (q[1] == 1 and q[2] == -1) or r:chance(0.75) then
			local room = put(d, "?", rx, rz, w, h)
			local arm = if q[2] < 0 then south else north
			link(d, room, mid, style(d, room, mid), "any")
			link(d, room, arm, style(d, room, arm), "any")
		end
	end
	return s, { north, mid, mid }
end

-- One room that is far too large, and smaller ones all the way round it.
plans.great = function(d: Draft, k: number): (Room, { Room })
	local r = d.rng
	local w, h = 4 + math.floor(k + r:next()), 5 + math.floor(2 * k)
	local s = put(d, "entry", 0, 0, 2, 2)
	local x0 = -r:int(1, w - 2)
	local south = hall(d, x0, 2, w, 1)
	local hallRoom = put(d, "?", x0, 3, w, h)
	local left = r:chance(0.5)
	link(d, s, south, "arch", "any")
	link(d, south, hallRoom, "arch", "mid")
	local before = south
	local z, rx = 2, 0
	local rowW = r:int(2, 3)
	rx = if left then x0 - rowW else x0 + w
	local top = 3 + h
	local last = before
	while z < top do
		local rh = math.min(r:int(2, 3), top - z)
		if top - z - rh == 1 then
			rh += 1
		end
		local room = put(d, "?", rx, z, rowW, rh)
		link(d, last, room, if r:chance(0.4) then "door" else "arch", "any")
		last = room
		z += rh
	end
	local north = hall(d, math.min(x0, rx), top, w + rowW, 1)
	link(d, last, north, "arch", "any")
	link(d, hallRoom, north, "arch", "mid")
	return s, { north, last, hallRoom }
end

local function centre(room: Room): Walk.Pt
	return { x = (room.x + room.w / 2) * CELL, z = (room.z + room.d / 2) * CELL }
end

-- Grows a branch with one way in, long enough that `trip` seconds pass between going in and coming out.
local function wing(d: Draft, from: Room, trip: number, speed: number): (Room?, number)
	local r = d.rng
	local want = (trip - 1.5) * speed / 2
	local cur, first = from, nil :: Door?
	local spent = 0
	local wasHall = from.kind == "hall"
	for _ = 1, 14 do
		local left = want - spent
		local room: Room? = nil
		local last = left < 48
		local sides = r:shuffle({ 1, 2, 3, 4 })
		if last or wasHall and r:chance(0.55) then
			local w, h = r:int(2, 3), r:int(2, 3)
			if last and r:chance(0.5) then
				w, h = 2, 2
			end
			room = attach(d, cur, w, h, true, sides)
			wasHall = false
		else
			local len = math.clamp(math.floor(left / CELL * r:next()) + 3, 3, 9)
			for _, sd in sides do
				local vertical = sd == 1 or sd == 3
				-- mostly run away from the room we came from, sometimes along it
				if r:chance(0.3) then
					vertical = not vertical
				end
				room = attach(d, cur, if vertical then 1 else len, if vertical then len else 1, true, { sd })
				if room then
					room.kind = "hall"
					break
				end
			end
			wasHall = true
		end
		if not room then
			return nil, 0
		end
		local st = if room.kind == "hall" and cur.kind == "hall"
			then "open"
			elseif room.kind == "hall" or cur.kind == "hall" then (if r:chance(0.7) then "door" else "arch")
			else (if r:chance(0.4) then "door" else "arch")
		local door = link(d, cur, room, st, "any")
		if not door then
			return nil, 0
		end
		door.wing = true
		if not first then
			first = door
		end
		local c = centre(room)
		local f = first :: Door
		local house = { rooms = d.rooms, doors = d.doors }
		local entry = if f.a == from.id then d.rooms[f.b] else d.rooms[f.a]
		local route = Walk.route(house, entry.id, { x = f.x, z = f.z }, room.id, c)
		spent = 0
		if route then
			spent = route.length
			for _, w in route.ways do
				spent += (w.wait or 0) * speed
			end
		end
		cur = room
		if last and spent >= want - 34 then
			if spent > want + 6 then
				return nil, 0
			end
			return room, spent
		end
	end
	return nil, 0
end

-- Rooms by how far they are from `from`, counted in doors.
local function steps(d: Draft, from: Room): { [number]: number }
	local out = { [from.id] = 0 }
	local queue = { from.id }
	local i = 1
	while queue[i] do
		local id = queue[i]
		i += 1
		for _, did in d.rooms[id].doors do
			local o = d.doors[did]
			local n = if o.a == id then o.b else o.a
			if out[n] == nil then
				out[n] = out[id] + 1
				table.insert(queue, n)
			end
		end
	end
	return out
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

local function loops(d: Draft): number
	-- doors beyond what a tree needs, counted over the rooms you can walk
	local n = 0
	for _, room in d.rooms do
		if not room.closed then
			n += 1
		end
	end
	local e = 0
	for _, door in d.doors do
		if not d.rooms[door.a].closed and not d.rooms[door.b].closed then
			e += 1
		end
	end
	return e - n + 1
end
House.loops = loops

local function finish(
	d: Draft,
	plan: string,
	startRoom: Room,
	startAt: Walk.Pt,
	stair: Room,
	exitDoor: Door,
	keyRoom: Room,
	look: any,
	tries: number
): House
	return {
		seed = look.seed,
		floor = d.floor,
		plan = plan,
		mood = look.mood,
		papers = look.papers,
		margin = House.want(d.floor).margin,
		rooms = d.rooms,
		doors = d.doors,
		lamps = {},
		windows = {},
		pictures = {},
		finds = {},
		start = { room = startRoom.id, x = startAt.x, z = startAt.z },
		key = { room = keyRoom.id, x = centre(keyRoom).x, z = centre(keyRoom).z },
		exit = { room = if exitDoor.a == stair.id then exitDoor.b else exitDoor.a, x = 0, z = 0 },
		stair = {
			x = stair.x * CELL,
			z = stair.z * CELL,
			topX = stair.x * CELL + STAIR_TOP,
			topZ = (stair.z + STAIR_D) * CELL,
		},
		solved = nil :: any,
		tries = tries,
	}
end

-- The key must not stand inside an island: move it to the free side nearest the door.
local function seatKey(d: Draft, house: House)
	local room = d.rooms[house.key.room]
	room.island = nil
	room.islandWhat = nil
end

local function stairDoor(d: Draft, near: Room, stair: Room): Door?
	local door = link(d, near, stair, "door", "any")
	if door then
		door.lock = "stairs"
	end
	return door
end

-- Floor 1 is always the same idea: a walk round a courtyard into a glass room, from which you see the way you came.
local function first(d: Draft, look: any): House
	local flip = look.flip
	local W = 9
	local function X(x: number, w: number): number
		return if flip then W - x - w else x
	end
	local s = put(d, "entry", X(3, 3), 0, 3, 2)
	local south = put(d, "hall", 0, 2, 9, 1)
	local west = put(d, "hall", X(0, 1), 3, 1, 4)
	local lib = put(d, "library", X(-2, 3), 7, 3, 4)
	local north = put(d, "hall", X(1, 8), 10, 8, 1)
	local east = put(d, "hall", X(8, 1), 3, 1, 7)
	local bay = put(d, "bay", X(3, 3), 8, 3, 2, true)
	local study = put(d, "study", X(5, 2), 11, 2, 2)
	local court = {
		put(d, "court", X(1, 7), 3, 7, 5),
		put(d, "court", X(1, 2), 8, 2, 2),
		put(d, "court", X(6, 2), 8, 2, 2),
	}
	for _, c in court do
		c.closed = true
	end
	local stair = put(d, "stairwell", X(9, STAIR_W), 0, STAIR_W, STAIR_D)
	stair.closed = true
	link(d, s, south, "open", "mid")
	link(d, south, west, "open", "mid")
	link(d, west, lib, "door", "mid")
	link(d, lib, north, "door", "mid")
	link(d, north, bay, "door", "mid")
	link(d, north, study, "arch", "mid")
	link(d, north, east, "open", "mid")
	local bolt = link(d, south, east, "door", "mid") :: Door
	bolt.lock = "bolt"
	local exitDoor = stairDoor(d, south, stair) :: Door
	exitDoor.z = 25
	local startAt = { x = 45, z = 3 }
	local house = finish(d, "first", s, startAt, stair, exitDoor, bay, look, 1)
	-- beside the window, so that nothing stands between you and the way you came
	house.key.x += if flip then -12 else 12
	house.key.z = 87
	local e = Walk.inside(south, exitDoor)
	house.exit.x, house.exit.z = e.x, e.z
	house.solved = Walk.solve(house, look.speed, look.delay, look.touch) :: Walk.Run
	return house
end

export type Options = {
	seed: number,
	floor: number,
	speed: number,
	delay: number,
	touch: number,
	last: { mood: string, plan: string }?,
}

function House.generate(o: Options): House
	local rng = Rng.new(o.seed)
	local moods: { string }, planNames: { string } = {}, {}
	for _, m in Rooms.moods do
		if not (o.last and o.last.mood == m) then
			table.insert(moods, m)
		end
	end
	for _, p in House.plans do
		if not (o.last and o.last.plan == p) and not (o.floor == 2 and p == "court") then
			table.insert(planNames, p)
		end
	end
	local papers = rng:shuffle(table.clone(Rooms.papers))
	local look = {
		seed = o.seed,
		mood = if o.floor == 1 then "moss" else rng:pick(moods),
		papers = papers,
		flip = rng:chance(0.5),
		speed = o.speed,
		delay = o.delay,
		touch = o.touch,
	}
	local want = House.want(o.floor)
	local house: House? = nil
	local draft: Draft? = nil
	if o.floor == 1 then
		draft = { rng = rng, rooms = {}, doors = {}, grid = {}, floor = 1 }
		house = first(draft :: Draft, look)
	else
		local plan = rng:pick(planNames) :: string
		for try = 1, 200 do
			local d: Draft = { rng = rng, rooms = {}, doors = {}, grid = {}, floor = o.floor }
			local s, anchors = plans[plan](d, want.size)
			-- the next stairs, close to where you came in
			local far = steps(d, s)
			local order: { Room } = {}
			for _, room in d.rooms do
				if not room.closed and room.id ~= s.id and far[room.id] and far[room.id] <= 2 then
					table.insert(order, room)
				end
			end
			rng:shuffle(order)
			table.sort(order, function(a, b)
				return far[a.id] < far[b.id]
			end)
			local stair: Room? = nil
			local exitDoor: Door? = nil
			for _, room in order do
				local st = attach(d, room, STAIR_W, STAIR_D, false, rng:shuffle({ 1, 2, 4, 3 }))
				if st then
					st.kind = "stairwell"
					st.closed = true
					exitDoor = stairDoor(d, room, st)
					if exitDoor then
						stair = st
						break
					end
					-- only its north end touches this room: take it away again
					d.rooms[st.id] = nil
					for key, id in d.grid do
						if id == st.id then
							d.grid[key] = nil
						end
					end
				end
			end
			if not stair or not exitDoor then
				continue
			end
			local slackUp = if try < 60 then 9 elseif try < 120 then 18 else 60
			local keyRoom: Room? = nil
			-- later tries ask for a shorter wing, so a cramped plan still ends up with a house
			local trip = want.trip * (if try < 40 then 1 else math.max(0.5, 1 - (try - 40) / 160)) - rng:next() * 3
			keyRoom = wing(d, anchors[(try - 1) % #anchors + 1], trip, o.speed)
			if not keyRoom then
				continue
			end
			local startAt = { x = (s.x + s.w / 2) * CELL, z = 3 }
			if s.kind == "entry" and s.w == 2 then
				startAt.x = s.x * CELL + CELL / 2
			end
			local h = finish(d, plan, s, startAt, stair :: Room, exitDoor :: Door, keyRoom :: Room, look, try)
			local e = Walk.inside(d.rooms[h.exit.room], exitDoor :: Door)
			h.exit.x, h.exit.z = e.x, e.z
			local function good(): boolean
				local run = Walk.solve(h, o.speed, o.delay, o.touch + 0.4, want.margin)
				if not run then
					return false
				end
				h.solved = run
				return run.slack >= want.margin
					and run.slack <= want.margin + slackUp + math.max(0, 8 - o.floor) * 2
					and loops(d) >= 1
			end
			if not good() then
				continue -- cheap look before the rest is built
			end
			-- side rooms: places to look, places to step aside
			for _ = 1, want.rooms do
				local list: { Room } = {}
				for _, room in d.rooms do
					if not room.closed and room.id ~= (keyRoom :: Room).id and room.id ~= s.id then
						table.insert(list, room)
					end
				end
				local to: Room = rng:pick(list)
				local w, deep = rng:int(2, 3), rng:int(2, 4)
				if rng:chance(0.5) then
					w, deep = deep, w
				end
				local room = attach(d, to, w, deep, to.wing, rng:shuffle({ 1, 2, 3, 4 }))
				if room then
					link(d, to, room, style(d, to, room), "any")
					for _, other in d.rooms do
						if
							other.id ~= room.id
							and other.id ~= to.id
							and not other.closed
							and other.wing == room.wing
							and other.id ~= (keyRoom :: Room).id
							and other.id ~= s.id
							and #shared(room, other) > 0
							and rng:chance(0.4)
						then
							link(d, room, other, style(d, room, other), "any")
							break
						end
					end
				end
			end
			kinds(d)
			for _, room in d.rooms do
				if room.id ~= (keyRoom :: Room).id then
					island(room)
				end
			end
			seatKey(d, h)
			if good() then
				house, draft = h, d
				break
			end
		end
	end
	local h = assert(house, "no house for seed " .. o.seed .. " floor " .. o.floor)
	local d = draft :: Draft
	dress(d, h)
	-- a small thing in some dead ends that are not the key's
	for _, room in d.rooms do
		if
			not room.closed
			and #room.doors == 1
			and room.id ~= h.key.room
			and room.id ~= h.start.room
			and #h.finds < 3
		then
			local c = centre(room)
			if room.island then
				c = { x = room.island.x0 - 1.9, z = room.island.z0 - 1.9 }
			end
			table.insert(h.finds, { room = room.id, x = c.x, z = c.z })
		end
	end
	return h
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

-- How many walls and shut doors lie on the straight line between two spots. 0 means you could see one from the other.
-- shut(doorId) says whether a door is closed.
function House.between(house: any, x0: number, z0: number, x1: number, z1: number, shut: ((number) -> boolean)?): number
	local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
	local n = math.max(1, math.ceil(len / 0.8))
	local room = House.roomAt(house, x0, z0)
	local count = 0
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
