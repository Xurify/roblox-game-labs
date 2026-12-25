--!nocheck
-- Two kids at two paws, a friend at the other paw, the packed bag (Sim/Paws, Sim/Beside).
local Plain = require("./plain")
local P = Plain.BusPlan
local Beside = require("../src/shared/Sim/Beside")
local Config = require("../src/shared/Config")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local T = Tune.PAWS

local v3 = vector.create
local PATH = v3(20, P.GROUND, -16) -- on the pavement, half way to the door

local function heard(events, topic, ok)
	for _, e in events do
		if e[1] == topic and (not ok or ok(e[2])) then
			return e[2]
		end
	end
	return nil
end
local function pass(trip, seconds)
	local all = {}
	for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
		for _, e in trip:step(0.1) do
			table.insert(all, e)
		end
	end
	return all
end
-- the bus stands at a home where kids 90 and 91 live, both woken already. 92 rides on
local function stop(users, on)
	local plan, secret = Plain.Sample.plan()
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = v3(0, 0, -4), inside = true })
	end
	local trip = Trip.new(plan, secret, crew, { bus = P, now = 10, seed = 5, parts = {}, small = {}, on = on })
	trip.wantAt, trip.troubleDone, trip.dangerDone = math.huge, true, true
	for i, l in plan.legs do
		if l.stop.kind == "home" or l.stop.kind == "lantern" then
			trip.leg = i
			break
		end
	end
	local at = plan.legs[trip.leg].stop
	trip.phase, trip.door, trip.since, trip.riders = "stop", true, trip.t, {}
	trip.queue, trip.spots, trip.offAt, trip.boardAt, trip.extra = {}, {}, trip.t, trip.t, 60
	for i, id in { 90, 91, 92 } do
		trip.riders[id] = {
			rider = { id = id, kid = "kid_0" .. i, kind = "hare", look = 1, home = at.home or "fam_01" },
			seat = ({ 6, 8, 12 })[i],
			mood = 0.7,
			since = 0,
			busy = 0,
			up = if id < 92 then true else nil,
			woke = if id < 92 then true else nil,
		}
	end
	return trip
end
local function take(trip, user, id)
	trip:place(user, P.SEATS[trip.riders[id].seat].at.Position)
	trip:act(user, "use", "take:" .. id)
end
-- 1 leads kid 90, 2 has its other paw, both on the pavement
local function pair(users)
	local trip = stop(users or { 1, 2 })
	take(trip, 1, 90)
	trip:place(2, trip.members[1].at)
	trip:act(2, "use", "take:90")
	assert(trip.riders[90].arms == 1 and trip.riders[90].friend == 2, "no pair")
	trip:place(1, PATH)
	trip:place(2, PATH + v3(0, 0, 3.6))
	pass(trip, 0.1)
	return trip
end
local function walk(trip, studs, speed)
	local all = {}
	local gone, way = 0, 1
	while gone < studs do
		local by = speed * 0.1
		gone += by
		-- to and fro along the house
		way = if trip.members[1].at.Z > 10 then -1 elseif trip.members[1].at.Z < -30 then 1 else way
		for u = 1, 2 do
			trip:place(u, trip.members[u].at + v3(0, 0, way * by))
		end
		for _, e in pass(trip, 0.1) do
			table.insert(all, e)
		end
	end
	return all
end
-- nobody holds a paw that is not there, and nobody is held by somebody who does not know it
local function clean(trip, label)
	local n = 0
	for id, r in trip.riders do
		for _, u in { r.arms or false, r.friend or false } do
			local m = u and trip.members[u]
			if u then
				n += 1
				assert(m and m.item == "kid" and (m.itemId == id or m.second == id), label .. ": kid " .. id)
			end
		end
	end
	local paws = 0
	for _, m in trip.members do
		paws += (if m.item == "kid" then 1 else 0) + (if m.second then 1 else 0)
	end
	assert(paws == n, label .. ": " .. paws .. " paws for " .. n)
	return n
