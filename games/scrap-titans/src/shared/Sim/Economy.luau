--!strict
-- Rewards, rank curve, CPU upgrades and "next goal". Pure: config is injected.

export type EconomyCfg = {
	MatchScrap: number,
	KillScrap: number,
	WinScrap: number,
	MatchXp: number,
	KillXp: number,
	WinXp: number,
	FirstWinMult: number,
	StormMult: number,
	CoopPerHuman: number,
	CoopCap: number,
	RaidScrap: number,
	RaidCoins: number,
	RaidXp: number,
	RampageMult: number,
	MasteryScrapPerRank: number,
}

export type ProgressionCfg = { XpBase: number, XpGrowth: number, XpExponent: number }
export type CpuCfg = { Base: number, PerLevel: number, MaxLevel: number, CostBase: number, CostGrowth: number }
export type Unlock = { rank: number, label: string, blocks: { string }, feature: string? }

export type MatchResult = {
	won: boolean,
	kills: number,
	storm: boolean,
	coopHumans: number, -- other real players on your team
	firstWinToday: boolean,
	durationScale: number, -- 1 for a full match
}

export type Reward = { scrap: number, xp: number, coins: number, coopBonus: number }

local Economy = {}

function Economy.coopMult(cfg: EconomyCfg, coopHumans: number): number
	return 1 + math.min(cfg.CoopCap, math.max(0, coopHumans) * cfg.CoopPerHuman)
end

function Economy.matchReward(cfg: EconomyCfg, r: MatchResult): Reward
	local scale = math.clamp(r.durationScale, 0.25, 1)
	local scrap = (cfg.MatchScrap * scale + cfg.KillScrap * r.kills + (if r.won then cfg.WinScrap else 0))
	local xp = cfg.MatchXp * scale + cfg.KillXp * r.kills + (if r.won then cfg.WinXp else 0)
	if r.won and r.firstWinToday then
		scrap *= cfg.FirstWinMult
		xp *= cfg.FirstWinMult
	end
	if r.storm then
		scrap *= cfg.StormMult
	end
	local coop = Economy.coopMult(cfg, r.coopHumans)
	local coopBonus = math.floor(scrap * (coop - 1))
	scrap = math.floor(scrap) + coopBonus
	return { scrap = scrap, xp = math.floor(xp * coop), coins = if r.won then 5 else 2, coopBonus = coopBonus }
end

function Economy.raidReward(
	cfg: EconomyCfg,
	won: boolean,
	damageShare: number,
	rampage: boolean,
	coopHumans: number
): Reward
	local share = math.clamp(damageShare, 0, 1)
	local base = if won then 1 else 0.35
	local mult = (if rampage then cfg.RampageMult else 1) * Economy.coopMult(cfg, coopHumans)
	local scrap = math.floor(cfg.RaidScrap * base * (0.6 + share) * mult)
	return {
		scrap = scrap,
		xp = math.floor(cfg.RaidXp * base * mult),
		coins = math.floor(cfg.RaidCoins * base * mult),
		coopBonus = 0,
	}
end

-- XP needed to go from `rank` to `rank + 1`. Infinite curve, no cap.
function Economy.xpToNext(cfg: ProgressionCfg, rank: number): number
	return math.floor(cfg.XpBase + cfg.XpGrowth * (rank - 1) ^ cfg.XpExponent)
end

-- Rank and progress within that rank from total XP.
function Economy.rankFromXp(cfg: ProgressionCfg, xp: number): (number, number, number)
	local rank = 1
	local left = xp
	while true do
		local need = Economy.xpToNext(cfg, rank)
		if left < need then
			return rank, left, need
		end
		left -= need
		rank += 1
	end
end

function Economy.totalXpForRank(cfg: ProgressionCfg, rank: number): number
	local total = 0
	for r = 1, rank - 1 do
		total += Economy.xpToNext(cfg, r)
	end
	return total
end

function Economy.cpuCap(cfg: CpuCfg, level: number): number
	return cfg.Base + cfg.PerLevel * math.clamp(level, 0, cfg.MaxLevel)
end

function Economy.cpuUpgradeCost(cfg: CpuCfg, level: number): number?
	if level >= cfg.MaxLevel then
		return nil
	end
	return math.floor(cfg.CostBase * cfg.CostGrowth ^ level)
end

function Economy.unlockForRank(unlocks: { Unlock }, rank: number): Unlock?
	for _, u in unlocks do
		if u.rank == rank then
			return u
		end
	end
	return nil
end

function Economy.isBlockUnlockedByRank(_unlocks: { Unlock }, blockRank: number, rank: number): boolean
	return blockRank <= rank
end

export type Goal = { kind: string, label: string, progress: number, current: number, target: number }

-- Ranks past the last part hand out a paint each until the list runs dry, then scrap alone.
function Economy.masteryPaint(list: { string }, mastery: number): string?
	return list[mastery]
end

-- The single "next unlock" bar shown in the HUD: next rank reward.
function Economy.nextGoal(prog: ProgressionCfg, unlocks: { Unlock }, xp: number, paint: string?): Goal
	local rank, into, need = Economy.rankFromXp(prog, xp)
	local u = Economy.unlockForRank(unlocks, rank + 1)
	local label = if u then u.label else (if paint then `{paint} paint + scrap` else "Scrap cache")
	return { kind = "rank", label = label, progress = into / need, current = into, target = need }
end

return Economy
