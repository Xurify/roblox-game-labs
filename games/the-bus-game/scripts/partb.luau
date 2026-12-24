--!nocheck
-- What simulated crews do with every piece of part B: lune run scripts/partb [runs] [careful or careless]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local args = require("@lune/process").args
local runs, style = tonumber(args[1]) or 30, args[2] or "careful"
for players = 1, 4 do
	local n = setmetatable({}, {
		__index = function()
			return 0
		end,
	})
	local function add(k, by)
		n[k] += by or 1
	end
	for i = 1, runs do
		for _, from in { 1, 6 } do
			Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = table.create(players, style),
				trips = 5,
				seed = i * 53 + players * 7 + from,
				from = from,
				new = from == 1,
				hear = function(e, run)
					local topic, d = e[1], e[2]
					if topic == "lay" then
						add("lay " .. d.how)
					elseif topic == "frozen" then
						add("frozen")
					elseif topic == "thaw" then
						add(if d.late then "too late" else "warmed")
					elseif topic == "station" then
						add("gas " .. d.step)
					elseif topic == "broken" then
						add(d.id .. (if d.on then "" elseif run.trip.phase == "workshop" then " Lou" else " fixed"))
					elseif topic == "packs" then
						add(if d.on then "packs" else "back " .. d.how)
					elseif topic == "walker" and d.step == "missed" then
						add("walker missed")
					elseif topic == "boss" and d.step == "check" then
						add(if d.ok then "tick" else "cross")
					elseif topic == "kind" then
						add("kind " .. d.id)
					elseif topic == "sat" then
						add("sat")
					elseif topic == "ticket" and (e[3] == nil or e[3] == 1) then
						add("trips")
					end
				end,
			})
		end
	end
	local list = {}
	for k, v in n do
		if k ~= "trips" then
			table.insert(list, string.format("%s %.2f", k, v / n.trips))
		end
	end
	table.sort(list)
	print(string.format("%s x%d, %d trips, per trip: %s", style, players, n.trips, table.concat(list, ", ")))
end
