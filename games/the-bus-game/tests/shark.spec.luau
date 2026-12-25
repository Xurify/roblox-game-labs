-- The Kyutis, a family of sharks: they take the place of another fish family now and then, and nothing else changes
local fs = require("@lune/fs")
local Plain = require("./plain")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Rng = require("../src/shared/Sim/Rng")
local Run = require("../src/shared/Sim/Run")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Town = require("../src/shared/Town")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")

local P = Plain.BusPlan
local HOME = "fam_16"
local NIKA, TAVI, BO, LANA = "kid_53", "kid_54", "kid_55", "kid_56"

-- the town as it was when saves and looks began to hang on the numbers: home, kind, how many kids, in this order
local OLD = {
	{ "lantern", "hare fox hedgehog mouse owl cat frog duckling" },
	{ "fam_01", "hare hare hare" },
	{ "fam_02", "hedgehog hedgehog hedgehog" },
	{ "fam_03", "cat cat cat" },
	{ "fam_04", "mouse mouse mouse" },
	{ "fam_05", "owl owl" },
	{ "fam_06", "fox fox fox" },
	{ "fam_07", "duckling duckling duckling" },
	{ "fam_08", "frog frog frog" },
	{ "fam_09", "duckling duckling" },
	{ "fam_10", "goldfish goldfish goldfish" },
	{ "fam_11", "pufferfish pufferfish" },
	{ "fam_12", "seahorse seahorse" },
	{ "fam_13", "hare hare hare" },
	{ "fam_14", "fox fox fox" },
	{ "fam_15", "hedgehog hedgehog hedgehog" },
	{ "lantern", "hare hedgehog duckling" },
}

local function make(seed, trip)
	return Plan.make({ seed = seed * 37, trip = trip, players = seed % 4 + 1, parts = {}, road = "easy" })
end
-- the same trip in a town the Kyutis never moved to
local function without(seed, trip)
	local house, kids = Town.HOMES[HOME], {}
	for id, k in Town.KIDS do
		if k.home == HOME then
			kids[id] = k
		end
	end
	-- the house stays, so that Plan can look it up, but it is never picked: nobody lives there and the luck says no
	local chance = Rng.chance
	Town.HOMES[HOME] = nil
	for id in kids do
		Town.KIDS[id] = nil
	end
	local ok, plan = pcall(function()
		local wet = 0
		for _, h in Town.HOMES do
			wet += if h.wet then 1 else 0
		end
		Rng.chance = function(self, p)
			-- the one question that is only asked for the Kyutis: 1 or 2 out of 4
			if p == 1 / (wet + 1) or p == 2 / (wet + 1) then
				local before = chance(self, p)
				return before and false
			end
			return chance(self, p)
		end
		return (make(seed, trip))
	end)
	Rng.chance = chance
	Town.HOMES[HOME] = house
	for id, k in kids do
		Town.KIDS[id] = k
	end
	assert(ok, plan)
	return plan
end
local function everybody(plan)
	local list = {}
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			table.insert(list, w)
		end
		for _, k in l.wave and l.wave.kids or {} do
			table.insert(list, k.wait)
		end
	end
	return list
end
local function fish(plan)
	local n = 0
	for _, w in everybody(plan) do
		n += if Town.FISH[w.rider.kind] then 1 else 0
	end
	return n
end
local function doors(plan)
	local list = {}
	for _, l in plan.legs do
		if l.stop.home then
			table.insert(list, l.stop.home)
		end
	end
	return list
end

-- a crew of two on the road, with these kids in seats 3, 4, 5 ...
local function riding(kids, fake)
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = 7, now = 0 })
	for n = 1, 2 do
		local data = Profile.new()
		data.trips, data.reached = 12, 11
		run:join(-n, data)
		run:place(-n, P.DRIVER.Position)
	end
	run:begin(13)
	run:act(-1, "wheel", true)
	for _ = 1, 20 do
		run:step(0.1)
	end
	local tr = run.trip
	assert(tr.phase == "road")
	table.clear(tr.riders)
	local out = {}
	for i, kid in kids do
		local info = Town.KIDS[kid]
		local r = {
			rider = { id = 900 + i, kid = kid, kind = info.kind, look = 1, home = info.home },
			seat = 2 + i,
			mood = 0.7,
			since = 0,
			busy = 0,
			water = if Town.FISH[info.kind] then 3 else nil,
		}
		r.alien = if fake then { id = 900 + i, mode = "kid", mischief = math.huge, eye = math.huge } else nil
		tr.riders[900 + i] = r
		out[i] = r
	end
	tr.speech, tr.chatAt, tr.wantAt = tr.t, math.huge, math.huge
	return tr, out
