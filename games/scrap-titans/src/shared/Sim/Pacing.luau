--!strict
-- Pure pacing model, testable in Lune: no Roblox globals, every input passed in.
-- `summarize` reports first action, first reward and the longest empty stretch.
-- `firstSession` lays out a new player's first session beat by beat from the
-- real config, in the older team mode: first step, rookie match, results, hub, more matches.

export type BeatKind = "action" | "reward" | "unlock"
export type Beat = { at: number, kind: BeatKind, what: string? }
export type Summary = { firstAction: number?, firstReward: number?, longestGap: number }

local Pacing = {}

local function push(beats: { Beat }, at: number, kind: BeatKind, what: string)
	table.insert(beats, { at = at, kind = kind, what = what })
end

function Pacing.summarize(beats: { Beat }): Summary
	local firstAction: number? = nil
	local firstReward: number? = nil
	local longestGap, last = 0, 0
	for _, beat in beats do
		if beat.kind == "action" and firstAction == nil then
			firstAction = beat.at
		elseif beat.kind == "reward" and firstReward == nil then
			firstReward = beat.at
		end
		longestGap = math.max(longestGap, beat.at - last)
		last = beat.at
	end
	return { firstAction = firstAction, firstReward = firstReward, longestGap = longestGap }
end

export type SessionCfg = {
	firstSeconds: number,
	countdown: number,
	rookieSeconds: number,
	matchSeconds: number,
	resultsSeconds: number,
	hubSeconds: number,
	sessionSeconds: number,
	-- expected combat rhythm
	secondsPerHit: number,
	secondsPerKill: number,
	winRate: number,
	rookieMatches: number,
}

export type Outcome = { beats: { Beat }, xp: number, matches: number, wins: number, kills: number }

-- reward(matchIndex, won, kills, durationScale) -> xp gained, supplied by Economy.
function Pacing.firstSession(cfg: SessionCfg, reward: (number, boolean, number, number) -> number): Outcome
	local beats: { Beat } = {}
	local t = cfg.firstSeconds
	push(beats, t, "action", "first step")
	local xp, matches, wins, kills = 0, 0, 0, 0
	while true do
		local rookie = matches < cfg.rookieMatches
		local length = if matches == 0 then cfg.rookieSeconds else cfg.matchSeconds
		if t + cfg.countdown + length + cfg.resultsSeconds > cfg.sessionSeconds then
			break
		end
		t += cfg.countdown
		local start = t
		-- Hits and kills through the match.
		local nextHit, nextKill = start + cfg.secondsPerHit, start + cfg.secondsPerKill * (if rookie then 0.8 else 1)
		local myKills = 0
		while true do
			local nt = math.min(nextHit, nextKill)
			if nt >= start + length then
				break
			end
			if nextKill <= nextHit then
				push(beats, nextKill, "reward", "kill scrap")
				myKills += 1
				nextKill += cfg.secondsPerKill * (if rookie then 0.8 else 1)
			else
				push(beats, nextHit, "action", "hit")
				nextHit += cfg.secondsPerHit
			end
		end
		t = start + length
		matches += 1
		kills += myKills
		-- First match is a guaranteed win; later matches win at winRate (deterministic spread).
		local won = matches == 1 or ((matches * cfg.winRate) % 1) < cfg.winRate
		if won then
			wins += 1
		end
		xp += reward(matches, won, myKills, 1)
		push(beats, t, "reward", "match rewards")
		t += cfg.resultsSeconds
		push(beats, t, "action", "hub")
		t += cfg.hubSeconds
		push(beats, t, "action", "queue")
	end
	return { beats = beats, xp = xp, matches = matches, wins = wins, kills = kills }
end

return Pacing
