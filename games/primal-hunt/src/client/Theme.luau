--!strict
-- Shared visual palette and UI construction helpers (mobile-first, >=56 px touch targets).

local Theme = {
	Bg = Color3.fromRGB(16, 15, 20),
	Panel = Color3.fromRGB(24, 22, 30),
	Card = Color3.fromRGB(34, 31, 42),
	Border = Color3.fromRGB(72, 66, 86),
	Text = Color3.fromRGB(244, 240, 232),
	Muted = Color3.fromRGB(172, 166, 180),
	Amber = Color3.fromRGB(255, 162, 52),
	Crimson = Color3.fromRGB(245, 78, 68),
	Teal = Color3.fromRGB(78, 226, 218),
	Green = Color3.fromRGB(92, 228, 128),
	Blue = Color3.fromRGB(96, 174, 255),
	Purple = Color3.fromRGB(186, 114, 255),
	Gold = Color3.fromRGB(255, 212, 82),
}

function Theme.corner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Border
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0.25
	s.Parent = parent
	return s
end

function Theme.label(props: { [string]: any }, parent: Instance): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = if props.BgTrans ~= nil then props.BgTrans :: number else 1
	lbl.BackgroundColor3 = props.Bg or Theme.Panel
	lbl.BorderSizePixel = 0
	lbl.Font = props.Font or Enum.Font.GothamBold
	lbl.Text = props.Text or ""
	lbl.TextColor3 = props.Color or Theme.Text
	lbl.TextSize = props.TextSize or 16
	lbl.TextXAlignment = props.AlignX or Enum.TextXAlignment.Left
	lbl.TextYAlignment = props.AlignY or Enum.TextYAlignment.Center
	lbl.TextWrapped = if props.Wrap ~= nil then props.Wrap :: boolean else true
	lbl.Size = props.Size or UDim2.new(1, 0, 0, 24)
	lbl.Position = props.Pos or UDim2.fromOffset(0, 0)
	lbl.AnchorPoint = props.Anchor or Vector2.zero
	lbl.Parent = parent
	return lbl
end

function Theme.button(props: { [string]: any }, parent: Instance): TextButton
	local btn = Instance.new("TextButton")
	btn.AutoButtonColor = true
	btn.BorderSizePixel = 0
	btn.BackgroundColor3 = props.Bg or Theme.Card
	btn.BackgroundTransparency = props.BgTrans or 0.06
	btn.Font = props.Font or Enum.Font.GothamBold
	btn.Text = props.Text or ""
	btn.TextColor3 = props.Color or Theme.Text
	btn.TextSize = props.TextSize or 15
	btn.TextWrapped = true
	btn.Size = props.Size or UDim2.fromOffset(120, 56)
	btn.Position = props.Pos or UDim2.fromOffset(0, 0)
	btn.AnchorPoint = props.Anchor or Vector2.zero
	btn.Name = props.Name or "Button"
	btn.Parent = parent
	Theme.corner(btn, props.Radius or 10)
	Theme.stroke(btn, props.Stroke or Theme.Border, props.StrokeThick or 1.5, 0.25)
	return btn
end

function Theme.toColor3(rgb: { number }?): Color3
	if rgb == nil then
		return Theme.Amber
	end
	return Color3.new(rgb[1] or 1, rgb[2] or 1, rgb[3] or 1)
end

return Theme
