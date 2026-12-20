--!strict
-- Abstract 4v1 round model for balance tuning. Pure: config and rng are injected.
-- One tick = one second. Props cycle hide -> move -> wind a key; the hunter
-- searches, chases one prop at a time and boxes it after PropHearts hits.

-- Minimal rng shape (see Sim/Rng); injected so Sim modules never require each other.
export type Rng = {
	next: (self: any) -> number,
	range: (self: any, lo: number, hi: number) -> number,
	int: (self: any, lo: number, hi: number) -> number,
	chance: (self: any, p: number) -> boolean,
}

export type Options = {
	hunters: number?,
	rookie: boolean?,
}

export type Result = {
	winner: "props" | "hunter",
	duration: number,
	keys: number,
	catches: number,
	rescues: number,
	survivors: number,
}

export type Batch = {
	rounds: number,
	propWinRate: number,
	medianDuration: number,
	meanDuration: number,
	meanKeys: number,
	results: { Result },
}

type PropState = "hiding" | "moving" | "winding" | "rescuing" | "chased" | "caught"
type Prop = { state: PropState, timer: number, hearts: number }
type Hunter = { target: number?, timer: number }

local RoundSim = {}

local function newHideTimer(cfg: any, rng: Rng): number
	return rng:range(cfg.Balance.HideSeconds[1], cfg.Balance.HideSeconds[2])
end

function RoundSim.simulate(cfg: any, rng: Rng, opts: Options?): Result
	local o: Options = opts or {}
	local round = cfg.Round
	local bal = cfg.Balance
	local hunterCount = o.hunters or round.HunterSlots
	local findScale = if hunterCount > 1 then bal.TwoHunterFindScale / hunterCount else 1
	if o.rookie then
		findScale *= bal.RookieFindScale
	end

	local props: { Prop } = {}
	for i = 1, round.PropSlots do
		props[i] = { state = "hiding", timer = rng:range(2, round.HideSeconds + 10), hearts = round.PropHearts }
	end
	local hunters: { Hunter } = {}
	for i = 1, hunterCount do
		hunters[i] = { target = nil, timer = 0 }
	end

	local clock = round.ClockSeconds
	local t = 0
	local keys, catches, rescues = 0, 0, 0

	local function freeCount(): number
		local n = 0
		for _, p in props do
			if p.state ~= "caught" then
				n += 1
			end
		end
		return n
	end

	local function caughtIndex(): number?
		for i, p in props do
			if p.state == "caught" then
				return i
			end
		end
		return nil
	end

	while clock > 0 and freeCount() > 0 do
		t += 1
		clock -= 1
		local hunting = t > round.HideSeconds
		local radar = clock <= round.RadarWindowSeconds

		-- Props act.
		for _, p in props do
			if p.state == "caught" or p.state == "chased" then
				continue
			end
			p.timer -= 1
			if p.timer > 0 then
				continue
			end
			if p.state == "hiding" then
				local jailed = caughtIndex()
				if jailed and rng:chance(bal.RescueAttemptChance) then
					p.state = "rescuing"
					p.timer = round.RescueSeconds + rng:range(6, 14)
				elseif keys < round.KeysPerRound then
					p.state = "moving"
					p.timer = rng:range(bal.MoveToKeySeconds[1], bal.MoveToKeySeconds[2])
				else
					p.timer = newHideTimer(cfg, rng)
				end
			elseif p.state == "moving" then
				p.state = "winding"
				p.timer = round.KeyWindSeconds
			elseif p.state == "winding" then
				if keys < round.KeysPerRound then
					keys += 1
					clock -= round.KeyClockCut
				end
				p.state = "hiding"
				p.timer = newHideTimer(cfg, rng)
			elseif p.state == "rescuing" then
				local jailed = caughtIndex()
				if jailed then
					props[jailed].state = "hiding"
					props[jailed].hearts = 1
					props[jailed].timer = newHideTimer(cfg, rng)
					rescues += 1
				end
				p.state = "hiding"
				p.timer = newHideTimer(cfg, rng)
			end
		end

		if not hunting then
			continue
		end

		-- Hunters act.
		for _, h in hunters do
			local target = h.target
			if target then
				local p = props[target]
				h.timer -= 1
				if h.timer <= 0 then
					h.target = nil
					if p.state == "chased" then
						if rng:chance(bal.ChaseHitChance) and not rng:chance(bal.DecoyEscapeChance) then
							p.hearts -= 1
						end
						if p.hearts <= 0 then
							p.state = "caught"
							catches += 1
						else
							p.state = "hiding"
							p.timer = newHideTimer(cfg, rng)
						end
					end
				end
				continue
			end
			-- Search: each free prop may be found this second.
			local order = {}
			for i = 1, #props do
				order[i] = i
			end
			for i = #order, 2, -1 do
				local j = rng:int(1, i)
				order[i], order[j] = order[j], order[i]
			end
			for _, i in order do
				local p = props[i]
				local rate = 0
				if p.state == "hiding" then
					rate = bal.FindHidden
				elseif p.state == "moving" then
					rate = bal.FindMoving
				elseif p.state == "winding" then
					rate = bal.FindWinding
				elseif p.state == "rescuing" then
					rate = bal.FindRescuing
				end
				if radar then
					rate *= bal.RadarFindBoost
				end
				rate *= findScale
				if rate > 0 and rng:chance(rate) then
					p.state = "chased"
					h.target = i
					h.timer = bal.ChaseSeconds
					break
				end
			end
		end
	end

	local survivors = freeCount()
	return {
		winner = if survivors > 0 then "props" else "hunter",
		duration = t,
		keys = keys,
		catches = catches,
		rescues = rescues,
		survivors = survivors,
	}
end

function RoundSim.batch(cfg: any, rounds: number, rng: Rng, opts: Options?): Batch
	local results: { Result } = {}
	local propWins, totalDuration, totalKeys = 0, 0, 0
	local durations: { number } = {}
	for i = 1, rounds do
		local r = RoundSim.simulate(cfg, rng, opts)
		results[i] = r
		durations[i] = r.duration
		totalDuration += r.duration
		totalKeys += r.keys
		if r.winner == "props" then
			propWins += 1
		end
	end
	table.sort(durations)
	local mid = rounds // 2
	local median = if rounds % 2 == 1 then durations[mid + 1] else (durations[mid] + durations[mid + 1]) / 2
	return {
		rounds = rounds,
		propWinRate = propWins / rounds,
		medianDuration = median,
		meanDuration = totalDuration / rounds,
		meanKeys = totalKeys / rounds,
		results = results,
	}
end

return RoundSim
