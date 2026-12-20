-- Signature mechanic: asymmetric 4v1 balance across 1,000 bot-vs-bot matches.
-- Targets: monster win 45-55%, median match 6-9 min, first contact <= 45 s in >= 90% of matches.
local Config = require("../src/shared/Config")
local Combat = require("../src/shared/Sim/Combat")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Rng = require("../src/shared/Sim/Rng")
local MatchSim = require("../src/shared/Sim/MatchSim")

local deps = { Config = Config, Combat = Combat, BotBrain = BotBrain, Rng = Rng }

return function(t, _ctx)
	local stats = MatchSim.batch(deps, 1000, 1, {})
	print(
		string.format(
			"  signature: 1000 matches, monster win %.1f%%, median %.0fs (p10 %.0f, p90 %.0f), contact<=45s %.1f%%",
			stats.monsterWinRate * 100,
			stats.medianDuration,
			stats.p10,
			stats.p90,
			stats.contactRate * 100
		)
	)

	t.test("monster wins 45-55% of 1000 bot matches", function()
		t.ok(stats.monsterWinRate >= 0.45 and stats.monsterWinRate <= 0.55, `monster win rate {stats.monsterWinRate}`)
	end)
	t.test("median match lasts 6-9 minutes", function()
		t.ok(stats.medianDuration >= 360 and stats.medianDuration <= 540, `median {stats.medianDuration}s`)
	end)
	t.test("first contact within 45 s in at least 90% of matches", function()
		t.ok(stats.contactRate >= 0.9, `contact rate {stats.contactRate}`)
	end)
	t.test("matches reach every stage and end both ways", function()
		t.ok(stats.stages[3] > 0, "some matches reach stage 3")
		t.ok((stats.reasons.slain or 0) > 0, "hunters sometimes slay the monster")
		t.ok((stats.reasons.wipe or 0) + (stats.reasons.beacon or 0) > 0, "the monster sometimes wins")
	end)

	t.test("the same seed replays the same match", function()
		local a = MatchSim.run(deps, { seed = 42 })
		local b = MatchSim.run(deps, { seed = 42 })
		t.eq(a.winner, b.winner, "winner")
		t.eq(a.duration, b.duration, "duration")
	end)

	t.test("Gloomwing and Chaos Mode stay inside a 35-65% band", function()
		local g = MatchSim.batch(deps, 200, 7, { species = "Gloomwing" })
		t.ok(g.monsterWinRate >= 0.35 and g.monsterWinRate <= 0.65, `gloomwing {g.monsterWinRate}`)
		local c = MatchSim.batch(deps, 150, 11, { mode = "chaos" })
		t.ok(c.monsterWinRate >= 0.35 and c.monsterWinRate <= 0.65, `chaos {c.monsterWinRate}`)
	end)

	t.test("a stage-3 crystal hit staggers and deals bonus damage", function()
		local m = Combat.newMonster(Config, "M", "Thornmaw", 3)
		t.eq(#m.crystals, Config.Weakpoints.Count, "crystals")
		local hpBefore = m.hp
		local r = Combat.applyDamage(Config, m, Config.Weakpoints.Hp + 1, 10, 1)
		t.ok(r.crystalBroken, "crystal broke")
		t.ok(m.staggerUntil > 10, "staggered")
		t.ok(m.hp < hpBefore, "bonus damage went through armor")
	end)
end