end
-- into the middle of a storm wave where nobody stands outside, and somebody is about to want something
local function storm(tr)
	tr.plan.legs[tr.leg].wave = { from = 0, to = 1, kids = {} }
	tr.waving, tr.wantAt = true, tr.t - 1
	-- the crew has nothing else to do, or it would be spared a wish
	local jobs = Trip.openJobs
	Trip.openJobs = function()
		return 0
	end
	local heard = {}
	for _, e in tr:step(0.1) do
		if e[1] == "say" then
			heard[e[2].line] = e[2].by
		end
	end
	Trip.openJobs = jobs
	tr.wantAt = math.huge
	return heard
end
local function said(tr, steps, into)
	for _ = 1, steps do
		for _, e in tr:step(0.1) do
			if e[1] == "say" then
				into[e[2].line] = e[2].by
			end
		end
	end
	return into
end

return function(t)
	t.test("all 52 old kids keep their kind, their house and their look", function()
		local n = 0
		for _, row in OLD do
			for kind in string.gmatch(row[2], "%a+") do
				n += 1
				local id = string.format("kid_%02d", n)
				t.eq(Town.KIDS[id].kind, kind, id)
				t.eq(Town.KIDS[id].home, row[1], id)
			end
		end
		t.eq(n, 52)
		local seen = 0
		for seed = 1, 20 do
			for _, w in everybody((make(seed, 13))) do
				t.eq(w.rider.look, tonumber(string.sub(w.rider.kid, 5)) * 7 + 3, w.rider.kid)
				seen += 1
			end
		end
		t.ok(seen > 100, "riders seen")
	end)
	t.test("the Kyutis are three sharks who do not look alike", function()
		local looks = {}
		for _, kid in { NIKA, TAVI, BO } do
			t.eq(Town.KIDS[kid].kind, "shark")
			t.eq(Town.KIDS[kid].home, HOME)
			local look = (tonumber(string.sub(kid, 5)) * 7 + 3 - 1) % 3 + 1 -- Kids/Shark has three
			t.ok(not looks[look], kid .. " looks like its brother or sister")
			looks[look] = true
		end
		-- the client files cannot run here, so the colours are read as text: Nika purple, Tavi slate blue, Bo grey
		local text = fs.readFile("src/client/Folk/Kids/Shark.luau")
		local furs: { string } = {}
		for fur in string.gmatch(string.match(text, "colours = {(.-)\n\t},") :: string, 'fur = hex%("(%x+)"%)') do
			table.insert(furs, fur)
		end
		for kid, colour in { [NIKA] = "A497C6", [TAVI] = "7F9DB8", [BO] = "A3A3AE" } do
			t.eq(furs[(tonumber(string.sub(kid, 5)) * 7 + 3 - 1) % #furs + 1], colour, Words.get(kid))
		end
		t.eq(#furs, 3)
		t.eq(string.find(string.gsub(text, "no teeth", ""), "[Tt]ooth") or string.find(text, "FFFEF8"), nil, "no tooth")
		t.eq(Words.get(NIKA) .. Words.get(TAVI) .. Words.get(BO), "NikaTaviBo")
		t.eq(Words.get(HOME), "Kyuti family")
		t.eq(table.concat(Town.family(HOME, {}), " "), "shark", "who opens the door")
	end)
	t.test("their front door is under water, after they got on, and sometimes the bus stops there", function()
		local stops, rode = 0, 0
		for seed = 1, 60 do
			for trip = Tune.FISH_FROM, 15 do
				local plan = make(seed, trip)
				local on = {}
				local function up(w)
					if w.rider.home == HOME then
						on[w.rider.kid] = true
						rode += 1
					end
				end
				for _, l in plan.legs do
					for _, k in l.wave and l.wave.kids or {} do
						up(k.wait) -- in the storm before this stop
					end
					if l.stop.home == HOME then
						stops += 1
						t.eq(l.stop.level, "dive", `seed {seed} trip {trip}`)
						t.eq(l.stop.place, Town.HOMES[HOME].place)
						t.ok(next(on) ~= nil, `seed {seed} trip {trip}: nobody gets off there`)
					end
					for _, w in l.stop.waiting do
						up(w)
					end
				end
			end
		end
		t.ok(stops > 30 and rode > stops, stops .. " stops, " .. rode .. " kids")
	end)
	t.test("no trip has more fish than without them, and everybody else is the same", function()
		local swaps, lanas = 0, 0
		for seed = 1, 60 do
			for trip = 1, 30 do
				local new, old = make(seed, trip), without(seed, trip)
				local tag = `seed {seed} trip {trip}`
				-- Lana sits where a fish would have sat, but she is none
				local lana = 0
				for _, w in everybody(new) do
					lana += if w.rider.kid == LANA and not new.all then 1 else 0 -- (all: the trip of the hedgehogs)
				end
				lanas += lana
				t.eq(fish(new) + lana, fish(old), tag)
				t.ok(fish(old) == 0 or fish(new) > 0, tag .. ": no fish at all")
				local a, b = doors(new), doors(old)
				t.eq(#a, #b, tag)
				local gone = nil
				for i, home in a do
					if home ~= b[i] then
						t.eq(home, HOME, tag)
						t.ok(not gone and Town.HOMES[b[i]].wet, tag .. ": one house of fish")
						gone = b[i]
					end
				end
				swaps += if gone then 1 else 0
				local x, y = everybody(new), everybody(old)
				t.eq(#x, #y, tag)
				for i, w in x do
					if gone and Town.KIDS[y[i].rider.kid].home == gone then
						t.eq(Town.KIDS[w.rider.kid].home, HOME, tag)
					else
						t.eq(w.rider.kid, y[i].rider.kid, tag)
					end
				end
			end
		end
		t.ok(swaps > 100, swaps .. " trips with the Kyutis")
		t.ok(lanas > 30, lanas .. " times Lana")
	end)
	t.test("they ride from the same trip on as the other fish, and no more often than one of them", function()
		local rides, trips = {}, 0
		for seed = 1, 400 do
			for trip = 11, 15 do
				trips += 1
				for _, home in doors((make(seed, trip))) do
					if Town.HOMES[home].wet then
						rides[home] = (rides[home] or 0) + 1
					end
				end
			end
		end
		for _, home in { "fam_10", "fam_11", "fam_12" } do
			t.ok(rides[HOME] <= rides[home] * 1.12, `{rides[HOME]} against {rides[home]} of {home} in {trips}`)
			t.ok(rides[HOME] >= rides[home] * 0.88, `{rides[HOME]} against {rides[home]} of {home} in {trips}`)
		end
		for seed = 1, 60 do
			for trip = 1, 30 do
				if trip < Tune.FISH_FROM or SkyWay.covers(trip) then
					for _, w in everybody((make(seed, trip))) do
						t.ok(w.rider.kind ~= "shark", "a shark on trip " .. trip)
					end
				end
			end
		end
	end)
	t.test("a fake can be dressed as one of them, with the card rules of everybody", function()
		local n = 0
		for seed = 1, 200 do
			local plan, secret = make(seed, 13)
			for _, a in secret.aliens do
				for _, w in everybody(plan) do
					if w.rider.id == a.rider and w.rider.kind == "shark" then
						n += 1
						t.eq(Town.KIDS[w.rider.kid].home, HOME)
						t.eq(w.card.id, a.rider)
					end
				end
			end
		end
		t.ok(n > 5, n .. " fakes as sharks")
	end)
	t.test("every kind that rides is drawn everywhere", function()
		local where = {
			"src/client/Ui/Faces.luau",
			"src/client/Places/Kit/Pane.luau",
			"src/client/Plain/Folk.luau",
			"src/client/Crew/Paws.luau",
			"src/client/Folk/Fit.luau",
			"src/client/Folk/Costume.luau",
			"src/client/Folk/Audit.luau",
			"src/client/Folk/Grown/Parents.luau",
			"src/client/Ui/Stock.luau",
		}
		for _, file in where do
			local text = fs.readFile(file)
			for kind in Town.FISH do
				t.ok(
					string.find(text, kind, 1, true)
						or string.find(text, string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2)),
					kind .. " is missing in " .. file
				)
			end
		end
		for id, home in Town.HOMES do
			if not home.wet then
				continue
			end
			t.ok(
				string.find(
					fs.readFile("src/client/Places/Kit/Marks.luau"),
					"\n\t" .. home.mark .. " = function",
					1,
					true
				),
				home.mark .. " on the door of " .. id
			)
			t.ok(
				string.find(fs.readFile("src/client/Ui/Marks.luau"), "D.mark_" .. home.mark .. "(", 1, true),
				home.mark .. " on the screen"
			)
			t.ok(
				id == "lantern"
					or Town.HOMES[id].kind ~= "shark"
					or string.find(fs.readFile("src/client/Places/init.luau"), id .. " = ", 1, true),
				id .. " has a house"
			)
		end
	end)
	t.test("five lines for the kids and two for the door, and no fake is given away by one", function()
		local n = 0
		for _, id in { "f_nika_01", "f_nika_02", "f_tavi_01", "f_tavi_02", "f_bo_01", "fam_shk_01", "fam_shk_02" } do
			t.ok(Words.has(id), id)
			local text = Words.get(id)
			local _, words = string.gsub(text, "%S+", "")
			t.ok(words <= 8, text)
			t.ok(string.find(id, "^fam") or not string.find(text, "'", 1, true), text .. ": a fake never says it's")
			n += 1
		end
		t.eq(n, 7)
	end)
	t.test("quiet stretch: each says only its own lines, honest or fake", function()
		local OWN = { [NIKA] = "f_nika_01", [TAVI] = "f_tavi_02", [BO] = "f_bo_01" }
		for kid, own in OWN do
			for _, fake in { false, true } do
				local heard = {}
				for seed = 1, 30 do
					local tr = riding({ kid }, fake)
					tr.rng, tr.water, tr.mode, tr.chatAt = Rng.new(seed), "dive", "dive", tr.t
					said(tr, 6, heard)
				end
				t.ok(heard[own], `{kid} never says {own}, fake: {fake}`)
				for other, line in OWN do
					t.ok(other == kid or not heard[line], `{kid} says {line}`)
				end
				t.ok(not heard.f_tavi_01, "there is no thunder under water")
			end
		end
	end)
	t.test("a storm: somebody else is scared before Nika, and she offers her paw. Alone she is scared too", function()
		for _, fake in { false, true } do
			local offered, asked = 0, 0
			for seed = 1, 30 do
				local tr, r = riding({ NIKA, "kid_34" }, fake)
				tr.rng = Rng.new(seed)
				local heard = storm(tr)
				t.eq(r[1].want, nil, "Nika is brave")
				if r[2].want == "scared" then
					asked += 1
					offered += if heard.f_nika_02 == r[1].rider.id then 1 else 0
				end
			end
			t.ok(asked > 20 and offered == asked, `{offered} of {asked}, fake: {fake}`)
		end
		local tr, r = riding({ NIKA }, false)
		storm(tr)
		t.eq(r[1].want, "scared", "a job for the crew does not get lost")
	end)
	t.test("Nika's paw solves nothing: whoever is scared stays scared until the crew comes", function()
		local tr, r = riding({ NIKA, "kid_34" }, false)
		storm(tr)
		t.eq(r[2].want, "scared")
		said(tr, 100, {})
		t.eq(r[2].want, "scared")
	end)
	t.test("Tavi asks about the thunder when he is scared", function()
		local tr, r = riding({ TAVI, "kid_34" }, false)
		r[2].busy = math.huge
		local heard = storm(tr)
		t.eq(r[1].want, "scared")
		t.eq(heard.f_tavi_01, r[1].rider.id)
	end)
	t.test("at their door Bo is the first to be asleep, and their parents have words of their own", function()
		local slept, door, naps = {}, {}, 0
		for seed = 1, 40 do
			local tr, r = riding({ NIKA, TAVI, BO }, false)
			tr.rng, tr.lead = Rng.new(seed), 90
			local stop = tr.plan.legs[tr.leg].stop
			stop.kind, stop.home, stop.place = "home", HOME, Town.HOMES[HOME].place
			tr.troubleDone, tr.dangerDone = true, true
			tr.plan.legs[tr.leg].wave = nil
			tr.dist = Trip.length(tr) + 1
			local heard = said(tr, 90, {})
			for i, kid in { NIKA, TAVI, BO } do
				slept[kid] = (slept[kid] or 0) + (if r[i].want == "asleep" then 1 else 0)
			end
			local any = r[1].want == "asleep" or r[2].want == "asleep" or r[3].want == "asleep"
			naps += if any then 1 else 0
			for line in heard do
				if string.find(line, "^fam_") then
					door[line] = true
				end
			end
		end
		t.ok(naps > 5, naps .. " times somebody slept")
		t.eq(slept[BO], naps, "when anybody sleeps, Bo does")
		t.ok(slept[NIKA] < naps and slept[TAVI] < naps, "the others are awake now and then")
		t.ok(door.fam_shk_01 and door.fam_shk_02, "both lines")
		for line in door do
			t.ok(string.find(line, "^fam_shk"), line .. " at the door of the Kyutis")
		end
	end)
	-- ------------------------------------------------------------ Lana
	t.test("Lana is a hare, her sisters and brothers are sharks, and their one front door is under water", function()
		t.eq(Town.KIDS[LANA].kind, "hare")
		t.eq(Town.KIDS[LANA].home, Town.KIDS[NIKA].home, "Nika's sister")
		t.ok(Town.HOMES[Town.KIDS[LANA].home].wet, "under water")
		t.ok(not Town.FISH[Town.KIDS[LANA].kind], "no fish")
		t.eq(Words.get(LANA), "Lana")
		local own, stops = 0, 0
		for id, kid in Town.KIDS do
			if Town.HOMES[kid.home].wet and not Town.FISH[kid.kind] then
				own += 1
				t.eq(id, LANA)
			end
		end
		t.eq(own, 1)
		for seed = 1, 60 do
			for trip = 1, 30 do
				local plan = make(seed, trip)
				for i, l in plan.legs do
					for _, w in l.stop.waiting do
						if w.rider.kid ~= LANA or plan.all then
							continue
						end
						t.ok(trip >= Tune.FISH_FROM and not SkyWay.covers(trip), "trip " .. trip)
						t.eq(w.rider.kind, "hare")
						t.eq(w.rider.look, 395, "the look the owner picked")
						if w.rider.home == HOME then
							for j = i + 1, #plan.legs do
								local s = plan.legs[j].stop
								if s.home == HOME then
									stops += 1
									t.eq(s.level, "dive", `seed {seed} trip {trip}`)
								end
							end
						end
					end
				end
			end
		end
		t.ok(stops > 20, stops .. " times home")
	end)
	t.test("Lana never rides without Nika, nor does a fake Lana", function()
		local both, alone = 0, 0
		for seed = 1, 150 do
			for trip = Tune.FISH_FROM, 15 do
				local on = {}
				for _, w in everybody((make(seed, trip))) do
					on[w.rider.kid] = true
				end
				t.ok(not on[LANA] or on[NIKA], `seed {seed} trip {trip}`)
				both += if on[LANA] then 1 else 0
				alone += if on[NIKA] and not on[LANA] then 1 else 0
			end
		end
		t.ok(both > 40, both .. " trips with both")
		t.ok(both > alone, `{both} together, {alone} only Nika`)
	end)
	t.test("her card and her cap are those of the family, and a card with her name is honest at that door", function()
		local seen = 0
		for seed = 1, 100 do
			local plan, secret = make(seed, 13)
			local fake = {}
			for _, a in secret.aliens do
				fake[a.rider] = true
			end
			for _, w in everybody(plan) do
				if w.rider.kid == LANA and not fake[w.rider.id] then
					seen += 1
					t.eq(w.card.kid, LANA)
					t.ok(not w.card.line and not w.card.alive, "nothing odd on it")
					t.eq(w.card.home or HOME, w.rider.home)
				end
			end
		end
		t.ok(seen > 5, seen .. " cards")
	end)
	t.test("sharks open the door for Lana, and a friend still finds its own grown-up", function()
		local lana = { kid = LANA, kind = "hare", home = HOME }
		t.eq(table.concat(Town.family(HOME, { lana }), " "), "shark")
		local friend = { kid = "kid_09", kind = "hare", home = HOME }
		t.eq(table.concat(Town.family(HOME, { lana, friend }), " "), "shark hare")
	end)
	t.test("the small one in their door is one of them who does not ride today", function()
		local kinds, seen = {}, 0
		for seed = 1, 80 do
			local plan = make(seed, 13)
			local little = Town.little(HOME, plan, seed)
			assert(little, "nobody")
			seen += 1
			kinds[little.kind] = true
			t.eq(Town.KIDS[little.kid].home, HOME)
			for _, w in everybody(plan) do
				t.ok(w.rider.kid ~= little.kid, little.kid .. " is on the bus")
			end
		end
		t.ok(kinds.hare and kinds.shark, "sometimes Lana, sometimes a shark")
		t.eq(Town.little("fam_10", make(1, 13), 1), nil, "where all are the same nothing changes")
	end)
	-- the last stretch before a door
	local function lastRoad(kids, fake, home)
		local tr, r = riding(kids, fake)
		local l = tr.plan.legs[tr.leg]
		l.stop.kind, l.stop.home, l.stop.level, l.stop.place = "home", home, "dive", Town.HOMES[home].place
		l.wave, tr.troubleDone, tr.dangerDone, tr.lead = nil, true, true, 90
		return tr, r
	end
	local function bowlsIn(tr, steps, left)
		local list = {}
		for _ = 1, steps do
			tr.speed = 40
			if left then
				tr.dist = Trip.length(tr) - left * 40
			end
			for _, e in tr:step(0.1) do
				if e[1] == "bowl" then
					table.insert(list, e[2])
				end
			end
		end
		return list
	end
	t.test(
		"on the last stretch Lana puts on her bowl, once, and Nika beside her helps. A fake Lana does the same",
		function()
			for _, fake in { false, true } do
				local tr, r = lastRoad({ NIKA, LANA }, fake, HOME)
				t.eq(#bowlsIn(tr, 2, Tune.BOWL_ON + 6), 0, "not on the way")
				t.eq(r[2].bowl, nil)
				local list = bowlsIn(tr, 5, Tune.BOWL_ON - 3)
				t.eq(#list, 1, "once")
				t.eq(list[1].id, r[2].rider.id)
				t.eq(list[1].on, true)
				t.eq(list[1].by, r[1].rider.id, "Nika helps")
				t.eq(r[2].bowl, true)
				t.eq(r[1].bowl, nil, "Nika has water")
				for _, s in tr:state().riders do
					t.eq(s.bowl, if s.rider.kid == LANA then true else nil, "who joins late sees it")
				end
			end
		end
	)
	t.test("alone she does it herself, at another door she needs none, and if she stays on she takes it off", function()
		local tr, r = lastRoad({ "kid_34", TAVI, LANA }, false, HOME)
		local list = bowlsIn(tr, 5, Tune.BOWL_ON - 3)
		t.eq(#list, 1)
		t.eq(list[1].by, nil, "nobody beside her")
		-- the bus drives on with her
		r[3].rider.home = "fam_11"
		tr.dist = Trip.length(tr) + 1
		local off = 0
		for _ = 1, 900 do
			for _, d in bowlsIn(tr, 1) do
				off += if d.on == false then 1 else 0
			end
			if off > 0 then
				break
			end
		end
		t.eq(off, 1, "off again")
		t.eq(r[3].bowl, nil)
		local other = lastRoad({ NIKA, LANA }, false, "fam_10")
		t.eq(#bowlsIn(other, 5, Tune.BOWL_ON - 3), 0, "she does not get off here")
		local all, w = lastRoad({ NIKA, LANA }, false, HOME)
		w[2].rider.kind = "hedgehog"
		t.eq(#bowlsIn(all, 5, Tune.BOWL_ON - 3), 0, "on the trip of the hedgehogs nobody has one")
	end)
	t.test("a double that turns up at the door has the bowl too", function()
		local tr, r = lastRoad({ NIKA, LANA }, false, HOME)
		bowlsIn(tr, 5, Tune.BOWL_ON - 3)
		tr.phase = "stop"
		local a = { id = 77, turns = { "copy" }, turn = 0, mode = "own", at = P.SEATS[r[2].seat].at.Position }
		a.hops, a.mischief, a.eye, a.next = 0, math.huge, math.huge, 0
		Trip.become(tr, a)
		local copy = tr.riders[77]
		assert(copy, "no double")
		t.eq(copy.rider.kid, LANA, "it sits closest to her")
		t.eq(copy.bowl, true)
	end)
	-- the seats
	local function board(tr, kid, id)
		local info = Town.KIDS[kid]
		local rider = { id = id, kid = kid, kind = info.kind, look = 1, home = info.home }
		Trip.board(tr, { rider = rider, card = { id = id, kid = kid } }, "jump")
		return tr.riders[id]
	end
	t.test(
		"Nika and Lana sit side by side whenever two seats are free, whoever gets on first, honest or not",
		function()
			for seed = 1, 60 do
				local tr = riding({ "kid_34", "kid_09" }, false)
				tr.rng, tr.phase = Rng.new(seed), "stop"
				local stop = tr.plan.legs[tr.leg].stop
				local first, second = NIKA, LANA
				if seed % 2 == 0 then
					first, second = LANA, NIKA
				end
				local later = { rider = { id = 502, kid = second, kind = "", home = HOME }, card = {} }
				stop.waiting = { later }
				local a = board(tr, first, 501)
				-- three others get on in between: they leave the place free
				for i, kid in { "kid_12", "kid_18", "kid_41" } do
					board(tr, kid, 510 + i)
				end
				local b = board(tr, second, 502)
				t.eq((a.seat - 1) // 2, (b.seat - 1) // 2, `seed {seed}: {a.seat} and {b.seat}`)
			end
		end
	)
	t.test("nobody waits for a sister who does not come, and a full bus has a seat for her anyway", function()
		local tr = riding({ "kid_34" }, false)
		tr.phase = "stop"
		tr.plan.legs[tr.leg].stop.waiting =
			{ { rider = { id = 502, kid = LANA, kind = "hare", home = HOME }, card = {} } }
		local a = board(tr, NIKA, 501)
		local kids, n = {}, 0
		for id, k in Town.KIDS do
			if k.home ~= HOME and id ~= "kid_34" then
				table.insert(kids, id)
			end
		end
		table.sort(kids)
		while #Trip.openSeats(tr) > 1 do
			n += 1
			assert(board(tr, kids[n], 600 + n), "no seat")
		end
		t.eq((Trip.openSeats(tr)[1] - 1) // 2, (a.seat - 1) // 2, "her place is the last one that is free")
		assert(board(tr, kids[n + 1], 700), "the last seat is for whoever comes")
		t.eq(#Trip.openSeats(tr), 0)
	end)
	t.test("beside each other they never quarrel, want something less often, and nobody's wish gets lost", function()
		local function count(kids)
			local own, all, fights = 0, 0, 0
			for seed = 1, 400 do
				local tr, r = riding(kids, false)
				tr.rng = Rng.new(seed)
				-- Nika asks for water only: here it is about whatever a kid on land may want
				r[1].water, r[2].water = nil, nil
				tr.quiet, tr.wantAt = tr.t, tr.t - 1
				local jobs = Trip.openJobs
				Trip.openJobs = function()
					return 0
				end
				tr:step(0.1)
				Trip.openJobs = jobs
				own += if r[1].want or r[2].want then 1 else 0
				fights += if r[1].want == "fight" and r[1].with == r[2].rider.id then 1 else 0
				for _, o in r do
					all += if o.want then 1 else 0
				end
			end
			return own, all, fights
		end
		local own, all, fights = count({ NIKA, LANA, "kid_12", "kid_09", "kid_18", "kid_41" })
		local own2, all2, fights2 = count({ NIKA, "kid_10", "kid_12", "kid_09", "kid_18", "kid_41" })
		t.eq(fights, 0, "they are sisters")
		t.ok(fights2 > 5, fights2 .. " others quarrel")
		t.ok(own < own2 * 0.75, `{own} wishes of theirs, {own2} of two who are not sisters`)
		t.ok(all >= 400 and all2 >= 400, `{all} and {all2} wishes in 400 tries`)
	end)
	t.test("a storm: beside Nika Lana is brave too, as long as somebody else is there", function()
		for seed = 1, 30 do
			local tr, r = riding({ NIKA, LANA, "kid_34" }, false)
			tr.rng = Rng.new(seed)
			storm(tr)
			t.eq(r[1].want or r[2].want, nil, "both are calm")
			t.eq(r[3].want, "scared")
		end
		local tr, r = riding({ NIKA, LANA }, false)
		tr.rng = Rng.new(5)
		local heard = storm(tr)
		t.eq(r[2].want, "scared", "a job for the crew does not get lost")
		t.eq(heard.f_nika_02, r[1].rider.id, "Nika offers her paw")
	end)
	t.test("six lines for Lana and for the two together: hers, never those of a fish, honest or fake", function()
		local MINE = { "k_lana_01", "k_lana_02", "k_lana_03", "k_lana_04", "f_nika_03", "f_nika_04" }
		for _, id in MINE do
			t.ok(Words.has(id), id)
			local _, words = string.gsub(Words.get(id), "%S+", "")
			t.ok(words <= 8, Words.get(id))
			t.ok(not string.find(Words.get(id), "'", 1, true), id .. ": a fake never says it's")
		end
		for _, fake in { false, true } do
			local with, alone = {}, {}
			for seed = 1, 60 do
				for _, two in { true, false } do
					local tr, r = riding(if two then { NIKA, LANA } else { "kid_09", TAVI, LANA }, fake)
					tr.rng, tr.water, tr.mode, tr.chatAt = Rng.new(seed), "dive", "dive", tr.t
					for line, by in said(tr, 6, {}) do
						(if two then with else alone)[line] = true
						if by == r[if two then 2 else 3].rider.id then
							t.ok(string.find(line, "^k_lana"), "Lana says " .. line)
						end
					end
				end
			end
			for _, id in { "k_lana_01", "k_lana_02", "k_lana_03", "f_nika_03" } do
				t.ok(with[id], `{id} is never said, fake: {fake}`)
				t.eq(alone[id] == true, id == "k_lana_01", id .. " without Nika beside her")
			end
		end
	end)
	t.test("the tester panel finds a trip with both that stops at their door, soon and from anywhere", function()
		for start = 1, 20 do
			local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = start * 101, now = 0 })
			local data = Profile.new()
			data.trips, data.reached = 12, 11
			run:join(-1, data)
			run:begin(11)
			run.number = 13
			local tries = 0
			repeat
				tries += 1
				run.seed += 977
				run:prepare()
				local lana = false
				for _, l in run.trip.plan.legs do
					for _, w in l.stop.waiting do
						lana = lana or w.rider.kid == LANA
					end
				end
			until lana and table.find(doors(run.trip.plan), HOME) or tries == 120 -- as in server/Trip
			t.ok(tries < 120, "not found")
			t.eq(run.trip.plan.trip, 13)
		end
	end)
	t.test("the tester panel puts Nika on the bus, once, with a full bowl and the jug at the pump", function()
		local tr = riding({ "kid_34" }, false)
		tr.jug, tr.plan.guest = false, nil
		t.ok(tr:test("nika"))
		local n = 0
		for _, r in tr.riders do
			if r.rider.kid == NIKA then
				n += 1
				t.eq(r.rider.kind, "shark")
				t.eq(r.water, 3)
				t.eq(r.seat, 4, "beside somebody")
			end
		end
		t.eq(n, 1)
		t.ok(tr.jug and Town.wet(tr.plan), "server and screens both know of the jug")
		t.ok(not tr:test("nika"), "not twice")
	end)
	t.test("the tester panel puts Nika and Lana on one bench, and Lana's bowl on and off", function()
		local tr = riding({ "kid_34" }, false)
		t.ok(tr:test("sisters"))
		local by = {}
		for _, r in tr.riders do
			by[r.rider.kid] = r
		end
		t.eq((by[NIKA].seat - 1) // 2, (by[LANA].seat - 1) // 2, "side by side")
		t.eq(by[LANA].rider.look, 395)
		t.eq(by[LANA].water, nil, "she has no water")
		t.ok(not tr:test("sisters"), "not twice")
		t.ok(tr:test("airbowl"))
		t.eq(by[LANA].bowl, true)
		t.ok(tr:test("airbowl"))
		t.eq(by[LANA].bowl, nil)
	end)
end
