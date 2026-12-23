--!strict
-- The interface: brass and dark enamel, few words. Everything is drawn from frames and strokes.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Props = require(script.Parent.Props)

local Hud = {}
local c = Color3.fromRGB
local ENAMEL, DEEP, BRASS, PALE, CREAM =
	c(14, 48, 42), c(6, 22, 22), c(226, 168, 78), c(255, 222, 150), c(255, 244, 218)
local RED, GREEN = c(170, 22, 34), c(20, 116, 84)
local BOLD = Font.new("rbxasset://fonts/families/JosefinSans.json", Enum.FontWeight.Bold)

export type Item = { name: string, turn: number? }
local gui: ScreenGui? = nil
local k = 1 -- size of everything
Hud.touch = false

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class :: any) :: any
	for key, v in props do
		o[key] = v
	end
	o.Parent = parent
	return o
end
local function px(n: number): number
	return math.round(n * k)
end
local function round(o: GuiObject, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, px(r)) }, o)
end
local function rim(o: GuiObject, w: number, color: Color3?)
	local s = make("UIStroke", {
		Thickness = math.max(1.5, w * k),
		Color = Color3.new(1, 1, 1),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
	local base = color or BRASS
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, base:Lerp(PALE, 0.7)),
			ColorSequenceKeypoint.new(0.5, base),
			ColorSequenceKeypoint.new(1, base:Lerp(Color3.new(), 0.45)),
		}),
	}, s)
end
local function plate(
	parent: Instance,
	size: UDim2,
	at: UDim2,
	anchor: Vector2,
	r: number,
	color: Color3?,
	clear: number?
): Frame
	local f = make("Frame", {
		Size = size,
		Position = at,
		AnchorPoint = anchor,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = clear or 0.08,
		BorderSizePixel = 0,
	}, parent)
	local base = color or ENAMEL
	make(
		"UIGradient",
		{ Rotation = 90, Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.08), base:Lerp(DEEP, 0.55)) },
		f
	)
	round(f, r)
	rim(f, 3)
	return f
