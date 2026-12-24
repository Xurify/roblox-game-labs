--!strict
--[[ The house: seven rooms, four stairs, a porch. Only geometry, for server, client, bots and tests.

Studs. x to the right, z to the back, y up. The front of the house is z = 0. The world part puts it anywhere.
Everybody is always in one cell (a room or a stair). A cell is a rectangle; you leave it only through an opening.

        attic                         y 26
 nursery | landing | bedroom          y 13      stairs lie in a strip behind the rooms (z 23 to 29)
 kitchen |  hall   | parlour          y 0
]]
local Config = require("../Config")

local House = {}

export type Box = { x0: number, x1: number, z0: number, z1: number }
export type Cell = {
	id: string,
	stairs: boolean,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	low: number?, -- stairs: x where the climb starts and ends
	high: number?,
	boxes: { Box },
	ways: { Way },
}
export type Opening = {
	a: string, -- lower x or lower z
	b: string,
	axis: "x" | "z", -- the wall stands across this axis
	at: number, -- middle of the wall
	lo: number, -- free width along the wall
	hi: number,
	walk: boolean, -- false = only a rail: you can look through
	door: string?,
}
export type Way = {
	to: string,
	axis: "x" | "z",
	side: number,
	at: number,
	lo: number,
	hi: number,
	walk: boolean,
	door: string?,
}
export type Thing = {
	id: string,
	kind: string, -- key of Config.Moments
	model: string, -- what it looks like: chair, horse, wardrobe ...
	cell: string,
	x: number,
	z: number,
	y: number, -- middle of it, over the floor
	yaw: number, -- the way its front looks, 0 = towards the front of the house (-z), radians, + = to the left
	on: boolean, -- how a round starts
	w: number, -- size of what stands in the way, 0 = nothing
	d: number,
	extra: boolean?,
}
export type Shut = (door: string) -> boolean

House.Up = 13 -- from floor to floor
House.Tall = 12 -- inside height

local function cell(
	id: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	low: number?,
	high: number?
): Cell
	return {
		id = id,
		stairs = low ~= nil,
		x0 = x0,
		x1 = x1,
		z0 = z0,
		z1 = z1,
		y = y,
		low = low,
		high = high,
		boxes = {},
		ways = {},
	}
end

local list: { Cell } = {
	cell("kitchen", 0, 28, 0, 22, 0),
	cell("hall", 29, 57, 0, 22, 0),
	cell("parlour", 58, 86, 0, 22, 0),
	cell("nursery", 0, 28, 0, 22, 13),
	cell("landing", 29, 57, 0, 22, 13),
	cell("bedroom", 58, 86, 0, 22, 13),
	cell("attic", 29, 57, 0, 22, 26),
	cell("mainstairs", 29, 57, 23, 29, 0, 35, 51),
	cell("atticstairs", 29, 57, 23, 29, 13, 35, 51),
	cell("backstairs", 0, 28, 23, 29, 0, 6, 22),
	cell("sidestairs", 58, 86, 23, 29, 0, 80, 64),
	cell("porch", 29, 57, -13, -1, 0),
}
House.cells = {} :: { [string]: Cell }
House.list = list
House.rooms = { "kitchen", "hall", "parlour", "nursery", "landing", "bedroom", "attic" }
for _, c in list do
	House.cells[c.id] = c
end

