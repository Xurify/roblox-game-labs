--!nocheck
-- The Buckleys from the farm on Apple Hill: Elfi, her big sister Josie, and Benno, who is missing (docs/kyuti-story.md).
local fs = require("@lune/fs")
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Follow = require("../src/shared/Sim/Follow")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Town = require("../src/shared/Town")
local Words = require("../src/shared/Words")

local ELFI, BENNO, JOSIE = "kid_57", "kid_58", "kid_59"
local function make(seed, trip, more)
	local o =
		{ seed = seed * 13, trip = trip, players = seed % 4 + 1, parts = if trip > 8 then { seats = true } else {} }
	for k, v in more or {} do
		o[k] = v
	end
	return Plan.make(o)
end
-- every kid a plan speaks of: who waits, whose card is held up, who lies in the storm, whom a danger or a fake has picked
local function named(value, fn)
	if type(value) == "string" then
		if string.match(value, "^kid_%d+$") then
			fn(value)
		end
	elseif type(value) == "table" then
		for _, v in value do
			named(v, fn)
		end
	end
end
-- a crew of two on the road with nobody on board
local function road(seed, trip)
	local run = Run.new({ bus = Plain.BusPlan, sample = Plain.Sample.plan, seed = seed, now = 0 })
	for n = 1, 2 do
		local data = Profile.new()
		data.trips = 3
		run:join(-n, data)
		run:place(-n, Plain.BusPlan.DRIVER.Position)
	end
	run:begin(1)
	run.number = trip
	run:prepare()
	run:act(-1, "wheel", true)
	for _ = 1, 20 do
		run:step(0.1)
	end
	return run
end
local function sister(run, kid)
	for _, r in run.trip.riders do
		if r.rider.kid == kid then
			return r
		end
	end
	return nil
end

