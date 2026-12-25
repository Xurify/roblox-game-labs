--!strict
--[[ Evening: what you see first. A finished picture of the evening road, drawn from our own models with the camera of
Sim/Shots.OUTSIDE (scripts/start/evening.html), and on it the name of the game with two buttons that work at once.
It lies in ReplicatedFirst and needs nothing from the rest of the game. When the real road is whole it takes the place of the
picture; the bus stands in both at the same spot.
  Evening.open()              at once. Without the picture (no Image API, no memory) the plain evening sky stays
  Evening.pressed             "drive" or "others", when somebody was faster than the rest of the game
  Evening.words(false)        the real title has taken over
  Evening.closer()            Drive was pressed and the bus is not ready: the picture comes slowly nearer to its door
  Evening.away(seconds)       the picture fades. Evening.on() is false from the moment it is gone
  Evening.has                 the picture is there, not only the sky ]]
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Photo = require(script.Parent:WaitForChild("Photo", 10) :: ModuleScript) :: any
local TitleIcons = require(script.Parent:WaitForChild("TitleIcons", 10) :: ModuleScript) :: any
local TitlePlan = require(script.Parent:WaitForChild("TitlePlan", 10) :: ModuleScript) :: any

local Evening = {}
Evening.pressed = nil :: string?
Evening.onPress = nil :: ((string) -> ())?
Evening.has = false
Evening.began = os.clock()

local hex = Color3.fromHex
-- where the door of the bus is in the picture
local DOOR = Vector2.new(0.6, 0.62)
local W, H = 1280, 720

local gui: ScreenGui? = nil
local front: ScreenGui? = nil
local page: Frame? = nil
local halves: { ImageLabel } = {}
local leaves: { { f: Frame, x: number, y: number, v: number, seed: number } } = {}
local seen, leaving, near, closing = 0, -1, 0, false
local fade = 1

local function calm(): boolean
	return GuiService.ReducedMotionEnabled
end
local function screen(name: string, order: number, edge: boolean): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.DisplayOrder = order
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	if edge then
		g.ScreenInsets = Enum.ScreenInsets.None
	else
		g.IgnoreGuiInset = true
		g.ClipToDeviceSafeArea = false
	end
	return g
end
local function sheet(parent: Instance, name: string, z: number, colour: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = colour
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = z
	f.Parent = parent
	return f
end

-- the packed halves to pictures. The engine keeps them; the editable copies are given back
local function picture(name: string): Content?
	local v = script.Parent:WaitForChild(name, 10)
	if not v or not v:IsA("StringValue") then
		return nil
	end
	local since = os.clock()
	local raw = EncodingService:DecompressBuffer(
		EncodingService:Base64Decode(buffer.fromstring(v.Value)),
		Enum.CompressionAlgorithm.Zstd
	)
	local rgba, w, h = Photo.open(raw, function()
		-- the sky behind it keeps moving
		if os.clock() - since > 0.012 then
			task.wait()
			since = os.clock()
		end
	end)
	local img: EditableImage? = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
	if not img then
		return nil
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), rgba)
	local _, content = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
	img:Destroy()
	return if typeof(content) == "Content" and content.SourceType ~= Enum.ContentSourceType.None then content else nil
end

-- ---------------------------------------------------------------- the name and the two buttons
local FONT = Font.new("rbxasset://fonts/families/DenkOne.json")
local INK, CREAM, SUN, CORAL = hex("2A2145"), hex("FFF6E2"), hex("FFD98A"), hex("D34A38")
local function letters(parent: Instance, text: string, k: number, x: number, y: number, colour: Color3)
	local all = Instance.new("Frame")
	all.Name = "Name"
	all.BackgroundTransparency = 1
	all.AnchorPoint = Vector2.new(0.5, 0.5)
	all.Position = UDim2.fromOffset(x + 450 * k, y)
	all.Size = UDim2.fromOffset(900, 120)
	all.ZIndex = 3
	local size = Instance.new("UIScale")
	size.Scale = k
	size.Parent = all
	for i = 1, 2 do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(0, if i == 1 then 5 else 0)
		l.Size = UDim2.fromOffset(900, 120)
		l.FontFace = FONT
		l.TextSize = 100
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = if i == 1 then INK else colour
		l.Text = text
		l.ZIndex = 3 + i
		if i == 1 then
			local s = Instance.new("UIStroke")
			s.Color, s.Thickness = INK, 6 * k
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = l
		end
		l.Parent = all
	end
	all.Parent = parent
