--!nocheck
-- The rules of one round, played by hand: two people stand where the test puts them.
local Config = require("../src/shared/Config")
local House = require("../src/shared/Sim/House")
local Round = require("../src/shared/Sim/Round")

local function duel()
	local r =
		Round.new({ seed = 5, people = { { name = "A", family = 1 }, { name = "B", family = 2 } }, record = true })
	return r, r.people[1], r.people[2]
end
local function put(p, cell, x, z, tx, tz)
	p.cell, p.x, p.z, p.pitch = cell, x, z, 0
	p.yaw = math.atan2(-(tx - x), -(tz - z))
end
local function run(r, seconds)
	local list = {}
	local n = math.ceil(seconds / 0.05)
	for _ = 1, n do
		Round.step(r, 0.05)
		for _, e in Round.drain(r) do
			table.insert(list, e)
		end
	end
	return list
end
local function find(list, k)
	for _, e in list do
		if e.k == k then
			return e
		end
	end
	return nil
end
local rock = House.thing.rocking
local function scene(r, a, b, away)
	put(a, "hall", rock.x - 3, rock.z + 3, rock.x, rock.z)
	put(b, "hall", rock.x - 9, rock.z + 4, rock.x, rock.z)
	if away then
		b.yaw += math.pi
	end
	b.lantern = true
	a.used = -9
	r.things.rocking.busy = 0
end

