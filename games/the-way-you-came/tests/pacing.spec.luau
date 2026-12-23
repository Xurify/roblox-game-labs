--!nocheck
local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local House = require("../src/shared/Sim/House")
local Walk = require("../src/shared/Sim/Walk")

-- The first floor, walked by somebody new: 70% of walking speed, two seconds at every lamp.
return function(t)
	t.test("first floor: act within 10 s, see it within 75 s, done in about two minutes", function()
		for seed = 1, 20 do
			local h = House.generate({
				seed = seed * 7919,
				floor = 1,
				speed = Config.Walk,
				delay = Config.Delay,
				touch = Config.Touch,
			})
			local pace = Config.Walk * 0.7
			local out = Walk.route(h, h.start.room, h.start, h.key.room, h.key)
			local cord = Config.Pacing.FirstActionSeconds + out.length / pace + 5 * 2
			local seen = Config.Delay + Config.Pacing.FirstActionSeconds
			local key = math.max(cord + Config.LiftMin, seen + Config.LiftAfter)
			local avoid = {}
			for _, id in out.doors do
				avoid[id] = 500
			end
			local back = Walk.route(h, h.key.room, h.key, h.exit.room, h.exit, avoid)
			local done = key + 2 + back.length / pace + 2
			local beats = {
				{ at = Config.Pacing.FirstActionSeconds, kind = "action" },
				{ at = cord, kind = "action" },
				{ at = seen, kind = "action" },
				{ at = key, kind = "reward" },
				{ at = done, kind = "unlock" },
			}
			table.sort(beats, function(a, b)
				return a.at < b.at
			end)
			local s = Pacing.summarize(beats)
			t.ok(s.firstAction <= 10, "first action " .. s.firstAction)
			t.ok(seen <= 75, "first sight " .. seen)
			t.ok(s.firstReward <= 120, "key " .. s.firstReward)
			t.ok(done <= 130, "done " .. done)
			t.ok(s.longestGap <= 45, "gap " .. s.longestGap)
		end
	end)
end
