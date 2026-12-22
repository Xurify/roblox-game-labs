--!strict
-- Levels, budgets, unlock gates and the calendar layer (account day).

local Progression = {}

export type LevelInfo = { level: number, into: number, need: number, progress: number, stars: number }

function Progression.xpToNext(level: number, cfg: any): number
	local L = math.min(level, cfg.Xp.LevelCap)
	return math.floor(cfg.Xp.Base * L ^ cfg.Xp.Exp)
end

function Progression.info(totalXp: number, cfg: any): LevelInfo
	local level, rest = 1, math.max(0, totalXp)
	while level < cfg.Xp.LevelCap do
		local need = Progression.xpToNext(level, cfg)
		if rest < need then
			return { level = level, into = rest, need = need, progress = rest / need, stars = 0 }
		end
		rest -= need
		level += 1
	end
	-- Past the cap: endless Mastery stars, one per cap-sized bar.
	local need = Progression.xpToNext(cfg.Xp.LevelCap, cfg)
	local stars = math.floor(rest / need)
	local into = rest - stars * need
	return { level = level, into = into, need = need, progress = into / need, stars = stars }
end

function Progression.xpForLevel(level: number, cfg: any): number
	local total = 0
	for l = 1, level - 1 do
		total += Progression.xpToNext(l, cfg)
	end
	return total
end

function Progression.budget(level: number, cfg: any): { weight: number, power: number }
	local b = cfg.Budget
	return {
		weight = math.min(b.MaxWeight, b.BaseWeight + math.floor(b.WeightPerLevel * (level - 1))),
		power = math.min(b.MaxPower, b.BasePower + math.floor(b.PowerPerLevel * (level - 1))),
	}
end

function Progression.accountDay(firstJoin: number, now: number): number
	return math.floor(math.max(0, now - firstJoin) / 86400) + 1
end

function Progression.unlocked(level: number, day: number, cfg: any): ({ [string]: boolean }, { string })
	local set: { [string]: boolean } = {}
	local list: { string } = {}
	for _, id in cfg.PartOrder do
		local def = cfg.Parts[id]
		if level >= def.unlockLevel and day >= (def.unlockDay or 1) then
			set[id] = true
			table.insert(list, id)
		end
	end
	return set, list
end

function Progression.bossOpen(tier: number, level: number, day: number, cfg: any): boolean
	local b = cfg.Bosses[tier]
	return b ~= nil and level >= b.level and day >= b.day
end

function Progression.highestBoss(level: number, day: number, cfg: any): number
	local t = 0
	for i = 1, #cfg.Bosses do
		if Progression.bossOpen(i, level, day, cfg) then
			t = i
		end
	end
	return t
end

-- What the player is working toward right now (always non-nil: content never runs out).
function Progression.nextGoal(level: number, day: number, cfg: any): string
	for _, id in cfg.PartOrder do
		local def = cfg.Parts[id]
		if level < def.unlockLevel then
			return string.format("%s at level %d", def.name, def.unlockLevel)
		end
		if day < (def.unlockDay or 1) then
			return string.format("%s on day %d", def.name, def.unlockDay)
		end
	end
	for _, b in cfg.Bosses do
		if level < b.level then
			return string.format("%s at level %d", b.name, b.level)
		end
	end
	if level < cfg.Xp.LevelCap then
		local nb = Progression.budget(level + 1, cfg)
		return string.format("Level %d: budget %d/%d", level + 1, nb.weight, nb.power)
	end
	return "Next Mastery star"
end

return Progression
