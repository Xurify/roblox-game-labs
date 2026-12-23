--!strict
--[[ Hud: everything on the screen, made of things from the bus (Ui/*, docs/look.md): one enamel badge for what you can do, the red
cord, a ticket on each sign at the fork, the ticket machine for your money, tickets when somebody pays, the settings card.
  Hud.step(dt)
  Hud.cord(on)                the cord with its key. Hud.pulled(): it was pulled
  Hud.fork(info?)             { home = coins you keep, next = coins for each new passenger, pick = -1 left to 1 right, can, small }
  Hud.coins(n, show)          the number on the machine
  Hud.pay(pay, odds?, at)     somebody pays: a ticket flies from a place in the world into the machine
  Hud.title()                 the wet windscreen while the bus is being built
  Hud.opening(play?)          the title: the roll on the bus winds to the name, one brass button. nil = away
  Hud.dark(k, seconds)        0 = see everything, 1 = black
  Hud.wheel(on)               thumb buttons for steering (touch only)
  Hud.sound(play)             play(name, at?, volume?) and has(name) from the game
  Hud.calm()                  no swinging and shaking
  Hud.wall(kinds, open, now, folk)    photographs and the line map ]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hands = require(script.Parent.Hands)
local Icons = require(script.Parent.HudIcons)
local Ui = script.Parent.Ui
local Badge = require(Ui.Badge)
local Fares = require(Ui.Fares)
local Goods = require(Ui.Goods)
local Loading = require(Ui.Loading)
local Look = require(Ui.Look)
local Machine = require(Ui.Machine)
local Move = require(Ui.Move)
local Noise = require(Ui.Noise)
local Roll = require(Ui.Roll)
local Rope = require(Ui.Rope)
local Settings = require(Ui.Settings)
local Shelf = require(Ui.Shelf)
local Ticket = require(Ui.Ticket)
local Title = require(Ui.Title)
local Wall = require(Ui.Wall)

-- the pictures, before anybody asks how big they are
Shelf.fill()

local Hud = {}
Hud.icon = Icons
Hud.INK = Icons.INK
Hud.CREAM = Icons.CREAM
Hud.FONT = Look.BIG
Ticket.NAME = Config.Title

local function layer(name: string, order: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = order
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return g
end
local gui = layer("Hud", 2)
Hud.gui = gui
local cover = layer("Cover", 1)
local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.fromHex("070A16")
black.BorderSizePixel = 0
black.Parent = cover
Move.fit()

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
function Hud.box(parent: Instance, name: string, size: UDim2, at: UDim2, anchor: Vector2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = size
	f.Position = at
	f.AnchorPoint = anchor
	f.Parent = parent
	return f
end

-- ---------------------------------------------------------------- sound
local play: ((string, Vector3?, number?) -> ())? = nil
local has: ((string) -> boolean)? = nil
function Hud.sound(p: (string, Vector3?, number?) -> (), h: ((string) -> boolean)?)
	play, has = p, h
end
Move.sound = function(name: string, volume: number?)
	local p = play
	if not p then
		return
	end
	local v = volume or 1
	if has and has(name) then
		p(name, nil, v)
	else
		local other = Noise[name]
		if other then
			p(other[1], nil, v * other[2])
		end
	end
end

-- ---------------------------------------------------------------- loading and dark
function Hud.title()
	Loading.show(cover, Config.Title)
end
function Hud.opening(act: (() -> ())?)
	if act then
		Title.show(gui, Config.Title, act)
	else
		Title.hide()
	end
end
function Hud.dark(k: number, seconds: number)
	if k <= 0 then
		Loading.clear()
		Goods.slice = 0
	end
	if seconds <= 0 then
		black.BackgroundTransparency = 1 - k
	else
		TweenService:Create(black, TweenInfo.new(seconds), { BackgroundTransparency = 1 - k }):Play()
	end
end

-- ---------------------------------------------------------------- the pieces
Badge.build(gui, function()
	Hands.use()
end)
Hands.onUse = Badge.press
Rope.build(gui, function()
	Hands.onCord()
	Rope.pulled()
end)
Hud.pulled = Rope.pulled
Fares.build(gui)
Fares.press = function(side: number)
	Hands.pad = side
end
Machine.build(gui)

local dot = Goods.image(gui, "dot", 0, 0, Vector2.new(9, 9))
dot.Name = "Dot"
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.ImageColor3 = Look.CREAM
dot.ImageTransparency = 0.25

function Hud.cord(on: boolean)
	Rope.show(on)
end
function Hud.coins(n: number, show: boolean)
	Machine.set(n, Machine.where() ~= nil)
	if Machine.where() ~= "middle" or not show then
		Machine.show(if show then "corner" else nil)
	end
end
function Hud.pay(pay: number, odds: number?, at: Vector3)
	Machine.show("corner")
	local cam = workspace.CurrentCamera :: Camera
	local p, seen = cam:WorldToViewportPoint(at)
	local v = cam.ViewportSize
	local from = if seen then Vector2.new(p.X, p.Y) else Vector2.new(v.X * 0.5, v.Y * 0.95)
	Machine.take(
		Vector2.new(math.clamp(from.X, v.X * 0.12, v.X * 0.8), math.clamp(from.Y, v.Y * 0.28, v.Y * 0.9)),
		pay,
		odds
	)
end

export type Fork = { home: number, next: number, pick: number, can: boolean, small: boolean? }
local choice: Fares.Info? = nil
function Hud.fork(info: Fork?)
	choice = if info
		then {
			home = info.home,
			next = info.next,
			pick = info.pick,
			can = info.can,
			wheel = Hands.driving,
		}
		else nil
end

local named = false
function Hud.wall(kinds: { string }, open: number, now: number, folk: any?)
	if not named then
		named = true
		local sign = Roll.sign()
		if sign and not Title.isOpen() then
			sign.wind({ Config.Title })
		end
	end
	Wall.map(open, now)
	Wall.photos(kinds, folk)
end

-- ---------------------------------------------------------------- thumbs
local thumbs = Hud.box(gui, "Thumbs", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Vector2.zero)
thumbs.Visible = false
local function round(name: string, icon: string, x: number, inset: number, size: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(x, inset, 1, -30 - size / 2)
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Selectable = false
	b.Parent = thumbs
	local back = Goods.image(b, "round", 0, 0)
	back.Position = UDim2.new(0.5, 0, 0.5, size * 0.03)
	back.Size = UDim2.fromScale(1.21, 1.27)
	back.ZIndex = 1
	local i = Goods.image(b, "do_" .. icon, 0, 0)
	i.Position = UDim2.fromScale(0.5, 0.5)
	i.Size = UDim2.fromScale(0.66, 0.66)
	i.ZIndex = 2
	return b
end
for _, side in { -1, 1 } do
	local b = round(
		if side < 0 then "Left" else "Right",
		if side < 0 then "left" else "right",
		if side < 0 then 0 else 1,
		-side * 80,
		100
	)
	Move.button(b, {
		act = function() end,
		press = 0.88,
		hover = 1,
		on = function(_, held)
			if held then
				Hands.pad = side
			elseif Hands.pad == side then
				Hands.pad = 0
			end
		end,
	})
end
Move.button(round("Stand", "off", 0.5, 0, 80), {
	act = function()
		Hands.onLeave()
	end,
	hover = 1,
})

local atWheel = false
local laid = ""
-- where a thumb finds things: at the wheel our arrows instead of Roblox's stick, and the cord always above the right thumb
local function lay()
	local thumb = touch()
	local v = (workspace.CurrentCamera :: Camera).ViewportSize
	local now = `{thumb} {atWheel} {v}`
	if now == laid then
		return
	end
	laid = now
	local f = Move.fit()
	Machine.wake()
	thumbs.Visible = atWheel and thumb
	GuiService.TouchControlsEnabled = not (atWheel and thumb)
	if thumb then
		-- its bell ends right above the right thumb's button
		local small = math.min(v.X, v.Y) <= 500
		Rope.lay(80, (v.Y - (if small then 250 else 330)) / f)
	else
		Rope.lay(92 * f, 92)
	end
end
function Hud.wheel(on: boolean)
	atWheel = on
	lay()
	if not on then
		Hands.pad = 0
	end
end

-- ---------------------------------------------------------------- settings
-- one knob for everything: all sound groups of the game hang under this one, their balance stays
local all = Instance.new("SoundGroup")
all.Name = "All"
all.Parent = SoundService
local function under(g: Instance)
	if g:IsA("SoundGroup") and string.sub(g.Name, 1, 4) == "Sfx_" then
		g.Parent = all
	end
end
SoundService.ChildAdded:Connect(function(g)
	task.defer(under, g)
end)
for _, g in SoundService:GetChildren() do
	under(g)
end
Settings.build(gui, {
	sound = function(k: number)
		all.Volume = k
	end,
	hold = function(open: boolean)
		Hands.hold(open)
		UserInputService.MouseIconEnabled = open or not Hands.isFree()
	end,
})
UserInputService.InputBegan:Connect(function(i, used)
	if not used and (i.KeyCode == Enum.KeyCode.P or i.KeyCode == Enum.KeyCode.ButtonSelect) then
		Settings.toggle()
	end
end)
Hud.settings = Settings

-- ---------------------------------------------------------------- every frame
function Hud.step(dt: number)
	lay()
	local t = Hands.target
	local free = Hands.isFree() and not Hands.driving and not Settings.isOpen()
	local on = t ~= nil and free and not Title.isOpen()
	dot.Visible = free and not on and not Title.isOpen()
	if t and on then
		local icon = t.spec.icon
		local rim = t.spec.rim
		Badge.step(dt, {
			key = t,
			icon = if type(icon) == "function" then icon() else icon,
			at = t.at,
			rim = if type(rim) == "function" then rim() else rim,
		})
	else
		Badge.step(dt, nil)
	end
	Fares.step(dt, choice)
	Wall.step(dt)
	Settings.button(touch() or Machine.where() == "corner")
end

function Hud.calm(): boolean
	return Move.calm()
end

return Hud
