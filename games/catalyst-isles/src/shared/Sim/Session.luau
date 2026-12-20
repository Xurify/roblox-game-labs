--!strict
-- Session model driven by the real Config: what a player does minute by minute, what they earn
-- and what they spend. Used by the pacing spec (first session) and the 28-day economy spec.
-- Progression is injected (Sim modules never require each other by instance path).

export type Beat = { at: number, kind: "action" | "reward" | "unlock" }
export type Report = {
	beats: { Beat },
	shardsEarned: number,
	renownEarned: number,
	shardsSpent: number,
	minBalance: number,
}

local Session = {}

local function owned(cfg: any, p: any): { string }
	local out = {}
	for _, e in cfg.GauntletOrder do
		if p.gauntlets[e].owned then
			table.insert(out, e)
		end
	end
	return out
end

-- Greedy spender: new gauntlets first, then the awakening trial, then attunements (lowest first).
function Session.spend(cfg: any, P: any, p: any, now: number): (number, number)
	local spent, unlocks = 0, 0
	local changed = true
	while changed do
		changed = false
		for _, e in cfg.GauntletOrder do
			local before = p.shards
			if P.buy(cfg, p, e) then
				spent += before - p.shards
				unlocks += 1
				changed = true
			end
		end
		if P.awakeningOpen(cfg, p, now) and p.shards >= cfg.Awakening.TrialShards then
			p.shards -= cfg.Awakening.TrialShards
			spent += cfg.Awakening.TrialShards
			p.awakened = true
			unlocks += 1
			changed = true
		end
		local list = owned(cfg, p)
		table.sort(list, function(a: string, b: string): boolean
			local la: number, lb: number = p.gauntlets[a].level, p.gauntlets[b].level
			if la == lb then
				return a < b
			end
			return la < lb
		end)
		for _, e in list do
			local before = p.shards
			if P.attune(cfg, p, e) then
				spent += before - p.shards
				unlocks += 1
				changed = true
				break
			end
		end
	end
	-- Loadout: the least-mastered owned gauntlets (a player chasing completion rotates).
	local list = owned(cfg, p)
	table.sort(list, function(a: string, b: string): boolean
		local la: number, lb: number = p.gauntlets[a].level, p.gauntlets[b].level
		if la == lb then
			return a < b
		end
		return la < lb
	end)
	local slots = if p.awakened then 3 else 2
	p.loadout = {}
	for i = 1, math.min(slots, #list) do
		p.loadout[i] = list[i]
	end
	return spent, unlocks
end

function Session.play(cfg: any, P: any, p: any, minutes: number, now: number, firstSession: boolean): Report
	local S, R = cfg.Session, cfg.Rewards
	local beats: { Beat } = {}
	local report: Report = {
		beats = beats,
		shardsEarned = 0,
		renownEarned = 0,
		shardsSpent = 0,
		minBalance = p.shards,
	}
	local total = math.floor(minutes * 60)
	-- Mode plan: FFA -> raid (once Frostfen is reached) -> ranked, repeating, with short transitions.
	local segment, segmentEnd = "ffa", S.FfaMinutes * 60
	local segmentStart = 0
	local nextCast = S.FirstCastSeconds
	local nextKill = if firstSession then S.FirstKillSeconds else S.KillIntervalSeconds
	local reactionEvery = math.floor(60 / S.ReactionsPerMinute)
	local crossEvery = math.floor(60 / S.CrossReactionsPerMinute)
	local castSlot = 0
	local rankedToggle = false
	local island = P.islandIndex(cfg, p.renown)

	local function earn(at: number, shards: number, renown: number)
		p.shards += shards
		p.renown += renown
		report.shardsEarned += shards
		report.renownEarned += renown
		table.insert(beats, { at = at, kind = "reward" } :: Beat)
		local spent, unlocks = Session.spend(cfg, P, p, now + at)
		report.shardsSpent += spent
		report.minBalance = math.min(report.minBalance, p.shards)
		local newIsland = P.islandIndex(cfg, p.renown)
		if unlocks > 0 or newIsland > island then
			island = newIsland
			table.insert(beats, { at = at, kind = "unlock" } :: Beat)
		end
	end

	local function xp(element: string?, amount: number)
		if element then
			p.gauntlets[element].xp += amount
		end
	end

	for t = 1, total do
		if t >= segmentEnd then
			-- Segment rewards.
			if segment == "raid" then
				earn(t, R.RaidClearShards, R.RaidClearRenown)
			elseif segment == "ranked" then
				rankedToggle = not rankedToggle
				if rankedToggle then
					earn(t, R.RankedWinShards, R.RankedWinRenown)
				else
					earn(t, R.RankedLossShards, R.RankedLossRenown)
				end
			end
			local nextSeg = if segment == "ffa"
				then (if island >= 2 then "raid" else "ranked")
				else (if segment == "raid" then "ranked" else "ffa")
			segment = nextSeg
			segmentStart = t + S.TransitionSeconds
			local len = if segment == "ffa"
				then S.FfaMinutes
				elseif segment == "raid" then S.RaidMinutes
				else S.RankedMinutes
			segmentEnd = segmentStart + len * 60
			nextCast = segmentStart + 1
			nextKill = segmentStart + S.KillIntervalSeconds
		end
		if t < segmentStart then
			continue
		end
		if t >= nextCast then
			castSlot = castSlot % math.max(1, #p.loadout) + 1
			xp(p.loadout[castSlot], R.MasteryXpPerHit)
			table.insert(beats, { at = t, kind = "action" } :: Beat)
			nextCast = t + S.CastIntervalSeconds
		end
		if (t - segmentStart) % reactionEvery == 0 and t > segmentStart then
			for _, e in p.loadout do
				xp(e, R.MasteryXpPerReaction)
			end
			p.shards += R.ReactionShards
			p.renown += R.ReactionRenown
			report.shardsEarned += R.ReactionShards
			report.renownEarned += R.ReactionRenown
		end
		if (t - segmentStart) % crossEvery == 0 and t > segmentStart then
			p.shards += R.CrossPlayerReactionShards
			report.shardsEarned += R.CrossPlayerReactionShards
		end
		if segment ~= "raid" and t >= nextKill then
			local bonus = 0
			if not p.firstSparkClaimed then
				p.firstSparkClaimed = true
				bonus = R.FirstSparkChest
			end
			local assists = S.AssistsPerKill
			earn(
				t,
				R.KillShards + bonus + math.floor(assists * R.AssistShards),
				R.KillRenown + math.floor(assists * R.AssistRenown)
			)
			nextKill = t + S.KillIntervalSeconds
		end
	end
	return report
end

return Session
