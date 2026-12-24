-- What the plan maker promises: never the same twice in a row, never the same order in a stage, always a free seat, and every
-- word that is said exists. Measured over 30 trips of many runs
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Town = require("../src/shared/Town")
local Words = require("../src/shared/Words")

local function kind(l)
	return if l.wave
		then "wave"
		elseif l.change then "river"
		elseif l.danger then "danger"
		elseif l.trouble then "trouble"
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
			for seed = 1, 40 do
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
						-- the first and the last road are short and empty: nobody is on board
						for i = 3, #plan.legs - 1 do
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
end
