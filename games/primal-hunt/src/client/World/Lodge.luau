--!strict
-- Emberwood Lodge: a great timber hall with a roaring hearth, built round the view of the skull gate.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Look = require(script.Parent.Look)

local Lodge = {}

local hex = Color3.fromHex
local WOOD, WOOD2, WOOD3 = hex("7A6250"), hex("5E4C40"), hex("40342E")
local STONE = hex("7C8480")
local pi = math.pi

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

local function log(b: Mesh.Builder, p0: Vector3, p1: Vector3, r: number, color: Color3, sides: number?)
	local mid = (p0 + p1) / 2
	b:tube({ p0, mid, p1 }, function(t: number): number
		return r * (1 + math.noise(t * 3, p0.X + p0.Y * 1.7, p0.Z) * 0.16)
	end, sides or 8, color)
end

local function antler(b: Mesh.Builder, at: CFrame, k: number, side: number, color: Color3)
	local function p(x: number, y: number, z: number): Vector3
		return (at * CFrame.new(Vector3.new(x * side, y, z) * k)).Position
	end
	local main = Mesh.curve({ p(0.4, 0, 0), p(2.4, 1.2, 0.4), p(4, 3.4, 0.2), p(4.2, 6, -0.8) }, 5)
	b:tube(main, function(t: number): number
		return (0.42 * (1 - t) ^ 0.6 + 0.04) * k
	end, 7, color)
	for i, at2 in { 5, 9, 12 } do
		local q = main[at2]
		b:tube(
			{ q, q + (p(0.7, 1.4, -1) - p(0, 0, 0)), q + (p(1, 2.6 - i * 0.3, -1.4) - p(0, 0, 0)) },
			function(t: number): number
				return (0.28 * (1 - t) + 0.03) * k
			end,
			6,
			color
		)
	end
end
Lodge.antler = antler

