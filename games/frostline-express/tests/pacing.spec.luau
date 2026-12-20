local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local Meta = require("../src/shared/Sim/Meta")
local Session = require("./session")

local SEEDS = 24

return function(t, _ctx)
	local results = {}
	for seed = 1, SEEDS do
		local p = Meta.newProfile(0)
		local beats, prof, length = Session.play(seed * 101, p, 18)
		local summary = Pacing.summarize(beats)
		local progress = Meta.unlockProgress(Config, prof.xp)
		table.insert(results, { summary = summary, progress = progress, length = length, rank = prof.rank })
	end
	local function median(key)
		local xs = {}
		for _, r in results do
			table.insert(xs, key(r))
		end
		table.sort(xs)
		return xs[math.floor(#xs / 2) + 1], xs[1], xs[#xs]
	end

	t.test("first action and first reward land inside the first-minute window", function()
		for _, r in results do
			t.ok(r.summary.firstAction and r.summary.firstAction <= 10, `first action {r.summary.firstAction}`)
			t.ok(r.summary.firstReward and r.summary.firstReward <= 120, `first reward {r.summary.firstReward}`)
		end
	end)

	t.test("no dead stretch over 45 s in the first session", function()
		for _, r in results do
			t.ok(r.summary.longestGap <= 45, `longest gap {r.summary.longestGap}`)
		end
	end)

	t.test("a first session runs 18+ minutes and ends 65-85% toward the next unlock", function()
		local med, lo, hi = median(function(r)
			return r.progress
		end)
		local len = median(function(r)
			return r.length
		end)
		local rank = median(function(r)
			return r.rank
		end)
		print(
			string.format(
				"  pacing: session %.1f min, next-unlock progress median %.0f%% (range %.0f-%.0f%%), rank %d",
				len / 60,
				med * 100,
				lo * 100,
				hi * 100,
				rank
			)
		)
		t.ok(len >= 18 * 60, "session length")
		t.ok(med >= 0.65 and med <= 0.85, `median progress {med}`)
	end)
end
