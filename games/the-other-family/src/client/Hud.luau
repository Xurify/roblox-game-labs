--!strict
--[[ What is on the screen while you play: score and time on top, the hand (dot, ring of quiet, what E does) in the middle,
three flames for your nerves at the bottom. How strong a fright was pops up above the hand. ]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Input = require(script.Parent.Input)
local Ui = require(script.Parent.Ui)

local Hud = {}

local gui = Ui.screen("Hud", 5)
gui.Enabled = false
local V2 = Vector2.new

-- ---------------------------------------------------------------- score and time
local top = Ui.make(
	"Frame",
	{ Name = "Top", Size = UDim2.fromOffset(360, 90), AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18) },
	gui
)
local ours = Ui.text(top, "0", 62, { Name = "Ours", FontFace = Ui.Number, Position = UDim2.new(0.5, -100, 0, 34) })
local theirs = Ui.text(top, "0", 62, { Name = "Theirs", FontFace = Ui.Number, Position = UDim2.new(0.5, 100, 0, 34) })
local clock = Ui.text(top, "4:30", 30, { Name = "Clock", Position = UDim2.new(0.5, 0, 0, 34) })
local level = Ui.text(top, "", 25, { Name = "Level", Position = UDim2.new(0.5, 0, 0, 65), TextTransparency = 0.1 })
function Hud.level(n: number)
	level.Text = "Level " .. n
end
local goal = Ui.text(top, "", 27, { Name = "Goal", Position = UDim2.new(0.5, 0, 0, 100), TextTransparency = 1 })
local goalStroke = goal:FindFirstChildOfClass("UIStroke") :: UIStroke
goalStroke.Transparency = 1

function Hud.goal(text: string, seconds: number)
	goal.Text = text
	Ui.tween(goal, 0.4, { TextTransparency = 0 })
	Ui.tween(goalStroke, 0.4, { Transparency = 0.25 })
	task.delay(seconds, function()
		if goal.Text == text then
			Ui.tween(goal, 0.8, { TextTransparency = 1 })
			Ui.tween(goalStroke, 0.8, { Transparency = 1 })
		end
	end)
end

local family = 1
local function pop(l: TextLabel)
	local s = (l:FindFirstChildOfClass("UIScale") or Ui.make("UIScale", {}, l)) :: UIScale
	s.Scale = 1.7
	Ui.tween(s, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
end
function Hud.score(a: number, b: number, by: number?)
	local us, them = a, b
	if family == 2 then
		us, them = b, a
	end
	ours.Text, theirs.Text = tostring(us), tostring(them)
	if by then
		pop(if by == family then ours else theirs)
	end
end
local shownTime = -1
function Hud.time(left: number)
	local s = math.max(0, math.ceil(left))
	if s ~= shownTime then
		shownTime = s
		clock.Text = string.format("%d:%02d", s // 60, s % 60)
		clock.TextColor3 = if s <= 20 then Ui.Gold else Ui.Cream
	end
end

-- ---------------------------------------------------------------- the hand
local TICKS = 24
local hand = Ui.make(
	"Frame",
	{ Name = "Hand", Size = UDim2.fromOffset(80, 80), AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) },
	gui
)
local dot = Ui.make("Frame", {
	Name = "Dot",
	Size = UDim2.fromOffset(8, 8),
	AnchorPoint = V2(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Ui.Cream,
	BackgroundTransparency = 0.1,
}, hand)
Ui.round(dot, 8)
local ticks: { Frame } = {}
for i = 1, TICKS do
	local a = (i - 0.5) / TICKS * math.pi * 2
	local f = Ui.make("Frame", {
		Size = UDim2.fromOffset(4, 9),
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.new(0.5, math.sin(a) * 32, 0.5, -math.cos(a) * 32),
		Rotation = math.deg(a),
		BackgroundColor3 = Ui.Cream,
		BackgroundTransparency = 0.8,
	}, hand) :: Frame
	Ui.round(f, 2)
	ticks[i] = f
end
local quietWord =
	Ui.text(hand, "Quiet", 25, { Name = "Quiet", Position = UDim2.new(0.5, 0, 0, -11), TextTransparency = 0.15 })
local prompt = Ui.make("Frame", {
	Name = "Prompt",
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.fromOffset(0, 46),
	AnchorPoint = V2(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 92),
}, hand)
Ui.make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 12),
}, prompt)
local cap = Ui.make("TextLabel", {
	Text = "E",
	FontFace = Ui.Font,
	TextSize = 27,
	TextColor3 = Ui.Ink,
	BackgroundColor3 = Ui.Cream,
	BackgroundTransparency = 0,
	Size = UDim2.fromOffset(44, 44),
}, prompt)
Ui.round(cap, 9)
local verb = Ui.text(prompt, "Rock", 32, { AnchorPoint = V2(0, 0) })

