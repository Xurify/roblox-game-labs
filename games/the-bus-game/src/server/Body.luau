--!strict
--[[ Body: everything of the bus you can bump into, plain invisible boxes made from BusPlan. The beautiful bus is only
drawn on each player's computer and never collides. Also the flat ground beside the bus and the driver's seat. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local Body = {}

export type Body = { folder: Folder, door: Part, ground: Part, seat: Seat, folded: (boolean) -> () }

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
	box("Counter", BusPlan.TEA.X, 1.5, 22.2, 4.2, 3, 2.6)
	box("Rack", BusPlan.BLANKETS.X, 1.5, -13.4, 4.2, 3, 1.4)
	box("Case", BusPlan.CASE.X, 1, BusPlan.CASE.Z - 0.04, 1.5, 2, 1.06) -- the shelf with the pencils, beside the blankets
	box("Dash", BusPlan.DRIVER.X + 0.4, 1.6, -21.7, 5.4, 3.2, 3.8) -- up to the front wall, nobody gets behind it
	box("Nose", 3.25, H / 2, -22.2, 11, H, 2.4) -- nobody stands between the driver and the road
	local chest = BusPlan.CHEST
	box(
		"Chest",
		(chest.x0 + chest.x1) / 2,
		chest.high / 2,
		(chest.z0 + chest.z1) / 2,
		chest.x1 - chest.x0,
		chest.high,
		chest.z1 - chest.z0
	)
	local box1 = BusPlan.LOST_BOX.Position
	box("LostBox", box1.X, 1.5, box1.Z, 3.2, 3, 3.6)
	-- the benches. The cushions of 7 to 9 are up against their backs until somebody has bought them
	local fold: { { part: Part, solid: BusPlan.Solid } } = {}
	for _, b in BusPlan.benches() do
		local x, z, wide, deep = (b.x0 + b.x1) / 2, (b.z0 + b.z1) / 2, b.x1 - b.x0, b.z1 - b.z0
		local p = box("Bench", x, b.high / 2, z, wide, b.high, deep)
		if b.bench > 6 and b.high < BusPlan.BENCH.TOP then
			table.insert(fold, { part = p, solid = b })
		end
	end
	local function folded(up: boolean)
		for _, f in fold do
			local z0, z1 = if up then f.solid.z1 - 0.6 else f.solid.z0, f.solid.z1
			f.part.Size = Vector3.new(f.part.Size.X, f.part.Size.Y, z1 - z0)
			f.part.Position = Vector3.new(f.part.Position.X, f.part.Position.Y, (z0 + z1) / 2)
		end
	end
	folded(true)
	-- the roof, with a low rail nobody falls over. Stairs and the second floor open it: docs/contract.md, WATER
	local R = BusPlan.ROOF_Y
	box("Roof", 0, R - 0.5, 0, W, 1, L)
	for _, side in { -1, 1 } do
		box("Rail", side * W / 2, R + 2.5, 0, 0.6, 6, L)
		box("RailEnd", 0, R + 2.5, side * L / 2, W, 6, 0.6)
	end
	-- two steps down to the road
	local step = box("Step", W / 2 + 1.2, -1.15, dz, 3, 0.7, dw + 2)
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
	return { folder = folder, door = door, ground = ground, seat = seat, folded = folded }
end

return Body
