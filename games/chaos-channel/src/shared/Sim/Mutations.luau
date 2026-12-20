--!strict
-- Outfit rolls: rarity-weighted outfit pick plus a rare mutation roll with a pity timer.
-- Deps: an Rng object (see Rng.luau) is passed in; nothing is required by path.

export type Mutation = { id: string, name: string, oneIn: number, valueMult: number, color: { number } }
export type Outfit = { name: string, rarity: string, color: { number }, hat: string }
type RngLike = { next: (any) -> number }

export type RollCfg = {
	Outfits: { [string]: Outfit },
	CratePool: { string },
	RarityWeights: { [string]: number },
	RarityValue: { [string]: number },
	Mutations: { Mutation },
	PityRolls: number,
}

export type Item = { outfit: string, mutation: string? }

local Mutations = {}

function Mutations.find(list: { Mutation }, id: string?): Mutation?
	if id == nil then
		return nil
	end
	for _, m in list do
		if m.id == id then
			return m
		end
	end
	return nil
end

-- Picks an outfit id from the crate pool. Each rarity's weight is shared by its members.
function Mutations.rollOutfit(cfg: RollCfg, rng: RngLike, luck: number?): string
	local counts: { [string]: number } = {}
	for _, id in cfg.CratePool do
		local r = cfg.Outfits[id].rarity
		counts[r] = (counts[r] or 0) + 1
	end
	local boost = luck or 1
	local total = 0
	local weights: { number } = {}
	for i, id in cfg.CratePool do
		local r = cfg.Outfits[id].rarity
		local w = cfg.RarityWeights[r] / counts[r]
		if r ~= "Common" then
			w *= boost
		end
		weights[i] = w
		total += w
	end
	local x = rng:next() * total
	for i, w in weights do
		x -= w
		if x < 0 then
			return cfg.CratePool[i]
		end
	end
	return cfg.CratePool[#cfg.CratePool]
end

-- Rolls a mutation. Rarest first; luck divides "1 in N". `pity` counts rolls since the last mutation;
-- reaching PityRolls guarantees the most common mutation. Returns (mutationId?, newPity).
function Mutations.rollMutation(cfg: RollCfg, rng: RngLike, pity: number, luck: number?): (string?, number)
	local boost = luck or 1
	for _, m in cfg.Mutations do
		if rng:next() < boost / m.oneIn then
			return m.id, 0
		end
	end
	if pity + 1 >= cfg.PityRolls then
		return cfg.Mutations[#cfg.Mutations].id, 0
	end
	return nil, pity + 1
end

function Mutations.rollItem(cfg: RollCfg, rng: RngLike, pity: number, luck: number?): (Item, number)
	local outfit = Mutations.rollOutfit(cfg, rng, luck)
	local mutation, newPity = Mutations.rollMutation(cfg, rng, pity, luck)
	return { outfit = outfit, mutation = mutation }, newPity
end

-- Coin value used by the merchant buy-back and trade fairness hints.
function Mutations.value(cfg: RollCfg, item: Item): number
	local o = cfg.Outfits[item.outfit]
	local base = if o then cfg.RarityValue[o.rarity] or 10 else 10
	local m = Mutations.find(cfg.Mutations, item.mutation)
	return math.floor(base * (if m then m.valueMult else 1))
end

-- Server-wide announcements are reserved for mutations rarer than this.
function Mutations.isAnnounceWorthy(cfg: RollCfg, item: Item): boolean
	local m = Mutations.find(cfg.Mutations, item.mutation)
	local o = cfg.Outfits[item.outfit]
	return (m ~= nil and m.oneIn >= 40) or (o ~= nil and o.rarity == "Legendary")
end

function Mutations.label(cfg: RollCfg, item: Item): string
	local o = cfg.Outfits[item.outfit]
	local name = if o then o.name else item.outfit
	local m = Mutations.find(cfg.Mutations, item.mutation)
	return if m then `{m.name} {name}` else name
end

return Mutations
