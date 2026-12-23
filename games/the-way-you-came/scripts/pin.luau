--!nocheck
-- Chooses who sits where on trips 2 and 3 of one night by trying every place: lune run scripts/pin [runs] [night]
-- Good: the careful player brings this one out in 90%, nobody who does not look in more than 40%. Of the good ones the
-- one nearest to 0.6 and 0.8 of the way of the night. Put the line into `pinned` in Sim/Trips.
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Trips = require("../src/shared/Sim/Trips")
local RUNS = tonumber(process.args[1]) or 40
local n = tonumber(process.args[2]) or 1
local h = Night.make(n)
local lane = Bots.lane(h)
local real = Trips.next
local all = table.clone(Trips.places(h))
local own = { room = h.person.room, x = h.person.x, z = h.person.z, route = h.route, length = h.length }
local chosen, notes = {}, {}
for trip = 2, 3 do
	local list = table.clone(all)
	if trip == 3 then
		table.insert(list, own)
	end
	local best, worth, note
	for _, p in list do
		if chosen[trip - 1] and chosen[trip - 1].room == p.room then
			continue
		end
		Trips.next = function(night, t, used)
			local r = real(night, t, used)
			local q = if t == trip then p else chosen[t]
			if not q then
				return r
			end
			r.room, r.x, r.z, r.route, r.length = q.room, q.x, q.z, q.route, q.length
			return r
		end
		local function rate(how)
			local had, got = 0, 0
			for i = 1, RUNS do
				local o = Bots.play(h, how, i, lane, trip, trip)
				had += if o.saved >= trip - 1 then 1 else 0
				got += if o.saved >= trip then 1 else 0
			end
			return if had >= RUNS / 8 then got / had else -1
		end
		local a, c, b = rate("wait"), rate("clumsy"), rate("bold")
		local r = if trip == 2 then rate("right") else -1
		local v = math.abs(p.length / h.length - (if trip == 2 then 0.6 else 0.8)) * 100
		v += math.max(0, 0.9 - a) * 1000 + math.max(0, 0.8 - c) * 300
		v += math.max(0, b - 0.3) * 300 + math.max(0, r - 0.3) * 300 + (if p == own then 20 else 0)
		if not best or v < worth then
			best, worth = p, v
			note = string.format(
				"%s %d: careful %d, clumsy %d, bold %d, right %d",
				h.rooms[p.room].kind,
				p.length,
				a * 100,
				c * 100,
				b * 100,
				r * 100
			)
		end
	end
	chosen[trip] = best
	table.insert(notes, note)
end
print(`	[{n}] = \{ {chosen[2].room}, {chosen[3].room} \}, -- {notes[1]} | {notes[2]}`)
