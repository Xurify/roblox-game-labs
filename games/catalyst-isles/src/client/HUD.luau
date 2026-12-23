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
local Flask = require(script.Parent.Flask)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Icons = require(script.Parent.Kit.Icons)
local Art = require(script.Parent.Art)
local Controls = require(script.Parent.Controls)
local Paint = require(script.Parent.Kit.Paint)

local LocalPlayer = Players.LocalPlayer
local HUD = {}

-- Where the open menu leaves room for a note, or nil while it is closed.
HUD.menuHeader = (function()
	return nil
end) :: () -> Vector2?
HUD.onOpen = function(_tab: string?, _sub: string?) end
HUD.onLeaveMatch = function() end

local CENTER = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local mid = Vector2.new(0.5, 0.5)

local gui: ScreenGui
local toastGui: ScreenGui
local state: { [string]: any } = {}
local match: { [string]: any } = { kind = "none" }

local vials: { Flask.Flask } = {}
local touchVials: { Flask.Flask } = {}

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
local goalSteps: Frame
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
local islePercent: TextLabel
local dish: ImageLabel
local dishTint: Frame
local dishGlow: ImageLabel
local dishRay: ImageLabel
type Tube = { root: Frame, flow: Frame, shine: UIGradient }
local tubes: { Tube } = {}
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

-- A little stoppered flask of one element, for recipes and coach lines.
local function miniFlask(parent: Instance, element: string, h: number, pos: UDim2): Frame
	local f = Theme.frame(parent, UDim2.fromOffset(math.floor(h / 1.4), h), pos, Vector2.new(0, 0.5))
	f.Name = element
	Theme.image(f, "fill", UDim2.fromScale(1, 1), nil, Art.element(element))
	Theme.image(f, "glass", UDim2.fromScale(1, 1)).ZIndex = 2
	return f
end

local function round(parent: Instance, size: UDim2, pos: UDim2, color: Color3): Frame
	local f = Theme.frame(parent, size, pos, mid)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	return f
end

local function buildTally()
	tally = Theme.plate(gui, "shard", UDim2.fromOffset(384, 118), nil)
	tally.Name = "Tally"
	Screen.autoScale(tally, 0.6)
	local disc = Theme.image(tally, "disc", UDim2.fromOffset(116, 116), UDim2.new(0, 50, 0.5, 0), nil, mid)
	isleNumber = Theme.text(disc, {
		text = "1",
		size = 50,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = UDim2.new(1, 0, 1, -6),
		align = CENTER,
	})
	shardIcon = Theme.image(tally, "shardIcon", UDim2.fromOffset(44, 44), UDim2.fromOffset(116, 11))
	shardLabel = Theme.text(tally, {
		text = "0",
		size = 38,
		font = Theme.Bold,
		box = UDim2.fromOffset(170, 44),
		pos = UDim2.fromOffset(166, 10),
		name = "Shards",
	})
	local set = Theme.bar(tally, UDim2.fromOffset(246, 18), UDim2.fromOffset(114, 58), Theme.Sea)
	setIsle = set
	isleLabel = Theme.text(tally, {
		size = 24,
		font = Theme.Bold,
		color = Theme.Soft,
		box = UDim2.fromOffset(190, 26),
		pos = UDim2.fromOffset(116, 78),
		name = "NextIsle",
	})
	islePercent = Theme.text(tally, {
		size = 24,
		font = Theme.Bold,
		color = Theme.Cobalt,
		box = UDim2.fromOffset(60, 26),
		pos = UDim2.fromOffset(300, 78),
		align = RIGHT,
	})
	-- Shards not yet banked hang under the plate like a tag.
	riskChip = Theme.plate(tally, "pink", UDim2.fromOffset(196, 46), UDim2.fromOffset(112, 112), nil, 0.5)
	riskLabel = Theme.text(riskChip, {
		size = 24,
		font = Theme.Bold,
		color = Theme.Porcelain,
		box = UDim2.new(1, 0, 1, -4),
		align = CENTER,
	})
	riskChip.Visible = false
end

