-- 28 days for a casual (20 min/day) and a heavy (2 h/day) player, one session a
-- day, using the same SessionSim policy as the pacing spec.
local D = require("./support/deps")
local cfg = D.cfg

local casual, casualP = D.SessionSim.days(D.simDeps, 20, 28, 11)
local heavy, heavyP = D.SessionSim.days(D.simDeps, 120, 28, 11)

local function firstDay(recs, pred): number?
	for _, r in recs do
		if pred(r) then
			return r.day
		end
	end
	return nil
end

local function totals(recs)
	local e, s = 0, 0
	for _, r in recs do
		e += r.earned
		s += r.spent
	end
	return e, s
end

return function(t, _ctx)
	t.test("casual player still has a next goal on day 28", function()
		local last = casual[28]
		t.ok(not last.allMaxed, "casual has unbought modules")
		t.ok(#last.goal > 0, "goal label: " .. last.goal)
		t.ok(D.Progression.nextUpgrade(cfg, casualP, 99) ~= nil, "a module upgrade is still ahead")
		print(string.format("    economy: casual day 28 rank %d, goal '%s'", last.rank, last.goal))
	end)

	t.test("heavy player cannot finish all content before day 14", function()
		local maxed = firstDay(heavy, function(r)
			return r.allMaxed
		end)
		t.ok(maxed == nil or maxed >= 14, "heavy maxed on day " .. tostring(maxed))
		t.ok(heavy[28].goal ~= "", "heavy still has a goal (rank/Renown)")
		print(string.format("    economy: heavy all-maxed on day %s, Renown %d", tostring(maxed), heavyP.renown))
	end)

	t.test("the Storm Wall (keel) opens on day 4-6 for both players", function()
		for name, recs in { casual = casual, heavy = heavy } do
			local d = firstDay(recs, function(r)
				return r.abyss
			end)
			t.ok(d and d >= 4 and d <= 6, name .. " keel day " .. tostring(d))
		end
	end)

	t.test("no negative balances", function()
		for _, recs in { casual, heavy } do
			for _, r in recs do
				t.ok(not r.negative and r.gleam >= 0, "day " .. r.day)
			end
		end
		t.ok(not D.Wallet.anyNegative(casualP.wallet) and not D.Wallet.anyNegative(heavyP.wallet), "final wallets")
	end)

	t.test("no runaway inflation: sinks absorb >= 60% and balances stay bounded", function()
		for name, recs in { casual = casual, heavy = heavy } do
			local e, s = totals(recs)
			t.ok(s / e >= 0.6, string.format("%s sink ratio %.2f", name, s / e))
			-- Daily income settles: week 4 earns at most 1.5x week 2.
			local wk2, wk4 = 0, 0
			for d = 8, 14 do
				wk2 += recs[d].earned
			end
			for d = 22, 28 do
				wk4 += recs[d].earned
			end
			t.ok(wk4 <= wk2 * 1.5, string.format("%s week-4/week-2 income %.2f", name, wk4 / wk2))
			-- Banked Gleam never exceeds a week of income.
			for _, r in recs do
				t.ok(r.gleam <= 7 * math.max(r.earned, 1), string.format("%s day %d hoard %d", name, r.day, r.gleam))
			end
			print(string.format("    economy: %s earned %d, spent %d (%.0f%%)", name, e, s, s / e * 100))
		end
	end)

	t.test("every rank up to the soft cap is reachable and the curve stays monotonic", function()
		local prev = 0
		for r = 1, cfg.Economy.MaxRank - 1 do
			local need = D.Economy.xpToNext(cfg.Economy, r)
			t.ok(need >= prev, "rank " .. r)
			prev = need
		end
	end)
end
