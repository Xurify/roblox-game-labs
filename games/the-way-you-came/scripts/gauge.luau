--!nocheck
-- Looks over the shoulder of every simulated night: dolls in the house, quiet stretches, pairs that get past a hole.
-- local g = require("./gauge")   g.clear()   play ...   g.done() after every run   g.trips[trip] = { quiet, sum, ticks, ... }
-- quiet = the longest time of a trip without a doll within 12 studs, a pickup, a lever or a touch
local Run = require("../src/shared/Sim/Run")
local LOUD = { pick = true, lever = true, close = true, trap = true, caught = true }

local g = { trips = {}, broke = 0, passed = 0, holes = 0, again = 0, least = 99, where = {}, runs = 0 }
local tick, take = Run.tick, Run.take
local now, close = 0, {}
local function trip(run)
	local c = g.trips[run.trip]
	if not c then
		c = { ticks = 0, sum = 0, max = 0, limit = 0, quiet = {}, hush = 0, from = nil, have = {} }
		g.trips[run.trip] = c
	end
	return c
end
Run.tick = function(run, t)
	now = t
	tick(run, t)
	local p = run.players[1]
	if run.state ~= "run" or p.where ~= "in" then
		return
	end
	local c = trip(run)
	if not c.from then
		c.from, c.hush = t, 0
	end
	local list = {}
	for _, l in run.lines do
		for _, d in l.dolls do
			if d.state == "in" then
				table.insert(list, d)
				if (d.x - p.x) ^ 2 + (d.z - p.z) ^ 2 < 144 then
					c.from = t
				end
			end
		end
	end
	if t - c.from > c.hush then
		c.hush = t - c.from
		c.at = { p.x, p.z, run.person.by ~= nil }
	end
	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = list[i], list[j]
			local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
			local key = a.k .. ":" .. b.k
			if a.z > 0 and b.z > 0 and d < 4.5 and #(run.holes or {}) > 0 then
				close[key] = math.min(close[key] or 99, d)
			elseif close[key] then
				if d > 9 then
					g.passed += 1
					g.least = math.min(g.least, close[key])
					close[key] = nil
				end
			end
		end
	end
	c.ticks += 1
	c.sum += #list
	c.max = math.max(c.max, #list)
	c.limit = Run.most(run)
end
Run.take = function(run)
	local list = take(run)
	for _, e in list do
		local c = g.trips[run.trip]
		if c and c.from and (LOUD[e.topic] and not (e.topic == "lever" and e.data.k > 0)) then
			c.from = now
		elseif e.topic == "saved" then
			table.insert(c.have, e.data.have)
		elseif e.topic == "broken" then
			g.broke += if e.data.other then 2 else 1
			if e.data.other and not e.data.hole then
				g.again += 1
			end
		end
	end
	return list
end


function g.clear()
	g.trips, g.broke, g.passed, g.holes, g.again, g.least, g.where, g.runs = {}, 0, 0, 0, 0, 99, {}, 0
	close = {}
end

function g.done(o)
	g.runs += 1
	g.holes += #(o.run.holes or {})
	close = {}
	for k, c in g.trips do
		if c.from then
			table.insert(c.quiet, c.hush)
			if c.hush > 20 then
				table.insert(
					g.where,
					string.format(
						"trip %d: %.0f s to %.0f,%.0f%s",
						k,
						c.hush,
						c.at[1],
						c.at[2],
						if c.at[3] then " on the way back" else ""
					)
				)
			end
			c.from = nil
		end
	end
end

-- the middle of all quiet stretches of that trip, and the share over 20 s
function g.quiet(c)
	table.sort(c.quiet)
	local over = 0
	for _, q in c.quiet do
		over += if q > 20 then 1 else 0
	end
	return c.quiet[#c.quiet // 2 + 1] or 0, over / math.max(1, #c.quiet)
end

return g
