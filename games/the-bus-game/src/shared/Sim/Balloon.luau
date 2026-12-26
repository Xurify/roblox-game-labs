--!strict
--[[ Balloon: how big the balloon over the bus is and where. Only numbers: client/Bus/Blimp draws it, and the tests drive it through
every road and look whether it touches anything. In the frame of the bus, floor y = 0, front -Z.
  Balloon.shape(k, room) -> sx, sy, sz, y, z     k: 0 rolled up, 1 full. room: 0 ducked, 1 upright (SkyWay.spread)
                                                 sx, sy, sz stretch it, y and z are its middle ]]
local Balloon = {}

Balloon.LONG, Balloon.WIDE, Balloon.HIGH = 58, 11.2, 10.4 -- from end to end; half of the other two
Balloon.EDGE = 0.75 -- so far the swelling between two seams and the ropes stand out
Balloon.MID = 3 -- z of its middle over the bus
Balloon.REST = 17.9 -- under it: the luggage on the roof
Balloon.FLAT = { 0.96, 0.36, 0.84 } -- ducked, soft on the roof
Balloon.ROLL_Z = 21.4 -- where the roll lies

local function soft(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- a little too much, and back
local function swell(x: number): number
	x = math.clamp(x, 0, 1)
	return if x >= 1 then 1 else 1 - (1 - x) ^ 2.2 * math.cos(x * 6.5)
end

function Balloon.shape(k: number, room: number): (number, number, number, number, number)
	local grown, up = swell((k - 0.08) / 0.92), soft(room)
	local flat = Balloon.FLAT
	local sx = (flat[1] + (1 - flat[1]) * up) * (0.34 + 0.66 * grown)
	-- ducked there is no room for the little too much
	local tall = grown + (math.min(grown, 1) - grown) * (1 - up)
	local sy = math.max((flat[2] + (1 - flat[2]) * up) * (0.06 + 0.94 * tall), 0.02)
	local sz = (flat[3] + (1 - flat[3]) * up) * (0.16 + 0.84 * soft((k - 0.1) / 0.75))
	-- it swells out of its roll at the back of the roof and creeps forward over the bus
	local from = Balloon.ROLL_Z - 6
	local z = from + (Balloon.MID - from) * soft((k - 0.12) / 0.7)
	return sx, sy, sz, Balloon.REST + (Balloon.HIGH + Balloon.EDGE) * sy + 1.1 * up * tall, z
end

return Balloon
