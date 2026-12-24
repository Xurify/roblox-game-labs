--!strict
--[[ On the screen while you dream: a small alarm clock on a ribbon, a woven label on the thing in front of you, the shadow of a
mitten at the edge for each one that comes from where you do not look, and three buttons for thumbs.
  Night.show(on)  Night.left(seconds, all, text, ring 0..1)  Night.offer(part?, text?, lift?, keyless?)  Night.hint(key, text, seconds)
  Night.near({ { x, y, k } })  Night.use(text?)  Night.buttons ]]
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sew = require(script.Parent.Sew)
local Woven = require(script.Parent.Woven)

local Night = {}
local D = UDim2.new
Night.sound = function(_: string) end

local layer = Screen.layer("Dream", 2)
Night.layer = layer
local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
local function image(parent: Instance, p: Sew.Piece, at: UDim2, ax: number?, ay: number?): ImageLabel
	local l = Instance.new("ImageLabel")
	Sew.on(l, p)
	l.AnchorPoint = Vector2.new(ax or 0.5, ay or 0.5)
	l.Position = at
	l.Size = UDim2.fromOffset(p.w, p.h)
	l.Parent = parent
	return l
end

-- ---------------------------------------------------------------- the clock on its ribbon
local hang = Instance.new("Frame")
hang.Name = "Left"
hang.BackgroundTransparency = 1
hang.AnchorPoint = Vector2.new(0.5, 0)
hang.Size = UDim2.fromOffset(120, 220)
hang.Parent = layer
Screen.autoScale(hang, 0.7)
Screen.onLayout(function()
	hang.Position = D(1, if Screen.compact() then -78 else -112, 0, -14)
end)
image(hang, Sew.ribbon(13, 82, Sew.red), D(0.5, 0, 0, 0), 0.5, 0)
local clock = Instance.new("Frame")
clock.Name = "Clock"
clock.BackgroundTransparency = 1
clock.AnchorPoint = Vector2.new(0.5, 0.135)
clock.Position = D(0.5, 0, 0, 72)
clock.Size = UDim2.fromOffset(120, 140)
clock.Parent = hang
local clockScale = Motion.scaleOf(clock)
local hammer = image(clock, Sew.hammer(), D(0.5, 0, 0, 44), 0.5, 1)
image(clock, Sew.alarm(), UDim2.fromScale(0.5, 0.5)).ZIndex = 2
local hand = Instance.new("Frame")
hand.BackgroundTransparency = 1
hand.AnchorPoint = Vector2.new(0.5, 0.5)
hand.Position = UDim2.fromOffset(60, 82)
hand.Size = UDim2.fromOffset(88, 88)
hand.ZIndex = 3
hand.Parent = clock
local mark = Instance.new("Frame")
mark.AnchorPoint = Vector2.new(0.5, 0)
mark.Position = D(0.5, 0, 0, 3)
mark.Size = UDim2.fromOffset(6, 13)
mark.BackgroundColor3 = Sew.red
mark.BorderSizePixel = 0
mark.Parent = hand
local r = Instance.new("UICorner")
r.CornerRadius = UDim.new(1, 0)
r.Parent = mark
local digits = Woven.text(clock, 31, Sew.night)
digits.Name = "Digits"
digits.AnchorPoint = Vector2.new(0.5, 0.5)
digits.Position = UDim2.fromOffset(60, 85)
digits.Size = UDim2.fromOffset(80, 40)
digits.ZIndex = 4

local shown, turned = "", -1
local slide = Instance.new("NumberValue")
slide.Value = 1
slide.Changed:Connect(function(k)
	hang.AnchorPoint = Vector2.new(0.5, 1.15 * k)
end)
local ringing = false
function Night.left(seconds: number, all: number, text: string, ring: number)
	if text ~= shown then
		shown = text
		digits.Text = text
		if ring > 0 then
			Motion.pop(clock, 0.25)
		end
	end
	local a = math.floor(seconds / math.max(all, 1) * 720) / 2
	if a ~= turned then
		turned = a
		hand.Rotation = a
	end
	if ring > 0 then
		if not ringing then
			ringing = true
			digits.TextColor3 = Sew.red
		end
		local t = os.clock()
		local hit = math.sin(t * 58)
		clock.Rotation = hit * (3 + 9 * ring) + math.sin(t * 7) * 5 * ring
		hammer.Rotation = hit * 40
		if not Motion.busy(clockScale) then
			clockScale.Scale = 1.12 + 0.62 * ring + 0.05 * math.abs(hit) * ring
		end
	elseif ringing then
		ringing = false
		digits.TextColor3 = Sew.night
		clock.Rotation, hammer.Rotation = 0, 0
		clockScale.Scale = 1
	end
end

