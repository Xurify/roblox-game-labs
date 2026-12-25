--!nocheck
-- How far the fakes get before somebody finds them: lune run scripts/bolder [runs] [players]
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
-- plays well, but never looks for a fake: it only takes the one that sits at the wheel or holds the door
Crews.STYLES.blind = table.clone(Crews.STYLES.careful)
Crews.STYLES.blind.card, Crews.STYLES.blind.watch, Crews.STYLES.blind.sure = 0, 0, 4
local runs, players = tonumber(process.args[1]) or 10, tonumber(process.args[2]) or 2
for _, style in { "careful", "careless", "blind" } do
	for _, from in { 1, 6, 11 } do
		local n, held, most, trips, since, times, done = {}, 0, 0, 0, nil, 0, 0
		for i = 1, runs do
			local r = Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = table.create(players, style),
				trips = 5,
				from = from,
				new = from == 1,
				seed = i * 37 + from,
				hear = function(e, run)
					local d = e[2]
					if e[1] == "bold" then
						if d.on then
							since, times = run.now, times + 1
						elseif d.off and since then
							held += run.now - since
							most = math.max(most, run.now - since)
							since = nil
						end
						local key = d.step .. (if d.on then " on" elseif d.off then " off" else "")
						n[key] = (n[key] or 0) + 1
					elseif e[1] == "slip" or e[1] == "plop" or e[1] == "ail" then
						n[e[1]] = (n[e[1]] or 0) + 1
					elseif e[1] == "clash" then
						n["clash " .. d.id] = (n["clash " .. d.id] or 0) + 1
					end
				end,
			})
			trips += math.max(1, r.trips)
			done += if r.trips >= 5 then 1 else 0
		end
		local out = {}
		for k, v in n do
			table.insert(out, string.format("%s %.2f", k, v / trips))
		end
		table.sort(out)
		print(
			style,
			from,
			"a trip:",
			table.concat(out, ", "),
			string.format("held %.1f s, most %.0f", held / math.max(1, times), most)
		)
	end
end
