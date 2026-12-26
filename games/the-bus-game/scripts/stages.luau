--!nocheck
-- How long and how hard every stage is: lune run scripts/stages <part> <parts> <runs> ["careless x2 from 21"]. Run it in two worktrees to compare them.
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local only = process.args[4]
local part, parts, runs = tonumber(process.args[1]) or 0, tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 20
for _, style in { "careful", "careless" } do
	for _, players in { 1, 2, 4 } do
		for from = 1, 21, 5 do
			if only and only ~= `{style} x{players} from {from}` then
				continue
			end
			local s = { n = 0, done = 0, trips = 0, sec = 0, lead = 0, wants = 0, kids = 0, caught = 0 }
			for i = 1, runs do
				if i % parts == part then
					local r = Crews.play({
						bus = Plain.BusPlan,
						sample = Plain.Sample.plan,
						styles = table.create(players, style),
						trips = 5,
						seed = i * 37 + from * 1009,
						from = from,
						new = from == 1,
					})
					s.n += 1
					s.done += if r.trips >= 5 then 1 else 0
					s.trips += r.trips
					for _, x in r.seconds do
						s.sec += x
					end
					for _, x in r.leads do
						s.lead += x
					end
					s.wants += r.wants
					s.kids += r.kids
					s.caught += r.caught
				end
			end
			local out = { `{style} x{players} from {from}` }
			for k, v in s do
				table.insert(out, `{k}={v}`)
			end
			print(table.concat(out, "|"))
		end
	end
end
