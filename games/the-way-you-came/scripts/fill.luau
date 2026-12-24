--!nocheck
-- Does the house fill up with you? lune run scripts/fill [runs]: dolls in the house on every trip, and how many of all
-- dolls ever walk out of the door and in again. A careful player, five people a night.
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Run = require("../src/shared/Sim/Run")
local RUNS = tonumber(process.args[1]) or 15
local tick = Run.tick
local trips, all, again, id = {}, {}, {}, 0
Run.tick = function(run, t)
	tick(run, t)
	local c = trips[run.trip]
	if run.state ~= "run" or not c then
		return
	end
	local n = 0
	for _, l in run.lines do
		for k, d in l.dolls do
			local key = id .. ":" .. k
			all[key] = true
			if d.state == "in" then
				n += 1
				if d.z < -1 and t - l.began - k * 15 > 10 then
					again[key] = true
				end
			end
		end
	end
	c.ticks += 1
	c.sum += n
	c.max = math.max(c.max, n)
	c.limit = Run.most(run)
end
local function size(list)
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end
for _, n in { 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12 } do
	local house = Night.make(n)
	local lane = Bots.lane(house)
	trips, all, again = {}, {}, {}
	for i = 1, 5 do
		trips[i] = { ticks = 0, sum = 0, max = 0, limit = 0 }
	end
	for i = 1, RUNS do
		id = i
		Bots.play(house, "wait", i + 700, lane, 5)
	end
	local text = string.format("night %2d", n)
	for i, c in trips do
		text ..= string.format(" | trip %d: %.1f, at most %d of %d", i, c.sum / math.max(1, c.ticks), c.max, c.limit)
	end
	print(text .. string.format(" | walk out again: %d%%", size(again) / math.max(1, size(all)) * 100))
end
