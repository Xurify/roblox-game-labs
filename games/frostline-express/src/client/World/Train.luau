--!strict
-- Train: hangs the sculpted carriages and the locomotive on the shared layout, then keeps them alive.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Paint = require(Kit.Paint)
local P = require(script.Parent.Parent.Art.Palette)
local Layout = require(ReplicatedStorage.Shared.Layout)

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad
local F = Layout.FloorY
local W = Layout.HalfWidth

export type Lamp = {
	arm: Model?,
	armParts: { BasePart }?,
	armOffsets: { CFrame }?,
	base: CFrame,
	light: PointLight,
	glass: BasePart,
	phase: number,
	car: number,
	level: number,
	lastBright: number,
}

local Train = {
	lamps = {} :: { Lamp },
	doors = {} :: { { part: BasePart, base: CFrame, glass: BasePart } },
	frost = {} :: { Decal },
	wheels = {} :: { { part: BasePart, base: CFrame, r: number } },
	rods = {} :: { { part: BasePart, base: CFrame } },
	needles = {} :: { { part: BasePart, base: CFrame, kind: string, shown: number } },
	steam = {} :: { ParticleEmitter },
	leak = {} :: { ParticleEmitter },
	smoke = nil :: ParticleEmitter?,
	fire = nil :: PointLight?,
	flames = nil :: ParticleEmitter?,
	coal = nil :: BasePart?,
	brake = nil :: BasePart?,
	brakeBase = CFrame.identity,
	head = nil :: SpotLight?,
	roll = 0,
	tunnel = 0, -- 1 while rock hides the sky
	moon = {} :: { SurfaceLight },
	lightsOut = 0, -- 0 lit, 1 dark: tunnels and frights set this
	folder = nil :: Folder?,
}

local root: Folder = Instance.new("Folder")
root.Name = "FrostlineArt"
Train.folder = root
local T: { [string]: MeshPart } = {}

function Train.place(name: string, cf: CFrame, scale: number?, parent: Instance?): BasePart?
	local t = T[name]
	if not t then
		return nil
	end
	local part = Mesh.place(t, cf, parent or root, scale or 1)
	part.CastShadow = false
	return part
end
local place = Train.place

