--!strict
-- Every house has a number and a colour of its own. The colours stay apart for people with weak colour sight too
local Papers = require("../src/shared/Sim/Papers")
local Plan = require("../src/shared/Sim/Plan")
local Town = require("../src/shared/Town")

type Row = { number }
-- what somebody without one kind of cone sees, in linear light: Machado, Oliveira and Fernandes 2009, severity 1.0
local EYES: { [string]: { Row } } = {
	all = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } },
	protan = { { 0.152286, 1.052583, -0.204868 }, { 0.114503, 0.786281, 0.099216 }, { -0.003882, -0.048116, 1.051998 } },
	deutan = { { 0.367322, 0.860646, -0.227968 }, { 0.280085, 0.672501, 0.047413 }, { -0.01182, 0.04294, 0.968881 } },
	tritan = {
		{ 1.255528, -0.076749, -0.178779 },
		{ -0.078411, 0.930809, 0.147602 },
		{ 0.004733, 0.691367, 0.3039 },
	},
}
local function linear(hex: string): Row
	local out = {}
	for i = 1, 5, 2 do
		local c = tonumber(string.sub(hex, i, i + 1), 16) :: number / 255
		table.insert(out, if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4)
	end
	return out
end
local function times(m: { Row }, v: Row): Row
	local out = {}
	for i, r in m do
		out[i] = r[1] * v[1] + r[2] * v[2] + r[3] * v[3]
	end
	return out
end
local TO_LMS = {
	{ 0.4122214708, 0.5363325363, 0.0514459929 },
	{ 0.2119034982, 0.6806995451, 0.1073969566 },
	{ 0.0883024619, 0.2817188376, 0.6299787005 },
}
local TO_LAB = {
	{ 0.2104542553, 0.793617785, -0.0040720468 },
	{ 1.9779984951, -2.428592205, 0.4505937099 },
	{ 0.0259040371, 0.7827717662, -0.808675766 },
}
-- the lamps of the bus are warm: little blue is left of a cap
local LAMPS: { [string]: { Row } } = { lamps = { { 1, 0, 0 }, { 0, 0.78, 0 }, { 0, 0, 0.5 } } }
-- how far apart two colours are for the worst eye (OKLab; 0.02 is just to be seen side by side)
local function apart(a: string, b: string, eyes: { [string]: { Row } }?): number
	local least = math.huge
	for _, eye in eyes or EYES do
		local at = {}
		for i, hex in { a, b } do
			local seen = times(eye, linear(hex))
			for k, x in seen do
				seen[k] = math.clamp(x, 0, 1)
			end
			local lms = times(TO_LMS, seen)
			for k, x in lms do
				lms[k] = math.max(x, 0) ^ (1 / 3)
			end
			at[i] = times(TO_LAB, lms)
		end
		local d = 0
		for k = 1, 3 do
			d += (at[1][k] - at[2][k]) ^ 2
		end
		least = math.min(least, math.sqrt(d))
	end
	return least
end
local function light(hex: string): number
	local c = linear(hex)
	return 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3]
end

return function(t: any)
	t.test("every home has a number and a colour, no two alike", function()
		local numbers, colours, n = {}, {}, 0
		for id, h in Town.HOMES do
			n += 1
			t.ok(h.number >= 1 and h.number <= 99 and h.number % 1 == 0, id .. " has one or two digits")
			t.ok(not numbers[h.number], "number used twice: " .. h.number)
			t.ok(not colours[h.colour], "colour used twice: " .. h.colour)
			t.ok(not table.find(Papers.STRAY, h.number), "a house has the number that no house has: " .. h.number)
			numbers[h.number], colours[h.colour] = true, true
		end
		t.eq(n, 18)
	end)
	t.test("two houses are never the same colour for weak eyes, and those of one trip are far apart", function()
		for a, x in Town.HOMES do
			for b, y in Town.HOMES do
				if a < b then
					local d = apart(x.colour, y.colour)
					t.ok(d >= 0.085, `{a} and {b}, weak eyes: {d}`)
					-- side by side at a glance: 90 and 35, 41 and 84, 58 and 63 had less than 0.11
					d = apart(x.colour, y.colour, { all = EYES.all })
					t.ok(d >= 0.13, `{x.number} and {y.number} by day: {d}`)
					d = apart(x.colour, y.colour, LAMPS)
					t.ok(d >= 0.11, `{x.number} and {y.number} under the lamps: {d}`)
				end
			end
		end
		local least, trips, climbs = math.huge, 0, 0
		for seed = 1, 500 do
			local plan = Plan.make({ seed = seed * 17, trip = seed % 30 + 1, players = seed % 4 + 1, parts = {} })
			local route = Papers.route(plan)
			t.ok(#route >= 4, "three houses and Lantern House")
			trips += 1
			local up = true
			for i, a in route do
				for k = i + 1, #route do
					least = math.min(least, apart(Town.HOMES[a].colour, Town.HOMES[route[k]].colour))
				end
				up = up and (i == 1 or Town.HOMES[a].number > Town.HOMES[route[i - 1]].number)
			end
			climbs += if up then 1 else 0
		end
		t.ok(least >= 0.09, "two houses of one trip: " .. least)
		t.ok(climbs / trips < 0.2, "the numbers go up along the way in " .. climbs .. " of " .. trips)
	end)
	t.test("the number can be read on its colour, and a home nobody knows gives an empty sign", function()
		for id in Town.HOMES do
			local s = Town.sign(id)
			t.eq(s.text, tostring(Town.HOMES[id].number))
			local a, b = light(s.colour) + 0.05, light(s.ink) + 0.05
			t.ok(math.max(a, b) / math.min(a, b) >= 3, id .. ": " .. math.max(a, b) / math.min(a, b))
		end
		for _, id in { "fam_99", "" } do
			t.eq(Town.sign(id).text, "")
			t.eq(#Town.sign(id).colour, 6)
		end
		t.eq(Town.sign(nil).text, "")
	end)
end
