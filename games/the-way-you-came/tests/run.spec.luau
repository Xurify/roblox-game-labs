--!nocheck
-- The rules, one by one, against the real Run and the real houses.
local Config = require("../src/shared/Config")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Run = require("../src/shared/Sim/Run")
local bed = require("./bed")

local DT = 0.05

return function(t)
	t.test("the doorstep starts the line, the door shuts, and opens from 1 s before to 4 s after every doll", function()
		local w = bed(1)
		w.join(1)
		t.ok(Run.front(w.run, w.t), "open before anybody is in")
		w.go(1, 12, 1)
		local go = w.find("go")
		t.ok(go, "go")
		t.near(go.data.began, 100 + 8 / 12, 0.06, "began at the step")
		local b = go.data.began
		for _, k in { 1, 2, 3, 7 } do
			t.eq(Run.front(w.run, b + 15 * k - 1.1), false, "shut before")
			t.eq(Run.front(w.run, b + 15 * k - 0.9), true, "open before the doll")
			t.eq(Run.front(w.run, b + 15 * k + 3.9), true, "open after the doll")
			t.eq(Run.front(w.run, b + 15 * k + 4.1), false, "shut after")
		end
	end)

	t.test("doll k is always exactly k x 15 s behind, whatever the frames were like", function()
		local w = bed(4)
		w.join(1)
		local was = {}
		for i = 1, 1300 do
			w.tick({ [1] = if i % 90 < 15 then 0 else 9 + i % 4 })
			local x, z = w.place(1)
			was[i] = { x, z }
			local line = Run.line(w.run, 1)
			if line then
				for k in line.dolls do
					local d = Run.doll(line, k, w.t)
					local o = was[i - k * 300]
					if d and o then
						t.near(d.x, o[1], 0.02, "x " .. k)
						t.near(d.z, o[2], 0.02, "z " .. k)
					end
				end
			end
		end
	end)

	t.test("too many dolls: one leaves unseen, never the first or the newest, and the next always comes", function()
		for n = 1, 5 do
			local w = bed(n)
			w.join(1)
			local fresh = 0
			for _ = 1, 20 * 160 do
				w.tick({ [1] = if w.who[1].s < 40 then 12 else 0.5 })
				local line = Run.line(w.run, 1)
				if line and line.entered > fresh then
					fresh = line.entered
					t.near(w.t - line.began, fresh * 15, 0.06, "comes on time")
				end
			end
			for _, e in w.log do
				if e.topic == "leave" then
					t.ok(e.data.k ~= 1, "the first stays")
				end
			end
			t.eq(fresh, 10, "ten dolls came")
		end
	end)

	t.test("caught alone: at most 2.4 s, the same house, nothing carried, and a press skips it", function()
		local w = bed(1)
		w.join(1)
		w.to(1, 60)
		local owner, k
		for _ = 1, 20 * 25 do
			w.tick()
			owner, k = Run.touching(w.run, 1, w.t)
			if owner then
				break
			end
		end
		t.eq(k, 1, "standing still for 15 s gets you caught by the first")
		t.ok(Run.player(w.run, 1).have > 0, "had buttons")
		t.ok(Run.touch(w.run, 1, 1, 1, w.t), "believed")
		w.tick()
		local c = w.find("caught")
		t.ok(c.data.back - w.t <= 2.4, "back soon")
		w.go(1, 0, 2.5)
		t.ok(w.find("again"), "again")
		local p = Run.player(w.run, 1)
		t.eq(p.where, "porch")
		t.eq(p.have, 0)
		t.eq(#w.run.lines, 0, "no dolls")
		t.ok(Run.front(w.run, w.t), "door open")
		-- and skipped
		w.who[1].s = -8
		w.to(1, 30)
		Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
		Run.skip(w.run, 1, w.t)
		w.tick()
		t.eq(Run.player(w.run, 1).where, "porch", "skipped")
		t.eq(w.run.catches, 2)
	end)

	t.test("a claim that cannot be true is refused", function()
		local w = bed(1)
		w.join(1)
		w.to(1, 100)
		w.go(1, 12, 8)
		t.eq(Run.touch(w.run, 1, 1, 1, w.t), false, "the first doll is far away")
		t.eq(Run.touch(w.run, 1, 1, 9, w.t), false, "no ninth doll")
		t.eq(Run.touch(w.run, 1, 77, 1, w.t), false, "no such owner")
		t.eq(w.run.catches, 0)
	end)

	t.test("reached: 2.2 in front, 1.5 behind", function()
		local yaw = math.pi -- looks along +z
		t.eq(Run.reached(0, 2.1, yaw), true)
		t.eq(Run.reached(0, 2.3, yaw), false)
		t.eq(Run.reached(0, -1.4, yaw), true)
		t.eq(Run.reached(0, -1.6, yaw), false)
	end)

	-- in the library of night 1: out and back past yourself at arm's length
	local function brush(n)
		local w = bed(n)
		w.join(1)
		w.to(1, w.lane.length)
		w.go(1, 0, 0.5)
		return w
	end
	t.test("a close pass pays, and 15 s later two of you crash on the same spot", function()
		local w = brush(1)
		local p = w.who[1]
		local line = Run.line(w.run, 1)
		while not w.find("close") and p.s > 20 do
			local d = Run.doll(line, 1, w.t)
			local x, z = w.place(1)
			if d and math.abs(d.x - x) + math.abs(d.z - z) < 30 then
				p.off = math.min(p.off + 0.5, 3.2)
			end
			w.tick({ [1] = -Config.Carry })
		end
		local c = w.find("close")
		t.ok(c, "close")
		t.eq(c.data.pay, 3, "first one in a row")
		t.eq(c.to, 1, "told to the one who did it")
		local at = w.t
		w.go(1, -Config.Carry, 2)
		while not w.find("broken") and w.t < at + 20 do
			w.tick({ [1] = if p.s > 12 then -Config.Carry else 0 })
		end
		local b = w.find("broken")
		t.ok(b, "crash")
		t.eq(b.data.by, "crash")
		t.eq(b.data.pay, 5)
		t.eq(math.min(b.data.k, b.data.other), 1)
		t.near(b.t - at, 15, 0.8, "15 s later")
		t.eq(line.dolls[1].state, "gone")
		t.eq(line.dolls[2].state, "gone")
		t.eq(w.run.broke, 2, "two dolls")
	end)

	t.test("three breaks a night pay, traps and crashes together; the fourth counts but pays nothing", function()
		local w = bed(1)
		w.join(1)
		w.to(1, w.lane.length)
		local want = { 5, 5, 5, 0 }
		for i = 1, 4 do
			-- a trap on the spot where the next doll walks
			local line = Run.line(w.run, 1)
			local d = nil
			while not d do
				w.tick({ [1] = if i % 2 == 0 then 0.6 else -0.6 })
				for k in line.dolls do
					d = d or Run.doll(line, k, w.t)
				end
			end
			local had = Run.player(w.run, 1).have
			table.insert(w.run.traps, { id = 90 + i, x = d.x, z = d.z, yaw = 0, by = 1, state = "set" })
			local _, was = w.find("broken")
			w.log = {}
			w.tick()
			local b = w.find("broken")
			t.ok(b, "snap " .. i .. tostring(was))
			t.eq(b.data.pay, want[i], "pay " .. i)
			t.eq(Run.player(w.run, 1).have - had, want[i], "in your pocket " .. i)
		end
		t.eq(w.run.broke, 4)
	end)

	-- the hall behind the front door with somebody on your back; the first doll is due
	local function hall(n, s, aside)
		local w = bed(n)
		w.join(1)
		w.to(1, 34)
		Run.give(w.run, 1, "person", w.t)
		w.to(1, s, Config.Carry)
		local i = math.floor(s * 2) + 1
		w.who[1].off = if not aside
			then 0
			elseif w.lane.right[i] > w.lane.left[i] then math.min(w.lane.right[i], 6)
			else -math.min(w.lane.left[i], 6)
		local line = Run.line(w.run, 1)
		local first = {} -- where the first doll is, also while it is still outside
		function first.at()
			local x, z = Run.at(line.samples, w.t - line.began - 15, 1)
			return x, z
		end
		while not Run.front(w.run, w.t) do
			w.tick()
		end
		return w, first
	end
	t.test("front door: whoever steps aside and leaves behind the doll always makes it", function()
		for n = 1, 5 do
			for s = 5, 15, 2 do
				for _, slow in { 0, 0.5 } do
					local w, first = hall(n, s, true)
					local line = Run.line(w.run, 1)
					local late, nearest = 0, 99
					while not w.find("saved") and w.t - line.began < 25 do
						-- past me and going away
						local x, z = first.at()
						local mx, mz = w.place(1)
						local d = math.sqrt((x - mx) ^ 2 + (z - mz) ^ 2)
						nearest = math.min(nearest, d)
						if late > 0 or (d > nearest + 1.5 and w.t > line.began + 15) then
							late += DT
						end
						local go = late > slow
						if go then
							local off = w.who[1].off
							w.who[1].off -= math.sign(off) * math.min(math.abs(off), 8 * DT)
						end
						w.tick({ [1] = if go then -Config.Carry else 0 })
						t.eq(Run.touching(w.run, 1, w.t), nil, `night {n}, waiting at {s}: touched`)
					end
					t.ok(w.find("saved"), `night {n}, waiting at {s}: shut again`)
				end
			end
		end
	end)
	t.test("front door: whoever runs at it the moment it opens meets the doll", function()
		for n = 1, 5 do
			for s = 3, 17, 2 do
				local w, first = hall(n, s, false)
				local near, got = 99, nil
				while not w.find("saved") and not got and w.t - Run.line(w.run, 1).began < 22 do
					w.tick({ [1] = -Config.Carry })
					local x, z = first.at()
					local mx, mz = w.place(1)
					near = math.min(near, math.sqrt((x - mx) ^ 2 + (z - mz) ^ 2))
					got = Run.touching(w.run, 1, w.t)
				end
				if s >= 11 then
					t.ok(got, `night {n}, from {s}: got past it`)
				else
					t.ok(near < 9, `night {n}, from {s}: never closer than {near}`)
				end
			end
		end
	end)

	t.test("mousetrap: picked up by touch, set on your own footprint, breaks the next doll, never you", function()
		local w = bed(2)
		w.join(1)
		w.to(1, w.lane.length)
		local pick
		for _, e in w.log do
			if e.topic == "pick" and e.data.what == "trap" then
				pick = e
			end
		end
		t.ok(pick, "lay on the way")
		t.ok(Run.use(w.run, 1, "trap", w.t), "set")
		t.eq(Run.use(w.run, 1, "trap", w.t), false, "only one")
		w.to(1, w.lane.length - 14)
		w.who[1].off = 0
		local set = w.find("trap")
		t.eq(set.data.snapped, false)
		w.to(1, w.lane.length - 40)
		w.who[1].off = 3
		local n = 0
		while w.count("broken") == 0 and n < 600 do
			n += 1
			w.tick()
			w.who[1].off = 3
		end
		local b = w.find("broken")
		t.ok(b and b.data.by == "trap", "snap")
		t.eq(b.data.k, 1)
		t.eq(b.data.pay, 5, "pays like a crash")
		t.eq(b.data.who, 1, "to whose trap it was")
		t.eq(w.run.broke, 1, "one doll")
		t.ok(Run.star(w.night.goal, w.run.broke), "enough for the star of night 2")
		t.eq(
			w.count("trap", function(d)
				return d.snapped
			end),
			1
		)
	end)

	t.test("lever and gate: open for 6 s, too far to run, and your first doll opens it again", function()
		local w = bed(3)
		w.night.lock = nil -- the gate of every later night
		w.join(1)
		w.to(1, w.lane.lever)
		w.who[1].off = 0
		t.ok(Run.use(w.run, 1, "lever", w.t), "within reach of the yarn")
		local at = w.t
		t.ok(Run.gateOpen(w.run, at + 5.9))
		t.eq(Run.gateOpen(w.run, at + 6.1), false)
		w.to(1, w.lane.gate - 3)
		t.eq(Run.gateOpen(w.run, w.t), false, "shut in your face")
		t.ok(w.t - at > 6 and w.t - at < 10, "you wait a few seconds: " .. w.t - at)
		w.go(1, 0, at + 15.2 - w.t)
		t.ok(Run.gateOpen(w.run, w.t), "doll 1 pulled")
		local l = w.count("lever", function(d)
			return d.k == 1
		end)
		t.eq(l, 1)
		t.ok(w.night.gate.width >= 8, "two fit")
	end)

	t.test("the gate lifts for a doll that walked through it, and never falls on somebody", function()
		local w = bed(3)
		w.night.lock = nil -- the gate of every later night
		w.join(1)
		w.to(1, w.lane.lever)
		Run.use(w.run, 1, "lever", w.t)
		w.to(1, w.lane.gate - 3)
		while not Run.gateOpen(w.run, w.t) do
			w.tick()
		end
		w.to(1, w.lane.gate)
		w.go(1, 0, 7)
		t.ok(Run.gateOpen(w.run, w.t), "stays up while you stand in it")
		w.to(1, w.lane.length)
		local line = Run.line(w.run, 1)
		local g = w.night.gate
		local crossed = false
		for _ = 1, 400 do
			local d = Run.doll(line, 1, w.t)
			w.tick({ [1] = -0.4 })
			if
				d
				and math.abs((d.x - g.x) * g.nx + (d.z - g.z) * g.nz) < 1.4
				and math.abs(d.x - g.x) + math.abs(d.z - g.z) < 5
			then
				crossed = true
				t.ok(Run.gateOpen(w.run, w.t), "open while doll 1 goes through")
			end
		end
		t.ok(crossed, "it went through")
	end)

	t.test("out: only with the person, and then buttons and stars count", function()
		local w = bed(1)
		w.join(1)
		w.to(1, 20)
		w.go(1, 0, 14.2 - (w.t - Run.line(w.run, 1).began))
		t.ok(Run.front(w.run, w.t), "door open")
		w.to(1, -2.4)
		t.eq(w.find("saved"), nil, "nobody with you: no way out")
		t.ok(w.find("again"), "but a fresh start")
		w = brush(1)
		w.who[1].off = 3
		w.to(1, 6, Config.Carry)
		while not Run.front(w.run, w.t) do
			w.tick()
		end
		w.to(1, -2, Config.Carry)
		t.ok(w.find("saved"), "saved")
		w.go(1, 0, 2)
		Run.choose(w.run, 1, false, w.t)
		w.tick()
		local o = w.find("out")
		t.ok(o, "out")
		t.eq(o.data.stars[1], true)
		t.eq(o.data.stars[3], true, "not caught")
		t.eq(o.data.stars[2], o.data.buttons >= 10, "all buttons")
		t.ok(o.data.seconds < 60, "seconds " .. o.data.seconds)
		t.eq(#o.data.routes, 1)
		t.ok(#o.data.routes[1].path > 60, "a path to draw")
	end)

	t.test("pause: the clock stands, everything moves on by the break", function()
		local w = bed(1)
		w.join(1)
		w.to(1, 30)
		local began = Run.line(w.run, 1).began
		Run.pause(w.run, true, w.t)
		w.go(1, 0, 40)
		t.eq(Run.line(w.run, 1).entered, 0, "no doll came in")
		Run.pause(w.run, false, w.t)
		t.near(Run.line(w.run, 1).began - began, 40, 0.01)
		w.join(2)
		Run.pause(w.run, true, w.t)
		t.eq(w.run.pausedAt, nil, "not with friends")
	end)

	t.test("the third catch takes one doll away", function()
		local w = bed(3)
		w.join(1)
		t.eq(Run.most(w.run), 6)
		for _ = 1, 3 do
			w.who[1].s = -8
			w.to(1, 30)
			Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
			w.go(1, 0, 3)
		end
		t.eq(Run.most(w.run), 5)
	end)

	t.test("two players: own lines, the person is put down and taken over, back in after 15 s", function()
		local w = bed(2)
		w.join(1)
		w.join(2)
		t.eq(Run.most(w.run), 4)
		w.tick({ [1] = 12, [2] = 12 })
		w.to(1, 6)
		t.ok(Run.front(w.run, w.t), "the door waits for the friend")
		w.to(2, 60)
		t.eq(#w.run.lines, 2, "two lines")
		w.to(1, w.lane.length)
		t.eq(w.run.person.by, 1)
		w.to(1, w.lane.length - 40)
		Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
		w.tick()
		t.eq(w.run.state, "run", "the night goes on")
		t.ok(w.find("drop"), "put down")
		t.eq(#w.run.lines, 1, "their dolls are gone")
		local at = w.t
		w.who[2].off = 0
		w.to(2, w.lane.length - 38)
		t.eq(w.run.person.by, 2, "the friend has them")
		while Run.player(w.run, 1).where == "down" and w.t < at + 20 do
			w.tick()
		end
		t.near(w.t - at, 15, 0.2)
		t.ok(Run.front(w.run, w.t), "the door is open for them")
		w.who[1].s = -8
		w.to(1, 10)
		t.eq(#w.run.lines, 2, "a new line")
		Run.caught(w.run, 1, 1, 1, 0, 0, w.t)
		Run.caught(w.run, 2, 2, 1, 0, 0, w.t)
		t.eq(w.run.state, "over", "everybody caught")
		w.go(1, 0, 2.5)
		t.eq(w.run.state, "run")
		t.eq(#w.run.lines, 0)
	end)

	t.test("dolls of different people never crash", function()
		local w = bed(1)
		w.join(1)
		w.join(2)
		for i = 1, 20 * 60 do
			-- side by side
			w.tick({ [1] = if w.who[1].s < 150 then 12 else 0, [2] = if w.who[2].s < 150 then 12 else 0 })
			w.who[1].off, w.who[2].off = 1, -1
			if i > 20 * 24 then
				break
			end
		end
		t.eq(w.count("broken"), 0)
		t.eq(#w.run.lines, 2)
	end)

	t.test("somebody who comes in late hears everything that has happened", function()
		local w = bed(2)
		w.join(1)
		w.to(1, w.lane.length)
		w.go(1, 0, 3)
		w.join(2)
		Run.take(w.run)
		Run.catchUp(w.run, 2)
		local seen = {}
		for _, e in Run.take(w.run) do
			t.eq(e.to, 2)
			seen[e.topic] = (seen[e.topic] or 0) + 1
		end
		t.eq(seen.go, 1)
		t.eq(seen.line, 1)
		t.ok(seen.pick >= 3)
		t.eq(seen.door, 1)
	end)

	t.test("the gate opens in the end, also when every doll broke before it reached the lever", function()
		for _, n in { 3, 7 } do
			local w = bed(n)
			w.join(1)
			w.to(1, 30)
			-- stands about, steps aside for the first doll and goes on: from now on every two dolls break here
			w.who[1].off = 4
			w.go(1, 0, 10)
			w.who[1].off = 0
			w.go(1, 0, 8)
			t.eq(w.count("caught"), 0)
			w.to(1, w.lane.lever + 1)
			t.ok(Run.use(w.run, 1, "lever", w.t))
			local pulled = w.t
			w.to(1, w.lane.gate - 3)
			for _ = 1, 20 * 20 do
				w.tick()
				if Run.gateOpen(w.run, w.t) then
					break
				end
			end
			t.eq(
				w.count("lever", function(d)
					return d.k > 0
				end),
				0,
				"no doll got there"
			)
			t.ok(Run.gateOpen(w.run, w.t), "shut for ever")
			t.near(w.t - pulled, Config.GateAlone, 0.2)
			w.to(1, w.lane.gate + 10)
			w.go(1, 0, 4)
			t.ok(not Run.gateOpen(w.run, w.t), "it sinks behind you")
			w.to(1, w.lane.gate + 3)
			w.go(1, 0, 0.5)
			t.ok(Run.gateOpen(w.run, w.t), "and lets you out")
			t.eq(w.run.openings, 2)
		end
	end)

	t.test("a friend who comes in does not find a night that stands still", function()
		local w = bed(1)
		w.join(1)
		w.to(1, 20)
		Run.pause(w.run, true, w.t)
		w.t += 30
		w.join(2)
		w.tick()
		t.eq(w.run.pausedAt, nil)
		local shift
		for _, e in w.log do
			if e.topic == "pause" and not e.data.on then
				shift = e.data.shift
			end
		end
		t.near(shift, 30, 0.1)
		w.to(2, 10)
		t.eq(Run.player(w.run, 2).where, "in")
	end)

	t.test("a friend who is caught puts the trap back, and it says where and whose", function()
		local w = bed(4)
		w.join(1)
		w.join(2)
		w.to(1, 10)
		w.to(2, 20)
		Run.give(w.run, 1, "trap", w.t)
		Run.give(w.run, 2, "trap", w.t)
		local p = Run.player(w.run, 2)
		Run.caught(w.run, 2, 1, 1, p.x, p.z, w.t)
		w.tick()
		local d = w.find("back").data
		t.eq(d.by, 2)
		t.ok(d.id > #w.night.traps, "not one of the night's own")
		t.near(d.x, p.x, 0.01)
		t.near(d.z, p.z, 0.01)
	end)
end
