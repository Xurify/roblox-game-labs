--!strict
-- Small UI kit: theme, thumb-sized buttons (>= 56 px), panels and text helpers.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UI = {}

UI.C = {
	bg = Color3.fromRGB(24, 20, 18),
	panel = Color3.fromRGB(38, 32, 28),
	panel2 = Color3.fromRGB(54, 45, 38),
	line = Color3.fromRGB(110, 86, 60),
	text = Color3.fromRGB(245, 236, 222),
	dim = Color3.fromRGB(170, 156, 138),
	accent = Color3.fromRGB(255, 140, 40),
	good = Color3.fromRGB(110, 220, 120),
	bad = Color3.fromRGB(240, 80, 70),
	info = Color3.fromRGB(120, 190, 255),
	rare = Color3.fromRGB(200, 120, 255),
	fever = Color3.fromRGB(255, 90, 40),
	gold = Color3.fromRGB(255, 205, 70),
}

UI.MinTap = 56

local gui: PlayerGui? = nil
function UI.playerGui(): PlayerGui
	if gui then
		return gui
	end
	local lp = Players.LocalPlayer
	local pg = lp:WaitForChild("PlayerGui", 10)
	assert(pg and pg:IsA("PlayerGui"), "PlayerGui missing")
	gui = pg
	return pg
end

function UI.screen(name: string, order: number): ScreenGui
	local s = Instance.new("ScreenGui")
	s.Name = name
	s.ResetOnSpawn = false
	s.DisplayOrder = order
	s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	s.Parent = UI.playerGui()
	return s
end

function UI.corner(inst: Instance, r: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = inst
	return c
end

function UI.stroke(inst: Instance, color: Color3?, thick: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or UI.C.line
	s.Thickness = thick or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

function UI.pad(inst: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.Parent = inst
end

function UI.list(inst: Instance, horizontal: boolean?, gap: number?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	l.Padding = UDim.new(0, gap or 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = inst
	return l
end

function UI.frame(parent: Instance, size: UDim2, pos: UDim2?, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos or UDim2.new()
	f.BackgroundColor3 = color or UI.C.panel
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function UI.text(parent: Instance, text: string, size: number, color: Color3?, bold: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextSize = size
	t.Font = if bold then Enum.Font.GothamBlack else Enum.Font.GothamMedium
	t.TextColor3 = color or UI.C.text
	t.TextWrapped = true
	t.Size = UDim2.new(1, 0, 0, size + 6)
	t.Parent = parent
	return t
end

-- Press feedback: shrink on press, spring back.
local function pressFx(b: GuiButton)
	local scale = Instance.new("UIScale")
	scale.Parent = b
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
end

function UI.button(parent: Instance, text: string, onClick: () -> (), color: Color3?, size: UDim2?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size or UDim2.new(1, 0, 0, UI.MinTap)
	b.BackgroundColor3 = color or UI.C.panel2
	b.AutoButtonColor = true
	b.Text = text
	b.TextColor3 = UI.C.text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	b.TextWrapped = true
	b.BorderSizePixel = 0
	b.Parent = parent
	UI.corner(b, 12)
	UI.stroke(b, Color3.new(0, 0, 0), 2).Transparency = 0.5
	pressFx(b)
	b.Activated:Connect(function()
		onClick()
	end)
	return b
end

function UI.round(parent: Instance, text: string, px: number, color: Color3, onDown: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(px, px)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.1
	b.Text = text
	b.TextColor3 = UI.C.text
	b.Font = Enum.Font.GothamBlack
	b.TextSize = math.floor(px / 5)
	b.AutoButtonColor = false
	b.Parent = parent
	UI.corner(b, px)
	UI.stroke(b, Color3.new(1, 1, 1), 3).Transparency = 0.4
	pressFx(b)
	b.MouseButton1Down:Connect(function()
		onDown()
	end)
	return b
end

function UI.viewport(): Vector2
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end

function UI.small(): boolean
	local v = UI.viewport()
	return math.min(v.X, v.Y) < 500
end

function UI.clear(inst: Instance)
	for _, c in inst:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") then
			c:Destroy()
		end
	end
end

function UI.fmtTime(secs: number): string
	secs = math.max(0, math.floor(secs))
	local h = secs // 3600
	local m = (secs % 3600) // 60
	local s = secs % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%d:%02d", m, s)
end

function UI.rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

return UI
