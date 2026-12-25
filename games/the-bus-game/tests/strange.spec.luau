-- The dangers after the first four (Sim/Strange, docs/briefs/dangers-two.md): each has one right answer with buttons everybody knows
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan

local function ride(number, id, users)
	users = users or { 1, 2 }
	local plan, secret = Plan.make({ seed = 3, trip = number, players = #users, parts = {} })
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = vector.create(0, 0, 0) })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
	local log = {}
	local function pass(seconds, each)
		for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
			trip.wantAt = math.huge
			if each then
				each()
			end
			for _, e in trip:step(0.1) do
				table.insert(log, { trip.t, e[1], e[2] })
			end
		end
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	local leg = plan.legs[1]
	leg.seconds, leg.bumps, leg.change, leg.danger, leg.trouble = 400, {}, nil, nil, nil
	trip.lead = 110
	if users[2] then
		trip:place(users[2], vector.create(0, 0, 16))
	end
	trip:test("danger", id)
	pass(0.2)
	return trip, pass, log
end
local function ends(log)
	for _, e in log do
		if e[2] == "danger" and (e[3].step == "right" or e[3].step == "wrong") then
			return e[3].step, e[3].by, e[1]
		end
	end
	return nil
end

return function(t)
	t.test("the Other Bus: two honks send it away, one or none does not", function()
		for honks = 0, 2 do
			local trip, pass, log = ride(9, "otherbus")
			pass(Tune.SIGN + 0.5)
			for _ = 1, honks do
				trip:act(1, "use", "horn")
				pass(Tune.HORN_AGAIN + 0.2)
			end
			pass(Tune.OTHER + 1)
			t.eq(ends(log), if honks == 2 then "right" else "wrong", honks .. " honks")
			t.eq(trip.danger, nil)
		end
	end)
	t.test("the Substitute: whoever stands still is fine, whoever walks beside her is not, and nobody honks", function()
		local _, pass, log = ride(7, "substitute")
		pass(Tune.SIGN + Tune.SUB_WALK + 2)
		t.eq(ends(log), "right", "everybody stood still")

		local trip, pass2, log2 = ride(7, "substitute")
		local x = -3
		pass2(Tune.SIGN + Tune.SUB_WALK + 2, function()
			x = if x > 3 then -3 else x + 0.4
			trip:place(2, vector.create(x, 0, 4))
		end)
		local how, by = ends(log2)
		t.eq(how, "wrong", "somebody walked right beside her")
		t.eq(by, 2)

		local loud, pass3, log3 = ride(7, "substitute")
		pass3(Tune.SIGN + 2)
		loud:act(1, "use", "horn")
		pass3(0.5)
		t.eq(ends(log3), "wrong", "a horn in class")
	end)
	t.test("the Substitute: alone at the wheel one only has to drive on", function()
		local _, pass, log = ride(7, "substitute", { 1 })
		pass(Tune.SIGN + Tune.SUB_WALK + 2)
		t.eq(ends(log), "right")
	end)
	t.test("wet prints: wipe the newest and they are all gone, or somebody sits down", function()
		local trip, pass, log = ride(21, "boots")
		pass(Tune.SIGN + 3)
		t.ok(trip.danger and trip.danger.last, "no prints")
		pass(Tune.BOOTS * Tune.BOOTS_EVERY + 3)
		t.eq(ends(log), "wrong", "nobody wiped")
		for _, m in trip.mess do
			t.ok(m.what ~= "boots", "a print is left")
		end

		local two, pass2, log2 = ride(21, "boots")
		pass2(Tune.SIGN + 1, nil)
		pass2(12, function()
			local d = two.danger
			if d and d.last and d.at then
				two:place(2, vector.create(d.at.X, 0, d.at.Z))
				two:act(2, "hold", "mess:" .. d.last, true)
			end
		end)
		t.eq(ends(log2), "right", "wiped")
		for _, m in two.mess do
			t.ok(m.what ~= "boots", "a print is left")
		end
	end)
	t.test("the Big Eye: the three curtains on its side, and one alone has time for it", function()
		local trip, pass, log = ride(12, "eye", { 1 })
		pass(Tune.SIGN + 1)
		local side = trip.danger.side
		t.ok(trip.danger.step == "here" and (side == 1 or side == -1))
		-- three seconds from one to the next
		trip:act(1, "wheel", false)
		for row = 1, 3 do
			local n = if side < 0 then row else row + 5
			local at = BusPlan.WINDOWS[n].at.Position
			trip:place(1, vector.create(math.clamp(at.X, -4, 4), 0, at.Z))
			trip:act(1, "use", "curtain:" .. n)
			pass(3)
		end
		t.eq(ends(log), "right")
		local _, pass2, log2 = ride(12, "eye")
		pass2(Tune.SIGN + Tune.EYE_LOOK + 2)
		t.eq(ends(log2), "wrong")
	end)
	t.test("the station that is none pulls, and whoever steers left is past it", function()
		for _, steer in { 0, -1 } do
			local trip, pass, log = ride(10, "falsestation")
			pass(30, function()
				trip:feel(1, steer, false, false)
			end)
			t.eq(ends(log), if steer < 0 then "right" else "wrong", "steering " .. steer)
		end
	end)
	t.test("two lights: the side of the one that blinks", function()
		for _, good in { true, false } do
			local trip, pass, log = ride(14, "light")
			local side = trip.danger.side
			pass(30, function()
				trip:feel(1, if good then side else -side, false, false)
			end)
			t.eq(ends(log), if good then "right" else "wrong")
		end
	end)
	t.test("each one is new on a trip of its own, and nobody meets it before", function()
		local first =
			{ substitute = 7, otherbus = 9, falsestation = 10, lanternfish = 11, eye = 12, light = 14, boots = 21 }
		for id, from in first do
			local seen = false
			for seed = 1, 40 do
				for _, road in { "easy", "pay" } do
					for trip = 1, from do
						local plan = Plan.make({ seed = seed * 7, trip = trip, players = 2, parts = {}, road = road })
						for _, l in plan.legs do
							if l.danger and l.danger.id == id then
								t.ok(trip >= from, id .. " on trip " .. trip)
								seen = seen or trip == from
							end
						end
					end
				end
			end
			t.ok(seen, id .. " never comes")
		end
	end)
	t.test("whole trips with bots: nothing hangs, and those who know the rules answer most of them", function()
		local all, wrong = 0, 0
		for _, trip in { 7, 9, 10, 12, 14 } do
			for seed = 1, 3 do
				local last
				Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					styles = { "careful", "careful" },
					trips = 1,
					from = trip,
					seed = seed * 11,
					each = function(run)
						last = run.trip
					end,
				})
				all += last.stats.dangers
				wrong += last.stats.dangersWrong
			end
		end
		t.ok(all >= 10, "only " .. all .. " dangers")
		t.ok(wrong / all < 0.5, wrong .. " of " .. all .. " wrong")
	end)
end
