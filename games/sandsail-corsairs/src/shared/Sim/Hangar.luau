--!strict
-- The permanent hangar profile. Nothing in this module ever removes a hangar item except an
-- explicit player action (sell, trade, spend). Voyages only ever ADD on extraction.

export type Relic = {
	id: string,
	name: string,
	rarity: string,
	mutation: string?,
	value: number,
	sector: string,
}
export type Drop = {
	scrap: number,
	cores: number,
	rawGlass: number,
	relics: { Relic },
	xp: number,
}
export type RefineryBatch = { startedAt: number, glass: number }
export type Profile = {
	v: number,
	scrap: number,
	cores: number,
	rawGlass: number,
	tiers: { [string]: number },
	mastery: { [string]: number },
	xp: number,
	relics: { Relic },
	cosmetics: { [string]: boolean },
	sail: string,
	bays: number,
	pass: boolean,
	emotes: { [string]: boolean },
	firstJoin: number,
	lastSeen: number,
	pity: { sinceMutation: number, serial: number },
	refinery: { RefineryBatch },
	stats: {
		voyages: number,
		extractions: number,
		wrecks: number,
		raidersSunk: number,
		crates: number,
		caravans: number,
		bestHaul: number,
	},
	season: { id: number, points: number },
	weekly: { id: number, progress: number, claimed: boolean },
	merchant: { window: number, bought: { [string]: boolean } },
	dailyDay: number,
	streak: number,
	charms: number,
	loop: { wreck: any?, captains: { [string]: { them: number, you: number } } },
}
export type Settlement = {
	outcome: string,
	banked: Drop?,
	lost: Drop?,
	bonusFrac: number,
	xp: number,
	value: number,
}

local Hangar = {}

local VERSION = 1

function Hangar.new(cfg: any, now: number): Profile
	local tiers = {}
	local mastery = {}
	for _, id in cfg.Modules do
		tiers[id] = 1
		mastery[id] = 0
	end
	return {
		v = VERSION,
		scrap = 0,
		cores = 0,
		rawGlass = 0,
		tiers = tiers,
		mastery = mastery,
		xp = 0,
		relics = {},
		cosmetics = { sail_canvas = true },
		sail = "sail_canvas",
		bays = 1,
		pass = false,
		emotes = {},
		firstJoin = now,
		lastSeen = now,
		pity = { sinceMutation = 0, serial = 0 },
		refinery = {},
		stats = { voyages = 0, extractions = 0, wrecks = 0, raidersSunk = 0, crates = 0, caravans = 0, bestHaul = 0 },
		season = { id = 0, points = 0 },
		weekly = { id = -1, progress = 0, claimed = false },
		merchant = { window = -1, bought = {} },
		dailyDay = 0,
		streak = 0,
		charms = 0,
		loop = { captains = {} },
	}
end

-- Fill any field missing from stored data, so old saves never error.
function Hangar.migrate(cfg: any, data: any, now: number): Profile
	local fresh = Hangar.new(cfg, now)
	if type(data) ~= "table" then
		return fresh
	end
	local out: any = fresh
	for k, v in data do
		if out[k] ~= nil and type(out[k]) == type(v) then
			if type(v) == "table" and k ~= "relics" and k ~= "refinery" then
				for k2, v2 in v do
					out[k][k2] = v2
				end
			else
				out[k] = v
			end
		end
	end
	out.v = VERSION
	return out :: Profile
end

function Hangar.copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = Hangar.copy(v)
	end
	return out
end

-- Renown --------------------------------------------------------------------------------

