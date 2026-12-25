-- The Kellers, a family of sharks: they take the place of another fish family now and then, and nothing else changes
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
local NIKA, TAVI, BO = "kid_53", "kid_54", "kid_55"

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
-- the same trip in a town the Kellers never moved to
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
			-- the one question that is only asked for the Kellers: 1 or 2 out of 4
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
	t.test("the Kellers are three sharks who do not look alike", function()
		local looks = {}
		for _, kid in { NIKA, TAVI, BO } do
			t.eq(Town.KIDS[kid].kind, "shark")
			t.eq(Town.KIDS[kid].home, HOME)
			local look = (tonumber(string.sub(kid, 5)) * 7 + 3 - 1) % 6 + 1 -- Kids/Shark has six
			t.ok(not looks[look], kid .. " looks like its brother or sister")
			looks[look] = true
		end
		t.eq(Words.get(NIKA) .. Words.get(TAVI) .. Words.get(BO), "NikaTaviBo")
		t.eq(Words.get(HOME), "Keller family")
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
		local swaps = 0
		for seed = 1, 60 do
			for trip = 1, 30 do
				local new, old = make(seed, trip), without(seed, trip)
				local tag = `seed {seed} trip {trip}`
				t.eq(fish(new), fish(old), tag)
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
		t.ok(swaps > 100, swaps .. " trips with the Kellers")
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
			t.ok(string.find(line, "^fam_shk"), line .. " at the door of the Kellers")
		end
	end)
	t.test("the tester panel finds a trip that stops at their door, soon and from anywhere", function()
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
			until table.find(doors(run.trip.plan), HOME) or tries == 40
			t.ok(tries < 40, "not found")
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
end