local function shellMesh(): MeshPart?
	local b = Mesh.new()
	-- Stacked log walls.
	for i = 0, 10 do
		local y = 3.4 + i * 2
		local c = if i % 3 == 0 then WOOD2 elseif i % 3 == 1 then WOOD else mix(WOOD, WOOD2, 0.5)
		for _, side in { -1, 1 } do
			log(b, Vector3.new(side * 26, y, -70), Vector3.new(side * 26, y, -16.5), 1.12, c)
			log(b, Vector3.new(side * 9.6, y, -18), Vector3.new(side * 27.6, y, -18), 1.1, c)
		end
		log(b, Vector3.new(-28, y, -68), Vector3.new(28, y, -68), 1.12, c)
	end
	-- Gable logs shorten up to the ridge; the front gable stays open round a big carved truss.
	for i = 0, 7 do
		local y = 25.4 + i * 2
		local w = 27 * (1 - (i + 0.6) / 9.2)
		log(b, Vector3.new(-w, y, -68), Vector3.new(w, y, -68), 1.1, if i % 2 == 0 then WOOD else WOOD2)
	end
	-- Door frame.
	for _, side in { -1, 1 } do
		log(b, Vector3.new(side * 9, 2, -17.6), Vector3.new(side * 9, 21, -17.6), 1.55, WOOD3, 10)
	end
	log(b, Vector3.new(-13, 20.6, -17.4), Vector3.new(13, 20.6, -17.4), 1.7, WOOD3, 10)
	-- Trusses carry the roof; the porch one is the picture frame of the first view.
	for _, z in { -58, -44, -30, -3 } do
		for _, side in { -1, 1 } do
			log(b, Vector3.new(side * 33, 19.6, z), Vector3.new(-side * 2, 45, z), 1.05, WOOD3)
			local px = if z == -3 then 17 else 24
			log(
				b,
				Vector3.new(side * px, 1.6, z),
				Vector3.new(side * px, 26, z),
				if z == -3 then 1.5 else 1.2,
				WOOD2,
				10
			)
			log(b, Vector3.new(side * px, 17, z), Vector3.new(side * (px - 7), 24.2, z), 0.7, WOOD3)
		end
		log(b, Vector3.new(-28, 24.4, z), Vector3.new(28, 24.4, z), 1.05, WOOD2)
		log(b, Vector3.new(0, 24.4, z), Vector3.new(0, 43, z), 0.8, WOOD3)
	end
	log(b, Vector3.new(0, 43.4, -74), Vector3.new(0, 43.4, 2), 1.2, WOOD3)
	-- Porch rail and steps.
	for _, side in { -1, 1 } do
		log(b, Vector3.new(side * 9, 5.6, -2.8), Vector3.new(side * 17, 5.6, -2.8), 0.42, WOOD)
		log(b, Vector3.new(side * 17, 5.6, -2.8), Vector3.new(side * 17, 5.6, -17), 0.42, WOOD)
		log(b, Vector3.new(side * 9, 2, -2.8), Vector3.new(side * 9, 7, -2.8), 0.62, WOOD2)
		for i = 1, 3 do
			log(
				b,
				Vector3.new(side * (9 + i * 2), 2.2, -2.8),
				Vector3.new(side * (9 + i * 2 + 0.6), 5.6, -2.8),
				0.26,
				WOOD3,
				6
			)
		end
	end
	-- Rope lashings, a blood-paint band and a string of fangs dress the two posts that frame the first view.
	for _, side in { -1, 1 } do
		for _, low in { 6.4, 13.2 } do
			for i = 0, 5 do
				local ring = {}
				for k = 0, 12 do
					local a = k / 12 * pi * 2
					local r = 1.72 + (i % 2) * 0.05
					table.insert(
						ring,
						Vector3.new(
							side * 17 + math.cos(a) * r,
							low + i * 0.34 + math.sin(a + i) * 0.07,
							-3 + math.sin(a) * r
						)
					)
				end
				b:tube(ring, 0.19, 6, if i % 2 == 0 then hex("B89B6C") else hex("9A7D52"))
			end
		end
		log(b, Vector3.new(side * 17, 10, -3), Vector3.new(side * 17, 11.7, -3), 1.62, hex("A83E24"), 12)
		for i = 0, 6 do
			local a = i / 7 * pi * 2 + 0.3
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local top = Vector3.new(side * 17, 13, -3) + out * 1.8
			b:tube(
				{ top, top + out * 0.25 - Vector3.new(0, 0.8, 0), top - Vector3.new(0, 1.7, 0) },
				function(t: number): number
					return 0.24 * (1 - t) + 0.02
				end,
				6,
				hex("EADFC8")
			)
		end
	end
	for i = 0, 2 do
		b:box(
			Vector3.new(17, 0.7, 2.6),
			0.14,
			CFrame.new(0, 1.6 - i * 0.7, 0.4 + i * 2),
			if i == 1 then WOOD2 else WOOD
		)
	end
	b:paint(function(p: Vector3, c: Color3): Color3
		local n = math.noise(p.X * 0.35, p.Y * 0.35, p.Z * 0.35)
		return mix(c, hex("2F3F3A"), n * 0.8 + math.exp(-math.max(p.Y - 1, 0) / 3) * 0.25)
	end)
	b:shade({ low = 0.78, high = 0.95, under = 0.35, grain = 0.06 })
	return b:build({ smooth = 50, material = Enum.Material.Wood, uv = 7, name = "Shell" })
end

