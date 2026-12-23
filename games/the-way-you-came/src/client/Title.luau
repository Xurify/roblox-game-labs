--!strict
-- The house from outside, at night: a handmade model with one lit window for every floor you have climbed.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Mesh = require(script.Parent.Kit.Mesh)
local Make = require(script.Parent.House.Make)
local Sound = require(script.Parent.Sound)
local Settings = require(script.Parent.Settings)

local Title = {}
local part = Make.part
local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local Mat = Enum.Material

-- turned so that the moon lights the front from the left
local AT = cf(-3000, 0, -3000)
do
	Lighting.ClockTime = 9.2
	local sun = Lighting:GetSunDirection()
	AT *= CFrame.Angles(0, math.atan2(sun.X, sun.Z) - math.atan2(0.72, -0.7), 0)
end
local WIDE, DEEP, STOREY = 34, 20, 9
local ACROSS = 5
local LIT = { rgb(255, 196, 112), rgb(255, 178, 92), rgb(255, 210, 140), rgb(250, 166, 88) }
local BLIND = rgb(24, 34, 66)

local world: Folder? = nil
local panes: { { pane: BasePart, curtain: BasePart?, light: PointLight? } } = {}
local storeys = 0
local conn: RBXScriptConnection? = nil
local ui: Frame? = nil
local inputs: { RBXScriptConnection } = {}

local function window(into: Instance, at: CFrame, w: number, h: number, trim: Color3): BasePart
	local pane = part(into, v3(w, h, 0.2), at * cf(0, 0, 0.1), BLIND, Mat.SmoothPlastic)
	pane.CastShadow = false
	part(into, v3(w + 1.1, 0.4, 0.7), at * cf(0, h / 2 + 0.3, -0.2), trim, Mat.Wood)
	part(into, v3(w + 1.4, 0.3, 1), at * cf(0, -h / 2 - 0.1, -0.35), trim, Mat.Wood)
	for s = -1, 1, 2 do
		part(into, v3(0.42, h + 0.4, 0.5), at * cf(s * (w / 2 + 0.15), 0, -0.12), trim, Mat.Wood)
	end
	part(into, v3(0.16, h, 0.24), at * cf(0, 0, -0.02), trim, Mat.Wood)
	part(into, v3(w, 0.16, 0.24), at * cf(0, h * 0.12, -0.02), trim, Mat.Wood)
	return pane
end

