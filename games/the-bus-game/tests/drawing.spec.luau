-- Kids want to draw: when one may ask, what is on the picture, what a bump does to it, where it goes in the end
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Draw = require("../src/client/Cosy/Draw")
local Follow = require("../src/shared/Sim/Follow")
local Keepsakes = require("../src/shared/Sim/Keepsakes")
local Picture = require("../src/shared/Sim/Picture")
local Plan = require("../src/shared/Sim/Plan")
local Rng = require("../src/shared/Sim/Rng")
local Town = require("../src/shared/Town")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan

local KIDS = {}
for kid in Town.KIDS do
	table.insert(KIDS, kid)
end
table.sort(KIDS)
local AISLE = vector.create(0, 0, -9)
-- a long empty road, 70 s after the gate, with real kids on the first two benches
local function ride(o)
	o = o or {}
	local plan, secret = Plan.make({ seed = o.seed or 3, trip = o.trip or 4, players = 2, parts = {} })
	local on = table.clone(require("../src/shared/Config").PART_B)
	-- only what is looked at here
	for _, id in { "lull", "petrol", "boss", "tyre", "leaver", "thief", "calls", "air", "twists" } do
		on[id] = false
	end
	local trip = Trip.new(plan, secret, {
		{ user = 1, animal = "goose", stripe = 1, at = AISLE },
		{ user = 2, animal = "toad", stripe = 2, at = AISLE },
	}, { bus = BusPlan, now = 0, seed = 5, on = on, keep = { due = false, have = {} } })
	local events = {}
	local function pass(seconds, till)
		for _ = 1, math.ceil(seconds / 0.1) do
			trip.wantAt, trip.emptyChoreAt = math.huge, math.huge
			for _, m in trip.members do
				m.courage = 100
			end
			trip.lead = o.lead or 80
			for _, e in trip:step(0.1) do
				table.insert(events, e)
				if till and e[1] == "draw" and till(e[2]) then
					return e[2]
				end
			end
		end
		return nil
	end
	trip:place(1, BusPlan.DRIVER.Position)
	trip:act(1, "wheel", true)
	pass(3)
	assert(trip.phase == "road", trip.phase)
	trip.leg, trip.dist = 2, 0
	local l = trip.plan.legs[2]
	l.seconds, l.trouble, l.danger, l.wave, l.change, l.turn, l.bumps = 900, nil, nil, nil, nil, nil, {}
	l.stop = { kind = "school", place = "plc_01", seed = 1, level = "dry", seconds = 30, waiting = {} }
	trip.troubleDone, trip.dangerDone = true, true
	trip.riders = {}
	for i, kid in o.kids or { "kid_09", "kid_12", "kid_42", "kid_33" } do
		local k = Town.KIDS[kid]
		trip.riders[900 + i] = {
			rider = { id = 900 + i, kid = kid, kind = k.kind, look = 1, home = k.home },
			seat = i,
			mood = 0.6,
			since = 0,
			busy = 0,
		}
	end
	if o.fakes then
		for id, r in trip.riders do
			r.alien = trip.aliens[1]
			trip.aliens[1].id, trip.aliens[1].mode = id, "kid"
			trip.aliens[1].mischief, trip.aliens[1].at = math.huge, BusPlan.SEATS[r.seat].at.Position
		end
	end
	trip.sketch.began = trip.t - (o.since or 100)
	trip.sketch.most = if o.most == 0 then trip.sketch.most else o.most or 1
	return trip, pass, events
end
local function step(name)
	return function(d)
		return d.step == name
	end
end
local function seat(trip, id)
	return BusPlan.stand(BusPlan.SEATS[trip.riders[id].seat].at.Position)
end
-- somebody brings the case to whoever asks
local function give(trip, pass)
	local d = pass(30, step("asks"))
	assert(d, "nobody asked")
	trip:place(2, BusPlan.stand(BusPlan.CASE.Position))
	trip:act(2, "use", "case")
	assert(trip.members[2].item == "case", "no case")
	trip:place(2, seat(trip, d.id))
	trip:act(2, "use", "draw:" .. d.id)
	local p = trip.sketch.pages[1]
	assert(p.step == "draws" and trip.members[2].item == nil, p.step)
	p.had = true -- no small wish, unless a test asks for one
	return p, trip.riders[d.id]
