--!strict
-- What happens on the main stage: the giant television, the floating TV-headed host, and the house dancers.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10)
local Mesh = require(Kit:WaitForChild("Mesh", 10))
local Icons = require(Kit:WaitForChild("Icons", 10))
local P = require(Client:WaitForChild("Palette", 10))
local Cast = require(Client:WaitForChild("Cast", 10):WaitForChild("Cast", 10))
local Sets = require(script.Parent:WaitForChild("Sets", 10))
local Layout = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Layout", 10))

local Show = {}
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local JOSEFIN = Font.new("rbxasset://fonts/families/JosefinSans.json", Enum.FontWeight.Bold)
local WIDE = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.Heavy)

-- ------------------------------------------------------------------ television
local tv: { [string]: any } = {}
local function label(
	parent: Instance,
	font: Font,
	text: string,
	pos: UDim2,
	size: UDim2,
	color: Color3,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = font
	l.Text = text
	l.TextColor3 = color
	l.TextScaled = true
	l.Position = pos
	l.Size = size
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = parent
	return l
end

local function buildTv()
	local screen = Instance.new("Part")
	screen.Name = "BigScreen"
	screen.Anchored = true
	screen.CanCollide = false
	screen.CanQuery = false
	screen.CanTouch = false
	screen.Transparency = 1
	screen.Size = V3(21.4, 15.6, 0.1)
	screen.CFrame = CF(Layout.ScreenCenter + V3(-2.7, 0.2, 5.05)) * ANG(0, math.pi, 0)
	screen.Parent = Workspace
	local g = Instance.new("SurfaceGui")
	g.Name = "BigScreenGui"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(856, 624)
	g.LightInfluence = 0
	g.Brightness = 1.15
	g.MaxDistance = 400
	g.ClipsDescendants = true
	g.Parent = screen
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = P.TealDark
	back.BorderSizePixel = 0
	back.ClipsDescendants = true
	back.Parent = g
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 70)
	round.Parent = back
	-- concentric sunburst rings
	local rings: { Frame } = {}
	for i, c in { P.ChocolateDark, P.Tomato, P.Orange, P.Mustard, P.Cream } do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 1.02)
		f.Size = UDim2.fromOffset(1240 - i * 130, 1240 - i * 130)
		f.BackgroundColor3 = c
		f.BorderSizePixel = 0
		f.ZIndex = 1
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(1, 0)
		rc.Parent = f
		f.Parent = back
		rings[i] = f
	end
	tv.rings = rings
	tv.back = back
	tv.top = label(back, JOSEFIN, "NEXT SHOW", UDim2.fromScale(0.1, 0.07), UDim2.fromScale(0.8, 0.13), P.Cream)
	tv.big = label(back, WIDE, "12", UDim2.fromScale(0.05, 0.22), UDim2.fromScale(0.9, 0.58), P.TomatoDark)
	tv.bottom =
		label(back, JOSEFIN, "SUNSET BACKLOT", UDim2.fromScale(0.08, 0.82), UDim2.fromScale(0.84, 0.11), P.TomatoDark)
	tv.icon = Icons.make(back, "circle-star", 260, P.TomatoDark)
	tv.icon.AnchorPoint = Vector2.new(0.5, 0.5)
	tv.icon.Position = UDim2.fromScale(0.5, 0.58)
	tv.icon.Visible = false
	for _, k in { "top", "big", "bottom", "icon" } do
		tv[k].ZIndex = 5
	end
	-- scanline roll
	local roll = Instance.new("Frame")
	roll.Size = UDim2.fromScale(1, 0.12)
	roll.BackgroundColor3 = P.Cream
	roll.BackgroundTransparency = 0.9
	roll.BorderSizePixel = 0
	roll.ZIndex = 8
	roll.Parent = back
	tv.roll = roll
end

Show.EVENT_ICON = {
	SupplyDrop = "gift-box",
	LowGravity = "cloud",
	GiantSize = "dual-arrows-to-corners",
	MeteorShower = "flame",
	SuddenDeath = "crosshairs",
} :: { [string]: string }

local flash: { icon: string, name: string, till: number }? = nil
function Show.flash(icon: string, name: string)
	flash = { icon = icon, name = name, till = os.clock() + 5 }
end

