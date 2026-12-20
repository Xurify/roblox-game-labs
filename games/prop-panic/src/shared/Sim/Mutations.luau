--!strict
-- Rare form rolls ("Golden Teapot") with a pity timer. Pure; rng injected.

export type PityState = { dry: number }
export type Rng = { next: (self: any) -> number }

local Mutations = {}

function Mutations.pickWeighted(list: { { id: string, weight: number } }, roll: number): string
	local total = 0
	for _, e in list do
		total += e.weight
	end
	local target = roll * total
	for _, e in list do
		target -= e.weight
		if target < 0 then
			return e.id
		end
	end
	return list[#list].id
end

-- Returns the mutation id, or nil. Mutates pity.dry.
function Mutations.roll(
	cfg: any,
	rng: Rng,
	pity: PityState,
	kind: string,
	featuredKind: string?,
	force: boolean?
): string?
	local m = cfg.Mutations
	local chance = m.HitChance
	if featuredKind ~= nil and featuredKind == kind then
		chance *= m.FeaturedKindBoost
	end
	local hit = force == true or pity.dry + 1 >= m.PityAfter or rng:next() < chance
	if not hit then
		pity.dry += 1
		return nil
	end
	pity.dry = 0
	return Mutations.pickWeighted(m.List, rng:next())
end

function Mutations.displayName(cfg: any, mutation: string, kind: string): string
	local name = mutation
	for _, s in cfg.Skins do
		if s.id == mutation then
			name = s.name
		end
	end
	return name .. " " .. kind
end

return Mutations