local function buildBanner()
	banner = Theme.frame(gui, UDim2.fromOffset(560, 104), UDim2.new(0.5, 0, 0, 10), Vector2.new(0.5, 0))
	Screen.autoScale(banner, 0.66)
	goalPlate = Theme.plate(banner, "shard", UDim2.fromOffset(420, 66), UDim2.fromScale(0.5, 0), Vector2.new(0.5, 0))
	goalPlate.Name = "Goal"
	goalIcon = Icons.make(goalPlate, "star", 28, Theme.GoldInk)
	goalIcon.AnchorPoint = Vector2.new(0, 0.5)
	goalIcon.Position = UDim2.new(0, 22, 0.5, -2)
	goalLabel = Theme.text(goalPlate, {
		size = Theme.M,
		font = Theme.Bold,
		box = UDim2.new(1, -80, 1, -4),
		pos = UDim2.fromOffset(62, 0),
	})
	goalSteps = Theme.frame(goalPlate, UDim2.new(0, 110, 1, -4), UDim2.fromOffset(20, 0))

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
		size = 20,
		font = Theme.Bold,
		color = Theme.Soft,
		box = UDim2.fromOffset(260, 24),
		pos = UDim2.new(1, -26, 0, 65),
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
		size = 21,
		color = Theme.Soft,
		box = UDim2.new(1, 0, 0, 24),
		pos = UDim2.fromOffset(0, 43),
		align = CENTER,
	})
	leaveButton = Theme.button(banner, {
		label = "Leave",
		style = "card",
		icon = "x-small",
		size = UDim2.fromOffset(136, 56),
		pos = UDim2.new(1, 8, 0, 0),
		text = 22,
	}, function()
		HUD.onLeaveMatch()
	end)
	leaveButton.Visible = false
end

local function buildMedallion()
	local corner = Theme.frame(gui, UDim2.fromOffset(360, 116), UDim2.new(1, -14, 0, 10), Vector2.new(1, 0))
	Screen.autoScale(corner, 0.72)
	corner.Name = "Corner"
	medallion = Instance.new("ImageButton")
	medallion.Name = "Atelier"
	medallion.AutoButtonColor = false
	medallion.BackgroundTransparency = 1
	medallion.Size = UDim2.fromOffset(106, 106)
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
	weatherChip = Theme.plate(corner, "shard", UDim2.fromOffset(236, 76), UDim2.new(1, -116, 0, 14), Vector2.new(1, 0))
	weatherGlyph = Theme.glyph(weatherChip, "Water", 42, UDim2.new(0, 38, 0.5, -2), nil, mid)
	Theme.text(weatherChip, {
		name = "Boss",
		size = 21,
		font = Theme.Bold,
		color = Theme.Soft,
		box = UDim2.new(1, -76, 0, 22),
		pos = UDim2.fromOffset(66, 11),
	})
	weatherLabel = Theme.text(weatherChip, {
		size = Theme.L,
		font = Theme.Bold,
		box = UDim2.new(1, -76, 0, 32),
		pos = UDim2.fromOffset(66, 32),
	})
	weatherChip.Visible = false
end

-- The still: two flasks piped into one dish. The dish shows what the pair makes and rings when it goes off.
type Bead = { root: Frame, rim: UIStroke, glint: Frame }
local beads: { Bead } = {}
local pourCap: ImageLabel
local touchPour: ImageButton
local touchPourTint: Frame
local touchPourGlyph: ImageLabel
local charge = 0
local grandUntil = 0
local pourTold = false
local function dishFull(): boolean
	return charge >= Config.Catalyst.Need
end

