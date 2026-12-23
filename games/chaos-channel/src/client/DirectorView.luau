--!strict
-- The director's chair: a drone camera over the set and a vision-mixer desk along the bottom.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Lens = require(script.Parent.Lens)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Ui = require(script.Parent.Ui)

local Config = require(ReplicatedStorage.Shared.Config)

local DirectorView = {}
local new, label = Ui.new, Ui.label

local ORDER = { "SupplyDrop", "LowGravity", "GiantSize", "MeteorShower", "SuddenDeath" }
local COLOR = { P.Mustard, P.Teal, P.Orange, P.Tomato, Color3.fromRGB(150, 36, 40) }
local SHORT = {
	SupplyDrop = "SUPPLY\nDROP",
	LowGravity = "LOW\nGRAVITY",
	GiantSize = "GIANT\nSIZE",
	MeteorShower = "METEOR\nSHOWER",
	SuddenDeath = "SUDDEN\nDEATH",
} :: { [string]: string }
-- what each button does, as a prop off the shelf
local ART = {
	SupplyDrop = { "PrizeTrunk", 30, 16, 0 },
	LowGravity = { "Balloon", 20, 0, 8 },
	GiantSize = { "Shoe", 60, 14, 0 },
	MeteorShower = { "Rock", 30, 20, 0 },
	SuddenDeath = { "Bullseye", 0, 90, 0 },
} :: { [string]: { any } }
local KEYS = { "1", "2", "3", "4", "5" }

type Key = {
	root: TextButton,
	cap: Frame,
	icon: GuiObject?,
	glow: UIStroke,
	shade: Frame,
	cost: TextLabel,
	chip: Frame,
	span: number,
	lit: boolean?,
}
local sendFn: (string, any?) -> () = function(_: string, _: any?) end
local gui: ScreenGui
local desk: ImageLabel
local keys: { [string]: Key } = {}
local segments: { Frame } = {}
local energyText: TextLabel
local center = Vector3.zero
local active = false
local startedAt = 0
local energy, shownEnergy = 0, 0

-- Everyone on the floor gets a chalk ring, a rim light and a caption, so the director can find them.
type Mark = { root: BasePart, rim: Highlight, ring: CylinderHandleAdornment, tag: BillboardGui }
local marks: { [Model]: Mark } = {}
local focus, spread = Vector3.zero, 130

local function unmark(model: Model)
	local m = marks[model]
	marks[model] = nil
	if m then
		m.rim:Destroy()
		m.ring:Destroy()
		m.tag:Destroy()
	end
end

