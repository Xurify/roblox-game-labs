--!strict
-- The room, the hall and the way to the little door, in plain boxes. No look in here: the client draws it, the rules
-- walk on it, and so do the simulated players. Studs, 32 to the metre. x: from the shelves to the town. z: across. y: up.
-- The floor is y = 0 everywhere, so nobody can ever fall out of the world.
local Room = {}

export type Solid = {
	kind: string, -- what it is, for the look
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	r: number?, -- a round one: radius around the middle
	climb: boolean?, -- wool: walk against it and you go up
	need: string?, -- only there once this was prepared
	unless: string?, -- gone once this was prepared
	hidden: boolean?, -- the look draws something else here
	back: boolean?, -- whoever comes from the far side (more x) gets through
	minH: number?, -- only in the way of bodies at least this tall
}
export type Spot = { x: number, y: number, z: number }

Room.High = 84
Room.Living = { x0 = 0, x1 = 240, z0 = 0, z1 = 180 }
Room.Hall = { x0 = 248, x1 = 448, z0 = 50, z1 = 180 }
Room.Wool = { x0 = 88, x1 = 200, z0 = 30, z1 = 98 } -- the carpet: slow, and the cat does not see you in it
Room.Spawn = { x = 62, z = 100, yaw = math.pi / 2 } -- in front of the shelves, a little to the side so that you see all four things
Room.Shelf = { x = 7, y = 31.5, z = { 65, 78, 91, 104 } }
Room.Door = { x = 449, z = 150, tall = 2.7, inside = 456 } -- the little door; past `inside` you are in the town
Room.Basket = { x = 176, y = 0.9, z = 32 } -- the cat's basket, at the edge of the carpet
Room.Cup = { x = 228, y = 26, z = 101 } -- drink it and you are small at once: for those who are ready early
Room.Bed = { x = 146, y = 13, z = 153 } -- the cat's armchair

local list: { Solid } = {}
local function box(kind: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, more: any?)
	local s: any = { kind = kind, x0 = x0, x1 = x1, y0 = y0, y1 = y1, z0 = z0, z1 = z1 }
	for k, v in more or {} do
		s[k] = v
	end
	table.insert(list, s)
