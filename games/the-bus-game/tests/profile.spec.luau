-- What stays when you leave, and the shop.
local Profile = require("../src/shared/Sim/Profile")

return function(t)
	t.test("a trip pays, counts the kids and opens the next stage after the fifth", function()
		local d = Profile.new()
		Profile.earn(d, 72.6, { "kid_01", "kid_01", "kid_09" })
		t.eq(d.coins, 72)
		t.eq(d.home.kid_01, 2)
		for trip = 1, 4 do
			Profile.finished(d, trip)
			t.eq(d.reached, 1)
		end
		Profile.finished(d, 5)
		t.eq(d.reached, 6)
		t.eq(d.best, 5)
		Profile.finished(d, 2)
		t.eq(d.best, 5, "a shorter run takes nothing away")
	end)
	t.test("you can not buy what you can not pay, what you have, or what is not built yet", function()
		local d = Profile.new()
		t.ok(not Profile.buy(d, "seats", 1))
		t.ok(not Profile.buy(d, "nothing", 1))
		t.ok(not Profile.buy(d, nil, 1))
		d.coins = 5000
		t.ok(Profile.buy(d, "seats", 1))
		t.eq(d.coins, 5000 - 320)
		t.ok(not Profile.buy(d, "seats", 1), "only once")
		t.ok(not Profile.buy(d, "stairs", 1), "comes with the boat")
		t.ok(not Profile.buy(d, "floor2", 2), "no second floor without stairs")
		for _ = 1, 3 do
			t.ok(Profile.buy(d, "bell", 1))
		end
		t.ok(not Profile.buy(d, "bell", 1), "three on the shelf are enough")
	end)
	t.test("saved and loaded is the same", function()
		local d = Profile.new()
		d.coins = 2000
		Profile.buy(d, "curtains", 1)
		Profile.buy(d, "paint", 1)
		Profile.buy(d, "thermos", 1)
		Profile.earn(d, 10, { "kid_12" })
		Profile.finished(d, 7)
		d.log.tapper, d.animal, d.stripe = true, "goat", 4
		local e = Profile.read(d)
		for _, k in { "coins", "paint", "animal", "stripe", "best", "reached", "trips" } do
			t.eq((e :: any)[k], (d :: any)[k], k)
		end
		t.ok(e.parts.curtains and e.log.tapper)
		t.eq(e.small.thermos, 1)
		t.eq(e.home.kid_12, 1)
	end)
	t.test("broken saves never stop the game", function()
		for _, raw in
			{
				5,
				"x",
				{},
				{ v = 2, coins = -4, best = 0 / 0, parts = { seats = 1, boat = true }, paint = "red", small = 3 },
				{ v = 2, home = { kid_99 = 3, [4] = 2 }, reached = 8.5, stripe = "a", log = { 1, 2 } },
			}
		do
			local d = Profile.read(raw)
			t.eq(d.coins, 0)
			t.eq(d.best, 0)
			t.eq(next(d.parts), nil)
			t.eq(next(d.home), nil)
			t.eq(d.paint, "sun")
			t.eq(d.stripe, 1)
			t.eq(d.reached % 5, 1)
		end
		t.eq(Profile.read(nil).trips, 0)
	end)
end
