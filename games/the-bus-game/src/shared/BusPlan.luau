--!strict
--[[ BusPlan: where everything in the bus is. The bus stands still at the origin and faces -Z; the floor is y = 0.
Everybody (server, bus model, passengers, camera) reads these places, nobody types them again. ]]
local BusPlan = {}

BusPlan.WIDTH = 13
BusPlan.LENGTH = 48
BusPlan.HEIGHT = 11
BusPlan.ROWS = 5 -- row 1 is right behind the driver, row 5 is at the back
BusPlan.ROW_Z = { -9, -2.5, 4, 10.5, 17 }
BusPlan.SEAT_X = 4.1 -- left seats at -x, right seats at +x
BusPlan.SEAT_Y = 2.1 -- top of the cushion

BusPlan.DRIVER = CFrame.new(-3.6, 2.9, -17.1)
BusPlan.MIRROR = CFrame.new(-1.2, 8.6, -21.5) -- looks back along the bus
BusPlan.DOOR = CFrame.new(6.5, 0, -16) -- middle of the doorway, floor height, on the right side
BusPlan.DOOR_WIDTH = 5
BusPlan.STEP_OUT = CFrame.new(12, -1.5, -16) -- the ground in front of the door
BusPlan.TEA = CFrame.new(-3.6, 3, 22)
BusPlan.BLANKETS = CFrame.new(3.6, 3, 22)
BusPlan.LAMP = CFrame.new(4.8, 5, -12.6)
BusPlan.CORD_Y = 8 -- the cord runs along both sides under the ceiling
BusPlan.LADDER = CFrame.new(0, 0, 23)
BusPlan.ROOF_Y = 11.4

-- Where a stop may be. Nothing of a stop is ever at x < 10: there is the road and the bus.
BusPlan.GROUND = -1.5 -- the ground around the bus
BusPlan.STOP = { x0 = 10, x1 = 230, z0 = -130, z1 = 90, y0 = -60, y1 = 140 }
BusPlan.CLEAR = 6 -- studs around STEP_OUT that stay flat and empty: here everybody gets on and off

export type Side = "L" | "R"

function BusPlan.seat(row: number, side: Side): CFrame
	local x = if side == "L" then -BusPlan.SEAT_X else BusPlan.SEAT_X
	return CFrame.new(x, BusPlan.SEAT_Y, BusPlan.ROW_Z[row])
end

return BusPlan
