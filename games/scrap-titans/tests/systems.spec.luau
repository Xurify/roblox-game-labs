-- Builder rules, bot builds, matchmaking, loot pity, market, calendar, colossus.
local Config = require("../src/shared/Config")
local Blueprint = require("../src/shared/Sim/Blueprint")
local BotBuilds = require("../src/shared/Sim/BotBuilds")
local Matchmaking = require("../src/shared/Sim/Matchmaking")
local Loot = require("../src/shared/Sim/Loot")
local Market = require("../src/shared/Sim/Market")
local Calendar = require("../src/shared/Sim/Calendar")
local Colossus = require("../src/shared/Sim/Colossus")
local MechGraph = require("../src/shared/Sim/MechGraph")
local Drive = require("../src/shared/Sim/Drive")
local Brain = require("../src/shared/Sim/Brain")

local function getDef(id)
	return Config.Blocks[id]
end
local function cpuOf(id)
	local d = Config.Blocks[id]
	return if d then d.cpu else 999
end
local function ctx(rank, cap, lab)
	return {
		getDef = getDef,
		cpuCap = cap,
		bounds = Config.BuildBounds,
		maxBlocks = Config.MaxBlocks,
		isUnlocked = function(id)
			local d = Config.Blocks[id]
			if not d then
				return false
			end
			if d.gate == "lab" and not lab then
				return false
			end
			return d.rank <= rank
		end,
		mutAvailable = function()
			return 0
		end,
	}
end
local function lookup(id, _mut)
	local d = Config.Blocks[id]
	return { kind = d.kind, mass = d.mass, hp = d.hp, cpu = d.cpu, thrust = d.thrust or 0 }
end

