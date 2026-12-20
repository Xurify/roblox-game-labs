--!strict
-- Pure pacing model, testable in Lune: no Roblox globals, every input passed in.
-- Given ordered session beats, reports when the first action and reward land
-- and the longest stretch with nothing happening.

export type Beat = { at: number, kind: "action" | "reward" | "unlock" }
export type Summary = { firstAction: number?, firstReward: number?, longestGap: number }

local Pacing = {}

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

export type SessionResult = {
	beats: { Beat },
	matches: number,
	level: number,
	xp: number,
	progress: number, -- 0..1 toward the next visible unlock at session end
	firstKillAt: number?, -- seconds since spawn of the first elimination
	firstWinAt: number?, -- seconds since spawn of the first top-3 finish
	coins: number,
	tokens: number,
}

-- A new player's first session: starter crate on the spawn pad, then back-to-back episodes
-- (rookie bracket for the first RookieMatches) until SessionMinutes is up.
-- deps = { MatchSim, matchDeps, Progression }
function Pacing.firstSession(deps: any, config: any, seed: number): SessionResult
	local MatchSim, Progression = deps.MatchSim, deps.Progression
	local P, M = config.Pacing, config.Match
	local sessionEnd = P.SessionMinutes * 60
	local beats: { Beat } = {}
	local function add(at: number, kind: "action" | "reward" | "unlock")
		table.insert(beats, { at = at, kind = kind })
	end
	local state = { level = 1, xp = 0 }
	local coins, tokens = 0, 0
	local firstKillAt: number? = nil
	local firstWinAt: number? = nil

	-- Green Room: the Starter Crate sits on the spawn pad (touch = open)
	add(P.FirstActionSeconds, "action")
	add(P.FirstRewardSeconds, "reward")
	add(P.FirstRewardSeconds + 3, "action") -- equip the new outfit from the reveal card

	local t = M.FirstIntermissionSeconds
	local matches = 0
	while t < sessionEnd do
		matches += 1
		local rookie = matches <= M.RookieMatches
		local r = MatchSim.run(deps.matchDeps, config, { seed = seed * 1000 + matches, focusRookie = rookie })
		add(t, "action") -- dropped into the arena, loot run starts
		for _, b in r.beats do
			add(t + b.at, b.kind)
		end
		if r.focusFirstKillAt and firstKillAt == nil then
			firstKillAt = t + r.focusFirstKillAt
		end
		local endAt = t + r.duration
		if r.focusPlacement <= 3 and firstWinAt == nil then
			firstWinAt = endAt
		end
		local pay = Progression.episodePayout(config.Rewards, {
			role = "contestant",
			placement = r.focusPlacement,
			kills = r.focusKills,
			survivedSeconds = r.focusSurvived,
			episodeSeconds = r.duration,
			primeTime = false,
			otherHumans = 0,
			firstEverElimination = r.focusKills > 0 and matches == 1,
		})
		coins += pay.coins
		tokens += pay.tokens
		add(endAt + 1, "reward") -- results card: coins + XP bar fill
		local reached = Progression.addXp(config.Progression, state, pay.xp)
		for _, lvl in reached do
			if Progression.unlockAt(config.Progression, config.Unlocks, lvl) then
				add(endAt + 2, "unlock")
			end
		end
		-- intermission: hub actions (equip unlock, crate, merchant) happen here
		add(endAt + M.ResultsSeconds, "action")
		t = endAt + M.ResultsSeconds + M.IntermissionSeconds
	end
	table.sort(beats, function(a: Beat, b: Beat)
		return a.at < b.at
	end)
	return {
		beats = beats,
		matches = matches,
		level = state.level,
		xp = state.xp,
		progress = Progression.unlockProgress(config.Progression, config.Unlocks, state),
		firstKillAt = firstKillAt,
		firstWinAt = firstWinAt,
		coins = coins,
		tokens = tokens,
	}
end

return Pacing