House.openings = {
	{ a = "kitchen", b = "hall", axis = "x", at = 28.5, lo = 8, hi = 13, walk = true, door = "door1" },
	{ a = "hall", b = "parlour", axis = "x", at = 57.5, lo = 8, hi = 13, walk = true, door = "door2" },
	{ a = "nursery", b = "landing", axis = "x", at = 28.5, lo = 8, hi = 13, walk = true, door = "door3" },
	{ a = "landing", b = "bedroom", axis = "x", at = 57.5, lo = 8, hi = 13, walk = true, door = "door4" },
	{ a = "hall", b = "mainstairs", axis = "z", at = 22.5, lo = 29.5, hi = 34.5, walk = true },
	{ a = "hall", b = "mainstairs", axis = "z", at = 22.5, lo = 34.5, hi = 46, walk = false },
	{ a = "landing", b = "mainstairs", axis = "z", at = 22.5, lo = 51.5, hi = 56.5, walk = true },
	{ a = "landing", b = "mainstairs", axis = "z", at = 22.5, lo = 40, hi = 51.5, walk = false },
	{ a = "landing", b = "atticstairs", axis = "z", at = 22.5, lo = 29.5, hi = 34.5, walk = true, door = "door5" },
	{ a = "attic", b = "atticstairs", axis = "z", at = 22.5, lo = 51.5, hi = 56.5, walk = true },
	{ a = "kitchen", b = "backstairs", axis = "z", at = 22.5, lo = 0.5, hi = 5.5, walk = true },
	{ a = "nursery", b = "backstairs", axis = "z", at = 22.5, lo = 22.5, hi = 27.5, walk = true },
	{ a = "parlour", b = "sidestairs", axis = "z", at = 22.5, lo = 80.5, hi = 85.5, walk = true },
	{ a = "bedroom", b = "sidestairs", axis = "z", at = 22.5, lo = 58.5, hi = 63.5, walk = true },
	{ a = "porch", b = "hall", axis = "z", at = -0.5, lo = 40.5, hi = 45.5, walk = true, door = "front" },
} :: { Opening }
for _, o in House.openings do
	local function add(from: string, to: string, side: number)
		table.insert(House.cells[from].ways, {
			to = to,
			axis = o.axis,
			side = side,
			at = o.at,
			lo = o.lo,
			hi = o.hi,
			walk = o.walk,
			door = o.door,
		})
	end
	add(o.a, o.b, 1)
	add(o.b, o.a, -1)
end

local B, L, R = math.pi, math.pi / 2, -math.pi / 2 -- looks to the back, to the left (-x), to the right (+x)
local function th(
	id: string,
	kind: string,
	model: string,
	c: string,
	x: number,
	z: number,
	y: number,
	yaw: number,
	on: boolean,
	w: number,
	d: number,
	extra: boolean?
): Thing
	return {
		id = id,
		kind = kind,
		model = model,
		cell = c,
		x = x,
		z = z,
		y = y,
		yaw = yaw,
		on = on,
		w = w,
		d = d,
		extra = extra,
	}
