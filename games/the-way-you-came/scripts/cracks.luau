--!nocheck
-- How good the forecast of crashes is, for one night: lune run scripts/cracks [runs] [night]
-- All of them: bash scripts/side.sh cracks "1 2 3 4 6 7 8 9 10 11 12" 30
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Run = require("../src/shared/Sim/Run")
local RUNS = tonumber(process.args[1]) or 20
local crashes, seen, early, off, healed, opened = 0, 0, 0, 0, 0, 0
local short, turned = 0, 0 -- warned for less than 5 s; of these, with a turn on the porch in between
local clock = 0
local tick = Run.tick
local times, spent = 0, 0
Run.tick = function(run, t)
	local a = os.clock()
	tick(run, t)
	spent += os.clock() - a
	times += 1
	for _, e in run.events do
		e.t = t
	end
end
for _, n in { tonumber(process.args[2]) or 1 } do
	local h = Night.make(n)
	for i = 1, RUNS do
		for _, how in { "wait", "clumsy" } do
			local o = Bots.play(h, how, i, nil, 3)
			local open, turn = {}, -1
			for _, e in o.events do
				local d = e.data
				if e.topic == "saved" or (e.topic == "pause" and not d.on) then
					turn = e.t
				elseif e.topic == "crack" then
					opened += 1
					open[d.k .. ":" .. d.other] = { e.t, d }
				elseif e.topic == "heal" then
					healed += 1
					open[d.k .. ":" .. d.other] = nil
				elseif e.topic == "broken" and d.by == "crash" then
					crashes += 1
					local c = open[d.k .. ":" .. d.other]
					if c then
						seen += 1
						early += e.t - c[1]
						off = math.max(off, math.sqrt((c[2].x - d.x) ^ 2 + (c[2].z - d.z) ^ 2))
						if e.t - c[1] < 5 then
							short += 1
							turned += if turn >= c[1] - 1.3 then 1 else 0
						end
					end
				end
			end
		end
	end
end
print(
	string.format(
		"night %2d: %d crashes, %d with a crack, %.1f s before on average, at most %.1f studs off | %d cracks, %d closed again | warned less than 5 s: %d, of these %d with a turn on the porch in between | %.3f ms a tick",
		tonumber(process.args[2]) or 1,
		crashes,
		seen,
		early / math.max(1, seen),
		off,
		opened,
		healed,
		short,
		turned,
		spent / times * 1000
	)
)
