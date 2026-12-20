local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local Meta = require("../src/shared/Sim/Meta")
local Session = require("./session")

-- One player, 28 days. Spends like a collector: loom whenever idle, buys unowned merchant
-- stock, reforges when rich. Voyage play is the real voyage sim via the session harness.
local function simulate(minutesPerDay, seed)
	local rng = Rng.new(seed)
	local p = Meta.newProfile(0)
	local log = { minEmbers = 0, maxEmbers = 0, byDay = {} }
	for day = 1, 28 do
		local now = (day - 1) * 86400 + 18 * 3600 -- play in the evening
		local played = 0
		while played < minutesPerDay do
			local chunk = math.min(30, minutesPerDay - played)
			if p.loomReadyAt and now >= p.loomReadyAt then
				Meta.collectLoom(Config, p, now, rng, Meta.isAurora(Config, now))
			end
			if not p.loomReadyAt then
				Meta.startLoom(Config, p, now)
			end
			for _, id in Meta.merchantStock(Config, now) do
				if not Meta.owns(p, id) then
					Meta.buy(Config, p, id, now)
				end
			end
			if p.embers > 1500 and #p.items > 0 then
				Meta.reforge(Config, p, p.items[rng.int(1, #p.items)].uid, rng, false)
			end
			local _, _, length = Session.play(seed * 31 + day * 7 + played, p, chunk, { clockStart = 0, now = now })
			for _ = 1, 3 do
				local drop = Meta.voyageDrop(Config, p, rng, Meta.isAurora(Config, now))
				if not drop then
					break
				end
			end
			played += length / 60
			now += length
			log.minEmbers = math.min(log.minEmbers, p.embers)
			log.maxEmbers = math.max(log.maxEmbers, p.embers)
		end
		log.byDay[day] = {
			embers = p.embers,
			rank = p.rank,
			complete = Meta.contentComplete(Config, p),
			tier = Meta.passTier(Config, p),
			items = #p.items,
		}
	end
	return p, log
end

return function(t, _ctx)
	local casual, clog = simulate(20, 7)
	local heavy, hlog = simulate(120, 11)
	print(
		string.format(
			"  economy: casual day28 rank %d tier %d items %d embers %d | heavy day14 rank %d tier %d items %d, day28 rank %d tier %d embers %d (max %d)",
			casual.rank,
			Meta.passTier(Config, casual),
			#casual.items,
			casual.embers,
			hlog.byDay[14].rank,
			hlog.byDay[14].tier,
			hlog.byDay[14].items,
			heavy.rank,
			Meta.passTier(Config, heavy),
			heavy.embers,
			hlog.maxEmbers
		)
	)

	t.test("casual player still has a next goal on day 28", function()
		t.ok(not Meta.contentComplete(Config, casual), "casual has not finished")
		local goal = Meta.nextGoal(Config, casual, 28 * 86400)
		t.ok(type(goal) == "string" and #goal > 0, "next goal exists")
	end)

	t.test("heavy player cannot finish all content before day 14", function()
		for day = 1, 14 do
			t.ok(not hlog.byDay[day].complete, `heavy finished on day {day}`)
		end
	end)

	t.test("balances never go negative", function()
		t.ok(clog.minEmbers >= 0 and hlog.minEmbers >= 0, "embers stay >= 0")
	end)

	t.test("no runaway inflation: Embers stay bounded by sinks", function()
		-- a heavy player's hoard should never exceed ~3 days of heavy income
		t.ok(hlog.maxEmbers < 3000, `heavy max embers {hlog.maxEmbers}`)
		local late = hlog.byDay[28].embers - hlog.byDay[21].embers
		t.ok(late < 1500, `heavy late-week growth {late}`)
	end)

	t.test("no infinite ceiling: rank ladder always has a next unlock", function()
		local _, u = Meta.unlockProgress(Config, 10 ^ 7)
		t.ok(u and u.rank > Meta.rankFor(Config, 10 ^ 7), "unlock beyond any rank")
	end)
end
