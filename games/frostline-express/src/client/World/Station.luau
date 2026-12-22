--!strict
-- Station: the lamplit platform. It arrives, waits and slides away with the scenery.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Mesh = require(script.Parent.Parent.Kit.Mesh)
local P = require(script.Parent.Parent.Art.Palette)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Train = require(script.Parent.Train)

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local F = Layout.FloorY

type Group = { parts: { BasePart }, base: { CFrame } }

local Station = { offset = 0, signs = {} :: { TextLabel }, visible = false }
local T: { [string]: MeshPart } = {}
local all: Group = { parts = {}, base = {} }
local depot: Group = { parts = {}, base = {} }
local stop: Group = { parts = {}, base = {} }
local root = Instance.new("Folder")
root.Name = "FrostlineStation"
local HIDE = CF(0, -5000, 0)

local function add(g: Group, p: BasePart)
	p.Parent = root
	table.insert(g.parts, p)
	table.insert(g.base, p.CFrame)
end
local function place(g: Group, name: string, cf: CFrame, scale: number?): BasePart?
	local t = T[name]
	if not t then
		return nil
	end
	local p = Mesh.place(t, cf, nil, scale or 1)
	p.CastShadow = false
	add(g, p)
	return p
end
local function glow(g: Group, at: Vector3, range: number, bright: number, color: Color3?, shadows: boolean?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V(0.2, 0.2, 0.2)
	p.CFrame = CF(at)
	local l = Instance.new("PointLight")
	l.Color = color or Color3.fromRGB(255, 200, 140)
	l.Range = range
	l.Brightness = bright
	l.Shadows = shadows == true
	l.Parent = p
	add(g, p)
end
local function lettering(
	g: Group,
	size: Vector3,
	cf: CFrame,
	text: string,
	color: Color3,
	face: Enum.NormalId
): TextLabel
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 50
	sg.LightInfluence = 0.35
	sg.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = color
	l.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Heavy)
	l.Parent = sg
	add(g, p)
	return l
end

