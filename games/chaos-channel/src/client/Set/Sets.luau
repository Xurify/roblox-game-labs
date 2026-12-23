--!strict
-- Builds the whole studio lot on the client: main stage, two soundstages, crowd, cranes, clouds on strings.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10)
local Mesh = require(Kit:WaitForChild("Mesh", 10))
local Dress = require(Kit:WaitForChild("Dress", 10))
local P = require(Client:WaitForChild("Palette", 10))
local PropMeshes = require(script.Parent:WaitForChild("PropMeshes", 10))
local HubMeshes = require(script.Parent:WaitForChild("HubMeshes", 10))
local CastMeshes = require(Client:WaitForChild("Cast", 10):WaitForChild("CastMeshes", 10))
local Timber = require(script.Parent:WaitForChild("Timber", 10))
local Lens = require(Client:WaitForChild("Lens", 10))
local LiveMeshes = require(Client:WaitForChild("Live", 10):WaitForChild("LiveMeshes", 10))
local StageMeshes = require(script.Parent:WaitForChild("StageMeshes", 10))
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10))
local Layout = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Layout", 10))

local Sets = {}
Sets.templates = {} :: { [string]: MeshPart }
Sets.excitement = 0.25 -- 0..1: how hard the crowd bounces
Sets.applause = false
Sets.focus = nil :: Vector3?

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local root: Folder
local FONT = "rbxasset://fonts/families/JosefinSans.json"

local function put(name: string, cf: CFrame, scale: number?, shadow: boolean?): MeshPart?
	local t = Sets.templates[name]
	if not t then
		return nil
	end
	local m = Mesh.place(t, cf, root, scale)
	m.Name = name
	m.CastShadow = shadow == true
	return m
end

-- Text painted on a set piece.
function Sets.sign(
	text: string,
	cf: CFrame,
	w: number,
	h: number,
	color: Color3,
	parent: Instance?,
	font: string?
): TextLabel
	local p = Instance.new("Part")
	p.Name = "SignFace"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V3(w, h, 0.05)
	p.CFrame = cf
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 36
	g.LightInfluence = 0.35
	g.MaxDistance = 260
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.FontFace = Font.new(font or FONT, Enum.FontWeight.Bold)
	l.TextColor3 = color
	l.TextScaled = true
	l.Text = text
	l.Parent = g
	p.Parent = parent or root
	return l
end

local function light(parent: Instance, pos: Vector3, color: Color3, range: number, brightness: number)
	local at = Instance.new("Part")
	at.Name = "Practical"
	at.Anchored = true
	at.CanCollide = false
	at.CanQuery = false
	at.CanTouch = false
	at.Transparency = 1
	at.Size = V3(0.2, 0.2, 0.2)
	at.Position = pos
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = at
	at.Parent = parent
end

-- ------------------------------------------------------------------ props
local CAR_COLORS = { P.Tomato, P.Mustard, P.Teal, P.CreamDark, P.Orange }
local COUNT_COLORS = { P.Tomato, P.Orange, P.Mustard, P.Teal }
local spinners: { { part: MeshPart, base: CFrame, speed: number } } = {}

