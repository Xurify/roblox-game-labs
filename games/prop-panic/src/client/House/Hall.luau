--!strict
-- Hall: Willow House at toy scale. Clock like a tower, staircase like a mountain, the moon in the window.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Alive = require(script.Parent.Alive)
local Furniture = require(script.Parent.Furniture)
local Lamps = require(script.Parent.Lamps)
local Patterns = require(script.Parent.Patterns)
local Props = require(script.Parent.Props)
local Shapes = require(script.Parent.HallShapes)
local Sound = require(script.Parent.Parent.Sound)

local Hall = {}
Hall.ready = false

local RGB = Color3.fromRGB
local V3 = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad
local BUTTER, CORAL, MINT, LAV, CREAM =
	RGB(255, 214, 128), RGB(246, 122, 104), RGB(146, 214, 186), RGB(186, 168, 236), RGB(255, 242, 220)
local ROSE, SKY, PLUM = RGB(240, 152, 170), RGB(126, 172, 230), RGB(92, 62, 130)

local folder = Instance.new("Folder")
folder.Name = "HallDressing"

local function inHall(p: Vector3): boolean
	return p.Z < 90 and math.abs(p.X) < 80
end

local function put(name: string, cf: CFrame, scale: number?, tint: Color3?, shadow: boolean?): MeshPart?
	local template = Shapes.get(name)
	if not template then
		return nil
	end
	local m = Mesh.place(template, cf, folder, scale)
	if tint then
		m.Color = tint
	end
	local cast = shadow ~= false
	m.CastShadow = cast
	if cast then
		Lamps.shadowPart(m, cf.Position)
	end
	return m
end

-- Moves a placed mesh as if its origin sat at `cf`.
local function pose(m: MeshPart, cf: CFrame, scale: number?)
	local offset = m:GetAttribute("Offset")
	if typeof(offset) == "Vector3" then
		m.CFrame = cf * CF((offset :: Vector3) * (scale or 1))
	elseif typeof(offset) == "CFrame" then
		m.CFrame = cf * (offset :: CFrame)
	else
		m.CFrame = cf
	end
end
Hall.pose = pose

