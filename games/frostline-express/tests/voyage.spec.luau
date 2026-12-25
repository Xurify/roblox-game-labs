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
			local chase = state.chase
			if opts.snatch and chase and not chase.clue and state.t >= chase.from then
				for _, m in state.members do
					if not m.traitor and Match.snatch(state, m.id, rng, BotBrain) then
						break
					end
				end
			end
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
	t.test("the chase in the dark: one honest snatch each, a real scrap, and the hunt goes on", function()
		local got = 0
		for seed = 1, 60 do
			local rng = Rng.new(seed * 977)
			local state = Match.new(Config, rng, { rookie = seed % 2 == 0 })
			state.phaseEnds = 12
			while state.phase ~= "Ended" and not state.chase do
				Match.tick(state, 1, rng, BotBrain)
			end
			local chase = state.chase
			if chase then
				local culprit = state.byId[chase.culprit]
				local crew = nil
				for _, m in state.members do
					if not m.traitor and Match.isActive(state, m) then
						crew = crew or m
					end
				end
				t.ok(not Match.snatch(state, crew.id, rng, BotBrain), "too soon does not count")
				state.t = chase.from + 0.1
				t.ok(not Match.snatch(state, culprit.id, rng, BotBrain), "a saboteur cannot snatch")
				local ok, coat = Match.snatch(state, crew.id, rng, BotBrain)
				t.ok(ok and coat == culprit.coat, "the scrap is the saboteur's own coat")
				t.ok(not Match.snatch(state, crew.id, rng, BotBrain), "one snatch each")
				local c = Match.clueById(state, chase.clue)
				t.ok(c.discovered and c.torn, "it goes straight into the casebook")
				local wearing = 0
				for _, m in state.members do
					wearing += if m.coat == coat then 1 else 0
				end
				t.ok(wearing >= 2, `{wearing} wear that coat`)
				got += 1
			end
		end
		t.ok(got >= 50, `{got} chases in 60 voyages`)
		local base = runGames({ salt = 71, games = 400 })
		local k = runGames({ salt = 71, games = 400, snatch = true })
		local rook = runGames({ rookie = true, salt = 53, games = 300, snatch = true })
		print(
			string.format(
				"  chase: traitors %.1f%% without a scrap, %.1f%% with one every time, rookie %.1f%%; median %.1f / %.1f min",
				base.traitorRate * 100,
				k.traitorRate * 100,
				rook.traitorRate * 100,
				k.median / 60,
				rook.median / 60
			)
		)
		t.ok(k.traitorRate >= 0.3 and k.traitorRate <= 0.6, `traitor rate with a scrap {k.traitorRate}`)
		t.ok(rook.traitorRate >= 0.08, `rookie traitor rate with a scrap {rook.traitorRate}`)
	end)
	t.test("two bots at most answer one alarm, the others keep their own jobs", function()
		local ALARMS = { Repair = true, FixBrakes = true, Investigate = true, Apprehend = true }
		local worst, answered = 0, 0
		for seed = 1, 60 do
			local rng = Rng.new(seed * 4231)
			local state = Match.new(Config, rng, {})
			while state.phase ~= "Ended" do
				Match.tick(state, 1, rng, BotBrain)
				local at = {}
				for _, m in state.members do
					if m.status == "Active" and not m.traitor and ALARMS[m.task or ""] and m.taskEnds > state.t then
						local place = m.task .. (if m.task == "Apprehend" then m.taskArg else m.car)
						at[place] = (at[place] or 0) + 1
						answered += 1
						worst = math.max(worst, at[place])
					end
				end
			end
		end
		print(`  alarms: at most {worst} bots at one of them`)
		t.ok(answered > 0, "somebody goes")
		t.ok(worst <= 2, `{worst} bots at one alarm`)
	end)
	t.test("a left-behind player hangs one red lamp a leg, and the crew leans that way", function()
		local rng = Rng.new(5)
		local state = Match.new(Config, rng, {})
		local out, suspect = state.members[1], state.members[2]
		Match.enterTravel(state)
		t.ok(not (Match.hangLamp(state, out.id, suspect.id)), "nobody still aboard has a lamp")
		out.status = "Brig"
		local before = {}
		for _, m in state.members do
			before[m.id] = m.soft[suspect.id] or 0
		end
		t.ok((Match.hangLamp(state, out.id, suspect.id)), "the first lamp of the leg is lit")
		t.ok(not (Match.hangLamp(state, out.id, state.members[3].id)), "only one lamp a leg")
		local leaned = 0
		for _, m in state.members do
			if m.isBot and not m.traitor and (m.soft[suspect.id] or 0) > before[m.id] then
				leaned += 1
			end
		end
		t.ok(leaned >= 3, `bots lean towards the lamp: {leaned}`)
		out.traitor, suspect.traitor = false, true
		t.eq(Match.lampTrue(state, out.id), true, "a lamp on a traitor is a right guess")
		suspect.traitor = false
		t.eq(Match.lampTrue(state, out.id), false, "a lamp on an innocent is not")
		state.leg += 1
		t.ok((Match.hangLamp(state, out.id, state.members[3].id)), "a new leg, a new lamp")
	end)

	t.test("jobs have real input variety beyond hold-E and two-person jobs speed up with a helper", function()
		local modes: { [string]: boolean } = {}
		for _, kind in { "ThrowSwitch", "Shovel", "Stoke", "Cook", "Repair", "FixBrakes" } do
			local spec = Match.jobSpec(kind)
			modes[spec.mode] = true
		end
		t.ok(modes.tap and modes.burst and modes.hold and modes.coop, "all four job modes represented")
		t.eq(Match.jobSpec("ThrowSwitch").hold, 0, "switch is instant tap")
		t.eq(Match.jobSpec("Stoke").taps, 3, "stoke is rapid 3-tap bellows")
		local solo = Match.coopHold(3.2, 0)
		local duo = Match.coopHold(3.2, 1)
		t.ok(duo < solo * 0.6, "two-person assist cuts hold time in half")
		t.ok(Match.coopBonusXp(20, 1) > Match.coopBonusXp(20, 0), "two-person job pays bonus XP")
	end)
end
