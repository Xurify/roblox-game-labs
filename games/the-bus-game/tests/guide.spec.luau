-- The next step (src/client/Ui/Guide): only the state decides, two times each, never during a danger
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Follow = require("../src/shared/Sim/Follow")
local Guide = require("../src/client/Ui/Guide")
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")

-- what the lamps of the panel say, as text
local function rowsOf(p: any): { string }
	local l = { tostring(p.out), tostring(p.motor), tostring(p.power) }
	for _, on in p.rows do
		table.insert(l, tostring(on))
	end
	return l
end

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
		t.eq(where, P.linePlace(plan.legs[1].stop, 1))
	end)
	t.test("every kind of trouble may come: every trouble names its fix, nothing falls over", function()
		local expect = {
			tree = "job_clear_tree",
			mud = "job_mud",
			tyre = "job_tyre",
			geese = "job_geese",
			hole = "job_hole",
			boil = "job_steam",
			lamps = "job_headlamps",
			door = "job_door",
		}
		for id, want in expect do
			local step, at = Guide.pick(state("trouble", { work = { id = id, done = 0 } }), nil, 1, {}, P)
			t.eq(step, want)
			t.ok(at ~= nil, id .. " has no place")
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
	t.test("a danger heard as a message rings like one in the state: its place is never taken for a time", function()
		for id, want in { fire = "urg_fire", lanternfish = "urg_lights" } do
			local s = state("road", { lit = true })
			for i, step in { "sign", "here" } do
				Follow.hear(s, "danger", { id = id, step = step, at = P.TEA.Position })
				local a = Guide.urgent(s, i * 100, P)
				t.eq(a[1] and a[1].id, want)
				t.eq(a[1].k, 1, "a new step has all its time")
				t.ok(Guide.urgent(s, i * 100 + 5, P)[1].k < 1, "the ring runs out")
			end
			Follow.hear(s, "danger", { id = id, step = "gone" })
			t.eq(#Guide.urgent(s, 300, P), 0)
		end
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
	-- Changed on 25 December 2026: the kid is no longer carried to the heater under the drying rack, and the block of ice is no
	-- longer thrown out (the owner). It stays in its seat; its row is heated or somebody brings something warm. So the way
	-- leads to the blankets, then to the kid, and for whoever drives to the panel
	t.test("a frozen kid: something warm for it, also when it is ice, and the panel for the driver", function()
		local kid: any = { rider = { id = 4 }, seat = 5, mood = 0.6, want = "frozen" }
		local s = state("road", { riders = { kid }, driver = 2 })
		local id, at = Guide.pick(s, nil, 1, {}, P)
		t.eq(id, "job_frozen")
		t.eq(at, P.BLANKETS.Position)
		t.eq(Guide.urgent(s, 5, P, 1)[1].id, "urg_frozen")
		s.crew[1].item = "blanket"
		id, at = Guide.pick(s, nil, 1, {}, P)
		t.eq(at, P.SEATS[5].at.Position)
		s.crew[1].item, s.driver = nil, 1
		id, at = Guide.pick(s, nil, 1, {}, P)
		t.eq(id, "job_frozen", "alone at the wheel")
		t.eq(at, P.PANEL.Position)
		Follow.hear(s, "thaw", { id = 4, late = true })
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_ice")
		t.eq(#Guide.urgent(s, 6, P, 1), 0)
	end)
	t.test("the fuse is said to everybody, and the locked wheel only in its last seconds", function()
		local s = state("road", { panel = { out = true } })
		t.eq(Guide.urgent(s, 5, P, 1)[1].id, "urg_fuse")
		s.panel.out = false
		Follow.hear(s, "lock", { seconds = 10, by = 1 })
		t.eq(Guide.pick(s, nil, 1, {}, P), nil, "the bus holds its way alone: nobody is sent to the wheel")
		t.eq(#Guide.urgent(s, 6, P, 1), 0)
		Follow.hear(s, "lock", { left = 3 })
		t.eq(Guide.pick(s, nil, 1, {}, P), "job_nobody_drives")
		t.eq(Guide.urgent(s, 7, P, 1)[1].id, "urg_lock")
		Follow.hear(s, "lock", { seconds = 0 })
		t.eq(s.lock, nil)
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
					Guide.urgent(seen, trip.t, P)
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
								wrong = string.format(
									"%s: kid %d %s %s, not %s %s",
									trip.phase,
									r.rider.id,
									tostring(mine.want),
									tostring(mine.up),
									tostring(r.want),
									tostring(r.up)
								)
							elseif mine.arms ~= r.arms and (r.arms or 1) > 0 then
								wrong = trip.phase .. ": arms"
							end
						end
					end
					if (seen.danger and seen.danger.id) ~= (s.danger and s.danger.id) then
						wrong = "danger " .. tostring(seen.danger and seen.danger.id)
					elseif seen.packer ~= s.packer then
						wrong = "packer"
					elseif seen.panel and table.concat(rowsOf(seen.panel)) ~= table.concat(rowsOf(s.panel)) then
						wrong = "panel"
					elseif #(seen.loose or {}) ~= #s.loose then
						wrong = "things in the aisle"
					elseif (seen.rover and seen.rover.id) ~= (s.rover and s.rover.id) then
						wrong = "the kid that walks about"
					elseif (seen.lock ~= nil) ~= (s.lock ~= nil) then
						wrong = "the locked wheel"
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
	t.test("every trip state gets the exact right sign via real Follow.replay messages", function()
		-- 1. Workshop: outside -> board, inside -> drive, driving -> nil (never 'Drive to the next stop')
		local ws = state("workshop", { crew = { { user = 1, inside = false, curled = false } } })
		t.eq(Guide.pick(ws, nil, 1, {}, P), "job_board")
		Follow.replay(ws, "crew", { list = { { user = 1, inside = true, curled = false } } })
		t.eq(Guide.pick(ws, nil, 1, {}, P), "job_drive_off")
		Follow.replay(ws, "wheel", { user = 1 })
		t.eq(Guide.pick(ws, nil, 1, {}, P), nil)

		-- 2. Stop + alien pops on board: loose fake takes over as soon as player boards or no cards left
		local plan = { legs = { { stop = { kind = "shelter", waiting = { { rider = { id = 3 } } } } } } }
		Follow.replay(ws, "phase", { phase = "stop", leg = 1, since = 10 })
		Follow.replay(ws, "wheel", { user = nil })
		Follow.replay(ws, "cards", { spots = { { id = 3, spot = 1 } }, waiting = {} })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_let_on")
		Follow.replay(ws, "pop", { id = 3, by = 1, card = "kid_08" })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_grab_alien")
		Follow.replay(ws, "hop", { id = 3, from = P.IN, to = P.SEATS[3].at.Position })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_grab_alien")
		Follow.replay(ws, "got", { id = 3, by = 1 })
		Follow.replay(ws, "carry", { user = 1, item = "alien" })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_box_alien")
		Follow.replay(ws, "boxed", { id = 3, n = 1 })
		Follow.replay(ws, "carry", { user = 1, item = nil })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_drive_off")

		-- 3. Driving + storm wave + broken bus
		Follow.replay(ws, "wheel", { user = 1 })
		Follow.replay(ws, "phase", { phase = "road", leg = 1, since = 20 })
		t.eq(Guide.pick(ws, plan, 1, {}, P), nil)
		Follow.replay(ws, "wave", { on = true })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_steer_curb")
		Follow.replay(ws, "wheel", { user = nil })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_nobody_drives")
		Follow.replay(ws, "wave", { on = false })
		Follow.replay(ws, "wheel", { user = 1 })
		Follow.replay(ws, "broken", { id = "tyre", on = true })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_pull_over")
		Follow.replay(ws, "phase", { phase = "trouble", leg = 1, since = 30 })
		Follow.replay(ws, "trouble", { id = "tyre", on = true })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_tyre")
		Follow.replay(ws, "work", { job = "work", done = 1 })
		Follow.replay(ws, "wheel", { user = nil })
		t.eq(Guide.pick(ws, plan, 1, {}, P), "job_drive_off")

		-- 4. Kid wants something (cold, thirsty, hot, fight, scared, asleep)
		Follow.replay(ws, "phase", { phase = "road", leg = 1, since = 40 })
		Follow.replay(ws, "broken", { id = "tyre", on = false })
		Follow.replay(ws, "crew", {
			list = {
				{ user = 1, inside = true, curled = false },
				{ user = 2, inside = true, curled = false },
			},
		})
		Follow.replay(ws, "wheel", { user = 2 })
		Follow.replay(ws, "board", { rider = { id = 11, kid = "kid_01" }, seat = 2 })
		for want, expected in
			{
				cold = "job_blanket",
				thirsty = "job_cocoa",
				hot = "act_window_open",
				fight = "act_break_fight",
				scared = "job_sit_beside",
				asleep = "job_wake",
			}
		do
			Follow.replay(ws, "want", { id = 11, want = want })
			t.eq(Guide.pick(ws, plan, 1, {}, P), expected)
		end

		-- 5. Leak synced via real Follow.replay message
		Follow.replay(ws, "leak", { n = 1, open = true })
		t.eq(#ws.leaks, 1)
		Follow.replay(ws, "leak", { n = 1, open = false })
		t.eq(#ws.leaks, 0)
	end)
	t.test("a fake that shows itself is no rider any more, also when it had a wish", function()
		local state = { riders = { { rider = { id = 5 }, want = "thirsty" }, { rider = { id = 6 } } } }
		Follow.replay(state, "plop", { id = 5, at = vector.create(0, 0, 0) })
		t.eq(#state.riders, 1)
		t.eq(state.riders[1].rider.id, 6)
	end)
	t.test("client Follow.replay state never drifts from server Guide.pick across real simulated trips", function()
		local checks, sustained = 0, 0
		local samples = {} :: { string }
		for seed = 1, 3 do
			local seen: any, trip: any = nil, nil
			local lag = { 0, 0 }
			Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 19,
				styles = { "careful", "careful" },
				trips = 2,
				from = 1,
				new = seed == 1,
				each = function(run)
					if run.trip ~= trip then
						trip, seen = run.trip, run.trip:state()
						lag = { 0, 0 }
						return
					end
					local realState = trip:state()
					for user = 1, 2 do
						local expected = Guide.pick(realState, trip.plan, user, {}, Plain.BusPlan)
						local actual = Guide.pick(seen, trip.plan, user, {}, Plain.BusPlan)
						checks += 1
						if expected ~= actual then
							lag[user] += 1
							-- Crews.play mutates trip in b:step() right before each() and drains
							-- those events in run:step() right after each(), so 1-tick lag is expected.
							if lag[user] > 2 then
								sustained += 1
								if #samples < 6 then
									table.insert(
										samples,
										string.format(
											"s%d %s u%d exp=%s act=%s",
											seed,
											tostring(realState.phase),
											user,
											tostring(expected),
											tostring(actual)
										)
									)
								end
							end
						else
							lag[user] = 0
						end
					end
				end,
				hear = function(e, run)
					if not seen or run.trip ~= trip or e[3] then
						return
					end
					Follow.replay(seen, e[1], e[2])
				end,
			})
		end
		t.ok(checks > 200, "checked many real beats")
		t.eq(sustained, 0, "sustained sign drift (" .. sustained .. "): " .. table.concat(samples, "; "))
	end)
	t.test("plain copy rules: no alien on screen, no cut-off mystery radio, no warm oil or gate nonsense", function()
		local Words = require("../src/shared/Words")
		local bad = {} :: { string }
		for id, line in Words.LINE do
			if line == "" then
				continue
			end
			local lower = string.lower(line)
			-- (the town may laugh about them: docs/kyuti-story.md. The word for the job stays "fake")
			if string.find(lower, "alien", 1, true) and id ~= "rad_town_03" then
				table.insert(bad, id .. ": contains alien")
			end
			if string.find(lower, "warm oil", 1, true) or string.find(lower, "leaned against my gate", 1, true) then
				table.insert(bad, id .. ": old nonsense line")
			end
			if
				(string.sub(id, 1, 4) == "rad_" or string.sub(id, 1, 4) == "mrg_" or string.sub(id, 1, 4) == "aft_")
				and string.find(line, "...", 1, true)
			then
				table.insert(bad, id .. ": cut-off mystery ellipsis")
			end
		end
		t.eq(#bad, 0, table.concat(bad, "; "))
	end)
end