end

return function(t)
	t.test("two kids get off here: one player leads both, one on each side, and gives both away", function()
		local trip = stop({ 1 })
		take(trip, 1, 90)
		pass(trip, T.GAP + 0.1)
		take(trip, 1, 91)
		local e = pass(trip, 0.1)
		t.eq(trip.riders[90].arms, 1)
		t.eq(trip.riders[91].arms, 1)
		t.eq(trip.riders[90].side, nil)
		t.eq(trip.riders[91].side, "left")
		t.ok(heard(e, "lift", function(d)
			return d.id == 91 and d.side == "left"
		end))
		t.eq(clean(trip, "both"), 2)
		t.eq(trip:pace(trip.members[1]), Tune.CARRY_WALK, "not slower than with one")
		trip:place(1, P.FRONT_DOOR.Position)
		trip:act(1, "use", "give")
		t.eq(#trip.home, 2)
		t.eq(trip.stats.carried, 2)
		t.eq(trip.members[1].item, nil)
		t.eq(clean(trip, "given"), 0)
	end)
	t.test("the second sleeper is nudged with the kid at the other paw, nothing else is", function()
		local trip = stop({ 1 })
		trip.riders[91].want, trip.riders[91].woke = "asleep", nil
		take(trip, 1, 90)
		trip:place(1, P.SEATS[8].at.Position)
		trip:act(1, "hold", "kid:91", true)
		pass(trip, Tune.WAKE + 0.2)
		t.eq(trip.riders[91].woke, true)
		t.eq(trip.riders[90].arms, 1, "the first one is still there")
		trip.riders[92].want = "scared"
		trip:place(1, P.SEATS[12].at.Position)
		trip:act(1, "hold", "kid:92", true)
		pass(trip, 3)
		t.eq(trip.riders[92].want, "scared", "that takes both paws")
	end)
	t.test("only kids that get off here, never three, and on the road it stays one", function()
		local trip = stop({ 1 })
		take(trip, 1, 90)
		pass(trip, 0.5)
		take(trip, 1, 92)
		t.eq(trip.riders[92].arms, nil, "it rides on")
		take(trip, 1, 91)
		trip.riders[92].up, trip.riders[92].woke = true, true
		pass(trip, 0.5)
		take(trip, 1, 92)
		t.eq(trip.riders[92].arms, nil, "no third paw")
		local road = stop({ 1 })
		road.phase = "road"
		take(road, 1, 90)
		pass(road, 0.5)
		road.phase = "road"
		take(road, 1, 91)
		t.eq(road.riders[91].arms, nil)
	end)
	t.test("let go with two in the rain: both stand there, both paws are free", function()
		local trip = stop({ 1 })
		take(trip, 1, 90)
		pass(trip, 0.5)
		take(trip, 1, 91)
		trip:place(1, PATH)
		trip:act(1, "use", "down")
		local e, n = pass(trip, 0.1), 0
		for _, x in e do
			n += if x[1] == "lay" and x[2].how == "rain" then 1 else 0
		end
		t.eq(n, 2)
		t.eq(clean(trip, "down"), 0)
	end)

	t.test("a friend at the other paw: almost as fast as the crew, and as slow as before without", function()
		local trip = pair()
		t.eq(trip.members[2].item, "kid")
		for u = 1, 2 do
			t.eq(trip:pace(trip.members[u]), T.WALK)
		end
		t.ok(T.WALK > Tune.CARRY_WALK and T.WALK < P.WALK)
		trip:act(2, "use", "down")
		t.ok(heard(pass(trip, 0.1), "paw", function(d)
			return d.id == 90 and d.by == nil
		end))
		t.eq(trip.riders[90].arms, 1, "it is still led")
		t.eq(trip:pace(trip.members[1]), Tune.CARRY_WALK)
	end)
	t.test("both are braver once, both get the thanks at the door", function()
		local trip = pair()
		for u = 1, 2 do
			trip.members[u].courage = 40
		end
		walk(trip, T.BRAVE_AFTER - 4, 12)
		t.near(trip.members[1].courage, 40, 0.5, "not at once")
		local e = walk(trip, 60, 12)
		for u = 1, 2 do
			t.near(trip.members[u].courage, 40 + T.BRAVE, 0.5, "player " .. u)
		end
		t.ok(heard(e, "brave"))
		trip:place(1, P.FRONT_DOOR.Position)
		trip:place(2, P.FRONT_DOOR.Position + v3(-2, 0, 3))
		trip:act(2, "use", "give") -- either of them
		for u = 1, 2 do
			t.near(trip.members[u].courage, 40 + T.BRAVE + Tune.CARRY_COURAGE, 0.5, "home, player " .. u)
			t.eq(trip.members[u].item, nil)
		end
		t.eq(#trip.home, 1)
		t.eq(trip.stats.carried, 1, "one kid is one kid")
	end)
	t.test("it swings on the pavement while both walk, not when they stand and not in the aisle", function()
		local trip = pair()
		t.eq(heard(pass(trip, 5), "swing"), nil, "nobody walks")
		local n = 0
		for _, e in walk(trip, T.SWING_FIRST + T.SWING * 2 + 2, 12) do
			n += if e[1] == "swing" then 1 else 0
		end
		t.eq(n, 3, "the first soon, then now and then")
		trip:place(1, v3(0, 0, -8))
		trip:place(2, v3(0, 0, -5))
		pass(trip, 0.1)
		t.eq(heard(walk(trip, 30, 12), "swing"), nil, "inside")
		t.eq(trip.riders[90].friend, 2, "but it is still led by both")
	end)
	t.test(
		"the friend's paw slips out when the two are too far apart, and only a free paw near enough can take it",
		function()
			local trip = pair()
			trip:place(2, PATH + v3(0, 0, T.FAR + 1))
			pass(trip, 0.1)
			t.eq(trip.riders[90].friend, nil)
			t.eq(trip.members[2].item, nil)
			t.eq(clean(trip, "apart"), 1)
			pass(trip, 1)
			trip:place(2, PATH + v3(0, 0, 25))
			trip:act(2, "use", "take:90")
			t.eq(trip.riders[90].friend, nil, "from far away")
			trip:place(2, PATH + v3(0, 0, 3))
			trip:act(2, "use", "take:90")
			t.eq(trip.riders[90].friend, 2)
			-- faster than a paw
			trip:act(2, "use", "down")
			trip:act(2, "use", "take:90")
			t.eq(trip.riders[90].friend, nil, "at once again")
			-- a third one finds no paw
			local three = pair({ 1, 2, 3 })
			three:place(3, PATH)
			three:act(3, "use", "take:90")
			t.eq(three.members[3].item, nil)
			t.eq(clean(three, "three"), 2)
		end
	)
	t.test("whoever led it leaves, falls or lets go: the friend leads on. Both gone: nobody holds it", function()
		for _, how in { "leave", "reset", "curl", "down" } do
			local trip = pair()
			local function goes(u)
				if how == "curl" then
					trip:test("courage", { u, 200 })
					t.ok(trip.members[u].curled)
				elseif how == "down" then
					trip:act(u, "use", "down")
				else
					trip[how](trip, u)
				end
			end
			goes(1)
			t.eq(trip.riders[90].arms, 2, how)
			t.eq(trip.riders[90].friend, nil, how)
			t.ok(heard(pass(trip, 0.1), "lift", function(d)
				return d.id == 90 and d.by == 2 and d.over
			end))
			t.eq(clean(trip, how), 1)
			goes(2)
			t.eq(clean(trip, how .. " both"), 0)
			-- and the other way round
			trip = pair()
			goes(2)
			t.eq(trip.riders[90].arms, 1, how)
			t.eq(clean(trip, how .. " friend"), 1)
		end
	end)
	t.test("the horn, the storm and the end of the run let go of every paw", function()
		local trip = pair()
		trip.hornAt = trip.t
		pass(trip, 1)
		t.eq(#trip.home, 1, "outside at a paw is home")
		t.eq(trip.riders[91].want, "asleep", "whoever nobody took rides on")
		t.eq(clean(trip, "horn"), 0)
		trip = pair()
		trip.lead = 0.001
		pass(trip, 0.2)
		t.eq(trip.phase, "caught")
		t.eq(clean(trip, "storm"), 0)
		t.ok(trip.riders[90], "and it is on board")
		trip = pair()
		trip:finish("storm")
		t.eq(clean(trip, "end"), 0)
	end)
	t.test("a fake has no other paw to give", function()
		local trip = stop({ 1, 2 })
		local a = trip.aliens[1]
		a.mode, a.at = "pant", v3(0, 0, -4)
		trip:place(1, a.at)
		trip:act(1, "use", "grab:" .. a.id)
		t.eq(trip.members[1].item, "alien")
		trip:place(2, a.at)
		trip:act(2, "use", "take:" .. a.id)
		t.eq(trip.members[2].item, nil)
		t.ok(heard(trip:step(0.1), "no"))
		-- one that still looks like a kid and gets off here, too
		local other = stop({ 1 })
		take(other, 1, 90)
		pass(other, 0.5)
		other.riders[91].alien = other.aliens[1]
		take(other, 1, 91)
		t.eq(other.riders[91].arms, nil, "in disguise")
		t.eq(other.members[1].second, nil)
	end)
	t.test("a friend who comes in late sees who holds whom, and the news say the same", function()
		local trip = stop({ 1, 2 })
		local early = trip:state()
		take(trip, 1, 90)
		pass(trip, 0.5)
		local function follow()
			for _, e in trip:step(0.1) do
				if not e[3] then
					Follow.replay(early, e[1], e[2])
				end
			end
		end
		take(trip, 1, 91)
		follow()
		trip:place(2, trip.members[1].at)
		trip:act(2, "use", "take:91")
		follow()
		local function same(label)
			local late = {}
			for _, s in trip:state().riders do
				late[s.rider.id] = s
			end
			for _, s in early.riders do
				local l = late[s.rider.id]
				if l and s.rider.id ~= 90 then
					t.eq(s.arms, l.arms, label .. " arms")
					t.eq(s.friend, l.friend, label .. " friend")
					t.eq(s.side, l.side, label .. " side")
				end
			end
			return late[91]
		end
		local s = same("both")
		t.eq(s.arms, 1)
		t.eq(s.friend, 2)
		t.eq(s.side, "left")
		trip:act(1, "use", "down")
		follow()
		s = same("one")
		t.eq(s.arms, 2)
		t.eq(s.friend, nil)
		trip:act(2, "use", "down")
		follow()
		t.eq(same("none").arms, nil)
	end)

	t.test(
		"the kid with the packed bag walks back to its seat on your paw. Full paws: it goes alone, as before",
		function()
			for _, how in { "free", "mop", "letgo" } do
				local trip = stop({ 1, 2 })
				trip.phase = "road"
				trip.riders[90], trip.riders[91] = nil, nil
				trip:test("packs")
				local r = trip.riders[92]
				t.eq(trip.packer, 92)
				trip:place(1, P.IN)
				trip.members[1].item = if how == "mop" then "mop" else nil
				trip:act(1, "hold", "stay:92", true)
				local e = pass(trip, Tune.STAY + 0.1)
				t.eq(trip.packer, nil, "talked round after the same time as ever")
				t.ok(heard(e, "packs", function(d)
					return d.on == false
				end))
				if how == "mop" then
					t.eq(r.arms, nil)
					t.eq(trip.members[1].item, "mop", "nobody drops anything for it")
				else
					t.eq(r.arms, 1)
					t.ok(heard(e, "lift"))
					local mood = r.mood
					if how == "letgo" then
						trip:act(1, "use", "down")
						t.near(r.mood, mood, 1e-6, "that costs nothing")
					else
						trip:place(1, P.SEATS[r.seat].at.Position)
						t.ok(heard(pass(trip, 0.1), "lay", function(d)
							return d.how == "seat"
						end))
						t.near(r.mood, mood + T.HOME_MOOD, 1e-6)
					end
				end
				t.eq(clean(trip, how), 0)
			end
		end
	)
	t.test("switched off it is as before: one kid, one paw", function()
		local on = table.clone(Config.PART_B)
		on.paws = false
		local trip = stop({ 1, 2 }, on)
		take(trip, 1, 90)
		pass(trip, 0.5)
		take(trip, 1, 91)
		t.eq(trip.riders[91].arms, nil)
		trip:place(2, trip.members[1].at)
		trip:act(2, "use", "take:90")
		t.eq(trip.members[2].item, nil)
	end)

	t.test("careful crews use all of it, and no paw is ever left over", function()
		local seen = { left = 0, friend = 0 }
		-- four of them, and one alone: that one has to take two kids at once. Only about every fourth run of four has a
		-- friend at the other paw
		for seed = 1, 30 do
			if seed > 6 and seen.left > 0 and seen.friend > 0 then
				break
			end
			local at = -1
			Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				styles = if seed % 2 == 0 then { "careful" } else table.create(4, "careful"),
				trips = 2,
				from = 6,
				seed = seed * 71,
				hear = function(e)
					if e[1] == "lift" and e[2].side then
						seen.left += 1
					elseif e[1] == "paw" and e[2].by then
						seen.friend += 1
					end
				end,
				each = function(run)
					local trip = run.trip
					clean(trip, "seed " .. seed)
					if trip.phase == "road" and trip.leg ~= at and trip.t - trip.since > 8 and not trip.broken then
						at = trip.leg
						trip:test("sleepers")
					end
				end,
			})
		end
		t.ok(seen.left > 0, "two kids at once")
		t.ok(seen.friend > 0, "the other paw")
	end)

	-- ------------------------------------------------------------ what one sees (Sim/Beside)
	t.test(
		"the kid walks beside whoever leads it, between two friends, and on its own side when there are two",
		function()
			local foot, right, look = v3(0, 0, 0), v3(1, 0, 0), v3(0, 0, -1)
			t.near(Beside.spot(foot, right, look, "right").X, Beside.OUT, 1e-6)
			t.near(Beside.spot(foot, right, look, "left").X, -Beside.OUT, 1e-6)
			local friend = v3(-4, 0, 1)
			local at = Beside.spot(foot, right, look, "right", friend)
			t.near(at.X, -2, 1e-6)
			t.near(at.Z, 0.5, 1e-6)
			t.near(Beside.spot(foot, right, look, "left", v3(4, 0, 0), true).X, -Beside.OUT, 1e-6, "two kids")
			t.near(Beside.spot(foot, right, look, "right", v3(1, 0, 0)).X, Beside.OUT, 1e-6, "no room between them")
		end
	)
	t.test("the paw on the kid's side holds it, and does not change over a hand's breadth", function()
		local foot, right = v3(0, 0, 0), v3(1, 0, 0)
		t.eq(Beside.side(right, foot, v3(2, 0, 0)), "right")
		t.eq(Beside.side(right, foot, v3(-2, 0, 0)), "left")
		t.eq(Beside.side(right, foot, v3(-0.3, 0, -2), "right"), "right")
		t.eq(Beside.side(right, foot, v3(-0.9, 0, -2), "right"), "left")
	end)
	t.test("a swing begins and ends on the ground, without a jump", function()
		local last, top = 0, 0
		for i = 0, 100 do
			local up = Beside.swing(i / 100)
			t.ok(up >= 0 and math.abs(up - last) < 0.06, "step " .. i)
			last, top = up, math.max(top, up)
		end
		t.eq(last, 0)
		t.ok(top > 0.9 and top < 1.4, "as high as arms reach: " .. top)
	end)
end
