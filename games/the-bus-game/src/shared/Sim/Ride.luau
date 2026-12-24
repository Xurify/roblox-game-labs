--!strict
-- What is left of the night rules: three things that Moments, Sounds and tests/moments.spec still read. The trip is in Sim/Trip.
local Ride = {}

Ride.SPEED = 46 -- studs a second, for the landscape
Ride.WALK_OFF = 7.5 -- somebody walks past you and out in so many seconds

-- how much the road pulls to one side, -1 to 1
function Ride.bend(seed: number, dist: number): number
	local a = (seed % 97) / 97 * 6.28
	local b = (seed % 61) / 61 * 6.28
	return math.sin(dist / 3.1 + a) * 0.6 + math.sin(dist / 7.3 + b) * 0.4
end

return Ride
