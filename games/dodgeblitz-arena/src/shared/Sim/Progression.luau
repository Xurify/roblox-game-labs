--!strict
-- Levels, the visible unlock track, ranks and rookie bracket. Pure: config is passed in.

local Progression = {}

export type Level = { level: number, into: number, need: number }
export type NextUnlock = { level: number, name: string, kind: string, id: string?, progress: number }

-- XP needed to go from `level` to `level + 1`.
function Progression.xpToNext(cfg: any, level: number): number
	local x = cfg.Xp
	local l = math.max(level, 1) - 1
	return x.LevelBase + x.LevelStep * l + x.LevelQuad * l * l
end

-- Total XP needed to reach `level` from level 1.
function Progression.xpForLevel(cfg: any, level: number): number
	local total = 0
	for l = 1, level - 1 do
		total += Progression.xpToNext(cfg, l)
	end
	return total
end

function Progression.level(cfg: any, totalXp: number): Level
	local level, rest = 1, math.max(totalXp, 0)
	while true do
		local need = Progression.xpToNext(cfg, level)
		if rest < need or level >= 999 then
			return { level = level, into = rest, need = need }
		end
		rest -= need
		level += 1
	end
end

-- The unlock-track entry after `level`. Past the authored list, a prestige star
-- lands every PrestigeEvery levels forever, so the track never runs out.
function Progression.unlockAfter(cfg: any, level: number): { level: number, name: string, kind: string, id: string? }
	for _, u in cfg.Unlocks do
		if u.level > level then
			return u
		end
	end
	local last = cfg.Unlocks[#cfg.Unlocks].level
	local every = cfg.PrestigeEvery
	local nextLevel = last + every * (math.floor((level - last) / every) + 1)
	local star = math.floor((nextLevel - 20) / every)
	return { level = nextLevel, name = `Prestige Star {star}`, kind = "badge" }
end

-- Unlocks reached when moving from oldLevel to newLevel (inclusive of newLevel).
function Progression.unlocksBetween(cfg: any, oldLevel: number, newLevel: number): { any }
	local out = {}
	local l = oldLevel
	while true do
		local u = Progression.unlockAfter(cfg, l)
		if u.level > newLevel then
			break
		end
		table.insert(out, u)
		l = u.level
	end
	return out
end

-- Progress toward the next unlock, measured from the previous unlock (or level 1).
function Progression.nextUnlock(cfg: any, totalXp: number): NextUnlock
	local lv = Progression.level(cfg, totalXp).level
	local u = Progression.unlockAfter(cfg, lv)
	local prevLevel = 1
	for _, e in cfg.Unlocks do
		if e.level <= lv then
			prevLevel = e.level
		end
	end
	local last = cfg.Unlocks[#cfg.Unlocks].level
	if lv >= last then
		prevLevel = u.level - cfg.PrestigeEvery
	end
	local from = Progression.xpForLevel(cfg, prevLevel)
	local to = Progression.xpForLevel(cfg, u.level)
	local p = math.clamp((totalXp - from) / math.max(to - from, 1), 0, 1)
	return { level = u.level, name = u.name, kind = u.kind, id = u.id, progress = p }
end

function Progression.rank(cfg: any, rp: number): (number, string, number?)
	local idx = 1
	for i, r in cfg.Ranks do
		if rp >= r.rp then
			idx = i
		end
	end
	local nxt = cfg.Ranks[idx + 1]
	return idx, cfg.Ranks[idx].name, if nxt then nxt.rp else nil
end

function Progression.rankedDelta(cfg: any, won: boolean, kos: number): number
	return (if won then cfg.RankedWin else cfg.RankedLoss) + cfg.RankedKo * math.min(kos, 6)
end

-- Days since the profile was created, using the injected clock.
function Progression.dayIndex(firstSeen: number, now: number): number
	return math.max(0, math.floor((now - firstSeen) / 86400))
end

-- Day 4 unlocks ranked, day 5 the Skyway arena. Day 0 is the first day,
-- so "day 4" here means the fifth calendar day of play (D4 retention window).
function Progression.layers(
	cfg: any,
	firstSeen: number,
	now: number,
	level: number
): { ranked: boolean, skyway: boolean }
	local day = Progression.dayIndex(firstSeen, now)
	return {
		ranked = day >= cfg.RankedUnlockDay and level >= 5,
		skyway = day >= cfg.SkywayUnlockDay,
	}
end

function Progression.isRookie(cfg: any, roundsPlayed: number): boolean
	return roundsPlayed < cfg.RookieRounds
end

function Progression.streakAura(cfg: any, streak: number): any?
	local best = nil
	for _, a in cfg.StreakAuras do
		if streak >= a.wins then
			best = a
		end
	end
	return best
end

return Progression
