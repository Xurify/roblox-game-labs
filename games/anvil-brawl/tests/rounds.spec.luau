-- Round results: first run, new best, not a best, nothing happened, and running scores.
local Config = require("../src/shared/Config")
local Profile = require("../src/shared/Sim/Profile")
local Rounds = require("../src/shared/Sim/Rounds")

return function(t, _ctx)
	t.test("pit: first run has nothing to compare with, then best and short of best are honest", function()
		local d = Profile.default(0, Config)
		local a = Rounds.pit(d, 3)
		t.ok(a.first and not a.isBest, "first run")
		t.eq(a.next, 4, "aim one further")
		local b = Rounds.pit(d, 5)
		t.ok(b.isBest and b.before == 3 and b.best == 5, "new best")
		local c = Rounds.pit(d, 2)
		t.ok(not c.isBest and not c.first, "not a best")
		t.eq(c.next, 5, "aim at your own best again")
		t.eq(d.pitBest, 5, "a worse run never lowers the record")
		t.ok(not Rounds.pit(d, 5).isBest, "level with your best is not a new best")
	end)

	t.test("the guided visit is still not a record after a rejoin", function()
		local d = Profile.sanitize({ bestWave = 1, pitBest = 0 }, 0, Config)
		t.eq(d.pitBest, 0, "no run yet")
		local r = Rounds.pit(d, 3)
		t.ok(r.first and not r.isBest, "the first real run is the first mark, not a new best")
	end)

	t.test("old saves: the best cleared wave becomes the furthest wave", function()
		local d = Profile.sanitize({ bestWave = 7, rivals = { Rivet = { w = 2, l = "x" }, Bad = 4 } }, 0, Config)
		t.eq(d.pitBest, 7, "carried over")
		t.eq(d.rivals.Rivet.w, 2, "kept")
		t.eq(d.rivals.Rivet.l, 0, "repaired")
		t.eq(d.rivals.Bad, nil, "dropped")
	end)

	t.test("duels keep a running score per named rival", function()
		local r = {}
		Rounds.duel(r, "Rivet", true)
		Rounds.duel(r, "Rivet", false)
		local s = Rounds.duel(r, "Rivet", true)
		t.ok(s.w == 2 and s.l == 1, "2 to 1")
		t.eq(Rounds.duel(r, "Flux", false).l, 1, "separate rival")
	end)

	t.test("the reason names the widest gap, or skill when the weapons match", function()
		local a = { damage = 10, reach = 9, cooldown = 0.5 }
		local b = { damage = 9, reach = 6, cooldown = 0.5 }
		t.eq(Rounds.edge(a, b).key, "reach", "reach")
		t.eq(Rounds.edge(a, a).key, "skill", "same weapon")
		local n, v = Rounds.worst({ ["Ember Imp"] = 12.4, ["Scrap Golem"] = 30 })
		t.ok(n == "Scrap Golem" and v == 30, "worst enemy")
		t.eq((Rounds.worst({})), nil, "nothing hurt you")
	end)
end
