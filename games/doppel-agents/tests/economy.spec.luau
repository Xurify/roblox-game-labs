local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local Events = require("../src/shared/Sim/Events")
local Looks = require("../src/shared/Sim/Looks")
local Progression = require("../src/shared/Sim/Progression")
local Sim = require("./lib/sessionsim")

local DAY = 86400
local FIRST_JOIN = 1_800_000_000 - (1_800_000_000 % DAY) -- midnight UTC

local function totalXp(p)
	local x = p.xp
	for r = 1, p.rank - 1 do
		x += Progression.xpToNext(r, Config.Progression)
	end
	return x
end

-- A player who spends like a real one: weekly claim, merchant mutated offer, missing
-- outfits, a rack slot, and rerolls once rich. Returns Cred spent.
local function shop(p, now, rng)
	local rand = function()
		return rng:float()
	end
	local spent = 0
	local before = p.cred
	local week = Events.weekIndex(now, Config.Events)
	local c = Events.contract(week, Sim.Rng.hash)
	Economy.claimWeekly(p, week, c.stat, c.target, c.cred, rand, Looks.Catalog, Config.Mutation)
	local earnedWeekly = p.cred - before
	local index = Events.merchantIndex(now, Config.Economy.MerchantRotateSeconds)
	local offers = Economy.merchantStock(index, Looks.Catalog, Config.Economy, Config.Mutation, Sim.Rng.hash)
	for _, o in offers do
		if p.cred >= o.price + 300 then
			local ok = Economy.buyOffer(p, index, offers, o.id)
			if ok then
				spent += o.price
			end
		end
	end
	if p.cred >= Config.Economy.ExtraRackSlotCost + 500 and Economy.buyRackSlot(p, Config.Economy) then
		spent += Config.Economy.ExtraRackSlotCost
	end
	while p.cred >= 3000 do
		local target = p.outfits[#p.outfits]
		if not Economy.reroll(p, target.uid, rand, Config.Economy, Config.Mutation) then
			break
		end
		spent += Config.Economy.RerollMutationCost
	end
	return spent, earnedWeekly
end

local function campaign(seed, minutesPerDay, sessionsPerDay, days)
	local rng = Sim.Rng.new(seed)
	local p = Sim.newProfile(FIRST_JOIN)
	local log = { minCred = p.cred, days = {} }
	for day = 0, days - 1 do
		local startCred = p.cred
		local spentToday = 0
		for s = 1, sessionsPerDay do
			local clock = FIRST_JOIN + day * DAY + (11 + s * 7) * 3600
			local skill = math.min(1, p.heists / 60)
			Sim.session(rng, p, minutesPerDay / sessionsPerDay, skill, clock, Looks.Catalog)
			log.minCred = math.min(log.minCred, p.cred)
			local spent = shop(p, clock + minutesPerDay * 60, rng)
			spentToday += spent
			log.minCred = math.min(log.minCred, p.cred)
		end
		local owned = {}
		local combos = {}
		for _, o in p.outfits do
			if o.base ~= "trench" then
				owned[o.base] = true
			end
			combos[o.base .. ":" .. (o.mutation or "-")] = true
		end
		local bases, mutated = 0, 0
		for _ in owned do
			bases += 1
		end
		for k in combos do
			if not string.find(k, ":-", 1, true) then
				mutated += 1
			end
		end
		table.insert(log.days, {
			income = p.cred - startCred + spentToday,
			cred = p.cred,
			rank = p.rank,
			xp = totalXp(p),
			bases = bases,
			mutated = mutated,
		})
	end
	return p, log
end

return function(t, _ctx)
	local catalogBases = 0
	for _, item in Looks.Catalog do
		if item.price > 0 then
			catalogBases += 1
		end
	end
	local combosTotal = catalogBases * #Config.Mutation.List
	local casual, casualLog = campaign(7, 20, 1, 28)
	local heavy, heavyLog = campaign(11, 120, 2, 28)
	local d14 = heavyLog.days[14]
	print(
		string.format(
			"  [economy] casual d28 rank %d cred %d bases %d mutated %d | heavy d14 rank %d xp %d/%d mutated %d/%d | heavy d28 rank %d cred %d",
			casual.rank,
			casual.cred,
			casualLog.days[28].bases,
			casualLog.days[28].mutated,
			d14.rank,
			d14.xp,
			Progression.totalToMax(Config.Progression),
			d14.mutated,
			combosTotal,
			heavy.rank,
			heavy.cred
		)
	)

	t.test("casual player (20 min/day) still has a next goal on day 28", function()
		t.ok(casual.rank < Config.Progression.MaxRank, "casual rank " .. casual.rank)
		local nxt = Progression.nextUnlock(casual, Config.Progression)
		t.ok(nxt ~= nil and nxt.name ~= "", "next unlock exists")
		-- plain outfits may all be bought by day 28; the mutation collection is the long goal
		t.ok(casualLog.days[28].mutated < combosTotal * 0.5, "mutations left to collect")
		t.ok(casualLog.days[10].bases < catalogBases, "outfits still to buy on day 10")
	end)

	t.test("heavy player (2 h/day) cannot finish all content before day 14", function()
		t.ok(d14.rank < Config.Progression.MaxRank, "heavy d14 rank " .. d14.rank)
		t.ok(d14.xp < Progression.totalToMax(Config.Progression) * 0.6, "heavy d14 xp " .. d14.xp)
		t.ok(d14.mutated < combosTotal * 0.6, "heavy d14 mutated combos " .. d14.mutated)
	end)

	t.test("no negative balances for either player", function()
		t.ok(casualLog.minCred >= 0, "casual min " .. casualLog.minCred)
		t.ok(heavyLog.minCred >= 0, "heavy min " .. heavyLog.minCred)
	end)

	t.test("no runaway inflation: late income tracks early income and sinks hold the balance", function()
		local function avg(log, a, b)
			local s = 0
			for d = a, b do
				s += log.days[d].income
			end
			return s / (b - a + 1)
		end
		for _, pair in { { "casual", casualLog }, { "heavy", heavyLog } } do
			local early, late = avg(pair[2], 2, 8), avg(pair[2], 22, 28)
			print(string.format("  [economy] %s income/day early %.0f late %.0f", pair[1], early, late))
			t.ok(late <= early * 1.6, pair[1] .. " late income " .. late .. " vs early " .. early)
			t.ok(pair[2].days[28].cred <= early * 7, pair[1] .. " hoard " .. pair[2].days[28].cred)
		end
	end)

	t.test("profiles survive a save/load round trip through migrate", function()
		local raw = table.clone(heavy)
		local back = Economy.migrate(raw, FIRST_JOIN + 28 * DAY, Config.Economy)
		t.eq(back.rank, heavy.rank)
		t.eq(back.cred, heavy.cred)
		t.eq(#back.outfits, #heavy.outfits)
		local junk = Economy.migrate({ cred = -50, rank = "x", outfits = 3 }, 5, Config.Economy)
		t.eq(junk.cred, 0)
		t.eq(junk.rank, 1)
		t.ok(#junk.outfits >= 1, "starter outfit restored")
	end)
end
