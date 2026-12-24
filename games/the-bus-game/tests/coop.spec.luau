--!strict
local Plain = require("./plain")
local Run = require("../src/shared/Sim/Run")
local Profile = require("../src/shared/Sim/Profile")
local Tune = require("../src/shared/Sim/Tune")
local P = Plain.BusPlan

local function duo(seed: number?): any
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = seed or 3, now = 0 })
	for _, user in { -1, -2 } do
		run:join(user, Profile.new())
		run:place(user, P.DRIVER.Position)
	end
	run:step(0.1)
	return run
end
local function road(): any
	local run = duo()
	run:act(-1, "wheel", true)
	for _ = 1, 20 do
		run:step(0.1)
	end
	assert(run.trip.phase == "road")
	return run.trip
end

return function(t: any)
	t.test("both copies of the shift report have one handwritten line and one payout", function()
		for seed = 1, 10 do
			local run = duo(seed)
			run.trip.coins = 27
			run.trip:arrive()
			local notes = {}
			for _, e in run:step(0.1) do
				if e[1] == "ticket" then
					table.insert(notes, e[2].remark.id)
				end
			end
			t.eq(#notes, 2)
			t.eq(notes[1], notes[2])
			run:step(0.1)
			for _, o in run.list do
				t.eq(o.data.coins, 27)
			end
		end
	end)
	t.test("two friends waving at the same rescue earn the same bonus as automatic boarding, once", function()
		local tr = road()
		tr.leg, tr.phase = 2, "stop"
		tr.spots = {}
		tr.spots[1] = { w = tr.plan.legs[2].stop.waiting[1], since = tr.t }
		tr:wheel(nil)
		local before = tr.lead
		for _, user in { -1, -2 } do
			tr:place(user, P.CARD_SPOTS[1])
			tr:act(user, "use", "wave:4")
		end
		t.eq(tr.coins, Tune.PAY.rescue)
		t.eq(tr.lead, before + Tune.RESCUE)
		t.eq(#tr.photos, 1)
		t.eq(#tr:state().riders, 1)
	end)
	t.test("the wheel, a full mug and an extinguisher each go to one friend", function()
		local run = duo()
		for _, user in { -2, -1 } do
			run:act(user, "wheel", true)
		end
		t.eq(run.trip.driver, -2)
		run:leave(-2)
		t.eq(run.trip.driver, nil)
		run:act(-1, "wheel", true)
		t.eq(run.trip.driver, -1)
		local tr = road()
		tr:wheel(nil)
		for _, job in { "mug:1", "ext:101" } do
			tr.mugs[1] = 1
			for _, u in { -1, -2 } do
				tr:place(u, if job == "mug:1" then P.MUGS[1] else P.THINGS[1])
				tr:act(u, "use", job)
			end
			t.eq(tr.members[-1].item, if job == "mug:1" then "cocoa" else "extinguisher")
			t.eq(tr.members[-2].item, nil)
		end
	end)
	t.test("boxing names the exact captive even if the observer has not seen its carrier move", function()
		local tr = road()
		local a = tr.aliens[1]
		a.mode, a.at = "pant", P.LOST_BOX.Position
		tr:place(-2, a.at)
		tr:act(-2, "use", "grab:" .. a.id)
		tr:act(-2, "use", "box")
		tr:act(-2, "use", "box")
		local got
		for _, e in tr:step(0.1) do
			if e[1] == "boxed" then
				got = e[2].id
			end
		end
		t.eq(got, a.id)
		t.eq(tr.boxed, 1)
		t.eq(tr.coins, Tune.PAY.box)
	end)
end