local function buildDock()
	dock = Theme.frame(gui, UDim2.fromOffset(700, 262), UDim2.new(0.5, 0, 1, -8), Vector2.new(0.5, 1))
	dock.Name = "Dock"
	Screen.autoScale(dock, 0.58)

	for side = -1, 1, 2 do
		local t = round(dock, UDim2.fromOffset(170, 20), UDim2.new(0.5, side * 140, 0, 62), Theme.Cobalt)
		t.Name = "Tube"
		local glass = round(t, UDim2.new(1, -5, 1, -5), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(214, 228, 238))
		local flow = round(glass, UDim2.fromScale(1, 1), UDim2.fromScale(if side < 0 then 0 else 1, 0.5), Theme.Sea)
		flow.AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0.5)
		local shine = Instance.new("UIGradient")
		shine.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.42, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 160, 190)),
			ColorSequenceKeypoint.new(0.58, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
		})
		shine.Parent = flow
		local glint = round(glass, UDim2.new(1, -16, 0, 3), UDim2.new(0.5, 0, 0, 4), Color3.new(1, 1, 1))
		glint.BackgroundTransparency = 0.35
		glint.ZIndex = 3
		for _, x in { 0.36, 0.64 } do
			local collar = round(t, UDim2.new(0, 9, 1, 8), UDim2.fromScale(x, 0.5), Theme.Gold)
			collar.ZIndex = 4
			local st = Instance.new("UIStroke")
			st.Color = Theme.GoldInk
			st.Thickness = 1.5
			st.Parent = collar
		end
		table.insert(tubes, { root = t, flow = flow, shine = shine })
	end

	pairPlate = Theme.plate(dock, "shard", UDim2.fromOffset(312, 88), UDim2.new(0.5, 0, 0, 110), Vector2.new(0.5, 0))
	pairPlate.Name = "Mix"
	pairName = Theme.text(pairPlate, {
		size = 34,
		font = Theme.Display,
		box = UDim2.new(1, -20, 0, 34),
		pos = UDim2.fromOffset(10, 13),
		align = CENTER,
		name = "MixName",
	})
	pairNote = Theme.text(pairPlate, {
		size = 23,
		font = Theme.Bold,
		color = Theme.Soft,
		box = UDim2.new(1, -20, 0, 26),
		pos = UDim2.fromOffset(10, 48),
		align = CENTER,
	})
	dish = Theme.image(dock, "disc", UDim2.fromOffset(126, 126), UDim2.new(0.5, 0, 0, 58), nil, mid)
	dish.ZIndex = 4
	dishGlow = Theme.image(dish, "glow", UDim2.fromScale(2.2, 2.2), UDim2.fromScale(0.5, 0.5), nil, mid)
	dishGlow.ZIndex = 1
	dishGlow.ImageTransparency = 1
	dishRay = Theme.image(dish, "ray", UDim2.fromScale(2.6, 2.6), UDim2.fromScale(0.5, 0.5), nil, mid)
	dishRay.ZIndex = 1
	dishRay.ImageTransparency = 1
	dishTint = round(dish, UDim2.fromScale(0.7, 0.7), UDim2.new(0.5, 0, 0.5, -2), Theme.Sea)
	dishTint.ZIndex = 2
	pairGlyph = Theme.glyph(dish, "Steam", 66, UDim2.new(0.5, 0, 0.5, -2), nil, mid)
	pairGlyph.ZIndex = 3
	-- Eight beads of gold on the rim, one for every reaction. A full rim means: pour both at once.
	for i = 1, Config.Catalyst.Need do
		local a = math.rad(-90 + (i - 0.5) * 360 / Config.Catalyst.Need)
		local spot = UDim2.new(0.5, math.cos(a) * 55, 0.5, math.sin(a) * 55 - 2)
		local bead = round(dish, UDim2.fromOffset(13, 13), spot, Theme.Ink)
		bead.Name = "Bead"
		bead.BackgroundTransparency = 0.72
		bead.ZIndex = 5
		local rim = Instance.new("UIStroke")
		rim.Thickness = 1.5
		rim.Color = Theme.GoldInk
		rim.Transparency = 0.5
		rim.Parent = bead
		local glint = round(bead, UDim2.fromOffset(4, 4), UDim2.fromScale(0.34, 0.3), Color3.new(1, 1, 1))
		glint.ZIndex = 6
		glint.BackgroundTransparency = 1
		table.insert(beads, { root = bead, rim = rim, glint = glint })
	end
	pourCap = Theme.keycap(dish, "C", UDim2.new(1, 4, 0, 10), mid)
	pourCap.Name = "PourCap" -- shown only while the dish is full, so layout() must not touch it
	pourCap.ZIndex = 9
	pourCap.Visible = false
	local press = Instance.new("TextButton")
	press.Name = "Pour"
	press.Text = ""
	press.BackgroundTransparency = 1
	press.Size = UDim2.fromScale(1, 1)
	press.ZIndex = 8
	press.Parent = dish
	press.Activated:Connect(function()
		Controls.pour()
	end)

	healthPlate = Theme.plate(dock, "shard", UDim2.fromOffset(350, 58), UDim2.new(0.5, 0, 0, 200), Vector2.new(0.5, 0))
	healthPlate.Name = "Health"
	local heart = Icons.make(healthPlate, "heart", 30, Theme.Bad)
	heart.AnchorPoint = mid
	heart.Position = UDim2.new(0, 36, 0.5, -2)
	healthLabel = Theme.text(healthPlate, {
		text = "100",
		size = 34,
		font = Theme.Bold,
		box = UDim2.fromOffset(64, 40),
		pos = UDim2.new(0, 56, 0.5, -3),
		anchor = Vector2.new(0, 0.5),
	})
	local set, _, _, channel =
		Theme.bar(healthPlate, UDim2.new(1, -146, 0, 26), UDim2.new(0, 124, 0.5, -2), Theme.Sea, Vector2.new(0, 0.5))
	setHealth = set
	-- Gold repairs fill the part of the bar that is broken off, never the part you still have.
	local broken = Theme.frame(channel, UDim2.fromScale(1, 1), UDim2.new(), Vector2.zero)
	broken.ClipsDescendants = true
	cracks = Theme.frame(broken, UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0))
	cracks.ClipsDescendants = true
	Theme.image(cracks, "cracks", UDim2.fromOffset(240, 25), UDim2.fromScale(1, 0.5), nil, Vector2.new(1, 0.5))

	for slot = 1, 3 do
		local b = Instance.new("ImageButton")
		b.Name = `Vial{slot}`
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.Size = UDim2.fromOffset(136, 190)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, if slot == 1 then -254 elseif slot == 2 then 254 else 388, 0, 38)
		b.ZIndex = 5
		b.Parent = dock
		local v = Flask.new(b, slot, 136)
		local key =
			Theme.keycap(b, if slot == 1 then "LMB" elseif slot == 2 then "RMB" else "R", UDim2.new(0.5, 0, 1, 2), mid)
		key.ZIndex = 8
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
	dashDisc.Size = UDim2.fromOffset(84, 84)
	dashDisc.AnchorPoint = mid
	dashDisc.Position = UDim2.new(0.5, 372, 0, 180)
	dashDisc.Parent = dock
	Theme.image(dashDisc, "disc", UDim2.fromScale(1, 1))
	dashIcon = Icons.make(dashDisc, "person-running", 36, Theme.Cobalt)
	dashIcon.AnchorPoint = mid
	dashIcon.Position = UDim2.new(0.5, 0, 0.5, -1)
	local cap = Theme.keycap(dashDisc, "Shift", UDim2.new(0.5, 0, 1, 6), mid)
	cap.ZIndex = 4
	Motion.button(dashDisc, { hover = 1.05 })
	dashDisc.Activated:Connect(function()
		Controls.dash()
	end)

	-- Thumb layout for phones: the vials themselves are the buttons.
	-- Lifted clear of Roblox's own jump button in the corner.
	touchDock = Theme.frame(gui, UDim2.fromOffset(300, 250), UDim2.new(1, -10, 1, -50), Vector2.new(1, 1))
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
		local v = Flask.new(b, slot, math.floor(s[3] * 0.72), -2)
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
	touchPour = Instance.new("ImageButton")
	touchPour.Name = "TouchPour"
	touchPour.AutoButtonColor = false
	touchPour.BackgroundTransparency = 1
	touchPour.Size = UDim2.fromOffset(92, 92)
	touchPour.AnchorPoint = mid
	touchPour.Position = UDim2.new(1, -264, 0, 146)
	touchPour.Visible = false
	touchPour.Parent = touchDock
	local halo = Theme.image(touchPour, "glow", UDim2.fromScale(1.9, 1.9), UDim2.fromScale(0.5, 0.5), nil, mid)
	halo.ImageColor3 = Theme.Gold
	halo.ZIndex = 0
	Theme.image(touchPour, "disc", UDim2.fromScale(1, 1))
	touchPourTint = round(touchPour, UDim2.fromScale(0.72, 0.72), UDim2.new(0.5, 0, 0.5, -1), Theme.Gold)
	touchPourTint.ZIndex = 2
	touchPourGlyph = Theme.glyph(touchPour, "Steam", 50, UDim2.new(0.5, 0, 0.5, -1), nil, mid)
	touchPourGlyph.ZIndex = 3
	Motion.button(touchPour, { down = 0.88 })
	touchPour.Activated:Connect(function()
		Controls.pour()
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
	for _, t in tubes do
		t.root.Visible = not touch and pairPlate.Visible
	end
	touchVials[3].root.Visible = (tonumber(state.slots) or 2) >= 3
	dashDisc.Position = UDim2.new(0.5, if (tonumber(state.slots) or 2) >= 3 then 504 else 372, 0, 180)
	for _, d in gui:GetDescendants() do
		if d:IsA("ImageLabel") and (d.Name == "Key" or d.Name == "Cap" or d.Name == "MenuKey") then
			d.Visible = not touch
		end
	end
end

-- Messages ---------------------------------------------------------------------------------------------

-- A result card owns the screen; notes and ceremonies wait for it.
local function slateOpen(): boolean
	return LocalPlayer:GetAttribute("Slate") == true
end

type Note = { text: string, color: Color3, icon: string }
local toastQueue: { Note } = {}
local toastBusy = false
local function pumpToast()
	if toastBusy or slateOpen() then
		return
	end
	local n = table.remove(toastQueue, 1)
	if not n then
		return
	end
	toastBusy = true
	local compact = Screen.compact()
	local k = if compact then 0.62 else Screen.scale()
	local size = Theme.measure(n.text, 23, Theme.Bold, 420)
	-- Notes slide out from under the isle tally, clear of the fight.
	local y = tally.Position.Y.Offset + (if compact then 96 else 162 * k)
	local p = Theme.plate(
		toastGui,
		"shard",
		UDim2.fromOffset(math.max(200, size.X + 94), math.max(62, size.Y + 34)),
		UDim2.fromOffset(-420 * k, y)
	)
	local home: UDim2, away: UDim2 = UDim2.fromOffset(tally.Position.X.Offset, y), UDim2.fromOffset(-460 * k, y)
	local head = HUD.menuHeader()
	if head then
		-- Over the open menu it drops into the empty part of the header, never over a tab.
		p.AnchorPoint = Vector2.new(0.5, 0)
		home = UDim2.fromOffset(head.X, head.Y)
		away = UDim2.fromOffset(head.X, -120)
		p.Position = away
	end
	Motion.spring(p, { Position = home }, 4, 0.72)
	local s = Motion.scaleOf(p)
	s.Scale = k
	local i = Icons.make(p, n.icon, 28, n.color)
	i.AnchorPoint = Vector2.new(0, 0.5)
	i.Position = UDim2.new(0, 22, 0.5, -2)
	Theme.text(p, {
		text = n.text,
		size = 23,
		font = Theme.Bold,
		box = UDim2.new(1, -74, 1, -4),
		pos = UDim2.fromOffset(60, 0),
		wrap = true,
	})
	task.delay(if #toastQueue > 0 then 1.1 else 2.2, function()
		Motion.tween(p, 0.16, { Position = away })
		task.wait(0.17)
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
local chainGui: Frame? = nil
local announceTile: ImageLabel? = nil
local chainUntil = 0
local hurtAt = -10
local function pumpCeremony()
	if ceremonyBusy or slateOpen() or #ceremonies == 0 then
		return
	end
	-- Let a running chain finish its count before the news, and never lay a card over a fight.
	local down = LocalPlayer:GetAttribute("KO") == true
	local mode = LocalPlayer:GetAttribute("Mode")
	local away = mode == "ranked" or mode == "raid" or mode == "trial"
	if away or down or announceTile or os.clock() < chainUntil or os.clock() - hurtAt < 3 then
		task.delay(0.3, pumpCeremony)
		return
	end
	local c = table.remove(ceremonies, 1)
	if not c then
		return
	end
	ceremonyBusy = true
	local title, text, color = c[1] :: string, c[2] :: string, c[3] :: Color3
	local k = if Screen.compact() then 0.6 else Screen.scale()
	local holder = Theme.frame(toastGui, UDim2.fromOffset(640, 190), UDim2.fromScale(0.5, 0.2), mid)
	local s = Motion.scaleOf(holder)
	s.Scale = k * 0.5
	local rays = Theme.image(holder, "ray", UDim2.fromOffset(420, 420), UDim2.fromScale(0.5, 0.45), color, mid)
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
		size = Theme.M,
		color = Theme.Ink,
		box = UDim2.new(1, -72, 0, 56),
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
		if slateOpen() then
			table.insert(ceremonies, 1, c)
		end
		pumpCeremony()
	end)
end
function HUD.ceremony(title: string, text: string, color: Color3)
	table.insert(ceremonies, { title, text, color })
	if os.clock() - hurtAt < 3 then
		toast(title, Theme.GoldInk, "star") -- a chip now, the card when the fight lets go
	end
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
			Sfx.play("coin", { step = i - 1 })
		end)
	end
