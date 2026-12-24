--!nocheck
local Config = require("../src/shared/Config")
local Profile = require("../src/shared/Sim/Profile")

return function(t)
	t.test("three rounds: a new thing, and it is said beforehand", function()
		local d = Profile.new()
		local a = Profile.finish(d, true, 61)
		t.eq(a.nextIn, 2)
		t.eq(a.record, true)
		t.eq(a.mark, 70)
		a = Profile.finish(d, false, 50)
		t.eq(a.record, false)
		t.eq(d.best, 61)
		a = Profile.finish(d, true, 90)
		t.eq(a.unlocked, "music")
		t.eq(#Profile.extras(d.rounds), 1)
	end)
	t.test("the sides change every round", function()
		local d = Profile.new()
		t.eq(Profile.family(d), 1)
		Profile.finish(d, true, 1)
		t.eq(Profile.family(d), 2)
	end)
	t.test("the level goes up when you win and down when you lose, and stays in its range", function()
		local d = Profile.new()
		t.eq(Profile.level(d), 1)
		for i = 1, 30 do
			local a = Profile.finish(d, true, 1)
			t.eq(a.level, Profile.level(d))
			t.eq(Profile.level(d), math.min(1 + i, Config.Levels))
		end
		for _ = 1, 30 do
			Profile.finish(d, false, 1)
		end
		t.eq(Profile.level(d), 1)
		for l = 2, Config.Levels do
			t.ok(Profile.skill(l) > Profile.skill(l - 1))
		end
	end)
	t.test("broken save data never breaks anything", function()
		for _, raw in { 5, "x", { rounds = "a", best = 1e9, level = -4 }, { best = 0 / 0 }, {} } do
			local d = Profile.read(raw)
			t.ok(d.rounds >= 0 and d.best >= 0 and d.best <= 100 and Profile.level(d) >= 1)
		end
		t.eq(Profile.read(nil).rounds, 0)
	end)
end