local function light(i: number, on: boolean)
	local w = panes[i]
	if not w then
		return
	end
	w.pane.Color = if on then LIT[i * 7 % #LIT + 1] else BLIND
	w.pane.Material = if on then Mat.Neon else Mat.SmoothPlastic
	if w.curtain then
		w.curtain.Transparency = if on then 0 else 1
	end
	if on and not w.light and i % 2 == 1 then
		local l = Instance.new("PointLight")
		l.Color = rgb(255, 180, 100)
		l.Range = 13
		l.Brightness = 0.8
		local spot = part(w.pane.Parent :: Instance, v3(0.1, 0.1, 0.1), w.pane.CFrame * cf(0, 0, -2.4), LIT[1])
		spot.Transparency = 1
		l.Parent = spot
		w.light = l
	elseif w.light then
		(w.light :: PointLight).Enabled = on
	end
end

-- Somebody walks past a lit window. A few seconds later somebody walks past it again.
local function pass(i: number)
	local w = panes[i]
	if not w or not w.pane.Parent then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	local who = Instance.new("Frame")
	who.BackgroundTransparency = 1
	who.AnchorPoint = Vector2.new(0.5, 1)
	who.Size = UDim2.fromScale(0.5, 0.82)
	who.Parent = gui
	for _, p in { { 0.5, 0.13, 0.42, 0.24 }, { 0.5, 0.66, 0.84, 0.8 } } do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(p[1], p[2])
		f.Size = UDim2.fromScale(p[3], p[4])
		f.BackgroundColor3 = rgb(40, 20, 14)
		f.BackgroundTransparency = 0.15
		f.BorderSizePixel = 0
		f.Parent = who
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
	end
	gui.Adornee = w.pane
	gui.Parent = w.pane
	for _ = 1, 2 do
		who.Position = UDim2.fromScale(-0.4, 1)
		TweenService:Create(who, TweenInfo.new(3, Enum.EasingStyle.Linear), { Position = UDim2.fromScale(1.4, 1) })
			:Play()
		task.wait(7)
	end
	gui:Destroy()
end

local function carved(b: Mesh.Builder, at: CFrame, into: Instance, mat: Enum.Material, low: number?)
	task.spawn(function()
		b:shade({ low = low or 0.6, high = 1.05, grain = 0.05 })
		local t = b:build({ smooth = 40, material = mat, name = "Set" })
		if t then
			Mesh.place(t, at, into)
		end
	end)
end

local function build(climbed: number)
	local want = math.clamp(math.ceil((climbed + 3) / ACROSS) + 1, 3, 11)
	if world and storeys == want then
		return
	end
	if world then
		world:Destroy()
	end
	storeys = want
	panes = {}
	local into = Instance.new("Folder")
	into.Name = "Outside"
	into.Parent = workspace
	world = into
	local wood, trim, roof = rgb(74, 88, 118), rgb(196, 200, 206), rgb(44, 40, 62)
	local tall = storeys * STOREY
	part(into, v3(WIDE, tall, DEEP), AT * cf(0, tall / 2, 0), wood, Mat.Wood)
	-- clapboards: laid by hand, not quite level
	local n = math.floor(tall / 1.5)
	for i = 0, n - 1 do
		local tilt = ((i * 37) % 7 - 3) * 0.0006
		part(
			into,
			v3(WIDE + 0.3, 1.52, 0.3),
			AT * cf(0, (i + 0.5) * 1.5, -DEEP / 2 - 0.08) * CFrame.Angles(0.14, 0, tilt),
			wood:Lerp(rgb(100, 116, 150), ((i * 53) % 9) / 14),
			Mat.Wood
		)
	end
	for s = -1, 1, 2 do
		part(into, v3(1.1, tall, 1.1), AT * cf(s * WIDE / 2, tall / 2, -DEEP / 2), trim, Mat.Wood)
	end
	for f = 0, storeys - 1 do
		if f > 0 then
			part(into, v3(WIDE + 1.6, 0.5, 1.1), AT * cf(0, f * STOREY, -DEEP / 2 - 0.3), trim, Mat.Wood)
		end
		for i = 1, ACROSS do
			local x = (i - (ACROSS + 1) / 2) * 6.3
			if not (f == 0 and i == 3) then
				local at = AT * cf(x, f * STOREY + 4.9, -DEEP / 2 - 0.42)
				local pane = window(into, at, 2.9, 5, trim)
				local curtain = part(into, v3(2.7, 1.1, 0.06), at * cf(0, 1.8, -0.02), rgb(226, 120, 66), Mat.Neon)
				curtain.CastShadow = false
				curtain.Transparency = 1
				table.insert(panes, { pane = pane, curtain = curtain, light = nil })
			end
		end
		Make.pace()
	end
	-- the roof
	local gable = Mesh.new()
	gable:extrude(
		{ v2(-WIDE / 2 - 2, 0), v2(WIDE / 2 + 2, 0), v2(0, 17) },
		DEEP + 3,
		0.1,
		cf(0, 0, 0),
		Color3.new(1, 1, 1)
	)
	for i = 1, 11 do
		for s = -1, 1, 2 do
			-- courses of shingles
			local k = (i - 0.5) / 11
			local x, y = s * (WIDE / 2 + 2) * (1 - k), 17 * k
			local a = math.atan2(17, WIDE / 2 + 2)
			gable:box(
				v3(2.6, 0.24, DEEP + 3.6),
				0.04,
				cf(x, y + 0.24, 0) * CFrame.Angles(0, 0, -s * a - s * 0.06),
				Color3.new(1, 1, 1)
			)
		end
	end
	carved(gable, AT * cf(0, tall, 0), into, Mat.Wood, 0.8)
	local face = part(into, v3(1, 1, 1), AT * cf(0, tall, 0), roof)
	face.Transparency = 1
	part(into, v3(WIDE + 5, 0.9, DEEP + 4), AT * cf(0, tall + 0.1, 0), trim, Mat.Wood)
	local eye = part(
		into,
		v3(0.4, 5, 5),
		AT * cf(0, tall + 7, -DEEP / 2 - 1.9) * CFrame.Angles(0, math.pi / 2, 0),
		trim,
		Mat.Wood
	)
	eye.Shape = Enum.PartType.Cylinder
	local round = part(
		into,
		v3(0.4, 3.8, 3.8),
		AT * cf(0, tall + 7, -DEEP / 2 - 2.02) * CFrame.Angles(0, math.pi / 2, 0),
		BLIND,
		Mat.SmoothPlastic
	)
	round.Shape = Enum.PartType.Cylinder
	for _, x in { -9, 11 } do
		part(into, v3(3, 13, 3), AT * cf(x, tall + 11, 3), rgb(112, 66, 60), Mat.Brick)
		part(into, v3(3.8, 0.7, 3.8), AT * cf(x, tall + 17.6, 3), trim, Mat.Wood)
	end
	-- porch and door
	local d = AT * cf(0, 0, -DEEP / 2)
	for i = 0, 2 do
		part(into, v3(9 - i, 0.6, 5.4 - i * 1.3), d * cf(0, 0.3 + i * 0.6, -3), trim:Lerp(wood, 0.4), Mat.Wood)
	end
	part(into, v3(4, 7, 0.4), d * cf(0, 5, -0.5), rgb(140, 44, 40), Mat.Wood)
	for _, p in { { -0.95, 6.4 }, { 0.95, 6.4 }, { -0.95, 3.4 }, { 0.95, 3.4 } } do
		part(into, v3(1.4, 2.3, 0.12), d * cf(p[1], p[2], -0.74), rgb(110, 32, 32), Mat.Wood)
	end
	part(into, v3(0.4, 0.4, 0.4), d * cf(1.5, 4.8, -0.9), rgb(210, 164, 84), Mat.Metal).Shape = Enum.PartType.Ball
	for s = -1, 1, 2 do
		part(into, v3(0.7, 8, 0.7), d * cf(s * 3.8, 5.2, -4.6), trim, Mat.Wood)
		part(into, v3(0.6, 7.6, 0.6), d * cf(s * 2.4, 5.2, -0.6), trim, Mat.Wood)
	end
	part(into, v3(9.6, 0.6, 6), d * cf(0, 9.4, -2.6), trim, Mat.Wood)
	part(into, v3(5.2, 0.6, 0.7), d * cf(0, 8.9, -0.6), trim, Mat.Wood)
	local lantern = part(into, v3(0.8, 1.1, 0.8), d * cf(0, 8.2, -3.4), rgb(255, 196, 110), Mat.Neon)
	lantern.CastShadow = false
	local ll = Instance.new("PointLight")
	ll.Color = rgb(255, 184, 104)
	ll.Range = 30
	ll.Brightness = 2.4
	ll.Shadows = true
	ll.Parent = lantern
	-- felt hill, a path of buttons
	local hill = part(into, v3(700, 90, 700), AT * cf(0, -45, 0), rgb(52, 74, 82), Mat.Grass)
	hill.CastShadow = false
	for i = 0, 15 do
		local z = -DEEP / 2 - 7 - i * 3.4
		local x = math.sin(i * 0.42) * 3.4 + i * 0.5
		for s = -1, 1 do
			local r = 1.5 + ((i * 3 + s) % 3) * 0.24
			local stone = part(
				into,
				v3(0.24, r, r),
				AT * cf(x + s * 1.7, 0.06, z + (s % 2) * 0.9) * CFrame.Angles(0, 0, math.pi / 2),
				rgb(150, 158, 178):Lerp(rgb(104, 112, 140), ((i * 5 + s) % 4) / 4),
				Mat.SmoothPlastic
			)
			stone.Shape = Enum.PartType.Cylinder
		end
	end
	-- fence of clothes pegs
	for i = -26, 26 do
		if math.abs(i - 4) > 2 then
			local x = i * 2.1
			local z = -DEEP / 2 - 42 + math.abs(i) * 0.24
			local lean = ((i * 31) % 9 - 4) * 0.02
			part(into, v3(0.7, 5, 0.4), AT * cf(x, 2.4, z) * CFrame.Angles(lean, 0, lean), rgb(150, 156, 172), Mat.Wood)
			part(into, v3(2.2, 0.3, 0.3), AT * cf(x, 3.4, z + 0.3), rgb(126, 132, 150), Mat.Wood)
		end
	end
	-- paper trees
	local pine = Mesh.new()
	pine:lathe({ v2(0.5, 0), v2(0.4, 3) }, 8, nil, rgb(84, 62, 54))
	for i = 0, 5 do
		local r = 5.4 - i * 0.86
		local ring, tip = {}, {}
		for k = 0, 23 do
			local a = k / 24 * 2 * math.pi
			local q = r * (if k % 2 == 0 then 1 else 0.82)
			table.insert(ring, v3(math.cos(a) * q, 2.4 + i * 2.7, -math.sin(a) * q))
			table.insert(tip, v3(math.cos(a) * r * 0.24, 6.2 + i * 2.7, -math.sin(a) * r * 0.24))
		end
		pine:loft({ ring, tip }, rgb(66, 104, 100), true, true)
	end
	task.spawn(function()
		pine:shade({ low = 0.5, high = 1.05, grain = 0.06 })
		local t = pine:build({ smooth = 20, material = Mat.Fabric, name = "Pine" })
		if not t then
			return
		end
		for i = 1, 34 do
			local s = if i % 2 == 0 then 1 else -1
			local x = s * (26 + (i * 17) % 90)
			local z = -26 + (i * 41) % 110
			if z < 0 then
				x += s * 12
			end
			Mesh.place(t, AT * cf(x, -0.3, z) * CFrame.Angles(0, i * 1.7, 0), into, 1.1 + ((i * 13) % 10) * 0.12)
		end
	end)
	-- the moon is a disc of paper on a thread
	local moon = part(
		into,
		v3(0.6, 19, 19),
		AT * cf(62, tall * 0.5 + 50, 96) * CFrame.Angles(0, math.pi / 2, 0),
		rgb(150, 164, 200),
		Mat.Neon
	)
	moon.Shape = Enum.PartType.Cylinder
	moon.CastShadow = false
	part(into, v3(0.12, 200, 0.12), AT * cf(62, tall * 0.5 + 159, 96), rgb(140, 154, 190), Mat.Fabric)
end

local function starts(i: InputObject): boolean
	local k = i.KeyCode
	if i.UserInputType == Enum.UserInputType.Keyboard then
		return k ~= Enum.KeyCode.Escape and k ~= Enum.KeyCode.F2 and k ~= Enum.KeyCode.LeftAlt
	end
	return k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonR2
end

-- somebody who presses while the very first title is still loading means it too
local eager = false
local early: RBXScriptConnection? = UserInputService.InputBegan:Connect(function(i, taken)
	if not taken and (starts(i) or i.UserInputType == Enum.UserInputType.Touch) then
		eager = true
	end
end)

local function words(climbed: number, begin: () -> ())
	local f = Instance.new("Frame")
	f.Name = "Title"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.Parent = Hud.menu
	ui = f
	local small = workspace.CurrentCamera.ViewportSize.Y < 520
	local name = Hud.text(f, if small then 40 else 64, Hud.serif)
	name.Name = "Name"
	name.Text = "The Way\nYou Came"
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextYAlignment = Enum.TextYAlignment.Top
	name.Position = UDim2.fromScale(0.07, if small then 0.2 else 0.16)
	name.Size = UDim2.new(0.5, 0, 0, if small then 100 else 160)
	local go = Hud.text(f, if small then 19 else 23, Hud.italic)
	go.Name = "Go"
	go.TextXAlignment = Enum.TextXAlignment.Left
	go.Position = UDim2.new(0.07, 3, if small then 0.54 else 0.4, 0)
	go.Size = UDim2.new(0.5, 0, 0, 34)
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	go.Text = if touch then "Tap to go in" else "Press any key to go in"
	TweenService:Create(
		go,
		TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ TextTransparency = 0.6 }
	):Play()
	if climbed > 0 then
		local c = Hud.text(f, if small then 15 else 17, Hud.serif)
		c.Name = "Climbed"
		c.TextTransparency = 0.2
		c.TextXAlignment = Enum.TextXAlignment.Left
		c.Position = UDim2.new(0.07, 3, if small then 0.65 else 0.46, 0)
		c.Size = UDim2.new(0.5, 0, 0, 28)
		c.Text = if climbed == 1 then "One floor climbed" else climbed .. " floors climbed"
	end
	Settings.row(f, touch)
	local started = false
	local opened = os.clock()
	local function start()
		if started then
			return
		end
		local left = 0.6 - (os.clock() - opened)
		if left > 0 then -- the press that left the house may not start the next one, but one on the way in counts
			eager = eager or early ~= nil
			return
		end
		started = true
		begin()
		-- if nobody answers, the next press asks again
		task.delay(5, function()
			started = false
		end)
	end
	-- anywhere that is not a setting
	local whole = Instance.new("TextButton")
	whole.Name = "Whole"
	whole.Size = UDim2.fromScale(1, 1)
	whole.BackgroundTransparency = 1
	whole.Text = ""
	whole.AutoButtonColor = false
	whole.ZIndex = 0
	whole.Selectable = false
	whole.Modal = true
	whole.Parent = f
	table.insert(inputs, whole.Activated:Connect(start))
	table.insert(
		inputs,
		UserInputService.InputBegan:Connect(function(i, taken)
			if taken or GuiService.MenuIsOpen then
				return
			end
			if starts(i) then
				start()
			end
		end)
	)
	if early then
		task.delay(1.4, function()
			if early then
				early:Disconnect()
				early = nil
			end
			if eager and f.Parent then
				start()
			end
			eager = false
		end)
	end