end

-- The big callout for reactions the player causes; repeated hits inside the window count up.
local chainCount = 0
local urnUntil, urnName, urnColor = 0, "", Color3.new(1, 1, 1)
function HUD.reaction(name: string, color: Color3, chain: number?, urn: boolean?)
	local now = os.clock()
	-- An urn chain owns the callout: sparks thrown off by the blast add to the count, not to the name.
	if urn and (now > urnUntil or chain == 1) then
		urnName, urnColor = name, color
	end
	if urn then
		urnUntil = now + 1.5
	end
	if now < grandUntil then
		name, color = urnName, urnColor
	elseif now < urnUntil then
		name, color = urnName, if urn then color else urnColor
	end
	chainCount = if now < chainUntil then chainCount + 1 else 1
	chainUntil = now + 1.6
	local n = math.max(chainCount, chain or 1)
	dishGlow.ImageColor3 = color
	dishGlow.ImageTransparency = 0
	dishRay.ImageColor3 = color
	dishRay.ImageTransparency = 0
	dishTint.BackgroundColor3 = Theme.Porcelain
	Motion.impulse(Motion.scaleOf(dish), "Scale", 9, 5, 0.32)
	Motion.pop(pairPlate, 0.14)
	local old = chainGui
	if old then
		old:Destroy()
		chainGui = nil
	end
	if ceremonyBusy then
		return
	end
	local news = announceTile
	if news then
		announceTile = nil
		Motion.tween(news, 0.14, { Position = UDim2.new(0.5, 0, 0, -80) })
	end
	local k = if Screen.compact() then 0.6 else Screen.scale()
	-- One line in the lane above the fight: the middle of the screen belongs to the spells.
	local f = Theme.frame(toastGui, UDim2.fromOffset(900, 84), UDim2.fromScale(0.5, 0.178), mid)
	chainGui = f
	local s = Motion.scaleOf(f)
	s.Scale = k * (1.25 + math.min(n, 8) * 0.04)
	local title = Theme.text(f, {
		text = if n > 1 then `{name}  <font color="#FFD98A">x{n}</font>` else name,
		size = 54 + math.min(n, 7) * 3,
		font = Theme.Display,
		color = Theme.Porcelain,
		box = UDim2.fromScale(1, 1),
		align = CENTER,
	})
	title.RichText = true
	local st = Instance.new("UIStroke")
	st.Thickness = 6
	st.Color = color:Lerp(Theme.Ink, 0.35)
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = title
	f.Rotation = math.random(-3, 3)
	Motion.spring(s, { Scale = k }, 7, 0.5)
	Motion.spring(f, { Rotation = 0 }, 5, 0.4)
	task.delay(1.25, function()
		if f.Parent then
			Motion.tween(s, 0.16, { Scale = k * 0.7 })
			Motion.tween(title, 0.16, { TextTransparency = 1 })
			Motion.tween(st, 0.16, { Transparency = 1 })
			task.wait(0.17)
			f:Destroy()
		end
		-- Held until it is gone, so the next chain replaces it instead of printing over it.
		if chainGui == f then
			chainGui = nil
		end
	end)
