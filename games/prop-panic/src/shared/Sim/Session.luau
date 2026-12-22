--!strict
-- New player's first session, simulated from the real config. Pure: the
-- Progression and Rewards modules are injected. Produces a beat timeline
-- (for pacing checks) plus the xp/coins the session earns.

export type Beat = { at: number, kind: "action" | "reward" | "unlock", what: string }
export type Options = {
	minutes: number?,
	propWinRate: number?, -- rookie bracket win rate (from RoundSim)
	hunterWinRate: number?,
	keysPerRound: number?,
	catchesPerHunterRound: number?,
	roundSeconds: number?, -- typical round length (from RoundSim median)
	hunterEvery: number?, -- solo "Either" preference: hunter every Nth round
}
export type Result = {
	beats: { Beat },
	xp: number,
	coins: number,
	level: number,
	progress: number, -- 0..1 toward the next level reward
	rounds: number,
}

local Session = {}

function Session.simulate(cfg: any, progression: any, rewards: any, opts: Options?): Result
	local o: Options = opts or {}
	local total = (o.minutes or cfg.Pacing.SessionMinutes) * 60
	local winRate = o.propWinRate or 0.7
	local hunterWinRate = o.hunterWinRate or 0.45
	local keysPerRound = o.keysPerRound or 1
	local catches = o.catchesPerHunterRound or 2
	local roundSeconds = o.roundSeconds or 195
	local hunterEvery = o.hunterEvery or 3
	local round = cfg.Round

	local beats: { Beat } = {}
	local xp, coins = 0, 0
	local level = 1
	local function beat(at: number, kind: "action" | "reward" | "unlock", what: string)
		if at <= total then
			table.insert(beats, { at = at, kind = kind, what = what })
		end
	end
	local function gainXp(at: number, amount: number)
		xp += amount
		local info = progression.fromXp(cfg, xp)
		while level < info.level do
			level += 1
			beat(at, "unlock", "level " .. level)
		end
	end

	-- Hub: glowing objects + one big button. First disguise is a free win.
	local t = 0
	if cfg.Pacing.HubDisguiseAvailable then
		t = cfg.Pacing.FirstActionSeconds
		beat(t, "action", "first disguise (hub)")
		beat(t, "reward", "new form + coins")
		coins += cfg.Rewards.FirstDisguiseCoins
	end

	-- Worst case: the player arrives as an intermission starts.
	local roundStart = round.IntermissionSeconds
	local n = 0
	local winCredit, hunterCredit = 0, 0
	while roundStart + roundSeconds <= total do
		n += 1
		local isHunter = n > 1 and n % hunterEvery == 0
		local rookie = n <= cfg.Rewards.RookieRounds
		local stats = {
			role = if isHunter then "hunter" else "prop",
			won = false,
			keys = 0,
			rescues = 0,
			catches = 0,
			taunts = 0,
			lightsOut = false,
			rareForm = false,
			friends = 0,
			rookie = rookie,
		}
		local endAt = roundStart + roundSeconds
		if isHunter then
			-- Hunter: released after the hide phase, catches spread through the round.
			beat(roundStart + round.HideSeconds, "action", "hunt starts")
			local gap = (roundSeconds - round.HideSeconds) / (catches + 1)
			for c = 1, catches do
				local at = roundStart + round.HideSeconds + gap * c
				beat(at - gap / 2, "action", "check a suspicious object")
				beat(at, "reward", "box a prop")
			end
			-- Heartbeat Radar pulses in the final window keep the hunter busy.
			local radarAt: number = endAt - round.RadarWindowSeconds
			while radarAt < endAt do
				beat(radarAt, "action", "radar pulse")
				radarAt += round.RadarIntervalSeconds
			end
			stats.catches = catches
			hunterCredit += hunterWinRate
			if hunterCredit >= 1 then
				hunterCredit -= 1
				stats.won = true
			end
		else
			beat(roundStart + 2, "action", "disguise")
			-- Prop routine: hide, slip to a key, wind it, re-disguise. Taunt bubbles fill quiet spells.
			local at = roundStart + round.HideSeconds
			local keysLeft = keysPerRound
			while at < endAt do
				if keysLeft > 0 then
					beat(at, "action", "move to key")
					at += cfg.Pacing.WalkToKeySeconds + round.KeyWindSeconds
					if at > endAt then
						break
					end
					beat(at, "reward", "key wound")
					beat(at + 1, "action", "re-disguise")
					keysLeft -= 1
					stats.keys += 1
				else
					at += 20
					if at > endAt then
						break
					end
					if stats.taunts < cfg.Prop.TauntMaxPerRound then
						beat(at, "reward", "taunt bonus")
						stats.taunts += 1
					else
						beat(at, "action", "reposition / ability")
					end
					at -= 5
				end
				at += 25
			end
			winCredit += winRate
			if winCredit >= 1 then
				winCredit -= 1
				stats.won = true
			end
		end
		local pay = rewards.payout(cfg, stats)
		beat(endAt, "reward", "round payout")
		coins += pay.coins
		gainXp(endAt, pay.xp)
		roundStart = endAt + round.ResultsTypical + round.IntermissionSeconds
		-- Intermission: hub objects are disguisable, so it is never dead.
		beat(endAt + round.ResultsTypical + 2, "action", "hub play")
	end

	table.sort(beats, function(a: Beat, b: Beat)
		return a.at < b.at
	end)
	local info = progression.fromXp(cfg, xp)
	return { beats = beats, xp = xp, coins = coins, level = info.level, progress = info.progress, rounds = n }
end

return Session