local function mark(model: Model, root: BasePart)
	local n = 0
	for _ in marks do
		n += 1
	end
	local color = P.Stripes[n % #P.Stripes + 1]
	local rim = Instance.new("Highlight")
	rim.FillColor = color
	rim.FillTransparency = 0.72
	rim.OutlineColor = P.Cream
	rim.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	rim.Adornee = model
	rim.Parent = gui
	local ring = Instance.new("CylinderHandleAdornment")
	ring.Adornee = root
	ring.Radius, ring.InnerRadius, ring.Height = 6, 4.4, 0.2
	ring.CFrame = CFrame.new(0, -2.7, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	ring.Color3 = color
	ring.AlwaysOnTop = false
	ring.ZIndex = 1
	ring.Parent = root
	local name = string.upper((model.Name:gsub("^Co%-Star ", "")))
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(#name * 12 + 26, 28)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0)
	tag.AlwaysOnTop = false
	tag.LightInfluence = 0
	local pill: Frame =
		new("Frame", tag, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = P.ChocolateDark, Corner = 7 })
	new("Frame", pill, { Size = UDim2.new(0, 7, 1, 0), BackgroundColor3 = color, Corner = 3 })
	label(pill, name, 18, P.Cream, { font = Ui.Display, pos = UDim2.fromOffset(7, 1), size = UDim2.new(1, -7, 1, 0) })
	tag.Parent = root
	marks[model] = { root = root, rim = rim, ring = ring, tag = tag }
end

local nextScan, nextCut, nextClear = 0, 0, 0
local shotOf: Model? = nil
local HUDDLE = 62
local function follow(dt: number)
	if os.clock() > nextScan then
		nextScan = os.clock() + 0.25
		local folder = Workspace:FindFirstChild("MatchRuntime")
		for _, model in if folder then folder:GetChildren() else {} do
			if model:IsA("Model") and model:GetAttribute("ContestantId") and not marks[model] then
				local root = model:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					mark(model, root)
				end
			end
		end
	end
	for model, m in marks do
		if not model:IsDescendantOf(Workspace) or not m.root.Parent then
			unmark(model)
		end
	end
	if os.clock() > nextClear then
		nextClear = os.clock() + 0.12
		local cam = Workspace.CurrentCamera
		local shown: { Vector3 } = {}
		for model, m in marks do
			Lens.through(m.root.Position + Vector3.new(0, 1.5, 0), { model })
			local at, seen = cam:WorldToViewportPoint(m.root.Position + Vector3.new(0, 7.5, 0))
			local room = seen
			for _, o in shown do
				if math.abs(o.X - at.X) < 120 and math.abs(o.Y - at.Y) < 30 then
					room = false
				end
			end
			m.tag.Enabled = room
			if room then
				table.insert(shown, at)
			end
		end
	end
	-- cut to the busiest corner of the set, and stay on it until somewhere else is clearly busier
	if os.clock() > nextCut then
		nextCut = os.clock() + 2.5
		local best, most = shotOf, -1
		for model, m in marks do
			local n = if model == shotOf then 1.5 else 0
			for _, o in marks do
				n += math.max(0, 1 - (o.root.Position - m.root.Position).Magnitude / HUDDLE)
			end
			if n > most then
				best, most = model, n
			end
		end
		shotOf = best
	end
	local star = shotOf and marks[shotOf]
	local at, wide = center, 130
	if star then
		local sum, n, far = Vector3.zero, 0, 0
		for _, o in marks do
			if (o.root.Position - star.root.Position).Magnitude < HUDDLE then
				sum += o.root.Position
				n += 1
			end
		end
		local mid = sum / math.max(n, 1)
		for _, o in marks do
			if (o.root.Position - star.root.Position).Magnitude < HUDDLE then
				far = math.max(far, (o.root.Position - mid).Magnitude)
			end
		end
		at = Vector3.new(mid.X, center.Y, mid.Z)
		wide = math.clamp(far * 1.25 + 20, 34, 76)
	end
	local k = math.min(1, dt * 0.9)
	focus = focus:Lerp(at, k)
	spread += (wide - spread) * k
end

-- The lighting hoop would cross the whole picture from up here.
local function clearRig(hide: boolean)
	local dressing = Workspace:FindFirstChild("SetDressing")
	if not dressing then
		return
	end
	local mod = if hide then 1 else 0
	for _, d in dressing:GetChildren() do
		if d:IsA("BasePart") and (d.Name == "RigBacklot" or d.Name == "RigMarsh" or d.Name == "Cloud") then
			d.LocalTransparencyModifier = mod
		end
	end
end

-- The props are built after boot, so the buttons get their pictures the first time the desk is used.
local function dressKeys()
	for id, k in keys do
		local a = ART[id]
		local art = if k.icon
			then Hud.prop(k.cap, a[1], { yaw = a[2], pitch = a[3], roll = a[4], zoom = 1.12 })
			else nil
		if art and k.icon then
			art.ZIndex = 3
			k.icon:Destroy()
			k.icon = nil
		end
	end
end

local function fire(i: number)
	local id = ORDER[i]
	local k = id and keys[id]
	if not active or not k then
		return
	end
	if k.lit then
		sendFn("directorFire", { id = id })
		Sfx.play("clunk")
		Motion.shake(0.3)
	else
		Sfx.play("deny")
		Motion.impulse(k.root, "Rotation", 50, 8, 0.3)
	end
end

local built = false
local pendingUpdate: { [string]: any }? = nil

local function buildDesk()
	if built then
		return
	end
	built = true
	gui = Screen.layer("Director", 14)
	gui.Enabled = false
	desk = Ui.panel(gui, "walnut", UDim2.fromOffset(1010, 236), UDim2.new(0.5, 0, 1, 26), Vector2.new(0.5, 1))
	desk.Name = "Desk"
	local fit = Instance.new("UIScale")
	fit.Parent = desk
	local function layout()
		fit.Scale = math.min(Screen.scale(), (Screen.viewport().X - 16) / 1030, Screen.viewport().Y * 0.42 / 236)
	end
	Screen.onLayout(layout)
	layout()
	-- brushed plate with a rainbow lead-in
	local plate: Frame = new("Frame", desk, {
		Position = UDim2.fromOffset(22, 20),
		Size = UDim2.new(1, -44, 1, -62),
		BackgroundColor3 = P.CreamDark,
		Corner = 16,
		Stroke = { P.ChocolateDark, 3 },
	})
	Ui.wash(plate, 1, 0.88)
	label(
		plate,
		"DIRECTOR",
		27,
		P.ChocolateDark,
		{ font = Ui.Display, pos = UDim2.fromOffset(20, 10), size = UDim2.fromOffset(200, 32), align = "left" }
	)
	Ui.stripes(plate, Ui.Four, { Position = UDim2.fromOffset(20, 46), Size = UDim2.fromOffset(168, 12) })
	label(
		plate,
		"CHAOS",
		18,
		P.Chocolate,
		{ font = Ui.Strong, pos = UDim2.fromOffset(20, 68), size = UDim2.fromOffset(100, 22), align = "left" }
	)
	energyText = label(
		plate,
		"0",
		32,
		P.ChocolateDark,
		{ font = Ui.Wide, pos = UDim2.fromOffset(90, 60), size = UDim2.fromOffset(98, 34), align = "right" }
	)
	local vu: Frame = new("Frame", plate, {
		Position = UDim2.fromOffset(20, 102),
		Size = UDim2.fromOffset(168, 56),
		BackgroundColor3 = P.Ink,
		Corner = 8,
		Stroke = { P.ChocolateDark, 3 },
	})
	for i = 1, 16 do
		segments[i] = new("Frame", vu, {
			Position = UDim2.fromOffset(7 + (i - 1) * 9.8, 8),
			Size = UDim2.new(0, 7, 1, -16),
			BackgroundColor3 = P.Chocolate,
			Corner = 2,
		})
	end
	for i, id in ORDER do
		local ev = (Config.Director.Events :: any)[id]
		local color = COLOR[i]
		local b: TextButton = new("TextButton", plate, {
			Name = "Fire" .. id,
			Position = UDim2.fromOffset(208 + (i - 1) * 150, 10),
			Size = UDim2.fromOffset(140, 156),
		})
		new("Frame", b, { Size = UDim2.new(1, 0, 0, 112), BackgroundColor3 = P.Ink, Corner = 18, Name = "Well" })
		local cap: Frame = new("Frame", b, {
			Position = UDim2.fromOffset(7, 4),
			Size = UDim2.new(1, -14, 0, 97),
			BackgroundColor3 = color,
			Corner = 14,
			ZIndex = 2,
			ClipsDescendants = true,
		})
		Ui.wash(cap, 1, 0.76)
		local glow = Ui.stroke(cap, P.Cream, 4)
		local halo: Frame = new("Frame", cap, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(84, 84),
			BackgroundColor3 = P.Light,
			BackgroundTransparency = 0.45,
			Corner = 42,
			ZIndex = 2,
		})
		local _ = halo
		local icon = Icons.make(cap, Show.EVENT_ICON[id] or "circle-star", 56, P.Cream)
		icon.Size = UDim2.fromScale(1, 1)
		icon.ZIndex = 3
		-- the shutter comes down when a button is used and rolls up as it cools
		local shade: Frame = new("Frame", cap, {
			Size = UDim2.fromScale(1, 0),
			BackgroundColor3 = P.Ink,
			BackgroundTransparency = 0.18,
			ZIndex = 4,
		})
		label(b, SHORT[id], 19, P.ChocolateDark, {
			font = Ui.Display,
			pos = UDim2.fromOffset(-4, 115),
			size = UDim2.new(1, 8, 0, 42),
			line = 0.86,
			wrap = true,
		})
		local chip: Frame = new("Frame", b, {
			Name = "Cost",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 9),
			Size = UDim2.fromOffset(58, 28),
			BackgroundColor3 = P.ChocolateDark,
			Corner = 14,
			ZIndex = 6,
		})
		local bolt = Icons.make(chip, "lightning-bolt", 16, P.Mustard)
		bolt.Position = UDim2.fromOffset(3, 0)
		bolt.Size = UDim2.new(0, 22, 1, 0)
		bolt.ZIndex = 7
		local cost = label(
			chip,
			tostring(ev.cost),
			19,
			P.Cream,
			{ font = Ui.Wide, z = 7, pos = UDim2.fromOffset(22, 0), size = UDim2.new(1, -28, 1, 0) }
		)
		Ui.key(b, KEYS[i], nil, 24, { Position = UDim2.fromOffset(12, 8), ZIndex = 6 })
		Motion.button(b, {
			down = 0.95,
			onDown = function()
				Motion.spring(cap, { Position = UDim2.fromOffset(7, 11) }, 14, 1)
				task.delay(0.12, function()
					Motion.spring(cap, { Position = UDim2.fromOffset(7, 4) }, 8, 0.5)
				end)
			end,
		})
		b.Activated:Connect(function()
			fire(i)
		end)
		keys[id] = { root = b, cap = cap, icon = icon, glow = glow, shade = shade, cost = cost, chip = chip, span = 1 }
	end
	if pendingUpdate then
		DirectorView.update(pendingUpdate)
	end
