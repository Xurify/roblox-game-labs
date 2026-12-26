-- What makes the bus a place to stay in: the quiet stretch, the tune, the things kids leave behind, the goodbye
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Draw = require("../src/client/Cosy/Draw")
local Hum = require("../src/shared/Sim/Hum")
local Keepsakes = require("../src/shared/Sim/Keepsakes")
local Picture = require("../src/shared/Sim/Picture")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Rng = require("../src/shared/Sim/Rng")
local Run = require("../src/shared/Sim/Run")
local Town = require("../src/shared/Town")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan

local AISLE = vector.create(0, 0, -2.5)
local function new(users, n, seed)
	local plan, secret = Plan.make({ seed = seed or 3, trip = n or 2, players = #users, parts = {} })
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = AISLE })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
	local function pass(seconds, each)
		local list = {}
		for _ = 1, math.ceil(seconds / 0.1) do
			if trip.nobodyAsks then
				trip.wantAt, trip.emptyChoreAt = math.huge, math.huge
			end
			if each then
				each(trip)
			end
			for _, e in trip:step(0.1) do
				table.insert(list, e)
			end
		end
		return list
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	assert(trip.phase == "road", trip.phase)
	return trip, pass
end
local function heard(list, topic, ok)
	for _, e in list do
		if e[1] == topic and (not ok or ok(e[2])) then
			return e[2]
		end
	end
	return nil
end
-- four real kids on a long road on which nothing is planned
local function ride(users, fake)
	local trip, pass = new(users or { 1, 2 })
	trip.leg, trip.dist = 2, 0
	local l = trip.plan.legs[2]
	l.seconds, l.trouble, l.danger, l.wave, l.change, l.bumps = 400, nil, nil, nil, nil, {}
	trip.troubleDone, trip.dangerDone, trip.nail = true, true, nil
	for i, kid in { "kid_09", "kid_12", "kid_42", "kid_33" } do
		local k = Town.KIDS[kid]
		trip.riders[900 + i] = {
			rider = { id = 900 + i, kid = kid, kind = k.kind, look = 1, home = k.home },
			seat = i,
			mood = 0.8,
			since = 0,
			busy = 0,
		}
	end
	if fake then
		trip.riders[904].alien = trip.aliens[1]
	end
	trip.chores, trip.mess, trip.lullDone = 0, {}, true
	for _, w in trip.windows do
		w.open = false
	end
	trip.wantAt = math.huge
	return trip, pass
end