end
House.things = {
	-- doors: cell = the one on the lower side; on = open
	th("door1", "door", "door", "kitchen", 28.5, 10.5, 4, R, true, 0, 0),
	th("door2", "door", "door", "hall", 57.5, 10.5, 4, R, true, 0, 0),
	th("door3", "door", "door", "nursery", 28.5, 10.5, 4, R, true, 0, 0),
	th("door4", "door", "door", "landing", 57.5, 10.5, 4, R, true, 0, 0),
	th("door5", "door", "door", "landing", 32, 22.5, 4, B, false, 0, 0),
	-- kitchen
	th("stove", "fire", "stove", "kitchen", 1.6, 14, 2.4, R, true, 3, 5),
	th("kcandle", "lamp", "candle", "kitchen", 13, 11, 3.9, 0, true, 0, 0),
	th("dresser", "cupboard", "dresser", "kitchen", 14.5, 20.7, 4.5, 0, false, 7, 2.4),
	th("flour", "flour", "flour", "kitchen", 25.6, 3, 1.6, 0, false, 2.4, 2.4),
	th("kchair", "carry", "chair", "kitchen", 14, 6.6, 1.8, B, false, 0, 0),
	-- hall
	th("rocking", "rocker", "rocking", "hall", 35.5, 6, 2.2, B, false, 3, 3),
	th("hclock", "clock", "clock", "hall", 49.5, 20.9, 5, 0, false, 2.6, 2),
	th("hpicture", "picture", "picture", "hall", 56.7, 17, 6, L, false, 0, 0),
	th("hcandle", "lamp", "stand", "hall", 30.6, 17, 4.6, 0, true, 1.4, 1.4),
	th("hcandle2", "lamp", "stand", "hall", 55, 3, 4.6, 0, true, 1.4, 1.4),
	th("bell", "bell", "bell", "hall", 56.6, 14.6, 6, L, false, 0, 0),
	-- parlour
	th("piano", "piano", "piano", "parlour", 84.2, 9, 3.2, L, false, 3, 7),
	th("hearth", "fire", "hearth", "parlour", 71, 20.9, 2, 0, true, 7, 2),
	th("pchair", "carry", "chair", "parlour", 75, 6, 1.8, 0, false, 0, 0),
	th("ppicture", "picture", "picture", "parlour", 71, 21.6, 8, 0, false, 0, 0),
	th("pcandle", "lamp", "stand", "parlour", 60, 3, 4.6, 0, true, 1.4, 1.4),
	-- nursery
	th("horse", "rocker", "horse", "nursery", 8, 6.5, 2.4, R, false, 2.4, 4),
	th("ball", "carry", "ball", "nursery", 24, 18, 1, 0, false, 0, 0),
	th("doll", "carry", "doll", "nursery", 3.4, 14, 1.3, R, false, 0, 0),
	th("toybox", "trunk", "toybox", "nursery", 13, 20.5, 1.8, 0, false, 5, 2.8),
	th("ncandle", "lamp", "stand", "nursery", 26, 3, 4.6, 0, true, 1.4, 1.4),
	-- landing
	th("books", "books", "books", "landing", 30.3, 3.8, 5, R, false, 2.2, 7),
	th("vase", "carry", "vase", "landing", 48, 20.4, 1.4, 0, false, 0, 0),
	th("lpicture", "picture", "picture", "landing", 43, 0.3, 6, B, false, 0, 0),
	th("lcandle", "lamp", "stand", "landing", 55, 3, 4.6, 0, true, 1.4, 1.4),
	th("lcandle2", "lamp", "stand", "landing", 37, 20.6, 4.6, 0, true, 1.4, 1.4),
	-- bedroom
	th("bed", "blanket", "bed", "bedroom", 81.2, 7, 2.4, L, false, 9, 6.5),
	th("wardrobe", "cupboard", "wardrobe", "bedroom", 73, 20.6, 4.8, 0, false, 6, 2.6),
	th("bcandle", "lamp", "candle", "bedroom", 84.4, 1.8, 3.4, 0, true, 0, 0),
	th("bchair", "carry", "chair", "bedroom", 82, 15, 1.8, L, false, 0, 0),
	th("bcandle2", "lamp", "stand", "bedroom", 60, 3, 4.6, 0, true, 1.4, 1.4),
	-- attic
	th("sheet", "blanket", "sheet", "attic", 34, 13, 3.4, R, false, 2.6, 2.6),
	th("trunk", "trunk", "trunk", "attic", 38, 2.4, 1.8, B, false, 5, 2.8),
	th("acandle", "lamp", "candle", "attic", 48, 2.6, 3.4, 0, true, 0, 0),
	-- comes later
	th("music", "music", "music", "hall", 55, 20.2, 3.6, L, false, 2.4, 2.4, true),
	th("jack", "jack", "jack", "nursery", 15, 2.4, 1.6, B, false, 2.4, 2.4, true),
} :: { Thing }
House.belled = "door2" -- the door the bell hangs at
House.thing = {} :: { [string]: Thing }

-- furniture nobody can use: only in the way and to look at
export type Furniture = {
	model: string,
	cell: string,
	x: number,
	z: number,
	w: number,
	d: number,
	h: number,
	yaw: number,
}
House.furniture = {
	{ model = "table", cell = "kitchen", x = 13, z = 11, w = 8, d = 4.4, h = 3.2, yaw = 0 },
	{ model = "sofa", cell = "parlour", x = 66, z = 13, w = 3, d = 7, h = 3, yaw = R },
	{ model = "night", cell = "bedroom", x = 84.4, z = 1.8, w = 2.6, d = 2.4, h = 2.7, yaw = B },
	{ model = "crate", cell = "attic", x = 48, z = 2.6, w = 3, d = 3, h = 2.7, yaw = B },
	{ model = "crate", cell = "attic", x = 53.5, z = 9, w = 3, d = 4, h = 4, yaw = L },
	{ model = "counter", cell = "kitchen", x = 7.4, z = 1.1, w = 8, d = 2, h = 3.1, yaw = B },
	{ model = "barrel", cell = "kitchen", x = 26.6, z = 20.6, w = 2.2, d = 2.2, h = 3, yaw = 0 },
	{ model = "bench", cell = "hall", x = 30, z = 4, w = 2, d = 5, h = 2, yaw = R },
	{ model = "umbrellas", cell = "hall", x = 47.6, z = 0.9, w = 1.3, d = 1.3, h = 2, yaw = 0 },
	{ model = "armchair", cell = "parlour", x = 77.2, z = 15.6, w = 3.2, d = 3.2, h = 4, yaw = math.pi * 0.75 },
	{ model = "plant", cell = "parlour", x = 84.6, z = 1.5, w = 2, d = 2, h = 4, yaw = 0 },
	{ model = "gramophone", cell = "parlour", x = 59.6, z = 20.2, w = 2.2, d = 2.2, h = 3, yaw = 0 },
	{ model = "dollhouse", cell = "nursery", x = 7, z = 20.6, w = 5, d = 2.4, h = 5, yaw = 0 },
	{ model = "crib", cell = "nursery", x = 1.6, z = 3.4, w = 2.8, d = 4.8, h = 3, yaw = R },
	{ model = "desk", cell = "landing", x = 46.4, z = 1.3, w = 5.4, d = 2.4, h = 3.1, yaw = B },
	{ model = "shelf", cell = "landing", x = 56.2, z = 16.8, w = 1.6, d = 5.4, h = 7.6, yaw = L },
	{ model = "vanity", cell = "bedroom", x = 71, z = 1.2, w = 5, d = 2.2, h = 3, yaw = B },
	{ model = "pile", cell = "attic", x = 31.4, z = 19.4, w = 4, d = 4, h = 4, yaw = R },
} :: { Furniture }
for _, f in House.furniture do
	table.insert(
		House.cells[f.cell].boxes,
		{ x0 = f.x - f.w / 2, x1 = f.x + f.w / 2, z0 = f.z - f.d / 2, z1 = f.z + f.d / 2 }
	)