-- The light a lamp drops on the boards, and the few flakes that drift through it.
local function pool(at: Vector3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V(5, 0.2, 5)
	p.CFrame = CF(at + V(0, 0.6, 0))
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Bottom
	l.Color = Color3.fromRGB(255, 176, 92)
	l.Angle = 104
	l.Range = 19
	l.Brightness = 2.2
	l.Shadows = false
	l.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate = 7
	e.Lifetime = NumberRange.new(2.4, 3.4)
	e.Speed = NumberRange.new(1.8, 2.8)
	e.SpreadAngle = Vector2.new(34, 34)
	e.Size = NumberSequence.new(0.26)
	e.Color = ColorSequence.new(Color3.fromRGB(255, 226, 176))
	e.LightEmission = 0.9
	e.LightInfluence = 0
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = p
	add(all, p)
end

-- The yard behind the platform: a fence, and forest rising into the dark.
local function yard()
	local rng = Random.new(5)
	for i = 0, 15 do
		local x = -168 + i * 8
		if x < -76 or x > 0 then
			place(all, "fence", CF(x, F - 1.4, 36 + math.sin(i * 1.3) * 0.5))
		end
	end
	for _, c in
		{
			{ -150, 41, 1.3 },
			{ -141, 47, 1.1 },
			{ -133, 40, 0.8 },
			{ -127, 52, 1.35 },
			{ -119, 43, 1 },
			{ -111, 50, 1.25 },
			{ -104, 42, 0.85 },
			{ -97, 48, 1.15 },
			{ -89, 43, 0.95 },
			{ -82, 52, 1.3 },
			{ 0, 46, 1.2 },
			{ 9, 41, 0.9 },
			{ 19, 48, 1.2 },
			{ 31, 43, 1 },
			{ 44, 47, 1.25 },
			{ 58, 42, 0.95 },
			{ 71, 48, 1.2 },
		}
	do
		local name = ({ "pineA", "pineB", "pineC" })[rng:NextInteger(1, 3)]
		place(all, name, CF(c[1], F - 2, c[2]) * ANG(0, rng:NextNumber(0, 6), 0), c[3])
	end
end

function Station.build(templates: { [string]: MeshPart })
	T = templates
	local z = Layout.PlatformZ
	for k = 0, 9 do
		place(all, "deck", CF(Layout.PlatformX0 + 11 + k * 22, F, z + 1))
	end
	place(all, "station", CF(-52, F, Layout.PlatformZ1 + 0.2))
	place(all, "clockFace", CF(-52, F + 29.8, Layout.PlatformZ1 - 1.1))
	glow(all, V(-52, F + 29.8, Layout.PlatformZ1 - 6), 14, 0.5)
	for k = 0, 4 do
		place(all, "canopy", CF(-76 + k * 12, F, Layout.PlatformZ1))
	end
	task.wait()
	for _, x in { -108.8, -84.5, -70, -34, -8, 20, 50, 78 } do
		local under = x > -84 and x < -20
		local lz = if under then Layout.PlatformZ1 - 4 else 26
		if not under then
			place(all, "lampPost", CF(x, F, lz))
		end
		local at = if under then V(x, F + 9, lz) else V(x, F + 9.2, lz - 2.6)
		local bulb = place(all, "bulb", CFrame.new(at))
		if bulb then
			bulb.Material = Enum.Material.Neon
			bulb.Color = Color3.fromRGB(200, 165, 150)
		end
		glow(all, at - V(0, 0.8, 0), 15, 0.5)
		pool(at)
		if bulb then
			Train.halo(bulb, 7, Color3.fromRGB(255, 190, 104), 0.6)
		end
	end
	for _, x in { -113.4, 4, 34, 66 } do
		place(all, "bench", CF(x, F, 26.6))
	end
	yard()
	for i = 0, 11 do
		place(all, "drift", CF(-128 + i * 19, F - 0.2, 28.2 - (i % 3) * 0.6), 0.7 + (i % 4) * 0.16)
	end
	place(all, "signPost", CF(-93.5, F, 29), 1.15)
	place(all, "signPost", CF(28, F, 28.4), 1.15)
	for _, x in { -93.5, 28 } do
		table.insert(
			Station.signs,
			lettering(
				all,
				V(11, 2.2, 0.2),
				CF(x, F + 8.05, if x < 0 then 28.58 else 27.98),
				"",
				P.Cream,
				Enum.NormalId.Front
			)
		)
	end
	for _, c in { { -88, 26, 0.2, 1 }, { -85.4, 26.4, 0.7, 0.9 }, { -87, 26, 0.1, 0.7 }, { 74, 25, 0.5, 1.1 } } do
		place(all, "crate", CF(c[1], if c[4] == 0.7 then F + 2.8 else F, c[2]) * ANG(0, c[3], 0), c[4])
	end
	place(all, "trunk", CF(-98, F, 25.8) * ANG(0, 0.25, 0))
	place(all, "caseA", CF(-98.4, F + 2.5, 25.4) * ANG(0, 0.5, 0))
	place(all, "caseB", CF(-95, F, 25) * ANG(0, -0.4, 0))
	for _, b in Layout.Booths do
		place(depot, "stall", CF(b.x, F, Layout.BoothZ + 1.4))
		lettering(
			depot,
			V(6.6, 1.1, 0.2),
			CF(b.x, F + 9.9, Layout.BoothZ + 0.6),
			b.name,
			P.BrassLight,
			Enum.NormalId.Front
		)
	end
	local J = Layout.Jobs
	place(stop, "coal", CF(J.GatherCoal.at.X, F, J.GatherCoal.at.Z + 1.5), 1)
	place(stop, "snares", CF(J.GatherMeat.at.X, F, J.GatherMeat.at.Z))
	for _, c in { { -1.6, 0, 1.1 }, { 1.8, 0.4, 1 }, { 0, 0, 0.8 } } do
		place(
			stop,
			"crate",
			CF(J.Search.at.X + c[1], if c[3] == 0.8 then F + 2.8 else F, J.Search.at.Z + 0.6) * ANG(0, c[2], 0),
			c[3]
		)
	end
	place(stop, "lever", CF(J.ThrowSwitch.at.X, F, J.ThrowSwitch.at.Z))
	root.Parent = Workspace
	Station.set(true, true, 0)
end

local parts: { BasePart } = {}
local cfs: { CFrame } = {}
local lastKey = "none"
-- offset slides everything along the line; the station is hidden when it is far away.
function Station.set(visible: boolean, isDepot: boolean, offset: number)
	local key = if visible then (if isDepot then "d" else "s") .. string.format("%.3f", offset) else ""
	if key == lastKey then
		return
	end
	lastKey = key
	Station.visible = visible
	Station.offset = offset
	table.clear(parts)
	table.clear(cfs)
	local shift = V(offset, 0, 0)
	for _, g in { all, depot, stop } do
		local on = visible and (g == all or (g == depot) == isDepot)
		for i, p in g.parts do
			table.insert(parts, p)
			table.insert(cfs, if on then g.base[i] + shift else HIDE)
		end
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Station.name(text: string)
	for _, l in Station.signs do
		l.Text = text
	end
end

return Station
