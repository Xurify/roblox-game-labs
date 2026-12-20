--!strict
-- UI palette & primitive helpers (mobile-first: thumb buttons >= 56 px, warm brass/desert theme).
local Theme = {}

Theme.Bg = Color3.fromRGB(28, 22, 18)
Theme.Panel = Color3.fromRGB(38, 30, 24)
Theme.Card = Color3.fromRGB(52, 40, 31)
Theme.Brass = Color3.fromRGB(214, 162, 74)
Theme.Accent = Color3.fromRGB(255, 200, 92)
Theme.Text = Color3.fromRGB(246, 238, 224)
Theme.Muted = Color3.fromRGB(190, 174, 152)
Theme.Good = Color3.fromRGB(98, 212, 118)
Theme.Bad = Color3.fromRGB(232, 86, 78)
Theme.Warn = Color3.fromRGB(244, 158, 66)
Theme.Info = Color3.fromRGB(108, 192, 235)
Theme.Gold = Color3.fromRGB(255, 212, 92)

function Theme.corner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Brass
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

function Theme.frame(parent: Instance, name: string, size: UDim2, pos: UDim2, bg: Color3?, trans: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = bg or Theme.Panel
	f.BackgroundTransparency = trans or 0.08
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function Theme.label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	fontSize: number?,
	color: Color3?,
	font: Enum.Font?,
	align: Enum.TextXAlignment?
): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color or Theme.Text
	t.Font = font or Enum.Font.GothamBold
	t.TextSize = fontSize or 15
	t.TextXAlignment = align or Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.Parent = parent
	return t
end

function Theme.button(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	bg: Color3?,
	textColor: Color3?,
	fontSize: number?
): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg or Theme.Brass
	b.TextColor3 = textColor or Theme.Bg
	b.Font = Enum.Font.FredokaOne
	b.TextSize = fontSize or 17
	b.Text = text
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	Theme.corner(b, 10)
	b.Parent = parent
	return b
end

return Theme
