local Profile = require("../src/shared/Sim/Profile")

local function home(kind, n)
	local list = {}
	for _ = 1, n do
		table.insert(list, { kind = kind, version = 1, pay = 5 })
	end
	return list
end

return function(t)
	t.test("first night: a new best and the mark after it", function()
		local d = Profile.new()
		local e = Profile.finish(d, true, home("hare", 4), nil)
		t.ok(e.isBest)
		t.eq(e.people, 4)
		t.eq(e.mark, 5)
		t.eq(d.night, 2)
		t.eq(d.coins, 20)
	end)
	t.test("not a best, and a lost night keeps everything", function()
		local d = Profile.new()
		Profile.finish(d, true, home("hare", 4), nil)
		local e = Profile.finish(d, true, home("moth", 2), nil)
		t.ok(not e.isBest)
		t.eq(e.best, 4)
		local coins, night = d.coins, d.night
		local lost = Profile.finish(d, false, home("moth", 3), nil)
		t.eq(lost.people, 0)
		t.eq(d.coins, coins)
		t.eq(d.night, night, "same night again")
	end)
	t.test("three of a kind make a regular, once", function()
		local d = Profile.new()
		t.eq(#Profile.finish(d, true, home("moth", 2), nil).regular, 0)
		t.eq(Profile.finish(d, true, home("moth", 1), nil).regular[1], "moth")
		t.eq(#Profile.finish(d, true, home("moth", 1), nil).regular, 0)
	end)
	t.test("broken saves never stop the game", function()
		for _, raw in { 5, "x", {}, { coins = -4, night = 0 / 0, kinds = 3, parts = { stove = 1 }, paint = "red" } } do
			local d = Profile.read(raw)
			t.eq(d.coins, 0)
			t.ok(d.night >= 1)
			t.eq(d.paint, "")
		end
		t.eq(Profile.read(nil).night, 1)
	end)
	t.test("saved and loaded is the same", function()
		local d = Profile.new()
		Profile.finish(d, true, home("moth", 4), { kind = "hare", seed = 9, version = 2 })
		d.coins = 500
		Profile.buy(d, "stove")
		Profile.buy(d, "red")
		local e = Profile.read(d)
		t.eq(e.coins, d.coins)
		t.eq(e.paint, "red")
		t.eq(e.waiting.kind, "hare")
		t.eq(Profile.count(e, "moth"), 4)
	end)
	t.test("you can not buy what you can not pay", function()
		local d = Profile.new()
		t.ok(not Profile.buy(d, "stove"))
		t.ok(not Profile.buy(d, "nothing"))
	end)
	t.test("the line of a night: night 1 is fixed, a new stop comes early, no stop twice in a row", function()
		local ready = {
			{ id = "A", number = 1, leg = "sea" },
			{ id = "B", number = 2, leg = "town" },
			{ id = "C", number = 3, leg = "paper" },
			{ id = "D", number = 4, leg = "town" },
		}
		local d = Profile.new()
		local first = Profile.line(d, ready, 1, 8)
		t.eq(first[1].id .. first[2].id, "AB")
		d.night, d.home, d.stops = 2, 4, { A = 1, B = 1 }
		for seed = 1, 40 do
			local l = Profile.line(d, ready, seed, 8)
			t.eq(#l, 8)
			t.eq(l[1].id, "C")
			for i = 2, 8 do
				t.ok(l[i].id ~= l[i - 1].id, "twice in a row")
				t.ok(l[i].id ~= "D", "not open yet")
			end
		end
		t.eq(#Profile.line(d, { ready[1] }, 3, 5), 5, "one stop alone still works")
	end)
end
