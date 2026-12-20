--!strict
-- Ranks, crate values, mutation rolls (with pity), bank payouts and fees.
-- Pure: config tables and randomness are passed in.

export type Crate = {
	value: number,
	material: string,
	qty: number,
	mutation: string?,
	zone: string,
}
export type Mutation = { id: string, name: string, weight: number, mult: number, color: { number }, zone: string? }
export type Payout = { gleam: number, xp: number, materials: { [string]: number }, mutated: number }

local Economy = {}

-- XP needed to go from `rank` to `rank + 1`.
-- Geometric early (fast first ranks), linear past RankSoftCap so a week-4 player
-- still ranks up every couple of sessions.
function Economy.xpToNext(econ: any, rank: number): number
	local soft = econ.RankSoftCap or math.huge
	local r = math.min(rank, soft)
	local need = econ.RankBaseXp * econ.RankGrowth ^ (r - 1)
	if rank > soft then
		need *= 1 + (rank - soft) * (econ.RankLinear or 0)
	end
	return math.floor(need)
end

-- Returns rank, xp into that rank, xp needed for the next rank.
function Economy.rankFromXp(econ: any, xp: number): (number, number, number)
	local rank, rem = 1, math.max(0, xp)
	while rank < econ.MaxRank do
		local need = Economy.xpToNext(econ, rank)
		if rem < need then
			return rank, rem, need
		end
		rem -= need
		rank += 1
	end
	return econ.MaxRank, rem, Economy.xpToNext(econ, econ.MaxRank)
end

function Economy.totalXpForRank(econ: any, rank: number): number
	local total = 0
	for r = 1, rank - 1 do
		total += Economy.xpToNext(econ, r)
	end
	return total
end

-- Mutation roll with a pity timer. `roll` returns uniform [0,1).
-- `featured` (weekly charter) triples one mutation's weight.
function Economy.rollMutation(
	mut: any,
	roll: () -> number,
	zoneId: string,
	surge: boolean,
	pity: number,
	featured: string?
): (Mutation?, number)
	local chance = mut.BaseChance * (if surge then mut.SurgeMultiplier else 1)
	local limit = if surge then mut.SurgePityCrates else mut.PityCrates
	local hit = (pity + 1 >= limit) or (roll() < chance)
	if not hit then
		return nil, pity + 1
	end
	local pool: { Mutation } = {}
	local total = 0
	for _, m in mut.List :: { Mutation } do
		if m.zone == nil or m.zone == zoneId then
			table.insert(pool, m)
			total += m.weight * (if m.id == featured then 3 else 1)
		end
	end
	local pick = roll() * total
	for _, m in pool do
		pick -= m.weight * (if m.id == featured then 3 else 1)
		if pick <= 0 then
			return m, 0
		end
	end
	return pool[#pool], 0
end

function Economy.findMutation(mut: any, id: string?): Mutation?
	if id == nil then
		return nil
	end
	for _, m in mut.List :: { Mutation } do
		if m.id == id then
			return m
		end
	end
	return nil
end

-- Builds the crate a grapple hauls in. `roll` picks the material.
function Economy.makeCrate(cfg: any, zone: any, roll: () -> number, mutation: Mutation?, surge: boolean): Crate
	local mats = zone.materials :: { string }
	-- Earlier entries in a zone's list are more common.
	local weights, total = {}, 0
	for i = 1, #mats do
		local w = 1 / i
		weights[i] = w
		total += w
	end
	local pick = roll() * total
	local material = mats[#mats]
	for i, w in weights do
		pick -= w
		if pick <= 0 then
			material = mats[i]
			break
		end
	end
	local mult = if mutation then mutation.mult else 1
	local value = zone.crateValue * mult * (if surge then cfg.Economy.SurgeValueMultiplier else 1)
	return {
		value = math.floor(value + 0.5),
		material = material,
		qty = if mutation then 3 else 1,
		mutation = if mutation then mutation.id else nil,
		zone = zone.id,
	}
end

-- Banking converts the hold. `crewPlayers` = other real players aboard (co-play bonus).
function Economy.bankPayout(econ: any, crates: { Crate }, crewPlayers: number): Payout
	local sum, mutated = 0, 0
	local materials: { [string]: number } = {}
	for _, c in crates do
		sum += c.value
		materials[c.material] = (materials[c.material] or 0) + c.qty
		if c.mutation then
			mutated += 1
		end
	end
	local crew = math.clamp(crewPlayers, 0, econ.CrewBonusMax)
	local mult = (1 + econ.BankBonus) * (1 + econ.CrewBonusPerPlayer * crew)
	local gleam = math.floor(sum * mult)
	return { gleam = gleam, xp = math.floor(gleam * econ.XpPerGleam), materials = materials, mutated = mutated }
end

-- What a crewmate aboard someone else's ship earns when the captain banks.
function Economy.crewShare(econ: any, captainGleam: number): number
	return math.floor(captainGleam * econ.CrewBonusPerPlayer * 2)
end

-- Docks repair a sunk ship for a small fee, never more than you have.
function Economy.repairFee(shipCfg: any, hullLevel: number, balance: number): number
	local fee = shipCfg.RepairFeeBase + shipCfg.RepairFeePerHull * (hullLevel - 1)
	return math.clamp(fee, 0, math.max(0, balance))
end

function Economy.renownCost(econ: any, renown: number): number
	return math.floor(econ.RenownCostBase * econ.RenownGrowth ^ renown)
end

-- Module names that unlock at exactly this rank (the "next unlock" label).
function Economy.unlocksAtRank(cfg: any, rank: number): { string }
	local out = {}
	for _, kind in cfg.ModuleKinds :: { string } do
		for _, lvl in cfg.Ship[kind] :: { any } do
			if lvl.rank == rank then
				table.insert(out, lvl.name)
			end
		end
	end
	return out
end

-- Gleam value of a crate list (for UI and sink accounting).
function Economy.holdValue(crates: { Crate }): number
	local s = 0
	for _, c in crates do
		s += c.value
	end
	return s
end

return Economy
