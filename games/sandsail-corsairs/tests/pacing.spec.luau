-- A brand-new player's first session, simulated from the real config.
local W = require("./_deps")
local Config, deps = W.Config, W.deps
local Pacing = deps.Pacing

local sessions = {}
for seed = 1, 40 do
	table.insert(sessions, Pacing.firstSession(Config, deps, seed, Config.Pacing.ReferenceSkill))
end

return function(t, _ctx)
	t.test("first action within 10 s", function()
		for _, s in sessions do
			t.ok(
				s.summary.firstAction and s.summary.firstAction <= 10,
				"first action " .. tostring(s.summary.firstAction)
			)
		end
	end)

	t.test("first reward within 120 s and a win by minute 2", function()
		for _, s in sessions do
			t.ok(
				s.summary.firstReward and s.summary.firstReward <= 120,
				"first reward " .. tostring(s.summary.firstReward)
			)
			t.ok(s.firstWinAt and s.firstWinAt <= 120, "first win " .. tostring(s.firstWinAt))
		end
	end)

	t.test("no dead stretch longer than 45 s", function()
		local worst = 0
		for _, s in sessions do
			worst = math.max(worst, s.summary.longestGap)
		end
		print(string.format("    longest gap across 40 sessions: %.0fs", worst))
		t.ok(worst <= 45, "gap " .. worst)
	end)

	t.test("session ends 65-85% toward the next visible unlock", function()
		local p = {}
		for _, s in sessions do
			table.insert(p, s.progress)
		end
		table.sort(p)
		local median = (p[20] + p[21]) / 2
		local ref = sessions[1]
		print(
			string.format(
				"    end progress median %.2f (p25 %.2f, p75 %.2f), renown %d -> next: %s",
				median,
				p[10],
				p[30],
				ref.level,
				ref.nextUnlock
			)
		)
		t.ok(median >= 0.65 and median <= 0.85, "median progress " .. median)
		t.ok(p[10] >= 0.5, "p25 progress " .. p[10])
		t.ok(ref.nextUnlock ~= "", "next unlock is named")
	end)

	t.test("session lasts 18+ minutes of play", function()
		t.ok(Config.Pacing.SessionSeconds >= 18 * 60, "session length")
		for _, s in sessions do
			t.ok(s.voyages >= 1, "at least one voyage")
		end
	end)
end