local lit = -1
function Hud.quiet(q: number, word: boolean, on: boolean) -- 0 to 1; on = false: you are outside
	hand.Visible = on
	local n = math.floor(q * TICKS + 0.001)
	quietWord.Visible = word
	if n == lit then
		return
	end
	for i, f in ticks do
		f.BackgroundTransparency = if i <= n then 0.05 else 0.8
		f.BackgroundColor3 = if n >= TICKS then Ui.Gold else Ui.Cream
	end
	if n >= TICKS and lit >= 0 then
		local s = (hand:FindFirstChildOfClass("UIScale") or Ui.make("UIScale", {}, hand)) :: UIScale
		s.Scale = 1.18
		Ui.tween(s, 0.4, { Scale = 1 })
	end
	quietWord.TextColor3 = if n >= TICKS then Ui.Gold else Ui.Cream
	lit = n
end

local shownVerb: string? = ""
function Hud.focus(what: string?)
	if what == shownVerb then
		return
	end
	shownVerb = what
	prompt.Visible = what ~= nil and not Input.isTouch()
	dot.BackgroundColor3 = if what then Ui.Gold else Ui.Cream
	dot.Size = if what then UDim2.fromOffset(12, 12) else UDim2.fromOffset(8, 8)
	if what then
		verb.Text = what
		cap.Text = Input.key("use")
		local b = gui:FindFirstChild("UseButton") :: TextButton?
		if b then
			b.Text = what
			b.BackgroundTransparency = 0.05
		end
	else
		local b = gui:FindFirstChild("UseButton") :: TextButton?
		if b then
			b.Text = ""
			b.BackgroundTransparency = 0.6
		end
	end
end