end
local function button(
	parent: Instance,
	name: string,
	icon: string,
	text: string,
	at: { number },
	colour: Color3,
	act: () -> ()
)
	local b = Instance.new("TextButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(at[1], at[2])
	b.Size = UDim2.fromOffset(at[3], at[4])
	b.ZIndex = 12
	local letter = TitleIcons.word(at[3], at[4], #text)
	for i, q in
		{ { letter * 0.13, INK, 0.62 }, { letter * 0.08, colour:Lerp(INK, 0.42), 0 }, { 0, colour, 0 } } :: { { any } }
	do
		local f = sheet(b, "Sheet", i, q[2])
		f.Position = UDim2.fromOffset(0, q[1])
		f.BackgroundTransparency = q[3]
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.26, 0)
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(TitleIcons.LEFT, 0)
	l.Size = UDim2.new(1, -TitleIcons.LEFT, 1, 0)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.FontFace = FONT
	l.TextSize = letter
	l.TextColor3 = CREAM
	l.Text = text
	l.ZIndex = 4
	l.Parent = b
	TitleIcons.put(b, icon, TitleIcons.tall(at[4]), colour)
	b.Activated:Connect(function()
		act()
	end)
	b.Parent = parent
end

local function clear()
	local g = front
	if g then
		front = nil
		g:Destroy()
	end
end
local function press(what: string)
	if Evening.pressed then
		return
	end
	Evening.pressed = what
	clear()
	local fn = Evening.onPress
	if fn then
		fn(what)
	end
end
local function words()
	local g = screen("EveningWords", 3, false)
	local shade = sheet(g, "Shade", 1, hex("231C3A"))
	shade.Position = UDim2.fromOffset(-160, 0)
	shade.Size = UDim2.new(0.62, 160, 1, 0)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(0.55, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = shade
	local cam = workspace.CurrentCamera
	local view = if cam then cam.ViewportSize else Vector2.new(1600, 900)
	local plan = TitlePlan.of(view.X, view.Y)
	local f = Instance.new("Frame")
	f.Name = "Title"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(plan.w, plan.h)
	f.Position = UDim2.new(0, plan.x, plan.y, 0)
	f.ZIndex = 10
	local size = Instance.new("UIScale")
	size.Scale = plan.k
	size.Parent = f
	if plan.phone then
		letters(f, "The Bus Game", 1, 0, 148, CREAM)
	else
		letters(f, "The", 0.95, 4, 88, SUN)
		letters(f, "Bus Game", 1.72, 0, 208, CREAM)
	end
	button(f, "Go", "drive", "Drive", plan.drive, CORAL, function()
		press("drive")
	end)
	button(f, "Others", "others", "With others", plan.others, hex("1C6E74"), function()
		press("others")
	end)
	f.Parent = g
	front = g
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
end

function Evening.words(on: boolean)
	if not on then
		clear()
	end
end

-- ---------------------------------------------------------------- the picture moves a little, always
local link: RBXScriptConnection? = nil
local function step(dt: number)
	local g, p = gui, page
	if not g or not p then
		return
	end
	dt = math.min(dt, 0.1)
	local t = os.clock() - Evening.began
	local v = g.AbsoluteSize
	local k = math.max(v.X / W, v.Y / H) * 1.03
	near += ((if closing then 1 else 0) - near) * (1 - math.exp(-dt * 0.16))
	local quiet = calm()
	local zoom = k * (1 + (if quiet then 0 else near * 0.55))
	p.Size = UDim2.fromOffset(W * zoom, H * zoom)
	local dx, dy = 0, 0
	if not quiet then
		dx, dy = math.sin(t * 0.13) * v.X * 0.008, math.sin(t * 0.21) * v.Y * 0.006
	end
	-- nearer to the door of the bus, not to the middle of the page
	p.Position = UDim2.new(0.5, dx - (DOOR.X - 0.5) * W * (zoom - k), 0.5, dy - (DOOR.Y - 0.5) * H * (zoom - k))
	if leaving >= 0 then
		leaving += dt
		if leaving >= fade then
			if link then
				link:Disconnect()
				link = nil
			end
			g:Destroy()
			gui, page, halves, leaves = nil, nil, {}, {}
			return
		end
	end
	local gone = if leaving < 0 then 0 else leaving / fade
	gone = gone * gone * (3 - 2 * gone)
	if #halves == 2 then
		seen = math.min(1, seen + dt * 3)
	end
	for _, l in halves do
		l.ImageTransparency = 1 - seen * (1 - gone)
	end
	-- under a picture that goes the sky has nothing to say
	p.BackgroundTransparency = if seen >= 1 or leaving >= 0 then 1 else 0
	local root = g:FindFirstChild("Sky")
	if root then
		(root :: Frame).BackgroundTransparency = if leaving < 0 then 0 elseif seen >= 1 then 1 else gone
	end
	for _, l in leaves do
		l.f.Visible = not quiet and leaving < 0
		local s = t * l.v + l.seed
		local y = (l.y + s * 0.06) % 1.1 - 0.05
		l.f.Position = UDim2.fromScale(l.x + math.sin(s * 0.9) * 0.03 - y * 0.05, y)
		l.f.Rotation = math.sin(s * 1.3) * 70 + l.seed * 40
	end
end

function Evening.open()
	if gui then
		return
	end
	local g = screen("Evening", 2, true)
	local sky = sheet(g, "Sky", 1, Color3.new(1, 1, 1))
	local colours = Instance.new("UIGradient")
	colours.Rotation = 90
	colours.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("6F608A")),
		ColorSequenceKeypoint.new(0.35, hex("AE7788")),
		ColorSequenceKeypoint.new(0.62, hex("E59F8C")),
		ColorSequenceKeypoint.new(0.72, hex("8C7A3A")),
		ColorSequenceKeypoint.new(1, hex("7B5550")),
	})
	colours.Parent = sky
	local p = sheet(g, "Page", 2, Color3.new(1, 1, 1))
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.BackgroundTransparency = 1
	local rng = Random.new(5)
	for i = 1, 9 do
		local f = sheet(p, "Leaf", 3, hex(if i % 2 == 0 then "C4532E" else "D98A3C"))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromScale(0.0062, 0.0062)
		f.BackgroundTransparency = 0.12
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.45, 0)
		leaves[i] = {
			f = f,
			x = rng:NextNumber(0.35, 1.02),
			y = rng:NextNumber(0, 1),
			v = rng:NextNumber(0.6, 1.1),
			seed = i * 1.7,
		}
	end
	gui, page = g, p
	step(0)
	link = RunService.RenderStepped:Connect(step)
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	-- a group from the yard arrives on a server of its own: it has chosen already
	local arrived = false
	pcall(function()
		local data = game:GetService("TeleportService"):GetLocalPlayerTeleportData()
		arrived = type(data) == "table" and (data :: any).depot ~= nil
	end)
	if not arrived then
		words()
	end
	task.spawn(function()
		local contents: { Content } = {}
		for i = 1, 2 do
			local ok, c = pcall(picture, "Evening" .. i)
			if not ok or not c then
				warn("[Evening] the sky stays plain: " .. tostring(c))
				return
			end
			contents[i] = c
		end
		if page ~= p or leaving >= 0 then
			return
		end
		local made = {}
		for i, c in contents do
			local l = Instance.new("ImageLabel")
			l.Name = "Half" .. i
			l.BackgroundTransparency = 1
			l.BorderSizePixel = 0
			-- a hair wider than half, so that no line shows between the two
			l.Size = UDim2.new(0.5, if i == 1 then 1 else 0, 1, 0)
			l.Position = UDim2.fromScale((i - 1) * 0.5, 0)
			l.ImageTransparency = 1
			l.ImageContent = c
			l.ZIndex = 1
			l.Parent = p
			made[i] = l
		end
		halves = made
		Evening.has = true
	end)
end
function Evening.closer()
	closing = true
end
function Evening.on(): boolean
	return gui ~= nil and leaving < 0
end
function Evening.away(seconds: number)
	if gui and leaving < 0 then
		fade, leaving = math.max(0.01, seconds), 0
	end
end

return Evening
