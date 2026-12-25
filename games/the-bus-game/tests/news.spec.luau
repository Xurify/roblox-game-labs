--!strict
-- Which trip brings which new thing (docs/decisions-moments.md has the table for people). One at most, beside the danger, the visitor and
-- the road that belong to the trip (docs/wear.md); none on trips 1, 3, 6, 9, 13, 17 and 20, where the story shows something
local fs = require("@lune/fs")
local Course = require("../src/shared/Sim/Course") :: any
local Kyuti = require("../src/shared/Sim/Kyuti")
local Tune = require("../src/shared/Sim/Tune") :: any
local S = Tune.SHELF

-- things that are one thing for whoever plays stand in one line
local NEWS: { { any } } = {
	{ "drawing", Tune.DRAW_FROM },
	{ "seat heating and the window motor", Tune.HEAT_FROM, Tune.MOTOR_FROM },
	{ "dirt stays, and so do forgotten things", Tune.MESS.FROM, S.KEPT_FROM },
	{ "fakes get bolder, their signs smaller", Tune.BOLD_FROM, Tune.TELLS[1].till + 1 },
	{ "things for the shelves", S.BIG_FROM, S.OWN_FROM, S.PARK_FROM },
	{ "two problems that want opposite things", Tune.CLASH_FROM },
	{ "cold or sick", Tune.AIL_FROM },
	{ "fakes without a sign, some with a right card", Tune.CLEVER_FROM, Tune.DRAW_FAKES, Tune.TELLS[2].till + 1 },
	{ "things roll and fall", Tune.LOOSE_FROM, S.FALL_FROM },
	{ "the red button and the bored kid", Tune.RED_FROM, Tune.ROVER_FROM },
	{ "a kid stiff with cold", Tune.FROZEN_FROM },
	{ "the fuse, and a fake who blows it", Tune.FUSE_FROM, Tune.FIDDLE_FROM },
	{ "the wheel lock", Tune.LOCK_FROM },
	{ "a fake says that something is his", S.TRICK_FROM },
	{ "headlights", Tune.HEAD_FROM },
	{ "wipers", Tune.WIPERS_FROM },
	{ "the door lock, and who runs after the bus", Tune.BOLT_FROM },
	{ "the radio", Tune.RADIO_FROM },
}
-- older than these, in the table of docs/wear.md; or the end of a protection and nothing to learn
local KNOWN = {
	"DAMP_FROM",
	"TWINS_FROM",
	"LEAVER_FROM",
	"BOSS_FROM",
	"TRAINEE_FROM",
	"CALLER_FROM", -- only on trips without anything new: tests/caller.spec
	"BOIL_FROM",
	"JAM_FROM",
	"LAMPS_FROM",
	"FUEL_FROM",
	"THIEF_FROM",
	"HONEST_FROM",
	"FAKES_FROM",
	"FISH_FROM",
}

return function(t: any)
	t.test(
		"at most one new thing a trip, none on trip 1 and on the trips of the story, trip 2 only a drawing",
		function()
			local on: { [number]: string } = { [1] = "the first trip", [20] = "the second bus" }
			local sights = 0
			for _, step in Kyuti.LIST.sky :: { any } do
				if step.sight then
					on[step.from] = "the story"
					sights += 1
				end
			end
			t.eq(sights, 5)
			for _, x in NEWS do
				local name, trip = x[1], x[2]
				for i = 3, #x do
					t.eq(x[i], trip, name .. " belongs together")
				end
				t.ok(not on[trip], `trip {trip}: {name} and {on[trip]}`)
				on[trip] = name
			end
			t.eq(on[2], "drawing")
			for trip in on do
				t.ok(
					type(trip) == "number" and not (Course.copycat(trip) and trip ~= Course.COPY_FIRST),
					`a copycat on trip {trip}`
				)
				for _, step in Tune.LATE do
					t.ok(step.from ~= trip, `trip {trip}: {on[trip]}, and it gets harder`)
				end
			end
		end
	)
	t.test("every trip number of Tune is in the table", function()
		local n = 0
		for key, value in Tune do
			if type(key) == "string" and string.match(key, "_FROM$") and not table.find(KNOWN, key) then
				local found = false
				for _, x in NEWS do
					found = found or table.find(x, value) ~= nil
				end
				t.ok(found, key .. " is not in the table")
				n += 1
			end
		end
		t.ok(n >= 12, "only " .. n)
	end)
	t.test("no number of Tune is set twice, and nobody is told to carry a kid", function()
		local seen, n = {}, 0
		for line in string.gmatch(fs.readFile("src/shared/Sim/Tune.luau"), "[^\n]+") do
			local name = string.match(line, "^Tune%.([%w_]+) = ")
			if name then
				t.ok(not seen[name], name .. " is set twice, the first one never counts")
				seen[name] = true
				n += 1
			end
		end
		t.ok(n > 150, "only " .. n)
		for line in string.gmatch(fs.readFile("src/shared/Words.luau"), "[^\n]+") do
			t.ok(not string.match(string.lower(line), "%f[%a]carry them"), line)
		end
	end)
end
