--!strict
--!native
--[[ Galley: where the crew fetches things. The cocoa machine at the back, the blanket rack behind the driver, the Lost and Found
box under the place of the stairs. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Art)
local Goods = require(client.Folk.Goods)

local Galley = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Art.colour
local METAL = Enum.Material.Metal

-- a mug that stands on `at`: enamel, dented, a coloured rim
function Galley.mug(b: Mesh.Builder, at: CFrame, color: Color3, k: number?)
	local s = k or 1
	b:lathe({
		v2(0, 0),
		v2(0.24 * s, 0),
		v2(0.29 * s, 0.05 * s),
		v2(0.3 * s, 0.5 * s),
		v2(0.33 * s, 0.56 * s),
		v2(0.3 * s, 0.59 * s),
		v2(0.27 * s, 0.54 * s),
		v2(0.26 * s, 0.1 * s),
		v2(0, 0.08 * s),
	}, 16, at, { color, color, color, color, C.cream, C.cream, C.cream, C.cream, C.cream })
	b:tube(
		Mesh.curve({
			at * v3(0.29 * s, 0.46 * s, 0),
			at * v3(0.52 * s, 0.42 * s, 0),
			at * v3(0.5 * s, 0.16 * s, 0),
			at * v3(0.28 * s, 0.12 * s, 0),
		}, 4),
		0.045 * s,
		6,
		color
	)
end

export type Spout = {
	mug: Art.Loose?,
	home: CFrame,
	cocoa: BasePart,
	stream: BasePart,
	steam: ParticleEmitter,
	k: number,
}
export type Machine = {
	spouts: { Spout },
	flame: { BasePart },
	fire: PointLight,
	smoke: ParticleEmitter,
	burn: number,
	needle: Art.Loose?,
	needleHome: CFrame,
	sightLiquid: BasePart,
	sightFoam: BasePart,
	sightHome: CFrame,
	sightWarn: BasePart,
	charge: number,
	chargeWant: number,
	second: { Instance },
}

local function vapour(parent: Instance, size: number, rate: number, col: Color3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rate = rate
	e.Lifetime = NumberRange.new(1.2, 2.2)
	e.Speed = NumberRange.new(0.6, 1.2)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.2), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Color = ColorSequence.new(col)
	e.RotSpeed = NumberRange.new(-30, 30)
	e.Rotation = NumberRange.new(0, 360)
	e.LightEmission = 0.2
	e.Parent = parent
	return e
end

local function dot(model: Model, at: CFrame, name: string): Part
	local p = Carve.part(model, Vector3.one * 0.1, at, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.Name = name
	return p
end

function Galley.machine(model: Model): Machine
	-- looks to the front of the bus (-Z). Counter top at 3, taps over BusPlan.MUGS
	local at = cf(BusPlan.TEA.Position.X, 0, 22)
	local wood = Mesh.new()
	wood:box(v3(4.2, 0.2, 2.9), 0.05, at * cf(0, 0.1, 0.1), C.bark)
	wood:box(v3(4.2, 2.6, 2.8), 0.1, at * cf(0, 1.45, 0.15), C.teal)
	wood:box(v3(4.5, 0.22, 3.2), 0.09, at * cf(0, 2.88, 0), C.honey)
	for _, x in { -1.05, 1.05 } do
		wood:box(v3(1.86, 2.05, 0.1), 0.05, at * cf(x, 1.45, -1.27), C.petrol)
		wood:box(v3(1.5, 1.68, 0.08), 0.04, at * cf(x, 1.45, -1.33), C.teal)
		-- a painted cup on each door
		wood:extrude(
			{ v2(-0.32, 0.26), v2(-0.24, -0.3), v2(0.24, -0.3), v2(0.32, 0.26) },
			0.04,
			0.01,
			at * cf(x, 1.42, -1.38),
			C.cream
		)
		wood:tube(
			Mesh.curve(
				{ at * v3(x + 0.28, 1.6, -1.39), at * v3(x + 0.52, 1.5, -1.39), at * v3(x + 0.26, 1.22, -1.39) },
				4
			),
			0.035,
			5,
			C.cream
		)
		Art.knob(wood, at * cf(x * 0.24, 1.5, -1.37), 0.09)
	end
	-- the board behind the machine with a shelf: mugs, tins, a jar of marshmallows
	wood:box(v3(4.5, 5.4, 0.2), 0.05, at * cf(0, 5.6, 1.45), C.oak)
	for i = -2, 2 do
		wood:box(
			v3(0.84, 5.2, 0.06),
			0.02,
			at * cf(i * 0.87, 5.6, 1.33),
			if i % 2 == 0 then C.honey else C.oak:Lerp(C.honey, 0.6)
		)
	end
	wood:box(v3(4.5, 0.16, 1.1), 0.05, at * cf(0, 7.35, 0.9), C.honey)
	wood:box(v3(4.5, 0.3, 0.08), 0.03, at * cf(0, 7.52, 0.38), C.oak)
	for _, x in { -1.9, 1.9 } do
		wood:extrude(
			{ v2(0, 0), v2(0.8, 0), v2(0, -0.8) },
			0.14,
			0.03,
			at * cf(x, 7.27, 1.32) * ang(0, pi / 2, 0),
			C.oak
		)
	end
	wood:shade({ low = 0.66, high = 1.06, under = 0.3, grain = 0.09 })
	Art.set(wood, model, "Counter", { smooth = 35, material = Enum.Material.Wood })

	local b = Mesh.new()
	-- the machine: a fat copper kettle on a stove, brass bands, a chimney, a gauge
	local body = at * cf(0, 3.0, 0.25)
	b:box(v3(3.5, 0.24, 1.9), 0.08, body * cf(0, 0.12, 0), C.iron)
	b:lathe({
		v2(1.0, 0.2),
		v2(1.16, 0.4),
		v2(1.2, 1.2),
		v2(1.12, 2.0),
		v2(0.86, 2.5),
		v2(0.5, 2.74),
		v2(0.42, 2.8),
		v2(0.42, 2.95),
		v2(0.2, 3.02),
		v2(0, 3.04),
	}, 26, body, C.copper)
	for _, y in { 0.42, 1.24, 2.02 } do
		local r = if y > 2 then 1.13 elseif y > 1 then 1.2 else 1.17
		b:lathe({ v2(r, -0.08), v2(r + 0.05, -0.05), v2(r + 0.05, 0.05), v2(r, 0.08) }, 26, body * cf(0, y, 0), C.brass)
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			b:blob(Vector3.one * 0.09, 0, body * cf(cos(a) * (r + 0.06), y, sin(a) * (r + 0.06)), C.old)
		end
	end
	b:lathe(
		{ v2(0.12, 0), v2(0.17, 0.08), v2(0.05, 0.18), v2(0.1, 0.3), v2(0, 0.36) },
		10,
		body * cf(0, 3.0, 0),
		C.brass
	)
	-- chimney to the wall
	b:tube(
		Mesh.curve({
			body * v3(0.75, 2.3, 0.3),
			body * v3(1.15, 2.9, 0.5),
			body * v3(1.35, 3.9, 0.7),
			body * v3(1.35, 9.3, 0.7),
		}, 5),
		0.17,
		10,
		C.old
	)
	b:lathe({ v2(0.24, -0.1), v2(0.24, 0.1) }, 12, body * cf(1.35, 4.9, 0.7), C.brass)
	-- two arms with taps and wooden handles
	for i, m in BusPlan.MUGS do
		local s = if m.X > at.Position.X then 1 else -1
		local tap = v3(m.X, 4.5, m.Z)
		b:tube(
			Mesh.curve(
				{ body * v3(s * 0.8, 1.15, -0.6), body * v3(s * 1.0, 1.55, -0.95), tap + v3(0, 0.32, 0.12), tap },
				5
			),
			0.12,
			9,
			C.brass
		)
		b:lathe({ v2(0.17, -0.14), v2(0.19, 0), v2(0.13, 0.1) }, 10, cf(tap), C.old)
		b:lathe(
			{ v2(0.05, 0), v2(0.05, 0.25), v2(0.15, 0.32), v2(0.13, 0.56), v2(0, 0.62) },
			9,
			cf(tap + v3(0, 0.36, 0.05)) * ang(-0.3, 0, 0),
			if i == 1 then C.coral else C.teal
		)
		-- a little dripping grate
		b:lathe({ v2(0.46, 0), v2(0.48, 0.05), v2(0.4, 0.08), v2(0, 0.06) }, 16, cf(m.X, 2.99, m.Z), C.iron)
		b:lathe({ v2(0.4, 0.08), v2(0.43, 0.09), v2(0.46, 0.06) }, 16, cf(m.X, 3.0, m.Z), C.brass)
	end
	-- the firebox door, open a crack
	b:lathe(
		{ v2(0.42, 0), v2(0.4, 0.08), v2(0.3, 0.1), v2(0.28, 0.02) },
		16,
		body * cf(0, 0.72, -1.12) * Art.FACE,
		C.iron
	)
	b:box(v3(0.12, 0.44, 0.06), 0.02, body * cf(-0.1, 0.72, -1.2), C.iron)
	b:box(v3(0.12, 0.44, 0.06), 0.02, body * cf(0.1, 0.72, -1.2), C.iron)
	-- the gauge (left = red empty, right = green full, directly reflecting remaining cocoa charge)
	b:lathe(
		{ v2(0.34, 0), v2(0.36, 0.1), v2(0.3, 0.14), v2(0.28, 0.09), v2(0, 0.09) },
		18,
		body * cf(0, 1.62, -1.12) * ang(0.05, 0, 0) * Art.FACE,
		{ C.brass, C.brass, C.brass, C.cream, C.cream }
	)
	for i = 0, 6 do
		local q = body * cf(0, 1.62, -1.22) * ang(0, 0, (3 - i) * 0.52)
		local tickCol = if i <= 1 then C.coral elseif i <= 3 then C.mustard else C.moss
		b:box(v3(0.032, 0.085, 0.02), 0.006, q * cf(0, 0.2, 0), tickCol)
	end
	-- Physical vertical glass sight-tube on the front-left of the copper kettle showing actual cocoa level
	local sightFrame = body * cf(-0.66, 1.52, -1.04) * ang(0, 0.44, 0)
	for _, yEnd in { -0.78, 0.78 } do
		b:lathe({ v2(0.18, -0.06), v2(0.2, 0), v2(0.18, 0.06), v2(0, 0.06) }, 16, sightFrame * cf(0, yEnd, 0), C.brass)
		b:tube({ sightFrame * v3(0, yEnd, 0), sightFrame * v3(0, yEnd, 0.28) }, 0.07, 8, C.brass)
	end
	for i = 1, 5 do
		local yTick = -0.74 + i * (1.48 / 6)
		b:lathe({ v2(0.155, -0.015), v2(0.165, 0), v2(0.155, 0.015) }, 16, sightFrame * cf(0, yTick, 0), C.brass)
	end
	b:shade({ low = 0.72, high = 1.14, under = 0.25, grain = 0.05 })
	Art.set(b, model, "CocoaMachine", { smooth = 55, material = METAL, reflectance = 0.14 })

	-- shelf and hooks
	local s = Mesh.new()
	local shelf = at * cf(0, 7.43, 0.85)
	for i, col in { C.coral, C.mustard, C.petrol } do
		local h = 0.95 - i * 0.08
		s:lathe(
			{ v2(0.34, 0), v2(0.34, h), v2(0.37, h + 0.02), v2(0.37, h + 0.16), v2(0, h + 0.2) },
			14,
			shelf * cf(-2.35 + i * 0.78, 0, 0),
			col
		)
		s:lathe({ v2(0.35, h * 0.3), v2(0.35, h * 0.7) }, 14, shelf * cf(-2.35 + i * 0.78, 0, 0), C.cream)
		Art.star(s, shelf * cf(-2.35 + i * 0.78, h * 0.5, -0.36), 0.12, 5, col, 0.03)
	end
	-- marshmallows
	s:lathe(
		{ v2(0.36, 0), v2(0.42, 0.2), v2(0.42, 0.6), v2(0.34, 0.72) },
		16,
		shelf * cf(0.85, 0, 0),
		Color3.fromRGB(190, 220, 222)
	)
	s:lathe({ v2(0.37, 0.7), v2(0.37, 0.86), v2(0, 0.88) }, 16, shelf * cf(0.85, 0, 0), C.oak)
	for i = 1, 9 do
		s:blob(
			v3(0.2, 0.17, 0.2),
			1,
			shelf * cf(0.85 + sin(i * 2.4) * 0.27, 0.14 + (i % 4) * 0.14, cos(i * 2.4) * 0.3),
			if i % 3 == 0 then C.rose else C.cream
		)
	end
	Galley.mug(s, shelf * cf(1.65, 0, -0.05) * ang(0, 0.8, 0), C.mustard, 1.05)
	-- mugs hanging under the shelf
	for i, col in { C.teal, C.cream, C.coral, C.mustard, C.petrol } do
		local p = at * cf(-2.3 + i * 0.76, 6.72, 1.02) * ang(0, pi / 2 + 0.3 * sin(i * 3), 0.25)
		s:tube({ p * v3(0.4, 0.42, 0), p * v3(0.4, 0.65, 0) }, 0.03, 4, C.brass)
		Galley.mug(s, p * cf(0, -0.1, 0), col, 1)
	end
	-- a cloth over the edge of the counter, a spoon jar
	Carve.cushion(s, v3(0.9, 0.06, 1.0), at * cf(1.75, 3.03, -1.2), C.cream, 6, 16)
	s:box(v3(0.88, 0.9, 0.06), 0.02, at * cf(1.75, 2.6, -1.66), C.cream)
	for i = 0, 2 do
		s:box(v3(0.89, 0.07, 0.07), 0.01, at * cf(1.75, 2.35 + i * 0.16, -1.66), C.coral)
	end
	s:lathe({ v2(0.2, 0), v2(0.24, 0.5), v2(0.2, 0.5), v2(0, 0.45) }, 12, at * cf(1.9, 3.0, 0.9), C.teal)
	for i = 0, 2 do
		s:tube({ at * v3(1.9, 3.3, 0.9), at * v3(1.78 + i * 0.14, 4.0, 0.84) }, 0.03, 4, C.brass)
		s:blob(v3(0.16, 0.22, 0.06), 1, at * cf(1.77 + i * 0.145, 4.08, 0.84), C.brass)
	end
	s:shade({ low = 0.8, high = 1.06, under = 0.25, grain = 0.06 })
	Art.set(s, model, "Cups", { smooth = 50 })

	-- what moves: a mug and its cocoa at each tap
	local m = Mesh.new()
	Galley.mug(m, CFrame.identity, C.coral, 1.25)
	m:shade({ low = 0.8, high = 1.08 })
	local cup = Art.loose(m, nil, "TapMug", { smooth = 50 })
	local spouts: { Spout } = {}
	for i, p in BusPlan.MUGS do
		local home = cf(p + v3(0, 0.02, 0)) * ang(0, if i == 1 then -0.7 else pi + 0.7, 0)
		local mine: Art.Loose? = nil
		if cup then
			local part = if i == 1 then cup.part else cup.part:Clone()
			part.CFrame = home * cup.off
			part.Transparency = 1
			part.Parent = model
			mine = { part = part, off = cup.off, size = cup.size }
		end
		local cocoa = Carve.part(model, v3(0.04, 0.62, 0.62), home, Color3.fromRGB(112, 60, 38))
		cocoa.Shape = Enum.PartType.Cylinder
		cocoa.Name = "Cocoa"
		local stream = Carve.part(model, v3(1.2, 0.09, 0.09), home, Color3.fromRGB(126, 68, 42))
		stream.Shape = Enum.PartType.Cylinder
		stream.Name = "Stream"
		cocoa.Transparency, stream.Transparency = 1, 1
		cocoa.CastShadow, stream.CastShadow = false, false
		local steam = vapour(dot(model, home * cf(0, 0.8, 0), "MugSteam"), 0.7, 0, C.cream)
		spouts[i] = { mug = mine, home = home, cocoa = cocoa, stream = stream, steam = steam, k = 0 }
	end
	local n = Mesh.new()
	n:box(v3(0.04, 0.26, 0.02), 0.005, cf(0, 0.09, 0), C.coral)
	local needleHome = body * cf(0, 1.62, -1.24)
	local needle = Art.loose(n, model, "GaugeNeedle", { smooth = 20 })
	-- Glass sight tube, liquid cocoa column, creamy meniscus foam cap, and low-charge brass collar glow
	local sightHome = body * cf(-0.66, 1.52, -1.04) * ang(0, 0.44, 0)
	local sightBack =
		Carve.part(model, v3(1.48, 0.21, 0.21), sightHome * ang(0, 0, pi / 2), Color3.fromRGB(224, 214, 198))
	sightBack.Shape = Enum.PartType.Cylinder
	sightBack.Name, sightBack.CastShadow = "SightBack", false
	local sightGlass = Carve.part(
		model,
		v3(1.5, 0.29, 0.29),
		sightHome * ang(0, 0, pi / 2),
		Color3.fromRGB(234, 246, 250),
		Enum.Material.Glass
	)
	sightGlass.Shape = Enum.PartType.Cylinder
	sightGlass.Transparency, sightGlass.Name, sightGlass.CastShadow = 0.66, "SightGlass", false
	local sightLiquid = Carve.part(
		model,
		v3(1.44, 0.245, 0.245),
		sightHome * ang(0, 0, pi / 2),
		Color3.fromRGB(82, 38, 18),
		Enum.Material.SmoothPlastic
	)
	sightLiquid.Shape = Enum.PartType.Cylinder
	sightLiquid.Name, sightLiquid.CastShadow = "CocoaLevel", false
	local sightFoam = Carve.part(
		model,
		v3(0.09, 0.25, 0.25),
		sightHome * cf(0, 0.72, 0) * ang(0, 0, pi / 2),
		Color3.fromRGB(252, 234, 198),
		Enum.Material.Neon
	)
	sightFoam.Shape = Enum.PartType.Cylinder
	sightFoam.Name, sightFoam.CastShadow = "CocoaFoam", false
	local sightWarn = Carve.part(
		model,
		v3(0.09, 0.34, 0.34),
		sightHome * cf(0, -0.78, 0) * ang(0, 0, pi / 2),
		C.coral,
		Enum.Material.Neon
	)
	sightWarn.Shape = Enum.PartType.Cylinder
	sightWarn.Transparency, sightWarn.Name, sightWarn.CastShadow = 1, "CocoaWarn", false
	vapour(dot(model, body * cf(0, 3.4, 0), "Steam"), 1.1, 5, C.cream)
	-- the glow in the firebox, and the fire when it goes wrong
	local ember = Carve.part(
		model,
		v3(0.05, 0.6, 0.6),
		body * cf(0, 0.72, -1.06) * ang(0, pi / 2, 0),
		Color3.fromRGB(180, 92, 40),
		Enum.Material.Neon
	)
	ember.Shape = Enum.PartType.Cylinder
	ember.Name = "Ember"
	ember.CastShadow = false
	local fire = Instance.new("PointLight")
	fire.Color = Color3.fromRGB(255, 140, 64)
	fire.Range = 8
	fire.Brightness = 1
	fire.Parent = ember
	local flames: { BasePart } = {}
	local f = Mesh.new()
	f:lathe({ v2(0, 0), v2(0.34, 0.12), v2(0.42, 0.42), v2(0.3, 0.95), v2(0.12, 1.5), v2(0, 1.9) }, 9, nil, {
		Color3.fromRGB(255, 214, 120),
		Color3.fromRGB(255, 200, 96),
		Color3.fromRGB(255, 160, 60),
		Color3.fromRGB(244, 110, 44),
		Color3.fromRGB(226, 74, 40),
		Color3.fromRGB(206, 54, 36),
	})
	local tongue = f:build({ smooth = 70, name = "Flame", material = Enum.Material.Neon })
	if tongue then
		for i = 1, 7 do
			local p = tongue:Clone()
			p.Transparency = 1
			p.CastShadow = false
			p.Color = Color3.fromRGB(200, 170, 150)
			p:SetAttribute("Home", v3(sin(i * 2.4) * 0.85, 1.4 + (i % 3) * 0.55, -0.5 - cos(i * 1.7) * 0.5))
			p.Parent = model
			flames[i] = p
		end
	end
	local smoke = vapour(dot(model, body * cf(0, 3, 0), "Smoke"), 5, 0, Color3.fromRGB(96, 88, 100))
	smoke.Speed = NumberRange.new(2, 4)
	smoke.Lifetime = NumberRange.new(2, 3.4)
	return {
		spouts = spouts,
		flame = flames,
		fire = fire,
		smoke = smoke,
		burn = 0,
		needle = needle,
		needleHome = needleHome,
		sightLiquid = sightLiquid,
		sightFoam = sightFoam,
		sightHome = sightHome,
		sightWarn = sightWarn,
		charge = 1,
		chargeWant = 1,
		lastT = nil :: number?,
		second = {},
		base = body,
	} :: any
end

-- Physical cocoa charge on the copper kettle (0..most cups)
function Galley.setCharge(m: Machine, cups: number, most: number)
	m.chargeWant = math.clamp(cups / math.max(most, 1), 0, 1)
end

-- k: nil or 0 = no mug, above 0 it stands there, 1 = full
function Galley.setMug(m: Machine, n: number, k: number)
	local s = m.spouts[n]
	if not s then
		return
	end
	local here = k > 0
	local full = math.clamp(k, 0, 1)
	s.k = full
	if s.mug then
		s.mug.part.Transparency = if here then 0 else 1
	end
	s.cocoa.Transparency = if full > 0.12 then 0 else 1
	s.cocoa.CFrame = s.home * cf(0, 0.12 + full * 0.52, 0) * ang(0, 0, pi / 2)
	s.steam.Rate = if full >= 1 then 9 elseif here then 3 else 0
	local pour = here and full < 1
	s.stream.Transparency = if pour then 0 else 1
	local top, low = 4.36, s.home.Position.Y + 0.12 + full * 0.52
	s.stream.Size = v3(top - low, 0.09, 0.09)
	s.stream.CFrame = cf(s.home.Position.X, (top + low) / 2, s.home.Position.Z) * ang(0, 0, pi / 2)
end

function Galley.stepMachine(m: Machine, t: number)
	local base: CFrame = (m :: any).base
	local busy = false
	for _, s in m.spouts do
		if s.k > 0 and s.k < 1 then
			busy = true
			s.stream.Size = v3(s.stream.Size.X, 0.09 + sin(t * 31) * 0.015, 0.09 + cos(t * 27) * 0.015)
		end
	end
	local dt = if (m :: any).lastT then math.clamp(t - ((m :: any).lastT :: number), 0, 0.1) else 0.016
	(m :: any).lastT = t
	m.charge += (m.chargeWant - m.charge) * (1 - math.exp(-dt * 8))
	local level = math.clamp(m.charge, 0, 1)
	local fullH = 1.44
	local h = math.max(0.03, fullH * level)
	m.sightLiquid.Size = v3(h, 0.24, 0.24)
	m.sightLiquid.CFrame = m.sightHome * cf(0, -fullH / 2 + h / 2, 0) * ang(0, 0, pi / 2)
	m.sightLiquid.Transparency = if level < 0.02 then 1 else 0
	local slosh = sin(t * 2.8) * 0.015 * (if busy then 2.2 else 1)
	m.sightFoam.CFrame = m.sightHome * cf(0, -fullH / 2 + h + slosh, 0) * ang(0, 0, pi / 2)
	m.sightFoam.Transparency = if level < 0.02 then 1 else 0
	-- Low-charge warm red ring pulse when empty or down to 1 cup
	if level < 0.22 then
		m.sightWarn.Transparency = 0.2 + 0.55 * (0.5 + 0.5 * sin(t * 6))
	else
		m.sightWarn.Transparency = 1
	end
	if m.needle then
		-- Left (+1.56) = empty red, Right (-1.56) = full green; burning pushes needle erratically
		local a = (1 - 2 * level) * 1.56
			+ m.burn * 1.1
			+ sin(t * (if busy then 14 else 4) + m.burn * 25) * (0.04 + m.burn * 0.14)
		m.needle.part.CFrame = m.needleHome * ang(0, 0, a) * m.needle.off
	end
	m.fire.Brightness = 1 + math.noise(t * 5, 1) * 0.5 + m.burn * 3
	if m.burn > 0 then
		m.fire.Range = 8 + m.burn * 10
		for i, p in m.flame do
			local home = p:GetAttribute("Home") :: Vector3
			local k = m.burn * (0.75 + 0.35 * sin(t * (9 + i) + i * 2) + 0.2 * sin(t * 23 + i))
			p.Transparency = 0
			p.Size = v3(0.84, 1.9, 0.84) * math.max(0.05, k)
			p.CFrame = base
				* cf(home + v3(sin(t * 7 + i) * 0.08, p.Size.Y / 2, 0))
				* ang(sin(t * 8 + i * 3) * 0.16, t * 2, cos(t * 6 + i) * 0.16)
		end
	end
end

function Galley.burn(m: Machine, k: number)
	m.burn = math.clamp(k, 0, 1)
	m.smoke.Rate = m.burn * 26
	if m.burn == 0 then
		m.fire.Range = 8
		for _, p in m.flame do
			p.Transparency = 1
		end
	end
end

-- ---------------------------------------------------------------- blankets
export type Rack = { rolls: { BasePart } }
function Galley.rack(model: Model): Rack
	local at = cf(BusPlan.BLANKETS.Position.X, 0, BusPlan.BLANKETS.Position.Z) * ang(0, pi, 0) -- looks to the back
	local b = Mesh.new()
	-- the board behind the driver
	b:box(v3(6.1, 3.9, 0.22), 0.06, cf(-5.4, 1.98, -14.7), C.oak)
	for i = -2, 2 do
		b:box(
			v3(1.08, 3.1, 0.3),
			0.05,
			cf(-5.4 + i * 1.18, 1.9, -14.7),
			if i % 2 == 0 then C.honey else C.honey:Lerp(C.oak, 0.35)
		)
	end
	b:tube({ v3(-8.5, 4.05, -14.7), v3(-2.3, 4.05, -14.7) }, 0.12, 8, C.honey)
	-- the rack: three pigeonholes below, an open shelf on top
	b:box(v3(4.4, 0.16, 1.7), 0.04, at * cf(0, 0.12, 0), C.bark)
	b:box(v3(4.4, 2.9, 0.14), 0.04, at * cf(0, 1.5, 0.8), C.oak)
	for _, x in { -2.14, -0.72, 0.72, 2.14 } do
		b:box(v3(0.16, 2.7, 1.7), 0.05, at * cf(x, 1.45, 0), C.oak)
	end
	b:box(v3(4.3, 0.12, 1.6), 0.03, at * cf(0, 1.42, 0.05), C.honey)
	b:box(v3(4.7, 0.2, 1.95), 0.07, at * cf(0, 2.88, 0), C.honey)
	-- a scalloped edge
	for i = 0, 7 do
		b:lathe(
			{ v2(0.27, 0), v2(0.27, 0.07), v2(0, 0.07) },
			14,
			at * cf(-1.95 + i * 0.557, 2.68, -0.86) * Art.FACE,
			C.mustard
		)
	end
	b:shade({ low = 0.66, high = 1.05, under = 0.35, grain = 0.09 })
	Art.set(b, model, "Rack", { smooth = 35, material = Enum.Material.Wood })

	local rolls: { BasePart } = {}
	local cloths = {
		{ C.coral, C.cream },
		{ C.mustard, C.petrol },
		{ C.moss, C.mustard },
		{ C.petrol, C.coral },
		{ C.cream, C.teal },
		{ C.plum, C.rose },
		{ C.teal, C.cream },
		{ C.rose, C.plum },
		{ C.cream, C.coral },
	}
	local left = #cloths
	for i, col in cloths do
		task.spawn(function()
			local f = Mesh.new()
			local p: CFrame
			if i <= 6 then
				-- rolled up in a pigeonhole, seen from the end
				p = at * cf(((i - 1) % 3 - 1) * 1.43, if i <= 3 then 0.79 else 2.08, -0.1) * ang(pi / 2, 0, 0)
				f:lathe(
					{ v2(0, -0.8), v2(0.46, -0.8), v2(0.56, -0.7), v2(0.56, 0.7), v2(0.46, 0.8), v2(0, 0.8) },
					18,
					p,
					col[1]
				)
				for _, y in { -0.45, 0, 0.45 } do
					f:lathe({ v2(0.575, -0.07), v2(0.575, 0.07) }, 18, p * cf(0, y, 0), col[2])
				end
				local spiral = {}
				for s = 0, 26 do
					local t = s / 26
					spiral[s + 1] = p * v3(cos(t * 14) * (0.08 + t * 0.4), -0.82, sin(t * 14) * (0.08 + t * 0.4))
				end
				f:tube(spiral, 0.035, 4, col[2])
			else
				-- folded plump and fluffy on top, where BusPlan.BLANKETS points
				p = at * cf(0, 3.28 + (i - 7) * 0.58, 0) * ang(0, (i - 8) * 0.07, 0)
				Carve.cushion(f, v3(3.4 - (i - 7) * 0.2, 0.64, 1.7), p, col[1], 5.2, 22)
				for s = -1, 1 do
					f:box(v3(0.22, 0.65, 1.72), 0.04, p * cf(s * 0.95, 0.005, 0), col[2])
				end
				for s = 0, 11 do
					f:box(v3(0.05, 0.05, 0.14), 0.01, p * cf(-1.38 + s * 0.25, -0.1, -0.86), C.cream)
				end
			end
			f:shade({ low = 0.86, high = 1.09, under = 0.22, grain = 0.12 })
			local part = Art.set(f, model, "Blanket" .. i, { smooth = 60, uv = 1.5, dress = Art.weave() })
			if part then
				rolls[i] = part
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	-- Soft warm glow over the dry blanket stack so it reads as dry and cozy beside the dripping rack
	local warmGlow = Instance.new("PointLight")
	warmGlow.Color = Color3.fromRGB(255, 224, 174)
	warmGlow.Range = 5.5
	warmGlow.Brightness = 0.65
	warmGlow.Shadows = false
	warmGlow.Parent = dot(model, at * cf(0, 4.6, -0.4), "BlanketWarmth")
	return { rolls = rolls }
end

-- how many are left. They go from the top
function Galley.blankets(r: Rack, n: number)
	for i = 1, 9 do
		local p = r.rolls[i]
		if p then
			p.Transparency = if i <= n then 0 else 1
		end
	end
end

-- ---------------------------------------------------------------- water for the bowls of the fish
export type Basin = { group: Model, jugs: { BasePart } }
-- A hand pump on the back wall between the hatch and the box, three jugs on a shelf under it. It ends in front of the place where
-- somebody can stand (Body: 22.7), so nobody walks through it
function Galley.basin(model: Model): Basin
	local group = Instance.new("Model")
	group.Name = "Basin"
	local at = cf(BusPlan.PUMP.Position.X, 0, 23.93) -- the wall is at 23.95; looks to the front (-Z)
	local w = Mesh.new()
	w:box(v3(1.9, 2.5, 0.14), 0.05, at * cf(0, 2.95, 0), C.oak)
	for i = -1, 1 do
		w:box(
			v3(0.56, 2.3, 0.08),
			0.02,
			at * cf(i * 0.6, 2.95, -0.07),
			if i == 0 then C.honey else C.honey:Lerp(C.oak, 0.35)
		)
	end
	w:box(v3(2.0, 0.14, 1.06), 0.05, at * cf(0, 1.63, -0.53), C.honey)
	for _, x in { -0.78, 0.78 } do
		w:extrude({ v2(0, 0), v2(0.8, 0), v2(0, -0.8) }, 0.12, 0.03, at * cf(x, 1.57, -0.04) * ang(0, pi / 2, 0), C.oak)
	end
	w:shade({ low = 0.72, high = 1.06, under = 0.3, grain = 0.09 })
	Art.set(w, group, "BasinShelf", { smooth = 35, material = Enum.Material.Wood })

	local b = Mesh.new()
	local pump = at * cf(0, 2.9, -0.38)
	-- the pipe comes out of the floor behind the shelf
	b:tube(
		Mesh.curve(
			{ at * v3(0.62, 0.05, -0.14), at * v3(0.62, 2.5, -0.16), at * v3(0.42, 2.78, -0.24), pump * v3(0.1, 0, 0) },
			5
		),
		0.07,
		8,
		C.old
	)
	b:lathe({
		v2(0, -0.12),
		v2(0.14, -0.1),
		v2(0.19, -0.02),
		v2(0.19, 0.7),
		v2(0.24, 0.74),
		v2(0.24, 0.82),
		v2(0.1, 0.94),
		v2(0, 0.96),
	}, 18, pump, C.brass)
	b:lathe({ v2(0.19, 0.26), v2(0.215, 0.29), v2(0.215, 0.35), v2(0.19, 0.38) }, 18, pump, C.coral)
	b:tube(
		Mesh.curve(
			{ pump * v3(0, 0.5, -0.14), pump * v3(0, 0.56, -0.34), pump * v3(0, 0.4, -0.44), pump * v3(0, 0.24, -0.45) },
			5
		),
		0.07,
		8,
		C.brass
	)
	-- two arms hold it off the wall
	for _, y in { 0.16, 0.6 } do
		b:box(v3(0.14, 0.1, 0.34), 0.03, pump * cf(0, y, 0.2), C.iron)
	end
	-- the handle, and a wooden grip worn by paws
	b:tube({ pump * v3(0, 0.95, 0), pump * v3(0, 1.08, 0), pump * v3(-0.62, 1.2, -0.16) }, 0.045, 7, C.iron)
	b:blob(v3(0.3, 0.13, 0.13), 2, pump * cf(-0.66, 1.21, -0.17) * ang(0, 0.25, -0.18), C.coral)
	-- a fish on an enamel plate, so that everybody knows for whom it is
	local plate = at * cf(0.6, 3.62, -0.13)
	b:lathe({ v2(0.27, 0), v2(0.26, 0.04), v2(0, 0.05) }, 20, plate * Art.FACE, { C.petrol, C.cream, C.cream })
	b:blob(v3(0.26, 0.16, 0.05), 2, plate * cf(-0.03, 0, -0.05), C.mustard)
	for s = -1, 1, 2 do
		b:blob(v3(0.13, 0.07, 0.04), 1, plate * cf(0.13, s * 0.035, -0.05) * ang(0, 0, s * 0.5), C.coral)
	end
	b:blob(Vector3.one * 0.035, 1, plate * cf(-0.1, 0.025, -0.08), C.iron)
	b:shade({ low = 0.8, high = 1.1, under = 0.22, grain = 0.05 })
	Art.set(b, group, "BasinPump", { smooth = 50, reflectance = 0.06 })

	local jugs: { BasePart } = {}
	for i = 1, 3 do
		local part, off = Goods.part("jug") -- the same one that is held in a paw
		if part then
			local k = 1.15
			part.Size *= k
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			part.CastShadow = false -- as small as they are, on a shelf against the wall
			part.CFrame = at
				* cf((i - 2) * 0.62, 1.7, -0.62)
				* ang(0, pi / 2 + (i - 2) * 0.22, 0) -- the handles to whoever comes
				* cf(off.Position * k)
			part.Parent = group
			jugs[i] = part
		end
	end
	group.Parent = model
	return { group = group, jugs = jugs }
end
-- how many of them stand there. nil: nobody with a bowl rides today, and the whole corner is empty
function Galley.jugs(b: Basin, model: Model, n: number?)
	b.group.Parent = if n then model else nil
	for i, p in b.jugs do
		p.Transparency = if n and i <= n then 0 else 1
	end
end

-- ---------------------------------------------------------------- Lost and Found
local OPEN = 1.42 -- how far the lid goes: it leans on nothing and stays clear of the wall behind it
local VIOLET, DEEP = Color3.fromRGB(150, 92, 255), Color3.fromRGB(16, 8, 34)
export type Box = {
	lid: Art.Loose?,
	home: CFrame,
	k: number,
	want: number,
	n: number,
	glow: BasePart,
	light: PointLight,
	at: CFrame,
	seam: BasePart,
	arms: { { part: BasePart, off: CFrame, way: number } },
	dust: ParticleEmitter,
	hungry: boolean,
	gulp: number, -- seconds since it swallowed something
	turn: number,
}
function Galley.box(model: Model): Box
	local at = cf(BusPlan.LOST_BOX.Position) * ang(0, pi / 2, 0) -- opens toward the aisle (-X)
	local W, H, D = 4.6, 2.35, 3.1
	local b = Mesh.new()
	-- planks that do not quite meet, iron corners, stickers of many years
	for i = 0, 3 do
		local y = 0.36 + i * 0.6
		local col = if i % 2 == 0 then C.moss else C.moss:Lerp(C.teal, 0.35)
		for s = -1, 1, 2 do
			b:box(v3(W, 0.56, 0.16), 0.04, at * cf(0, y, s * (D / 2 - 0.08)) * ang(0, 0, sin(i * 3 + s) * 0.008), col)
			b:box(v3(0.16, 0.56, D - 0.1), 0.04, at * cf(s * (W / 2 - 0.08), y, 0), col)
		end
		-- the wall of the bus is round there and came into the box: a board across the corner
		b:box(v3(2.3, 0.56, 0.12), 0.03, at * cf(-1.52, y, 0.78) * ang(0, -pi / 4, 0), col)
	end
	b:box(v3(W - 0.2, 0.12, D - 0.2), 0.02, at * cf(0, 0.12, 0), C.bark)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local p = at * cf(x * (W / 2 - 0.06), H / 2, z * (D / 2 - 0.06))
			b:box(v3(0.3, H, 0.3), 0.05, p, C.oak)
			for _, y in { -0.85, 0.85 } do
				b:box(v3(0.42, 0.42, 0.42), 0.06, p * cf(0, y, 0), C.brass)
			end
		end
	end
	-- a scarf that hangs out, a mitten, a sock
	local front = at * cf(0, 0, -D / 2)
	for i = 0, 5 do
		b:box(
			v3(0.62, 0.3, 0.09),
			0.03,
			front * cf(-1.2 + sin(i) * 0.03, 2.2 - i * 0.28, -0.05),
			if i % 2 == 0 then C.mustard else C.coral
		)
	end
	for i = 0, 3 do
		b:box(v3(0.07, 0.24, 0.05), 0.01, front * cf(-1.42 + i * 0.15, 0.55, -0.05), C.mustard)
	end
	-- a green one-eyed fake emblem painted on both the aisle front and the end facing the driver so it reads from anywhere in the bus
	local alienGreen = Color3.fromRGB(110, 198, 108)
	local function paintEye(face: CFrame, ox: number, oy: number, s: number)
		b:blob(v3(0.95 * s, 1.02 * s, 0.1), 2, face * cf(ox, oy, -0.05), alienGreen)
		b:blob(v3(0.54 * s, 0.54 * s, 0.12), 2, face * cf(ox, oy + 0.1 * s, -0.09), C.cream)
		b:blob(v3(0.25 * s, 0.31 * s, 0.14), 1, face * cf(ox, oy + 0.1 * s, -0.12), C.iron)
		b:blob(v3(0.09 * s, 0.09 * s, 0.14), 1, face * cf(ox + 0.08 * s, oy + 0.19 * s, -0.14), C.cream)
		for side = -1, 1, 2 do
			b:tube({
				face * v3(ox + side * 0.2 * s, oy + 0.43 * s, -0.06),
				face * v3(ox + side * 0.34 * s, oy + 0.73 * s, -0.06),
			}, 0.055 * s, 5, alienGreen)
			b:blob(Vector3.one * (0.16 * s), 1, face * cf(ox + side * 0.34 * s, oy + 0.77 * s, -0.06), alienGreen)
		end
	end
	paintEye(front, 0.95, 1.05, 1.05)
	local aisleEnd = at * cf(W / 2, 0, 0) * ang(0, -pi / 2, 0)
	paintEye(aisleEnd, 0, 1.08, 1.15)
	-- the latch
	b:box(v3(0.5, 0.36, 0.08), 0.04, front * cf(0, 2.02, -0.04), C.brass)
	b:shade({ low = 0.7, high = 1.06, under = 0.3, grain = 0.1 })
	Art.set(b, model, "LostBox", { smooth = 35, material = Enum.Material.Wood })
	-- the lid: hinge at the back, rounded like a treasure chest
	local l = Mesh.new()
	local arc = {}
	for i = 0, 10 do
		local a = i / 10 * pi
		arc[i + 1] = v2(cos(a) * D / 2 * 1.03, sin(a) * 0.5)
	end
	l:extrude(arc, W + 0.14, 0.05, cf(0, 0, -D / 2) * ang(0, pi / 2, 0), C.moss)
	for _, x in { -W / 2 + 0.1, 0, W / 2 - 0.1 } do
		local band = {}
		for i = 0, 12 do
			local a = i / 12 * pi
			band[i + 1] = v3(x, 0.02 + sin(a) * 0.54, -D / 2 + cos(a) * D / 2 * 1.05)
		end
		l:tube(band, 0.09, 5, C.brass)
	end
	l:box(v3(0.34, 0.5, 0.1), 0.04, cf(0, -0.08, -D - 0.06), C.brass)
	-- matching one-eye badge on top of the lid so it reads from the aisle too
	local lidEye = cf(0, 0.56, -D / 2)
	l:blob(v3(0.92, 0.12, 0.92), 2, lidEye, alienGreen)
	l:blob(v3(0.5, 0.15, 0.5), 2, lidEye * cf(0, 0.03, 0), C.cream)
	l:blob(v3(0.24, 0.17, 0.24), 1, lidEye * cf(0, 0.05, 0), C.iron)
	Art.star(l, cf(-1.2, 0.44, -D + 0.6) * ang(1.32, 0, 0.3), 0.3, 5, C.mustard, 0.04)
	Art.star(l, cf(1.3, 0.44, -D + 0.6) * ang(1.32, 0, -0.2), 0.24, 5, C.coral, 0.04)
	-- its inside, which is what you see while it stands open: a frame, a quilted lining, two straps
	for s = -1, 1, 2 do
		l:box(v3(W - 0.36, 0.14, 0.2), 0.03, cf(0, -0.05, -D / 2 + s * (D / 2 - 0.3)), C.oak)
		l:box(v3(0.2, 0.14, D - 0.5), 0.03, cf(s * (W / 2 - 0.28), -0.05, -D / 2), C.oak)
		l:box(v3(0.16, 0.05, D - 0.8), 0.02, cf(s * 0.75, -0.075, -D / 2), C.mustard)
		-- hinges on the back edge
		l:box(v3(0.5, 0.12, 0.3), 0.03, cf(s * 1.4, -0.02, -0.02), C.brass)
	end
	l:box(v3(W - 0.7, 0.07, D - 0.8), 0.03, cf(0, -0.04, -D / 2), C.plum)
	l:shade({ low = 0.75, high = 1.08, under = 0.3, grain = 0.09 })
	local lid = Art.loose(l, model, "LostLid", { smooth = 45, material = Enum.Material.Wood })
	local home = at * cf(0, H + 0.12, D / 2)
	if lid then
		lid.part.CFrame = home * lid.off
	end
	-- there is no bottom in it. Two arms of light turn into the dark, and what falls in is gone
	local eye = at * cf(0.25, H - 0.62, -0.1)
	local glow = Carve.part(model, v3(W - 0.4, 0.05, D - 0.4), eye * cf(0, -0.36, 0), DEEP, Enum.Material.Neon)
	glow.Name = "BoxGlow"
	glow.CastShadow = false
	local arms = {}
	for i, col in { Color3.fromRGB(150, 84, 255), Color3.fromRGB(84, 236, 190) } do
		for q = 0, 1 do
			local s = Mesh.new()
			local line = {}
			for k = 0, 26 do
				local u = k / 26
				local a = u * 5.4 + q * pi + (i - 1) * pi / 2
				local r = 1.28 * (1 - u) ^ 1.15 + 0.05
				line[k + 1] = v3(cos(a) * r, -0.26 * u, sin(a) * r)
			end
			s:tube(line, function(u)
				return (if i == 1 then 0.12 else 0.065) * (1 - u * 0.75)
			end, 5, col)
			local p = s:build({ smooth = 60, material = Enum.Material.Neon, color = col, name = "BoxArm" })
			if p then
				p.CastShadow, p.CanCollide, p.CanQuery, p.Anchored = false, false, false, true
				p.Parent = model
				table.insert(
					arms,
					{ part = p, off = cf(p:GetAttribute("Offset") :: Vector3), way = if i == 1 then 1 else 1.7 }
				)
			end
		end
	end
	-- light that comes out under the shut lid
	local seam = Carve.part(model, v3(W + 0.04, 0.09, D + 0.04), at * cf(0, H + 0.05, 0), VIOLET, Enum.Material.Neon)
	seam.Name, seam.CastShadow = "BoxSeam", false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(160, 120, 255)
	light.Range = 9
	light.Brightness = 0.5
	light.Parent = seam
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(196, 160, 255), Color3.fromRGB(120, 255, 214))
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.04) })
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.2),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	dust.LightEmission, dust.LightInfluence = 0.8, 0
	dust.Shape, dust.ShapeInOut = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeInOut.Inward
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Lifetime, dust.Speed, dust.Rate = NumberRange.new(0.6, 1), NumberRange.new(1.2, 2), 22
	dust.Enabled = false
	dust.Parent = seam
	return {
		lid = lid,
		home = home,
		k = 0,
		want = 0,
		n = 0,
		glow = glow,
		light = light,
		at = eye,
		seam = seam,
		arms = arms,
		dust = dust,
		hungry = false,
		gulp = 9,
		turn = 0,
	}