-- ---------------------------------------------------------------- a label sewn to a thing
local tag = Instance.new("BillboardGui")
tag.Name = "Offer"
tag.Size = UDim2.fromOffset(460, 110)
tag.AlwaysOnTop = true
tag.LightInfluence = 0
tag.Enabled = false
tag.ResetOnSpawn = false
tag.Parent = layer.Parent -- inside a ScreenGui it would not be drawn
local tagScale = Screen.autoScale(tag :: any, 1)
local offer = Woven.new(tag, { tall = 56, size = 31, name = "Word", tilt = -1.5, key = "E" })
offer.frame.Position = UDim2.fromScale(0.5, 0.42)
local _ = tagScale
local on: Instance? = nil
local gone = 0
function Night.offer(part: Instance?, text: string?, lift: number?, keyless: boolean?)
	if part then
		if part ~= on then
			on = part
			tag.Adornee = part :: any
			tag.StudsOffsetWorldSpace = Vector3.new(0, lift or 3, 0)
			Night.sound("touch")
		end
		tag.Enabled = true
		offer.key(
			if touch() or keyless
				then nil
				elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "X"
				else "E"
		)
		offer.say(text or "")
		offer.come()
	elseif on then
		on = nil
		offer.go()
		gone += 1
		local n = gone
		task.delay(0.2, function()
			if not on and n == gone then
				tag.Enabled = false
			end
		end)
	end
end

local foot = Instance.new("Frame")
foot.Name = "Hint"
foot.BackgroundTransparency = 1
foot.AnchorPoint = Vector2.new(0.5, 1)
foot.Position = D(0.5, 0, 1, -40)
foot.Size = UDim2.fromOffset(300, 60)
foot.Parent = layer
Screen.autoScale(foot)
local hint = Woven.new(foot, { tall = 54, size = 30, name = "Word", tilt = 1, key = "Shift" })
hint.frame.Position = UDim2.fromScale(0.5, 0.5)
local hints = 0
function Night.hint(key: string, text: string, seconds: number)
	if touch() then
		return -- the buttons say it themselves
	end
	hints += 1
	local n = hints
	hint.key(key)
	hint.say(text)
	hint.come()
	task.delay(seconds, function()
		if hints == n then
			hint.go()
		end
	end)
end

-- ---------------------------------------------------------------- a mitten reaches in where you do not look
local painted = false -- painting takes several frames, and `near` must never wait
task.spawn(function()
	Sew.mitten()
	painted = true
end)
local mittens: { ImageLabel } = {}
local strong: { number } = {}
local lately = os.clock()
-- every frame, also with an empty list: a mitten that is not in it draws back
function Night.near(list: { { x: number, y: number, k: number } })
	local size = layer.AbsoluteSize
	local now = os.clock()
	local soft = math.min(1, (now - lately) * 9)
	lately = now
	for i = 1, math.max(#mittens, #list) do
		local m = mittens[i]
		if not m then
			if not painted then
				return
			end
			m = image(layer, Sew.mitten(), UDim2.new(), 0.5, 0.5)
			m.ZIndex = 0
			mittens[i] = m
		end
		local w = list[i]
		local want = if w then 0.95 * math.min(1, w.k * 1.6) else 0
		strong[i] = (strong[i] or 0) + (want - (strong[i] or 0)) * soft
		m.Visible = strong[i] > 0.01
		m.ImageTransparency = 1 - strong[i]
		if w then
			local s = size.Y * (0.34 + 0.2 * w.k)
			local a = math.atan2(-w.x, w.y) -- fingers towards the middle
			local out = 0.62 - 0.2 * w.k
			m.Position = UDim2.fromOffset(size.X * (0.5 + w.x * out), size.Y * (0.5 + w.y * (out + 0.02)))
			m.Rotation = math.deg(a) + math.sin(os.clock() * 1.3 + i) * 4
			m.Size = UDim2.fromOffset(s * 0.77, s)
		end
	end
end

-- ---------------------------------------------------------------- thumbs
local thumbs = Instance.new("Frame")
thumbs.BackgroundTransparency = 1
thumbs.Size = UDim2.fromScale(1, 1)
thumbs.Parent = layer
local function thumb(
	name: string,
	text: string,
	x: number,
	y: number,
	size: number,
	colour: Color3
): (ImageButton, Woven.Label)
	local b = Instance.new("ImageButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = D(1, x, 1, y)
	b.Size = UDim2.fromOffset(size, size)
	b.Parent = thumbs
	image(b, Sew.button(name, size / 2, colour, Sew.cream), UDim2.fromScale(0.5, 0.5))
	local l = Woven.new(b, { tall = 34, size = 22, name = "Word", tilt = -3 })
	l.frame.Position = D(0.5, 0, 1, -10)
	l.frame.ZIndex = 3
	l.say(text)
	l.come()
	Motion.button(b, { down = 0.88 })
	return b, l
end
local use, useWord = thumb("Use", "Take", -30, -104, 92, Sew.red)
local sneak = thumb("Sneak", "Quiet", -136, -36, 78, Color3.fromRGB(88, 104, 172))
function Night.use(text: string?) -- nil: your hands are not free
	use.Visible = text ~= nil
	sneak.Visible = text ~= nil
	if text then
		useWord.say(text)
	end
end
Night.buttons = { use = use, sneak = sneak }

local here = true
function Night.show(new: boolean)
	thumbs.Visible = new and touch()
	if new == here then
		return
	end
	here = new
	if new then
		hang.Visible = true
		Motion.spring(slide, { Value = 0 }, 3, 0.55)
	else
		Motion.spring(slide, { Value = 1 }, 5, 1, function()
			hang.Visible = here
		end)
		Night.offer(nil)
		hint.go()
	end
end
Night.show(false)

return Night
