--!strict
-- Shared floor plan. The server builds plain colliders from it; the client dresses the same places with
-- sculpted meshes. Pure data: positions are local to each area's centre.
local Court = {}

Court.HubCenter = Vector3.new(0, 0, -170)
Court.HubHalf = Vector3.new(46, 0, 40)

-- The rooftop court. Team A plays from -X, team B from +X.
Court.HalfX = 58
Court.HalfZ = 38
Court.Covers = {
	{ x = -27, z = -17, yaw = 8 },
	{ x = -27, z = 17, yaw = -12 },
	{ x = 27, z = -17, yaw = 12 },
	{ x = 27, z = 17, yaw = -8 },
}
Court.CoverSize = Vector3.new(4, 5, 8)
Court.Pads = {
	Vector3.new(-9, 0, -24),
	Vector3.new(-9, 0, 0),
	Vector3.new(-9, 0, 24),
	Vector3.new(9, 0, -24),
	Vector3.new(9, 0, 0),
	Vector3.new(9, 0, 24),
}

export type Stall = { id: string, label: string, pos: Vector3, color: Color3 }
Court.Stalls = {
	{ id = "shop", label = "BAZAAR", pos = Vector3.new(-32, 0, 4), color = Color3.fromRGB(255, 181, 46) },
	{ id = "boxes", label = "VAULT", pos = Vector3.new(32, 0, 4), color = Color3.fromRGB(18, 200, 192) },
	{ id = "trade", label = "TRADE", pos = Vector3.new(0, 0, -30), color = Color3.fromRGB(107, 76, 154) },
	{ id = "crew", label = "CREWS", pos = Vector3.new(-26, 0, -22), color = Color3.fromRGB(255, 90, 77) },
	{ id = "locker", label = "LOCKER", pos = Vector3.new(26, 0, -22), color = Color3.fromRGB(255, 122, 60) },
	{ id = "quests", label = "QUESTS", pos = Vector3.new(30, 0, 26), color = Color3.fromRGB(255, 246, 234) },
} :: { Stall }

Court.SkyCenter = Vector3.new(600, 40, 0)

return Court
