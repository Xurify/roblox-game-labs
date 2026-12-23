--!strict
--[[ ShelterScene: how the first stop looks. A little wooden shelter with a tin roof and one warm lamp, in a knitted
hilly night, in the rain. Everything is carved once and then copied. The one bright thing is the red sign. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local Icons = require(script.Parent.Parent.HudIcons)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Scene = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local G = BusPlan.GROUND
local SOFT: Mesh.Shade = { low = 0.62, high = 1.12, grain = 0.05, tint = hex("1B2A5C") }

local WOOD = { hex("4E8C8A"), hex("5A9A93"), hex("46807F"), hex("63A196") }
local LEAF, LEAF2, GRASS = hex("2F6B6A"), hex("3F7F72"), hex("3A6A62")

type Shaper = () -> MeshPart?
local CARVE: { [string]: Shaper } = {}

function CARVE.walls()
	local b = Mesh.new()
	local rng = Rng.new(4)
	-- the back: planks of slightly different height, one of them mended
	for i = 0, 11 do
		local z = -8.25 + i * 1.5
		local h = 9 + rng:next() * 0.35
		local at = cf(0, h / 2, z) * ang(0, 0, (rng:next() - 0.5) * 0.02) * ang((rng:next() - 0.5) * 0.03, 0, 0)
		b:box(v3(0.45, h, 1.42), 0.12, at, if i == 7 then hex("C98A54") else rng:pick(WOOD))
	end
	for s = -1, 1, 2 do
		for i = 0, 3 do
			local h = 3.6 + rng:next() * 0.25
			local at = cf(-1 - i * 1.5, h / 2, s * 9) * ang((rng:next() - 0.5) * 0.03, 0, (rng:next() - 0.5) * 0.03)
			b:box(v3(1.42, h, 0.45), 0.12, at, rng:pick(WOOD))
		end
		b:box(v3(6.4, 0.5, 0.8), 0.15, cf(-3.2, 3.9, s * 9), hex("E9D6B0"))
		b:box(v3(0.8, 9.6, 0.8), 0.2, cf(-6.4, 4.8, s * 9), hex("E9D6B0"))
		b:box(v3(0.8, 9.4, 0.8), 0.2, cf(0, 4.7, s * 9), hex("E9D6B0"))
		-- the brackets that hold the roof
		b:tube(Mesh.curve({ v3(-6.4, 7, s * 9), v3(-7.4, 8.6, s * 9), v3(-9, 9.6, s * 9) }, 4), 0.22, 6, hex("E9D6B0"))
	end
	-- the bench
	for i = 0, 2 do
		b:box(v3(0.8, 0.3, 16), 0.1, cf(-1.1 - i * 0.9, 1.85, 0), hex("B9764A"))
	end
	for i = -2, 2 do
		b:box(v3(2.6, 1.7, 0.5), 0.12, cf(-2, 0.85, i * 3.6), hex("8A5236"))
	end
	b:shade({ low = 0.7, high = 1.1, grain = 0.06, tint = hex("1B2A5C") })
	return b:build({ smooth = 35, material = Enum.Material.WoodPlanks, uv = 5 })
end

function CARVE.roof()
	local b = Mesh.new()
	-- a tin sheet with waves, bent over the shelter, its rim scalloped
	b:sheet(13, 22, 26, 66, function(x, z)
		local bow = -((x + 1.5) / 7) ^ 2 * 1.9
		local wave = math.abs(math.sin(z * 2.1)) * 0.22
		local worn = math.noise(x * 0.35, z * 0.3, 3.3)
		local c = if worn > 0.24 then hex("C06A45") elseif worn < -0.32 then hex("DB7F61") else hex("CF5A4C")
		return bow + wave, c
	end, cf(-3.4, 10.7, 0), true)
	b:shade({ low = 0.8, high = 1.05, grain = 0.07 })
	return b:build({ smooth = 60, material = Enum.Material.Metal, uv = 6 })
end

function CARVE.lamp()
	local b = Mesh.new()
	b:tube({ v3(0, 2.4, 0), v3(0, 0.9, 0) }, 0.06, 5, hex("2A2438"))
	b:lathe(
		{ v2(1.25, 0), v2(1.12, 0.12), v2(0.9, 0.5), v2(0.4, 0.82), v2(0.22, 1.05), v2(0, 1.1) },
		18,
		nil,
		hex("F2C25B")
	)
	return b:build({ smooth = 50, material = Enum.Material.Metal })
end

function CARVE.pole()
	local b = Mesh.new()
	b:tube(Mesh.curve({ v3(0, 0, 0), v3(0.1, 4, 0.1), v3(0.5, 9.4, 0) }, 5), 0.24, 8, hex("E9D6B0"))
	b:blob(v3(1.8, 0.9, 1.8), 2, cf(0, 0.1, 0), hex("5B6C7C"), Mesh.rough(0.12, 1.4, 5))
	b:lathe(
		{ v2(0, -0.2), v2(1.7, -0.2), v2(1.85, -0.08), v2(1.85, 0.08), v2(1.7, 0.2), v2(0, 0.2) },
		28,
		cf(0.55, 9.6, 0) * ang(0, 0.35, 0) * ang(0, 0, math.pi / 2),
		hex("E2463F")
	)
	return b:build({ smooth = 40, material = Enum.Material.SmoothPlastic })
end

function CARVE.tree()
	local b = Mesh.new()
	b:tube(Mesh.curve({ v3(0, -0.5, 0), v3(0.5, 4, 0.2), v3(-0.3, 9, 0) }, 5), function(t)
		return 1.05 - t * 0.55
	end, 9, hex("7A5240"))
	b:tube(Mesh.curve({ v3(0.3, 5.5, 0), v3(2, 7.4, 0.4), v3(3, 9, 0.6) }, 4), 0.3, 6, hex("7A5240"))
	b:blob(v3(9, 7.6, 9), 3, cf(-0.6, 12.4, 0), LEAF, Mesh.rough(0.1, 1.6, 2))
	b:blob(v3(6.4, 5.4, 6), 2, cf(3.4, 10.4, 0.8), LEAF2, Mesh.rough(0.1, 1.8, 7))
	b:blob(v3(5.6, 5, 5.8), 2, cf(-3.4, 10, -1.4), LEAF2, Mesh.rough(0.1, 1.8, 11))
	b:shade({ low = 0.5, high = 1.2, grain = 0.06, tint = hex("16245A") })
	return b:build({ smooth = 70, material = Enum.Material.Fabric, uv = 4 })
end

function CARVE.hill()
	local b = Mesh.new()
	b:blob(v3(60, 26, 48), 3, nil, GRASS, Mesh.rough(0.05, 1.2, 3))
	b:shade({ low = 0.55, high = 1.15, grain = 0.03, tint = hex("16245A") })
	return b:build({ smooth = 80, material = Enum.Material.Fabric, uv = 9 })
end

function CARVE.tuft()
	local b = Mesh.new()
	for i = 0, 6 do
		local a = i * 0.9
		local r = 0.35 + (i % 3) * 0.12
		local tip = v3(math.cos(a) * r * 2.4, 1.5 + (i % 3) * 0.5, math.sin(a) * r * 2.4)
		b:tube(
			Mesh.curve(
				{ v3(math.cos(a) * r, 0, math.sin(a) * r), v3(math.cos(a) * r * 1.3, 0.9, math.sin(a) * r * 1.3), tip },
				3
			),
			function(t)
				return 0.13 * (1.05 - t)
			end,
			4,
			if i % 2 == 0 then hex("4C8574") else hex("6FA184")
		)
	end
	return b:build({ smooth = 60, material = Enum.Material.Fabric })
end

function CARVE.stone()
	local b = Mesh.new()
	b:blob(v3(3.2, 0.7, 2.6), 2, nil, hex("8E93A8"), Mesh.rough(0.1, 1.3, 9))
	return b:build({ smooth = 50, material = Enum.Material.Slate })
end

function CARVE.rock()
	local b = Mesh.new()
	b:blob(v3(9, 6, 7), 3, cf(0, 2, 0), hex("6F7A96"), Mesh.rough(0.16, 1.2, 21))
	b:shade(SOFT)
	return b:build({ smooth = 40, material = Enum.Material.Slate, uv = 6 })
end

function CARVE.box()
	-- a telephone box nobody has painted for a while
	local b = Mesh.new()
	local red = hex("D3574A")
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			b:box(v3(0.7, 9, 0.7), 0.18, cf(x * 2, 4.5, z * 2), red)
		end
	end
	b:box(v3(5, 1, 5), 0.3, cf(0, 0.4, 0), hex("3A3048"))
	b:box(v3(5.2, 1.2, 5.2), 0.4, cf(0, 9.2, 0), red)
	b:blob(v3(4.4, 1.6, 4.4), 2, cf(0, 9.9, 0), red)
	for i = 0, 2 do
		b:box(v3(4, 0.25, 0.3), 0.06, cf(0, 2.8 + i * 2, 2), red)
		b:box(v3(0.3, 0.25, 4), 0.06, cf(2, 2.8 + i * 2, 0), red)
	end
	b:shade(SOFT)
	return b:build({ smooth = 35, material = Enum.Material.Wood })
end

local function light(p: Instance, colour: string, range: number, k: number)
	local l = Instance.new("PointLight")
	l.Color = hex(colour)
	l.Range = range
	l.Brightness = k
	l.Parent = p
	return l
end

local function plain(parent: Instance, size: Vector3, at: CFrame, colour: string, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Material = material
	p.Color = hex(colour)
	p.Size = size
	p.CFrame = at
	p.Parent = parent
	return p
end

local function solid(parent: Instance, size: Vector3, at: CFrame)
	local p = plain(parent, size, at, "FFFFFF", Enum.Material.SmoothPlastic)
	p.Transparency = 1
	p.CanCollide = true
end

export type Scene = { lamps: { PointLight }, t: number }

-- carved once; the next visit only copies
local made: { [string]: MeshPart } = {}

function Scene.build(place: Model, spots: { any }, seed: number, rain: number): Scene
	local missing: { [string]: Shaper } = {}
	for name, make in CARVE do
		if not made[name] then
			missing[name] = make
		end
	end
	for name, part in Mesh.all(missing :: any) do
		made[name] = part
	end
	local rng = Rng.new(seed + 3)
	local function put(name: string, at: CFrame, scale: number?): MeshPart?
		local t = made[name]
		return if t then Mesh.place(t, at, place, scale) else nil
	end
	local lamps: { PointLight } = {}

	-- the ground: a knitted meadow with a stone path, puddles between them
	local meadow = plain(place, v3(220, 2, 220), cf(120, G - 0.97, -20), "33605C", Enum.Material.Fabric)
	meadow.Name = "Meadow"
	for i = 0, 7 do
		local x = 13.5 + i * 2.1
		put("stone", cf(x, G - 0.05, -16.4 + math.sin(i * 1.7) * 1.1) * ang(0, i * 1.3, 0), 0.8 + rng:next() * 0.25)
	end
	for i = 1, 7 do
		local at = v3(14 + rng:next() * 16, G + 0.07, -40 + rng:next() * 50)
		if math.abs(at.Z + 16.5) > 3 then
			local p = plain(
				place,
				v3(0.08, 2.6 + rng:next() * 4, 2 + rng:next() * 3),
				cf(at) * ang(0, i, 0) * ang(0, 0, math.pi / 2),
				"5E7FC0",
				Enum.Material.SmoothPlastic
			)
			p.Shape = Enum.PartType.Cylinder
			p.Reflectance = 0.35
		end
	end

	-- the shelter, open towards the bus
	local home = cf(34.4, G, -17)
	put("walls", home)
	put("roof", home)
	put("lamp", home * cf(-3.6, 7.4, 0))
	local bulb = plain(place, v3(0.9, 0.9, 0.9), home * cf(-3.6, 7.5, 0), "FFE3A6", Enum.Material.Neon)
	bulb.Shape = Enum.PartType.Ball
	table.insert(lamps, light(bulb, "FFC27A", 34, 2.6))
	solid(place, v3(1, 10, 18), home * cf(0, 5, 0))
	solid(place, v3(3.4, 2.2, 17), home * cf(-1.8, 1, 0))
	solid(place, v3(6.4, 5, 1), home * cf(-3.2, 2.5, -9))
	solid(place, v3(6.4, 5, 1), home * cf(-3.2, 2.5, 9))
	-- a drawing somebody pinned to the wall
	local note = plain(
		place,
		v3(0.1, 2.6, 2),
		home * cf(-0.32, 6.2, -3.4) * ang(0.05, 0, 0),
		"FFF3DC",
		Enum.Material.SmoothPlastic
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Left
	gui.CanvasSize = Vector2.new(200, 260)
	gui.Parent = note
	Icons.draw(gui, "come").Size = UDim2.fromScale(1, 0.77)

	-- the red sign
	local signAt = cf(24.5, G, -27.5)
	put("pole", signAt)
	local face = plain(
		place,
		v3(0.06, 2.6, 2.6),
		signAt * cf(0.55, 9.6, 0) * ang(0, 0.35, 0) * cf(-0.24, 0, 0),
		"E2463F",
		Enum.Material.SmoothPlastic
	)
	face.Transparency = 1
	local g2 = Instance.new("SurfaceGui")
	g2.Face = Enum.NormalId.Left
	g2.CanvasSize = Vector2.new(256, 256)
	g2.LightInfluence = 0.4
	g2.Parent = face
	Icons.shape(g2, 0.5, 0.5, 0.98, 0.98, "FFF3DC", 1)
	Icons.draw(g2, "come")

	-- trees, grass and hills, thinner the farther away
	for _, t in
		{
			{ 48, -3, 1 },
			{ 45, -36, 0.85 },
			{ 63, -20, 1.25 },
			{ 27, -52, 0.95 },
			{ 22, 20, 1.05 },
			{ 40, 40, 1.3 },
			{ 82, 10, 1.4 },
			{ 86, -58, 1.5 },
			{ 60, -90, 1.4 },
			{ 104, -24, 1.6 },
			{ 30, -84, 1.1 },
			{ 70, 62, 1.5 },
		}
	do
		put("tree", cf(t[1], G, t[2]) * ang(0, rng:next() * 6.28, 0), t[3])
		solid(place, v3(2.4 * t[3], 10, 2.4 * t[3]), cf(t[1], G + 5, t[2]))
	end
	for _ = 1, 70 do
		local x, z = 15 + rng:next() ^ 1.4 * 75, -80 + rng:next() * 125
		local inside = x > 26 and x < 37 and math.abs(z + 17) < 11
		if not inside and math.abs(z + 16.4) > 2.6 then
			put("tuft", cf(x, G, z) * ang(0, rng:next() * 6, 0), 0.8 + rng:next() * 0.9)
		end
	end
	for _, h in
		{
			{ 150, -60, 1.1 },
			{ 160, 20, 1.35 },
			{ 120, 84, 1 },
			{ 130, -128, 1.3 },
			{ 210, -20, 1.7 },
			{ 205, -110, 1.5 },
		}
	do
		local hill = put("hill", cf(h[1], G - 4, h[2]) * ang(0, rng:next() * 6, 0), h[3])
		if hill then
			hill.CastShadow = false
		end
	end
	-- somebody lives out there
	for i, at in { v3(128, 5, -40), v3(133, 7, 22) } do
		local w = plain(place, v3(0.5, 2.2, 1.8), cf(at) * ang(0, i * 0.3, 0), "FFCB75", Enum.Material.Neon)
		w.CastShadow = false
	end

	-- the others wait farther away, each with a small light
	for i, s in spots do
		if s.what ~= "bench" then
			local at = cf(s.x, G, s.z) * ang(0, math.pi / 2 + s.face, 0)
			if s.what == "box" then
				put("box", at * cf(0, 0, 3.4))
			elseif s.what == "rock" then
				put("rock", at * cf(0, 0, 4.4))
			else
				put("tree", at * cf(0, 0, 2.6), 1.1)
			end
			put("stone", at * cf(0, 1.1, 0.2), 1)
			put("stone", at * cf(0, 0.5, 0.2), 1.1)
			local l = plain(place, v3(0.8, 1.1, 0.8), at * cf(2.6, 0.6, -0.6), "FFD27A", Enum.Material.Neon)
			l.Name = "Light" .. i
			table.insert(lamps, light(l, "FFC27A", 24, 2.2))
		end
	end

	-- the rain falls everywhere but on the bus and under the roof
	for _, r in
		{
			{ 18.5, -20, 12, 130 },
			{ 60, -17, 46, 130 },
			{ 31, 22, 12, 54 },
			{ 31, -62, 12, 66 },
		}
	do
		local cloud = plain(place, v3(r[3], 1, r[4]), cf(r[1], 34, r[2]), "FFFFFF", Enum.Material.SmoothPlastic)
		cloud.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Speed = NumberRange.new(62, 74)
		e.Lifetime = NumberRange.new(0.5)
		e.Rate = math.min(260, r[3] * r[4] / 8) * rain
		e.Size = NumberSequence.new(0.22)
		e.Squash = NumberSequence.new(3)
		e.Color = ColorSequence.new(hex("BFD4FF"))
		e.LightEmission = 0.35
		e.LightInfluence = 0.4
		e.Transparency = NumberSequence.new(0.55)
		e.SpreadAngle = Vector2.new(2, 2)
		e.Parent = cloud
	end
	return { lamps = lamps, t = 0 }
end

-- the lamp swings a little in the wind
function Scene.step(s: Scene, dt: number)
	s.t += dt
	for i, l in s.lamps do
		l.Brightness = 2.4 + math.sin(s.t * 2.1 + i) * 0.12 + math.noise(s.t * 3, i) * 0.4
	end
end

return Scene