-- where a noise of the others came from: a short stroke round the hand, angle clockwise from ahead
function Hud.sign(angle: number, near: boolean)
	local r = 118
	local f = Ui.make("Frame", {
		Name = "Sign",
		Size = if near then UDim2.fromOffset(62, 9) else UDim2.fromOffset(34, 6),
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.new(0.5, math.sin(angle) * r, 0.5, -math.cos(angle) * r),
		Rotation = math.deg(angle),
		BackgroundColor3 = Ui.side(3 - family),
		BackgroundTransparency = if near then 0.1 else 0.35,
	}, gui) :: Frame
	Ui.round(f, 5)
	Ui.tween(f, 1.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(1.6, function()
		f:Destroy()
	end)
end

-- a short plain line under the hand: why a fright was weak
local note = Ui.text(hand, "", 26, { Name = "Note", Position = UDim2.new(0.5, 0, 0, 176), TextTransparency = 1 })
local noteStroke = note:FindFirstChildOfClass("UIStroke") :: UIStroke
noteStroke.Transparency = 1
local noteN = 0
function Hud.note(text: string)
	noteN += 1
	local mine = noteN
	note.Text = text
	note.TextTransparency = 0
	noteStroke.Transparency = 0.25
	task.delay(1.6, function()
		if mine == noteN then
			Ui.tween(note, 0.5, { TextTransparency = 1 })
			Ui.tween(noteStroke, 0.5, { Transparency = 1 })
		end
	end)
end

-- ---------------------------------------------------------------- your nerves and your lantern
local low = Ui.make(
	"Frame",
	{ Name = "Low", Size = UDim2.fromOffset(300, 70), AnchorPoint = V2(0, 1), Position = UDim2.new(0, 34, 1, -30) },
	gui
)
local flames: { Frame } = {}
for i = 1, 3 do
	local f = Ui.make("Frame", {
		Size = UDim2.fromOffset(26, 26),
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.new(0, 20 + (i - 1) * 46, 0.5, 0),
		Rotation = 45,
		BackgroundColor3 = Ui.Gold,
		BackgroundTransparency = 0,
	}, low) :: Frame
	local c = Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	c.CornerRadius = UDim.new(0, 11)
	Ui.make("UIStroke", { Color = Ui.Ink, Thickness = 3 }, f)
	flames[i] = f
end
function Hud.nerve(n: number)
	for i, f in flames do
		local on = i <= n
		Ui.tween(f, 0.4, {
			BackgroundTransparency = if on then 0 else 0.85,
			Size = if on then UDim2.fromOffset(26, 26) else UDim2.fromOffset(16, 16),
		})
	end
end
local lampRow = Ui.make(
	"Frame",
	{ Name = "Lamp", Size = UDim2.fromOffset(260, 46), AnchorPoint = V2(1, 1), Position = UDim2.new(1, -34, 1, -40) },
	gui
)
Ui.make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	Padding = UDim.new(0, 10),
}, lampRow)
local lampCap = Ui.make("TextLabel", {
	Text = "Q",
	FontFace = Ui.Font,
	TextSize = 24,
	TextColor3 = Ui.Ink,
	BackgroundColor3 = Ui.Cream,
	BackgroundTransparency = 0.1,
	Size = UDim2.fromOffset(38, 38),
}, lampRow)
Ui.round(lampCap, 8)
local lampWord = Ui.text(lampRow, "Lantern off", 24, { AnchorPoint = V2(0, 0) })
function Hud.lantern(on: boolean, can: boolean)
	lampWord.Text = if on then "Hide light" else "Light"
	lampCap.Text = Input.key("light")
	lampRow.Visible = not Input.isTouch()
	lampWord.TextTransparency = if can then 0 else 0.6
	lampCap.BackgroundTransparency = if can then 0.1 else 0.6
end

-- ---------------------------------------------------------------- outside
local big = Ui.text(gui, "", 54, { Name = "Big", Position = UDim2.fromScale(0.5, 0.3), Visible = false })
function Hud.big(text: string?)
	big.Visible = text ~= nil
	big.Text = text or ""
end

-- ---------------------------------------------------------------- how strong it was
-- right above the hand, so you see it while you look at the falling lantern. slot 0, 1, 2 = several at once
local numbers: { [number]: TextLabel } = {}
function Hud.number(text: string, color: Color3, size: number, slot: number)
	if numbers[slot] then
		numbers[slot].Visible = false -- never two on top of each other
	end
	local l = Ui.text(gui, text, size, {
		Name = "Number",
		FontFace = Ui.Number,
		TextColor3 = color,
		Position = UDim2.new(0.5, slot * 130, 0.5, -124),
	})
	numbers[slot] = l
	local s = Ui.make("UIScale", { Scale = 0.3 }, l)
	Ui.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(1.3, function()
		Ui.tween(l, 0.5, { TextTransparency = 1, Position = UDim2.new(0.5, slot * 130, 0.5, -178) })
		Ui.tween(l:FindFirstChildOfClass("UIStroke") :: UIStroke, 0.5, { Transparency = 1 })
		task.wait(0.6)
		l:Destroy()
	end)
end
-- now = one of them looks at the thing in reach: the key turns gold
local wasNow = false
function Hud.now(now: boolean)
	if now ~= wasNow then
		wasNow = now
		cap.BackgroundColor3 = if now then Ui.Gold else Ui.Cream
		verb.TextColor3 = if now then Ui.Gold else Ui.Cream
	end
end

