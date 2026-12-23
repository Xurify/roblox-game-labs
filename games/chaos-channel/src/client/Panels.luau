--!strict
-- The TV Guide: one walnut television holds every menu. Each channel is a screen in Screens/.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Ui = require(script.Parent.Ui)

local Screens = script.Parent.Screens
local Kit = require(Screens.Kit)

local Panels = {}
local new, label = Ui.new, Ui.label
local off, scale, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new

local CHANNELS: { Kit.Channel } = {
	require(Screens.Tonight),
	require(Screens.Wardrobe),
	require(Screens.Cart),
	require(Screens.Workshop),
	require(Screens.Director),
	require(Screens.Weekly),
	require(Screens.Shop),
	require(Screens.Trade),
}
local byId: { [string]: Kit.Channel } = {}
for _, c in CHANNELS do
	byId[c.id] = c
end

local sendFn: (string, any?) -> () = function(_: string, _: any?) end
local gui: ScreenGui
local dim: TextButton
local tv: Frame
local fit: UIScale
local glass: Frame -- the lit picture
local host: Frame
local title: Ui.Lettering
local sub: TextLabel
local coins: TextLabel
local tokens: TextLabel
local snow: Frame
local dial: Frame
local presets: { [string]: { root: TextButton, cap: Frame, text: TextLabel, icon: TextLabel, color: Color3 } } = {}
local openId: string? = nil
local profile: { [string]: any }? = nil
local gotAt = 0
local sig = ""
local shownId: string? = nil
local ticks: { () -> () } = {}

local ctx: Kit.Context = {
	send = function(a: string, p: any?)
		sendFn(a, p)
	end,
	now = function(): number
		return (if profile then profile.now else 0) + (os.clock() - gotAt)
	end,
	tick = function(fn: () -> ())
		table.insert(ticks, fn)
		fn()
	end,
	go = function(id: string?)
		if id then
			Panels.open(id)
		else
			Panels.close()
		end
	end,
	redraw = function()
		sig = ""
		Panels.render()
	end,
	trade = nil,
}

