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
  Hud.buttons.sleep / use / sneak
Everything is sewn: the button is a small pillow, the pictures are patches, the time is a label with a seam. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Kinds = require(ReplicatedStorage.Shared.Sim.Things)
local Motion = require(script.Parent.Kit.Motion)
local Paint = require(script.Parent.Kit.Paint)
local Screen = require(script.Parent.Kit.Screen)
local Things = require(script.Parent.Look.Things)

local Hud = {}

local rgb, D = Color3.fromRGB, UDim2.new
Hud.ink = rgb(44, 36, 58)
Hud.pale = rgb(252, 244, 228)
Hud.gold = rgb(255, 210, 110)
Hud.font = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
Hud.round = Font.new("rbxasset://fonts/families/FredokaOne.json") -- the letters on the little flags
Hud.coral = rgb(240, 116, 92)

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
	s.Thickness = math.max(1.5, size / 18)
	s.Transparency = 0.35
	s.Parent = l
	l.Parent = parent
	return l
end
local function round(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

-- ---------------------------------------------------------------- cloth
local art: { [string]: Content } = {}
local wearing: { { o: ImageLabel | ImageButton, name: string } } = {}
local function dress(o: any)
	local c = art[o.name]
	if c then
		o.o.ImageContent = c
		o.o.BackgroundTransparency = 1
	end
end
local function cloth(o: ImageLabel | ImageButton, name: string)
	local w = { o = o, name = name }
	table.insert(wearing, w)
	dress(w)
end
local function box(x: number, y: number, hw: number, hh: number, r: number): number
	return Paint.roundBox(x, y, hw, hh, r)
end
local smooth = Paint.smooth
local function threads(x: number, y: number): number
	return math.sin(x * 1.7) * math.sin(y * 1.7) * 0.02 + Paint.fbm(x * 0.03, y * 0.05, 4, 3) * 0.09
end
-- dashes along a line `d` pixels inside the edge
local function stitch(inside: number, along: number, at: number): number
	return (1 - smooth(1.1, 2.1, math.abs(inside - at))) * (if along % 15 < 9.5 then 1 else 0)
end
local function painted(name: string, w: number, h: number, fn: (number, number) -> (number, number, number, number))
	local c = Paint.image(w, h, function(px, py)
		return fn(px - w / 2, py - h / 2)
	end)
	if c then
		art[name] = c
		for _, o in wearing do
			if o.name == name then
				dress(o)
			end
		end
	end
end
function Hud.prepare()
	-- a pillow to press: plump, with ears and a coral seam
	local PW, PH = 520, 196
	painted("pillow", PW, PH, function(x, y)
		local hw, hh = PW / 2 - 22, PH / 2 - 24
		local u, v = math.clamp(x / hw, -1.2, 1.2), math.clamp(y / hh, -1.2, 1.2)
		local ex, ey = hw - 10 * (1 - v * v), hh - 13 * (1 - u * u) -- the sides curve in, the corners stick out
		local d = box(x, y, ex, ey, 20)
		if d > 2 then
			local s = 1 - math.clamp(box(x, y - 8, ex, ey, 20) / 14, 0, 1)
			return 0.06, 0.03, 0.14, s * s * 0.45
		end
		local seam = smooth(-9, -6.5, d)
		local puff = (1 - u ^ 4) * (1 - v ^ 4)
		local light = 0.8 + puff * 0.2 - v * 0.09 + threads(x, y)
		local crease = math.max(0, Paint.fbm(x * 0.016 + math.abs(u) * 2, y * 0.03, 9, 3)) * (1 - puff * 0.7) * 0.4
		light -= crease
		local r, g, b = 1.0 * light, 0.945 * light, 0.86 * light
		local k = 0.86 - v * 0.14
		r, g, b = r + (0.96 * k - r) * seam, g + (0.46 * k - g) * seam, b + (0.36 * k - b) * seam
		return r, g, b, math.clamp(0.5 - d * 0.7, 0, 1)
	end)
	-- a patch: tinted later, so it is nearly white
	local N = 152
	painted("patch", N, N, function(x, y)
		local wob = Paint.fbm(x * 0.05, y * 0.05, 3, 2) * 2.4
		local d = box(x, y, N / 2 - 7, N / 2 - 7, 24) + wob
		if d > 2 then
			local s = 1 - math.clamp(box(x, y - 3, N / 2 - 7, N / 2 - 7, 24) / 6, 0, 1)
			return 0.05, 0.03, 0.12, s * 0.4
		end
		local along = if math.abs(x) > math.abs(y) then y else x
		local t = stitch(-d, along + 100, 10)
		local k = 0.9 + threads(x, y) - smooth(-5, 0, d) * 0.12
		k = k + (1.12 - k) * t
		return k, k, k, math.clamp(0.5 - d * 0.7, 0, 1)
	end)
	-- a sewn label for the time
	local LW, LH = 300, 116
	painted("label", LW, LH, function(x, y)
		local wob = Paint.fbm(x * 0.04, y * 0.05, 8, 2) * 2
		local d = box(x, y, LW / 2 - 9, LH / 2 - 10, 22) + wob
		if d > 2 then
			local s = 1 - math.clamp(box(x, y - 4, LW / 2 - 9, LH / 2 - 10, 22) / 8, 0, 1)
			return 0.05, 0.03, 0.12, s * 0.42
		end
		local along = if math.abs(math.abs(y) - LH / 2) < math.abs(math.abs(x) - LW / 2) then x else y
		local t = stitch(-d, along + 300, 9)
		local k = 0.93 + threads(x, y) - smooth(-5, 0, d) * 0.1
		k = k * (1 - t * 0.42)
		return k, k, k, math.clamp(0.5 - d * 0.7, 0, 1)
	end)
	-- a round button for thumbs
	local B = 200
	painted("coat", B, B, function(x, y)
		local r = math.sqrt(x * x + y * y)
		local R = B / 2 - 10
		local d = r - R
		if d > 2 then
			local s = 1 - math.clamp((math.sqrt(x * x + (y - 5) ^ 2) - R) / 8, 0, 1)
			return 0.05, 0.03, 0.12, s * 0.4
		end
		local k = 0.92 + threads(x, y) * 0.6 - y / R * 0.06
		k -= (1 - smooth(1.5, 6, math.abs(r - R * 0.8))) * 0.16
		k += (1 - smooth(1.5, 5, math.abs(r - R * 0.88))) * 0.08
		return k, k, k, math.clamp(0.5 - d * 0.7, 0, 1)
	end)
	local S = 128
	painted("soft", S, S, function(x, y)
		local k = math.clamp(1 - math.sqrt(x * x + y * y) / (S / 2), 0, 1)
		return 1, 1, 1, k * k * (3 - 2 * k)
	end)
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

local time = label(stage, 92)
time.FontFace = Hud.round
time.Name = "Time"
time.AnchorPoint = Vector2.new(0.5, 0)
time.Position = UDim2.fromScale(0.5, 0)
local marks = label(stage, 26, Hud.pale)
marks.Name = "Best"
marks.AnchorPoint = Vector2.new(0.5, 0)
marks.Position = D(0.5, 0, 0, 202)
marks.RichText = true

-- something to press; `look` is a painted piece
local function press(
	parent: Instance,
	name: string,
	w: number,
	h: number,
	look: string,
	size: number
): (ImageButton, TextLabel)
	local b = Instance.new("ImageButton")
	b.Name = name
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = Hud.pale
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	round(b, h // 3)
	cloth(b, look)
	local t = Instance.new("TextLabel")
	t.Name = "Word"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Hud.round
	t.TextSize = size
	t.TextColor3 = Hud.ink
	t.Text = ""
	t.Parent = b
	b.Parent = parent
	return b, t
end
local sleep, sleepText = press(stage, "Sleep", 276, 104, "pillow", 40)
sleep.AnchorPoint = Vector2.new(0.5, 0)
sleep.Position = D(0.5, 0, 0, 92)
sleepText.Text = "Sleep"
Motion.button(sleep)
local cap = Instance.new("TextLabel") -- the key, on a keyboard only
cap.Name = "Key"
cap.AnchorPoint = Vector2.new(1, 0.5)
cap.Position = D(1, -34, 0.5, 0)
cap.Size = UDim2.fromOffset(34, 34)
cap.BackgroundColor3 = Hud.ink
cap.TextColor3 = Hud.pale
cap.FontFace = Hud.font
cap.TextSize = 21
cap.Text = "E"
round(cap, 10)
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
type Tile = { frame: ImageLabel, view: ViewportFrame, count: TextLabel, odds: TextLabel?, from: number }
local tiles: { [string]: Tile } = {}
local built = false
local function buildRow()
	built = true
	for i, kind in Kinds.list do
		local f = Instance.new("ImageLabel")
		f.Name = kind.id
		f.Position = UDim2.fromOffset((i - 1) * 84 - 3, 17)
		f.Size = UDim2.fromOffset(82, 82)
		f.Rotation = (i * 37 % 5 - 2) * 0.9 -- sewn on by hand
		f.BackgroundColor3 = Hud.ink
		f.BackgroundTransparency = 1
		round(f, 16)
		cloth(f, "patch")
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
		t.view.ImageColor3 = if have > 0 then Color3.new(1, 1, 1) else rgb(58, 44, 82)
		t.view.ImageTransparency = if reach then 0 elseif have > 0 then 0.3 else 0.5
		t.frame.ImageColor3 = if have > 0
			then rgb(255, 226, 178)
			elseif reach then rgb(196, 180, 232)
			else rgb(96, 78, 122)
		t.frame.ImageTransparency = if reach then 0 else 0.4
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
	sleepText.Text = text
	sleep.Visible = on
	cap.Visible = not touch()
end

local result = Instance.new("Frame")
result.Name = "Result"
result.AnchorPoint = Vector2.new(0.5, 0)
result.Position = UDim2.fromScale(0.5, 0.07)
result.Size = UDim2.fromOffset(700, 150)
result.BackgroundTransparency = 1
result.Parent = menu
Screen.autoScale(result, 0.7)
local big = label(result, 60)
big.FontFace = Hud.round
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
local left = Instance.new("ImageLabel")
left.Name = "Left"
left.AnchorPoint = Vector2.new(0.5, 0)
left.Position = D(0.5, 0, 0, 10)
left.Size = UDim2.fromOffset(150, 58)
left.BackgroundTransparency = 1
left.ImageColor3 = Hud.pale
left.Parent = play
cloth(left, "label")
Screen.autoScale(left)
local leftText = Instance.new("TextLabel")
leftText.BackgroundTransparency = 1
leftText.Size = UDim2.fromScale(1, 1)
leftText.FontFace = Hud.round
leftText.TextSize = 34
leftText.TextColor3 = Hud.ink
leftText.Parent = left
local shown = ""
function Hud.left(seconds: number, ringing: boolean)
	local text = Config.clock(seconds)
	if text ~= shown then
		shown = text
		leftText.Text = text
		leftText.TextColor3 = if ringing then Hud.pale else Hud.ink
		left.ImageColor3 = if ringing then Hud.coral else Hud.pale
		left.Rotation = if ringing then (if #text > 0 and math.floor(seconds) % 2 == 0 then 4 else -4) else 0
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
			a.ImageColor3 = rgb(20, 8, 48)
			cloth(a, "soft")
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
local function thumb(name: string, text: string, x: number, y: number, size: number): (ImageButton, TextLabel)
	local b, t = press(thumbs, name, size, size, "coat", 24)
	t.Text = text
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = D(1, x, 1, y)
	b.ImageTransparency = 0.08
	return b, t
end
local useButton, useWord = thumb("Use", "Take", -28, -96, 96)
useButton.ImageColor3 = Hud.gold
local sneakButton = thumb("Sneak", "Quiet", -136, -36, 80)
sneakButton.ImageColor3 = Hud.pale
function Hud.useText(text: string?) -- nil: your hands are not free
	useButton.Visible = text ~= nil
	sneakButton.Visible = text ~= nil
	useWord.Text = text or ""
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
