--!nocheck
-- What the house lies about, and the dance your dolls do again.
local Config = require("../src/shared/Config")
local Lies = require("../src/shared/Sim/Lies")
local Night = require("../src/shared/Sim/Night")
local House = require("../src/shared/Sim/House")
local Run = require("../src/shared/Sim/Run")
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
	t.test("the false garden: night 2, until you have won it once", function()
		t.eq(Lies.fools(2, 1), true)
		t.eq(Lies.fools(2, 2), false)
		t.eq(Lies.fools(1, 0), false)
		t.eq(Lies.fools(3, 2), false)
	end)
	t.test("you dance in the house, not on the porch, and not twice at once", function()
		local w = bed(1)
		w.join(1)
		w.tick()
		t.eq(Run.use(w.run, 1, "dance", w.t), false, "porch")
		w.to(1, 30)
		t.eq(Run.use(w.run, 1, "dance", w.t), true, "house")
		t.eq(Run.use(w.run, 1, "dance", w.t + 0.5), false, "still dancing")
		w.tick()
		local e = w.find("dance")
		t.eq(e.data.owner, 1)
		t.near(e.data.t, 30 / Config.Walk, 0.2, "seconds since the doorstep, like the walk")
		w.go(1, 0, Config.Dance)
		t.eq(Run.use(w.run, 1, "dance", w.t), true, "again")
	end)
	t.test("the false garden costs nothing: the clock stands, then you are out as always", function()
		local w = bed(2)
		w.join(1)
		w.to(1, 30)
		Run.give(w.run, 1, "person", w.t)
		w.tick()
		local line = Run.line(w.run, 1)
		local rel = w.t - line.began
		Run.pause(w.run, true, w.t)
		w.t += 12
		Run.tick(w.run, w.t)
		t.eq(w.find("saved"), nil, "not yet")
		Run.pause(w.run, false, w.t)
		Run.step(w.run, 1, w.night.start.x, -0.6, 0, w.t + 0.001)
		w.tick()
		t.eq(w.count("saved"), 1, "saved once")
		t.eq(w.find("saved").data.name, "Noah")
		t.near(w.find("saved").data.seconds, rel, 0.1, "the lie does not count as time")
		t.eq(w.count("caught"), 0)
	end)
end
