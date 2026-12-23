--!strict
-- The clubhouse roof between rounds: painted deck, six stalls built as real street furniture, planters,
-- pennants, and the two buildings that carry the hub and the court.
local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Flat = require(script.Parent:WaitForChild("Flat", 10) :: ModuleScript) :: any
local Rooftop = require(script.Parent:WaitForChild("Rooftop", 10) :: ModuleScript) :: any
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10) :: Folder
local Court = require(Shared:WaitForChild("Court", 10) :: ModuleScript) :: any

local Hub = {}

local rgb = Color3.fromRGB
local V2 = Vector2.new
local V3 = Vector3.new
local PI = math.pi
local CENTER: Vector3 = Court.HubCenter
local HX, HZ = Court.HubHalf.X, Court.HubHalf.Z

local CREAM = rgb(250, 236, 214)
local WOOD = rgb(176, 112, 74)
local WOOD2 = rgb(142, 84, 62)
local STEEL = rgb(72, 66, 104)
local INK = rgb(30, 34, 66)

local flags: { { part: BasePart, cf: CFrame, phase: number } } = {}

local function deck(): MeshPart?
	local b = Mesh.new()
	local f = Flat.new(b, CFrame.new(0, 0.03, 0))
	for i = 0, 22 do
		local x0 = -HX + i * 4
		local k = (i * 5) % 3
		local c = if k == 0 then rgb(238, 222, 200) elseif k == 1 then rgb(228, 212, 192) else rgb(246, 232, 212)
		f:rect(x0 + 0.08, -HZ, x0 + 3.92, HZ, c)
	end
	f:layer(3)
	f:rays(0, -6, 14, { -HX, -HZ, HX, HZ }, rgb(146, 206, 198), 0.1)
	f:layer()
	for _, s in Court.Stalls do
		local p: Vector3 = s.pos
		local toCenter = -p.Unit
		local spot = p + toCenter * 7
		f:line(V2(0, -6), V2(spot.X, spot.Z), 5, rgb(24, 140, 144))
	end
	f:layer()
	for _, s in Court.Stalls do
		local p: Vector3 = s.pos
		local spot = p - p.Unit * 7
		f:disc(spot.X, spot.Z, 7.2, INK, 36)
	end
	f:layer()
	for _, s in Court.Stalls do
		local p: Vector3 = s.pos
		local spot = p - p.Unit * 7
		f:disc(spot.X, spot.Z, 6.7, s.color, 36)
	end
	f:layer()
	f:disc(0, -6, 13.4, CREAM, 48)
	f:layer()
	f:disc(0, -6, 12.6, INK, 48)
	f:layer()
	f:burst(0, -6, 7, 12, 14, Theme.gold, 3)
	f:layer()
	f:disc(0, -6, 6.4, INK, 32)
	f:layer()
	f:disc(0, -6, 5.7, Theme.coral, 32)
	f:layer()
	f:arc(-7, -6, 4.4, 5.2, -0.85, 0.85, INK, 14)
	f:arc(7, -6, 4.4, 5.2, PI - 0.85, PI + 0.85, INK, 14)
	-- arrows that lead to the court gate
	f:layer()
	for i = 0, 3 do
		local z = 12 + i * 6
		f:poly({ V2(-4, z), V2(0, z + 3.4), V2(4, z), V2(4, z + 2), V2(0, z + 5.4), V2(-4, z + 2) }, Theme.gold)
	end
	return b:build({ smooth = 30, material = Enum.Material.Concrete, name = "Deck", uv = 9 })
end

