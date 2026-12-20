--!strict
-- Shared UI tokens and widget builders. Mobile-first: buttons default to >= 56 px touch height.
local Players = game:GetService("Players")

local Ui = {}

Ui.Palette = {
	bg = Color3.fromRGB(22, 16, 38),
	panel = Color3.fromRGB(34, 24, 56),
	card = Color3.fromRGB(48, 35, 76),
	border = Color3.fromRGB(92, 72, 138),
	pink = Color3.fromRGB(255, 77, 148),
	gold = Color3.fromRGB(255, 209, 102),
	cyan = Color3.fromRGB(76, 228, 247),
	mint = Color3.fromRGB(82, 229, 161),
	orange = Color3.fromRGB(255, 145, 72),
	danger = Color3.fromRGB(255, 82, 92),
	text = Color3.fromRGB(248, 244, 255),
	muted = Color3.fromRGB(184, 170, 212),
	dim = Color3.fromRGB(120, 106, 152),
}

Ui.RarityColor = {
	Common = Color3.fromRGB(190, 190, 205),
	Rare = Color3.fromRGB(80, 175, 255),
	Epic = Color3.fromRGB(210, 110, 255),
	Legendary = Color3.fromRGB(255, 204, 70),
}

function Ui.gui(): ScreenGui
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui", 10) :: PlayerGui
	local existing = pg:FindFirstChild("ChaosChannelUI") :: ScreenGui?
	if existing then
		return existing
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "ChaosChannelUI"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = pg
	return sg
end

function Ui.corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
end

function Ui.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Ui.Palette.border
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0.25
	s.Parent = parent
end

function Ui.pad(parent: Instance, top: number, right: number?, bottom: number?, left: number?)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top)
	p.PaddingRight = UDim.new(0, right or top)
	p.PaddingBottom = UDim.new(0, bottom or top)
	p.PaddingLeft = UDim.new(0, left or right or top)
	p.Parent = parent
end

function Ui.frame(parent: Instance, size: UDim2, pos: UDim2?, color: Color3?, transparency: number?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos or UDim2.new()
	f.BackgroundColor3 = color or Ui.Palette.panel
	f.BackgroundTransparency = transparency or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function Ui.label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2?,
	textSize: number?,
	color: Color3?,
	font: Enum.Font?,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos or UDim2.new()
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = textSize or 16
	l.TextColor3 = color or Ui.Palette.text
	l.Font = font or Enum.Font.GothamBold
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = parent
	return l
end

function Ui.button(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2?,
	color: Color3?,
	onClick: (() -> ())?,
	textSize: number?
): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos or UDim2.new()
	b.BackgroundColor3 = color or Ui.Palette.pink
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = text
	b.TextSize = textSize or 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextWrapped = true
	Ui.corner(b, 12)
	b.Parent = parent
	if onClick then
		b.Activated:Connect(function()
			onClick()
		end)
	end
	return b
end

function Ui.list(parent: Instance, direction: Enum.FillDirection, gap: number, align: Enum.HorizontalAlignment?)
	local l = Instance.new("UIListLayout")
	l.FillDirection = direction
	l.Padding = UDim.new(0, gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.HorizontalAlignment = align or Enum.HorizontalAlignment.Left
	l.Parent = parent
	return l
end

function Ui.bar(parent: Instance, size: UDim2, pos: UDim2?, fillColor: Color3?): (Frame, Frame)
	local track = Ui.frame(parent, size, pos, Color3.fromRGB(16, 12, 28), 0.1)
	Ui.corner(track, 999)
	local fill = Ui.frame(track, UDim2.fromScale(0, 1), UDim2.new(), fillColor or Ui.Palette.gold, 0)
	Ui.corner(fill, 999)
	return track, fill
end

function Ui.formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local r = s % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%d:%02d", m, r)
end

return Ui
