--!strict
-- Where everything stands in the volcano's mouth. The server builds plain collision from this and the
-- client dresses the same spots with sculpted meshes, so both always agree.

local Layout = {}

export type Ring = { center: Vector3, radius: number }

Layout.LakeY = -24 -- surface of the molten lake
Layout.Crater = Vector3.new(0, 0, -96)

Layout.HubRing = { center = Vector3.new(0, 0, 12), radius = 38 } :: Ring
Layout.Spawn = Vector3.new(0, 3, 36)

Layout.Anvil = Vector3.new(-20, 0, 8)
Layout.Smelter = Vector3.new(-27, 0, -8)
Layout.Merchant = Vector3.new(25, 0, 2)
Layout.Board = Vector3.new(27, 0, 20)
Layout.Chest = Vector3.new(-24, 0, 26)
-- The Big Bell: the tower's foot, and the pad you swing from (it faces the tower).
Layout.Bell = Vector3.new(-32, 0, 17)
Layout.BellPad = Vector3.new(-22.5, 0, 17)
Layout.BellRail = { foot = 4, perMetre = 0.9 } -- studs: where 0 m sits, and how tall a metre is
Layout.Dummies = { Vector3.new(-7, 0, 20), Vector3.new(0, 0, 17), Vector3.new(7, 0, 20) }

Layout.Portals = (
	{
		pit = Vector3.new(0, 0, -19),
		boss = Vector3.new(17, 0, -13),
		duel = Vector3.new(-14, 0, -15),
	}
) :: { [string]: Vector3 }

Layout.Arenas = (
	{
		pit = { center = Vector3.new(0, -7, -84), radius = 46 },
		boss = { center = Vector3.new(134, -7, -150), radius = 50 },
		duel = { center = Vector3.new(-116, -7, -132), radius = 26 },
	}
) :: { [string]: Ring }

-- The great anvil and the hammer chained above it.
Layout.Landmark = Vector3.new(0, -14, -166)

return Layout
