--!strict
-- Five clusters at the edges: isle tally, goal or fight banner, the Atelier medallion, the two vials, and messages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(ReplicatedStorage.Shared.Sim.ReactionData)

local Theme = require(script.Parent.Theme)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Icons = require(script.Parent.Kit.Icons)
local Art = require(script.Parent.Art)
local Controls = require(script.Parent.Controls)
local Paint = require(script.Parent.Kit.Paint)

local LocalPlayer = Players.LocalPlayer
local HUD = {}

HUD.onOpen = function(_tab: string?, _sub: string?) end
HUD.onLeaveMatch = function() end

local CENTER = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local mid = Vector2.new(0.5, 0.5)

local gui: ScreenGui
local toastGui: ScreenGui
local state: { [string]: any } = {}
local match: { [string]: any } = { kind = "none" }

type Vial = {
	root: GuiObject,
	level: Frame,
	fill: ImageLabel,
	glyph: ImageLabel,
	element: string,
	was: number,
	slot: number,
	glow: ImageLabel,
}
local vials: { Vial } = {}
local touchVials: { Vial } = {}

local tally: ImageLabel
local shardLabel: TextLabel
local shardIcon: ImageLabel
local riskLabel: TextLabel
local riskChip: ImageLabel
local isleNumber: TextLabel
local isleLabel: TextLabel
local setIsle: (number, boolean?) -> ()
local shownShards = 0
local firstState = true

local banner: Frame
local goalPlate: ImageLabel
local goalLabel: TextLabel
local goalIcon: TextLabel
local fight: Frame
local fightName: TextLabel
local fightNote: TextLabel
local fightClock: TextLabel
local setBoss: (number, boolean?) -> ()
local pips: { ImageLabel } = {}
local pipRow: Frame
local duel: Frame
local duelLeft: TextLabel
local duelRight: TextLabel
local duelClock: TextLabel
local leaveButton: ImageButton

local medallion: ImageButton
local badge: Frame
local weatherChip: ImageLabel
local weatherGlyph: ImageLabel
local weatherLabel: TextLabel

local dock: Frame
local healthLabel: TextLabel
local setHealth: (number, boolean?) -> ()
local healthPlate: ImageLabel
local cracks: Frame
local pairPlate: ImageLabel
local pairGlyph: ImageLabel
local pairName: TextLabel
local pairNote: TextLabel
local dashDisc: ImageButton
local dashIcon: TextLabel
local touchDock: Frame
local touchDash: ImageButton
local vignette: ImageLabel
local pairKey = ""

local REACTION: { [string]: any } = {}
for _, r in Data.Reactions :: { any } do
	if r.family == "pair" then
		REACTION[r.incoming .. r.on] = r
		REACTION[r.on .. r.incoming] = r
	end
end

local function makeVial(root: GuiObject, slot: number, w: number): Vial
	local h = w * 1.4
	local glow = Theme.image(root, "glow", UDim2.fromOffset(w * 1.9, w * 1.9), UDim2.new(0.5, 0, 0, h * 0.62), nil, mid)
	glow.ImageTransparency = 1
	local level = Theme.frame(root, UDim2.fromOffset(w, h), UDim2.new(0.5, 0, 0, h), Vector2.new(0.5, 1))
	level.ClipsDescendants = true
	local fill = Theme.image(level, "fill", UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 1), nil, Vector2.new(0.5, 1))
	local glass = Theme.image(root, "glass", UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0), nil, Vector2.new(0.5, 0))
	glass.ZIndex = 3
	local glyph = Theme.glyph(root, "Fire", math.floor(w * 0.44), UDim2.new(0.5, 0, 0, h * 0.62), Theme.Porcelain, mid)
	glyph.ZIndex = 4
	return {
		root = root,
		level = level,
		fill = fill,
		glyph = glyph,
		element = "",
		was = 0,
		slot = slot,
		glow = glow,
	}
end

local function buildTally()
	tally = Theme.plate(gui, "shard", UDim2.fromOffset(326, 100), nil)
	tally.Name = "Tally"
	Screen.autoScale(tally, 0.62)
	local disc = Theme.image(tally, "disc", UDim2.fromOffset(104, 104), UDim2.new(0, 46, 0.5, 0), nil, mid)
	isleNumber = Theme.text(disc, {
		text = "1",
		size = 44,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = UDim2.new(1, 0, 1, -6),
		align = CENTER,
	})
	shardIcon = Theme.image(tally, "shardIcon", UDim2.fromOffset(36, 36), UDim2.fromOffset(104, 13))
	shardLabel = Theme.text(tally, {
		text = "0",
		size = Theme.L,
		font = Theme.Bold,
		box = UDim2.fromOffset(110, 36),
		pos = UDim2.fromOffset(144, 13),
		name = "Shards",
	})
	riskChip = Theme.plate(tally, "pink", UDim2.fromOffset(92, 36), UDim2.new(1, -14, 0, 13), Vector2.new(1, 0), 0.5)
	riskLabel = Theme.text(riskChip, {
		size = Theme.XS,
		font = Theme.Bold,
		color = Theme.Porcelain,
		box = UDim2.new(1, 0, 1, -3),
		align = CENTER,
	})
	riskChip.Visible = false
	local set = Theme.bar(tally, UDim2.fromOffset(204, 17), UDim2.fromOffset(104, 53), Theme.Sea)
	setIsle = set
	isleLabel = Theme.text(tally, {
		size = Theme.XS,
		color = Theme.Soft,
		box = UDim2.fromOffset(212, 18),
		pos = UDim2.fromOffset(104, 70),
		name = "NextIsle",
	})
	isleLabel.TextTruncate = Enum.TextTruncate.AtEnd