end
for _, t in House.things do
	House.thing[t.id] = t
	if t.w > 0 and not t.extra then
		table.insert(
			House.cells[t.cell].boxes,
			{ x0 = t.x - t.w / 2, x1 = t.x + t.w / 2, z0 = t.z - t.d / 2, z1 = t.z + t.d / 2 }
		)
	end
end

-- windows on the front wall: whoever stands there leaves breath on the glass
House.windows = {
	{ id = "w1", cell = "kitchen", x = 7 },
	{ id = "w2", cell = "kitchen", x = 20 },
	{ id = "w3", cell = "hall", x = 34 },
	{ id = "w4", cell = "hall", x = 51 },
	{ id = "w5", cell = "parlour", x = 66 },
	{ id = "w6", cell = "parlour", x = 79 },
	{ id = "w7", cell = "nursery", x = 7 },
	{ id = "w8", cell = "nursery", x = 20 },
	{ id = "w9", cell = "landing", x = 34 },
	{ id = "w10", cell = "landing", x = 52 },
	{ id = "w11", cell = "bedroom", x = 64 },
	{ id = "w12", cell = "bedroom", x = 78 },
	{ id = "w13", cell = "attic", x = 43 },
}
-- boards that creak
House.boards = {
	{ cell = "kitchen", x = 22, z = 14 },
	{ cell = "hall", x = 43, z = 11 },
	{ cell = "hall", x = 32, z = 20 },
	{ cell = "parlour", x = 78, z = 14 },
	{ cell = "nursery", x = 20, z = 12 },
	{ cell = "landing", x = 40, z = 15 },
	{ cell = "landing", x = 53, z = 19 },
	{ cell = "bedroom", x = 66, z = 15 },
	{ cell = "attic", x = 44, z = 14 },
	{ cell = "mainstairs", x = 43, z = 26 },
	{ cell = "backstairs", x = 14, z = 26 },
	{ cell = "sidestairs", x = 72, z = 26 },
}
-- where the sack of flour lands
House.flour = { cell = "kitchen", x = 22.5, z = 9.5, r = 5 }

function House.floor(c: string, x: number): number
	local k = House.cells[c]
	if not k.stairs then
		return k.y
	end
	local low, high = k.low :: number, k.high :: number
	return k.y + House.Up * math.clamp((x - low) / (high - low), 0, 1)
end

-- the cell a point of the walls belongs to is never asked for: people always carry their cell with them
function House.inside(c: string, x: number, z: number, slack: number): boolean
	local k = House.cells[c]
	return k ~= nil and x >= k.x0 - slack and x <= k.x1 + slack and z >= k.z0 - slack and z <= k.z1 + slack
end

