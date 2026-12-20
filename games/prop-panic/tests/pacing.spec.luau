local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local Progression = require("../src/shared/Sim/Progression")
local Rewards = require("../src/shared/Sim/Rewards")
local Rng = require("../src/shared/Sim/Rng")
local RoundSim = require("../src/shared/Sim/RoundSim")
local Session = require("../src/shared/Sim/Session")

return function(t, _ctx)
	-- Feed the session model with the rookie bracket outcome of the real round model.
	local rookie = RoundSim.batch(Config, 1000, Rng.new(5), { rookie = true })
	local session = Session.simulate(Config, Progression, Rewards, {
		propWinRate = rookie.propWinRate,
		roundSeconds = rookie.medianDuration,
	})
	local summary = Pacing.summarize(session.beats)
	local firstKey: number? = nil
	for _, b in session.beats do
		if b.what == "key wound" then
			firstKey = b.at
			break
		end
	end
	print(
		string.format(
			"  pacing: first action %ss, first reward %ss, first key %ss, longest gap %ss, %d rounds, level %d at %.0f%%",
			tostring(summary.firstAction),
			tostring(summary.firstReward),
			tostring(firstKey),
			tostring(summary.longestGap),
			session.rounds,
			session.level,
			session.progress * 100
		)
	)

	t.test("first action within 10 s", function()
		t.ok(summary.firstAction ~= nil and summary.firstAction <= 10, "first action")
	end)

	t.test("first reward within 120 s, and the first key lands inside 120 s", function()
		t.ok(summary.firstReward ~= nil and summary.firstReward <= 120, "first reward")
		t.ok(firstKey ~= nil and firstKey <= 120, "first key wound by 120 s")
	end)

	t.test("no dead stretch longer than 45 s", function()
		t.ok(summary.longestGap <= 45, `longest gap {summary.longestGap}`)
	end)

	t.test("session ends 65-85% toward the next unlock", function()
		t.ok(session.progress >= 0.65 and session.progress <= 0.85, `progress {session.progress}`)
	end)

	t.test("at least one level unlock lands inside the first session", function()
		local unlocks = 0
		for _, b in session.beats do
			if b.kind == "unlock" then
				unlocks += 1
			end
		end
		t.ok(unlocks >= 1, "unlocks " .. unlocks)
	end)

	t.test("an 18-minute session plays at least 4 rounds", function()
		t.ok(session.rounds >= 4, "rounds " .. session.rounds)
	end)
end