end

function DirectorView.init(send: (action: string, payload: any?) -> ())
	sendFn = send
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not active then
			return
		end
		local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if n >= 1 and n <= 5 then
			fire(n)
		end
	end)
	local lastEnergyStr = ""
	RunService.RenderStepped:Connect(function(dt)
		if not active or not built then
			return
		end
		local now = os.clock()
		local cam = Workspace.CurrentCamera
		if cam and cam.CameraType == Enum.CameraType.Custom then
			cam.CameraType = Enum.CameraType.Scriptable -- a closing results show hands the lens back late
		end
		if cam and cam.CameraType == Enum.CameraType.Scriptable then
			-- a crane shot that keeps everyone still standing in frame, never quite at rest
			local t = now - startedAt
			follow(dt)
			local rise = 1 - math.exp(-t * 1.4)
			local d = spread * (0.6 + 0.4 * rise)
			local eye = focus + CFrame.Angles(0, 0.35 * math.sin(t * 0.09), 0) * Vector3.new(0, d * 0.92, d * 1.02)
			cam.CFrame = CFrame.lookAt(eye, focus + Vector3.new(0, 0, d * 0.13))
			if cam.FieldOfView ~= 58 then
				cam.FieldOfView = 58
			end
		end
		shownEnergy += (energy - shownEnergy) * math.min(1, dt * 6)
		local lit = shownEnergy / 100 * #segments
		for i, s in segments do
			local on = i <= lit + 0.4 * math.sin(now * 9 + i)
			local col = if not on then P.Chocolate elseif i > 13 then P.Tomato elseif i > 9 then P.Mustard else P.Teal
			if s.BackgroundColor3 ~= col then
				s.BackgroundColor3 = col
			end
		end
		local eStr = tostring(math.floor(shownEnergy + 0.5))
		if eStr ~= lastEnergyStr then
			lastEnergyStr = eStr
			energyText.Text = eStr
		end
		local pulse = 0.5 + 0.5 * math.sin(now * 5)
		for _, k in keys do
			if k.lit then
				k.glow.Transparency = 0.1 + pulse * 0.5
			elseif k.glow.Transparency ~= 1 then
				k.glow.Transparency = 1
			end
		end
	end)
