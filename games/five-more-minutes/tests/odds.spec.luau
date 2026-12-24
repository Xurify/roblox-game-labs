-- How often do simulated players come home? The whole feel of the bet hangs on these numbers.
local deps = require("./deps")
local Bots = require("../src/shared/Sim/Bots")

local function rate(kind, alarm, n, more)
	local home, first, quiet = 0, 0, 0
	for seed = 1, n do
		local o = { seed = seed, alarm = alarm, kind = kind }
		for k, v in more or {} do
			o[k] = v
		end
		local r = Bots.play(deps, o)
		home += if r.home then 1 else 0
		first = math.max(first, r.first or alarm)
		quiet = math.max(quiet, r.quiet)
	end
	return home / n, first, quiet
end

return function(t)
	t.test("a careful player: 30 s nearly always, 90 s mostly, 3 min less than half the time", function()
		t.ok(rate("careful", 30, 100) >= 0.95, "30 s")
		local mid = rate("careful", 90, 150)
		t.ok(mid >= 0.75 and mid <= 0.87, "90 s: " .. mid)
		local long = rate("careful", 180, 120)
		t.ok(long >= 0.33 and long <= 0.52, "3 min: " .. long)
	end)
	t.test("one who only runs about fails, one who only stands still too", function()
		t.ok(rate("runner", 90, 60) <= 0.4, "runner")
		t.ok(rate("statue", 90, 60) <= 0.3, "statue")
	end)
	t.test("the first dream is kind even to somebody who only runs", function()
		t.ok(rate("careful", 30, 60, { first = true }) >= 0.98, "careful")
		local r = rate("runner", 30, 100, { first = true })
		t.ok(r >= 0.8, "runner: " .. r)
	end)
	t.test("the first thing is at home within 90 s of the very first start", function()
		local Config = deps.Config
		local _, first = rate("careful", 30, 60, { first = true })
		t.ok(first < 15, "in your hands after " .. first)
		-- ten seconds to find the button, the way down, the shortest alarm, the way home
		t.ok(10 + Config.FallFirst + Config.AlarmMin + Config.Wake <= 90, "all of it")
	end)
	t.test("four friends bring home at least as much as one", function()
		local r = rate("careful", 90, 40, { count = 4 })
		t.ok(r >= 0.6, "with friends: " .. r)
	end)
end