end

local function buildBanner()
	banner = Theme.frame(gui, UDim2.fromOffset(560, 104), UDim2.new(0.5, 0, 0, 10), Vector2.new(0.5, 0))
	Screen.autoScale(banner, 0.66)
	goalPlate = Theme.plate(banner, "shard", UDim2.fromOffset(420, 56), UDim2.fromScale(0.5, 0), Vector2.new(0.5, 0))
	goalPlate.Name = "Goal"
	goalIcon = Icons.make(goalPlate, "star", 22, Theme.GoldInk)
	goalIcon.AnchorPoint = Vector2.new(0, 0.5)
	goalIcon.Position = UDim2.new(0, 22, 0.5, -2)
	goalLabel = Theme.text(goalPlate, {
		size = Theme.S,
		font = Theme.Bold,
		box = UDim2.new(1, -70, 1, -4),
		pos = UDim2.fromOffset(52, 0),
	})
	goalLabel.TextTruncate = Enum.TextTruncate.AtEnd

	fight = Theme.frame(banner, UDim2.fromScale(1, 1))
	fight.Visible = false
	local plate = Theme.plate(fight, "shard", UDim2.new(1, 0, 0, 98))
	fightName = Theme.text(plate, {
		size = Theme.L,
		font = Theme.Display,
		box = UDim2.new(1, -140, 0, 34),
		pos = UDim2.fromOffset(28, 10),
	})
	fightClock = Theme.text(plate, {
		size = Theme.M,
		font = Theme.Bold,
		color = Theme.Cobalt,
		box = UDim2.fromOffset(90, 34),
		pos = UDim2.new(1, -26, 0, 10),
		anchor = Vector2.new(1, 0),
		align = RIGHT,
	})
	local set, bossFill = Theme.bar(plate, UDim2.new(1, -52, 0, 20), UDim2.fromOffset(26, 44), Theme.Pink)
	bossFill.Name = "BossFill"
	setBoss = set
	pipRow = Theme.frame(plate, UDim2.fromOffset(260, 22), UDim2.fromOffset(26, 65))
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 2)
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = pipRow
	fightNote = Theme.text(plate, {
		size = Theme.XS,
		font = Theme.Bold,
		color = Theme.Soft,
		box = UDim2.fromOffset(260, 20),
		pos = UDim2.new(1, -26, 0, 66),
		anchor = Vector2.new(1, 0),
		align = RIGHT,
	})

	duel = Theme.frame(banner, UDim2.fromOffset(330, 92), UDim2.fromScale(0.5, 0), Vector2.new(0.5, 0))
	duel.Visible = false
	local a = Theme.plate(duel, "cobalt", UDim2.fromOffset(104, 74), UDim2.fromOffset(0, 4))
	local b = Theme.plate(duel, "pink", UDim2.fromOffset(104, 74), UDim2.new(1, 0, 0, 4), Vector2.new(1, 0))
	local function score(p: Instance): TextLabel
		return Theme.text(p, {
			text = "0",
			size = 44,
			font = Theme.Bold,
			color = Theme.Porcelain,
			box = UDim2.new(1, 0, 1, -8),
			align = CENTER,
		})
	end
	duelLeft, duelRight = score(a), score(b)
	local c = Theme.plate(duel, "shard", UDim2.fromOffset(136, 82), UDim2.fromScale(0.5, 0), Vector2.new(0.5, 0))
	duelClock = Theme.text(c, {
		size = Theme.L,
		font = Theme.Bold,
		box = UDim2.new(1, 0, 0, 34),
		pos = UDim2.fromOffset(0, 12),
		align = CENTER,
	})
	Theme.text(c, {
		name = "ToWin",
		text = "First to 5",
		size = Theme.XS,
		color = Theme.Soft,
		box = UDim2.new(1, 0, 0, 20),
		pos = UDim2.fromOffset(0, 45),
		align = CENTER,
	})
	leaveButton = Theme.button(banner, {
		label = "Leave",
		style = "card",
		icon = "x-small",
		size = UDim2.fromOffset(112, 48),
		pos = UDim2.new(1, 8, 0, 0),
		text = Theme.XS,
	}, function()
		HUD.onLeaveMatch()
	end)
	leaveButton.Visible = false
end

local function buildMedallion()
	local corner = Theme.frame(gui, UDim2.fromOffset(330, 110), UDim2.new(1, -12, 0, 8), Vector2.new(1, 0))
	Screen.autoScale(corner, 0.72)
	corner.Name = "Corner"
	medallion = Instance.new("ImageButton")
	medallion.Name = "Atelier"
	medallion.AutoButtonColor = false
	medallion.BackgroundTransparency = 1
	medallion.Size = UDim2.fromOffset(98, 98)
	medallion.Position = UDim2.fromScale(1, 0)
	medallion.AnchorPoint = Vector2.new(1, 0)
	medallion.Parent = corner
	Theme.image(medallion, "disc", UDim2.fromScale(1, 1))
	local i = Icons.make(medallion, "book-open", 38, Theme.Cobalt)
	i.AnchorPoint = mid
	i.Position = UDim2.new(0.5, 0, 0.5, -2)
	Motion.button(medallion, {
		hover = 1.06,
		onDown = function()
			Sfx.play("press")
		end,
		onHover = function()
			Sfx.play("brush")
		end,
	})
	medallion.Activated:Connect(function()
		HUD.onOpen()
	end)
	local key = Theme.keycap(medallion, "Tab", UDim2.new(0.5, 0, 1, 4), Vector2.new(0.5, 0.5))
	key.Name = "MenuKey"
	key.ZIndex = 4
	badge = Theme.frame(medallion, UDim2.fromOffset(24, 24), UDim2.fromScale(0.86, 0.14), mid)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = Theme.Pink
	badge.Visible = false
	badge.ZIndex = 5
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(1, 0)
	r.Parent = badge
	local st = Instance.new("UIStroke")
	st.Color = Theme.Porcelain
	st.Thickness = 3
	st.Parent = badge
	weatherChip = Theme.plate(corner, "shard", UDim2.fromOffset(196, 60), UDim2.new(1, -106, 0, 16), Vector2.new(1, 0))
	weatherGlyph = Theme.glyph(weatherChip, "Water", 30, UDim2.new(0, 34, 0.5, -2), nil, mid)
	weatherLabel = Theme.text(weatherChip, {
		size = Theme.XS,
		font = Theme.Bold,
		box = UDim2.new(1, -66, 1, -6),
		pos = UDim2.fromOffset(56, 1),
		wrap = true,
	})
