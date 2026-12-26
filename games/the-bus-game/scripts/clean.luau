--!nocheck
-- What the mess does to simulated crews, one line for each crew: lune run scripts/clean [runs] [first trip] [trips] [part parts]
-- Run it in the old and in the new version with the same numbers and compare. "wipe" = seconds in the workshop from the first
-- to the last spot. A simulated run ends after an hour, and one alone needs over 11 minutes for a trip: 4 trips at most
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local arg = process.args
local runs, from, trips = tonumber(arg[1]) or 20, tonumber(arg[2]) or 6, tonumber(arg[3]) or 4
local part, parts = tonumber(arg[4]) or 0, tonumber(arg[5]) or 1
local CREWS = {
	{ "careful" },
	{ "careful", "careful" },
	{ "careful", "careful", "careful", "careful" },
	{ "careless" },
	{ "careless", "careless" },
	{ "careless", "careless", "careless", "careless" },
}
for i, styles in CREWS do
	if i % parts ~= part then
		continue
	end
	local s = {
		all = 0,
		done = 0,
		lost = 0,
		coins = 0,
		happy = 0,
		kids = 0,
		lead = 0,
		calls = 0,
		fired = 0,
		hums = 0,
		cut = 0,
	}
	local start, wipe, wipes, level, grumbles, wiped = 0, 0, 0, { 0, 0, 0 }, 0, 0
	for seed = 1, runs do
		local last, begun, before
		local some = 0
		local r = Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = styles,
			trips = trips,
			seed = seed * 53 + #styles,
			from = from,
			new = from == 1,
			each = function(run)
				last = run.trip
			end,
			hear = function(e, run)
				local trip = run.trip
				if e[1] == "clean" and trip.phase == "workshop" then
					some += 1
					if e[2].last and begun then
						wiped += some
						wipe += run.now - begun
						wipes += 1
						begun = nil
					end
				elseif e[1] == "phase" and e[2].phase == "road" and e[2].leg == 1 then
					s.all += 1
					local n = 0
					for _, m in trip.mess do
						n += if m.old then 1 else 0
					end
					start += n
					level[if n < 2 then 1 elseif n < 5 then 2 else 3] += 1
					begun = nil
				elseif e[1] == "ticket" and e[3] == 1 then
					begun, some = run.now, 0
					before = last
					s.coins += e[2].coins
					s.lead += e[2].lead
					for _, h in e[2].home do
						s.kids += 1
						s.happy += if h.happy then 1 else 0
					end
					s.cut += before.stats.messCut or 0
					s.hums += before.stats.hums or 0
					grumbles += before.stats.grumbles or 0
				elseif e[1] == "call" and not e[2].less then
					s.calls += 1
				end
			end,
		})
		s.done += r.trips
		s.lost += if r.over then 1 else 0
		s.fired += if r.over == "fired" then 1 else 0
	end
	print(
		string.format(
			"%d %-8s | trips %4d | runs lost %4.1f %% | coins %5.1f | lost to mess %4.2f | happy %4.1f %% | lead %4.1f | calls %4.2f | fired %d | hums %4.2f | starts with %4.2f (clean %d, messy %d, filthy %d) | wipe %4.1f s, %3.1f spots",
			#styles,
			styles[1],
			s.all,
			s.lost / runs * 100,
			s.coins / math.max(s.done, 1),
			s.cut / math.max(s.done, 1),
			s.happy / math.max(s.kids, 1) * 100,
			s.lead / math.max(s.done, 1),
			s.calls / math.max(s.all, 1),
			s.fired,
			s.hums / math.max(s.done, 1),
			start / math.max(s.all, 1),
			level[1],
			level[2],
			level[3],
			wipe / math.max(wipes, 1),
			wiped / math.max(wipes, 1)
		)
	)
end
