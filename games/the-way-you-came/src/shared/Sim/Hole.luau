--!strict
--!optimize 2
--!native
--[[ Where two dolls broke, a hole stays in the floor for the rest of the night, and dolls no longer break there: they go
round it. Every doll takes the same side of a hole, so two that meet there are always on its two sides, chest to the hole,
back to the wall. Only two that would really stand in one another still break.

The way round is written into the walk itself: `path` is `samples` with the steps near a hole moved aside. Dolls, red
prints, touches and the forecast of cracks all read `path`, on the server and on the client, so they always agree.

Hole.place(night, x, z, dx, dz) -> x, z, yaw, long   where the crack runs: along the room and off its walls. dx, dz = the
                                              way they walk there; yaw = its long side lies along x when turned by this
Hole.make(night, a, b) -> Hole                a, b = where the two stood and which way they went: { x, z, dx, dz }
Hole.at(holes, x, z, r) -> Hole?              the nearest one within r
Hole.breaks(holes, ax, az, bx, bz) -> boolean  do two dolls that stand there break each other (walls not looked at)
Hole.heading(list, i) -> (dx, dz)             which way somebody walks at that step; 0, 0 = nowhere
Hole.clear(night, hole) -> x, z               beside it, where there is room: a mousetrap that lay there jumps aside
Hole.bend(night, holes, samples, path, done) -> number   writes path[done + 1 ...]; the last steps are written again next
                                              time, because which way somebody goes shows only a moment later
]]
local Config = require("../Config")
local House = require("./House")
local Rooms = require("./Rooms")
local Walk = require("./Walk")

local Hole = {}

-- hand: 1 = they pass it on their right side, -1 = on their left
export type Hole = { x: number, z: number, hand: number, yaw: number, long: number }
export type Mark = { x: number, z: number, dx: number, dz: number }
type Sample = { number } -- t, x, z, yaw

local SIDE = 1.75 -- so far beside the middle of the hole they walk, where there is room
local FULL, FADE = 4.2, 9.5 -- so far before and after it they are all the way aside, and still on the old way
local TURN, TURNED = 6.5, 4 -- where they begin to turn their chest to it, and where they have
local PAST = 3.4 -- farther beside it than this somebody just walks by
local BODY = 0.7 -- of a doll with its back to the wall
local DOOR = 3.2 -- from the middle of the front door to where its post is in the way
local SOFT = 0.3 -- seconds before and after over which a move aside is spread
local SLIDE = 3 -- where a post is in the way: back to the old walk and out again in 1 / SLIDE seconds
local FAR = 60 -- steps one looks back and ahead to see which way somebody goes
Hole.Late = FAR + 22 -- steps that are written again: only then nothing that comes later can change them
Hole.Every = 20 -- new steps before it is worth writing

local boxes: { [any]: { Walk.Box } } = setmetatable({}, { __mode = "k" }) :: any
local function solid(night: any): { Walk.Box }
	local list = boxes[night]
	if list then
		return list
	end
	list = {}
	for _, b in night.blocks do
		table.insert(list, { x0 = b.x - b.w / 2, z0 = b.z - b.d / 2, x1 = b.x + b.w / 2, z1 = b.z + b.d / 2 })
	end
	for _, r in night.rooms do
		for _, it in r.items do
			local size = Rooms.items[it.what]
			local w, d = size.w, size.d
			if it.face % 2 == 1 then
				w, d = d, w
			end
			table.insert(list, { x0 = it.x - w / 2, z0 = it.z - d / 2, x1 = it.x + w / 2, z1 = it.z + d / 2 })
		end
		if r.island then
			table.insert(list, r.island)
		end
	end
	boxes[night] = list
	return list
end

function Hole.at(holes: { Hole }, x: number, z: number, r: number): Hole?
	local best: Hole?, near = nil, r * r
	for _, h in holes do
		local d = (h.x - x) ^ 2 + (h.z - z) ^ 2
		if d < near then
			best, near = h, d
		end
	end
	return best
end

-- to the right of somebody who walks along dx, dz
local function beside(h: Hole, x: number, z: number, dx: number, dz: number): number
	return ((x - h.x) * -dz + (z - h.z) * dx) * h.hand
end

