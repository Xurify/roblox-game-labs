--!strict
-- Level curve and level rewards. Pure; config injected.

export type Reward = { kind: string, id: string?, amount: number? }
export type LevelInfo = { level: number, into: number, need: number, progress: number }

local Progression = {}

function Progression.xpToNext(cfg: any, level: number): number
	local lv = math.min(level, cfg.Levels.MaxStepLevel)
	return cfg.Levels.Base + cfg.Levels.Step * (lv - 1)
end

function Progression.fromXp(cfg: any, totalXp: number): LevelInfo
	local level = 1
	local remaining = math.max(0, totalXp)
	while true do
		local need = Progression.xpToNext(cfg, level)
		if remaining < need then
			return { level = level, into = remaining, need = need, progress = remaining / need }
		end
		remaining -= need
		level += 1
	end
end

function Progression.totalXpFor(cfg: any, level: number): number
	local total = 0
	for lv = 1, level - 1 do
		total += Progression.xpToNext(cfg, lv)
	end
	return total
end

-- Every level grants something. Past the hand-made table, rewards cycle forever.
function Progression.rewardFor(cfg: any, level: number): Reward
	local fixed = cfg.LevelRewards[level]
	if fixed then
		return fixed
	end
	if level % 5 == 0 then
		return { kind = "crate", amount = 1 }
	end
	return { kind = "coins", amount = 100 + 10 * level }
end

function Progression.highestTableLevel(cfg: any): number
	local maxLevel = 0
	for lv in cfg.LevelRewards do
		maxLevel = math.max(maxLevel, lv)
	end
	return maxLevel
end

return Progression
