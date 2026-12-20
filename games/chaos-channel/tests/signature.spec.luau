-- Signature mechanic: 1,000 episodes with a bot Director.
-- Targets: median episode 5-7 min, >= 6 Director events per episode, nobody cold for > 30 s.
local Config = require("../src/shared/Config")
local MatchSim = require("../src/shared/Sim/MatchSim")
local deps = {
	Rng = require("../src/shared/Sim/Rng"),
	Zone = require("../src/shared/Sim/Zone"),
	Director = require("../src/shared/Sim/Director"),
	DirectorAI = require("../src/shared/Sim/DirectorAI"),
	BotBrain = require("../src/shared/Sim/BotBrain"),
}

local N = 1000

return function(t, ctx)
	local durations, minEvents, worstGap, totalEvents = {}, math.huge, 0, 0
	local fewEvents = 0
	for seed = 1, N do
		local r = MatchSim.run(deps, Config, { seed = seed })
		table.insert(durations, r.duration)
		minEvents = math.min(minEvents, r.directorEvents)
		totalEvents += r.directorEvents
		if r.directorEvents < 6 then
			fewEvents += 1
		end
		worstGap = math.max(worstGap, r.maxColdGap)
	end
	table.sort(durations)
	local median = (durations[N / 2] + durations[N / 2 + 1]) / 2
	ctx.signature = {
		median = median,
		p10 = durations[N // 10],
		p90 = durations[N - N // 10],
		minEvents = minEvents,
		avgEvents = totalEvents / N,
		worstGap = worstGap,
	}
	print(
		string.format(
			"  signature: %d episodes, median %.0fs (p10 %.0fs, p90 %.0fs), director events min %d avg %.1f, worst cold gap %.1fs",
			N,
			median,
			durations[N // 10],
			durations[N - N // 10],
			minEvents,
			totalEvents / N,
			worstGap
		)
	)
	t.test("median episode lasts 5-7 minutes", function()
		t.ok(median >= 300 and median <= 420, `median {median}s`)
	end)
	t.test("bot Director fires at least 6 events in every episode", function()
		t.ok(minEvents >= 6, `min events {minEvents} ({fewEvents} episodes under 6)`)
	end)
	t.test("no contestant goes more than 30 s without an encounter", function()
		t.ok(worstGap <= 30, `worst gap {worstGap}s`)
	end)
end
