--!strict
-- Where everything stands in Driftport. The server builds plain colliders from this table and the client
-- builds the sculpted port from the same one, so the two always line up.

export type Stall = {
	name: string,
	panel: string,
	pos: Vector3,
	size: Vector3,
	roof: Color3,
	roof2: Color3,
	icon: string,
}

local C = Color3.fromRGB

local Layout = {}

Layout.DeckTop = 6.5 -- walker deck height above the ride line
Layout.BerthX = 180 -- dock centre; a 40-long deck puts the stern gate at the ramp
Layout.Berths = { 52, -52, 156, -156, 260, -260 } -- z of each berth, best view first
Layout.Spawn = CFrame.lookAt(Vector3.new(86, 1.1, 2), Vector3.new(200, 1.1, 2))
Layout.Terrace = { x0 = -112, x1 = 104, z0 = -120, z1 = 120 } -- raised timber square, walk height 1
Layout.Walk = { x = 110, width = 14, half = 290 }
Layout.Chart = CFrame.new(98, 2.5, -20)
Layout.Board = CFrame.lookAt(Vector3.new(62, 12, -78), Vector3.new(40, 12, 0))

Layout.Statue = CFrame.new(440, -26, 6)
	* CFrame.Angles(0, math.rad(70), 0)
	* CFrame.Angles(math.rad(-4), 0, math.rad(8))
Layout.Hand = CFrame.new(408, -20, 196) * CFrame.Angles(0, math.rad(84), math.rad(-5))

Layout.Stalls = {
	{
		name = "Shipwright",
		panel = "upgrades",
		pos = Vector3.new(4, 1, -96),
		size = Vector3.new(30, 16, 20),
		roof = C(232, 92, 74),
		roof2 = C(255, 240, 214),
		icon = "hammer",
	},
	{
		name = "Drifting Merchant",
		panel = "merchant",
		pos = Vector3.new(-76, 1, -52),
		size = Vector3.new(16, 10, 12),
		roof = C(62, 66, 138),
		roof2 = C(255, 240, 214),
		icon = "tag",
	},
	{
		name = "Trading Post",
		panel = "trading",
		pos = Vector3.new(-82, 1, 32),
		size = Vector3.new(20, 12, 16),
		roof = C(44, 142, 146),
		roof2 = C(255, 240, 214),
		icon = "arrow-large-right",
	},
	{
		name = "Refinery",
		panel = "refinery",
		pos = Vector3.new(-36, 1, 94),
		size = Vector3.new(24, 16, 20),
		roof = C(140, 74, 107),
		roof2 = C(247, 178, 62),
		icon = "flame",
	},
	{
		name = "Crew Hall",
		panel = "crew",
		pos = Vector3.new(36, 1, 96),
		size = Vector3.new(26, 14, 20),
		roof = C(247, 178, 62),
		roof2 = C(62, 66, 138),
		icon = "two-people",
	},
	{
		name = "Outfitter",
		panel = "shop",
		pos = Vector3.new(-92, 1, -10),
		size = Vector3.new(14, 10, 12),
		roof = C(247, 178, 62),
		roof2 = C(255, 240, 214),
		icon = "star",
	},
} :: { Stall }

function Layout.stallCF(s: Stall): CFrame
	return CFrame.new(s.pos) * CFrame.Angles(0, math.atan2(-s.pos.X, -s.pos.Z) + math.pi, 0)
end

return Layout
