--!strict
--!optimize 2
--[[ "One more": who sits where when you go back into the same house, and what it pays. Changes no wall and moves nothing.

Trips.pay(trip) -> number                 buttons for the person of this trip (1 = the first of the night)
Trips.places(night) -> { Place }          every spot where somebody can sit, without the one of the night itself
Trips.next(night, trip, used) -> Person   used = the rooms people sat in tonight, the last one last
Trips.view(night, person) -> Night        the same house with this person at the end of the yarn: for lanes and yarn
Trips.trap(night, person, traps) -> { x, z }?   where the new mousetrap of this trip lies
]]
local Config = require("../Config")
local Contract = require("../Contract")
local House = require("./House")
local Night = require("./Night")
local Rooms = require("./Rooms")
local Walk = require("./Walk")

local Trips = {}

type Pt = { x: number, z: number }
export type Place = {
	room: number,
	x: number,
	z: number,
	route: { Pt },
	length: number,
	narrow: number, -- studs of narrow pieces on the way: there you have to look
}

function Trips.pay(trip: number): number
	return Config.TripPay[math.min(trip, #Config.TripPay)]
end

-- The yarn from the doorstep to a spot. nil when there is no way (closed courtyard).
local function yarn(night: Contract.Night, room: number, x: number, z: number): ({ Pt }?, number)
	local from = { x = night.start.x, z = 0 }
	local r = Walk.route(night, 1, from, room, { x = x, z = z })
	if not r then
		return nil, 0
	end
	local pts: { Pt } = { from }
	for _, w in r.ways do
		local p = pts[#pts]
		if math.abs(w.x - p.x) + math.abs(w.z - p.z) > 0.01 then
			table.insert(pts, { x = w.x, z = w.z })
		end
	end
	return pts, r.length
end

-- Everything solid in a room, as boxes.
local function solid(night: Contract.Night, room: Contract.Room): { Walk.Box }
	local list: { Walk.Box } = {}
	for _, it in room.items do
		local size = Rooms.items[it.what]
		local w, d = size.w, size.d
		if it.face % 2 == 1 then
			w, d = d, w
		end
		table.insert(list, { x0 = it.x - w / 2, z0 = it.z - d / 2, x1 = it.x + w / 2, z1 = it.z + d / 2 })
	end
	for _, b in night.blocks do
		if b.room == room.id then
			table.insert(list, { x0 = b.x - b.w / 2, z0 = b.z - b.d / 2, x1 = b.x + b.w / 2, z1 = b.z + b.d / 2 })
		end
	end
	if room.island then
		table.insert(list, room.island)
	end
	return list
end

-- How far a spot is from the yarn of the night itself: that is where most of your dolls walk.
local function aside(night: Contract.Night, x: number, z: number): number
	local best = math.huge
	for i = 2, #night.route do
		local a, b = night.route[i - 1], night.route[i]
		local dx, dz = b.x - a.x, b.z - a.z
		local l2 = math.max(dx * dx + dz * dz, 1e-6)
		local k = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / l2, 0, 1)
		best = math.min(best, (a.x + dx * k - x) ^ 2 + (a.z + dz * k - z) ^ 2)
	end
	return math.sqrt(best)
end

local function near(list: { any }, x: number, z: number, r: number): boolean
	for _, o in list do
		if (o.x - x) ^ 2 + (o.z - z) ^ 2 < r * r then
			return true
		end
	end
	return false
end

-- The best spot of a room: deep in it, off the old yarn, nothing standing in the way or round the chair.
local function spot(night: Contract.Night, room: Contract.Room): Place?
	local boxes = solid(night, room)
	local best: Place?, worth = nil, 5
	for x = room.x * 10 + 3.5, (room.x + room.w) * 10 - 3.5, 1.5 do
		for z = room.z * 10 + 3.5, (room.z + room.d) * 10 - 3.5, 1.5 do
			local ok = not near(night.treasures, x, z, 4)
				and not near(night.traps, x, z, 5)
				and not near(night.buttons, x, z, 2.5)
				and not (night.lever and near({ night.lever }, x, z, 6))
			for _, b in boxes do
				ok = ok and not (x > b.x0 - 2.2 and x < b.x1 + 2.2 and z > b.z0 - 2.2 and z < b.z1 + 2.2)
			end
			if not ok then
				continue
			end
			local v = math.min(aside(night, x, z), 14)
			for _, id in room.doors do
				local d = night.doors[id]
				v = math.min(v, math.sqrt((d.x - x) ^ 2 + (d.z - z) ^ 2))
			end
			if v > worth then
				local route, length = yarn(night, room.id, x, z)
				if route then
					-- the last bit must be free: the rest is the way everybody walks
					local a = route[#route - 1]
					for _, b in boxes do
						ok = ok and (b == room.island or not Walk.hits(a, { x = x, z = z }, b, 1.4))
					end
					if ok then
						best = { room = room.id, x = x, z = z, route = route, length = length, narrow = 0 }
						worth = v
					end
				end
			end
		end
	end
	return best
end

local function narrows(night: Contract.Night, p: Place): number
	local sum = 0
	for _, q in Night.way(Trips.view(night, p :: any)).narrow do
		sum += q[2] - q[1]
	end
	return sum
end

local cache: { [Contract.Night]: { Place } } = setmetatable({}, { __mode = "k" }) :: any
function Trips.places(night: Contract.Night): { Place }
	local list = cache[night]
	if list then
		return list
	end
	list = {}
	for _, room in night.rooms do
		-- night 1 has no side rooms: there the blind ends of its halls count too
		local good = room.id ~= 1
			and not room.far
			and not room.closed
			and not room.narrow
			and room.id ~= night.person.room
		if good and (room.kind ~= "hall" or night.night == 1) then
			local p = spot(night, room)
			if p and p.length > 95 then
				p.narrow = narrows(night, p)
				table.insert(list, p)
			end
		end
	end
	cache[night] = list
	return list
end

-- How deep in the house: a part of the way of the night itself. Person 2, 3, 4, and every later one.
local DEEP = { 0, 0.65, 0.8, 0.95 }

-- Rooms for person 2 and 3 that a test has picked (scripts/pin.luau): whoever looks gets them out, whoever never looks
-- does not. The rule above is only right most of the time, because meetings fall on the same spots of the yarn every time.
Trips.pinned = {
	[1] = { 5, 6 },
	[2] = { 9, 5 },
	[3] = { 13, 10 },
	[4] = { 9, 21 },
	[6] = { 7, 12 },
	[7] = { 18, 14 },
	[8] = { 13, 20 },
	[9] = { 9, 12 },
	[10] = { 13, 20 },
	[11] = { 9, 15 },
	[12] = { 14, 13 },
	[13] = { 22, 11 },
	[14] = { 11, 13 },
	[15] = { 10, 14 },
	[16] = { 7, 17 },
	[17] = { 7, 16 },
	[18] = { 7, 16 },
	[19] = { 13, 16 },
	[20] = { 7, 18 },
	[21] = { 5, 9 },
	[22] = { 15, 19 },
	[23] = { 8, 19 },
	[24] = { 15, 19 },
	[25] = { 7, 29 },
}

function Trips.next(night: Contract.Night, trip: number, used: { number }): Contract.Person
	local list = table.clone(Trips.places(night))
	-- the chair of the night itself is free again, too
	local own: Place = {
		room = night.person.room,
		x = night.person.x,
		z = night.person.z,
		route = night.route,
		length = night.length,
		narrow = 0,
	}
	own.narrow = narrows(night, own)
	table.insert(list, own)
	local deep = DEEP[math.min(trip, #DEEP)]
	local last = used[#used]
	local pin = Trips.pinned[night.night]
	local best: Place?, worth = nil, math.huge
	for _, p in list do
		-- far enough in, and with narrow pieces on the way: without them nobody has to look (scripts/places)
		local v = math.abs(p.length / night.length - deep) * 100
		v += math.max(0, own.narrow * (deep - 0.1) - p.narrow)
		for i, room in used do
			if room == p.room then
				v += 1000 + i -- somebody sat here: rather a new room, else the one longest ago
			end
		end
		if p.room == last then
			v += 1e6
		elseif pin and p.room == pin[trip - 1] then
			v = -1
		end
		if v < worth then
			best, worth = p, v
		end
	end
	local place = best :: Place
	-- everybody but the one this night is about
	local names: { { name: string, colour: string } } = {}
	for _, o in Night.people do
		if o.name ~= night.name then
			table.insert(names, o)
		end
	end
	local who = names[(night.night * 3 + trip) % #names + 1]
	return {
		name = who.name,
		colour = who.colour,
		pay = Trips.pay(trip),
		room = place.room,
		x = place.x,
		z = place.z,
		route = place.route,
		length = place.length,
	}
end

function Trips.view(night: Contract.Night, who: Contract.Person): Contract.Night
	local v = table.clone(night)
	v.name, v.colour = who.name, who.colour
	v.person = { room = who.room, x = who.x, z = who.z }
	v.route, v.length = who.route, who.length
	return v
end

-- About half way along the new yarn, where there is room to step round it.
function Trips.trap(night: Contract.Night, who: Contract.Person, traps: { any }): Pt?
	local way = Night.way(Trips.view(night, who))
	for _, share in { 0.5, 0.4, 0.6, 0.3, 0.7, 0.8 } do
		local x, z = Night.along(way, way.length * share)
		local room = House.roomAt(night, x, z)
		local ok = room ~= nil and not room.narrow and not near(traps, x, z, 6) and z > 8
		if room then
			ok = ok and not near(night.treasures, x, z, 4) and not near({ who }, x, z, 6)
			for _, id in room.doors do
				ok = ok and not near({ night.doors[id] }, x, z, 4)
			end
		end
		if ok then
			return { x = x, z = z }
		end
	end
	return nil
end

return Trips
