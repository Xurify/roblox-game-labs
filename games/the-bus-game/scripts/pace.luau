--!nocheck
-- What each piece of part B costs, and how far crews get: lune run scripts/pace <runs> <players> <from> [piece that is off, "nothing" or "each"] [another PACE_CREW number for this crew]
local Plain = require("../tests/plain")
local Config = require("../src/shared/Config")
local Crews = require("../src/shared/Sim/Crews")
local Tune = require("../src/shared/Sim/Tune")
local args = require("@lune/process").args
local runs, players, from, off = tonumber(args[1]) or 40, tonumber(args[2]) or 2, tonumber(args[3]) or 1, args[4]
if tonumber(args[5]) then
	Tune.PACE_CREW[if from <= 5 then 1 else 2][players] = tonumber(args[5])
end
local function measure(name: string)
	local on = table.clone(Config.PART_B)
	if name ~= "nothing" then
		for piece in on do
			if name == "all" or name == piece then
				on[piece] = false
			end
		end
	end
	local reached, lead, n = {}, 0, 0
	for i = 1, runs do
		local r = Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = table.create(players, "careful"),
			trips = 5,
			seed = i * 37 + 1009 * players,
			from = from,
			new = from == 1,
			on = on,
		})
		for t = 1, r.trips do
			reached[t] = (reached[t] or 0) + 1
		end
		for _, x in r.leads do
			lead += x
			n += 1
		end
	end
	local text = {}
	for t = 1, 5 do
		text[t] = string.format("%3d", math.round(100 * (reached[t] or 0) / runs))
	end
	print(
		string.format(
			"x%d from %d, off: %-8s finished trip 1..5: %s   lead %d",
			players,
			from,
			name,
			table.concat(text, " "),
			lead / math.max(n, 1)
		)
	)
end
if off == "each" then
	for _, piece in { "nothing", "carry", "thief", "frozen", "petrol", "tyre", "all" } do
		measure(piece)
	end
else
	measure(off or "nothing")
end
