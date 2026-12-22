--!strict
-- Pure meta-progression: ranks, unlocks, Embers, Coat Loom, merchant, mutations, trading,
-- weekly bulletin and season pass. No Roblox globals: time and randomness are passed in.

export type Rng = { float: () -> number, int: (lo: number, hi: number) -> number, chance: (p: number) -> boolean }

export type Item = { uid: number, id: string, mut: string? }

export type Page = { trains: number, guilty: number, tells: number }
export type Nose = { best: number, named: number, votes: number, hidden: number }

export type Profile = {
	v: number,
	xp: number,
	rank: number,
	embers: number,
	voyages: number,
	wins: number,
	firstPlay: number,
	lastPlay: number,
	items: { Item },
	nextUid: number,
	equipped: { [string]: number },
	loomReadyAt: number?,
	pity: number,
	passXp: number,
	premium: boolean,
	passClaimed: number,
	premiumClaimed: number,
	week: number,
	weekStats: { [string]: number },
	weekClaimed: boolean,
	stats: { [string]: number },
	firstShovel: boolean,
	slots: number,
	forceTraitor: boolean?,
	notebook: { [string]: Page }, -- one page per regular: only what this player has seen
	nose: Nose,
}

export type Perf = {
	jobs: number,
	clues: number,
	correctVotes: number,
	bounties: number,
	sabotages: number,
	legs: number,
	won: boolean,
	lamp: boolean?, -- the red lamp hung from the brig pointed at a traitor
}

export type Unlock = { rank: number, text: string, kind: string, id: string? }

local Meta = {}

function Meta.newProfile(now: number): Profile
	return {
		v = 1,
		xp = 0,
		rank = 1,
		embers = 0,
		voyages = 0,
		wins = 0,
		firstPlay = now,
		lastPlay = now,
		items = {},
		nextUid = 1,
		equipped = {},
		loomReadyAt = nil,
		pity = 0,
		passXp = 0,
		premium = false,
		passClaimed = 0,
		premiumClaimed = 0,
		week = -1,
		weekStats = {},
		weekClaimed = false,
		stats = {},
		firstShovel = false,
		slots = 60,
		forceTraitor = nil,
		notebook = {},
		nose = { best = 0, named = 0, votes = 0, hidden = 0 },
	}
end

-- Fill fields a saved profile from an older build may lack.
function Meta.migrate(raw: any, now: number): Profile
	local p = Meta.newProfile(now)
	if type(raw) ~= "table" then
		return p
	end
	for k, v in raw do
		(p :: any)[k] = v
	end
	return p
end

-- ---------------------------------------------------------------- ranks

function Meta.xpToNext(cfg: any, rank: number): number
	local M = cfg.Meta
	return math.floor(M.RankBase + M.RankGrowth * (rank - 1) ^ M.RankExp)
end

function Meta.xpForRank(cfg: any, rank: number): number
	local total = 0
	for r = 1, rank - 1 do
		total += Meta.xpToNext(cfg, r)
	end
	return total
end

function Meta.rankFor(cfg: any, xp: number): number
	local r = 1
	while xp >= Meta.xpForRank(cfg, r + 1) do
		r += 1
		if r > 10000 then
			break
		end
	end
	return r
end

-- The unlock waiting at a rank. Past the authored list every 5th rank awards a Frost Star:
-- the ladder never runs out.
function Meta.unlockAt(cfg: any, rank: number): Unlock?
	local u = cfg.RankUnlocks[rank]
	if u then
		return { rank = rank, text = u.text, kind = u.kind, id = u.id }
	end
	if rank > 20 and rank % 5 == 0 then
		return { rank = rank, text = `Frost Star {math.floor((rank - 20) / 5)}`, kind = "Star", id = nil }
	end
	return nil
end

function Meta.nextUnlock(cfg: any, rank: number): Unlock
	local r = rank + 1
	while true do
		local u = Meta.unlockAt(cfg, r)
		if u then
			return u
		end
		r += 1
	end
