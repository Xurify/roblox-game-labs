--!strict
-- Mutation rolls with a pity timer. Fever multiplies rare odds; a catalyst skips commons.

local Rolls = {}

function Rolls.mutation(roll: number, pity: number, cfg: any, fever: boolean?, catalyst: boolean?): (any, number)
	local list = cfg.Mutations
	if pity + 1 >= cfg.Temper.PityRolls then
		-- Pity: force the first rare, scaled by roll among rares.
		local rares = {}
		for _, m in list do
			if m.rare then
				table.insert(rares, m)
			end
		end
		return rares[math.clamp(math.floor(roll * #rares) + 1, 1, #rares)], 0
	end
	local total = 0
	local weights = {}
	for i, m in list do
		local w = m.weight
		if m.rare and fever then
			w *= cfg.Temper.FeverRareMult
		end
		if catalyst and (m.id == "none" or m.id == "tempered") then
			w = 0
		end
		weights[i] = w
		total += w
	end
	local pick = roll * total
	for i, m in list do
		pick -= weights[i]
		if pick < 0 then
			return m, if m.rare then 0 else pity + 1
		end
	end
	local last = list[#list]
	return last, 0
end

function Rolls.byId(id: string?, cfg: any): any
	for _, m in cfg.Mutations do
		if m.id == id then
			return m
		end
	end
	return nil
end

function Rolls.temperCost(level: number, cfg: any): number
	return math.floor(cfg.Temper.BaseCost + cfg.Temper.CostPerLevel * level ^ 1.5)
end

return Rolls