return function(t)
	t.test("after quiet, in full view: a strong fright, one point, the lantern falls", function()
		local r, a, b = duel()
		run(r, 1)
		scene(r, a, b)
		t.ok(Round.use(r, 1, "rocking"), "used")
		local e = find(run(r, 1), "fright")
		t.ok(e and e.strong, "strong")
		t.eq(r.score[1], 1)
		t.eq(r.score[2], 0)
		t.eq(b.lantern, false)
		t.eq(b.nerve, Config.Nerve - 1)
	end)
	t.test("nobody looks: nothing counts, and it says so", function()
		local r, a, b = duel()
		run(r, 1)
		scene(r, a, b, true)
		Round.use(r, 1, "rocking")
		local list = run(r, 5)
		t.eq(find(list, "fright"), nil)
		t.ok(find(list, "missed"), "missed")
		t.eq(r.score[1], 0)
	end)
	t.test("rattling: the second one right after is weak", function()
		local r, a, b = duel()
		run(r, 1)
		scene(r, a, b, true)
		Round.use(r, 1, "rocking")
		run(r, 4)
		scene(r, a, b)
		Round.use(r, 1, "rocking")
		local e = find(run(r, 1), "fright")
		t.ok(e and not e.strong, "weak")
		t.eq(e.why, "noisy")
		t.eq(r.score[1], 0)
	end)
	t.test("three strong frights: outside for ten seconds, then back with full nerves", function()
		local r, a, b = duel()
		-- a second one of the family, or the round would be over at once
		r.people[3] = table.clone(b)
		r.people[3].id = 3
		put(r.people[3], "attic", 40, 12, 40, 20)
		for i = 1, Config.Nerve do
			run(r, Config.Quiet + 40)
			scene(r, a, b)
			t.ok(Round.use(r, 1, "rocking"), "use " .. i)
			run(r, 0.6)
		end
		t.ok(b.out, "outside")
		t.eq(r.over, false)
		run(r, Config.Out - 1.5)
		t.ok(b.out, "still outside")
		run(r, 2)
		t.eq(b.out, nil)
		t.eq(b.nerve, Config.Nerve)
	end)
	t.test("a fright that drives somebody out of the house is on film with both of them in their rooms", function()
		local r, a, b = duel()
		r.people[3] = table.clone(b)
		r.people[3].id = 3
		put(r.people[3], "attic", 40, 12, 40, 20)
		run(r, Config.Quiet + 1)
		b.nerve = 1
		scene(r, a, b)
		t.ok(Round.use(r, 1, "rocking"), "used")
		run(r, 3)
		t.eq(b.cell, "porch")
		t.eq(r.clips[1].spots[1][8], "hall")
		t.eq(r.clips[1].spots[2][8], "hall")
	end)
	t.test("two people frightened by the same thing: the replay shows the stronger one", function()
		for _, far in { 2, 3 } do -- in whichever order they are counted
			local r, a, b = duel()
			r.people[3] = table.clone(b)
			r.people[3].id = 3
			run(r, Config.Quiet + 1)
			scene(r, a, b)
			put(r.people[3], "hall", rock.x - 9, rock.z + 4, rock.x, rock.z)
			put(r.people[far], "hall", rock.x - 14, rock.z + 5, rock.x, rock.z)
			t.ok(Round.use(r, 1, "rocking"), "used")
			run(r, 3)
			t.eq(#r.scares, 2)
			t.ok(
				r.scares[1].strong and r.scares[2].strong and r.scares[1].strength ~= r.scares[2].strength,
				"two strong"
			)
			t.eq(r.clips[1].scare.strength, a.best)
			t.eq(r.clips[0].scare.strength, a.best)
		end
	end)
	t.test("all of them outside at once: won at once", function()
		local r, a = duel()
		Round.force(r, a, false, 100, true)
		t.eq(r.over, true)
		t.eq(r.winner, 1)
		t.eq(r.why, "out")
	end)
	t.test("time is up: the family with more strong frights keeps the house", function()
		local r, a, b = duel()
		run(r, 1)
		scene(r, a, b)
		Round.use(r, 1, "rocking")
		run(r, Config.Seconds)
		t.eq(r.over, true)
		t.eq(r.winner, 1)
		t.ok(r.clips[0] and #r.clips[0].frames > 20, "the best fright is on film")
		t.eq(r.clips[1].scare.thing, "rocking")
		t.eq(r.clips[2], nil, "the other one gave none")
	end)
	t.test("a carried thing floats past them and frightens too", function()
		local r, a, b = duel()
		run(r, 1)
		local s = r.things.hchair or r.things.kchair
		put(a, s.cell, s.x + 2, s.z, s.x, s.z)
		put(b, "attic", 40, 12, 40, 20)
		t.ok(Round.use(r, 1, s.id), "lift")
		run(r, Config.Quiet)
		put(a, "hall", 41, 12, 34, 12)
		put(b, "hall", 34, 12, 41, 12)
		t.eq(find(run(r, 1), "fright"), nil, "hanging still it frightens nobody")
		a.speed = 5
		local e = find(run(r, 1), "fright")
		t.ok(e and e.strong and e.thing == s.id, "strong")
	end)
	t.test("the bell rings when one of the others walks through its door, not for your own family", function()
		local r, a, b = duel()
		run(r, 1)
		local bell = House.thing.bell
		put(a, "hall", bell.x - 4, bell.z, bell.x, bell.z)
		t.ok(Round.use(r, 1, "bell"), "hung up")
		run(r, 0.2)
		put(a, "parlour", 60, 10.5, 70, 10.5)
		t.eq(find(run(r, 0.2), "ring"), nil, "own family")
		put(b, "hall", 55, 10.5, 60, 10.5)
		run(r, 0.2)
		put(b, "parlour", 60, 10.5, 70, 10.5)
		local e = find(run(r, 0.2), "ring")
		t.ok(e and e.family == 2, "ring")
	end)
	t.test("too far, through a wall or with full hands nothing can be used", function()
		local r, a = duel()
		run(r, 1)
		put(a, "kitchen", 10, 12, 20, 12)
		t.eq(Round.use(r, 1, "rocking"), false)
		put(a, "hall", rock.x - 3, rock.z + 3, rock.x, rock.z)
		a.carry = "vase"
		t.eq(Round.use(r, 1, "rocking"), false)
	end)
end
