-- Round results: first run, new best, not a best, nothing happened, and running scores.
local Blueprint = require("../src/shared/Sim/Blueprint")
local Combat = require("../src/shared/Sim/Combat")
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

	t.test("rival reads and punishes the third swing in a row, then resets on pause", function()
		local mash, saw, isRead = 0, 0, false
		mash, saw, isRead = Combat.rhythm(mash, 10.0, saw, 0.7, Config)
		t.eq(mash, 1, "first swing")
		t.ok(not isRead, "not read yet")
		mash, saw, isRead = Combat.rhythm(mash, 10.8, saw, 0.7, Config)
		t.eq(mash, 2, "second swing")
		t.ok(not isRead, "still not read")
		mash, saw, isRead = Combat.rhythm(mash, 11.6, saw, 0.7, Config)
		t.eq(mash, 3, "third swing in a row")
		t.ok(isRead, "third swing triggers read punish")

		local fastWind, fastMult = Combat.punishStats(1.0, true, Config)
		local normalWind, normalMult = Combat.punishStats(1.0, false, Config)
		t.ok(fastWind < normalWind, "punish windup is faster")
		t.ok(fastMult > normalMult, "punish damage is stronger")

		mash, saw, isRead = Combat.rhythm(mash, 14.0, saw, 0.7, Config)
		t.eq(mash, 1, "pause resets rhythm count")
		t.ok(not isRead, "pause avoids punish")
	end)

	t.test("beaten rival rebuilds weapon with a named counter part against winner edge", function()
		local base = Blueprint.copy(Config.Presets.starter)
		local budget = { weight = 14, power = 6 }
		local allowed = { "handle", "hammer", "rocket", "blade" }
		local baseSerial = Blueprint.serialize(base)

		local vsReach = Blueprint.counterRebuild(base, "reach", budget, Config, allowed)
		t.ok(Blueprint.validate(vsReach.bp, budget, Config).ok, "counter vs reach is valid")
		t.ok(Blueprint.serialize(vsReach.bp) ~= baseSerial, "rematch weapon changed")
		t.eq(vsReach.partId, "rocket", "counters reach with rocket speed")
		t.eq(vsReach.partName, "Rocket", "names the changed part")

		local vsSpeed = Blueprint.counterRebuild(base, "speed", budget, Config, allowed)
		t.ok(Blueprint.validate(vsSpeed.bp, budget, Config).ok, "counter vs speed is valid")
		t.ok(Blueprint.serialize(vsSpeed.bp) ~= baseSerial, "rematch weapon changed vs speed")
		t.eq(vsSpeed.partId, "hammer", "counters speed with heavy hammer")
		t.eq(vsSpeed.partName, "Hammer Head", "names Hammer Head")

		-- Tight budget (already full): must still swap a part cleanly
		local fullBp = Blueprint.copy(Config.Presets.rocketHammer)
		local tight = { weight = 11, power = 3 }
		local swapped = Blueprint.counterRebuild(fullBp, "speed", tight, Config, allowed)
		t.ok(Blueprint.validate(swapped.bp, tight, Config).ok, "tight budget swap stays valid")
		t.ok(Blueprint.serialize(swapped.bp) ~= Blueprint.serialize(fullBp), "tight budget still changes weapon")
		t.ok(#swapped.partName > 0, "names swapped part")
	end)
end
