--!strict
--[[ On the screen while you sit in bed: the time on a patch, the strap that says Sleep, friends as name tapes.
  Home.show(on)  Home.alarm(seconds)  Home.sleep(text, on)  Home.result(line?, second?)  Home.people(list)
  Home.button        the strap; Home.settings: the small label that opens the settings ]]
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Letters = require(script.Parent.Letters)
local Sew = require(script.Parent.Sew)
local Woven = require(script.Parent.Woven)

local Home = {}
local D = UDim2.new

local layer = Screen.layer("Home", 3)
Home.layer = layer
Home.sound = function(_: string) end

local function image(parent: Instance, p: Sew.Piece, x: number, y: number): ImageLabel
	local l = Instance.new("ImageLabel")
	Sew.on(l, p)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = D(0.5, x, 0.5, y)
	l.Size = UDim2.fromOffset(p.w, p.h)
	l.Parent = parent
	return l
end
local function holder(parent: Instance, name: string, w: number, h: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end

-- ---------------------------------------------------------------- the time and the strap, one hangs from the other
local stage = holder(layer, "Stage", 360, 290)
local fit = Screen.autoScale(stage, 0.72)
local _ = fit
Screen.onLayout(function()
	stage.Position = if Screen.compact() then UDim2.fromScale(0.83, 0.5) else UDim2.fromScale(0.845, 0.56)
end)

local patch = holder(stage, "Time", 286, 138)
patch.Position = D(0.5, 0, 0, 74)
image(
	patch,
	Sew.strap(
		"time",
		{ w = 286, h = 138, cloth = Color3.fromRGB(56, 58, 116), thread = Color3.fromRGB(196, 178, 238), round = 26 }
	),
	0,
	0
)
local HIGH = 80
type Sign = { l: ImageLabel, ch: string }
local signs: { Sign } = {}
local shown = ""
local function write(text: string)
	if text == shown then
		return
	end
	shown = text
	local total = 0
	local wide: { number } = {}
	for i = 1, #text do
		wide[i] = Letters.width(string.sub(text, i, i)) * HIGH
		total += wide[i] + (if i > 1 then HIGH * 0.27 else 0)
	end
	local x = -total / 2
	for i = 1, math.max(#text, #signs) do
		local s = signs[i]
		if i > #text then
			s.l.Visible = false
			continue
		end
		if not s then
			local l = image(patch, Letters.glyph("0", HIGH), 0, 0)
			l.ImageColor3 = Sew.cream
			s = { l = l, ch = "" }
			signs[i] = s
		end
		local ch = string.sub(text, i, i)
		local p = Letters.glyph(ch, HIGH)
		s.l.Visible = true
		s.l.Position = D(0.5, x + wide[i] / 2, 0.5, 0)
		if s.ch ~= ch then
			s.ch = ch
			Sew.on(s.l, p)
			s.l.Size = UDim2.fromOffset(p.w, p.h)
			Motion.pop(s.l, 0.28)
		end
		x += wide[i] + HIGH * 0.27
	end
end

local strap = Instance.new("ImageButton")
strap.Name = "Sleep"
strap.AutoButtonColor = false
strap.AnchorPoint = Vector2.new(0.5, 0.5)
strap.Position = D(0.5, 0, 0, 196)
strap.Size = UDim2.fromOffset(330, 104)
strap.BackgroundTransparency = 1
strap.ZIndex = 2
strap.Parent = stage
local HOLE = Vector2.new(-106, 0)
image(
	strap,
	Sew.strap(
		"sleep",
		{ w = 330, h = 104, cloth = Color3.fromRGB(240, 176, 82), thread = Color3.fromRGB(255, 240, 208), hole = HOLE }
	),
	0,
	0
)
local knob = holder(strap, "Button", 80, 80)
knob.Position = D(0.5, HOLE.X, 0.5, HOLE.Y - 2)
image(knob, Sew.button("sleep", 37, Color3.fromRGB(200, 56, 50), Sew.cream), 0, 0)
local word = image(strap, Letters.glyph("Sleep", 46), 42, 6)
word.ImageColor3 = Color3.fromRGB(62, 50, 104)
local said = "Sleep"
local keyTag = Woven.new(strap, { tall = 42, size = 26, name = "Key", tilt = 7 })
keyTag.frame.Position = D(1, -6, 1, -6)
keyTag.frame.ZIndex = 4
keyTag.say("E")
Home.button = strap

local knobScale = Motion.scaleOf(knob)
Motion.button(strap, {
	down = 0.965,
	hover = 1.03,
	onHover = function()
		Home.sound("touch")
		Motion.impulse(knob, "Rotation", 160, 3, 0.35)
	end,
})
-- the button is pushed through its hole, in the same frame
function Home.press()
	Motion.stop(knobScale)
	knobScale.Scale = 0.8
	knob.Position = D(0.5, HOLE.X, 0.5, HOLE.Y + 3)
	Motion.spring(knobScale, { Scale = 1 }, 5, 0.4)
	Motion.spring(knob, { Position = D(0.5, HOLE.X, 0.5, HOLE.Y - 2) }, 5, 0.6)
end
strap.InputBegan:Connect(function(io)
	if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
		Home.press()
	end
end)

function Home.alarm(seconds: number, clock: string)
	write(clock)
	local _ = seconds
end
function Home.sleep(text: string, on: boolean)
	strap.Active, strap.Interactable = on, on
	if on and text ~= said then
		said = text
		local p = Letters.glyph(text, 46)
		Sew.on(word, p)
		word.Size = UDim2.fromOffset(p.w, p.h)
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		keyTag.go()
	else
		keyTag.say(if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "A" else "E")
		keyTag.come()
	end
end

-- ---------------------------------------------------------------- what you brought home
local result = holder(layer, "Result", 700, 190)
result.AnchorPoint = Vector2.new(0.5, 0)
Screen.autoScale(result, 0.62)
Screen.onLayout(function()
	-- sewn on the front of the blanket on the bed; that lies a little right of the middle, whatever the screen
	local high = layer.AbsoluteSize.Y
	result.Position = D(0.5, high * 0.029, 0.7, 0)
end)
local big = Woven.new(result, { tall = 88, size = 48, name = "Name", tilt = -1.2 })
big.frame.Position = D(0.5, 0, 0, 56)
local small = Woven.new(result, {
	tall = 54,
	size = 29,
	name = "Second",
	tilt = 1.6,
	cloth = Color3.fromRGB(196, 58, 52),
	mark = Color3.fromRGB(255, 226, 170),
	ink = Color3.fromRGB(255, 244, 222),
})
small.frame.Position = D(0.5, 26, 0, 124)
small.frame.ZIndex = 2
local needle = image(result, Sew.needle(Sew.red), 0, 0)
needle.ZIndex = 6
needle.Visible = false
local crosses: { ImageLabel } = {}
for i = 1, 4 do
	local c = image(result, Sew.cross(Sew.red), 0, 0)
	c.ZIndex = 5
	c.Visible = false
	crosses[i] = c
end
local round = 0
function Home.result(line: string?, second: string?)
	round += 1
	local mine = round
	for _, c in crosses do
		c.Visible = false
	end
	needle.Visible = false
	if not line then
		big.go()
		small.go()
		return
	end
	big.say(line)
	big.come()
	Home.sound("label")
	-- the needle goes round it: four crosses, one at each corner
	task.spawn(function()
		task.wait(0.32)
		local w, h = big.wide / 2 - 27, 24
		local spots = { Vector2.new(-w, -h), Vector2.new(-w, h), Vector2.new(w, h), Vector2.new(w, -h) }
		needle.Position = D(0.5, -w - 260, 0, 20)
		needle.Rotation = 200
		for i, p in spots do
			if round ~= mine then
				return
			end
			needle.Visible = true
			local to = D(0.5, p.X + 60, 0, 56 + p.Y - 22)
			Motion.spring(needle, { Position = to, Rotation = if i % 2 == 0 then -28 else -14 }, 7, 0.8)
			task.wait(0.13)
			if round ~= mine then
				return
			end
			local c = crosses[i]
			c.Position = D(0.5, p.X, 0, 56 + p.Y + p.X * -0.021)
			c.Visible = true
			Motion.pop(c, 0.6)
			Home.sound("stitch")
		end
		Motion.spring(needle, { Position = D(0.5, w + 700, 0, -160), Rotation = -40 }, 3, 1)
		if second and second ~= "" then
			small.say(second)
			small.come()
			Home.sound("touch")
		end
		task.wait(0.5)
		if round == mine then
			needle.Visible = false
		end
	end)
	if not second or second == "" then
		small.go()
	end
end

-- ---------------------------------------------------------------- friends: name tapes, as in the collar of a coat
local tapes = holder(layer, "People", 300, 200)
tapes.AnchorPoint = Vector2.new(1, 0)
tapes.Position = D(1, -16, 0, 74)
Screen.autoScale(tapes, 0.8)
type Tape = { l: Woven.Label, eye: ImageLabel }
local people: { Tape } = {}
function Home.people(list: { { name: string, state: string } })
	for i = 1, math.max(#list, #people) do
		local p = list[i]
		local t = people[i]
		if p and not t then
			local l = Woven.new(tapes, { tall = 46, size = 24, name = "Tape", tilt = if i % 2 == 0 then 1 else -1 })
			local eye = image(l.frame, Sew.eye(true), 0, 0)
			eye.ZIndex = 4
			t = { l = l, eye = eye }
			people[i] = t
		end
		if p then
			t.l.say(p.name .. "       ")
			Sew.on(t.eye, Sew.eye(p.state == "awake"))
			t.eye.ImageTransparency = if p.state == "ready" then 0.35 else 0
			t.eye.Position = D(1, -42, 0.5, 0)
			t.l.frame.Position = D(1, -t.l.wide / 2, 0, 24 + (i - 1) * 50)
			t.l.come()
		else
			t.l.go()
		end
	end
end

local gear = Instance.new("ImageButton")
gear.Name = "Settings"
gear.BackgroundTransparency = 1
gear.AnchorPoint = Vector2.new(1, 0)
gear.Size = UDim2.fromOffset(150, 56)
gear.Position = D(1, -14, 0, 8)
gear.Parent = layer
Screen.autoScale(gear, 0.9)
local gearLabel = Woven.new(gear, { tall = 44, size = 23, name = "Word", tilt = 1 })
gearLabel.frame.Position = UDim2.fromScale(0.5, 0.5)
gearLabel.say("Settings")
Motion.button(gear, {
	onHover = function()
		Home.sound("touch")
	end,
})
Home.settings = gear

-- ---------------------------------------------------------------- coming and going
local stageScale = Instance.new("NumberValue")
stageScale.Value = 1
local on = true
local function slide(k: number)
	-- hangs in from the right, and is pulled out again
	stage.AnchorPoint = Vector2.new(0.5 - 1.6 * k, 0.5 - 0.1 * k)
	stage.Rotation = 9 * k
end
stageScale.Changed:Connect(slide)
function Home.show(new: boolean, now: boolean?)
	if new == on and not now then
		return
	end
	on = new
	if new then
		stage.Visible = true
		Motion.spring(stageScale, { Value = 0 }, 3.4, 0.6)
		gearLabel.come()
		gear.Visible = true
	else
		if now then
			Motion.stop(stageScale)
			stageScale.Value = 1
			stage.Visible = false
		else
			Motion.spring(stageScale, { Value = 1 }, 5, 1, function()
				stage.Visible = on
			end)
		end
		gearLabel.go()
		gear.Visible = false
		Home.result(nil)
	end
	tapes.Visible = new
end
Home.show(false, true)

return Home
