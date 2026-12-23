--!nocheck
-- How good the forecast of crashes is: lune run scripts/cracks [runs]
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Run = require("../src/shared/Sim/Run")
local RUNS = tonumber(process.args[1]) or 20
local crashes, seen, early, off, healed, opened, why = 0, 0, 0, 0, 0, 0, {}
local clock = 0
local tick = Run.tick
local times, spent = 0, 0
Run.tick = function(run, t)
	local a = os.clock()
	local n = #run.events
	tick(run, t)
	spent += os.clock() - a
	times += 1
	for i = n + 1, #run.events do
		local e = run.events[i]
		e.t = t
	end
end
for _, n in { 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12 } do
	local h = Night.make(n)
	for i = 1, RUNS do
		for _, how in { "wait", "clumsy" } do
			local o = Bots.play(h, how, i, nil, 3)
			local open = {}
			for _, e in o.events do
				local d = e.data
				if e.topic == "crack" then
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
						why[(e.t - c[1]) // 1] = (why[(e.t - c[1]) // 1] or 0) + 1
					end
				end
			end
		end
	end
end
print("crashes", crashes, "with a crack", seen, "mean warning", early / math.max(1, seen), "farthest off, studs", off)
print("cracks opened", opened, "closed again", healed, "ms a tick", spent / times * 1000)
for s = 0, 7 do print("  warned", s, "to", s + 1, "s:", why[s] or 0) end
