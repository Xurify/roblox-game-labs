--!strict
-- Pure map layouts: a 3x2 grid of rooms over two floors. The server builds geometry
-- from these tables; the crowd and bots path over the nav graph derived from them.
-- Coordinates of POIs, terminals and so on are cell-local offsets (-20..20).

export type Zone = "public" | "staff" | "security" | "vip"
export type Side = "north" | "south" | "east" | "west"

export type Poi = {
	x: number,
	z: number,
	kind: string,
	slots: number,
	at: { { number } }?, -- explicit standing spots (cell-local); default is an arc facing the room centre
}
export type Room = {
	id: string,
	name: string,
	col: number,
	row: number,
	floor: number,
	zone: Zone,
	kind: string, -- "room" | "hall" | "balcony"
	cx: number?, -- nav centre (cell-local) when it is not the cell centre
	cz: number?,
	minX: number?, -- cell-local bounds when two rooms share a cell (the hall balconies)
	maxX: number?,
	rise: number?, -- height above the storey floor (the stair landing)
	spreadX: number?, -- half extents for free-standing guests in narrow rooms
	spreadZ: number?,
	pois: { Poi },
}
export type Door = { a: string, b: string, at: number? } -- at: offset along the shared wall
export type Stair = { lower: string, upper: string, side: Side }
export type Spot = { room: string, x: number, z: number }
-- A double-height grand hall: one ground room, two balconies, an imperial stair between them.
export type Hall = { room: string, landing: string, west: string, east: string }
export type Terminal = { room: string, x: number, z: number, yield: number }

export type MapDef = {
	id: string,
	name: string,
	blurb: string,
	cols: number,
	rows: number,
	cell: number,
	floorHeight: number,
	originX: number,
	originZ: number,
	rooms: { Room },
	doors: { Door },
	stairs: { Stair },
	hall: Hall,
	terminals: { Terminal },
	vault: Spot,
	bonusVault: Spot,
	extracts: { Spot },
	spawnRooms: { string },
	palette: { floor: { number }, wall: { number }, trim: { number }, accent: { number } },
	unlockDay: number,
}

local Maps = {}

-- The broad stair landing at the foot of the colossus.
local function landing(name: string): Room
	return {
		id = "landing",
		name = name,
		col = 2,
		row = 1,
		floor = 0,
		zone = "public",
		kind = "balcony",
		cz = -25,
		rise = 8,
		spreadX = 8,
		spreadZ = 1.4,
		pois = {
			{ x = -11, z = -31, kind = "overlook", slots = 2, at = { { -10, -28 }, { -13, -28.4 } } },
			{ x = 11, z = -31, kind = "overlook", slots = 2, at = { { 10, -28 }, { 13, -28.4 } } },
		},
	}
end

local function poi(x: number, z: number, kind: string, slots: number?): Poi
	return { x = x, z = z, kind = kind, slots = slots or 3 }
end

-- The two balconies over the grand hall share one cell; each is a 7-stud gallery along a side wall.
local function balcony(id: string, name: string, side: number): Room
	return {
		id = id,
		name = name,
		col = 2,
		row = 1,
		floor = 1,
		zone = "public",
		kind = "balcony",
		cx = 16.5 * side,
		cz = 4,
		spreadX = 1.6,
		spreadZ = 9,
		minX = if side < 0 then -20 else 0,
		maxX = if side < 0 then 0 else 20,
		pois = {
			{
				x = 13.6 * side,
				z = 11,
				kind = "overlook",
				slots = 2,
				at = { { 15 * side, 9 }, { 15 * side, 13 } },
			},
		},
	}
end

