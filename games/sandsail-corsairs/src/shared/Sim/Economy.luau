--!strict
-- Ship stats, upgrade prices, gear score and sector access. Pure: cfg is passed in.

export type Tiers = { [string]: number }
export type Stats = {
	maxSpeed: number,
	accel: number,
	turnRate: number, -- radians per second
	evasion: number,
	maxHull: number,
	repair: number,
	cannonDamage: number,
	reload: number,
	barrels: number,
	cannonRange: number,
	harpoonRange: number,
	harpoonCooldown: number,
	breachRange: number,
	breachCooldown: number,
	breachDamage: number,
	lootMul: number,
}
export type Price = { scrap: number, cores: number, mastery: boolean }

local Economy = {}

function Economy.defaultTiers(cfg: any): Tiers
	local tiers: Tiers = {}
	for _, id in cfg.Modules do
		tiers[id] = 1
	end
	return tiers
end

function Economy.gearScore(cfg: any, tiers: Tiers): number
	local score = 0
	for _, id in cfg.Modules do
		score += math.min(tiers[id] or 1, cfg.MaxTier)
	end
	return score
end

function Economy.effectiveTiers(cfg: any, tiers: Tiers, cap: number): Tiers
	local eff: Tiers = {}
	for _, id in cfg.Modules do
		eff[id] = math.clamp(tiers[id] or 1, 1, math.min(cap, cfg.MaxTier))
	end
	return eff
end

-- mastery: stars past MaxTier, each +1% to that module's main stat (no cap).
function Economy.shipStats(cfg: any, tiers: Tiers, mastery: { [string]: number }?): Stats
	local s = cfg.ShipStats
	local function t(id: string): number
		return math.clamp(tiers[id] or 1, 1, cfg.MaxTier)
	end
	local function m(id: string): number
		return 1 + 0.01 * ((mastery and mastery[id]) or 0)
	end
	local cannonTier = t("cannons")
	local harpoonRange = (s.harpoonRangeBase + s.harpoonRangePerTier * t("harpoon")) * m("harpoon")
	local maxSpeed = (s.speedBase + s.speedPerTier * t("sails")) * m("sails")
	return {
		maxSpeed = maxSpeed,
		accel = maxSpeed / s.accelSeconds,
		turnRate = math.rad(s.turnBase + s.turnPerTier * t("legs")) * m("legs"),
		evasion = s.evasionPerTier * t("legs"),
		maxHull = math.floor((s.hullBase + s.hullPerTier * t("hull")) * m("hull")),
		repair = s.repairBase + s.repairPerTier * t("hull"),
		cannonDamage = (s.cannonDamageBase + s.cannonDamagePerTier * cannonTier) * m("cannons"),
		reload = s.reloadBase - s.reloadPerTier * cannonTier,
		barrels = 1 + math.floor((cannonTier - 1) / 4),
		cannonRange = s.cannonRangeBase + s.cannonRangePerTier * cannonTier,
		harpoonRange = harpoonRange,
		harpoonCooldown = s.harpoonCooldown,
		breachRange = harpoonRange * s.breachRangeMul,
		breachCooldown = s.breachCooldown,
		breachDamage = s.breachDamageBase + s.breachDamagePerTier * t("harpoon"),
		lootMul = (1 + s.holdPerTier * (t("hold") - 1)) * m("hold"),
	}
end

-- Sustained cannon damage per second with every barrel firing on cooldown.
function Economy.cannonDps(stats: Stats): number
	return stats.cannonDamage * stats.barrels / stats.reload
end

-- Price of the next step for a module. Past MaxTier the price is a mastery star.
function Economy.nextPrice(cfg: any, tier: number, masteryStars: number?): Price
	local u = cfg.Upgrade
	if tier >= cfg.MaxTier then
		local n = masteryStars or 0
		return {
			scrap = math.floor(u.MasteryBaseScrap * u.MasteryGrowth ^ n),
			cores = u.MasteryCores + n,
			mastery = true,
		}
	end
	local scrap = math.floor(u.BaseScrap * u.Growth ^ (tier - 1))
	local cores = 0
	if tier >= u.CoresFromTier then
		cores = u.CoresPerStep * (tier - u.CoresFromTier + 1)
	end
	return { scrap = scrap, cores = cores, mastery = false }
end

-- Total scrap + cores to take every module from tier 1 to MaxTier (the finite part of content).
function Economy.totalContentCost(cfg: any): Price
	local scrap, cores = 0, 0
	for t = 1, cfg.MaxTier - 1 do
		local p = Economy.nextPrice(cfg, t)
		scrap += p.scrap
		cores += p.cores
	end
	return { scrap = scrap * #cfg.Modules, cores = cores * #cfg.Modules, mastery = false }
end

export type Access = { ok: boolean, reason: string? }

-- accountDay is 1-based (day 1 = first play day).
function Economy.sectorAccess(cfg: any, sectorId: string, tiers: Tiers, renownLevel: number, accountDay: number): Access
	local sector = cfg.Sectors[sectorId]
	if not sector then
		return { ok = false, reason = "Unknown sector" }
	end
	if accountDay < sector.unlockDay then
		return { ok = false, reason = string.format("Opens on day %d", sector.unlockDay) }
	end
	if renownLevel < sector.minRenown then
		return { ok = false, reason = string.format("Needs Renown %d", sector.minRenown) }
	end
	local gear = Economy.gearScore(cfg, tiers)
	if gear < sector.minGear then
		return { ok = false, reason = string.format("Needs gear score %d (you: %d)", sector.minGear, gear) }
	end
	return { ok = true }
end

-- Best sector this player may enter (highest order that is open).
function Economy.bestSector(cfg: any, tiers: Tiers, renownLevel: number, accountDay: number): string
	local best = cfg.SectorOrder[1]
	for _, id in cfg.SectorOrder do
		if Economy.sectorAccess(cfg, id, tiers, renownLevel, accountDay).ok then
			best = id
		end
	end
	return best
end

return Economy
