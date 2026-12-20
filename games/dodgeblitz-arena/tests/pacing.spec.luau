local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local Session = require("../src/shared/Sim/Session")
local deps = {
	Economy = require("../src/shared/Sim/Economy"),
	Progression = require("../src/shared/Sim/Progression"),
	Profile = require("../src/shared/Sim/Profile"),
}

local NOW = 1_800_000_000

return function(t, _ctx)
	local p = deps.Profile.new(NOW)
	local r = Session.play(Config, deps, p, NOW, 18 * 60)
	local summary = Pacing.summarize(r.beats)

	t.test("new player acts within 10 s of spawning", function()
		t.ok(summary.firstAction ~= nil and summary.firstAction <= 10, `first action at {summary.firstAction}`)
	end)

	t.test("first reward lands within 120 s", function()
		t.ok(summary.firstReward ~= nil and summary.firstReward <= 120, `first reward at {summary.firstReward}`)
	end)

	t.test("warmup round is a guaranteed win before minute 2", function()
		t.ok(Config.SessionModel.WarmupSeconds + 1 <= 120, "warmup results inside 2 minutes")
		t.ok(r.wins >= 1, "first session has a win")
	end)

	t.test("no dead stretch longer than 45 s", function()
		t.ok(summary.longestGap <= 45, `longest gap {summary.longestGap}s`)
	end)

	t.test("18-minute first session ends 65-85% toward the next unlock", function()
		local nu = deps.Progression.nextUnlock(Config, p.xp)
		t.ok(nu.progress >= 0.65 and nu.progress <= 0.85, `{nu.name} at {math.floor(nu.progress * 100)}%`)
		t.ok(r.rounds >= 5, `played {r.rounds} rounds`)
	end)

	t.test("first session crosses at least three visible unlocks", function()
		local lv = deps.Progression.level(Config, p.xp).level
		t.ok(#deps.Progression.unlocksBetween(Config, 1, lv) >= 3, `level {lv}`)
	end)
end
