--!strict
-- The director's chair: a drone camera over the set and a vision-mixer desk along the bottom.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Icons = require(script.Parent.Kit.Icons)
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
	SupplyDrop = "SUPPLY DROP",
	LowGravity = "LOW GRAVITY",
	GiantSize = "GIANT SIZE",
	MeteorShower = "METEORS",
	SuddenDeath = "SUDDEN DEATH",
} :: { [string]: string }
local KEYS = { "1", "2", "3", "4", "5" }

type Key = {
	root: TextButton,
	cap: Frame,
	glow: UIStroke,
	shade: Frame,
	wait: TextLabel,
	cost: TextLabel,
	icon: TextLabel,
	color: Color3,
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

function DirectorView.init(send: (action: string, payload: any?) -> ())
	sendFn = send
	gui = Screen.layer("Director", 14)
	gui.Enabled = false
	desk = Ui.panel(gui, "walnut", UDim2.fromOffset(1010, 236), UDim2.new(0.5, 0, 1, 26), Vector2.new(0.5, 1))
	desk.Name = "Desk"
	local fit = Instance.new("UIScale")
	fit.Parent = desk
	Screen.onLayout(function()
		fit.Scale = math.min(Screen.scale(), (Screen.viewport().X - 16) / 1030, Screen.viewport().Y * 0.42 / 236)
	end)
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
			Position = UDim2.fromOffset(208 + (i - 1) * 150, 12),
			Size = UDim2.fromOffset(140, 150),
		})
		new("Frame", b, { Size = UDim2.new(1, 0, 0, 106), BackgroundColor3 = P.Ink, Corner = 18, Name = "Well" })
		local cap: Frame = new("Frame", b, {
			Position = UDim2.fromOffset(7, 4),
			Size = UDim2.new(1, -14, 0, 90),
			BackgroundColor3 = color,
			Corner = 14,
			ZIndex = 2,
			ClipsDescendants = true,
		})
		Ui.wash(cap, 1, 0.76)
		local glow = Ui.stroke(cap, P.Cream, 3)
		local dark = i == 1
		local icon =
			Icons.make(cap, Show.EVENT_ICON[id] or "circle-star", 50, if dark then P.ChocolateDark else P.Cream)
		icon.Size = UDim2.fromScale(1, 1)
		icon.ZIndex = 3
		local shade: Frame = new("Frame", cap, {
			AnchorPoint = Vector2.new(0, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = P.Ink,
			BackgroundTransparency = 0.45,
			ZIndex = 4,
		})
		local wait = label(
			cap,
			"",
			26,
			P.Cream,
			{ font = Ui.Wide, z = 5, pos = UDim2.new(0, 0, 1, -34), size = UDim2.new(1, -10, 0, 32), align = "right" }
		)
		label(
			b,
			SHORT[id],
			18,
			P.ChocolateDark,
			{ font = Ui.Display, pos = UDim2.fromOffset(-6, 108), size = UDim2.new(1, 12, 0, 22) }
		)
		local cost = label(
			b,
			tostring(ev.cost),
			20,
			P.TomatoDark,
			{ font = Ui.Wide, pos = UDim2.fromOffset(0, 128), size = UDim2.new(1, 0, 0, 24) }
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
		keys[id] =
			{ root = b, cap = cap, glow = glow, shade = shade, wait = wait, cost = cost, icon = icon, color = color }
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not active then
			return
		end
		local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if n >= 1 and n <= 5 then
			fire(n)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if not active then
			return
		end
		local cam = Workspace.CurrentCamera
		if cam and cam.CameraType == Enum.CameraType.Scriptable then
			-- a slow crane move so the show never looks frozen
			local t = os.clock() - startedAt
			local a = 0.35 * math.sin(t * 0.09)
			local rise = 1 - math.exp(-t * 1.4)
			local eye = center + CFrame.Angles(0, a, 0) * Vector3.new(0, 70 + 92 * rise, 96 + 66 * rise)
			cam.CFrame = CFrame.lookAt(eye, center + Vector3.new(0, 0, 14))
			cam.FieldOfView = 58
		end
		shownEnergy += (energy - shownEnergy) * math.min(1, dt * 6)
		local lit = shownEnergy / 100 * #segments
		for i, s in segments do
			local on = i <= lit + 0.4 * math.sin(os.clock() * 9 + i)
			s.BackgroundColor3 = if not on
				then P.Chocolate
				elseif i > 13 then P.Tomato
				elseif i > 9 then P.Mustard
				else P.Teal
		end
		energyText.Text = tostring(math.floor(shownEnergy + 0.5))
		local pulse = 0.5 + 0.5 * math.sin(os.clock() * 5)
		for _, k in keys do
			k.glow.Transparency = if k.lit then 0.1 + pulse * 0.5 else 1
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
	gui.Enabled = on
	local cam = Workspace.CurrentCamera
	if on then
		startedAt = os.clock()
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
	energy = (d.energy or 0) / math.max(d.maxEnergy or 100, 1) * 100
	for _, ev in d.events or {} do
		local k = keys[ev.id]
		if k then
			local wait = math.ceil(ev.readyIn or 0)
			local lit = wait <= 0 and (d.energy or 0) >= (ev.cost or 0)
			k.wait.Text = if wait > 0 then tostring(wait) else ""
			k.icon.TextTransparency = if wait > 0 then 0.45 else 0
			k.shade.Visible = not lit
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
