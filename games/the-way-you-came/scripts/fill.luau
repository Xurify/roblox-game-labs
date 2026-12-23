--!nocheck
-- Does the house fill up with you? One night: lune run scripts/fill [runs] [night] [people] [who: wait or clumsy]
-- All nights side by side: bash scripts/side.sh fill "1 2 3 4 6 7 8 9 10 11 12" 20
-- For every trip: how many of all runs bring that person out | dolls in the house on average (most at once) | the longest
-- time without a doll within 12 studs, a pickup, a lever or a touch: middle of all runs, and in how many it is over 20 s |
-- buttons this trip earned with the person. Then: dolls broken, holes, and pairs that got past each other at a hole.
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Run = require("../src/shared/Sim/Run")
local RUNS = tonumber(process.args[1]) or 20
local n = tonumber(process.args[2]) or 1
local PEOPLE = tonumber(process.args[3]) or 3
local HOW = process.args[4] or "wait"
local LOUD = { pick = true, lever = true, close = true, trap = true, caught = true }

local tick, take = Run.tick, Run.take
local now, trips, broke, passed, holes, again, least, where = 0, {}, 0, 0, 0, 0, 99, {}
local close = {}
local function trip(run)
	local c = trips[run.trip]
	if not c then
		c = { ticks = 0, sum = 0, max = 0, limit = 0, quiet = {}, hush = 0, from = nil, have = {} }
		trips[run.trip] = c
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
					passed += 1
					least = math.min(least, close[key])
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
		local c = trips[run.trip]
		if c and c.from and (LOUD[e.topic] and not (e.topic == "lever" and e.data.k > 0)) then
			c.from = now
		elseif e.topic == "saved" then
			table.insert(c.have, e.data.have)
		elseif e.topic == "broken" then
			broke += if e.data.other then 2 else 1
			if e.data.other and not e.data.hole then
				again += 1
			end
		end
	end
	return list
end

local house = Night.make(n)
local lane = Bots.lane(house)
local out, secs = {}, 0
for i = 1, RUNS do
	close = {}
	local o = Bots.play(house, HOW, i + 700, lane, PEOPLE)
	secs += o.seconds
	holes += #(o.run.holes or {})
	for k = 1, o.saved do
		out[k] = (out[k] or 0) + 1
	end
	for k, c in trips do
		if c.from then
			table.insert(c.quiet, c.hush)
			if c.hush > 20 then
				table.insert(where, string.format("trip %d run %d: %.0f s to %.0f,%.0f%s", k, i, c.hush, c.at[1], c.at[2], if c.at[3] then " back" else ""))
			end
			c.from = nil
		end
	end
end
local text = string.format("night %2d", n)
local last = 0
for i, c in trips do
	table.sort(c.quiet)
	local over, have = 0, 0
	for _, q in c.quiet do
		over += if q > 20 then 1 else 0
	end
	for _, h in c.have do
		have += h / #c.have
	end
	text ..= string.format(
		" | %d: %3d%% out, dolls %.1f (%d of %d), quiet %2.0f s, over 20: %3d%%, +%.0f",
		i,
		(out[i] or 0) / RUNS * 100,
		c.sum / math.max(1, c.ticks),
		c.max,
		c.limit,
		c.quiet[#c.quiet // 2 + 1] or 0,
		over / math.max(1, #c.quiet) * 100,
		have - last
	)
	last = have
end
print(
	text
		.. string.format(
			" | a night: %.0f s, %.1f broken, %.1f holes, %.1f got past (nearest %.1f), %.1f broke at a hole",
			secs / RUNS,
			broke / RUNS,
			holes / RUNS,
			passed / RUNS,
			least,
			again / RUNS
		)
)
if process.args[5] then
	print("    " .. table.concat(where, "; "))
end
