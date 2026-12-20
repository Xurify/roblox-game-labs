-- Loot pity, merchant rotation, trading, clock, rate limits, bounties.
local W = require("./_deps")
local Config, deps = W.Config, W.deps
local Loot, Merchant, Trading, Clock, RateLimit, Season, Hangar, Rng =
	deps.Loot, deps.Merchant, deps.Trading, deps.Clock, deps.RateLimit, deps.Season, deps.Hangar, deps.Rng

return function(t, _ctx)
	t.test("a mutation is guaranteed within the pity window", function()
		local rng = Rng.new(5)
		local pity = { sinceMutation = 0, serial = 0 }
		local streak, worst, count = 0, 0, 0
		for _ = 1, 5000 do
			local r = Loot.rollRelic(Config, rng, "shallows", pity)
			if r.mutation then
				count += 1
				streak = 0
			else
				streak += 1
				worst = math.max(worst, streak)
			end
		end
		t.ok(worst < Config.Loot.MutationPity, "dry streak " .. worst)
		t.ok(count / 5000 < 0.1, "mutations stay rare: " .. count)
	end)

	t.test("merchant stock is deterministic per window and rotates", function()
		local a = Merchant.stock(Config, Rng, 100)
		local b = Merchant.stock(Config, Rng, 100)
		local c = Merchant.stock(Config, Rng, 101)
		t.eq(#a, Config.Merchant.Offers, "offer count")
		t.eq(a[1].kind, "cores", "slot 1 is cores")
		local same, differs = true, false
		for i = 1, #a do
			same = same and a[i].name == b[i].name and a[i].price == b[i].price
			differs = differs or a[i].name ~= c[i].name or a[i].price ~= c[i].price
		end
		t.ok(same, "same window same stock")
		t.ok(differs, "next window rotates")
		t.eq(Merchant.window(Config, 7199), 0, "window 0")
		t.eq(Merchant.window(Config, 7200), 1, "window 1 after 2 h")
	end)

	t.test("trading escrows the relic and the buy is atomic", function()
		local m = Trading.new()
		local seller = Hangar.new(Config, 0)
		local buyer = Hangar.new(Config, 0)
		local relic = Loot.rollRelic(Config, Rng.new(1), "glassreach", { sinceMutation = 0, serial = 0 }, nil, "s")
		table.insert(seller.relics, relic)
		local ok = Trading.list(Config, Hangar, m, "1", "Seller", seller, relic.id, 500, 0)
		t.ok(ok, "listed")
		t.eq(#seller.relics, 0, "relic in escrow")
		buyer.scrap = 100
		local okPoor = Trading.buy(Config, m, "2", buyer, m.listings[1].id)
		t.ok(not okPoor, "can't buy without scrap")
		t.eq(#m.listings, 1, "listing intact after failed buy")
		buyer.scrap = 600
		local okBuy = Trading.buy(Config, m, "2", buyer, m.listings[1].id)
		t.ok(okBuy, "bought")
		t.eq(buyer.scrap, 100, "paid")
		t.eq(#buyer.relics, 1, "got relic")
		t.eq(Trading.claimProceeds(m, "1", seller), 475, "seller paid minus 5% fee")
		t.ok(not Trading.buy(Config, m, "3", buyer, "L1"), "no double sell")
	end)

	t.test("a cancelled listing returns the relic", function()
		local m = Trading.new()
		local p = Hangar.new(Config, 0)
		local relic = Loot.rollRelic(Config, Rng.new(2), "shallows", { sinceMutation = 0, serial = 0 })
		table.insert(p.relics, relic)
		Trading.list(Config, Hangar, m, "1", "A", p, relic.id, 50, 0)
		t.ok(Trading.cancel(m, "1", p, "L1"), "cancelled")
		t.eq(#p.relics, 1, "relic back")
	end)

	t.test("hourly convoy, week and season clocks", function()
		local s = Clock.state(Config, 3600 * 5 + 10)
		t.ok(s.caravanLive, "convoy live at the top of the hour")
		t.eq(s.caravanNext, 3590, "next convoy countdown")
		local s2 = Clock.state(Config, 3600 * 5 + 1800)
		t.ok(not s2.caravanLive, "convoy over by half past")
		t.eq(Clock.accountDay(0, 86400 * 4 + 5), 5, "account day 5")
		local _, streak, fresh = Clock.touchDaily(10, 3, 86400 * 11)
		t.eq(streak, 4, "streak continues")
		t.ok(fresh, "fresh day")
		local _, reset = Clock.touchDaily(10, 3, 86400 * 13)
		t.eq(reset, 1, "streak resets after a gap")
	end)

	t.test("token bucket throttles spam and refills", function()
		local b = {}
		local spec = { 2, 1 }
		t.ok(RateLimit.take(b, "fire", spec, 0), "1")
		t.ok(RateLimit.take(b, "fire", spec, 0), "2")
		t.ok(not RateLimit.take(b, "fire", spec, 0), "3rd throttled")
		t.ok(RateLimit.take(b, "fire", spec, 1.01), "refilled")
	end)

	t.test("weekly bounty rotates and completing it grants a cosmetic", function()
		t.ok(Season.bounty(Config, 0).id ~= Season.bounty(Config, 1).id, "rotates weekly")
		local p = Hangar.new(Config, 0)
		Season.rollWeek(p, 0)
		local b = Season.bounty(Config, 0)
		local reward = Season.progress(Config, p, 0, b.id, b.goal)
		t.ok(reward ~= nil and p.cosmetics[reward :: string], "reward granted")
		t.eq(Season.progress(Config, p, 0, b.id, 5), nil, "claimed once")
	end)

	t.test("leaderboard ranks by season points", function()
		local top = Season.rank({
			{ name = "a", points = 5, bot = false },
			{ name = "b", points = 50, bot = true },
			{ name = "c", points = 20, bot = false },
		}, 2)
		t.eq(#top, 2, "limit")
		t.eq(top[1].name, "b", "first")
	end)

	t.test("overnight refinery turns glass into cores", function()
		local p = Hangar.new(Config, 0)
		p.xp = 10000
		p.rawGlass = 20
		t.ok(Hangar.startRefine(Config, p, 0), "started")
		t.eq(Hangar.claimRefinery(Config, p, 3600), 0, "not done after 1 h")
		t.ok(Hangar.claimRefinery(Config, p, Config.Refinery.BatchSeconds) > 0, "done overnight")
	end)
end
