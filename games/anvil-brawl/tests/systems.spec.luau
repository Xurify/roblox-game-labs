-- Rolls, events, merchant, bot brain, royalties, profile.
local Config = require("../src/shared/Config")
local Rolls = require("../src/shared/Sim/Rolls")
local Events = require("../src/shared/Sim/Events")
local Merchant = require("../src/shared/Sim/Merchant")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Combat = require("../src/shared/Sim/Combat")
local Royalty = require("../src/shared/Sim/Royalty")
local Profile = require("../src/shared/Sim/Profile")
local Rng = require("../src/shared/Sim/Rng")

return function(t, _ctx)
	t.test("pity timer guarantees a rare within PityRolls tempers", function()
		local rng = Rng.new(7)
		for _ = 1, 50 do
			local pity, gotRare = 0, false
			for _ = 1, Config.Temper.PityRolls do
				local m
				m, pity = Rolls.mutation(rng:next(), pity, Config)
				gotRare = gotRare or m.rare
			end
			t.ok(gotRare, "rare within pity window")
		end
	end)

	t.test("fever doubles rare odds; catalyst skips commons", function()
		local rng = Rng.new(99)
		local base, fever = 0, 0
		for _ = 1, 20000 do
			local r = rng:next()
			if (Rolls.mutation(r, 0, Config)).rare then
				base += 1
			end
			if (Rolls.mutation(r, 0, Config, true)).rare then
				fever += 1
			end
			local c = Rolls.mutation(r, 0, Config, false, true)
			t.ok(c.id ~= "none" and c.id ~= "tempered", "catalyst result")
		end
		t.ok(fever > base * 1.7, string.format("fever %d vs base %d", fever, base))
	end)

	t.test("Forge Fever runs hourly for 10 minutes; merchant rotates every 2 h", function()
		local hour = 1765000800 - (1765000800 % 3600)
		t.ok((Events.fever(hour + 60, Config)), "active at :01")
		t.ok(not (Events.fever(hour + 900, Config)), "inactive at :15")
		local _, untilNext = Events.fever(hour + 900, Config)
		t.eq(untilNext, 2700, "45 min until next fever")
		t.ok((Events.fever(hour + 900, Config, hour + 1000)), "forced by tester")
		local a = Events.merchantSlot(hour, Config)
		local b = Events.merchantSlot(hour + 7200, Config)
		t.eq(b, a + 1, "slot advances")
		local function shelf(slot)
			local out = {}
			for _, it in Merchant.stock(slot, 10, Config, Rng.new) do
				table.insert(out, it.id)
			end
			return table.concat(out, ",")
		end
		t.eq(shelf(a), shelf(a), "deterministic shelf")
		local differs = false
		for k = 1, 6 do
			differs = differs or shelf(a + k) ~= shelf(a)
		end
		t.ok(differs, "shelf changes across rotations")
		local w1 = Events.weekly(hour, Config)
		local w2 = Events.weekly(hour + 7 * 86400, Config)
		t.ok(w1.id ~= w2.id, "weekly modifier changes after 7 days")
	end)

	t.test("bot brain: swings in reach, dodges telegraphs, chases otherwise", function()
		local base = {
			hp = 100,
			maxHp = 100,
			dist = 3,
			reach = 5,
			ready = true,
			boostReady = true,
			hasBoost = true,
			danger = false,
			role = "ally",
			roll = 0.5,
		}
		t.eq(BotBrain.decide(base), "swing", "in reach")
		base.danger = true
		t.eq(BotBrain.decide(base), "dodge", "telegraph")
		base.danger = false
		base.dist = 20
		t.eq(BotBrain.decide(base), "boost", "far + rocket")
		base.dist = nil
		t.eq(BotBrain.decide(base), "idle", "no target")
	end)

	t.test("the squad helps but the finishing is yours", function()
		t.eq(Combat.allyBlow(10, 8, 40, 0, 0, false, Config), 10, "the first kill may be theirs")
		t.eq(Combat.allyBlow(10, 40, 40, 1, 0, false, Config), 10, "still allowed to soften")
		t.eq(Combat.allyBlow(10, 14, 40, 1, 0, false, Config), 2, "stops at the last sliver")
		t.eq(Combat.allyBlow(10, 5, 40, 1, 0, false, Config), 0, "never heals, never finishes")
		t.eq(Combat.allyBlow(150, 200, 240, 0, 0, true, Config), 128, "a boss is always yours")
		t.ok(Combat.hunters(1, Config) == 1 and Combat.hunters(2, Config) >= 2, "two foes come for you from wave 2")
		t.ok(Combat.hunters(40, Config) >= 2, "and on every later wave")
	end)

	t.test("royalties cap per day; profile sanitises and applies overnight smelt", function()
		local amt, paid = Royalty.pay(10, 0, Config)
		t.eq(amt, 10 * Config.Royalty.PerRent, "pays per rent")
		amt = Royalty.pay(1000, paid, Config)
		t.eq(amt, Config.Royalty.DailyCap - paid, "capped")
		local d = Profile.sanitize({ scrap = -50, xp = "lots", smelt = { ore = "ember", doneAt = 100 } }, 0, Config)
		t.eq(d.scrap, 0, "negative clamped")
		t.eq(d.xp, 0, "wrong type dropped")
		local notes = Profile.offline(d, 200, Config)
		t.ok(d.materials.magmasteel, "smelt finished overnight")
		t.ok(#notes >= 1, "player told")
	end)
end