--[[ One step of anything that walks or rolls. Returns the new cell, x, z and the shut door it bumped into. ]]
function House.move(
	c: string,
	x: number,
	z: number,
	dx: number,
	dz: number,
	r: number,
	shut: Shut
): (string, number, number, string?)
	local k = House.cells[c]
	local bump: string? = nil
	-- along x
	local nx = x + dx
	local lo, hi = k.x0 + r, k.x1 - r
	local inside = z >= k.z0 + r - 0.01 and z <= k.z1 - r + 0.01
	local band0, band1 = -math.huge, math.huge -- standing in a doorway of the front or back wall: only its width is free
	if not inside then
		for _, w in k.ways do
			if w.axis == "z" and w.walk and x > w.lo and x < w.hi and ((w.side > 0) == (z > (k.z0 + k.z1) / 2)) then
				band0, band1 = w.lo + r, w.hi - r
			end
		end
	end
	for _, w in k.ways do
		if w.axis == "x" and w.walk and z >= w.lo + r - 0.01 and z <= w.hi - r + 0.01 then
			local closed = w.door ~= nil and shut(w.door)
			if closed then
				if (w.side > 0 and nx > hi) or (w.side < 0 and nx < lo) then
					bump = w.door
				end
			elseif w.side > 0 then
				hi = w.at + 0.1
			else
				lo = w.at - 0.1
			end
		end
	end
	nx = math.clamp(nx, math.max(lo, band0), math.max(math.min(hi, band1), math.max(lo, band0)))
	for _, b in k.boxes do
		if z > b.z0 - r and z < b.z1 + r then
			if x <= b.x0 - r + 0.01 and nx > b.x0 - r then
				nx = b.x0 - r
			elseif x >= b.x1 + r - 0.01 and nx < b.x1 + r then
				nx = b.x1 + r
			end
		end
	end
	for _, w in k.ways do
		if w.axis == "x" and w.walk and z > w.lo and z < w.hi and (nx - w.at) * w.side > 0 then
			return w.to, nx, z, nil
		end
	end
	-- along z
	local nz = z + dz
	lo, hi = k.z0 + r, k.z1 - r
	band0, band1 = -math.huge, math.huge
	if nx < k.x0 + r - 0.01 or nx > k.x1 - r + 0.01 then
		for _, w in k.ways do
			if w.axis == "x" and w.walk and z > w.lo and z < w.hi then
				band0, band1 = w.lo + r, w.hi - r
			end
		end
	end
	for _, w in k.ways do
		if w.axis == "z" and w.walk and nx >= w.lo + r - 0.01 and nx <= w.hi - r + 0.01 then
			local closed = w.door ~= nil and shut(w.door)
			if closed then
				if (w.side > 0 and nz > hi) or (w.side < 0 and nz < lo) then
					bump = w.door
				end
			elseif w.side > 0 then
				hi = w.at + 0.1
			else
				lo = w.at - 0.1
			end
		end
	end
	nz = math.clamp(nz, math.max(lo, band0), math.max(math.min(hi, band1), math.max(lo, band0)))
	for _, b in k.boxes do
		if nx > b.x0 - r and nx < b.x1 + r then
			if z <= b.z0 - r + 0.01 and nz > b.z0 - r then
				nz = b.z0 - r
			elseif z >= b.z1 + r - 0.01 and nz < b.z1 + r then
				nz = b.z1 + r
			end
		end
	end
	for _, w in k.ways do
		if w.axis == "z" and w.walk and nx > w.lo and nx < w.hi and (nz - w.at) * w.side > 0 then
			return w.to, nx, nz, nil
		end
	end
	return c, nx, nz, bump
end

--[[ Is there a free line between two points? y = real height of both. Furniture does not hide anything. ]]
function House.sight(
	c: string,
	x: number,
	z: number,
	y: number,
	c2: string,
	x2: number,
	z2: number,
	y2: number,
	shut: Shut
): boolean
	local at = c
	local from: string? = nil
	local dx, dz = x2 - x, z2 - z
	for _ = 1, 6 do
		if at == c2 then
			return true
		end
		local k = House.cells[at]
		-- where does the line leave this cell, wall included
		local tx = if dx > 0 then (k.x1 + 0.5 - x) / dx elseif dx < 0 then (k.x0 - 0.5 - x) / dx else math.huge
		local tz = if dz > 0 then (k.z1 + 0.5 - z) / dz elseif dz < 0 then (k.z0 - 0.5 - z) / dz else math.huge
		local t = math.min(tx, tz)
		if t > 1 then
			t = 1 -- the target sits in the wall itself: a door
		end
		local axis = if tx < tz then "x" else "z"
		local side = if axis == "x" then (if dx > 0 then 1 else -1) else (if dz > 0 then 1 else -1)
		local along = if axis == "x" then z + dz * t else x + dx * t
		local up = y + (y2 - y) * t
		local go: string? = nil
		for _, w in k.ways do
			if w.axis == axis and w.side == side and w.to ~= from and along > w.lo and along < w.hi then
				local floor = House.floor(w.to, x + dx * t)
				if up > floor - 0.5 and up < floor + House.Tall and not (w.door and shut(w.door)) then
					go = w.to
					break
				end
			end
		end
		if not go then
			return false
		end
		from, at = at, go
	end
	return false
