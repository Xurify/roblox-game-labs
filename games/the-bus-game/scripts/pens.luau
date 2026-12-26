--!nocheck
-- What drawing changes for simulated crews: lune run scripts/pens <part> <parts> [runs]. The same runs with and without hands for it
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local part, parts, runs =
	tonumber(process.args[1]) or 0, tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 40
local C, L = "careful", "careless"
for c, case in { { { C }, 2 }, { { C, C }, 2 }, { { L, L }, 2 }, { { C }, 11 }, { { C, C }, 11 } } do
	if c % parts ~= part then
		continue
	end
	for _, plain in { true, false } do
		local s = { done = 0, asks = 0, starts = 0, hung = 0, trips = 0, sec = 0, kids = 0, secs = 0, first = 0 }
		for i = 1, runs do
			local asked = {}
			local r = Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = case[1],
				from = case[2],
				trips = 4,
				seed = i * 37 + c * 1009,
				plain = plain,
				hear = function(e, run)
					if e[1] == "draw" and s[e[2].step] then
						s[e[2].step] += 1
						if e[2].step == "starts" and asked[e[2].id] then
							s.first += run.now - asked[e[2].id]
						end
					end
					if e[1] == "draw" and e[2].step == "asks" then
						asked[e[2].id] = asked[e[2].id] or run.now
						s.asks += 1
					end
				end,
			})
			s.done += if r.trips >= 4 then 1 else 0
			s.trips += r.trips
			s.kids += r.kids
			for _, x in r.seconds do
				s.secs += x
			end
		end
		print(
			string.format(
				"%s from %d, %s: finished %.0f %%, %.0f s and %.1f kids a trip; asked %.2f, drew %.2f (after %.0f s), hung %.2f a trip",
				table.concat(case[1], "+"),
				case[2],
				if plain then "nobody draws" else "with the case",
				100 * s.done / runs,
				s.secs / s.trips,
				s.kids / s.trips,
				s.asks / s.trips,
				s.starts / s.trips,
				s.first / math.max(1, s.starts),
				s.hung / s.trips
			)
		)
	end
end
