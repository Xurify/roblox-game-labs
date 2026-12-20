local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local RoundSim = require("../src/shared/Sim/RoundSim")

return function(t, _ctx)
	local batch = RoundSim.batch(Config, 1000, Rng.new(20261219))
	print(
		string.format(
			"  signature: props win %.1f%%, median %.0fs, mean %.0fs, keys/round %.2f",
			batch.propWinRate * 100,
			batch.medianDuration,
			batch.meanDuration,
			batch.meanKeys
		)
	)

	t.test("props win 45-55% across 1,000 rounds", function()
		t.ok(batch.propWinRate >= 0.45 and batch.propWinRate <= 0.55, `prop win rate {batch.propWinRate}`)
	end)

	t.test("median round lasts 3-4 minutes", function()
		t.ok(batch.medianDuration >= 180 and batch.medianDuration <= 240, `median {batch.medianDuration}`)
	end)

	t.test("no round outlasts the 4-minute clock", function()
		for _, r in batch.results do
			t.ok(r.duration <= Config.Round.ClockSeconds, `round lasted {r.duration}`)
		end
	end)

	t.test("balance holds on other seeds (no lucky seed)", function()
		for seed = 1, 5 do
			local b = RoundSim.batch(Config, 1000, Rng.new(seed * 7919))
			t.ok(b.propWinRate >= 0.43 and b.propWinRate <= 0.57, `seed {seed}: {b.propWinRate}`)
		end
	end)

	t.test("rookie bracket tilts toward props; 2 hunters tilt toward the hunter", function()
		local rookie = RoundSim.batch(Config, 1000, Rng.new(11), { rookie = true })
		local two = RoundSim.batch(Config, 1000, Rng.new(11), { hunters = 2 })
		t.ok(rookie.propWinRate > batch.propWinRate, "rookie props win more")
		t.ok(two.propWinRate < batch.propWinRate, "two hunters win more")
	end)
end
