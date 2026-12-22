--!strict
-- The opening curtain: a dawn cloud bank with the hand-lettered name over it.
-- Self-contained (plain frames only) so it can stand before the rest of the game has arrived.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local C = Color3.fromRGB
local Curtain = {}

local FACE = Font.new("rbxasset://fonts/families/Fondamento.json")
local HULL = C(74, 40, 26)
local COPPER = C(176, 92, 48)
local EM = 100

-- Each letter, how far it advances the pen (in ems) and its hand-set tilt.
local WORD: { { any } } = {
	{ "C", 0.679, -5 },
	{ "l", 0.27, 2 },
	{ "o", 0.538, -2 },
	{ "u", 0.571, 2 },
	{ "d", 0.573, -1 },
	{ "w", 0.748, 1 },
	{ "r", 0.432, -2 },
	{ "\u{131}", 0.282, 0 },
	{ "g", 0.474, 2 },
	{ "h", 0.543, -1 },
	{ "t", 0.333, 4 },
}

local gui: ScreenGui? = nil
local banks: { { frame: Frame, depth: number, puffs: { { f: Frame, x: number, y: number, p: number } } } } = {}
local sky: Frame? = nil
local fades: { Frame } = {}
local logo: Frame? = nil
local logoScale: UIScale? = nil
local rope: Frame? = nil
local climber: Frame? = nil
local progress, shown = 0, 0
local lifted = false
local bob: { { g: GuiObject, y: number, p: number, a: number } } = {}
local conn: RBXScriptConnection? = nil

local function box(parent: Instance, size: UDim2, pos: UDim2, color: Color3?, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundTransparency = if color then 0 else 1
	f.BackgroundColor3 = color or Color3.new()
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	f.Parent = parent
	return f
end

local function round(f: Frame, r: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = f
end

local function wash(f: Instance, colors: { ColorSequenceKeypoint }, rotation: number?, alpha: NumberSequence?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(colors)
	g.Rotation = rotation or 90
	if alpha then
		g.Transparency = alpha
	end
	g.Parent = f
end

-- A little striped balloon with its basket, w by about 1.5w.
local function balloon(parent: Instance, w: number, pos: UDim2): Frame
	local holder = box(parent, UDim2.fromOffset(w, w * 1.5), pos)
	local U = UDim2.fromOffset
	for _, side in { -1, 1 } do
		local line = box(holder, U(math.max(1, w * 0.045), w * 0.42), U(w * (0.5 + side * 0.2), w * 1.1), HULL)
		line.Rotation = side * 22
	end
	local rim = box(holder, U(w * 1.12, w * 1.14), U(w * 0.5, w * 0.5), HULL)
	round(rim)
	local bag = box(holder, U(w, w * 1.02), U(w * 0.5, w * 0.5), C(255, 255, 255))
	round(bag)
	local red, cream = C(216, 65, 47), C(255, 240, 214)
	local keys = {}
	local n = 5
	for i = 0, n - 1 do
		local color = if i % 2 == 0 then red else cream
		table.insert(keys, ColorSequenceKeypoint.new(if i == 0 then 0 else i / n + 0.001, color))
		table.insert(keys, ColorSequenceKeypoint.new((i + 1) / n, color))
	end
	wash(bag, keys, 0)
	local shade = box(holder, U(w, w * 1.02), U(w * 0.5, w * 0.5), C(60, 26, 50))
	round(shade)
	wash(
		shade,
		{ ColorSequenceKeypoint.new(0, C(60, 26, 50)), ColorSequenceKeypoint.new(1, C(60, 26, 50)) },
		60,
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(1, 0.5),
		})
	)
	local shine = box(holder, U(w * 0.2, w * 0.3), U(w * 0.3, w * 0.28), C(255, 255, 255))
	shine.BackgroundTransparency = 0.45
	shine.Rotation = 30
	round(shine)
	local basket = box(holder, U(w * 0.36, w * 0.26), U(w * 0.5, w * 1.34), C(150, 88, 48))
	round(basket, UDim.new(0.25, 0))
	local edge = Instance.new("UIStroke")
	edge.Color = HULL
	edge.Thickness = math.max(1, w * 0.05)
	edge.Parent = basket
	return holder
end

local function glyph(
	parent: Instance,
	char: string,
	w: number,
	off: Vector2,
	color: Color3,
	z: number,
	edge: number?
): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FACE
	t.Text = char
	t.TextSize = EM
	t.TextColor3 = color
	t.Size = UDim2.fromOffset(w + 60, EM * 1.6)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.new(0.5, off.X, 0.5, off.Y)
	t.ZIndex = z
	if edge then
		local s = Instance.new("UIStroke")
		s.Color = color
		s.Thickness = edge
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = t
	end
	t.Parent = parent
	return t
end

local function letters(parent: ScreenGui)
	local total = 0
	for _, l in WORD do
		total += l[2] :: number * EM
	end
	local root = box(parent, UDim2.fromOffset(total, EM * 1.6), UDim2.fromScale(0.5, 0.24))
	root.ZIndex = 20
	local scale = Instance.new("UIScale")
	scale.Parent = root
	logo, logoScale = root, scale
	local x = 0
	for i, l in WORD do
		local char, w, tilt = l[1] :: string, l[2] :: number * EM, l[3] :: number
		local mid = x + w / 2
		x += w
		-- A gentle arc, as if painted along the curve of a hull.
		local bend = ((mid / total) - 0.5) * 2
		local y = EM * 0.8 + bend * bend * 11
		local cell = box(root, UDim2.fromOffset(w, EM * 1.6), UDim2.fromOffset(mid, y))
		cell.Rotation = tilt + bend * 4
		local soft = glyph(cell, char, w, Vector2.new(0, 11), C(52, 40, 84), 1, 4)
		soft.TextTransparency = 0.72
		local s = soft:FindFirstChildOfClass("UIStroke")
		if s then
			s.Transparency = 0.72
		end
		for d = 7, 1, -2 do
			glyph(cell, char, w, Vector2.new(0, d), HULL, 2, 4)
		end
		for d = 5, 1, -1 do
			glyph(cell, char, w, Vector2.new(0, d), COPPER, 3, 1)
		end
		local face = glyph(cell, char, w, Vector2.zero, C(255, 255, 255), 4, 0.8)
		local stops = {
			ColorSequenceKeypoint.new(0, C(255, 250, 232)),
			ColorSequenceKeypoint.new(0.42, C(255, 241, 208)),
			ColorSequenceKeypoint.new(0.62, C(255, 205, 128)),
			ColorSequenceKeypoint.new(1, C(243, 158, 76)),
		}
		wash(face, stops)
		local lip = face:FindFirstChildOfClass("UIStroke")
		if lip then
			lip.Color = C(255, 255, 255)
			wash(lip, stops)
		end
		if char == "\u{131}" then
			local b = balloon(root, 21, UDim2.fromOffset(mid + 1, EM * 0.45))
			b.ZIndex = 6
			table.insert(bob, { g = b :: GuiObject, y = EM * 0.45, p = 0, a = 2.4 })
		end
		table.insert(bob, { g = cell :: GuiObject, y = y, p = i * 0.55, a = 1.1 })
		local pop = Instance.new("UIScale")
		pop.Scale = 0.01
		pop.Parent = cell
		TweenService:Create(
			pop,
			TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.05 + i * 0.045),
			{ Scale = 1 }
		):Play()
	end
