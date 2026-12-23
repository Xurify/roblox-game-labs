local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local Events = require("../src/shared/Sim/Events")
local Heist = require("../src/shared/Sim/Heist")
local Looks = require("../src/shared/Sim/Looks")
local Progression = require("../src/shared/Sim/Progression")
local Rng = require("../src/shared/Sim/Rng")
local Trade = require("../src/shared/Sim/Trade")

local H, R, M = Config.Heist, Config.Rewards, Config.Mutation

local function newHeist(seed)
	local rng = Rng.new(seed or 1)
	local h = Heist.new("glasshouse", false, 0, function()
		return rng:float()
	end, H)
	Heist.join(h, "a", "A", { bot = false, crew = 1, rookie = true, firstIntel = true })
	Heist.join(h, "b", "B", { bot = true, crew = 2, rookie = false, firstIntel = false })
	Heist.step(h, 0.1, H, R)
	return h
end

local function run(h, seconds)
	local all = {}
	for _ = 1, math.floor(seconds / 0.1 + 0.5) do
		for _, e in Heist.step(h, 0.1, H, R) do
			table.insert(all, e)
		end
	end
	return all
end

local function has(events, kind)
	for _, e in events do
		if e.kind == kind then
			return e
		end
	end
	return nil
end

return function(t, _ctx)
	t.test("mutation pity guarantees a roll by copy 40 and announces rarity weights", function()
		local p = Economy.newProfile(0, Config.Economy)
		local got = nil
		for i = 1, M.PityCopies do
			got = Economy.rollMutation(p, function()
				return 0.99
			end, false, M)
			if got then
				t.eq(i, M.PityCopies)
				break
			end
		end
		t.ok(got ~= nil, "pity fired")
		-- observed base rate over many copies is close to 3%, x3 during Gala
		local rng = Rng.new(9)
		local rand = function()
			return rng:float()
		end
		local hits, galaHits = 0, 0
		local q = Economy.newProfile(0, Config.Economy)
		for _ = 1, 20000 do
			q.pity = 0
			if Economy.rollMutation(q, rand, false, M) then
				hits += 1
			end
			q.pity = 0
			if Economy.rollMutation(q, rand, true, M) then
				galaHits += 1
			end
		end
		t.near(hits / 20000, M.BaseChance, 0.006)
		t.near(galaHits / 20000, M.BaseChance * M.GalaMultiplier, 0.012)
	end)

	t.test("trade: offers unlock on change, both must confirm, items move with fresh uids", function()
		local a = Economy.newProfile(0, Config.Economy)
		local b = Economy.newProfile(0, Config.Economy)
		local ao = Economy.addOutfit(a, "plum", "gilded")
		local bo = Economy.addOutfit(b, "frost", nil)
		local s = Trade.new(1, 2)
		t.ok(not (Trade.setOffer(s, 1, { "o1" }, a)), "starter outfit is untradeable")
		t.ok(Trade.setOffer(s, 1, { ao.uid }, a), "offer plum")
		t.ok(Trade.setOffer(s, 2, { bo.uid }, b), "offer frost")
		t.ok(not Trade.confirm(s, 1), "cannot confirm before both lock")
		Trade.lock(s, 1)
		Trade.lock(s, 2)
		Trade.setOffer(s, 2, { bo.uid }, b) -- any change unlocks both
		t.ok(not s.a.locked and not s.b.locked, "change resets locks")
		Trade.lock(s, 1)
		Trade.lock(s, 2)
		t.ok(Trade.confirm(s, 1) and Trade.confirm(s, 2), "both confirm")
		local ok = Trade.execute(s, a, b)
		t.ok(ok, "executed")
		t.ok(Economy.ownsBase(a, "frost") and not Economy.ownsBase(a, "plum"), "a got frost")
		local got = nil
		for _, o in b.outfits do
			if o.base == "plum" then
				got = o
			end
		end
		t.ok(got ~= nil and got.mutation == "gilded", "b got the gilded plum")
		t.ok(not Trade.execute(s, a, b), "cannot execute twice")
	end)

	t.test("trade re-validates ownership at execution", function()
		local a = Economy.newProfile(0, Config.Economy)
		local b = Economy.newProfile(0, Config.Economy)
		local ao = Economy.addOutfit(a, "teal", nil)
		local s = Trade.new(1, 2)
		Trade.setOffer(s, 1, { ao.uid }, a)
		Trade.lock(s, 1)
		Trade.lock(s, 2)
		Trade.confirm(s, 1)
		Trade.confirm(s, 2)
		table.remove(a.outfits, #a.outfits) -- outfit vanished (sold, traded elsewhere)
		t.ok(not Trade.execute(s, a, b), "stale offer rejected")
		t.ok(not Economy.ownsBase(b, "teal"), "nothing duplicated")
	end)

	t.test("merchant stock is identical for a window and rotates every 2 h", function()
		local e = Config.Economy
		local i1 = Events.merchantIndex(10_000_000, e.MerchantRotateSeconds)
		local i2 = Events.merchantIndex(10_000_000 + e.MerchantRotateSeconds, e.MerchantRotateSeconds)
		local s1 = Economy.merchantStock(i1, Looks.Catalog, e, M, Rng.hash)
		local s1b = Economy.merchantStock(i1, Looks.Catalog, e, M, Rng.hash)
		t.eq(#s1, e.MerchantSlots)
		t.eq(s1[1].base, s1b[1].base)
		t.ok(s1[#s1].mutation ~= nil, "last slot is a mutated outfit")
		local differs = false
		for k = 0, 5 do
			local a = Economy.merchantStock(i1 + k, Looks.Catalog, e, M, Rng.hash)
			local b = Economy.merchantStock(i2 + k, Looks.Catalog, e, M, Rng.hash)
			for j = 1, #a do
				if a[j].base ~= b[j].base then
					differs = true
				end
			end
		end
		t.ok(differs, "rotation changes stock")
	end)

	t.test("schedules: hourly Gala, weekly contract reset, day-4 layer", function()
		local ev = Config.Events
		t.ok(Events.isGala(3600 * 5 + 30, ev), "gala at top of hour")
		t.ok(not Events.isGala(3600 * 5 + 900, ev), "no gala at :15")
		t.eq(Events.galaIn(3600 * 5 + 900, ev), 2700)
		t.ok(Events.isGala(3600 * 5 + 900, ev, 3600 * 5 + 1000), "tester-forced gala")
		local w = Events.weekIndex(ev.WeekEpoch + 3 * ev.WeekSeconds + 5, ev)
		t.eq(w, 3)
		t.near(Events.weekLeft(ev.WeekEpoch + 5, ev), ev.WeekSeconds - 5, 0.001)
		t.ok(not Events.layerUnlocked(1000 + 3 * 86400, 1000, ev), "locked on day 3")
		t.ok(Events.layerUnlocked(1000 + 4 * 86400, 1000, ev), "unlocked on day 4")
		local seen = {}
		for week = 0, 30 do
			seen[Events.contract(week, Rng.hash).id] = true
		end
		local n = 0
		for _ in seen do
			n += 1
		end
		t.ok(n >= 4, "contracts rotate (" .. n .. " kinds in 31 weeks)")
	end)

	t.test("guaranteed first win: the first hacked intel reaches rank 2", function()
		local h = newHeist(3)
		local p = { xp = 0, rank = 1, renown = 0 }
		t.ok(Heist.begin(h, "a", "hack", 1, H, 1), "hack starts")
		local events = run(h, H.HackSeconds + 0.2)
		t.ok(has(events, "firstWin") ~= nil, "firstWin event")
		for _, e in events do
			if e.kind == "xp" and e.spy == "a" then
				Progression.addXp(p, e.value, Config.Progression)
			end
		end
		t.ok(p.rank >= 2, "rank " .. p.rank)
		t.ok(Heist.begin(h, "b", "hack", 1, H, 1) == false, "terminal on cooldown")
	end)

	t.test("vault opens by deadline; a down halves intel; countdown expiry resets the package", function()
		local h = newHeist(4)
		h.spies.a.intel = 4
		local ev = run(h, H.VaultDeadlineSeconds + 0.5)
		t.ok(h.vaultOpen and has(ev, "vaultOpen") ~= nil, "vault opened at deadline")
		Heist.down(h, "a", "b", H, R)
		t.eq(h.spies.a.intel, 2)
		t.eq(h.spies.b.intel, 2)
		t.ok(h.spies.a.downed, "a downed")
		run(h, H.RespawnSeconds + 0.2)
		t.ok(not h.spies.a.downed, "a respawned")
		t.ok(Heist.begin(h, "b", "crack", 0, H, 1), "b cracks")
		ev = run(h, H.CrackSeconds + 0.2)
		t.ok(h.spies.b.package and h.phase == "extract", "b carries the package")
		ev = run(h, H.ExtractCountdownSeconds + 0.5)
		t.ok(has(ev, "packageReset") ~= nil, "package returned on countdown expiry")
		t.ok(not h.spies.b.package and h.phase == "vault", "back to vault phase")
	end)

	t.test("extracting wins the round; only unbanked intel was ever at risk", function()
		local h = newHeist(5)
		h.spies.a.intel = 3
		run(h, H.VaultDeadlineSeconds + 0.5)
		t.ok(Heist.begin(h, "a", "crack", 0, H, 1), "a cracks")
		run(h, H.CrackSeconds + 0.2)
		t.ok(Heist.begin(h, "a", "extract", 0, H, 1), "a extracts")
		run(h, H.ExtractChannelSeconds + 0.2)
		t.eq(h.phase, "results")
		local pay = Heist.payout(h, R)
		local pa, pb
		for _, p in pay do
			if p.id == "a" then
				pa = p
			else
				pb = p
			end
		end
		t.ok(pa.won and not pb.won, "a's crew won")
		t.ok(pa.cred > pb.cred and pb.cred > 0, "loser still earns participation")
	end)

	t.test("rank unlocks cover gadgets, agents, outfits and never run out", function()
		t.eq(Progression.unlockAt(3, Config.Progression).id, "tripwire")
		t.eq(Progression.unlockAt(7, Config.Progression).id, "lark")
		local p = { xp = 0, rank = Config.Progression.MaxRank, renown = 0 }
		local _, stars = Progression.addXp(p, Config.Progression.RenownXp * 2 + 1, Config.Progression)
		t.eq(stars, 2)
		t.ok(Progression.nextUnlock(p, Config.Progression) ~= nil, "renown is the endless goal")
	end)
	t.test("unmasking: only a rival who was caught out, and half the pages change hands", function()
		local h = newHeist()
		h.spies.b.intel = 3
		assert(not Heist.canUnmask(h, "b", "a", false, false), "he has not been caught out")
		assert(not Heist.canUnmask(h, "b", "a", true, true), "he is still under protection")
		assert(not Heist.canUnmask(h, "a", "a", true, false), "not your own")
		assert(Heist.canUnmask(h, "b", "a", true, false))
		Heist.down(h, "b", "a", H, Config.Rewards)
		assert(h.spies.a.intel == 2 and h.spies.b.intel == 1)
		assert(not Heist.canUnmask(h, "b", "a", true, false), "only once")
	end)
end
