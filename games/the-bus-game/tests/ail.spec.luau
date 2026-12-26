-- A kid that shivers is cold or sick (Sim/Ail), and the kid stiff with cold has a clock everybody can read (Sim/Frozen)
local fs = require("@lune/fs")
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Guide = require("../src/client/Ui/Guide")
local Plan = require("../src/shared/Sim/Plan")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan

local function at(place)
	return vector.create(math.clamp(place.X, -4, 4), 0, place.Z)
end
-- on an open road with one kid on seat 5. It wants nothing by itself
local function ride(number, users)
	users = users or { 1, 2 }
	local plan, secret = Plan.make({ seed = 3, trip = number, players = #users, parts = {} })
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = vector.create(0, 0, 0) })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
	local function pass(seconds)
		local out = {}
		for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
			trip.wantAt = math.huge
			for _, e in trip:step(0.1) do
				table.insert(out, e)
			end
		end
		return out
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	local leg = plan.legs[1]
	leg.seconds, leg.bumps, leg.change = 400, {}, nil
	trip.lead = 110
	local w
	for _, l in plan.legs do
		for _, x in if l.stop.kind == "school" then l.stop.waiting else {} do
			w = w or not x.rider.costume and x.card.kid == x.rider.kid and x or nil
		end
	end
	local r = { rider = w.rider, seat = 5, mood = 0.8, since = 0, busy = 0 }
	trip.riders[w.rider.id] = r
	return trip, pass, r, w.rider.id
end
local function give(trip, user, item, id)
	trip:place(user, at(if item == "medicine" then BusPlan.MEDICINE.Position else BusPlan.BLANKETS.Position))
	trip:act(user, "use", item)
	assert(trip.members[user].item == item, "no " .. item)
	trip:place(user, at(BusPlan.SEATS[5].at.Position))
	trip:act(user, "use", "kid:" .. id)
end
local function heard(list, topic)
	for _, e in list do
		if e[1] == topic then
			return e[2]
		end
	end
	return nil
end

