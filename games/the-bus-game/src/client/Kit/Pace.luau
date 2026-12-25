--!strict
--[[ Pace: everything that carves or paints in the background shares one small slice of every frame.
Before, the road, the places, the sky and every picture had a clock of their own, and each builder that woke up set the clock back:
twenty builders at once took twenty slices, 70 to 90 ms in one frame. Now they stand in one line, and the slice is for all together.
  Pace.rest()  call it often while building: goes on at once while there is time left, otherwise waits for its turn ]]
local RunService = game:GetService("RunService")

local Pace = {}
Pace.fast = false -- behind the loading page nobody needs 60 pictures a second: there everybody gets a whole turn in every frame
Pace.FAST = 0.025
Pace.SHARE = 0.3 -- of a frame: 1.25 ms at 240 pictures a second, 5 ms at 60
Pace.LEAST, Pace.MOST = 0.00125, 0.005
Pace.hurry = false -- something on the way is not ready yet: a bigger slice, so that nobody drives into haze
Pace.HURRY = 0.009
Pace.start = false -- the title is up and its buttons work, behind it the bus is made: most of a frame, but never a whole one
Pace.START = 0.017
-- for measuring: seconds of work, turns, the longest turn
Pace.spent = { work = 0, turns = 0, longest = 0, late = 0 }

local clock = os.clock
local line: { thread } = {}
local first, last = 1, 0
local till = 0 -- when the slice of this frame is used up
local mine: thread? = nil -- whose turn it is

function Pace.rest()
	local me = coroutine.running()
	if (mine == me or Pace.fast) and clock() < till then
		return
	end
	last += 1
	line[last] = me
	coroutine.yield()
end

function Pace.waiting(): number
	return last - first + 1
end

RunService.Heartbeat:Connect(function(dt: number)
	if first > last then
		return
	end
	local now = clock()
	till = now
		+ (
			if Pace.start
				then Pace.START
				elseif Pace.hurry then Pace.HURRY
				else math.clamp(dt * Pace.SHARE, Pace.LEAST, Pace.MOST)
		)
	local spent = Pace.spent
	-- who asks again in this frame comes after `stop` and waits for the next one
	local stop = last
	while first <= stop and (now < till or Pace.fast) do
		if Pace.fast then
			till = now + Pace.FAST
		end
		local thread = line[first]
		line[first] = nil :: any
		first += 1
		if coroutine.status(thread) == "suspended" then
			mine = thread
			task.spawn(thread)
			mine = nil
			local t = clock()
			spent.work += t - now
			spent.turns += 1
			spent.longest = math.max(spent.longest, t - now)
			if t - till > 0.002 then
				spent.late += 1
			end
			now = t
		end
	end
	if first > last then
		first, last = 1, 0
	end
end)

return Pace
