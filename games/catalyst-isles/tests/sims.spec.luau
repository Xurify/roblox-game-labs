-- Retention and fairness sims: merchant rotation, mutation pity, raid armor gate, matchmaking,
-- trading, bot reaction planning, schedules and save migration.
local Config = require("../src/shared/Config")
local Data = require("../src/shared/Sim/ReactionData")
local Chemistry = require("../src/shared/Sim/Chemistry")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Matchmaking = require("../src/shared/Sim/Matchmaking")
local Merchant = require("../src/shared/Sim/Merchant")
local Mutations = require("../src/shared/Sim/Mutations")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Raid = require("../src/shared/Sim/Raid")
local Schedule = require("../src/shared/Sim/Schedule")
local Trading = require("../src/shared/Sim/Trading")

return function(t, _ctx)
	t.test("merchant rotates every 2 h, deterministic, no duplicate offers", function()
		local a, ia, endsIn = Merchant.offers(Config.Merchant, 100)
		local b, ib = Merchant.offers(Config.Merchant, 7000)
		local c, ic = Merchant.offers(Config.Merchant, 7300)
		t.eq(ia, ib, "same rotation within 2 h")
		t.eq(ic, ia + 1, "next rotation after 2 h")
		t.eq(endsIn, 7100, "time left")
		t.eq(#a, Config.Merchant.OfferCount, "offer count")
		for i = 1, #a do
			t.eq(a[i].id, b[i].id, "stable offers")
			for j = i + 1, #a do
				t.ok(a[i].id ~= a[j].id, "duplicate offer")
			end
		end
		local changed = false
		for r = 0, 12 do
			local o = Merchant.offers(Config.Merchant, r * 7200)
			local o2 = Merchant.offers(Config.Merchant, (r + 1) * 7200)
			for i = 1, #o do
				if o[i].id ~= o2[i].id then
					changed = true
				end
			end
		end
		t.ok(changed and c ~= nil, "offers actually rotate")
	end)

	t.test("mutation pity guarantees a roll within PityRolls", function()
		local pity, rolls = 0, 0
		repeat
			local m, nextPity = Mutations.roll(Config.Mutations, pity, 0.999, 0.5)
			pity = nextPity
			rolls += 1
			if m then
				break
			end
		until rolls > 100
		t.ok(rolls <= Config.Mutations.PityRolls, `pity took {rolls} rolls`)
		local m = Mutations.roll(Config.Mutations, 0, 0.0, 0.0)
		t.ok(m ~= nil and m.name == "Volcanic", "low roll mutates")
		t.ok(Mutations.find(Config.Mutations, "Void-Forged") ~= nil, "find by name")
	end)

	t.test("raid armor: raw damage barely scratches, reactions break armor then expose", function()
		local b = Raid.new(2000, 10, 4)
		local dealt = Raid.hit(Config.Raid, b, 100, 0)
		t.near(dealt, 10, 0.001, "armored raw damage x0.1")
		Raid.react(Config.Raid, b, 4, 20, 1)
		t.eq(b.armor, 6, "armor down by armorBreak")
		Raid.react(Config.Raid, b, 6, 20, 2)
		t.eq(b.armor, 0, "armor broken")
		t.ok(Raid.isExposed(b, 3), "exposed window")
		t.near(Raid.hit(Config.Raid, b, 100, 3), 150, 0.001, "exposed raw x1.5")
		Raid.tick(Config.Raid, b, 2 + Config.Raid.ExposedSeconds)
		t.eq(b.armor, 5, "armor regrows to 50%")
		t.ok(Raid.new(2000, 10, 1).maxHealth < b.maxHealth, "solo party scales health down")
	end)

	t.test("matchmaking: rookie bracket, rubber-banding, elo", function()
		t.ok(Matchmaking.isRookie(0, 5) and not Matchmaking.isRookie(5, 5), "rookie for first 5 matches")
		local rookie = Matchmaking.botTier(1000, true, 0)
		local normal = Matchmaking.botTier(1000, false, 0)
		local streak = Matchmaking.botTier(1000, false, 3)
		t.ok(rookie.healthScale < normal.healthScale, "rookie bots are softer")
		t.ok(streak.aggression < normal.aggression, "loss streak eases bots")
		t.eq(Matchmaking.elo(1000, 1000, 1, 32), 1016, "elo win")
		t.eq(Matchmaking.elo(1000, 1000, 0, 32), 984, "elo loss")
		local need = Matchmaking.botsNeeded(3, { 1, 0 })
		t.eq(need[1], 2, "team 1 bots")
		t.eq(need[2], 3, "team 2 bots")
	end)

	t.test("trading is atomic and never creates negative balances", function()
		local a = { shards = 100, relics = { ember_idol = 1 } }
		local b = { shards = 50, relics = { storm_coil = 2 } }
		local ok = Trading.execute(
			a,
			{ shards = 30, relics = { ember_idol = 1 } },
			b,
			{ shards = 0, relics = { storm_coil = 1 } }
		)
		t.ok(ok, "trade executes")
		t.eq(a.shards, 70, "a pays")
		t.eq(b.shards, 80, "b receives")
		t.eq(a.relics.storm_coil, 1, "a got relic")
		t.eq(a.relics.ember_idol, nil, "a gave relic")
		local before = a.shards
		local bad = Trading.execute(a, { shards = 999, relics = {} }, b, { shards = 0, relics = { storm_coil = 1 } })
		t.ok(not bad, "overspend refused")
		t.eq(a.shards, before, "refused trade changes nothing")
		t.ok(not Trading.execute(a, { shards = -5, relics = {} }, b, { shards = 0, relics = {} }), "negative refused")
		t.ok(not Trading.execute(a, { shards = 0, relics = {} }, b, { shards = 0, relics = {} }), "empty refused")
	end)

	t.test("bot brain detonates auras, primes for allies and targets armor in raids", function()
		local engine = Chemistry.new(Data)
		local d = BotBrain.choose(engine, { "Fire", "Frost" }, "Toxic", "None", {}, false, 1)
		t.eq(d.element, "Fire", "fire detonates toxic (dragonfire)")
		t.eq(d.intent, "detonate", "intent")
		local s = BotBrain.choose(engine, { "Stone", "Fire" }, "Frozen", "None", {}, true, 1)
		t.eq(s.element, "Stone", "stone shatters frozen in raids")
		local p = BotBrain.choose(engine, { "Toxic", "Frost" }, nil, "None", { "Fire" }, false, 1.5)
		t.eq(p.intent, "prime", "primes for an ally")
		local g = BotBrain.choose(engine, { "Frost", "Fire" }, nil, "Water", {}, false, 0)
		t.eq(g.intent, "ground", "uses the ground")
	end)

	t.test(
		"rookies arrive in pairs with different elements, blasts veil both fighters, rivals counter chains",
		function()
			for step = 1, 3 do
				local pair = BotBrain.rookiePair(step)
				t.eq(#pair, 2, "two rookies per wave")
				t.ok(pair[1][1] ~= pair[2][1], "rookie pair uses distinct primary elements")
			end

			local veilBoth = BotBrain.blastVeil(0, 10, 20, 0, 2, 0, 4, {
				{ x = 0, y = 2, z = 10 },
				{ x = 0, y = 2, z = -4 },
			})
			t.ok(veilBoth >= 0.7, "blast covering fighters turns translucent")
			local veilClear = BotBrain.blastVeil(0, 10, 20, 40, 2, 0, 4, { { x = 0, y = 2, z = 10 } })
			t.eq(veilClear, 0, "off-axis blast keeps full opacity")

			local engine = Chemistry.new(Data)
			local calm = BotBrain.counterChain(nil, nil, { "Fire", "Wind" }, engine)
			t.ok(not calm.evade, "unprimed rival does not evade")
			local primed = BotBrain.counterChain("Frost", "Toxic", { "Fire", "Wind" }, engine)
			t.ok(primed.evade, "primed rival evades to break chain")
			t.eq(primed.counterElement, "Fire", "rival counter-casts to disrupt chain")
		end
	)

	t.test("hourly weather boss and weekly season rotate", function()
		local a, slotA, inA = Schedule.weatherBoss(Config.WeatherBosses, 3600, 10)
		local b, slotB = Schedule.weatherBoss(Config.WeatherBosses, 3600, 3610)
		t.eq(slotB, slotA + 1, "new slot every hour")
		t.ok(a.name ~= b.name, "boss changes every hour")
		t.eq(inA, 3590, "time to next")
		local s1 = Schedule.season(Config.Weekly.Seasons, Config.Weekly.EpochOffset, 1e6)
		local s2 = Schedule.season(Config.Weekly.Seasons, Config.Weekly.EpochOffset, 1e6 + 604800)
		t.ok(s1.name ~= s2.name, "season changes weekly")
	end)

	t.test("profile migrate keeps progress, fills new fields, rejects junk", function()
		local fresh = Profile.new(5, Config.GauntletOrder, Config.StarterGauntlets, 1000)
		local saved = {
			shards = 321,
			renown = "bad",
			unknownField = 3,
			gauntlets = { Fire = { owned = true, xp = 9, level = 4 } },
		}
		local p = Profile.migrate(saved, fresh)
		t.eq(p.shards, 321, "kept shards")
		t.eq(p.renown, 0, "rejected wrong type")
		t.eq(p.gauntlets.Fire.level, 4, "kept mastery")
		t.ok(p.gauntlets.Storm ~= nil, "filled missing gauntlet")
		t.eq((p :: any).unknownField, nil, "dropped unknown")
		t.eq(Profile.migrate(nil, fresh), fresh, "nil -> fresh")
	end)

	t.test("progression: awakening opens day 4 at island 3; rift isles never end", function()
		local p = Profile.new(0, Config.GauntletOrder, Config.StarterGauntlets, 1000)
		p.renown = Progression.threshold(Config, 3)
		t.ok(not Progression.awakeningOpen(Config, p, 2 * 86400), "closed on day 3")
		t.ok(Progression.awakeningOpen(Config, p, 3 * 86400), "open on day 4")
		local last = 0
		for i = 1, 200 do
			local th = Progression.threshold(Config, i)
			t.ok(th >= last, "thresholds rise")
			last = th
		end
		t.eq(Progression.islandName(Config, 9), "Rift Isle 2", "rift naming")
		t.near(Progression.damageMultiplier(Config, 50), 1.18, 1e-9, "mastery damage capped")
	end)

	t.test("the bank slate always names a higher mark", function()
		t.eq(Progression.nextMark(0), 3)
		t.eq(Progression.nextMark(3), 5)
		t.eq(Progression.nextMark(5), 8)
		t.eq(Progression.nextMark(11), 12)
		t.eq(Progression.nextMark(16), 20)
		for best = 0, 200 do
			local m = Progression.nextMark(best)
			t.ok(m > best and m - best <= 4, "next mark is ahead and close")
		end
	end)
end