end

function Galley.stepBox(b: Box, t: number, dt: number)
	local want = if b.hungry then math.max(b.want, 1) else b.want
	-- it opens softly and it snaps shut
	b.k += (want - b.k) * math.min(1, dt * (if want < b.k then 17 else 8))
	b.gulp += dt
	local hit = math.max(0, 1 - b.gulp / 0.7)
	local open = b.k
	if b.n > 0 and open < 0.05 then
		-- now and then something knocks from inside
		open += math.max(0, sin(t * 0.8) - 0.93) * (0.5 + 0.5 * sin(t * 31))
	end
	local lid = b.lid
	if lid then
		lid.part.CFrame = b.home * ang(open * OPEN, 0, 0) * lid.off
	end
	b.turn += dt * (1.6 + 2 * b.k + 16 * hit)
	for _, a in b.arms do
		a.part.CFrame = b.at * ang(0, b.turn * a.way, 0) * a.off
	end
	local beat = 0.5 + 0.5 * sin(t * 2.1)
	b.seam.Transparency = math.clamp(open * 6, 0, 1)
	b.seam.Color = VIOLET:Lerp(Color3.fromRGB(120, 232, 200), beat * 0.35)
	b.glow.Color = DEEP:Lerp(Color3.fromRGB(120, 80, 220), hit * 0.8)
	b.light.Brightness = 0.45 + beat * 0.2 + math.clamp(open, 0, 1) * 1.1 + hit * 3
	b.dust.Enabled = open > 0.25
end

return Galley
