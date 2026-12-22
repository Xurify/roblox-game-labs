--!strict
-- Player progression, unlocks, CPU upgrades, salvage rolls, refinery, merchant,
-- community blueprint marketplace, weekly challenges, shop stubs and sync snapshots.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Blueprint = require(ReplicatedStorage.Shared.Sim.Blueprint)
local BotBuilds = require(ReplicatedStorage.Shared.Sim.BotBuilds)
local Calendar = require(ReplicatedStorage.Shared.Sim.Calendar)
local Economy = require(ReplicatedStorage.Shared.Sim.Economy)
local Loot = require(ReplicatedStorage.Shared.Sim.Loot)
local Market = require(ReplicatedStorage.Shared.Sim.Market)
local Matchmaking = require(ReplicatedStorage.Shared.Sim.Matchmaking)
local MechGraph = require(ReplicatedStorage.Shared.Sim.MechGraph)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)

local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Events = require(script.Parent.Events)
local Net = require(script.Parent.Net)
local Session = require(script.Parent.Session)

local Progression = {}

local rngObj = Random.new()
local function rng(): number
	return rngObj:NextNumber()
end

local catalog: { Market.Listing } = {}

local function getDefForBlueprint(id: string): Blueprint.Def?
	local d = Defs.get(id)
	if d == nil then
		return nil
	end
	return {
		kind = d.kind,
		cpu = d.cpu,
		mass = d.mass,
		hp = d.hp,
		thrust = d.thrust,
		rank = d.rank,
		gate = d.gate,
	}
end

function Progression.rank(prof: Profile.Profile): (number, number, number)
	return Economy.rankFromXp(Config.Progression, prof.xp)
end

local function goalOf(prof: Profile.Profile): Economy.Goal
	local id = Economy.masteryPaint(Config.MasteryPaints, prof.mastery + 1)
	local d = if id then Defs.paint(id) else nil
	return Economy.nextGoal(Config.Progression, Config.Unlocks, prof.xp, if d then d.label else nil)
end

function Progression.cpuCap(prof: Profile.Profile): number
	return Economy.cpuCap(Config.Cpu, prof.cpuLevel)
end

function Progression.isBlockUnlocked(prof: Profile.Profile, blockId: string, now: number): (boolean, string)
	local d = Defs.get(blockId)
	if d == nil then
		return false, "Unknown block"
	end
	local rank = Progression.rank(prof)
	if d.gate == "lab" then
		local open, reason = Calendar.labOpen(Config.Events, prof.firstJoin, now, rank)
		if not open then
			return false, reason
		end
	end
	if d.rank > rank then
		return false, `Unlock at Rank {d.rank}`
	end
	return true, "ok"
end

function Progression.unlockedBlockPool(prof: Profile.Profile, now: number): { string }
	local pool: { string } = {}
	for _, id in Config.BuildOrder do
		if Progression.isBlockUnlocked(prof, id, now) then
			table.insert(pool, id)
		end
	end
	if #pool == 0 then
		table.insert(pool, "blaster")
	end
	return pool
end

function Progression.blueprintCtx(prof: Profile.Profile, now: number, currentBp: Blueprint.Blueprint?): Blueprint.Ctx
	local usedMut: { [string]: number } = {}
	if currentBp then
		for _, b in currentBp.blocks do
			if b.mut then
				local k = Defs.mutKey(b.id, b.mut)
				usedMut[k] = (usedMut[k] or 0) + 1
			end
		end
	end
	return {
		getDef = getDefForBlueprint,
		cpuCap = Progression.cpuCap(prof),
		bounds = Config.BuildBounds,
		maxBlocks = Config.MaxBlocks,
		isUnlocked = function(id: string): boolean
			local ok = Progression.isBlockUnlocked(prof, id, now)
			return ok
		end,
		mutAvailable = function(id: string, mut: string): number
			local k = Defs.mutKey(id, mut)
			local owned = prof.inv[k] or 0
			local used = usedMut[k] or 0
			return math.max(0, owned - used)
		end,
	}
