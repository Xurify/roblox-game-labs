--!nocheck
-- Looks for a good fixed seed: lune run scripts/seeds <night> <from> <to>. Prints seeds that pass the gates, best first.
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local night, from, to = tonumber(process.args[1]), tonumber(process.args[2]), tonumber(process.args[3])
local RUNS = tonumber(process.args[4]) or 24
for seed = from, to do
	local ok, h, try = pcall(Night.make, night, seed)
	if not ok then
		continue
	end
	local lane = Bots.lane(h)
	local line = `{night} seed {seed} try {try} len {h.length // 1} score {Night.lastScore // 0.1 / 10}`
	for _, how in { "right", "wait", "clumsy", "slow" } do
		local c, w, gw, dw, sec, cl, cr, stuck, gap = 0, 0, 0, 0, 0, 0, 0, 0, 0
		for i = 1, RUNS do
			local o = Bots.play(h, how, i, lane)
			c += if o.caught then 1 else 0
			stuck += if not o.out and not o.caught then 1 else 0
			w += o.waited / RUNS
			gw += o.gateWait / RUNS
			dw += o.doorWait / RUNS
			sec += o.seconds / RUNS
			cl += o.close / RUNS
			cr += o.crashes / RUNS
			gap = math.max(gap, o.gap)
		end
		line ..= string.format(
			" | %s caught %d%% wait %.1f gate %.1f door %.1f sec %.0f close %.1f crash %.1f gap %.0f%s",
			how,
			c / RUNS * 100,
			w,
			gw,
			dw,
			sec,
			cl,
			cr,
			gap,
			if stuck > 0 then " STUCK " .. stuck else ""
		)
	end
	print(line)
end