return function(t)
	for ill, right in { cold = "blanket", sick = "medicine" } do
		local wrong = if ill == "cold" then "medicine" else "blanket"
		t.test(
			ill .. ": " .. right .. " helps, " .. wrong .. " makes it worse for a while, then the right one still helps",
			function()
				local trip, pass, r, id = ride(Tune.AIL_FROM)
				t.ok(trip:test("ail", ill))
				pass(0.1)
				t.eq(r.want, ill)
				give(trip, 2, right, id)
				t.eq(heard(pass(0.1), "care").item, right)
				t.eq(r.want, nil)

				t.ok(trip:test("ail", ill))
				pass(Tune.WAIT - 3) -- it has waited long already
				local mood = r.mood
				give(trip, 2, wrong, id)
				t.eq(heard(pass(0.1), "ail").seconds, Tune.WORSE)
				t.eq(r.want, ill, "the wrong one helped")
				t.ok(r.mood < mood, "nothing got worse")
				trip.members[2].item = nil
				give(trip, 2, right, id)
				t.eq(r.want, ill, "it helped at once")
				pass(Tune.WORSE + Tune.WORSE_LEFT - 1)
				t.eq(r.want, ill, "one wrong guess and it had given up")
				trip:act(2, "use", "kid:" .. id)
				t.eq(r.want, nil, "it can no longer be helped")
			end
		)
	end
	t.test(
		"before trip " .. Tune.AIL_FROM .. " a kid that shivers is cold, later both come, a draught is always cold",
		function()
			local n = { cold = 0, sick = 0 }
			for number, all in { [Tune.AIL_FROM - 1] = false, [Tune.AIL_FROM] = true } do
				local trip = ride(number)
				for _ = 1, 200 do
					local what = Trip.PIECES.ail.ails(trip, "cold", false) or "cold"
					n[what] += if all then 1 else 0
					t.ok(all or what == "cold", "sick on trip " .. number)
					t.eq(Trip.PIECES.ail.ails(trip, "cold", true), nil, "sick in a draught")
				end
			end
			t.ok(n.sick > 50 and n.cold > 80, n.sick .. " sick, " .. n.cold .. " cold")
		end
	)
	t.test("in whole trips kids get sick and careful crews find the medicine", function()
		local sick, helped, wrong = 0, 0, 0
		for seed = 1, 3 do
			Crews.play({
				bus = BusPlan,
				sample = Plain.Sample.plan,
				styles = { "careful", "careful" },
				trips = 2,
				from = Tune.AIL_FROM,
				seed = seed * 43,
				hear = function(e)
					sick += if e[1] == "want" and e[2].want == "sick" then 1 else 0
					helped += if e[1] == "care" and e[2].item == "medicine" then 1 else 0
					wrong += if e[1] == "ail" then 1 else 0
				end,
			})
		end
		t.ok(sick >= 5, "only " .. sick .. " sick kids")
		t.ok(helped / sick > 0.6, helped .. " of " .. sick .. " helped")
		t.ok(wrong < sick, "wrong " .. wrong .. " times")
	end)
	t.test("nothing but the kid itself says which it is: no plate, and half of the words fit both", function()
		local trip, pass, r = ride(Tune.AIL_FROM)
		for _, ill in { "cold", "sick" } do
			r.want = nil
			trip:test("ail", ill)
			pass(0.1)
			t.ok(Guide.pick(trip:state(), trip.plan, 2, {}, BusPlan) ~= "job_blanket", "the plate says it")
		end
		t.eq(Guide.VAGUE_FROM, Tune.AIL_FROM)
		local both = 0
		for _ = 1, 100 do
			both += if Trip.PIECES.ail.words(trip, "sick") == "k_cold_08" then 1 else 0
		end
		t.ok(both > 25 and both < 75, both .. " of 100 only shiver")
	end)
	t.test("a fake that asks for medicine gives itself away, like with a blanket", function()
		local trip, pass, r, id = ride(Tune.AIL_FROM)
		local a = trip.aliens[1]
		r.alien, a.mode, a.at, a.mischief, r.want = a, "kid", BusPlan.SEATS[5].at.Position, math.huge, "sick"
		give(trip, 2, "medicine", id)
		t.eq(heard(pass(0.1), "odd").item, "medicine")
	end)
	t.test("frozen: everybody hears of the clock, and being late ends nothing", function()
		local trip, pass, r, id = ride(Tune.AIL_FROM)
		r.seat = 9
		t.ok(trip:test("frozen"))
		local log = pass(0.1)
		t.eq(heard(log, "frozen").seconds, Tune.FROZEN_TIME)
		local courage = trip.members[2].courage
		log = pass(Tune.FROZEN_TIME + 1)
		t.ok(heard(log, "thaw").late, "it was not late")
		t.eq(r.mood, 0, "late costs nothing")
		pass(20)
		t.eq(trip.over, nil)
		t.ok(trip.members[2].courage >= courage - 25, "it cost the crew everything")
		t.ok(trip.riders[id], "it is lost")
	end)
	t.test("every sign that Ride hangs up exists in the real interface, not only in the stand-in", function()
		local signs = fs.readFile("src/client/Ui/Signs.luau")
		local n = 0
		for name in string.gmatch(fs.readFile("src/client/Ride.luau"), 'call%(signs, "(%w+)"') do
			n += 1
			t.ok(string.find(signs, "function Signs." .. name .. "(", 1, true), "Ui/Signs has no " .. name)
		end
		t.ok(n > 20)
		-- a wish without a patch hangs there empty
		local stock = fs.readFile("src/client/Ui/Stock.luau")
		local list = string.match(stock, "Stock.WISH =%s*{(.-)}")
		for _, want in { "cold", "hot", "thirsty", "fight", "asleep", "scared", "aloft", "frozen", "shiver" } do
			t.ok(string.find(list, '"' .. want .. '"', 1, true), "no patch for " .. want)
			t.ok(string.find(stock, "\n\t" .. want .. " = {", 1, true), "no colours for " .. want)
		end
	end)
end