end

-- Progress (0-1) from the last unlock to the next one: the bar the HUD shows.
function Meta.unlockProgress(cfg: any, xp: number): (number, Unlock)
	local rank = Meta.rankFor(cfg, xp)
	local nextU = Meta.nextUnlock(cfg, rank)
	local prevRank = 1
	for r = rank, 2, -1 do
		if Meta.unlockAt(cfg, r) then
			prevRank = r
			break
		end
	end
	local lo = Meta.xpForRank(cfg, prevRank)
	local hi = Meta.xpForRank(cfg, nextU.rank)
	return math.clamp((xp - lo) / math.max(1, hi - lo), 0, 1), nextU
end

function Meta.rolesUnlocked(cfg: any, rank: number): { [string]: boolean }
	local out = { Engineer = true, Cook = true }
	for r, u in cfg.RankUnlocks do
		if u.kind == "Role" and rank >= r then
			out[u.id] = true
		end
	end
	return out
end

function Meta.isRookie(cfg: any, p: Profile): boolean
	return p.voyages < cfg.Meta.RookieVoyages
end

function Meta.accountDay(p: Profile, now: number): number
	return math.floor(math.max(0, now - p.firstPlay) / 86400) + 1
end

function Meta.junctionUnlocked(cfg: any, p: Profile, now: number): boolean
	return Meta.accountDay(p, now) >= cfg.Meta.JunctionDay and p.voyages >= cfg.Meta.JunctionVoyages
end

-- ---------------------------------------------------------------- items

function Meta.itemDef(cfg: any, id: string): any
	for _, d in cfg.Catalog do
		if d.id == id then
			return d
		end
	end
	return nil
end

function Meta.findItem(p: Profile, uid: number): (Item?, number?)
	for i, it in p.items do
		if it.uid == uid then
			return it, i
		end
	end
	return nil, nil
end

function Meta.owns(p: Profile, id: string): boolean
	for _, it in p.items do
		if it.id == id then
			return true
		end
	end
	return false
end

function Meta.grantItem(p: Profile, id: string, mut: string?): Item
	local it: Item = { uid = p.nextUid, id = id, mut = mut }
	p.nextUid += 1
	table.insert(p.items, it)
	return it
end

function Meta.removeItem(p: Profile, uid: number): Item?
	local it, i = Meta.findItem(p, uid)
	if it and i then
		table.remove(p.items, i)
		for slot, eq in p.equipped do
			if eq == uid then
				p.equipped[slot] = nil
			end
		end
	end
	return it
end

function Meta.equip(cfg: any, p: Profile, uid: number): (boolean, string)
	local it = Meta.findItem(p, uid)
	if not it then
		return false, "You don't own that"
	end
	local def = Meta.itemDef(cfg, it.id)
	if not def then
		return false, "Unknown item"
	end
	if p.equipped[def.slot] == uid then
		p.equipped[def.slot] = nil
		return true, `Unequipped {def.name}`
	end
	p.equipped[def.slot] = uid
	return true, `Equipped {def.name}`
end

-- Weighted mutation roll with a pity timer. Aurora Night triples the odds.
function Meta.rollMutation(cfg: any, p: Profile, rng: Rng, aurora: boolean): string?
	local M = cfg.Meta
	local chance = M.MutationChance * (if aurora then M.AuroraMutationMult else 1)
	p.pity += 1
	if p.pity < M.MutationPity and not rng.chance(chance) then
		return nil
	end
	p.pity = 0
	local total = 0
	for _, m in cfg.Mutations do
		total += m.weight
	end
	local roll = rng.float() * total
	for _, m in cfg.Mutations do
		roll -= m.weight
		if roll <= 0 then
			return m.id
		end
	end
	return cfg.Mutations[1].id
end

