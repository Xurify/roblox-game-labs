--!strict
--!native
--[[ Shore: the shape of the river valley, in heights of the map. s = studs along the leg, x = beside the road.
The floor of the bus lies at Shore.road(s, length) while its wheels are on the ground, and FLOAT above the bed when it swims.
  0 to 0.28     the road runs down the hill, with the whole river below it
  to 0.41       the ford: a hand of water over the stones. Here the lever is pulled
  to 0.85       the old road lies deep under the bus
  to the end    it comes up again, and the stop is on dry land ]]
local Shore = {}

Shore.WATER = -5
Shore.FLOAT = Shore.WATER + 2.5 -- BusPlan.WATER_Y.boat seen from the map
Shore.TOP = 21
Shore.FORD = -3.6
Shore.DEEP = -16
Shore.LEG = 2300 -- 50 s

local clamp, noise = math.clamp, math.noise
local function ease(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Shore.ease = ease

function Shore.road(s: number, length: number?): number
	local L = length or Shore.LEG
	local down = Shore.TOP + (Shore.FORD - Shore.TOP) * ease(L * 0.055, L * 0.285, s)
	local deep = (Shore.DEEP - Shore.FORD) * ease(L * 0.405, L * 0.52, s)
	local up = -Shore.DEEP * ease(L * 0.845, L * 0.975, s)
	return down + deep + up
end

-- the ground at x beside the road
function Shore.ground(x: number, s: number, length: number?): number
	local L = length or Shore.LEG
	local road = Shore.road(s, L)
	local side = math.abs(x)
	-- land at both ends, the valley floor between them
	local near = 1 - ease(L * 0.2, L * 0.39, s + noise(x * 0.012, 3.3) * 160)
	local far = ease(L * 0.86, L * 0.95, s + noise(x * 0.012, 8.1) * 120)
	local land = math.max(near, far)
	local bumps = noise(x * 0.021, s * 0.017, 1.7) * 5 + noise(x * 0.06, s * 0.05, 4.2) * 1.4
	local out
	if x > 0 then
		-- a hill to the right that ends in the water
		out = road - 2.2 + ease(26, 170, x) * 34 * land + bumps * ease(20, 60, x)
	else
		-- to the left it falls to the river at once
		out = road - 2.2 - ease(24, 95, side) * math.max(road + 15, 6) + bumps * ease(20, 60, side)
	end
	local bed = -13 + bumps * 0.5
	local shoulder = road - 2.1
	local ground = bed + (out - bed) * land
	return shoulder + (ground - shoulder) * ease(15.5, 27, side)
end

return Shore
