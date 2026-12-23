--!strict
--[[ Where everything stands. The bedroom hangs high above the middle of its own dream, so the way down is a real way.
Studs from the session's origin. The room looks towards -z: the headboards are at -z, the camera sits at +z. ]]
local Place = {}

Place.RoomY = 320 -- floor of the bedroom
Place.Room = Vector3.new(30, 14, 25) -- inside: width, height, depth
Place.Far = 4000 -- from one group of four to the next
Place.Beds = {
	Vector3.new(0, 0, -3),
	Vector3.new(-9.4, 0, -3),
	Vector3.new(9.4, 0, -3),
	Vector3.new(9.6, 0, 6.5),
}
Place.Mattress = 2.3 -- top of the bed above the floor
local STAND = 3 -- a Roblox character's middle above its feet

function Place.origin(group: number): Vector3
	return Vector3.new((group - 1) * Place.Far, 0, 0)
end

-- sitting up in bed, looking at the clock
function Place.seat(slot: number): CFrame
	return CFrame.new(Place.Beds[slot] + Vector3.new(0, Place.RoomY + Place.Mattress + 1.5, -1.2))
		* CFrame.Angles(0, math.pi, 0)
end
-- flat on the back, head on the pillow; `floor` = height of whatever the bed stands on
function Place.lying(slot: number, floor: number): CFrame
	return CFrame.new(Place.Beds[slot] + Vector3.new(0, floor + Place.Mattress + 0.7, -0.6))
		* CFrame.Angles(-math.pi / 2, 0, 0)
		* CFrame.Angles(0, math.pi, 0)
end
-- on your feet in the dream, where the bed came down
function Place.landed(slot: number, ground: number): CFrame
	return CFrame.new(Place.Beds[slot] + Vector3.new(0, ground + STAND, 0))
end

return Place
