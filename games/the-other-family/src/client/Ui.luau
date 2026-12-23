--!strict
-- Small helpers for the interface: one font, one button, one spring. The next builder restyles here.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Paint = require(script.Parent.Look.Paint)
local Sound = require(script.Parent.Sound)

local Ui = {}

Ui.Font = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
Ui.Number = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Heavy)
Ui.Cream = Color3.fromRGB(250, 240, 218)
Ui.Ink = Color3.fromRGB(38, 27, 34)
Ui.Autumn = Color3.fromRGB(255, 164, 84)
Ui.Winter = Color3.fromRGB(150, 200, 255)
Ui.Gold = Paint.Gold

function Ui.screen(name: string, order: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = order
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	local scale = Instance.new("UIScale")
	scale.Name = "Fit"
	scale.Parent = g
	local cam = workspace.CurrentCamera
	local function fit()
		scale.Scale = math.clamp(cam.ViewportSize.Y / 1080, 0.62, 1.4)
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	return g
end

function Ui.side(family: number): Color3
	return if family == 1 then Ui.Autumn else Ui.Winter
end

type Props = { [string]: any }
function Ui.make(class: string, props: Props, parent: Instance?): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		o.BackgroundTransparency = 1
	end
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

function Ui.text(parent: Instance, text: string, size: number, props: Props?): TextLabel
	local l = Ui.make("TextLabel", {
		Text = text,
		FontFace = Ui.Font,
		TextSize = size,
		TextColor3 = Ui.Cream,
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 0.5),
	}) :: any
	Ui.make("UIStroke", { Color = Ui.Ink, Thickness = math.max(1.5, size / 16), Transparency = 0.25 }, l)
	for k, v in props or {} do
		l[k] = v
	end
	l.Parent = parent
	return l
end

function Ui.round(o: Instance, r: number)
	Ui.make("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

function Ui.tween(o: Instance, time: number, goal: Props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(
		o,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		goal
	)
	t:Play()
	return t
end

function Ui.button(parent: Instance, text: string, size: UDim2, pos: UDim2, press: () -> ()): TextButton
	local b = Ui.make("TextButton", {
		Name = text,
		Text = text,
		FontFace = Ui.Font,
		TextSize = 40,
		TextColor3 = Ui.Ink,
		BackgroundColor3 = Ui.Gold,
		BackgroundTransparency = 0,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = size,
		Position = pos,
	}, parent) :: TextButton
	Ui.round(b, 14)
	Ui.make("UIStroke", { Color = Ui.Ink, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local s = Ui.make("UIScale", {}, b)
	b.MouseEnter:Connect(function()
		Ui.tween(s, 0.12, { Scale = 1.05 })
	end)
	b.MouseLeave:Connect(function()
		Ui.tween(s, 0.12, { Scale = 1 })
	end)
	b.Activated:Connect(function()
		s.Scale = 0.93
		Ui.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		Sound.play("press")
		press()
	end)
	return b
end

return Ui