end

local function buildDock()
	dock = Theme.frame(gui, UDim2.fromOffset(620, 190), UDim2.new(0.5, 0, 1, -10), Vector2.new(0.5, 1))
	dock.Name = "Dock"
	Screen.autoScale(dock, 0.6)

	pairPlate = Theme.plate(dock, "shard", UDim2.fromOffset(330, 84), UDim2.new(0.5, 0, 0, 40), Vector2.new(0.5, 0))
	pairPlate.Name = "Mix"
	pairGlyph = Theme.glyph(pairPlate, "Steam", 50, UDim2.new(0, 48, 0.5, -3), nil, mid)
	pairName = Theme.text(pairPlate, {
		size = Theme.L,
		font = Theme.Display,
		box = UDim2.new(1, -96, 0, 34),
		pos = UDim2.fromOffset(84, 10),
		name = "MixName",
	})
	pairNote = Theme.text(pairPlate, {
		size = Theme.XS,
		color = Theme.Soft,
		box = UDim2.new(1, -96, 0, 20),
		pos = UDim2.fromOffset(84, 43),
	})

	healthPlate = Theme.plate(dock, "shard", UDim2.fromOffset(330, 56), UDim2.new(0.5, 0, 0, 126), Vector2.new(0.5, 0))
	healthPlate.Name = "Health"
	local set =
		Theme.bar(healthPlate, UDim2.new(1, -92, 0, 24), UDim2.new(0, 70, 0.5, -2), Theme.Sea, Vector2.new(0, 0.5))
	setHealth = set
	healthLabel = Theme.text(healthPlate, {
		text = "100",
		size = Theme.M,
		font = Theme.Bold,
		box = UDim2.fromOffset(46, 28),
		pos = UDim2.new(0, 20, 0.5, -2),
		anchor = Vector2.new(0, 0.5),
		align = CENTER,
	})
	-- Gold repairs creep in from the right as the tile takes damage.
	cracks = Theme.frame(healthPlate, UDim2.new(0, 0, 1, -18), UDim2.new(1, -8, 0, 6), Vector2.new(1, 0))
	cracks.ClipsDescendants = true
	local crackImage =
		Theme.image(cracks, "cracks", UDim2.fromOffset(384, 40), UDim2.fromScale(1, 0.5), nil, Vector2.new(1, 0.5))
	crackImage.ZIndex = 5
	cracks.ZIndex = 5

	for slot = 1, 3 do
		local b = Instance.new("ImageButton")
		b.Name = `Vial{slot}`
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.Size = UDim2.fromOffset(112, 157)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = if slot == 1
			then UDim2.new(0.5, -224, 0, 22)
			elseif slot == 2 then UDim2.new(0.5, 224, 0, 22)
			else UDim2.new(0.5, 326, 0, 22)
		b.Parent = dock
		local v = makeVial(b, slot, 112)
		local key =
			Theme.keycap(b, if slot == 1 then "LMB" elseif slot == 2 then "RMB" else "R", UDim2.new(0.5, 0, 0, 30), mid)
		key.ZIndex = 6
		key.Name = "Cap"
		Motion.button(b, { down = 0.95, hover = 1.03 })
		b.Activated:Connect(function()
			Controls.castSlot(slot, false)
		end)
		table.insert(vials, v)
	end

	dashDisc = Instance.new("ImageButton")
	dashDisc.Name = "Dash"
	dashDisc.AutoButtonColor = false
	dashDisc.BackgroundTransparency = 1
	dashDisc.Size = UDim2.fromOffset(72, 72)
	dashDisc.AnchorPoint = mid
	dashDisc.Position = UDim2.new(0.5, 326, 0, 122)
	dashDisc.Parent = dock
	Theme.image(dashDisc, "disc", UDim2.fromScale(1, 1))
	dashIcon = Icons.make(dashDisc, "person-running", 30, Theme.Cobalt)
	dashIcon.AnchorPoint = mid
	dashIcon.Position = UDim2.new(0.5, 0, 0.5, -1)
	local cap = Theme.keycap(dashDisc, "Shift", UDim2.new(0.5, 0, 1, 6), mid)
	cap.ZIndex = 4
	Motion.button(dashDisc, { hover = 1.05 })
	dashDisc.Activated:Connect(function()
		Controls.dash()
	end)

	-- Thumb layout for phones: the vials themselves are the buttons.
	touchDock = Theme.frame(gui, UDim2.fromOffset(300, 250), UDim2.new(1, -10, 1, -8), Vector2.new(1, 1))
	touchDock.Name = "TouchDock"
	touchDock.Visible = false
	local spots = { { 58, 150, 104 }, { 178, 60, 100 }, { 60, 34, 84 } }
	for slot = 1, 3 do
		local s = spots[slot]
		local b = Instance.new("ImageButton")
		b.Name = `Cast{slot}`
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.Size = UDim2.fromOffset(s[3], s[3] * 1.05)
		b.AnchorPoint = mid
		b.Position = UDim2.new(1, -s[1], 0, s[2])
		b.Parent = touchDock
		Theme.image(b, "disc", UDim2.fromScale(1, 1))
		local v = makeVial(b, slot, math.floor(s[3] * 0.72))
		v.level.Position += UDim2.fromOffset(0, -2)
		Motion.button(b, { down = 0.9 })
		b.InputBegan:Connect(function(io: InputObject)
			if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
				Controls.castSlot(slot, false)
			end
		end)
		table.insert(touchVials, v)
	end
	touchDash = Instance.new("ImageButton")
	touchDash.Name = "TouchDash"
	touchDash.AutoButtonColor = false
	touchDash.BackgroundTransparency = 1
	touchDash.Size = UDim2.fromOffset(72, 72)
	touchDash.AnchorPoint = mid
	touchDash.Position = UDim2.new(1, -170, 0, 176)
	touchDash.Parent = touchDock
	Theme.image(touchDash, "disc", UDim2.fromScale(1, 1))
	local ti = Icons.make(touchDash, "person-running", 30, Theme.Cobalt)
	ti.AnchorPoint = mid
	ti.Position = UDim2.new(0.5, 0, 0.5, -1)
	Motion.button(touchDash, { down = 0.9 })
	touchDash.Activated:Connect(function()
		Controls.dash()
	end)