Maps.Glasshouse = {
	id = "glasshouse",
	name = "The Glasshouse",
	blurb = "A deco museum on gala night. The safe sits under the bronze giant.",
	cols = 3,
	rows = 2,
	cell = 40,
	floorHeight = 16,
	originX = 0,
	originZ = 0,
	unlockDay = 0,
	palette = { floor = { 214, 204, 186 }, wall = { 236, 232, 222 }, trim = { 46, 92, 74 }, accent = { 222, 170, 70 } },
	rooms = {
		{
			id = "lobby",
			name = "Lobby",
			col = 1,
			row = 1,
			floor = 0,
			zone = "public",
			kind = "room",
			pois = { poi(10, 10, "sofa"), poi(-6, -10, "plant", 2), poi(10, -10, "desk") },
		},
		{
			id = "atrium",
			name = "Grand Hall",
			col = 2,
			row = 1,
			floor = 0,
			zone = "public",
			kind = "hall",
			cz = 6,
			pois = {
				poi(14, -11, "quartet", 4),
				poi(14, 14, "champagne"),
				poi(-14, 14, "table"),
			},
		},
		{
			id = "gallery",
			name = "Gallery",
			col = 3,
			row = 1,
			floor = 0,
			zone = "public",
			kind = "room",
			pois = { poi(-10, -12, "art", 2), poi(10, -12, "art", 2), poi(12, 10, "statue"), poi(-12, 10, "bench") },
		},
		{
			id = "kitchen",
			name = "Kitchen",
			col = 1,
			row = 2,
			floor = 0,
			zone = "staff",
			kind = "room",
			pois = { poi(-10, -10, "counter"), poi(10, 10, "stove"), poi(-10, 10, "counter") },
		},
		{
			id = "bar",
			name = "Fern Bar",
			col = 2,
			row = 2,
			floor = 0,
			zone = "public",
			kind = "room",
			pois = { poi(-10, -10, "bar", 4), poi(10, -10, "table"), poi(-10, 5, "table") },
		},
		{
			id = "secoffice",
			name = "Security Office",
			col = 3,
			row = 2,
			floor = 0,
			zone = "security",
			kind = "room",
			pois = { poi(7, 7, "desk"), poi(-10, 10, "lockers", 2), poi(-10, -10, "monitors") },
		},
		{
			id = "cafe",
			name = "Mezzanine Cafe",
			col = 1,
			row = 1,
			floor = 1,
			zone = "public",
			kind = "room",
			pois = { poi(10, -10, "table"), poi(10, 10, "table"), poi(-6, 10, "plant", 2) },
		},
		landing("The Colossus"),
		balcony("westbal", "West Balcony", -1),
		balcony("eastbal", "East Balcony", 1),
		{
			id = "vip",
			name = "VIP Terrace",
			col = 3,
			row = 1,
			floor = 1,
			zone = "vip",
			kind = "room",
			pois = { poi(-10, -10, "sofa"), poi(-10, 10, "sofa"), poi(10, 10, "bar", 3) },
		},
		{
			id = "staffq",
			name = "Staff Quarters",
			col = 1,
			row = 2,
			floor = 1,
			zone = "staff",
			kind = "room",
			pois = { poi(-10, -10, "lockers", 2), poi(-10, 10, "table"), poi(10, 10, "bench") },
		},
		{
			id = "ballroom",
			name = "Ballroom",
			col = 2,
			row = 2,
			floor = 1,
			zone = "public",
			kind = "room",
			pois = {
				poi(0, -13, "piano", 4),
				poi(-15, -5, "champagne", 2),
				poi(15, -5, "table", 2),
				poi(8, 6, "dance", 4),
				poi(-6, 7, "dance", 4),
			},
		},
		{
			id = "server",
			name = "Server Room",
			col = 3,
			row = 2,
			floor = 1,
			zone = "security",
			kind = "room",
			pois = { poi(-10, -10, "rack", 2), poi(-10, 10, "rack", 2), poi(5, -12, "monitors") },
		},
	},
	doors = {
		{ a = "lobby", b = "atrium" },
		{ a = "atrium", b = "gallery" },
		{ a = "lobby", b = "kitchen" },
		{ a = "atrium", b = "bar" },
		{ a = "gallery", b = "secoffice" },
		{ a = "kitchen", b = "bar" },
		{ a = "bar", b = "secoffice" },
		{ a = "cafe", b = "westbal" },
		{ a = "eastbal", b = "vip" },
		{ a = "cafe", b = "staffq" },
		{ a = "westbal", b = "ballroom", at = -16.5 },
		{ a = "eastbal", b = "ballroom", at = 16.5 },
		{ a = "staffq", b = "ballroom" },
		{ a = "ballroom", b = "server" },
		{ a = "vip", b = "server" },
	},
	stairs = {
		{ lower = "lobby", upper = "cafe", side = "west" },
		{ lower = "bar", upper = "ballroom", side = "south" },
		{ lower = "secoffice", upper = "server", side = "east" },
	},
	hall = { room = "atrium", landing = "landing", west = "westbal", east = "eastbal" },
	terminals = {
		{ room = "atrium", x = -12, z = -10, yield = 1 },
		{ room = "gallery", x = 0, z = -16, yield = 1 },
		{ room = "bar", x = 12, z = -16, yield = 1 },
		{ room = "cafe", x = 5, z = -16, yield = 1 },
		{ room = "ballroom", x = 15, z = 5, yield = 1 },
		{ room = "kitchen", x = -15, z = 0, yield = 2 },
		{ room = "staffq", x = 14, z = -12, yield = 2 },
		{ room = "secoffice", x = 2, z = 16, yield = 2 },
		{ room = "server", x = -4, z = 16, yield = 2 },
		{ room = "vip", x = 13, z = -10, yield = 2 },
	},
	vault = { room = "landing", x = 0, z = -31.5 },
	bonusVault = { room = "vip", x = 15, z = 2 },
	extracts = { { room = "lobby", x = 0, z = -15 }, { room = "vip", x = 0, z = -15 } },
	spawnRooms = { "atrium", "lobby", "gallery", "bar", "cafe", "ballroom" },
} :: MapDef

