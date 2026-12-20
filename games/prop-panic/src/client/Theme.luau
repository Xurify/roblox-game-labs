--!strict
-- Shared UI palette and builders for Prop Panic. Cozy-spooky toybox aesthetic,
-- mobile-first sizing (all interactive action targets >= 56 px).

local Theme = {}

Theme.Bg = Color3.fromRGB(22, 20, 32)
Theme.Panel = Color3.fromRGB(30, 27, 44)
Theme.Card = Color3.fromRGB(42, 38, 60)
Theme.CardHover = Color3.fromRGB(54, 48, 76)
Theme.Stroke = Color3.fromRGB(92, 82, 130)
Theme.Text = Color3.fromRGB(248, 245, 255)
Theme.Muted = Color3.fromRGB(182, 174, 208)

Theme.Accent = Color3.fromRGB(255, 196, 68) -- warm brass key gold
Theme.Cyan = Color3.fromRGB(72, 212, 248) -- disguise / morph
Theme.Green = Color3.fromRGB(88, 226, 138) -- rescue / owned / win
Theme.Red = Color3.fromRGB(248, 86, 98) -- hunter / radar / danger
Theme.Purple = Color3.fromRGB(172, 118, 255) -- ability / rare / rattle
Theme.DarkInk = Color3.fromRGB(24, 18, 32)

Theme.TitleFont = Enum.Font.FredokaOne
Theme.BodyFont = Enum.Font.GothamMedium
Theme.BoldFont = Enum.Font.GothamBold

function Theme.corner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
	return c
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Stroke
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0.25
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Theme.pad(parent: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = parent
	return p
end

function Theme.label(
	parent: Instance,
	text: string,
	size: number,
	color: Color3?,
	font: Enum.Font?,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color or Theme.Text
	l.Font = font or Theme.BodyFont
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = true
	l.Parent = parent
	return l
end

function Theme.button(
	parent: Instance,
	text: string,
	bg: Color3,
	textColor: Color3?,
	size: UDim2?,
	radius: number?
): TextButton
	local b = Instance.new("TextButton")
	b.Text = text
	b.BackgroundColor3 = bg
	b.TextColor3 = textColor or Theme.Text
	b.Font = Theme.TitleFont
	b.TextSize = 16
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	if size then
		b.Size = size
	end
	Theme.corner(b, radius or 12)
	Theme.stroke(b, Color3.fromRGB(255, 255, 255), 1.5, 0.72)
	b.Parent = parent
	return b
end

function Theme.formatClock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local m = math.floor(s / 60)
	local r = s % 60
	return string.format("%d:%02d", m, r)
end

function Theme.formatDuration(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 86400 then
		return string.format("%dd %dh", math.floor(s / 86400), math.floor((s % 86400) / 3600))
	elseif s >= 3600 then
		return string.format("%dh %dm", math.floor(s / 3600), math.floor((s % 3600) / 60))
	elseif s >= 60 then
		return string.format("%dm %ds", math.floor(s / 60), s % 60)
	end
	return string.format("%ds", s)
end

return Theme
