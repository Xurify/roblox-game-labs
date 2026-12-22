-- Signature spec: 1,000 simulated bot voyages from the real config.
--   traitors win 40-60%, every sabotage leaves >= 1 discoverable clue,
--   median voyage lasts 10-12 minutes.
local Config = require("../src/shared/Config")
local Match = require("../src/shared/Sim/Match")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Rng = require("../src/shared/Sim/Rng")

local GAMES = 1000

local function runGames(opts)
	local GAMES = opts.games or GAMES
	local traitorWins, durations, sabotages, withClue, discovered = 0, {}, 0, 0, 0
	local reasons = {}
	local snaps, wrong, ejections = 0, 0, 0
	for seed = 1, GAMES do
		local rng = Rng.new(seed * 7919 + (opts.salt or 0))
		local state = Match.new(Config, rng, { aurora = opts.aurora, route = opts.route, rookie = opts.rookie })
		state.phaseEnds = 12 -- a real crew gets the fire up and leaves the depot at about this time
		while state.phase ~= "Ended" do
			Match.tick(state, 1, rng, BotBrain)
		end
		if state.winner == "Traitors" then
			traitorWins += 1
		end
		reasons[state.endReason] = (reasons[state.endReason] or 0) + 1
		table.insert(durations, state.t)
		snaps += state.stats.snaps
		wrong += state.stats.wrongEjections
		ejections += state.stats.ejections
		for _, sab in state.sabotages do
			if sab.kind ~= "Diagnosis" then
				sabotages += 1
				local has, found = false, false
				for _, id in sab.clueIds do
					local c = Match.clueById(state, id)
					if c and c.discoverable then
						has = true
					end
					if c and c.discovered then
						found = true
					end
				end
				if has then
					withClue += 1
				end
				if found then
					discovered += 1
				end
			end
		end
	end
	table.sort(durations)
	return {
		traitorRate = traitorWins / GAMES,
		median = durations[math.floor(GAMES / 2)],
		sabotages = sabotages,
		withClue = withClue,
		discoveredRate = if sabotages > 0 then discovered / sabotages else 0,
		reasons = reasons,
		snaps = snaps / GAMES,
		wrongEjections = wrong / GAMES,
		ejections = ejections / GAMES,
	}
end

return function(t, _ctx)
	local r = runGames({})
	print(
		string.format(
			"  voyage sim: traitors %.1f%%, median %.1f min, %d sabotages, %.0f%% found by crew, %.2f ejections (%.2f wrong), %.2f snaps/game",
			r.traitorRate * 100,
			r.median / 60,
			r.sabotages,
			r.discoveredRate * 100,
			r.ejections,
			r.wrongEjections,
			r.snaps
		)
	)
	for reason, n in r.reasons do
		print(string.format("    %4d  %s", n, reason))
	end

	t.test("traitors win 40-60% of 1,000 simulated voyages", function()
		t.ok(r.traitorRate >= 0.40 and r.traitorRate <= 0.60, `traitor win rate {r.traitorRate}`)
	end)
	t.test("every sabotage leaves at least one discoverable clue", function()
		t.ok(r.sabotages > GAMES, "sabotage actually happens (got " .. r.sabotages .. ")")
		t.eq(r.withClue, r.sabotages, "sabotages with a discoverable clue")
		t.ok(r.discoveredRate >= 0.5, `crew find clues in practice: {r.discoveredRate}`)
	end)
	t.test("median voyage lasts 10-12 minutes", function()
		t.ok(r.median >= 600 and r.median <= 720, `median {r.median}s`)
	end)
	t.test("junction route with blizzard stays balanced (35-65%)", function()
		local j = runGames({ route = "Junction", salt = 17, games = 300 })
		print(string.format("  junction: traitors %.1f%%, median %.1f min", j.traitorRate * 100, j.median / 60))
		t.ok(j.traitorRate >= 0.35 and j.traitorRate <= 0.65, `junction traitor rate {j.traitorRate}`)
	end)
	t.test("aurora night produces more found clues and favours the crew", function()
		local a = runGames({ aurora = true, salt = 31, games = 300 })
		print(string.format("  aurora: traitors %.1f%%, found %.0f%%", a.traitorRate * 100, a.discoveredRate * 100))
		t.ok(a.discoveredRate >= r.discoveredRate, "aurora finds at least as many clues")
		t.ok(
			a.traitorRate >= 0.15 and a.traitorRate < r.traitorRate,
			`aurora favours crew but stays contested: {a.traitorRate}`
		)
	end)
	t.test("rookie voyages favour the crew without a free win", function()
		local k = runGames({ rookie = true, salt = 53, games = 300 })
		print(string.format("  rookie: traitors %.1f%%", k.traitorRate * 100))
		t.ok(k.traitorRate < r.traitorRate and k.traitorRate >= 0.1, `rookie traitor rate {k.traitorRate}`)
	end)
end