end

function Progression.initCatalog(now: number)
	table.clear(catalog)
	local seeds = {
		{ name = "Scrapper Mk-II", budget = 84, rank = 1, author = "RivetQueen42", rentals = 118 },
		{ name = "Rail Vulture", budget = 88, rank = 1, author = "BoltFox19", rentals = 94 },
		{ name = "Plated Bruiser", budget = 135, rank = 2, author = "WeldBrute07", rentals = 162 },
		{ name = "Ion Skirmisher", budget = 148, rank = 3, author = "FluxNova88", rentals = 211 },
		{ name = "Crawler Sniper", budget = 210, rank = 4, author = "PistonMako31", rentals = 145 },
		{ name = "Shellback Siege", budget = 260, rank = 5, author = "AnvilPike64", rentals = 179 },
		{ name = "Hover Wasp", budget = 290, rank = 8, author = "StaticWren55", rentals = 248 },
		{ name = "Strider Prime", budget = 320, rank = 8, author = "TorqueVex90", rentals = 192 },
	}
	local seedRng = Calendar.seeded(2026)
	for i, s in seeds do
		local bp = BotBuilds.forTier(s.budget, s.rank, seedRng, Defs.cpuOf)
		bp.name = s.name
		local graph = MechGraph.build(bp.blocks, Defs.node)
		local sym = Blueprint.symmetry(bp)
		local sc = Market.score(#graph.stats.weapons, graph.stats.propulsion, sym, graph.stats.count)
		table.insert(catalog, {
			id = "bot_" .. tostring(i),
			author = s.author,
			authorId = 0,
			name = s.name,
			code = Blueprint.encode(bp),
			cpu = graph.stats.cpu,
			score = sc,
			rentals = s.rentals,
			pending = 0,
			lastAccrue = now,
			publishedAt = now - i * 3600,
		})
	end
end

function Progression.topListingLine(): string
	local best: Market.Listing? = nil
	for _, item in catalog do
		if best == nil or item.rentals > best.rentals then
			best = item
		end
	end
	if best then
		return `{best.name} by {best.author} ({best.rentals} rentals)`
	end
	return "No blueprints yet"
end

local function upsertCatalog(listing: Market.Listing)
	for i, existing in catalog do
		if existing.id == listing.id then
			catalog[i] = listing
			return
		end
	end
	table.insert(catalog, 1, listing)
end

function Progression.merchantStock(now: number): ({ Calendar.Offer }, number)
	local slot, left = Calendar.merchantSlot(Config.Merchant.RotateSeconds, now)
	local paints = { "rust", "olive", "navy", "hazard", "magma", "arctic" }
	local blocks = { "blaster", "rail", "mortar", "arc", "plate", "wheel", "tread", "booster" }
	return Calendar.merchantStock(slot, Config.Merchant.Offers, blocks, Defs.mutIds(), paints), left
end

local function ensureWeekly(prof: Profile.Profile, now: number)
	local w = Calendar.week(now)
	if prof.weekly.week ~= w then
		prof.weekly = { week = w, wins = 0, claimed = false }
	end
end

function Progression.accruePlayer(player: Player, now: number): (number, number)
	local prof = Data.get(player)
	if prof == nil or prof.listing == nil then
		return 0, 0
	end
	local rentals, coins = Market.accrue(Config.Market, prof.listing, now, rng)
	if rentals > 0 then
		upsertCatalog(prof.listing)
		Data.markDirty(player)
	end
	return rentals, coins
end

function Progression.profilePayload(player: Player, now: number): { [string]: any }?
	local prof = Data.get(player)
	if prof == nil then
		return nil
	end
	ensureWeekly(prof, now)
	local rank, into, need = Progression.rank(prof)
	local cpuCap = Progression.cpuCap(prof)
	local cpuNextCost = Economy.cpuUpgradeCost(Config.Cpu, prof.cpuLevel)
	local goal = goalOf(prof)
	local labOpen, labReason = Calendar.labOpen(Config.Events, prof.firstJoin, now, rank)
	local dayNum = Calendar.dayNumber(prof.firstJoin, now)
	local st = Session.get(player)

	local bp = Session.activeBlueprint(player)
	local activeCpu = Blueprint.cpu(bp, getDefForBlueprint)
	local activeTier = Matchmaking.tier(Config.Tiers, activeCpu)

	local slots: { { index: number, name: string, cpu: number, blocks: number, code: string } } = {}
	for i = 1, prof.slots do
		local code = prof.blueprints[i]
		local name = prof.names[i] or ("Bay " .. tostring(i))
		local cpu = 0
		local count = 0
		if code and code ~= "" then
			local decoded = Blueprint.decode(name, code)
			cpu = Blueprint.cpu(decoded, getDefForBlueprint)
			count = #decoded.blocks
		end
		table.insert(slots, { index = i, name = name, cpu = cpu, blocks = count, code = code or "" })
	end

	local unlocked: { [string]: { ok: boolean, reason: string } } = {}
	for _, id in Config.BuildOrder do
		local ok, reason = Progression.isBlockUnlocked(prof, id, now)
		unlocked[id] = { ok = ok, reason = reason }
	end

	local refineStatus, refineLeft = Calendar.refineStatus(prof.refine, now)
	local offers, merchantLeft = Progression.merchantStock(now)

	local marketView: {
		{
			id: string,
			author: string,
			authorId: number,
			name: string,
			cpu: number,
			score: number,
			rentals: number,
			isMine: boolean,
			code: string,
		}
	} =
		{}
	for _, item in catalog do
		table.insert(marketView, {
			id = item.id,
			author = item.author,
			authorId = item.authorId,
			name = item.name,
			cpu = item.cpu,
			score = math.floor(item.score * 100 + 0.5),
			rentals = item.rentals,
			isMine = item.authorId == player.UserId,
			code = item.code,
		})
	end

	return {
		scrap = prof.scrap,
		coins = prof.coins,
		xp = prof.xp,
		rank = rank,
		xpInto = into,
		xpNeed = need,
		cpuLevel = prof.cpuLevel,
		cpuCap = cpuCap,
		cpuNextCost = cpuNextCost,
		activeCpu = activeCpu,
		activeTier = activeTier,
		matches = prof.matches,
		wins = prof.wins,
		kills = prof.kills,
		raids = prof.raids,
		rookie = Matchmaking.isRookie(prof.matches, Config.Match.RookieMatches),
		starter = prof.starter,
		day = dayNum,
		labOpen = labOpen,
		labReason = labReason,
		goal = goal,
		active = prof.active,
		slots = slots,
		maxSlots = prof.slots,
		useRental = if st then st.useRental else false,
		rental = prof.rental,
		listing = prof.listing,
		inv = prof.inv,
		paints = prof.paints,
		pity = prof.pity,
		pityMax = Config.Loot.PityRolls,
		refine = prof.refine,
		refineStatus = refineStatus,
		refineLeft = math.ceil(refineLeft),
		weekly = prof.weekly,
		weeklyGoal = Config.Events.WeeklyWinGoal,
		weeklyReward = Config.Events.WeeklyReward,
		bought = prof.bought,
		owned = prof.owned,
		unlocked = unlocked,
		merchant = {
			offers = offers,
			left = math.ceil(merchantLeft),
		},
		market = marketView,
		world = Events.snapshot(now),
	}
end

function Progression.sync(player: Player, now: number?)
	local payload = Progression.profilePayload(player, now or Clock.now())
	if payload then
		Net.sync(player, "profile", payload)
	end
end

function Progression.syncAll(now: number?)
	local t = now or Clock.now()
	for _, p in Players:GetPlayers() do
		Progression.sync(p, t)
	end
end

-- Set by Story: plays the fight a returning player missed.
Progression.homecoming = nil :: ((player: Player, now: number) -> { [string]: any }?)?

-- The market machine closest in cost to yours: a fair opponent.
function Progression.matchFor(cpu: number): Market.Listing?
	local best: Market.Listing? = nil
	for _, item in catalog do
		if item.authorId == 0 and (best == nil or math.abs(item.cpu - cpu) < math.abs(best.cpu - cpu)) then
			best = item
		end
	end
	return best
end

function Progression.onJoin(player: Player, now: number): (Profile.Profile, boolean)
	local prof, fresh = Data.load(player, now)
	local away = Profile.awaySeconds(prof, now)
	ensureWeekly(prof, now)
	-- Paints earned before they were really handed out.
	for n = 1, prof.mastery do
		local id = Economy.masteryPaint(Config.MasteryPaints, n)
		if id then
			prof.paints[id] = true
		end
	end
	local rentals, coins = 0, 0
	if prof.listing then
		rentals, coins = Market.accrue(Config.Market, prof.listing, now, rng)
		upsertCatalog(prof.listing)
	end
	local refineStatus = Calendar.refineStatus(prof.refine, now)
	prof.lastSeen = now
	Data.markDirty(player)

	if not fresh and (away >= 1800 or rentals > 0 or refineStatus == "done") then
		local fight = if away >= 1800
				and prof.matches > 0
				and Progression.homecoming
			then Progression.homecoming(player, now)
			else nil
		Net.sync(player, "welcome", {
			fight = fight,
			doubleWin = prof.lastWinDay ~= Profile.dayIndex(now),
			away = math.floor(away),
			rentals = rentals,
			royaltyCoins = coins,
			listingName = if prof.listing then prof.listing.name else nil,
			refineReady = refineStatus == "done",
		})
	end
	return prof, fresh
end

function Progression.pickStarter(player: Player, starterId: string, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	local valid = starterId == "Scrapper" or starterId == "Longshot" or starterId == "Bruiser"
	local chosen = if valid then starterId else "Scrapper"
	local bp = BotBuilds.starter(chosen, Defs.cpuOf)
	prof.starter = chosen
	prof.active = 1
	prof.blueprints[1] = Blueprint.encode(bp)
	prof.names[1] = bp.name
	Data.markDirty(player)
	Progression.sync(player, now)
	return true
end

function Progression.loadStarterIntoActive(player: Player, starterId: string, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	local chosen = if starterId == "Longshot" or starterId == "Bruiser" then starterId else "Scrapper"
	local bp = BotBuilds.starter(chosen, Defs.cpuOf)
	prof.blueprints[prof.active] = Blueprint.encode(bp)
	prof.names[prof.active] = bp.name
	Data.markDirty(player)
	Progression.sync(player, now)
	return true
end

local function grantDrop(
	player: Player,
	prof: Profile.Profile,
	now: number,
	opts: { storm: boolean, raid: boolean, forceMutation: boolean }
): Loot.Drop
	local snap = Events.snapshot(now)
	local pool = Progression.unlockedBlockPool(prof, now)
	local drop, newPity = Loot.roll(Config.Loot, Defs.mutWeights(), pool, prof.pity, rng, {
		storm = opts.storm,
		raid = opts.raid,
		forceMutation = opts.forceMutation,
		featured = snap.weeklyFeatured,
	})
	prof.pity = newPity
	prof.rolls += 1
	if drop.kind == "mutation" and drop.block and drop.mut then
		local key = Defs.mutKey(drop.block, drop.mut)
		prof.inv[key] = (prof.inv[key] or 0) + 1
		local bDef = Defs.get(drop.block)
		local mDef = Config.Mutations[drop.mut]
		local bName = if bDef then bDef.name else drop.block
		local mName = if mDef then mDef.name else drop.mut
		Net.broadcast("rare", `[RARE DROP] {player.DisplayName} salvaged a {mName} {bName}!`)
	else
		prof.scrap += drop.scrap
	end
	return drop
end

function Progression.forceMutationRoll(player: Player, now: number): Loot.Drop?
	local prof = Data.get(player)
	if prof == nil then
		return nil
	end
	local drop = grantDrop(player, prof, now, { storm = true, raid = false, forceMutation = true })
	Data.markDirty(player)
	Progression.sync(player, now)
	return drop
end

local function applyXpAndRankUps(player: Player, prof: Profile.Profile, xpGain: number): { string }
	local oldRank = Progression.rank(prof)
	prof.xp += xpGain
	local newRank = Progression.rank(prof)
	local unlockedLabels: { string } = {}
	if newRank > oldRank then
		for r = oldRank + 1, newRank do
			local u = Economy.unlockForRank(Config.Unlocks, r)
			if u then
				table.insert(unlockedLabels, `Rank {r}: {u.label}`)
				Net.notify(player, "big", `RANK {r} UNLOCKED: {u.label}`)
			else
				prof.scrap += Config.Economy.MasteryScrapPerRank
				prof.mastery += 1
				local won = `{Config.Economy.MasteryScrapPerRank} scrap`
				local id = Economy.masteryPaint(Config.MasteryPaints, prof.mastery)
				local paint = if id then Defs.paint(id) else nil
				if id and paint then
					prof.paints[id] = true
					won = `{paint.label} paint + {won}`
				end
				table.insert(unlockedLabels, `Rank {r}: {won}`)
				Net.notify(player, "big", `RANK {r}: {won}`)
			end
		end
	end
	return unlockedLabels
end

function Progression.awardMatch(
	player: Player,
	won: boolean,
	kills: number,
	coopHumans: number,
	durationScale: number,
	usedRental: boolean,
	now: number
): { [string]: any }?
	local prof = Data.get(player)
	if prof == nil then
		return nil
	end
	ensureWeekly(prof, now)
	local dayIdx = Profile.dayIndex(now)
	local firstWin = won and prof.lastWinDay ~= dayIdx
	local storm = Events.isStorm(now)
	local reward = Economy.matchReward(Config.Economy, {
		won = won,
		kills = kills,
		storm = storm,
		coopHumans = coopHumans,
		firstWinToday = firstWin,
		durationScale = durationScale,
	})
	prof.scrap += reward.scrap
	prof.coins += reward.coins
	prof.matches += 1
	prof.kills += kills
	if won then
		prof.wins += 1
		prof.lastWinDay = dayIdx
		prof.weekly.wins += 1
	end
	if usedRental and prof.rental then
		prof.rental.left = math.max(0, prof.rental.left - 1)
		if prof.rental.left == 0 then
			local st = Session.get(player)
			if st then
				st.useRental = false
			end
			Net.notify(player, "info", `Rental '{prof.rental.name}' expired. Back to your garage mech!`)
			prof.rental = nil
		end
	end
	local unlocks = applyXpAndRankUps(player, prof, reward.xp)
	local drop = grantDrop(player, prof, now, { storm = storm, raid = false, forceMutation = false })
	Data.markDirty(player)
	Progression.sync(player, now)
	local goal = goalOf(prof)
	return {
		kind = "match",
		won = won,
		kills = kills,
		scrap = reward.scrap,
		xp = reward.xp,
		coins = reward.coins,
		coopBonus = reward.coopBonus,
		storm = storm,
		firstWin = firstWin,
		drop = drop,
		unlocks = unlocks,
		goal = goal,
	}
end

function Progression.awardRaid(
	player: Player,
	won: boolean,
	damageShare: number,
	coopHumans: number,
	now: number
): { [string]: any }?
	local prof = Data.get(player)
	if prof == nil then
		return nil
	end
	ensureWeekly(prof, now)
	local rampage = Events.isRampage(now)
	local storm = Events.isStorm(now)
	local reward = Economy.raidReward(Config.Economy, won, damageShare, rampage, coopHumans)
	prof.scrap += reward.scrap
	prof.coins += reward.coins
	if won then
		prof.raids += 1
		prof.weekly.wins += 1
	end
	local unlocks = applyXpAndRankUps(player, prof, reward.xp)
	local drop = grantDrop(player, prof, now, { storm = storm, raid = true, forceMutation = false })
	Data.markDirty(player)
	Progression.sync(player, now)
	local goal = goalOf(prof)
	return {
		kind = "raid",
		won = won,
		damagePct = math.floor(damageShare * 100 + 0.5),
		scrap = reward.scrap,
		xp = reward.xp,
		coins = reward.coins,
		rampage = rampage,
		storm = storm,
		drop = drop,
		unlocks = unlocks,
		goal = goal,
	}
end

function Progression.upgradeCpu(player: Player, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	local cost = Economy.cpuUpgradeCost(Config.Cpu, prof.cpuLevel)
	if cost == nil then
		Net.notify(player, "info", "CPU already at max level!")
		return false
	end
	if prof.scrap < cost then
		Net.notify(player, "warn", `Need {cost} Scrap (you have {prof.scrap})`)
		return false
	end
	prof.scrap -= cost
	prof.cpuLevel += 1
	Data.markDirty(player)
	Net.notify(player, "good", `CPU upgraded to {Progression.cpuCap(prof)}!`)
	Progression.sync(player, now)
	return true
end

function Progression.switchSlot(player: Player, slot: number, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	local idx = math.floor(slot)
	if idx < 1 or idx > prof.slots then
		return false
	end
	prof.active = idx
	if prof.blueprints[idx] == nil or prof.blueprints[idx] == "" then
		local bp = BotBuilds.starter("Scrapper", Defs.cpuOf)
		bp.name = "Mech " .. tostring(idx)
		prof.blueprints[idx] = Blueprint.encode(bp)
		prof.names[idx] = bp.name
	end
	local st = Session.get(player)
	if st then
		st.useRental = false
	end
	Data.markDirty(player)
	Progression.sync(player, now)
	return true
end

function Progression.renameSlot(player: Player, name: string, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	local cleaned = string.gsub(name, "[^%w%s%-_]", "")
	cleaned = string.sub(cleaned, 1, 20)
	if #cleaned < 2 then
		return false
	end
	prof.names[prof.active] = cleaned
	Data.markDirty(player)
	Progression.sync(player, now)
	return true
end

function Progression.startRefine(player: Player, jobId: string, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	if prof.refine ~= nil then
		Net.notify(player, "warn", "Refinery already running!")
		return false
	end
	local found: Calendar.Job? = nil
	for _, j in Config.Refinery.Jobs do
		if j.id == jobId then
			found = j
			break
		end
	end
	if found == nil then
		return false
	end
	prof.refine = { job = found.id, startedAt = now, seconds = found.seconds }
	Data.markDirty(player)
	Net.notify(player, "good", `Refinery started: {found.label} ({Calendar.fmt(found.seconds)})`)
	Progression.sync(player, now)
	return true
end

function Progression.claimRefine(player: Player, now: number): boolean
	local prof = Data.get(player)
	if prof == nil or prof.refine == nil then
		return false
	end
	local status = Calendar.refineStatus(prof.refine, now)
	if status ~= "done" then
		Net.notify(player, "warn", "Refinery job not ready yet!")
		return false
	end
	local found: Calendar.Job? = nil
	for _, j in Config.Refinery.Jobs do
		if j.id == prof.refine.job then
			found = j
			break
		end
	end
	prof.refine = nil
	if found then
		prof.scrap += found.scrap
		Net.notify(player, "good", `Refinery complete! +{found.scrap} Scrap`)
		if found.mutationRoll then
			grantDrop(player, prof, now, { storm = Events.isStorm(now), raid = false, forceMutation = true })
		end
	end
	Data.markDirty(player)
	Progression.sync(player, now)
	return true
end

function Progression.buyMerchant(player: Player, offerId: string, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	if prof.bought[offerId] then
		Net.notify(player, "info", "Already purchased in this rotation")
		return false
	end
	local offers = Progression.merchantStock(now)
	local target: Calendar.Offer? = nil
	for _, o in offers do
		if o.id == offerId then
			target = o
			break
		end
	end
	if target == nil then
		Net.notify(player, "warn", "Merchant rotated! Check the new stock.")
		Progression.sync(player, now)
		return false
	end
	if prof.coins < target.price then
		Net.notify(player, "warn", `Need {target.price} Coins (you have {prof.coins})`)
		return false
	end
	prof.coins -= target.price
	prof.bought[offerId] = true
	if target.kind == "mutation" and target.block and target.mut then
		local k = Defs.mutKey(target.block, target.mut)
		prof.inv[k] = (prof.inv[k] or 0) + 1
		Net.notify(player, "rare", `Bought {target.label} from Drifting Merchant!`)
	elseif target.kind == "paint" and target.paint then
		prof.paints[target.paint] = true
		Net.notify(player, "good", `Unlocked {target.label}!`)
	elseif target.kind == "scrap" and target.scrap then
		prof.scrap += target.scrap
		Net.notify(player, "good", `Bought +{target.scrap} Scrap!`)
	end
	Data.markDirty(player)
	Progression.sync(player, now)
	return true
end

function Progression.publishBlueprint(player: Player, name: string?, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	local rank = Progression.rank(prof)
	if rank < Config.Market.PublishRank then
		Net.notify(player, "warn", `Reach Rank {Config.Market.PublishRank} to publish blueprints`)
		return false
	end
	local bp = Session.activeBlueprint(player)
	local ctx = Progression.blueprintCtx(prof, now, bp)
	local report = Blueprint.validate(bp, ctx)
	if not report.ok then
		Net.notify(player, "warn", `Cannot publish: {report.reason}`)
		return false
	end
	local cleanName = if name and #name >= 2 then string.sub(string.gsub(name, "[^%w%s%-_]", ""), 1, 20) else bp.name
	bp.name = cleanName
	local graph = MechGraph.build(bp.blocks, Defs.node)
	local sym = Blueprint.symmetry(bp)
	local sc = Market.score(#graph.stats.weapons, graph.stats.propulsion, sym, graph.stats.count)
	local prevRentals = if prof.listing then prof.listing.rentals else 0
	local prevPending = if prof.listing then prof.listing.pending else 0
	local listing: Market.Listing = {
		id = "u_" .. tostring(player.UserId),
		author = player.DisplayName,
		authorId = player.UserId,
		name = cleanName,
		code = Blueprint.encode(bp),
		cpu = report.cpu,
		score = sc,
		rentals = prevRentals,
		pending = prevPending,
		lastAccrue = now,
		publishedAt = now,
	}
	prof.listing = listing
	upsertCatalog(listing)
	Data.markDirty(player)
	Net.notify(
		player,
		"good",
		`Published '{cleanName}' (Score {math.floor(sc * 100)}%)! Bots & players can now rent it for royalties.`
	)
	Progression.sync(player, now)
	return true
end

function Progression.rentListing(player: Player, listingId: string, now: number): boolean
	local prof = Data.get(player)
	local st = Session.get(player)
	if prof == nil or st == nil then
		return false
	end
	local target: Market.Listing? = nil
	for _, item in catalog do
		if item.id == listingId then
			target = item
			break
		end
	end
	if target == nil then
		Net.notify(player, "warn", "Listing not found")
		return false
	end
	if prof.coins < Config.Market.RentCost then
		Net.notify(player, "warn", `Need {Config.Market.RentCost} Coins to rent`)
		return false
	end
	prof.coins -= Config.Market.RentCost
	prof.rental = {
		name = target.name,
		code = target.code,
		left = Config.Market.RentMatches,
		listingId = target.id,
	}
	st.useRental = true
	target.rentals += 1
	-- Pay live human author if online.
	if target.authorId ~= 0 and target.authorId ~= player.UserId then
		local royalty = Market.royaltyPerRental(Config.Market)
		target.pending += royalty
		for _, other in Players:GetPlayers() do
			if other.UserId == target.authorId then
				Net.notify(other, "good", `{player.DisplayName} rented your '{target.name}' (+{royalty} Coins)!`)
				Progression.sync(other, now)
			end
		end
	end
	Data.markDirty(player)
	Net.notify(player, "good", `Rented '{target.name}' for {Config.Market.RentMatches} matches!`)
	Progression.sync(player, now)
	return true
end

function Progression.toggleRental(player: Player, now: number): boolean
	local prof = Data.get(player)
	local st = Session.get(player)
	if prof == nil or st == nil or prof.rental == nil then
		return false
	end
	st.useRental = not st.useRental
	Net.notify(
		player,
		"info",
		if st.useRental then `Active mech: Rental '{prof.rental.name}'` else "Active mech: Your garage blueprint"
	)
	Progression.sync(player, now)
	return true
end

function Progression.claimRoyalties(player: Player, now: number): boolean
	local prof = Data.get(player)
	if prof == nil or prof.listing == nil then
		return false
	end
	Market.accrue(Config.Market, prof.listing, now, rng)
	local c = Market.claim(prof.listing)
	if c <= 0 then
		Net.notify(player, "info", "No pending royalties yet — check back soon!")
		return false
	end
	prof.coins += c
	Data.markDirty(player)
	Net.notify(player, "good", `Claimed +{c} royalty Coins from '{prof.listing.name}'!`)
	Progression.sync(player, now)
	return true
end

function Progression.claimWeekly(player: Player, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	ensureWeekly(prof, now)
	if prof.weekly.claimed then
		Net.notify(player, "info", "Weekly reward already claimed")
		return false
	end
	if prof.weekly.wins < Config.Events.WeeklyWinGoal then
		Net.notify(player, "warn", `Win {Config.Events.WeeklyWinGoal - prof.weekly.wins} more matches this week`)
		return false
	end
	prof.weekly.claimed = true
	prof.coins += Config.Events.WeeklyReward
	grantDrop(player, prof, now, { storm = true, raid = false, forceMutation = true })
	Data.markDirty(player)
	Net.notify(player, "big", `Weekly Surge complete! +{Config.Events.WeeklyReward} Coins + Featured Mutation!`)
	Progression.sync(player, now)
	return true
end

function Progression.buyShop(player: Player, itemId: string, now: number): boolean
	local prof = Data.get(player)
	if prof == nil then
		return false
	end
	local item: { id: string, label: string, price: string, kind: string }? = nil
	for _, s in Config.Shop do
		if s.id == itemId then
			item = s
			break
		end
	end
	if item == nil then
		return false
	end
	if item.kind == "slot" then
		if prof.slots >= 8 then
			Net.notify(player, "info", "Max blueprint slots reached (8)")
			return false
		end
		prof.slots += 1
		Net.notify(player, "good", `[Studio Stub] +1 Blueprint Slot unlocked ({prof.slots} total)`)
	elseif item.kind == "bay" then
		prof.owned.bay = true
		Net.notify(player, "good", "[Studio Stub] Extra Garage Bay unlocked!")
	elseif item.kind == "paint" then
		local paintId = if item.id == "paint_magma" then "magma" else "arctic"
		prof.paints[paintId] = true
		prof.owned[item.id] = true
		Net.notify(player, "good", `[Studio Stub] {item.label} unlocked!`)
	elseif item.kind == "pass" then
		prof.owned.raidpass = true
		Net.notify(player, "good", "[Studio Stub] Raid Pass unlocked (cosmetic trophies)!")
	end
	Data.markDirty(player)
	Progression.sync(player, now)
	return true
end

return Progression