local function plain(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, alpha: number?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Transparency = alpha or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end
Train.plain = plain

function Train.emitter(at: Vector3, size: Vector3, props: { [string]: any }): ParticleEmitter
	local p = plain(size, CF(at), Color3.new(), Enum.Material.SmoothPlastic, 1)
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = p
	return e
end
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local frostImage: Content? = nil
local function paintFrost()
	frostImage = Paint.image(128, 128, function(x: number, y: number): (number, number, number, number)
		local u, v = x / 127 * 2 - 1, y / 127 * 2 - 1
		local edge = math.max(math.abs(u), math.abs(v))
		local n = math.noise(x / 22, y / 22, 3) * 0.5 + math.noise(x / 7, y / 7, 8) * 0.2
		local a = math.clamp((edge - 0.42 + n * 0.5) * 1.5, 0, 1)
		local shine = 0.86 + 0.14 * math.clamp(n + 0.5, 0, 1)
		return shine * 0.86, shine * 0.94, shine, a * 0.95
	end)
end

-- A soft bloom of light that hangs around a flame: a painted falloff that always faces the camera.
local haloImage: Content? = nil
function Train.halo(host: BasePart, size: number, color: Color3, alpha: number): ImageLabel?
	if not haloImage then
		haloImage = Paint.image(96, 96, function(x: number, y: number): (number, number, number, number)
			local u, v = x / 95 * 2 - 1, y / 95 * 2 - 1
			local d = math.clamp(1 - math.sqrt(u * u + v * v), 0, 1)
			return 1, 1, 1, d * d * 0.55 + d ^ 6 * 0.45
		end)
	end
	if not haloImage then
		return nil
	end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(size, size)
	g.LightInfluence = 0
	g.Brightness = 1.4
	g.MaxDistance = 260
	g.StudsOffset = V(0, 0, 0.8)
	g.Adornee = host
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.ImageContent = haloImage
	i.ImageColor3 = color
	i.ImageTransparency = 1 - alpha
	i.Parent = g
	g.Parent = host
	return i
end

local function window(cf: CFrame)
	local pane = plain(V(4.3, 4.5, 0.08), cf * CF(0, 5.55, 0.2), P.Cobalt, Enum.Material.Glass, 0.82)
	pane.Reflectance = 0.04
	if frostImage then
		for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local d = Instance.new("Decal")
			d.ColorMapContent = frostImage
			d.Face = side
			d.Transparency = 0.45
			d.Parent = pane
			table.insert(Train.frost, d)
		end
	end
end

local function lamp(car: number, x: number, z: number, height: number, bright: number)
	local arm = Instance.new("Model")
	arm.Name = "Lamp"
	arm.Parent = root
	local base = CF(x, height, z)
	place("lampBrass", base, 1, arm)
	local glass = place("lampGlass", base, 1, arm)
		or plain(V(1, 1, 1), base * CF(0, -2.2, 0), P.Amber, Enum.Material.Neon)
	glass.Material = Enum.Material.Neon
	glass.Color = Color3.fromRGB(190, 160, 150)
	local holder = plain(V(0.2, 0.2, 0.2), base * CF(0, -2.9, 0), P.Amber, Enum.Material.SmoothPlastic, 1)
	holder.Parent = arm
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 170)
	light.Range = 19
	light.Brightness = bright
	light.Shadows = false
	light.Parent = holder
	local armParts: { BasePart } = {}
	local armOffsets: { CFrame } = {}
	local pivotInv = arm:GetPivot():Inverse()
	for _, child in arm:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(armParts, child)
			table.insert(armOffsets, pivotInv * child.CFrame)
		end
	end
	table.insert(Train.lamps, {
		arm = arm,
		armParts = armParts,
		armOffsets = armOffsets,
		base = base,
		light = light,
		glass = glass,
		phase = #Train.lamps * 0.6,
		car = car,
		level = bright,
		lastBright = bright,
	})
end

-- what may dissolve when the view presses up against it, so nothing on a wall ever fills the glass
local thin: { BasePart } = {}
local bulky: { [BasePart]: number } = {} -- cloth and shelves go altogether, and from further off
local thinAlpha: { number } = {}
local function bulk(part: BasePart?, reach: number)
	if part then
		bulky[part] = reach
		table.insert(thin, part)
		table.insert(thinAlpha, 0)
	end
end

local function sconce(car: number, base: CFrame)
	local bracket = place("sconceBrass", base)
	local glass = place("sconceGlass", base)
	if not bracket or not glass then
		return
	end
	glass.Material = Enum.Material.Neon
	table.insert(thin, bracket)
	table.insert(thinAlpha, 0)
	table.insert(thin, glass)
	table.insert(thinAlpha, 0)
	local holder = plain(V(0.2, 0.2, 0.2), base * CF(0, 0.7, -1.9), P.Amber, Enum.Material.SmoothPlastic, 1)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 172)
	light.Range = 12
	light.Shadows = false
	light.Parent = holder
	Train.halo(glass, 3.4, P.Amber, 0.42)
	table.insert(Train.lamps, {
		arm = nil :: Model?,
		armParts = nil,
		armOffsets = nil,
		base = base,
		light = light,
		glass = glass,
		phase = #Train.lamps * 0.9,
		car = car,
		level = if car == 1 then 0.3 else 0.5,
		lastBright = -1,
	})
end

-- pillars that carry a wall lamp: offsets from the middle of the car, far wall then near wall
local SCONCES: { { { number } } } = {
	{ { 6 }, { 0 } },
	{ { 0 }, { -6, 0 } },
	{ { 0 }, { -6, 0 } },
	{ { 6 }, { -6, 0 } },
	{ { -6, 0 }, { 0 } },
}

