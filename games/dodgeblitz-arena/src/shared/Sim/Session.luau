--!strict
-- Deterministic model of play sessions built from the real config: when the player acts,
-- when rewards land, and what XP/sparks/boxes they bank. Used by the pacing and economy specs.

local Session = {}

export type Beat = { at: number, kind: "action" | "reward" | "unlock" }
export type Deps = { Economy: any, Progression: any, Profile: any }
export type Result = {
	beats: { Beat },
	rounds: number,
	wins: number,
	xpGained: number,
	sparksGained: number,
	seconds: number,
}

-- Plays `seconds` of matches for profile `p` starting at clock `now`, mutating p.
-- Round-trip beats are relative to session start.
function Session.play(cfg: any, deps: Deps, p: any, now: number, seconds: number): Result
	local E, P, Pr = deps.Economy, deps.Progression, deps.Profile
	local m = cfg.SessionModel
	local res: Result = { beats = {}, rounds = 0, wins = 0, xpGained = 0, sparksGained = 0, seconds = seconds }
	local xp0, sp0 = p.xp, p.sparks
	local login = Pr.rollover(p, cfg, E, now)
	local t = 0
	local function beat(at: number, kind: "action" | "reward" | "unlock")
		table.insert(res.beats, { at = at, kind = kind })
	end
	local winTick = 0.0
	while t < seconds do
		local warm = p.roundsPlayed == 0
		local start = t + (if warm then 0 else m.Countdown)
		local dur = if warm then m.WarmupSeconds else cfg.Round.Duration
		if start + dur > seconds + 30 and res.rounds > 0 then
			break -- player would not start a round they cannot finish
		end
		local kos = if warm then m.WarmupKos else math.floor(m.KoPerMinute * dur / 60)
		local catches = if warm then m.WarmupCatches else math.floor(m.CatchPerMinute * dur / 60)
		beat(start + m.SpawnToFirstThrow, "action")
		for i = 1, catches do
			beat(start + dur * i / (catches + 1), "action")
		end
		for i = 1, kos do
			beat(start + dur * (i - 0.4) / kos, "reward")
		end
		-- deterministic win pattern at the expected rate; the warmup is always a win
		local rate = if P.isRookie(cfg, p.roundsPlayed) then m.RookieWinRate else m.WinRate
		local won = warm
		if not warm then
			winTick += rate
			if winTick >= 1 then
				winTick -= 1
				won = true
			end
		end
		local firstWin = won and not p.daily.firstWin
		if firstWin then
			p.daily.firstWin = true
		end
		local lvBefore = P.level(cfg, p.xp).level
		local r = E.roundReward(cfg, {
			won = won,
			kos = kos,
			catches = catches,
			firstWin = firstWin,
			coplay = 0,
			botCrew = p.crew ~= nil,
			frenzy = false,
			streak = p.winStreak,
		})
		p.xp += r.xp
		p.sparks += r.sparks
		p.roundsPlayed += 1
		p.winStreak = if won then p.winStreak + 1 else 0
		Pr.addStats(p, cfg, E, { rounds = 1, wins = if won then 1 else 0, kos = kos, catches = catches })
		local roundEnd = start + dur
		beat(roundEnd + 1, "reward")
		if won and m.BoxOnWin then
			Pr.grantBox(p, cfg, E, if res.wins % 4 == 3 then "rare" else "common", now + roundEnd)
		end
		if P.level(cfg, p.xp).level > lvBefore then
			beat(roundEnd + 2, "unlock")
		end
		-- open any finished boxes between rounds
		local clock = now + roundEnd
		for i = #p.boxes, 1, -1 do
			local b = p.boxes[i]
			if b.readyAt <= clock then
				local tier = E.boxTier(cfg, b.tier)
				p.sparks += if tier then tier.sparks else 0
				table.remove(p.boxes, i)
				beat(roundEnd + 3, "reward")
			end
		end
		res.rounds += 1
		if won then
			res.wins += 1
		end
		t = roundEnd + cfg.Round.Results + cfg.Round.Intermission
	end
	res.xpGained = p.xp - xp0
	res.sparksGained = p.sparks - sp0 - login.sparks
	p.lastSeen = now + t
	return res
end

-- Opens every box whose timer finished while the player was away (overnight timers).
function Session.collectBoxes(cfg: any, deps: Deps, p: any, now: number): number
	local got = 0
	for i = #p.boxes, 1, -1 do
		local b = p.boxes[i]
		if b.readyAt <= now then
			local tier = deps.Economy.boxTier(cfg, b.tier)
			got += if tier then tier.sparks else 0
			table.remove(p.boxes, i)
		end
	end
	p.sparks += got
	return got
end

return Session