end

local function touchMode(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

local function layout()
	local tb = Screen.topbar()
	local compact = Screen.compact()
	tally.Position = UDim2.fromOffset(if compact then 8 else 14, tb.y + tb.h + (if compact then 2 else 10))
	local touch = touchMode()
	touchDock.Visible = touch
	dashDisc.Visible = not touch
	for i, v in vials do
		v.root.Visible = not touch and (i < 3 or (tonumber(state.slots) or 2) >= 3)
	end
	pairPlate.Position = if touch then UDim2.new(0.5, 0, 0, 44) else UDim2.new(0.5, 0, 0, 40)
	touchVials[3].root.Visible = (tonumber(state.slots) or 2) >= 3
	dashDisc.Position = UDim2.new(0.5, if (tonumber(state.slots) or 2) >= 3 then 420 else 326, 0, 122)
	for _, d in gui:GetDescendants() do
		if d:IsA("ImageLabel") and (d.Name == "Key" or d.Name == "Cap" or d.Name == "MenuKey") then
			d.Visible = not touch
		end
	end
	weatherChip.Visible = not compact
end

-- Messages ---------------------------------------------------------------------------------------------

type Note = { text: string, color: Color3, icon: string }
local toastQueue: { Note } = {}
local toastBusy = false
local function pumpToast()
	if toastBusy then
		return
	end
	local n = table.remove(toastQueue, 1)
	if not n then
		return
	end
	toastBusy = true
	local k = if Screen.compact() then 0.66 else Screen.scale()
	local p = Theme.plate(
		toastGui,
		"shard",
		UDim2.fromOffset(420, 58),
		UDim2.new(0.5, 0, 1, if Screen.compact() then -122 else -210 * k),
		Vector2.new(0.5, 1)
	)
	local s = Motion.scaleOf(p)
	s.Scale = k * 0.7
	local i = Icons.make(p, n.icon, 24, n.color)
	i.AnchorPoint = Vector2.new(0, 0.5)
	i.Position = UDim2.new(0, 24, 0.5, -2)
	local l = Theme.text(p, {
		text = n.text,
		size = Theme.S,
		font = Theme.Bold,
		box = UDim2.new(1, -80, 1, -4),
		pos = UDim2.fromOffset(58, 0),
	})
	local w = math.clamp(l.TextBounds.X + 92, 220, 620)
	if l.TextBounds.X > 528 then
		l.TextWrapped = true
		l.TextSize = Theme.XS
		w = 560
		p.Size = UDim2.fromOffset(w, 70)
	else
		p.Size = UDim2.fromOffset(w, 58)
	end
	Motion.spring(s, { Scale = k }, 6, 0.6)
	task.delay(if #toastQueue > 0 then 1.1 else 2.2, function()
		Motion.tween(s, 0.14, { Scale = k * 0.6 })
		task.wait(0.13)
		p:Destroy()
		toastBusy = false
		pumpToast()
	end)
end
local function toast(text: string, color: Color3, icon: string)
	if #toastQueue > 2 then
		table.remove(toastQueue, 1)
	end
	table.insert(toastQueue, { text = text, color = color, icon = icon })
	pumpToast()
end

-- One ceremony at a time: isles, attunements, mutations, awakening.
local ceremonies: { { any } } = {}
local ceremonyBusy = false
local function pumpCeremony()
	if ceremonyBusy then
		return
	end
	local c = table.remove(ceremonies, 1)
	if not c then
		return
	end
	ceremonyBusy = true
	local title, text, color = c[1] :: string, c[2] :: string, c[3] :: Color3
	local k = if Screen.compact() then 0.6 else Screen.scale()
	local holder = Theme.frame(toastGui, UDim2.fromOffset(640, 190), UDim2.fromScale(0.5, 0.27), mid)
	local s = Motion.scaleOf(holder)
	s.Scale = k * 0.5
	local rays = Theme.image(holder, "ray", UDim2.fromOffset(560, 560), UDim2.fromScale(0.5, 0.45), color, mid)
	rays.ImageTransparency = 0.25
	local plate = Theme.plate(holder, "panel", UDim2.fromOffset(640, 170), UDim2.fromScale(0.5, 0.5), mid, 0.72)
	Theme.text(plate, {
		text = title,
		size = Theme.XL,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = UDim2.new(1, -100, 0, 54),
		pos = UDim2.new(0.5, 0, 0, 34),
		anchor = Vector2.new(0.5, 0),
		align = CENTER,
	}).TextScaled =
		false
	Theme.text(plate, {
		text = text,
		size = Theme.S,
		color = Theme.Ink,
		box = UDim2.new(1, -120, 0, 46),
		pos = UDim2.new(0.5, 0, 0, 90),
		anchor = Vector2.new(0.5, 0),
		align = CENTER,
		wrap = true,
		valign = Enum.TextYAlignment.Top,
	})
	Motion.spring(s, { Scale = k }, 5, 0.55)
	Motion.tween(rays, 3.4, { Rotation = 60 }, Enum.EasingStyle.Linear)
	Sfx.play("unlock")
	task.delay(2.9, function()
		Motion.tween(s, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.2)
		holder:Destroy()
		ceremonyBusy = false
		pumpCeremony()
	end)
end
function HUD.ceremony(title: string, text: string, color: Color3)
	table.insert(ceremonies, { title, text, color })
	pumpCeremony()
end

-- Shards leap from a point on screen and land in the tally.
function HUD.fly(from: Vector2, count: number)
	local target = shardIcon.AbsolutePosition + shardIcon.AbsoluteSize / 2
	for i = 1, math.clamp(count, 1, 7) do
		task.delay(i * 0.045, function()
			local p =
				Theme.image(toastGui, "shardIcon", UDim2.fromOffset(34, 34), UDim2.fromOffset(from.X, from.Y), nil, mid)
			p.Rotation = math.random(-60, 60)
			local burst = from + Vector2.new(math.random(-80, 80), math.random(-90, 10))
			Motion.tween(p, 0.22, { Position = UDim2.fromOffset(burst.X, burst.Y) })
			task.wait(0.2)
			Motion.tween(
				p,
				0.42,
				{ Position = UDim2.fromOffset(target.X, target.Y), Rotation = 0, Size = UDim2.fromOffset(26, 26) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.wait(0.42)
			p:Destroy()
			Motion.pop(shardIcon, 0.25)
			Sfx.play("coin", { pitch = 1 + i * 0.05 })
		end)
	end
end

local chainGui: Frame? = nil
local chainUntil = 0
-- The big callout for reactions the player causes; repeated hits inside the window count up.
local chainCount = 0
function HUD.reaction(name: string, color: Color3, chain: number?)
	local now = os.clock()
	chainCount = if now < chainUntil then chainCount + 1 else 1
	chainUntil = now + 1.6
	local n = math.max(chainCount, chain or 1)
	local old = chainGui
	if old then
		old:Destroy()
	end
	local k = if Screen.compact() then 0.6 else Screen.scale()
	local f = Theme.frame(toastGui, UDim2.fromOffset(700, 120), UDim2.fromScale(0.5, 0.24), mid)
	chainGui = f
	local s = Motion.scaleOf(f)
	s.Scale = k * (1.35 + math.min(n, 8) * 0.05)
	local size = 54 + math.min(n, 6) * 5
	local title = Theme.text(f, {
		text = name,
		size = size,
		font = Theme.Display,
		color = Theme.Porcelain,
		box = UDim2.new(1, 0, 0, 74),
		align = CENTER,
	})
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = color:Lerp(Theme.Ink, 0.35)
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = title
	if n > 1 then
		local c = Theme.text(f, {
			text = `Chain x{n}`,
			size = Theme.L,
			font = Theme.Bold,
			color = Theme.Porcelain,
			box = UDim2.new(1, 0, 0, 36),
			pos = UDim2.fromOffset(0, 74),
			align = CENTER,
		})
		local cs = Instance.new("UIStroke")
		cs.Thickness = 4
		cs.Color = Theme.Ink
		cs.LineJoinMode = Enum.LineJoinMode.Round
		cs.Parent = c
	end
	f.Rotation = math.random(-3, 3)
	Motion.spring(s, { Scale = k }, 7, 0.5)
	Motion.spring(f, { Rotation = 0 }, 5, 0.4)
	task.delay(1.25, function()
		if chainGui == f then
			chainGui = nil
		end
		if f.Parent then
			Motion.tween(s, 0.16, { Scale = k * 0.7 })
			Motion.tween(title, 0.16, { TextTransparency = 1 })
			Motion.tween(st, 0.16, { Transparency = 1 })
			task.wait(0.17)
			f:Destroy()
		end
	end)
end

local announceTile: ImageLabel? = nil
local function announce(text: string, color: Color3)
	local old = announceTile
	if old then
		old:Destroy()
	end
	local k = if Screen.compact() then 0.6 else Screen.scale()
	local y = if Screen.compact() then 76 else 122
	local p =
		Theme.plate(toastGui, "shard", UDim2.fromOffset(500, 54), UDim2.new(0.5, 0, 0, y - 40), Vector2.new(0.5, 0))
	announceTile = p
	p.ImageColor3 = Theme.Porcelain:Lerp(color, 0.16)
	Motion.scaleOf(p).Scale = k
	local i = Icons.make(p, "bell", 22, Theme.GoldInk)
	i.AnchorPoint = Vector2.new(0, 0.5)
	i.Position = UDim2.new(0, 22, 0.5, -2)
	local l = Theme.text(p, {
		text = text,
		size = Theme.XS,
		font = Theme.Bold,
		box = UDim2.new(1, -74, 1, -4),
		pos = UDim2.fromOffset(54, 0),
	})
	p.Size = UDim2.fromOffset(math.clamp(l.TextBounds.X + 84, 240, 700), 54)
	Motion.spring(p, { Position = UDim2.new(0.5, 0, 0, y * (if Screen.compact() then 1 else k)) }, 4, 0.75)
	task.delay(3.4, function()
		if p.Parent then
			Motion.tween(p, 0.2, { Position = UDim2.new(0.5, 0, 0, -80) })
			task.wait(0.22)
			p:Destroy()
			if announceTile == p then
				announceTile = nil
			end
		end
	end)
end

local hintUntil = 0
local function setGoal(text: string, icon: string)
	if goalLabel.Text == text then
		return
	end
	goalLabel.Text = text
	Icons.set(goalIcon, icon)
	goalPlate.Size = UDim2.fromOffset(math.clamp(goalLabel.TextBounds.X + 86, 220, 560), 56)
	Motion.pop(goalPlate, 0.08)
end
-- Coach line: takes the goal plate over for a while.
function HUD.hint(text: string, seconds: number?)
	hintUntil = os.clock() + (seconds or 8)
	setGoal(text, "cursor-stars")
end

function HUD.notify(p: { [string]: any })
	local text = tostring(p.text or "")
	local kind = tostring(p.kind or "toast")
	local c = p.color
	local color: Color3 = Theme.Gold
	if type(c) == "table" then
		color = Color3.fromRGB((c :: any)[1], (c :: any)[2], (c :: any)[3])
	end
	if kind == "unlock" then
		if p.title then
			HUD.ceremony(tostring(p.title), text, color)
		else
			toast(text, Theme.GoldInk, "star")
			Sfx.play("reward")
		end
	elseif kind == "discover" then
		toast(`{text} painted into your codex`, Theme.Cobalt, "book-open")
		Sfx.play("discover")
		local v = Screen.viewport()
		HUD.fly(Vector2.new(v.X / 2, v.Y * 0.72), 3)
	elseif kind == "announce" then
		announce(text, color)
	elseif kind == "warn" then
		toast(text, Theme.Bad, "circle-i")
		Sfx.play("dull")
	elseif kind == "hint" then
		HUD.hint(text, 14)
	elseif kind == "reward" then
		if string.find(text, "Knockout", 1, true) then
			Sfx.play("reward")
		end
		toast(text, Theme.Good, "check-large")
	elseif kind == "match" then
		HUD.hint(text, 7)
	else
		toast(text, Theme.Cobalt, "bell")
	end
end

-- State ------------------------------------------------------------------------------------------------

local KIND_NOTE = {
	Blast = "Bursts outward",
	Tornado = "Spins up a tornado",
	Field = "Leaves the ground charged",
	Freeze = "Locks them in ice",
	Stun = "Stuns",
	Slow = "Slows",
	Pull = "Drags everyone in",
	Shred = "Tears armour",
	Spread = "Spreads to the crowd",
	Launch = "Throws them skyward",
	Burn = "Keeps burning",
	Wall = "Raises a wall",
	Steam = "Blinds and scalds",
} :: { [string]: string }
HUD.KindNote = KIND_NOTE

local function setVial(v: Vial, element: string?)
	local e = element or ""
	if v.element == e then
		return
	end
	v.element = e
	v.root.Visible = e ~= ""
	if e ~= "" then
		v.fill.ImageColor3 = Art.element(e)
		v.glow.ImageColor3 = Art.element(e)
		Theme.setGlyph(v.glyph, e)
		v.glyph.ImageColor3 = if e == "Stone" then Theme.Porcelain else Theme.Ink
		Motion.pop(v.root, 0.15)
	end
end

local function setPair(a: string?, b: string?)
	local key = (a or "") .. (b or "")
	if key == pairKey then
		return
	end
	pairKey = key
	local r = REACTION[key]
	pairPlate.Visible = r ~= nil
	if r then
		pairName.Text = r.name
		pairNote.Text = KIND_NOTE[r.kind] or ""
		Theme.setGlyph(pairGlyph, r.kind)
		pairGlyph.ImageColor3 = Theme.elementInk(r.incoming):Lerp(Theme.elementInk(r.on), 0.4)
		Motion.pop(pairPlate, 0.1)
	end
end

local function canSpend(s: { [string]: any }): boolean
	if type(s.weekly) == "table" and not s.weekly.claimed and (tonumber(s.kills) or 0) > 0 then
		return true
	end
	for _, readyAt in (s.forge or {}) :: { number } do
		if readyAt <= (tonumber(s.serverNow) or 0) then
			return true
		end
	end
	for e, g in (s.gauntlets or {}) :: { [string]: any } do
		local def = Config.Gauntlets[e]
		local att = s.attune and s.attune[e]
		if g.owned and att and (g.xp or 0) >= att.xpNeed and s.shards >= att.cost then
			return true
		elseif not g.owned and def and s.island >= def.island and s.shards >= def.cost then
			return true
		end
	end
	return false
end

local lastWeather = -1
function HUD.setState(s: { [string]: any })
	state = s
	local shards = tonumber(s.shards) or 0
	if firstState then
		shownShards = shards
		shardLabel.Text = Theme.commas(shards)
	elseif shards ~= shownShards then
		if shards - shownShards >= 10 then
			local v = Screen.viewport()
			HUD.fly(Vector2.new(v.X / 2, v.Y * 0.5), math.ceil((shards - shownShards) / 12))
		end
		Motion.count(shardLabel, shownShards, shards, 0.7, Theme.commas)
		shownShards = shards
	end
	local risk = tonumber(s.unbanked) or 0
	local was = riskChip.Visible
	riskChip.Visible = risk > 0
	riskLabel.Text = `+{risk}`
	if risk > 0 and not was then
		Motion.pop(riskChip, 0.3)
	end
	isleNumber.Text = tostring(s.island or 1)
	isleLabel.Text = `{math.floor((tonumber(s.progress) or 0) * 100)}% to {s.nextIslandName or "the next isle"}`
	setIsle(tonumber(s.progress) or 0, firstState)
	local list = (s.loadout or Config.StarterGauntlets) :: { string }
	for i = 1, 3 do
		setVial(vials[i], list[i])
		setVial(touchVials[i], list[i])
	end
	setPair(list[1], list[2])
	if os.clock() > hintUntil and s.nextGoal then
		setGoal(tostring(s.nextGoal), "star")
	end
	badge.Visible = canSpend(s)
	if type(s.weatherNext) == "table" then
		lastWeather = os.clock() + (tonumber(s.weatherNext.inSeconds) or 0)
		weatherChip:SetAttribute("Boss", s.weatherNext.name)
		for _, w in Config.WeatherBosses do
			if w.name == s.weatherNext.name then
				Theme.setGlyph(weatherGlyph, w.aura)
				weatherGlyph.ImageColor3 = Theme.elementInk(w.aura)
			end
		end
	end
	firstState = false
	layout()
end

local bossWas = 1
function HUD.setMatch(m: { [string]: any })
	local kind = tostring(m.kind or "none")
	local before = match.kind
	match = m
	local isFight = kind == "raid" or kind == "weather"
	fight.Visible = isFight
	duel.Visible = kind == "ranked"
	goalPlate.Visible = kind == "none" or kind == "queue"
	leaveButton.Visible = kind == "raid" or kind == "ranked" or kind == "queue"
	leaveButton.Position = if kind == "queue" then UDim2.new(1, -40, 0, 0) else UDim2.new(1, 8, 0, 0)
	if before ~= kind then
		Motion.scaleOf(banner).Scale = 0.7
		Motion.spring(Motion.scaleOf(banner), { Scale = 1 }, 5, 0.6)
	end
	if isFight then
		fightName.Text = tostring(m.name or "")
		fightClock.Text = Theme.clock(tonumber(m.endsIn) or 0)
		local k = (tonumber(m.hp) or 0) / math.max(1, tonumber(m.maxHp) or 1)
		setBoss(k)
		if k < bossWas - 0.01 then
			Motion.pop(fight, 0.03)
		end
		bossWas = k
		local total = math.clamp(tonumber(m.maxArmor) or 0, 0, 16)
		while #pips < total do
			local p = Theme.image(pipRow, "shardIcon", UDim2.fromOffset(20, 20))
			table.insert(pips, p)
		end
		for i, p in pips do
			p.Visible = i <= total
			local on = i <= (tonumber(m.armor) or 0)
			p.ImageTransparency = if on then 0 else 0.75
		end
		if m.result then
			fightNote.Text = tostring(m.result)
			fightNote.TextColor3 = Theme.GoldInk
		elseif m.exposed then
			fightNote.Text = "Cracked open, strike now"
			fightNote.TextColor3 = Theme.Bad
		else
			fightNote.Text = if m.aura then `Reactions break its armour` else "Coat it, then react"
			fightNote.TextColor3 = Theme.Soft
		end
	elseif kind == "ranked" then
		local score = (m.score or {}) :: any
		local mine = tonumber(m.myTeam) or 1
		local a, b = tostring(score[mine] or 0), tostring(score[3 - mine] or 0)
		if duelLeft.Text ~= a then
			duelLeft.Text = a
			Motion.pop(duelLeft, 0.4)
		end
		if duelRight.Text ~= b then
			duelRight.Text = b
			Motion.pop(duelRight, 0.4)
		end
		duelClock.Text = if m.result then "Over" else Theme.clock(tonumber(m.endsIn) or 0)
	elseif kind == "queue" then
		hintUntil = os.clock() + 1.5
		setGoal(`Gathering mages, {math.ceil(tonumber(m.formingIn) or 0)}`, "two-people")
	end
end

local hurtAt = 0
local lastHp = 100
local koShown = false
local function health()
	local hp = tonumber(LocalPlayer:GetAttribute("HP")) or 100
	local maxHp = math.max(1, tonumber(LocalPlayer:GetAttribute("MaxHP")) or 100)
	local k = math.clamp(hp / maxHp, 0, 1)
	healthLabel.Text = tostring(math.ceil(hp))
	setHealth(k, k > lastHp)
	Motion.spring(cracks, { Size = UDim2.new((1 - k) * 0.86, 0, 1, -18) }, 5, 0.9)
	if k < lastHp - 0.005 then
		hurtAt = os.clock()
		Motion.pop(healthPlate, 0.1)
		healthPlate.Rotation = math.random(-3, 3)
		Motion.spring(healthPlate, { Rotation = 0 }, 6, 0.35)
	end
	lastHp = k
end

local function showKo()
	if koShown then
		return
	end
	koShown = true
	local k = if Screen.compact() then 0.6 else Screen.scale()
	local f = Theme.frame(toastGui, UDim2.fromOffset(560, 150), UDim2.fromScale(0.5, 0.4), mid)
	local s = Motion.scaleOf(f)
	s.Scale = k * 1.5
	local p = Theme.plate(f, "panel", UDim2.fromScale(1, 1), nil, nil, 0.7)
	Theme.text(p, {
		text = "Shattered",
		size = Theme.XL,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = UDim2.new(1, 0, 0, 54),
		pos = UDim2.fromOffset(0, 26),
		align = CENTER,
	})
	local l = Theme.text(p, {
		size = Theme.S,
		box = UDim2.new(1, 0, 0, 26),
		pos = UDim2.fromOffset(0, 82),
		align = CENTER,
	})
	Theme.image(p, "cracks", UDim2.fromOffset(384, 40), UDim2.new(1, -10, 0, 12), nil, Vector2.new(1, 0))
	Motion.spring(s, { Scale = k }, 7, 0.55)
	local ends = os.clock() + Config.Combat.RespawnSeconds
	while LocalPlayer:GetAttribute("KO") == true and os.clock() < ends + 4 do
		l.Text = `Mending with gold, {math.max(1, math.ceil(ends - os.clock()))}`
		task.wait(0.1)
	end
	Motion.tween(s, 0.15, { Scale = k * 0.6 })
	task.wait(0.15)
	f:Destroy()
	koShown = false
end

local function frame(dt: number)
	for _, group in { vials, touchVials } do
		for _, v in group do
			if v.element ~= "" then
				local cd = Controls.slotCooldownFraction(v.slot)
				local w = v.level.Size.X.Offset
				local h = w * 1.4
				local wave = math.sin(os.clock() * 5 + v.slot) * (if cd > 0 then 2.5 else 0.8)
				-- The belly of the flask spans 30 to 94 percent of its height.
				local top = (0.26 + (1 - cd) * 0.68) * h
				v.level.Size = UDim2.fromOffset(w, top + wave)
				if v.was > 0 and cd <= 0 then
					Motion.pop(v.root, 0.06)
				elseif v.was <= 0 and cd > 0 then
					v.glow.ImageTransparency = 0.1
					Motion.impulse(Motion.scaleOf(v.root), "Scale", -1.6, 7, 0.45)
				end
				v.glow.ImageTransparency = math.min(1, v.glow.ImageTransparency + dt * 2.4)
				v.was = cd
			end
		end
	end
	local dcd = Controls.dashCooldownFraction()
	dashIcon.TextTransparency = dcd * 0.75
	dashDisc.Rotation = dcd * -40
	local hurt = math.clamp(1 - (os.clock() - hurtAt) / 0.7, 0, 1)
	local low = if lastHp < 0.3 and lastHp > 0 then 0.35 + math.sin(os.clock() * 5) * 0.12 else 0
	vignette.ImageTransparency = 1 - math.max(hurt * 0.75, low)
	if lastWeather > 0 then
		local left = lastWeather - os.clock()
		weatherLabel.Text = if left > 0
			then `{weatherChip:GetAttribute("Boss")}\n{Theme.clock(left)}`
			else tostring(weatherChip:GetAttribute("Boss"))
	end
	if os.clock() > hintUntil and match.kind ~= "queue" and state.nextGoal then
		setGoal(tostring(state.nextGoal), "star")
	end
end

function HUD.setVisible(on: boolean)
	gui.Enabled = on
end

-- Slides the clusters in from their edges once the title clears.
function HUD.arrive()
	gui.Enabled = true
	local moves = {
		{ tally, UDim2.fromOffset(-380, 0) },
		{ banner, UDim2.fromOffset(0, -160) },
		{ gui:FindFirstChild("Corner"), UDim2.fromOffset(380, 0) },
		{ dock, UDim2.fromOffset(0, 240) },
	} :: { { any } }
	for i, m in moves do
		local o = m[1] :: GuiObject
		local home = o.Position
		o.Position = home + m[2]
		task.delay(i * 0.07, function()
			Motion.spring(o, { Position = home }, 3, 0.75)
		end)
	end
end

function HUD.init()
	gui = Screen.layer("Hud", 10)
	toastGui = Screen.layer("Messages", 40)
	vignette = Instance.new("ImageLabel")
	vignette.Name = "Hurt"
	vignette.BackgroundTransparency = 1
	vignette.Size = UDim2.fromScale(1, 1)
	vignette.ImageTransparency = 1
	vignette.ImageColor3 = Color3.fromRGB(224, 150, 40)
	vignette.Parent = Screen.layer("HurtEdge", 5, true)
	task.spawn(function()
		local c = Paint.image(128, 72, function(x, y)
			local dx, dy = math.abs(x - 64) / 64, math.abs(y - 36) / 36
			local e = math.max(dx, dy) ^ 5 * 0.7 + (dx * dy) ^ 2 * 0.6
			return 1, 1, 1, e
		end)
		if c then
			vignette.ImageContent = c
		end
	end)
	buildTally()
	buildBanner()
	buildMedallion()
	buildDock()
	Screen.onLayout(layout)
	UserInputService.LastInputTypeChanged:Connect(function()
		layout()
	end)
	for _, a in { "HP", "MaxHP" } do
		LocalPlayer:GetAttributeChangedSignal(a):Connect(health)
	end
	LocalPlayer:GetAttributeChangedSignal("KO"):Connect(function()
		if LocalPlayer:GetAttribute("KO") == true then
			task.spawn(showKo)
		end
	end)
	health()
	RunService.RenderStepped:Connect(frame)
	gui.Enabled = false
end

return HUD
