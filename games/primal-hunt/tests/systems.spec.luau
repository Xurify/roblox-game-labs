-- Mutations, trading and the world clock.
local deps = require("./deps")
local Config, Economy, Mutation, Trade, WorldClock =
	deps.Config, deps.Economy, deps.Mutation, deps.Trade, deps.WorldClock

local function rich(rank: number)
	local p = Economy.newProfile(0)
	p.Xp = Economy.totalXpFor(Config, rank)
	return p
end

return function(t, _ctx)
	t.test("mutation pity guarantees one within PityRolls", function()
		local never = function()
			return 0.999
		end
		local pity, hit = 0, nil
		for i = 1, Config.Mutations.PityRolls do
			local r = Mutation.roll(Config, never, pity, false, nil)
			pity = r.pity
			if r.mutation then
				hit = i
				t.ok(r.pityHit, "flagged as pity")
				break
			end
		end
		t.eq(hit, Config.Mutations.PityRolls, "pity roll")
		t.eq(pity, 0, "pity reset")
	end)
	t.test("mutation rate ~3.5%, tripled under the Blood Moon, weights respected", function()
		local rng = deps.Rng.new(5)
		local n, base, moon = 20000, 0, 0
		local counts: { [string]: number } = {}
		for _ = 1, n do
			local r = Mutation.roll(Config, rng.next, 0, false, nil)
			if r.mutation then
				base += 1
			end
			if Mutation.roll(Config, rng.next, 0, true, nil).mutation then
				moon += 1
			end
			local id = Mutation.pick(Config, rng.next(), nil)
			counts[id] = (counts[id] or 0) + 1
		end
		t.near(base / n, 0.035, 0.006, "base rate")
		t.near(moon / n, 0.105, 0.012, "blood moon rate")
		t.ok(counts.Volcanic > counts.Prismatic * 3, "Prismatic is rarest")
	end)
	t.test("trade swaps cosmetics and trophies atomically", function()
		local a, b = rich(5), rich(6)
		a.Owned["HunterPaint:Ember"] = true
		a.Equipped.HunterPaint = "HunterPaint:Ember"
		local tr = Economy.addTrophy(b, "Pelt", "Gloomwing", "Volcanic", 50)
		local ok, err = Trade.execute(
			deps,
			a,
			b,
			{ items = { "HunterPaint:Ember" }, trophies = {} },
			{ items = {}, trophies = { tr.Uid } },
			99
		)
		t.ok(ok, tostring(err))
		t.ok(b.Owned["HunterPaint:Ember"] and not a.Owned["HunterPaint:Ember"], "item moved")
		t.eq(a.Equipped.HunterPaint, nil, "unequipped")
		t.eq(#a.Trophies, 1, "trophy arrived")
		t.eq(a.Trophies[1].Mutation, "Volcanic", "mutation kept")
		t.eq(#b.Trophies, 0, "trophy left")
	end)
	t.test("trade refuses: low rank, not owned, untradeable, bench-locked, too many", function()
		local low, a, b = rich(1), rich(5), rich(5)
		t.ok(not Trade.execute(deps, low, b, { items = {}, trophies = {} }, { items = {}, trophies = {} }, 0), "empty")
		low.Owned["JetTrail:Frost"] = true
		t.ok(not Trade.validate(deps, low, { items = { "JetTrail:Frost" }, trophies = {} }), "rank gate")
		t.ok(not Trade.validate(deps, a, { items = { "JetTrail:Frost" }, trophies = {} }), "not owned")
		a.Owned["Title:1"] = true
		t.ok(not Trade.validate(deps, a, { items = { "Title:1" }, trophies = {} }), "titles untradeable")
		a.Bones = 100
		local tr = Economy.addTrophy(a, "Tooth", "Thornmaw", nil, 0)
		Economy.startBench(Config, a, 1, "Quick", tr.Uid, 0)
		t.ok(not Trade.validate(deps, a, { items = {}, trophies = { tr.Uid } }), "bench lock")
		local many = {}
		for i = 1, 7 do
			local id = deps.Catalog.merchantPool()[i + 10]
			a.Owned[id] = true
			table.insert(many, id)
		end
		t.ok(not Trade.validate(deps, a, { items = many, trophies = {} }), "max items")
		-- a failed half leaves both sides untouched
		local before = a.Owned["JetTrail:Frost"]
		b.Owned["JetTrail:Frost"] = true
		t.ok(
			not Trade.execute(
				deps,
				a,
				b,
				{ items = { many[1] }, trophies = {} },
				{ items = { "JetTrail:Frost", "Title:1" }, trophies = {} },
				0
			),
			"bad half"
		)
		t.ok(a.Owned[many[1]] and a.Owned["JetTrail:Frost"] == before, "untouched")
	end)
	t.test("world clock: Blood Moon at :00 for 7 min, Stampede at :30 for 3 min", function()
		local h = 3600 * 100000
		t.ok(WorldClock.event(Config, "BloodMoon", h + 60).active, "blood moon on at :01")
		t.ok(not WorldClock.event(Config, "BloodMoon", h + 8 * 60).active, "off at :08")
		t.ok(WorldClock.event(Config, "Stampede", h + 31 * 60).active, "stampede on at :31")
		local id, inS = WorldClock.next(Config, h + 10 * 60)
		t.eq(id, "Stampede", "next event")
		t.eq(inS, 20 * 60, "starts in 20 min")
		local forced = WorldClock.active(Config, h + 10 * 60, { BloodMoon = h + 10 * 60 + 30 })
		t.eq(forced.BloodMoon, 30, "tester-forced event")
	end)
end