-- Parapet, rail posts and the stair head.
local function edges(): MeshPart?
	local b = Mesh.new()
	local wall = rgb(28, 128, 136)
	for side = -1, 1, 2 do
		b:box(V3(2, 3.4, HZ * 2 + 4), 0.3, CFrame.new(side * (HX + 1), 1.5, 0), wall)
		b:box(V3(2.8, 0.6, HZ * 2 + 5), 0.2, CFrame.new(side * (HX + 1), 3.4, 0), CREAM)
	end
	b:box(V3(HX * 2 + 4, 3.4, 2), 0.3, CFrame.new(0, 1.5, -HZ - 1), wall)
	b:box(V3(HX * 2 + 5, 0.6, 2.8), 0.2, CFrame.new(0, 3.4, -HZ - 1), CREAM)
	for side = -1, 1, 2 do
		b:box(V3(HX - 9, 3.4, 2), 0.3, CFrame.new(side * (HX + 9) / 2, 1.5, HZ + 1), wall)
		b:box(V3(HX - 8.6, 0.6, 2.8), 0.2, CFrame.new(side * (HX + 9) / 2, 3.4, HZ + 1), CREAM)
	end
	-- gate arch to the court
	for side = -1, 1, 2 do
		b:box(V3(2.2, 17, 2.2), 0.3, CFrame.new(side * 9.6, 8, HZ + 1), INK)
		b:box(V3(3, 1, 3), 0.2, CFrame.new(side * 9.6, 0.4, HZ + 1), Theme.gold)
		for k = 0, 3 do
			b:box(V3(2.3, 1.1, 2.3), 0.05, CFrame.new(side * 9.6, 3 + k * 3.4, HZ + 1), Theme.gold)
		end
	end
	b:extrude({ V2(-13, 14), V2(12, 14), V2(13.4, 21.4), V2(-11.6, 21.4) }, 1.2, 0.2, CFrame.new(0, 0, HZ + 0.6), INK)
	b:extrude(
		{ V2(-12.2, 14.6), V2(11.6, 14.6), V2(12.8, 20.8), V2(-11, 20.8) },
		0.4,
		0.1,
		CFrame.new(0, 0, HZ - 0.2),
		Theme.coral
	)
	b:shade({ low = 0.75, high = 1.06, under = 0.2, grain = 0.05 })
	return b:build({ smooth = 30, material = Enum.Material.Concrete, name = "Parapet", uv = 8 })
end

local function plateSign(b: any, w: number, y: number, z: number, color: Color3)
	local h = 3.6
	b:extrude({
		V2(-w / 2 - 0.9, y - h / 2 - 0.3),
		V2(w / 2 + 0.2, y - h / 2 - 0.3),
		V2(w / 2 + 0.9, y + h / 2 + 0.3),
		V2(-w / 2 - 0.2, y + h / 2 + 0.3),
	}, 0.7, 0.12, CFrame.new(0, 0, z), INK)
	b:extrude({
		V2(-w / 2 - 0.5, y - h / 2),
		V2(w / 2 - 0.1, y - h / 2),
		V2(w / 2 + 0.5, y + h / 2),
		V2(-w / 2 + 0.1, y + h / 2),
	}, 0.3, 0.08, CFrame.new(0, 0, z - 0.4), color)
end

local function post(b: any, x: number, z: number, h: number, c: Color3)
	b:box(V3(0.55, h, 0.55), 0.1, CFrame.new(x, h / 2, z), c)
end

local BALLS = { rgb(255, 181, 46), rgb(255, 90, 77), rgb(18, 200, 192), rgb(255, 246, 234), rgb(140, 98, 196) }

local builders: { [string]: (any) -> () } = {}

