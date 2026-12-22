--!strict
-- Renown -> archipelago islands, gauntlet mastery and attunement costs, awakening gate.
-- Pure: config and profile are passed in.

local Progression = {}

export type Island = { name: string, renown: number, perk: string }
export type Cfg = {
	Islands: { Island },
	RiftIsle: { base: number, step: number, exponent: number },
	Mastery: { XpBase: number, XpExponent: number, AttuneShardBase: number, AttuneShardExponent: number },
	Combat: { MasteryDamagePerLevel: number, MasteryDamageCapLevel: number },
	Awakening: { UnlockDay: number, MinIsland: number, TrialShards: number },
	Gauntlets: { [string]: { cost: number, island: number } },
	GauntletOrder: { string },
}

-- Islands 1..#Islands are hand-made; past them, Rift Isles keep going forever.
function Progression.threshold(cfg: Cfg, index: number): number
	if index <= #cfg.Islands then
		return cfg.Islands[index].renown
	end
	local n = index - #cfg.Islands
	return math.floor(cfg.RiftIsle.base + cfg.RiftIsle.step * n ^ cfg.RiftIsle.exponent)
end

function Progression.islandName(cfg: Cfg, index: number): string
	if index <= #cfg.Islands then
		return cfg.Islands[index].name
	end
	return `Rift Isle {index - #cfg.Islands}`
end

function Progression.islandIndex(cfg: Cfg, renown: number): number
	local i = 1
	while Progression.threshold(cfg, i + 1) <= renown do
		i += 1
	end
	return i
end

-- Fraction of the way from the current island to the next one, plus the next index.
function Progression.progress(cfg: Cfg, renown: number): (number, number)
	local i = Progression.islandIndex(cfg, renown)
	local lo, hi = Progression.threshold(cfg, i), Progression.threshold(cfg, i + 1)
	return (renown - lo) / (hi - lo), i + 1
end

-- The next chain worth chasing after a best of `best`: 3, 5, 8, 12, then every four.
function Progression.nextMark(best: number): number
	for _, m in { 3, 5, 8, 12 } do
		if best < m then
			return m
		end
	end
	return (best // 4 + 1) * 4
end

function Progression.xpForLevel(cfg: Cfg, level: number): number
	return math.floor(cfg.Mastery.XpBase * level ^ cfg.Mastery.XpExponent)
end

function Progression.attuneCost(cfg: Cfg, level: number): number
	return math.floor(cfg.Mastery.AttuneShardBase * level ^ cfg.Mastery.AttuneShardExponent)
end

function Progression.damageMultiplier(cfg: Cfg, level: number): number
	local capped = math.min(level, cfg.Combat.MasteryDamageCapLevel) - 1
	return 1 + capped * cfg.Combat.MasteryDamagePerLevel
end

function Progression.accountDay(firstJoin: number, now: number): number
	return math.floor(math.max(0, now - firstJoin) / 86400) + 1
end

export type ProfileLike = {
	shards: number,
	renown: number,
	awakened: boolean,
	firstJoin: number,
	gauntlets: { [string]: { owned: boolean, xp: number, level: number, mutation: string? } },
}

function Progression.canAttune(cfg: Cfg, p: ProfileLike, element: string): (boolean, string)
	local g = p.gauntlets[element]
	if not g or not g.owned then
		return false, "You do not own that gauntlet yet."
	end
	if g.xp < Progression.xpForLevel(cfg, g.level) then
		return false, "Cast it more to master it first."
	end
	local short = Progression.attuneCost(cfg, g.level) - p.shards
	if short > 0 then
		return false, `You need {short} more shards.`
	end
	return true, "ok"
end

function Progression.attune(cfg: Cfg, p: ProfileLike, element: string): boolean
	local ok = Progression.canAttune(cfg, p, element)
	if not ok then
		return false
	end
	local g = p.gauntlets[element]
	p.shards -= Progression.attuneCost(cfg, g.level)
	g.xp -= Progression.xpForLevel(cfg, g.level)
	g.level += 1
	return true
end

function Progression.canBuy(cfg: Cfg, p: ProfileLike, element: string): (boolean, string)
	local def = cfg.Gauntlets[element]
	local g = p.gauntlets[element]
	if not def or not g then
		return false, "That gauntlet does not exist."
	end
	if g.owned then
		return false, "You already own it."
	end
	if Progression.islandIndex(cfg, p.renown) < def.island then
		return false, `It is sold once you reach {Progression.islandName(cfg, def.island)}.`
	end
	if p.shards < def.cost then
		return false, `You need {def.cost - p.shards} more shards.`
	end
	return true, "ok"
end

function Progression.buy(cfg: Cfg, p: ProfileLike, element: string): boolean
	if not Progression.canBuy(cfg, p, element) then
		return false
	end
	p.shards -= cfg.Gauntlets[element].cost
	p.gauntlets[element].owned = true
	return true
end

function Progression.awakeningOpen(cfg: Cfg, p: ProfileLike, now: number): (boolean, string)
	if p.awakened then
		return false, "You have already beaten your echo."
	end
	local day = Progression.accountDay(p.firstJoin, now)
	if day < cfg.Awakening.UnlockDay then
		local wait = cfg.Awakening.UnlockDay - day
		return false, if wait == 1 then "Your echo wakes tomorrow." else `Your echo wakes in {wait} days.`
	end
	if Progression.islandIndex(cfg, p.renown) < cfg.Awakening.MinIsland then
		return false, `Your echo waits at {Progression.islandName(cfg, cfg.Awakening.MinIsland)}.`
	end
	return true, "ok"
end

-- Finite content: every gauntlet owned at the damage-cap level, every hand-made island, awakened.
function Progression.finiteContentDone(cfg: Cfg, p: ProfileLike): boolean
	if not p.awakened or Progression.islandIndex(cfg, p.renown) < #cfg.Islands then
		return false
	end
	for _, e in cfg.GauntletOrder do
		local g = p.gauntlets[e]
		if not g.owned or g.level < cfg.Combat.MasteryDamageCapLevel then
			return false
		end
	end
	return true
end

-- The next concrete goal a player can chase, for HUD and the economy spec.
function Progression.nextGoal(cfg: Cfg, p: ProfileLike): string
	for _, e in cfg.GauntletOrder do
		if not p.gauntlets[e].owned then
			return `Buy the {e} gauntlet`
		end
	end
	local _, nextIsland = Progression.progress(cfg, p.renown)
	local lowest, lowestLevel = nil :: string?, math.huge
	for _, e in cfg.GauntletOrder do
		if p.gauntlets[e].level < lowestLevel then
			lowest, lowestLevel = e, p.gauntlets[e].level
		end
	end
	if lowest and lowestLevel < cfg.Combat.MasteryDamageCapLevel then
		return `Attune {lowest} to level {lowestLevel + 1}`
	end
	return `Reach {Progression.islandName(cfg, nextIsland)}`
end

return Progression