local function roofMesh(): MeshPart?
	local b = Mesh.new()
	for _, side in { -1, 1 } do
		local a, c = Vector3.new(0, 46, 0), Vector3.new(side * 35, 20, 0)
		local dir = (c - a).Unit
		local tilt = math.atan2(-dir.Y, math.abs(dir.X))
		for row = 0, 8 do
			for i = 0, 10 do
				local t = (row + 0.5) / 9
				local z = -73 + i * 7.3 + (row % 2) * 3.4
				if z < 4 then
					local p = a:Lerp(c, t)
					local n = math.noise(row * 1.3, i * 1.7, side)
					b:box(
						Vector3.new(6.2, 0.8, 7.1),
						0.16,
						CFrame.new(p.X, p.Y + 0.5 + n * 0.5, z)
							* CFrame.Angles(0, 0, -side * (tilt - 0.06))
							* CFrame.Angles(0, n * 0.08, 0),
						mix(hex("4D5F58"), hex("35524E"), 0.5 + n)
					)
				end
			end
		end
	end
	b:paint(function(p: Vector3, c: Color3): Color3
		return mix(c, Look.Moss, math.noise(p.X * 0.1, p.Y * 0.1, p.Z * 0.1) * 1.8)
	end)
	b:shade({ low = 0.8, high = 1.05, under = 0.5, tint = Look.Teal })
	return b:build({ smooth = 25, material = Enum.Material.WoodPlanks, uv = 8, name = "Roof" })
end

local function hearthMesh(): MeshPart?
	local b = Mesh.new()
	for i = 0, 26 do
		local a = i / 26 * pi
		local r = 6.6
		local n = math.noise(i * 0.7, 4)
		b:blob(
			Vector3.new(3.2, 2.6, 5.4),
			2,
			CFrame.new(math.cos(a) * r, 2 + math.sin(a) * r * 1.35, -64) * CFrame.Angles(0, 0, a),
			mix(STONE, hex("59645F"), 0.5 + n),
			Mesh.rough(0.14, 1.6, i)
		)
	end
	for row = 0, 11 do
		for col = -3, 3 do
			local y = 12.6 + row * 2.6
			local w = 2.8 - row * 0.12
			if math.abs(col) < 3.4 - row * 0.12 then
				b:blob(
					Vector3.new(w + 0.8, 3, 5),
					1,
					CFrame.new(col * w + (row % 2) * 1.2, y, -65),
					mix(STONE, hex("4F5A57"), 0.5 + math.noise(row, col, 2) * 1.2),
					Mesh.rough(0.16, 1.6, row * 7 + col)
				)
			end
		end
	end
	b:box(Vector3.new(17, 1.4, 5.6), 0.3, CFrame.new(0, 11.9, -62.6), hex("6B4A34"))
	b:box(Vector3.new(16, 1.2, 9), 0.3, CFrame.new(0, 2.4, -62), hex("5B6662"))
	for i = 0, 3 do
		log(
			b,
			Vector3.new(-3 + i * 0.6, 3.6 + i * 0.5, -65 + i * 0.6),
			Vector3.new(3 - i * 0.4, 3.8 + (i % 2) * 0.9, -63 - i * 0.4),
			0.62,
			hex("3A2A22")
		)
	end
	b:shade({ low = 0.7, high = 0.95, under = 0.35 })
	return b:build({ smooth = 55, material = Enum.Material.Slate, uv = 7, name = "Hearth" })
end