return function(t)
	-- ------------------------------------------------------------ the quiet stretch
	local BEGINS = {
		want = function(d)
			return d.want ~= nil and d.want ~= "asleep"
		end,
		trouble = function(d)
			return d.on
		end,
		danger = function(d)
			return d.step == "sign" or d.step == "here"
		end,
		wave = function(d)
			return d.on
		end,
		leak = function(d)
			return d.open
		end,
		window = function(d)
			return d.open and not d.by
		end,
		mode = function(d)
			return d.pull == "now"
		end,
		station = function(d)
			return d.step == "sign"
		end,
		call = function(d)
			return not d.less
		end,
		bold = function(d)
			return not d.off
		end,
		fiddle = function(d)
			return d.step == "go"
		end,
		rover = function(d)
			return d.step == "go"
		end,
		roll = true,
		draw = function(d)
			return d.step == "asks"
		end,
		story = function(d)
			return d.step == "on"
		end,
		frozen = true,
		mess = true,
		mischief = true,
		bump = true,
		take = true,
		packs = function(d)
			return d.on
		end,
		broken = function(d)
			return d.on
		end,
		boss = function(d)
			return d.step == "warn" or d.step == "on"
		end,
		say = function(d)
			-- somebody found a fake just now: that is their doing
			return d.by == "radio" and not string.find(d.line, "^rad_kid")
		end,
	}
	t.test("nothing begins in the quiet stretch, and it comes in nearly every trip of a careful crew", function()
		local trips, had, quiet, long, legs = 0, 0, 0, 0, {}
		for _, case in { { 1, 1, 5 }, { 2, 1, 5 }, { 2, 6, 5 }, { 3, 11, 3 }, { 2, 16, 3 }, { 1, 21, 2 } } do
			for seed = 1, 3 do
				local on = false
				Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					styles = table.create(case[1], "careful"),
					trips = case[3],
					seed = seed * 41 + case[2],
					from = case[2],
					new = case[2] == 1,
					hear = function(e, run)
						local d = e[2]
						if e[1] == "phase" and d.phase == "road" and d.leg == #run.trip.plan.legs then
							-- the storm can end a trip before its quiet stretch: only whoever got to the last road counts
							trips += 1
							had += if run.trip.stats.lulls > 0 then 1 else 0
						elseif e[1] == "lull" and d.step == "on" then
							on = true
							quiet += 1
							legs[d.seconds // 1 .. ":" .. run.trip.leg] = true
						elseif e[1] == "lull" and d.step == "off" then
							on = false
							long += run.trip.stats.lullTime
						elseif on and BEGINS[e[1]] then
							local f = BEGINS[e[1]]
							t.ok(
								f ~= true and not f(d),
								string.format(
									"%s %s in the quiet of trip %d",
									e[1],
									tostring(d.what or d.want or d.id or d.line or d.step),
									run.trip.plan.trip
								)
							)
						end
					end,
				})
			end
		end
		t.ok(trips >= 40, "trips played: " .. trips)
		t.ok(had / trips >= 0.85, string.format("%d of %d trips had one", had, trips))
		t.ok(long / quiet >= 14 and long / quiet <= Tune.LULL + 0.5, "seconds: " .. long / quiet)
		local n = 0
		for _ in legs do
			n += 1
		end
		t.ok(n >= 6, "not always the same moment: " .. n)
	end)
	t.test("it waits for what is open, and ends when somebody opens something", function()
		local trip, pass = ride()
		trip.lullDone, trip.lullLeg, trip.lullAt = false, 2, { from = 0, last = 15000, to = 18000 }
		trip.riders[902].want = "cold"
		trip.riders[902].since = trip.t
		pass(5)
		t.eq(trip.lull, nil, "a kid is cold")
		trip.riders[902].want = nil
		pass(0.3)
		t.ok(trip.lull and trip.hushed, "now it begins")
		trip:act(2, "use", "window:3")
		trip.windows[3].open = true
		pass(0.3)
		t.eq(trip.lull, nil, "an open window ends it")
		t.eq(trip.hushed, false)
	end)
	t.test("held back in the quiet, wishes, mischief and leaks go on afterwards", function()
		local trip, pass = ride()
		trip.wantAt = 0
		trip:test("lull")
		t.ok(trip.hushed)
		t.eq(heard(pass(Tune.LULL - 1), "want"), nil, "no wish")
		t.ok(heard(pass(30), "want", BEGINS.want), "but after it there is one")
	end)
	t.test("nor does the phone ring in it", function()
		local trip, pass = ride()
		trip.nobodyAsks = true
		trip:test("lull")
		trip.upset, trip.upsetAt = { { what = "cold", home = trip.riders[901].rider.home } }, trip.t
		t.eq(heard(pass(Tune.LULL - 1), "call"), nil, "no call")
		t.ok(heard(pass(5), "call"), "it rings afterwards")
	end)
	t.test("a trip never gets longer by it, and every trip has a road for it", function()
		local moved = 0
		for seed = 1, 40 do
			for _, n in { 1, 2, 4, 8, 12 } do
				local plan, secret
				if n == 1 then
					plan, secret = Plain.Sample.plan()
				else
					plan, secret = Plan.make({ seed = seed, trip = n, players = 2, parts = {} })
				end
				local before = 0
				for _, l in plan.legs do
					before += l.seconds
				end
				local trip = Trip.new(
					plan,
					secret,
					{ { user = 1, animal = "bear", stripe = 1, at = AISLE } },
					{ bus = BusPlan, now = 0, seed = seed }
				)
				local after = 0
				for _, l in trip.plan.legs do
					after += l.seconds
				end
				t.near(after, before, 1e-6, "seconds of road")
				t.ok(#trip.lullFits > 0, string.format("trip %d of seed %d has a road for it", n, seed))
				t.ok(trip.lullLeg ~= nil)
				if trip.plan.legs[trip.lullLeg].trouble then
					moved += 1
				end
			end
		end
		t.ok(moved > 10, "often it comes before a tree or the mud: " .. moved)
	end)
	t.test("a foggy window is wiped by whoever likes, once, and nobody is paid", function()
		local trip, pass = ride()
		trip:test("lull")
		t.eq(#trip.lull.panes, Tune.LULL_PANES)
		local n = trip.lull.panes[1]
		local coins, lead = trip.coins, nil
		trip:place(2, BusPlan.stand(BusPlan.WINDOWS[n].at.Position))
		trip:act(2, "hold", "pane:" .. n, true)
		local list = pass(Tune.LULL_WIPE + 0.3)
		t.eq((heard(list, "pane") or {}).n, n)
		t.eq(#trip.lull.panes, Tune.LULL_PANES - 1)
		t.eq(trip.coins, coins)
		t.eq(heard(list, "lead"), lead)
		trip:act(2, "hold", "pane:" .. n, true)
		t.eq(heard(pass(2), "pane"), nil, "it is clear already")
	end)

	-- ------------------------------------------------------------ the tune
	local function humming(users, fake)
		local trip, pass = ride(users, fake)
		trip.humAt, trip.saidAt, trip.nobodyAsks = 0, nil, true
		local list = pass(Tune.HUM_AFTER + 1)
		return trip, pass, heard(list, "hum")
	end
	t.test("when all are content they hum, one after the other, at most half a minute, then a long pause", function()
		local trip, pass, d = humming()
		t.ok(d and d.on, "they hum")
		t.eq(#d.who, 4)
		t.eq(d.who[1].beat, 0)
		t.ok(d.who[4].beat >= Hum.ENTER, "the last one comes in later")
		local moods = trip.riders[901].mood
		local since, stopped = trip.t, nil
		for _ = 1, 400 do
			for _, e in pass(0.1) do
				if e[1] == "hum" and not e[2].on then
					stopped = trip.t
				elseif e[1] == "hum" then
					t.ok(false, "again after " .. trip.t - stopped)
				end
			end
		end
		t.ok(stopped and stopped - since <= 30, "it ends")
		t.eq(trip.riders[901].mood, moods, "nobody gets happier by it")
		t.ok(heard(pass(Tune.HUM_PAUSE * 1.3), "hum"), "later once more")
	end)
	t.test("no variation is longer than half a minute, and every note is one a small voice can hum", function()
		for i = 1, #Hum.TUNES do
			local notes, long = Hum.notes(i)
			t.ok(long > 8 and long <= 30, i .. " lasts " .. long)
			for _, n in notes do
				t.ok(n.half >= 0 and n.half <= 12)
			end
		end
	end)
	t.test("the tune stops for a wish, a danger, the radio, the song and at the stop", function()
		for name, f in
			{
				wish = function(trip)
					trip:test("want", "cold")
				end,
				danger = function(trip)
					trip:test("danger", "fire")
				end,
				song = function(trip)
					trip:act(2, "hold", "sing", true)
				end,
				radio = function(trip)
					trip.fuel, trip.fuelTold, trip.plan.trip = 24, 26, 9
				end,
				caught = function(trip)
					trip.lead = 0.01
					trip.members[1].slow = true
				end,
			}
		do
			local trip, pass, d = humming()
			t.ok(d and d.on, name .. ": they hum first")
			f(trip)
			local off = heard(pass(1), "hum")
			t.ok(off and off.on == false, name .. " ends it")
			t.eq(trip.hum, nil)
		end
	end)
	t.test("a fake is late or beside the note, a real kid never is", function()
		local fakes = 0
		for _ = 1, 6 do
			local trip, _, d = humming({ 1, 2 }, true)
			t.ok(d and d.on)
			for _, w in d.who do
				local odd = w.late > 0.1 or math.abs(w.off) > 0.4
				t.eq(odd, trip.riders[w.id].alien ~= nil, "kid " .. w.id)
				fakes += if odd then 1 else 0
			end
		end
		t.ok(fakes >= 6, "a fake hums along")
	end)
	t.test("whoever joins late hears the same tune", function()
		local trip = humming()
		local s = trip:state()
		t.eq(s.hum.at, trip.hum.at)
		t.eq(s.hum.tune, trip.hum.tune)
		trip:test("lull")
		t.eq(#trip:state().lull.panes, #trip.lull.panes)
	end)

	-- ------------------------------------------------------------ what they leave behind
	t.test("a thing finds a free place of its kind, and a full bus loses only the oldest of that kind", function()
		local list = {}
		local rng = Rng.new(4)
		for i = 1, 300 do
			local kid = rng:pick({ "kid_09", "kid_12", "kid_23", "kid_26", "kid_33" })
			local what, look = Keepsakes.choose(kid, list, rng)
			local before = table.clone(list)
			local k = Keepsakes.add(list, what, kid, look)
			t.ok(k and Keepsakes.AT[k.place] == what)
			t.ok(#list <= Keepsakes.MOST, "never more than there are places: " .. #list)
			if #before == #list then
				local gone
				for _, raw in before do
					if Keepsakes.unpack(raw).what == what then
						gone = raw
						break
					end
				end
				t.eq(table.find(list, gone, 1) ~= nil and list[#list] ~= gone, false, "the oldest one makes room")
			end
			if i == 10 then
				t.ok(#list >= 9, "after ten there is a lot to see")
			end
		end
		t.eq(#list, Keepsakes.MOST)
	end)
	t.test("saved and loaded it is the same; an old save has none; a broken one stays small", function()
		local d = Profile.new()
		for i = 1, 40 do
			Keepsakes.add(d.keeps, Keepsakes.AT[i % Keepsakes.MOST + 1], "kid_12", i % 9 + 1)
		end
		local e = Profile.read(d)
		t.eq(table.concat(e.keeps, " "), table.concat(d.keeps, " "))
		t.eq(#e.keeps, Keepsakes.MOST)
		local old = Profile.new()
		old.coins = 70
		(old :: any).keeps = nil
		t.eq(#Profile.read(old).keeps, 0)
		t.eq(Profile.read(old).coins, 70, "and everything else is there")
		for _, bad in
			{
				5,
				"x",
				{ 1, false, {}, "1:drawing:kid_99:1", "1:star:kid_12:1", "99:drawing:kid_12:1", "1:drawing:kid_12:0" },
				{ [3] = "1:drawing:kid_12:1", a = "b" },
			}
		do
			local raw: any = Profile.new()
			raw.keeps = bad
			t.eq(#Profile.read(raw).keeps, 0)
		end
		local many: any = Profile.new()
		many.keeps = table.create(5000, "1:drawing:kid_12:1")
		t.eq(#Profile.read(many).keeps, 1, "a place holds one thing")
	end)
	t.test("two saves that come together keep the things of both", function()
		local a, b = Profile.new(), Profile.new()
		Keepsakes.add(a.keeps, "scarf", "kid_09", 1)
		Keepsakes.add(b.keeps, "scarf", "kid_42", 2)
		Keepsakes.add(b.keeps, "star", "kid_23", 3)
		t.eq(#Profile.merge(a, b).keeps, 3)
	end)
	local function run(users)
		local r = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 11, now = 0 })
		local saves = {}
		r.changed = function(user)
			saves[user] = (saves[user] or 0) + 1
		end
		local data = {}
		for _, u in users do
			data[u] = Profile.new()
			data[u].trips = 1
			r:join(u, data[u])
		end
		return r, data, saves
	end
	t.test("among friends everybody's things are seen, in the same place that of whoever came first", function()
		local r, data = run({ 1 })
		Keepsakes.add(data[1].keeps, "plant", "kid_33", 1)
		local two = Profile.new()
		Keepsakes.add(two.keeps, "plant", "kid_42", 2)
		Keepsakes.add(two.keeps, "scarf", "kid_42", 2)
		r:join(2, two)
		t.eq(#r.keeps, 2)
		t.ok(table.find(r.keeps, data[1].keeps[1]) and table.find(r.keeps, two.keeps[2]))
		t.eq(#data[1].keeps, 1, "nobody gets what is not theirs")
		r:leave(2)
		t.eq(#r.keeps, 1)
	end)
	t.test("what was given stays, also when the trip is lost, and hangs there on the next one", function()
		local r, data, saves = run({ 1, 2 })
		r.trip.keepDue = true
		r:place(1, AISLE)
		r:place(2, AISLE)
		local kid = { id = 77, kid = "kid_12", kind = "hedgehog", look = 1, home = "fam_02" }
		r.trip.leg = 4
		r.trip.keepSure = 77
		r.trip.riders[77] = { rider = kid, seat = 1, mood = 0.9, since = 0, busy = 0 }
		Trip.goHome(r.trip, r.trip.riders[77], "fam_02")
		t.ok(heard(r.trip.out, "bye", function(d)
			return d.gift ~= nil and d.by ~= nil
		end))
		local sent = r:step(0.1)
		for u = 1, 2 do
			t.eq(#data[u].keeps, 1, "player " .. u)
			t.ok((saves[u] or 0) >= 1, "it is saved at once")
		end
		t.eq(heard(sent, "keeps"), nil, "not in the bus yet")
		t.eq(#r.keeps, 0)
		r.trip:finish("storm")
		r:step(0.1)
		t.eq(#data[1].keeps, 1, "a lost trip takes nothing")
		r:begin(1)
		t.eq(#r.keeps, 1, "now it hangs there")
		r:hello(1)
		t.eq(#(heard(r.out, "state") :: any).state.keeps, 1)
	end)
	t.test("the first thing comes after trip 1 or 2, then nearly every trip one, never two", function()
		local first, all, trips = 0, 0, 0
		for seed = 1, 6 do
			local got, n, late = 0, 0, nil
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "careful", "careful" },
				trips = 5,
				seed = seed * 53,
				from = 1,
				new = true,
				plain = true, -- pictures of the trip hang there too: tests/drawing.spec.luau
				hear = function(e, r)
					if e[1] == "phase" and e[2].phase == "road" and e[2].leg == 1 then
						n = 0
						trips += 1
					elseif e[1] == "bye" and e[2].gift then
						n += 1
						got += 1
						all += 1
						late = late or r.trip.plan.trip
						t.eq(n, 1, "one a trip")
						t.eq(#r.list[1].data.keeps, math.min(got, #r.list[1].data.keeps))
					end
				end,
			})
			t.ok(late and late <= 2, "seed " .. seed .. ": first on trip " .. tostring(late))
			first += if late == 1 then 1 else 0
		end
		t.ok(all / trips > 0.65 and all < trips, string.format("%d things in %d trips", all, trips))
	end)
	t.test("the 24 places: on the wood, clear of windows, seats, the aisle, and of each other", function()
		local P = luau.load(fs.readFile("src/shared/BusPlan.luau"), {
			debugName = "BusPlan",
			environment = { CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2 },
		})()
		-- half wide, down, up, how far into the room. As Cosy/Shapes builds them
		local SIZE = {
			drawing = { 0.52, 0.42, 0.42, 0.13 },
			sticker = { 0.17, 0.17, 0.17, 0.03 },
			star = { 0.34, 0.34, 0.34, 0.11 },
			cushion = { 0.44, 0.03, 0.72, 0.2 },
			plant = { 0.32, 0.22, 0.8, 0.6 },
			scarf = { 0.28, 1, 0.12, 0.34 },
		}
		t.eq(#P.KEEPS, Keepsakes.MOST)
		t.eq(#P.KEEPS, 24)
		local boxes = {}
		for i, k in P.KEEPS do
			t.eq(k.what, Keepsakes.AT[i], "place " .. i)
			local at, s = k.at.Position, SIZE[k.what]
			t.ok(math.abs(at.X) - s[4] > P.AISLE_X, "not in the aisle: " .. i)
			t.ok(at.Y - s[2] >= P.SEAT_Y - 0.05 and at.Y + s[3] < 9.2, "between the seats and the shelves: " .. i)
			if k.what == "cushion" then
				for _, seat in P.SEATS do
					local d = seat.at.Position - at
					t.ok(math.abs(d.Z) > 5 or math.abs(d.X) > 1.2 or math.abs(d.Y) > 5, "nobody sits on it: " .. i)
				end
			else
				t.ok(k.at.LookVector.X * at.X < -0.9, "it looks into the bus: " .. i)
				for n, w in P.WINDOWS do
					local c = w.at.Position
					if c.X * at.X > 0 then
						local half = P.WINDOW_SIZE / 2
						t.ok(
							math.abs(c.Z - at.Z) >= half.X + s[1] - 0.35 or at.Y + s[3] <= c.Y - half.Y + 0.15,
							string.format("place %d covers window %d", i, n)
						)
					end
				end
			end
			local box = { at.X, at.Y - s[2], at.Y + s[3], at.Z - s[1], at.Z + s[1] }
			for j, o in boxes do
				local apart = o[1] * box[1] < 0 or box[3] <= o[2] or o[3] <= box[2] or box[5] <= o[4] or o[5] <= box[4]
				t.ok(apart, i .. " and " .. j .. " hang in each other")
			end
			boxes[i] = box
			-- the box with the medicine: from the spoon to the cork of the bottle
			local m = P.MEDICINE.Position
			t.ok(
				m.X * at.X < 0
					or box[3] <= m.Y - 1.05
					or box[2] >= m.Y + 1.15
					or box[4] >= m.Z + 0.7
					or box[5] <= m.Z - 0.7,
				i .. " hangs in the medicine box"
			)
			for _, spot in { P.LIGHT_SWITCH, P.LOG_BOOK, P.BROOM, P.TEA, P.LEVER, P.FUSE, P.CLOTH, P.CORKS, P.CASE } do
				t.ok((spot.Position - at).Magnitude > 2, "clear of what one uses: " .. i)
			end
		end
	end)
	t.test(
		"every kind that rides hums, draws and likes to give something; every family draws in the color of its house",
		function()
			local hum = fs.readFile("src/client/Cosy/Hum.luau")
			local n = 0
			for id, k in Town.KIDS do
				t.ok(Draw.FUR[k.kind], id .. ": nobody can draw a " .. k.kind)
				t.ok(Draw.EARS[k.kind], id .. ": a head like any other: " .. k.kind)
				t.ok(Keepsakes.LIKES[k.kind], id .. " likes nothing")
				t.ok(string.find(hum, "\n%s+" .. k.kind .. " = ") ~= nil, id .. " hums like a fox")
				local word = Picture.pack({ topic = "friend", kind = k.kind, animals = {}, jerks = {} })
				t.eq((Picture.read(word) :: any).kind, k.kind, "a friend on a picture")
				n += 1
			end
			t.eq(n, 59)
			for id, h in Town.HOMES do
				if h.number and id ~= "lantern" then
					t.ok(Draw.HANDS[id], id .. " has no hand of its own")
					t.eq(Draw.HANDS[id].a, h.colour, id)
				end
			end
		end
	)
	t.test("every family draws in a way of its own, and the same picture twice is the same", function()
		local seen = {}
		for _, kid in { "kid_09", "kid_12", "kid_23", "kid_26", "kid_33", "kid_42", "kid_45", "kid_48" } do
			local k = Town.KIDS[kid]
			local o = { kid = kid, home = k.home, kind = k.kind, look = 1 }
			local a, b = Draw.make(o, 40, 32), Draw.make(o, 40, 32)
			local sum = ""
			for i = 0, 63 do
				local x, y = (i * 7) % 40, (i * 5) % 32
				local r, g, bl = a(x, y)
				t.eq(r, (b(x, y)), "always the same")
				sum ..= string.format("%d%d%d", r * 9, g * 9, bl * 9)
			end
			t.ok(not seen[sum], kid .. " draws like somebody else")
			seen[sum] = true
		end
	end)

	-- ------------------------------------------------------------ the goodbye
	t.test("whoever gets off waves to the one who brought it; a fake does not, and nobody waits for it", function()
		local trip = ride({ 1, 2 }, true)
		trip.phase = "stop"
		trip:place(1, vector.create(0, 0, 10))
		trip:place(2, BusPlan.IN)
		trip.out = {}
		Trip.goHome(trip, trip.riders[901], "fam_01")
		t.eq((heard(trip.out, "bye") :: any).by, 2, "the one at the door")
		t.eq(trip.riders[901], nil, "it is off at once")
		trip.riders[902].arms = 1
		trip.out = {}
		Trip.goHome(trip, trip.riders[902], "fam_02")
		t.eq((heard(trip.out, "bye") :: any).by, 1, "the one who holds its hand")
		trip.out = {}
		Trip.goHome(trip, trip.riders[904], "fam_09")
		t.ok(heard(trip.out, "off"), "the fake gets off")
		t.eq(heard(trip.out, "bye"), nil)
	end)
	t.test("every button of the tester panel for all this does something", function()
		for _, what in { "hum", "lull", "goodbye" } do
			local trip, pass = ride()
			t.ok(trip:test(what), what)
			local list = pass(12)
			t.ok(heard(list, if what == "goodbye" then "bye" else what), what .. " shows something")
		end
		local r, data = run({ 1 })
		for _, q in { { "one", 1 }, { "all", 24 }, { "one", 24 }, { "none", 0 } } do
			r:testKeeps(1, q[1])
			t.eq(#data[1].keeps, q[2], q[1])
			t.eq(#r.keeps, q[2])
		end
	end)
end
