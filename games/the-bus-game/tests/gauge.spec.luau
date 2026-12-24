--!strict
local Gauge = require("../src/shared/Sim/Gauge")
local Tune = require("../src/shared/Sim/Tune")
return function(t: any)
	local function state(o: { [string]: any }): any
		local s: any = {
			phase = "road",
			leg = 2,
			lead = 80,
			fuel = 100,
			riders = {},
			home = {},
			coins = 5,
			crew = { { user = 1, courage = 100 } },
		}
		for k, v in o do
			s[k] = v
		end
		return s
	end
	local function ids(list: { any }): string
		local l = {}
		for _, r in list do
			table.insert(l, r.id)
		end
		return table.concat(l, " ")
	end
	t.test("a calm drive shows nothing at all", function()
		t.eq(ids(Gauge.read(Gauge.new(), state({}), 4, 0, 1, 0, Tune)), "")
	end)
	t.test("everything at once: the most urgent on top", function()
		local s = state({ lead = 8, fuel = 6, crew = { { user = 1, courage = 20 } } })
		local list = Gauge.read(Gauge.new(), s, 4, 4, 1, 0, Tune)
		t.eq(ids(list), "storm courage fuel calls")
		for _, r in list do
			t.ok(r.tense, r.id)
		end
	end)
	t.test("no flicker at the mark", function()
		local m = Gauge.new()
		t.eq(ids(Gauge.read(m, state({ lead = 29 }), 4, 0, 1, 0, Tune)), "storm")
		t.eq(ids(Gauge.read(m, state({ lead = 33 }), 4, 0, 1, 1, Tune)), "storm")
		t.eq(ids(Gauge.read(m, state({ lead = 40 }), 4, 0, 1, 2, Tune)), "")
		t.eq(ids(Gauge.read(m, state({ lead = 33 }), 4, 0, 1, 3, Tune)), "")
	end)
	t.test("kids: at a stop, and some seconds after one got on. A fake is not counted out", function()
		local m = Gauge.new()
		t.eq(ids(Gauge.read(m, state({}), 3, 0, 1, 0, Tune)), "")
		local s = state({ riders = { { rider = { id = 1 } } } })
		t.eq(ids(Gauge.read(m, s, 3, 0, 1, 1, Tune)), "kids")
		t.eq(ids(Gauge.read(m, s, 3, 0, 1, 20, Tune)), "")
		s.phase = "stop"
		local r = Gauge.read(m, s, 3, 0, 1, 21, Tune)[1]
		t.eq(r.on, 1)
		t.eq(r.of, 3)
	end)
	t.test("at Lou's: coins, and the calls once there are any", function()
		t.eq(ids(Gauge.read(Gauge.new(), state({ phase = "workshop" }), 4, 0, 1, 0, Tune)), "coins")
		t.eq(ids(Gauge.read(Gauge.new(), state({ phase = "workshop" }), 4, 2, 1, 0, Tune)), "calls coins")
	end)
end