end

local function fit()
	local cam = Workspace.CurrentCamera
	local view = if cam then cam.ViewportSize else Vector2.new(1600, 900)
	if logoScale then
		logoScale.Scale = math.clamp(math.min(view.X / 1600, view.Y / 900) * 1.95, 0.7, 4)
	end
end

local function clouds(parent: ScreenGui)
	local rand = Random.new(11)
	-- Small curls are only light on a bigger cloud: they melt away toward the bottom.
	local sheen = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.25),
		NumberSequenceKeypoint.new(0.75, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	local rows: { { y: number, tint: Color3, low: Color3, r: number, n: number, depth: number } } = {
		{ y = 0.6, tint = C(240, 190, 182), low = C(198, 160, 190), r = 0.17, n = 13, depth = 0.5 },
		{ y = 0.72, tint = C(253, 214, 190), low = C(222, 180, 192), r = 0.2, n = 11, depth = 0.8 },
		{ y = 0.86, tint = C(255, 242, 222), low = C(238, 204, 200), r = 0.24, n = 10, depth = 1.2 },
	}
	for i, row in rows do
		local layer = box(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
		layer.ZIndex = 2 + i
		local puffs = {}
		local function puff(x: number, y: number, r: number, light: boolean)
			local f = box(layer, UDim2.fromScale(0, r * 2), UDim2.fromScale(x, y), C(255, 255, 255))
			local ratio = Instance.new("UIAspectRatioConstraint")
			ratio.DominantAxis = Enum.DominantAxis.Height
			ratio.AspectRatio = 1
			ratio.AspectType = Enum.AspectType.ScaleWithParentSize
			ratio.Parent = f
			f.Size = UDim2.fromScale(1, r * 2)
			round(f)
			wash(f, {
				ColorSequenceKeypoint.new(0, if light then row.tint:Lerp(C(255, 252, 244), 0.55) else row.tint),
				ColorSequenceKeypoint.new(0.55, row.low:Lerp(row.tint, 0.5)),
				ColorSequenceKeypoint.new(1, row.low),
			}, 78, if light then sheen else nil)
			table.insert(puffs, { f = f, x = x, y = y, p = rand:NextNumber(0, 6) })
		end
		for k = 0, row.n do
			local x = k / row.n + rand:NextNumber(-0.03, 0.03)
			local r = row.r * rand:NextNumber(0.6, 1.1)
			puff(x, row.y + r * 0.75, r, false)
			puff(x + rand:NextNumber(-0.05, 0.05), row.y + r * 0.5, r * rand:NextNumber(0.35, 0.55), true)
		end
		local floor = box(layer, UDim2.fromScale(1.2, 1), UDim2.fromScale(0.5, row.y + 0.72), row.low)
		floor.ZIndex = 0
		table.insert(banks, { frame = layer, depth = row.depth, puffs = puffs })
	end
end

function Curtain.open()
	if gui then
		return
	end
	local player = Players.LocalPlayer
	local home = player and player:WaitForChild("PlayerGui", 10)
	if not home then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Curtain"
	-- Paint under the notch too, or the cloud banks end in a hard edge on phones.
	g.ScreenInsets = Enum.ScreenInsets.None
	g.ClipToDeviceSafeArea = false
	g.ResetOnSpawn = false
	g.DisplayOrder = 200
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui = g
	local dawn = box(g, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), C(255, 255, 255))
	wash(dawn, {
		ColorSequenceKeypoint.new(0, C(104, 128, 176)),
		ColorSequenceKeypoint.new(0.28, C(176, 164, 196)),
		ColorSequenceKeypoint.new(0.5, C(252, 196, 170)),
		ColorSequenceKeypoint.new(0.66, C(255, 226, 184)),
		ColorSequenceKeypoint.new(1, C(255, 240, 214)),
	})
	sky = dawn
	for i = 1, 6 do
		local halo = box(g, UDim2.fromScale(1, 0.24 + i * 0.13), UDim2.fromScale(0.5, 0.56), C(255, 238, 190))
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.DominantAxis = Enum.DominantAxis.Height
		ratio.Parent = halo
		halo.BackgroundTransparency = if i == 1 then 0.25 else 0.9
		halo.ZIndex = 2
		round(halo)
		table.insert(fades, halo)
	end
	clouds(g)
	letters(g)
	-- Loading is a balloon being hauled along a line, not a bar.
	local line = box(g, UDim2.new(0.34, 0, 0, 40), UDim2.fromScale(0.5, 0.88))
	line.ZIndex = 21
	for i = 0, 22 do
		local dash = box(
			line,
			UDim2.new(0.028, 0, 0, 4),
			UDim2.new(i / 22, 0, 0.5, math.sin(i / 22 * math.pi) * 10),
			C(150, 88, 60)
		)
		round(dash)
		dash.BackgroundTransparency = 0.35
	end
	rope = line
	climber = balloon(line, 38, UDim2.new(0, 0, 0.5, -34))
	g.Parent = home
	fit()
	local cam = Workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
	local start = os.clock()
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - start
		for _, b in bob do
			b.g.Position = UDim2.fromOffset(b.g.Position.X.Offset, b.y + math.sin(t * 1.5 + b.p) * b.a)
		end
		if not lifted or t < 30 then
			for _, bank in banks do
				for _, p in bank.puffs do
					p.f.Position = UDim2.fromScale(
						p.x + math.sin(t * 0.16 + p.p) * 0.012 * bank.depth,
						p.y + math.sin(t * 0.5 + p.p) * 0.006 * bank.depth
					)
				end
			end
		end
		shown += (math.max(progress, math.min(0.9, t * 0.09)) - shown) * (1 - math.exp(-dt * 5))
		if climber then
			climber.Position = UDim2.new(shown, 0, 0.5, -34 + math.sin(shown * math.pi) * 10 + math.sin(t * 2) * 2)
			climber.Rotation = math.sin(t * 1.7) * 4
		end
	end)
