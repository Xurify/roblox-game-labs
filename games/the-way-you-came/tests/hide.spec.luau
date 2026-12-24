--!nocheck
-- Wardrobes, and the gate with two locks.
local Config = require("../src/shared/Config")
local Fit = require("../src/shared/Sim/Fit")
local House = require("../src/shared/Sim/House")
local Night = require("../src/shared/Sim/Night")
local Rooms = require("../src/shared/Sim/Rooms")
local Run = require("../src/shared/Sim/Run")

-- Somebody who can stand anywhere, tick by tick
local function world(n)
	local w = { run = Run.new(Night.make(n)), t = 100, at = {}, log = {} }
	function w.join(id)
		Run.join(w.run, id, w.t)
		w.at[id] = { x = w.run.night.start.x, z = -8 }
	end
	function w.tick()
		w.t += 0.05
		for id, p in w.at do
			Run.step(w.run, id, p.x, p.z, math.pi, w.t)
		end
		Run.tick(w.run, w.t)
		for _, e in Run.take(w.run) do
			e.t = w.t
			table.insert(w.log, e)
		end
	end
	function w.wait(s)
		for _ = 1, math.round(s / 0.05) do
			w.tick()
		end
	end
	function w.go(id, x, z)
		local p = w.at[id]
		local far = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
		local n = math.max(1, math.ceil(far / 12 / 0.05))
		local x0, z0 = p.x, p.z
		for i = 1, n do
			p.x, p.z = x0 + (x - x0) * i / n, z0 + (z - z0) * i / n
			w.tick()
		end
	end
	function w.find(topic, f)
		for _, e in w.log do
			if e.topic == topic and (not f or f(e.data)) then
				return e
			end
		end
		return nil
	end
	return w
end
-- in at the front door and into the first wardrobe
local function hidden(id)
	local w = world(1)
	w.join(id or 1)
	w.go(1, 45, 6)
	local c = w.run.night.wardrobes[1]
	w.go(1, Fit.front(c))
	assert(Run.use(w.run, 1, "hide", w.t), "goes in")
	return w, c, w.t
end

