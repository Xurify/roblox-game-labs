--!nocheck
-- Does the house fill up with you? One night: lune run scripts/fill [runs] [night] [people] [who: wait or clumsy]
-- All nights side by side: bash scripts/side.sh fill "1 2 3 4 6 7 8 9 10 11 12" 20
-- For every trip: how many of all runs bring that person out | dolls in the house on average (most at once), share of
-- the time with one in sight, runs in which you see one go past a hole | the longest
-- time without a doll within 12 studs, a pickup, a lever or a touch: middle of all runs, and in how many it is over 20 s |
-- buttons this trip earned with the person. Then: dolls broken, holes, and pairs that got past each other at a hole.
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Trips = require("../src/shared/Sim/Trips")
local g = require("./gauge")
local RUNS = tonumber(process.args[1]) or 20
local n = tonumber(process.args[2]) or 1
local PEOPLE = tonumber(process.args[3]) or 3
local HOW = process.args[4] or "wait"

-- to try other rooms: ... wait x <room of person 2> <room of person 3>
if process.args[7] then
	Trips.pinned[n] = { tonumber(process.args[6]), tonumber(process.args[7]) }
end
local house = Night.make(n)
local lane = Bots.lane(house)
local out, secs = {}, 0
for i = 1, RUNS do
	local o = Bots.play(house, HOW, i + 700, lane, PEOPLE)
	secs += o.seconds
	g.done(o)
	for k = 1, o.saved do
		out[k] = (out[k] or 0) + 1
	end
end
local text = string.format("night %2d", n)
local last = 0
for i, c in g.trips do
	local quiet, over = g.quiet(c)
	local have = 0
	for _, h in c.have do
		have += h / #c.have
	end
	text ..= string.format(
		" | %d: %3d%% out, dolls %.1f (%d of %d), in sight %2.0f%%, one at a hole %3.0f%%, quiet %2.0f s, over 20: %3d%%, +%.0f",
		i,
		(out[i] or 0) / RUNS * 100,
		c.sum / math.max(1, c.ticks),
		c.max,
		c.limit,
		c.sight / math.max(1, c.looks) * 100,
		c.edge / math.max(1, #c.quiet) * 100,
		quiet,
		over * 100,
		have - last
	)
	last = have
end
print(
	text
		.. string.format(
			" | a night: %.0f s, %.0f buttons, %.1f broken, %.1f holes, %.1f got past (nearest %.1f), %.1f broke at a hole",
			secs / RUNS,
			last,
			g.broke / RUNS,
			g.holes / RUNS,
			g.passed / RUNS,
			g.least,
			g.again / RUNS
		)
)
if process.args[5] then
	print("    " .. table.concat(g.where, "; "))
end
