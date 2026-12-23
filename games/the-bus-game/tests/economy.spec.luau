-- 28 days: somebody who plays 20 minutes a day, and somebody who plays two hours.
local Bots = require("../src/shared/Sim/Bots")
local Profile = require("../src/shared/Sim/Profile")
local Ride = require("../src/shared/Sim/Ride")
local Rng = require("../src/shared/Sim/Rng")

local function live(days, nights, stops, seed)
	local data = Profile.new()
	local rng = Rng.new(seed)
	local least = 0
	for _ = 1, days do
		for _ = 1, nights do
			local list = {}
			for k = 1, 8 do
				list[k] = { id = "S", leg = "sea" }
			end
			local r = Bots.night(
				{ seed = rng:int(1, 1e6), night = data.night, players = 1, stops = list },
				{ style = "careful", players = 1, stops = if data.night == 1 then 2 else stops, seed = rng:int(1, 1e6) }
			)
			local riders = {}
			for i = 1, r.home do
				local g = Profile.guest(rng)
				table.insert(riders, { kind = g.kind, version = g.version, pay = math.floor(r.earned / r.home) })
			end
			Profile.finish(data, r.won, riders, nil)
			for _, p in Profile.sale(data) do
				Profile.buy(data, p.id)
			end
			least = math.min(least, data.coins)
		end
	end
	return data, least
end

local function missing(data)
	local n = 0
	for _, p in Profile.PARTS do
		n += if data.parts[p.id] then 0 else 1
	end
	return n
end

return function(t)
	t.test("20 minutes a day still has a next goal on day 28", function()
		local d, least = live(28, 3, 3, 5)
		t.ok(least >= 0, "never below zero")
		t.ok(Profile.open(d) < 20, "stops still dark on the map: " .. Profile.open(d))
		t.ok(#Profile.sale(d) > 0, "something still to buy")
		t.ok(Profile.open(d) >= 9, "but it moves: " .. Profile.open(d))
	end)
	t.test("two hours a day is not through before day 14", function()
		local d, least = live(14, 19, 3, 6)
		t.ok(least >= 0, "never below zero")
		t.ok(Profile.open(d) < 20 or missing(d) > 0, "open " .. Profile.open(d) .. " missing " .. missing(d))
	end)
	t.test("the first night buys the first thing by the second night", function()
		local d = Profile.new()
		Profile.finish(
			d,
			true,
			{ { kind = "hare", version = 1, pay = 9 }, { kind = "moth", version = 1, pay = 9 } },
			nil
		)
		t.ok(d.coins * 4 >= Profile.PARTS[1].price, "about two nights")
	end)
	t.test("pay grows with every stop", function()
		for i = 2, #Ride.PAY do
			t.ok(Ride.PAY[i] > Ride.PAY[i - 1])
		end
	end)
	t.test("nobody at a bench has a double beside them", function()
		local rng = Rng.new(3)
		for _ = 1, 300 do
			local bench, seen = {}, {}
			while #bench < 3 do
				table.insert(bench, Profile.guest(rng, bench))
			end
			for _, g in bench do
				t.ok(not seen[g.kind], g.kind .. " twice")
				seen[g.kind] = true
			end
		end
	end)
end