end

-- Where the painted ship goes: between the cloud banks, which use ZIndex 3 to 5.
function Curtain.stage(): ScreenGui?
	return gui
end

function Curtain.progress(k: number)
	progress = math.clamp(k, 0, 1)
end

-- Rise out of the cloud bank: the layers sink past the camera, the name stays over the live world.
function Curtain.lift(seconds: number)
	if lifted or not gui then
		return
	end
	lifted = true
	if rope then
		rope:Destroy()
		rope, climber = nil, nil
	end
	for i, bank in banks do
		TweenService:Create(
			bank.frame,
			TweenInfo.new(
				seconds * (1.15 - i * 0.12),
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In,
				0,
				false,
				(3 - i) * 0.08
			),
			{ Position = UDim2.fromScale(0.5, 1.4 + bank.depth * 0.4) }
		):Play()
	end
	local info = TweenInfo.new(seconds * 0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	if sky then
		TweenService:Create(sky, info, { BackgroundTransparency = 1 }):Play()
	end
	for _, f in fades do
		TweenService:Create(f, info, { BackgroundTransparency = 1 }):Play()
	end
	task.delay(seconds * 1.4, function()
		for _, bank in banks do
			bank.frame:Destroy()
		end
		table.clear(banks)
	end)
end

-- The name sails off the top of the screen and the curtain is gone.
function Curtain.close()
	local g = gui
	if not g then
		return
	end
	gui = nil
	if logo then
		TweenService:Create(
			logo,
			TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.5, -0.3) }
		):Play()
	end
	task.delay(0.6, function()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		g:Destroy()
	end)
end

return Curtain