local function buildCabinet()
	tv = new("Frame", gui, {
		Name = "TV",
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.52),
		Size = off(1180, 700),
		BackgroundTransparency = 1,
		Visible = false,
	})
	fit = Instance.new("UIScale")
	fit.Parent = tv
	-- rabbit ears and legs sit behind the cabinet
	for _, s in { -1, 1 } do
		local ear: Frame = new("Frame", tv, {
			AnchorPoint = V2(0.5, 1),
			Position = UDim2.new(0.5, s * 74, 0, 24),
			Size = off(7, 150),
			Rotation = s * 34,
			BackgroundColor3 = P.CreamDark,
			Corner = 4,
			Stroke = { P.ChocolateDark, 2 },
			ZIndex = 0,
			Name = "Ear",
		})
		new("Frame", ear, {
			AnchorPoint = V2(0.5, 0.5),
			Position = scale(0.5, 0),
			Size = off(20, 20),
			BackgroundColor3 = P.Tomato,
			Corner = 10,
			Stroke = { P.ChocolateDark, 3 },
		})
		new("Frame", tv, {
			AnchorPoint = V2(0.5, 0),
			Position = UDim2.new(0.5, s * 430, 1, -14),
			Size = off(24, 90),
			Rotation = -s * 12,
			BackgroundColor3 = P.dark(P.Walnut, 0.6),
			Corner = 6,
			Stroke = { P.ChocolateDark, 3 },
			ZIndex = 0,
			Name = "Leg",
		})
	end
	local cab = Ui.panel(tv, "walnut", UDim2.new(1, 36, 1, 36), off(-18, -18))
	cab.Name = "Cabinet"
	cab.ZIndex = 1
	-- picture tube
	local bezel: Frame = new("Frame", tv, {
		Position = off(28, 28),
		Size = off(872, 644),
		BackgroundColor3 = P.Ink,
		Corner = 46,
		ZIndex = 2,
		Stroke = { P.CreamDark, 5 },
		Name = "Bezel",
	})
	glass = new("Frame", bezel, {
		Position = off(14, 14),
		Size = UDim2.new(1, -28, 1, -28),
		BackgroundColor3 = P.Teal,
		Corner = 36,
		ClipsDescendants = true,
		Name = "Glass",
	})
	title =
		Ui.lettering(glass, "TONIGHT", 50, { size = off(560, 60), pos = off(28, 16), align = "left", z = 4 }, nil, 3)
	sub = label(glass, "", 22, P.Cream, {
		font = Ui.Strong,
		pos = off(30, 75),
		size = off(560, 28),
		align = "left",
		z = 4,
		ink = P.ChocolateDark,
		inkWidth = 2.5,
	})
	local purse: Frame = new("Frame", glass, {
		AnchorPoint = V2(1, 0),
		Position = UDim2.new(1, -26, 0, 26),
		Size = off(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = P.ChocolateDark,
		Corner = 23,
		ZIndex = 4,
		Name = "Purse",
	})
	new("UIListLayout", purse, {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	new("UIPadding", purse, { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 18) })
	Icons.make(purse, "circle-dollar-sign", 26, P.Mustard).LayoutOrder = 1
	coins = label(purse, "0", 24, P.Cream, { font = Ui.Wide, auto = true })
	coins.LayoutOrder = 2
	Icons.make(purse, "frame-video-camera", 26, P.Orange).LayoutOrder = 3
	tokens = label(purse, "0", 24, P.Cream, { font = Ui.Wide, auto = true })
	tokens.LayoutOrder = 4
	host = new("Frame", glass, {
		Position = off(24, 112),
		Size = UDim2.new(1, -48, 1, -132),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Name = "Host",
	})
	-- retune flash: colour bars then clean picture
	snow = new(
		"Frame",
		glass,
		{ Size = scale(1, 1), BackgroundTransparency = 1, ZIndex = 20, Visible = false, Name = "Snow" }
	)
	Ui.stripes(
		snow,
		{ P.Cream, P.Mustard, P.Teal, P.Orange, P.Tomato, P.Pink, P.ChocolateDark },
		{ Size = scale(1, 1) },
		true
	)
	local gloss: Frame = new(
		"Frame",
		glass,
		{ Size = scale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21, Name = "Gloss", Corner = 36 }
	)
	gloss.Active = false
	new("UIGradient", gloss, {
		Rotation = 62,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.84),
			NumberSequenceKeypoint.new(0.18, 0.95),
			NumberSequenceKeypoint.new(0.185, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	-- control column
	local col: Frame = new(
		"Frame",
		tv,
		{ Position = off(920, 28), Size = off(234, 644), BackgroundTransparency = 1, ZIndex = 2, Name = "Column" }
	)
	dial = new("Frame", col, {
		AnchorPoint = V2(0.5, 0.5),
		Position = off(66, 60),
		Size = off(108, 108),
		BackgroundColor3 = P.CreamDark,
		Corner = 54,
		Stroke = { P.ChocolateDark, 4 },
		Name = "Dial",
	})
	Ui.wash(dial, 1, 0.78)
	for i = 0, 11 do
		local a = math.rad(i * 30)
		new("Frame", dial, {
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * 45, 0.5, -math.cos(a) * 45),
			Size = off(3, 10),
			Rotation = i * 30,
			BackgroundColor3 = P.Chocolate,
		})
	end
	new("Frame", dial, {
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.5),
		Size = off(62, 62),
		BackgroundColor3 = P.Chocolate,
		Corner = 31,
		Stroke = { P.ChocolateDark, 3 },
	})
	new("Frame", dial, {
		AnchorPoint = V2(0.5, 1),
		Position = scale(0.5, 0.5),
		Size = off(10, 48),
		BackgroundColor3 = P.Tomato,
		Corner = 5,
		Stroke = { P.ChocolateDark, 2 },
		ZIndex = 3,
	})
	Ui.button(col, {
		name = "CloseTV",
		icon = "x-small",
		color = P.Tomato,
		px = 30,
		size = off(84, 72),
		pos = off(146, 22),
		radius = 20,
		sound = "clunk",
		on = function()
			Panels.close()
		end,
	})
	for i, c in CHANNELS do
		local b: TextButton =
			new("TextButton", col, { Name = "Ch_" .. c.id, Position = off(4, 128 + (i - 1) * 64), Size = off(226, 56) })
		new("Frame", b, {
			Position = off(0, 6),
			Size = UDim2.new(1, 0, 1, -4),
			BackgroundColor3 = P.Ink,
			Corner = 13,
			Name = "Slot",
		})
		local cap: Frame = new("Frame", b, {
			Size = UDim2.new(1, 0, 1, -4),
			BackgroundColor3 = P.CreamDark,
			Corner = 13,
			Stroke = { P.ChocolateDark, 3 },
			ZIndex = 2,
		})
		Ui.wash(cap, 1, 0.88)
		local icon = Icons.make(cap, c.icon, 27, P.Chocolate)
		icon.Size = off(54, 52)
		icon.ZIndex = 3
		local text = label(
			cap,
			c.name,
			21,
			P.ChocolateDark,
			{ font = Ui.Display, pos = off(56, 2), size = UDim2.new(1, -60, 1, 0), align = "left", z = 3 }
		)
		local dotted: Frame = new("Frame", cap, {
			AnchorPoint = V2(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = off(14, 14),
			BackgroundColor3 = P.Tomato,
			Corner = 7,
			Stroke = { P.Cream, 2 },
			ZIndex = 4,
			Visible = false,
			Name = "New",
		})
		dotted.Name = "New"
		Motion.button(b, {
			down = 0.97,
			hover = 1.02,
			onDown = function()
				Sfx.play("tap")
			end,
			onHover = function()
				Sfx.play("hover")
			end,
		})
		b.Activated:Connect(function()
			Panels.open(c.id)
		end)
		presets[c.id] = { root = b, cap = cap, text = text, icon = icon, color = c.color }
	end
end

local function light()
	for i, c in CHANNELS do
		local b = presets[c.id]
		local on = c.id == openId
		local dark = c.color == P.Mustard
		b.cap.BackgroundColor3 = if on then c.color else P.CreamDark
		b.text.TextColor3 = if on and not dark then P.Cream else P.ChocolateDark
		b.icon.TextColor3 = if on and not dark then P.Cream else P.Chocolate
		Motion.spring(b.cap, { Position = off(0, if on then 6 else 0) }, 9, 0.7)
		if on then
			Motion.spring(dial, { Rotation = -120 + (i - 1) * 30 }, 3.4, 0.45)
		end
		local dotted = b.cap:FindFirstChild("New") :: Frame?
		if dotted and profile then
			dotted.Visible = c.news ~= nil and c.news(profile, ctx)
		end
	end
end

function Panels.render()
	local p = profile
	local id = openId
	if not id or not p then
		return
	end
	local c = byId[id]
	local s = id .. "|" .. c.sign(p, ctx)
	if s == sig then
		return
	end
	sig = s
	coins.Text = Ui.commas(p.coins)
	tokens.Text = tostring(p.tokens)
	light()
	-- keep the scroll position when the same channel redraws
	local at = V2(0, 0)
	local oldScroll = host:FindFirstChild("Scroll", true)
	if oldScroll and oldScroll:IsA("ScrollingFrame") and shownId == id then
		at = oldScroll.CanvasPosition
	end
	host:ClearAllChildren()
	table.clear(ticks)
	glass.BackgroundColor3 = c.color
	title.set(string.upper(c.title))
	sub.Text = c.line
	c.draw(host, p, ctx)
	local fresh = host:FindFirstChild("Scroll", true)
	if fresh and fresh:IsA("ScrollingFrame") then
		fresh.CanvasPosition = at
	end
	shownId = id
end

local function retune()
	snow.Visible = true
	snow.Size = scale(1, 1)
	snow.Position = scale(0, 0)
	Sfx.play("static")
	task.delay(0.09, function()
		snow.Position = scale(0, 0)
		Motion.tween(snow, 0.14, { Size = scale(1, 0), Position = scale(0, 0.5) }, Enum.EasingStyle.Quad)
		task.wait(0.15)
		snow.Visible = false
	end)
end

local built = false
local function ensureBuilt()
	if built then
		return
	end
	built = true
	gui = Screen.layer("Guide", 30, true)
	dim = new(
		"TextButton",
		gui,
		{ Name = "Dim", Size = scale(1, 1), BackgroundColor3 = P.Ink, BackgroundTransparency = 1, Visible = false }
	)
	dim.Activated:Connect(function()
		Panels.close()
	end)
	buildCabinet()
	local function layout()
		local v = Screen.viewport()
		fit.Scale =
			math.min(Screen.scale() * 1.08, (v.X - 30) / 1216, (v.Y - (if Screen.compact() then 14 else 84)) / 722)
	end
	Screen.onLayout(layout)
	layout()
end

function Panels.open(id: string?)
	local want = if id and byId[id] then id :: string else "tonight"
	local was = openId
	if was == want then
		return
	end
	ensureBuilt()
	openId = want
	sendFn("requestProfile", {})
	Panels.render()
	retune()
	if was == nil then
		Hud.hide("menu", true)
		dim.Visible = true
		Motion.tween(dim, 0.2, { BackgroundTransparency = 0.4 })
		tv.Visible = true
		tv.Position = scale(0.5, 1.5)
		tv.Rotation = -4
		Motion.spring(tv, { Position = scale(0.5, 0.52), Rotation = 0 }, 3.4, 0.72)
		Sfx.play("whoosh")
		Sfx.play("open")
	end
end

function Panels.close()
	if openId == nil then
		return
	end
	if openId == "trade" and ctx.trade and ctx.trade.open then
		sendFn("tradeCancel", {})
	end
	openId = nil
	sig = ""
	Hud.hide("menu", false)
	Motion.tween(dim, 0.18, { BackgroundTransparency = 1 })
	Motion.spring(tv, { Position = scale(0.5, 1.6), Rotation = 3 }, 3, 1, function()
		if openId == nil then
			tv.Visible = false
			dim.Visible = false
			host:ClearAllChildren()
			table.clear(ticks)
		end
	end)
	Sfx.play("whoosh", { pitch = 0.85 })
	Sfx.play("back")
end

function Panels.isOpen(): boolean
	return openId ~= nil
end

function Panels.updateProfile(p: { [string]: any })
	profile = p
	gotAt = os.clock()
	Panels.render()
end

function Panels.updateTrade(t: { [string]: any })
	ctx.trade = t
	if t.open and openId ~= "trade" then
		Panels.open("trade")
	end
	ctx.redraw()
end

function Panels.init(send: (action: string, payload: any?) -> ())
	sendFn = send
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or openId == nil then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Backspace then
			Panels.close()
		end
		local step = if input.KeyCode == Enum.KeyCode.ButtonR1
			then 1
			elseif input.KeyCode == Enum.KeyCode.ButtonL1 then -1
			else 0
		if step ~= 0 then
			for i, c in CHANNELS do
				if c.id == openId then
					Panels.open(CHANNELS[(i - 1 + step) % #CHANNELS + 1].id)
					break
				end
			end
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc > 0.25 and openId then
			acc = 0
			for _, fn in ticks do
				fn()
			end
		end
	end)
end

return Panels
