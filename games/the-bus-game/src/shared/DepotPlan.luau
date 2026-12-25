--!strict
--[[ DepotPlan: where everything stands in the yard. Server (what you bump into, where you appear) and client (what you see) read
it. The yard lies far away from the road; inside it x runs to the left, z to the buses, and the ground is as high as beside every
bus (BusPlan.GROUND).
  DepotPlan.BUS[i]                 the frame of a bus: BusPlan holds inside it
  DepotPlan.busAt(point) -> i?     whoever stands there is in this bus ]]
local BusPlan = require(script.Parent.BusPlan)
local Tune = require(script.Parent.Sim.Tune)

local DepotPlan = {}
local v3, cf = Vector3.new, CFrame.new

DepotPlan.ORIGIN = cf(6000, 0, 0)
DepotPlan.GROUND = BusPlan.GROUND
DepotPlan.X, DepotPlan.Z0, DepotPlan.Z1 = 66, -52, 44 -- the walls: -X to X, Z0 behind the people, Z1 behind the buses
DepotPlan.TURN = math.rad(28) -- slantwise, so that you see the faces of the buses and their doors
DepotPlan.STEP = 36

DepotPlan.BUS = {} :: { CFrame }
for i = 1, Tune.DEPOT.BUSES do
	local x = (i - (Tune.DEPOT.BUSES + 1) / 2) * DepotPlan.STEP
	DepotPlan.BUS[i] = DepotPlan.ORIGIN * cf(x, 0, 14) * CFrame.Angles(0, DepotPlan.TURN, 0)
end

-- the seats people can take in the yard: 0 is the wheel, the others are places of BusPlan.SEATS
DepotPlan.SEATS = { 2, 4, 1, 3, 6, 8 }
function DepotPlan.seat(bus: number, seat: number): CFrame
	return DepotPlan.BUS[bus] * (if seat == 0 then BusPlan.DRIVER else BusPlan.SEATS[seat].at)
end

local function facing(x: number, z: number, tx: number, tz: number): CFrame
	return DepotPlan.ORIGIN * CFrame.lookAt(v3(x, BusPlan.GROUND, z), v3(tx, BusPlan.GROUND, tz))
end
-- in front of the door of a bus, looking at it
function DepotPlan.before(bus: number, n: number): CFrame
	local door = DepotPlan.BUS[bus] * cf(BusPlan.STEP_OUT.Position + v3(7 + (n % 2) * 2.5, 0, (n % 3 - 1) * 3.5))
	local to = (DepotPlan.BUS[bus] * cf(BusPlan.DOOR.Position)).Position
	return CFrame.lookAt(door.Position, v3(to.X, door.Position.Y, to.Z))
end
-- what stands at the side: a board with the town, and the door of Lou's workshop
DepotPlan.BOARD = facing(-44, -30, 0, -20)
DepotPlan.LOU = facing(58, -28, 0, -28)
DepotPlan.BENCHES = { facing(24, -46, 24, 0), facing(-18, -46, -18, 0) }
DepotPlan.LAMPS = { v3(44, 0, -42), v3(4, 0, -47), v3(-34, 0, -44), v3(56, 0, 2), v3(-60, 0, 0) }
DepotPlan.TREES = { v3(-52, 0, -14), v3(-14, 0, -32) }

function DepotPlan.busAt(point: Vector3): number?
	for i, frame in DepotPlan.BUS do
		local p = frame:PointToObjectSpace(point)
		if
			math.abs(p.X) < BusPlan.WIDTH / 2 - 0.3
			and math.abs(p.Z) < BusPlan.LENGTH / 2
			and p.Y > -0.5
			and p.Y < BusPlan.HEIGHT
		then
			return i
		end
	end
	return nil
end

return DepotPlan
