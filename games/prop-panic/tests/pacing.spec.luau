local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")

return function(t, _ctx)
	t.test("first action and first reward land inside the first-minute window", function()
		local summary = Pacing.summarize({
			{ at = Config.Pacing.FirstActionSeconds, kind = "action" },
			{ at = Config.Pacing.FirstRewardSeconds, kind = "reward" },
		})
		t.ok(summary.firstAction and summary.firstAction <= 10, "first action within 10s")
		t.ok(summary.firstReward and summary.firstReward <= 120, "first reward within 120s")
		t.ok(summary.longestGap <= 90, "no dead stretch over 90s")
	end)
end
