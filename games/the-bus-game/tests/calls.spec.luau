-- The private school: what a kid has to complain about, how it is made up for, and what the calls to the school do (Sim/Calls)
local Tune = require("../src/shared/Sim/Tune")
local make = require("../src/shared/Sim/Calls")

local function trip(calls)
	local told, said = {}, {}
	local Calls = make({
		tell = function(_, topic, d)
			table.insert(told, { topic, d })
		end,
		say = function(_, line)
			table.insert(said, line)
		end,
		chase = function()
			return false
		end,
		near = function()
			return true
		end,
		seatAt = function()
			return vector.zero
		end,
		flat = function()
			return 99
		end,
		credit = function() end,
		carry = function(_, member, item)
			member.item = item
		end,
		drop = function(_, member)
			member.item = nil
		end,
	})
	local over = nil
	local self = {
		tune = Tune,
		parts = {},
		riders = {},
		members = {},
		mess = {},
		windows = {},
		bus = { SEATS = { { row = 1 } }, WINDOWS = {}, CANDY_JAR = { Position = vector.zero } },
		stats = {},
		t = 0,
		phase = "road",
		coins = 50,
		rng = {
			int = function(_, a)
				return a
			end,
		},
		dark = function()
			return false
		end,
		finish = function(me, why)
			over, me.over = why, true
		end,
	}
	Calls.new(self, nil, { calls = calls })
	local function takeAndGive(member, id)
		Calls.use(self, member, "jar")
		Calls.use(self, member, "candy", id)
	end
	local function kid(id)
		self.riders[id] = { rider = { id = id }, seat = 1, mood = 0.5, busy = 0 }
		return self.riders[id]
	end
	local function pass(seconds)
		for _ = 1, seconds * 10 do
			self.t += 0.1
			Calls.step(self, 0.1)
		end
	end
	local function count(topic)
		local n = 0
		for _, e in told do
			n += if e[1] == topic then 1 else 0
		end
		return n
	end
	return Calls,
		self,
		{
			kid = kid,
			pass = pass,
			count = count,
			takeAndGive = takeAndGive,
			told = told,
			said = said,
			why = function()
				return over
			end,
		}
end

return function(t)
	t.test("two complaints at one stop are one call, and it comes some seconds later", function()
		local C, s, x = trip()
		for id = 1, 2 do
			C.gaveUp(s, x.kid(id), "cold")
			C.homeward(s, s.riders[id], "fox")
		end
		t.eq(x.count("complain"), 2, "both tell it at the door at once")
		x.pass(Tune.CALLS_AFTER - 2)
		t.eq(s.calls, 0, "the phone has not rung yet")
		x.pass(4)
		t.eq(s.calls, 1)
	end)
	t.test("a kid that got what it wanted, or a candy, has nothing to tell", function()
		local C, s, x = trip()
		local a, b = x.kid(1), x.kid(2)
		C.gaveUp(s, a, "cold")
		C.gaveUp(s, b, "scared")
		C.cared(s, a)
		x.takeAndGive({ user = 1 }, 2)
		C.homeward(s, a, "fox")
		C.homeward(s, b, "fox")
		t.eq(x.count("complain"), 0)
		t.eq(s.candy, Tune.CANDY - 1)
	end)
	t.test("candy forgives at most one complaint per kid, and still lifts a happy kid's mood", function()
		local C, s, x = trip()
		local a = x.kid(1)
		local b = x.kid(2)
		C.gaveUp(s, a, "cold")
		C.gaveUp(s, a, "scared")
		local m = { user = 1 }
		x.takeAndGive(m, 1)
		x.takeAndGive(m, 1)
		x.takeAndGive(m, 2)
		t.eq(s.candy, Tune.CANDY - 3)
		t.eq(#a.gripes, 1)
		t.ok(b.mood > 0.5, "happy kid got a mood lift")
	end)
	t.test("the jar runs out", function()
		local C, s, x = trip()
		local m = { user = 1 }
		for id = 1, Tune.CANDY + 1 do
			C.gaveUp(s, x.kid(id), "cold")
			x.takeAndGive(m, id)
		end
		t.eq(s.candy, 0)
		t.eq(#s.riders[Tune.CANDY + 1].gripes, 1)
	end)
	t.test("the third call costs coins, never more than there are", function()
		for _, has in { 50, 10 } do
			local C, s, x = trip(Tune.CALLS_WARN - 1)
			s.coins = has
			C.gaveUp(s, x.kid(1), "cold")
			C.homeward(s, s.riders[1], "fox")
			x.pass(Tune.CALLS_AFTER + 8)
			t.eq(s.coins, math.max(0, has - Tune.CALLS_FINE))
			t.eq(x.why(), nil)
		end
	end)
	t.test("the fifth call ends the job, on the road and at the workshop", function()
		local C, s, x = trip(Tune.CALLS_FIRED - 1)
		C.gaveUp(s, x.kid(1), "cold")
		C.homeward(s, s.riders[1], "fox")
		x.pass(Tune.CALLS_AFTER + 8)
		t.eq(x.why(), "fired")
		C, s, x = trip(Tune.CALLS_FIRED - 1)
		C.gaveUp(s, x.kid(1), "cold")
		C.homeward(s, s.riders[1], "fox")
		t.eq(C.arrive(s), true)
		t.eq(x.why(), "fired")
	end)
	t.test("a trip without a call takes one off, a trip with one does not", function()
		local C, s, x = trip(2)
		C.arrive(s)
		t.eq(s.calls, 1)
		C, s, x = trip(2)
		C.gaveUp(s, x.kid(1), "cold")
		C.homeward(s, s.riders[1], "fox")
		C.arrive(s)
		t.eq(s.calls, 3)
	end)
	t.test("no call comes into a danger", function()
		local C, s, x = trip()
		C.gaveUp(s, x.kid(1), "cold")
		C.homeward(s, s.riders[1], "fox")
		s.danger = {}
		x.pass(Tune.CALLS_AFTER + 10)
		t.eq(s.calls, 0)
		s.danger = nil
		x.pass(1)
		t.eq(s.calls, 1)
	end)
end
