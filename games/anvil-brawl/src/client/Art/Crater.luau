--!strict
-- The volcano's mouth: light, sky, the festival grounds and everything in them that moves.
-- Crater.slam() drops the great hammer; it is the game's heartbeat at every wave and boss.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Layout = require(ReplicatedStorage.Shared.Layout) :: any
local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Sky = require(Kit.Sky)
local Palette = require(script.Parent.Palette)
local Sculpt = require(script.Parent.Sculpt)
local P = Palette.C

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad, cos, sin, pi = math.rad, math.cos, math.sin, math.pi

local Crater = {}
Crater.templates = {} :: { [string]: MeshPart }
Crater.ready = false
Crater.heat = 0 -- 0..1, how hot the grounds glow; rises on a slam

local folder: Folder
local T: { [string]: MeshPart } = Crater.templates

local ANVIL_TOP = Layout.Landmark.Y - 2 + 35
local REST = ANVIL_TOP + 21
local BEAM_Y = REST + 52

type Mover = { part: BasePart, base: CFrame, fn: (number) -> CFrame, wide: boolean? }
local movers: { Mover } = {}
-- posts and lamps on the rim: the camera backs into them, so they clear out of its way
local rim: { { part: BasePart, hidden: boolean? } } = {}
local crowd: { { part: BasePart, base: CFrame, phase: number, kind: number, hidden: boolean? } } = {}
local cheer = 0
local hammer: MeshPart? = nil
local hammerOff = CFrame.identity
local hammerChain: { { part: BasePart, y: number, vis: boolean } } = {}
local hammerY = REST
local hammerBusy = false
local moats: { [string]: BasePart } = {}
local calm = false
local furnaceLights: { PointLight } = {}
local furnaceBase: { number } = {}
local furnacePos: { Vector3 } = {}
local furnaceAcc = 0
local sparks: { ParticleEmitter } = {}
local crowdParts: { BasePart } = {}
local crowdCfs: { CFrame } = {}

type TallEntry = { part: BasePart, roof: boolean, half: Vector3, want: number }
local tall: { TallEntry } = {} -- poles and cloth: they turn to glass when the camera backs into them
local fadingTall: { [TallEntry]: boolean } = {}
local function put(name: string, cf: CFrame, scale: number?): MeshPart?
	local t = T[name]
	if not t then
		return nil
	end
	local p = Mesh.place(t, cf, folder, scale)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	if
		name == "banner"
		or name == "post"
		or string.sub(name, 1, 7) == "lantern"
		or string.sub(name, 1, 4) == "flag"
		or string.sub(name, 1, 6) == "canopy"
	then
		table.insert(tall, {
			part = p,
			roof = p.Size.X > 9 and p.Size.Z > 6,
			half = p.Size / 2,
			want = 0,
		})
	end
	return p
end

Crater.put = put

local function move(p: BasePart?, fn: (number) -> CFrame, wide: boolean?)
	if p then
		table.insert(movers, { part = p, base = p.CFrame, fn = fn, wide = wide })
	end
end