end

local function announce(text: string, color: Color3)
	-- The player's own big moments come first.
	if chainGui or ceremonyBusy then
		task.delay(1.4, function()
			announce(text, color)
		end)
		return
	end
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
	Theme.text(p, {
		text = text,
		size = Theme.S,
		font = Theme.Bold,
		box = UDim2.new(1, -74, 1, -4),
		pos = UDim2.fromOffset(56, 0),
	})
	p.Size = UDim2.fromOffset(Theme.measure(text, Theme.S, Theme.Bold).X + 92, 58)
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
local goalKey = ""
local function setGoal(text: string, icon: string, steps: { string }?, big: boolean?)
	local key = text .. (if steps then table.concat(steps, ">") else "")
	if goalKey == key then
		return
	end
	goalKey = key
	local size = if big then 38 else Theme.M
	local width = Theme.measure(text, size, Theme.Bold).X
	if goalKey ~= key then
		return
	end
	goalLabel.Text = text
	goalLabel.TextSize = size
	goalSteps:ClearAllChildren()
	local left = 62
	goalIcon.Visible = steps == nil
	if steps then
		left = 24
		for i, e in steps do
			miniFlask(goalSteps, e, 50, UDim2.new(0, left - 20, 0.5, 0))
			left += 40
			if i < #steps then
				local a = Icons.make(goalSteps, "chevron-large-right", 20, Theme.GoldInk)
				a.AnchorPoint = Vector2.new(0, 0.5)
				a.Position = UDim2.new(0, left - 22, 0.5, 0)
				left += 18
			end
		end
		left += 8
	else
		Icons.set(goalIcon, icon)
	end
	goalLabel.Position = UDim2.fromOffset(left, 0)
	goalLabel.Size = UDim2.new(1, -left - 10, 1, -4)
	goalPlate.Size = UDim2.fromOffset(width + left + 34, if big then 84 else 66)
	Motion.pop(goalPlate, 0.1)
