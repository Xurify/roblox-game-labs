--!strict
-- The one in the coat of the boss at the school (Sim/Caller): once in a run it is not him
local Plain = require("./plain") :: any
local Caller = require("../src/shared/Sim/Caller")
local Course = require("../src/shared/Sim/Course")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow") :: any
local Plan = require("../src/shared/Sim/Plan")
local Stories = require("../src/shared/Sim/Stories") :: any
local Trip = require("../src/shared/Sim/Trip") :: any
local Tune = require("../src/shared/Sim/Tune") :: any
local Words = require("../src/shared/Words")
local BusPlan = Plain.BusPlan
local DOOR = Stories.spots(BusPlan).door

return function(t: any)
	local function trip(number: number, seed: number, who: string?): any
		local plan, secret = Plan.make({ seed = seed, trip = number, players = 2, parts = {} })
		local crew = {}
		for i = 1, 2 do
			crew[i] = { user = i, animal = "bear", stripe = i, inside = true, at = BusPlan.IN }
		end
		return Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = seed, caller = who })
	end
	-- at the school, with nobody else in the way
	local function meet(number: number, who: string): (any, (number) -> { any })
		for seed = 1, 40 do
			local x = trip(number, seed * 17, who)
			x:state(1) -- the first one to ask is told where he will stand
			if x.caller then
				x.phase, x.leg, x.since = "stop", x.caller.leg, x.t
				x.queue, x.spots, x.offAt, x.boardAt, x.extra, x.chores = {}, {}, math.huge, math.huge, 0, 0
				x.troubleDone, x.dangerDone = true, true
				return x,
					function(seconds: number): { any }
						local all = {}
						for _ = 1, seconds / 0.1 do
							x.lead = math.min(x.lead, 60)
							for _, e in x:step(0.1) do
								table.insert(all, e)
							end
						end
						return all
					end
			end
		end
		error("he comes on no trip " .. number)
	end
	local function has(events: { any }, topic: string, key: string, value: any): any
		for _, e in events do
			if e[1] == topic and e[2][key] == value then
				return e[2]
			end
		end
		return nil
	end

	t.test(
		"once in a run it is not him and once it is, never before trip 13, never where there is enough to see",
		function()
			local both, firsts = 0, { ["false"] = 0, real = 0 } :: { [string]: number }
			for seed = 1, 200 do
				local had: { [string]: boolean } = {}
				local first: string? = nil
				for number = 1, 45 do
					local who = Caller.who(seed, number, had, Tune)
					if who then
						t.ok(number >= 13, "trip " .. number)
						t.eq(Course.big(number), nil, "a big trip")
						t.ok(not had[who], who .. " twice in a run")
						had[who] = true
						first = first or who
					end
					-- planning the same trip again changes nothing
					t.eq(Caller.who(seed, number, { real = false }, Tune), Caller.who(seed, number, {}, Tune))
				end
				both += if had["false"] and had.real then 1 else 0
				firsts[first :: string] += 1
			end
			t.ok(both >= 195, both .. " of 200 runs meet both")
			t.ok(firsts["false"] > 60 and firsts.real > 60, "nobody knows which one comes first")
			-- the trips of tests/news.spec
			for _, number in
				{
					Tune.LOOSE_FROM,
					Tune.RED_FROM,
					Tune.FROZEN_FROM,
					Tune.FUSE_FROM,
					Tune.LOCK_FROM,
					Tune.SHELF.TRICK_FROM,
				}
			do
				t.eq(Caller.free(number, Tune), false, "something new on trip " .. number)
			end
		end
	)

	t.test("the false one: whoever does it loses a little time, whoever notices gets a thank-you", function()
		for _, asks in Caller.ASKS do
			for _, answer in { "yes", "no", "none" } do
				local x, pass = meet(17, "false")
				x.caller.asks = asks
				local events = pass(6)
				t.ok(has(events, "caller", "step", "on").look > 1, "one thing about him is wrong")
				t.ok(has(events, "say", "line", if asks == "floor" then "boss_false_3" else "boss_false_2"))
				t.ok(has(events, "caller", "step", "ask"))
				local coins, lead, mess, lit = x.coins, x.lead, #x.mess, 0
				for _, on in x.lamps do
					lit += if on then 1 else 0
				end
				if answer ~= "none" then
					x:place(1, DOOR)
					x:act(1, "use", "caller:" .. answer)
				end
				local after = x:step(0.05)
				local jump = has(after, "lead", "why", "caller")
				t.eq(jump ~= nil, answer == "yes", asks .. " " .. answer)
				if jump then
					t.eq(jump.by, -Tune.CALLER_COST)
					t.ok(x.lead < lead - Tune.CALLER_COST + 1)
				end
				local now = 0
				for _, on in x.lamps do
					now += if on then 1 else 0
				end
				t.eq(#x.mess - mess, if answer == "yes" and asks == "floor" then 1 else 0, "the floor")
				t.eq(lit - now, if answer == "yes" and asks == "lamp" then 1 else 0, "the lamp")
				local later = pass(12)
				t.eq(x.coins - coins, if answer == "no" then Tune.CALLER_THANKS else 0, "coins")
				t.eq(has(later, "say", "line", "boss_real_2") ~= nil, answer == "no", "the real one says thanks")
				t.eq(has(later, "say", "line", "boss_real_1") ~= nil, answer == "yes", "the real one wonders")
				-- nobody can ask for it twice
				x:act(1, "use", "caller:no")
				pass(8)
				t.ok(x.coins - coins <= Tune.CALLER_THANKS)
			end
		end
	end)
	t.test("the real one: his wish makes sense, and nobody is punished for a doubt", function()
		for _, answer in { "yes", "no" } do
			local x, pass = meet(17, "real")
			local events = pass(6)
			t.eq(has(events, "caller", "step", "on").look, 1, "nothing about him is wrong")
			t.eq(has(events, "say", "line", "boss_false_1"), nil)
			local coins, lead = x.coins, x.lead
			x:place(2, DOOR)
			x:act(2, "use", "caller:" .. answer)
			local after = x:step(0.05)
			t.eq(has(after, "caller", "how", answer).real, true)
			t.eq(x.coins - coins, if answer == "yes" then Tune.BOSS_TICK else 0)
			t.near(x.lead, lead, 1, "no time is lost")
		end
	end)
	t.test("only from beside him, only when he has asked, and the bus waits for nobody", function()
		local x, pass = meet(21, "false")
		pass(2.2)
		x:place(1, DOOR)
		x:act(1, "use", "caller:no")
		t.ok(has(x:step(0.05), "no", "job", "caller:no"), "he has not asked yet")
		pass(4)
		x:place(1, BusPlan.BACK_LOCK.Position)
		x:act(1, "use", "caller:no")
		t.ok(has(x:step(0.05), "no", "job", "caller:no"), "from the back of the bus")
		x:place(1, DOOR)
		x:act(1, "use", "caller:what")
		t.ok(has(x:step(0.05), "no", "job", "caller:what"))
		local state = x:state(1)
		t.eq(state.caller.ask, true)
		x.phase = "road"
		t.ok(has(x:step(0.05), "caller", "step", "off"), "the bus has left")
		t.eq(x:state(1).caller, nil)
	end)
	t.test("whoever joins in the middle sees him as the others do", function()
		local x, pass = meet(17, "false")
		local state = Follow.replay and x:state(1)
		for _, e in pass(6) do
			Follow.replay(state, e[1], e[2])
		end
		local now = x:state(1)
		t.eq(state.caller.look, now.caller.look)
		t.eq(state.caller.ask, now.caller.ask)
	end)
	t.test("he never takes the stop of a story, and every line of him is written", function()
		local both = 0
		for seed = 1, 60 do
			local x = trip(17, seed * 13, "false")
			x:state(1)
			local tale = x.tale
			if tale and x.caller then
				both += 1
				t.ok(tale.leg ~= x.caller.leg, "two at one stop")
			end
		end
		t.ok(both > 5, "both on one trip: " .. both)
		for i = 1, 6 do
			t.ok(not string.find(Words.get("boss_false_" .. i), "'", 1, true), "a fake never contracts")
		end
		for i = 1, 3 do
			t.ok(Words.has("boss_real_" .. i))
		end
	end)
	t.test("bots answer him, and mostly see what is wrong", function()
		local seen, no, yes = 0, 0, 0
		for seed = 1, 10 do
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "careful", "careful" },
				trips = 5,
				seed = seed * 7,
				from = 16,
				new = false,
				hear = function(e: any)
					if e[1] == "caller" and e[2].step == "on" then
						seen += 1
					elseif e[1] == "caller" and e[2].step == "did" and not e[2].real then
						no += if e[2].how == "no" then 1 else 0
						yes += if e[2].how == "yes" then 1 else 0
					end
				end,
			} :: any)
		end
		t.ok(seen >= 4, "seen " .. seen)
		t.ok(no >= 1 and no > yes, `{no} times found out, {yes} times obeyed`)
	end)
end
