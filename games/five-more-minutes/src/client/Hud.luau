--!strict
--[[ Everything written on the screen. As few words as possible.
  Hud.home(on)   Hud.dream(on)
  Hud.alarm(seconds, best, next)          the time it is set to, best and next mark
  Hud.row(counts, layers)                 the pictures of all things; layers = how deep this alarm goes
  Hud.sleep(text, on)                     the one button at home
  Hud.result(lines?)                      { big, small?, gold? }
  Hud.left(seconds, ringing)              time left, in the dream
  Hud.offer(part?, text?, lift?, keyless?)     what the button would do, or a word on a thing
  Hud.hint(key, word, seconds)            one key at the bottom
  Hud.near(list)                          { { x, y, k } } a soft arc at the edge for each one that comes and is out of view
  Hud.light(k, colour)                    the whole screen towards one colour
  Hud.people(list, me)                    friends: name and state
  Hud.buttons.sleep / use / sneak ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Kinds = require(ReplicatedStorage.Shared.Sim.Things)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Things = require(script.Parent.Look.Things)

local Hud = {}

local rgb, D = Color3.fromRGB, UDim2.new
Hud.ink = rgb(44, 36, 58)
Hud.pale = rgb(252, 244, 228)
Hud.gold = rgb(255, 210, 110)
Hud.font = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)

local menu = Screen.layer("Home", 2)
local play = Screen.layer("Dream", 1)
local cover = Screen.layer("Light", 5, true)
Hud.menu = menu
Screen.hideCore({})

local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function label(parent: Instance, size: number, colour: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Hud.font
	l.TextSize = size
	l.TextColor3 = colour or Hud.pale
	l.Text = ""
	l.AutomaticSize = Enum.AutomaticSize.XY
	local s = Instance.new("UIStroke")
	s.Color = Hud.ink
	s.Thickness = math.max(1.5, size / 16)
	s.Transparency = 0.25
	s.Parent = l
	l.Parent = parent
	return l
end
local function round(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

-- ---------------------------------------------------------------- at home
local stage = Instance.new("Frame")
stage.Name = "Stage"
stage.Position = UDim2.fromScale(0.83, 0.42)
stage.BackgroundTransparency = 1
stage.AnchorPoint = Vector2.new(0.5, 0)
stage.Size = UDim2.fromOffset(320, 260)
stage.Parent = menu
Screen.autoScale(stage)
Screen.onLayout(function()
	stage.Position = UDim2.fromScale(0.83, if Screen.compact() then 0.27 else 0.42)
end)

local time = label(stage, 76)
time.Name = "Time"
time.AnchorPoint = Vector2.new(0.5, 0)
time.Position = UDim2.fromScale(0.5, 0)
local marks = label(stage, 26, Hud.pale)
marks.Name = "Best"
marks.AnchorPoint = Vector2.new(0.5, 0)
marks.Position = D(0.5, 0, 0, 156)
marks.RichText = true

local function pill(parent: Instance, name: string, w: number, h: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = Hud.gold
	b.TextColor3 = Hud.ink
	b.FontFace = Hud.font
	b.TextSize = 34
	b.AutoButtonColor = false
	round(b, h // 2)
	b.Parent = parent
	return b
end
local sleep = pill(stage, "Sleep", 240, 64)
sleep.AnchorPoint = Vector2.new(0.5, 0)
sleep.Position = D(0.5, 0, 0, 84)
sleep.Text = "Sleep"
Motion.button(sleep)
local cap = Instance.new("TextLabel") -- the key, on a keyboard only
cap.Name = "Key"
cap.AnchorPoint = Vector2.new(1, 0.5)
cap.Position = D(1, -14, 0.5, 0)
cap.Size = UDim2.fromOffset(36, 36)
cap.BackgroundColor3 = Hud.ink
cap.TextColor3 = Hud.pale
cap.FontFace = Hud.font
cap.TextSize = 22
cap.Text = "E"
round(cap, 8)
cap.Parent = sleep

local shelf = Instance.new("Frame")
shelf.Name = "Row"
shelf.AnchorPoint = Vector2.new(0.5, 1)
shelf.Position = D(0.5, 0, 1, -16)
shelf.Size = UDim2.fromOffset(#Kinds.list * 84 - 8, 96)
shelf.BackgroundTransparency = 1
shelf.Parent = menu
local fit = Instance.new("UIScale") -- all of them in one row, on a phone too
fit.Parent = shelf

local oddsSize = 20
type Tile = { frame: Frame, view: ViewportFrame, count: TextLabel, odds: TextLabel?, from: number }
local tiles: { [string]: Tile } = {}
local built = false
local function buildRow()
	built = true
	for i, kind in Kinds.list do
		local f = Instance.new("Frame")
		f.Name = kind.id
		f.Position = UDim2.fromOffset((i - 1) * 84, 20)
		f.Size = UDim2.fromOffset(76, 76)
		f.BackgroundColor3 = Hud.ink
		f.BackgroundTransparency = 0.35
		round(f, 16)
		f.Parent = shelf
		local v = Instance.new("ViewportFrame")
		v.Size = UDim2.fromScale(1, 1)
		v.BackgroundTransparency = 1
		v.Ambient = rgb(190, 184, 200)
		v.LightColor = rgb(255, 244, 224)
		v.LightDirection = Vector3.new(-0.4, -1, 0.7)
		local m = Things.build(kind.id)
		m.Parent = v
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local size = m:GetExtentsSize().Magnitude
		local mid = m:GetBoundingBox().Position
		cam.CFrame = CFrame.lookAt(mid + Vector3.new(0.55, 0.4, -1).Unit * size * 1.75, mid)
		v.CurrentCamera = cam
		cam.Parent = v
		v.Parent = f
		local n = label(f, 20)
		n.AnchorPoint = Vector2.new(1, 1)
		n.Position = D(1, -6, 1, -2)
		local odds: TextLabel? = nil
		if kind.rare then
			local o = label(f, 20, Hud.gold)
			o.AnchorPoint = Vector2.new(0.5, 1)
			o.Position = D(0.5, 0, 0, -2)
			o.Text = "1 in " .. tostring(kind.rare)
			odds = o
		end
		if odds then
			odds.TextSize = oddsSize
		end
		tiles[kind.id] = { frame = f, view = v, count = n, odds = odds, from = kind.from }
	end
end

local function fitRow()
	local wide = if menu.AbsoluteSize.X > 0 then menu.AbsoluteSize.X else Screen.viewport().X
	fit.Scale = math.min(Screen.scale(), (wide - 24) / shelf.Size.X.Offset)
	oddsSize = if fit.Scale < 0.75 then 28 else 20
	for _, t in tiles do
		if t.odds then
			t.odds.TextSize = oddsSize
		end
	end
end
Screen.onLayout(fitRow)
menu:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRow)

function Hud.row(counts: { [string]: number }, layers: number, guest: boolean)
	if not built then
		buildRow()
	end
	for id, t in tiles do
		local have = counts[id] or 0
		local reach = t.from <= layers and (id ~= Kinds.LIGHT or guest)
		t.view.ImageColor3 = if have > 0 then Color3.new(1, 1, 1) else rgb(26, 20, 40)
		t.view.ImageTransparency = if reach then 0 else 0.55
		t.frame.BackgroundColor3 = if reach then rgb(150, 134, 190) else Hud.ink
		t.frame.BackgroundTransparency = if reach then 0.15 else 0.5
		t.count.Text = if have > 1 then "x" .. have else ""
	end
	-- the night light is only in the row when it can be of use
	tiles[Kinds.LIGHT].frame.Visible = guest or (counts[Kinds.LIGHT] or 0) > 0
end
function Hud.tile(id: string)
	local t = tiles[id]
	if t then
		Motion.pop(t.frame, 0.5)
	end
end

function Hud.alarm(seconds: number, best: number, next: number)
	time.Text = Config.clock(seconds)
	marks.Text = if best > 0
		then "Best " .. Config.clock(best) .. (if next > 0
			then '   <font color="#ffd26e">Next ' .. Config.clock(next) .. "</font>"
			else "")
		else ""
end
function Hud.sleep(text: string, on: boolean)
	sleep.Text = text
	sleep.Visible = on
	cap.Visible = not touch()
	sleep.TextXAlignment = Enum.TextXAlignment.Center
end

local result = Instance.new("Frame")
result.Name = "Result"
result.AnchorPoint = Vector2.new(0.5, 0)
result.Position = UDim2.fromScale(0.62, 0.09)
result.Size = UDim2.fromOffset(700, 150)
result.BackgroundTransparency = 1
result.Parent = menu
Screen.autoScale(result, 0.7)
local big = label(result, 58)
big.AnchorPoint = Vector2.new(0.5, 0)
big.Position = UDim2.fromScale(0.5, 0)
local small = label(result, 34, Hud.gold)
small.AnchorPoint = Vector2.new(0.5, 0)
small.Position = D(0.5, 0, 0, 72)
function Hud.result(line: string?, second: string?)
	result.Visible = line ~= nil
	if line then
		big.Text = line
		small.Text = second or ""
		Motion.pop(big, 0.6)
	end
end

local names = label(menu, 24)
names.Name = "People"
names.AnchorPoint = Vector2.new(1, 0)
names.Position = D(1, -24, 0, 70)
names.TextXAlignment = Enum.TextXAlignment.Right
function Hud.people(text: string)
	names.Text = text
end

function Hud.home(on: boolean)
	stage.Visible = on
	shelf.Visible = on
	names.Visible = on
	if not on then
		result.Visible = false
	end
end

-- ---------------------------------------------------------------- in the dream
local left = label(play, 44)
left.Name = "Left"
left.AnchorPoint = Vector2.new(0.5, 0)
left.Position = D(0.5, 0, 0, 14)
Screen.autoScale(left)
local shown = ""
function Hud.left(seconds: number, ringing: boolean)
	local text = Config.clock(seconds)
	if text ~= shown then
		shown = text
		left.Text = text
		left.TextColor3 = if ringing then rgb(255, 120, 96) else Hud.pale
		if ringing then
			Motion.pop(left, 0.7)
		end
	end
end

local tag = Instance.new("BillboardGui")
tag.Name = "Offer"
tag.Size = UDim2.fromOffset(420, 44)
tag.AlwaysOnTop = true
tag.LightInfluence = 0
tag.Enabled = false
tag.ResetOnSpawn = false
tag.Parent = play.Parent -- inside a ScreenGui it would not be drawn
local tagRow = Instance.new("UIListLayout")
tagRow.FillDirection = Enum.FillDirection.Horizontal
tagRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
tagRow.VerticalAlignment = Enum.VerticalAlignment.Center
tagRow.Padding = UDim.new(0, 10)
tagRow.Parent = tag
local tagKey = cap:Clone()
tagKey.Text = "E"
tagKey.Parent = tag
local tagText = label(tag, 30)
function Hud.offer(on: Instance?, text: string?, lift: number?, keyless: boolean?)
	tag.Enabled = on ~= nil
	if on then
		tag.Adornee = on :: any
		tag.StudsOffsetWorldSpace = Vector3.new(0, lift or 3, 0)
		tagText.Text = text or ""
		tagKey.Visible = not touch() and not keyless
		tagKey.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "X" else "E"
	end
end

-- a key and a word at the bottom, for a few seconds
local hint = Instance.new("Frame")
hint.Name = "Hint"
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = D(0.5, 0, 1, -48)
hint.Size = UDim2.fromOffset(300, 48)
hint.BackgroundTransparency = 1
hint.Visible = false
hint.Parent = play
Screen.autoScale(hint)
tagRow:Clone().Parent = hint
local hintKey = cap:Clone()
hintKey.AutomaticSize = Enum.AutomaticSize.X
hintKey.Parent = hint
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
pad.Parent = hintKey
local hintText = label(hint, 30)
local hints = 0
function Hud.hint(key: string, text: string, seconds: number)
	if touch() then
		return -- the buttons say it themselves
	end
	hints += 1
	local n = hints
	hintKey.Text = key
	hintText.Text = text
	hint.Visible = true
	Motion.enter(hint)
	task.delay(seconds, function()
		if hints == n then
			hint.Visible = false
		end
	end)
end

local arcs: { ImageLabel } = {}
function Hud.near(list: { { x: number, y: number, k: number } })
	local size = play.AbsoluteSize
	for i = 1, math.max(#arcs, #list) do
		local a = arcs[i]
		if not a then
			a = Instance.new("ImageLabel")
			a.BackgroundTransparency = 1
			a.Image = "rbxasset://textures/particles/smoke_main.dds"
			a.ImageColor3 = rgb(16, 8, 40)
			a.AnchorPoint = Vector2.new(0.5, 0.5)
			a.ZIndex = 0
			a.Parent = play
			arcs[i] = a
		end
		local w = list[i]
		a.Visible = w ~= nil
		if w then
			a.Position = UDim2.fromOffset(size.X * (0.5 + w.x * 0.52), size.Y * (0.5 + w.y * 0.54))
			local s = size.Y * (0.5 + 0.5 * w.k)
			a.Size = UDim2.fromOffset(s, s)
			a.ImageTransparency = 1 - 0.85 * w.k
		end
	end
end

local thumbs = Instance.new("Frame")
thumbs.BackgroundTransparency = 1
thumbs.Size = UDim2.fromScale(1, 1)
thumbs.Parent = play
local function thumb(name: string, text: string, x: number, y: number, size: number): TextButton
	local b = pill(thumbs, name, size, size)
	b.Text = text
	b.TextSize = 24
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = D(1, x, 1, y)
	b.BackgroundTransparency = 0.15
	return b
end
local useButton = thumb("Use", "Take", -28, -96, 92)
local sneakButton = thumb("Sneak", "Quiet", -132, -36, 76)
sneakButton.BackgroundColor3 = Hud.pale
function Hud.useText(text: string?) -- nil: your hands are not free
	useButton.Visible = text ~= nil
	sneakButton.Visible = text ~= nil
	useButton.Text = text or ""
end
Hud.buttons = { sleep = sleep, use = useButton, sneak = sneakButton }

function Hud.dream(on: boolean)
	left.Visible = on
	thumbs.Visible = on and touch()
	if not on then
		tag.Enabled = false
		hint.Visible = false
		Hud.near({})
	end
end

local sheet = Instance.new("Frame")
sheet.Size = UDim2.fromScale(1, 1)
sheet.BorderSizePixel = 0
sheet.BackgroundTransparency = 1
sheet.Active = false
sheet.Parent = cover
local lit = -1
function Hud.light(k: number, colour: Color3)
	if math.abs(k - lit) > 0.002 then
		lit = k
		sheet.BackgroundTransparency = 1 - k
		sheet.BackgroundColor3 = colour
		sheet.Visible = k > 0.002
	end
end

Hud.home(false)
Hud.dream(false)
Hud.result(nil)
return Hud