end
-- Coach line: takes the goal plate over for a while. Steps are elements to throw, in order.
HUD.onGuide = function(_at: Vector3?, _bank: boolean?) end
function HUD.hint(text: string, seconds: number?, steps: { string }?, big: boolean?)
	if text == "" then
		hintUntil = 0
		return
	end
	hintUntil = os.clock() + (seconds or 8)
	setGoal(text, "cursor-stars", steps, big)
end

-- What to do next, in words that say how far off it is.
local function goalText(): string
	local goal = tostring(state.nextGoal or "")
	local e = string.match(goal, "^Buy the (%a+) gauntlet$")
	local def = if e then Config.Gauntlets[e] else nil
	if e and def then
		local short = (tonumber(def.cost) or 0) - (tonumber(state.shards) or 0)
		if (tonumber(state.island) or 1) < def.island then
			local away = Config.Islands[def.island].renown - (tonumber(state.renown) or 0)
			return `{Theme.commas(math.max(1, away))} more renown unlocks the {e} gauntlet`
		elseif short > 0 then
			return `{Theme.commas(short)} more shards for the {e} gauntlet`
		end
		return `The {e} gauntlet is ready in the Atelier`
	end
	return goal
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
		HUD.hint(text, tonumber(p.seconds) or 14, p.steps, true)
		HUD.onGuide(if typeof(p.at) == "Vector3" then p.at else nil, p.steps == nil)
	elseif kind == "reward" and string.find(text, "^Combo ") then
		return -- the callout and the flying shards already said it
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

