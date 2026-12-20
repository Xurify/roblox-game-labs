-- Economy: 28 days for a casual (20 min/day) and a heavy (2 h/day) player.
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local deps = {
	Blueprint = require("../src/shared/Sim/Blueprint"),
	Progression = require("../src/shared/Sim/Progression"),
	Combat = require("../src/shared/Sim/Combat"),
	Rolls = require("../src/shared/Sim/Rolls"),
	Session = require("../src/shared/Sim/Session"),
}

return function(t, _ctx)
	local casual = Economy.simulate(20, 28, Config, deps)
	local heavy = Economy.simulate(120, 28, Config, deps)

	t.test("casual player still has a next goal on day 28", function()
		local d28 = casual[28]
		print(string.format("  casual d28: level %d, scrap %d, goal %q", d28.level, d28.scrap, d28.goal))
		t.ok(not d28.complete, "casual has not completed everything")
		t.ok(d28.goal ~= nil and #d28.goal > 0, "goal shown")
	end)

	t.test("heavy player cannot finish all content before day 14", function()
		local firstComplete
		for _, d in heavy do
			if d.complete and not firstComplete then
				firstComplete = d.day
			end
		end
		print(
			string.format(
				"  heavy d14 level %d, d28 level %d, complete on day %s",
				heavy[14].level,
				heavy[28].level,
				tostring(firstComplete)
			)
		)
		t.ok(firstComplete == nil or firstComplete >= 14, "completed on day " .. tostring(firstComplete))
	end)

	t.test("no negative balances and no runaway inflation", function()
		for _, run in { casual, heavy } do
			for _, d in run do
				t.ok(d.scrap >= 0, "non-negative on day " .. d.day)
				t.ok(d.scrap == d.scrap, "not NaN")
			end
			-- Balance never exceeds 3 days of income: sinks keep pace.
			local d = run[28]
			t.ok(
				d.scrap <= 3 * math.max(1, d.earned),
				string.format("day 28 balance %d vs income %d", d.scrap, d.earned)
			)
		end
		-- Tempers stay a meaningful purchase: heavy affords 2..30 per day on days 7-28.
		for day = 7, 28 do
			local n = heavy[day].tempers
			t.ok(n >= 2 and n <= 30, string.format("heavy tempers day %d = %d", day, n))
		end
	end)

	t.test("progress keeps moving every week for the casual player", function()
		t.ok(casual[7].level > casual[1].level, "week 1 growth")
		t.ok(casual[28].level > casual[14].level, "weeks 3-4 growth")
	end)
end
