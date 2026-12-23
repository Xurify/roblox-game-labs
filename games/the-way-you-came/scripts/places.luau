--!nocheck
-- Who should sit where: every place, measured for one trip. The best go into `pinned` in Sim/Trips.
-- lune run scripts/places [runs] [night] [trip] [room of person 2] [room of person 3]
-- careful = gets this person out, of those who got the one before. blind = does not, having looked until now (bold).
-- right = the same for somebody who never looked at all (trip 2 only; - = nobody like that comes so far)
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Trips = require("../src/shared/Sim/Trips")
local RUNS = tonumber(process.args[1]) or 30
local n = tonumber(process.args[2]) or 1
local trip = tonumber(process.args[3]) or 2
local before = { [2] = tonumber(process.args[4]), [3] = tonumber(process.args[5]) }
local h = Night.make(n)
local lane = Bots.lane(h)
local real = Trips.next
print(`night {n}, trip {trip}, {h.length // 1} studs`)
local all = table.clone(Trips.places(h))
if trip > 2 then
	table.insert(
		all,
		{ room = h.person.room, x = h.person.x, z = h.person.z, route = h.route, length = h.length, narrow = 0 }
	)
end
for _, p in all do
	if p.room == before[trip - 1] then
		continue
	end
	Trips.next = function(night, t, used)
		local r = real(night, t, used)
		local q = p
		if t < trip then
			for _, o in all do
				if o.room == before[t] then
					q = o
				end
			end
		end
		r.room, r.x, r.z, r.route, r.length = q.room, q.x, q.z, q.route, q.length
		return r
	end
	local function rate(how, runs)
		local had, got = 0, 0
		for i = 1, runs do
			local o = Bots.play(h, how, i, lane, trip, trip)
			had += if o.saved >= trip - 1 then 1 else 0
			got += if o.saved >= trip then 1 else 0
		end
		return if had > runs / 20 then string.format("%3d%%", got / had * 100) else "   -",
			if had > 0 then got / had else -1
	end
	local a, av = rate("wait", RUNS)
	local c, cv = rate("clumsy", RUNS)
	local b, bv = rate("bold", RUNS)
	local r, rv = "   -", -1
	if trip == 2 then
		r, rv = rate("right", RUNS)
	end
	local good = av >= 0.9 and bv <= 0.4 and rv <= 0.4
	print(
		string.format(
			"%s room %2d %-10s %3d studs, narrow %3d: careful %s, clumsy %s | gets it without looking: bold %s, right %s",
			if good then "*" else " ",
			p.room,
			h.rooms[p.room].kind,
			p.length,
			p.narrow,
			a,
			c,
			b,
			r
		)
	)
end