end

function DirectorView.setActive(on: boolean, at: Vector3?)
	if at then
		center = at
	end
	if active == on then
		return
	end
	active = on
	if on then
		buildDesk()
	end
	if built then
		gui.Enabled = on
	end
	clearRig(on)
	if not on then
		for model in marks do
			unmark(model)
		end
	end
	local cam = Workspace.CurrentCamera
	if on then
		dressKeys()
		startedAt = os.clock()
		focus, spread = center, 130
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		desk.Position = UDim2.new(0.5, 0, 1, 280)
		Motion.spring(desk, { Position = UDim2.new(0.5, 0, 1, 26) }, 2.8, 0.7)
	elseif cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
	end
end

function DirectorView.active(): boolean
	return active
end

function DirectorView.update(d: { [string]: any })
	pendingUpdate = d
	if not built then
		return
	end
	energy = (d.energy or 0) / math.max(d.maxEnergy or 100, 1) * 100
	for _, ev in d.events or {} do
		local k = keys[ev.id]
		if k then
			local wait = ev.readyIn or 0
			local rich = (d.energy or 0) >= (ev.cost or 0)
			local lit = wait <= 0 and rich
			k.span = if wait <= 0 then 1 else math.max(k.span, wait)
			Motion.tween(k.shade, 0.3, { Size = UDim2.fromScale(1, math.clamp(wait / k.span, 0, 1)) })
			k.cap.BackgroundTransparency = if rich then 0 else 0.2
			k.chip.BackgroundColor3 = if rich then P.ChocolateDark else P.TomatoDark
			k.cost.Text = tostring(ev.cost)
			if lit and k.lit == false then
				Motion.pop(k.root, 0.4)
				Sfx.play("ready")
			end
			k.lit = lit
		end
	end
end

return DirectorView
