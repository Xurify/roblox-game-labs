--!nocheck
-- How long somebody has nothing to do: lune run scripts/bored [runs] [players]. A pair from trip 3 on, by trip.
-- The driver has nothing to do while there is nothing to steer round, no pedal, no wave and no paw on the way to a switch.
-- Everybody else: while no job is worth getting up for. Only on the road: at a stop everybody waits for the kids. The quiet
-- stretch does not count: there it is on purpose (Sim/Lull).
local args = require("@lune/process").args
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local runs, players = tonumber(args[1]) or 20, tonumber(args[2]) or 2
local out = {}
local function add(trip, who, long)
	local key = (if trip <= 5 then "3 to 5" elseif trip <= 10 then "6 to 10" elseif trip <= 15 then "11 to 15" else "16 to 20") .. "|" .. who
	local x = out[key] or { gaps = {}, all = 0, road = 0 }
	out[key] = x
	if long then
		table.insert(x.gaps, long)
		x.all += long
	end
	return x
end
for _, case in { { 1, 5 }, { 6, 5 }, { 11, 5 }, { 16, 5 } } do
	for i = 1, runs do
		local gap, role = {}, {}
		Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = table.create(players, "careful"),
			trips = case[2],
			seed = i * 41 + case[1],
			from = case[1],
			new = case[1] == 1,
			each = function(run, dt, bots)
				local t = run.trip
				if t.plan.trip < 3 or t.hushed then
					return
				end
				for u, b in bots do
					local who = if t.driver == u then "driver" else "others"
					local free = t.phase == "road"
						and (if t.driver == u then b.idles ~= false and not b.press else b.idle > 0)
					if t.driver == u and b.idles == nil then
						local m = t.members[u]
						free = t.phase == "road" and m.steer == 0 and not m.slow and not t.waving
					end
					if t.phase == "road" then
						add(t.plan.trip, who).road += dt
					end
					if free and role[u] == who then
						gap[u] += dt
					else
						if (gap[u] or 0) > 1 then
							add(t.plan.trip, role[u], gap[u])
						end
						gap[u], role[u] = 0, who
					end
				end
			end,
		})
	end
end
print(
	"| trips | who | nothing to do | half of it is shorter than | 95 % shorter than | longest | longer than 15 s, a trip-hour |"
)
print("|---|---|---|---|---|---|---|")
local keys = {}
for k in out do
	table.insert(keys, k)
end
table.sort(keys)
for _, k in keys do
	local x = out[k]
	table.sort(x.gaps)
	local n, long = #x.gaps, 0
	for _, g in x.gaps do
		long += if g > 15 then 1 else 0
	end
	print(
		string.format(
			"| %s | %.0f %% of the road | %.1f s | %.1f s | %.1f s | %.1f |",
			string.gsub(k, "|", " | "),
			x.all / x.road * 100,
			x.gaps[math.ceil(n / 2)] or 0,
			x.gaps[math.ceil(n * 0.95)] or 0,
			x.gaps[n] or 0,
			long / (x.road / 3600)
		)
	)
end
