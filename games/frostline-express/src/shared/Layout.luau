--!strict
-- Where everything stands. The server builds invisible colliders and prompts from these numbers and the
-- client hangs the sculpted train on the same ones, so the two can never drift apart.
local Layout = {}

Layout.CarLength = 24
Layout.CarPitch = 28
Layout.FloorY = 4
Layout.HalfWidth = 8
Layout.WallTop = 9.6 -- wall height above the floor, where the arched ceiling springs
Layout.RoofTop = 13
Layout.DoorX = 9 -- platform door, offset from a carriage's centre
Layout.DoorWidth = 4.6
Layout.DoorHeight = 8.2
Layout.EndDoorWidth = 5.4
Layout.NoseX = -104 -- front of the boiler
Layout.CabFrontX = -67 -- the backhead: firebox, gauges
Layout.PlatformX0 = -134
Layout.PlatformX1 = 86
Layout.PlatformZ0 = 9
Layout.PlatformZ1 = 29
Layout.PlatformZ = 18

function Layout.carX(i: number): number
	return (i - 3) * Layout.CarPitch
end

local F = Layout.FloorY
local W = Layout.HalfWidth
local x1, x2, x3, x4, x5 = Layout.carX(1), Layout.carX(2), Layout.carX(3), Layout.carX(4), Layout.carX(5)

Layout.Spawn = CFrame.lookAt(Vector3.new(-116, F + 3, 18.5), Vector3.new(-60, F + 3, 11))
-- the same crew rides again: beside the first door, two strides from the engine
Layout.Alongside = CFrame.lookAt(Vector3.new(-62, F + 3, 15), Vector3.new(-40, F + 3, 11))
Layout.Aboard = CFrame.lookAt(Vector3.new(x1 + 5, F + 3, 1), Vector3.new(-67, F + 3, 0))
Layout.Brig = Vector3.new(x5 + 18, F + 3, 0)

export type Job = {
	kind: string,
	at: Vector3, -- centre of the thing you work on
	size: Vector3, -- prompt part
	stand: Vector3, -- where a crew member stands to do it
	car: number,
	reach: number,
}

Layout.Jobs = {
	Shovel = {
		kind = "Shovel",
		at = Vector3.new(-66.4, F + 3.4, 0),
		size = Vector3.new(1.2, 4, 4),
		stand = Vector3.new(-61.5, F + 3, 0.5),
		car = 1,
		reach = 12,
	},
	Repair = {
		kind = "Repair",
		at = Vector3.new(x1 - 2, F + 4.6, -W + 0.6),
		size = Vector3.new(4.4, 3.4, 0.6),
		stand = Vector3.new(x1 - 2, F + 3, -W + 3),
		car = 1,
		reach = 9,
	},
	Cook = {
		kind = "Cook",
		at = Vector3.new(x3 - 7, F + 3, -W + 2),
		size = Vector3.new(4.6, 3.6, 3),
		stand = Vector3.new(x3 - 7, F + 3, -W + 5),
		car = 3,
		reach = 9,
	},
	Stoke = {
		kind = "Stoke",
		at = Vector3.new(x4 + 9, F + 2.6, -W + 2.2),
		size = Vector3.new(2.4, 4, 2.4),
		stand = Vector3.new(x4 + 6.6, F + 3, -W + 4.4),
		car = 4,
		reach = 9,
	},
	FixBrakes = {
		kind = "FixBrakes",
		at = Vector3.new(x5 + 10, F + 4.4, -5.2),
		size = Vector3.new(1, 3.4, 3.4),
		stand = Vector3.new(x5 + 7.4, F + 3, -4.6),
		car = 5,
		reach = 9,
	},
	GatherCoal = {
		kind = "GatherCoal",
		at = Vector3.new(-38, F + 1.4, 22),
		size = Vector3.new(6, 3, 5),
		stand = Vector3.new(-38, F + 3, 17.6),
		car = 6,
		reach = 12,
	},
	GatherMeat = {
		kind = "GatherMeat",
		at = Vector3.new(-6, F + 1.4, 23),
		size = Vector3.new(4, 3, 3),
		stand = Vector3.new(-6, F + 3, 19),
		car = 6,
		reach = 12,
	},
	Search = {
		kind = "Search",
		at = Vector3.new(26, F + 1.6, 22),
		size = Vector3.new(5, 3.4, 4),
		stand = Vector3.new(26, F + 3, 18),
		car = 6,
		reach = 12,
	},
	ThrowSwitch = {
		kind = "ThrowSwitch",
		at = Vector3.new(58, F + 2.4, 17),
		size = Vector3.new(2, 5, 2),
		stand = Vector3.new(55, F + 3, 17),
		car = 6,
		reach = 12,
	},
} :: { [string]: Job }

-- The watchman's clock in each carriage: turn the key to prove somebody walked the train.
function Layout.watchClock(i: number): Vector3
	return Vector3.new(Layout.carX(i) + 6, F + 5.4, W - 0.45)
end

Layout.Booths = {
	{ tab = "Merchant", name = "Night Merchant", x = -92 },
	{ tab = "Loom", name = "Coat Loom", x = -76 },
	{ tab = "Bulletin", name = "Station Bulletin", x = -26 },
	{ tab = "Locker", name = "Lost Luggage", x = 14 },
	{ tab = "SwapPost", name = "Swap Post", x = 44 },
}
Layout.BoothZ = 25.5

-- Loose standing places inside each carriage, clear of furniture and near the aisle.
Layout.Spots = {
	{
		Vector3.new(x1 + 2, F + 3, 4),
		Vector3.new(x1 - 4, F + 3, 4.6),
		Vector3.new(x1 + 7, F + 3, -4),
		Vector3.new(x1 + 1, F + 3, -4),
	},
	{
		Vector3.new(x2 + 3, F + 3, 3),
		Vector3.new(x2 + 6, F + 3, -2.6),
		Vector3.new(x2 - 5, F + 3, 3),
		Vector3.new(x2 + 9, F + 3, 2.6),
	},
	{
		Vector3.new(x3 + 3, F + 3, -3),
		Vector3.new(x3 - 2, F + 3, -2),
		Vector3.new(x3 + 7, F + 3, -4),
		Vector3.new(x3 + 9, F + 3, 2.6),
		Vector3.new(x3 - 9, F + 3, 1.4),
		Vector3.new(x3 + 1, F + 3, 1.6),
	},
	{
		Vector3.new(x4 - 8, F + 3, 3),
		Vector3.new(x4 - 1, F + 3, 3.4),
		Vector3.new(x4 + 4, F + 3, 2.4),
		Vector3.new(x4 + 5, F + 3, -2),
	},
	{
		Vector3.new(x5 - 7, F + 3, 1.6),
		Vector3.new(x5 - 1, F + 3, -1.4),
		Vector3.new(x5 + 5, F + 3, 2.4),
		Vector3.new(x5 + 8, F + 3, 3),
	},
} :: { { Vector3 } }

return Layout