local lastTop = ""
function Show.match(d: any)
	if not tv.top then
		return
	end
	local top, big, bottom = "NEXT SHOW", "", string.upper(tostring(d.arena or ""))
	if d.phase == "live" then
		top = "ON AIR"
		big = tostring(d.alive or 0)
		bottom = "CONTESTANTS LEFT"
	elseif d.phase == "results" then
		top = "THAT'S A WRAP"
		big = tostring(math.ceil(d.timeLeft or 0))
		bottom = ""
	else
		big = tostring(math.max(0, math.ceil(d.timeLeft or 0)))
	end
	local f = flash
	local showing = f ~= nil and os.clock() < f.till
	if showing and f then
		top, bottom = "DISASTER", string.upper(f.name)
		Icons.set(tv.icon, f.icon)
	end
	tv.icon.Visible = showing
	tv.big.Visible = not showing
	tv.top.Text, tv.big.Text, tv.bottom.Text = top, big, bottom
	if top ~= lastTop then
		lastTop = top
		tv.kick = os.clock()
	end
end

-- ------------------------------------------------------------------ host
local host: { [string]: any } = {}
local talkTill = 0
local mood = "happy"
function Show.talk(seconds: number, how: string?)
	talkTill = os.clock() + seconds
	mood = how or "happy"
end

