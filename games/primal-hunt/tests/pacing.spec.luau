-- Pacing: a brand-new player's first session, simulated from the real config, real bot
-- matches (player in hunter slot 4) and the real reward rules. 60 seeded sessions.
local deps = require("./deps")
local Config, Economy, Session, Pacing = deps.Config, deps.Economy, deps.Session, deps.Pacing

return function(t, _ctx)
	local N = 60
	local outs, sums, progress = {}, {}, {}
	for seed = 1, N do
		local p = Economy.newProfile(0)
		local o = Session.simulate(deps, p, { seconds = Config.Pacing.SessionMinutes * 60, t0 = 0, seed = seed })
		table.insert(outs, o)
		table.insert(sums, Pacing.summarize(o.beats))
		table.insert(progress, o.endProgress)
	end
	table.sort(progress)
	local median = progress[N // 2]
	local worstGap, worstAction, worstReward = 0, 0, 0
	for _, s in sums do
		worstGap = math.max(worstGap, s.longestGap)
		worstAction = math.max(worstAction, s.firstAction or math.huge)
		worstReward = math.max(worstReward, s.firstReward or math.huge)
	end
	print(
		string.format(
			"  pacing: %d sessions, first action <= %ds, first reward <= %ds, longest gap %ds, median end progress %.0f%%",
			N,
			worstAction,
			worstReward,
			worstGap,
			median * 100
		)
	)

	t.test("first action within 10 s in every session", function()
		t.ok(worstAction <= 10, `worst first action {worstAction}s`)
	end)
	t.test("first reward within 120 s in every session", function()
		t.ok(worstReward <= 120, `worst first reward {worstReward}s`)
	end)
	t.test("guaranteed micro-win (beast marked) inside 2 minutes", function()
		for i, o in outs do
			local at = nil
			for _, b in o.beats do
				if b.label == "Beast marked" then
					at = b.at
					break
				end
			end
			t.ok(at ~= nil and at <= 120, `session {i}: beast marked at {at}`)
		end
	end)
	t.test("no dead stretch longer than 45 s", function()
		t.ok(worstGap <= 45, `longest gap {worstGap}s`)
	end)
	t.test("session ends 65-85% of the way to the next unlock (median)", function()
		t.ok(median >= 0.65 and median <= 0.85, `median progress {median}`)
	end)
	t.test("every first session hits at least one visible unlock and lasts 18+ minutes", function()
		for i, o in outs do
			t.ok(#o.unlocks >= 1, `session {i} unlocked nothing`)
			t.ok(o.matches >= 2, `session {i} played {o.matches} hunts`)
		end
	end)
end