local function dressProp(inst: Instance)
	local part = inst :: BasePart
	local kind = part:GetAttribute("Kind") :: string?
	local seed = (part:GetAttribute("Seed") :: number?) or 1
	if not kind then
		return
	end
	-- a wall that is lying down when we join still belongs upright
	local home = (part:GetAttribute("Home") :: CFrame?) or part.CFrame
	local foot = home * CF(0, -part.Size.Y / 2, 0)
	local scale = 0.92 + (seed % 17) / 100
	local made: MeshPart? = nil
	local extra: { Instance } = {}
	if kind == "Car" then
		made = put("CarBody", foot, 1, true)
		if made then
			made.Color = CAR_COLORS[seed % #CAR_COLORS + 1]
		end
		table.insert(extra, put("CarTrim", foot) :: any)
	elseif kind == "Donut" then
		made = put("Donut", foot, 1, true)
		local top = put("DonutTop", foot * CF(0, 16.4, 0) * ANG(math.pi / 2, 0, 0), 1, true)
		if top then
			table.insert(extra, top)
			table.insert(spinners, { part = top, base = foot * CF(0, 16.4, 0), speed = 0.5 })
		end
	elseif kind == "Count" then
		made = put("CountFace", foot, 1, true)
		if made then
			made.Color = COUNT_COLORS[(9 - seed) % #COUNT_COLORS + 1]
		end
		table.insert(extra, put("CountDisc", foot) :: any)
		for _, turn in { 0, math.pi } do
			local at = foot * ANG(0, turn, 0) * CF(0, 5.1, -0.55)
			table.insert(extra, Sets.sign(tostring(seed), at, 4, 4.4, P.TomatoDark))
		end
	elseif kind == "Shroom" then
		made = put(({ "ShroomA", "ShroomB", "ShroomC" })[seed % 3 + 1], foot, scale, true)
		if seed % 2 == 0 then
			light(root, (foot * CF(0, 7, 0)).Position, Color3.fromRGB(150, 236, 206), 24, 1.1)
		end
	elseif kind == "ShroomGiant" then
		made = put(({ "ShroomA", "ShroomB", "ShroomC" })[seed % 3 + 1], foot, 1.62, true)
	elseif kind == "ShroomSmall" then
		made = put(({ "ShroomA", "ShroomB", "ShroomC" })[seed % 3 + 1], foot, 0.34 + (seed % 9) / 40, true)
	else
		local twin = part:GetAttribute("Twin") == true
		if twin then
			-- painted on both sides, back to back; only one face needs to cast the shared silhouette shadow
			table.insert(extra, put(kind .. "Face", foot * ANG(0, math.pi, 0) * CF(0, 0, -0.42), scale, false) :: any)
		end
		made = if twin
			then put(kind .. "Face", foot * CF(0, 0, -0.42), scale, true)
			else put(kind, foot, if kind:sub(1, 6) == "Letter" then 1 else scale, true)
		if kind == "Disco" then
			light(root, (foot * CF(0, 9, 0)).Position, Color3.fromRGB(255, 200, 140), 44, 1.6)
		end
	end
	local sides = if part:GetAttribute("Twin") == true
		then { foot * CF(0, 0, -0.42), foot * ANG(0, math.pi, 0) * CF(0, 0, -0.42) }
		else { foot }
	for i, at in sides do
		if kind == "Diner" then
			local sign = Sets.sign(
				({ "DINER", "NOODLES", "PIE & TEA", "BOWLING" })[(seed + i) % 4 + 1],
				at * CF(0, 12.1 * scale, -1.35 * scale),
				13 * scale,
				2.9 * scale,
				P.Light
			)
			table.insert(extra, sign)
		elseif kind == "Motel" then
			table.insert(
				extra,
				Sets.sign("MOTEL", at * CF(0, 5.3 * scale, -3.95 * scale), 6 * scale, 2.4 * scale, P.Cream)
			)
		end
	end
	if made then
		Dress.hide(part)
		part.CastShadow = false
		table.insert(extra, made)
		Lens.cover(part, extra)
		if Config.Timber.Kinds[kind] then
			Timber.register(part, foot, extra)
		end
	end
end

-- ------------------------------------------------------------------ main stage
local fans: { MeshPart } = {}
local fanParts: { BasePart } = {}
local fanCfs: { CFrame } = {}
local fanBase: { CFrame } = {}
local fanPhase: { number } = {}
local bulbs: { MeshPart } = {}
local cranes: { { boom: MeshPart, head: MeshPart, pivot: Vector3, boomOff: CFrame, yaw: number, pitch: number } } = {}
local clouds: { { part: MeshPart, base: CFrame, phase: number } } = {}
local applauseSigns: { TextLabel } = {}
local applauseLit: { boolean } = {}
local lastLead = -1
Sets.prizeLid = nil :: MeshPart?
Sets.prizeBox = nil :: MeshPart?

local function buildHub()
	put("Floor", CF(0, 0.02, 0))
	put("Rim", CF(0, 0, 0))
	put("Stage", CF(Layout.StageCenter))
	put("Rays", CF(0, 0, Layout.ArchZ - 4))
	put("Arch", CF(0, 0, Layout.ArchZ), 1, true)
	for _, n in { "BulbsA", "BulbsB", "BulbsC" } do
		local m = put(n, CF(0, 0, Layout.ArchZ))
		if m then
			table.insert(bulbs, m)
		end
	end
	put("Television", CF(Layout.ScreenCenter), 1, true)
	put("Pelmet", CF(0, 0, Layout.ArchZ))
	put("Curtain", CF(22.5, 2, Layout.ArchZ + 1.4))
	put("Curtain", CF(-22.5, 2, Layout.ArchZ + 1.4) * ANG(0, 0, 0))
	put("RiserL", CF())
	put("RiserR", CF())
	put("Truss", CF(0, 47, -26))

	-- the wall behind the set
	local back = Instance.new("Part")
	back.Name = "StageBacking"
	back.Shape = Enum.PartType.Cylinder
	back.Anchored = true
	back.CanCollide = false
	back.Size = V3(0.6, 62, 62)
	back.CFrame = CF(0, Layout.ArchY, Layout.ArchZ - 1) * ANG(0, math.pi / 2, 0)
	back.Color = P.TealDark
	back.Material = Enum.Material.Fabric
	back.Parent = root

	-- crowd
	local rng = Random.new(12)
	local r = Layout.Risers
	for side = -1, 1, 2 do
		for tier = 1, r.Tiers do
			local radius = r.Inner + (tier - 0.5) * r.Depth
			local n = 11 + tier
			for i = 1, n do
				if rng:NextNumber() < 0.86 then
					local a = math.rad(r.From + 3 + (i - 0.5) / n * (r.To - r.From - 6))
					local pos = V3(math.sin(a) * side * radius, tier * r.Rise, -math.cos(a) * radius)
					local cf = CFrame.lookAt(pos, V3(0, pos.Y, -34)) * CF(0, 0, 0)
					local f = put("Fan" .. rng:NextInteger(1, 4), cf, rng:NextNumber(1.05, 1.35))
					if f then
						table.insert(fans, f)
						table.insert(fanParts, f)
						table.insert(fanBase, f.CFrame)
						table.insert(fanCfs, f.CFrame)
						table.insert(fanPhase, rng:NextNumber(0, 6.28))
					end
				end
			end
		end
		-- applause sign on a pole behind the crowd
		local a = math.rad(74)
		local at = V3(math.sin(a) * side * 95, 23, -math.cos(a) * 95)
		local box = Instance.new("Part")
		box.Name = "ApplauseBox"
		box.Anchored = true
		box.CanCollide = false
		box.Size = V3(20, 5.4, 1.4)
		box.CFrame = CFrame.lookAt(at, V3(0, 18, 0))
		box.Color = P.ChocolateDark
		box.Material = Enum.Material.SmoothPlastic
		box.Parent = root
		local l = Sets.sign("APPLAUSE", box.CFrame * CF(0, -0.2, -0.75), 18, 4.2, P.Light)
		table.insert(applauseSigns, l)
	end

	-- booths
	for _, s in Layout.Stations do
		local cf = CF(s.pos) * ANG(0, math.rad(s.yaw), 0)
		put("Booth_" .. s.id, cf, 1, true)
		local signs: { [string]: { number } } = {
			wardrobe = { 10.6, 0.7, 13 },
			cart = { 11.2, 0.9, 10 },
			workshop = { 11, 1.3, 11 },
			director = { 14.6, 1.9, 14 },
			weekly = { 13, 0.5, 11 },
			shop = { 11.4, 1.2, 11 },
			trade = { 9.2, 0.3, 8 },
		}
		local at = signs[s.id]
		Sets.sign(s.title, cf * CF(0, at[1] - 0.12, at[2]), at[3] - 1, 2.3, P.TomatoDark)
		light(root, (cf * CF(0, 7, -5)).Position, P.Light, 18, 0.9)
	end
	for _, inst in CollectionService:GetTagged("SetBooth") do
		Dress.hide(inst)
	end

	-- cranes
	for _, x in { -27, 27 } do
		local base = V3(x * 1.32, 0, -30)
		put("CraneBase", CF(base), 1, true)
		local boom = put("CraneBoom", CF(base + V3(0, 10.4, 0)), 1, true)
		local head = put("CraneHead", CF(base + V3(0, 10.4, -22)), 1, true)
		if boom and head then
			local boomOff = CF((boom:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
			table.insert(
				cranes,
				{ boom = boom, head = head, pivot = base + V3(0, 10.4, 0), boomOff = boomOff, yaw = 0, pitch = 0 }
			)
		end
	end

	-- light cones falling on the stage
	for i, spec in { { -33, P.Tomato, -12 }, { -11, P.Mustard, -4 }, { 11, P.Teal, 4 }, { 33, P.Mustard, 12 } } do
		local from = V3(spec[1] :: number, 43, -26)
		local to = V3(spec[3] :: number, 3, -56)
		local cone = put("Cone", CFrame.lookAt(from, to) * ANG(math.pi / 2, 0, 0), 1)
		if cone then
			cone.Size = V3(13, (to - from).Magnitude, 13)
			cone.CFrame = CFrame.lookAt((from + to) / 2, to) * ANG(math.pi / 2, 0, 0)
			cone.Color = (spec[2] :: Color3):Lerp(P.Light, 0.5)
			cone.Transparency = 0.93
			cone.Material = Enum.Material.Neon
		end
		local lamp = Instance.new("Part")
		lamp.Name = "KeyLight"
		lamp.Anchored = true
		lamp.CanCollide = false
		lamp.CanQuery = false
		lamp.Transparency = 1
		lamp.Size = V3(1, 1, 1)
		lamp.CFrame = CFrame.lookAt(from, to)
		local s = Instance.new("SpotLight")
		s.Face = Enum.NormalId.Front
		s.Color = (spec[2] :: Color3):Lerp(P.Light, 0.45)
		s.Range = 60
		s.Angle = 46
		s.Brightness = 3.4
		s.Shadows = i == 2
		s.Parent = lamp
		lamp.Parent = root
	end
	-- warm light on the arch, from below
	for _, x in { -40, 0, 40 } do
		light(root, V3(x, 7, Layout.ArchZ + 14), P.Light, 46, 1.5)
	end

	-- cardboard clouds on strings, over the crowd
	for i, c in
		{
			{ -58, 45, -72, 1.5 },
			{ 62, 52, -64, 1.8 },
			{ -84, 40, -20, 1.4 },
			{ 88, 44, -6, 1.5 },
			{ -30, 62, -96, 1.6 },
			{ 26, 66, -100, 1.3 },
		}
	do
		local cf = CF(c[1], c[2], c[3]) * ANG(0, math.atan2(-c[1], 60 - c[3]) * 0.4, 0)
		local m = put("Cloud", cf, c[4])
		if m then
			table.insert(clouds, { part = m, base = m.CFrame, phase = i * 1.3 })
		end
	end
	put("Skyline", CF(0, -2, 0))
	put("Tower", CF(-118, 0, -190), 1)

	-- starter prize
	Sets.prizeBox = put("Prize", CF(Layout.Crate), 1, true)
	Sets.prizeLid = put("PrizeLid", CF(Layout.Crate + V3(0, 3.2, 0)), 1, true)
end

-- ------------------------------------------------------------------ soundstages
local function buildArena(id: string)
	local c = Layout.Arenas[id] :: Vector3
	put("Floor" .. id, CF(c + V3(0, 0.03, 0)))
	put("Marks" .. id, CF(c + V3(0, 0.05, 0)))
	put("Dome" .. id, CF(c))
	put("Row" .. id, CF(c))
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + 0.3
		local r = 90 + (i % 3) * 34
		local pos = c + V3(math.cos(a) * r, 48 + (i % 4) * 7, math.sin(a) * r)
		local m = put("Cloud", CFrame.lookAt(pos, V3(c.X, pos.Y, c.Z)), 1.4 + (i % 3) * 0.4)
		if m then
			if id == "Marsh" then
				m.Color = Color3.fromRGB(110, 130, 190)
			end
			table.insert(clouds, { part = m, base = m.CFrame, phase = i * 0.9 })
		end
	end
	put("Rig" .. id, CF(c + V3(0, 78, 0)))
end

-- ------------------------------------------------------------------ motion
local accum = 0
local function step(dt: number)
	local now = os.clock()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	local inHub = eye.Z < 420 and math.abs(eye.X) < 420
	for _, s in spinners do
		if (s.base.Position - eye).Magnitude < 400 then
			s.part.CFrame = s.base * ANG(0, now * s.speed, 0) * ANG(math.pi / 2, 0, 0)
		end
	end
	accum += dt
	if accum < 1 / 40 then
		return
	end
	local gap = accum
	accum = 0
	for _, c in clouds do
		if (c.base.Position - eye).Magnitude < 330 then
			c.part.CFrame = c.base
				* CF(math.sin(now * 0.3 + c.phase) * 1.6, math.sin(now * 0.7 + c.phase) * 0.5, 0)
				* ANG(0, 0, math.sin(now * 0.5 + c.phase) * 0.03)
		end
	end
	if not inHub then
		return
	end
	-- bulbs chase
	local lead = math.floor(now * (if Sets.applause then 9 else 4)) % 3 + 1
	if lead ~= lastLead then
		lastLead = lead
		for i, b in bulbs do
			local on = i == lead or i == lead % 3 + 1
			b.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			b.Color = if on then Color3.fromRGB(255, 214, 138) else Color3.fromRGB(150, 92, 56)
		end
	end
	-- crowd
	local e = math.max(Sets.excitement, if Sets.applause then 1 else 0)
	local rate = 3 + e * 7
	for i = 1, #fans do
		local t = now * rate + fanPhase[i]
		local hop = math.max(0, math.sin(t)) * (0.12 + e * 0.75)
		fanCfs[i] = fanBase[i] * CF(0, hop, 0) * ANG(0, 0, math.sin(t * 0.5) * (0.05 + e * 0.1))
	end
	if #fanParts > 0 then
		Workspace:BulkMoveTo(fanParts, fanCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for i, l in applauseSigns do
		local lit = Sets.applause and math.floor(now * 5 + i) % 2 == 0
		if applauseLit[i] ~= lit then
			applauseLit[i] = lit
			l.TextColor3 = if lit then P.Light else Color3.fromRGB(255, 176, 120)
		end
	end
	-- cranes swing to the action
	local focus = Sets.focus or V3(0, 5, 0)
	for i, c in cranes do
		local d = focus - c.pivot
		local yaw = math.atan2(-d.X, -d.Z) + math.sin(now * 0.4 + i * 2) * 0.14
		local pitch = 0.16 + math.sin(now * 0.33 + i) * 0.1
		local dy = (yaw - c.yaw + math.pi) % (math.pi * 2) - math.pi
		c.yaw += dy * math.min(1, gap * 1.1)
		c.pitch += (pitch - c.pitch) * math.min(1, gap * 1.4)
		local cf = CF(c.pivot) * ANG(0, c.yaw, 0) * ANG(c.pitch, 0, 0)
		c.boom.CFrame = cf * c.boomOff
		local tip = (cf * CF(0, -2.6, -22)).Position
		c.head.CFrame = CFrame.lookAt(tip, focus)
	end
end

function Sets.build(progress: ((number) -> ())?)
	root = Instance.new("Folder")
	root.Name = "SetDressing"
	root.Parent = Workspace
	local jobs: { [string]: () -> MeshPart? } = {}
	local total, done = 0, 0
	for _, source in { HubMeshes.jobs, PropMeshes.jobs, StageMeshes.jobs, CastMeshes.jobs, LiveMeshes.jobs } do
		for name, fn in source do
			total += 1
			jobs[name] = function()
				local m = fn()
				done += 1
				if progress then
					progress(done / total)
				end
				return m
			end
		end
	end
	Sets.templates = Mesh.all(jobs)
	buildHub()
	Dress.on("SetHidden", function(inst)
		Dress.hide(inst)
	end)
	Dress.on("SetFloor", function(inst)
		(inst :: BasePart).CastShadow = false
	end)
	if Sets.prizeBox then
		Dress.on("SetCrate", function(inst)
			Dress.hide(inst)
		end)
	end
	RunService.RenderStepped:Connect(step)
	buildArena("Backlot")
	buildArena("Marsh")
	Timber.init()
	Dress.on("SetProp", dressProp)
end

return Sets
