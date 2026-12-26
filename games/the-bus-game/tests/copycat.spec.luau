-- A fake in the coat of one of the crew (Sim/Copycat): ten seconds late, in nobody's way, and only its card says it for certain
local Plain = require("./plain")
local Course = require("../src/shared/Sim/Course")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow")
local Plan = require("../src/shared/Sim/Plan")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan
local v3 = vector.create

local function ride(users, number)
	local plan, secret = Plan.make({ seed = 3, trip = number or 7, players = #users, parts = {} })
	local crew = {}
	for i, u in users do
		table.insert(crew, { user = u, animal = ({ "bear", "goose", "toad" })[i], stripe = i, at = v3(0, 0, 0) })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
	local log = {}
	local function pass(seconds, each)
		for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
			trip.wantAt, trip.lead = math.huge, 110
			if each then
				each()
			end
			for _, e in trip:step(0.1) do
				table.insert(log, { trip.t, e[1], e[2], e[3] })
			end
		end
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	local leg = plan.legs[1]
	leg.seconds, leg.bumps, leg.change, leg.danger, leg.trouble = 400, {}, nil, nil, nil
	return trip, pass, log
end
local function flat(a, b)
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end
local function last(log, topic, step)
	for i = #log, 1, -1 do
		if log[i][2] == topic and (not step or log[i][3].step == step) then
			return log[i][3], log[i][1]
		end
	end
	return nil
end

return function(t)
	t.test("which trips: 17 first, never before 11, never where the crew meets something new, one at most", function()
		local n = 0
		for trip = 1, 60 do
			if Course.copycat(trip) then
				n += 1
				t.ok(trip >= 11, "trip " .. trip)
				t.ok(not Course.big(trip) and not Course.quiet(trip), "trip " .. trip)
				for _, step in Tune.LATE do
					t.ok(step.from ~= trip, "harder and a copycat on trip " .. trip)
				end
				for key, value in Tune do
					t.ok(not (string.match(key, "_FROM$") and value == trip), key .. " on trip " .. trip)
				end
			end
		end
		t.ok(n >= 5, "only " .. n)
		-- the first one is met with one strange thing less on the road
		for seed = 1, 12 do
			local plan = Plan.make({ seed = seed, trip = 17, players = 2, parts = {} })
			local before = Plan.make({ seed = seed, trip = 16, players = 2, parts = {} })
			local function strange(p)
				local k = 0
				for _, l in p.legs do
					k += if l.danger then 1 else 0
				end
				return k
			end
			t.eq(strange(plan), strange(before) - 1, "seed " .. seed)
		end
	end)
	t.test("it gets on by itself on trip 17, after the school, and gets off at Lantern House", function()
		local on, off = 0, 0
		for seed = 1, 4 do
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 37,
				styles = { "idle", "careful", "careful" },
				trips = 2,
				from = 16,
				hear = function(e, run)
					if e[1] == "copycat" and e[2].step == "on" then
						on += 1
						t.eq(run.trip.phase, "road")
						t.eq(run.trip.plan.trip, 17)
						local school = 0
						for i, l in run.trip.plan.legs do
							school = if l.stop.kind == "school" then i else school
						end
						t.ok(run.trip.leg > school, "before the school")
					elseif e[1] == "copycat" and e[2].step == "off" then
						off += 1
					end
				end,
			})
		end
		t.ok(on >= 2 and off <= on, `{on} on, {off} off`)
	end)
	t.test("it is ten seconds late and goes the same way", function()
		local trip, pass, log = ride({ 1, 2 })
		trip:place(2, v3(0, 0, 0))
		pass(1)
		trip:test("copycat")
		t.eq(last(log, "copycat", "on"), nil)
		pass(0.1)
		t.eq(last(log, "copycat", "on").who, 2, "not the one at the wheel")
		-- the friend walks to the back, and stays there
		local began = trip.t
		local z = 0
		pass(Tune.COPY.LATE + 3, function()
			z = math.min(16, z + 1)
			trip:place(2, v3(0, 0, z))
		end)
		local c = trip.copycat
		-- where the friend was ten seconds ago
		local was = math.clamp((trip.t - began - Tune.COPY.LATE) * 10, 0, 16)
		t.ok(math.abs(c.at.Z - was) <= Tune.COPY.ROOM + 1.8, `it is at {c.at.Z}, the friend was at {was}`)
		-- somebody at the back at once would be no copycat but a twin
		for _, e in log do
			if e[2] == "copycat" and e[3].step == "at" and e[1] - began < Tune.COPY.LATE then
				t.ok(e[3].at.Z < 1, "too early at the back: " .. e[3].at.Z)
			end
		end
	end)
	t.test("it copies what the paws do, and a mistake as well", function()
		local trip, pass, log = ride({ 1, 2 })
		trip:place(2, v3(-2, 0, 0))
		trip:test("copycat")
		pass(0.5)
		trip:act(2, "hold", "sing", true)
		pass(1)
		trip:act(2, "hold", "sing", false)
		trip.members[2].sticky = trip.t + 2
		pass(2)
		trip.members[2].item = "mop"
		pass(Tune.COPY.LATE + 1)
		local sang, sorry, mop, first = false, false, false, nil
		for _, e in log do
			if e[2] == "copycat" and e[3].step == "at" then
				sang = sang or e[3].job == "sing"
				sorry = sorry or e[3].sorry == true
				mop = mop or e[3].item == "mop"
				first = first or (e[3].job and e[1])
			end
		end
		t.ok(sang and sorry and mop, `sang {sang}, sorry {sorry}, mop {mop}`)
		t.ok(trip.sung ~= trip.leg, "its song is nobody's song")
	end)
	t.test("it stands in nobody's way: it waits instead of walking into somebody", function()
		local trip, pass = ride({ 1, 2 })
		trip:test("copycat")
		local z, near, went = 0, 99, false
		-- there and back again: it comes towards the one it copies
		pass(30, function()
			z = if trip.t < 14 then math.min(16, z + 0.5) else math.max(-6, z - 0.5)
			trip:place(2, v3(0, 0, z))
			local c = trip.copycat
			went = went or c.at.Z > 6
			near = math.min(near, if trip.t > 14 and math.abs(z) < 6 then 99 else flat(c.at, v3(0, 0, z)))
		end)
		t.ok(went, "it did follow")
		local c = trip.copycat
		-- a friend who stands still where it wants to go is left alone
		trip:place(2, v3(0, 0, 10))
		pass(Tune.COPY.LATE + 6)
		t.ok(flat(c.at, v3(0, 0, 10)) >= Tune.COPY.ROOM - 0.3, "it stands in him: " .. flat(c.at, v3(0, 0, 10)))
	end)
	t.test("only its card gives it away. The crew has none, and nobody can grab one of the crew", function()
		local trip, pass, log = ride({ 1, 2 })
		trip:test("copycat")
		trip:place(2, BusPlan.IN)
		pass(1)
		trip:act(2, "use", "grab:900")
		pass(0.1)
		t.ok(trip.copycat.step == "on", "not without a look at its card")
		-- a friend
		trip:place(1, BusPlan.DRIVER.Position)
		trip:place(2, BusPlan.DRIVER.Position + v3(2, 0, 2))
		trip:act(2, "use", "check:m1")
		pass(0.1)
		t.eq(last(log, "copycat", "none").user, 1)
		trip:act(2, "use", "grab:m1")
		trip:act(2, "use", "grab:1")
		pass(1)
		t.eq(trip.driver, 1, "still at the wheel")
		t.eq(#trip.aliens, 2)
		-- the fake
		trip:place(2, trip.copycat.at)
		pass(0.5)
		trip:act(2, "use", "check:900")
		pass(0.2)
		local d = last(log, "copycat", "check")
		t.ok(d.on and d.card and d.card.kid, "it holds up a card")
		t.eq(#trip:state().copycat.looks, 1)
		-- a screen that only heard the news knows the same
		local seen = { riders = {}, checks = {} }
		for _, e in log do
			if e[2] == "copycat" then
				Follow.replay(seen, e[2], e[3])
			end
		end
		t.eq(#seen.copycat.looks, 1)
		t.eq(seen.copycat.card, trip:state().copycat.card)
		t.ok(flat(seen.copycat.at, trip.copycat.at) < 0.3)
		trip:act(2, "use", "grab:900")
		pass(0.1)
		t.eq(trip.copycat.step, "on", "the same press must not grab")
		pass(Tune.CHECK_LOOK)
		trip:act(2, "use", "grab:900")
		pass(0.2)
		t.eq(trip.copycat.step, "gone")
		t.eq(last(log, "plop").id, 900)
		t.eq(#trip.aliens, 3)
		t.eq(trip.stats.wrong, 0)
		-- and from there on into the box
		t.eq(trip.aliens[3].id, 900)
		for _ = 1, 400 do
			local a = trip.aliens[3]
			if a.mode == "held" then
				break
			end
			trip:place(2, a.at)
			trip:act(2, "use", "grab:900")
			pass(0.1)
		end
		t.eq(trip.members[2].item, "alien")
		trip:place(2, BusPlan.LOST_BOX.Position)
		trip:act(2, "use", "box")
		pass(0.2)
		t.eq(trip.boxed, 1)
	end)
	t.test("Leave, and it goes on. It takes no seat, no wheel and nothing from anybody", function()
		local trip, pass = ride({ 1, 2 })
		trip:test("copycat")
		pass(1)
		trip:place(2, trip.copycat.at)
		trip:act(2, "use", "check:900")
		pass(1)
		trip:act(2, "use", "leave:900")
		pass(0.1)
		t.eq(#trip:state().copycat.looks, 0)
		t.eq(trip.copycat.step, "on")
		local free = #trip:openSeats()
		trip:place(2, BusPlan.SEATS[5].at.Position)
		trip:act(2, "use", "seat:5")
		pass(40, function()
			trip:place(2, if trip.t % 40 > 20 then v3(0, 0, 0) else BusPlan.SEATS[5].at.Position)
		end)
		t.ok(#trip:openSeats() >= free - 1, "a seat is gone")
		t.ok(#trip.copycat.trail[2] > Tune.COPY.LATE / Tune.COPY.EVERY, "it remembers too little")
		t.ok(#trip.copycat.trail[2] <= Tune.COPY.MOST, "it remembers more than it may")
	end)
	t.test("alone it copies you, also from the wheel, and never sits there", function()
		local trip, pass = ride({ 1 })
		trip:test("copycat")
		local wheel = false
		pass(Tune.COPY.LATE + 5, function()
			wheel = wheel or trip.copycat.job == "wheel"
		end)
		t.eq(trip.copycat.who, 1)
		t.ok(wheel, "it turns a wheel that is not there")
		t.eq(trip.driver, 1)
		t.ok(flat(trip.copycat.at, BusPlan.DRIVER.Position) > 2, "beside it")
		-- whom it copies leaves the game: nothing breaks, and it can still be found
		trip:leave(1)
		pass(3)
	end)
	t.test("simulated crews find it more often than not, and never hurt each other over it", function()
		local came, found = 0, 0
		for seed = 1, 10 do
			local r = Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 91,
				styles = { "careful", "careful" },
				trips = 2,
				from = 16,
				hear = function(e)
					if e[1] == "copycat" then
						came += if e[2].step == "on" then 1 else 0
						found += if e[2].step == "off" and e[2].found then 1 else 0
					end
				end,
			})
			t.ok(r)
		end
		t.ok(came >= 6, "it came " .. came .. " times")
		t.ok(found / came > 0.5, `{found} of {came}`)
	end)
end