end
local function pixels(kid, art, look, upto)
	local k = Town.KIDS[kid]
	local at = Draw.make({
		kid = kid,
		home = k.home,
		kind = k.kind,
		look = look,
		art = art,
		colour = Picture.colorOf(art.color),
		of = Picture.steps(look),
		upto = upto,
	}, 75, 60)
	local list = {}
	for y = 0, 59 do
		for x = 0, 74 do
			local r, g, b = at(x, y)
			table.insert(list, r + g * 3 + b * 7)
		end
	end
	return list
end
local function differ(a, b)
	local n = 0
	for i = 1, #a do
		n += if math.abs(a[i] - b[i]) > 0.02 then 1 else 0
	end
	return n
end

return function(t)
	-- ------------------------------------------------------------ whole trips with simulated crews
	t.test("at most two kids a trip draw, never on trip 1, in the first minute or while a danger runs", function()
		local asked, drawn, hung = 0, 0, 0
		for _, case in { { 1, 1, 3 }, { 2, 2, 4 }, { 2, 11, 3 }, { 3, 6, 3 } } do
			for seed = 1, 2 do
				local trip, kids, since = nil, {}, nil
				Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					styles = table.create(case[1], "careful"),
					seed = seed * 7,
					from = if case[2] > 1 then case[2] else nil,
					new = case[2] == 1,
					trips = case[3],
					hear = function(e, run)
						if run.trip ~= trip then
							trip, kids, since = run.trip, {}, nil
						end
						if e[1] == "phase" and e[2].phase == "road" then
							since = since or trip.t
						end
						if e[1] ~= "draw" then
							return
						end
						local d = e[2]
						if d.step == "asks" then
							asked += 1
							t.ok(trip.plan.trip > 1, "trip 1")
							t.ok(trip.t - since >= 60, "after " .. trip.t - since)
							t.ok(not trip.danger or trip.danger.kind, "while there is a danger")
							t.ok(not trip.waving and trip.phase ~= "caught", "in the storm")
							kids[d.id] = true
						elseif d.step == "starts" then
							drawn += 1
						elseif d.step == "hung" then
							hung += 1
						end
						local n = 0
						for _ in kids do
							n += 1
						end
						t.ok(n <= 2, n .. " kids")
					end,
				})
			end
		end
		t.ok(asked >= 15 and drawn >= 10 and hung >= 5, `asked {asked}, drawn {drawn}, hung {hung}`)
	end)
	t.test("the third one never asks, however long the road and however many would like to", function()
		local two = 0
		for seed = 1, 6 do
			local kids = { "kid_09", "kid_12", "kid_42", "kid_33", "kid_10", "kid_13", "kid_43", "kid_34" }
			local _, pass, events = ride({ seed = seed, most = 0, kids = kids })
			pass(500)
			local n = 0
			for _, e in events do
				n += if e[1] == "draw" and e[2].step == "asks" then 1 else 0
			end
			t.ok(n <= 2, n .. " ask")
			two += if n == 2 then 1 else 0
		end
		t.ok(two > 0, "sometimes there are two")
	end)
	t.test("with a kid ready to ask, a danger keeps it quiet and puts a request away", function()
		local trip, pass = ride()
		trip.danger = { id = "tapper", since = trip.t, step = "sign", slow = 0, n = 3 }
		trip.tune = setmetatable({ SIGN = 1e9 }, { __index = Tune })
		t.eq(pass(20, step("asks")), nil, "asks in a danger")
		trip.danger = nil
		local d = pass(12, step("asks"))
		t.ok(d, "afterwards it asks")
		trip.danger = { id = "tapper", since = trip.t, step = "sign", slow = 0, n = 3 }
		t.ok(pass(1, step("waits")), "the request is put away")
		trip:place(2, BusPlan.stand(BusPlan.CASE.Position))
		trip:act(2, "use", "case")
		trip:place(2, seat(trip, d.id))
		trip:act(2, "use", "draw:" .. d.id)
		t.eq(trip.sketch.pages[1].step, "asks", "nothing begins now")
	end)
	t.test("a trip in which nobody touches the case is the trip it was before", function()
		local ON = require("../src/shared/Config").PART_B
		local off = table.clone(ON)
		off.draw = false
		local asked = 0
		for _, case in { { "careful", "careful", 2 }, { "careless", "careful", 6 }, { "careful", nil, 3 } } do
			local out = {}
			for i, on in { off, ON } do
				local styles = { case[1] }
				if case[2] then
					styles[2] = case[2]
				end
				out[i] = Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					styles = styles,
					seed = 21,
					from = case[3],
					trips = 3,
					plain = true,
					on = on,
					hear = function(e)
						asked += if e[1] == "draw" and e[2].step == "asks" then 1 else 0
					end,
				})
			end
			for _, k in { "trips", "kids", "at", "coins", "boxed", "wants", "gave", "curls", "caught", "over" } do
				t.eq(out[2][k], out[1][k], k)
			end
		end
		t.ok(asked >= 4, "kids did ask: " .. asked)
	end)

	-- ------------------------------------------------------------ one picture
	t.test("it grows in 5 to 8 steps, nothing frightens the kid meanwhile, and then it can be hung up", function()
		local trip, pass, events = ride()
		local p, r = give(trip, pass)
		-- somebody taps on a window and nobody does anything: two kids are frightened, never this one
		pass(4)
		for _ = 1, 3 do
			trip:test("danger", "tapper")
			local scared = 0
			pass(Tune.SIGN + Tune.TAPPER + 2)
			for _, o in trip.riders do
				scared += if o.want == "scared" then 1 else 0
				o.want = nil
			end
			t.ok(scared >= 2, "the others are: " .. scared)
			t.ok(r.want == nil, "the kid that draws is not")
			if p.step ~= "draws" then
				break
			end
		end
		for _, e in events do
			t.ok(e[1] ~= "want" or e[2].id ~= p.id or not e[2].want, "it never was")
		end
		t.ok(p.step == "shows" or pass(60, step("shows")), "finished")
		local lines = 0
		for _, e in events do
			lines += if e[1] == "draw" and e[2].step == "line" then 1 else 0
		end
		t.ok(lines >= 5 and lines <= 8, lines .. " steps")
		t.ok(r.mood > 0.6 and r.picture, "it is glad")
		trip:act(2, "use", "draw:" .. p.id)
		t.eq(trip.members[2].item, "picture")
		local place = Keepsakes.walls(trip.keepHave)[2]
		trip:place(2, BusPlan.stand(BusPlan.KEEPS[place].at.Position))
		trip:act(2, "use", "hang:" .. place)
		local d = pass(0.2, step("hung"))
		t.ok(d and d.place == place, "it hangs")
		local k = Keepsakes.unpack(trip.keepHave[1])
		t.ok(k and k.place == place and k.kid == p.rider.kid and k.art == Picture.pack(p.art), "and is kept")
		t.eq(#trip.sketch.pages, 0)
	end)
	t.test("nobody takes it: the kid gives it to its family, and nothing else", function()
		local trip, pass, events = ride()
		local p, r = give(trip, pass)
		pass(60, step("shows"))
		trip.keepDue, trip.keepSure = true, p.id
		trip.goHome(trip, r, r.rider.home)
		pass(0.2)
		local bye
		for _, e in events do
			bye = if e[1] == "bye" and e[2].id == p.id then e[2] else bye
		end
		t.ok(bye and bye.picture and bye.picture.art == Picture.pack(p.art), "the picture goes home")
		t.eq(bye.gift, nil, "one thing in its paws is enough")
	end)
	t.test("a picture is never lost: let go of, given away late, or still in the paws at the end", function()
		local trip, pass = ride()
		local p, r = give(trip, pass)
		pass(60, step("shows"))
		trip:act(2, "use", "draw:" .. p.id)
		trip:act(2, "use", "letgo")
		t.ok(p.step == "shows" and r.picture, "back to the kid")
		trip:act(2, "use", "draw:" .. p.id)
		trip.riders[p.id] = nil -- it has got off meanwhile
		trip:act(2, "use", "letgo")
		t.eq(#trip.keepHave, 1, "on the wall")
	end)
	t.test("ignored, it stops asking, and that costs nothing", function()
		local trip, pass = ride()
		local d = pass(30, step("asks"))
		local r = trip.riders[d.id]
		local mood, gave = r.mood, trip.stats.gave
		t.ok(pass(60, step("bored")))
		t.ok(r.mood == mood and trip.stats.gave == gave and r.bored == true and trip.sad == 0)
	end)

	-- ------------------------------------------------------------ the road is in it
	t.test("a bump leaves a jerk in the line under way, and it stays in the word that is saved", function()
		local trip, pass = ride()
		local p = give(trip, pass)
		pass(20, function(d)
			return d.step == "line" and p.n == 2
		end)
		local l = trip.plan.legs[2]
		l.bumps = { { at = (trip.dist + 20) / trip:length(), x = trip.x } }
		trip.bumpNext = 1
		t.ok(pass(3, step("jerk")), "it feels the bump")
		t.eq(#p.art.jerks, 1)
		local j = p.art.jerks[1]
		t.ok(j.step == 2 and j.hard == 2 and p.n == 3, "in the line it was drawing")
		pass(60, step("shows"))
		local read = Picture.read(Picture.pack(p.art))
		t.ok(#read.jerks == 1 and read.jerks[1].way == j.way, "for good")
	end)
	t.test("every hand shows the jerk: the paper is another one with it than without it", function()
		for n, kid in KIDS do
			local topics = { "bus", "you", "friend", "house", "storm", "tree", "believed", "whale" }
			local topic = topics[n % #topics + 1]
			local art = if topic == "house"
				then Picture.house(Town.KIDS[kid].home)
				else { topic = topic, animals = { "bear", "goat" }, weather = "rain", kind = "fox", jerks = {} }
			local look = n % 9 + 1
			local before = pixels(kid, art, look)
			for s = 0, Picture.steps(look) - 1 do
				local with = table.clone(art)
				with.jerks = { { step = s, way = n % 8, hard = 2, made = 0 } }
				local d = differ(before, pixels(kid, with, look))
				t.ok(d > 12, `{kid} {topic} step {s}: {d} pixels`)
			end
		end
	end)
	t.test("each step adds something and takes nothing back, from white paper to the whole picture", function()
		for _, kid in { "kid_09", "kid_12", "kid_30", "kid_33", "kid_42" } do
			local art = { topic = "bus", animals = { "toad" }, weather = "boat", jerks = {} }
			local last = pixels(kid, art, 5, 0)
			for n = 1, Picture.steps(5) do
				local now = pixels(kid, art, 5, n)
				t.ok(differ(last, now) > 5, kid .. " step " .. n)
				last = now
			end
			t.eq(differ(last, pixels(kid, art, 5)), 0, "the last step is all of it")
		end
	end)

	-- ------------------------------------------------------------ whose house
	t.test("an honest kid never draws a wrong house", function()
		local houses = 0
		for seed = 1, 400 do
			local kid = KIDS[seed % #KIDS + 1]
			local home = if seed % 5 == 0 then "fam_02" else Town.KIDS[kid].home -- some stay with friends
			local trip = {
				sketch = { rng = Rng.new(seed), pages = {}, storm = seed % 2 == 0 },
				bus = BusPlan,
				riders = {},
				members = { { animal = "bear" } },
				order = { 1 },
				driver = 1,
				lead = seed % 90,
				leg = 1,
				plan = { legs = { 1, 2 } },
				stats = { boxed = 0 },
				mode = "wheels",
			}
			local page = {}
			local r = { rider = { id = 1, kid = kid, home = home }, seat = 1 }
			trip.riders[1] = r
			Trip.PIECES.draw.choose(trip, page, r)
			local saved = Picture.read(Picture.pack(page.art))
			t.ok(saved, "it can be saved")
			t.ok(Picture.fits(saved, home), kid .. " drew a wrong house")
			t.ok(not saved.neat, "like a kid")
			houses += if saved.topic == "house" then 1 else 0
		end
		t.ok(houses > 40, houses .. " houses")
	end)
	t.test("a fake draws only from trip 11 on, and always a house that is not the one of its cap", function()
		local early, pass = ride({ fakes = true, trip = 8, kids = { "kid_09" } })
		t.eq(pass(30, step("asks")), nil, "trip 8")
		t.eq(#early.sketch.pages, 0)
		local trip, pass2 = ride({ fakes = true, trip = 12, kids = { "kid_09" } })
		local p, r = give(trip, pass2)
		t.eq(p.art.topic, "house")
		t.ok(not Picture.fits(p.art, r.rider.home), "a wrong house")
		for id in Town.HOMES do
			for seed = 1, 20 do
				local art = Picture.read(Picture.pack(Picture.wrong(id, Rng.new(seed))))
				t.ok(art.neat and not Picture.fits(art, id), id)
			end
		end
	end)
	t.test(
		"the numbers of feat/bus-card-check: as soon as a home has one it is on the house, and a fake may get it wrong",
		function()
			local was = {}
			for id, h in Town.HOMES do
				was[id] = h.number
				h.number = (tonumber(string.sub(id, 5)) or 0) * 6 + 3
			end
			local ok, why = pcall(function()
				local numbers, colors = 0, 0
				for seed = 1, 60 do
					local art = Picture.wrong("fam_07", Rng.new(seed))
					t.ok(not Picture.fits(art, "fam_07"))
					numbers += if art.number ~= "fam_07" then 1 else 0
					colors += if art.color ~= "fam_07" then 1 else 0
					t.ok((art.number ~= "fam_07") ~= (art.color ~= "fam_07"), "one mistake, not two")
				end
				t.ok(numbers > 10 and colors > 10, numbers .. " " .. colors)
				t.eq(Picture.numberOf("fam_07"), 45)
				t.ok(Picture.fits(Picture.house("fam_07"), "fam_07"))
			end)
			for id, h in Town.HOMES do
				h.number = was[id]
			end
			t.ok(ok, why)
		end
	)

	-- ------------------------------------------------------------ small wishes
	t.test("each small wish can be granted, and without anybody the kid finds another way", function()
		for _, what in { "color", "sharp", "light", "pose" } do
			for _, helped in { true, false } do
				local trip, pass = ride()
				local p = give(trip, pass)
				trip:place(2, vector.create(0, 0, 17))
				pass(20, function(d)
					return d.step == "line" and p.n == 1
				end)
				p.need, p.needLeft = what, Tune.DRAW_NEED
				if what == "color" then
					trip.sketch.gap, trip.sketch.pencil = 4, { at = vector.create(2.6, 0, 4) }
				end
				if helped then
					if what == "color" then
						trip:place(2, vector.create(2, 0, 4))
						trip:act(2, "use", "pencil")
						t.eq(trip.members[2].item, "pencil")
					end
					trip:place(2, seat(trip, p.id))
					trip:act(2, "use", if what == "color" then "draw:" .. p.id else "reading:" .. p.id)
					if what == "sharp" then
						trip:act(2, "hold", "sharpen:" .. p.id, true)
					end
				end
				local d = pass(25, function(e)
					return e.step == "solved" or e.step == "goes"
				end) or { step = if p.need then "never" else "solved" }
				t.eq(d.step, if helped then "solved" else "goes", what)
				t.eq(p.art.lacks, if what == "color" and not helped then true else nil, what)
				if what == "pose" and helped then
					t.eq(p.art.animals[1], "toad", "it draws whoever stood still")
				end
				t.ok(pass(60, step("shows")), what .. ": finished all the same")
			end
		end
	end)
	t.test("whoever walks about is not drawn", function()
		local trip, pass = ride()
		local p = give(trip, pass)
		p.need, p.needLeft = "pose", 8
		for i = 1, 70 do
			trip:place(2, seat(trip, p.id) + vector.create(0, 0, if i % 20 < 10 then 0 else 1.5))
			pass(0.1)
		end
		t.eq(p.need, "pose")
	end)
	t.test("the one beside it may join in: a second page out of the same case", function()
		local trip, pass = ride({ kids = { "kid_09", "kid_12" }, most = 2 })
		trip.tune = setmetatable({ DRAW_JOIN = 1 }, { __index = Tune })
		local p = give(trip, pass)
		p.had = false
		p.art = { topic = "bus", animals = {}, jerks = {} }
		local d = pass(30, step("asks"))
		t.ok(d and d.id ~= p.id, "the other one asks")
		trip:act(2, "use", "draw:" .. d.id)
		t.eq(trip.sketch.pages[2].step, "draws", "without fetching anything")
		pass(70)
		t.ok(trip.sketch.pages[1].step == "shows" and trip.sketch.pages[2].step == "shows", "both finish")
		t.ok(trip.sketch.pages[1].art.topic ~= trip.sketch.pages[2].art.topic, "two different pictures")
		t.eq(trip.sketch.asked, 2)
	end)

	-- ------------------------------------------------------------ what is saved and told
	t.test("a picture goes through the save and comes back, nonsense does not", function()
		for topic in Picture.TOPICS do
			local art = if topic == "house"
				then Picture.house("fam_12")
				else {
					topic = topic,
					weather = "dive",
					animals = { "goat", "badger" },
					kind = "seahorse",
					jerks = {},
				}
			for i = 1, 3 do
				table.insert(art.jerks, { step = 6, way = 7, hard = 2, made = 4 })
			end
			local raw =
				Keepsakes.pack({ place = 6, what = "drawing", kid = "kid_12", look = 9, art = Picture.pack(art) })
			t.ok(#raw <= 40, #raw .. " letters")
			local k = Keepsakes.unpack(raw)
			t.ok(k and k.art == Picture.pack(art), raw)
		end
		for _, bad in { "", "q00000", "b0000", "b000009", "b00000111", "b000009111", "h99990", string.rep("b", 60) } do
			t.eq(Picture.read(bad), nil, bad)
			local k = Keepsakes.unpack("1:drawing:kid_12:3:" .. bad)
			t.ok(not k or k.art == nil, bad)
		end
		t.eq(Keepsakes.unpack("7:sticker:kid_12:3").art, nil, "the old words still work")
		t.eq(#Keepsakes.read({ "1:drawing:kid_12:3:b120002410", "1:drawing:kid_09:3" }), 1, "one for each place")
	end)
	t.test("a screen that hears only the news knows the same as one that comes in late", function()
		local trip, pass, events = ride()
		give(trip, pass)
		pass(60, step("shows"))
		local state = { riders = {}, crew = {} }
		for _, e in events do
			if e[1] == "draw" then
				Follow.replay(state, "draw", e[2])
			end
		end
		local whole = trip:state().draw
		t.eq(state.draw.pages[1].step, "shows")
		t.eq(state.draw.pages[1].art, whole.pages[1].art)
		t.eq(state.draw.case.at, whole.case.at)
	end)
	t.test("the shelf hangs on free wood: clear of the blankets, the aisle, the switch and the wheel", function()
		local at, b = BusPlan.CASE.Position, BusPlan.BLANKETS.Position
		t.ok(at.X - 0.75 >= b.X + 2.1, "the blankets")
		t.ok(at.X + 0.75 < -2.4, "the post with the switch, and the way to the wheel behind it")
		t.ok(vector.magnitude(at - BusPlan.LIGHT_SWITCH.Position) > 3)
		t.ok(at.Z - 1.06 / 2 >= BusPlan.BOARD - 0.05 and at.Z < -13.4, "on the wood, not in it")
		local stand = BusPlan.stand(at)
		t.ok(math.abs(stand.X) <= 3.9 and vector.magnitude((stand - at) * vector.create(1, 0, 1)) < 5, "in reach")
	end)
	t.test("the case is at its place, with somebody, or on a bench, and always finds its way back", function()
		local trip, pass = ride()
		trip:place(2, BusPlan.stand(BusPlan.CASE.Position))
		trip:act(2, "use", "case")
		t.eq(trip.sketch.case.at, "hand")
		trip:act(1, "wheel", false)
		trip:place(1, BusPlan.stand(BusPlan.CASE.Position))
		trip:act(1, "use", "case")
		t.eq(trip.members[1].item, nil, "there is only one")
		trip:leave(2)
		t.eq(trip.sketch.case.at, "home", "somebody left with it")
	end)
end
