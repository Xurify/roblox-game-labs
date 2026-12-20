--!strict
-- Round rules: timer, KO target, overtime (next KO wins) and the warmup guarantee.

export type Rules = {
	duration: number,
	koTarget: number,
	overtimeMax: number,
	warmup: boolean,
	favored: string?, -- warmup: the rookie's team, which is guaranteed the win
}

export type State = {
	rules: Rules,
	elapsed: number,
	scores: { [string]: number },
	phase: "live" | "overtime" | "over",
	winner: string?,
}

local Round = {}

function Round.new(rules: Rules, teams: { string }): State
	local scores = {}
	for _, t in teams do
		scores[t] = 0
	end
	return { rules = rules, elapsed = 0, scores = scores, phase = "live", winner = nil }
end

-- Unique leader, or nil when tied at the top.
function Round.leader(state: State): string?
	local best, bestScore, tied = nil :: string?, -1, false
	for team, score in state.scores do
		if score > bestScore then
			best, bestScore, tied = team, score, false
		elseif score == bestScore then
			tied = true
		end
	end
	if tied then
		return nil
	end
	return best
end

local function finish(state: State, winner: string?)
	state.phase = "over"
	state.winner = winner
end

local function warmupSettled(state: State): boolean
	local favored = state.rules.favored
	return favored ~= nil and Round.leader(state) == favored
end

function Round.addKo(state: State, team: string)
	if state.phase == "over" then
		return
	end
	state.scores[team] = (state.scores[team] or 0) + 1
	if state.phase == "overtime" then
		if state.rules.warmup then
			if warmupSettled(state) then
				finish(state, state.rules.favored)
			end
		else
			local leader = Round.leader(state)
			if leader then
				finish(state, leader)
			end
		end
	elseif state.scores[team] >= state.rules.koTarget then
		if not state.rules.warmup or team == state.rules.favored then
			finish(state, team)
		end
	end
end

-- Are the favored team's rivals told to go easy (warmup rubber-banding)?
function Round.enemiesPassive(state: State, team: string): boolean
	local favored = state.rules.favored
	if not state.rules.warmup or favored == nil or team == favored then
		return false
	end
	local mine = state.scores[team] or 0
	local theirs = state.scores[favored] or 0
	return state.phase == "overtime" or mine >= theirs
end

function Round.step(state: State, dt: number)
	if state.phase == "over" then
		return
	end
	state.elapsed += dt
	local rules = state.rules
	if state.phase == "live" and state.elapsed >= rules.duration then
		if rules.warmup then
			if warmupSettled(state) then
				finish(state, rules.favored)
			else
				state.phase = "overtime"
			end
		else
			local leader = Round.leader(state)
			if leader then
				finish(state, leader)
			else
				state.phase = "overtime"
			end
		end
	elseif state.phase == "overtime" and state.elapsed >= rules.duration + rules.overtimeMax then
		-- warmup: rookie mercy, the favored team takes it; otherwise a draw
		finish(state, if rules.warmup then rules.favored else nil)
	end
end

function Round.timeLeft(state: State): number
	if state.phase == "overtime" then
		return math.max(0, state.rules.duration + state.rules.overtimeMax - state.elapsed)
	end
	return math.max(0, state.rules.duration - state.elapsed)
end

return Round
