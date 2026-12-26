-- Two problems at once that want opposite things (Sim/Clash). Both have a clever answer, and one alone can do it
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Guide = require("../src/client/Ui/Guide")
local Plan = require("../src/shared/Sim/Plan")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local BusPlan = Plain.BusPlan

local function ride(number, users)
	users = users or { 1, 2 }
	local plan, secret = Plan.make({ seed = 3, trip = number, players = #users, parts = {} })
	local crew = {}
	for _, u in users do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = vector.create(0, 0, 0) })
	end
	local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 0, seed = 5 })
	local log = {}
	local function pass(seconds)
		for _ = 1, math.ceil(seconds / 0.1 - 1e-6) do
			trip.wantAt = math.huge
			for _, e in trip:step(0.1) do
				table.insert(log, { trip.t, e[1], e[2] })
			end
		end
	end
	trip:place(users[1], BusPlan.DRIVER.Position)
	trip:act(users[1], "wheel", true)
	pass(3)
	local leg = plan.legs[1]
	leg.seconds, leg.bumps, leg.change = 400, {}, nil
	trip.lead = 110
	for n = 1, 10 do
		trip.windows[n].open = false
	end
	local list = {}
	for _, l in plan.legs do
		for _, w in if l.stop.kind == "school" then l.stop.waiting else {} do
			if #list < 2 and not w.rider.costume and w.card.kid == w.rider.kid then
				-- one in row 2 on the left, one in row 4
				local r = { rider = w.rider, seat = 5 + #list * 9, mood = 0.8, since = 0, busy = 0 }
				trip.riders[w.rider.id] = r
				table.insert(list, r)
			end
		end
	end
	return trip, pass, list, log
end
local function use(trip, user, at, job)
	trip:place(user, vector.create(math.clamp(at.X, -4, 4), 0, at.Z))
	trip:act(user, "use", job)
end

return function(t)
	t.test(
		"the Tapper and a hot kid: the curtain sends him away but keeps the air out; the window across cools",
		function()
			local trip, pass, list = ride(7)
			t.ok(trip:test("clash", "tapper"))
			local n = trip.danger.n
			local kid
			for _, r in list do
				kid = if r.want == "hot" then r else kid
			end
			t.ok(kid, "nobody is hot")
			local seat = BusPlan.SEATS[kid.seat]
			t.eq(n, seat.row + (if seat.side == "L" then 0 else 5), "he knocks beside somebody else")
			pass(Tune.SIGN + 1)
			t.eq(trip.danger.step, "here")
			local across = if n > 5 then n - 5 else n + 5
			t.eq(Guide.pick(trip:state(), trip.plan, 2, {}, BusPlan) == "job_blanket", false)
			use(trip, 2, BusPlan.WINDOWS[n].at.Position, "curtain:" .. n)
			pass(0.2)
			t.eq(trip.stats.dangersWrong, 0)
			t.eq(trip.danger, nil, "he is still there")
			trip:act(2, "use", "window:" .. n)
			pass(0.2)
			t.eq(kid.want, "hot", "air through a shut curtain")
			trip:act(2, "use", "window:" .. n)
			use(trip, 2, BusPlan.WINDOWS[across].at.Position, "window:" .. across)
			t.eq(kid.want, nil, "the window across did not help")
		end
	)
	t.test("... also the other way round: pull the curtain back when he is gone, and the open window helps", function()
		local trip, pass, list = ride(7)
		local r = list[1]
		trip:test("want", "hot")
		local hot = if r.want == "hot" then r else list[2]
		local seat = BusPlan.SEATS[hot.seat]
		local n = seat.row + (if seat.side == "L" then 0 else 5)
		use(trip, 2, BusPlan.WINDOWS[n].at.Position, "curtain:" .. n)
		trip:act(2, "use", "window:" .. n)
		pass(0.2)
		t.eq(hot.want, "hot")
		trip:act(2, "use", "curtain:" .. n)
		pass(0.2)
		t.eq(hot.want, nil)
	end)
	t.test("the wrong answer: open his window for the hot kid, and he is in", function()
		local trip, pass = ride(7)
		trip:test("clash", "tapper")
		pass(Tune.SIGN + 1)
		local n = trip.danger.n
		use(trip, 2, BusPlan.WINDOWS[n].at.Position, "window:" .. n)
		pass(0.2)
		t.eq(trip.stats.dangersWrong, 1)
	end)
	t.test(
		"fire and a thirsty kid: after the foam there is no cocoa for a while; a burnt mug first helps both",
		function()
			local trip, pass, list = ride(7)
			trip.mugs = { 0, 0 }
			t.ok(trip:test("clash", "fire"))
			local kid = if list[1].want == "thirsty" then list[1] else list[2]
			t.eq(kid.want, "thirsty")
			pass(Tune.SIGN + 1)
			use(trip, 2, BusPlan.TEA.Position, "mug:1")
			pass(3.5)
			t.eq(trip.mugs[1], 0, "cocoa out of a burning machine")
			trip:act(2, "use", "kind:fire")
			t.eq(trip.members[2].item, "cocoa")
			use(trip, 2, BusPlan.SEATS[kid.seat].at.Position, "kid:" .. kid.rider.id)
			t.eq(kid.want, nil, "the burnt cocoa did not help")
			use(trip, 2, BusPlan.THINGS[1], "ext:101")
			trip:place(2, vector.create(-4, 0, 20))
			trip:act(2, "hold", "fire", true)
			pass(Tune.SPRAY + 0.2)
			t.eq(trip.danger, nil, "it still burns")
			t.eq(trip.stats.dangersWrong, 0)
			trip:act(2, "use", "ext:0")
			use(trip, 2, BusPlan.MUGS[1], "mug:1")
			pass(3.5)
			t.eq(trip.mugs[1], 0, "no foam in the cocoa")
			pass(Tune.CLASH_FOAM)
			trip:act(2, "use", "mug:1")
			pass(3.5)
			t.eq(trip.mugs[1], 1, "never any cocoa again")
		end
	)
	t.test("both right: some seconds on the storm. The kid forgotten: none", function()
		for clever, won in { [true] = 1, [false] = 0 } do
			local trip, pass, _, log = ride(7)
			trip:test("clash", "tapper")
			pass(Tune.SIGN + 1)
			local n = trip.danger.n
			use(trip, 2, BusPlan.WINDOWS[n].at.Position, "curtain:" .. n)
			pass(1)
			if clever then
				local across = if n > 5 then n - 5 else n + 5
				use(trip, 2, BusPlan.WINDOWS[across].at.Position, "window:" .. across)
			end
			pass(30)
			local got = 0
			for _, e in log do
				got += if e[2] == "lead" and e[3].by == Tune.CLASH_LEAD then 1 else 0
			end
			t.eq(trip.stats.dangersWrong, 0)
			t.eq(got, won)
		end
	end)
	t.test("at least 6 s between the two deadlines, for every pair", function()
		local limits = { tapper = Tune.SIGN + Tune.TAPPER, fire = Tune.SIGN + Tune.FIRE }
		for id, limit in limits do
			local trip, pass, list, log = ride(7)
			trip:test("clash", id)
			local from = trip.t
			pass(40)
			if id == "tapper" then
				-- he comes in, and with him the cold air. Sent away in the last moment, the kid is still hot
				local other, go
				other, go, list, log = ride(7)
				other:test("clash", id)
				from = other.t
				go(limit - 0.5)
				local n = other.danger.n
				use(other, 2, BusPlan.WINDOWS[n].at.Position, "curtain:" .. n)
				go(30)
			end
			local over, gave
			for _, e in log do
				over = over
					or e[2] == "danger" and (e[3].step == "wrong" or e[3].step == "right") and e[1] - from
					or nil
				gave = gave or e[2] == "want" and e[3].gave and e[1] - from or nil
			end
			t.near(over, limit, 0.6, id .. " ended after " .. tostring(over))
			t.ok(
				gave and gave - over >= 6,
				id .. ": the kid gave up at " .. tostring(gave) .. ", the danger at " .. over
			)
		end
	end)
	t.test("not before trip " .. Tune.CLASH_FROM .. ", then often", function()
		for number, some in { [Tune.CLASH_FROM - 1] = false, [Tune.CLASH_FROM] = true } do
			local n = 0
			for _ = 1, 12 do
				local trip, pass = ride(number)
				trip:test("danger", "tapper")
				n += trip.stats.clash or 0
				pass(0.1)
			end
			t.eq(n > 0, some, n .. " on trip " .. number)
		end
	end)
	t.test("one alone who knows both answers solves the pairs: danger answered, kid not forgotten", function()
		Crews.STYLES.knows = table.clone(Crews.STYLES.careful)
		Crews.STYLES.knows.know, Crews.STYLES.knows.trick = 1, 1
		for _, id in { "tapper", "fire" } do
			local pairs_, solved, why = 0, 0, {}
			for seed = 1, 10 do
				local kid, bad, began = nil, false, 0
				Crews.play({
					bus = BusPlan,
					sample = Plain.Sample.plan,
					styles = { "knows" },
					trips = 1,
					from = 7,
					seed = seed * 97,
					each = function(run)
						local trip = run.trip
						trip.lead = math.max(trip.lead, 40)
						local left = trip:length() - trip.dist
						if
							not kid
							and trip.phase == "road"
							and not trip.danger
							and trip.dangerDone
							and not trip.waving
							and not trip.plan.legs[trip.leg].wave
							and left > 46 * 18
							and trip.t > began + 30
							and next(trip.riders)
						then
							trip:test("clash", id)
							kid = trip.danger and trip.danger.clash
							if kid then
								pairs_ += 1
								solved += 1
								bad = false
							elseif trip.danger then
								trip.danger = nil
							end
							began = trip.t
						elseif kid and trip.t > began + 32 then
							kid = nil
						end
					end,
					hear = function(e)
						if
							kid
							and not bad
							and (
								e[1] == "danger" and e[2].step == "wrong"
								or e[1] == "want" and e[2].id == kid and e[2].gave
							)
						then
							bad = true
							solved -= 1
							why[e[1]] = (why[e[1]] or 0) + 1
						end
					end,
				})
			end
			t.ok(pairs_ >= 5, "only " .. pairs_ .. " pairs with " .. id)
			t.ok(
				solved / pairs_ >= 0.8,
				id
					.. ": "
					.. solved
					.. " of "
					.. pairs_
					.. " solved alone, danger "
					.. (why.danger or 0)
					.. ", kid "
					.. (why.want or 0)
			)
		end
		Crews.STYLES.knows = nil
	end)
end