return function(t)
	t.test("every house has a wardrobe in its entrance hall, and none stands in the way", function()
		for n = 1, 12 do
			local night = Night.make(n)
			t.ok(#night.wardrobes >= 1 and night.wardrobes[1].room == 1, "night " .. n)
			for _, c in night.wardrobes do
				local x, z = Fit.front(c)
				local room = night.rooms[c.room]
				t.eq(House.roomAt(night, x, z), room, "front spot in its room")
				t.ok(Fit.inside(c, Fit.deep(c)) and not Fit.inside(c, x, z), "deep is inside, front is not")
				for _, p in night.route do
					t.ok(not Fit.inside(c, p.x, p.z), "no yarn through it")
				end
				for _, it in room.items do
					local s = Rooms.items[it.what]
					local r = math.min(s.w, s.d) / 2
					t.ok(math.abs(it.x - x) > r or math.abs(it.z - z) > r, it.what .. " stands before the doors")
				end
			end
		end
	end)
	t.test("in a wardrobe no doll that passes can touch you, but your double comes in 15 s after you", function()
		local w, c, went = hidden()
		w.wait(14)
		t.eq(w.run.state, "run", "safe for 14 s")
		t.ok(w.run.lines[1].dolls[1], "the first doll is in the house")
		t.ok(not w.find("close"), "and pays nothing for passing")
		w.wait(2.5)
		local e = w.find("caught")
		t.ok(e, "then it has you")
		t.near(e.t - went, Config.Delay + Config.HideIn, 0.9, "after 15 s")
		t.ok(
			w.find("hide", function(d)
				return d.k == 1 and d.on and d.id == c.id
			end),
			"it opened the same door"
		)
	end)
	t.test("whoever leaves in time is safe, and the double goes in and out like they did", function()
		local w, c = hidden()
		w.wait(6)
		t.ok(Run.use(w.run, 1, "hide", w.t), "comes out")
		local x, z = Fit.front(c)
		w.at[1] = { x = x, z = z }
		w.wait(0.5)
		w.go(1, 33, 6)
		w.wait(9.5)
		local d = w.run.lines[1].dolls[1]
		t.ok(Fit.inside(c, d.x, d.z), "the double stands in the wardrobe")
		t.eq(w.run.state, "run", "and has nobody")
		t.ok(not Run.use(w.run, 1, "hide", w.t), "two do not fit")
		w.wait(6)
		t.ok(
			w.find("hide", function(e)
				return e.k == 1 and not e.on
			end),
			"and it comes out again"
		)
	end)
	t.test("a friend's double catches whoever sits in their wardrobe, one at a time", function()
		local w, c = hidden()
		w.join(2)
		w.wait(3)
		w.go(2, 45, 6)
		local x, z = Fit.front(c)
		w.go(2, x, z)
		t.ok(not Run.use(w.run, 2, "hide", w.t), "taken")
		t.ok(Run.use(w.run, 1, "hide", w.t), "out")
		w.at[1] = { x = x, z = z }
		w.wait(0.7)
		w.go(1, 33, 4)
		t.ok(Run.use(w.run, 2, "hide", w.t), "the friend goes in")
		w.wait(12)
		local e = w.find("caught")
		t.ok(e and e.data.who == 2 and e.data.owner == 1, "caught by the other one's double")
	end)
	t.test("you can hide with somebody on your back", function()
		local w = world(1)
		w.join(1)
		w.go(1, 45, 6)
		Run.give(w.run, 1, "person", w.t)
		w.go(1, Fit.front(w.run.night.wardrobes[1]))
		t.ok(Run.use(w.run, 1, "hide", w.t), "in")
		w.wait(2)
		t.eq(w.run.person.by, 1, "still carried")
		t.ok(Run.use(w.run, 1, "hide", w.t), "out")
	end)

	local function lever(w)
		local l = w.run.night.lever
		local f = House.face[l.face]
		w.at[1] = { x = l.x + f[1] * 3, z = l.z + f[2] * 3 }
	end
	local function atGate(w, side, id)
		local g = w.run.night.gate
		w.at[id or 1] = { x = g.x + g.nx * 4 * side, z = g.z + g.nz * 4 * side }
	end
	t.test(
		"two locks: alone you cannot turn both, with your double you can, and the doubles go on without you",
		function()
			local night = Night.make(3)
			local l, k, g = night.lever, night.lock, night.gate
			t.ok(k, "night 3 has a second lock")
			t.ok((k.x - g.x) ^ 2 + (k.z - g.z) ^ 2 < 12 ^ 2, "beside the gate")
			t.ok(Night.way(night).gate - Night.way(night).lever > (Config.TwinHold + 1) * Config.Walk, "too far to run")
			t.eq(Night.make(5).lock, nil, "only one early gate")
			local w = world(3)
			w.join(1)
			w.go(1, 15, 3)
			lever(w)
			w.tick()
			t.ok(Run.use(w.run, 1, "lever", w.t), "the first lock")
			local first = w.t
			w.wait(7)
			atGate(w, -1)
			w.tick()
			t.ok(Run.use(w.run, 1, "lock", w.t), "the second one, too early")
			w.wait(2)
			t.ok(not Run.gateOpen(w.run, w.t), "stays shut")
			w.wait(first + Config.Delay + 0.3 - w.t)
			t.ok(
				w.find("lever", function(d)
					return d.k == 1
				end),
				"the double turns the first"
			)
			t.ok(not Run.gateOpen(w.run, w.t), "that alone is not enough")
			t.ok(Run.use(w.run, 1, "lock", w.t), "now")
			t.ok(Run.gateOpen(w.run, w.t), "it opens")
			t.eq(w.run.openings, 1, "the first opening")
			atGate(w, 1)
			w.wait(Config.Delay)
			t.eq(w.run.openings, 2, "the doubles open it again 15 s later")
			t.ok(Run.gateOpen(w.run, w.t), "for the way back")
		end
	)
	t.test("two locks: a friend can be the second hand", function()
		local w = world(3)
		w.join(1)
		w.join(2)
		w.go(1, 15, 3)
		w.go(2, 15, 3)
		lever(w)
		atGate(w, -1, 2)
		w.tick()
		t.ok(Run.use(w.run, 2, "lock", w.t))
		w.wait(2)
		t.ok(Run.use(w.run, 1, "lever", w.t))
		t.ok(Run.gateOpen(w.run, w.t), "open at once")
	end)
	t.test("two locks: nobody is ever shut in behind the gate", function()
		local w = world(3)
		w.join(1)
		w.go(1, 15, 3)
		lever(w)
		w.tick()
		Run.use(w.run, 1, "lever", w.t)
		Run.give(w.run, 1, "gate", w.t) -- somebody else opened it: no double ever turns the second lock
		local g = w.run.night.gate
		w.at[1] = { x = g.x + g.nx * 14, z = g.z + g.nz * 14 }
		w.wait(14)
		atGate(w, 1)
		w.wait(2)
		t.ok(not Run.gateOpen(w.run, w.t), "shut")
		w.wait(9)
		t.ok(w.run.openings >= 1, "it lifts by itself")
	end)
end