Maps.Observatory = {
	id = "observatory",
	name = "Meridian Observatory",
	blurb = "A night-sky museum. The vault sits beside the great telescope, upstairs.",
	cols = 3,
	rows = 2,
	cell = 40,
	floorHeight = 16,
	originX = 320,
	originZ = 0,
	unlockDay = 4,
	palette = { floor = { 60, 66, 92 }, wall = { 196, 200, 214 }, trim = { 34, 40, 70 }, accent = { 120, 190, 255 } },
	rooms = {
		{
			id = "foyer",
			name = "Star Foyer",
			col = 1,
			row = 2,
			floor = 0,
			zone = "public",
			kind = "room",
			pois = { poi(-10, -10, "desk"), poi(-10, 10, "bench"), poi(10, 10, "plant", 2) },
		},
		{
			id = "archive",
			name = "Star Archive",
			col = 1,
			row = 1,
			floor = 0,
			zone = "staff",
			kind = "room",
			pois = { poi(10, -10, "shelf", 2), poi(10, 10, "table"), poi(0, -14, "shelf", 2) },
		},
		{
			id = "rotunda",
			name = "Rotunda",
			col = 2,
			row = 1,
			floor = 0,
			zone = "public",
			kind = "hall",
			cz = 6,
			pois = { poi(14, -11, "quartet", 4), poi(14, 14, "table"), poi(-14, 14, "champagne") },
		},
		{
			id = "gift",
			name = "Gift Gallery",
			col = 3,
			row = 1,
			floor = 0,
			zone = "public",
			kind = "room",
			pois = { poi(-10, -12, "shelf", 2), poi(10, 10, "counter"), poi(-10, 10, "art", 2) },
		},
		{
			id = "planetarium",
			name = "Planetarium",
			col = 2,
			row = 2,
			floor = 0,
			zone = "public",
			kind = "room",
			pois = { poi(-10, -10, "bench"), poi(10, -10, "bench"), poi(-10, 6, "globe", 4) },
		},
		{
			id = "cafeteria",
			name = "Comet Cafeteria",
			col = 3,
			row = 2,
			floor = 0,
			zone = "staff",
			kind = "room",
			pois = { poi(-10, -10, "counter"), poi(-10, 10, "table"), poi(5, 10, "stove") },
		},
		{
			id = "lab",
			name = "Optics Lab",
			col = 1,
			row = 1,
			floor = 1,
			zone = "security",
			kind = "room",
			pois = { poi(10, 10, "desk"), poi(10, -10, "monitors"), poi(-6, 12, "rack", 2) },
		},
		landing("The Great Orrery"),
		balcony("westbal", "West Skywalk", -1),
		balcony("eastbal", "East Skywalk", 1),
		{
			id = "telescope",
			name = "Telescope Hall",
			col = 3,
			row = 1,
			floor = 1,
			zone = "vip",
			kind = "room",
			pois = { poi(-10, 10, "sofa"), poi(10, 10, "telescope", 3), poi(12, -8, "bar", 2) },
		},
		{
			id = "lounge",
			name = "Nebula Lounge",
			col = 1,
			row = 2,
			floor = 1,
			zone = "public",
			kind = "room",
			pois = { poi(-10, -10, "sofa"), poi(-10, 10, "sofa"), poi(10, 10, "table") },
		},
		{
			id = "dome",
			name = "Dome Salon",
			col = 2,
			row = 2,
			floor = 1,
			zone = "vip",
			kind = "room",
			pois = { poi(0, -13, "piano", 4), poi(-15, -5, "table", 2), poi(7, 5, "dance", 4) },
		},
		{
			id = "control",
			name = "Control Room",
			col = 3,
			row = 2,
			floor = 1,
			zone = "security",
			kind = "room",
			pois = { poi(-10, -10, "monitors"), poi(-10, 10, "rack", 2), poi(5, -12, "desk") },
		},
	},
	doors = {
		{ a = "foyer", b = "archive" },
		{ a = "foyer", b = "planetarium" },
		{ a = "archive", b = "rotunda" },
		{ a = "rotunda", b = "gift" },
		{ a = "rotunda", b = "planetarium" },
		{ a = "gift", b = "cafeteria" },
		{ a = "planetarium", b = "cafeteria" },
		{ a = "lab", b = "westbal" },
		{ a = "lab", b = "lounge" },
		{ a = "eastbal", b = "telescope" },
		{ a = "westbal", b = "dome", at = -16.5 },
		{ a = "eastbal", b = "dome", at = 16.5 },
		{ a = "lounge", b = "dome" },
		{ a = "telescope", b = "control" },
		{ a = "dome", b = "control" },
	},
	stairs = {
		{ lower = "archive", upper = "lab", side = "west" },
		{ lower = "planetarium", upper = "dome", side = "south" },
		{ lower = "cafeteria", upper = "control", side = "east" },
	},
	hall = { room = "rotunda", landing = "landing", west = "westbal", east = "eastbal" },
	terminals = {
		{ room = "foyer", x = 13, z = -13, yield = 1 },
		{ room = "rotunda", x = -12, z = -10, yield = 1 },
		{ room = "gift", x = 14, z = -14, yield = 1 },
		{ room = "planetarium", x = -14, z = -16, yield = 1 },
		{ room = "lounge", x = 13, z = -13, yield = 1 },
		{ room = "archive", x = 14, z = -16, yield = 2 },
		{ room = "cafeteria", x = -4, z = 16, yield = 2 },
		{ room = "lab", x = 13, z = -4, yield = 2 },
		{ room = "control", x = -4, z = 16, yield = 2 },
		{ room = "dome", x = 15, z = -4, yield = 2 },
	},
	vault = { room = "telescope", x = 0, z = -15 },
	bonusVault = { room = "gift", x = 15, z = 2 },
	extracts = { { room = "foyer", x = 0, z = 15 }, { room = "lab", x = 0, z = -15 } },
	spawnRooms = { "rotunda", "foyer", "gift", "planetarium", "lounge" },
} :: MapDef