local function shine(name: string, cf: CFrame)
	local p = place(name, cf)
	if p then
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(180, 150, 140)
		local light = Instance.new("PointLight")
		light.Color = P.Amber
		light.Range = 9
		light.Brightness = 0.34
		light.Parent = p
		Train.halo(p, 5, P.Amber, 0.4)
	end
end

local function facingIn(x: number): CFrame -- on the -Z wall, looking into the car
	return CF(x, F, -W) * ANG(0, math.pi, 0)
end

local function carriage(i: number)
	local cx = Layout.carX(i)
	for b = 0, 3 do
		local x = cx - 9 + b * 6
		local isDoor = b == 3
		local right = CF(x, F, W)
		local left = facingIn(x)
		if isDoor then
			place("doorBay", right)
			local base = right * CF(0, 0, 0.32)
			local d = place("door", base)
			local g = plain(V(2.5, 3.7, 0.1), base * CF(0, 5.2, 0), P.Amber, Enum.Material.Glass, 0.5)
			if d then
				table.insert(Train.doors, { part = d, base = d.CFrame, glass = g })
			end
			place("steps", CF(x, 0, W + 0.4))
		else
			place("bayWood", right)
			place("bayBrass", right)
			place("bayOut", right)
			window(right)
		end
		place("bayWood", left)
		place("bayBrass", left)
		place("bayOut", left)
		window(left)
		place(if i == 1 then "ironFloor" else "floor", CF(x, F, 0))
		if i == 5 then
			place("glassRib", CF(x - 3, F, 0))
			local glass = place("glassVault", CF(x, F, 0))
			if glass then
				glass.Material = Enum.Material.Glass
				glass.Transparency = 0.72
			end
		else
			place("vault", CF(x, F, 0))
			place("vaultRib", CF(x - 3, F, 0))
			place("roof", CF(x, F, 0))
		end
		if i >= 3 then
			for _, s in { -1, 1 } do
				bulk(place("curtain", left * CF(s * 1.75, 0, 0)), 7)
				if not isDoor then
					bulk(place("curtain", right * CF(s * 1.75, 0, 0)), 7)
				end
			end
		end
		if (i == 2 or i == 4) and not isDoor then
			bulk(place("rack", right * CF(0, 8, 0)), 7)
			bulk(place(if (b + i) % 2 == 0 then "caseA" else "caseB", right * CF(-1, 8.05, -1.25)), 7)
			bulk(
				place(
					if (b + i) % 2 == 0 then "caseB" else "sack",
					right * CF(1.3, 8.05, -1.2),
					if (b + i) % 2 == 0 then 1 else 0.62
				),
				7
			)
		end
	end
	if i > 1 then
		place("endWall", CF(cx - 12, F, 0))
	end
	place("endWall", CF(cx + 12, F, 0))
	if i < 5 then
		place("bellows", CF(cx + 14, F, 0))
		plain(V(4.4, 0.3, 5.6), CF(cx + 14, F - 0.15, 0), P.IronLight, Enum.Material.DiamondPlate)
	end
	place("bogie", CF(cx, 0, 0))
	for _, x in { -9.4, -5.6, 5.6, 9.4 } do
		for _, s in { -1, 1 } do
			local w = place("wheel", CF(cx + x, 1.95, s * 4.9))
			if w then
				table.insert(Train.wheels, { part = w, base = w.CFrame, r = 1.65 })
			end
		end
	end
	local top = F + 12.45
	lamp(i, cx - 6, 0, top, if i == 1 then 0.12 else 0.36)
	lamp(i, cx + 6, 0, top, if i == 1 then 0.2 else 0.36)
	for side, list in SCONCES[i] do
		for _, off in list do
			local x = cx + off
			sconce(i, if side == 1 then CF(x, F + 6.9, -W + 0.3) * ANG(0, math.pi, 0) else CF(x, F + 6.9, W - 0.3))
		end
	end
	-- the night leaning in through the glass
	for _, s in { -1, 1 } do
		local p = plain(V(15, 3.6, 0.1), CF(cx - 3, F + 5.8, s * (W - 0.4)), P.Cobalt, Enum.Material.SmoothPlastic, 1)
		local l = Instance.new("SurfaceLight")
		l.Face = if s < 0 then Enum.NormalId.Back else Enum.NormalId.Front
		l.Color = Color3.fromRGB(112, 156, 255)
		l.Angle = 80
		l.Range = 11
		l.Brightness = 0.7
		l.Shadows = false
		l.Parent = p
		table.insert(Train.moon, l)
	end