-- The trophy skull over the door, the antler chandelier, and the furniture of each station.
local function trimMesh(): MeshPart?
	local b = Mesh.new()
	local bone = hex("DCCFB2")
	b:blob(Vector3.new(3.4, 3.2, 3), 2, CFrame.new(0, 31.4, -1.6), bone, Mesh.rough(0.05, 2, 1))
	b:blob(Vector3.new(2.1, 3.6, 2.4), 2, CFrame.new(0, 29.4, -1), bone, Mesh.rough(0.05, 2, 2))
	for _, side in { -1, 1 } do
		b:blob(Vector3.new(0.95, 1.05, 0.8), 1, CFrame.new(side * 0.85, 31.3, -0.3), Look.Ink)
		antler(b, CFrame.new(side * 1, 32.4, -1.6), 1.35, side, bone)
	end
	-- Chandelier over the hunt table.
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		antler(
			b,
			CFrame.new(0, 19, -40) * CFrame.Angles(0, a, 0) * CFrame.new(1, 0, 0) * CFrame.Angles(0, 0, -0.9),
			1.05,
			1,
			bone
		)
	end
	log(b, Vector3.new(0, 19, -40), Vector3.new(0, 40, -40), 0.12, WOOD3, 5)
	-- Hunt table: a slab on root legs with a map hide pinned to it.
	b:box(Vector3.new(10, 0.7, 6.4), 0.2, CFrame.new(0, 5.4, -40), WOOD)
	for _, x in { -4, 4 } do
		for _, z in { -42, -38 } do
			log(b, Vector3.new(x, 2.4, z), Vector3.new(x * 0.9, 5.2, z), 0.42, WOOD3)
		end
	end
	b:box(Vector3.new(7.6, 0.12, 4.6), 0.05, CFrame.new(0, 5.82, -40) * CFrame.Angles(0, 0.06, 0), hex("C9A878"))
	-- Workbench, right wall.
	b:box(Vector3.new(5, 0.8, 14), 0.2, CFrame.new(21, 5.6, -34), WOOD)
	for _, z in { -40, -28 } do
		b:box(Vector3.new(4, 3.2, 1), 0.15, CFrame.new(21, 3.8, z), WOOD3)
	end
	b:box(Vector3.new(2.6, 1, 1.3), 0.2, CFrame.new(20.6, 6.7, -31), hex("59666A"))
	b:lathe(
		{ Vector2.new(1.1, 0), Vector2.new(1.3, 1.1), Vector2.new(1.15, 1.8) },
		14,
		CFrame.new(21, 6, -37),
		hex("8E5A3C")
	)
	-- Merchant's stall, back right, under a cloth awning.
	b:box(Vector3.new(9, 3.4, 3), 0.2, CFrame.new(16, 4.1, -56), WOOD2)
	b:box(Vector3.new(10, 0.5, 3.8), 0.15, CFrame.new(16, 6, -56), WOOD)
	for _, x in { 11, 21 } do
		log(b, Vector3.new(x, 2.4, -54.4), Vector3.new(x, 12, -54.4), 0.32, WOOD3)
	end
	b:sheet(12, 5, 10, 4, function(x: number, z: number): (number, Color3?)
		return math.sin(x * 1.1) * 0.3 - z * 0.25,
			if math.floor((x + 6) / 1.7) % 2 == 0 then Look.Blood:Lerp(Look.Ink, 0.25) else Look.Bone
	end, CFrame.new(16, 12, -55.4), true)
	-- Notice board, back left, and the trophy plinths along the left wall.
	b:box(Vector3.new(9, 6.4, 0.5), 0.15, CFrame.new(-15, 8.4, -60) * CFrame.Angles(-0.05, 0, 0), WOOD)
	for _, x in { -19.6, -10.4 } do
		log(b, Vector3.new(x, 2.4, -60), Vector3.new(x, 13, -60), 0.42, WOOD3)
	end
	for i = 0, 3 do
		b:box(
			Vector3.new(1.8, 2.3, 0.1),
			0.03,
			CFrame.new(-18 + i * 2, 8.6 + (i % 2) * 0.7, -59.6) * CFrame.Angles(-0.05, 0, (i - 1.5) * 0.08),
			hex("D9C39A")
		)
	end
	for i = 0, 2 do
		b:box(Vector3.new(4.4, 3, 4.4), 0.3, CFrame.new(-20.5, 3.9, -48 + i * 9), WOOD2)
		b:box(Vector3.new(5, 0.5, 5), 0.15, CFrame.new(-20.5, 5.5, -48 + i * 9), WOOD3)
	end
	-- Rugs warm up the floor.
	b:box(Vector3.new(13, 0.14, 20), 0.05, CFrame.new(0, 2.46, -40), hex("6E3B30"))
	b:box(Vector3.new(10.6, 0.16, 17.6), 0.05, CFrame.new(0, 2.5, -40), hex("A8573A"))
	b:shade({ low = 0.8, high = 1.02, under = 0.35 })
	return b:build({ smooth = 45, material = Enum.Material.SmoothPlastic, name = "Trim" })
end