return function(t)
	t.test("the numbers of the Kyutis stay free, and the Buckleys have theirs", function()
		for n = 53, 56 do
			local kid = Town.KIDS["kid_" .. n]
			t.ok(not kid or kid.home == "fam_16", "kid_" .. n .. " belongs to the Kyutis")
		end
		t.eq(Town.KIDS.kid_52.home, "lantern")
		for _, id in { ELFI, BENNO, JOSIE } do
			t.eq(Town.KIDS[id].home, "fam_17", id)
			t.eq(Town.KIDS[id].kind, "cow", id)
		end
		t.eq(Words.get("fam_17"), "Buckley family")
		t.eq(Words.get(ELFI) .. " " .. Words.get(BENNO) .. " " .. Words.get(JOSIE), "Elfi Benno Josie")
	end)
	t.test("Benno is nowhere on a trip before trip 21 of a crew, and rides after it", function()
		local late, sisters = 0, 0
		for seed = 1, 150 do
			for trip = 1, 28 do
				local plan, secret = make(seed, trip)
				named({ plan, secret }, function(kid)
					if kid == BENNO then
						t.ok(trip > 20, `seed {seed}, trip {trip}`)
						late += 1
					elseif kid == ELFI or kid == JOSIE then
						sisters += 1
					end
				end)
			end
		end
		t.ok(late > 50, "after trip 20 he rides: " .. late)
		t.ok(sisters > 1000, "his sisters ride all along: " .. sisters)
		t.ok(not Town.rides(BENNO, 20) and Town.rides(BENNO, 21) and Town.rides(ELFI, 1), "the flag")
	end)
	t.test("while the crew brings him home he does not open the door as well", function()
		local home = 0
		for seed = 1, 200 do
			local plan = make(seed, 21)
			plan.town = { sill = 1, away = BENNO }
			local who = Town.little("fam_17", plan, seed)
			t.ok(not who or who.kid ~= BENNO, `seed {seed}: two of him`)
			plan.town = { sill = 1 }
			who = Town.little("fam_17", plan, seed)
			home += if who and who.kid == BENNO then 1 else 0
		end
		t.ok(home > 20, "and later he does: " .. home)
	end)
	t.test("nor does he stand in the door at home before that", function()
		local seen, nobody = {}, 0
		for seed = 1, 300 do
			for _, trip in { 3, 12, 20 } do
				local plan = make(seed, trip)
				local who = Town.little("fam_17", plan, seed)
				if who then
					t.ok(who.kid ~= BENNO, `seed {seed}, trip {trip}`)
					seen[who.kid] = true
					for _, l in plan.legs do
						for _, w in l.stop.waiting do
							t.ok(w.rider.kid ~= who.kid, who.kid .. " is on the bus and at home")
						end
					end
				else
					t.eq(who, false, "nobody, not anybody")
					nobody += 1
				end
			end
		end
		t.ok(seen[ELFI] and seen[JOSIE] and nobody > 0, "one sister, the other, or none")
		t.eq(Town.little("fam_01", make(1, 3), 1), nil, "every other family as before")
		-- no other cow may look like him either: his fur is in his own row only
		local text = fs.readFile("src/client/Folk/Kids/Cow.luau")
		local rows = {}
		for row in string.gmatch(string.match(text, "local LOOKS.-= {(.-)\n}"), "{ ([^{}]+) }") do
			table.insert(rows, row)
		end
		local his = (58 * 7 + 3 - 1) % #rows + 1
		for n, row in rows do
			t.eq(string.sub(row, 1, 1) == "2", n == his, "fur 2 in row " .. n)
		end
	end)
	t.test("Elfi and Josie sit side by side whenever both ride, also on a full bus", function()
		local both, moved = 0, 0
		for seed = 1, 26 do
			for _, from in { 1, 6 } do
				local last, hadFake
				local apart = 0
				Crews.play({
					bus = Plain.BusPlan,
					sample = Plain.Sample.plan,
					styles = { "careful", "careful" },
					trips = 2,
					seed = seed * 77,
					from = from,
					new = false,
					hear = function(e)
						moved += if e[1] == "seat" and e[2].over then 1 else 0
					end,
					each = function(run)
						local at, twice, taken = {}, false, {}
						for _, r in run.trip.riders do
							t.ok(not taken[r.seat], "two kids on seat " .. r.seat)
							taken[r.seat] = true
							if r.rider.kid == ELFI or r.rider.kid == JOSIE then
								twice = twice or at[r.rider.kid] ~= nil
								at[r.rider.kid] = r.seat
							end
						end
						-- With a fake that looks like one of them on board, that one may have the place. Once it is gone they
						-- have to find each other as soon as nobody needs anything and a place is free
						local calm = run.trip.phase == "road" and not run.trip.waving and not run.trip.danger
						if at[ELFI] and at[JOSIE] and not twice then
							both += if last ~= run.trip then 1 else 0
							last = run.trip
							local beside = (at[ELFI] - 1) // 2 == (at[JOSIE] - 1) // 2
							-- something lies beside one of them and no bench is empty: nobody sits on a thing
							local lies = run.trip:lies()
							for _, n in { at[ELFI], at[JOSIE] } do
								beside = beside or lies[if n % 2 == 1 then n + 1 else n - 1] ~= nil
							end
							apart = if beside then 0 elseif calm then apart + 0.1 else apart
							t.ok(
								beside or hadFake == run.trip,
								`seed {seed}: seats {at[ELFI]} and {at[JOSIE]}, and no fake`
							)
							t.ok(apart < 25, `seed {seed}: {apart} s apart`)
						elseif twice then
							hadFake = run.trip
						end
					end,
				})
			end
		end
		t.ok(both >= 15, "both rode on " .. both .. " trips")
	end)
	t.test("a fake had the place beside Elfi: when it is gone, one of the sisters comes over", function()
		local run = road(6, 4)
		local trip = run.trip
		table.clear(trip.riders)
		for id, q in { [801] = { ELFI, 3 }, [802] = { JOSIE, 9 }, [803] = { JOSIE, 4 } } do
			local rider = { id = id, kid = q[1], kind = "cow", look = 1, home = "fam_17" }
			trip.riders[id] = { rider = rider, seat = q[2], mood = 0.7, since = 0, busy = 0 }
		end
		trip.wantAt = math.huge
		trip:step(0.1)
		t.eq(trip.riders[802].seat, 9, "the place is taken")
		trip.riders[803] = nil
		trip:step(0.1)
		t.eq((trip.riders[801].seat - 1) // 2, (trip.riders[802].seat - 1) // 2)
	end)
	t.test("on a full bus somebody moves over, and nobody loses a seat", function()
		local run = road(3, 4)
		local trip = run.trip
		table.clear(trip.riders)
		-- twelve seats: Elfi on 1, a hare beside her, only seat 12 is free
		local function sit(kid, seat)
			local id = 700 + seat
			local home = Town.KIDS[kid]
			trip.riders[id] = {
				rider = { id = id, kid = kid, kind = home.kind, look = 1, home = home.home },
				seat = seat,
				mood = 0.7,
				since = 0,
				busy = 0,
			}
		end
		sit(ELFI, 1)
		for seat = 2, 11 do
			sit(string.format("kid_%02d", seat + 8), seat)
		end
		local events = {}
		t.ok(trip:test("buckleys"), "Josie gets on")
		for _, e in trip:step(0.1) do
			events[e[1]] = if e[1] == "seat" then e[2] else nil
		end
		t.eq(sister(run, JOSIE).seat, 2)
		t.eq(sister(run, "kid_10").seat, 12, "the hare has the free seat now")
		t.eq(events.seat.id, 702)
		t.eq(events.seat.seat, 12)
		t.eq(events.seat.over, true, "it gets up and walks there")
	end)
	t.test(
		"Elfi says now and then that Nika stole it, Josie believes her at once, and Elfi's answer comes late",
		function()
			local told, quiet = 0, 0
			for seed = 1, 24 do
				local run = road(seed, 4)
				local trip = run.trip
				trip.plan.trip = 10 -- before that Elfi has nothing to tell
				table.clear(trip.riders)
				t.ok(trip:test("buckleys"))
				local said = {}
				for _ = 1, 1400 do
					trip.dist, trip.lead, trip.wantAt = math.min(trip.dist, 400), 75, math.huge
					trip.danger, trip.troubleDone, trip.dangerDone = nil, true, true
					for _, e in trip:step(0.1) do
						if e[1] == "say" and string.find(e[2].line, "^k_[ej][lo][fs]i") then
							table.insert(said, { line = e[2].line, by = e[2].by, at = trip.t })
						end
					end
				end
				t.ok(#said >= 3, "they talk: " .. #said)
				local once = {}
				for i, s in said do
					t.ok(not once[s.line], "twice: " .. s.line)
					once[s.line] = true
					local who = trip.riders[s.by].rider.kid
					t.eq(string.find(s.line, "elfi", 1, true) ~= nil, who == ELFI, s.line .. " said by " .. who)
					if s.line == "k_elfi_01" then
						local josie, elfi = said[i + 1], said[i + 2]
						t.ok(
							josie and (josie.line == "k_josie_01" or josie.line == "k_josie_02"),
							"Josie stands up for her"
						)
						t.ok(elfi and elfi.line == "k_elfi_06", "Right.")
						t.ok(elfi.at - josie.at > josie.at - s.at, "it takes Elfi longer")
					end
				end
				told += if once.k_elfi_01 then 1 else 0
				quiet += if once.k_elfi_01 then 0 else 1
				t.ok(not once.k_josie_05, "no seat to save: Elfi sits there")
			end
			t.ok(told >= 4 and quiet >= 10, `once in a while: on {told} of 24 trips`)
		end
	)
	t.test("their lines are short, and a fake that copies them is not given away by a contraction", function()
		local n = 0
		for id, line in Words.LINE do
			if string.match(id, "^k_elfi_") or string.match(id, "^k_josie_") then
				n += 1
				local _, words = string.gsub(line, "%S+", "")
				t.ok(words <= 8, `{id}: {words} words`)
				t.ok(not string.find(line, "'"), id .. " has a contraction")
			end
		end
		t.eq(n, 14)
		-- the copy of a Buckley talks like one
		local run = road(5, 4)
		local trip = run.trip
		table.clear(trip.riders)
		trip:test("buckleys")
		for _, r in trip.riders do
			r.alien = { id = r.rider.id, mode = "kid", mischief = math.huge, eye = math.huge }
		end
		local said = 0
		for _ = 1, 600 do
			trip.dist, trip.lead, trip.wantAt = math.min(trip.dist, 400), 75, math.huge
			trip.danger, trip.troubleDone, trip.dangerDone = nil, true, true
			for _, e in trip:step(0.1) do
				said += if e[1] == "say" and string.find(e[2].line, "^k_[ej][lo][fs]i") then 1 else 0
			end
		end
		t.ok(said > 0, "it says something")
	end)
	t.test("tester panel: the walkie-talkie in one paw, in both, at the ear, and away again", function()
		local tester = fs.readFile("src/client/Tester.luau")
		for _, what in { "buckleys", "walkie", "farm" } do
			t.ok(string.find(tester, `"{what}" }`, 1, true), "no button " .. what)
		end
		local run = road(9, 4)
		local trip = run.trip
		table.clear(trip.riders)
		for _, want in { "carry", "hands", "ear", "none" } do
			t.ok(trip:test("walkie"))
			local told
			for _, e in trip:step(0.1) do
				if e[1] == "walkie" then
					told = e[2]
				end
			end
			local elfi = sister(run, ELFI)
			t.eq(elfi.walkie or "none", want)
			t.eq(told.id, elfi.rider.id)
			t.eq(told.how or "none", want)
			t.eq(told.play, if want == "ear" then "song" elseif want == "none" then nil else "crackle")
			-- whoever comes in now sees it as well, and so does whoever was there
			local state = trip:state(-1)
			local mine
			for _, r in state.riders do
				mine = if r.rider.kid == ELFI then r else mine
			end
			t.eq(mine.walkie, elfi.walkie)
			mine.walkie = nil
			Follow.hear(state, "walkie", told)
			t.eq(mine.walkie, elfi.walkie)
		end
	end)
end
