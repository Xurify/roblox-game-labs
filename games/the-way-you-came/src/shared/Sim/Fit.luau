--!strict
--[[ What is put into a finished house: wardrobes to hide in, and the second lock beside the gate. It uses no dice and moves no
wall, so the pinned houses stay as they were tested.

Fit.wardrobes(night)          fills night.wardrobes: the first in the entrance hall, then about one every 120 studs of yarn
Fit.lock(night)               night.lock: beside the gate, on the side you come from
Fit.inside(w, x, z) -> boolean      in this wardrobe
Fit.within(night, x, z) -> Wardrobe?
Fit.front(w), Fit.deep(w) -> x, z   the spot in front of its doors, and where you stand in it
]]
local House = require("./House")
local Rooms = require("./Rooms")

local Fit = {}
local CELL = 10
local WALL = 0.5

export type Wardrobe = House.Wardrobe

Fit.W, Fit.D, Fit.H = 4.6, 3.4, 8.8
Fit.Every, Fit.Most = 120, 5

function Fit.inside(w: Wardrobe, x: number, z: number): boolean
	return House.isIn(w, x, z)
end

function Fit.within(night: any, x: number, z: number): Wardrobe?
	for _, w in night.wardrobes or {} do
		if House.isIn(w, x, z) then
			return w
		end
	end
	return nil
end

function Fit.front(w: Wardrobe): (number, number)
	local f = House.face[w.face]
	return w.x + f[1] * (WALL + Fit.D + 1.6), w.z + f[2] * (WALL + Fit.D + 1.6)
end

function Fit.deep(w: Wardrobe): (number, number)
	local f = House.face[w.face]
	return w.x + f[1] * (WALL + Fit.D * 0.42), w.z + f[2] * (WALL + Fit.D * 0.42)
end

