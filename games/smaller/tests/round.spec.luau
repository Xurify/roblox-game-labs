local Cat = require("../src/shared/Sim/Cat")
local Profile = require("../src/shared/Sim/Profile")
local Room = require("../src/shared/Sim/Room")
local Round = require("../src/shared/Sim/Round")
local Vacuum = require("../src/shared/Sim/Vacuum")
local Town = require("../src/shared/Sim/Town")

return function(t)
	local function run(r, s)
		for _ = 1, s * 30 do
			Round.tick(r, 1 / 30)
		end
	end
	t.test("what you hold shrinks with you, what you put down stays as it is", function()
		local r = Round.new(5, { "lamp", "cake", "globe", "music" }, {})
		local p = Round.join(r, 1, 0)
		t.ok(not Round.act(r, 1, "take", 9), "nothing there")
		Round.moved(r, 1, 34, 0, 70, 0, 0, false)
		t.ok(Round.act(r, 1, "take", 1))
		run(r, 60)
		t.near(p.hold.size, p.h, 0.01)
		Round.act(r, 1, "put", nil)
		local was = r.items[1].size
		run(r, 30)
		t.near(r.items[1].size, was, 0.001)
		t.ok(Round.act(r, 1, "take", 1), "picked up again")
		t.ok(Round.weight(p) > 3, "far too big for you: heavy, " .. Round.weight(p))
		run(r, 8)
		t.near(Round.weight(p), Town.Of.lamp.weight, 0.01, "then it fits again")
	end)
	t.test("from the shelf you can change your mind, and nothing is lost", function()
		local r = Round.new(5, { "lamp", "cake", "globe", "music" }, {})
		local p = Round.join(r, 1, 0)
		Round.moved(r, 1, 34, 0, 78, 0, 0, false)
		Round.act(r, 1, "take", 1)
		t.ok(Round.act(r, 1, "take", 2))
		t.eq(p.hold.what, "cake")
		t.eq(r.items[1].state, "shelf")
	end)
	t.test("preparing asks for the tool, the place and the size", function()
		local r = Round.new(5, { "lamp" }, {})
		local p = Round.join(r, 1, 0)
		local q = Room.PrepOf.ruler
		Round.moved(r, 1, q.x - 25, 0, q.z + 8, 0, 0, false)
		t.ok(not Round.act(r, 1, "prep", "ruler"), "no ruler in the hand")
		local at = r.tools.ruler
		Round.moved(r, 1, at.x, 0, at.z, 0, 0, false)
		t.ok(Round.act(r, 1, "tool", "ruler"))
		t.ok(not Round.act(r, 1, "prep", "ruler"), "too far away")
		Round.moved(r, 1, q.x - 25, 0, q.z + 8, 0, 0, false)
		t.ok(Round.act(r, 1, "prep", "ruler"))
		t.ok(r.done.ruler and p.did[1] == "ruler" and p.tool == nil)
		Round.start(r, p)
		run(r, 75)
		local d = Room.PrepOf.drawers
		Round.moved(r, 1, d.x, 0, d.z, 0, 0, false)
		t.ok(not Round.act(r, 1, "prep", "drawers"), "too small for the drawers")
	end)
	t.test("what stayed from the last evening is there at once", function()
		local r = Round.new(5, { "lamp" }, { "ruler" })
		t.ok(r.done.ruler and r.tools.ruler.used)
	end)
	t.test("the cat takes the thing, never the round, and you can fetch it from the basket", function()
		local r = Round.new(8, { "lamp" }, {})
		local p = Round.join(r, 1, 0)
		Round.moved(r, 1, 34, 0, 70, 0, 0, false)
		Round.act(r, 1, "take", 1)
		Round.moved(r, 1, 200, 0, 110, 0, 0, false)
		local s = 0
		while p.hold and s < 200 do
			run(r, 1)
			s += 1
		end
		t.eq(p.caught, 1)
		t.eq(p.hold, nil)
		run(r, 12)
		t.eq(r.items[1].state, "basket")
		Round.moved(r, 1, Room.Basket.x, 0.9, Room.Basket.z + 1, 0, 0, false)
		t.ok(Round.act(r, 1, "take", 1), "taken back")
		t.eq(r.over, false)
	end)
	t.test("the cat always shows it first: at least 1.2 seconds between the crouch and the leap", function()
		t.ok(Cat.Wiggle >= 1.2)
	end)
	t.test("whoever runs straight on is caught, whoever turns or stops when the spot stands still gets away", function()
		local function leap(answer, late)
			local r = Round.new(5, { "lamp" }, {})
			local p = Round.join(r, 1, 0)
			Round.moved(r, 1, 34, 0, 65, 0, 0, false)
			Round.act(r, 1, "take", 1)
			run(r, 100)
			local x, z, v, c = 320, 100, 13, r.cat
			c.state, c.left, c.target, c.x, c.y, c.z, c.fx, c.fz = "crouch", Cat.Wiggle, 1, 345, 0, 112, 345, 112
			for _ = 1, 30 * 4 do
				local vx, vz = v, 0
				if c.state == "leap" or c.state == "crouch" and c.left < Cat.Lock - late then
					vx, vz = answer[1] * v, answer[2] * v
				end
				x += vx / 30
				z += vz / 30
				Round.moved(r, 1, x, 0, z, vx, vz, false)
				Round.tick(r, 1 / 30)
				if c.state ~= "leap" and c.state ~= "crouch" then
					break
				end
			end
			return p.caught
		end
		t.eq(leap({ 1, 0 }, 0), 1, "straight on")
		t.eq(leap({ 0, 0 }, 0.35), 0, "stops 0.35 s after the spot stands still")
		t.eq(leap({ 0, 1 }, 0.45), 0, "turns after 0.45 s")
		t.eq(leap({ -1, 0 }, 0.45), 0, "turns back after 0.45 s")
	end)
	t.test("in the little door the cat does not get you any more", function()
		local r = Round.new(5, { "lamp" }, {})
		local p = Round.join(r, 1, 0)
		Round.moved(r, 1, 34, 0, 65, 0, 0, false)
		Round.act(r, 1, "take", 1)
		run(r, 100)
		local c = r.cat
		c.state, c.left, c.target = "leap", 0.2, 1
		c.x, c.y, c.z, c.fx, c.fz, c.ax, c.az = 430, 0, 150, 430, 150, 447, 150
		Round.moved(r, 1, 447, 0, 150, 0, 0, false)
		run(r, 1)
		t.eq(p.caught, 0)
	end)
	t.test("a big one can lift a small one and put them on the table", function()
		local r = Round.new(5, { "lamp" }, {})
		local a, b = Round.join(r, 1, 0), Round.join(r, 2, Round.Late)
		Round.start(r, a)
		Round.start(r, b)
		run(r, 90)
		t.ok(a.h < 4 and b.h > 20, `{a.h} and {b.h}`)
		Round.moved(r, 1, 141, 0, 104, 0, 0, false)
		Round.moved(r, 2, 141, 0, 112, 0, 0, false)
		t.ok(Round.act(r, 2, "lift", 1))
		t.ok(not Round.act(r, 1, "take", 1), "busy in the hand")
		Round.moved(r, 2, 141, 0, 97, 0, 0, false)
		run(r, 1)
		t.ok(a.y > 10)
		t.ok(Round.act(r, 2, "set", -math.pi / 2))
		t.near(a.y, 14, 0.01, "on the table")
		-- a step away from the chest it still ends up on the chest, not on the floor in front of it
		t.ok(not r.done.drawers)
		Round.moved(r, 1, 190, 0, 100, 0, 0, false)
		Round.moved(r, 2, 189, 0, 112, 0, 0, false)
		t.ok(Round.act(r, 2, "lift", 1))
		t.ok(Round.act(r, 2, "set", 0))
		t.near(a.y, 26, 0.01, "on the chest")
	end)
	t.test("a small one can hop out of the hand", function()
		local r = Round.new(5, { "lamp" }, {})
		local a, b = Round.join(r, 1, 0), Round.join(r, 2, Round.Late)
		Round.start(r, a)
		Round.start(r, b)
		run(r, 90)
		Round.moved(r, 1, 141, 0, 104, 0, 0, false)
		Round.moved(r, 2, 141, 0, 112, 0, 0, false)
		t.ok(Round.act(r, 2, "lift", 1))
		run(r, 0.5)
		t.ok(not Round.act(r, 2, "lift", 1), "one at a time")
		Round.hop(r, 1)
		t.ok(a.inHand == nil and b.carries == nil)
		t.ok(Round.act(r, 2, "lift", 1), "and can be lifted again")
	end)
	t.test("the vacuum knocks the thing out of small hands, not out of big ones, and not from far away", function()
		local r = Round.new(5, { "lamp" }, {})
		local p = Round.join(r, 1, 0)
		Round.moved(r, 1, 34, 0, 65, 0, 0, false)
		t.ok(Round.act(r, 1, "take", 1))
		local function beside(far)
			local v = Vacuum.pose(r.t, r.vacStart)
			Round.moved(r, 1, v.x + far, 0, v.z, 0, 0, false)
		end
		beside(6)
		Round.bump(r, 1)
		t.ok(p.hold ~= nil, "still big")
		Round.moved(r, 1, Room.Door.x, 0, Room.Door.z, 0, 0, false) -- here the cat cannot get it
		run(r, 100)
		beside(60)
		Round.bump(r, 1)
		t.ok(p.hold ~= nil, "far away")
		beside(6)
		Round.bump(r, 1)
		t.ok(p.hold == nil and r.items[1].state == "ground")
		t.ok(Room.Hall.x0 < r.items[1].x and r.items[1].x < Room.Hall.x1, "it lies in the hall")
	end)
	t.test("a hitch on the train pulls nobody back, a jump through the wall does", function()
		local r = Round.new(5, { "lamp" }, {})
		local p = Round.join(r, 1, 0)
		p.h = 2
		local ok, left = Round.fair(p, math.huge, 0, 0)
		for _ = 1, 40 do -- twenty messages a second, on the wagon
			ok, left = Round.fair(p, left, 32 / 20, 1 / 20)
			t.ok(ok)
		end
		ok, left = Round.fair(p, left, 0, 1.2) -- everything stood still
		t.ok(ok)
		ok, left = Round.fair(p, left, 46, 1 / 20) -- and the train is 46 studs further
		t.ok(ok, "after a hitch")
		t.ok(not (Round.fair(p, left, 46, 1 / 20)), "but not twice")
		t.ok(not (Round.fair(p, math.huge, 180, 1)), "to the other end of the hall")
	end)
	t.test("nothing begins before you have taken something", function()
		local r = Round.new(5, { "lamp" }, {})
		local p = Round.join(r, 1, 0)
		run(r, 400)
		t.ok(not r.over and p.h == 50, "still big and nothing is closed")
		Round.moved(r, 1, 34, 0, 65, 0, 0, false)
		t.ok(Round.act(r, 1, "take", 1))
		run(r, 100)
		t.ok(p.h < 3, "small " .. p.h)
		t.near(r.close - r.t, Round.Close - 100, 0.1)
	end)
	t.test("the first evening is kind: more time, and a long nap once a way is open", function()
		local r = Round.new(5, { "lamp" }, { "wagon" })
		Round.join(r, 1, 0)
		Round.kind(r, 1)
		run(r, 1)
		t.eq(r.close, Round.Close + 60)
		t.eq(r.cat.soft, 0, "without a way the cat may not sleep: you need it for the flap")
		r.done.points = true
		run(r, 1)
		t.eq(r.cat.soft, 1)
	end)
	t.test("friends do not wait for ever, and who comes late still has a whole way down", function()
		local r = Round.new(5, { "lamp" }, {})
		local a = Round.join(r, 1, 0)
		Round.start(r, a)
		Round.start(r, Round.join(r, 2, 0))
		run(r, 100)
		Round.moved(r, 1, 460, 0, 150, 0, 0, false)
		Round.tick(r, 1 / 30)
		t.ok(a.town, "the first is in the town")
		t.ok(math.abs(r.close - r.t - Round.Wait) < 0.1, "the second has " .. (r.close - r.t))
		Round.late(r, 3)
		t.ok(r.close - r.t >= 199, "the late one has " .. (r.close - r.t))
	end)
	t.test("the first one in the town does not take the way down from who has just begun it", function()
		local r = Round.new(5, { "lamp" }, {})
		local a = Round.join(r, 1, 0)
		Round.start(r, a)
		run(r, 90)
		local b = Round.late(r, 2)
		Round.start(r, b)
		run(r, 5)
		Round.moved(r, 1, 460, 0, 150, 0, 0, false)
		Round.tick(r, 1 / 30)
		t.near(r.close, b.born + Round.Way, 0.1)
		-- somebody who came long ago and never took anything holds nobody up
		r = Round.new(5, { "lamp" }, {})
		Round.start(r, Round.join(r, 1, 0))
		Round.join(r, 2, 0)
		run(r, 120)
		Round.moved(r, 1, 460, 0, 150, 0, 0, false)
		Round.tick(r, 1 / 30)
		t.near(r.close - r.t, Round.Wait, 0.1)
	end)
	t.test("whoever presses Play a little later is the big one, but never by more than 55 s", function()
		local r = Round.new(5, { "lamp" }, {})
		local a = Round.join(r, 1, 0)
		run(r, 6)
		t.eq(Round.late(r, 2).late, Round.Late, "nobody has taken anything yet")
		t.eq(Round.late(r, 3).late, 0, "one big one is enough")
		r = Round.new(5, { "lamp" }, {})
		a = Round.join(r, 1, 0)
		Round.start(r, a)
		run(r, 20)
		t.near(Round.late(r, 2).late, Round.Late - 20, 0.1)
		r = Round.new(5, { "lamp" }, {})
		Round.start(r, Round.join(r, 1, 0))
		run(r, 80)
		t.eq(Round.late(r, 2).late, 0, "the other is small already")
	end)
	t.test("somebody who leaves takes nothing with them", function()
		local r = Round.new(5, { "lamp" }, {})
		Round.join(r, 1, 0)
		Round.join(r, 2, 0)
		Round.moved(r, 1, 34, 0, 70, 0, 0, false)
		Round.act(r, 1, "take", 1)
		Round.leave(r, 1)
		t.eq(r.items[1].state, "ground")
		local told = r.out[#r.out]
		t.ok(told.kind == "left" and told.id == 1, "the others are told")
		run(r, 5)
		Round.leave(r, 2)
		run(r, 1)
	end)
	t.test(
		"the way that brought you home is closed next evening, unless you kept it, and then the evening after",
		function()
			-- somebody who always wants the train, then the wall, then the high way
			local d, last, before = Profile.new(), nil, nil
			for i = 1, 40 do
				local r = Round.new(i, { "lamp" }, d.kept and { d.kept } or {}, d.tired)
				local way
				for _, w in { "train", "wall", "high" } do
					local tool = Room.ToolOf[w]
					if not way and (r.done[tool] or not r.tools[tool].used) then
						way = w
					end
				end
				t.ok(way ~= nil, "a way in evening " .. i)
				t.ok(not (way == last and way == before), "three times the same way, evening " .. i)
				before, last = last, way
				local did = {}
				for _, p in Room.Preps do
					if p.way == way and not r.done[p.id] then
						table.insert(did, p.id)
					end
				end
				Profile.evening(d, "lamp", 0, did, way)
			end
			local e = Profile.new()
			t.eq(
				table.concat(Profile.evening(e, "lamp", 0, { "points", "cat" }, "train"), ","),
				"",
				"a lever without a wagon"
			)
			t.eq(e.kept, nil)
			t.eq(
				table.concat(Profile.evening(e, "lamp", 0, { "drawers", "biscuit", "ruler" }, "high"), ","),
				"biscuit,ruler"
			)
			t.eq(
				table.concat(Profile.evening(e, nil, 0, { "points" }, "train"), ","),
				"points",
				"nothing brought: all stays open"
			)
			t.eq(d.rounds, 40)
			t.eq(d.things.lamp, 40)
		end
	)
	t.test("a tool that is gone cannot be taken, and nothing asks for it", function()
		local r = Round.new(5, { "lamp" }, {}, "wagon")
		Round.join(r, 1, 0)
		local w = r.tools.wagon
		Round.moved(r, 1, w.x, 0, w.z, 0, 0, false)
		t.ok(not Round.act(r, 1, "tool", "wagon"))
		t.ok(not Round.may(r, "points") and not Round.may(r, "wagon") and Round.may(r, "ruler") and Round.may(r, "cat"))
		t.eq(Round.new(5, { "lamp" }, { "wagon" }, "wagon").gone, nil, "kept is kept")
	end)
	t.test("the town keeps everything, also what a store hands back broken", function()
		local d = Profile.read({
			v = 1,
			things = { lamp = 2, cake = -3, junk = 9, clock = 0 / 0 },
			bulbs = "x",
			kept = "cat",
		})
		t.eq(d.things.lamp, 2)
		t.eq(d.things.cake, nil)
		t.eq(d.things.junk, nil)
		t.eq(d.things.clock, nil)
		t.eq(d.bulbs, 0)
		t.eq(d.kept, nil)
		t.eq(Profile.count(d), 2)
	end)
	t.test("the shelf shows new things first, always four, and never the same one twice", function()
		local have, n = {}, 0
		for i = 1, 14 do
			local s = Town.shelf(have, n, function()
				return (i * 0.37) % 1
			end, 4)
			t.eq(#s, 4, "round " .. i)
			local seen = {}
			for _, what in s do
				t.ok(not seen[what], "twice")
				seen[what] = true
			end
			if i <= #Town.Things then
				t.eq(have[s[1]], nil, "something new in round " .. i)
			end
			have[s[1]] = (have[s[1]] or 0) + 1
			n += 1
		end
	end)
end
