--!nocheck
-- "One more": the porch, the way back in, what it pays and what it costs.
local Config = require("../src/shared/Config")
local Crack = require("../src/shared/Sim/Crack")
local Night = require("../src/shared/Sim/Night")
local House = require("../src/shared/Sim/House")
local Rooms = require("../src/shared/Sim/Rooms")
local Run = require("../src/shared/Sim/Run")
local Trips = require("../src/shared/Sim/Trips")
local bed = require("./bed")

return function(t)
	-- in, and out again with the person, without a real walk through the whole house
	local function fetch(w, id, wait)
		w.to(id, 34)
		w.tick()
		Run.give(w.run, id, "person", w.t)
		local line = Run.line(w.run, id)
		-- never where I waited on an earlier trip: my dolls wait there now
		local trip = w.run.trip
		local s = 6 + trip * 2
		w.to(id, s, Config.Carry)
		local i = s * 2 + 1
		w.who[id].off = if (w.lane.right[i] > w.lane.left[i]) == (trip % 2 == 1)
			then math.min(w.lane.right[i], 7)
			else -math.min(w.lane.left[i], 7)
		while Run.front(w.run, w.t) do
			w.tick()
		end
		while not Run.front(w.run, w.t) do
			w.tick()
		end
		w.go(id, 0, wait or 1.6) -- the doll comes in, past me
		w.who[id].off = 0
		local had = w.count("saved")
		while w.count("saved") == had do
			w.tick({ [id] = -Config.Carry })
			assert(w.t - line.began < 400, "never out")
		end
	end
	local function porch(n, wait)
		local w = bed(n)
		w.join(1)
		fetch(w, 1, wait)
		return w
	end

	t.test("out with the person: saved at once, a moment later the clock stands and you are asked", function()
		local w = porch(2)
		local s = w.find("saved").data
		t.eq(s.name, "Noah")
		t.eq(s.out, 1)
		t.eq(s.pay, 0)
		t.eq(s.stars[1], true)
		t.ok(w.find("wait"), "wait")
		t.eq(w.find("choose"), nil, "not yet")
		t.eq(w.find("out"), nil, "the night goes on")
		w.go(1, 0, 1.3)
		local c = w.find("choose").data
		t.eq(c.next.pay, 10)
		t.ok(c.next.name ~= "Noah" and #c.next.name > 0, "somebody else")
		t.eq(c.lose, s.have)
		t.eq(c.have, s.have)
		t.eq(c.till, nil, "alone: all the time in the world")
		-- the night has run on while you turned round, and now it stands still
		local pause = w.find("pause").data
		t.ok(pause.on and pause.porch, "the clock stands")
		t.near(pause.at - w.find("saved").t, Config.Porch, 0.1)
		t.eq(pause.over, Config.Ask)
		t.near(w.run.pausedAt, pause.at, 1e-6)
		local line = Run.line(w.run, 1)
		local entered, x = line.entered, line.dolls[line.entered].x
		w.log = {}
		w.go(1, 0, 60)
		t.eq(#w.log, 0, "nothing happens")
		t.eq(line.entered, entered)
		t.eq(line.dolls[line.entered].x, x)
		t.eq(Run.front(w.run, w.t), true, "the door stays open")
	end)

	t.test("one more: same house, somebody else in another room, and the clock waits for your first step", function()
		local w = porch(2)
		w.go(1, 0, 2)
		t.eq(Run.choose(w.run, 9, true, w.t), false, "nobody I know")
		t.eq(Run.choose(w.run, 1, true, w.t), true)
		t.eq(Run.choose(w.run, 1, true, w.t), false, "once is enough")
		w.go(1, 0, 20)
		local trip = w.find("trip").data
		t.eq(trip.trip, 2)
		t.eq(trip.out, 1)
		t.ok(trip.person.room ~= w.night.person.room, "another room")
		t.eq(trip.most, 6, "two more dolls at once")
		t.eq(#trip.traps, 1, "a new mousetrap")
		t.eq(w.run.state, "enter")
		local line = Run.line(w.run, 1)
		local rel = line.samples[#line.samples][1]
		w.to(1, 6)
		t.eq(w.run.state, "run")
		t.eq(#w.run.lines, 1)
		t.eq(Run.line(w.run, 1), line, "the same walk goes on")
		t.ok(w.count("go") == 1, "no new line")
		-- of the long wait only so much is in the walk
		t.near(line.samples[#line.samples][1] - rel, Config.Porch + 0.5 - 0.45, 0.2)
		for i = 2, #line.samples do
			t.ok(line.samples[i][1] > line.samples[i - 1][1], "in order")
			local d = math.sqrt(
				(line.samples[i][2] - line.samples[i - 1][2]) ^ 2 + (line.samples[i][3] - line.samples[i - 1][3]) ^ 2
			)
			if line.samples[i - 1][1] >= rel and line.samples[i][3] <= 0 then
				t.ok(d / (line.samples[i][1] - line.samples[i - 1][1]) < 16, "nobody jumps")
			end
		end
	end)

	for _, wait in { 1.3, 20 } do
		t.test(
			`{wait} s on the porch: your dolls walk out, wait beside the door and go in again, the door open for them`,
			function()
				local w = porch(2, 3.6) -- right behind the doll they would break each other in the doorway
				w.go(1, 0, wait) -- quick or slow, they wait the same
				Run.choose(w.run, 1, true, w.t)
				w.to(1, 40)
				w.who[1].off = 4
				local line = Run.line(w.run, 1)
				local out, low, back, who = nil, 0, nil, nil
				for _ = 1, 20 * 80 do
					w.tick()
					w.run.sure = {} -- I am only here to watch
					for k in line.dolls do
						local d = Run.doll(line, k, w.t)
						if d and w.t - line.began - 15 * k > 10 then
							if d.z < 0 and (who or k) == k then
								who = k
								out = out or w.t
								low = math.min(low, d.z)
								if d.z > -1.5 then
									t.eq(Run.front(w.run, w.t), true, "the door is open for it")
								end
							elseif who == k and not back then
								back = w.t
							end
						end
					end
					if back then
						break
					end
				end
				t.ok(back, "it went out and came in again")
				t.near(back - out, Config.Porch, 0.4)
				t.ok(low < -2.5, "right out on the porch: " .. low)
				t.near(w.count("knock"), 1, 1, "heard before it comes in again")
				t.ok(w.find("knock"), "knock")
			end
		)
	end

	t.test("what it pays: 10, 20, 40, 40, and three paid breaks on every trip", function()
		t.eq(Trips.pay(1), 0)
		t.eq(Trips.pay(2), 10)
		t.eq(Trips.pay(3), 20)
		t.eq(Trips.pay(4), 40)
		t.eq(Trips.pay(9), 40)
		local w = porch(4)
		local have = w.find("saved").data.have
		for trip = 2, 5 do
			w.go(1, 0, 2)
			w.run.breaks = 3
			Run.choose(w.run, 1, true, w.t)
			t.eq(w.run.breaks, 0, "paid again")
			w.log = {}
			fetch(w, 1)
			local s = w.find("saved").data
			t.eq(s.out, trip)
			t.eq(s.pay, Trips.pay(trip))
			t.ok(s.have >= have + s.pay, "it adds up")
			have = s.have
		end
	end)

	t.test("dolls at once: two more every trip, never more than 8; night 1 gets no mousetrap", function()
		for n, want in { [1] = { 2, 4, 6, 8, 8 }, [2] = { 4, 6, 8, 8, 8 }, [4] = { 8, 8, 8, 8, 8 } } do
			local w = bed(n)
			w.join(1)
			for trip = 1, 5 do
				w.run.trip = trip
				t.eq(Run.most(w.run), want[trip], `night {n}, trip {trip}`)
			end
			w.join(2)
			t.ok(Run.most(w.run) <= 4, "two people")
			w.join(3)
			t.eq(Run.most(w.run), 2, "three people")
		end
		local w = porch(1)
		w.go(1, 0, 2)
		Run.choose(w.run, 1, true, w.t)
		w.tick()
		t.eq(#w.find("trip").data.traps, 0)
	end)

	t.test("stop: the buttons go into the jar and the night is over", function()
		local w = porch(2)
		w.go(1, 0, 2)
		Run.choose(w.run, 1, true, w.t)
		fetch(w, 1)
		w.go(1, 0, 2)
		local have = w.run.hold
		t.ok(have >= 10, "the second person paid")
		Run.choose(w.run, 1, false, w.t)
		w.tick()
		local r = w.find("out").data
		t.eq(r.how, "stop")
		t.eq(r.out, 2)
		t.eq(#r.people, 2)
		t.eq(r.people[1].name, "Noah")
		t.eq(r.buttons, have)
		t.eq(r.lost, 0)
		t.eq(r.stars[1], true)
		t.eq(#r.routes, 1, "one long walk")
		t.eq(w.find("again"), nil)
	end)

	t.test("a crash while you turn round pays, and the question knows it", function()
		local w = porch(2)
		local had = w.find("saved").data.have
		Run.player(w.run, 1).have += 5 -- what a crash does
		w.go(1, 0, 2)
		local c = w.find("choose").data
		t.ok(c.have >= had + 5, "counted")
		t.eq(c.lose, c.have)
		Run.choose(w.run, 1, false, w.t)
		w.tick()
		t.eq(w.find("out").data.buttons, c.have, "what it said is what you get")
	end)

	t.test("caught on the second trip: the people stay out, the buttons are gone, the night is over", function()
		local w = porch(2)
		w.go(1, 0, 2)
		Run.choose(w.run, 1, true, w.t)
		w.to(1, 40)
		local have = w.run.hold + Run.player(w.run, 1).have
		Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
		w.tick()
		t.eq(w.find("caught").data.last, true, "the last one")
		t.eq(w.find("out"), nil, "first you see how")
		w.go(1, 0, 2.5)
		local r = w.find("out").data
		t.eq(r.how, "caught")
		t.eq(r.out, 1)
		t.eq(r.buttons, 0)
		t.eq(r.lost, have)
		t.eq(r.stars[1], true)
		t.eq(w.find("again"), nil, "no second try")
		-- a press skips the view
		w = porch(2)
		w.go(1, 0, 2)
		Run.choose(w.run, 1, true, w.t)
		w.to(1, 40)
		Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
		Run.skip(w.run, 1, w.t)
		w.tick()
		t.ok(w.find("out"), "at once")
	end)

	t.test("caught on the first trip is as it always was", function()
		local w = bed(2)
		w.join(1)
		w.to(1, 40)
		Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
		w.go(1, 0, 2.5)
		t.eq(w.find("caught").data.last, false)
		t.ok(w.find("again"), "again")
		t.eq(w.find("out"), nil)
	end)

	t.test(
		"out without the person on a later trip: you are asked again, about the same one, and lose nothing",
		function()
			local w = porch(2)
			w.go(1, 0, 2)
			Run.choose(w.run, 1, true, w.t)
			w.to(1, 12)
			local who, have = w.run.who, w.run.hold
			w.log = {}
			w.to(1, -2.5)
			w.go(1, 0, 2)
			t.eq(w.find("again"), nil, "the night does not start over")
			local c = w.find("choose").data
			t.eq(c.same, true)
			t.eq(c.next.name, who.name)
			t.eq(c.out, 1)
			t.ok(c.have >= have)
			Run.choose(w.run, 1, true, w.t)
			t.eq(w.run.trip, 2, "still the second trip")
			t.eq(w.run.who, who)
			w.to(1, 20)
			t.eq(w.run.state, "run")
		end
	)

	t.test("the last night ends with you: nothing is asked", function()
		local w = porch(10)
		w.go(1, 0, 3)
		t.eq(w.find("choose"), nil)
		t.eq(w.find("out").data.how, "home")
		t.eq(w.find("out").data.out, 1)
	end)

	t.test("friends: everybody is put on the porch and all must want it", function()
		local function two()
			local w = bed(2)
			w.join(1)
			w.join(2)
			w.tick({ [1] = 12, [2] = 12 })
			w.to(2, 30)
			w.who[2].off = 4
			fetch(w, 1)
			w.go(1, 0, 1.4)
			return w
		end
		local w = two()
		local c = w.find("choose").data
		t.near(c.till - w.t, 10, 0.4, "ten seconds")
		t.eq(Run.player(w.run, 2).where, "porch")
		t.eq(#w.run.lines, 1, "who walked out keeps the walk, who was inside gets a new one")
		Run.choose(w.run, 1, true, w.t)
		w.tick()
		t.eq(w.find("trip"), nil, "one is not enough")
		Run.choose(w.run, 2, true, w.t)
		w.tick()
		t.ok(w.find("trip"), "both")
		w.to(2, 20)
		t.eq(#w.run.lines, 2)
		w.to(1, 20)
		t.eq(#w.run.lines, 2)
		t.eq(
			w.count("go", function(d)
				return d.owner == 1
			end),
			1,
			"the first walk goes on"
		)
		-- one of two caught: as ever
		Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
		w.tick()
		t.eq(w.run.state, "run")
		t.eq(w.find("caught").data.last, false)
		-- and then the other
		Run.caught(w.run, 2, 1, 1, 0, 0, w.t)
		w.go(2, 0, 3)
		t.eq(w.find("out").data.how, "caught")
		-- one stop is a stop
		w = two()
		Run.choose(w.run, 1, true, w.t)
		Run.choose(w.run, 2, false, w.t)
		w.tick()
		t.eq(w.find("out").data.how, "stop")
		-- nobody there for ten seconds
		w = two()
		Run.choose(w.run, 1, true, w.t)
		w.go(1, 0, 8)
		t.eq(w.find("out"), nil)
		w.go(1, 0, 3)
		t.eq(w.find("out").data.how, "stop")
		-- somebody leaves instead of answering
		w = two()
		Run.choose(w.run, 1, true, w.t)
		w.who[2] = nil
		Run.quit(w.run, 2, w.t)
		w.tick()
		t.ok(w.find("trip"), "the others go on")
		-- somebody new pressed Play
		w = two()
		w.join(3)
		Run.choose(w.run, 1, true, w.t)
		Run.choose(w.run, 2, true, w.t)
		w.tick()
		t.ok(w.find("trip"), "is counted as a yes")
	end)

	t.test(
		"friends: whoever joins during the question waits 10 s at most, whoever is left alone has no hurry",
		function()
			local w = porch(2)
			w.go(1, 0, 20)
			t.eq(w.run.state, "choose", "alone there is no hurry")
			w.log = {}
			w.join(2)
			w.tick()
			t.near(w.find("choose").data.till, w.t, Config.ChooseFriends + 0.1)
			t.eq(w.find("choose").to, 1)
			t.eq(w.find("vote").data.who, 2)
			w.go(1, 0, Config.ChooseFriends)
			t.eq(w.run.state, "out")
			t.eq(w.find("out").data.how, "stop")

			w = porch(2)
			w.go(1, 0, 2)
			w.join(2)
			w.go(1, 0, 3)
			w.log = {}
			Run.quit(w.run, 2, w.t)
			w.go(1, 0, 20)
			t.eq(w.run.state, "choose")
			t.eq(w.find("choose").data.till, nil)
			t.ok(Run.choose(w.run, 1, true, w.t))
			t.eq(w.run.trip, 2)
		end
	)

	t.test("friends: whoever was dropped on the way sits on the chair again after the question", function()
		local w = bed(2)
		w.join(1)
		w.join(2)
		w.to(1, 6)
		Run.win(w.run, 1, w.t)
		w.go(1, 0, 2)
		Run.choose(w.run, 1, true, w.t)
		Run.choose(w.run, 2, true, w.t)
		w.tick()
		w.to(1, 6)
		w.to(2, 60)
		Run.give(w.run, 2, "person", w.t)
		local p = Run.player(w.run, 2)
		Run.caught(w.run, 2, 1, 1, p.x, p.z, w.t)
		w.tick()
		t.ok(math.abs(w.run.person.z - w.run.who.z) > 10, "lies on the way")
		w.to(1, -4) -- out of the door without them
		w.go(1, 0, 2)
		t.eq(w.log[#w.log].data.same, true)
		Run.choose(w.run, 1, true, w.t)
		Run.choose(w.run, 2, true, w.t)
		t.near(w.run.person.x, w.run.who.x, 0.01)
		t.near(w.run.person.z, w.run.who.z, 0.01)
	end)

	t.test("somebody who comes in late on a later trip hears who is lost and what lies there", function()
		local w = porch(2)
		w.go(1, 0, 2)
		Run.choose(w.run, 1, true, w.t)
		w.to(1, 30)
		w.join(2)
		w.log = {}
		Run.catchUp(w.run, 2)
		w.tick()
		t.eq(w.find("trip").data.person.name, w.run.who.name)
		t.eq(#w.find("trip").data.traps, 1)
	end)

	for from = 1, 25, 5 do
		t.big(`where the next one sits: nights {from} to {from + 4}, trips 2 to 8`, function()
			for n = from, from + 4 do
				if n == 10 then
					continue
				end
				local night = Night.make(n)
				local used = { night.person.room }
				local names = { [night.name] = true }
				for trip = 2, 8 do
					local p = Trips.next(night, trip, used)
					local at = `night {n}, trip {trip}`
					t.ok(p.room ~= used[#used], at .. ": never the room just used")
					if trip <= 3 and Trips.pinned[n] then
						t.eq(p.room, Trips.pinned[n][trip - 1], at .. ": the room the test picked")
					end
					local room = House.roomAt(night, p.x, p.z)
					t.eq(room and room.id, p.room, at .. ": in the room")
					t.ok(room.id ~= 1 and not room.narrow and not room.closed, at .. ": a place to sit")
					t.ok(p.length > 95, at .. ": far from the door, not " .. p.length)
					t.near(p.route[#p.route].x, p.x, 0.01)
					t.near(p.route[1].z, 0, 0.01)
					for _, it in room.items do
						local size = Rooms.items[it.what]
						local a, b = size.w / 2, size.d / 2
						if it.face % 2 == 1 then
							a, b = b, a
						end
						t.ok(
							math.abs(it.x - p.x) > a + 1 or math.abs(it.z - p.z) > b + 1,
							at .. ": not in the " .. it.what
						)
					end
					if trip < 8 then
						t.ok(not names[p.name], at .. ": a new name, not " .. p.name)
					end
					names[p.name] = true
					table.insert(used, p.room)
				end
			end
		end)
	end

	t.test("crack: opens about 6 s before two dolls break each other, on that spot", function()
		local w = bed(1)
		w.join(1)
		w.to(1, 60)
		w.who[1].off = 3
		Run.crashSoon(w.run, 1, w.t)
		w.go(1, 0, 9)
		local c, b = w.find("crack"), w.find("broken")
		t.ok(c, "crack")
		t.ok(b, "crash")
		t.near(b.t - c.t, Config.CrackAhead, 0.6)
		t.near(b.t, c.data.at, 0.2)
		t.near(b.data.x, c.data.x, 1)
		t.near(b.data.z, c.data.z, 1)
		t.eq(b.data.k, c.data.k)
		t.eq(b.data.other, c.data.other)
		t.eq(w.find("heal"), nil)
		t.eq(next(w.run.cracks), nil)
	end)

	t.test("crack: also when the two see each other round a corner for one moment only", function()
		-- in for 5 s, stands there, and back from second 20 on. Doll 1 meets doll 2 at the far end
		local walk = { { 0, 0, 1, 0 }, { 5, 0, 81, 0 }, { 20, 0, 81, 0 }, { 25, 0, 1, 0 } }
		local line = { samples = walk, path = walk, began = 0, entered = 2, dolls = {} }
		for k = 1, 2 do
			line.dolls[k] = { k = k, state = "in", cursor = 1 }
		end
		local tries = 0
		local hits = Crack.ahead(line, {}, 30, function(_, az, _, bz)
			tries += 1
			local far = math.abs(az - bz)
			return far > 2.65 and far < 2.95 -- 0.02 s, between two steps
		end, Run.at, {})
		t.eq(#hits, 1)
		t.eq(hits[1].a, 1)
		t.eq(hits[1].b, 2)
		t.near(hits[1].at, 34.825, 0.01)
		t.ok(tries < 40, "looks closely only when they are close: " .. tries)
	end)

	t.test("crack: shuts again when one of the two is trapped first", function()
		local w = bed(1)
		w.join(1)
		w.to(1, 60)
		w.who[1].off = 3
		Run.crashSoon(w.run, 1, w.t)
		w.go(1, 0, 2)
		local c = w.find("crack")
		t.ok(c, "crack")
		local d = Run.doll(Run.line(w.run, 1), c.data.k, w.t)
		table.insert(w.run.traps, { id = 90, x = d.x, z = d.z, yaw = 0, by = 1, state = "set" })
		w.go(1, 0, 0.6)
		t.ok(w.find("heal"), "shut")
		t.eq(w.find("heal").data.k, c.data.k)
		t.eq(
			w.count("broken", function(b)
				return b.by == "crash"
			end),
			0
		)
	end)

	t.test("tester: straight to the third trip, and out at once", function()
		local w = bed(2)
		w.join(1)
		Run.trip(w.run, 1, 3, w.t)
		w.tick()
		t.eq(w.run.trip, 3)
		t.eq(w.run.state, "enter")
		t.eq(#w.run.saved, 2)
		w.to(1, 30)
		w.go(1, 0.5, 1)
		local alive = 0
		for _, d in Run.line(w.run, 1).dolls do
			alive += if d.state == "in" then 1 else 0
		end
		t.ok(alive >= 3, "the house is full: " .. alive)
		Run.win(w.run, 1, w.t)
		w.go(1, 0, 2)
		t.eq(w.count("saved"), 3)
		t.eq(w.run.state, "choose")
	end)
end