local function ghost(size: Vector3, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = folder
	return p
end

local function glow(at: Vector3, color: Color3, range: number, power: number): PointLight
	local p = ghost(Vector3.one, CF(at))
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = power
	l.Shadows = false
	l.Parent = p
	return l
end

local function keys(...: { number }): NumberSequence
	local list = {}
	for _, k in { ... } do
		table.insert(list, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(list)
end

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function smoke(at: Vector3, size: number, rate: number, color: Color3)
	local p = ghost(Vector3.one, CF(at))
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(color, Color3.fromRGB(60, 66, 84))
	e.Size = keys({ 0, size * 0.4 }, { 1, size * 1.8 })
	e.Transparency = keys({ 0, 0.5 }, { 0.3, 0.62 }, { 1, 1 })
	e.Lifetime = NumberRange.new(5, 8)
	e.Speed = NumberRange.new(size * 0.9, size * 1.3)
	e.Acceleration = V3(1.5, 0, 0)
	e.SpreadAngle = Vector2.new(9, 9)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.Rotation = NumberRange.new(0, 360)
	e.LightInfluence = 0.7
	e.Rate = rate
	e.Parent = p
end

local function embers(size: Vector3, cf: CFrame, rate: number)
	local p = ghost(size, cf)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(P.Molten, P.Ember)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = keys({ 0, 0 }, { 0.15, 0.55 }, { 1, 0 })
	e.Lifetime = NumberRange.new(5, 9)
	e.Speed = NumberRange.new(3, 7)
	e.Acceleration = V3(0.8, 0.5, 0)
	e.SpreadAngle = Vector2.new(25, 25)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = rate
	e.Parent = p
end

---------------------------------------------------------------------------------------------------- light

function Crater.light()
	Lighting.ClockTime = 15.4
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 2.7
	Lighting.Ambient = Color3.fromRGB(74, 66, 96)
	Lighting.OutdoorAmbient = Color3.fromRGB(92, 88, 124)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 176, 120)
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.7
	Lighting.ExposureCompensation = 0.12
	Lighting.ShadowSoftness = 0.35
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") then
			c:Destroy()
		end
	end
	local at = Instance.new("Atmosphere")
	at.Density = 0.3
	at.Offset = 0.15
	at.Color = Color3.fromRGB(232, 142, 112)
	at.Decay = Color3.fromRGB(52, 96, 104)
	at.Haze = 1.5
	at.Glare = 0
	at.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.42
	bloom.Size = 30
	bloom.Threshold = 1.7
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast = 0.12
	grade.Saturation = 0.04
	grade.TintColor = Color3.fromRGB(255, 246, 238)
	grade.Parent = Lighting
end

function Crater.sky()
	Sky.paint({
		zenith = Color3.fromRGB(13, 54, 62),
		mid = Color3.fromRGB(62, 110, 112),
		horizon = Color3.fromRGB(255, 150, 92),
		ground = Color3.fromRGB(96, 44, 50),
		sun = V3(0.05, 0.1, -1),
		sunColor = Color3.fromRGB(255, 206, 120),
		glow = 0.85,
		disc = 0.3,
		clouds = 0.55,
		cloudLight = Color3.fromRGB(255, 158, 112),
		cloudDark = Color3.fromRGB(70, 72, 100),
		cloudScale = 1.5,
		stars = 0.35,
		seed = 12,
	})
end

---------------------------------------------------------------------------------------------------- placement

local function flame(at: Vector3, size: number)
	local g = ghost(V3(size, 0.4, size), CF(at))
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/fire_main.dds"
	e.Color = ColorSequence.new(P.Molten, P.Ember)
	e.LightEmission = 0.9
	e.LightInfluence = 0
	e.Size = keys({ 0, size * 0.9 }, { 0.3, size * 1.1 }, { 1, 0 })
	e.Transparency = keys({ 0, 0.4 }, { 0.6, 0.5 }, { 1, 1 })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(3, 6)
	e.Rotation = NumberRange.new(-30, 30)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 16
	e.Parent = g
end

local function lantern(at: Vector3, lit: boolean, edge: boolean?)
	local a, g = put("lantern", CF(at)), put("lanternGlow", CF(at))
	local ph = at.X * 0.7 + at.Z
	for _, p in { a, g } do
		if p then
			local off = CF(at):ToObjectSpace(p.CFrame)
			move(p, function(t)
				return CF(at) * ANG(sin(t * 1.3 + ph) * 0.09, 0, cos(t * 1.05 + ph) * 0.08) * off
			end)
		end
	end
	if edge then
		for _, p in { a, g } do
			if p then
				table.insert(rim, { part = p })
			end
		end
	end
	if lit then
		table.insert(furnaceLights, glow(at - V3(0, 1.6, 0), Color3.fromRGB(255, 150, 70), 20, 0.95))
	end
end

local function stringOf(p0: Vector3, p1: Vector3, sag: number, n: number, parent: Instance)
	-- a festoon: dark cable with warm bulbs
	local b = Mesh.new()
	local pts = {}
	for i = 0, 14 do
		local t = i / 14
		table.insert(pts, p0:Lerp(p1, t) - Vector3.yAxis * sag * 4 * t * (1 - t))
	end
	b:tube(pts, 0.12, 5, P.IronDeep)
	local m = b:build({ smooth = 60 })
	if m then
		Mesh.place(m, CFrame.identity, parent)
	end
	local g = Mesh.new()
	for i = 1, n do
		local t = i / (n + 1)
		local at = p0:Lerp(p1, t) - Vector3.yAxis * (sag * 4 * t * (1 - t) + 0.55)
		g:blob(
			V3(0.75, 0.95, 0.75),
			1,
			CF(at),
			if i % 3 == 0 then Color3.fromRGB(40, 150, 130) else Color3.fromRGB(255, 104, 26)
		)
	end
	local gm = g:build({ smooth = 60, material = Enum.Material.Neon })
	if gm then
		local placed = Mesh.place(gm, CFrame.identity, parent)
		placed.CastShadow = false
	end
end

local function neonDisc(c: Vector3, r: number, color: Color3): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = V3(0.3, r * 2, r * 2)
	p.CFrame = CF(c) * ANG(0, 0, pi / 2)
	p.Parent = folder
	return p
end

local function stands()
	local c = Layout.Arenas.pit.center
	local rng = Random.new(8)
	for side = 0, 1 do
		local turn = CF(c) * ANG(0, side * pi, 0)
		put("stand", turn)
		for i = -4, 4, 1 do
			local a = i / 5 * rad(47) * 1.06
			local at = turn * ANG(0, -a, 0) * CF(62.5, 24.5, 0) * ANG(0, -pi / 2, 0)
			put("canopy" .. (1 + (i % 2)), at)
		end
		for t = 0, 3 do
			local r = 54.4 + t * 4.2
			local n = 9 + t
			for i = 0, n - 1 do
				if rng:NextNumber() > 0.16 then
					local a = ((i + 0.5 + rng:NextNumber(-0.2, 0.2)) / n * 2 - 1) * rad(45)
					local kind = rng:NextInteger(1, 3)
					local cf = turn * ANG(0, -a, 0) * CF(r, 0.5 + t * 3, 0) * ANG(0, pi / 2, 0)
					local p = put("smith" .. kind, cf, rng:NextNumber(0.92, 1.12))
					if p then
						p.CastShadow = false
						table.insert(crowd, { part = p, base = p.CFrame, phase = rng:NextNumber(0, 6.28), kind = kind })
					end
				end
			end
		end
	end
end

local function landmark()
	local L = Layout.Landmark :: Vector3
	put("anvil", CF(L + V3(0, -2, 0)))
	hammer = put("hammer", CF(L.X, REST, L.Z))
	if hammer then
		hammerOff = CF((hammer:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	end
	for s = -1, 1, 2 do
		put("pillar", CF(L.X + s * 52, Layout.LakeY, L.Z) * ANG(0, s, 0))
	end
	put("crossbeam", CF(L.X, BEAM_Y + 6, L.Z))
	for i = 0, 9 do
		local p = put("linkBig", CF(L.X, REST + 52 + i * 5.6, L.Z) * ANG(0, if i % 2 == 0 then pi / 2 else 0, 0))
		if p then
			table.insert(hammerChain, { part = p, y = 52 + i * 5.6, vis = true })
		end
	end
	for s = -1, 1, 2 do
		local cog = put("cogBig", CF(L.X + s * 17, BEAM_Y + 9, L.Z + 6.6), 1)
		move(cog, function(t)
			return CF(L.X + s * 17, BEAM_Y + 9, L.Z + 6.6) * ANG(0, 0, s * (t * 0.35 + (REST - hammerY) * 0.2))
		end, true)
		local small = put("cogTeal", CF(L.X + s * 31.5, BEAM_Y + 5, L.Z + 6.6))
		move(small, function(t)
			return CF(L.X + s * 31.5, BEAM_Y + 5, L.Z + 6.6) * ANG(0, 0, -s * (t * 0.6 + (REST - hammerY) * 0.33))
		end, true)
		-- swagged tether chains from the pillars down to the anvil isle
		smoke(L + V3(s * 52, 80, -4), 9, 1.6, Color3.fromRGB(150, 96, 92))
	end
	-- the isle the anvil stands on
	put("cluster1", CF(L.X - 34, Layout.LakeY, L.Z + 14))
	put("cluster2", CF(L.X + 35, Layout.LakeY, L.Z + 12) * ANG(0, 2, 0))
	put("cluster3", CF(L.X - 40, Layout.LakeY, L.Z - 26))
	put("trough", CF(L.X, -5, L.Z + 13))
	local flow = put("troughFlow", CF(L.X, -5.3, L.Z + 13))
	if flow then
		flow.Color = P.Ember
	end
	table.insert(furnaceLights, glow(L + V3(0, 46, 12), Color3.fromRGB(255, 160, 74), 60, 1.1))
	glow(L + V3(0, 6, 24), Color3.fromRGB(255, 120, 50), 60, 1.3)
	-- slam sparks
	local s = ghost(V3(38, 1, 14), CF(L.X, ANVIL_TOP + 0.5, L.Z))
	for i = 1, 2 do
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(P.White, P.Ember)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Size = keys({ 0, if i == 1 then 2.4 else 1.3 }, { 1, 0 })
		e.Lifetime = NumberRange.new(1, 2.6)
		e.Speed = NumberRange.new(30, if i == 1 then 80 else 130)
		e.Acceleration = V3(0, -70, 0)
		e.Drag = 0.6
		e.SpreadAngle = Vector2.new(75, 75)
		e.EmissionDirection = Enum.NormalId.Top
		e.Rate = 0
		e.Parent = s
		table.insert(sparks, e)
	end
end

local function hub()
	local H = Layout.HubRing
	put("hubSkirt", CF(H.center))
	put("hubFloor", CF(H.center + V3(0, 0.04, 0)))
	neonDisc(H.center + V3(0, -0.5, 0), H.radius, Color3.fromRGB(196, 96, 22))

	-- the road to the pit
	local edge = H.center.Z - H.radius
	put("gate", CF(0, 0, edge + 1.5))
	put("bridge", CF(0, 0, edge + 0.5))
	for s = -1, 1, 2 do
		local x = s * 13.5
		put("coals", CF(x, 15.6, edge + 1.5))
		lantern(V3(x - s * 4.4, 13, edge + 1.5), false)
		flame(V3(x, 16, edge + 1.5), 3)
		table.insert(furnaceLights, glow(V3(x, 19, edge + 2), Color3.fromRGB(255, 140, 60), 26, 0.9))
	end

	-- forge stall
	local a = Layout.Anvil :: Vector3
	local face = CFrame.lookAt(a, V3(0, 0, 18)) * ANG(0, pi, 0) -- local +Z looks at the plaza
	put("workAnvil", face)
	put("forgeStall", face * CF(0, 0, -3.4))
	put("stallTop3", face * CF(0, 10.7, -3.4))
	local bell = put("bellowsBody", face * CF(-4.6, 0, 1.2) * ANG(0, 0.4, 0), 1.05)
	if bell then
		local size, base = bell.Size, bell.CFrame
		move(bell, function(t)
			local k = 0.78 + 0.22 * sin(t * 1.8)
			bell.Size = V3(size.X, size.Y * k, size.Z)
			return base * CF(0, -size.Y * (1 - k) / 2, 0)
		end)
	end
	lantern((face * CF(3.4, 8.6, 0.4)).Position, true)

	-- smelter
	local s = Layout.Smelter :: Vector3
	local sf = CFrame.lookAt(s, V3(0, 0, 14)) * ANG(0, pi, 0)
	put("smelter", sf)
	put("furnaceMouth", sf)
	table.insert(furnaceLights, glow((sf * CF(0, 3.4, 7.6)).Position, P.Ember, 18, 0.75))
	smoke(s + V3(0, 21, 0), 3.4, 4, Color3.fromRGB(170, 118, 110))
	embers(V3(1, 1, 1), CF(s + V3(0, 21, 0)), 3)

	-- merchant and blueprint board
	local m = Layout.Merchant :: Vector3
	put("merchant", CF(m))
	put("stallTop2", CF(m + V3(0.4, 10.6, 0)) * ANG(0, -pi / 2, 0))
	lantern(m + V3(-3.2, 8, 0), true)
	put("board", CF(Layout.Board) * ANG(0, -0.35, 0))
	lantern(Layout.Board + V3(-1.2, 8.7, 0), false)

	put("bellTower", CF(Layout.Bell) * ANG(0, pi / 2, 0))
	put("bellRungs", CF(Layout.Bell) * ANG(0, pi / 2, 0))
	put("bellPad", CF(Layout.BellPad))
	table.insert(furnaceLights, glow(Layout.Bell + V3(6, 20, 0), Color3.fromRGB(255, 206, 150), 26, 1.1))

	put("chest", CF(Layout.Chest) * ANG(0, 0.75, 0))
	for id, pos in Layout.Portals do
		if id ~= "pit" then
			local cf = CFrame.lookAt(pos, V3(pos.X * 3, pos.Y, pos.Z * 3 - 20))
			put("pad", cf)
			local chev = put("chevrons", cf)
			if chev then
				local chevOff = CF((chev:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
				move(chev, function(t)
					return cf * CF(0, 0.12 + sin(t * 3) * 0.08, 0) * chevOff
				end)
			end
			glow(pos + V3(0, 2, 0), if id == "boss" then P.Red else P.Teal, 12, 1.6)
		end
	end

	-- edge dressing
	put("clutter", CF(-31, 0, 18) * ANG(0, 1.2, 0))
	put("clutter", CF(31, 0, 32) * ANG(0, -2.2, 0))
	put("clutter", CF(-13, 0, 43) * ANG(0, 2.4, 0))
	put("pipes", CF(-33, 0, 3) * ANG(0, pi / 2 + 0.2, 0))
	put("pipes", CF(34.6, 0, 11) * ANG(0, pi / 2, 0))
	for i, at in { V3(-13, 0, -11), V3(13, 0, -11), V3(-15, 0, 32), V3(17, 0, 30) } do
		local s1 = if at.X < 0 then 1 else -1
		local cf = CF(at) * ANG(0, if s1 > 0 then 0 else pi, 0)
		put("post", cf)
		lantern((cf * V3(1.6, 9.2, 0)), i <= 2)
	end
	for i, at in { V3(-24, 0, -16), V3(25, 0, -17), V3(-35, 0, 27), V3(36, 0, 25) } do
		put("banner", CF(at))
		local f = put("flag" .. (1 + i % 2), CF(at + V3(0, 19, 0)))
		if f then
			local off = CF(f:GetAttribute("Offset") :: any)
			move(f, function(t)
				return CF(at + V3(0, 19, 0)) * ANG(sin(t * 1.6 + i) * 0.16, 0, sin(t * 2.1 + i * 2) * 0.03) * off
			end)
		end
	end
	stringOf(V3(-24, 20, -16), V3(-13.5, 17.5, edge + 1.5), 2.2, 5, folder)
	stringOf(V3(25, 20, -17), V3(13.5, 17.5, edge + 1.5), 2.2, 5, folder)
	stringOf(V3(-35, 20, 27), V3(-24, 20, -16), 4, 11, folder)
	stringOf(V3(36, 20, 25), V3(25, 20, -17), 4, 11, folder)
	local gear = put("cogTeal", CF(-34.5, 5, -6))
	move(gear, function(t)
		return CF(-36, 6, -4) * ANG(0, pi / 2 - 0.3, 0) * ANG(0, 0, t * 0.5)
	end)
end

-- Against a boss the floor goes dark, so the mark of its slam is the only bright thing on it.
function Crater.calm(on: boolean)
	calm = on
	for _, id in { "pit", "boss" } do
		local m = moats[id]
		if m then
			Motion.tween(m, 0.8, { Color = if on then Color3.fromRGB(38, 22, 34) else m:GetAttribute("Hot") })
		end
	end
end

local function arenas()
	for id, a in Layout.Arenas do
		put(id .. "Skirt", CF(a.center))
		put(id .. "Floor", CF(a.center + V3(0, 0.05, 0)))
		local hot = if id == "duel"
			then Color3.fromRGB(16, 122, 112)
			elseif id == "boss" then Color3.fromRGB(255, 62, 24)
			else Color3.fromRGB(204, 86, 20)
		local seam = neonDisc(a.center + V3(0, -0.36, 0), a.radius + 0.4, hot)
		seam:SetAttribute("Hot", hot)
		moats[id] = seam
		local n = if id == "duel" then 4 else 6
		for i = 0, n - 1 do
			local ang = (i + 0.5) / n * 2 * pi
			local at = a.center + V3(cos(ang) * (a.radius - 0.5), 3, sin(ang) * (a.radius - 0.5))
			glow(at, hot, 26, 0.8)
		end
	end
	local b = Layout.Arenas.boss.center
	for i = 0, 7 do
		local ang = i / 8 * 2 * pi + 0.2
		local at = b + V3(cos(ang) * 57, -6, sin(ang) * 57)
		put("banner", CF(at))
		local f = put("flag1", CF(at + V3(0, 19, 0)))
		if f then
			local off = CF(f:GetAttribute("Offset") :: any)
			move(f, function(t)
				return CF(at + V3(0, 19, 0)) * ANG(sin(t * 1.6 + i) * 0.16, 0, 0) * off
			end)
		end
		put(
			"cluster" .. (1 + i % 3),
			CF(b.X + cos(ang + 0.4) * 78, Layout.LakeY, b.Z + sin(ang + 0.4) * 78) * ANG(0, i, 0),
			1.2
		)
	end
	local d = Layout.Arenas.duel.center
	for i = 0, 5 do
		local ang = i / 6 * 2 * pi + 0.5
		local post = put("post", CF(d + V3(cos(ang) * 28, -0.6, sin(ang) * 28)) * ANG(0, -ang, 0))
		if post then
			table.insert(rim, { part = post })
		end
		lantern(d + V3(cos(ang) * 29.6, 8.6, sin(ang) * 29.6), false, true)
	end
end

local function lake()
	local p = ghost(V3(620, 1, 620), CF(Layout.Crater.X, Layout.LakeY - 0.6, Layout.Crater.Z))
	p.Transparency = 0
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 88, 20)
	for ix = 0, 1 do
		for iz = 0, 1 do
			local c = put(
				"crust",
				CF(Layout.Crater.X - 150 + ix * 300, Layout.LakeY, Layout.Crater.Z - 150 + iz * 300)
					* ANG(0, (ix + iz * 2) * pi / 2, 0)
			)
			if c then
				local base = c.CFrame
				move(c, function(t)
					return base + V3(0, sin(t * 0.35 + ix * 2 + iz) * 0.28, 0)
				end, true)
			end
		end
	end
	for i, k in
		{
			{ -78, -30, 1 },
			{ 82, -42, 2 },
			{ -88, -210, 3 },
			{ 70, -232, 2 },
			{ -160, -60, 3 },
			{ 190, -60, 1 },
			{ 64, 30, 2 },
			{ -70, 44, 1 },
			{ -40, 74, 3 },
			{ 50, 78, 2 },
		}
	do
		put("cluster" .. k[3], CF(k[1], Layout.LakeY, k[2]) * ANG(0, i * 1.7, 0), 1.1 + (i % 3) * 0.35)
	end
	embers(V3(260, 1, 260), CF(0, Layout.LakeY + 2, -90), 26)
	embers(V3(70, 1, 60), CF(0, 0, 0), 5)
end

local function horizon()
	for q = 1, 4 do
		local p = put("rim" .. q, CF(Layout.Crater))
		if p then
			p.CastShadow = false
		end
	end
	for _, v in
		{
			{ V3(-210, -60, -1150), 0.85 },
			{ V3(330, -70, -1500), 1.15 },
			{ V3(-620, -80, -1300), 0.7 },
		}
	do
		local p = put("volcano", CF(v[1] :: Vector3), v[2] :: number)
		if p then
			p.CastShadow = false
		end
	end
	smoke(V3(-210, 195, -1150), 60, 0.8, Color3.fromRGB(200, 110, 90))
end

---------------------------------------------------------------------------------------------------- life

-- whatever the camera backs into steps out of the picture: posts, lamps, people in the stands
local function clearLens()
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	for _, r in rim do
		local near = (r.part.Position - eye).Magnitude < 20
		if near ~= (r.hidden == true) then
			r.hidden = near
			r.part.LocalTransparencyModifier = if near then 1 else 0
		end
	end
	for _, c in crowd do
		local near = (c.base.Position - eye).Magnitude < 17
		if near ~= (c.hidden == true) then
			c.hidden = near
			c.part.LocalTransparencyModifier = if near then 1 else 0
		end
	end
	for _, entry in tall do
		local p = entry.part
		local near
		if entry.roof then -- a stand roof: measure to its cloth, not to its middle
			local at = p.CFrame:PointToObjectSpace(eye)
			near = (at - at:Max(-entry.half):Min(entry.half)).Magnitude < 12
		else
			local d = p.Position - eye
			near = (d.X * d.X + d.Y * d.Y * 0.16 + d.Z * d.Z) < 169
		end
		local want = if near then 0.88 else 0
		if want ~= entry.want or p.LocalTransparencyModifier ~= want then
			entry.want = want
			fadingTall[entry] = true
		end
	end
end

local function step(t: number, dt: number)
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else nil
	local look = if cam then cam.CFrame.LookVector else nil
	table.clear(crowdParts)
	table.clear(crowdCfs)
	for _, m in movers do
		if eye and look and not m.wide then
			local off = m.base.Position - eye
			local distSq = off:Dot(off)
			if distSq > 48400 or (distSq > 1600 and off:Dot(look) < -16) then
				continue
			end
		end
		local n = #crowdParts + 1
		crowdParts[n] = m.part
		crowdCfs[n] = m.fn(t)
	end
	-- crowd: a lazy sway that turns into jumping when they cheer
	cheer = math.max(0, cheer - dt * 0.28)
	local crowdRate = 2.1 + cheer * 4.5
	local phaseScale = 1 - cheer * 0.6
	local hopScale = 0.1 + cheer * 1.7
	local tiltScale = 0.05 + cheer * 0.07
	for _, c in crowd do
		if c.hidden then
			continue
		end
		if eye and look then
			local off = c.base.Position - eye
			local distSq = off:Dot(off)
			if distSq > 67600 or (distSq > 1200 and off:Dot(look) < -18) then
				continue
			end
		end
		local beat = t * crowdRate + c.phase * phaseScale
		local hop = math.abs(sin(beat)) * hopScale
		local n = #crowdParts + 1
		crowdParts[n] = c.part
		crowdCfs[n] = c.base
			* CF(0, hop, 0)
			* ANG(sin(beat) * 0.05, sin(t * 0.7 + c.phase) * 0.2, sin(beat) * tiltScale)
	end
	-- the hammer hangs, breathing slightly
	if hammer then
		if not hammerBusy then
			hammerY = REST + sin(t * 0.6) * 0.6
		end
		local L = Layout.Landmark
		local sway = if hammerBusy then 0 else sin(t * 0.45) * 0.018
		local pivot = CF(L.X, BEAM_Y + 6, L.Z) * ANG(0, 0, sway) * CF(0, hammerY - BEAM_Y - 6, 0)
		local n = #crowdParts + 1
		crowdParts[n] = hammer
		crowdCfs[n] = pivot * hammerOff
		for i, c in hammerChain do
			local y = hammerY + c.y
			local vis = y < BEAM_Y + 8
			if vis ~= c.vis then
				c.vis = vis
				c.part.Transparency = if vis then 0 else 1
			end
			if vis then
				n += 1
				crowdParts[n] = c.part
				crowdCfs[n] = pivot * CF(0, c.y, 0) * ANG(0, if i % 2 == 0 then pi / 2 else 0, 0)
			end
		end
	end
	if #crowdParts > 0 then
		Workspace:BulkMoveTo(crowdParts, crowdCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	Crater.heat = math.max(0, Crater.heat - dt * 0.3)
	furnaceAcc += dt
	if furnaceAcc >= 0.05 then
		furnaceAcc = 0
		for i, l in furnaceLights do
			if eye and (furnacePos[i] - eye).Magnitude > 140 then
				continue
			end
			l.Brightness = furnaceBase[i]
				* (1 + sin(t * 9 + i * 3) * 0.08 + math.noise(t * 3, i) * 0.25 + Crater.heat * 0.6)
		end
	end
end

function Crater.template(name: string): MeshPart?
	return T[name]
end

function Crater.cheer(amount: number)
	cheer = math.min(1, cheer + amount)
end

-- The great hammer falls: lift, drop, impact, sparks, heat down the channels, slow rise.
function Crater.slam(power: number?)
	if hammerBusy or not hammer then
		return
	end
	hammerBusy = true
	local k = power or 1
	task.spawn(function()
		local from = hammerY
		local t0 = os.clock()
		while os.clock() - t0 < 0.45 do
			local a = (os.clock() - t0) / 0.45
			hammerY = from + 5 * (1 - (1 - a) ^ 3)
			RunService.RenderStepped:Wait()
		end
		t0 = os.clock()
		local high = hammerY
		while os.clock() - t0 < 0.3 do
			local a = (os.clock() - t0) / 0.3
			hammerY = high + (ANVIL_TOP + 0.4 - high) * a ^ 2.4
			RunService.RenderStepped:Wait()
		end
		hammerY = ANVIL_TOP + 0.4
		Crater.heat = 1
		Crater.cheer(0.9)
		Motion.shake(0.75 * k)
		Sfx.play("greatSlam")
		for i, e in sparks do
			e:Emit(if i == 1 then 90 else 60)
		end
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Ball
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Material = Enum.Material.ForceField
		ring.Color = P.Molten
		ring.Size = Vector3.one * 20
		ring.CFrame = CF(Layout.Landmark.X, ANVIL_TOP, Layout.Landmark.Z)
		ring.Parent = folder
		Motion.tween(ring, 0.7, { Size = Vector3.one * 150, Transparency = 1 }, Enum.EasingStyle.Quad)
		task.delay(0.8, function()
			ring:Destroy()
		end)
		for _, m in moats do
			if not calm then
				m.Color = P.Molten
				Motion.tween(m, 2.2, { Color = m:GetAttribute("Hot") }, Enum.EasingStyle.Quad)
			end
		end
		task.wait(0.35)
		t0 = os.clock()
		local low = hammerY
		while os.clock() - t0 < 2.6 do
			local a = (os.clock() - t0) / 2.6
			hammerY = low + (REST - low) * (a * a * (3 - 2 * a))
			RunService.RenderStepped:Wait()
		end
		hammerBusy = false
	end)
end

function Crater.build(progress: ((number) -> ())?)
	folder = Instance.new("Folder")
	folder.Name = "CraterArt"
	folder.Parent = Workspace
	Crater.light()
	local total, done = 0, 0
	for _ in Sculpt.jobs do
		total += 1
	end
	local waiting = total
	for name, job in Sculpt.jobs do
		task.spawn(function()
			local ok, res = pcall(job)
			if ok and res then
				T[name] = res
			elseif not ok then
				warn("[Anvil Brawl] sculpt " .. name .. ": " .. tostring(res))
			end
			done += 1
			waiting -= 1
			if progress then
				progress(done / total)
			end
		end)
		task.wait()
	end
	while waiting > 0 do
		task.wait()
	end
	lake()
	horizon()
	landmark()
	stands()
	hub()
	arenas()
	for i, l in furnaceLights do
		furnaceBase[i] = l.Brightness
		local parent = l.Parent
		furnacePos[i] = if parent and parent:IsA("BasePart") then parent.Position else Vector3.zero
	end
	if T.hubFloor and T.pitFloor then
		for _, inst in CollectionService:GetTagged("Shell") do
			Dress.hide(inst)
		end
		Dress.on("Shell", function(inst)
			Dress.hide(inst)
		end)
	end
	Crater.ready = true
	task.spawn(function() -- five looks a second are enough for this
		while true do
			clearLens()
			task.wait(0.2)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		step(os.clock(), dt)
		if next(fadingTall) ~= nil then
			local alpha = math.min(1, dt * 10)
			for entry in fadingTall do
				local p = entry.part
				local want = entry.want
				local now = p.LocalTransparencyModifier
				if math.abs(want - now) < 0.02 then
					p.LocalTransparencyModifier = want
					fadingTall[entry] = nil
				else
					p.LocalTransparencyModifier = now + (want - now) * alpha
				end
			end
		end
	end)
end

return Crater
