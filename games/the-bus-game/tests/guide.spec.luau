-- The next step (src/client/Ui/Guide): only the state decides, two times each, never during a danger
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Guide = require("../src/client/Ui/Guide")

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
	t.test("in the workshop: sit down and drive", function()
		t.eq(Guide.pick(state("workshop"), nil, 1, {}, P), "job_drive")
		t.eq(Guide.pick(state("workshop", { driver = 1 }), nil, 1, {}, P), nil)
	end)
	t.test("after two times it is known", function()
		t.eq(Guide.pick(state("workshop"), nil, 1, { job_drive = 2 }, P), nil)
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
		t.eq(Guide.pick(state("stop"), plan, 1, {}, P), "job_check_card")
		local riders = { { rider = { id = 7 }, seat = 1, mood = 0.7 } }
		t.eq(Guide.pick(state("stop", { riders = riders }), plan, 1, {}, P), "job_drive")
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
end
