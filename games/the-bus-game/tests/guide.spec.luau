-- The next step (src/client/Ui/Guide): only the state decides, two times each, never during a danger
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Follow = require("../src/shared/Sim/Follow")
local Guide = require("../src/client/Ui/Guide")
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")

return function(t)
	local P = luau.load(fs.readFile("src/shared/BusPlan.luau"), {
		debugName = "BusPlan",
		environment = { CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2 },
	})()
	local function state(phase: string, o: any?): any
		local s: any = {
			phase = phase,
			leg = 1,
			lamps = { true, true, true, true, true, true, true, true, true, true },
			leaks = {},
			riders = {},
			crew = { { user = 1, inside = true, curled = false } },
			driver = nil,
		}
		for k, v in o or {} do
			s[k] = v
		end
		return s
	end
	t.test("in the workshop: get on the bus, then sit down and drive", function()
		t.eq(Guide.pick(state("workshop"), nil, 1, {}, P), "job_drive_off")
		local out = { { user = 1, inside = false, curled = false } }
		t.eq(Guide.pick(state("workshop", { crew = out }), nil, 1, {}, P), "job_board")
		t.eq(Guide.pick(state("workshop", { driver = 1 }), nil, 1, {}, P), nil)
	end)
	t.test("held by the storm: there is always one job named, and it is one that counts", function()
		local shut = {}
		for i = 1, 10 do
			shut[i] = { open = i == 4, curtain = false }
		end
		local rider = { rider = { id = 5 }, seat = 3, want = "scared", mood = 0.5 }
		t.eq(Guide.pick(state("caught", { windows = shut, riders = { [5] = rider } }), nil, 1, {}, P), "job_sit_beside")
		t.eq(Guide.pick(state("caught", { windows = shut }), nil, 1, {}, P), "act_window_shut")
		shut[4].open = false
		local dark = { true, true, false, true, true, true, true, true, true, true }
		t.eq(Guide.pick(state("caught", { windows = shut, lamps = dark }), nil, 1, {}, P), "act_relight")
	end)
	t.test("before the bus honks by itself the last seconds are shown, and why", function()
		local kid = { { rider = { id = 9 } } }
		local list = Guide.urgent(state("stop", { hurry = 100, waiting = kid }), 110, P, 1)
		t.eq(list[1].id, "urg_stop_wait")
		t.near(list[1].k, 0.5, 0.01)
		local out = { { user = 1, inside = false, curled = false } }
		t.eq(Guide.urgent(state("stop", { hurry = 200, waiting = {}, crew = out }), 205, P, 1)[1].id, "job_get_in")
		t.eq(#Guide.urgent(state("stop", { hurry = 300, waiting = {} }), 305, P, 1), 0)
	end)
	t.test("after two times it is known, but what holds up the whole trip is always said", function()
		local lamps = { lamps = { true, false }, driver = 2 }
		t.eq(Guide.pick(state("road", lamps), nil, 1, { job_relight = 2 }, P), nil)
		t.eq(Guide.pick(state("workshop"), nil, 1, { job_drive_off = 9 }, P), "job_drive_off")
	end)
	t.test("nothing is said during a danger or to somebody who is curled up", function()
		t.eq(Guide.pick(state("road", { danger = { id = "tapper" } }), nil, 1, {}, P), nil)
		t.eq(Guide.pick(state("road", { crew = { { user = 1, curled = true } } }), nil, 1, {}, P), nil)
	end)
	t.test("a cold kid: first to the blankets, with one in the paws to the kid", function()
		local riders = { { rider = { id = 4 }, seat = 5, mood = 0.6, want = "cold" } }
		local id, at = Guide.pick(state("road", { riders = riders, driver = 2 }), nil, 1, {}, P)
		t.eq(id, "job_blanket")
		t.eq(at, P.BLANKETS.Position)
		local me = { { user = 1, inside = true, curled = false, item = "blanket" } }
		local _, there = Guide.pick(state("road", { riders = riders, driver = 2, crew = me }), nil, 1, {}, P)
		t.eq(there, P.SEATS[5].at.Position)
	end)
	t.test("at a stop: the cards, and when all are in, on we go", function()
		local plan = { legs = { { stop = { kind = "school", waiting = { { rider = { id = 7 } } } } } } }
		t.eq(Guide.pick(state("stop"), plan, 1, {}, P), "job_let_on")
		local riders = { { rider = { id = 7 }, seat = 1, mood = 0.7 } }
		t.eq(Guide.pick(state("stop", { riders = riders }), plan, 1, {}, P), "job_drive_off")
	end)
	t.test("a kid at the door with a card still waits, also when the queue is empty", function()
		local plan = { legs = { { stop = { kind = "school", waiting = { { rider = { id = 7 } } } } } } }
		local at = { waiting = {}, spots = { { id = 7, spot = 1 } } }
		local id, where = Guide.pick(state("stop", at), plan, 1, {}, P)
		t.eq(id, "job_let_on")
		t.eq(where, P.CARD_SPOTS[1])
	end)
	t.test("every kind of trouble may come: a tree says where to work, nothing falls over", function()
		for _, id in { "tree", "mud", "tyre", "geese", "hole", "steam", "door", "headlamps" } do
			local step, at = Guide.pick(state("trouble", { work = { id = id, done = 0 } }), nil, 1, {}, P)
			if id == "tree" then
				t.eq(step, "job_clear_tree")
				t.eq(at, P.HANDLES[1])
			end
		end
	end)
	t.test("every wish, every lamp, every leak has a place in the real bus", function()
		for _, want in { "asleep", "scared", "cold", "thirsty", "hungry" } do
			for seat = 1, #P.SEATS do
				local riders = { { rider = { id = 4 }, seat = seat, mood = 0.05, want = want } }
				Guide.pick(state("road", { riders = riders }), nil, 1, {}, P)
				Guide.urgent(state("road", { riders = riders }), 5, P, 1)
			end
		end
		local lamps = { true, true, false }
		t.eq(Guide.pick(state("road", { lamps = lamps }), nil, 1, {}, P), "job_relight")
		for i = 1, #P.LEAKS do
			t.eq(#Guide.urgent(state("road", { leaks = { i } }), 5, P, 1), 1)
		end
		Guide.urgent(state("workshop"), 5, P) -- all dry again
	end)
	t.test("simulated crews ride twelve trips: the help has an answer for every state there is", function()
		local told: { [string]: boolean } = {}
		local alarms: { [string]: boolean } = {}
		for seed = 1, 4 do
			local n = 0
			Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 5,
				styles = if seed % 2 == 0 then { "careful", "idle" } else { "careful", "careful", "idle" },
				trips = 3,
				from = seed * 4 - 3,
				each = function(run)
					n += 1
					if n % 5 ~= 0 then
						return
					end
					local s = run.trip:state()
					for user = 1, 3 do
						local id, at = Guide.pick(s, run.trip.plan, user, {}, Plain.BusPlan)
						if id then
							told[id] = true
							t.ok(at ~= nil, id .. " has no place")
						end
					end
					for _, x in Guide.urgent(s, run.now or 0, Plain.BusPlan, 1) do
						alarms[x.id] = true
						t.ok(x.k == x.k and x.k >= 0 and x.k <= 1)
					end
				end,
			})
		end
		for _, id in { "job_let_on", "job_clear_tree", "job_cocoa", "job_blanket" } do
			t.ok(told[id], id .. " was never said")
		end
		Guide.urgent(state("workshop"), 5, P)
	end)
	t.test("urgent: at most three, the shortest time first, and a ring that runs out", function()
		local s = state("road", {
			danger = { id = "fire", at = 100 },
			leaks = { 2 },
			crew = { { user = 1, curled = false }, { user = 2, curled = true }, { user = 3, curled = true } },
		})
		local a = Guide.urgent(s, 100, P)
		t.eq(#a, 3)
		local b = Guide.urgent(s, 108, P)
		t.eq(b[1].id, "urg_friend_down")
		t.ok(b[1].k < 0.4 and b[1].k > 0, "eight of eleven seconds are gone")
		t.eq(#Guide.urgent(state("road"), 110, P), 0)
		t.eq(#Guide.urgent(state("road"), 110, P, 1, true), 1)
	end)
	t.test("a bus that stands still always says what to do, whatever broke", function()
		for id, want in
			{
				tree = "job_clear_tree",
				mud = "job_mud",
				tyre = "job_tyre",
				boil = "job_steam",
				lamps = "job_headlamps",
				door = "job_door",
			}
		do
			local s = state("trouble", { work = { id = id, done = 0 } })
			local job, at = Guide.pick(s, nil, 1, { [want] = 9 }, P)
			t.eq(job, want)
			t.ok(at ~= nil)
			s.work.done = 1
			t.eq(Guide.pick(s, nil, 1, {}, P), "job_drive_off")
		end
	end)
	t.test("gas: steer right, put it in, wait, take it out, drive on", function()
		local s = state("road", { driver = 1, station = { step = "sign" } })
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_petrol_turn")
		s = state("trouble", { work = { id = "petrol", done = 0 }, fuel = 20 })
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_nozzle")
		s.flow = true
		t.eq(Guide.pick(s, nil, 1, {}, P), nil, "it fills")
		s.fuel = 98
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_nozzle_out")
		s.flow, s.work.done, s.loo = false, 1, 4
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_knock")
		s.loo = nil
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_drive_off")
	end)
	t.test("a frozen kid: to the heater, and once it is ice out of the door", function()
		local kid: any = { rider = { id = 4 }, seat = 5, mood = 0.6, want = "frozen" }
		local s = state("road", { riders = { kid }, driver = 2 })
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_frozen")
		t.eq(Guide.urgent(s, 5, P, 1)[1].id, "urg_frozen")
		kid.arms = 1
		local _, at = Guide.pick(s, nil, 1, {}, P)
		t.eq(at, P.BLANKETS.Position)
		Follow.hear(s, "thaw", { id = 4, late = true })
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_ice")
		t.eq(#Guide.urgent(s, 6, P, 1), 0)
	end)
	t.test("what a screen knows of the kids stays what the server knows, through whole trips", function()
		local wishes, told = 0, {} :: { [string]: boolean }
		for seed = 1, 4 do
			local seen: any, trip: any = nil, nil
			local waits = 0
			Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 7,
				styles = { "careful", "careful", "idle" },
				trips = 2,
				from = seed * 4 - 3,
				each = function(run)
					if run.trip ~= trip then
						trip, seen = run.trip, run.trip:state()
						return
					end
					local s = trip:state()
					-- riders come and go in Ride itself; their wishes and arms are what Follow keeps
					local here: { [any]: any } = {}
					for _, r in seen.riders do
						here[r.rider.id] = r
					end
					local wrong: string? = nil
					for _, r in s.riders do
						local mine = here[r.rider.id]
						if mine then
							wishes += if r.want then 1 else 0
							if mine.want ~= r.want or (mine.up == true) ~= (r.up == true) then
								wrong =
									string.format("%s: %s, not %s", trip.phase, tostring(mine.want), tostring(r.want))
							elseif mine.arms ~= r.arms and (r.arms or 1) > 0 then
								wrong = trip.phase .. ": arms"
							end
						end
					end
					if (seen.danger and seen.danger.id) ~= (s.danger and s.danger.id) then
						wrong = "danger " .. tostring(seen.danger and seen.danger.id)
					elseif seen.packer ~= s.packer then
						wrong = "packer"
					end
					waits = if wrong then waits + 1 else 0
					t.ok(waits < 10, tostring(wrong) .. " in trip " .. trip.plan.trip)
					local id = Guide.pick(s, trip.plan, 1, {}, Plain.BusPlan)
					told[id or ""] = true
				end,
				hear = function(e, run)
					if not seen or run.trip ~= trip or e[3] then
						return
					end
					local topic, d = e[1], e[2]
					if topic == "board" then
						table.insert(seen.riders, { rider = d.rider, seat = d.seat, mood = 0.7 })
					end
					Follow.hear(seen, topic, d)
				end,
			})
		end
		t.ok(wishes > 1000, "kids wished for something")
	end)
end
