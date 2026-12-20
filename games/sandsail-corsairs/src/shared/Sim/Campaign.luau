--!strict
-- Multi-day player model for the economy spec and the Tester Panel's "jump to stage" presets.
-- A simulated player plays voyages until the day's minutes run out, banks loot, runs the
-- refinery overnight and buys the cheapest upgrade it can afford (greedy, like most players).

export type DaySnapshot = {
	day: number,
	voyages: number,
	extractions: number,
	scrap: number,
	cores: number,
	gear: number,
	level: number,
	sector: string,
	maxed: boolean,
	nextPrice: number,
	minScrap: number,
	minCores: number,
	incomePerVoyage: number,
}
export type Options = {
	minutesPerDay: number,
	days: number,
	seed: number,
	skill: number,
	humans: number?,
}

local Campaign = {}

-- Sector a player would pick: the highest one that is open and that their gear can handle.
function Campaign.pickSector(cfg: any, Economy: any, tiers: { [string]: number }, level: number, day: number): string
	local pick = cfg.SectorOrder[1]
	local avg = Economy.gearScore(cfg, tiers) / #cfg.Modules
	for _, id in cfg.SectorOrder do
		local s = cfg.Sectors[id]
		if Economy.sectorAccess(cfg, id, tiers, level, day).ok and avg >= s.recommendTier then
			pick = id
		end
	end
	return pick
end

function Campaign.cheapestUpgrade(cfg: any, Economy: any, p: any): (string?, any)
	local bestId: string? = nil
	local bestPrice: any = nil
	for _, id in cfg.Modules do
		local price = Economy.nextPrice(cfg, p.tiers[id], p.mastery[id])
		if bestPrice == nil or price.scrap < bestPrice.scrap then
			bestId, bestPrice = id, price
		end
	end
	return bestId, bestPrice
end

function Campaign.allMaxed(cfg: any, p: any): boolean
	for _, id in cfg.Modules do
		if p.tiers[id] < cfg.MaxTier then
			return false
		end
	end
	return true
end

function Campaign.spend(cfg: any, deps: any, p: any): number
	local bought = 0
	while true do
		local id, price = Campaign.cheapestUpgrade(cfg, deps.Economy, p)
		if not id or p.scrap < price.scrap or p.cores < price.cores then
			break
		end
		deps.Hangar.tryUpgrade(cfg, deps.Economy, p, id)
		bought += 1
	end
	return bought
end

-- deps: Economy, Loot, Director, Hangar, Voyage, Rng
function Campaign.run(cfg: any, deps: any, o: Options): ({ DaySnapshot }, any)
	local Hangar, Voyage, Economy = deps.Hangar, deps.Voyage, deps.Economy
	local rng = deps.Rng.new(o.seed)
	local p = Hangar.new(cfg, 0)
	local snapshots: { DaySnapshot } = {}
	local humans = o.humans or 1
	local minScrap, minCores = 0, 0
	for day = 1, o.days do
		local now = (day - 1) * 86400
		Hangar.claimRefinery(cfg, p, now)
		local budget = o.minutesPerDay * 60
		local voyages, extractions, income = 0, 0, 0
		local sector = cfg.SectorOrder[1]
		while budget >= cfg.Pacing.HubBetweenVoyages + 600 do
			local level = Hangar.levelInfo(cfg, p.xp).level
			sector = Campaign.pickSector(cfg, Economy, p.tiers, level, day)
			local r = Voyage.simulate(cfg, deps, {
				sector = sector,
				tiers = p.tiers,
				mastery = p.mastery,
				humans = humans,
				bots = Voyage.crewBots(cfg, humans),
				skill = math.clamp(o.skill + rng.range(-0.15, 0.15), 0, 1),
				rng = rng,
				pity = p.pity,
				canBreach = level >= cfg.Renown.BreachLevel,
				ownerTag = "sim",
			})
			p.xp += r.cargo.xp -- renown is earned live and never at risk
			local before = p.scrap
			local settlement = Hangar.settle(cfg, p, r.cargo, r.outcome, humans)
			if settlement.outcome == "extracted" then
				extractions += 1
			end
			-- relics: a casual player sells them for scrap at the trading post's floor price
			for i = #p.relics, 1, -1 do
				Hangar.sellRelic(p, p.relics[i].id)
			end
			income += p.scrap - before
			voyages += 1
			budget -= r.duration + cfg.Pacing.HubBetweenVoyages
			Campaign.spend(cfg, deps, p)
			minScrap = math.min(minScrap, p.scrap)
			minCores = math.min(minCores, p.cores)
		end
		-- each 2 h merchant window the player sees: buy the core bundle if affordable
		local windows = math.max(1, math.ceil(o.minutesPerDay / 120))
		for w = 1, windows do
			local offer = deps.Merchant.stock(cfg, deps.Rng, day * 12 + w)[1]
			if p.scrap >= offer.price then
				p.scrap -= offer.price
				p.cores += offer.qty
				Campaign.spend(cfg, deps, p)
			end
		end
		-- overnight: queue the furnace before logging off
		local queued = true
		while queued do
			queued = Hangar.startRefine(cfg, p, now + o.minutesPerDay * 60)
		end
		local _, price = Campaign.cheapestUpgrade(cfg, Economy, p)
		table.insert(snapshots, {
			day = day,
			voyages = voyages,
			extractions = extractions,
			scrap = p.scrap,
			cores = p.cores,
			gear = Economy.gearScore(cfg, p.tiers),
			level = Hangar.levelInfo(cfg, p.xp).level,
			sector = sector,
			maxed = Campaign.allMaxed(cfg, p),
			nextPrice = price.scrap,
			minScrap = minScrap,
			minCores = minCores,
			incomePerVoyage = if voyages > 0 then income / voyages else 0,
		})
	end
	return snapshots, p
end

return Campaign
