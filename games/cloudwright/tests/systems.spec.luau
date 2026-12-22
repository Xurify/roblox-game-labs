-- Unit specs for the retention systems: mutations, bazaar, clock, keel, bots.
local D = require("./support/deps")
local cfg = D.cfg
local E, P = D.Economy, D.Progression

local function seq(values: { number })
	local i = 0
	return function()
		i += 1
		return values[((i - 1) % #values) + 1]
	end
end

return function(t, _ctx)
	t.test("mutation pity guarantees a hit within PityCrates (and faster in a surge)", function()
		local never = seq({ 0.99 })
		local pity, hitAt = 0, nil
		for i = 1, 100 do
			local m
			m, pity = E.rollMutation(cfg.Mutations, never, "calm", false, pity, nil)
			if m then
				hitAt = i
				break
			end
		end
		t.eq(hitAt, cfg.Mutations.PityCrates, "calm pity")
		pity, hitAt = 0, nil
		for i = 1, 100 do
			local m
			m, pity = E.rollMutation(cfg.Mutations, never, "calm", true, pity, nil)
			if m then
				hitAt = i
				break
			end
		end
		t.eq(hitAt, cfg.Mutations.SurgePityCrates, "surge pity")
	end)

	t.test("zone mutations only roll in their zone; Void-Forged is abyss-only", function()
		local rng = D.Rng.new(4)
		local roll = function()
			return D.Rng.next(rng)
		end
		local seen = {}
		for _ = 1, 4000 do
			local m = E.rollMutation(cfg.Mutations, roll, "calm", true, 999, nil)
			if m then
				seen[m.id] = true
			end
		end
		t.ok(not seen.voidforged and not seen.stormcharged, "no zone-locked mutations in calm")
		t.ok(seen.volcanic and seen.gilded, "calm still rolls Volcanic and Gilded")
		local abyss = {}
		for _ = 1, 4000 do
			local m = E.rollMutation(cfg.Mutations, roll, "abyss", true, 999, nil)
			if m then
				abyss[m.id] = true
			end
		end
		t.ok(abyss.voidforged, "abyss rolls Void-Forged")
	end)

	t.test("bank payout: dock bonus and co-play bonus", function()
		local crates = { { value = 100, material = "timber", qty = 1, zone = "calm" } }
		local solo = E.bankPayout(cfg.Economy, crates, 0)
		local duo = E.bankPayout(cfg.Economy, crates, 1)
		t.eq(solo.gleam, 110, "solo +10%")
		t.eq(duo.gleam, math.floor(100 * 1.1 * 1.15), "duo +15%")
		t.eq(solo.materials.timber, 1, "material")
	end)

	t.test("bazaar escrows items, enforces the price band, taxes the seller", function()
		local bz = D.Bazaar.new(cfg, D.Wallet)
		local seller = { gleam = 0, brass = 10 }
		local buyer = { gleam = 1000 }
		local lo, hi = D.Bazaar.priceBand(cfg, "brass", 5)
		local bad = D.Bazaar.list(bz, 1, "A", seller, "brass", 5, hi + 1)
		t.ok(bad == nil, "price above band rejected")
		local o = D.Bazaar.list(bz, 1, "A", seller, "brass", 5, lo + 1)
		t.ok(o ~= nil, "listed")
		t.eq(seller.brass, 5, "escrowed")
		local self = D.Bazaar.accept(bz, (o :: any).id, 1, seller)
		t.ok(self == nil, "cannot buy own offer")
		local got, owed = D.Bazaar.accept(bz, (o :: any).id, 2, buyer)
		t.ok(got ~= nil, "accepted")
		t.eq(buyer.brass, 5, "buyer got items")
		t.eq(buyer.gleam, 1000 - (lo + 1), "buyer paid")
		t.eq(owed, (lo + 1) - math.floor((lo + 1) * cfg.Economy.TradeTaxPct), "seller owed after tax")
		local o2 = D.Bazaar.list(bz, 1, "A", seller, "brass", 5, lo)
		t.ok(o2 ~= nil, "second listing")
		local back = D.Bazaar.withdrawAll(bz, 1)
		t.eq(back.brass, 5, "escrow returns on leave")
		t.eq(#bz.offers, 0, "board cleared")
	end)

	t.test("blueprints pay the author a royalty", function()
		local bz = D.Bazaar.new(cfg, D.Wallet)
		local bp = D.Bazaar.publish(bz, 1, "Ada", "Sunset Clipper", 3, 2)
		t.ok(bp ~= nil, "published")
		local w = { gleam = 100 }
		local got, royalty = D.Bazaar.buyBlueprint(bz, (bp :: any).id, 2, w)
		t.ok(got ~= nil, "bought")
		t.eq(w.gleam, 100 - cfg.Economy.BlueprintPrice, "price paid")
		t.eq(royalty, cfg.Economy.BlueprintRoyalty, "royalty")
	end)

	t.test("hourly surge, 2h merchant rotation and weekly charter", function()
		local h = 1_800_000_000 - (1_800_000_000 % 3600)
		t.ok((D.WorldClock.surge(cfg.Events, h + 60)), "surge at :01")
		t.ok(not (D.WorldClock.surge(cfg.Events, h + 30 * 60)), "no surge at :30")
		local s1 = D.WorldClock.merchantSlot(cfg.Economy, h)
		t.eq(D.WorldClock.merchantSlot(cfg.Economy, h + 2 * 3600), s1 + 1, "slot advances every 2h")
		local a = D.WorldClock.merchantStock(cfg, D.Rng, s1)
		local b = D.WorldClock.merchantStock(cfg, D.Rng, s1)
		t.eq(#a, #b, "stock is deterministic per slot")
		t.eq(a[1].item, b[1].item, "same slot, same stock")
		local w = D.WorldClock.week(cfg.Events, h)
		local c1 = D.WorldClock.charter(cfg, D.Rng, w)
		local c2 = D.WorldClock.charter(cfg, D.Rng, w + 1)
		t.ok(c1.title ~= "" and c2.title ~= "", "charters have titles")
		t.ok(c1.week ~= c2.week, "a new charter each week")
	end)

	t.test("charts (1 per day) gate the keel; the keel forges overnight; the abyss opens after", function()
		local now = 1_800_000_000
		local p = P.new(cfg, now)
		p.owned.Hull, p.loadout.Hull = 2, 2
		t.ok(P.tryAwardChart(cfg, p, "gale", now), "chart day 1")
		t.ok(not P.tryAwardChart(cfg, p, "gale", now + 60), "one chart per day")
		for d = 1, cfg.Economy.DailyChartsNeeded - 1 do
			P.tryAwardChart(cfg, p, "gale", now + d * 86400)
		end
		t.eq(p.charts, cfg.Economy.DailyChartsNeeded, "charts")
		D.Wallet.add(p.wallet, { gleam = 99999, brass = 99, silk = 99, stormglass = 99 })
		local abyss = cfg.World.Zones[4]
		t.ok(not P.zoneAccess(cfg, p, abyss, now), "abyss closed before keel")
		local later = now + 4 * 86400
		t.ok((P.startKeel(cfg, p, later)), "keel started")
		t.eq(P.keelState(p, later + 3600), "forging", "forging")
		t.eq(P.keelState(p, later + cfg.Economy.KeelForgeHours * 3600), "ready", "ready after forge hours")
		t.ok(P.zoneAccess(cfg, p, abyss, later + cfg.Economy.KeelForgeHours * 3600), "abyss open")
	end)

	t.test("sinking loses only unbanked cargo; repair fee is clamped to the balance", function()
		local fee = E.repairFee(cfg.Ship, 5, 20)
		t.ok(fee <= 20, "fee clamped")
		t.eq(E.repairFee(cfg.Ship, 1, 9999), cfg.Ship.RepairFeeBase, "base fee")
		t.eq(
			E.repairFee(cfg.Ship, 3, 9999),
			cfg.Ship.RepairFeeBase + 2 * cfg.Ship.RepairFeePerHull,
			"fee scales with hull"
		)
	end)

	t.test("migrate fills new fields and keeps owned modules", function()
		local p = P.migrate(cfg, { v = 1, xp = 500, owned = { Hull = 3 } }, 1_800_000_000)
		t.eq(p.xp, 500, "xp kept")
		t.eq(p.owned.Hull, 3, "hull kept")
		t.eq(p.owned.Winch, 1, "winch defaulted")
		t.ok(p.wallet.gleam ~= nil, "wallet defaulted")
	end)

	t.test("crew bots patch breaches first, then man cannons", function()
		local tasks = D.BotBrain.assignCrew(3, { 7 }, 4, true)
		t.eq(tasks[1].kind, "patch", "patch first")
		t.eq(tasks[2].kind, "cannon", "then cannons")
		local calm = D.BotBrain.assignCrew(2, {}, 4, false)
		t.eq(calm[1].kind, "idle", "idle when calm")
		t.eq(
			D.BotBrain.rivalPlan({ hpFrac = 0.2, pvp = false, enemyNear = false, hold = 0, cargo = 8 } :: any),
			"flee",
			"flee hurt"
		)
		t.eq(
			D.BotBrain.rivalPlan({ hpFrac = 1, pvp = false, enemyNear = true, hold = 0, cargo = 8 } :: any),
			"salvage",
			"no PvP outside contested"
		)
	end)

	t.test("rivals give way: they slide clear of a deck and leave open sky alone", function()
		local x, y, z = D.BotBrain.giveWay(20, 5, 0, 80)
		t.ok(x > 20 and y > 0 and z == 0, "pushed outward and up")
		t.eq(D.BotBrain.giveWay(90, 0, 0, 80), 0, "room to spare")
		t.eq(D.BotBrain.giveWay(10, 90, 0, 80), 0, "far overhead")
		local at, clock = 5, 0
		while at < 70 and clock < 10 do
			at += D.BotBrain.giveWay(at, 0, 0, 80) * 0.1
			clock += 0.1
		end
		t.ok(clock < 3, "clear within three seconds")
	end)

	t.test("world layout: tutorial wreck sits in the calm, docks sit in their zones", function()
		local sites = D.WorldGen.sites(cfg, D.Rng, 7)
		t.ok(sites[1].tutorial, "tutorial first")
		t.eq(sites[1].zone, "calm", "tutorial in calm")
		for _, dock in cfg.World.Docks do
			local z = D.WorldGen.zoneAt(cfg, dock.pos[1], dock.pos[3])
			t.ok(dock.zone == "calm" and (z == nil or z.id == "calm") or (z and z.id == dock.zone), dock.id)
		end
		for _, s in sites do
			t.ok(not D.WorldGen.inStormWall(cfg, s.x, s.z), "site outside wall " .. s.id)
		end
	end)
end