Maps.List = { Maps.Glasshouse, Maps.Observatory }

function Maps.get(id: string): MapDef
	for _, m in Maps.List do
		if m.id == id then
			return m
		end
	end
	return Maps.Glasshouse
end

function Maps.room(map: MapDef, id: string): Room?
	for _, r in map.rooms do
		if r.id == id then
			return r
		end
	end
	return nil
end

function Maps.roomAtCell(map: MapDef, col: number, row: number, floor: number): Room?
	for _, r in map.rooms do
		if r.col == col and r.row == row and r.floor == floor then
			return r
		end
	end
	return nil
end

-- World-space centre of a cell (x, z) and floor surface height (y).
function Maps.cellCenter(map: MapDef, col: number, row: number): (number, number)
	local x = map.originX + (col - 0.5) * map.cell - map.cols * map.cell / 2
	local z = map.originZ + (row - 0.5) * map.cell - map.rows * map.cell / 2
	return x, z
end

function Maps.floorY(map: MapDef, floor: number): number
	return floor * map.floorHeight
end

-- Cell-local (lx, lz) in a room -> world (x, y, z).
function Maps.toWorld(map: MapDef, room: Room, lx: number, lz: number): (number, number, number)
	local cx, cz = Maps.cellCenter(map, room.col, room.row)
	return cx + lx, Maps.floorY(map, room.floor) + (room.rise or 0), cz + lz
end

function Maps.spotWorld(map: MapDef, spot: Spot | Terminal): (number, number, number)
	local room = Maps.room(map, spot.room)
	assert(room, "unknown room " .. spot.room)
	return Maps.toWorld(map, room, spot.x, spot.z)
end

