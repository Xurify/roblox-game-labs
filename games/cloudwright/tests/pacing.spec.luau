-- First-session pacing, played by SessionSim from the real Config: the tutorial
-- wreck, real ship handling, real crate values and the real rank curve.
local D = require("./support/deps")
local cfg = D.cfg

local START = 1_800_000_000 - (1_800_000_000 % 86400) + 18 * 3600

local function firstSession(seed: number)
	local p = D.Progression.new(cfg, START)
	local run = D.SessionSim.new(D.simDeps, p, START, seed)
	D.SessionSim.session(run, cfg.Pacing.SessionMinutes)
	return run, p
end

return function(t, _ctx)
	t.test("first action <= 10s, first reward <= 120s, no dead stretch > 45s", function()
		for seed = 1, 9 do
			local run = firstSession(seed)
			local s = D.Pacing.summarize(run.beats)
			t.ok(s.firstAction and s.firstAction <= 10, "first action " .. tostring(s.firstAction))
			t.ok(s.firstReward and s.firstReward <= 120, "first reward " .. tostring(s.firstReward))
			t.ok(s.longestGap <= cfg.Pacing.MaxDeadStretch, string.format("seed %d gap %.1fs", seed, s.longestGap))
		end
	end)

	t.test("an 18-minute first session ends 65-85% toward the next unlock", function()
		local ends = {}
		for seed = 1, 9 do
			local run, p = firstSession(seed)
			t.ok(run.t >= cfg.Pacing.SessionMinutes * 60, "session lasted 18 min")
			local goal = D.Progression.nextGoal(cfg, p, D.Economy)
			table.insert(ends, goal.progress)
		end
		table.sort(ends)
		local median = ends[5]
		print(
			string.format("    pacing: session-end progress median %.2f (min %.2f, max %.2f)", median, ends[1], ends[9])
		)
		t.ok(median >= 0.65 and median <= 0.85, string.format("median end progress %.2f", median))
	end)

	t.test("the first session buys at least three upgrades and banks at least five times", function()
		local run, p = firstSession(1)
		local unlocks = 0
		for _, b in run.beats do
			if b.kind == "unlock" then
				unlocks += 1
			end
		end
		t.ok(unlocks >= 3, "unlock beats " .. unlocks)
		t.ok(p.stats.banks >= 5, "banks " .. p.stats.banks)
		t.ok(p.tutorial >= 2, "tutorial finished")
	end)

	t.test("the guaranteed first win comes from the tutorial wreck", function()
		local run, _ = firstSession(1)
		local firstReward
		for _, b in run.beats do
			if b.kind == "reward" then
				firstReward = b.at
				break
			end
		end
		t.ok(firstReward and firstReward <= 60, "tutorial bank inside a minute: " .. tostring(firstReward))
	end)
end