function Hole.place(night: any, x: number, z: number, dx: number, dz: number): (number, number, number, number)
	local r = House.roomAt(night, x, z)
	local turn = math.atan2(-dz, dx)
	if not r then
		return x, z, turn, 9
	end
	local w, l = r.w * 10, r.d * 10
	x = math.clamp(x, math.min(r.x * 10 + 2.8, r.x * 10 + w / 2), math.max(r.x * 10 + w - 2.8, r.x * 10 + w / 2))
	z = math.clamp(z, math.min(r.z * 10 + 2.8, r.z * 10 + l / 2), math.max(r.z * 10 + l - 2.8, r.z * 10 + l / 2))
	if w > l * 1.2 then
		turn = 0
	elseif l > w * 1.2 then
		turn = math.pi / 2
	end
	if not r.narrow then
		turn += ((x * 5 + z * 3) % 7 - 3) * 0.05
	end
	-- the rest of the room before the next wall
	local gap = if math.abs(math.cos(turn)) > 0.7
		then math.min(x - r.x * 10, r.x * 10 + w - x)
		else math.min(z - r.z * 10, r.z * 10 + l - z)
	return x, z, turn, math.clamp(gap * 2 - 1.2, 5, if math.min(w, l) > 12 then 10.5 else 9)
end

function Hole.make(night: any, a: Mark, b: Mark): Hole
	local x, z, yaw, long = Hole.place(night, (a.x + b.x) / 2, (a.z + b.z) / 2, a.dx, a.dz)
	local h: Hole = { x = x, z = z, hand = 1, yaw = yaw, long = long }
	-- both kept left: then that is how the others do it, too
	if beside(h, a.x, a.z, a.dx, a.dz) < -0.4 and beside(h, b.x, b.z, b.dx, b.dz) < -0.4 then
		h.hand = -1
	end
	return h
end

function Hole.breaks(holes: { Hole }, ax: number, az: number, bx: number, bz: number): boolean
	local d = (ax - bx) ^ 2 + (az - bz) ^ 2
	if d >= Config.Close ^ 2 then
		return false
	end
	return d < Config.Bump ^ 2 or Hole.at(holes, (ax + bx) / 2, (az + bz) / 2, Config.HoleNear) == nil
end

function Hole.heading(list: { Sample }, i: number): (number, number)
	local s = list[i]
	local x, z = s[2], s[3]
	local function far(step: number): (number, number)
		for j = i + step, i + step * FAR, step do
			local o = list[j]
			if not o then
				break
			end
			local dx, dz = (o[2] - x) * step, (o[3] - z) * step
			if dx * dx + dz * dz > 0.64 then
				return dx, dz
			end
		end
		return 0, 0
	end
	local ax, az = far(-1)
	local bx, bz = far(1)
	local dx, dz = ax + bx, az + bz
	if dx * dx + dz * dz < 0.5 then
		dx, dz = bx, bz -- the point where they turn back
	end
	local l = math.sqrt(dx * dx + dz * dz)
	if l < 1e-3 then
		return 0, 0
	end
	return dx / l, dz / l
end

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Is there a wall in this place: near the edge of its room, and not in a doorway
local function wall(night: any, x: number, z: number): boolean
	local r = House.roomAt(night, x, z)
	if not r then
		return true
	end
	local edge = math.min(x - r.x * 10, (r.x + r.w) * 10 - x, z - r.z * 10, (r.z + r.d) * 10 - z)
	if edge >= 0.6 then
		return false
	end
	for _, id in r.doors do
		local d = night.doors[id]
		if
			math.abs((x - d.x) * d.nx + (z - d.z) * d.nz) < 1.2
			and math.abs((x - d.x) * d.nz) + math.abs((z - d.z) * d.nx) < House.gap(d.style) - 0.5
		then
			return false
		end
	end
	return true
end

-- How far a doll may step from x, z along nx, nz before its back is at the wall.
local function room(night: any, x: number, z: number, nx: number, nz: number, want: number): number
	local s = want
	while s > 0.05 do
		local q = { x = x + nx * (s + BODY), z = z + nz * (s + BODY) }
		if math.min(z, q.z) < 0.7 then
			-- on the doorstep
			if q.z < -0.7 or math.abs(q.x - night.start.x) < DOOR then
				return s
			end
		elseif House.between(night, x, z, q.x, q.z) == 0 and not wall(night, x + nx * s, z + nz * s) then
			local ok = true
			for _, b in solid(night) do
				if Walk.hits({ x = x, z = z }, q, b, 0) then
					ok = false
					break
				end
			end
			if ok then
				return s
			end
		end
		s -= 0.15
	end
	return 0
end

