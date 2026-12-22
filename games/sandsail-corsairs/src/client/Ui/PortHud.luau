--!strict
-- PortHud: the four things that matter ashore. Renown, purse, SET SAIL and the log book.
local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)

local PortHud = {}
local C = Theme.C

type Coin = { frame: Frame, label: TextLabel, icon: ImageLabel, value: number }
local root: Frame
local coins: { [string]: Coin } = {}
local renownNum: TextLabel
local renownFill: Frame
local renownNext: TextLabel
local renownDisc: ImageLabel
local badge: ImageLabel
local badgeText: TextLabel
local sail: ImageButton
local purse: Frame
local sailSub: TextLabel
local pulse = false
local shown = false

local function coin(parent: Frame, name: string, order: number)
	local f = Theme.frame(parent, {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 60),
		AutomaticSize = Enum.AutomaticSize.X,
	})
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 7)
	list.Parent = f
	local icon = Theme.icon(f, name, 46, { LayoutOrder = 1 })
	local label = Theme.text(f, "0", 34, C.ink, {
		FontFace = Theme.Display,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		LayoutOrder = 2,
	})
	coins[name] = { frame = f, label = label, icon = icon, value = -1 }
end

function PortHud.create(canvas: Frame, setSail: () -> (), openLog: () -> ())
	root = Theme.frame(canvas, { Name = "Port", Size = UDim2.fromScale(1, 1), Visible = false })

	-- Renown medal, below Roblox's own top-left buttons
	local medal = Theme.frame(root, {
		Name = "Renown",
		Size = UDim2.fromOffset(330, 92),
		Position = UDim2.fromOffset(22, 74),
	})
	local strip = Theme.panel(medal, "card2", C.cream, {
		Size = UDim2.fromOffset(262, 66),
		Position = UDim2.fromOffset(60, 12),
	})
	renownNext = Theme.text(strip, "", 18, C.ink, {
		Size = UDim2.new(1, -44, 0, 24),
		Position = UDim2.fromOffset(34, 6),
	})
	local bar = Theme.frame(strip, {
		Size = UDim2.fromOffset(204, 18),
		Position = UDim2.fromOffset(34, 32),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.paper,
	})
	Theme.stroke(bar, 2.5)
	renownFill = Theme.frame(bar, {
		Size = UDim2.fromScale(0, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.coral,
	})
	renownDisc = Theme.panel(medal, "disc", C.indigo, { Size = UDim2.fromOffset(92, 92) })
	renownNum = Theme.letter(renownDisc, "1", 46, C.cream, {
		Size = UDim2.fromScale(0.94, 0.94),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 4, 3)

	-- Purse
	purse = Theme.frame(root, {
		Name = "Purse",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -22, 0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 74),
	})
	local back = Theme.panel(purse, "card1", C.cream, { Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	back.Name = "Back"
	local inner = Theme.frame(purse, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.new(0, 0, 1, -6),
	})
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 26)
	pad.Parent = inner
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 24)
	list.Parent = inner
	coin(inner, "scrap", 1)
	coin(inner, "core", 2)
	coin(inner, "glass", 3)

	-- SET SAIL: the one loud button
	sail = Theme.button(root, {
		plate = "burst",
		color = C.saffron,
		size = UDim2.fromOffset(400, 196),
		sound = "ui_stamp",
		props = {
			Name = "SetSail",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Rotation = -2,
		},
	}, setSail)
	Theme.letter(sail, "SET SAIL!", 60, C.cream, {
		Size = UDim2.fromScale(0.95, 0.5),
		Position = UDim2.fromScale(0, 0.17),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 6, 5)
	local row = Theme.frame(sail, {
		Size = UDim2.fromScale(0.95, 0.2),
		Position = UDim2.fromScale(0, 0.6),
	})
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Padding = UDim.new(0, 8)
	rl.Parent = row
	Theme.key(row, "F", 34, { LayoutOrder = 1, Name = "KeyHint" })
	sailSub = Theme.text(row, "Shallow Dunes", 21, C.ink, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		LayoutOrder = 2,
	})

	-- Log book
	local log = Theme.button(root, {
		plate = "card2",
		color = C.coral,
		size = UDim2.fromOffset(196, 84),
		sound = "ui_page",
		props = {
			Name = "LogBook",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -22, 1, -22),
		},
	}, openLog)
	Theme.icon(log, "scroll", 62, { Position = UDim2.fromOffset(10, 6), Rotation = -7 })
	Theme.letter(log, "LOG", 34, C.cream, {
		Size = UDim2.fromOffset(80, 40),
		Position = UDim2.fromOffset(80, 6),
	}, 4, 3)
	Theme.key(log, "TAB", 26, { Position = UDim2.fromOffset(82, 46), Name = "KeyHint" })
	badge = Theme.panel(log, "disc", C.saffron, {
		Size = UDim2.fromOffset(44, 44),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -14, 0, 6),
		Visible = false,
	})
	badgeText = Theme.text(badge, "1", 22, C.ink, {
		FontFace = Theme.Display,
		Size = UDim2.fromScale(0.92, 0.92),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	task.spawn(function()
		while true do
			task.wait(1.15)
			if shown and pulse then
				Motion.impulse(Motion.scaleOf(sail), "Scale", 0.9, 3, 0.35)
			end
		end
	end)
	Screen.onLayout(function()
		if Screen.compact() then
			medal.Position = UDim2.fromOffset(14, 84)
		else
			medal.Position = UDim2.fromOffset(22, 74)
		end
	end)
end

local function setCoin(name: string, v: number)
	local c = coins[name]
	if c.value == v then
		return
	end
	local from = c.value
	c.value = v
	if from < 0 then
		c.label.Text = Theme.number(v)
		return
	end
	Motion.count(c.label, from, v, 0.7, Theme.number)
	Motion.pop(c.frame, if v > from then 1.2 else 0.6)
	c.label.TextColor3 = if v > from then C.skyDeep else C.coral
	task.delay(0.8, function()
		c.label.TextColor3 = C.ink
	end)
	if v > from and shown then
		Sfx.play("ui_coin")
	end
end

-- Where rewards fly to.
function PortHud.coinTarget(name: string): GuiObject?
	local c = coins[name]
	return c and c.icon
end

local lastLevel = 0
function PortHud.update(state: any)
	setCoin("scrap", state.scrap or 0)
	setCoin("core", state.cores or 0)
	setCoin("glass", state.rawGlass or 0)
	local r = state.renown
	if r then
		renownNum.Text = tostring(r.level)
		if lastLevel > 0 and r.level > lastLevel then
			Motion.pop(renownDisc, 2)
		end
		lastLevel = r.level
		Motion.spring(renownFill, { Size = UDim2.fromScale(math.clamp(r.progress or 0, 0.02, 1), 1) }, 2.5, 0.9)
		local nxt = r.nextUnlock
		if typeof(nxt) == "table" then
			nxt = nxt.name or nxt.text
		end
		renownNext.Text = if nxt then "Next: " .. tostring(nxt) else "Corsair legend"
		local size = 18
		while size > 14 and Theme.width(renownNext.Text, size) > 214 do
			size -= 1
		end
		renownNext.TextSize = size
	end
	local nx = state.loop and state.loop.next
	if nx then
		sailSub.Text = if nx.kind == "wreck"
			then string.format("Wreck: %s, %d m", Theme.number(nx.value), nx.away)
			else state.sectorName or "Shallow Dunes"
	end
	local n = 0
	if state.refinery then
		for _, b in state.refinery.batches do
			if b.ready then
				n += 1
			end
		end
	end
	for _, m in state.modules or {} do
		if (m.scrapCost or 1e9) <= (state.scrap or 0) and (m.coreCost or 0) <= (state.cores or 0) then
			n += 1
		end
	end
	badge.Visible = n > 0
	if badgeText.Text ~= tostring(n) then
		badgeText.Text = tostring(n)
		Motion.pop(badge, 1.5)
	end
end

function PortHud.sector(name: string)
	sailSub.Text = name
end

function PortHud.setPulse(on: boolean)
	pulse = on
end

function PortHud.show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	root.Visible = true
	if on then
		root.Position = UDim2.fromOffset(0, 0)
		for i, o in { sail, purse } :: { GuiObject } do
			task.delay(i * 0.06, function()
				Motion.enter(o, 0.4, 4, 0.5)
			end)
		end
	else
		root.Visible = false
	end
end

return PortHud
