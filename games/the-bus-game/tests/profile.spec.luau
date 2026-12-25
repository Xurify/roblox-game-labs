-- What stays when you leave, and the shop.
local Claim = require("../src/shared/Sim/Claim")
local Profile = require("../src/shared/Sim/Profile")
local Plain = require("./plain")
local Run = require("../src/shared/Sim/Run")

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
	t.test("a save of the game before all of this loads, loses nothing and plays on", function()
		-- written by the version of main of 2026-12-25 after seven trips of a simulated player
		local old = {
			v = 2,
			trips = 7,
			best = 7,
			reached = 6,
			coins = 944,
			animal = "",
			stripe = 1,
			paint = "sun",
			album = { "bear:1:driver:1", "bear:1:fixer:2", "bear:1:sleep:3" },
			done = { asleep = 3, bag = 2, blanket = 3, curtain = 1, scared = 2, window = 3 },
			home = { kid_01 = 3, kid_12 = 3, kid_32 = 4, kid_52 = 1 },
			log = { fire = true, hitchhiker = true, tapper = true },
			parts = { cocoa2 = true, lamps = true },
			kinds = {},
			set = {},
			small = {},
		}
		local data: any = Profile.read(old)
		for k, x in old :: any do
			t.ok(data[k] ~= nil, k .. " is lost")
			if type(x) == "table" then
				for i, y in x do
					t.eq(data[k][i], y, k .. "." .. tostring(i))
				end
			else
				t.eq(data[k], x, k)
			end
		end
		local r: any = Run.new({ bus = Plain.BusPlan, sample = Plain.Sample.plan, seed = 5, now = 0 })
		r:join(1, data)
		for _ = 1, 300 do
			r:step(0.1)
		end
		t.eq(data.coins, 944)
		t.ok(r.trip ~= nil and r.trip:state() ~= nil)
	end)
	t.test("a save belongs to one server at a time: leaving and joining at once loses nothing", function()
		local store: any = nil
		local function update(f: (any) -> any): any -- as UpdateAsync does it
			local new = f(store)
			if new ~= nil then
				store = new
			end
			return new
		end
		t.ok(update(function(raw)
			return Claim.take(raw, "A", false)
		end))
		update(function(raw)
			return Claim.put(raw, "A", { coins = 10 }, false)
		end)
		-- they join server B while A still has to write the last trip
		t.eq(
			update(function(raw)
				return Claim.take(raw, "B", false)
			end),
			nil,
			"B has to wait"
		)
		update(function(raw)
			return Claim.put(raw, "A", { coins = 90 }, true)
		end)
		local got = update(function(raw)
			return Claim.take(raw, "B", false)
		end)
		t.eq(got.data.coins, 90)
		-- A comes back late: too late
		t.eq(
			update(function(raw)
				return Claim.put(raw, "A", { coins = 10 }, true)
			end),
			nil
		)
		t.eq(
			update(function(raw)
				return Claim.free(raw, "A")
			end),
			nil
		)
		t.eq(store.data.coins, 90)
		-- B crashed and never let go: C takes it in the end
		t.eq(Claim.take(store, "C", false), nil)
		t.eq((Claim.take(store, "C", true) :: any).data.coins, 90)
	end)
end
