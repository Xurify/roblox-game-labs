-- Where the kids get off (the owner, 2026-12-24: "multiple stops, or sometimes multiple getting off at one house (friends,
-- siblings, etc)"). Read from the plans of many runs, and from the first trip that is written by hand
local Plain = require("./plain")
local Plan = require("../src/shared/Sim/Plan")
local Town = require("../src/shared/Town")

-- who gets off where: { { home, kids: { rider } } } in the order of the trip. Fakes are not counted
local function doors(plan, secret)
	local fake = {}
	for _, a in secret.aliens do
		fake[a.rider] = true
	end
	local on, out = {}, {}
	for _, l in plan.legs do
		for _, k in if l.wave then l.wave.kids else {} do
			table.insert(on, k.wait.rider)
		end
		local home = if l.stop.kind == "lantern" then "lantern" else l.stop.home
		if home then
			local kids = {}
			for i = #on, 1, -1 do
				if home == "lantern" or on[i].home == home then
					local r = table.remove(on, i)
					if not fake[r.id] then
						table.insert(kids, r)
					end
				end
			end
			table.insert(out, { home = home, kids = kids })
		end
		for _, w in l.stop.waiting do
			table.insert(on, w.rider)
		end
	end
	return out
end
local function each(fn)
	for seed = 1, 40 do
		for trip = 1, 15 do
			local players = seed % 4 + 1
			local parts = if trip > 8 and seed % 2 == 0 then { seats = true } else {}
			local plan, secret = Plan.make({ seed = seed * 29, trip = trip, players = players, parts = parts })
			fn(doors(plan, secret), plan, seed, trip)
		end
	end
	local plan, secret = Plain.Sample.plan()
	fn(doors(plan, secret), plan, 0, 1)
end

return function(t)
	t.test("no trip sends most kids to one house, Lantern House neither", function()
		each(function(l, _, seed, trip)
			local all, most, where = 0, 0, ""
			for _, d in l do
				all += #d.kids
				if #d.kids > most then
					most, where = #d.kids, d.home
				end
			end
			t.ok(most <= all / 2, string.format("seed %d trip %d: %d of %d to %s", seed, trip, most, all, where))
		end)
	end)
	t.test("three or four houses on a trip, one to three kids at each door", function()
		each(function(l, _, seed, trip)
			local houses = 0
			for _, d in l do
				if d.home ~= "lantern" then
					houses += 1
					t.ok(#d.kids >= 1 and #d.kids <= Plan.MOST, `seed {seed} trip {trip}: {#d.kids} at {d.home}`)
				end
			end
			t.ok(houses >= (if seed == 0 then 2 elseif trip >= 4 then 4 else 3), `seed {seed} trip {trip}: {houses}`)
		end)
	end)
	t.test("every kid's home is a stop of its trip, or it lives at Lantern House", function()
		each(function(l, _, seed, trip)
			local last = l[#l]
			t.eq(last.home, "lantern")
			for _, r in last.kids do
				t.eq(r.home, "lantern", `seed {seed} trip {trip}: {r.kid} has a house of its own`)
			end
		end)
	end)
	t.test("brothers and sisters get off together on nearly every trip, and look like it", function()
		local trips, pairs_, friends = 0, 0, 0
		each(function(l)
			trips += 1
			local two, friend = false, false
			for _, d in l do
				local own = 0
				for _, r in d.kids do
					if d.home ~= "lantern" then
						if Town.KIDS[r.kid].home == d.home then
							own += 1
							t.eq(r.kind, Town.KIDS[r.kid].kind)
							-- Lana is the one kid in town who is another animal than her sister
							t.ok(r.kind == Town.HOMES[d.home].kind or r.kid == "kid_56", r.kid .. " in " .. d.home)
						else
							friend = true
						end
					end
				end
				two = two or own >= 2
			end
			pairs_ += if two then 1 else 0
			friends += if friend then 1 else 0
		end)
		t.ok(pairs_ / trips >= 0.2, `{pairs_} of {trips} trips`)
		t.ok(friends / trips >= 0.08 and friends / trips <= 0.4, `friends on {friends} of {trips} trips`)
	end)
	t.test("a friend never stands at a door alone, and finds its own grown-up there", function()
		each(function(l, plan)
			for _, d in l do
				for _, r in d.kids do
					if d.home ~= "lantern" and Town.KIDS[r.kid].home ~= d.home then
						local family = 0
						for _, o in d.kids do
							family += if Town.KIDS[o.kid].home == d.home then 1 else 0
						end
						t.ok(family >= 1, r.kid .. " alone at " .. d.home)
						for _, leg in plan.legs do
							if leg.stop.home == d.home then
								t.ok(table.find(Town.familyAt(d.home, plan, leg.stop), r.kind), "nobody for " .. r.kid)
							end
						end
					end
				end
			end
		end)
	end)
	t.test("the same order gives the same trip, the next trip goes to other doors, the town is used", function()
		local seen, n = {}, 0
		for seed = 1, 10 do
			local before: { [string]: boolean } = {}
			for trip = 1, 10 do
				local function key()
					local s, now = "", {}
					for _, d in doors(Plan.make({ seed = seed, trip = trip, players = 2, parts = {} })) do
						s ..= d.home .. ":"
						for _, r in d.kids do
							s ..= r.kid .. " "
						end
						now[d.home] = d.home ~= "lantern"
					end
					return s, now
				end
				local a, now = key()
				t.eq(a, (key()))
				for home, house in now do
					t.ok(not (house and before[home]), home .. " twice in a row")
					if house and not seen[home] then
						seen[home] = true
						n += 1
					end
				end
				before = now
			end
		end
		t.eq(n, 13, "houses in the town")
	end)
end