-- The room containing a world point. Floor is inferred from height.
function Maps.roomAt(map: MapDef, x: number, y: number, z: number): Room?
	local col = math.floor((x - map.originX + map.cols * map.cell / 2) / map.cell) + 1
	local row = math.floor((z - map.originZ + map.rows * map.cell / 2) / map.cell) + 1
	if row == 0 and col == 2 and z - map.originZ > -map.rows * map.cell / 2 - Maps.HallFrame.apse then
		row = 1 -- the stair and landing run on past the grid
	end
	if col < 1 or col > map.cols or row < 1 or row > map.rows then
		return nil
	end
	local floor = if y >= map.floorHeight - 3 then 1 else 0
	local cx = Maps.cellCenter(map, col, row)
	if floor == 1 then
		for _, room in map.rooms do
			if room.minX and room.maxX and room.col == col and room.row == row and room.floor == 1 then
				local lx = x - cx
				-- Only the galleries themselves are upstairs; the open middle belongs to the hall below.
				if math.abs(lx) >= Maps.HallFrame.void and lx >= room.minX and lx <= room.maxX then
					return room
				end
			end
		end
		if row == 1 and col == 2 then
			return Maps.room(map, map.hall.room)
		end
	end
	if row == 1 and col == 2 and y > Maps.HallFrame.landingY - 2 then
		return Maps.room(map, map.hall.landing)
	end
	local r = Maps.roomAtCell(map, col, row, floor)
	if r == nil and floor == 1 then
		r = Maps.roomAtCell(map, col, row, 0)
	end
	return r
end

-- Rotate a north-frame local offset to the given side.
function Maps.rotate(side: Side, lx: number, lz: number): (number, number)
	if side == "north" then
		return lx, lz
	elseif side == "south" then
		return -lx, -lz
	elseif side == "east" then
		return -lz, lx
	else
		return lz, -lx
	end
end

-- Stair geometry in the north frame (cell 40): the ramp runs along the wall from x=-14
-- (bottom) to x=+14 (top), z in [-19, -11]. Nodes keep walkers off the ramp sides.
Maps.StairFrame = {
	rampMinX = -14,
	rampMaxX = 14,
	rampMinZ = -19,
	rampMaxZ = -11,
	bottomApproach = { -17, -5 },
	bottom = { -17, -15 },
	top = { 17, -15 },
	landing = { 17, -5 },
}

-- Grand hall geometry, local to the hall cell centre (cell 40, open middle, north is -z).
-- One broad flight climbs to a landing at half height, then two flights double back to the balconies.
Maps.HallFrame = {
	flight = 7, -- half width of the central flight
	bottomZ = -6,
	landingZ = -22, -- south edge of the landing
	landingBack = -33, -- the plinth face
	landingY = 8,
	void = 12.5, -- balconies and side flights sit between |x| = void and 20
	topZ = -6, -- side flights reach the balcony here
	apse = 28, -- how far the hall runs past the grid
	height = 36,
	bottom = { 0, -3.5 },
	turn = { 16.5, -25 },
	top = { 16.5, -3.5 },
}

-- Axis-aligned footprint of a stair (ramp + upper hole) in cell-local coordinates.
function Maps.stairFootprint(side: Side): (number, number, number, number)
	local f = Maps.StairFrame
	local ax, az = Maps.rotate(side, f.rampMinX, f.rampMinZ)
	local bx, bz = Maps.rotate(side, f.rampMaxX, f.rampMaxZ)
	return math.min(ax, bx), math.max(ax, bx), math.min(az, bz), math.max(az, bz)
end

-- Which side of room a is room b on (they must be orthogonal neighbours on one floor)?
function Maps.sideOf(a: Room, b: Room): Side?
	if a.floor ~= b.floor then
		return nil
	end
	if b.col == a.col and b.row == a.row - 1 then
		return "north"
	elseif b.col == a.col and b.row == a.row + 1 then
		return "south"
	elseif b.row == a.row and b.col == a.col + 1 then
		return "east"
	elseif b.row == a.row and b.col == a.col - 1 then
		return "west"
	end
	return nil
end

function Maps.sideOffset(side: Side, dist: number): (number, number)
	if side == "north" then
		return 0, -dist
	elseif side == "south" then
		return 0, dist
	elseif side == "east" then
		return dist, 0
	else
		return -dist, 0
	end
end

-- Spot inside a room that stands `back` studs from a wall-mounted fixture toward the centre.
function Maps.useSpot(x: number, z: number, back: number): (number, number)
	local len = math.sqrt(x * x + z * z)
	if len < 1e-3 then
		return x, z
	end
	local s = math.max(len - back, 0) / len
	return x * s, z * s
