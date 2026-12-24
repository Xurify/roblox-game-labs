--!nocheck
-- Chooses who sits where on trips 2 and 3 of one night by trying every place: lune run scripts/pin [runs] [night]
-- All nights side by side: bash scripts/side.sh pin "1 2 3 4 6 7 8" 40
-- Good: the careful player brings the second person out nearly always, the third most of the time but not always; nobody
-- who does not look brings them out; no quiet stretch over 20 s; more dolls than on the trip before, and you see them: a
-- full house you walk through alone is an empty one. All places are tried
-- a few times, the best ones often. A third word prints the best four. Put the line into `pinned` in Sim/Trips.
local process = require("@lune/process")
local g = require("./gauge")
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
local WANT = { [2] = { 0.92, 1 }, [3] = { 0.74, 0.9 } } -- how often the careful player gets them out, of all runs
local DOLLS = { [2] = 2.4, [3] = 3.6 }
local SIGHT = { [2] = 0.32, [3] = 0.4 } -- share of the time with a doll in sight

local function measure(p, trip, runs, blind)
	Trips.next = function(night, t, used)
		local r = real(night, t, used)
		local q = if t == trip then p else chosen[t]
		if not q then
			return r
		end
		r.room, r.x, r.z, r.route, r.length = q.room, q.x, q.z, q.route, q.length
		return r
	end
	local function rate(how, count)
		local had, got = 0, 0
		g.clear()
		for i = 1, count do
			local o = Bots.play(h, how, i, lane, trip, trip)
			g.done(o)
			had += if o.saved >= trip - 1 then 1 else 0
			got += if o.saved >= trip then 1 else 0
		end
		return got / count, if had >= count / 8 then got / had else 0
	end
	local m = { p = p }
	m.a = rate("wait", runs)
	local c = g.trips[trip]
	m.quiet, m.over = 0, 0
	m.dolls, m.sight, m.edge = 0, 0, 0
	if c then
		m.quiet, m.over = g.quiet(c)
		m.dolls = c.sum / math.max(1, c.ticks)
		m.sight = c.sight / math.max(1, c.looks)
		m.edge = c.edge / math.max(1, #c.quiet)
	end
	local want = WANT[trip]
	local v = math.abs(p.length / h.length - (if trip == 2 then 0.6 else 0.8)) * 50
	v += math.max(0, want[1] - m.a) * 1000 + math.max(0, m.a - want[2]) * 1200
	v += m.over * 200 + math.max(0, m.quiet - 15) * 4
	v += math.max(0, DOLLS[trip] - m.dolls) * 25 + (if p.room == own.room then 15 else 0)
	v += math.max(0, SIGHT[trip] - m.sight) * 350
	v += math.max(0, 0.8 - m.edge) * 90 -- and see why they do not break any more
	m.c, m.b, m.r = 0, 0, 0
	if blind then
		m.c = rate("clumsy", blind)
		_, m.b = rate("bold", blind)
		if trip == 2 then
			_, m.r = rate("right", blind)
		end
		v += math.max(0, (if trip == 2 then 0.75 else 0.5) - m.c) * 200
		v += math.max(0, m.b - 0.25) * 500 + math.max(0, m.r - 0.25) * 500
	end
	m.v = v
	return m
end
local function best(list, count)
	table.sort(list, function(a, b)
		return a.v < b.v
	end)
	local out = {}
	for i = 1, math.min(count, #list) do
		out[i] = list[i]
	end
	return out
end

for trip = 2, 3 do
	local list = {}
	local places = table.clone(all)
	if trip == 3 then
		table.insert(places, own)
	end
	for _, p in places do
		if not (chosen[trip - 1] and chosen[trip - 1].room == p.room) then
			table.insert(list, measure(p, trip, 10, nil))
		end
	end
	for _, step in { { 8, 14, 8 }, { 4, RUNS, RUNS // 2 } } do
		list = best(list, step[1])
		for i, m in list do
			list[i] = measure(m.p, trip, step[2], step[3])
		end
	end
	local m = best(list, 1)[1]
	if process.args[3] then
		for _, o in list do
			print(
				string.format(
					"  trip %d room %2d %4d studs: careful %3d, clumsy %3d, bold %3d, right %3d, dolls %.1f, sight %d, hole %d, quiet %2d (%d%% over 20 s), %.0f",
					trip,
					o.p.room,
					o.p.length,
					o.a * 100,
					o.c * 100,
					o.b * 100,
					o.r * 100,
					o.dolls,
					o.sight * 100,
					o.edge * 100,
					o.quiet,
					o.over * 100,
					o.v
				)
			)
		end
	end
	chosen[trip] = m.p
	table.insert(
		notes,
		string.format(
			"%s %d: careful %d, clumsy %d, bold %d, right %d, dolls %.1f, sight %d, hole %d, quiet %d",
			h.rooms[m.p.room].kind,
			m.p.length,
			m.a * 100,
			m.c * 100,
			m.b * 100,
			m.r * 100,
			m.dolls,
			m.sight * 100,
			m.edge * 100,
			m.quiet
		)
	)
end
print(`	[{n}] = \{ {chosen[2].room}, {chosen[3].room} \}, -- {notes[1]} | {notes[2]}`)
