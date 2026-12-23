--!nocheck
-- How the four kinds of players fare in the pinned nights: lune run scripts/fare [runs]
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local RUNS = tonumber(process.args[1]) or 40
for n = 1, 5 do
	local h = Night.make(n)
	local lane = Bots.lane(h)
	for _, how in { "right", "wait", "clumsy", "slow" } do
		local c, w, g, d, s, cl, cr, gap = 0, 0, 0, 0, 0, 0, 0, 0
		for i = 101, 100 + RUNS do
			local o = Bots.play(h, how, i, lane)
			c += if o.caught then 100 / RUNS else 0
			w += o.waited / RUNS
			g += o.gateWait / RUNS
			d += o.doorWait / RUNS
			s += o.seconds / RUNS
			cl += o.close / RUNS
			cr += o.crashes / RUNS
			gap = math.max(gap, o.gap)
		end
		print(
			string.format(
				"night %d %-6s caught %3d%%  seconds %3d  waits %.1f  gate %.1f  front door %.1f  close %.1f  crash %.1f  longest quiet %.0f",
				n,
				how,
				c,
				s,
				w,
				g,
				d,
				cl,
				cr,
				gap
			)
		)
	end
end
