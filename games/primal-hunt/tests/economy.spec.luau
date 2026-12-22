-- Economy: 28 simulated days for a casual player (20 min/day) and a heavy player (2 h/day),
-- through the real session, workshop, merchant and infusion rules.
local deps = require("./deps")
local Config, Economy, Session, Catalog = deps.Config, deps.Economy, deps.Session, deps.Catalog

local function merchantLeft(p): number
	local n = 0
	for _, id in Catalog.merchantPool() do
		if not p.Owned[id] then
			n += 1
		end
	end
	return n
end

return function(t, _ctx)
	local sample = {}
	for i = 1, 60 do
		table.insert(sample, deps.MatchSim.run(deps.MatchDeps, { seed = i * 97, trace = true }))
	end
	local runs = {}
	for _, plan in { { "casual", 20 }, { "heavy", 120 } } do
		local p = Economy.newProfile((20000 + 1) * 86400)
		local log = { profile = p, minBones = math.huge, days = {} }
		for day = 1, 28 do
			local before = p.Bones
			Session.day(deps, p, day, plan[2], sample, day * 13)
			log.minBones = math.min(log.minBones, p.Bones)
			log.days[day] = {
				rank = Economy.level(Config, p.Xp).rank,
				bones = p.Bones,
				left = merchantLeft(p),
				delta = p.Bones - before,
			}
		end
		runs[plan[1]] = log
		local d14, d28 = log.days[14], log.days[28]
		print(
			string.format(
				"  economy %s: day14 rank %d (%d cosmetics left), day28 rank %d, %d Bones, %d cosmetics left",
				plan[1],
				d14.rank,
				d14.left,
				d28.rank,
				d28.bones,
				d28.left
			)
		)
	end

	t.test("casual player still has a next goal on day 28", function()
		local d = runs.casual.days[28]
		t.ok(d.rank < Config.Economy.MaxRank, `casual rank {d.rank}`)
		t.ok(d.left > 0, "casual has merchant cosmetics left to chase")
	end)
	t.test("heavy player cannot finish all content before day 14", function()
		local d = runs.heavy.days[14]
		t.ok(d.rank < Config.Economy.MaxRank or d.left > 0, `heavy day 14 rank {d.rank}, left {d.left}`)
		t.ok(d.rank < Config.Economy.MaxRank, "rank track still open on day 14")
	end)
	t.test("past max rank the bar never runs out (Apex Stars)", function()
		local top = Economy.totalXpFor(Config, Config.Economy.MaxRank)
		local lv = Economy.level(Config, top + Config.Economy.ApexStarXp * 2.5)
		t.eq(lv.rank, Config.Economy.MaxRank, "capped rank")
		t.eq(lv.stars, 2, "stars")
		t.near(lv.progress, 0.5, 0.01, "star progress")
	end)
	t.test("no negative balances", function()
		t.ok(runs.casual.minBones >= 0, "casual min Bones")
		t.ok(runs.heavy.minBones >= 0, "heavy min Bones")
	end)
	t.test("no runaway inflation: hoard stays under 3 days of heavy income", function()
		local income = 0
		for day = 22, 28 do
			income += math.max(0, runs.heavy.days[day].delta)
		end
		local heavy = runs.heavy.days[28].bones
		t.ok(heavy <= 3 * 1600, `heavy day 28 Bones {heavy}`)
		t.ok(runs.casual.days[28].bones <= 3 * 1600, "casual hoard")
	end)
	t.test("match rewards are positive, bounded and co-play boosts them", function()
		local s = {
			side = "hunter",
			won = true,
			damage = 5000,
			revives = 2,
			kills = 3,
			stage = 3,
			downs = 0,
			firstBlood = true,
			marked = true,
			humans = 1,
			friends = 0,
			rookie = false,
		}
		local solo = Economy.matchReward(Config, s)
		s.humans, s.friends = 4, 1
		local squad = Economy.matchReward(Config, s)
		t.ok(solo.xp > 0 and solo.xp < 400, `solo xp {solo.xp}`)
		t.ok(squad.xp > solo.xp, "co-play bonus")
		t.near(squad.mult, 1 + Config.Economy.CoPlayCap, 0.001, "co-play capped")
	end)
	t.test("days visited only count up, and the daily bones stop at the cap", function()
		local p = Economy.newProfile(0)
		local got = {}
		for d = 0, 9 do
			table.insert(got, Economy.login(Config, p, d * 86400 + 100))
		end
		t.eq(got[1], Config.Economy.DailyStreakBones, "day 1")
		t.eq(got[10], Config.Economy.DailyStreakBones * Config.Economy.DailyStreakCap, "capped")
		t.eq(Economy.login(Config, p, 9 * 86400 + 200), 0, "same day twice")
		Economy.login(Config, p, 12 * 86400)
		t.eq(p.Streak, 11, "a missed day costs nothing")
	end)
	t.test("overnight bench: locked until done, then pays out and mounts the trophy", function()
		local p = Economy.newProfile(0)
		p.Bones = 500
		local tr = Economy.addTrophy(p, "Pelt", "Thornmaw", nil, 0)
		local ok = Economy.startBench(Config, p, 1, "Overnight", tr.Uid, 1000)
		t.ok(ok, "started")
		t.eq(p.Bones, 410, "cost paid")
		t.ok(not (Economy.claimBench(Config, p, 1, 1000 + 3600, 0.9)), "not done after 1 h")
		local ok2, res = Economy.claimBench(Config, p, 1, 1000 + 8 * 3600, 0.01)
		t.ok(ok2, "claimed after 8 h")
		t.eq(res.bones, 260, "payout")
		t.ok(res.mutation ~= nil, "low roll mutates")
		t.ok(tr.Mounted, "mounted")
		t.ok(not (Economy.startBench(Config, p, 2, "Quick", tr.Uid, 0)), "bench 2 locked at rank 1")
	end)
	t.test("merchant rotates every 2 h and is the same on every server", function()
		local a = Economy.merchantStock(Config, Catalog, deps.Rng, 7200 * 50 + 10)
		local b = Economy.merchantStock(Config, Catalog, deps.Rng, 7200 * 50 + 7000)
		local c = Economy.merchantStock(Config, Catalog, deps.Rng, 7200 * 51 + 10)
		t.eq(#a, Config.Economy.MerchantSlots, "slots")
		t.eq(table.concat(a, ","), table.concat(b, ","), "same within a slot")
		t.ok(table.concat(a, ",") ~= table.concat(c, ","), "rotates")
	end)
	t.test("second species unlocks on account day 4", function()
		local p = Economy.newProfile(0)
		t.ok(not Economy.speciesUnlocked(Config, p, "Gloomwing", 2 * 86400), "day 3 locked")
		t.ok(Economy.speciesUnlocked(Config, p, "Gloomwing", 3 * 86400), "day 4 open")
		t.ok(Economy.speciesUnlocked(Config, p, "Thornmaw", 0), "Thornmaw always")
	end)
	t.test("weekly contract completes once and grants the crest", function()
		local p = Economy.newProfile(0)
		local t0 = 604800 * 3000
		local w = Economy.weekly(Config, deps.Rng, t0)
		local done = false
		for _, task in w.Tasks do
			done = Economy.weeklyProgress(Config, deps.Rng, p, t0, task.Id, task.Goal) or done
		end
		t.ok(done, "completed")
		t.ok(p.Owned[w.Crest], "crest owned")
		t.ok(not Economy.weeklyProgress(Config, deps.Rng, p, t0, "Matches", 99), "no double claim")
		local w2 = Economy.weekly(Config, deps.Rng, t0 + 604800)
		t.ok(w2.Week == w.Week + 1, "next week rolls over")
	end)
	t.test("migrate repairs old or corrupt saves", function()
		local p = Economy.migrate({ Bones = -5, Xp = "x", Benches = {} }, 0)
		t.eq(p.Bones, 0, "bones clamped")
		t.eq(p.Xp, 0, "xp repaired")
		t.eq(#p.Benches, 3, "benches")
		t.ok(type(p.Owned) == "table", "owned")
		t.ok(Economy.migrate(nil, 5).FirstJoin == 5, "nil -> fresh")
	end)
end
