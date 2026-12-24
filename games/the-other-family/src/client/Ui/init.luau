--!strict
--[[ What every piece of the interface is made with: screens, painted pictures, letters.

  Ui.screen(name, order)               a ScreenGui whose pixels are pixels of a screen 1080 high
  Ui.picture(parent, "tag", props)     a painted piece in its own size
  Ui.text(parent, text, size, props)   letters painted on something: cream, with a dark edge below
Big words use Ui.Font, small ones Ui.Small. ]]
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Art = require(script.Art)
local Painted = require(script.Painted)

local Ui = {}

local function family(name: string, weight: Enum.FontWeight): Font
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight)
end
-- lettered with a flat brush, and still an A that reads as an A (see docs/decisions.md)
Ui.Font = family("Fondamento", Enum.FontWeight.Bold)
Ui.Number = Ui.Font
Ui.Small = family("Merriweather", Enum.FontWeight.Bold)
Ui.Cream = Color3.fromRGB(252, 238, 208)
Ui.Ink = Color3.fromRGB(38, 24, 30)
Ui.Autumn = Color3.fromRGB(255, 178, 84)
Ui.Winter = Color3.fromRGB(168, 214, 255)
Ui.Gold = Color3.fromRGB(255, 207, 92)

local screens: { [ScreenGui]: UIScale } = {}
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
	screens[g] = scale
	local cam = workspace.CurrentCamera
	local function fit()
		scale.Scale = math.clamp(cam.ViewportSize.Y / 1080, 0.62, 1.4)
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	return g
end
function Ui.scale(g: ScreenGui): number
	return screens[g].Scale
end

function Ui.side(family_: number): Color3
	return if family_ == 1 then Ui.Autumn else Ui.Winter
end

export type Props = { [string]: any }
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

local SIZE: { [string]: { number } } = {
	tag = { 320, 92 },
	tag2 = { 320, 92 },
	chip = { 170, 76 },
	sign = { 900, 200 },
	panel = { 620, 640 },
	plank = { 440, 128 },
	cap = { 76, 76 },
	lock = { 116, 132 },
	bow = { 88, 128 },
	candle = { 96, 132 },
	flame = { 64, 96 },
	glow = { 128, 128 },
	smoke = { 96, 160 },
	lamp = { 72, 92 },
	brush = { 1024, 48 },
	dab = { 384, 176 },
	house = { 340, 214 },
	pane = { 28, 34 },
	rope = { 18, 64 },
	plate = { 420, 176 },
	label = { 340, 76 },
	disc = { 176, 176 },
	stud = { 72, 72 },
	cog = { 84, 84 },
	sky = { 960, 436 },
	sky1 = { 960, 436 },
	sky2 = { 960, 436 },
	rail = { 340, 40 },
}
-- a painted piece; scale = how much of its own size (default 1)
function Ui.picture(parent: Instance?, name: string, props: Props?, scale: number?, class: string?): any
	local s, k = SIZE[name] or { 100, 100 }, scale or 1
	local i = Ui.make(class or "ImageLabel", {
		Name = name,
		Size = UDim2.fromOffset(s[1] * k, s[2] * k),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	if i:IsA("ImageButton") then
		i.AutoButtonColor = false
	end
	for key, v in props or {} do
		i[key] = v
	end
	Painted.put(i, name)
	i.Parent = parent
	return i
end

function Ui.text(parent: Instance?, text: string, size: number, props: Props?): TextLabel
	local l = Ui.make("TextLabel", {
		Text = text,
		FontFace = if size >= 34 then Ui.Font else Ui.Small,
		TextSize = size,
		TextColor3 = Ui.Cream,
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}) :: any
	Ui.make("UIStroke", { Color = Ui.Ink, Thickness = math.max(1.2, size / 26), Transparency = 0.35 }, l)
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
Ui.Art = Art

return Ui