end

-- ------------------------------------------------------------------------------------------------ finding the way
export type Point = { cell: string, x: number, z: number, door: string? }

local R0 = Config.Body + 0.15

local function clear(k: Cell, x0: number, z0: number, x1: number, z1: number): boolean
	for _, b in k.boxes do
		local ax, bx, az, bz = b.x0 - R0 + 0.1, b.x1 + R0 - 0.1, b.z0 - R0 + 0.1, b.z1 + R0 - 0.1
		-- slab test
		local t0, t1 = 0, 1
		local hit = true
		for i = 1, 2 do
			local p, d, lo, hi = x0, x1 - x0, ax, bx
			if i == 2 then
				p, d, lo, hi = z0, z1 - z0, az, bz
			end
			if math.abs(d) < 1e-6 then
				if p <= lo or p >= hi then
					hit = false
					break
				end
			else
				local a, e = (lo - p) / d, (hi - p) / d
				if a > e then
					a, e = e, a
				end
				t0, t1 = math.max(t0, a), math.min(t1, e)
				if t0 >= t1 then
					hit = false
					break
				end
			end
		end
		if hit then
			return false
		end
	end
	return true
end

local corners: { [string]: { { number } } } = {}
for _, k in list do
	local cs = {}
	for _, b in k.boxes do
		for _, p in
			{
				{ b.x0 - R0, b.z0 - R0 },
				{ b.x1 + R0, b.z0 - R0 },
				{ b.x0 - R0, b.z1 + R0 },
				{ b.x1 + R0, b.z1 + R0 },
			}
		do
			if
				p[1] > k.x0 + R0 - 0.1
				and p[1] < k.x1 - R0 + 0.1
				and p[2] > k.z0 + R0 - 0.1
				and p[2] < k.z1 - R0 + 0.1
			then
				table.insert(cs, p)
			end
		end
	end
	corners[k.id] = cs
end

-- round the furniture of one room: adds the points between, and the goal
local function across(k: Cell, x0: number, z0: number, x1: number, z1: number, out: { Point })
	if not clear(k, x0, z0, x1, z1) then
		local cs = corners[k.id]
		local n = #cs
		local cost, from, done = table.create(n, math.huge), table.create(n, 0), table.create(n, false)
		for i, p in cs do
			if clear(k, x0, z0, p[1], p[2]) then
				cost[i] = math.sqrt((p[1] - x0) ^ 2 + (p[2] - z0) ^ 2)
			end
		end
		local best, last = math.huge, 0
		while true do
			local at, c = 0, math.huge
			for i = 1, n do
				if not done[i] and cost[i] < c then
					at, c = i, cost[i]
				end
			end
			if at == 0 or c >= best then
				break
			end
			done[at] = true
			local p = cs[at]
			if clear(k, p[1], p[2], x1, z1) then
				local all = c + math.sqrt((p[1] - x1) ^ 2 + (p[2] - z1) ^ 2)
				if all < best then
					best, last = all, at
				end
			end
			for i, q in cs do
				if not done[i] then
					local e = c + math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2)
					if e < cost[i] and clear(k, p[1], p[2], q[1], q[2]) then
						cost[i], from[i] = e, at
					end
				end
			end
		end
		local back = {}
		while last ~= 0 do
			table.insert(back, 1, cs[last])
			last = from[last]
		end
		for _, p in back do
			table.insert(out, { cell = k.id, x = p[1], z = p[2] })
		end
	end
	table.insert(out, { cell = k.id, x = x1, z = z1 })
end

