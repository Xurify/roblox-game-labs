--!strict
-- Loot rolls: crates, raiders, caravans, flotsam. Relics may roll a mutation with a pity timer.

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
export type RngLike = {
	float: () -> number,
	range: (number, number) -> number,
	int: (number, number) -> number,
	chance: (number) -> boolean,
	weighted: ({ number }) -> number,
}
-- Pity counter lives on the profile so it survives voyages and rejoin.
export type PityState = { sinceMutation: number, serial: number }

local Loot = {}

function Loot.emptyDrop(): Drop
	return { scrap = 0, cores = 0, rawGlass = 0, relics = {}, xp = 0 }
end

function Loot.merge(into: Drop, add: Drop)
	into.scrap += add.scrap
	into.cores += add.cores
	into.rawGlass += add.rawGlass
	into.xp += add.xp
	for _, r in add.relics do
		table.insert(into.relics, r)
	end
end

function Loot.dropValue(drop: Drop): number
	local v = drop.scrap + drop.cores * 60 + drop.rawGlass * 25
	for _, r in drop.relics do
		v += r.value
	end
	return v
end

-- mutationMul: >1 during Glass Rain or in the vault.
function Loot.rollRelic(
	cfg: any,
	rng: RngLike,
	sectorId: string,
	pity: PityState,
	mutationMul: number?,
	ownerTag: string?
): Relic
	local L = cfg.Loot
	local weights = {}
	for i, r in L.Rarities do
		weights[i] = r.weight
	end
	local rarity = L.Rarities[rng.weighted(weights)]
	local name = L.RelicNames[rng.int(1, #L.RelicNames)]
	local sector = cfg.Sectors[sectorId]
	local value = rarity.value * (sector and sector.lootMul or 1)
	local mutation: string? = nil
	pity.sinceMutation += 1
	local chance = L.MutationChance * (mutationMul or 1)
	if pity.sinceMutation >= L.MutationPity or rng.chance(chance) then
		local mw = {}
		for i, m in L.Mutations do
			mw[i] = m.weight
		end
		local m = L.Mutations[rng.weighted(mw)]
		mutation = m.id
		value *= m.mul
		pity.sinceMutation = 0
	end
	pity.serial += 1
	return {
		id = string.format("%s-%d-%d", ownerTag or "r", pity.serial, rng.int(1000, 9999)),
		name = name,
		rarity = rarity.id,
		mutation = mutation,
		value = math.floor(value),
		sector = sectorId,
	}
end

local function scrapRoll(rng: RngLike, range: { number }, mul: number): number
	return math.floor(rng.range(range[1], range[2]) * mul + 0.5)
end

export type Source = "crate" | "flotsam" | "raider" | "caravan" | "vault"

function Loot.roll(
	cfg: any,
	rng: RngLike,
	source: Source,
	sectorId: string,
	lootMul: number,
	pity: PityState,
	mutationMul: number?,
	ownerTag: string?
): Drop
	local L = cfg.Loot
	local sector = cfg.Sectors[sectorId]
	local sMul = (sector and sector.lootMul or 1) * lootMul
	local drop = Loot.emptyDrop()
	local relicChance = 0
	local relicCount = 0
	if source == "crate" then
		drop.scrap = scrapRoll(rng, L.CrateScrap, sMul)
		drop.xp = cfg.Xp.Crate
		local coreRoll = sector and sector.coresPerCrate or 0
		drop.cores = math.floor(coreRoll) + (if rng.chance(coreRoll % 1) then 1 else 0)
		if rng.chance(L.RawGlassChance) then
			drop.rawGlass = 1
		end
		relicChance = L.RelicChance
	elseif source == "flotsam" then
		drop.scrap = scrapRoll(rng, L.FlotsamScrap, sMul)
		drop.xp = cfg.Xp.Flotsam
	elseif source == "raider" then
		drop.scrap = scrapRoll(rng, L.RaiderScrap, sMul)
		drop.xp = cfg.Xp.RaiderSunk
		relicChance = L.RaiderRelicChance
	elseif source == "caravan" then
		drop.scrap = scrapRoll(rng, L.CaravanScrap, sMul)
		drop.cores = L.CaravanCores
		drop.rawGlass = 2
		drop.xp = cfg.Xp.Caravan
		relicCount = L.CaravanRelics
	elseif source == "vault" then
		drop.scrap = scrapRoll(rng, L.CrateScrap, sMul * 2)
		drop.cores = cfg.Dungeon.VaultCoresPerCrate
		drop.rawGlass = 1
		drop.xp = cfg.Xp.Crate * 2
		relicCount = 1
	end
	if relicChance > 0 and rng.chance(relicChance) then
		relicCount += 1
	end
	for _ = 1, relicCount do
		local relic = Loot.rollRelic(cfg, rng, sectorId, pity, mutationMul, ownerTag)
		if relic.mutation then
			drop.xp += cfg.Xp.Mutation
		end
		table.insert(drop.relics, relic)
	end
	return drop
end

function Loot.mutationInfo(cfg: any, id: string?): any
	if not id then
		return nil
	end
	for _, m in cfg.Loot.Mutations do
		if m.id == id then
			return m
		end
	end
	return nil
end

return Loot
