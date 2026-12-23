--!strict
--[[ Body: everything of the bus you can bump into, plain invisible boxes made from BusPlan. The beautiful bus is only
drawn on each player's computer and never collides. Also the flat ground beside the bus and the driver's seat. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local Body = {}

export type Body = { folder: Folder, door: Part, ground: Part, seat: Seat }

function Body.new(): Body
	local folder = Instance.new("Folder")
	folder.Name = "BusBody"
	local function box(name: string, x: number, y: number, z: number, w: number, h: number, d: number): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Transparency = 1
		p.CastShadow = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = Vector3.new(w, h, d)
		p.Position = Vector3.new(x, y, z)
		p.Parent = folder
		return p
	end
	local W, L, H = BusPlan.WIDTH, BusPlan.LENGTH, BusPlan.HEIGHT
	local dz, dw = BusPlan.DOOR.Position.Z, BusPlan.DOOR_WIDTH
	box("Floor", 0, -0.75, 0, W, 1.5, L)
	box("Left", -W / 2, H / 2, 0, 0.6, H, L)
	local front = -L / 2
	box("RightFront", W / 2, H / 2, (front + dz - dw / 2) / 2, 0.6, H, dz - dw / 2 - front)
	box("RightBack", W / 2, H / 2, (dz + dw / 2 + L / 2) / 2, 0.6, H, L / 2 - dz - dw / 2)
	box("Front", 0, H / 2, front + 1.5, W, H, 0.6)
	box("Back", 0, H / 2, L / 2, W, H, 0.6)
	box("Counter", -4, 1.5, 22, 4, 3, 2.6)
	box("Rack", 4, 1.5, 22, 4, 3, 2.6)
	box("Dash", -3.2, 1.6, -20.8, 5.4, 3.2, 2)
	for _, z in BusPlan.ROW_Z do
		for _, side in { -1, 1 } do
			box("SeatBox", side * (BusPlan.SEAT_X + 0.4), 1, z, 3.6, 2, 3)
			box("SeatBack", side * (BusPlan.SEAT_X + 0.4), 2.4, z + 1.8, 3.6, 4.8, 0.6)
		end
	end
	-- the roof, with a low rail nobody falls over
	local R = BusPlan.ROOF_Y
	box("Roof", 0, R - 0.5, 0, W, 1, L)
	for _, side in { -1, 1 } do
		box("Rail", side * W / 2, R + 2.5, 0, 0.6, 6, L)
		box("RailEnd", 0, R + 2.5, side * L / 2, W, 6, 0.6)
	end
	-- two steps down to the road
	local step = box("Step", W / 2 + 1.2, -1.15, dz, 3, 0.7, dw)
	step.Orientation = Vector3.new(0, 0, -26)
	local door = box("Door", W / 2, H / 2, dz, 0.8, H, dw)
	local area = BusPlan.STOP
	local ground = box(
		"Ground",
		(area.x1 - 60) / 2,
		BusPlan.GROUND - 2,
		(area.z0 + area.z1) / 2,
		area.x1 + 60,
		4,
		area.z1 - area.z0 + 40
	)
	local seat = Instance.new("Seat")
	seat.Name = "Driver"
	seat.Anchored = true
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = false -- only the server puts somebody here
	seat.CanQuery = false
	seat.Size = Vector3.new(2, 1, 2)
	seat.CFrame = BusPlan.DRIVER * CFrame.new(0, -0.5, 0)
	seat.Parent = folder
	folder.Parent = workspace
	return { folder = folder, door = door, ground = ground, seat = seat }
end

return Body
