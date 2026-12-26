--!nocheck
-- How hard each piece makes the game: lune run scripts/parts <runs> <first trip> [pieces to switch off, with commas] [first seed]
-- [part] [parts]. Prints for 1 to 4 careful players how many finished five trips
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Config = require("../src/shared/Config")
local Crews = require("../src/shared/Sim/Crews")
local runs, from, off, first =
	tonumber(process.args[1]) or 20,
	tonumber(process.args[2]) or 6,
	process.args[3] or "",
	tonumber(process.args[4]) or 0
local part, parts = tonumber(process.args[5]) or 0, tonumber(process.args[6]) or 1
local on = table.clone(Config.PART_B)
for id in string.gmatch(off, "%w+") do
	on[id] = false
end
for players = 1, 4 do
	local done, n = 0, 0
	for i = first + 1, first + runs do
		if i % parts == part then
			local r = Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = table.create(players, "careful"),
				trips = 5,
				from = from,
				new = from == 1,
				on = on,
				seed = i * 37 + players * 1009 + from,
			})
			n += 1
			done += if r.trips >= 5 then 1 else 0
		end
	end
	print(players, done, n)
end
