-- Signature mechanic: ping-tolerant catches and 3-minute bot rounds.
local Config = require("../src/shared/Config")
local Catch = require("../src/shared/Sim/Catch")
local Round = require("../src/shared/Sim/Round")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Rng = require("../src/shared/Sim/Rng")
local MatchSim = require("../src/shared/Sim/MatchSim")

local cfg = Config.Catch
local deps = { Config = Config, Catch = Catch, Round = Round, BotBrain = BotBrain, Rng = Rng }

return function(t, _ctx)
	t.test("120 ms RTT: a catch pressed 150 ms late still resolves as a catch", function()
		local outcome, inTime = Catch.simulateNetworked(cfg, 100, 0.150, 0.120)
		t.ok(inTime, "press reaches the server before the hit is applied")
		t.ok(Catch.isCatch(outcome), "expected catch, got " .. outcome)
	end)

	t.test("120 ms RTT: a press 300 ms late never catches (honest or lying clock)", function()
		for _, claim in { 0, -0.05, -0.15, -0.3, -1 } do
			local outcome = Catch.simulateNetworked(cfg, 100, 0.300, 0.120, claim)
			t.ok(not Catch.isCatch(outcome), `claim offset {claim} must not catch, got {outcome}`)
		end
	end)

	t.test("300 ms late never catches at any RTT from 0 to 1 s", function()
		for rtt = 0, 1.0, 0.01 do
			for _, claim in { 0, -0.1, -0.3, -2 } do
				local outcome = Catch.simulateNetworked(cfg, 50, 0.300, rtt, claim)
				t.ok(not Catch.isCatch(outcome), `rtt {rtt} claim {claim} caught at 300 ms late`)
			end
		end
	end)

	t.test("forgiving window across the 80-150 ms mobile band", function()
		for rtt = 0.08, 0.1501, 0.01 do
			for _, late in { -0.25, -0.1, 0, 0.08, 0.13 } do
				local outcome = Catch.simulateNetworked(cfg, 10, late, rtt)
				t.ok(Catch.isCatch(outcome), `rtt {rtt} lateness {late} should catch, got {outcome}`)
			end
		end
	end)

	t.test("perfect window and early whiffs", function()
		t.eq(Catch.resolve(cfg, 10, 10.02, 0.1), "perfect", "20 ms late is perfect")
		t.eq(Catch.resolve(cfg, 10, 9.5, 0.1), "early", "500 ms early whiffs")
	end)

	t.test("whiff lockout stops catch spam", function()
		local press = { at = 10, consumed = false }
		t.ok(not Catch.canPress(cfg, press, 10.2), "inside own window")
		t.ok(not Catch.canPress(cfg, press, 10.5), "inside lockout")
		t.ok(Catch.canPress(cfg, press, 10 + cfg.EarlyWindow + cfg.WhiffLockout + 0.01), "lockout ends")
		t.ok(Catch.canPress(cfg, { at = 10, consumed = true }, 10.1), "a successful catch never locks")
	end)

	t.test("server hold deadline stays short", function()
		t.ok(Catch.deadline(cfg, 0, 0.12) - 0 <= 0.3, "hold at 120 ms <= 300 ms")
		t.ok(Catch.deadline(cfg, 0, 2) <= cfg.DeadlineCap + 1e-9, "hold capped")
	end)

	t.test("bot-vs-bot 3v3 rounds end in 3:00 +/- 30 s", function()
		local tiers = { "rookie", "regular", "pro" }
		local durations = {}
		for seed = 1, 36 do
			local skills = {}
			for i = 1, 6 do
				skills[i] = tiers[(seed + i) % 3 + 1]
			end
			local r = MatchSim.run(deps, { seed = seed * 7919, mode = "brawl", skills = skills })
			table.insert(durations, r.duration)
			t.ok(r.duration >= 150 and r.duration <= 210, `seed {seed}: round lasted {r.duration}s`)
			t.ok(r.kos >= 6, `seed {seed}: only {r.kos} KOs, rounds would feel dead`)
		end
	end)

	t.test("bot-vs-bot 8-player Scramble rounds end in 3:00 +/- 30 s", function()
		for seed = 1, 12 do
			local skills = {}
			for i = 1, 8 do
				skills[i] = if (seed + i) % 2 == 0 then "regular" else "pro"
			end
			local r = MatchSim.run(deps, { seed = seed * 104729, mode = "scramble", skills = skills })
			t.ok(r.duration >= 150 and r.duration <= 210, `scramble seed {seed}: {r.duration}s`)
		end
	end)

	t.test("warmup round always hands the rookie team a win before minute 2", function()
		for seed = 1, 20 do
			local r = MatchSim.run(deps, {
				seed = seed * 31,
				mode = "brawl",
				skills = { "pro", "pro", "pro", "regular", "regular", "regular" },
				warmup = true,
			})
			t.eq(r.winner, "A", `warmup seed {seed} winner`)
			t.ok(r.duration <= 120, `warmup seed {seed} took {r.duration}s`)
		end
	end)
end
