-- Signature mechanic: the extraction voyage.
-- 1000 rookie voyages: median length 12-18 min, rookies extract 55-75% of the time,
-- and no voyage (extract or wreck) ever removes a hangar item.
local W = require("./_deps")
local Config, deps = W.Config, W.deps
local Hangar, Voyage, Rng = deps.Hangar, deps.Voyage, deps.Rng

local N = 1000

local function rookieTiers(rng): { [string]: number }
	local tiers = {}
	for _, id in Config.Modules do
		tiers[id] = rng.int(1, 2)
	end
	return tiers
end

local function runRookies()
	local results = {}
	-- one persistent hangar takes every settlement, so the ledger check sees wrecks too
	local p = Hangar.new(Config, 0)
	p.cosmetics.sail_crimson = true
	p.bays = 2
	for id in p.tiers do
		p.tiers[id] = 2
	end
	local ledgerOk, ledgerFail = true, ""
	for i = 1, N do
		local rng = Rng.new(i * 7919 + 13)
		local r = Voyage.simulate(Config, deps, {
			sector = "shallows",
			tiers = rookieTiers(rng),
			humans = 1,
			bots = Voyage.crewBots(Config, 1),
			skill = rng.range(0.1, 0.9),
			rng = rng,
			pity = { sinceMutation = 0, serial = i * 100 },
			canBreach = false,
			ownerTag = "spec" .. i,
		})
		table.insert(results, r)
		local before = Hangar.itemLedger(p)
		p.xp += r.cargo.xp
		Hangar.settle(Config, p, r.cargo, r.outcome, 1)
		local after = Hangar.itemLedger(p)
		for key, v in before do
			if (after[key] or 0) < v then
				ledgerOk = false
				ledgerFail = string.format("voyage %d (%s) lost %s", i, r.outcome, key)
			end
		end
	end
	return results, ledgerOk, ledgerFail
end

local results, ledgerOk, ledgerFail = runRookies()

return function(t, _ctx)
	t.test("median voyage lasts 12-18 minutes", function()
		local durs = {}
		for _, r in results do
			table.insert(durs, r.duration)
		end
		table.sort(durs)
		local median = durs[N // 2]
		print(string.format("    median voyage %.0fs (%.1f min)", median, median / 60))
		t.ok(median >= 720 and median <= 1080, "median " .. median .. "s outside 720-1080")
	end)

	t.test("rookies extract 55-75% of the time", function()
		local extracted = 0
		for _, r in results do
			if r.outcome == "extracted" then
				extracted += 1
			end
		end
		local rate = extracted / N
		print(string.format("    rookie extraction rate %.3f over %d voyages", rate, N))
		t.ok(rate >= 0.55 and rate <= 0.75, "rate " .. rate)
	end)

	t.test("no voyage ever loses a hangar item", function()
		t.ok(ledgerOk, ledgerFail)
	end)

	t.test("a wreck forfeits only the unbanked cargo, and still pays renown", function()
		local p = Hangar.new(Config, 0)
		p.scrap = 500
		local cargo = { scrap = 300, cores = 2, rawGlass = 4, relics = {}, xp = 50 }
		local s = Hangar.settle(Config, p, cargo, "wrecked", 1)
		t.eq(p.scrap, 500, "banked scrap untouched")
		t.ok(s.lost ~= nil, "settlement lists what was lost")
		t.ok(s.xp > 0, "wreck still awards renown")
	end)

	t.test("every voyage gives a win before minute 2 (the maiden scout)", function()
		local late = 0
		for _, r in results do
			if not r.firstWinAt or r.firstWinAt > 120 then
				late += 1
			end
		end
		t.ok(late / N <= 0.02, late .. " voyages had no win by 120s")
	end)

	t.test("crew co-play extracts at least as often as solo", function()
		local function rate(humans: number): number
			local ok = 0
			for i = 1, 300 do
				local rng = Rng.new(i * 104729)
				local r = Voyage.simulate(Config, deps, {
					sector = "shallows",
					tiers = rookieTiers(rng),
					humans = humans,
					bots = Voyage.crewBots(Config, humans),
					skill = rng.range(0.1, 0.9),
					rng = rng,
					pity = { sinceMutation = 0, serial = 0 },
				})
				if r.outcome == "extracted" then
					ok += 1
				end
			end
			return ok / 300
		end
		local solo, crew = rate(1), rate(3)
		print(string.format("    extraction solo %.2f, crew of 3 %.2f", solo, crew))
		t.ok(crew >= solo, "crew " .. crew .. " < solo " .. solo)
	end)
end