function Hole.clear(night: any, h: Hole): (number, number)
	local nx, nz = math.sin(h.yaw), math.cos(h.yaw) -- across it
	local a, b = room(night, h.x, h.z, nx, nz, 4.5), room(night, h.x, h.z, -nx, -nz, 4.5)
	if math.max(a, b) < 3 then
		return h.x, h.z
	end
	local s = if a >= b then a else -b
	return h.x + nx * s, h.z + nz * s
end

-- Where this step goes instead: how far to move, how much of the turn, and to which side
local function aside(night: any, h: Hole, list: { Sample }, i: number): (number, number, number, number)
	local s = list[i]
	local dx, dz = Hole.heading(list, i)
	if dx == 0 and dz == 0 then
		return 0, 0, 0, 0
	end
	local along = math.abs((s[2] - h.x) * dx + (s[3] - h.z) * dz)
	local lat = beside(h, s[2], s[3], dx, dz)
	if along >= FADE or lat > PAST or lat < -PAST then
		return 0, 0, 0, 0
	end
	local nx, nz = -dz * h.hand, dx * h.hand
	local k = smooth((FADE - along) / (FADE - FULL)) * math.clamp((s[3] + 2.5) / 1.5, 0, 1)
	local want = math.max(0, SIDE - lat) * k
	local got = if want > 0.05 then room(night, s[2], s[3], nx, nz, want) else 0
	-- chest to the hole: a quarter turn away from the side they take
	return nx * got, nz * got, smooth((TURN - along) / (TURN - TURNED)), math.atan2(nx, nz)
end

function Hole.bend(night: any, holes: { Hole }, samples: { Sample }, path: { Sample }, done: number): number
	local n = #samples
	local raw: { [number]: { number } } = {}
	local function push(j: number): { number }
		local a = raw[j]
		if not a then
			local s = samples[j]
			local h = if s[3] > -2.5 then Hole.at(holes, s[2], s[3], FADE + PAST) else nil
			a = if h then { aside(night, h, samples, j) } else { 0, 0, 0, 0 }
			raw[j] = a
		end
		return a
	end
	-- the steps not more than `span` seconds away
	local function around(i: number, span: number): (number, number)
		local t = samples[i][1]
		local from, to = i, i
		while from > 1 and t - samples[from - 1][1] <= span do
			from -= 1
		end
		while to < n and samples[to + 1][1] - t <= span do
			to += 1
		end
		return from, to
	end
	-- the same, spread over a moment: x, z, how much of the turn, to which side, and how much of it there is room for
	local soft: { [number]: { number } } = {}
	local function spread(i: number): { number }
		local have = soft[i]
		if have then
			return have
		end
		local from, to = around(i, SOFT)
		local mx, mz, turn, sin, cos = 0, 0, 0, 0, 0
		for j = from, to do
			local a = push(j)
			mx += a[1]
			mz += a[2]
			turn += a[3]
			sin += math.sin(a[4]) * a[3]
			cos += math.cos(a[4]) * a[3]
		end
		local count = to - from + 1
		mx, mz, turn = mx / count, mz / count, turn / count
		local m = math.sqrt(mx * mx + mz * mz)
		-- spread over a doorway it could end in the post
		local fits = if m > 0.05 then room(night, samples[i][2], samples[i][3], mx / m, mz / m, m) / m else 1
		have = { mx, mz, turn, math.atan2(sin, cos), fits }
		soft[i] = have
		return have
	end
	for i = done + 1, n do
		local s = samples[i]
		if #holes == 0 or s[3] <= -2.5 or not Hole.at(holes, s[2], s[3], FADE + PAST) then
			path[i] = s
			continue
		end
		local a = spread(i)
		-- before and after a post they come closer step by step, never in one jump
		local fits = a[5]
		local from, to = around(i, 1 / SLIDE)
		for j = from, to do
			fits = math.min(fits, spread(j)[5] + math.abs(samples[j][1] - s[1]) * SLIDE)
		end
		local mx, mz, turn = a[1] * fits, a[2] * fits, a[3]
		if turn < 0.01 and mx * mx + mz * mz < 1e-4 then
			path[i] = s
			continue
		end
		local yaw = s[4]
		if turn > 0.01 then
			yaw += ((a[4] - yaw + math.pi) % (math.pi * 2) - math.pi) * turn
		end
		path[i] = { s[1], s[2] + mx, s[3] + mz, yaw }
	end
	return math.max(0, n - Hole.Late)
end

return Hole