local function plain(size: Vector3, cf: CFrame, color: Color3, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Color = color
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	p.Parent = folder
	return p
end
Hall.plain = plain

local function light(at: Vector3, color: Color3, range: number, brightness: number, shadows: boolean, flicker: number?)
	local holder = plain(V3(0.2, 0.2, 0.2), CF(at), color, { Transparency = 1 })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = holder
	Lamps.add(l, at, shadows, flicker)
end

local function walls()
	local function paper(tag: string, face: Enum.NormalId, name: string, studs: number, color: Color3, shadow: boolean?)
		Dress.on(tag, function(inst, keep)
			local p = inst :: Part
			p.Material = Enum.Material.SmoothPlastic
			p.Color = color
			if shadow == false then
				p.CastShadow = false
			else
				keep(Lamps.shadowPart(p, p.Position))
			end
			Patterns.cover(p, face, name, studs)
		end)
	end
	paper("PP_HallFloor", Enum.NormalId.Top, "HallFloor", 26, RGB(150, 100, 90), false)
	paper("PP_HallLeft", Enum.NormalId.Right, "Hall", 13, RGB(120, 96, 170))
	paper("PP_HallRight", Enum.NormalId.Left, "Hall", 13, RGB(120, 96, 170))
	paper("PP_HallFront", Enum.NormalId.Back, "Hall", 13, RGB(120, 96, 170))
	Dress.on("PP_HallCeiling", function(inst)
		local p = inst :: Part
		p.CastShadow = false
		p.Color = RGB(112, 92, 160)
		p.Material = Enum.Material.SmoothPlastic
		Patterns.cover(p, Enum.NormalId.Bottom, "Ceiling", 24)
	end)
	for _, tag in
		{
			"PP_HallBack",
			"PP_HallClock",
			"PP_HallStep",
			"PP_HallHorse",
			"PP_HallTrunk",
			"PP_HallStall",
			"PP_FeaturedPedestal",
			"PP_Glass",
			"PP_PenRoof",
			"PP_PenBase",
		}
	do
		Dress.on(tag, Dress.hide)
	end
end

local function window()
	local w = Shapes.window
	local at = V3(w.x, w.y, 85)
	put("windowWall", CF(at), 1, Color3.new(1, 1, 1))
	put("windowFrame", CF(at))
	put("rod", CF(w.x, w.y + 21.5, 82.4))
	for _, s in { -1, 1 } do
		local template = Shapes.get("curtain")
		if template then
			local m = Mesh.place(template, CF(), folder)
			Alive.add(at, 220, function(t)
				local sway = math.sin(t * 0.7 + s) * 0.018 + math.sin(t * 1.9 + s * 2) * 0.008
				-- the curtain is modelled with its gathered edge at -X
				local base = CF(w.x + s * 21.5, w.y + 21, 82.4) * ANG(sway * 1.4, if s > 0 then math.pi else 0, sway)
				pose(m, base)
			end, inHall)
		end
	end
	-- the moon, the hills and a crooked tree
	local moon = plain(
		V3(46, 46, 46),
		CF(-88, 112, 330),
		RGB(255, 236, 196),
		{ Material = Enum.Material.Neon, Shape = Enum.PartType.Ball }
	)
	moon.Color = RGB(255, 233, 190)
	local ridges = {
		put("hills", CF(-60, 32, 260), 1.6, RGB(150, 130, 215), false),
		put("hills", CF(-30, 20, 190) * ANG(0, math.pi, 0), 1.2, RGB(100, 86, 160), false),
	}
	-- the painted hills run right through the houses behind the hall, so they only stand while you are in it
	task.spawn(function()
		while folder.Parent do
			local eye = workspace.CurrentCamera.CFrame.Position
			local away = eye.Z > 96 or math.abs(eye.X) > 150
			for _, ridge in ridges do
				ridge.LocalTransparencyModifier = if away then 1 else 0
			end
			task.wait(0.4)
		end
	end)
	put("tree", CF(-68, 14, 118), 0.9, nil, false)

	-- moonlight falling into the room
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	local anchor = plain(V3(1, 1, 1), CF(), CREAM, { Transparency = 1 })
	a0.Position = at + V3(0, 2, 3)
	a1.Position = V3(-34, -2, 12)
	a0.Parent = anchor
	a1.Parent = anchor
	for i = 1, 3 do
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Width0 = 30 - i * 6
		b.Width1 = 40 - i * 9
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = 1.2
		b.Color = ColorSequence.new(RGB(210, 196, 255), RGB(170, 150, 236))
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(0.5, 0.93),
			NumberSequenceKeypoint.new(1, 1),
		})
		b.Parent = anchor
	end
	local dust = plain(V3(40, 34, 50), CF(-34, 18, 40), CREAM, { Transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = 16
	e.Lifetime = NumberRange.new(6, 11)
	e.Speed = NumberRange.new(0.2, 0.7)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.34),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Color = ColorSequence.new(RGB(255, 240, 210))
	e.LightEmission = 1
	e.Transparency = NumberSequence.new(0.35)
	e.Parent = dust
	e:Emit(60)
end

-- The hall's own clock and train stay in the hall: in the rooms, ticking means the last half minute.
local function murmur(name: string, at: Vector3, reach: number)
	if Hall.contains(workspace.CurrentCamera.CFrame.Position) then
		Sound.near(name, at, reach)
	end
end

-- The clock really runs: during a hunt the long hand sweeps the time that is left.
local function clock()
	local base = CF(0, 0, 74)
	put("clockBody", base)
	put("clockFace", base * CF(0, 38, -6.7))
	local long, short, pend = put("handLong", base), put("handShort", base), put("pendulum", base)
	light(V3(0, 40, 56), RGB(255, 214, 140), 40, 1.5, false)
	light(V3(0, 18, 62), RGB(255, 190, 120), 20, 1.2, false)
	local rounds = ReplicatedStorage:FindFirstChild("RoundInfo")
	local shown, beat = 0, 0
	Alive.add(V3(0, 38, 66), 300, function(t, dt)
		local turn = 11 * 60 + 52 + (t / 6) % 8 -- eight minutes to midnight
		if rounds and rounds:GetAttribute("Phase") == "Hunt" then
			local left = rounds:GetAttribute("Clock")
			if type(left) == "number" then
				turn = 12 * 60 - left / 240 * 60
			end
		end
		shown += (turn - shown) * math.min(1, dt * 4)
		local face = base * CF(0, 38, -7.5) * ANG(0, 0, 0)
		if long then
			pose(long, face * ANG(0, 0, -shown / 60 * math.pi * 2) * CF(0, 0, -0.3))
		end
		if short then
			pose(short, face * ANG(0, 0, -shown / 720 * math.pi * 2))
		end
		if pend then
			pose(pend, base * CF(0, 27, -1) * ANG(0, 0, math.sin(t * math.pi) * 0.2))
			if math.floor(t + 0.5) ~= beat then
				beat = math.floor(t + 0.5)
				murmur(if beat % 2 == 0 then "clockTick" else "clockTock", V3(0, 30, 70), 95)
			end
		end
	end, inHall)
end

local function train()
	put("track", CF(0, 0, -4), 1, nil, false)
	local cars: { MeshPart } = {}
	local engine = put("engine", CF(), 1.25)
	if engine then
		table.insert(cars, engine)
	end
	for _, c in { MINT, BUTTER, LAV } do
		local w = put("wagon", CF(), 1.25, c)
		if w then
			table.insert(cars, w)
		end
	end
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Rate = 5
	puff.Lifetime = NumberRange.new(1.4, 2.2)
	puff.Speed = NumberRange.new(2, 3)
	puff.EmissionDirection = Enum.NormalId.Top
	puff.Size = NumberSequence.new(0.5, 2.2)
	puff.Transparency = NumberSequence.new(0.45, 1)
	puff.Color = ColorSequence.new(CREAM)
	if engine then
		local chimney = Instance.new("Attachment")
		chimney.Position = V3(0, 2.2, 2)
		chimney.Parent = engine
		puff.Parent = chimney
	end
	local chuff = 0
	Alive.add(V3(0, 2, -4), 200, function(t)
		if engine and math.floor(t * 2.9) ~= chuff then
			chuff = math.floor(t * 2.9)
			murmur(if chuff % 4 == 0 then "chuffHard" else "chuff", engine.Position, 62)
		end
		for i, car in cars do
			local a = t * 0.32 - (i - 1) * 0.285 - (if i > 1 then 0.02 else 0)
			local bob = math.abs(math.sin(t * 9 + i)) * 0.08
			pose(
				car,
				CF(0, 0.55 + bob, -4) * ANG(0, a, 0) * CF(23.5, 0, 0) * ANG(0, math.pi, math.sin(t * 5 + i) * 0.02),
				1.25
			)
		end
	end, inHall)
end

local function hanging()
	-- lanterns on long cords
	for i, at in { V3(-26, 40, -8), V3(27, 44, 6), V3(-52, 36, 46), V3(34, 40, 54), V3(4, 48, -44) } do
		local m = put("lamp", CF(at), 2, ({ CORAL, BUTTER, MINT, CORAL, LAV })[i], false)
		local bulb = put("bulb", CF(at), 1.8, RGB(255, 226, 160), false)
		if bulb then
			bulb.Material = Enum.Material.Neon
			bulb.Color = RGB(255, 205, 120)
		end
		local cord = plain(V3(0.25, 66 - at.Y, 0.25), CF(at.X, (66 + at.Y) / 2, at.Z), RGB(70, 50, 100))
		light(at - V3(0, 10, 0), RGB(255, 200, 128), 46, 0.95, i <= 2, 0.07)
		if m then
			m.Color = Color3.new(1, 1, 1)
			Alive.add(at, 200, function(t)
				local hook = CF(at.X, 66, at.Z)
					* ANG(math.sin(t * 0.6 + i) * 0.02, 0, math.sin(t * 0.8 + i * 2) * 0.025)
				local len = 66 - at.Y
				cord.CFrame = hook * CF(0, -len / 2, 0)
				pose(m, hook * CF(0, -len, 0), 2)
				if bulb then
					pose(bulb, hook * CF(0, -len - 7, 0), 1.8)
				end
			end, inHall)
		end
	end
	-- bunting from wall to wall
	local colors = { CORAL, BUTTER, MINT, LAV, ROSE, SKY }
	local flag = Shapes.get("flag")
	local function line(a: Vector3, b: Vector3, sag: number, n: number, seed: number)
		local points = {}
		for i = 0, 24 do
			local t = i / 24
			points[i + 1] = a:Lerp(b, t) - V3(0, math.sin(t * math.pi) * sag, 0)
		end
		local cord = Mesh.new()
		cord:tube(points, 0.13, 5, CREAM)
		local part = cord:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "Bunting" })
		if part then
			Mesh.place(part, CF(), folder).CastShadow = false
		end
		if not flag then
			return
		end
		local yaw = math.atan2(b.X - a.X, b.Z - a.Z) + math.pi / 2
		for i = 1, n do
			local t = (i - 0.5) / n
			local at = a:Lerp(b, t) - V3(0, math.sin(t * math.pi) * sag, 0)
			local m = Mesh.place(flag, CF(at), folder, 1.15)
			m.Color = colors[(i + seed) % #colors + 1]
			m.CastShadow = false
			local offset = CF(at) * ANG(0, yaw, 0)
			Alive.add(at, 90, function(time)
				pose(m, offset * ANG(math.sin(time * 1.6 + i * 0.7 + seed) * 0.14, 0, 0), 1.15)
			end, inHall)
			pose(m, offset, 1.15)
		end
	end
	line(V3(-75, 40, -6), V3(75, 44, 10), 12, 26, 0)
	line(V3(-75, 52, 40), V3(75, 50, 34), 9, 22, 3)
	-- folded paper stars
	local starShape = Shapes.get("paperStar")
	if starShape then
		local rng = Random.new(5)
		for i = 1, 14 do
			local at = V3(rng:NextNumber(-62, 62), rng:NextNumber(30, 52), rng:NextNumber(-20, 66))
			local s = rng:NextNumber(0.7, 1.3)
			local m = Mesh.place(starShape, CF(at), folder, s)
			m.Color = ({ BUTTER, CREAM, ROSE, LAV })[i % 4 + 1]
			m.CastShadow = false
			local cord = plain(V3(0.08, 66 - at.Y, 0.08), CF(at.X, (66 + at.Y) / 2, at.Z), RGB(170, 150, 210))
			cord.CastShadow = false
			Alive.add(at, 120, function(t)
				pose(m, CF(at) * ANG(0, t * 0.4 + i, 0), s)
			end, inHall)
		end
	end
end

local function ornaments()
	put("rug", CF(0, 0, -4), 1, nil, false)
	local runner = Mesh.new()
	runner:box(V3(13, 0.24, 48), 0.08, CF(0, 0.1, 40), RGB(206, 92, 96))
	runner:box(V3(11.6, 0.3, 48.1), 0.08, CF(0, 0.12, 40), BUTTER)
	runner:box(V3(10.8, 0.34, 48.2), 0.08, CF(0, 0.13, 40), RGB(226, 108, 104))
	for i = 0, 7 do
		runner:extrude(Props.star(4, 1.6, 0.8), 0.1, 0.03, CF(0, 0.33, 19 + i * 6) * ANG(rad(-90), 0, 0), CREAM)
	end
	local rp = runner:build({ smooth = 30, material = Enum.Material.SmoothPlastic, name = "Runner" })
	if rp then
		Mesh.place(rp, CF(), folder).CastShadow = false
	end
	put("stairs", CF(62, 0, 17))
	put("railing", CF(62, 0, 17))
	put("pedestal", CF(0, 0, 24))

	-- wainscot and crown all round, broken by nothing
	local strip, crown = Shapes.wainscot(38, 13), Shapes.crown(38, 2)
	if strip and crown then
		for i = 0, 3 do
			local o = -57 + i * 38
			for _, cf in
				{
					CF(-75, 0, 10 + o) * ANG(0, rad(90), 0),
					CF(75, 0, 10 + o) * ANG(0, rad(-90), 0),
					CF(o, 0, 85) * ANG(0, math.pi, 0),
					CF(o, 0, -65),
				}
			do
				Mesh.place(strip, cf, folder).CastShadow = false
				Mesh.place(crown, cf * CF(0, 66, 0), folder).CastShadow = false
			end
		end
	end

	-- portraits of famous hiding places
	local function portrait(kind: string, cf: CFrame, scale: number)
		put("frame", cf, scale, nil, false)
		local template = Props.get(kind)
		if template then
			local h = math.max(template.Size.X, template.Size.Y)
			local k = 6.6 / h * scale
			local m =
				Mesh.place(template, cf * CF(0, -template.Size.Y * k / 2, 0.3 * scale) * ANG(0, math.pi, 0), folder, k)
			local size = m.Size
			m.Size = V3(size.X, size.Y, math.min(size.Z, 0.9 * scale))
			m.CFrame = cf * CF(0, 0, 0.35 * scale) * ANG(0, math.pi, 0)
			m.CastShadow = false
		end
	end
	local left, right = ANG(0, rad(90), 0), ANG(0, rad(-90), 0)
	for i, row in
		{
			{ "Teapot", -30, 24, 1.3 },
			{ "Duck", -12, 27, 1 },
			{ "Globe", 5, 23, 1.5 },
			{ "Bust", 24, 28, 1.1 },
			{ "Gramophone", 41, 24, 1.3 },
		}
	do
		local tilt = ANG(0, 0, math.sin(i * 7) * 0.05)
		portrait(row[1] :: string, CF(-74.6, row[3] :: number, row[2] :: number) * left * tilt, row[4] :: number)
	end
	for i, row in { { "Kettle", -34, 24, 1.3 }, { "Teddy", -14, 27, 1.2 }, { "Vase", 6, 34, 1.2 } } do
		local tilt = ANG(0, 0, math.sin(i * 5) * 0.05)
		portrait(row[1] :: string, CF(74.6, row[3] :: number, row[2] :: number) * right * tilt, row[4] :: number)
	end
	-- candle sconces either side of the clock
	for i, at in { V3(-15, 27, 84.4), V3(15, 27, 84.4), V3(40, 60, 84.4) } do
		if i == 3 then
			break
		end
		put("sconce", CF(at) * ANG(0, math.pi, 0), 1.6, nil, false)
		local f = put("flame", CF(at), 1.6, RGB(255, 190, 90), false)
		if f then
			f.Material = Enum.Material.Neon
			Alive.add(at, 200, function(t)
				local k = 1 + math.noise(t * 6, i) * 0.3
				pose(f, CF(at + V3(0, 6.4, -4.8)) * ANG(math.noise(t * 4, i) * 0.3, 0, 0), 1.6 * k)
			end, inHall)
		end
		light(at + V3(0, 7, -7), RGB(255, 196, 120), 26, 1.5, false, 0.16)
	end
	-- things a child left on the floor, big in the foreground
	put("bookStack", CF(-19, 0, -31) * ANG(0, 0.5, 0), 0.62)
	put("reel", CF(20, 0, -29) * ANG(0, 0.3, 0), 0.72, RGB(246, 150, 140))
	put("reel", CF(26, 2.9, -26) * ANG(0, 0, rad(90)), 0.72, MINT)
	put("bookStack", CF(-54, 0, -46) * ANG(0, 1.4, 0), 1.3, RGB(240, 230, 255))
	put("bookStack", CF(50, 0, -48) * ANG(0, -0.4, 0), 1.5)
	put("bookStack", CF(24, 0, 68) * ANG(0, 0.8, 0), 1.1)
	for i, b in { { -14, -23, CORAL }, { 13, -25, BUTTER }, { 27, 24, MINT }, { -24, 34, LAV }, { -20, 50, ROSE } } do
		put("bigButton", CF(b[1] :: number, 0.25, b[2] :: number) * ANG(0, i, 0), 0.55, b[3] :: Color3, false)
	end
end

local function furniture()
	-- the rocking horse rocks
	local at = CF(-46, 0, 26) * ANG(0, rad(28), 0)
	local horse = put("horse", at)
	if horse then
		Alive.add(V3(-46, 8, 26), 220, function(t)
			local r = math.sin(t * 1.25) * 0.075
			pose(horse, at * CF(0, math.abs(r) * 2, r * 9) * ANG(r, 0, 0))
		end, inHall)
	end
	local trunk = Furniture.get("Trunk", V3(16, 9, 10))
	if trunk then
		local m = Mesh.place(trunk, CF(-62, 0, 60) * ANG(0, rad(168), 0), folder)
		Lamps.shadowPart(m, V3(-62, 0, 60))
	end
	Dress.on("PP_HallStall", function(inst, keep)
		local p = inst :: Part
		local page = tostring(p:GetAttribute("Page"))
		local template = Shapes.get("Stall_" .. page)
		if template then
			local floor = p.CFrame * CF(0, -p.Size.Y / 2, 0)
			local m = Mesh.place(template, floor, folder, 1.15)
			keep(m)
			keep(Lamps.shadowPart(m, floor.Position))
			light((floor * CF(0, 12, 9)).Position, RGB(255, 206, 140), 20, 0.7, false)
		end
	end)
	-- the glass cake dome where the Collector waits
	put("cakeStand", CF(0, 0, 46), 1)
	local dome = put("dome", CF(0, 0.4, 46), 1)
	if dome then
		dome.Material = Enum.Material.Glass
		dome.Transparency = 0.82
		dome.Reflectance = 0.06
		dome.CastShadow = false
	end
	Hall.dome = dome
end
Hall.dome = nil :: MeshPart?

-- Lifts the glass off the Collector when the hunt starts.
function Hall.openDome(open: boolean)
	local dome = Hall.dome
	if dome then
		local home = CF(0, 0.4 + (if open then 26 else 0), 46)
		local offset = dome:GetAttribute("Offset")
		local goal = if typeof(offset) == "Vector3" then home * CF(offset :: Vector3) else home
		TweenService
			:Create(dome, TweenInfo.new(1.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = goal })
			:Play()
	end
end

function Hall.start()
	folder.Parent = workspace
	walls()
	local jobs = { window, clock, ornaments, furniture, hanging, train }
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(function(): any
				job()
				return nil
			end)
			if not ok then
				warn("[Prop Panic] hall: " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	Hall.ready = true
end

function Hall.contains(p: Vector3): boolean
	return p.Z < 90 and math.abs(p.X) < 80
end

Hall.stalls = function(): { Instance }
	return CollectionService:GetTagged("PP_HallStall")
end
Hall.colors =
	{ BUTTER = BUTTER, CORAL = CORAL, MINT = MINT, LAV = LAV, CREAM = CREAM, ROSE = ROSE, SKY = SKY, PLUM = PLUM }

return Hall
