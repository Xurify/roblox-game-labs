--!strict
-- Rare mutation rolls on trophies (and on the monster at match start). A pity counter
-- guarantees one within PityRolls tries; the Blood Moon triples the odds; the weekly
-- featured mutation counts double in the weighted pick.

local Mutation = {}

export type Roll = { mutation: string?, pity: number, pityHit: boolean }

function Mutation.chance(cfg: any, bloodMoon: boolean): number
	local m = cfg.Mutations
	return m.BaseChance * (if bloodMoon then m.BloodMoonMult else 1)
end

function Mutation.pick(cfg: any, u: number, featured: string?): string
	local list = cfg.Mutations.List
	local total = 0
	for _, e in list do
		total += e.Weight * (if e.Id == featured then 2 else 1)
	end
	local x = u * total
	for _, e in list do
		x -= e.Weight * (if e.Id == featured then 2 else 1)
		if x < 0 then
			return e.Id
		end
	end
	return list[#list].Id
end

-- `rng` is a function returning [0, 1). `pity` is the player's rolls since the last mutation.
function Mutation.roll(cfg: any, rng: () -> number, pity: number, bloodMoon: boolean, featured: string?): Roll
	local nextPity = pity + 1
	local forced = nextPity >= cfg.Mutations.PityRolls
	if forced or rng() < Mutation.chance(cfg, bloodMoon) then
		return { mutation = Mutation.pick(cfg, rng(), featured), pity = 0, pityHit = forced }
	end
	return { mutation = nil, pity = nextPity, pityHit = false }
end

function Mutation.color(cfg: any, id: string): { number }
	for _, e in cfg.Mutations.List do
		if e.Id == id then
			return e.Color
		end
	end
	return { 1, 1, 1 }
end

return Mutation
