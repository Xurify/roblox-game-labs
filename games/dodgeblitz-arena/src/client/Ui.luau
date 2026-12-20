--!strict
-- Shared UI helpers and palette for code-built, mobile-first interfaces.
local Ui = {}

Ui.Palette = {
	bg = Color3.fromRGB(18, 22, 34),
	panel = Color3.fromRGB(28, 34, 52),
	card = Color3.fromRGB(38, 46, 68),
	line = Color3.fromRGB(72, 86, 122),
	text = Color3.fromRGB(244, 246, 255),
	muted = Color3.fromRGB(172, 184, 214),
	accent = Color3.fromRGB(255, 118, 68),
	gold = Color3.fromRGB(255, 214, 82),
	blue = Color3.fromRGB(78, 162, 255),
	green = Color3.fromRGB(92, 226, 138),
	purple = Color3.fromRGB(178, 112, 255),
	red = Color3.fromRGB(242, 78, 86),
}

function Ui.corner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

function Ui.stroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Ui.Palette.line
	s.Thickness = thickness or 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Ui.pad(parent: Instance, amount: number): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, amount)
	p.PaddingBottom = UDim.new(0, amount)
	p.PaddingLeft = UDim.new(0, amount)
	p.PaddingRight = UDim.new(0, amount)
	p.Parent = parent
	return p
end

function Ui.frame(props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Ui.Palette.panel
	f.BorderSizePixel = 0
	for k, v in props do
		if k ~= "Parent" then
			(f :: any)[k] = v
		end
	end
	if props.Parent then
		f.Parent = props.Parent
	end
	return f
end

function Ui.label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Ui.Palette.text
	l.TextSize = 15
	l.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do
		if k ~= "Parent" then
			(l :: any)[k] = v
		end
	end
	if props.Parent then
		l.Parent = props.Parent
	end
	return l
end

function Ui.button(props: { [string]: any }): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = Ui.Palette.accent
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBlack
	b.TextColor3 = Ui.Palette.text
	b.TextSize = 15
	b.AutoButtonColor = true
	for k, v in props do
		if k ~= "Parent" then
			(b :: any)[k] = v
		end
	end
	Ui.corner(b, 10)
	if props.Parent then
		b.Parent = props.Parent
	end
	return b
end

function Ui.bar(parent: Instance, size: UDim2, pos: UDim2, color: Color3): (Frame, Frame)
	local bg = Ui.frame({
		Size = size,
		Position = pos,
		BackgroundColor3 = Color3.fromRGB(16, 18, 28),
		Parent = parent,
	})
	Ui.corner(bg, 6)
	local fill = Ui.frame({
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = color,
		Parent = bg,
	})
	Ui.corner(fill, 6)
	return bg, fill
end

function Ui.formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local rem = s % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%d:%02d", m, rem)
end

function Ui.color(rgb: { number }?): Color3
	if not rgb then
		return Ui.Palette.accent
	end
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function Ui.screen(playerGui: PlayerGui, name: string, order: number): ScreenGui
	local sg = Instance.new("ScreenGui")
	sg.Name = name
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = order
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = playerGui
	return sg
end

return Ui