function Hangar.levelThreshold(cfg: any, level: number): number
	local th = cfg.Renown.Thresholds
	if level <= #th then
		return th[level]
	end
	local total = th[#th]
	local step = cfg.Renown.BeyondStep
	for _ = #th + 1, level do
		total += step
		step *= cfg.Renown.BeyondGrowth
	end
	return math.floor(total)
end

export type LevelInfo = { level: number, into: number, need: number, progress: number, nextUnlock: string }

function Hangar.levelInfo(cfg: any, xp: number): LevelInfo
	local level = 1
	while xp >= Hangar.levelThreshold(cfg, level + 1) do
		level += 1
	end
	local lo = Hangar.levelThreshold(cfg, level)
	local hi = Hangar.levelThreshold(cfg, level + 1)
	local nextUnlock = cfg.Renown.Unlocks[level + 1]
	if not nextUnlock then
		nextUnlock = if (level + 1) % 5 == 0 then "Renown Banner" else "Renown Star"
	end
	return {
		level = level,
		into = xp - lo,
		need = hi - lo,
		progress = (xp - lo) / (hi - lo),
		nextUnlock = nextUnlock,
	}
end

-- Upgrades --------------------------------------------------------------------------------

function Hangar.tryUpgrade(cfg: any, economy: any, p: Profile, moduleId: string): (boolean, string)
	local tier = p.tiers[moduleId]
	if tier == nil then
		return false, "Unknown module"
	end
	local price = economy.nextPrice(cfg, tier, p.mastery[moduleId])
	if p.scrap < price.scrap then
		return false, string.format("Need %d scrap", price.scrap)
	end
	if p.cores < price.cores then
		return false, string.format("Need %d cores", price.cores)
	end
	p.scrap -= price.scrap
	p.cores -= price.cores
	if price.mastery then
		p.mastery[moduleId] = (p.mastery[moduleId] or 0) + 1
	else
		p.tiers[moduleId] = tier + 1
	end
	p.xp += cfg.Xp.Upgrade
	return true, "ok"
end

-- Voyage settlement ------------------------------------------------------------------------

function Hangar.coplayBonus(cfg: any, humans: number): number
	return math.min(cfg.Combat.CoplayLootMax, math.max(0, humans - 1) * cfg.Combat.CoplayLootPerHuman)
end

-- Bank an extracted cargo, or record a wreck. A wreck never touches banked items.
function Hangar.settle(cfg: any, p: Profile, cargo: Drop, outcome: string, humans: number, left: Drop?): Settlement
	p.stats.voyages += 1
	if outcome == "extracted" or outcome == "turned" then
		-- Turning back pays no crew bonus and fewer points; the caller hands in the half that is kept.
		local home = outcome == "extracted"
		local bonus = if home then Hangar.coplayBonus(cfg, humans) else 0
		local xp = if home then cfg.Xp.Extracted else cfg.Xp.Turned
		local scrap = math.floor(cargo.scrap * (1 + bonus) + 0.5)
		local cores = cargo.cores
		local glass = cargo.rawGlass
		p.scrap += scrap
		p.cores += cores
		p.rawGlass += glass
		local value = scrap + cores * 60 + glass * 25
		for _, r in cargo.relics do
			table.insert(p.relics, r)
			value += r.value
		end
		p.xp += xp
		if home then
			p.stats.extractions += 1
		end
		p.stats.bestHaul = math.max(p.stats.bestHaul, value)
		p.season.points += value
		return {
			outcome = outcome,
			banked = {
				scrap = scrap,
				cores = cores,
				rawGlass = glass,
				relics = cargo.relics,
				xp = xp,
			},
			lost = left,
			bonusFrac = bonus,
			xp = xp,
			value = value,
		}
	end
	p.xp += cfg.Xp.Wrecked
	p.stats.wrecks += 1
	return { outcome = outcome, lost = cargo, bonusFrac = 0, xp = cfg.Xp.Wrecked, value = 0 }
end

-- Item ledger used by specs and the tester: every permanent thing a player owns.
function Hangar.itemLedger(p: Profile): { [string]: number }
	local ledger: { [string]: number } = {}
	for id, t in p.tiers do
		ledger["tier:" .. id] = t
	end
	for id, m in p.mastery do
		ledger["mastery:" .. id] = m
	end
	for _, r in p.relics do
		ledger["relic:" .. r.id] = 1
	end
	for id, owned in p.cosmetics do
		if owned then
			ledger["cosmetic:" .. id] = 1
		end
	end
	ledger.bays = p.bays
	return ledger
end

-- Relics ----------------------------------------------------------------------------------

function Hangar.findRelic(p: Profile, relicId: string): (number?, Relic?)
	for i, r in p.relics do
		if r.id == relicId then
			return i, r
		end
	end
	return nil, nil
end

function Hangar.sellRelic(p: Profile, relicId: string): (boolean, number)
	local index, relic = Hangar.findRelic(p, relicId)
	if not index or not relic then
		return false, 0
	end
	table.remove(p.relics, index)
	local value = math.floor(relic.value * 0.6)
	p.scrap += value
	return true, value
end

-- Refinery (overnight timer) ----------------------------------------------------------------

function Hangar.refinerySlots(cfg: any, p: Profile): number
	return if p.pass then cfg.Refinery.PassSlots else cfg.Refinery.Slots
end

function Hangar.startRefine(cfg: any, p: Profile, now: number): (boolean, string)
	if #p.refinery >= Hangar.refinerySlots(cfg, p) then
		return false, "Furnace busy"
	end
	local need = cfg.Refinery.GlassPerBatch
	if p.rawGlass < need then
		return false, string.format("Need %d raw glass", need)
	end
	p.rawGlass -= need
	table.insert(p.refinery, { startedAt = now, glass = need })
	return true, "ok"
end

function Hangar.claimRefinery(cfg: any, p: Profile, now: number): number
	local got = 0
	local keep = {}
	for _, batch in p.refinery do
		if now - batch.startedAt >= cfg.Refinery.BatchSeconds then
			got += cfg.Refinery.CoresPerBatch
		else
			table.insert(keep, batch)
		end
	end
	p.refinery = keep
	p.cores += got
	return got
end

-- Cosmetics ---------------------------------------------------------------------------------

function Hangar.buyCosmetic(cfg: any, p: Profile, cosmeticId: string): (boolean, string)
	for _, c in cfg.Cosmetics do
		if c.id == cosmeticId then
			if p.cosmetics[c.id] then
				p.sail = c.id
				return true, "Equipped"
			end
			if c.price < 0 then
				if c.price == -2 then
					return false, "Voyage Pass reward"
				elseif c.price == -3 then
					return false, "Sold by the Drifting Merchant"
				end
				return false, "Weekly bounty reward"
			end
			if p.scrap < c.price then
				return false, string.format("Need %d scrap", c.price)
			end
			p.scrap -= c.price
			p.cosmetics[c.id] = true
			p.sail = c.id
			return true, "Bought"
		end
	end
	return false, "Unknown cosmetic"
end

return Hangar