-- which way out of a cell leads to another cell: worked out once, over the walkable openings
local nextWay: { [string]: { [string]: Way } } = {}
House.steps = {} :: { [string]: { [string]: number } } -- how many cells apart
for _, goal in list do
	local seen: { [string]: number } = { [goal.id] = 0 }
	local dist: { [string]: number } = { [goal.id] = 0 }
	local open = { goal.id }
	nextWay[goal.id] = {}
	while #open > 0 do
		local bi = 1
		for i, id in open do
			if dist[id] < dist[open[bi]] then
				bi = i
			end
		end
		local id = table.remove(open, bi) :: string
		for _, w in House.cells[id].ways do
			if w.walk then
				local len = dist[id] + (if House.cells[w.to].stairs then 34 else 24)
				if len < (dist[w.to] or math.huge) then
					dist[w.to] = len
					seen[w.to] = seen[id] + 1
					for _, v in House.cells[w.to].ways do
						if v.to == id and v.walk then
							nextWay[goal.id][w.to] = v
						end
					end
					table.insert(open, w.to)
				end
			end
		end
	end
	House.steps[goal.id] = seen
end

-- the points to walk through, the goal last. The goal is moved to a free spot if something stands on it.
function House.path(c: string, x: number, z: number, c2: string, x2: number, z2: number): { Point }
	local out: { Point } = {}
	local at, ax, az = c, x, z
	local k0 = House.cells[c]
	if x > k0.x0 + R0 and x < k0.x1 - R0 and z > k0.z0 + R0 and z < k0.z1 - R0 then
		-- start clear of the furniture (a doorway is always clear)
		ax, az = House.free(c, x, z)
		if ax ~= x or az ~= z then
			table.insert(out, { cell = c, x = ax, z = az })
		end
	end
	for _ = 1, 8 do
		local k = House.cells[at]
		if at == c2 then
			local gx, gz = House.free(c2, x2, z2)
			across(k, ax, az, gx, gz, out)
			break
		end
		local w = nextWay[c2][at]
		if not w then
			break
		end
		local mid = (w.lo + w.hi) / 2
		local bx, bz, ox, oz = mid, mid, mid, mid
		if w.axis == "x" then
			bx, ox = w.at - w.side * (R0 + 0.6), w.at + w.side * (R0 + 0.6)
		else
			bz, oz = w.at - w.side * (R0 + 0.6), w.at + w.side * (R0 + 0.6)
		end
		across(k, ax, az, bx, bz, out)
		out[#out].door = w.door
		table.insert(out, { cell = w.to, x = ox, z = oz, door = w.door })
		at, ax, az = w.to, ox, oz
	end
	return out
end

-- the nearest spot where a person can stand
function House.free(c: string, x0: number, z0: number): (number, number)
	local k = House.cells[c]
	local ax, bx, az, bz = k.x0 + R0, k.x1 - R0, k.z0 + R0, k.z1 - R0
	local function ok(x: number, z: number): boolean
		if x < ax - 0.01 or x > bx + 0.01 or z < az - 0.01 or z > bz + 0.01 then
			return false
		end
		for _, b in k.boxes do
			if x > b.x0 - R0 and x < b.x1 + R0 and z > b.z0 - R0 and z < b.z1 + R0 then
				return false
			end
		end
		return true
	end
	local x, z = math.clamp(x0, ax, bx), math.clamp(z0, az, bz)
	if ok(x, z) then
		return x, z
	end
	for ring = 1, 24 do
		for i = 0, 15 do
			local a = i * math.pi / 8
			local px, pz = x + math.cos(a) * ring * 0.4, z + math.sin(a) * ring * 0.4
			if ok(px, pz) then
				return px, pz
			end
		end
	end
	return x, z
end

-- where to stand to use a thing, on the free side in front of it
function House.stand(t: Thing, c: string?, dist: number?): (string, number, number)
	local d = (dist or 2.2) + t.d / 2
	local cx = t.cell
	if t.kind == "door" then
		-- on the side of the one who asks
		local o = House.openings[1]
		for _, e in House.openings do
			if e.door == t.id then
				o = e
			end
		end
		cx = if c == o.b then o.b else o.a
		local s = if cx == o.b then 1 else -1
		local dx, dz
		if o.axis == "x" then
			dx, dz = House.free(cx, t.x + s * 3.2, t.z + 4)
		else
			dx, dz = House.free(cx, t.x + 4, t.z + s * 3.2)
		end
		return cx, dx, dz
	end
	local x, z =
		t.x - math.sin(t.yaw) * (if t.w > 0 then d else 1.8), t.z - math.cos(t.yaw) * (if t.w > 0 then d else 1.8)
	x, z = House.free(cx, x, z)
	return cx, x, z
end

return House
