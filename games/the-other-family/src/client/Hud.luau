--!strict
--[[ What is on the screen while you play. The pieces are in Ui/: the house that is the score, three candles for your nerves,
the brush line round the thing in reach, boards on ropes for words. ]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Brush = require(script.Parent.Ui.Brush)
local Input = require(script.Parent.Input)
local Nerves = require(script.Parent.Ui.Nerves)
local Score = require(script.Parent.Ui.Score)
local Settings = require(script.Parent.Ui.Settings)
local Sign = require(script.Parent.Ui.Sign)
local Sound = require(script.Parent.Sound)
local Spring = require(script.Parent.Ui.Spring)
local Ui = require(script.Parent.Ui)

local Hud = {}

local gui = Ui.screen("Hud", 5)
local V2 = Vector2.new
local family = 1
local on = false

local score = Score.new(gui)
local nerves = Nerves.new(gui)
Hud.level = score.level
Hud.time = score.time
Hud.nerve = nerves.set
Hud.duck = nerves.duck
Hud.a, Hud.b = 0, 0
function Hud.score(a: number, b: number, by: number?)
	Hud.a, Hud.b = a, b
	score.set(a, b, by)
end

-- ---------------------------------------------------------------- words on boards
local boards = Ui.screen("Signs", 24)
local goal = Sign.new(boards, "sign", 292, 0.86)
function Hud.goal(text: string, small: string?, seconds: number)
	goal:say(text, small, seconds)
end
local big = Sign.new(boards, "sign", 296, 0.74)
function Hud.big(text: string?, small: string?)
	if text then
		big:say(text, small)
	else
		big:gone()
	end
end

-- ---------------------------------------------------------------- the hand
local hand = Ui.make("Frame", { Name = "Hand", Size = UDim2.fromScale(1, 1) }, gui)
local dot = Ui.make("Frame", {
	Name = "Dot",
	Size = UDim2.fromOffset(8, 8),
	AnchorPoint = V2(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Ui.Cream,
	BackgroundTransparency = 0.1,
}, hand)
Ui.round(dot, 8)
Ui.make("UIStroke", { Color = Ui.Ink, Thickness = 1.5, Transparency = 0.5 }, dot)
Brush.start(gui)
local TAG = 136 -- pixels below the middle of the screen
local tag = Ui.picture(hand, "tag", { ZIndex = 3 })
local cap = Ui.picture(tag, "cap", { Position = UDim2.new(0, 60, 0.5, -1) }, 0.86)
local letter =
	Ui.text(cap, "E", 30, { TextColor3 = Ui.Ink, FontFace = Ui.Small, Position = UDim2.new(0.5, 0, 0.5, -3) });
(letter:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
local verb = Ui.text(tag, "Rock", 48, { Position = UDim2.new(0.5, 34, 0.5, -1) })
local tagShown = Spring.new(0, function(v)
	tag.Position = UDim2.new(0.5, 0, 0.5, TAG + (1 - v) * 26)
	tag.ImageTransparency = 1 - math.clamp(v, 0, 1)
	verb.TextTransparency, letter.TextTransparency = 1 - math.clamp(v, 0, 1), 1 - math.clamp(v, 0, 1)
	cap.ImageTransparency = 1 - math.clamp(v, 0, 1);
	(verb:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1 - 0.65 * math.clamp(v, 0, 1)
	tag.Visible = v > 0.01
end)
local tagScale = Ui.make("UIScale", {}, tag)
local press = Spring.new(1, function(v)
	tagScale.Scale = v
end)
function Hud.pressed()
	press:set(0.9)
	press:to(1, 0.25, 0.2)
end

local shownVerb: string? = ""
local glowNow = false
function Hud.focus(what: string?)
	if what == shownVerb then
		return
	end
	local had = shownVerb
	shownVerb = what
	dot.BackgroundColor3 = if what then Ui.Gold else Ui.Cream
	if what and not Input.isTouch() then
		verb.Text = what
		letter.Text = Input.key("use")
		tagShown:to(1, 0.22, 0.12)
		if had and had ~= "" then
			press:set(1.06)
			press:to(1, 0.2)
		end
	else
		tagShown:to(0, 0.15)
	end
	Hud.touchWord(what)
end
Hud.touchWord = function(_: string?) end

-- now = one of them looks at the thing in reach: brush and word turn gold
function Hud.now(now: boolean)
	if now ~= glowNow then
		glowNow = now
		verb.TextColor3 = if now then Ui.Gold else Ui.Cream
		cap.ImageColor3 = if now then Color3.fromRGB(255, 214, 120) else Color3.new(1, 1, 1)
		if now then
			press:set(1.09)
			press:to(1, 0.3, 0.15)
			Sound.play("look")
		end
	end
end

local wasFull = true
-- the line round the thing. q = 0 to 1 how quiet it was; model = nil: nothing in reach
function Hud.quiet(q: number, model: Model?)
	hand.Visible = on
	if q >= 1 and not wasFull and model and on then
		Brush.closed()
		Sound.play("closed")
	end
	wasFull = q >= 1
	local s, vp = Ui.scale(gui), workspace.CurrentCamera.ViewportSize
	local c, x, y = V2(vp.X / 2, vp.Y / 2 + TAG * s), 150 * s, 38 * s
	Brush.draw(if on then model else nil, q, glowNow, {
		c + V2(-x, -y),
		c + V2(x, -y),
		c + V2(x, y),
		c + V2(-x, y),
	})
end

-- where a noise of the others came from: one stroke of their colour, angle clockwise from ahead
function Hud.sign(angle: number, near: boolean)
	local r = if near then 190 else 215
	local f = Ui.picture(hand, "dab", {
		Position = UDim2.new(0.5, math.sin(angle) * r, 0.5, -math.cos(angle) * r),
		Rotation = math.deg(angle),
		ImageColor3 = Ui.side(3 - family),
		ImageTransparency = 0.05,
		Size = UDim2.fromOffset(20, 10),
	})
	Ui.tween(f, 0.16, { Size = if near then UDim2.fromOffset(120, 34) else UDim2.fromOffset(72, 22) })
	task.delay(0.3, function()
		Ui.tween(f, 1.2, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(1.25)
		f:Destroy()
	end)
end

-- a short plain line under the hand: why a fright was weak
local note = Ui.picture(hand, "dab", {
	Name = "Note",
	Size = UDim2.fromOffset(470, 74),
	ImageColor3 = Color3.fromRGB(46, 27, 37),
	Position = UDim2.new(0.5, 0, 0.5, 226),
	ImageTransparency = 1,
})
local noteText =
	Ui.text(note, "", 27, { TextTransparency = 1, FontFace = Ui.Small, Position = UDim2.fromScale(0.5, 0.48) })
local noteStroke = noteText:FindFirstChildOfClass("UIStroke") :: UIStroke
noteStroke.Transparency = 1
local noteShown = Spring.new(0, function(v)
	v = math.clamp(v, 0, 1)
	note.ImageTransparency, noteText.TextTransparency = 1 - v * 0.86, 1 - v
	note.Size = UDim2.fromOffset(note:GetAttribute("Wide") or 470, 40 + v * 34)
	note.Visible = v > 0.01
end)
local noteN = 0
function Hud.note(text: string)
	noteN += 1
	local mine = noteN
	noteText.Text = text
	note:SetAttribute("Wide", 110 + #text * 14.5)
	noteShown:to(1, 0.2)
	task.delay(1.7, function()
		if mine == noteN then
			noteShown:to(0, 0.3)
		end
	end)
end

-- how strong it was, painted above the hand. slot 0, 1, 2 = several at once
local numbers: { [number]: ImageLabel } = {}
function Hud.number(text: string, color: Color3, size: number, slot: number)
	local old = numbers[slot]
	if old then
		old.Visible = false -- never two on top of each other
	end
	local strong = size > 60
	local l = Ui.picture(gui, "dab", {
		Name = "Number",
		ImageColor3 = if strong then Color3.fromRGB(112, 28, 44) else Color3.fromRGB(46, 27, 37),
		ImageTransparency = 0.06,
		Rotation = -4,
		ZIndex = 4,
	})
	numbers[slot] = l
	local n = Ui.text(
		l,
		text,
		size,
		{ FontFace = Ui.Number, TextColor3 = color, Rotation = 4, Position = UDim2.fromScale(0.5, 0.5) }
	)
	local wide = if strong then 250 else 130
	local s = Spring.new(0, function(v)
		l.Size = UDim2.fromOffset(wide * v, wide * 0.5 * math.min(1, 0.4 + v * 0.6))
		n.TextSize = size * math.max(0.05, v)
		l.Position = UDim2.new(0.5, slot * 230, 0.5, -170)
	end)
	s:to(1, 0.24, 0.16)
	task.delay(1.35, function()
		Ui.tween(l, 0.35, { ImageTransparency = 1, Position = UDim2.new(0.5, slot * 230, 0.5, -210) })
		Ui.tween(n, 0.3, { TextTransparency = 1 })
		Ui.tween(n:FindFirstChildOfClass("UIStroke") :: UIStroke, 0.3, { Transparency = 1 })
		task.wait(0.4)
		l:Destroy()
	end)
end

-- ---------------------------------------------------------------- your lantern
local lamp = Ui.make("Frame", { Name = "Lamp", Size = UDim2.fromScale(1, 1) }, gui)
local lampTag = Ui.picture(lamp, "chip", { Position = UDim2.new(1, -112, 1, -62) })
local lampCap = Ui.picture(lampTag, "cap", { Position = UDim2.new(0, 48, 0.5, -1) }, 0.74)
local lampLetter =
	Ui.text(lampCap, "Q", 25, { TextColor3 = Ui.Ink, FontFace = Ui.Small, Position = UDim2.new(0.5, 0, 0.5, -3) });
(lampLetter:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
local lampGlow = Ui.picture(lampTag, "glow", {
	Position = UDim2.new(1, -46, 0.5, -10),
	Size = UDim2.fromOffset(120, 120),
	ImageColor3 = Color3.fromRGB(255, 176, 84),
	ZIndex = 2,
})
local lampIcon = Ui.picture(lampTag, "lamp", { Position = UDim2.new(1, -46, 0.5, -14), ZIndex = 3 }, 0.92)
local lampFlame = Ui.picture(
	lampIcon,
	"flame",
	{ AnchorPoint = V2(0.5, 0.84), Position = UDim2.fromScale(0.5, 0.72), ZIndex = 4 },
	0.4
)
local burning = Spring.new(1, function(v)
	v = math.clamp(v, 0, 1.3)
	lampGlow.ImageTransparency = 1 - 0.5 * math.min(v, 1)
	lampFlame.Size = UDim2.fromOffset(26 * v, 38 * v)
end)
local lampShown = Spring.new(0, function(v)
	lamp.Position = UDim2.fromOffset(0, (1 - v) * 170)
	lamp.Visible = v > 0.005
end)
local wasOn, wasCan = true, true
function Hud.lantern(lit: boolean, can: boolean)
	if lit ~= wasOn then
		wasOn = lit
		burning:to(if lit then 1 else 0, if lit then 0.25 else 0.12, if lit then 0.2 else 0)
	end
	if can ~= wasCan then
		wasCan = can
		lampCap.ImageTransparency = if can then 0 else 0.6
		lampLetter.TextTransparency = if can then 0 else 0.6
	end
	lampLetter.Text = Input.key("light")
end

-- ---------------------------------------------------------------- touch
local use = Ui.picture(
	gui,
	"disc",
	{ Name = "UseButton", AnchorPoint = V2(1, 1), Position = UDim2.new(1, -26, 1, -46) },
	1,
	"ImageButton"
)
local useWord = Ui.text(use, "", 34, { Position = UDim2.fromScale(0.5, 0.48) })
local light = Ui.picture(
	gui,
	"disc",
	{ Name = "LightButton", AnchorPoint = V2(1, 1), Position = UDim2.new(1, -206, 1, -36) },
	0.7,
	"ImageButton"
)
Ui.picture(light, "lamp", { Position = UDim2.fromScale(0.5, 0.46) }, 0.8)
Input.touch(use, light)
Hud.touchWord = function(what: string?)
	useWord.Text = what or ""
	use.ImageTransparency = if what then 0 else 0.45
end
local pad = Ui.picture(gui, "disc", { Name = "Pad", Visible = false, ImageTransparency = 0.45 })
local knob = Ui.picture(pad, "stud", {}, 1.1)
Input.stick = function(from: Vector2?, now: Vector2?)
	pad.Visible = from ~= nil
	if from and now then
		local s = Ui.scale(gui)
		pad.Position = UDim2.fromOffset(from.X / s, from.Y / s)
		local d = now - from
		if d.Magnitude > 60 then
			d = d.Unit * 60
		end
		knob.Position = UDim2.new(0.5, d.X / s, 0.5, d.Y / s)
	end
end

-- ---------------------------------------------------------------- settings
local top = Ui.screen("Top", 30)
Hud.changed = function(_: string, _: number) end
Settings.start(top, function(name, v)
	Hud.changed(name, v)
end, function(open)
	if on then
		Input.play(not open)
	end
end)
local cog = Ui.picture(top, "cog", { Name = "Settings", Position = UDim2.new(1, -52, 0, 52) }, 0.9, "ImageButton")
local cogTurn = Spring.new(0, function(v)
	cog.Rotation = v
end)
cog.MouseEnter:Connect(function()
	cogTurn:to(45, 0.3, 0.15)
	Sound.play("touch")
end)
cog.MouseLeave:Connect(function()
	cogTurn:to(0, 0.3, 0.15)
end)
cog.Activated:Connect(function()
	cogTurn:kick(700)
	Settings.toggle()
end)

local function device()
	local touch = Input.isTouch()
	use.Visible, light.Visible = touch and on, touch and on
	if touch then
		lampShown:to(0, 0.15)
	elseif on then
		lampShown:to(1, 0.3, 0.08)
	end
	shownVerb = ""
end
game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"):Connect(device)

function Hud.show(want: boolean, f: number?)
	if f then
		family = f
		local piece = if f == 1 then "tag" else "tag2"
		require(script.Parent.Ui.Painted).put(tag, piece)
	end
	if want == on then
		return
	end
	on = want
	score.show(on)
	nerves.show(on)
	if not on then
		lampShown:to(0, 0.17)
		Brush.hide()
		Hud.focus(nil)
		tagShown:to(0, 0.15)
		noteShown:to(0, 0.15)
		goal:gone()
		big:gone()
	end
	dot.Visible = on
	device()
end
dot.Visible = false
device()

-- what E does with this thing now
function Hud.verb(kind: string, isOn: boolean, moments: { [string]: { any } }): string
	local m = moments[kind]
	return if isOn then m[4] else m[1]
end
Hud.House = House

return Hud