end

-- Doors a room has, as sides.
function Maps.doorSides(map: MapDef, room: Room): { Side }
	local sides = {}
	for _, d in map.doors do
		local other: string? = nil
		if d.a == room.id then
			other = d.b
		elseif d.b == room.id then
			other = d.a
		end
		if other then
			local o = Maps.room(map, other)
			if o then
				local s = Maps.sideOf(room, o)
				if s then
					table.insert(sides, s)
				end
			end
		end
	end
	return sides
end

-- Stair sides that cut through a room (as lower ramp or upper hole).
function Maps.stairSidesIn(map: MapDef, room: Room): { Side }
	local sides = {}
	for _, s in map.stairs do
		if s.lower == room.id or s.upper == room.id then
			table.insert(sides, s.side)
		end
	end
	return sides
end

-- Standing slots around a POI, facing the room centre so walkers never cross the furniture.
function Maps.poiSlots(p: Poi): { { number } }
	if p.at then
		return p.at
	end
	local slots = {}
	local toCenter = math.atan2(-p.z, -p.x)
	local spread = math.rad(110)
	for i = 1, p.slots do
		local t = if p.slots == 1 then 0.5 else (i - 1) / (p.slots - 1)
		local a = toCenter - spread / 2 + spread * t
		table.insert(slots, { p.x + math.cos(a) * 3.2, p.z + math.sin(a) * 3.2 })
	end
	return slots
end

-- Nav graph --------------------------------------------------------------------------
-- Room centres, door midpoints and stair nodes, linked; an all-pairs next-hop table
-- (Floyd-Warshall) makes each path step an O(1) lookup at runtime.

export type NavNode = { x: number, y: number, z: number, room: string, kind: string }
export type NavSlot = { x: number, y: number, z: number, lookX: number, lookZ: number }
export type NavRoom = {
	index: number,
	id: string,
	zone: Zone,
	floor: number,
	kind: string,
	center: number,
	cx: number,
	cy: number,
	cz: number,
	slots: { NavSlot },
	spreadX: number?,
	spreadZ: number?,
	neighbors: { number },
}
export type Nav = {
	map: MapDef,
	nodes: { NavNode },
	adj: { { number } },
	nextHop: { { number } },
	dist: { { number } },
	rooms: { NavRoom },
	roomById: { [string]: NavRoom },
}

local function addNode(nav: Nav, x: number, y: number, z: number, room: string, kind: string): number
	table.insert(nav.nodes, { x = x, y = y, z = z, room = room, kind = kind })
	local edges: { number } = {}
	table.insert(nav.adj, edges)
	return #nav.nodes
end

local function link(nav: Nav, a: number, b: number)
	table.insert(nav.adj[a], b)
	table.insert(nav.adj[b], a)
end

local function neighbor(a: NavRoom, b: NavRoom)
	if not table.find(a.neighbors, b.index) then
		table.insert(a.neighbors, b.index)
	end
	if not table.find(b.neighbors, a.index) then
		table.insert(b.neighbors, a.index)
	end
end

