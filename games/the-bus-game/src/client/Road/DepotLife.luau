--!strict
--[[ DepotLife: light and movement in the hall. The moon and its light through the roof, lamps, the fire, the cat, breathing
covers, clocks, the rolling doors, a drop that falls into a puddle. Runs only while the depot stands in the workspace.
Attributes of the depot model:
  Z       set by Plain/Depot: studs behind the bus (negative: still ahead)
  Pose    set by Plain/Depot: where the hall stands on the winding road
  Doors   0 to 1 opens the front doors now, whatever the bus does. nil: they open by themselves when the bus rolls
  Go      the signal beside the gate: green or red. nil: as the front doors
  Lamps   0 to 1, how bright the hall is (default 1) ]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Kit = script.Parent.Kit
local Carve = require(Kit.Carve)
local Drops = require(script.Parent.Drops)
local Hall = require(script.Parent.DepotHall)
local Heaven = require(script.Parent.Heaven)
local Pools = require(script.Parent.Pools)
local Things = require(script.Parent.DepotThings)

local Surface = require(script.Parent.Parent.Kit.Surface)

local Life = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local F = Hall.FLOOR

Life.MOON = v3(-0.4, 0.6, 1).Unit -- where the moon stands, seen from the bus. Its light comes from there too

-- the light of the hall at night: blue from above, warm pools under the lamps
local LIGHT: { [string]: any } = {
	Brightness = 2.6,
	ColorShift_Top = c(96, 130, 255),
	Ambient = c(44, 40, 66),
	OutdoorAmbient = c(48, 58, 108),
	ExposureCompensation = 0.12,
	EnvironmentSpecularScale = 1,
}

-- the engine wants an hour and a latitude for a direction
local function clockFor(dir: Vector3): (number, number)
	local best, hour, lat = -2, 12, 0
	local was, wasLat = Lighting.ClockTime, Lighting.GeographicLatitude
	for h = 7, 17, 0.25 do
		for l = -80, 80, 4 do
			Lighting.ClockTime, Lighting.GeographicLatitude = h, l
			local d = Lighting:GetSunDirection():Dot(dir)
			if d > best then
				best, hour, lat = d, h, l
			end
		end
	end
	Lighting.ClockTime, Lighting.GeographicLatitude = was, wasLat
	return hour, lat
end

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

type Glow = { light: Light, power: number, seed: number, wild: number }

function Life.start(model: Model, doors: { [string]: { BasePart } }, moving: Things.Moving)
	local glows: { Glow } = {}
	local function light(class: string, at: CFrame, color: Color3, range: number, power: number, o: any?): any
		local p = Carve.part(model, Vector3.one * 0.2, at, Color3.new(1, 1, 1))
		p.Transparency = 1
		p.Name = "HallLight"
		local l = Instance.new(class :: any) :: any
		power, color = Surface.lamp(power, color)
		l.Color, l.Range, l.Brightness = color, range, power
		l.Shadows = false
		for k, v in o or {} do
			if k ~= "wild" then
				l[k] = v
			end
		end
		l.Parent = p
		table.insert(glows, { light = l, power = power, seed = #glows * 3.7, wild = o and o.wild or 0.03 })
		return l
	end
	local function beam(
		a: Vector3,
		b: Vector3,
		w0: number,
		w1: number,
		color: Color3,
		clear: number,
		picture: string
	): Beam
		local p = Carve.part(model, Vector3.one * 0.2, cf(a), Color3.new(1, 1, 1))
		p.Transparency = 1
		p.Name = "HallBeam"
		local one, two = Instance.new("Attachment"), Instance.new("Attachment")
		one.Parent = p
		two.Position = b - a
		two.Parent = p
		local e = Instance.new("Beam")
		e.Attachment0, e.Attachment1 = one, two
		e.FaceCamera = true
		e.Width0, e.Width1 = w0, w1
		e.Segments = 8
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Color = ColorSequence.new(color)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.12, clear),
			NumberSequenceKeypoint.new(0.4, clear),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.TextureMode = Enum.TextureMode.Stretch
		e.TextureLength = 1
		e.TextureSpeed = 0
		e.Parent = p
		task.spawn(function()
			local image = Drops.picture(picture)
			if image then
				(e :: any).TextureContent = image
			end
		end)
		return e
	end

	local WARM = c(255, 186, 108)
	for i, p in Things.LAMPS do
		light("SpotLight", cf(p - v3(0, 0.3, 0)) * ang(-math.pi / 2, 0, 0), WARM, 34, 2.6, {
			Angle = 128,
			Face = Enum.NormalId.Front,
			Shadows = i == 2,
		})
		beam(p - v3(0, 0.4, 0), p - v3(0, 14, 0), 4, 15, c(255, 190, 120), 0.9, "shaft")
	end
	-- the front of the bus is what you see first
	light("SpotLight", CFrame.lookAt(v3(12, 13, -45), v3(-0.5, 5.5, -24)), c(255, 206, 150), 44, 2, {
		Angle = 58,
		Face = Enum.NormalId.Front,
	})
	local S = Things.STOVE
	local fire = Carve.part(
		model,
		v3(1.7, 1.3, 0.1),
		S * ang(0, math.pi / 2 + 0.35, 0) * cf(0, 2.75, -2.36),
		c(196, 88, 30),
		Enum.Material.Neon
	)
	fire.Name = "Fire"
	light("PointLight", S * ang(0, math.pi / 2 + 0.35, 0) * cf(0, 3, -4.2), c(255, 128, 52), 26, 2.6, { wild = 0.28 })
	light("PointLight", cf(34.6, F + 7, 12.6), c(255, 176, 96), 15, 1)
	light("PointLight", cf(33, 6, 34), c(255, 196, 120), 26, 1.7)
	light("PointLight", cf(27, 6.4, -46.6), c(255, 184, 100), 22, 1.8)
	light("PointLight", Things.BOARD * cf(0, 3.4, -4.4), c(255, 200, 132), 20, 1.4)
	light("PointLight", Things.CLOCK * cf(0, 0, -3.4), c(255, 222, 170), 18, 1.1)
	light("PointLight", Things.CLOCK * cf(0, 0, 3.4), c(255, 222, 170), 18, 0.8)

	-- embers at the door of the stove, dust in the moonlight, steam from the kettle
	local hot = Instance.new("ParticleEmitter")
	hot.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	hot.Color = ColorSequence.new(c(255, 160, 70))
	hot.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) })
	hot.LightEmission = 1
	hot.LightInfluence = 0
	hot.Rate = 3
	hot.Lifetime = NumberRange.new(0.8, 1.6)
	hot.Speed = NumberRange.new(0.6, 1.4)
	hot.Acceleration = v3(0, 1.4, 0)
	hot.SpreadAngle = Vector2.new(30, 30)
	hot.EmissionDirection = Enum.NormalId.Front
	hot.Parent = fire
	local pot = Carve.part(model, Vector3.one * 0.2, S * cf(1.6, 6.2, -1.9), Color3.new(1, 1, 1))
	pot.Transparency = 1
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(c(255, 236, 214))
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1.6) })
	steam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.3, 0.82),
		NumberSequenceKeypoint.new(1, 1),
	})
	steam.Rate = 5
	steam.Lifetime = NumberRange.new(1.6, 2.4)
	steam.Speed = NumberRange.new(1, 1.6)
	steam.SpreadAngle = Vector2.new(12, 12)
	steam.RotSpeed = NumberRange.new(-20, 20)
	steam.Rotation = NumberRange.new(0, 360)
	steam.LightInfluence = 0.8
	steam.Parent = pot
	local air = Carve.part(model, v3(60, 20, 90), cf(4, 12, -6), Color3.new(1, 1, 1))
	air.Transparency = 1
	air.CastShadow = false
	local dust = Instance.new("ParticleEmitter")
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(c(190, 210, 255))
	dust.Size = NumberSequence.new(0.13)
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.5),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Rate = 34
	dust.Lifetime = NumberRange.new(7, 11)
	dust.Speed = NumberRange.new(0.1, 0.5)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.LightEmission = 0.6
	dust.LightInfluence = 0.6
	dust.Parent = air

	-- the moon itself, and its light in long soft bands
	local MOON = Life.MOON
	local moon, moonImage = Heaven.moon(model, 300)
	moon.CFrame = cf(MOON * 700)
	moon.Name = "HallMoon" -- "Moon" is the one of the landscape, which has to go while we are in here
	for i, q in { v3(-22, 0, -20), v3(-4, 0, -34), v3(13, 0, -6), v3(-10, 0, -50), v3(25, 0, -28) } do
		local foot = q + v3(0, F, 0)
		local far = 44 + i * 2
		beam(foot + MOON * far, foot - MOON * 2, 6 + i % 2 * 3, 9 + i % 3 * 2, c(120, 154, 255), 0.86, "shaft")
	end

	-- what the puddles show besides the hall: lamps, clocks, the moon, sleeping buses, and our own bus
	for _, p in model:GetChildren() do
		if
			p:IsA("BasePart")
			and table.find(
				{ "Shade", "Bulb", "Clock", "GableClock", "Face", "Cover", "Asleep", "Booth", "Fire" },
				p.Name
			)
		then
			local u = Pools.under(p, F)
			u:SetAttribute("Own", nil)
			u.Parent = model
		end
	end
	local low, lowImage = Heaven.moon(model, 300)
	low.CFrame = cf(v3(MOON.X, -MOON.Y, MOON.Z) * 700 + v3(0, 2 * F, 0))
	low.Name = "HallMoonUnder"
	local bus = Pools.bus(F)

	-- a leaky roof
	local drips = {}
	for i, q in { { 5.5, -36, 2.6 }, { 14.5, -39, 3.7 }, { 18, -7, 3.1 }, { -4, -49, 4.3 } } do
		local drop = Carve.part(model, v3(0.12, 0.5, 0.12), cf(q[1], -60, q[2]), c(190, 214, 255), Enum.Material.Neon)
		drop.Shape = Enum.PartType.Ball
		drop:SetAttribute("Own", true)
		local rings = Drops.rings(model, cf(q[1], F + 0.09, q[2]), v3(0.2, 0.05, 0.2), 0, 1.7)
		drips[i] = { part = drop, x = q[1], z = q[2], every = q[3], t = i * 0.8, rings = rings }
	end

	-- the signal beside the front gate, and small lamps round it
	local signal = {}
	for i, y in { 7.6, 5.6 } do
		local p = Carve.part(
			model,
			v3(0.3, 1.5, 1.5),
			cf(14.6, y, Hall.FRONT + 1.6) * ang(0, math.pi / 2, 0),
			c(60, 20, 24),
			Enum.Material.Neon
		)
		p.Shape = Enum.PartType.Cylinder
		signal[i] = p
	end
	local box = Carve.part(model, v3(2.4, 4.8, 0.8), cf(14.6, 6.6, Hall.FRONT + 1.1), c(40, 44, 62), "metal")
	box.Name = "Signal"
	local G = Hall.GATE
	for i = 0, 18 do
		local a = i / 18 * math.pi
		local at = v3(-math.cos(a) * (G.w / 2 + 1), G.h + F - 4 + math.sin(a) * 5, Hall.FRONT + 1.5)
		local p = Carve.part(model, Vector3.one * 0.62, cf(at), c(176, 132, 84), Enum.Material.Neon)
		p.Shape = Enum.PartType.Ball
		p.CastShadow = false
	end
	light("PointLight", cf(0, 13, Hall.FRONT + 5), WARM, 24, 1.3)

	-- the timetable: times and small lamps, no words
	local face = Carve.part(model, v3(18, 9, 0.1), Things.BOARD * cf(0, 0, -0.36), c(24, 24, 40))
	face.Transparency = 1
	face.Name = "Times"
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(1440, 720)
	gui.LightInfluence = 0.25
	gui.Parent = face
	local cells: { { label: TextLabel, goal: string, turn: number } } = {}
	local rng = Random.new(8)
	for row = 0, 5 do
		local mins = 23 * 60 + 5 + row * 17 + rng:NextInteger(0, 9)
		local text = string.format("%02d%02d", mins // 60 % 24, mins % 60)
		local function cell(x: number, char: string, color: Color3)
			local back = Instance.new("Frame")
			back.Position = UDim2.fromOffset(x, 26 + row * 114)
			back.Size = UDim2.fromOffset(76, 98)
			back.BackgroundColor3 = c(44, 44, 66)
			back.BorderSizePixel = 0
			back.Parent = gui
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium)
			label.TextSize = 84
			label.TextColor3 = color
			label.Text = char
			label.Parent = back
			local line = Instance.new("Frame")
			line.Size = UDim2.new(1, 0, 0, 4)
			line.Position = UDim2.fromScale(0, 0.5)
			line.BackgroundColor3 = c(24, 24, 40)
			line.BorderSizePixel = 0
			line.Parent = back
			table.insert(cells, { label = label, goal = char, turn = 0 })
		end
		local gold = if row == 0 then c(255, 206, 110) else c(238, 226, 200)
		for i = 1, 4 do
			cell(40 + (i - 1) * 84 + (if i > 2 then 26 else 0), string.sub(text, i, i), gold)
		end
		-- the place: a small bus runs along a line of dots, one dot for each stop still to come
		for i = 0, 8 do
			local dot = Instance.new("Frame")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromOffset(480 + i * 84, 75 + row * 114)
			dot.Size = UDim2.fromOffset(if i <= row + 2 then 34 else 14, if i <= row + 2 then 34 else 14)
			dot.BackgroundColor3 = if i <= row + 2
				then ({ c(226, 156, 58), c(206, 78, 62), c(72, 160, 156) })[(row + i) % 3 + 1]
				else c(70, 70, 100)
			dot.BorderSizePixel = 0
			dot.Parent = gui
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = dot
		end
		local lamp = Instance.new("Frame")
		lamp.Name = "Lamp" .. row
		lamp.AnchorPoint = Vector2.new(0.5, 0.5)
		lamp.Position = UDim2.fromOffset(1320, 75 + row * 114)
		lamp.Size = UDim2.fromOffset(46, 46)
		lamp.BackgroundColor3 = if row == 0 then c(120, 226, 130) else c(70, 70, 100)
		lamp.BorderSizePixel = 0
		lamp.Parent = gui
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = lamp
	end

	-- ------------------------------------------------------------ every frame
	local hour, lat = clockFor(MOON)
	local wrote: { [string]: any } = {}
	local base: { [string]: any } = {}
	local time = 0
	local front, back = 0, 0
	local headTurn, tailTurn = 0, 0
	local flapAt = 6
	local moonShown = -1
	local skyMoon: ImageLabel? = nil

	-- the hall has its own light. Whoever sets the light of a landscape meanwhile wins, we go on from there
	local function air_(k: number)
		if k <= 0 then
			for name, v in base do
				if (Lighting :: any)[name] == wrote[name] then
					(Lighting :: any)[name] = v
				end
			end
			table.clear(base)
			table.clear(wrote)
			return
		end
		LIGHT.ClockTime, LIGHT.GeographicLatitude = hour, lat
		for name, goal in LIGHT do
			local now = (Lighting :: any)[name]
			if base[name] == nil or now ~= wrote[name] then
				base[name] = now
			end
			local from = base[name]
			local v: any = if name == "ClockTime" or name == "GeographicLatitude"
				then (if k > 0.5 then goal else from)
				elseif typeof(goal) == "Color3" then (from :: Color3):Lerp(goal, k)
				else from + (goal - from) * k;
			(Lighting :: any)[name] = v
			wrote[name] = (Lighting :: any)[name]
		end
	end

	-- the wide ground of the landscape would hide what hangs under our floor. Nobody sees it from in here
	-- (the sheet of a landscape: World > Road > its folder of things that never leave). It may change while we stand here
	local sunk: { [BasePart]: CFrame } = {}
	local lookAgain = 0
	local function sink(on: boolean, dt: number)
		if not on then
			for p, at in sunk do
				p.CFrame = at
			end
			table.clear(sunk)
			lookAgain = 0
			return
		end
		lookAgain -= dt
		if lookAgain > 0 then
			return
		end
		lookAgain = 0.2
		local road = (model.Parent :: Instance):FindFirstChild("Road")
		for _, folder in if road then road:GetChildren() else {} do
			for _, d in if folder:IsA("Folder") then folder:GetChildren() else {} do
				if d:IsA("BasePart") and d.Size.X > 2000 and not sunk[d] then
					sunk[d] = d.CFrame
					d.CFrame -= v3(0, 90, 0)
				end
			end
		end
	end

	local function turn(rec: any, by: CFrame, at: CFrame)
		rec.part.CFrame = by * at * rec.off
	end
	local G_ROW = G.h / G.rows
	local function roll(side: string, open: number, by: CFrame)
		local z = if side == "front" then Hall.FRONT - 1.1 else Hall.BACK + 1.1
		for i, p in doors[side] do
			-- the slats climb and wait behind the wall over the gate
			local y = F + (i - 0.5) * G_ROW + open * (G.h + 1)
			p.CFrame = by * cf(0, math.min(y, G.h + F + 1.4), z)
		end
	end

	RunService.PreRender:Connect(function(dt: number)
		if not model:IsDescendantOf(workspace) then
			if next(base) then
				air_(0)
				if skyMoon then
					skyMoon.ImageTransparency = 0
				end
				moonShown = -1
				bus.Parent = nil
				sink(false, 0)
			end
			return
		end
		dt = math.min(dt, 0.1)
		time += dt
		local z: number = model:GetAttribute("Z") :: number? or 0
		local by: CFrame = model:GetAttribute("Pose") :: CFrame? or cf(0, 0, z)
		local lamps: number = model:GetAttribute("Lamps") :: number? or 1

		-- inside or out: the light, and which moon
		local inside = smooth(-74, -30, z) * (1 - smooth(34, 70, z))
		air_(inside)
		sink(z > -14 and z < 40, dt)
		if math.abs(inside - moonShown) > 0.01 then
			moonShown = inside
			moonImage.ImageTransparency = 1 - inside
			lowImage.ImageTransparency = 1 - inside
			bus.Parent = if inside > 0.02 then workspace else nil
			if not skyMoon or not skyMoon:IsDescendantOf(workspace) then
				skyMoon = nil
				for _, d in workspace:GetDescendants() do
					if d.Name == "Moon" and d ~= moon and d:IsA("BasePart") then
						skyMoon = d:FindFirstChildWhichIsA("ImageLabel", true)
					end
				end
			end
			if skyMoon then
				skyMoon.ImageTransparency = inside
			end
		end

		-- doors: open when the bus rolls, or when somebody says so
		local want: number? = model:GetAttribute("Doors") :: number?
		local goal = want or (if z > 0.05 then 1 else 0)
		front += math.clamp(goal - front, -dt * 0.8, dt * 1.1)
		local behind = if z < -26 then 1 else 0
		back += math.clamp(behind - back, -dt * 0.7, dt * 2)
		roll("front", front * front * (3 - 2 * front), by)
		roll("back", if z < -60 then 1 else back * back * (3 - 2 * back), by)
		local go = model:GetAttribute("Go")
		if go == nil then
			go = front > 0.5
		end
		signal[1].Color = if go then c(46, 24, 26) else c(196, 52, 44)
		signal[2].Color = if go then c(70, 176, 96) else c(24, 44, 34)

		for _, g in glows do
			local n = math.noise(time * (if g.wild > 0.1 then 5 else 1.3), g.seed) * 2
			g.light.Brightness = g.power * (1 + n * g.wild) * lamps
		end
		fire.Color = c(196, 88, 30):Lerp(c(240, 150, 60), math.clamp(0.4 + math.noise(time * 5, 9), 0, 1))

		-- hands: a little before midnight, and it goes on
		local minutes = 23 * 60 + 40 + time / 6
		for _, h in moving.hands do
			local a = if h.long then minutes / 60 % 1 else minutes / 720 % 1
			turn(h, by, h.at * ang(0, 0, -a * 2 * math.pi))
		end
		-- the covers breathe
		for _, q in moving.covers do
			local s = math.sin(time * 1.15 + q.seed)
			local k = 1 + s * 0.014
			q.part.Size = v3(q.size.X * (1 + s * 0.006), q.size.Y * k, q.size.Z)
			turn(q, by, q.at * cf(0, q.size.Y * (k - 1) / 2, 0))
		end
		-- the cat: breath, a tail that taps, and a head that comes up when you stand near
		local cat, head, tail = moving.cat, moving.head, moving.tail
		if cat and head and tail then
			local breath = math.sin(time * 1.9)
			turn(cat, by, cat.at * cf(0, breath * 0.012, 0))
			local me = Players.LocalPlayer.Character
			local root = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
			local want_, up = 0, 0
			if root then
				local to = (by * cat.at):PointToObjectSpace(root.Position)
				if to.Magnitude < 13 then
					want_ = math.clamp(math.atan2(-to.X, -to.Z), -1.1, 1.1)
					up = 1
				end
			end
			headTurn += (want_ - headTurn) * math.min(1, dt * 2.4)
			tailTurn += (up - tailTurn) * math.min(1, dt * 2)
			turn(
				head,
				by,
				head.at * cf(0, breath * 0.03 + tailTurn * 0.22, 0) * ang(tailTurn * 0.12, headTurn, -0.12 * tailTurn)
			)
			local tap = math.max(0, math.sin(time * 0.9)) ^ 6
			turn(tail, by, tail.at * ang(0, math.sin(time * 0.6) * 0.12 + tap * math.sin(time * 9) * 0.16, 0))
		end
		-- drops
		for _, d in drips do
			d.t += dt
			local fall = 0.95
			if d.t > d.every then
				d.t = 0
				d.rings:Emit(2)
			end
			local left = d.every - d.t
			local y = if left < fall then F + 34 * (1 - (1 - left / fall) ^ 2) else -60
			d.part.CFrame = by * cf(d.x, y, d.z)
		end
		-- the timetable turns a few of its cards
		flapAt -= dt
		if flapAt <= 0 then
			flapAt = 4 + math.random() * 7
			local row = math.random(0, 5)
			for i = 1, 4 do
				cells[row * 4 + i].turn = 3 + i * 3
			end
		end
		for _, q in cells do
			if q.turn > 0 then
				q.turn -= dt * 16
				q.label.Text = if q.turn > 0 then tostring(math.random(0, 9)) else q.goal
			end
		end
	end)
end

return Life
