-- The rope swing: the payout, the clean-landing window and the reach from the first deck.
local D = require("./support/deps")
local Swing = require("../src/shared/Sim/Swing")
local R = D.cfg.Swing

return function(t, _ctx)
	t.test("swing: the whole trip takes under three seconds", function()
		t.ok(Swing.total(R) >= 2 and Swing.total(R) <= 3, "total " .. Swing.total(R))
	end)

	t.test("swing: only a press near touchdown is clean", function()
		local total = Swing.total(R)
		t.ok(Swing.isClean(R, total), "dead on")
		t.ok(Swing.isClean(R, total - R.CleanWindow * 0.9), "a touch early")
		t.ok(not Swing.isClean(R, total - R.CleanWindow * 2), "too early")
		t.ok(not Swing.isClean(R, R.Out), "mashing at the wreck")
	end)

	t.test("swing: the server refuses a clean claim that could not have happened", function()
		t.ok(not Swing.believable(R, 0.2), "instant claim")
		t.ok(not Swing.believable(R, Swing.total(R) + 5), "stale claim")
		t.ok(Swing.believable(R, Swing.total(R) + 0.15), "honest claim with lag")
	end)

	t.test("swing: a strongbox beats a crate, a clean landing beats a rough one", function()
		local plain, clean = Swing.worth(R, 14, false), Swing.worth(R, 14, true)
		t.ok(plain > 14 and clean > plain, plain .. " / " .. clean)
	end)

	t.test("swing: the rope path starts and ends on its anchors", function()
		t.ok(Swing.dip(80, 0) < 0.01 and Swing.dip(80, 1) < 0.01, "no dip at the ends")
		t.ok(Swing.dip(80, 0.5) > 5, "dips in the middle")
	end)
end