local pairKind = ""
local function noteMix()
	pairNote.Text = if not dishFull()
		then KIND_NOTE[pairKind] or ""
		elseif touchMode() then "Pour both flasks!"
		else "Press C: pour both!"
	pairNote.TextColor3 = if dishFull() then Theme.GoldInk else Theme.Soft
end

-- Beads drop in one by one; the last one lights the dish.
local function setCharge()
	local was = charge
	charge = tonumber(LocalPlayer:GetAttribute("Charge")) or 0
	for i, b in beads do
		local on = i <= charge
		b.root.BackgroundColor3 = if on then Theme.Gold else Theme.Ink
		b.root.BackgroundTransparency = if on then 0 else 0.72
		b.rim.Transparency = if on then 0 else 0.5
		b.glint.BackgroundTransparency = if on then 0.15 else 1
		if on and i > was then
			Motion.pop(b.root, 0.9)
		end
	end
	local full = dishFull()
	pourCap.Visible = full and not touchMode()
	noteMix()
	if full == (was >= Config.Catalyst.Need) then
		return
	end
	touchPour.Visible = full
	if full then
		touchPourTint.BackgroundColor3 =
			tubes[1].flow.BackgroundColor3:Lerp(tubes[2].flow.BackgroundColor3, 0.5):Lerp(Theme.Porcelain, 0.35)
		Theme.setGlyph(touchPourGlyph, pairKind)
		touchPourGlyph.ImageColor3 = Theme.Ink
		Motion.pop(touchPour, 0.4)
		Motion.pop(dish, 0.3)
		Motion.pop(pairPlate, 0.12)
		Sfx.play("unlock", { vol = 0.8 })
		if not pourTold and os.clock() > hintUntil then -- never over a lesson step
			pourTold = true
			HUD.hint(if touchMode() then "The dish is full: pour both flasks" else "The dish is full: press C", 6)
		end
	end
end

-- The Catalyst owns the callout: everything it sets off adds to the count, not to the name.
function HUD.grand(name: string, color: Color3)
	urnName, urnColor = `Grand {name}`, color
	grandUntil = os.clock() + 1.6
	chainUntil = 0
	HUD.reaction(urnName, color, 1, false)
end

local function setPair(a: string?, b: string?)
	local key = (a or "") .. (b or "")
	if key == pairKey then
		return
	end
	pairKey = key
	local r = REACTION[key]
	pairPlate.Visible = r ~= nil
	dish.Visible = r ~= nil
	if r then
		pairName.Text = r.name
		pairKind = r.kind
		noteMix()
		Theme.setGlyph(pairGlyph, r.kind)
		pairGlyph.ImageColor3 = Theme.Ink
		for i, e in { a or "", b or "" } do
			tubes[i].flow.BackgroundColor3 = Art.element(e)
		end
		Motion.pop(dish, 0.15)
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
	riskLabel.Text = `+{Theme.commas(risk)} to bank`
	if risk > 0 and not was then
		Motion.pop(riskChip, 0.3)
	end
	isleNumber.Text = tostring(s.island or 1)
	isleLabel.Text = tostring(s.nextIslandName or "The next isle")
	islePercent.Text = `{math.floor((tonumber(s.progress) or 0) * 100)}%`
	setIsle(tonumber(s.progress) or 0, firstState)
	local list = (s.loadout or Config.StarterGauntlets) :: { string }
	for i = 1, 3 do
		Flask.setElement(vials[i], list[i] or "")
		Flask.setElement(touchVials[i], list[i] or "")
	end
	setPair(list[1], list[2])
	if os.clock() > hintUntil and s.nextGoal then
		setGoal(goalText(), "star")
	end
	badge.Visible = canSpend(s)
	if type(s.weatherNext) == "table" then
		lastWeather = os.clock() + (tonumber(s.weatherNext.inSeconds) or 0)
		local boss = weatherChip:FindFirstChild("Boss")
		if boss and boss:IsA("TextLabel") then
			boss.Text = tostring(s.weatherNext.name)
		end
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

local lastHp = 100
local function health()
	local hp = tonumber(LocalPlayer:GetAttribute("HP")) or 100
	local maxHp = math.max(1, tonumber(LocalPlayer:GetAttribute("MaxHP")) or 100)
	local k = math.clamp(hp / maxHp, 0, 1)
	healthLabel.Text = tostring(math.ceil(hp))
	setHealth(k, k > lastHp)
	Motion.spring(cracks, { Size = UDim2.fromScale(1 - k, 1) }, 5, 0.9)
	if k < lastHp - 0.005 then
		hurtAt = os.clock()
		Motion.pop(healthPlate, 0.1)
		healthPlate.Rotation = math.random(-3, 3)
		Motion.spring(healthPlate, { Rotation = 0 }, 6, 0.35)
	end
	lastHp = k
end

