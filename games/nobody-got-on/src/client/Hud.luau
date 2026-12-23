--!strict
--[[ Hud: almost nothing. A sticker on the thing you can use, the bell, two road signs at the fork, your coins.
  Hud.step(dt, camera)
  Hud.cord(on)                show the bell with its key
  Hud.fork(info?)             { home = coins you keep, next = coins for each new passenger, pick = -1 left to 1 right, can = boolean }
  Hud.coins(n, show)          the purse
  Hud.pop(text, at, colour?)  a small number that flies up from a place in the world
  Hud.title()                 the name while the bus is being built
  Hud.dark(k, seconds)        0 = see everything, 1 = black
  Hud.wheel(on)               thumb buttons for steering (touch only)
  Hud.icon = HudIcons ]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Hands = require(script.Parent.Hands)
local Icons = require(script.Parent.HudIcons)

local Hud = {}
Hud.icon = Icons
Hud.INK = Icons.INK
Hud.CREAM = Icons.CREAM
Hud.FONT = Font.new("rbxasset://fonts/families/Grandstander.json", Enum.FontWeight.Bold)

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 2
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
Hud.gui = gui
local cover = Instance.new("ScreenGui")
cover.Name = "Cover"
cover.IgnoreGuiInset = true
cover.ResetOnSpawn = false
cover.DisplayOrder = 1
cover.Parent = gui.Parent
local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.fromHex("070A16")
black.BorderSizePixel = 0
black.Parent = cover

local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
Hud.touch = touch

function Hud.text(parent: Instance, name: string, text: string, size: number, colour: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = Hud.FONT
	l.TextSize = size
	l.TextColor3 = colour
	l.Text = text
	l.Parent = parent
	return l
end

local function box(parent: Instance, name: string, size: UDim2, at: UDim2, anchor: Vector2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = size
	f.Position = at
	f.AnchorPoint = anchor
	f.Parent = parent
	return f
end
Hud.box = box

-- the name of the game and a small bus on its way while everything is being built. Goes away with the dark
local title: Frame? = nil
function Hud.title()
	local f = Hud.box(cover, "Title", UDim2.fromOffset(560, 190), UDim2.fromScale(0.5, 0.48), Vector2.new(0.5, 0.5))
	local s = Instance.new("UIScale")
	s.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 800, 0.6, 1.6)
	s.Parent = f
	local t = Hud.text(f, "Name", "Nobody Got On", 66, Hud.CREAM)
	t.Size = UDim2.new(1, 0, 0, 90)
	for i = 0, 12 do
		Icons.shape(f, 0.14 + i * 0.06, 0.87, 0.028, 0.026, "39456F", 0.5)
	end
	local bus = Hud.box(f, "Bus", UDim2.fromOffset(62, 62), UDim2.fromScale(0.1, 0.72), Vector2.new(0.5, 0.5))
	Icons.draw(bus, "come")
	TweenService:Create(bus, TweenInfo.new(9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.9, 0.72),
	}):Play()
	title = f
end
function Hud.dark(k: number, seconds: number)
	if k <= 0 and title then
		title:Destroy()
		title = nil
	end
	if seconds <= 0 then
		black.BackgroundTransparency = 1 - k
	else
		TweenService:Create(black, TweenInfo.new(seconds), { BackgroundTransparency = 1 - k }):Play()
	end
end

-- ---------------------------------------------------------------- the sticker on what you can use
local prompt = box(gui, "Prompt", UDim2.fromOffset(74, 74), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
prompt.Visible = false
local tap = Instance.new("TextButton")
tap.Name = "Use"
tap.Size = UDim2.fromScale(1, 1)
tap.BackgroundTransparency = 1
tap.Text = ""
tap.ZIndex = 5
tap.Parent = prompt
tap.Activated:Connect(function()
	Hands.use()
end)
local picture: Frame? = nil
local pictureName = ""
local function key(parent: Instance, letter: string): TextLabel
	local k = Hud.text(parent, "Key", letter, 20, Hud.INK)
	k.AnchorPoint = Vector2.new(0.5, 0.5)
	k.Position = UDim2.new(1, -6, 1, -6)
	k.Size = UDim2.fromOffset(30, 30)
	k.BackgroundTransparency = 0
	k.BackgroundColor3 = Color3.fromHex("F2C25B")
	k.ZIndex = 4
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 9)
	c.Parent = k
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Hud.INK
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = k
	return k
end
local promptKey = key(prompt, "E")
local dot = Icons.shape(gui, 0.5, 0.5, 0, 0, "FFF3DC", 1)
dot.Name = "Dot"
dot.Size = UDim2.fromOffset(5, 5)
dot.BackgroundTransparency = 0.45

-- ---------------------------------------------------------------- the bell
local bell = box(gui, "Bell", UDim2.fromOffset(72, 72), UDim2.new(1, -28, 1, -28), Vector2.new(1, 1))
bell.Visible = false
Icons.sticker(bell, "cord")
local bellKey = key(bell, "Q")
local bellTap = Instance.new("TextButton")
bellTap.Name = "Pull"
bellTap.Size = UDim2.fromScale(1, 1)
bellTap.BackgroundTransparency = 1
bellTap.Text = ""
bellTap.ZIndex = 5
bellTap.Parent = bell
bellTap.Activated:Connect(function()
	Hands.onCord()
end)
function Hud.cord(on: boolean)
	bell.Visible = on
end

-- ---------------------------------------------------------------- the purse
local purse = box(gui, "Purse", UDim2.fromOffset(150, 48), UDim2.new(1, -24, 0, 20), Vector2.new(1, 0))
purse.Visible = false
local coin = box(purse, "Coin", UDim2.fromOffset(48, 48), UDim2.fromScale(1, 0.5), Vector2.new(1, 0.5))
Icons.draw(coin, "coin")
local sum = Hud.text(purse, "Sum", "0", 32, Hud.CREAM)
sum.Size = UDim2.new(1, -54, 1, 4)
sum.TextXAlignment = Enum.TextXAlignment.Right
local function outline(o: TextLabel, w: number)
	local s = Instance.new("UIStroke")
	s.Thickness = w
	s.Color = Hud.INK
	s.Parent = o
end
Hud.outline = outline
outline(sum, 3)
function Hud.coins(n: number, show: boolean)
	sum.Text = tostring(n)
	purse.Visible = show
end

-- ---------------------------------------------------------------- the fork
local fork = box(gui, "Fork", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Vector2.zero)
fork.Visible = false
local function sign(name: string, words: string, x: number, colour: string, letter: string)
	local f = box(fork, name, UDim2.fromOffset(290, 118), UDim2.fromScale(x, 0.3), Vector2.new(0.5, 0.5))
	local post = Icons.shape(f, 0.5, 1.3, 0.05, 1.1, "2A2438", 0.4)
	post.ZIndex = 0
	local back = Icons.shape(f, 0.5, 0.5, 1, 1, "2A2438", 0.3)
	local face = Icons.shape(back, 0.5, 0.5, 0.965, 0.915, colour, 0.27)
	local rim = Icons.shape(face, 0.5, 0.5, 0.95, 0.88, "FFF3DC", 0.24)
	Icons.shape(rim, 0.5, 0.5, 0.982, 0.955, colour, 0.23)
	local word = Hud.text(f, "Words", words, 34, Hud.CREAM)
	word.Size = UDim2.fromScale(1, 0.5)
	word.Position = UDim2.fromScale(0, 0.1)
	word.ZIndex = 3
	local money = Hud.text(f, "Coins", "", 30, Color3.fromHex("FFD978"))
	money.Size = UDim2.fromScale(0.5, 0.4)
	money.Position = UDim2.fromScale(0.02, 0.53)
	money.TextXAlignment = Enum.TextXAlignment.Right
	money.ZIndex = 3
	local c = box(f, "Coin", UDim2.fromOffset(40, 40), UDim2.fromScale(0.54, 0.73), Vector2.new(0, 0.5))
	c.ZIndex = 3
	Icons.draw(c, "coin")
	local k = key(f, letter)
	k.Position = UDim2.fromScale(0.5, 1.02)
	k.Size = UDim2.fromOffset(40, 40)
	k.TextSize = 24
	local scale = Instance.new("UIScale")
	scale.Parent = f
	local press = Instance.new("TextButton")
	press.Name = "Go"
	press.Size = UDim2.fromScale(1, 1.2)
	press.BackgroundTransparency = 1
	press.Text = ""
	press.ZIndex = 6
	press.Parent = f
	press.MouseButton1Down:Connect(function()
		Hands.pad = if x < 0.5 then -1 else 1
	end)
	press.MouseButton1Up:Connect(function()
		Hands.pad = 0
	end)
	-- small: the words stand on a real sign ahead, here is only the money and the key
	local function small(on: boolean)
		post.Visible, word.Visible, rim.Visible = not on, not on, not on
		f.Size = if on then UDim2.fromOffset(140, 66) else UDim2.fromOffset(290, 118)
		f.Position = if on then UDim2.fromScale(if x < 0.5 then 0.315 else 0.7, 0.4) else UDim2.fromScale(x, 0.3)
		money.Position = UDim2.fromScale(0.02, if on then 0.24 else 0.53)
		c.Position = UDim2.fromScale(0.54, if on then 0.44 else 0.73)
	end
	return { frame = f, money = money, scale = scale, key = k, small = small }
end
local home = sign("Depot", "Depot", 0.76, "4F7A5B", "D")
local onward = sign("NextStop", "Next stop", 0.24, "3F6FA8", "A")
export type Fork = { home: number, next: number, pick: number, can: boolean, small: boolean? }
function Hud.fork(info: Fork?)
	fork.Visible = info ~= nil
	if info then
		home.money.Text = tostring(info.home)
		onward.money.Text = tostring(info.next)
		onward.frame.Visible = info.can
		home.small(info.small == true)
		onward.small(info.small == true)
		home.scale.Scale = 1 + math.max(0, info.pick) * 0.25
		onward.scale.Scale = 1 + math.max(0, -info.pick) * 0.25
		home.frame.Rotation = 2 + math.max(0, info.pick) * 4
		onward.frame.Rotation = -2 - math.max(0, -info.pick) * 4
	end
end

-- ---------------------------------------------------------------- thumbs
local thumbs = box(gui, "Thumbs", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Vector2.zero)
thumbs.Visible = false
for _, t in { { "Left", 0, 180 }, { "Right", 1, 0 } } :: { any } do
	local b = Instance.new("TextButton")
	b.Name = t[1]
	b.AnchorPoint = Vector2.new(t[2], 1)
	b.Position = UDim2.new(t[2], if t[2] == 0 then 30 else -30, 1, -30)
	b.Size = UDim2.fromOffset(96, 96)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Parent = thumbs
	Icons.sticker(b, if t[2] == 0 then "pull" else "push")
	b.MouseButton1Down:Connect(function()
		Hands.pad = if t[2] == 0 then -1 else 1
	end)
	b.MouseButton1Up:Connect(function()
		Hands.pad = 0
	end)
	b.MouseLeave:Connect(function()
		Hands.pad = 0
	end)
end
local leave = Instance.new("TextButton")
leave.Name = "Stand"
leave.AnchorPoint = Vector2.new(0.5, 1)
leave.Position = UDim2.new(0.5, 0, 1, -30)
leave.Size = UDim2.fromOffset(76, 76)
leave.BackgroundTransparency = 1
leave.Text = ""
leave.Parent = thumbs
Icons.sticker(leave, "off")
leave.Activated:Connect(function()
	Hands.onLeave()
end)
local atWheel = false
local laid = ""
-- where a thumb finds things: at the wheel our arrows instead of Roblox's stick, and the cord always above the right thumb
local function lay()
	local thumb = touch()
	local v = (workspace.CurrentCamera :: Camera).ViewportSize
	local small = math.min(v.X, v.Y) <= 500
	local now = `{thumb} {atWheel} {small}`
	if now == laid then
		return
	end
	laid = now
	thumbs.Visible = atWheel and thumb
	GuiService.TouchControlsEnabled = not (atWheel and thumb)
	bell.Position = UDim2.new(1, -28, 1, if not thumb then -28 elseif small then -142 else -226)
end
function Hud.wheel(on: boolean)
	atWheel = on
	lay()
	if not on then
		Hands.pad = 0
	end
end

-- ---------------------------------------------------------------- numbers that fly up
type Pop = { label: TextLabel, at: Vector3, t: number }
local pops: { Pop } = {}
function Hud.pop(text: string, at: Vector3, colour: Color3?)
	local l = Hud.text(gui, "Pop", text, 40, colour or Color3.fromHex("FFD978"))
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = UDim2.fromOffset(420, 50)
	outline(l, 3)
	for _, o in pops do
		-- the ones before make room
		if (o.at - at).Magnitude < 4 then
			o.at += Vector3.new(0, 0.85, 0)
		end
	end
	table.insert(pops, { label = l, at = at, t = 0 })
end

local shown = 0
function Hud.step(dt: number)
	local cam = workspace.CurrentCamera
	local t = Hands.target
	local free = Hands.isFree() and not Hands.driving
	dot.Visible = free and t == nil
	if t and free then
		local icon = t.spec.icon
		local name: string = if type(icon) == "function" then icon() else icon
		if name ~= pictureName or not picture then
			if picture then
				picture:Destroy()
			end
			picture = Icons.sticker(prompt, name)
			pictureName = name
			shown = 0
		end
		local p, on = cam:WorldToViewportPoint(t.at)
		if on then
			-- never under the middle of the screen's edge, always readable
			local v = cam.ViewportSize
			prompt.Position = UDim2.fromOffset(
				math.clamp(p.X, 70, math.max(70, v.X - 70)),
				math.clamp(p.Y, 80, math.max(80, v.Y - 80))
			)
		end
		shown = math.min(1, shown + dt * 8)
		local s = 74 * (0.6 + 0.4 * math.sin(shown * math.pi * 0.62) / math.sin(math.pi * 0.62))
		prompt.Size = UDim2.fromOffset(s, s)
		prompt.Visible = true
		promptKey.Visible = not touch()
	else
		prompt.Visible = false
		shown = 0
	end
	lay()
	bellKey.Visible = not touch()
	home.key.Visible = not touch()
	onward.key.Visible = not touch()
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	promptKey.Text = if pad then "X" else "E"
	bellKey.Text = if pad then "Y" else "Q"
	for i = #pops, 1, -1 do
		local o = pops[i]
		o.t += dt
		local p, on = cam:WorldToViewportPoint(o.at + Vector3.new(0, o.t * 1.6, 0))
		o.label.Visible = on
		o.label.Position = UDim2.fromOffset(p.X, p.Y)
		o.label.TextTransparency = math.clamp((o.t - 0.9) / 0.5, 0, 1)
		if o.t > 1.4 then
			o.label:Destroy()
			table.remove(pops, i)
		end
	end
end

function Hud.calm(): boolean
	return GuiService.ReducedMotionEnabled
end

return Hud