function Maps.buildNav(map: MapDef): Nav
	local nav: Nav = { map = map, nodes = {}, adj = {}, nextHop = {}, dist = {}, rooms = {}, roomById = {} }
	for i, room in map.rooms do
		local x, y, z = Maps.toWorld(map, room, room.cx or 0, room.cz or 0)
		local slots: { NavSlot } = {}
		for _, p in room.pois do
			local px, _, pz = Maps.toWorld(map, room, p.x, p.z)
			for _, s in Maps.poiSlots(p) do
				local sx, sy, sz = Maps.toWorld(map, room, s[1], s[2])
				table.insert(slots, { x = sx, y = sy, z = sz, lookX = px, lookZ = pz })
			end
		end
		local nr: NavRoom = {
			index = i,
			id = room.id,
			zone = room.zone,
			floor = room.floor,
			kind = room.kind,
			center = addNode(nav, x, y, z, room.id, "center"),
			cx = x,
			cy = y,
			cz = z,
			slots = slots,
			spreadX = room.spreadX,
			spreadZ = room.spreadZ,
			neighbors = {},
		}
		nav.rooms[i] = nr
		nav.roomById[room.id] = nr
	end
	for _, door in map.doors do
		local a, b = Maps.room(map, door.a), Maps.room(map, door.b)
		assert(a and b, "door references unknown room")
		local side = Maps.sideOf(a, b)
		assert(side, "door rooms are not neighbours: " .. a.id .. "/" .. b.id)
		local ox, oz = Maps.sideOffset(side, map.cell / 2)
		local along = door.at or 0
		if ox == 0 then
			ox = along
		else
			oz = along
		end
		local x, y, z = Maps.toWorld(map, a, ox, oz)
		local n = addNode(nav, x, y, z, a.id, "door")
		local na, nb = nav.roomById[a.id], nav.roomById[b.id]
		link(nav, n, na.center)
		link(nav, n, nb.center)
		neighbor(na, nb)
	end
	local f = Maps.StairFrame
	for _, stair in map.stairs do
		local lower, upper = Maps.room(map, stair.lower), Maps.room(map, stair.upper)
		assert(lower and upper, "stair references unknown room")
		local function at(room: Room, p: { number }, kind: string): number
			local lx, lz = Maps.rotate(stair.side, p[1], p[2])
			local x, y, z = Maps.toWorld(map, room, lx, lz)
			return addNode(nav, x, y, z, room.id, kind)
		end
		local approach = at(lower, f.bottomApproach, "stair")
		local bottom = at(lower, f.bottom, "stair")
		local top = at(upper, f.top, "stair")
		local arrive = at(upper, f.landing, "stair")
		local nl, nu = nav.roomById[lower.id], nav.roomById[upper.id]
		link(nav, nl.center, approach)
		link(nav, approach, bottom)
		link(nav, bottom, top)
		link(nav, top, arrive)
		link(nav, arrive, nu.center)
		neighbor(nl, nu)
	end
	local hallRoom = Maps.room(map, map.hall.room)
	assert(hallRoom, "hall references unknown room")
	local h = Maps.HallFrame
	local function hallNode(lx: number, y: number, lz: number, room: string): number
		local x, base, z = Maps.toWorld(map, hallRoom, lx, lz)
		return addNode(nav, x, base + y, z, room, "stair")
	end
	local foot = hallNode(h.bottom[1], 0, h.bottom[2], hallRoom.id)
	local stage = nav.roomById[map.hall.landing]
	local mid = stage.center
	link(nav, nav.roomById[hallRoom.id].center, foot)
	link(nav, foot, mid)
	neighbor(nav.roomById[hallRoom.id], stage)
	for side, id in { [-1] = map.hall.west, [1] = map.hall.east } do
		local turn = hallNode(h.turn[1] * side, h.landingY, h.turn[2], hallRoom.id)
		local top = hallNode(h.top[1] * side, map.floorHeight, h.top[2], id)
		link(nav, mid, turn)
		link(nav, turn, top)
		link(nav, top, nav.roomById[id].center)
		neighbor(stage, nav.roomById[id])
	end
	local n = #nav.nodes
	for i = 1, n do
		local di, hi = table.create(n, math.huge), table.create(n, 0)
		di[i] = 0
		hi[i] = i
		local a = nav.nodes[i]
		for _, j in nav.adj[i] do
			local b = nav.nodes[j]
			local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
			di[j] = math.sqrt(dx * dx + dy * dy + dz * dz)
			hi[j] = j
		end
		nav.dist[i] = di
		nav.nextHop[i] = hi
	end
	for k = 1, n do
		local dk = nav.dist[k]
		for i = 1, n do
			local di = nav.dist[i]
			local dik = di[k]
			if dik < math.huge then
				local hi = nav.nextHop[i]
				local hik = hi[k]
				for j = 1, n do
					local alt = dik + dk[j]
					if alt < di[j] then
						di[j] = alt
						hi[j] = hik
					end
				end
			end
		end
	end
	return nav
end

function Maps.navConnected(nav: Nav): boolean
	for i = 1, #nav.nodes do
		for j = 1, #nav.nodes do
			if nav.dist[i][j] == math.huge then
				return false
			end
		end
	end
	return true
end

-- Node path from node a (exclusive) to node b (inclusive).
function Maps.navPath(nav: Nav, a: number, b: number): { number }
	local path = {}
	local cur, guard = a, 0
	while cur ~= b and nav.dist[cur][b] < math.huge and guard < 128 do
		cur = nav.nextHop[cur][b]
		table.insert(path, cur)
		guard += 1
	end
	return path
end

return Maps