local lastYaw = 0
local lastVel = Vector3.zero
local push = 0
local lastWeatherText = ""
local nextGoalCheck = 0
local function frame(dt: number)
	if not gui.Enabled then
		return
	end
	local now = os.clock()
	-- The flasks hang from your hands: turning, starting and stopping all rock the liquid.
	local cam = workspace.CurrentCamera
	local character = LocalPlayer.Character
	local part = if character then character.PrimaryPart else nil
	if cam and dt > 0 then
		local look = cam.CFrame.LookVector
		local yaw = math.atan2(look.X, look.Z)
		local turn = (yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi
		lastYaw = yaw
		local vel = if part then part.AssemblyLinearVelocity else Vector3.zero
		local side = (vel - lastVel):Dot(cam.CFrame.RightVector) + (vel.Y - lastVel.Y) * 0.4
		lastVel = vel
		local raw = math.clamp(turn / dt * 7 - side / dt * 0.12, -50, 50)
		push += (raw - push) * math.min(1, dt * 12)
	end
	local touch = touchDock.Visible
	local group = if touch then touchVials else vials
	for i, v in group do
		local cd = Controls.slotCooldownFraction(v.slot)
		local event = Flask.step(v, dt, cd, push)
		if event == "cast" and i <= 2 then
			-- One half is in the air: call for the other.
			group[3 - i].callUntil = now + 2.6
			v.callUntil = 0
		end
		if not touch and tubes[i] then
			local t = tubes[i]
			t.flow.Size = UDim2.fromScale(v.level, 1)
			local x = (now * 0.7) % 2 - 1
			t.shine.Offset = Vector2.new(if i == 1 then x else -x, 0)
		end
	end
	dishGlow.ImageTransparency = math.min(1, dishGlow.ImageTransparency + dt * 1.6)
	dishRay.ImageTransparency = math.min(1, dishRay.ImageTransparency + dt * 1.9)
	dishRay.Rotation += dt * 50
	if dishFull() then
		-- A full dish keeps burning until it is poured.
		local beat = 0.5 + 0.5 * math.sin(now * 6)
		dishGlow.ImageColor3 = Theme.Gold
		dishGlow.ImageTransparency = math.min(dishGlow.ImageTransparency, 0.42 - beat * 0.3)
		dishRay.ImageColor3 = Theme.Gold
		dishRay.ImageTransparency = math.min(dishRay.ImageTransparency, 0.55 - beat * 0.15)
		touchPour.Rotation = math.sin(now * 6) * 3
	end
	if tubes[2] then
		local mixed = tubes[1].flow.BackgroundColor3:Lerp(tubes[2].flow.BackgroundColor3, 0.5)
		dishTint.BackgroundColor3 =
			dishTint.BackgroundColor3:Lerp(mixed:Lerp(Theme.Porcelain, 0.35), math.min(1, dt * 4))
	end
	local dcd = Controls.dashCooldownFraction()
	dashIcon.TextTransparency = dcd * 0.75
	dashDisc.Rotation = dcd * -40
	local hurt = math.clamp(1 - (now - hurtAt) / 0.7, 0, 1)
	local low = if lastHp < 0.3 and lastHp > 0 then 0.35 + math.sin(now * 5) * 0.12 else 0
	vignette.ImageTransparency = 1 - math.max(hurt * 0.5, low)
	-- The next weather boss only earns screen space in its last few minutes.
	local left = lastWeather - now
	local showWeather = lastWeather > 0 and left < 300 and match.kind == "none" and not Screen.compact()
	weatherChip.Visible = showWeather
	if showWeather then
		local wt = if left > 0 then Theme.clock(left) else "Now"
		if wt ~= lastWeatherText then
			lastWeatherText = wt
			weatherLabel.Text = wt
		end
	end
	if now >= nextGoalCheck then
		nextGoalCheck = now + 0.25
		if now > hintUntil and match.kind ~= "queue" and state.nextGoal then
			setGoal(goalText(), "star")
		end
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
	LocalPlayer:GetAttributeChangedSignal("Slate"):Connect(function()
		local open = slateOpen()
		toastGui.Enabled = not open
		gui.Enabled = not open
		if not open then
			task.wait(0.6)
			pumpToast()
			pumpCeremony()
		end
	end)
	vignette = Instance.new("ImageLabel")
	vignette.Name = "Hurt"
	vignette.BackgroundTransparency = 1
	vignette.Size = UDim2.fromScale(1, 1)
	vignette.ImageTransparency = 1
	vignette.ImageColor3 = Color3.fromRGB(206, 40, 74)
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
	health()
	LocalPlayer:GetAttributeChangedSignal("Charge"):Connect(setCharge)
	setCharge()
	RunService.RenderStepped:Connect(frame)
	gui.Enabled = false
end

return HUD