local function pickWeighted(cfg: any, rng: Rng, filter: (any) -> boolean): string
	local pool = {}
	local weights: { [string]: number } = { Common = 10, Rare = 5, Epic = 2, Legendary = 1 }
	local total = 0
	for _, d in cfg.Catalog do
		if filter(d) then
			table.insert(pool, d)
			total += weights[d.rarity] or 1
		end
	end
	local roll = rng.float() * total
	for _, d in pool do
		roll -= weights[d.rarity] or 1
		if roll <= 0 then
			return d.id
		end
	end
	return pool[#pool].id
end

-- ---------------------------------------------------------------- voyage rewards

function Meta.crewBond(cfg: any, humans: number): number
	local M = cfg.Meta
	return 1 + math.min(M.CrewBondCap, math.max(0, humans - 1) * M.CrewBondPerHuman)
end

-- XP for one job during a voyage (live, so early rank-ups land fast).
function Meta.jobXp(cfg: any, jobsSoFar: number): number
	return if jobsSoFar < cfg.Meta.XpJobCap then cfg.Meta.XpJob else 0
end

-- End-of-voyage settlement. Job and leg XP were already paid live; this pays the rest.
function Meta.voyageReward(cfg: any, perf: Perf, humans: number): { xp: number, embers: number, bond: number }
	local M = cfg.Meta
	local bond = Meta.crewBond(cfg, humans)
	local xp = perf.clues * M.XpClue
		+ perf.correctVotes * M.XpCorrectVote
		+ perf.bounties * M.XpBounty
		+ (if perf.lamp then M.XpLamp else 0)
		+ perf.sabotages * M.XpSabotage
		+ (if perf.won then M.XpWin else M.XpLoss)
	local embers = M.EmberBase
		+ math.min(perf.jobs, M.XpJobCap) * M.EmberJob
		+ perf.clues * M.EmberClue
		+ (if perf.won then M.EmberWin else 0)
	return { xp = math.floor(xp * bond), embers = math.floor(embers * bond), bond = bond }
end

-- Add XP: returns every unlock crossed (rank-ups that carry an unlock) and pass tiers gained.
function Meta.addXp(cfg: any, p: Profile, xp: number): ({ Unlock }, number)
	local before = p.rank
	p.xp += xp
	p.passXp += xp
	p.rank = Meta.rankFor(cfg, p.xp)
	local unlocks = {}
	for r = before + 1, p.rank do
		local u = Meta.unlockAt(cfg, r)
		if u then
			if u.kind == "Item" and u.id and not Meta.owns(p, u.id) then
				Meta.grantItem(p, u.id, nil)
			end
			table.insert(unlocks, u)
		end
	end
	return unlocks, Meta.claimPass(cfg, p)
end

function Meta.passTier(cfg: any, p: Profile): number
	return math.min(cfg.Meta.PassTiers, math.floor(p.passXp / cfg.Meta.PassTierXp))
end

-- Pay out pass tiers reached. Free track: Embers every 5th tier. Premium: every tier.
function Meta.claimPass(cfg: any, p: Profile): number
	local M = cfg.Meta
	local tier = Meta.passTier(cfg, p)
	local gained = 0
	while p.passClaimed < tier do
		p.passClaimed += 1
		gained += 1
		if p.passClaimed % 5 == 0 then
			p.embers += M.PassFreeEmbers
		end
	end
	if p.premium then
		while p.premiumClaimed < tier do
			p.premiumClaimed += 1
			p.embers += M.PassPremiumEmbers
		end
	end
	return gained
end

-- ---------------------------------------------------------------- loom (overnight timer)

function Meta.startLoom(cfg: any, p: Profile, now: number): (boolean, string)
	if p.loomReadyAt then
		return false, "The loom is already weaving"
	end
	if p.embers < cfg.Meta.LoomCost then
		return false, `Need {cfg.Meta.LoomCost} Embers`
	end
	p.embers -= cfg.Meta.LoomCost
	p.loomReadyAt = now + cfg.Meta.LoomSeconds
	return true, "The Coat Loom is weaving. Back in 8 hours!"
end

function Meta.collectLoom(cfg: any, p: Profile, now: number, rng: Rng, aurora: boolean): (Item?, string)
	local ready = p.loomReadyAt
	if not ready then
		return nil, "The loom is idle"
	end
	if now < ready then
		return nil, "Still weaving"
	end
	p.loomReadyAt = nil
	local id = pickWeighted(cfg, rng, function(d)
		return d.loom == true
	end)
	local it = Meta.grantItem(p, id, Meta.rollMutation(cfg, p, rng, aurora))
	return it, "Woven!"
end

-- ---------------------------------------------------------------- merchant (rotates every 2 h)

local function lcg(seed: number): () -> number
	local x = seed % 2147483647
	if x <= 0 then
		x += 2147483646
	end
	return function()
		x = (x * 48271) % 2147483647
		return x / 2147483647
	end
end

function Meta.merchantBlock(cfg: any, now: number): number
	return math.floor(now / cfg.Meta.MerchantPeriod)
end

function Meta.merchantStock(cfg: any, now: number): { string }
	local rand = lcg(Meta.merchantBlock(cfg, now) * 7919 + 17)
	local pool = {}
	for _, d in cfg.Catalog do
		if d.shop then
			table.insert(pool, d.id)
		end
	end
	for i = #pool, 2, -1 do
		local j = math.floor(rand() * i) + 1
		pool[i], pool[j] = pool[j], pool[i]
	end
	local out = {}
	for i = 1, math.min(cfg.Meta.MerchantSlots, #pool) do
		out[i] = pool[i]
	end
	return out
end

function Meta.buy(cfg: any, p: Profile, id: string, now: number): (Item?, string)
	if not table.find(Meta.merchantStock(cfg, now), id) then
		return nil, "The merchant isn't selling that right now"
	end
	local def = Meta.itemDef(cfg, id)
	if not def then
		return nil, "Unknown item"
	end
	if #p.items >= p.slots then
		return nil, "Locker full"
	end
	if p.embers < def.price then
		return nil, `Need {def.price} Embers`
	end
	p.embers -= def.price
	return Meta.grantItem(p, id, nil), `Bought {def.name}`
end

function Meta.reforge(cfg: any, p: Profile, uid: number, rng: Rng, aurora: boolean): (Item?, string)
	local it = Meta.findItem(p, uid)
	if not it then
		return nil, "You don't own that"
	end
	if p.embers < cfg.Meta.ReforgeCost then
		return nil, `Need {cfg.Meta.ReforgeCost} Embers`
	end
	p.embers -= cfg.Meta.ReforgeCost
	local mut = Meta.rollMutation(cfg, p, rng, aurora)
	if mut then
		it.mut = mut
		return it, `Reforged: {mut}!`
	end
	return it, "The forge sputtered. No mutation this time."
end

-- A voyage-end drop: guaranteed on the first voyage, then a chance.
function Meta.voyageDrop(cfg: any, p: Profile, rng: Rng, aurora: boolean): Item?
	if p.voyages > 1 and not rng.chance(cfg.Meta.VoyageDropChance) then
		return nil
	end
	local id = pickWeighted(cfg, rng, function(_d)
		return true
	end)
	return Meta.grantItem(p, id, Meta.rollMutation(cfg, p, rng, aurora))
end

-- ---------------------------------------------------------------- trading (cosmetics only)

function Meta.validateTrade(a: Profile, uidA: number, b: Profile, uidB: number): (boolean, string)
	if a == b then
		return false, "Can't trade with yourself"
	end
	if not Meta.findItem(a, uidA) then
		return false, "Offered item is gone"
	end
	if not Meta.findItem(b, uidB) then
		return false, "Requested item is gone"
	end
	return true, "ok"
end

function Meta.applyTrade(a: Profile, uidA: number, b: Profile, uidB: number): (boolean, string)
	local ok, msg = Meta.validateTrade(a, uidA, b, uidB)
	if not ok then
		return false, msg
	end
	local itA = Meta.removeItem(a, uidA) :: Item
	local itB = Meta.removeItem(b, uidB) :: Item
	Meta.grantItem(a, itB.id, itB.mut)
	Meta.grantItem(b, itA.id, itA.mut)
	return true, "Trade complete"
end

-- The Swap Post: a bot trader so solo players can trade. Same rarity, new item, small fee.
function Meta.swapPost(cfg: any, p: Profile, uid: number, rng: Rng): (Item?, string)
	local it = Meta.findItem(p, uid)
	if not it then
		return nil, "You don't own that"
	end
	if p.embers < cfg.Meta.SwapPostFee then
		return nil, `Need {cfg.Meta.SwapPostFee} Embers`
	end
	local def = Meta.itemDef(cfg, it.id)
	if not def then
		return nil, "Unknown item"
	end
	local options = {}
	for _, d in cfg.Catalog do
		if d.rarity == def.rarity and d.id ~= it.id then
			table.insert(options, d.id)
		end
	end
	if #options == 0 then
		return nil, "Nothing to swap for"
	end
	p.embers -= cfg.Meta.SwapPostFee
	local mut = it.mut
	Meta.removeItem(p, uid)
	return Meta.grantItem(p, options[rng.int(1, #options)], mut), "Swapped at the Swap Post"
end

-- ---------------------------------------------------------------- world clock

function Meta.isAurora(cfg: any, now: number): boolean
	return (now % 3600) < cfg.Meta.AuroraMinutes * 60
end

function Meta.secondsToAurora(cfg: any, now: number): number
	if Meta.isAurora(cfg, now) then
		return 0
	end
	return 3600 - (now % 3600)
end

function Meta.weekIndex(now: number): number
	return math.floor((now + 3 * 86400) / 604800) -- weeks start Monday 00:00 UTC
end

function Meta.weekly(cfg: any, now: number): any
	local w = Meta.weekIndex(now)
	return cfg.Weekly[(w % #cfg.Weekly) + 1]
end

-- Track weekly progress; returns true once when the challenge completes.
function Meta.addWeekly(cfg: any, p: Profile, now: number, stat: string, n: number): boolean
	local w = Meta.weekIndex(now)
	if p.week ~= w then
		p.week = w
		p.weekStats = {}
		p.weekClaimed = false
	end
	p.weekStats[stat] = (p.weekStats[stat] or 0) + n
	local ch = Meta.weekly(cfg, now)
	if not p.weekClaimed and ch.stat == stat and p.weekStats[stat] >= ch.goal then
		p.weekClaimed = true
		p.embers += cfg.Meta.WeeklyReward
		Meta.grantItem(p, ch.item, nil)
		return true
	end
	return false
end

-- ---------------------------------------------------------------- goals

function Meta.contentComplete(cfg: any, p: Profile): boolean
	if Meta.passTier(cfg, p) < cfg.Meta.PassTiers then
		return false
	end
	for _, d in cfg.Catalog do
		if not Meta.owns(p, d.id) then
			return false
		end
	end
	return true
end

-- Always returns the next thing to chase: there is no finite ceiling.
function Meta.nextGoal(cfg: any, p: Profile, now: number): string
	local _, u = Meta.unlockProgress(cfg, p.xp)
	if not Meta.junctionUnlocked(cfg, p, now) then
		return `Rank {u.rank}: {u.text} (and the Junction Route on day {cfg.Meta.JunctionDay})`
	end
	for _, d in cfg.Catalog do
		if not Meta.owns(p, d.id) then
			return `Rank {u.rank}: {u.text}, or collect the {d.name}`
		end
	end
	return `Rank {u.rank}: {u.text}, or chase a Void-Forged mutation`
end

return Meta
