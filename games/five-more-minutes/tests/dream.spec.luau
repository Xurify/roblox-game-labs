-- The rules of one dream, one by one.
local deps = require("./deps")
local Config, Dream, Things, Land = deps.Config, deps.Dream, deps.Things, deps.Land

local function new(alarm, more)
	local o = { seed = 5, alarm = alarm or 90, ids = { 1 } }
	for k, v in more or {} do
		o[k] = v
	end
	return Dream.new(deps, o)
end
local function run(d, seconds, fn)
	local seen = {}
	for _ = 1, math.floor(seconds * 20 + 0.5) do
		if fn then
			fn()
		end
		for _, e in d:step(1 / 20) do
			table.insert(seen, e)
			seen[e.what] = e
		end
	end
	return seen
end
local function still(d, id, x, z)
	return function()
		d:move(id, x, z, false, 1 / 20)
	end
end
-- one of them, exactly there, and nobody else
local function only(d, x, z)
	d.tuckers = {
		{ x = x, z = z, yaw = 0, gx = x, gz = z, mode = "drift", who = nil, rest = 0, thing = nil },
	}
	return d.tuckers[1]
end

return function(t)
	t.test("holding something at zero brings it home, empty hands bring nothing", function()
		local d = new(30)
		d.tuckers = {}
		local thing = d.things[1]
		d:move(1, thing.x, thing.z, false, 1)
		t.eq(d:use(1), "take", "take")
		run(d, 31, still(d, 1, thing.x, thing.z))
		t.ok(d.over, "over")
		t.eq(d:results()[1].kind, thing.id, "what came home")
		t.eq(d:results()[1].guest, false, "alone")
		local e = new(30)
		e.tuckers = {}
		run(e, 31, still(e, 1, 0, 0))
		t.eq(e:results()[1].kind, nil, "nothing")
	end)
	t.test("one thing at a time: taking another puts the first one down", function()
		local d = new(90)
		local a = d:lay("sock", 0, 0)
		d:use(1)
		t.eq(d.people[1].hold, a, "sock")
		local b = d:lay("cloud", 3, 0)
		d.things = { a, b }
		t.eq(d:use(1), "take", "swap")
		t.eq(d.people[1].hold, b, "cloud")
		t.eq(#a.by, 0, "the sock lies there")
		t.eq(a.last, 1, "put down by me")
		t.ok(d:fastest(d.people[1]) < Config.Speed.small, "slower with a cloud")
		b.x, b.z = 500, 500
		a.x = 400
		t.eq(d:use(1, 0, "take"), nil, "the button said take, but there is nothing any more: keep what you have")
		t.eq(d.people[1].hold, b, "still the cloud")
		t.eq(d:use(1, 0, "put"), "put", "put down")
	end)
	t.test("half way through a layer something better comes up far away, and goes under again", function()
		local d = new(90)
		only(d, 500, 500)
		d.people[1].safe = 1e9
		local seen, came = {}, nil
		for _ = 1, 28 * 20 do
			d:move(1, 0, 0, false, 0.05)
			for _, e in d:step(0.05) do
				seen[e.what] = e
				if e.what == "early" then
					came = { t = d.t, thing = e.thing }
				end
			end
		end
		t.ok(came and came.t > 12 and came.t < 14, "comes")
		t.eq(Things.by[came.thing.id].from, 2, "from the next layer")
		t.ok(math.sqrt(came.thing.x ^ 2 + came.thing.z ^ 2) > 45, "far away")
		t.ok(seen.gone and seen.gone.iid == came.thing.iid, "goes")
	end)
	t.test("it hears you walk, not stand, and hardly hears you on your toes", function()
		local d = new(90)
		local k = only(d, 40, 0)
		d.t = 10
		local p = d.people[1]
		p.pace = 17
		t.ok(d:hears(k, p), "walking")
		p.pace = 8.5
		t.ok(not d:hears(k, p), "on your toes")
		p.pace = 0
		t.ok(not d:hears(k, p), "standing")
		p.noisy = true
		t.ok(d:hears(k, p), "jumping")
		p.noisy = false
		k.x = 9
		t.ok(d:hears(k, p), "right in front of it")
		p.hidden = 1
		t.ok(not d:hears(k, p), "under a fold")
		p.hidden = nil
		k.x = 120
		d.ringing = true
		t.ok(d:hears(k, p), "the alarm rings: they all come")
	end)
	t.test("alone: in its arms you wake with empty hands, a moment later", function()
		local d = new(90)
		d:lay("sock", 0, 0)
		d.t = 5
		d:use(1)
		only(d, 4, 0)
		local seen = run(d, Config.TuckTime + 0.3, still(d, 1, 0, 0))
		t.ok(seen.caught, "caught")
		t.ok(seen.out, "out")
		t.ok(seen.out.left > 80 and seen.out.left < 86, "seconds left: " .. seen.out.left)
		t.ok(d.over, "nobody left in the dream")
		t.eq(d:results()[1], nil, "nothing comes home")
	end)
	t.test("in its arms at zero: your thing comes home, and it comes along", function()
		local d = new(30)
		d:lay("sock", 0, 0)
		d.t = 28.6
		d:use(1)
		only(d, 4, 0)
		run(d, 2, still(d, 1, 0, 0))
		t.ok(d.over, "over")
		t.eq(d:results()[1].kind, "sock", "sock")
		t.eq(d:results()[1].guest, true, "it comes along")
	end)
	t.test("it tidies away what you put down, and may bring it home itself", function()
		local d = new(30)
		local a = d:lay("sock", 0, 0)
		d.things = { a }
		d:use(1)
		d:use(1)
		local k = only(d, 12, 0)
		k.gx = 0
		d.people[1].safe = 1e9
		d.t = 5
		run(d, 26, still(d, 1, 120, 0))
		t.eq(a.tucker, 1, "carried by it")
		t.eq(d:results()[1].kind, "sock", "comes home")
		t.eq(d:results()[1].guest, true, "with it")
	end)
	t.test("under a fold and still, it passes over you; the fold does not last", function()
		local d = new(90)
		d.t = 5
		local f = d.folds[1]
		local k = only(d, f.x + 40, f.z)
		k.gx, k.gz = f.x, f.z
		local seen = run(d, 7, still(d, 1, f.x, f.z))
		t.ok(seen.hide, "hidden")
		t.ok(not seen.caught, "not found")
		d.tuckers = {}
		run(d, 5, still(d, 1, f.x, f.z))
		t.ok(f.left <= 0, "lies flat")
		t.eq(d.people[1].hidden, nil, "in the open")
		-- too late when it sees you crawl in
		local e = new(90)
		e.t = 5
		local g = e.folds[1]
		only(e, g.x + 9, g.z)
		local s = run(e, 3, still(e, 1, g.x, g.z))
		t.ok(s.caught, "it saw you")
	end)
	t.test("you may creep further in under your fold, but not out of it", function()
		local d = new(90)
		d.t = 5
		local f = d.folds[1]
		only(d, f.x + 300, f.z)
		run(d, 2, still(d, 1, f.x + 4, f.z))
		t.eq(d.people[1].hidden, 1, "hidden at the edge")
		local x = f.x + 4
		run(d, 0.6, function()
			x -= 0.3
			d:move(1, x, f.z, false, 1 / 20)
		end)
		t.eq(d.people[1].hidden, 1, "creeping in")
		run(d, 0.6, function()
			x += 0.3
			d:move(1, x, f.z, false, 1 / 20)
		end)
		t.eq(d.people[1].hidden, nil, "creeping out")
	end)
	t.test("a layer every 30 seconds: new things, new folds, more of them, the thing in your hands stays", function()
		local d = new(180)
		local a = d:lay("sock", 0, 0)
		d:use(1)
		local first = d.folds
		for layer = 2, 6 do
			d.people[1].safe = 1e9
			run(d, 30.05, still(d, 1, 0, 0))
			t.eq(d.layer, layer, "layer")
			t.eq(#d.tuckers, Config.Tuckers[layer], "how many of them")
		end
		t.ok(d.folds ~= first, "folds")
		t.eq(d.people[1].hold, a, "still mine")
		t.ok(#d.things >= Config.Things, "things lie there")
		for _, x in d.things do
			t.ok(x == a or Things.by[x.id].from <= 6, "from this deep")
		end
	end)
	t.test("friends: pulled out within ten seconds, or home with empty hands", function()
		local d = new(90, { ids = { 1, 2 } })
		d.t = 5
		only(d, 4, 0)
		local function both()
			d:move(1, 0, 0, false, 1 / 20)
			d:move(2, 30, 0, false, 1 / 20)
		end
		local seen = run(d, 1, both)
		t.ok(seen.caught and seen.caught.id == 1, "caught")
		run(d, 6, both)
		t.ok(d.people[1].caught, "still in its arms after six seconds")
		d:move(2, 5, 0, false, 1)
		t.eq(d:use(2), "pull", "pull")
		t.eq(d.people[1].caught, nil, "free")
		local e = new(90, { ids = { 1, 2 } })
		e.t = 5
		only(e, 4, 0)
		local s = run(e, 11, function()
			e:move(1, 0, 0, false, 1 / 20)
			e:move(2, 90, 0, false, 1 / 20)
			e.people[2].safe = 1e9
		end)
		t.ok(s.out and s.out.id == 1, "out")
		t.ok(not e.over, "the other one dreams on")
	end)
	t.test("a friend on the way down: the dream waits, and there is time to be pulled out", function()
		local d = new(90)
		d.t = 20
		only(d, 3, 0)
		d.people[1].safe = 0
		d.coming = 1
		local seen = run(d, 5)
		t.ok(seen.caught and not seen.out, "still in its arms after 5 s")
		d.coming = 0
		d:add(2, 6, 0)
		t.eq(d:use(2), "pull", "pulled out")
		d:remove(1)
		d:remove(2)
		d.coming = 1
		t.ok(not run(d, 1).over, "waits")
		d.coming = 0
		t.ok(run(d, 1).over, "then it is over")
	end)
	t.test("two carry a great thing together, faster, and both bring it home", function()
		local d = new(30, { ids = { 1, 2 } })
		d.tuckers = {}
		local a = d:lay("door", 0, 0)
		d.things = { a }
		d:use(1)
		local slow = d:fastest(d.people[1])
		t.eq(d:use(2), "take", "the second one")
		t.ok(d:fastest(d.people[1]) > slow + 3, "faster")
		run(d, 31, function()
			d:move(1, 0, 0, false, 1 / 20)
			d:move(2, 3, 0, false, 1 / 20)
		end)
		t.eq(d:results()[1].kind, "door", "one")
		t.eq(d:results()[2].kind, "door", "two")
		-- a small thing is for one
		local e = new(30, { ids = { 1, 2 } })
		local b = e:lay("sock", 0, 0)
		e.things = { b }
		e:use(1)
		t.eq(e:use(2), nil, "not shared")
	end)
	t.test("a friend leaves in the middle: the other one keeps the thing, and she lets go of nobody", function()
		local d = new(90, { ids = { 1, 2 } })
		local a = d:lay("door", 0, 0)
		d.things = { a }
		only(d, 500, 500)
		d:use(1)
		d:use(2)
		d:remove(1)
		t.eq(#a.by, 1, "one carries on")
		t.eq(d.people[2].hold, a, "the door")
		d.t = 20
		local k = only(d, 3, 0)
		d.people[2].safe = 0
		local seen = run(d, 0.2)
		t.ok(seen.caught, "caught")
		d:remove(2)
		t.eq(k.who, nil, "empty arms")
		t.ok(run(d, 0.2).over, "nobody dreams any more")
	end)
	t.test("a night light lies there while one of them lives at home, and there is one more of them", function()
		local d = new(90, { guests = 1 })
		t.eq(#d.tuckers, Config.Tuckers[1] + 1, "one more")
		local found = false
		for _, x in d.things do
			found = found or x.id == Things.LIGHT
		end
		t.ok(found, "light")
	end)
	t.test("the odds on the wall are the odds in the dream", function()
		local rng = deps.Rng.new(3)
		local seen, n = {}, 20000
		for _ = 1, n do
			for _, list in
				Things.rares(function()
					return rng:next()
				end, 6)
			do
				for _, x in list do
					seen[x.id] = (seen[x.id] or 0) + 1
				end
			end
		end
		local kinds = 0
		for _, x in Things.list do
			if x.rare then
				kinds += 1
				t.near(seen[x.id] / n, 1 / x.rare, 0.01, x.id)
			end
		end
		t.eq(kinds, 3, "three rare things")
		t.ok(#Things.list >= 12, "at least twelve things")
	end)
	t.test("the land: gentle enough to walk, no holes, pillows keep you out", function()
		for seed = 1, 12 do
			local land = Land.new(seed, deps.Rng)
			local steep = 0
			for i = 1, 400 do
				local a, r = i * 2.4, math.sqrt(i / 400) * 140
				local x, z = math.cos(a) * r, math.sin(a) * r
				local _, ny = Land.normal(land, x, z, 170)
				steep = math.max(steep, math.deg(math.acos(ny)))
				t.ok(math.abs(Land.height(land, x, z, 170)) < 34, "height")
			end
			t.ok(steep < 56, "steepest: " .. steep)
			t.ok(#land.pillows >= 8, "pillows")
			local p = land.pillows[1]
			local x, z = Land.pushed(land, p.x + 1, p.z, 2)
			t.ok(math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) >= p.r + 1.9, "out of the pillow")
		end
	end)
end