local function buildHost()
	local T = Sets.templates
	if not (T.HostBody and T.HostHead and T.HostArm) then
		return
	end
	local K = 1.75
	host.k = K
	host.parts = {}
	local function add(key: string, name: string)
		local m = Mesh.place(T[name], CF(), Workspace, K)
		m.CastShadow = true
		host.parts[key] = { m = m, off = ((T[name]:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * K }
	end
	add("body", "HostBody")
	add("head", "HostHead")
	add("la", "HostArm")
	add("ra", "HostArm")
	add("mic", "HostMic")
	local screen = Instance.new("Part")
	screen.Name = "HostFace"
	screen.Anchored = true
	screen.CanCollide = false
	screen.CanQuery = false
	screen.CanTouch = false
	screen.Transparency = 1
	screen.Size = V3(1.78, 1.5, 0.05) * K
	screen.Parent = Workspace
	host.face = screen
	host.gui = Show.face(screen)
end

-- A happy little test-pattern face; reused by the on-screen presenter.
function Show.face(on: BasePart?): { root: any, eyes: { Frame }, mouth: Frame }
	local gui: any
	if on then
		gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(240, 200)
		gui.LightInfluence = 0
		gui.Brightness = 1.3
		gui.Parent = on
	else
		gui = Instance.new("Frame")
		gui.Size = UDim2.fromScale(1, 1)
		gui.BackgroundTransparency = 1
	end
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = P.Teal
	bg.BorderSizePixel = 0
	bg.ClipsDescendants = true
	bg.Parent = gui
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.16, 0)
	bc.Parent = bg
	for i, c in { P.Tomato, P.Orange, P.Mustard } do
		local s = Instance.new("Frame")
		s.BorderSizePixel = 0
		s.BackgroundColor3 = c
		s.Position = UDim2.fromScale(0, 0.74 + (i - 1) * 0.087)
		s.Size = UDim2.fromScale(1, 0.09)
		s.Parent = bg
	end
	local eyes = {}
	for side = -1, 1, 2 do
		local e = Instance.new("Frame")
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		e.Position = UDim2.fromScale(0.5 + side * 0.2, 0.34)
		e.Size = UDim2.fromScale(0.13, 0.32)
		e.BackgroundColor3 = P.Cream
		e.BorderSizePixel = 0
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = e
		e.Parent = bg
		table.insert(eyes, e)
	end
	local mouth = Instance.new("Frame")
	mouth.AnchorPoint = Vector2.new(0.5, 0)
	mouth.Position = UDim2.fromScale(0.5, 0.6)
	mouth.Size = UDim2.fromScale(0.34, 0.1)
	mouth.BackgroundColor3 = P.Cream
	mouth.BorderSizePixel = 0
	local mc = Instance.new("UICorner")
	mc.CornerRadius = UDim.new(0.5, 0)
	mc.Parent = mouth
	mouth.Parent = bg
	return { root = gui, eyes = eyes, mouth = mouth }
end
function Show.animateFace(f: any, now: number)
	local talking = now < talkTill
	local blink = now % 3.7 < 0.13
	local eyeState = if blink then 1 elseif mood == "evil" then 2 else 3
	if f.eyeState ~= eyeState then
		f.eyeState = eyeState
		local h = if blink then 0.04 elseif mood == "evil" then 0.2 else 0.32
		for _, e in f.eyes do
			e.Size = UDim2.fromScale(0.13, h)
			e.Rotation = if mood == "evil" then (if e.Position.X.Scale < 0.5 then 18 else -18) else 0
		end
	end
	if talking then
		local open = 0.1 + math.abs(math.sin(now * 17) * math.sin(now * 7.3)) * 0.26
		f.mouth.Size = UDim2.fromScale(0.26, open)
		f.mouthIdle = false
	elseif not f.mouthIdle then
		f.mouthIdle = true
		f.mouth.Size = UDim2.fromScale(0.38, 0.09)
	end
end

-- ------------------------------------------------------------------ dancers
local dancers: { { p: Cast.Puppet, at: CFrame, kind: number, k: number } } = {}
local function buildDancers()
	local y = Layout.StageHeight + 3
	for i, s in
		{
			{ -15, -55, "Lavalamp", nil },
			{ -8.5, -61, nil, nil },
			{ 8.5, -61, nil, "Golden" },
			{ 15, -55, "Starlet", nil },
		}
	do
		local look = Cast.look(s[3] :: string?, s[4] :: string?, 40 + i * 3)
		local at = CF(s[1] :: number, y, s[2] :: number) * ANG(0, math.pi - (s[1] :: number) * 0.012, 0)
		table.insert(dancers, { p = Cast.puppet(look, at, Cast.dance(0, 1), Workspace), at = at, kind = 1, k = i })
	end
end
Show.stageY = Layout.StageHeight

local function step()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local now = os.clock()
	local eye = cam.CFrame.Position
	if eye.Z > 420 or eye.X > 420 then
		return
	end
	-- television
	if tv.roll then
		tv.roll.Position = UDim2.fromScale(0, (now * 0.35) % 1.3 - 0.15)
		local kick = math.clamp(1 - (now - (tv.kick or -9)) * 2, 0, 1)
		for i, r in tv.rings do
			local s = 1240 - i * 130 + math.sin(now * 2.2 - i * 0.7) * 18 + kick * 220
			r.Size = UDim2.fromOffset(s, s)
		end
	end
	-- host: hovers, gestures, faces the camera a little
	if host.parts then
		local talking = now < talkTill
		local base = CF(host.at or V3(-11, Show.stageY + 5.2, -46))
			* CF(math.sin(now * 0.5) * 1.6, math.sin(now * 1.7) * 0.35, 0)
		local toEye = eye - base.Position
		local yaw = math.atan2(-toEye.X, -toEye.Z)
		base = CF(base.Position)
			* ANG(0, yaw, 0)
			* ANG(if talking then math.sin(now * 6) * 0.05 else 0, 0, math.sin(now * 1.1) * 0.06)
		local K = host.k
		local head = base
			* CF(0, 2.0 * K, 0)
			* ANG(math.sin(now * 2.3) * 0.05, 0, math.sin(now * 1.9) * (if talking then 0.16 else 0.07))
		local wave = if talking then math.sin(now * 5.2) else math.sin(now * 1.4) * 0.3
		local la = base
			* CF(-1.2 * K, 0.75 * K, 0)
			* ANG(0.3 + math.max(0, wave) * 1.1, 0, -0.5 - math.max(0, wave) * 0.9)
			* CF(0, -0.6 * K, 0)
		local ra = base * CF(1.2 * K, 0.75 * K, 0) * ANG(1.75, 0, -0.5) * CF(0, -0.6 * K, 0)
		local place: { [string]: CFrame } =
			{ body = base, head = head, la = la, ra = ra, mic = ra * CF(0, -1.1 * K, 0) * ANG(math.rad(-20), 0, 0) }
		for key, cf in place do
			local e = host.parts[key]
			e.m.CFrame = cf * CF(e.off)
		end
		host.face.CFrame = head * CF(-0.3 * K, 0.3 * K, -0.985 * K)
		Show.animateFace(host.gui, now)
	end
	for _, d in dancers do
		local kind = math.floor((now * 104 / 60 / 8 + (if d.k % 2 == 0 then 1 else 0)) % 4) + 1
		Cast.pose(d.p, d.at, Cast.dance(now, kind))
	end
end

-- Where the host floats; nil puts them back on their mark.
function Show.hostAt(at: Vector3?)
	host.at = at
end

function Show.build()
	buildTv()
	buildHost()
	buildDancers()
	RunService.RenderStepped:Connect(step)
end

return Show