end

-- newest: a window has just been earned; it lights up while you look
function Title.open(climbed: number, begin: () -> (), newest: boolean)
	Title.close()
	build(climbed)
	for i = 1, #panes do
		light(i, i <= climbed - (if newest then 1 else 0))
	end
	if newest and panes[climbed] then
		task.delay(2.4, function()
			if ui then
				light(climbed, true)
				Sound.play("switch", 0.7)
				task.wait(0.12)
				light(climbed, false)
				task.wait(0.16)
				light(climbed, true)
			end
		end)
	end
	words(climbed, begin)
	local mine = ui
	task.spawn(function()
		task.wait(7)
		while ui == mine and climbed > 0 do
			pass(math.random(1, math.min(climbed, #panes)))
			task.wait(math.random(9, 20))
		end
	end)
	UserInputService.MouseIconEnabled = true
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	local tall = storeys * STOREY
	local far = 74 + tall * 0.5
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local inn = 1 - math.exp(-t / 14)
		local small = cam.ViewportSize.X < cam.ViewportSize.Y * 1.2
		local eye = AT
			* v3(
				-13 + math.sin(t * 0.07) * 3,
				5.5 + math.sin(t * 0.11) * 0.7,
				-(far * (if small then 1.5 else 1) + 16) + inn * 16
			)
		local side = if small then 0 else tall * 0.16 + 13
		cam.CFrame = CFrame.lookAt(eye, AT * v3(side, tall * 0.44 + 6, 0))
		cam.FieldOfView = 46
	end)
end

function Title.close()
	for _, c in inputs do
		c:Disconnect()
	end
	table.clear(inputs)
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if ui then
		ui:Destroy()
		ui = nil
	end
end

-- The set is thrown away while you are inside.
function Title.pack()
	if world then
		world:Destroy()
		world = nil
	end
end

return Title
