--!strict
-- Rare spell mutations with a pity timer. Randomness is injected as a 0..1 roll.

export type Mutation = { name: string, color: { number }, bonus: string }
export type Cfg = { BaseChance: number, PityRolls: number, List: { Mutation } }

local Mutations = {}

-- Returns the mutation (or nil) and the new pity counter. `pick` chooses which mutation (0..1).
function Mutations.roll(cfg: Cfg, pity: number, chanceRoll: number, pick: number): (Mutation?, number)
	local nextPity = pity + 1
	local chance = cfg.BaseChance + (nextPity / cfg.PityRolls) * cfg.BaseChance -- soft ramp
	if chanceRoll < chance or nextPity >= cfg.PityRolls then
		local index = math.clamp(math.floor(pick * #cfg.List) + 1, 1, #cfg.List)
		return cfg.List[index], 0
	end
	return nil, nextPity
end

function Mutations.find(cfg: Cfg, name: string?): Mutation?
	for _, m in cfg.List do
		if m.name == name then
			return m
		end
	end
	return nil
end

return Mutations