local function lanternMesh(): MeshPart?
	local b = Mesh.new()
	b:lathe({ Vector2.new(0.75, 0), Vector2.new(0.9, 0.12), Vector2.new(0.75, 0.3) }, 8, nil, WOOD3)
	b:lathe({ Vector2.new(0.52, 0.3), Vector2.new(0.68, 0.9), Vector2.new(0.52, 1.5) }, 8, nil, hex("FFE2A8"))
	b:lathe({ Vector2.new(0.95, 1.5), Vector2.new(0.55, 2), Vector2.new(0.08, 2.35) }, 8, nil, WOOD3)
	for i = 0, 3 do
		local a = i / 4 * 2 * pi + pi / 4
		local x, z = math.cos(a) * 0.72, math.sin(a) * 0.72
		log(b, Vector3.new(x, 0.1, z), Vector3.new(x, 1.7, z), 0.07, Look.Ink, 5)
	end
	return b:build({ smooth = 30, name = "Lantern" })
end

local function postMesh(): MeshPart?
	local b = Mesh.new()
	log(b, Vector3.new(0, -2, 0), Vector3.new(0.4, 9.6, 0), 0.5, WOOD2, 9)
	log(b, Vector3.new(0.2, 8.6, 0), Vector3.new(-2.8, 9.4, 0), 0.26, WOOD3, 7)
	for i = 0, 3 do
		b:lathe(
			{ Vector2.new(0.62, 0), Vector2.new(0.68, 0.2), Vector2.new(0.62, 0.4) },
			10,
			CFrame.new(0.2, 4 + i * 0.6, 0),
			if i % 2 == 0 then hex("B9472C") else Look.Bone
		)
	end
	b:shade({ low = 0.6, high = 1.05, tint = Look.Teal })
	return b:build({ smooth = 50, material = Enum.Material.Wood, uv = 5, name = "Post" })
end

local function dummyMesh(): MeshPart?
	local b = Mesh.new()
	log(b, Vector3.new(0, -4, 0), Vector3.new(0, 5, 0), 0.42, WOOD3)
	log(b, Vector3.new(-3, 1.6, 0), Vector3.new(3, 1.9, 0), 0.3, WOOD3)
	b:blob(Vector3.new(3.4, 4.6, 2.6), 2, CFrame.new(0, 0.8, 0), hex("B59A63"), Mesh.rough(0.12, 2.4, 3))
	b:blob(Vector3.new(2.3, 2.2, 2.4), 2, CFrame.new(0, 4.2, 0), hex("C7AE77"), Mesh.rough(0.1, 2.4, 5))
	for _, side in { -1, 1 } do
		b:blob(Vector3.new(0.5, 0.6, 0.3), 1, CFrame.new(side * 0.5, 4.4, 1.05), Look.Blood)
		antler(b, CFrame.new(side * 0.4, 5.1, 0), 0.45, side, Look.Bone)
	end
	for i = 0, 2 do
		b:lathe(
			{ Vector2.new(1.75 - i * 0.1, 0), Vector2.new(1.85 - i * 0.1, 0.16), Vector2.new(1.75 - i * 0.1, 0.32) },
			14,
			CFrame.new(0, -0.6 + i * 1.2, 0) * CFrame.Angles(0.06, 0, 0.08),
			WOOD2
		)
	end
	b:lathe(
		{ Vector2.new(0.05, 0), Vector2.new(0.9, 0.05), Vector2.new(0.9, 0.15), Vector2.new(0.05, 0.2) },
		14,
		CFrame.new(0, 0.9, -1.4) * CFrame.Angles(-pi / 2, 0, 0),
		Look.Blood
	)
	b:shade({ low = 0.7, high = 1.05, tint = Look.Teal })
	return b:build({ smooth = 50, name = "Dummy" })
end

function Lodge.sculpt(): { [string]: MeshPart }
	return Mesh.all({
		shell = shellMesh,
		roof = roofMesh,
		hearth = hearthMesh,
		trim = trimMesh,
		lantern = lanternMesh,
		post = postMesh,
		dummy = dummyMesh,
	})
end

export type Flame = { light: Light, base: number, seed: number }
Lodge.flames = {} :: { Flame }