end

local function interiors()
	local x1, x2, x3, x4, x5 = Layout.carX(1), Layout.carX(2), Layout.carX(3), Layout.carX(4), Layout.carX(5)
	-- 1: the cab
	place("backhead", CF(Layout.CabFrontX, F, 0))
	place("pipes", CF(Layout.CabFrontX, F, 0))
	for k, kind in { "firebox", "warmth", "speed" } do
		local at = CF(Layout.CabFrontX + 0.9, F + 8.9 + (if k == 2 then 1.4 else 0), (k - 2) * 2.7)
		place("gauge", at)
		local n = place("needle", at * CF(0.3, 0, 0))
		if n then
			table.insert(Train.needles, { part = n, base = n.CFrame, kind = kind, shown = 0 })
		end
	end
	place("embers", CF(Layout.CabFrontX + 0.62, F, 0))
	local fire = Instance.new("PointLight")
	fire.Color = Color3.fromRGB(255, 178, 126)
	fire.Range = 18
	fire.Brightness = 1.2
	fire.Shadows = true
	fire.Parent =
		plain(V(0.2, 0.2, 0.2), CF(Layout.CabFrontX + 2.6, F + 3.6, 0), P.Flame, Enum.Material.SmoothPlastic, 1)
	Train.fire = fire
	Train.flames = Train.emitter(V(Layout.CabFrontX + 1, F + 2.5, 0), V(0.2, 0.3, 2.2), {
		Texture = FIRE,
		Rate = 14,
		Lifetime = NumberRange.new(0.35, 0.7),
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(16, 16),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.15) }),
		Color = ColorSequence.new(P.Amber, P.Flame),
		Transparency = NumberSequence.new(0.25, 0.9),
		LightEmission = 0.6,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-90, 90),
	})
	place("valves", CF(Layout.Jobs.Repair.at.X, Layout.Jobs.Repair.at.Y, -W + 0.5))
	Train.leak = {
		Train.emitter(V(Layout.Jobs.Repair.at.X, F + 5, -W + 1.4), V(3, 0.4, 0.4), {
			Texture = SMOKE,
			Rate = 40,
			Enabled = false,
			Lifetime = NumberRange.new(0.6, 1.1),
			Speed = NumberRange.new(7, 12),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(24, 24),
			Size = NumberSequence.new(0.5, 4),
			Transparency = NumberSequence.new(0.35, 1),
			Color = ColorSequence.new(P.Snow),
			LightInfluence = 1,
		}),
	}
	place("shovel", CF(Layout.CabFrontX + 1.7, F + 1.2, 5.4) * ANG(0, rad(90), rad(14)))
	place("coal", CF(x1 + 6.5, F, W - 2.4), 0.55)

	-- 2: mail
	local coal = place("coal", CF(x2 - 6.6, F + 0.4, -W + 2.9), 1.15)
	Train.coal = coal
	place("bunker", CF(x2 - 6.4, F, -W + 6))
	bulk(place("mailRack", facingIn(x2 + 6.4) * CF(0, 0, -1.6)), 8)
	place("trunk", CF(x2 - 6, F, W - 1.8))
	place("caseA", CF(x2 - 6.3, F + 2.5, W - 1.7) * ANG(0, rad(8), 0))
	place("sack", CF(x2 - 1.6, F, W - 1.6), 1.15)
	place("sack", CF(x2 + 0.6, F, W - 1.4) * ANG(0, 2, 0), 0.95)
	place("sack", CF(x2 - 0.6, F, W - 2.9) * ANG(0, 4, rad(12)), 0.8)

	-- 3: dining
	place("range", facingIn(x3 - 7) * CF(0, 0, -1.7))
	place("pot", CF(x3 - 8.2, F + 3.95, -W + 1.8))
	place("bar", CF(x3 + 7.2, F, -W + 2.6))
	place("bottles", CF(x3 + 7.2, F, -W + 2.6))
	for _, dx in { -7.6, -0.6 } do
		place("table_", CF(x3 + dx, F, W - 2.9))
		place("setting", CF(x3 + dx, F, W - 2.9))
		shine("tableLamp", CF(x3 + dx, F + 3.15, W - 2.3))
		place("chair", CF(x3 + dx - 2.4, F, W - 2.9) * ANG(0, rad(-90), 0))
		place("chair", CF(x3 + dx + 2.4, F, W - 2.9) * ANG(0, rad(90), 0))
	end
	Train.emitter(V(x3 - 8.2, F + 5.2, -W + 1.8), V(1, 0.1, 1), {
		Texture = SMOKE,
		Rate = 5,
		Lifetime = NumberRange.new(1.4, 2.2),
		Speed = NumberRange.new(1.2, 2),
		Size = NumberSequence.new(0.6, 2.2),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.7),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(P.Cream),
	})

	-- 4: sleeper
	for _, dx in { -8, -1.4 } do
		for _, part in { "berth", "bedding" } do
			place(part, facingIn(x4 + dx) * CF(0, 0, -1.9))
		end
		place("drape", facingIn(x4 + dx) * CF(-1.95, 0, -1.9))
	end
	place("stove", CF(x4 + 9, F, -W + 2.2))
	local stoveLight = Instance.new("PointLight")
	stoveLight.Color = P.Flame
	stoveLight.Range = 11
	stoveLight.Brightness = 0.7
	stoveLight.Parent =
		plain(V(0.9, 0.8, 0.2), CF(x4 + 7.95, F + 2.3, -W + 3) * ANG(0, rad(50), 0), P.Flame, Enum.Material.Neon)
	place("armchair", CF(x4 - 8, F, W - 2) * ANG(0, rad(20), 0))
	place("trunk", CF(x4 - 2.4, F, W - 1.7), 0.85)

	-- 5: observation
	place("armchair", facingIn(x5 - 8) * CF(0, 0, -2.2) * ANG(0, rad(-14), 0))
	place("armchair", facingIn(x5 - 2.4) * CF(0, 0, -2.2) * ANG(0, rad(14), 0))
	shine("tableLamp", CF(x5 - 5.2, F + 1.9, -W + 1.6))
	place("brakeStand", CF(x5 - 5.2, F, -W + 1.6), 0.38)
	place("sofa", CF(x5 - 5, F, W - 1.8))
	place("brakeStand", CF(x5 + 11, F, -5.2))
	Train.brakeBase = CF(x5 + 10.1, F + 4.4, -5.2)
	Train.brake = place("brakeWheel", Train.brakeBase)
	place("balcony", CF(x5 + 12.3, F, 0))
	-- a pair of lamps either side of the rear door, so the balcony is a place and not a black wall
	for _, z in { -4.7, 4.7 } do
		sconce(5, CF(x5 + 12.4, F + 6.9, z) * ANG(0, -math.pi / 2, 0))
	end

	for i = 1, 5 do
		local dial = place("watchClock", CF(Layout.carX(i) + 6, F + 5.4, W - 0.5), 0.9)
		if dial then
			table.insert(thin, dial)
			table.insert(thinAlpha, 0)
		end
	end