local function toLine(ax: number, az: number, bx: number, bz: number, x: number, z: number): number
	local dx, dz = bx - ax, bz - az
	local k = math.clamp(((x - ax) * dx + (z - az) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
	return math.sqrt((ax + dx * k - x) ^ 2 + (az + dz * k - z) ^ 2)
end

-- Nearest the yarn comes, and how many studs from the doorstep that is.
local function toYarn(night: any, x: number, z: number): (number, number)
	local best, at, s = math.huge, 0, 0
	for i = 2, #night.route do
		local a, b = night.route[i - 1], night.route[i]
		local d = toLine(a.x, a.z, b.x, b.z, x, z)
		if d < best then
			best, at = d, s
		end
		s += math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
	end
	return best, at
end

-- Is this piece of wall free of doors, windows, lamps and the things you need? half = studs to each side
local function free(
	night: any,
	room: any,
	x: number,
	z: number,
	face: number,
	half: number,
	deep: number,
	cover: boolean?
): boolean
	local f = House.face[face]
	local tx, tz = math.abs(f[2]), math.abs(f[1])
	local function near(px: number, pz: number, r: number, out: number): boolean
		return math.abs((px - x) * tx + (pz - z) * tz) < half + r and math.abs((px - x) * f[1] + (pz - z) * f[2]) < out
	end
	local x0, x1 = room.x * CELL + WALL, (room.x + room.w) * CELL - WALL
	local z0, z1 = room.z * CELL + WALL, (room.z + room.d) * CELL - WALL
	if x - tx * half < x0 - 0.01 or x + tx * half > x1 + 0.01 then
		if tx > 0 then
			return false
		end
	end
	if tz > 0 and (z - tz * half < z0 - 0.01 or z + tz * half > z1 + 0.01) then
		return false
	end
	for _, id in room.doors do
		local d = night.doors[id]
		if near(d.x, d.z, House.gap(d.style) + 1.2, 3) then
			return false
		end
	end
	if room.id == night.start.room and near(night.start.x, 0, 7.5, 3) then
		return false -- the front door swings open against this wall
	end
	for _, w in night.windows do
		if near(w.x, w.z, if w.court then 4.6 else 4, 2) and not (cover and near(w.x, w.z, -1.5, 2)) then
			return false
		end
	end
	for _, l in night.lamps do
		if near(l.x, l.z, 1.2, deep + 1.5) then
			return false
		end
	end
	local things = { night.person, night.lever, night.lock }
	for _, list in { night.treasures, night.buttons, night.traps, night.wardrobes or {} } do
		table.move(list, 1, #list, #things + 1, things)
	end
	for _, t in things do
		if t and near(t.x, t.z, 1.5, deep + 3.5) then
			return false
		end
	end
	return true
end

-- Furniture and pictures that stood there make room.
local function clear(night: any, room: any, x: number, z: number, face: number, half: number, deep: number)
	local f = House.face[face]
	local tx, tz = math.abs(f[2]), math.abs(f[1])
	for i = #room.items, 1, -1 do
		local it = room.items[i]
		local size = Rooms.items[it.what]
		local w, d = size.w / 2, size.d / 2
		if it.face % 2 == 1 then
			w, d = d, w
		end
		local along = math.abs((it.x - x) * tx + (it.z - z) * tz)
		local out = (it.x - x) * f[1] + (it.z - z) * f[2]
		if along < half + (if tx > 0 then w else d) and out - (if tx > 0 then d else w) < deep + 3 then
			table.remove(room.items, i)
		end
	end
	for i = #night.windows, 1, -1 do
		local w = night.windows[i]
		if w.room == room.id and w.face == face and math.abs((w.x - x) * tx + (w.z - z) * tz) < half then
			table.remove(night.windows, i)
		end
	end
	for i = #night.pictures, 1, -1 do
		local p = night.pictures[i]
		if
			p.room == room.id
			and p.face == face
			and math.abs((p.x - x) * tx + (p.z - z) * tz) < half + p.size / 2 + 0.6
		then
			table.remove(night.pictures, i)
		end
	end
end

-- Every place along the walls of a room.
local function walls(room: any, step: number, each: (number, number, number) -> ())
	local x0, z0, w, d = room.x * CELL, room.z * CELL, room.w * CELL, room.d * CELL
	for s = step, w - step, step do
		each(x0 + s, z0, 0)
		each(x0 + s, z0 + d, 2)
	end
	for s = step, d - step, step do
		each(x0, z0 + s, 1)
		each(x0 + w, z0 + s, 3)
	end
end

function Fit.wardrobes(night: any)
	local list: { Wardrobe } = {}
	night.wardrobes = list
	local want = 0
	for n = 1, Fit.Most do
		local best: Wardrobe? = nil
		local low, bestAt = math.huge, 0
		-- the entrance hall always gets one: if every wall is taken, a window makes room
		for pass = 1, if n == 1 then 2 else 1 do
			if best then
				break
			end
			for _, room in night.rooms do
				if
					room.narrow
					or room.closed
					or room.kind == "hall"
					or room.kind == "court"
					or (n == 1 and room.id ~= 1)
				then
					continue
				end
				local taken = false
				for _, o in list do
					taken = taken or o.room == room.id
				end
				if taken or math.min(room.w, room.d) < 2 then
					continue
				end
				walls(room, 1.25, function(x, z, face)
					local w: Wardrobe = { id = n, x = x, z = z, face = face, room = room.id }
					local fx, fz = Fit.front(w)
					local gap, at = toYarn(night, fx, fz)
					-- the dolls pass in front of it, but nobody has to walk round it
					if gap < 2.2 or gap > 13 then
						return
					end
					-- it looks at the yarn
					local f = House.face[face]
					local look = 0
					for i = 1, 10 do
						if House.roomAt(night, fx + f[1] * i, fz + f[2] * i) == room then
							look = i
						end
					end
					local bad = math.abs(at - want) / 6 + math.abs(gap - 5) + (10 - look)
					if bad < low and free(night, room, x, z, face, Fit.W / 2 + 0.3, Fit.D, pass == 2) then
						best, low, bestAt = w, bad, at
					end
				end)
			end
		end
		if best then
			local w = best :: Wardrobe
			clear(night, night.rooms[w.room], w.x, w.z, w.face, Fit.W / 2 + 0.3, Fit.D)
			table.insert(list, w)
			w.id = #list
			want = math.max(want, bestAt) + Fit.Every
		else
			want += Fit.Every
		end
		if want > night.length - 25 then
			break
		end
	end
end

function Fit.lock(night: any)
	local g = night.gate
	if not g then
		return
	end
	local door = night.doors[g.door]
	local room = night.rooms[if door.a == g.room then door.b else door.a]
	local best: any = nil
	local low = math.huge
	walls(room, 0.5, function(x, z, face)
		local f = House.face[face]
		local d = math.sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
		-- on the wall of the gate itself if there is room
		local same = f[1] == -g.nx and f[2] == -g.nz
		local bad = d + (if same then 0 else 6)
		if d < 16 and bad < low and free(night, room, x, z, face, 1.5, 0.5) then
			best, low = { x = x + f[1] * 0.6, z = z + f[2] * 0.6, face = face, room = room.id }, bad
		end
	end)
	if best then
		local f = House.face[best.face]
		clear(night, room, best.x - f[1] * 0.6, best.z - f[2] * 0.6, best.face, 1.6, 1)
		night.lock = best
	end
end

return Fit
