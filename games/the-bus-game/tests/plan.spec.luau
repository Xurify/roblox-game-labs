-- What the plan maker promises: never the same twice in a row, never the same order in a stage, always a free seat, and every
-- word that is said exists. Measured over 30 trips of many runs
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Tune = require("../src/shared/Sim/Tune")
local Plan = require("../src/shared/Sim/Plan")
local Town = require("../src/shared/Town")
local Words = require("../src/shared/Words")

local function kind(l)
	return if l.wave
		then "wave"
		elseif l.stop.kind == "wreck" then "wreck"
		elseif l.change then "river"
		elseif l.danger then "danger"
		elseif l.trouble then "trouble"
		elseif l.seconds <= 10 then "near"
		else "talk"
end
local function order(plan)
	local s = {}
	for _, l in plan.legs do
		table.insert(s, kind(l) .. ">" .. l.stop.kind)
	end
	return table.concat(s, " ")
end

return function(t)
	t.test(
		"30 trips: two roads in a row never have the same kind of event, no two trips of a stage the same order",
		function()
			local double, seen, trips = 0, {}, 0
			for seed = 1, 26 do
				for trip = 1, 30 do
					for _, road in { "easy", "pay" } do
						local plan = Plan.make({
							seed = seed * 71,
							trip = trip,
							players = seed % 4 + 1,
							parts = {},
							road = road,
						})
						trips += 1
						-- the first and the last road are short and empty: nobody is on board. On a quiet trip (Sim/Course) two calm
						-- roads may follow each other: that is what it is for
						for i = 3, if plan.quiet then 0 else #plan.legs - 1 do
							double += if kind(plan.legs[i]) == kind(plan.legs[i - 1]) then 1 else 0
						end
						local key = seed .. ":" .. Plan.stage(trip) .. ":" .. road
						seen[key] = seen[key] or {}
						local o = order(plan)
						t.ok(not seen[key][o], "the same order twice in stage " .. key .. ": " .. o)
						seen[key][o] = true
					end
				end
			end
			t.ok(double == 0, double .. " roads like the one before in " .. trips .. " trips")
		end
	)
	t.test(
		"every plan: alien and card before the rescue, a seat for everybody, the last stop is Lantern House",
		function()
			for seed = 1, 60 do
				for trip = 1, 15 do
					local players = seed % 4 + 1
					local plan, secret = Plan.make({
						seed = seed * 13,
						trip = trip,
						players = players,
						parts = if trip > 8 then { seats = true } else {},
					})
					local seats = if trip > 8 then 18 else 12
					local card, rescue, on = nil, nil, {}
					t.eq(plan.legs[#plan.legs - 1].stop.kind, "lantern")
					for i, l in plan.legs do
						for _, w in l.stop.waiting do
							if w.card.kid ~= w.rider.kid then
								card = i
								t.eq(w.card.kid, secret.aliens[1].real)
							end
							on[w.rider.id] = w.rider
						end
						for _, k in if l.wave then l.wave.kids else {} do
							on[k.wait.rider.id] = k.wait.rider
						end
						rescue = if l.stop.kind == "rescue" then i else rescue
						local n = 0
						for _ in on do
							n += 1
						end
						t.ok(n <= seats, n .. " on board at stop " .. i .. " of trip " .. trip)
						for id, r in on do
							if l.stop.kind == "home" and r.home == l.stop.home or l.stop.kind == "lantern" then
								on[id] = nil
							end
						end
						t.ok(l.seconds <= 75)
					end
					t.ok(
						card and rescue and card < rescue,
						"card at " .. tostring(card) .. ", rescue at " .. tostring(rescue)
					)
					t.eq(Town.KIDS[secret.aliens[1].real] ~= nil, true)
				end
			end
		end
	)
	t.test(
		"the kid in the costume: always on trip 3, later about one trip in three, and it is always a real kid",
		function()
			local later, all = 0, 0
			for seed = 1, 80 do
				for trip = 1, 12 do
					local plan, secret = Plan.make({ seed = seed * 7, trip = trip, players = seed % 4 + 1, parts = {} })
					local th = secret.thief
					t.ok(trip > 2 or not th, "none on trips 1 and 2")
					t.ok(trip ~= 3 or th and th.what, "on trip 3 it always takes something")
					if trip > 3 then
						later += if th then 1 else 0
						all += 1
					end
					for _, a in secret.aliens do
						t.ok(not th or a.rider ~= th.rider)
					end
					local n = 0
					for _, l in plan.legs do
						for _, w in l.stop.waiting do
							n += if w.rider.costume then 1 else 0
							t.ok(
								not w.rider.costume or w.card.kid == w.rider.kid and not w.card.alive,
								"an honest card"
							)
						end
					end
					t.eq(n, if th then 1 else 0)
				end
			end
			t.ok(later / all > 0.25 and later / all < 0.42, "later in " .. later / all)
		end
	)
	t.test(
		"what it takes comes back: a careful pair gets 80 % of it, a careless one about half (460 takes in scripts/thief: 86 % and 50 %; here about 75, and whole runs go well or badly, so wide borders)",
		function()
			for _, who in { { "careful", 0.65, 1, 60 }, { "careless", 0.25, 0.7, 60 } } do
				for players = 2, 2 do
					local taken, back, most = 0, 0, 0
					for seed = 1, who[4] do
						Crews.play({
							bus = Plain.BusPlan,
							sample = Plain.Sample.plan,
							styles = table.create(players, who[1]),
							trips = 4,
							seed = seed * 31 + players,
							from = 1,
							new = true,
							hear = function(e, run)
								taken += if e[1] == "take" then 1 else 0
								back += if e[1] == "back" then 1 else 0
								most = math.max(most, #run.trip.missing)
							end,
						})
					end
					t.ok(taken > 9, players .. " players: taken only " .. taken)
					t.ok(most <= 3)
					if players == 2 then
						local k = back / taken
						t.ok(k >= who[2] and k <= who[3], who[1] .. " got back " .. back .. " of " .. taken)
					end
				end
			end
		end
	)
	t.test("every word that is said or written exists in copy.md", function()
		local missing = {}
		local function look(id)
			if id and not Words.has(id) then
				missing[id] = true
			end
		end
		for seed = 1, 8 do
			Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = if seed % 2 == 0 then { "careful", "careless" } else { "careless" },
				trips = 8,
				seed = seed * 91,
				from = if seed > 4 then 6 else 1,
				new = seed <= 4,
				hear = function(e)
					local d = e[2]
					if e[1] == "say" then
						look(d.line)
					elseif e[1] == "ticket" then
						look(d.remark.id)
					end
				end,
			})
		end
		local l = {}
		for id in missing do
			table.insert(l, id)
		end
		t.eq(#l, 0, "not in copy.md: " .. table.concat(l, " "))
	end)
	for players = 1, 4 do
		t.test("a careful crew of " .. players .. " manages part B: the frozen kid, the pump, the flat tire", function()
			local frozen, warm, late, sign, gas, spill, broken, fixed = 0, 0, 0, 0, 0, 0, 0, 0
			-- the pump and the tire on the first trips, the frozen kid from its own first trip on
			for seed = 1, if players <= 2 then 18 else 12 do
				Crews.play({
					bus = Plain.BusPlan,
					sample = Plain.Sample.plan,
					styles = table.create(players, "careful"),
					trips = if seed <= 7 then 5 else 3,
					seed = seed * 53 + players * 7,
					from = if seed <= 7 then 1 else Tune.FROZEN_FROM,
					new = seed <= 7,
					hear = function(e, run)
						local topic, d = e[1], e[2]
						frozen += if topic == "frozen" then 1 else 0
						warm += if topic == "thaw" and not d.late then 1 else 0
						late += if topic == "thaw" and d.late then 1 else 0
						sign += if topic == "station" and d.step == "sign" then 1 else 0
						gas += if topic == "station" and d.step == "in" then 1 else 0
						spill += if topic == "station" and d.step == "spill" then 1 else 0
						broken += if topic == "broken" and d.on then 1 else 0
						fixed += if topic == "broken" and not d.on and run.trip.phase ~= "workshop" then 1 else 0
					end,
				})
			end
			local who = players .. " players: "
			-- For two, 61 % of 59 are warmed and the others are home before the clock is over: their mother has a blanket.
			-- None of the 59 became a block of ice
			t.ok(frozen >= 4 and warm / frozen >= 0.35, who .. "warmed " .. warm .. " of " .. frozen)
			t.ok(late / frozen <= 0.25, who .. "too late for " .. late .. " of " .. frozen)
			t.ok(sign >= 10 and gas / sign >= 0.25, who .. "turned in at " .. gas .. " of " .. sign)
			t.ok(spill / math.max(gas, 1) <= 0.3, who .. "spilled " .. spill .. " of " .. gas)
			t.ok(broken >= 7 and fixed / broken >= 0.4, who .. "repaired " .. fixed .. " of " .. broken)
		end)
	end
end