end
local function word(
	parent: Instance,
	text: string,
	size: number,
	at: UDim2,
	box: UDim2,
	color: Color3?,
	align: Enum.TextXAlignment?
): TextLabel
	local t = make("TextLabel", {
		Text = text,
		FontFace = BOLD,
		TextSize = px(size),
		TextColor3 = color or CREAM,
		BackgroundTransparency = 1,
		Position = at,
		Size = box,
		TextXAlignment = align or Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
	-- Josefin sits high in its line
	make("UIPadding", { PaddingTop = UDim.new(0, px(size * 0.16)) }, t)
	return t
end

-- A little stage with one thing on it.
local function icon(parent: Instance, props: Props.Set, item: Item)
	local view = make("ViewportFrame", {
		Size = UDim2.fromScale(0.92, 0.92),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Ambient = c(190, 170, 150),
		LightColor = c(255, 236, 200),
		LightDirection = Vector3.new(-1, -1.6, 1.4),
	}, parent)
	local m = props:put(item.name, CFrame.Angles(0, math.rad(item.turn or 25), 0), view)
	local box, size = m:GetBoundingBox()
	local cam = make("Camera", { FieldOfView = 20 }, view)
	local d = math.max(size.X, size.Y) / 2 / math.tan(math.rad(10)) * 1.18 + size.Z / 2
	cam.CFrame = CFrame.lookAt(box.Position + Vector3.new(0, d * 0.22, -d), box.Position)
	view.CurrentCamera = cam
end

function Hud.clear()
	if gui then
		gui:Destroy()
		gui = nil
	end
end
function Hud.open(): ScreenGui
	Hud.clear()
	local player = Players.LocalPlayer
	local g = make("ScreenGui", {
		Name = "Hud",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 10,
	}, player and player:WaitForChild("PlayerGui", 10))
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	Hud.touch = UserInputService.TouchEnabled
	local cam = workspace.CurrentCamera
	local h = if cam then cam.ViewportSize.Y else 900
	k = if h < 520 then 0.62 else math.clamp(h / 900, 0.8, 2)
	gui = g
	return g
end

-- What it is worth, top right.
function Hud.money(g: ScreenGui, amount: string)
	local f = plate(g, UDim2.fromOffset(px(188), px(62)), UDim2.new(1, -px(26), 0, px(24)), Vector2.new(1, 0), 31)
	local coin = make("Frame", {
		Size = UDim2.fromOffset(px(40), px(40)),
		Position = UDim2.new(0, px(11), 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = BRASS,
	}, f)
	round(coin, 20)
	rim(coin, 3, PALE)
	word(coin, "$", 28, UDim2.new(), UDim2.fromScale(1, 1), c(92, 48, 8))
	word(f, amount, 36, UDim2.fromOffset(px(58), 0), UDim2.new(1, -px(72), 1, 0), CREAM, Enum.TextXAlignment.Right)
end

-- One plain instruction, top middle.
function Hud.task(g: ScreenGui, text: string, width: number)
	local f = plate(g, UDim2.fromOffset(px(width), px(62)), UDim2.new(0.5, 0, 0, px(24)), Vector2.new(0.5, 0), 14)
	word(f, text, 34, UDim2.new(), UDim2.fromScale(1, 1))
end

-- What you carry, bottom middle. big = the one in your hands.
function Hud.bag(g: ScreenGui, props: Props.Set, items: { Item | false }, big: number?)
	local side, gap = 88, 14
	local w = #items * side + (#items - 1) * gap
	local row = make("Frame", {
		Size = UDim2.fromOffset(px(w), px(side)),
		Position = UDim2.new(0.5, 0, 1, -px(26)),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, g)
	for i, item in items do
		local on = i == big
		local f = plate(
			row,
			UDim2.fromOffset(px(side), px(side)),
			UDim2.fromOffset(px((i - 1) * (side + gap)), if on then -px(8) else 0),
			Vector2.zero,
			14,
			if on then c(150, 92, 26) else nil,
			if item then 0.08 else 0.5
		)
		if item then
			icon(f, props, item :: Item)
		end
	end
end

-- A key and a word, or a round thumb button on a phone.
function Hud.action(g: ScreenGui, key: string, text: string, at: UDim2?)
	if Hud.touch then
		return
	end
	local w = 74 + #text * 21
	local f = plate(g, UDim2.fromOffset(px(w), px(58)), at or UDim2.new(0.5, 0, 1, -px(146)), Vector2.new(0.5, 1), 14)
	local cap = make("Frame", {
		Size = UDim2.fromOffset(px(40), px(40)),
		Position = UDim2.new(0, px(10), 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = CREAM,
	}, f)
	round(cap, 9)
	word(cap, key, 27, UDim2.new(), UDim2.fromScale(1, 1), DEEP)
	word(f, text, 32, UDim2.fromOffset(px(56), 0), UDim2.new(1, -px(64), 1, 0))
end

-- Phone only: thumb stick ring and two round buttons. Sizes in points, never under 56.
function Hud.thumbs(g: ScreenGui, main: string, second: string?)
	if not Hud.touch then
		return
	end
	local ring = make("Frame", {
		Size = UDim2.fromOffset(118, 118),
		Position = UDim2.new(0, 34, 1, -28),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = DEEP,
		BackgroundTransparency = 0.6,
	}, g)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	rim(ring, 3)
	local knob = make("Frame", {
		Size = UDim2.fromOffset(52, 52),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = BRASS,
		BackgroundTransparency = 0.15,
	}, ring)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local function button(text: string, size: number, x: number, y: number, color: Color3)
		local b = make("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(size, size),
			Position = UDim2.new(1, -x, 1, -y),
			AnchorPoint = Vector2.new(1, 1),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.05,
		}, g)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
		rim(b, 5)
		word(b, text, size * 0.27 / k, UDim2.new(), UDim2.fromScale(1, 1))
	end
	button(main, 92, 26, 26, GREEN)
	if second then
		button(second, 72, 128, 22, RED)
	end
end

function Hud.play(g: ScreenGui)
	local b =
		plate(g, UDim2.fromOffset(px(300), px(96)), UDim2.new(0.5, 0, 1, -px(44)), Vector2.new(0.5, 1), 48, GREEN, 0)
	word(b, "Play", 56, UDim2.new(), UDim2.fromScale(1, 1))
end

-- The choice at the lift: two big buttons with an arrow up and an arrow down.
function Hud.choice(g: ScreenGui, keep: string, floor: string)
	for i, o in
		{
			{ name = "Home", note = keep, color = GREEN, turn = 0, x = -1 },
			{ name = "Deeper", note = floor, color = RED, turn = 180, x = 1 },
		}
	do
		local b = plate(
			g,
			UDim2.fromOffset(px(420), px(132)),
			UDim2.new(0.5, px(o.x * 226), 1, -px(34)),
			Vector2.new(0.5, 1),
			26,
			o.color,
			0
		)
		b.Name = "Choice" .. i
		local disc = make("Frame", {
			Size = UDim2.fromOffset(px(88), px(88)),
			Position = UDim2.new(0, px(20), 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = BRASS,
		}, b)
		round(disc, 44)
		rim(disc, 4, PALE)
		-- an arrow from three bars
		local arrow =
			make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = o.turn }, disc)
		for side = -1, 1, 2 do
			local bar = make("Frame", {
				Size = UDim2.fromScale(0.46, 0.15),
				Position = UDim2.fromScale(0.5 + side * 0.145, 0.42),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Rotation = side * 45,
				BackgroundColor3 = DEEP,
				BorderSizePixel = 0,
			}, arrow)
			round(bar, 3)
		end
		local stem = make("Frame", {
			Size = UDim2.fromScale(0.15, 0.48),
			Position = UDim2.fromScale(0.5, 0.56),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = DEEP,
			BorderSizePixel = 0,
		}, arrow)
		round(stem, 3)
		word(
			b,
			o.name,
			54,
			UDim2.fromOffset(px(126), px(16)),
			UDim2.new(1, -px(140), 0, px(58)),
			CREAM,
			Enum.TextXAlignment.Left
		)
		word(
			b,
			o.note,
			32,
			UDim2.fromOffset(px(126), px(74)),
			UDim2.new(1, -px(140), 0, px(40)),
			PALE,
			Enum.TextXAlignment.Left
		)
	end
end

return Hud
