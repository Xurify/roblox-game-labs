--!strict
-- Shared client palette, element colors and UI constructors (mobile-first, >= 56px touch targets).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared", 10)
local ReactionData = require(ReplicatedStorage.Shared.Sim.ReactionData)

local Theme = {}

Theme.Bg = Color3.fromRGB(16, 20, 30)
Theme.Panel = Color3.fromRGB(22, 28, 42)
Theme.Card = Color3.fromRGB(30, 38, 56)
Theme.CardAlt = Color3.fromRGB(38, 48, 70)
Theme.Stroke = Color3.fromRGB(70, 86, 118)
Theme.Text = Color3.fromRGB(242, 246, 255)
Theme.SubText = Color3.fromRGB(170, 184, 210)
Theme.Accent = Color3.fromRGB(90, 215, 255)
Theme.Gold = Color3.fromRGB(255, 208, 86)
Theme.Green = Color3.fromRGB(98, 224, 134)
Theme.Red = Color3.fromRGB(245, 92, 92)
Theme.Purple = Color3.fromRGB(178, 126, 255)
Theme.Orange = Color3.fromRGB(255, 146, 70)

Theme.AuraColors = {
	Fire = Color3.fromRGB(255, 110, 40),
	Frost = Color3.fromRGB(120, 210, 255),
	Storm = Color3.fromRGB(190, 140, 255),
	Toxic = Color3.fromRGB(120, 230, 70),
	Wind = Color3.fromRGB(210, 245, 235),
	Stone = Color3.fromRGB(180, 140, 100),
	Frozen = Color3.fromRGB(140, 235, 255),
	Wet = Color3.fromRGB(70, 165, 255),
} :: { [string]: Color3 }

Theme.RarityColors = {
	Common = Color3.fromRGB(180, 195, 215),
	Rare = Color3.fromRGB(90, 185, 255),
	Epic = Color3.fromRGB(195, 115, 255),
	Mythic = Color3.fromRGB(255, 196, 64),
} :: { [string]: Color3 }

function Theme.rgb(t: { number }?): Color3
	if t and #t >= 3 then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return Theme.Accent
end

function Theme.elementColor(element: string?): Color3
	if not element or element == "" then
		return Theme.Accent
	end
	local aura = Theme.AuraColors[element]
	if aura then
		return aura
	end
	local raw = ReactionData.ElementColor[element]
	if raw then
		return Color3.fromRGB(raw[1], raw[2], raw[3])
	end
	return Theme.Accent
end

function Theme.corner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Stroke
	s.Thickness = thickness or 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Theme.pad(parent: Instance, px: number): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = parent
	return p
end

function Theme.frame(props: {
	name: string?,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	bg: Color3?,
	alpha: number?,
	radius: number?,
	stroke: Color3?,
	parent: Instance?,
}): Frame
	local f = Instance.new("Frame")
	f.Name = props.name or "Frame"
	f.Size = props.size
	if props.pos then
		f.Position = props.pos
	end
	if props.anchor then
		f.AnchorPoint = props.anchor
	end
	f.BackgroundColor3 = props.bg or Theme.Panel
	f.BackgroundTransparency = props.alpha or 0.1
	f.BorderSizePixel = 0
	if props.radius ~= 0 then
		Theme.corner(f, props.radius or 10)
	end
	if props.stroke then
		Theme.stroke(f, props.stroke, 1.5)
	end
	if props.parent then
		f.Parent = props.parent
	end
	return f
end

function Theme.label(props: {
	name: string?,
	text: string,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	color: Color3?,
	font: Enum.Font?,
	textSize: number?,
	alignX: Enum.TextXAlignment?,
	wrap: boolean?,
	scaled: boolean?,
	parent: Instance?,
}): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = props.name or "Label"
	l.Text = props.text
	l.Size = props.size
	if props.pos then
		l.Position = props.pos
	end
	if props.anchor then
		l.AnchorPoint = props.anchor
	end
	l.BackgroundTransparency = 1
	l.TextColor3 = props.color or Theme.Text
	l.Font = props.font or Enum.Font.GothamBold
	l.TextSize = props.textSize or 15
	l.TextXAlignment = props.alignX or Enum.TextXAlignment.Left
	l.TextWrapped = props.wrap == true
	l.TextScaled = props.scaled == true
	if props.parent then
		l.Parent = props.parent
	end
	return l
end

function Theme.button(props: {
	name: string?,
	text: string,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	bg: Color3?,
	color: Color3?,
	textSize: number?,
	radius: number?,
	stroke: Color3?,
	parent: Instance?,
	onClick: (() -> ())?,
}): TextButton
	local b = Instance.new("TextButton")
	b.Name = props.name or "Button"
	b.Text = props.text
	b.Size = props.size
	if props.pos then
		b.Position = props.pos
	end
	if props.anchor then
		b.AnchorPoint = props.anchor
	end
	b.BackgroundColor3 = props.bg or Theme.CardAlt
	b.TextColor3 = props.color or Theme.Text
	b.Font = Enum.Font.GothamBold
	b.TextSize = props.textSize or 15
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	Theme.corner(b, props.radius or 10)
	if props.stroke then
		Theme.stroke(b, props.stroke, 1.5)
	end
	if props.parent then
		b.Parent = props.parent
	end
	if props.onClick then
		local cb = props.onClick
		b.Activated:Connect(function()
			cb()
		end)
	end
	return b
end

function Theme.formatDuration(seconds: number): string
	local s = math.max(0, math.floor(seconds + 0.5))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local rem = s % 60
	if h >= 24 then
		local d = math.floor(h / 24)
		return `{d}d {h % 24}h`
	elseif h > 0 then
		return `{h}h {m}m`
	elseif m > 0 then
		return string.format("%d:%02d", m, rem)
	else
		return `{rem}s`
	end
end

return Theme
