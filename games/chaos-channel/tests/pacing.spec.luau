-- Pacing: a brand-new player's first 20-minute session, simulated from the real Config.
-- Targets: first action <= 10 s, first reward <= 120 s, a guaranteed elimination by minute 2,
-- session ends 65-85% toward the next unlock, no dead stretch over 45 s.
local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local deps = {
	MatchSim = require("../src/shared/Sim/MatchSim"),
	Progression = require("../src/shared/Sim/Progression"),
	matchDeps = {
		Rng = require("../src/shared/Sim/Rng"),
		Zone = require("../src/shared/Sim/Zone"),
		Director = require("../src/shared/Sim/Director"),
		DirectorAI = require("../src/shared/Sim/DirectorAI"),
		BotBrain = require("../src/shared/Sim/BotBrain"),
	},
}

local N = 200

return function(t, _ctx)
	local progress, gaps, kills, matches = {}, {}, {}, {}
	local worstAction, worstReward, worstGap = 0, 0, 0
	local lateKills = 0
	for seed = 1, N do
		local s = Pacing.firstSession(deps, Config, seed)
		local sum = Pacing.summarize(s.beats)
		worstAction = math.max(worstAction, sum.firstAction or math.huge)
		worstReward = math.max(worstReward, sum.firstReward or math.huge)
		worstGap = math.max(worstGap, sum.longestGap)
		table.insert(progress, s.progress)
		table.insert(gaps, sum.longestGap)
		table.insert(kills, s.firstKillAt or math.huge)
		table.insert(matches, s.matches)
		if (s.firstKillAt or math.huge) > 120 then
			lateKills += 1
		end
	end
	table.sort(progress)
	table.sort(kills)
	local median = progress[N // 2]
	print(
		string.format(
			"  pacing: %d sessions, end progress median %.0f%% (p10 %.0f%%, p90 %.0f%%), first elimination median %.0fs (p90 %.0fs), worst gap %.0fs, matches/session %d",
			N,
			median * 100,
			progress[N // 10] * 100,
			progress[N - N // 10] * 100,
			kills[N // 2],
			kills[N - N // 10],
			worstGap,
			matches[1]
		)
	)
	t.test("first action within 10 s and first reward within 120 s", function()
		t.ok(worstAction <= 10, `first action {worstAction}s`)
		t.ok(worstReward <= 120, `first reward {worstReward}s`)
	end)
	t.test("session ends 65-85% toward the next visible unlock", function()
		t.ok(median >= 0.65 and median <= 0.85, `median progress {median}`)
	end)
	t.test("no dead stretch longer than 45 s", function()
		t.ok(worstGap <= 45, `worst gap {worstGap}s`)
	end)
	t.test("the rookie's first elimination lands by minute 2 in 90% of sessions", function()
		t.ok(kills[N - N // 10] <= 120, `p90 first elimination {kills[N - N // 10]}s ({lateKills} late)`)
	end)
end
