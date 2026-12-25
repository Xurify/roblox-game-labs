--!nocheck
-- The rule "each help works alone, both together are fast" for every job that is held (Sim/Both, docs/what-connects.md).
local Plain = require("./plain")
local P = Plain.BusPlan
local Both = require("../src/shared/Sim/Both")
local Crews = require("../src/shared/Sim/Crews")
local Trip = require("../src/shared/Sim/Trip")
local Tune = require("../src/shared/Sim/Tune")

local DT = 0.05
local function new(n)
	local plan, secret = Plain.Sample.plan()
	local crew = {}
	for u = 1, n do
		table.insert(crew, { user = u, animal = "bear", stripe = 1, at = P.IN, inside = true })
	end
	local trip = Trip.new(plan, secret, crew, { bus = P, now = 10, seed = 5, parts = {}, small = {} })
	trip.wantAt, trip.leg, trip.phase = math.huge, 1, "road"
	trip.troubleDone, trip.dangerDone = true, true
	trip.riders, trip.driverAt = {}, 0
	trip.riders[90] = {
		rider = { id = 90, kid = "kid_01", kind = "hare", look = 1, home = "fam_01" },
		seat = 6,
		mood = 0.7,
		since = 0,
		busy = 0,
	}
	return trip
end
local function here(trip, at, users)
	for u = 1, users do
		trip:place(u, if type(at) == "function" then at(u) else at)
	end
end
-- how long until done(trip) is true, with so many paws on it
local function long(trip, users, job, done)
	for u = 1, users do
		trip:act(u, "hold", if type(job) == "function" then job(u) else job, true)
	end
	for i = 1, 900 do
		trip:step(DT)
		if done(trip) then
			return i * DT
		end
	end
	return math.huge
end
local function wants(what)
	return function(trip)
		trip.riders[90].want, trip.riders[90].since = what, trip.t
		return P.SEATS[6].at.Position, "kid:90", function(x)
			return x.riders[90].want == nil
		end
	end
end
local function trouble(id)
	return function(trip)
		trip.phase, trip.work = "trouble", { id = id, done = 0 }
		local ends = P.FIX[id] or P.HANDLES
		local function n(u)
			return (u - 1) % 2 + 1
		end
		return function(u)
			return ends[n(u)]
		end, function(u)
			return "work:" .. n(u)
		end, function(x)
			return x.work == nil or x.work.done >= 1
		end
	end
end
-- name, seconds for one alone (from Tune), how it is set up
local JOBS = {
	{ "scared kid", Tune.SIT, wants("scared") },
	{
		"puddle",
		2.2,
		function(trip)
			trip.mess = { { id = 1, at = P.stand(P.SEATS[6].at.Position) } }
			return trip.mess[1].at, "mess:1", function(x)
				return #x.mess == 0
			end
		end,
	},
	{
		"dirt from the last trip",
		Tune.MESS.PAWS_ONLY * Tune.MESS.DRIED,
		function(trip)
			local at = P.stand(P.SEATS[6].at.Position)
			trip.mess = { { id = 500, at = at, what = "crumbs", old = true } }
			return at,
				"mess:500",
				function(x)
					for _, m in x.mess do
						if m.id == 500 then
							return false
						end
					end
					return true
				end
		end,
	},
	{
		"leak",
		Tune.LEAK_FIX,
		function(trip)
			trip.leaks, trip.leakSince, trip.mode = { 1 }, { trip.t }, "boat"
			return P.LEAKS[1], "leak:1", function(x)
				return not table.find(x.leaks, 1)
			end
		end,
	},
	{ "tree", Tune.WORK, trouble("tree") },
	{ "mud", Tune.WORK, trouble("mud") },
	{ "tyre", Tune.FIX_TIME, trouble("tyre") },
	{ "steam", Tune.FIX_TIME, trouble("boil") },
	{ "headlamps", Tune.FIX_TIME, trouble("lamps") },
	{ "jammed door", Tune.FIX_TIME, trouble("door") },
	{
		"lamp",
		3,
		function(trip)
			trip.lamps[3], trip.relit = false, -99
			return P.LAMPS[3], "lamp:3", function(x)
				return x.lamps[3]
			end
		end,
	},
	{
		"fuse",
		Tune.FUSE_FIX,
		function(trip)
			trip.fuse = { rows = {} }
			return P.FUSE.Position, "fuse", function(x)
				return x.fuse == nil
			end
		end,
	},
	{
		"packed bag",
		Tune.STAY,
		function(trip)
			trip.packer, trip.riders[90].arms = 90, -1
			return P.IN, "stay:90", function(x)
				return x.packer == nil
			end
		end,
	},
	{
		"song",
		Tune.SING,
		function()
			return P.SEATS[6].at.Position, "sing", function(x)
				return x.sung == x.leg
			end
		end,
	},
}