end
local function round(kind: string, x: number, z: number, r: number, y0: number, y1: number, more: any?)
	box(kind, x - r, x + r, y0, y1, z - r, z + r, more)
	list[#list].r = r
end
local function legs(kind: string, x0: number, x1: number, z0: number, z1: number, y: number, w: number)
	for _, x in { x0, x1 - w } do
		for _, z in { z0, z1 - w } do
			box(kind, x, x + w, 0, y, z, z + w)
		end
	end
end

local H = Room.High
-- ---------------------------------------------------------------- the living room
box("wall", -8, 0, 0, H, -8, 188)
box("wall", 0, 240, 0, H, -8, 0)
box("wall", 0, 240, 0, H, 180, 188)
-- the wall to the hall, with three ways through: the hole behind the sofa, the flap in the door, the hatch
box("wall", 240, 248, 0, H, -8, 21)
box("wall", 240, 248, 3.6, H, 21, 27)
box("wall", 240, 248, 0, H, 27, 58)
box("door", 240, 248, 0, 66, 58, 66)
box("door", 240, 248, 5.8, 66, 66, 74)
box("door", 240, 248, 0, 66, 74, 82)
-- too heavy for you: it swings for the cat and the train. From the hall the draught helps you, so back is always open
box("flap", 243.2, 243.8, 0, 5.8, 66, 74, { unless = "flap", back = true })
box("wall", 240, 248, 66, H, 58, 82)
box("wall", 240, 248, 0, H, 82, 148)
box("wall", 240, 248, 0, 26, 148, 172)
box("glass", 240, 248, 26, 52, 148, 156)
box("glass", 240, 248, 31.6, 52, 156, 162)
box("glass", 240, 248, 26, 52, 162, 172)
box("wall", 240, 248, 52, H, 148, 172)
box("wall", 240, 248, 0, H, 172, 188)
-- shelves
box("cupboard", 0, 14, 0, 22, 56, 114)
box("board", 0, 12, 30, 31.5, 56, 114)
box("board", 0, 12, 52, 53.5, 56, 114)
-- carpet table
box("tabletop", 118, 164, 12.4, 14, 64, 88)
legs("tableleg", 119, 163, 65, 87, 12.4, 2)
-- sofa: a cave of 4.6 studs under it
box("sofa", 210, 238, 4.6, 14, 3, 54)
box("sofaback", 230, 238, 14, 30, 3, 54)
box("sofaarm", 210, 230, 14, 20, 3, 8)
box("sofaarm", 210, 230, 14, 20, 49, 54)
legs("sofaleg", 211, 237, 4, 53, 4.6, 2)
-- armchair
box("chair", 128, 164, 5, 12, 140, 172)
box("chairback", 128, 164, 12, 34, 165, 172)
box("chairarm", 128, 133, 12, 20, 140, 165)
box("chairarm", 159, 164, 12, 20, 140, 165)
legs("chairleg", 129, 163, 141, 171, 5, 2)
-- the tree
round("pot", 46, 140, 6, 0, 8)
round("trunk", 46, 140, 2, 8, 70)
round("tree", 46, 140, 19, 13, 74, { hidden = true, minH = 6 })
box("present", 24, 33, 0, 7, 146, 154)
box("present", 52, 60, 0, 5, 118, 126)
box("present", 30, 37, 0, 4.5, 120, 128)
box("present", 56, 64, 0, 9, 150, 157)
-- fire
box("chimney", 92, 148, 0, 40, 0, 13)
box("chimney", 104, 136, 40, H, 0, 10)
box("hearth", 88, 152, 0, 1.2, 13, 21)
-- fish
box("sideboard", 160, 200, 0, 23, 0, 14)
box("tank", 164, 196, 23, 40, 2, 12)
-- grandfather clock
box("clock", 196, 212, 0, 70, 168, 180)
-- toy box
box("toybox", 100, 116, 0, 11, 162, 176)
-- chest of drawers, and the drawers once they are open: stairs, with wool hanging over every edge
box("chest", 214, 240, 0, 26, 96, 130)
box("drawer", 196, 214, 0, 8, 99, 127, { need = "drawers" })
box("drawer", 202, 214, 8, 15, 99, 127, { need = "drawers" })
box("drawer", 208, 214, 15, 21.5, 99, 127, { need = "drawers" })
box("wool", 195.2, 196, 0, 8, 109, 117, { need = "drawers", climb = true })
box("wool", 201.2, 202, 8, 15, 109, 117, { need = "drawers", climb = true })
box("wool", 207.2, 208, 15, 21.5, 109, 117, { need = "drawers", climb = true })
box("wool", 213.2, 214, 21.5, 26, 109, 117, { need = "drawers", climb = true })
-- the hatch: a sill on both sides, and the ruler that leads to it
box("sill", 231, 240, 24.5, 26, 146, 172)
box("ruler", 233, 236.4, 26, 26.4, 127, 149, { need = "ruler" })
-- the cat's basket, open towards the carpet. The rim is low enough to hop over with the heaviest thing
box("cushion", 167, 185, 0, 0.9, 18, 36)
box("basket", 165, 167, 0, 1.9, 16, 38)
box("basket", 185, 187, 0, 1.9, 16, 38)
box("basket", 167, 185, 0, 1.9, 16, 18)
-- the little station by the tree
box("platform", 82.2, 90, 0, 1.6, 114, 136)
box("platform", 90, 91.4, 0, 1.1, 114, 136)
box("platform", 91.4, 92.8, 0, 0.55, 114, 136)

-- ---------------------------------------------------------------- behind the wall: from the sofa to the stairs
box("dust", 238.2, 243, 0, 4, 19, 29, { unless = "biscuit", hidden = true })
box("inwall", 248, 357, 0, 6, 17, 21)
box("inwall", 248, 348, 0, 6, 27, 31)
box("inwall", 248, 357, 3.6, 6, 21, 27)
box("inwall", 354, 357, 0, 6, 21, 50)
box("inwall", 345, 348, 0, 6, 31, 50)
box("inwall", 348, 354, 3.6, 6, 27, 50)

-- ---------------------------------------------------------------- the hall
box("hallwall", 248, 348, 0, H, 42, 50)
box("hallwall", 348, 354, 3.6, H, 42, 50)
box("hallwall", 354, 456, 0, H, 42, 50)
box("hallwall", 248, 456, 0, H, 180, 188)
box("hallwall", 448, 456, 0, H, 50, 147)
box("hallwall", 448, 456, 2.7, H, 147, 153)
box("hallwall", 448, 456, 0, H, 153, 180)
-- stairs, with the crack under them
for i = 0, 6 do
	local x = 324 + i * 12
	if x == 348 then
		box("stair", x, x + 6, 3.6, 6 * (i + 1), 50, 64)
		box("stair", x + 6, x + 12, 0, 6 * (i + 1), 50, 64)
	else
		box("stair", x, x + 12, 0, 6 * (i + 1), 50, 64)
	end
end
-- the coat shelf: the high road
box("sill", 248, 258, 24.5, 26, 148, 180)
for _, x in { { 258, 300 }, { 304, 346 }, { 350.4, 392 }, { 396, 441 } } do
	box("coatshelf", x[1], x[2], 24.5, 26, 172, 180)
end
round("hat", 280, 177.6, 2.2, 26, 30)
round("hat", 326, 177.6, 2.2, 26, 29)
round("hat", 372, 177.6, 2.2, 26, 30)
round("hat", 420, 177.6, 2.2, 26, 29)
-- on the tiles: things to hide behind
box("shoe", 268, 281, 0, 4, 161, 166)
box("shoe", 268, 281, 0, 4, 168, 173)
box("boot", 318, 330, 0, 5, 150, 155)
box("boot", 338, 349, 0, 5, 118, 123)
box("shoe", 372, 385, 0, 4, 134, 139)
box("shoe", 398, 411, 0, 4, 112, 117)
box("bag", 292, 306, 0, 16, 90, 98)
round("umbrellas", 440, 100, 4.4, 0, 18)
-- the station in the hall
box("platform", 430.2, 436, 0, 1.6, 112, 133)
box("platform", 436, 437.4, 0, 1.1, 112, 133)
box("platform", 437.4, 438.8, 0, 0.55, 112, 133)
-- through the little door
box("inwall", 456, 472, 0, 6, 143, 147)
box("inwall", 456, 472, 0, 6, 153, 157)
box("inwall", 456, 472, 2.7, 6, 147, 153)

Room.Solids = list

-- ---------------------------------------------------------------- draughts
export type Wind = {
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	dx: number,
	dz: number, -- where it pushes
	push: number, -- studs per second for somebody of 2 studs
	on: number,
	off: number,
	at: number,
}
Room.Winds = {
	-- under the door, against you
	{ x0 = 246, x1 = 284, y0 = 0, y1 = 9, z0 = 60, z1 = 80, dx = -1, dz = 0, push = 26, on = 2.6, off = 3.2, at = 0 },
	-- on the coat shelf, from the window that does not close
	{
		x0 = 306,
		x1 = 392,
		y0 = 24,
		y1 = 34,
		z0 = 170,
		z1 = 180,
		dx = 0,
		dz = -1,
		push = 15,
		on = 1.5,
		off = 3.4,
		at = 1,
	},
} :: { Wind }
-- strength 0..1 of a wind at second t, and the seconds until it starts (0 while it blows)
function Room.blow(w: Wind, t: number): (number, number)
	local p = (t + w.at) % (w.on + w.off)
	if p < w.off then
		return 0, w.off - p
	end
	local q = p - w.off
	return math.min(1, q / 0.25, (w.on - q) / 0.25), 0
end

-- ---------------------------------------------------------------- what you can prepare while you are big
export type Prep = {
	id: string,
	verb: string,
	x: number, -- where you do it
	y: number,
	z: number,
	hold: number, -- seconds
	minH: number, -- too small for it below this
	tool: string?, -- must be in your hand first
	way: string?,
}
Room.Preps = {
	{ id = "drawers", verb = "Open", x = 205, y = 14, z = 112, hold = 1.6, minH = 18, way = "high" },
	{ id = "ruler", verb = "Lay", x = 234.7, y = 26, z = 138, hold = 0.7, minH = 18, tool = "ruler", way = "high" },
	{ id = "wagon", verb = "Put on", x = 56, y = 3, z = 107, hold = 0.7, minH = 14, tool = "wagon", way = "train" },
	{ id = "points", verb = "Switch", x = 88, y = 3, z = 145, hold = 0.5, minH = 8, way = "train" },
	{
		id = "biscuit",
		verb = "Put down",
		x = 204,
		y = 1,
		z = 30,
		hold = 0.5,
		minH = 10,
		tool = "biscuit",
		way = "wall",
	},
	{ id = "cat", verb = "Pet", x = 146, y = 16, z = 147, hold = 2.6, minH = 20 },
} :: { Prep }
-- without this tool the way cannot be whole
Room.ToolOf = { high = "ruler", train = "wagon", wall = "biscuit" } :: { [string]: string }
Room.PrepOf = {} :: { [string]: Prep }
for _, p in Room.Preps do
	Room.PrepOf[p.id] = p
end
-- where the loose things can lie. One place is drawn every evening.
Room.Tools = {
	ruler = { { x = 128, y = 14.2, z = 76 }, { x = 108, y = 40.3, z = 7 }, { x = 178, y = 0.3, z = 172 } },
	wagon = { { x = 108, y = 11.4, z = 168 }, { x = 146, y = 14.2, z = 80 }, { x = 96, y = 1, z = 118 } },
	biscuit = { { x = 156, y = 14.4, z = 70 }, { x = 7, y = 22.3, z = 98 }, { x = 154, y = 14.4, z = 84 } },
} :: { [string]: { Spot } }

-- ---------------------------------------------------------------- the ways, as the lights show them
export type Way = { id: string, need: { string }, line: { { number } } }
Room.Ways = {
	{
		id = "high",
		need = { "drawers", "ruler" },
		line = {
			{ 150, 0.5, 112 },
			{ 193, 0.5, 113 },
			{ 195, 8.3, 113 },
			{ 200, 8.3, 113 },
			{ 201, 15.3, 113 },
			{ 206, 15.3, 113 },
			{ 207, 21.8, 113 },
			{ 212, 21.8, 113 },
			{ 213, 26.3, 113 },
			{ 220, 26.3, 113 },
			{ 234.7, 26.3, 126 },
			{ 234.7, 26.7, 148 },
			{ 234.7, 26.3, 159 },
			{ 252, 26.3, 159 },
			{ 256, 26.3, 177 },
			{ 438, 26.3, 177 },
			{ 442, 14, 166 },
			{ 445, 0.5, 156 },
			{ 449, 0.5, 150 },
		},
	},
	{
		id = "train",
		need = { "wagon", "points" },
		line = {
			{ 98, 0.5, 125 },
			{ 88, 1.9, 125 },
			{ 80, 1.9, 118 },
			{ 84, 1.9, 108 },
			{ 94, 1.9, 103 },
			{ 110, 1.9, 102 },
			{ 140, 1.9, 101 },
			{ 165, 1.9, 96 },
			{ 185, 1.9, 84 },
			{ 205, 1.9, 74 },
			{ 225, 1.9, 70 },
			{ 390, 1.9, 70 },
			{ 412, 1.9, 76 },
			{ 425, 1.9, 92 },
			{ 428, 1.9, 122 },
			{ 438, 0.8, 126 },
			{ 449, 0.5, 150 },
		},
	},
	{
		id = "wall",
		need = { "biscuit" },
		line = {
			{ 200, 0.5, 40 },
			{ 214, 0.5, 26 },
			{ 238, 0.5, 24 },
			{ 351, 0.5, 24 },
			{ 351, 0.5, 66 },
			{ 449, 0.5, 150 },
		},
	},
} :: { Way }
-- which piece of a way is missing without this preparation: from line point a to line point b
Room.Broken = {
	drawers = { way = "high", a = 2, b = 10 },
	ruler = { way = "high", a = 11, b = 12 },
	wagon = { way = "train", a = 2, b = 4 },
	points = { way = "train", a = 4, b = 7 },
	biscuit = { way = "wall", a = 2, b = 4 },
}

-- little bulbs that fell off the tree. Some are lit every evening.
Room.Bulbs = {
	{ x = 100, y = 0, z = 60 },
	{ x = 141, y = 0, z = 76 },
	{ x = 184, y = 0, z = 44 },
	{ x = 224, y = 0, z = 14 },
	{ x = 222, y = 0, z = 44 },
	{ x = 146, y = 0, z = 156 },
	{ x = 120, y = 0, z = 120 },
	{ x = 178, y = 0, z = 128 },
	{ x = 64, y = 0, z = 142 },
	{ x = 228, y = 0, z = 88 },
	{ x = 226, y = 26, z = 102 },
	{ x = 256, y = 26, z = 153 },
	{ x = 330, y = 26, z = 178 },
	{ x = 340, y = 0, z = 24 },
	{ x = 274, y = 0, z = 167 },
	{ x = 312, y = 0, z = 98 },
	{ x = 379, y = 0, z = 143 },
	{ x = 436, y = 0, z = 100 },
} :: { Spot }

-- ---------------------------------------------------------------- the solids near a point, quickly
local CELL = 16
export type World = {
	grid: { [number]: { Solid } },
	done: { [string]: boolean },
	extra: { Solid },
	near: (World, number, number, number, { Solid }) -> { Solid },
}
local seen: { [Solid]: number } = {}
local stamp = 0
local function near(w: World, x: number, z: number, r: number, out: { Solid }): { Solid }
	stamp += 1
	local n = 0
	for cx = (x - r) // CELL, (x + r) // CELL do
		for cz = (z - r) // CELL, (z + r) // CELL do
			local cell = w.grid[cx * 1000 + cz]
			if cell then
				for _, s in cell do
					if seen[s] ~= stamp then
						seen[s] = stamp
						if (not s.need or w.done[s.need]) and not (s.unless and w.done[s.unless]) then
							n += 1
							out[n] = s
						end
					end
				end
			end
		end
	end
	for i = #out, n + 1, -1 do
		out[i] = nil
	end
	return out
end
-- done = the table of what was prepared; it is read, never copied, so it stays up to date by itself
function Room.world(done: { [string]: boolean }, extra: { Solid }?): World
	local grid: { [number]: { Solid } } = {}
	local all = table.clone(list)
	for _, s in extra or {} do
		table.insert(all, s)
	end
	for _, s in all do
		for cx = s.x0 // CELL, s.x1 // CELL do
			for cz = s.z0 // CELL, s.z1 // CELL do
				local k = cx * 1000 + cz
				grid[k] = grid[k] or {}
				table.insert(grid[k], s)
			end
		end
	end
	return { grid = grid, done = done, extra = extra or {}, near = near }
end

-- can a look go from a to b? Used for the cat's eyes.
local ray: { Solid } = {}
function Room.clear(w: World, ax: number, ay: number, az: number, bx: number, by: number, bz: number): boolean
	local dx, dy, dz = bx - ax, by - ay, bz - az
	near(w, (ax + bx) / 2, (az + bz) / 2, math.max(math.abs(dx), math.abs(dz)) / 2 + 1, ray)
	for _, s in ray do
		if s.kind ~= "glass" and not s.climb and not s.minH then
			local t0, t1 = 0, 1
			local ok = true
			for _, a in { { ax, dx, s.x0, s.x1 }, { ay, dy, s.y0, s.y1 }, { az, dz, s.z0, s.z1 } } do
				if math.abs(a[2]) < 1e-6 then
					if a[1] < a[3] or a[1] > a[4] then
						ok = false
						break
					end
				else
					local p, q = (a[3] - a[1]) / a[2], (a[4] - a[1]) / a[2]
					if p > q then
						p, q = q, p
					end
					t0, t1 = math.max(t0, p), math.min(t1, q)
					if t0 > t1 then
						ok = false
						break
					end
				end
			end
			if ok then
				return false
			end
		end
	end
	return true
end

return Room
