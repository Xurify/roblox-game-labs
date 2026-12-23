--!nocheck
local Profile = require("../src/shared/Sim/Profile")
local Finds = require("../src/shared/Sim/Finds")
return function(t)
	t.test("being caught takes nothing away, a finished floor lights a window", function()
		local p = Profile.new()
		Profile.done(p, 3.2, "moss", "first")
		Profile.caught(p, "ink", "spine")
		t.eq(p.climbed, 1)
		t.eq(p.last.plan, "spine")
		t.eq(p.closest, 3.2)
	end)
	t.test("a broken save becomes a clean one", function()
		local p = Profile.read({ climbed = -4, finds = { 1, "egg", "egg" }, strength = 9, captions = "yes", last = 3 })
		t.eq(p.climbed, 0)
		t.eq(#p.finds, 1)
		t.eq(p.strength, 3)
		t.eq(p.captions, true)
		t.eq(Profile.read(nil).climbed, 0)
	end)
	t.test("finds: new ones first, every line different", function()
		local lines = {}
		for _, f in Finds.list do
			t.ok(not lines[f.say], f.id)
			lines[f.say] = true
		end
		local have = {}
		for i, f in Finds.list do
			have[f.id] = i ~= 7
		end
		local got = Finds.choose(3, have, function()
			return 0.4
		end)
		t.eq(#got, 3)
		t.eq(got[1], 7)
	end)
end