return function(t)
	t.test("every long job: as long as ever for one alone, half of it for two, no faster for three", function()
		for _, j in JOBS do
			local took = {}
			for n = 1, 3 do
				local trip = new(n)
				local at, job, done = j[3](trip)
				here(trip, at, n)
				took[n] = long(trip, n, job, done)
			end
			t.near(took[1], j[2], DT * 2.1, j[1] .. " alone: " .. took[1])
			t.near(took[2], j[2] / 2, DT * 2.1, j[1] .. " for two: " .. took[2])
			t.near(took[3], took[2], DT * 1.1, j[1] .. " for three: " .. took[3])
		end
	end)
	t.test("a friend on the floor: two pull it up in half the time", function()
		local took = {}
		for n = 1, 2 do
			local trip = new(3)
			here(trip, P.SEATS[6].at.Position, 3)
			trip:test("courage", { 3, 200 })
			assert(trip.members[3].curled)
			took[n] = long(trip, n, "up:3", function(x)
				return not x.members[3].curled
			end)
		end
		t.near(took[1], Tune.GET_UP, DT * 2)
		t.near(took[2], Tune.GET_UP / 2, DT * 2)
	end)
	t.test("whoever helps never makes it slower: a bare paw beside the mop", function()
		local took = {}
		for n = 1, 2 do
			local trip = new(2)
			local at = P.stand(P.SEATS[6].at.Position)
			trip.mess = { { id = 1, at = at } }
			here(trip, at, 2)
			trip.members[1].item = "mop"
			took[n] = long(trip, n, "mess:1", function(x)
				return #x.mess == 0
			end)
		end
		t.ok(took[1] <= 1 + DT * 2, "the mop alone: " .. took[1])
		t.ok(took[2] < took[1] * 0.8, "with a friend " .. took[2] .. ", alone " .. took[1])
	end)
	local function fire(n)
		local trip = new(n)
		trip.danger = { id = "fire", since = trip.t, step = "here", slow = 0, at = P.TEA.Position }
		here(trip, P.TEA.Position, n)
		return trip
	end
	local function out(trip)
		return trip.danger == nil
	end
	t.test("fire: a friend with empty paws holds the hose, but only while it sprays", function()
		local one = fire(1)
		one.members[1].item, one.members[1].itemId = "extinguisher", 101
		t.near(long(one, 1, "fire", out), Tune.SPRAY, DT * 2)
		local two = fire(2)
		two.members[1].item, two.members[1].itemId = "extinguisher", 101
		local took = long(two, 2, "fire", out)
		t.ok(took < Tune.SPRAY * 0.6 and took > Tune.SPRAY * 0.4, "for two " .. took)
		t.eq(two.stats.pranks, 0, "whoever holds the hose stays clean")
		-- without the extinguisher nothing happens
		local bare = fire(2)
		t.eq(long(bare, 2, "fire", function(x)
			return x.danger == nil or x.t > 15
		end) > 4.9, true)
		t.ok(bare.danger, "it still burns")
		-- the one with the extinguisher lets go
		local alone = fire(2)
		alone.members[1].item, alone.members[1].itemId = "extinguisher", 101
		alone:act(1, "hold", "fire", true)
		alone:act(2, "hold", "fire", true)
		for _ = 1, 6 do
			alone:step(DT)
		end
		alone:act(1, "hold", "fire", false)
		local k = alone.holds.fire.done
		for _ = 1, 20 do
			alone:step(DT)
		end
		t.near(alone.holds.fire.done, k, 1e-6, "it does not go on by itself")
	end)
	t.test("both names are told, so that both figures work on it", function()
		local trip = new(2)
		trip.riders[90].want = "scared"
		here(trip, P.SEATS[6].at.Position, 2)
		trip:act(1, "hold", "kid:90", true)
		trip:act(2, "hold", "kid:90", true)
		local by
		for _, e in trip:step(DT) do
			by = if e[1] == "work" then e[2].by else by
		end
		t.eq(#by, 2)
	end)
	t.test("the best two count", function()
		local by, rate = Both.rate({ { user = 3, seconds = 4 }, { user = 1, seconds = 2 }, { user = 2, seconds = 1 } })
		t.eq(table.concat(by, " "), "2 1")
		t.near(rate, 1.5, 1e-9)
		t.eq(#Both.rate({}), 0)
	end)
	t.test("simulated friends lend a paw", function()
		local two, hose = 0, 0
		-- about every second run has two at the hose
		for seed = 1, 20 do
			if two > 0 and hose > 0 then
				break
			end
			local at = -1
			Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				styles = { "careful", "careful", "careful", "careful" },
				trips = 2,
				from = 6,
				seed = seed * 37,
				each = function(run)
					local trip = run.trip
					if trip.phase == "road" and trip.leg ~= at and trip.t - trip.since > 8 and not trip.danger then
						at = trip.leg
						trip:test("danger", "fire")
					end
				end,
				hear = function(e)
					if e[1] == "work" and #e[2].by >= 2 and e[2].job ~= "work" then
						two += 1
						hose += if e[2].job == "fire" then 1 else 0
					end
				end,
			})
		end
		t.ok(two > 0, "two on one job")
		t.ok(hose > 0, "two at the hose")
	end)
end