local function anchor(cf: CFrame, parent: Instance, name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = cf
	part.Parent = parent
	return part
end

local function lamp(at: BasePart, range: number, power: number, shadows: boolean)
	local light = Instance.new("PointLight")
	light.Color = Look.Amber
	light.Range = range
	light.Brightness = power
	light.Shadows = shadows
	light.Parent = at
	table.insert(Lodge.flames, { light = light, base = power, seed = #Lodge.flames * 3.7 })
end

function Lodge.fire(at: BasePart, k: number)
	local function emitter(texture: string, props: any)
		local e = Instance.new("ParticleEmitter")
		e.Texture = texture
		for key, value in props do
			(e :: any)[key] = value
		end
		e.Parent = at
	end
	emitter("rbxasset://textures/particles/fire_main.dds", {
		Color = ColorSequence.new(hex("FFD27A"), Look.Blood),
		LightEmission = 0.9,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.6 * k),
			NumberSequenceKeypoint.new(0.3, 2.4 * k),
			NumberSequenceKeypoint.new(1, 0.3 * k),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.2, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(0.5, 1),
		Rate = 26,
		Speed = NumberRange.new(3 * k, 5.5 * k),
		SpreadAngle = Vector2.new(14, 14),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-70, 70),
	})
	emitter("rbxasset://textures/particles/sparkles_main.dds", {
		Color = ColorSequence.new(Look.Amber, Look.Blood),
		LightEmission = 1,
		Size = NumberSequence.new(0.22 * k, 0),
		Lifetime = NumberRange.new(1.4, 2.8),
		Rate = 7,
		Speed = NumberRange.new(3 * k, 7 * k),
		SpreadAngle = Vector2.new(24, 24),
		Acceleration = Vector3.new(0.6, 2, 0),
		Drag = 0.6,
	})
end

function Lodge.place(parts: { [string]: MeshPart }, land: any, parent: Instance)
	for _, name in { "shell", "roof", "hearth", "trim" } do
		local t = parts[name]
		if t then
			local part = Mesh.place(t, CFrame.identity, nil)
			part.CastShadow = name ~= "hearth"
			part.Parent = parent
		end
	end
	local hearth = anchor(CFrame.new(0, 4.6, -63.4), parent, "Fire")
	lamp(hearth, 44, 1.5, false)
	Lodge.fire(hearth, 1.7)
	local chandelier = anchor(CFrame.new(0, 17.4, -40), parent, "Chandelier")
	lamp(chandelier, 30, 0.45, false)
	-- Lanterns: porch corners, then a trail of posts to the gate.
	for _, spec in { { -9, 16.4, -3 }, { 9, 16.4, -3 }, { -22, 15, -30 }, { 22, 15, -44 } } do
		local cf = CFrame.new(spec[1], spec[2], spec[3])
		if parts.lantern then
			Mesh.place(parts.lantern, cf, parent, 1.25).CastShadow = false
		end
		lamp(anchor(cf * CFrame.new(0, 1, 0), parent, "Lamp"), 20, 0.9, spec[3] == -3)
	end
	for i, spec in { { -12, 17, 0 }, { 13, 38, pi }, { -12.5, 60, 0 }, { 13, 80, pi } } do
		local y = land.height(spec[1], spec[2])
		local cf = CFrame.new(spec[1], y, spec[2]) * CFrame.Angles(0, spec[3] + pi, 0)
		if parts.post then
			Mesh.place(parts.post, cf, parent).CastShadow = false
		end
		local hang = cf * CFrame.new(-2.6, 6.2, 0)
		if parts.lantern then
			Mesh.place(parts.lantern, hang, parent, 1.2).CastShadow = false
		end
		lamp(anchor(hang * CFrame.new(0, 1, 0), parent, "Lamp"), 24, 1.6, i <= 2)
	end
end

function Lodge.step()
	local now = os.clock()
	for _, f in Lodge.flames do
		f.light.Brightness = f.base * (0.88 + math.noise(now * 3.1, f.seed) * 0.34)
	end
end

return Lodge