end

local function locomotive()
	local at = CF(-86, 0, 0)
	for _, name in { "locoBoiler", "locoIron", "locoBrass", "locoRed" } do
		local p = place(name, at)
		if p then
			p.CastShadow = true
		end
	end
	for k = -1, 1 do
		for _, s in { -1, 1 } do
			local w = place("driver", at * CF(3.6 + k * 6.2, 3, s * 6.2))
			if w then
				table.insert(Train.wheels, { part = w, base = w.CFrame, r = 2.86 })
			end
		end
	end
	for _, x in { -13.4, -17 } do
		for _, s in { -1, 1 } do
			local w = place("wheel", at * CF(x, 1.95, s * 4.9))
			if w then
				table.insert(Train.wheels, { part = w, base = w.CFrame, r = 1.65 })
			end
		end
	end
	for _, s in { -1, 1 } do
		local r = place("rod", at * CF(3.6, 3, s * 7.15))
		if r then
			table.insert(Train.rods, { part = r, base = r.CFrame })
		end
	end
	-- headlamp
	local lens = plain(V(0.3, 2.7, 2.7), at * CF(-16.7, 17, 0), Color3.fromRGB(255, 232, 178), Enum.Material.Neon)
	lens.Shape = Enum.PartType.Cylinder
	local head = Instance.new("SpotLight")
	head.Face = Enum.NormalId.Left
	head.Angle = 46
	head.Range = 60
	head.Brightness = 4
	head.Color = Color3.fromRGB(255, 220, 160)
	head.Shadows = false
	head.Parent = lens
	Train.halo(lens, 11, Color3.fromRGB(255, 226, 170), 0.6)
	Train.head = head
	-- a soft shaft: a stretched blob of haze, so it fades at both ends and along the rim
	for k, w in { 9, 22 } do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = V(if k == 1 then 5 else -2, 0, 0)
		a1.Position = V(if k == 1 then -24 else -58, if k == 1 then -3 else -9, 0)
		a0.Parent = lens
		a1.Parent = lens
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Texture = "rbxasset://textures/particles/smoke_main.dds"
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
		beam.Width0 = w * 0.6
		beam.Width1 = w
		beam.FaceCamera = true
		beam.LightEmission = 0.8
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 216, 150))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Segments = 10
		beam.Parent = lens
	end
	Train.emitter((at * CF(-36, 14, 0)).Position, V(34, 8, 14), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 26,
		Lifetime = NumberRange.new(1.6, 2.6),
		Speed = NumberRange.new(3, 5),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(20, 20),
		Size = NumberSequence.new(0.32),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(Color3.fromRGB(255, 232, 190)),
		LightEmission = 0.7,
	})
	-- name and number plates
	local function plate(size: Vector3, cf: CFrame, faceId: Enum.NormalId, text: string, back: Color3, color: Color3)
		local p = plain(size, cf, back, Enum.Material.SmoothPlastic)
		p.Reflectance = 0.06
		local g = Instance.new("SurfaceGui")
		g.Face = faceId
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 60
		g.LightInfluence = 0.6
		g.Parent = p
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Text = text
		l.TextScaled = true
		l.TextColor3 = color
		l.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Heavy)
		l.Parent = g
	end
	plate(V(0.3, 1.9, 5.4), at * CF(-18.7, 4.6, 0), Enum.NormalId.Left, "No 7", P.Coal, P.BrassLight)
	plate(V(9.4, 1.35, 0.3), at * CF(5, 9.4, 5.62), Enum.NormalId.Back, "FROSTLINE", P.Velvet, P.BrassLight)
	plate(V(9.4, 1.35, 0.3), at * CF(5, 9.4, -5.62), Enum.NormalId.Front, "FROSTLINE", P.Velvet, P.BrassLight)

	Train.smoke = Train.emitter(V(-98.5, 21.4, 0), V(1.6, 0.4, 1.6), {
		Texture = SMOKE,
		Rate = 16,
		Lifetime = NumberRange.new(3.4, 5),
		Speed = NumberRange.new(9, 13),
		SpreadAngle = Vector2.new(9, 9),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 2.4),
			NumberSequenceKeypoint.new(0.4, 8),
			NumberSequenceKeypoint.new(1, 17),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(0.5, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(Color3.fromRGB(190, 178, 190), Color3.fromRGB(96, 120, 176)),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		LightInfluence = 0.6,
	})
	for _, s in { -1, 1 } do
		table.insert(
			Train.steam,
			Train.emitter(V(-101, 2.4, s * 7), V(1, 0.6, 1), {
				Texture = SMOKE,
				Rate = 9,
				Lifetime = NumberRange.new(1.6, 2.6),
				Speed = NumberRange.new(5, 9),
				EmissionDirection = if s > 0 then Enum.NormalId.Back else Enum.NormalId.Front,
				SpreadAngle = Vector2.new(22, 22),
				Size = NumberSequence.new(1, 7),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.8),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Color = ColorSequence.new(P.Snow),
				Rotation = NumberRange.new(0, 360),
				LightInfluence = 0.8,
			})
		)
	end
