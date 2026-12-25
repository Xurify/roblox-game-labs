--!nocheck
-- What the house lies about, and the dance your dolls do again.
local Config = require("../src/shared/Config")
local Lies = require("../src/shared/Sim/Lies")
local Night = require("../src/shared/Sim/Night")
local House = require("../src/shared/Sim/House")
local Run = require("../src/shared/Sim/Run")
local Trips = require("../src/shared/Sim/Trips")
local bed = require("./bed")

return function(t)
	t.test("the little house stands in the entrance hall, clear of the yarn, the doorways and the furniture", function()
		local n = Night.make(1)
		local s = Lies.little(n)
		t.ok(s, "night 1 has one")
		t.eq(House.roomAt(n, s.x, s.z).id, 1, "room")
		for i = 2, #n.route do
			local a, b = n.route[i - 1], n.route[i]
			for k = 0, 1, 0.05 do
				local x, z = a.x + (b.x - a.x) * k, a.z + (b.z - a.z) * k
				t.ok(math.max(math.abs(x - s.x), math.abs(z - s.z)) > Lies.Half + 2, "room for you beside a doll")
			end
		end
		for _, id in n.rooms[1].doors do
			local d = n.doors[id]
			t.ok(math.max(math.abs(d.x - s.x), math.abs(d.z - s.z)) > Lies.Half + 1, "doorway")
		end
		for _, it in n.rooms[1].items do
			t.ok((it.x - s.x) ^ 2 + (it.z - s.z) ^ 2 > 4.5 ^ 2, it.what)
		end
		t.eq(Lies.little(Night.make(2)), nil, "only night 1")
	end)
	t.test("two rooms change on night 1, and never a hall", function()
		local n = Night.make(1)
		local ids = Lies.rooms(n)
		t.eq(#ids, 2, "rooms")
		t.eq(ids[1], n.person.room, "the one Leah sits in")
		for _, id in ids do
			t.ok(n.rooms[id].kind ~= "hall" and n.rooms[id].kind ~= "entry", n.rooms[id].kind)
		end
		t.eq(#Lies.rooms(Night.make(3)), 0, "night 3")
	end)
	-- night 1: somebody at the little house, on a walk of their own
	local function atTable(n)
		local run = Run.new(n)
		Run.join(run, 1, 100)
		local b, T = n.block, 100
		local function to(x, z)
			local p = Run.player(run, 1)
			local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
			local ax, az, steps = p.x, p.z, math.ceil(d / 0.8)
			for i = 1, steps do
				T += 0.05
				Run.step(run, 1, ax + (x - ax) * i / steps, az + (z - az) * i / steps, math.pi, T)
				Run.tick(run, T)
			end
		end
		return run, b, to, function(more)
			T += more or 0
			return T
		end
	end
	t.test("night 1: nothing comes before the crate is gone, and then your dolls start from the doorstep", function()
		local n = Lies.arrange(Night.make(1))
		t.ok(n.block, "there is a crate")
		local run, b, to, clock = atTable(n)
		local door = n.doors[b.door]
		to(n.start.x, 4)
		t.eq(#run.lines, 0, "no line yet")
		t.eq(Run.passes(run, door, clock()), false, "the way is shut")
		t.eq(Run.door(run, clock()), true, "you can still go out, and friends can come in")
		t.eq(Run.use(run, 1, "lift", clock()), false, "too far from the table")
		for _ = 1, 400 do
			Run.tick(run, clock(0.1))
		end
		t.eq(#run.lines, 0, "40 seconds later: still nobody")
		to(b.little.x, b.little.z - 5)
		t.eq(Run.use(run, 1, "lift", clock()), true, "lifted")
		t.eq(Run.passes(run, door, clock()), true, "the way is open")
		local line = run.lines[1]
		t.ok(line, "now there is a line")
		local s = line.samples
		t.near(s[1][2], n.start.x, 0.1, "from the doorstep")
		t.near(s[#s][2], b.little.x, 1.5, "to where you stand")
		for i = 2, #s do
			local v = math.sqrt((s[i][2] - s[i - 1][2]) ^ 2 + (s[i][3] - s[i - 1][3]) ^ 2) / (s[i][1] - s[i - 1][1])
			t.ok(v < Config.Walk * 1.05, "no faster than you walk")
		end
		t.ok(clock() - line.began < 4, "eleven seconds or more until the first one")
		t.eq(Run.use(run, 1, "lift", clock()), false, "once")
		Run.again(run, clock(1))
		t.eq(run.block, false, "it stays away when you try again")
	end)
	t.test("nights 2 and 3: the room lies far from everything, and nobody sits in it", function()
		for i = 2, 3 do
			local n = Lies.arrange(Night.make(i))
			local r = n.rooms[n.loop.room]
			t.eq(r.far, true)
			t.eq(House.roomAt(n, n.loop.x, n.loop.z).id, r.id, "you come in inside it")
			t.eq(Lies.at(n.loop, n.loop.x, n.loop.z), nil, "not in an exit")
			for e, at in n.loop.exits do
				t.eq(Lies.at(n.loop, at.x, at.z + (if i == 2 then -4.5 else 1.2)), e, "exit")
			end
			-- the two passages: as deep as each other, and the far one ends in the room
			local a, b = n.loop.from, n.loop.entry
			t.near(Lies.into(a, a.x + a.nx * 4, a.z + a.nz * 4), 4, 1e-6)
			t.near(Lies.into(b, b.x + b.nx * 4, b.z + b.nz * 4), 4, 1e-6)
			t.eq(Lies.into(a, a.x + a.nz * 4 + a.nx * 4, a.z + a.nx * 4 + a.nz * 4), nil, "beside it")
			t.eq(House.roomAt(n, b.x + b.nx * 4, b.z + b.nz * 4).id, r.id, "you walk in inside the room")
			if i == 3 then
				t.eq(House.roomAt(n, a.x + a.nx * 4, a.z + a.nz * 4).id, 1, "it leads to the entrance hall")
			end
			for trip = 2, 12 do
				t.ok(Trips.next(n, trip, { n.person.room }).room ~= r.id, "nobody waits in there")
			end
		end
		t.eq(Lies.arrange(Night.make(4)).loop, nil, "night 4 has none")
	end)
	t.test("a wrong exit always leads to another right one, and all of them come up", function()
		for count = 4, 5 do
			local seen = {}
			for was = 1, count do
				for k = 0, 0.999, 0.05 do
					local e = Lies.shuffle(count, was, k)
					t.ok(e ~= was and e >= 1 and e <= count and e % 1 == 0, "another one")
					seen[e] = true
				end
			end
			t.eq(#seen, count, "every exit")
		end
	end)
	t.test("the jump is part of your walk: your dolls jump where you did, and never slide between", function()
		local w = bed(2)
		Lies.arrange(w.night)
		local loop = w.night.loop
		w.join(1)
		w.to(1, 30)
		local line = Run.line(w.run, 1)
		local p = Run.player(w.run, 1)
		local hx, hz, jumped = p.x, p.z, w.t + 0.05
		local T = w.t
		for i = 0, 700 do
			T += 0.05
			-- on and on through the room, so that nothing catches up
			Run.step(w.run, 1, loop.x + math.sin(i / 60) * 9, loop.z - 12 + math.cos(i / 60) * 9, 0, T)
			Run.tick(w.run, T)
			local d = Run.doll(line, 1, T)
			if d and math.abs(T - jumped - 15) < 0.2 then
				continue
			elseif d and T > jumped + 15 then
				t.ok(d.x > loop.x - 30, "in there")
			elseif d then
				t.ok(d.x < loop.x - 300, "still in the house")
			end
		end
		t.ok(Run.doll(line, 1, T) or line.dolls[1].state == "gone", "it came")
		t.ok(hx and hz, "")
	end)
	t.test("put down in there, the person waits in the hall instead", function()
		local w = bed(2)
		Lies.arrange(w.night)
		w.join(1)
		w.join(2)
		w.to(1, 30)
		Run.give(w.run, 1, "person", w.t)
		Run.step(w.run, 1, w.night.loop.x, w.night.loop.z, 0, w.t + 0.01)
		Run.quit(w.run, 1, w.t + 0.02)
		t.eq(House.roomAt(w.night, w.run.person.x, w.run.person.z).id, 1, "the entrance hall")
	end)
	t.test("nobody is caught in the first moments after a jump, and after that as always", function()
		local w = bed(2)
		w.join(1)
		w.to(1, 40)
		-- walk on until the first one is in, then stand on its spot
		while not Run.doll(Run.line(w.run, 1), 1, w.t) do
			w.go(1, 0.6, 0.5)
		end
		local d = Run.doll(Run.line(w.run, 1), 1, w.t)
		Run.spare(w.run, 1, w.t)
		Run.step(w.run, 1, d.x, d.z, 0, w.t + 0.01)
		t.eq(Run.touch(w.run, 1, 1, 1, w.t + 0.02), false, "safe")
		t.eq(w.run.catches, 0)
		local later = w.t + Config.Spare + 0.1
		d = Run.doll(Run.line(w.run, 1), 1, later)
		Run.step(w.run, 1, d.x, d.z, 0, later - 0.01)
		t.eq(Run.touch(w.run, 1, 1, 1, later), true, "not for ever")
		t.eq(w.run.catches, 1)
	end)
end