-- dark edges: always a little, much more when you are frightened. In a layer of their own that also covers the strips
-- beside a phone's camera
local veil = Ui.screen("Veil", gui.DisplayOrder - 1)
veil.ScreenInsets = Enum.ScreenInsets.None
veil.Enabled = false
local edges: { Frame } = {}
for i, r in { 0, 90, 180, 270 } do
	local side = i % 2 == 0
	local f = Ui.make("Frame", {
		Name = "Edge",
		ZIndex = -5,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0,
		Size = if side then UDim2.fromScale(0.24, 1) else UDim2.fromScale(1, 0.24),
		AnchorPoint = if side then V2(if r == 90 then 1 else 0, 0) else V2(0, if r == 180 then 1 else 0),
		Position = if side
			then UDim2.fromScale(if r == 90 then 1 else 0, 0)
			else UDim2.fromScale(0, if r == 180 then 1 else 0),
	}, veil) :: Frame
	local g = Ui.make(
		"UIGradient",
		{ Name = "G", Rotation = if side then (if r == 90 then 180 else 0) else (if r == 180 then 270 else 90) },
		f
	)
	g.Transparency = NumberSequence.new(0.75, 1)
	edges[i] = f
end
local lastEdge = -1
function Hud.edge(a: number)
	a = math.floor(a * 30) / 30
	if a == lastEdge then
		return
	end
	lastEdge = a
	for _, f in edges do
		(f:FindFirstChild("G") :: UIGradient).Transparency = NumberSequence.new(math.clamp(0.75 - 0.75 * a, 0, 1), 1)
	end
end

-- ---------------------------------------------------------------- touch
local useButton = Ui.make("TextButton", {
	Name = "UseButton",
	Text = "",
	FontFace = Ui.Font,
	TextSize = 26,
	TextColor3 = Ui.Ink,
	BackgroundColor3 = Ui.Gold,
	BackgroundTransparency = 0.6,
	Size = UDim2.fromOffset(150, 150),
	AnchorPoint = V2(1, 1),
	Position = UDim2.new(1, -40, 1, -60),
	Visible = false,
}, gui)
Ui.round(useButton, 75)
local lightButton = Ui.make("TextButton", {
	Name = "LightButton",
	Text = "Light",
	FontFace = Ui.Font,
	TextSize = 24,
	TextColor3 = Ui.Ink,
	BackgroundColor3 = Ui.Cream,
	BackgroundTransparency = 0.2,
	Size = UDim2.fromOffset(104, 104),
	AnchorPoint = V2(1, 1),
	Position = UDim2.new(1, -210, 1, -50),
	Visible = false,
}, gui)
Ui.round(lightButton, 52)
Input.touch(useButton, lightButton)
local pad = Ui.make("Frame", {
	Name = "Pad",
	Size = UDim2.fromOffset(150, 150),
	AnchorPoint = V2(0.5, 0.5),
	BackgroundColor3 = Ui.Cream,
	BackgroundTransparency = 0.8,
	Visible = false,
}, gui)
Ui.round(pad, 75)
local knob = Ui.make("Frame", {
	Size = UDim2.fromOffset(64, 64),
	AnchorPoint = V2(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Ui.Cream,
	BackgroundTransparency = 0.3,
}, pad)
Ui.round(knob, 32)
Input.stick = function(from: Vector2?, now: Vector2?)
	pad.Visible = from ~= nil
	if from and now then
		local s = (gui:FindFirstChild("Fit") :: UIScale).Scale
		pad.Position = UDim2.fromOffset(from.X / s, from.Y / s)
		local d = now - from
		if d.Magnitude > 60 then
			d = d.Unit * 60
		end
		knob.Position = UDim2.new(0.5, d.X / s, 0.5, d.Y / s)
	end
end
local function device()
	local touch = Input.isTouch()
	useButton.Visible, lightButton.Visible = touch, touch
	shownVerb = ""
end
game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"):Connect(device)
device()

function Hud.show(on: boolean, f: number?)
	gui.Enabled = on
	veil.Enabled = on
	if f then
		family = f
		ours.TextColor3 = Ui.side(f)
		theirs.TextColor3 = Ui.side(3 - f)
	end
end

-- what E does with this thing now
function Hud.verb(kind: string, on: boolean, moments: { [string]: { any } }): string
	local m = moments[kind]
	return if on then m[4] else m[1]
end
Hud.House = House

return Hud
