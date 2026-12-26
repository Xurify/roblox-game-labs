--!strict
-- What the storm shows of itself, trip by trip: docs/decisions-storm.md
local Bear = require("../src/shared/Sim/Bear")

local function now(o: any?): any
	local n: any = { lead = 45, wave = false, caught = false, still = false, calm = false, dark = false, land = "HILL" }
	for k, v in (o or {}) :: any do
		n[k] = v
	end
	return n
end
-- plays so many seconds; tells what came once and the most of everything
local function play(b: any, seconds: number, o: any?): ({ [string]: number }, any)
	local events: { [string]: number }, most: any = {}, {}
	for _ = 1, seconds * 30 do
		local l: any = Bear.step(b, 1 / 30, now(o))
		if l.event then
			events[l.event] = (events[l.event] or 0) + 1
		end
		for k, v in l do
			if type(v) == "number" then
				most[k] = math.max(most[k] or 0, v)
			end
		end
	end
	return events, most
end

return function(t: any)
	t.test("nobody sees a bear before trip 5", function()
		for trip = 1, 4 do
			local b = Bear.new(trip)
			local events, most = play(b, 120, { calm = true })
			t.eq(events.reveal, nil)
			t.eq(most.body, 0)
			t.eq(most.paw, 0)
			t.ok(most.eyes > 0.5, "the two lights are there on trip " .. trip)
			play(b, 40, { wave = true, lead = 5 })
			t.eq(b.look.body, 0)
		end
	end)
	t.test("the lights rise on trip 2 and blink on trip 3, and that is told once", function()
		local _, one = play(Bear.new(1), 60)
		local _, two = play(Bear.new(2), 60)
		t.eq(one.up, 0)
		t.ok(two.up > 0.6, "over the roofs")
		t.eq(play(Bear.new(1), 60).blink, nil)
		t.eq(play(Bear.new(3), 90).blink, 1)
	end)
	t.test("on trip 4 it waits while the bus stands at a stop", function()
		local b = Bear.new(4)
		play(b, 20)
		t.eq(b.look.hush, 0)
		play(b, 5, { still = true })
		t.ok(b.look.hush > 0.5)
	end)
	t.test("on every fifth trip it shows itself once, on a calm road, in six seconds", function()
		for trip = 5, 40, 5 do
			local b = Bear.new(trip)
			t.eq(play(b, 30).reveal, nil, "not while something else goes on")
			local events, most = play(b, 7, { calm = true })
			t.eq(events.reveal, 1)
			t.eq(most.hush, 1)
			t.eq(b.look.hush, 0, "the wind is back")
			t.ok(b.look.body > 0.95 and b.look.eyes > 0.95 and b.look.up > 0.95)
			t.eq(play(b, 60, { calm = true }).reveal, nil)
		end
	end)
	t.test("a trip without a calm road has its reveal, too", function()
		t.eq(play(Bear.new(5), 10, { lead = 20 }).reveal, 1)
		t.eq(play(Bear.new(5), 10, { wave = true }).reveal, 1)
	end)
	t.test("in the wave it looks over the roofs and reaches out; with our lights off it does not", function()
		local b = Bear.new(10)
		play(b, 15, { calm = true })
		local _, most = play(b, 40, { wave = true, land = "RIVER" })
		t.ok(most.round > 0.95 and most.paw > 0.9)
		t.eq(b.look.pose, "wade")
		local c = Bear.new(15)
		play(c, 15, { calm = true, land = "DEEP" })
		local _, blind = play(c, 40, { wave = true, land = "DEEP", dark = true })
		t.eq(blind.paw, 0)
		t.ok(c.look.open < 0.65, "it squints")
		t.eq(c.look.pose, "dip")
	end)
	t.test("after trip 5 the weather has only its two lights, except on every fifth trip", function()
		for _, trip in { 6, 9, 11, 19, 21, 33 } do
			t.eq(Bear.stage(trip), "weather")
		end
	end)
	t.test("the drawn cloud is whole: every point has its light and its density", function()
		local fs = require("@lune/fs")
		for _, name in { "Front", "Below", "Paw", "BankA", "BankB" } do
			local source = fs.readFile("src/client/Storm/Fur/" .. name .. ".luau")
			local wide, high = string.match(source, "wide = (%d+),%s*high = (%d+)")
			local text = string.match(source, "%[===%[\n(.-)%]===%]")
			local w, h = tonumber(wide) :: number, tonumber(high) :: number
			t.eq(#(text :: string), w * h * 2 + h - 1)
			t.ok(#source < 199000, "Studio can still open it")
		end
	end)
end
