--!nocheck
-- The plans of trips 1 to n as one line for each leg: lune run scripts/plans [trips] [players] [seed] [road]
local Plan = require("../src/shared/Sim/Plan")
local a = require("@lune/process").args
for trip = 1, tonumber(a[1]) or 6 do
	local p = Plan.make({
		seed = tonumber(a[3]) or 5,
		trip = trip,
		players = tonumber(a[2]) or 2,
		parts = {},
		road = a[4] or "easy",
	})
	local sum = 0
	print("trip " .. trip)
	for i, l in p.legs do
		sum += l.seconds
		print(
			string.format(
				"  %d %-5s %2d s  bumps %d  %-22s %-14s -> %s %s %s, %d wait, %d s",
				i,
				l.land,
				l.seconds,
				#l.bumps,
				(l.danger and l.danger.id or "")
					.. (l.trouble and l.trouble.id or "")
					.. (l.change and "boat" or "")
					.. (l.wave and "wave " .. #l.wave.kids or ""),
				"",
				l.stop.kind,
				l.stop.home or "",
				l.stop.place,
				#l.stop.waiting,
				l.stop.seconds
			)
		)
	end
	print("  road seconds " .. sum)
end
