--!strict
-- Salvage rolls: mutated blocks with a pity timer. Pure: rng injected.

export type MutWeight = { id: string, weight: number }
export type LootCfg = { MutationChance: number, StormChanceMult: number, PityRolls: number, RaidMutationChance: number }

export type Drop = {
	kind: string, -- "mutation" | "scrap"
	block: string?,
	mut: string?,
	scrap: number,
	rare: boolean,
}

local Loot = {}

function Loot.pickMutation(muts: { MutWeight }, rng: () -> number, featured: string?): string
	local total = 0
	for _, m in muts do
		total += m.weight * (if m.id == featured then 2 else 1)
	end
	local roll = rng() * total
	for _, m in muts do
		roll -= m.weight * (if m.id == featured then 2 else 1)
		if roll <= 0 then
			return m.id
		end
	end
	return muts[#muts].id
end

-- One salvage roll. Returns the drop and the new pity counter.
function Loot.roll(
	cfg: LootCfg,
	muts: { MutWeight },
	blockPool: { string },
	pity: number,
	rng: () -> number,
	opts: { storm: boolean, raid: boolean, forceMutation: boolean, featured: string? }
): (Drop, number)
	local chance = if opts.raid then cfg.RaidMutationChance else cfg.MutationChance
	if opts.storm then
		chance *= cfg.StormChanceMult
	end
	local hit = opts.forceMutation or pity + 1 >= cfg.PityRolls or rng() < chance
	if hit and #blockPool > 0 then
		local block = blockPool[math.clamp(math.floor(rng() * #blockPool) + 1, 1, #blockPool)]
		local mut = Loot.pickMutation(muts, rng, opts.featured)
		return { kind = "mutation", block = block, mut = mut, scrap = 0, rare = true }, 0
	end
	return { kind = "scrap", scrap = 20 + math.floor(rng() * 40), rare = false }, pity + 1
end

return Loot