end

function Train.build(templates: { [string]: MeshPart })
	T = templates
	paintFrost()
	for i = 1, 5 do
		carriage(i)
		task.wait()
	end
	interiors()
	task.wait()
	locomotive()
	root.Parent = Workspace
end

-- Per-frame life. speed is in studs per second, state comes from workspace attributes the server keeps.
local clock = 0
local doorOpen = 1
local GLASS_DARK = Color3.fromRGB(60, 44, 36)
local GLASS_LIT = Color3.fromRGB(190, 160, 150)
local lastLightsOut = -1
local lastTunnel = -1
local lastWarm = -1
local lastHeat = -1
local lastSmokeSpeed = -1
local lastSteamSpeed = -1
local lastSteamLow: boolean? = nil
local lastLeak: boolean? = nil
local stepParts: { BasePart } = {}
local stepCfs: { CFrame } = {}
local function attr(name: string, fallback: number): number
	local v = workspace:GetAttribute(name)
	return if type(v) == "number" then v else fallback
end

function Train.step(dt: number, speed: number)
	clock += dt
	local rolled = speed * dt
	Train.roll += rolled
	table.clear(stepParts)
	table.clear(stepCfs)
	local sway = 0.35 + math.clamp(speed / 60, 0, 1)
	local lightsChanged = math.abs(Train.lightsOut - lastLightsOut) > 0.002
	local glassColor: Color3? = nil
	if lightsChanged then
		lastLightsOut = Train.lightsOut
		glassColor = GLASS_DARK:Lerp(GLASS_LIT, 1 - Train.lightsOut)
	end
	for _, l in Train.lamps do
		if l.armParts and l.armOffsets then
			local a = math.sin(clock * 1.9 + l.phase) * 0.045 * sway
				+ math.sin(clock * 4.7 + l.phase * 2) * 0.012 * sway
			local pivot = l.base * ANG(a, 0, a * 0.7)
			for idx, part in l.armParts do
				table.insert(stepParts, part)
				table.insert(stepCfs, pivot * l.armOffsets[idx])
			end
		end
		local target = l.level * (1 - Train.lightsOut)
		local bright = if target > 0.001
			then target * (1 + 0.05 * math.sin(clock * 11 + l.phase * 5) + 0.03 * math.sin(clock * 23 + l.phase))
			else 0
		if math.abs(bright - l.lastBright) > 0.001 then
			l.lastBright = bright
			l.light.Brightness = bright
		end
		if glassColor then
			l.glass.Color = glassColor
		end
	end
	local cam = workspace.CurrentCamera
	if cam then
		local eye = cam.CFrame.Position
		for i, p in thin do
			local reach = bulky[p]
			local want
			if reach then
				local at = p.CFrame:PointToObjectSpace(eye)
				local half = p.Size / 2
				local off = Vector3.new(
					math.max(0, math.abs(at.X) - half.X),
					math.max(0, math.abs(at.Y) - half.Y),
					math.max(0, math.abs(at.Z) - half.Z)
				).Magnitude
				want = math.clamp((reach - 3 - off) / 1.8, 0, 1)
			else
				want = math.clamp((4.6 - (p.Position - eye).Magnitude) / 1.8, 0, 0.92)
			end
			if math.abs(want - thinAlpha[i]) > 0.002 then
				thinAlpha[i] = want
				p.LocalTransparencyModifier = want
			end
		end
	end
	if rolled ~= 0 then
		for _, w in Train.wheels do
			table.insert(stepParts, w.part)
			table.insert(stepCfs, w.base * ANG(0, 0, (Train.roll / w.r) % (2 * math.pi)))
		end
		local a = (Train.roll / 2.86) % (2 * math.pi) + math.pi / 2
		local rodOffset = V(math.cos(a) * 1.35, math.sin(a) * 1.35, 0)
		for _, r in Train.rods do
			table.insert(stepParts, r.part)
			table.insert(stepCfs, r.base + rodOffset)
		end
	end
	if math.abs(Train.tunnel - lastTunnel) > 0.002 then
		lastTunnel = Train.tunnel
		local moonBright = 0.7 * (1 - Train.tunnel)
		for _, l in Train.moon do
			l.Brightness = moonBright
		end
	end
	local open = if workspace:GetAttribute("Platform") then 1 else 0
	if math.abs(open - doorOpen) > 0.001 then
		doorOpen += math.clamp(open - doorOpen, -dt * 1.6, dt * 1.6)
		local e = doorOpen * doorOpen * (3 - 2 * doorOpen)
		local shift = V(-4.6 * e, 0, 0.75 * math.min(1, e * 4))
		for _, d in Train.doors do
			table.insert(stepParts, d.part)
			table.insert(stepCfs, d.base + shift)
			table.insert(stepParts, d.glass)
			table.insert(stepCfs, CF(d.base.Position + shift) * CF(0, 5.2, 0))
		end
	end
	local heat = attr("Firebox", 50) / 100
	if Train.fire then
		Train.fire.Brightness = (0.16 + 0.3 * heat) * (1 + 0.14 * math.noise(clock * 5, 1))
	end
	local heatChanged = math.abs(heat - lastHeat) > 0.005
	if heatChanged then
		lastHeat = heat
		if Train.flames then
			Train.flames.Rate = 4 + 14 * heat
		end
		if Train.smoke then
			Train.smoke.Rate = 12 + 16 * heat
		end
	end
	local warmth = attr("Warmth", 60) / 100
	for _, n in Train.needles do
		local v = if n.kind == "firebox"
			then heat
			elseif n.kind == "warmth" then warmth
			else math.clamp(speed / 70, 0, 1)
		n.shown += (v - n.shown) * math.min(1, dt * 4)
		local tremble = math.noise(clock * 9, #n.kind) * 0.05
		table.insert(stepParts, n.part)
		table.insert(stepCfs, n.base * ANG(rad(135 - 270 * (n.shown + tremble * 0.3)), 0, 0))
	end
	local engineBroken = workspace:GetAttribute("EngineBroken") == true
	if engineBroken ~= lastLeak then
		lastLeak = engineBroken
		for _, e in Train.leak do
			e.Enabled = engineBroken
		end
	end
	if Train.brake then
		local cut = workspace:GetAttribute("BrakesCut") == true
		local spin = if cut then clock * 2.4 else math.sin(clock * 0.8) * 0.02
		table.insert(stepParts, Train.brake)
		table.insert(stepCfs, Train.brakeBase * ANG(spin, 0, 0))
	end
	if #stepParts > 0 then
		Workspace:BulkMoveTo(stepParts, stepCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local warm = math.clamp(warmth, 0, 1)
	if math.abs(warm - lastWarm) > 0.002 then
		lastWarm = warm
		local alpha = 0.3 + 0.62 * warm
		for _, d in Train.frost do
			d.Transparency = alpha
		end
	end
	if Train.smoke and math.abs(speed - lastSmokeSpeed) > 0.05 then
		lastSmokeSpeed = speed
		Train.smoke.Acceleration = V(speed * 1.1, 1.5, 0)
	end
	local steamLow = speed < 3
	if math.abs(speed - lastSteamSpeed) > 0.05 or steamLow ~= lastSteamLow then
		lastSteamSpeed = speed
		lastSteamLow = steamLow
		local accel = V(speed * 0.8, 3, 0)
		local rate = if steamLow then 9 else 4
		for _, e in Train.steam do
			e.Acceleration = accel
			e.Rate = rate
		end
	end
end

return Train
