-- First-session pacing from the real config: pick a starter, rookie match,
-- results, hub, more matches, for an 18-minute session.
local Config = require("../src/shared/Config")
local Pacing = require("../src/shared/Sim/Pacing")
local Economy = require("../src/shared/Sim/Economy")

local function session()
	local P, M = Config.Pacing, Config.Match
	return Pacing.firstSession({
		pickSeconds = P.PickSeconds,
		countdown = P.CountdownSeconds,
		rookieSeconds = M.RookieSeconds,
		matchSeconds = M.Seconds,
		resultsSeconds = M.ResultsSeconds,
		hubSeconds = M.HubSecondsBetween,
		sessionSeconds = P.SessionSeconds,
		secondsPerHit = P.SecondsPerHit,
		secondsPerKill = P.SecondsPerKill,
		winRate = P.WinRate,
		rookieMatches = M.RookieMatches,
	}, function(index, won, kills, scale)
		local r = Economy.matchReward(Config.Economy, {
			won = won,
			kills = kills,
			storm = false,
			coopHumans = 0,
			firstWinToday = won and index == 1,
			durationScale = scale,
		})
		return r.xp
	end)
end

return function(t, _ctx)
	t.test("first action <= 10 s, first reward <= 120 s, no dead stretch > 45 s", function()
		local out = session()
		local s = Pacing.summarize(out.beats)
		t.ok(Config.Pacing.FirstActionSeconds <= 10, "starter cards in 10 s")
		t.ok(s.firstAction ~= nil and s.firstAction <= 10, `first action {s.firstAction}`)
		t.ok(s.firstReward ~= nil and s.firstReward <= 120, `first reward {s.firstReward}`)
		t.ok(s.longestGap <= 45, `longest gap {s.longestGap}`)
	end)

	t.test("first match is a guaranteed win by minute 2", function()
		local out = session()
		local firstMatchEnd = Config.Pacing.PickSeconds + Config.Pacing.CountdownSeconds + Config.Match.RookieSeconds
		t.ok(firstMatchEnd <= 120, `first win at {firstMatchEnd}s`)
		t.ok(out.wins >= 1, "won at least once")
	end)

	t.test("session ends 65-85% toward the next unlock", function()
		local out = session()
		local goal = Economy.nextGoal(Config.Progression, Config.Unlocks, out.xp)
		print(
			string.format(
				"    session: %d matches, %d xp, next goal '%s' at %.0f%%",
				out.matches,
				out.xp,
				goal.label,
				goal.progress * 100
			)
		)
		t.ok(goal.progress >= 0.65 and goal.progress <= 0.85, `progress {goal.progress}`)
		t.ok(out.matches >= 5, "at least 5 matches in 18 min")
	end)
end