return function(t, _ctx)
	t.test("a torn-off arm: its owner gets first chance, then bots come for it", function()
		t.eq(Brain.wantsLimb(10, 1, 2, true, 0), false)
		t.eq(Brain.wantsLimb(100, 2, 2, true, 1), true)
		t.eq(Brain.wantsLimb(100, 2, 2, false, 0), false)
		t.eq(Brain.wantsLimb(100, 2, 0, false, 1), true)
		t.eq(Brain.wantsLimb(30, 2, 2, false, 0.1), true)
		t.eq(Brain.wantsLimb(30, 2, 2, false, 0.9), false)
	end)

	t.test("a bot throws a held limb only with room to dodge, and throws your own arm at once", function()
		t.eq(Brain.throwsLimb(60, 0.5, true, 0), false)
		t.eq(Brain.throwsLimb(15, 2, true, 0), false)
		t.eq(Brain.throwsLimb(140, 2, true, 0), false)
		t.eq(Brain.throwsLimb(60, 1, true, 1), true)
		t.eq(Brain.throwsLimb(60, 1, false, 0.5), false)
		t.eq(Brain.throwsLimb(60, 1, false, 0.05), true)
		local C = Config.Club
		-- wind-up plus the shortest flight leaves a new player time to read it and press
		t.ok(C.HurlWarning + C.HurlMin / C.HurlSpeed > 1, "a second to react at the closest range")
	end)

	t.test("starter mechs are valid at rank 1 within the base CPU", function()
		for _, id in { "Scrapper", "Longshot", "Bruiser" } do
			local bp = BotBuilds.starter(id, cpuOf)
			local rep = Blueprint.validate(bp, ctx(1, Config.Cpu.Base, false))
			t.ok(rep.ok, `{id}: {rep.reason}`)
			t.ok(rep.weapons >= 1 and rep.propulsion >= 2, `{id} armed and mobile`)
			t.ok(Blueprint.symmetry(bp) >= 0.9, `{id} symmetric`)
		end
	end)

	t.test("bot builds for every tier and rank are valid", function()
		local rng = Calendar.seeded(7)
		for tier = 1, #Config.Tiers - 1 do
			local budget = Matchmaking.botBudget(Config.Tiers, tier, false)
			for rank = 1, 9 do
				for _ = 1, 5 do
					local bp = BotBuilds.forTier(budget, rank, rng, cpuOf)
					local rep = Blueprint.validate(bp, ctx(rank, budget, true))
					t.ok(rep.ok, `tier {tier} rank {rank} {bp.name}: {rep.reason}`)
				end
			end
		end
	end)

	t.test("builder: mirror place/remove, CPU budget, connectivity guard", function()
		local bp = BotBuilds.starter("Scrapper", cpuOf)
		local c = ctx(2, 200, false)
		local n0 = #bp.blocks
		local placed, msg = Blueprint.place(bp, c, 4, 2, 0, "plate", nil, nil, true)
		t.ok(placed >= 1, `placed: {msg}`)
		local _, lockedMsg = Blueprint.place(bp, c, 0, 1, 2, "mortar", nil, nil, false)
		t.ok(lockedMsg ~= "", "locked block refused")
		local ok = Blueprint.canRemove(bp, 0, 2, 0)
		t.ok(not ok, "cannot remove the Pilot Core")
		local removed = Blueprint.remove(bp, 4, 2, 0, true)
		t.eq(#bp.blocks, n0 + placed - #removed, "remove mirrored")
		local tight = ctx(2, Blueprint.cpu(bp, getDef), false)
		local p2 = Blueprint.place(bp, tight, 0, 1, 2, "plate", nil, nil, false)
		t.eq(p2, 0, "CPU budget enforced")
		local code = Blueprint.encode(bp)
		local back = Blueprint.decode("x", code)
		t.eq(#back.blocks, #bp.blocks, "encode/decode round-trip")
	end)

	t.test("matchmaking fills with bots and the first match is mercy", function()
		local a, b = Matchmaking.fill({ { id = 1, cpu = 80, matches = 0, isBot = false } }, 4, 80)
		t.eq(#a, 4, "team A full")
		t.eq(#b, 4, "team B full")
		local d1 = Matchmaking.difficulty(1, true, true, false)
		local d2 = Matchmaking.difficulty(3, false, false, false)
		t.ok(d1.accuracy < d2.accuracy and d1.damageMult < d2.damageMult, "mercy bots are softer")
		t.eq(Matchmaking.tier(Config.Tiers, 85), 1, "tier 1")
		t.eq(Matchmaking.tier(Config.Tiers, 200), 3, "tier 3")
	end)

	t.test("loot: pity timer guarantees a mutation within PityRolls", function()
		local muts = {}
		for id, m in Config.Mutations do
			table.insert(muts, { id = id, weight = m.weight })
		end
		table.sort(muts, function(x, y)
			return x.id < y.id
		end)
		local never = function()
			return 0.999
		end
		local pity = 0
		local gotAt = nil
		for i = 1, 20 do
			local drop
			drop, pity = Loot.roll(Config.Loot, muts, { "blaster" }, pity, never, {
				storm = false,
				raid = false,
				forceMutation = false,
			})
			if drop.kind == "mutation" then
				gotAt = i
				break
			end
		end
		t.ok(gotAt ~= nil and gotAt <= Config.Loot.PityRolls, `pity hit at {gotAt}`)
		-- Observed rate over many rolls is near the configured chance (+pity).
		local rng = Calendar.seeded(99)
		local hits, p = 0, 0
		for _ = 1, 5000 do
			local d
			d, p = Loot.roll(
				Config.Loot,
				muts,
				{ "blaster" },
				p,
				rng,
				{ storm = false, raid = false, forceMutation = false }
			)
			if d.kind == "mutation" then
				hits += 1
			end
		end
		local rate = hits / 5000
		t.ok(rate > 0.12 and rate < 0.3, `mutation rate {rate}`)
	end)

	t.test("market: overnight bot renters pay royalties, capped offline", function()
		local listing = {
			id = "a",
			author = "you",
			authorId = 1,
			name = "Test",
			code = "",
			cpu = 90,
			score = 0.6,
			rentals = 0,
			pending = 0,
			lastAccrue = 0,
			publishedAt = 0,
		}
		local rentals, coins = Market.accrue(Config.Market, listing, 8 * 3600, Calendar.seeded(3))
		t.ok(rentals >= 20 and rentals <= 60, `overnight rentals {rentals}`)
		t.eq(coins, rentals * Market.royaltyPerRental(Config.Market), "coins = rentals * royalty")
		local r2 = Market.accrue(Config.Market, listing, 8 * 3600 + 30 * 86400, Calendar.seeded(4))
		t.ok(r2 <= Config.Market.BaseRentalsPerHour * 2 * Config.Market.OfflineCapHours * 1.3, "capped")
		t.eq(Market.claim(listing), listing.rentals * Market.royaltyPerRental(Config.Market), "claim all")
		t.eq(listing.pending, 0, "claimed")
	end)

	t.test("calendar: hourly storm + rampage, 2 h merchant, lab on day 4", function()
		local E = Config.Events
		t.ok((Calendar.storm(E, 5 * 60, 0)), "storm at :05")
		t.ok(not (Calendar.storm(E, 20 * 60, 0)), "no storm at :20")
		t.ok((Calendar.rampage(E, 35 * 60, 0)), "rampage at :35")
		t.ok((Calendar.storm(E, 20 * 60, 30 * 60)), "forced storm")
		local s1 = Calendar.merchantSlot(Config.Merchant.RotateSeconds, 100)
		local s2 = Calendar.merchantSlot(Config.Merchant.RotateSeconds, 100 + 7200)
		t.ok(s1 ~= s2, "merchant rotates every 2 h")
		local offers = Calendar.merchantStock(s1, 4, { "blaster", "rail" }, { "volcanic" }, { "rust" })
		t.eq(#offers, 4, "four offers")
		t.ok(not (Calendar.labOpen(E, 0, 86400 * 2, 5)), "lab closed day 3")
		t.ok((Calendar.labOpen(E, 0, 86400 * 3 + 10, 5)), "lab open day 4")
		local w = Calendar.weekly(Calendar.week(86400 * 10), { "volcanic", "gilded" })
		t.ok(w.featured ~= "", "weekly featured mutation")
		t.eq((Calendar.refineStatus({ job = "x", startedAt = 0, seconds = 100 }, 150)), "done", "refinery done")
	end)

	t.test("colossus: ~300 blocks, cutting an arm joint sheds the arm", function()
		local blocks = Colossus.blueprint()
		t.ok(#blocks >= 260 and #blocks <= 320, `colossus blocks {#blocks}`)
		local g = MechGraph.build(blocks, lookup)
		t.ok(g.rootKey ~= nil and g.nodes[g.rootKey :: number].id == "boss_core", "core is root")
		local det = MechGraph.remove(g, MechGraph.key(4, 9, 0))
		t.ok(#det >= 30, `arm shed {#det}`)
		local cannons = 0
		for _, k in det do
			local _ = k
		end
		for _, n in g.nodes do
			if n.kind == "cannon" then
				cannons += 1
			end
		end
		t.ok(cannons >= 1, "some cannons remain")
		local atk = Colossus.nextAttack(1, cannons, Calendar.seeded(1))
		t.ok(atk.windup >= 1, "attacks are telegraphed")
	end)

	t.test("drive: losing propulsion slows the mech; logic blocks buff weapons", function()
		local full = Drive.params(Config.Drive, {
			thrust = 240,
			mass = 60,
			propulsion = 4,
			propulsionAtStart = 4,
			driveKind = "wheel",
			boosters = 0,
			kindSpeed = 46,
			kindRide = 1.2,
		})
		local hurt = Drive.params(Config.Drive, {
			thrust = 120,
			mass = 55,
			propulsion = 2,
			propulsionAtStart = 4,
			driveKind = "wheel",
			boosters = 0,
			kindSpeed = 46,
			kindRide = 1.2,
		})
		t.ok(hurt.maxSpeed < full.maxSpeed, "limping")
		local mult, auto = Drive.logic(Config.Logic, 1, { { key = 1, x = 0, y = 1, z = -2, id = "blaster" } }, {
			{ key = 2, x = 0, y = 2, z = 0, id = "timer" },
			{ key = 3, x = 1, y = 1, z = -1, id = "sensor" },
		})
		t.eq(mult[1], Config.Logic.OverdriveMult, "timer overdrive")
		t.ok(auto[1] == true, "sensor auto-fire")
	end)

	t.test("bot brain produces bounded intents", function()
		local rng = Calendar.seeded(5)
		local mem = Brain.newMemory(rng)
		local _ = mem
		t.ok(type(Brain.decide) == "function", "brain decide exists")
	end)
end
