-- The first session of somebody new, and what 28 days bring: played by simulated crews with the real numbers
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Tune = require("../src/shared/Sim/Tune")

local function play(styles, seed, trips)
	local r
	local wheel, board, quiet, last = nil, nil, 0, 0
	r = Crews.play({
		bus = Plain.BusPlan,
		sample = Plain.Sample.plan,
		styles = styles,
		trips = trips,
		seed = seed,
		from = 1,
		new = true,
		hear = function(e, run)
			local k = e[1]
			if k == "wheel" then
				wheel = wheel or run.now
			elseif
				k == "care"
				or k == "boxed"
				or k == "off"
				or k == "board"
				or k == "ticket"
				or (k == "trouble" or k == "caught") and not e[2].on
				or k == "lamp" and e[2].on
				or k == "leak" and not e[2].open
			then
				-- something went well: a kid helped, on board, at home, an alien in the box, the tree out of the way, a leak corked, light again
				board = board or (if k == "board" then run.now else nil)
				quiet = math.max(quiet, run.now - last)
				last = run.now
			end
		end,
	})
	return r, wheel, board, quiet
end

-- what a trip pays when most of it goes well: from the plan, not from a guess
local function pays(trip: number, players: number, seed: number)
	local plan = Plan.make({ seed = seed, trip = trip, players = players, parts = {} })
	local kids, coins = {}, 0
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			table.insert(kids, w.rider.kid)
		end
		for _, k in if l.wave then l.wave.kids else {} do
			table.insert(kids, k.wait.rider.kid)
		end
		coins += if l.stop.kind == "rescue" then Tune.PAY.rescue else 0
	end
	return coins + 2 * Tune.PAY.box + math.floor((#kids - 2) * (Tune.PAY.kid + Tune.PAY.happy * 0.7)), kids
end

return function(t)
	t.test(
		"the first session: a job at once, a kid on board and an alien in the box early, never a minute without a success",
		function()
			local box, long = 0, 0
			for seed = 1, 6 do
				local r, wheel, board, quiet =
					play(if seed % 2 == 0 then { "careful" } else { "careful", "careful" }, seed * 41, 3)
				t.ok(wheel and wheel <= 10, "first job after " .. tostring(wheel))
				t.ok(board and board <= 45, "first kid after " .. tostring(board))
				-- over 48 sessions 7 have one stretch above 75 s (24 December 2026, before and after the change of the wishes),
				-- the longest 121 s. In six that makes one, by chance two
				long += if quiet > 75 then 1 else 0
				t.ok(quiet <= 125, "nothing nice for " .. quiet .. " s")
				t.ok(r.dead <= 45)
				box += if (r.firstBox and r.firstBox <= 90) or (r.firstStop and r.firstStop <= 90) then 1 else 0
				t.ok(
					r.seconds[1] >= 140 and r.seconds[1] <= (if seed % 2 == 0 then 300 else 240),
					"the first trip takes " .. r.seconds[1]
				)
			end
			t.ok(long <= 2, long .. " of 6 sessions with nothing nice for over 75 s")
			t.ok(box >= 5, "first fake stopped or boxed within 90 s in only " .. box .. " of 6")
		end
	)
	t.test("the first part after the first trip, then about one every second trip", function()
		local data = Profile.new()
		local bought, at = {}, {}
		for trip = 1, 12 do
			local coins, kids = pays((trip - 1) % 5 + 1, 2, trip)
			Profile.earn(data, coins, kids)
			for _, p in Profile.PARTS do
				if not p.small and p.id ~= "paint" and p.id ~= "floor2" and Profile.buy(data, p.id, Plan.ROUND) then
					table.insert(bought, p.id)
					table.insert(at, trip)
					break
				end
			end
		end
		t.ok(at[1] <= 2, "the first part after trip " .. tostring(at[1]))
		t.ok(#bought >= 5 and #bought <= 9, #bought .. " parts in 12 trips")
	end)
	t.test(
		"28 days: who plays 20 minutes a day still has something to reach, who plays 2 hours has it for 14 days",
		function()
			for _, who in { { 3, "casual" }, { 20, "heavy" } } do
				local data = Profile.new()
				local all, spent = nil, 0
				local met = {}
				for day = 1, 28 do
					for n = 1, who[1] do
						local trip = (n - 1) % 5 + 1
						local coins, kids = pays(trip, 2, day * 100 + n)
						Profile.earn(data, coins, kids)
						for _, kid in kids do
							met[kid] = true
						end
						for _, p in Profile.PARTS do
							if p.id ~= "paint" and not p.small and Profile.buy(data, p.id, Plan.ROUND) then
								spent += p.price
							end
						end
						t.ok(data.coins >= 0)
					end
					local open = 0
					for kid in met do
						open += if Profile.marks(data, kid) < #Profile.MARKS then 1 else 0
					end
					if open == 0 then
						all = all or day
					end
				end
				if who[2] == "heavy" then
					t.ok(not all or all > 14, "everything done on day " .. tostring(all))
				else
					t.eq(all, nil, "a next goal on day 28")
				end
				t.ok(spent > 2000)
			end
		end
	)
end
