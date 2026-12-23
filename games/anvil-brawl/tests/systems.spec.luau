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

	t.test("a finished foe flies on: bends onto the nearest one ahead, never backwards, never too far", function()
		local x, z = Combat.bowl(1, 0, { { x = 20, z = 4 }, { x = 10, z = -5 }, { x = -3, z = 0 } }, Config)
		t.ok(math.abs(x - 10 / math.sqrt(125)) < 1e-6 and z < 0, "the nearest in the cone")
		x, z = Combat.bowl(1, 0, { { x = -3, z = 0 }, { x = 0, z = 6 } }, Config)
		t.ok(x == 1 and z == 0, "nobody ahead: straight on")
		x, z = Combat.bowl(0, 1, { { x = 0, z = Config.Cannon.Range + 1 } }, Config)
		t.ok(x == 0 and z == 1, "out of range: straight on")
		t.ok(Config.Cannon.Share <= 1, "a cannonball never hits harder than the blow that sent it")
		t.ok(Config.Cannon.Speed * Config.Cannon.Secs >= Config.Cannon.Range, "it reaches what it aims at")
	end)

	t.test("the squad helps but the finishing is yours", function()
		t.eq(Combat.allyBlow(10, 8, 40, 0, 0, false, Config), 10, "the first kill may be theirs")
		t.eq(Combat.allyBlow(10, 40, 40, 1, 0, false, Config), 10, "still allowed to soften")
		t.eq(Combat.allyBlow(10, 14, 40, 1, 0, false, Config), 2, "stops at the last sliver")
		t.eq(Combat.allyBlow(10, 5, 40, 1, 0, false, Config), 0, "never heals, never finishes")
		t.eq(Combat.allyBlow(150, 200, 240, 0, 0, true, Config), 128, "a boss is always yours")
		t.ok(Combat.hunters(1, Config) == 1 and Combat.hunters(2, Config) >= 2, "two foes come for you from wave 2")
		t.ok(Combat.hunters(40, Config) >= 2, "and on every later wave")
		t.ok(Combat.hunterBite(4, false, Config) > Combat.hunterBite(3, false, Config), "they hit harder from wave 4")
		t.eq(Combat.hunterBite(9, true, Config), Config.Waves.FirstBite, "but softly all through your first run")
		t.ok(Config.Waves.HunterWindUp >= Config.Clang.WindUp, "their blow can be read and broken")
	end)

	t.test("a body the ring has lost is noticed", function()
		t.ok(not Combat.astray(45, 1, 0, 46), "at the rail is still in")
		t.ok(not Combat.astray(0, 30, 40, 46), "in the air over the ring is still in")
		t.ok(Combat.astray(0, -9, 0, 46), "under the floor")
		t.ok(Combat.astray(52, 1, 0, 46), "past the rail")
		t.ok(Combat.astray(0 / 0, 0 / 0, 0 / 0, 46), "nowhere at all")
	end)

	t.test("a lifted hammer can be broken, and a rival waits for its opening", function()
		local c = Config.Clang
		t.ok(Combat.breaks(1, 1.3, c.DuelWindUp, nil, Config), "struck while it is up: broken")
		t.ok(not Combat.breaks(9, 9.3, c.DuelWindUp, 9 - c.Guard / 2, Config), "on its guard after a break")
		t.ok(Combat.breaks(9, 9.3, c.DuelWindUp, 9 - c.Guard, Config), "and open again later")
		t.ok(not Combat.breaks(1.4, 1.3, c.DuelWindUp, nil, Config), "too late once it has landed")
		t.ok(not Combat.breaks(1, 1.3, Config.Swing.WindUp, nil, Config), "a player's quick swing is never broken")
		t.ok(Combat.opens(0.1, 0, 2, Config), "a wasted swing is punished")
		t.ok(not Combat.opens(1, 0.5, 2, Config), "hold still and it waits")
		t.ok(Combat.opens(1, 2, 2, Config), "but never for ever")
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
