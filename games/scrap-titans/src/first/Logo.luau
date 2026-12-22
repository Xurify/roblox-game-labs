--!strict
-- The name of the game, drawn as parts still on their sprue. Lives in ReplicatedFirst so the box lid
-- can show it on the very first frame; the title screen uses the same lettering.
local TweenService = game:GetService("TweenService")

local Logo = {}
local rgb = Color3.fromRGB
local INK = rgb(27, 27, 32)

local FACE =
	Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
local WIDE: { [string]: number } = { S = 0.74, C = 0.77, R = 0.79, A = 0.86, P = 0.77, T = 0.72, I = 0.4, N = 0.85 }

export type Mark = { root: Frame, letters: { TextLabel }, gates: { Frame } }

local function bar(parent: Instance, x: number, y: number, w: number, h: number, z: number, color: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = z
	f.Parent = parent
	local g = Instance.new("UIGradient")
	g.Rotation = if w > h then 90 else 0
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.45, rgb(214, 214, 214)),
		ColorSequenceKeypoint.new(1, rgb(120, 120, 130)),
	})
	g.Parent = f
	local s = Instance.new("UIStroke")
	s.Thickness = 5
	s.Color = INK
	s.Parent = f
	return f
end

-- A 1000 x 430 design. Put a UIScale on root to size it.
function Logo.build(parent: Instance): Mark
	local root = Instance.new("Frame")
	root.Name = "Logo"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(1000, 430)
	root.Rotation = -4
	root.Parent = parent
	local plastic = rgb(176, 184, 198)
	-- the runner
	bar(root, 20, 0, 960, 20, 1, plastic)
	bar(root, 20, 410, 960, 20, 1, plastic)
	bar(root, 20, 0, 20, 430, 1, plastic)
	bar(root, 960, 0, 20, 430, 1, plastic)
	bar(root, 20, 206, 960, 16, 1, plastic)
	local letters: { TextLabel } = {}
	local gates: { Frame } = {}
	local function line(word: string, y: number, px: number, top: Color3, low: Color3)
		local total = 0
		for i = 1, #word do
			total += WIDE[string.sub(word, i, i)] * px
		end
		local x = 500 - total / 2
		for i = 1, #word do
			local ch = string.sub(word, i, i)
			local w = WIDE[ch] * px
			table.insert(gates, bar(root, x + w / 2 - 6, y - 16, 12, 60, 2, plastic))
			table.insert(gates, bar(root, x + w / 2 - 8, y + px * 0.72, 12, 60, 2, plastic))
			local t = Instance.new("TextLabel")
			t.Name = ch
			t.BackgroundTransparency = 1
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.fromOffset(x + w / 2, y + px * 0.5)
			t.Size = UDim2.fromOffset(px * 0.7, px * 0.65)
			t.Text = ch
			t.FontFace = FACE
			-- The engine caps TextSize at 100, so letters are set at half size and doubled by a UIScale.
			t.TextSize = px * 0.56
			local twice = Instance.new("UIScale")
			twice.Scale = 2
			twice.Parent = t
			t.TextColor3 = Color3.new(1, 1, 1)
			t.ZIndex = 4
			local g = Instance.new("UIGradient")
			g.Rotation = 90
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, top),
				ColorSequenceKeypoint.new(0.5, top),
				ColorSequenceKeypoint.new(0.52, low),
				ColorSequenceKeypoint.new(1, low),
			})
			g.Parent = t
			local s = Instance.new("UIStroke")
			s.Thickness = px * 0.0325
			s.Color = INK
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = t
			-- hard second shadow
			local d = t:Clone()
			d.Name = "Shade"
			d.ZIndex = 3
			d.TextColor3 = INK
			local dg = d:FindFirstChildWhichIsA("UIGradient")
			if dg then
				dg:Destroy()
			end
			d.Position += UDim2.fromOffset(px * 0.05, px * 0.09)
			d.Parent = root
			t.Parent = root
			table.insert(letters, t)
			x += w
		end
	end
	line("SCRAP", 26, 176, rgb(255, 214, 66), rgb(255, 150, 32))
	line("TITANS", 230, 172, rgb(255, 255, 255), rgb(176, 206, 255))
	return { root = root, letters = letters, gates = gates }
end

-- Gates snip away and every letter jumps as it comes free.
function Logo.snap(m: Mark, onCut: (() -> ())?)
	for i, t in m.letters do
		task.delay(i * 0.055, function()
			if not t.Parent then
				return
			end
			for _, g in { m.gates[i * 2 - 1], m.gates[i * 2] } do
				TweenService:Create(g, TweenInfo.new(0.12), { Size = UDim2.fromOffset(12, 14) }):Play()
			end
			local home = t.Position
			t.Position = home - UDim2.fromOffset(0, 26)
			t.Rotation = if i % 2 == 0 then 7 else -7
			TweenService:Create(
				t,
				TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Position = home, Rotation = 0 }
			):Play()
			if onCut then
				onCut()
			end
		end)
	end
end

return Logo