-- market kiosk with a striped awning and shelves of balls
builders.shop = function(b: any)
	b:box(V3(11, 3.4, 3), 0.25, CFrame.new(0, 1.7, 0), WOOD)
	b:box(V3(11.8, 0.5, 3.8), 0.15, CFrame.new(0, 3.6, 0), CREAM)
	for i = -2, 2 do
		b:box(V3(1.7, 2.5, 0.3), 0.08, CFrame.new(i * 2.05, 1.7, -1.6), if i % 2 == 0 then Theme.coral else CREAM)
	end
	for _, x in { -5.3, 5.3 } do
		post(b, x, 1.6, 10, WOOD2)
		post(b, x, -1.6, 9, WOOD2)
	end
	b:box(V3(11, 7, 0.4), 0.1, CFrame.new(0, 6.5, 2.4), WOOD2)
	for s = 0, 1 do
		b:box(V3(10.4, 0.3, 1.5), 0.05, CFrame.new(0, 4.9 + s * 2.2, 1.6), WOOD)
		for i = 0, 5 do
			b:blob(
				V3(1.5, 1.5, 1.5),
				2,
				CFrame.new(-4.4 + i * 1.75, 5.85 + s * 2.2, 1.4),
				BALLS[(i + s * 2) % #BALLS + 1]
			)
		end
	end
	for i = 0, 7 do
		local x = -5.6 + i * 1.6
		local c = if i % 2 == 0 then Theme.gold else CREAM
		local cf = CFrame.new(x, 10.1, -0.7) * CFrame.Angles(-0.3, 0, 0)
		b:box(V3(1.6, 0.25, 6.6), 0.05, cf, c)
		b:lathe(
			{ V2(0, -0.12), V2(0.8, -0.12), V2(0.8, 0.12), V2(0, 0.12) },
			12,
			cf * CFrame.new(0, -0.2, -3.3) * CFrame.Angles(PI / 2 + 0.3, 0, 0),
			c
		)
	end
	plateSign(b, 12, 13.6, 0, Theme.gold)
end

-- a giant capsule machine
builders.boxes = function(b: any)
	b:lathe(
		{
			V2(0, 0),
			V2(4.6, 0),
			V2(4.6, 0.8),
			V2(3.8, 1.2),
			V2(3.5, 4.6),
			V2(4.2, 5),
			V2(4.2, 5.6),
			V2(3.2, 5.9),
			V2(0, 5.9),
		},
		28,
		nil,
		{
			INK,
			INK,
			Theme.teal,
			Theme.teal,
			Theme.teal,
			Theme.gold,
			Theme.gold,
			Theme.gold,
			INK,
		}
	)
	b:box(V3(2.6, 2.4, 1), 0.2, CFrame.new(0, 3, -3.4), CREAM)
	b:lathe(
		{ V2(0, 0), V2(0.8, 0), V2(0.8, 0.5), V2(0, 0.5) },
		14,
		CFrame.new(0, 3.3, -3.9) * CFrame.Angles(-PI / 2, 0, 0),
		Theme.gold
	)
	b:box(V3(1.9, 0.4, 0.4), 0.1, CFrame.new(0, 3.3, -4.5) * CFrame.Angles(0, 0, 0.6), INK)
	b:box(V3(2, 1.1, 0.5), 0.1, CFrame.new(0, 1.5, -3.95), INK)
	local rng = Random.new(8)
	for i = 1, 34 do
		local a = rng:NextNumber(0, PI * 2)
		local layer = (i - 1) % 3
		local r = rng:NextNumber(0.4, if layer == 0 then 2.6 elseif layer == 1 then 3 else 2.4)
		b:blob(
			V3(1.7, 1.7, 1.7),
			1,
			CFrame.new(math.cos(a) * r, 6.9 + layer * 1.15, math.sin(a) * r),
			BALLS[i % #BALLS + 1]
		)
	end
	b:lathe({ V2(2.2, 13.2), V2(2.4, 13.9), V2(1.6, 14.4), V2(0, 14.6) }, 22, nil, Theme.gold)
	plateSign(b, 10, 17, 0, Theme.teal)
	post(b, 0, 0.3, 0.1, INK)
	b:box(V3(0.6, 2, 0.6), 0.1, CFrame.new(0, 15, 0), INK)
end

-- table, stools and a big parasol
builders.trade = function(b: any)
	b:lathe({ V2(0, 0), V2(1.4, 0), V2(1.4, 0.4), V2(0.5, 0.7), V2(0.4, 3), V2(0, 3) }, 16, nil, STEEL)
	b:lathe({ V2(0, 3), V2(3.4, 3), V2(3.5, 3.3), V2(3.3, 3.55), V2(0, 3.55) }, 28, nil, CREAM)
	b:tube({ V3(0, 3, 0), V3(0, 10.6, 0) }, 0.22, 8, WOOD2)
	for i = 0, 11 do
		local a, c = i / 12 * PI * 2, (i + 1) / 12 * PI * 2
		local col = if i % 2 == 0 then Theme.violet else CREAM
		local p1, p2 = V3(math.cos(a) * 6.2, 8.4, math.sin(a) * 6.2), V3(math.cos(c) * 6.2, 8.4, math.sin(c) * 6.2)
		local top = V3(0, 11, 0)
		local v1, v2, v3 = b:vert(top, col), b:vert(p1, col), b:vert(p2, col)
		b:tri(v1, v3, v2)
		local d = Color3.new(col.R * 0.7, col.G * 0.7, col.B * 0.75)
		local u1, u2, u3 = b:vert(top - V3(0, 0.15, 0), d), b:vert(p1 - V3(0, 0.6, 0), d), b:vert(p2 - V3(0, 0.6, 0), d)
		b:tri(u1, u2, u3)
		local w1, w2, w3, w4 =
			b:vert(p1, col), b:vert(p2, col), b:vert(p2 - V3(0, 0.6, 0), col), b:vert(p1 - V3(0, 0.6, 0), col)
		b:quad(w1, w2, w3, w4)
	end
	for _, x in { -5, 5 } do
		b:lathe(
			{ V2(0, 0), V2(1.1, 0), V2(0.9, 1.7), V2(1.5, 1.9), V2(1.5, 2.3), V2(0, 2.35) },
			18,
			CFrame.new(x, 0, -0.4),
			{
				STEEL,
				STEEL,
				STEEL,
				Theme.gold,
				Theme.gold,
				Theme.gold,
			}
		)
	end
	b:blob(V3(1.5, 1.5, 1.5), 2, CFrame.new(-1.5, 4.3, -0.8), Theme.coral)
	b:blob(V3(1.5, 1.5, 1.5), 2, CFrame.new(1.6, 4.3, -0.6), Theme.teal)
	plateSign(b, 10, 13.4, 0, rgb(150, 110, 206))
	b:box(V3(0.5, 2, 0.5), 0.1, CFrame.new(0, 11.6, 0), INK)
end

-- a sprayed wall with crew flags
builders.crew = function(b: any)
	b:box(V3(13, 8.4, 1), 0.2, CFrame.new(0, 4.2, 0.4), rgb(206, 120, 104))
	b:box(V3(13.6, 0.7, 1.5), 0.15, CFrame.new(0, 8.6, 0.4), CREAM)
	local f = Flat.new(b, CFrame.new(0, 4.2, -0.13) * CFrame.Angles(-PI / 2, 0, 0))
	f:burst(-0.4, 0, 1.9, 3.7, 11, INK, 4)
	f:layer(2)
	f:burst(-0.4, 0, 1.6, 3.2, 11, Theme.gold, 4)
	f:layer(2)
	f:poly({ V2(-2.2, -1.6), V2(1.4, -1.6), V2(1.4, 0.4), V2(-0.4, 2.2), V2(-2.2, 0.4) }, INK)
	f:layer(2)
	f:poly({ V2(-1.8, -1.2), V2(1, -1.2), V2(1, 0.3), V2(-0.4, 1.7), V2(-1.8, 0.3) }, Theme.coral)
	f:line(V2(-6, -3), V2(-3.4, 2.8), 0.5, Theme.teal, 0.2)
	f:line(V2(-5, -3), V2(-3, 1.5), 0.3, CREAM, 0.1)
	f:line(V2(3, -3), V2(5.8, 2.8), 0.5, Theme.teal, 0.2)
	f:line(V2(4, -3), V2(6, 1.5), 0.3, CREAM, 0.1)
	for _, x in { -7.4, 7.4 } do
		b:tube({ V3(x, 0, 0), V3(x, 13, 0) }, 0.24, 8, STEEL)
		b:blob(V3(0.9, 0.9, 0.9), 1, CFrame.new(x, 13.3, 0), Theme.gold)
	end
	plateSign(b, 11, 11.2, 0.4, Theme.coral)
end

-- lockers, a bench and a hanging jersey
builders.locker = function(b: any)
	local cols = { Theme.coral, Theme.gold, Theme.teal, Theme.coral, Theme.violet }
	for i = 1, 5 do
		local x = (i - 3) * 2.5
		b:box(V3(2.4, 8, 2.4), 0.15, CFrame.new(x, 4.3, 0.6), cols[i])
		b:box(V3(1.9, 7.2, 0.2), 0.05, CFrame.new(x, 4.3, -0.65), cols[i])
		for k = 0, 2 do
			b:box(V3(1.2, 0.18, 0.1), 0, CFrame.new(x, 6.6 + k * 0.45, -0.78), INK)
		end
		b:box(V3(0.25, 0.9, 0.25), 0.05, CFrame.new(x + 0.65, 4.2, -0.85), CREAM)
	end
	b:box(V3(12.8, 0.5, 2.7), 0.1, CFrame.new(0, 8.5, 0.6), INK)
	b:box(V3(9, 0.5, 1.8), 0.12, CFrame.new(0, 2, -3), WOOD)
	for _, x in { -3.6, 3.6 } do
		b:box(V3(0.5, 1.9, 1.4), 0.08, CFrame.new(x, 0.95, -3), STEEL)
	end
	b:blob(V3(1.8, 1.8, 1.8), 2, CFrame.new(-2.6, 3.1, -3), Theme.gold)
	b:box(V3(1.7, 0.7, 1), 0.25, CFrame.new(1.6, 2.6, -3) * CFrame.Angles(0, 0.4, 0), CREAM)
	b:box(V3(1.7, 0.7, 1), 0.25, CFrame.new(3, 2.6, -3) * CFrame.Angles(0, 0.2, 0), CREAM)
	plateSign(b, 11, 11, 0.4, rgb(255, 140, 70))
end

-- notice board covered in posters
builders.quests = function(b: any)
	for _, x in { -5.6, 5.6 } do
		post(b, x, 0, 11, WOOD2)
	end
	b:box(V3(12, 7.2, 0.6), 0.15, CFrame.new(0, 6, 0), WOOD2)
	b:box(V3(11, 6.2, 0.3), 0.05, CFrame.new(0, 6, -0.3), rgb(206, 150, 104))
	local sheets = {
		{ -3.7, 7.1, 2.6, 3.2, 0.06, Theme.coral },
		{ -0.8, 6.6, 2.4, 3.6, -0.05, Theme.gold },
		{ 2, 7.2, 2.2, 2.6, 0.08, Theme.teal },
		{ 4.2, 5.7, 1.9, 3, -0.07, CREAM },
		{ -3.4, 4.1, 2.4, 1.9, -0.06, CREAM },
		{ 1.6, 4.4, 2.8, 2, 0.03, Theme.violet },
	}
	for _, s in sheets do
		local cf = CFrame.new(s[1] :: number, s[2] :: number, -0.52) * CFrame.Angles(0, 0, s[5] :: number)
		b:box(V3(s[3] :: number, s[4] :: number, 0.08), 0, cf, s[6])
		b:box(V3((s[3] :: number) * 0.7, 0.28, 0.1), 0, cf * CFrame.new(0, (s[4] :: number) * 0.28, 0), INK)
		b:box(V3((s[3] :: number) * 0.5, 0.2, 0.1), 0, cf * CFrame.new(0, (s[4] :: number) * 0.08, 0), INK)
		b:box(V3(0.8, 0.3, 0.12), 0, cf * CFrame.new(0, (s[4] :: number) / 2, 0), rgb(255, 238, 170))
	end
	plateSign(b, 11, 11.8, 0, CREAM)
end

local function planter(): MeshPart?
	local b = Mesh.new()
	b:box(V3(5, 2.6, 5), 0.35, CFrame.new(0, 1.3, 0), rgb(196, 104, 92))
	b:box(V3(5.5, 0.6, 5.5), 0.2, CFrame.new(0, 2.7, 0), CREAM)
	b:tube(Mesh.curve({ V3(0, 2.6, 0), V3(0.3, 5, 0.2), V3(-0.2, 7.6, 0) }, 3), 0.35, 7, WOOD2)
	local rough = Mesh.rough(0.24, 1.3, 4)
	b:blob(V3(6.4, 4.6, 6.2), 2, CFrame.new(0, 9, 0), rgb(52, 142, 120), rough)
	b:blob(V3(4.4, 3.4, 4.2), 2, CFrame.new(1.6, 7.6, 1), rgb(40, 122, 112), rough)
	b:blob(V3(4, 3, 4), 2, CFrame.new(-1.6, 7.4, -1), rgb(74, 162, 118), rough)
	b:blob(V3(4.4, 1.4, 4.4), 2, CFrame.new(0, 3.1, 0), rgb(58, 138, 108), rough)
	b:shade({ low = 0.62, high = 1.12, under = 0.3, grain = 0.06 })
	return b:build({ smooth = 50, name = "Planter", material = Enum.Material.SmoothPlastic })
end

local function couch(): MeshPart?
	local b = Mesh.new()
	b:box(V3(8, 1.4, 3.2), 0.35, CFrame.new(0, 1.3, 0), Theme.teal)
	b:box(V3(8, 2.6, 1.1), 0.4, CFrame.new(0, 2.6, 1.5) * CFrame.Angles(0.14, 0, 0), Theme.tealDark)
	for _, x in { -4.1, 4.1 } do
		b:box(V3(1.1, 2.3, 3.6), 0.4, CFrame.new(x, 1.7, 0.1), Theme.tealDark)
	end
	b:box(V3(1.9, 1.7, 0.8), 0.35, CFrame.new(-2.4, 2.7, 0.5) * CFrame.Angles(0.3, 0.3, 0.2), Theme.gold)
	b:box(V3(1.9, 1.7, 0.8), 0.35, CFrame.new(2.3, 2.7, 0.5) * CFrame.Angles(0.3, -0.2, -0.15), Theme.coral)
	b:box(V3(7.6, 0.6, 2.8), 0.1, CFrame.new(0, 0.3, 0), INK)
	b:shade({ low = 0.7, high = 1.08, under = 0.3, grain = 0.05 })
	return b:build({ smooth = 40, name = "Couch", material = Enum.Material.Fabric, uv = 3 })
end

-- the building under a roof: brick skin, bands and lit windows
local function podium(w: number, d: number, h: number, wall: Color3, seed: number): MeshPart?
	local b = Mesh.new()
	b:box(V3(w, h, d), 0.4, CFrame.new(0, -h / 2 - 0.4, 0), wall)
	b:box(V3(w + 3, 2.4, d + 3), 0.4, CFrame.new(0, -1.9, 0), CREAM)
	b:box(V3(w + 1.6, 1.2, d + 1.6), 0.3, CFrame.new(0, -5, 0), rgb(150, 82, 98))
	local rng = Random.new(seed)
	local lit, dark = rgb(255, 214, 128), rgb(72, 64, 118)
	for face = 0, 3 do
		local cf = CFrame.Angles(0, face * PI / 2, 0)
		local span = if face % 2 == 0 then w else d
		local out = (if face % 2 == 0 then d else w) / 2
		local n = math.floor(span / 7.5)
		for row = 0, 8 do
			for i = 0, n - 1 do
				local x = (i - (n - 1) / 2) * 7.5
				local y = -11 - row * 9
				-- a flat pane just proud of the brick: seen only from above and far away
				local tint = if rng:NextNumber() < 0.5 then lit else dark
				local function at(px: number, py: number): number
					return b:vert(cf * V3(x + px, y + py, -out - 0.15), tint)
				end
				b:quad(at(2.1, -2.8), at(-2.1, -2.8), at(-2.1, 2.8), at(2.1, 2.8))
			end
			b:box(V3(span, 0.5, 0.7), 0, cf * CFrame.new(0, -15 - row * 9, -out), rgb(206, 132, 118))
		end
	end
	return b:build({ smooth = 20, name = "Podium", material = Enum.Material.SmoothPlastic })
end

local function flagMesh(color: Color3, trim: Color3): MeshPart?
	local b = Mesh.new()
	b:sheet(4.6, 6.2, 6, 6, function(x: number, z: number): (number, Color3?)
		return math.sin(x * 1.4 + z * 0.4) * 0.25, if math.abs(z) > 2.4 then trim else color
	end, CFrame.Angles(-PI / 2, 0, 0), true)
	return b:build({ smooth = 60, name = "Flag", material = Enum.Material.Fabric, uv = 3 })
end

function Hub.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Hub"
	folder.Parent = parent
	local jobs: { [string]: any } = {
		deck = deck,
		edges = edges,
		planter = planter,
		couch = couch,
		podium = function()
			return podium(HX * 2 + 6, HZ * 2 + 6, 168, rgb(176, 96, 106), 3)
		end,
		hall = function()
			return podium(149, 129, 168, rgb(134, 86, 138), 6)
		end,
		flagA = function()
			return flagMesh(Theme.coral, CREAM)
		end,
		flagB = function()
			return flagMesh(Theme.teal, CREAM)
		end,
		glass = function()
			local b = Mesh.new()
			b:lathe(
				{ V2(3.2, 5.9), V2(4.2, 7.4), V2(4.6, 9.4), V2(4.1, 11.6), V2(2.3, 13.3) },
				26,
				nil,
				rgb(214, 244, 250)
			)
			return b:build({ smooth = 60, name = "Globe", material = Enum.Material.Glass })
		end,
	}
	for id, fn in builders do
		jobs["stall_" .. id] = function(): MeshPart?
			local b = Mesh.new()
			fn(b)
			b:shade({ low = 0.7, high = 1.06, under = 0.25, grain = 0.05 })
			return b:build({ smooth = 32, name = "Stall", material = Enum.Material.SmoothPlastic })
		end
	end
	local m = Mesh.all(jobs :: any)
	local base = CFrame.new(CENTER)
	if m.podium then
		Mesh.place(m.podium, base, folder).CastShadow = false
	end
	if m.hall then
		Mesh.place(m.hall, CFrame.new(5, 0, 0), folder).CastShadow = false
	end
	if m.deck then
		Mesh.place(m.deck, base, folder).CastShadow = false
	end
	if m.edges then
		Mesh.place(m.edges, base, folder)
	end
	local signY: { [string]: { number } } = {
		shop = { 13.6, -0.65 },
		boxes = { 17, -0.65 },
		trade = { 13.4, -0.65 },
		crew = { 11.2, -0.25 },
		locker = { 11, -0.25 },
		quests = { 11.8, -0.65 },
	}
	for _, s in Court.Stalls do
		local at = CENTER + s.pos
		local look = CFrame.lookAt(at, V3(CENTER.X, at.Y, CENTER.Z))
		local t = m["stall_" .. s.id]
		if t then
			Mesh.place(t, look, folder)
		end
		local sy = signY[s.id]
		local color = if s.id == "quests" or s.id == "shop" then Theme.ink else Theme.paper
		local l = Rooftop.lettering(
			folder,
			look * CFrame.new(0, sy[1], sy[2] - 0.05),
			V2(10, 3.1),
			Enum.NormalId.Front,
			s.label,
			color,
			"big",
			0.5
		)
		if color == Theme.paper then
			Theme.stroke(l, Theme.ink, 5, true)
		end
		if s.id == "boxes" and m.glass then
			local g = Mesh.place(m.glass, look, folder)
			g.Transparency = 0.72
			g.Reflectance = 0.1
			g.CastShadow = false
		end
		if s.id == "crew" then
			for i, x in { -7.4, 7.4 } do
				local fm = if i == 1 then m.flagA else m.flagB
				if fm then
					local cf = look * CFrame.new(x + (if i == 1 then -2.5 else 2.5), 9.8, 0)
					local p = Mesh.place(fm, cf, folder)
					table.insert(flags, { part = p, cf = p.CFrame, phase = i })
				end
			end
		end
	end
	local gate = Rooftop.lettering(
		folder,
		base * CFrame.new(0.6, 17.7, HZ - 0.55),
		V2(23, 5),
		Enum.NormalId.Front,
		"NEXT ROUND",
		Theme.paper,
		"big",
		0.4
	)
	Theme.stroke(gate, Theme.ink, 6, true)
	Hub.gate = gate
	if m.planter then
		for i, p in
			{ { -41, 34 }, { 41, 35 }, { -41, -13 }, { 41, -12 }, { -12, -35 }, { 12, -35 }, { -14, 35 }, { 15, 35 } }
		do
			Mesh.place(
				m.planter,
				base * CFrame.new(p[1], 0, p[2]) * CFrame.Angles(0, i * 1.3, 0),
				folder,
				0.8 + (i % 3) * 0.12
			)
		end
	end
	if m.couch then
		Mesh.place(m.couch, base * CFrame.new(-37, 0, 22) * CFrame.Angles(0, -PI / 2, 0), folder)
		Mesh.place(m.couch, base * CFrame.new(-28, 0, 32) * CFrame.Angles(0, PI, 0) * CFrame.Angles(0, PI, 0), folder)
	end
	if Rooftop.meshes and Rooftop.meshes.speaker then
		Mesh.place(Rooftop.meshes.speaker, base * CFrame.new(-16, 0, -36), folder, 0.7)
	end
end

local clock = 0
function Hub.step(dt: number)
	clock += dt
	for _, f in flags do
		f.part.CFrame = f.cf
			* CFrame.Angles(0, math.sin(clock * 1.7 + f.phase) * 0.16, math.sin(clock * 2.3 + f.phase) * 0.04)
	end
end

return Hub
