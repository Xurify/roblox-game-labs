-- Pacing: a new player's first session, simulated from the real config.
local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local Session = require("../src/shared/Sim/Session")
local deps = {
	Blueprint = require("../src/shared/Sim/Blueprint"),
	Progression = require("../src/shared/Sim/Progression"),
	Combat = require("../src/shared/Sim/Combat"),
	Rolls = require("../src/shared/Sim/Rolls"),
}

return function(t, _ctx)
	local s = Session.firstSession(18, Config, deps)
	local summary = Pacing.summarize(s.beats)
	local info = deps.Progression.info(s.xp, Config)

	t.test("first action <= 10 s and first reward <= 120 s", function()
		t.ok(summary.firstAction and summary.firstAction <= 10, "first action " .. tostring(summary.firstAction))
		t.ok(summary.firstReward and summary.firstReward <= 120, "first reward " .. tostring(summary.firstReward))
	end)

	t.test("Rocket Hammer forged and first Wave Pit win inside 2 minutes", function()
		local forged, firstWave
		for _, b in s.beats do
			if b.what == "Rocket Hammer forged" then
				forged = forged or b.at
			end
			if b.what == "golem" then
				firstWave = firstWave or b.at
			end
		end
		t.ok(forged and forged <= 75, "forged at " .. tostring(forged))
		t.ok(firstWave and firstWave <= 120, "first golem kill at " .. tostring(firstWave))
	end)

	t.test("no dead stretch longer than 45 s", function()
		t.ok(summary.longestGap <= 45, "longest gap " .. summary.longestGap)
	end)

	t.test("session end (18 min): 65-85% toward the next unlock", function()
		print(
			string.format(
				"  first session: level %d, %.0f%% to next, %d kills, %d scrap, gap %.1fs",
				info.level,
				info.progress * 100,
				s.kills,
				s.scrap,
				summary.longestGap
			)
		)
		t.ok(info.level >= 3, "reached at least level 3: " .. info.level)
		t.ok(info.progress >= 0.65 and info.progress <= 0.85, "progress " .. info.progress)
	end)
end
