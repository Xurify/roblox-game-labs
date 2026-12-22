--!strict
-- XP curve, level unlocks and per-episode rewards. Pure: callers pass Config slices.

export type ProgCfg = { Base: number, Growth: number, Exponent: number, MaxUnlockLevel: number }
export type Unlock = { kind: string, id: string, label: string }
export type Unlocks = { [number]: Unlock }
export type Level = { level: number, xp: number } -- xp is progress inside the current level

export type Pay = { coins: number, xp: number }
export type RewardCfg = {
	Participation: Pay,
	PerKill: Pay,
	PerSurvivedMinute: Pay,
	PerAirMinute: Pay,
	Placement: { Pay },
	DirectorBase: Pay,
	DirectorPerEvent: Pay,
	PrimeTimeMult: number,
	CoPlayPerHuman: number,
	CoPlayCap: number,
	TokensPerMatch: number,
	TokensTopThree: number,
	FirstEliminationBonus: number,
}

export type EpisodeOutcome = {
	role: "contestant" | "director",
	placement: number?,
	kills: number?,
	survivedSeconds: number?,
	episodeSeconds: number?,
	directorEvents: number?,
	primeTime: boolean,
	otherHumans: number,
	firstEverElimination: boolean?,
}

export type Payout = { coins: number, xp: number, tokens: number, mult: number, breakdown: { string } }

local Progression = {}

local ENCORE: Unlock = { kind = "crate", id = "Encore", label = "Encore Crate" }

function Progression.xpToNext(cfg: ProgCfg, level: number): number
	return math.floor(cfg.Base + cfg.Growth * math.max(0, level - 1) ^ cfg.Exponent)
end

-- Adds XP and returns the list of levels reached (in order).
function Progression.addXp(cfg: ProgCfg, state: Level, amount: number): { number }
	local reached = {}
	state.xp += math.max(0, math.floor(amount))
	while state.xp >= Progression.xpToNext(cfg, state.level) do
		state.xp -= Progression.xpToNext(cfg, state.level)
		state.level += 1
		table.insert(reached, state.level)
	end
	return reached
end

-- Total XP earned from level 1 to reach (level, xp).
function Progression.totalXp(cfg: ProgCfg, level: number, xp: number): number
	local total = xp
	for l = 1, level - 1 do
		total += Progression.xpToNext(cfg, l)
	end
	return total
end

-- Unlock granted on reaching `level`. Past MaxUnlockLevel every level pays an Encore crate (no ceiling).
function Progression.unlockAt(cfg: ProgCfg, unlocks: Unlocks, level: number): Unlock?
	if unlocks[level] then
		return unlocks[level]
	end
	if level > cfg.MaxUnlockLevel then
		return ENCORE
	end
	return nil
end

-- The next level with an unlock strictly above `level`.
function Progression.nextUnlock(cfg: ProgCfg, unlocks: Unlocks, level: number): (number, Unlock)
	local l = level + 1
	while true do
		local u = Progression.unlockAt(cfg, unlocks, l)
		if u then
			return l, u
		end
		l += 1
	end
end

-- 0..1 progress from the previous unlock (or level 1) to the next unlock, measured in XP.
function Progression.unlockProgress(cfg: ProgCfg, unlocks: Unlocks, state: Level): number
	local target = Progression.nextUnlock(cfg, unlocks, state.level)
	local prev = 1
	for l = state.level, 2, -1 do
		if Progression.unlockAt(cfg, unlocks, l) then
			prev = l
			break
		end
	end
	local span = Progression.totalXp(cfg, target, 0) - Progression.totalXp(cfg, prev, 0)
	local done = Progression.totalXp(cfg, state.level, state.xp) - Progression.totalXp(cfg, prev, 0)
	return math.clamp(done / math.max(1, span), 0, 1)
end

function Progression.coPlayMult(cfg: RewardCfg, otherHumans: number): number
	return 1 + math.min(cfg.CoPlayCap, math.max(0, otherHumans) * cfg.CoPlayPerHuman)
end

function Progression.episodePayout(cfg: RewardCfg, o: EpisodeOutcome): Payout
	local coins, xp, tokens = 0, 0, cfg.TokensPerMatch
	local breakdown = {}
	local function add(p: Pay, times: number, label: string)
		if times > 0 then
			coins += p.coins * times
			xp += p.xp * times
			if p.coins > 0 then
				table.insert(breakdown, `{label} {p.coins * times}`)
			end
		end
	end
	if o.role == "director" then
		add(cfg.DirectorBase, 1, "Directed an episode")
		add(
			cfg.DirectorPerEvent,
			o.directorEvents or 0,
			if o.directorEvents == 1 then "1 event aired" else `{o.directorEvents or 0} events aired`
		)
		tokens = 0 -- spending a Director token never pays one back
	else
		add(cfg.Participation, 1, "Took part")
		add(cfg.PerKill, o.kills or 0, if o.kills == 1 then "1 knockout" else `{o.kills or 0} knockouts`)
		add(cfg.PerSurvivedMinute, math.floor((o.survivedSeconds or 0) / 60), "Time in the show")
		add(cfg.PerAirMinute, math.floor((o.episodeSeconds or 0) / 60), "Time on air")
		local place = o.placement or 99
		local p = cfg.Placement[place]
		if p then
			add(p, 1, `Place {place}`)
		end
		if place <= 3 then
			tokens += cfg.TokensTopThree
		end
		if o.firstEverElimination then
			coins += cfg.FirstEliminationBonus
			table.insert(breakdown, `First knockout {cfg.FirstEliminationBonus}`)
		end
	end
	local mult = Progression.coPlayMult(cfg, o.otherHumans)
	if o.primeTime then
		mult *= cfg.PrimeTimeMult
	end
	if mult ~= 1 then
		table.insert(breakdown, `all times {math.floor(mult * 100 + 0.5) / 100}`)
	end
	return {
		coins = math.floor(coins * mult),
		xp = math.floor(xp * mult),
		tokens = tokens,
		mult = mult,
		breakdown = breakdown,
	}
end

return Progression
