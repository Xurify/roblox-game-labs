-- Pacing: a new player's first session, simulated from the real Config.
local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Session = require("../src/shared/Sim/Session")

local SESSION_MINUTES = 18

local function firstSession()
	local p = Profile.new(0, Config.GauntletOrder, Config.StarterGauntlets, Config.Ranked.StartRating)
	local report = Session.play(Config, Progression, p, SESSION_MINUTES, 0, true)
	return p, report
end

return function(t, _ctx)
	t.test("first action <= 10 s and first reward <= 120 s", function()
		local _, report = firstSession()
		local summary = Pacing.summarize(report.beats)
		t.ok(summary.firstAction and summary.firstAction <= 10, `first action {summary.firstAction}`)
		t.ok(summary.firstReward and summary.firstReward <= 120, `first reward {summary.firstReward}`)
		t.ok(Config.Pacing.FirstActionSeconds <= 10 and Config.Pacing.FirstRewardSeconds <= 120, "config targets")
	end)

	t.test("no dead stretch longer than 45 s", function()
		local _, report = firstSession()
		local summary = Pacing.summarize(report.beats)
		t.ok(summary.longestGap <= 45, `longest gap {summary.longestGap}`)
	end)

	t.test("session ends 65-85% of the way to the next island", function()
		local p = firstSession()
		local frac, nextIsland = Progression.progress(Config, p.renown)
		t.ok(
			frac >= 0.65 and frac <= 0.85,
			`progress {math.floor(frac * 100)}% toward island {nextIsland} (renown {p.renown})`
		)
		t.ok(nextIsland >= 3, "at least one island unlocked during session 1")
	end)

	t.test("an unlock lands inside the session, not only at the end", function()
		local _, report = firstSession()
		local firstUnlock = nil
		for _, b in report.beats do
			if b.kind == "unlock" then
				firstUnlock = b.at
				break
			end
		end
		t.ok(firstUnlock and firstUnlock < SESSION_MINUTES * 60 * 0.6, `first unlock at {firstUnlock}`)
	end)
end
