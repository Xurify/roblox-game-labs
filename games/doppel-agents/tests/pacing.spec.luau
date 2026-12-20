local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local Progression = require("../src/shared/Sim/Progression")
local Sim = require("./lib/sessionsim")

local SEEDS = 41

-- Simulates a brand-new player's first 18-minute session against 7 bots, from the real config.
local function firstSessions()
	local out = {}
	for seed = 1, SEEDS do
		local rng = Sim.Rng.new(seed * 101)
		local p = Sim.newProfile(1000)
		local beats, length, heists = Sim.session(rng, p, 18, 0, 1000)
		table.insert(out, {
			summary = Pacing.summarize(beats),
			progress = Progression.progress(p, Config.Progression),
			length = length,
			heists = heists,
			rank = p.rank,
		})
	end
	return out
end

return function(t, _ctx)
	local runs = firstSessions()

	t.test("summarize reports first action, first reward and longest gap", function()
		local s = Pacing.summarize({
			{ at = 4, kind = "action" },
			{ at = 30, kind = "reward" },
			{ at = 70, kind = "unlock" },
		})
		t.eq(s.firstAction, 4)
		t.eq(s.firstReward, 30)
		t.eq(s.longestGap, 40)
	end)

	t.test("first action lands within 10 s of spawning in every first session", function()
		for _, r in runs do
			t.ok(
				r.summary.firstAction and r.summary.firstAction <= 10,
				"first action " .. tostring(r.summary.firstAction)
			)
		end
	end)

	t.test("first reward lands within 120 s in every first session", function()
		for _, r in runs do
			t.ok(
				r.summary.firstReward and r.summary.firstReward <= 120,
				"first reward " .. tostring(r.summary.firstReward)
			)
		end
	end)

	t.test("no dead stretch longer than 45 s", function()
		local worst = 0
		for _, r in runs do
			worst = math.max(worst, r.summary.longestGap)
		end
		t.ok(worst <= 45, "longest gap " .. worst)
	end)

	t.test("a first session runs at least 18 minutes and earns at least 3 rank-ups", function()
		for _, r in runs do
			t.ok(r.length >= 18 * 60, "length " .. r.length)
			t.ok(r.rank >= 4, "rank " .. r.rank)
		end
	end)

	t.test("session ends with the next unlock 65-85% filled (median of 41 seeds)", function()
		local ps = {}
		local inBand = 0
		for _, r in runs do
			table.insert(ps, r.progress)
			if r.progress >= 0.5 and r.progress <= 0.95 then
				inBand += 1
			end
		end
		table.sort(ps)
		local median = ps[math.ceil(#ps / 2)]
		print(
			string.format(
				"  [pacing] end-of-session progress median %.2f, %d/%d sessions in 50-95%%",
				median,
				inBand,
				#ps
			)
		)
		t.ok(median >= 0.65 and median <= 0.85, string.format("median progress %.2f", median))
		t.ok(inBand / #ps >= 0.5, string.format("%.0f%% of sessions end 50-95%% full", inBand / #ps * 100))
	end)
end
