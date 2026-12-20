--!strict
-- Shared mobile-first UI primitives and scrapyard industrial palette.
local UiKit = {}

UiKit.Colors = {
	Bg = Color3.fromRGB(18, 21, 28),
	Panel = Color3.fromRGB(26, 31, 40),
	Card = Color3.fromRGB(35, 42, 54),
	Border = Color3.fromRGB(64, 74, 92),
	Text = Color3.fromRGB(242, 245, 250),
	Muted = Color3.fromRGB(168, 178, 196),
	Amber = Color3.fromRGB(255, 176, 48),
	Cyan = Color3.fromRGB(70, 210, 255),
	Green = Color3.fromRGB(80, 220, 130),
	Red = Color3.fromRGB(240, 82, 82),
	Purple = Color3.fromRGB(186, 118, 255),
	Gold = Color3.fromRGB(255, 214, 76),
	DarkText = Color3.fromRGB(18, 20, 26),
}

function UiKit.corner(parent: GuiObject, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

function UiKit.stroke(parent: GuiObject, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or UiKit.Colors.Border
	s.Thickness = thickness or 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UiKit.pad(parent: GuiObject, all: number, horiz: number?): UIPadding
	local p = Instance.new("UIPadding")
	local h = horiz or all
	p.PaddingTop = UDim.new(0, all)
	p.PaddingBottom = UDim.new(0, all)
	p.PaddingLeft = UDim.new(0, h)
	p.PaddingRight = UDim.new(0, h)
	p.Parent = parent
	return p
end

function UiKit.frame(props: {
	name: string?,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	color: Color3?,
	alpha: number?,
	radius: number?,
	stroke: Color3?,
	parent: Instance,
}): Frame
	local f = Instance.new("Frame")
	f.Name = props.name or "Frame"
	f.Size = props.size
	f.Position = props.pos or UDim2.new()
	f.AnchorPoint = props.anchor or Vector2.zero
	f.BackgroundColor3 = props.color or UiKit.Colors.Panel
	f.BackgroundTransparency = props.alpha or 0.08
	f.BorderSizePixel = 0
	if props.radius ~= 0 then
		UiKit.corner(f, props.radius or 10)
	end
	if props.stroke then
		UiKit.stroke(f, props.stroke, 1.5)
	end
	f.Parent = props.parent
	return f
end

function UiKit.label(props: {
	name: string?,
	text: string,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	color: Color3?,
	font: Enum.Font?,
	textSize: number?,
	scaled: boolean?,
	alignX: Enum.TextXAlignment?,
	alignY: Enum.TextYAlignment?,
	wrap: boolean?,
	parent: Instance,
}): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = props.name or "Label"
	l.BackgroundTransparency = 1
	l.Size = props.size
	l.Position = props.pos or UDim2.new()
	l.AnchorPoint = props.anchor or Vector2.zero
	l.Text = props.text
	l.TextColor3 = props.color or UiKit.Colors.Text
	l.Font = props.font or Enum.Font.GothamBold
	l.TextSize = props.textSize or 16
	l.TextScaled = props.scaled == true
	l.TextXAlignment = props.alignX or Enum.TextXAlignment.Center
	l.TextYAlignment = props.alignY or Enum.TextYAlignment.Center
	l.TextWrapped = props.wrap == true
	l.Parent = props.parent
	return l
end

function UiKit.button(props: {
	name: string?,
	text: string,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	color: Color3?,
	textColor: Color3?,
	textSize: number?,
	radius: number?,
	stroke: Color3?,
	parent: Instance,
	onClick: (() -> ())?,
}): TextButton
	local b = Instance.new("TextButton")
	b.Name = props.name or "Button"
	b.Size = props.size
	b.Position = props.pos or UDim2.new()
	b.AnchorPoint = props.anchor or Vector2.zero
	b.BackgroundColor3 = props.color or UiKit.Colors.Card
	b.TextColor3 = props.textColor or UiKit.Colors.Text
	b.Font = Enum.Font.GothamBold
	b.TextSize = props.textSize or 16
	b.Text = props.text
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	UiKit.corner(b, props.radius or 10)
	if props.stroke then
		UiKit.stroke(b, props.stroke, 1.5)
	end
	if props.onClick then
		local click = props.onClick
		b.Activated:Connect(function()
			click()
		end)
	end
	b.Parent = props.parent
	return b
end

return UiKit
