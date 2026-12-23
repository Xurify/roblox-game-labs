--!strict
-- VoyageHud: chart strip along the top, hull and guns bottom left, loot pile bottom right,
-- reticle under the pointer, and up to three action tags at the bottom centre.
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)
local Caption = require(script.Parent.Caption)

local VoyageHud = {}
VoyageHud.stormy = false
local C = Theme.C

export type Sense = { ship: Model?, pos: Vector3, yaw: number, aiming: boolean, target: Model? }

local root: Frame
local shown = false
local send: (string, any?) -> ()

-- chart
local STRIP = 720
local strip: Frame
type Mark = {
	frame: Frame,
	dist: TextLabel,
	icon: ImageLabel,
	x: number, -- true bearing across the strip, -1 to 1
	at: number, -- where it stands, clear of every other mark
	half: number,
	minor: boolean,
	fresh: boolean, -- not placed yet: it starts on its bearing, not in the middle
}
local markers: { [string]: Mark } = {}
local timer: Frame
local timerIcon: ImageLabel
local timerText: TextLabel
local timerSub: TextLabel

-- hull
local hullBox: Frame
local hullFill: Frame
local hullGhost: Frame
local hullNum: TextLabel
local hullLast = -1
local balls: { ImageLabel } = {}
local ballRow: Frame
local autoTag: ImageButton

-- loot
local lootBox: Frame
local pile: { ImageLabel } = {}
local lootNum: TextLabel
local lootLast = 0
local relicNum: TextLabel
local relicIcon: ImageLabel
local pileCount = 0

-- reticle
local reticle: ImageLabel
local pips: { ImageLabel } = {}
local reloadAt, reloadFor = 0, 2.6
local loaded = true

-- actions
local actionRow: Frame
local actions: { [string]: ImageButton } = {}

local touchRoot: Frame? = nil

-- the signal tower's offer, and the last ten beats of the hold
local offerBox: Frame? = nil
local offerHome: TextLabel
local offerNext: TextLabel
local offerFuse: Frame
local offerOn = false
local offerLeft = 0
local offerAt = 0
local dial: Frame? = nil
local dialNum: TextLabel
local wedges: { ImageLabel } = {}
local dialLast = 0

local function buildStrip()
	strip = Theme.frame(root, {
		Name = "Chart",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(STRIP, 88),
	})
	Theme.panel(strip, "card1", C.cream, { Size = UDim2.fromScale(1, 1) })
	-- dune squiggles and a dotted course, drawn like a sea chart
	for i = 0, 34 do
		Theme.panel(strip, "dot", if i == 17 then C.ink else C.coral, {
			Size = UDim2.fromOffset(9, 9),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(24 + i * (STRIP - 54) / 34, 41 + 5 * math.sin(i * 0.55)),
			ImageTransparency = if i == 17 then 1 else 0.35,
		})
	end
	local needle = Theme.panel(strip, "tail", C.saffron, {
		Size = UDim2.fromOffset(30, 25),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -13),
		ZIndex = 5,
	})
	needle.Rotation = 180

	timer = Theme.frame(root, {
		Name = "Beacon",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -22, 0, 16),
		Size = UDim2.fromOffset(196, 80),
	})
	Theme.panel(timer, "card2", C.sky, { Size = UDim2.fromScale(1, 1), Name = "Plate" })
	timerIcon = Theme.icon(timer, "beacon", 62, { Position = UDim2.fromOffset(10, 6) })
	timerText = Theme.letter(timer, "0:00", 34, C.cream, {
		Position = UDim2.fromOffset(78, 6),
		Size = UDim2.fromOffset(100, 38),
	}, 4, 3)
	timerSub = Theme.text(timer, "beacon", 18, C.ink, {
		Position = UDim2.fromOffset(79, 44),
		Size = UDim2.fromOffset(110, 22),
	})
end

local function buildHull()
	hullBox = Theme.frame(root, {
		Name = "Hull",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 24, 1, -24),
		Size = UDim2.fromOffset(430, 128),
	})
	local bar = Theme.frame(hullBox, {
		Position = UDim2.fromOffset(70, 28),
		Size = UDim2.fromOffset(340, 52),
	})
	Theme.panel(bar, "block", C.plumDeep, {
		Size = UDim2.new(1, -8, 1, -8),
		Position = UDim2.fromOffset(4, 4),
	})
	local clip = Theme.frame(bar, {
		Size = UDim2.new(1, -16, 1, -14),
		Position = UDim2.fromOffset(8, 7),
		ClipsDescendants = true,
	})
	hullGhost = Theme.frame(clip, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.cream,
	})
	hullFill = Theme.frame(clip, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.coral,
		ClipsDescendants = true,
	})
	Theme.tone(hullFill, C.saffron, 0.35, {
		Size = UDim2.new(0, 330, 1.1, 0),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
	})
	Theme.panel(bar, "rim", C.white, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	hullNum = Theme.letter(bar, "100", 36, C.cream, {
		Size = UDim2.new(1, -40, 1, -2),
		Position = UDim2.fromOffset(38, 0),
		ZIndex = 5,
	}, 4, 3)
	Theme.icon(hullBox, "hull", 96, { Position = UDim2.fromOffset(0, 6), ZIndex = 6, Rotation = -5 })
	ballRow = Theme.frame(hullBox, {
		Position = UDim2.fromOffset(94, 80),
		Size = UDim2.fromOffset(300, 34),
	})
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 3)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = ballRow
	autoTag = Theme.button(root, {
		plate = "tag",
		color = C.sky,
		size = UDim2.fromOffset(248, 60),
		text = "Autopilot",
		textSize = 26,
		key = "H",
		props = {
			Name = "Autopilot",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 28, 1, -154),
		},
	}, function()
		send("autopilot")
	end)
end

local function setBalls(n: number)
	if #balls == n then
		return
	end
	for _, b in balls do
		b:Destroy()
	end
	table.clear(balls)
	for i = 1, n do
		balls[i] = Theme.icon(ballRow, "ball", 32, { LayoutOrder = i })
	end
end

local PILE = {
	{ 0, 0 },
	{ 1, 0 },
	{ 2, 0 },
	{ 0.5, 1 },
	{ 1.5, 1 },
	{ 1, 2 },
	{ 3, 0 },
	{ 2.5, 1 },
	{ 2, 2 },
	{ 1.5, 3 },
}
local function buildLoot()
	lootBox = Theme.frame(root, {
		Name = "Loot",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -24),
		Size = UDim2.fromOffset(280, 190),
	})
	local tag = Theme.panel(lootBox, "card1", C.cream, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(262, 70),
	})
	Theme.icon(tag, "scrap", 46, { Position = UDim2.fromOffset(12, 8) })
	lootNum = Theme.text(tag, "0", 36, C.ink, {
		FontFace = Theme.Display,
		Position = UDim2.fromOffset(66, 0),
		Size = UDim2.new(0, 110, 1, -6),
	})
	relicIcon = Theme.icon(tag, "relic", 40, { Position = UDim2.new(1, -88, 0, 11), Visible = false })
	relicNum = Theme.text(tag, "", 28, C.ink, {
		FontFace = Theme.Display,
		Position = UDim2.new(1, -44, 0, 0),
		Size = UDim2.new(0, 40, 1, -6),
	})
end

local function stack(n: number)
	n = math.min(n, #PILE)
	while pileCount > n do
		pile[pileCount]:Destroy()
		pile[pileCount] = nil
		pileCount -= 1
	end
	while pileCount < n do
		pileCount += 1
		local at = PILE[pileCount]
		local goal = UDim2.new(1, -236 + at[1] * 52, 1, -66 - at[2] * 42)
		local c = Theme.icon(lootBox, if pileCount % 4 == 0 then "relic" else "crate", 54, {
			AnchorPoint = Vector2.new(0, 1),
			Position = goal - UDim2.fromOffset(0, 260),
			ZIndex = 2 + pileCount,
			Rotation = math.random(-8, 8),
		})
		pile[pileCount] = c
		Motion.spring(c, { Position = goal }, 3.2, 0.55)
	end
end

local function buildReticle()
	reticle = Theme.panel(root, "reticle", C.cream, {
		Name = "Reticle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(70, 70),
		ZIndex = 30,
		Visible = false,
	})
	for i = 1, 8 do
		local a = (i - 0.5) / 8 * math.pi * 2 - math.pi / 2
		pips[i] = Theme.panel(reticle, "dot", C.saffron, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(a) * 47, 0.5, math.sin(a) * 47),
			Size = UDim2.fromOffset(13, 13),
			Visible = false,
		})
	end
end

local function buildActions()
	actionRow = Theme.frame(root, {
		Name = "Actions",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -30),
		Size = UDim2.fromOffset(600, 62),
	})
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 12)
	list.Parent = actionRow
	-- the guide line has the bottom edge; prompts step up onto it
	Caption.onGuide = function(up: boolean)
		Motion.tween(actionRow, 0.16, { Position = UDim2.new(0.5, 0, 1, if up then -118 else -30) })
	end
end

local function action(id: string, order: number, key: string, text: string, color: Color3, fn: () -> ())
	local w = Theme.width(text, 25, Theme.Display) + 90
	local b = Theme.button(actionRow, {
		plate = "card2",
		color = color,
		size = UDim2.fromOffset(w, 60),
		text = text,
		textSize = 25,
		key = key,
		props = { Name = id, LayoutOrder = order, Visible = false },
	}, fn)
	actions[id] = b
end

function VoyageHud.asks(id: string): boolean
	local b = actions[id]
	return b ~= nil and b.Visible
end

function VoyageHud.action(id: string, on: boolean)
	local b = actions[id]
	if b and b.Visible ~= on then
		b.Visible = on
		if on then
			Motion.enter(b, 0.5, 5, 0.5)
			Sfx.play("ui_note")
		end
	end
end

-- Touch only: a steering cross on the left and round action buttons on the right.
local function buildTouch(setSteer: (number, number) -> (), fire: () -> (), grapple: () -> ())
	local tr = Theme.frame(root, { Name = "Touch", Size = UDim2.fromScale(1, 1), Visible = false })
	touchRoot = tr
	local function round(name: string, icon: string, size: number, color: Color3, pos: UDim2, fn: () -> ()): ImageButton
		local b = Theme.button(tr, {
			plate = "disc",
			color = color,
			size = UDim2.fromOffset(size, size),
			props = { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos },
		}, fn)
		Theme.icon(b, icon, size * 0.56, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.47, 0.47),
		})
		return b
	end
	round("Fire", "cannon", 150, C.coral, UDim2.new(1, -110, 1, -250), fire)
	round("Grapple", "hook", 104, C.sky, UDim2.new(1, -250, 1, -210), grapple)
	round("Haul", "crate", 104, C.saffron, UDim2.new(1, -230, 1, -330), function()
		send("salvage")
	end)
	round("Strike", "skull", 104, C.indigo, UDim2.new(1, -110, 1, -390), function()
		send("strike")
	end)
	local pad = Theme.panel(tr, "disc", C.cream, {
		Name = "Helm",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 160, 1, -310),
		Size = UDim2.fromOffset(250, 250),
		ImageTransparency = 0.25,
		Active = true,
	})
	local knob = Theme.panel(pad, "disc", C.saffron, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(112, 112),
	})
	Theme.icon(knob, "wheel", 84, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.47, 0.47) })
	local touch: InputObject? = nil
	local function move(io: InputObject)
		local mid = pad.AbsolutePosition + pad.AbsoluteSize / 2
		local d = Vector2.new(io.Position.X, io.Position.Y) - mid
		local r = pad.AbsoluteSize.X / 2
		local v = if d.Magnitude > r then d.Unit else d / r
		knob.Position = UDim2.fromScale(0.5 + v.X * 0.36, 0.5 + v.Y * 0.36)
		setSteer(if v.Y < 0.3 then math.clamp(0.5 - v.Y, 0.35, 1) else -0.4, -v.X)
	end
	pad.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch then
			touch = io
			move(io)
		end
	end)
	UserInputService.InputChanged:Connect(function(io)
		if io == touch then
			move(io)
		end
	end)
	UserInputService.InputEnded:Connect(function(io)
		if io == touch then
			touch = nil
			knob.Position = UDim2.fromScale(0.5, 0.5)
			setSteer(0, 0)
		end
	end)
end

function VoyageHud.offering(): boolean
	return offerOn
end

function VoyageHud.choose(home: boolean)
	if not offerOn then
		return
	end
	offerOn = false
	Caption.quiet = false
	actionRow.Visible = true
	send(if home then "recall" else "pushon")
	Sfx.play(if home then "turn_home" else "push_on")
	if offerBox then
		Motion.tween(
			offerBox,
			0.2,
			{ Position = UDim2.new(0.5, 0, 1, 260) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end
end

local function buildOffer(): Frame
	local box = Theme.frame(root, {
		Name = "Offer",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 260),
		Size = UDim2.fromOffset(820, 206),
		ZIndex = 14,
		Visible = false,
	})
	offerBox = box
	Theme.panel(box, "box2", C.cream, { Size = UDim2.fromScale(1, 1), ZIndex = 14 })
	local tag = Theme.panel(box, "card1", C.plum, {
		Position = UDim2.fromOffset(26, -26),
		Size = UDim2.fromOffset(280, 54),
		Rotation = -2,
		ZIndex = 16,
	})
	Theme.text(tag, "Signal tower", 27, C.cream, {
		FontFace = Theme.Display,
		Size = UDim2.new(1, 0, 1, -6),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 17,
	})
	local function side(name: string, x: number, color: Color3, key: string, title: string, home: boolean): TextLabel
		local b = Theme.button(box, {
			plate = "card2",
			color = color,
			size = UDim2.fromOffset(376, 128),
			props = { Name = name, Position = UDim2.fromOffset(x, 38), ZIndex = 15 },
		}, function()
			VoyageHud.choose(home)
		end)
		Theme.letter(b, title, 38, C.cream, {
			Position = UDim2.fromOffset(20, 10),
			Size = UDim2.fromOffset(340, 48),
			ZIndex = 16,
		}, 5, 4)
		Theme.key(b, key, 34, { Position = UDim2.new(1, -54, 0, 14), ZIndex = 16 })
		return Theme.text(b, "", 24, C.ink, {
			Position = UDim2.fromOffset(20, 62),
			Size = UDim2.fromOffset(340, 52),
			TextWrapped = true,
			ZIndex = 16,
		})
	end
	offerHome = side("OfferHome", 24, C.leaf, "1", "GO HOME", true)
	offerNext = side("OfferPush", 416, C.coral, "2", "PUSH ON", false)
	local track = Theme.frame(box, {
		Position = UDim2.fromOffset(30, 176),
		Size = UDim2.new(1, -66, 0, 10),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.paper,
		ZIndex = 15,
	})
	offerFuse = Theme.frame(track, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.plum,
		ZIndex = 16,
	})
	Motion.scaleOf(box).Scale = if Screen.compact() then 0.86 else 1
	return box
end

local NEXT = { caravan = "The fat caravan is", home = "The way home opens" }
local function showOffer(o: any?)
	if not o and not offerOn then
		return
	end
	local box = offerBox
	if o and not box then
		box = buildOffer()
	end
	if o and not offerOn and os.clock() - offerAt > 2 and box then
		offerOn = true
		Caption.quiet = true
		Caption.guide(nil)
		actionRow.Visible = false
		box.Visible = true
		Motion.spring(box, { Position = UDim2.new(0.5, 0, 1, -26) }, 3, 0.62)
		Sfx.play("offer")
	elseif not o and offerOn and box then
		offerOn = false
		Caption.quiet = false
		actionRow.Visible = true
		Motion.tween(box, 0.2, { Position = UDim2.new(0.5, 0, 1, 260) })
	end
	if not o then
		return
	end
	if offerOn then
		offerAt = os.clock()
	end
	offerLeft = o.left
	offerHome.Text = string.format("Keep %s of the %s aboard", Theme.number(o.home), Theme.number(o.full))
	offerNext.Text = if o.nextIn > 0
		then string.format("%s %s out", NEXT[o.next] or NEXT.home, Theme.clock(o.nextIn))
		else "All of it, if you get it home"
	if o.next == "home" and o.nextIn > 0 then
		offerNext.Text = string.format("Keep it all: way home in %s", Theme.clock(o.nextIn))
	end
	Motion.tween(
		offerFuse,
		0.5,
		{ Size = UDim2.fromScale(math.clamp(offerLeft / 14, 0, 1), 1) },
		Enum.EasingStyle.Linear
	)
end

local function buildDial(): Frame
	local d = Theme.frame(root, {
		Name = "LastBeats",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(330, 330),
		ZIndex = 18,
		Visible = false,
	})
	dial = d
	for i = 1, 10 do
		local a = (i - 1) / 10 * math.pi * 2 - math.pi / 2
		wedges[i] = Theme.panel(d, "block", if i % 2 == 0 then C.saffron else C.coral, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(a) * 132, 0.5, math.sin(a) * 132),
			Size = UDim2.fromOffset(84, 54),
			Rotation = math.deg(a) + 90,
			ZIndex = 18,
			Visible = false,
		})
	end
	dialNum = Theme.letter(d, "10", 150, C.cream, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 20,
	}, 11, 9)
	return d
end

local function beats(left: number?)
	local n = if left then math.ceil(left) else 0
	local on = left ~= nil and n >= 1 and n <= 10
	local d = dial
	if not on then
		if d and d.Visible then
			d.Visible = false
			dialLast = 0
		end
		return
	end
	local dialFrame = dial or buildDial()
	if not dialFrame.Visible then
		dialFrame.Visible = true
		dialLast = 0
	end
	if n == dialLast then
		return
	end
	dialLast = n
	dialNum.Text = tostring(n)
	Motion.pop(dialNum, 2.4)
	for i, w in wedges do
		local want = i <= 11 - n
		if want and not w.Visible then
			w.Visible = true
			Motion.scaleOf(w).Scale = 2.2
			Motion.spring(Motion.scaleOf(w), { Scale = 1 }, 6, 0.6)
		elseif not want then
			w.Visible = false
		end
	end
	Motion.shake(0.08 + (10 - n) * 0.02)
	Sfx.play("drum", { pitch = 0.8 + (10 - n) * 0.035, vol = 0.7 + (10 - n) * 0.05 })
end

export type Hooks = {
	send: (string, any?) -> (),
	setSteer: (number, number) -> (),
	fire: () -> (),
	grapple: () -> (),
	helm: () -> (),
}
function VoyageHud.create(canvas: Frame, hooks: Hooks)
	send = hooks.send
	root = Theme.frame(canvas, { Name = "Voyage", Size = UDim2.fromScale(1, 1), Visible = false })
	buildStrip()
	buildHull()
	buildLoot()
	buildActions()
	action("haul", 1, "E", "Haul it in", C.saffron, function()
		send("salvage")
	end)
	action("grapple", 2, "G", "Swing across", C.sky, hooks.grapple)
	action("strike", 3, "LMB", "Slash", C.coral, function()
		send("strike")
	end)
	action("breach", 4, "B", "Breach pod", C.indigo, function()
		send("breach")
	end)
	action("helm", 5, "R", "Take the helm", C.leaf, hooks.helm)
	buildReticle()
	Screen.onLayout(function()
		-- on a phone the offer sits between the hull bar and the cargo box
		if offerBox then
			Motion.scaleOf(offerBox).Scale = if Screen.compact() then 0.86 else 1
		end
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		if touch and not touchRoot then
			buildTouch(hooks.setSteer, hooks.fire, hooks.grapple)
		end
		if touchRoot then
			touchRoot.Visible = touch
		end
		if Screen.compact() then
			strip.Position = UDim2.new(0.5, 0, 0, 10)
			-- a thumb-sized tag beside the steering pad, not under it
			autoTag.Size = UDim2.fromOffset(250, 92)
			autoTag.Position = UDim2.new(0, 306, 1, -214)
			local label = autoTag:FindFirstChild("Label", true)
			if label and label:IsA("TextLabel") then
				label.TextSize = 28
			end
		end
	end)
end

local function marker(id: string, icon: string): Mark
	local m: Mark? = markers[id]
	if not m then
		local f = Theme.frame(strip, {
			Name = id,
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(70, 84),
			ZIndex = 4,
		})
		local new: Mark = {
			frame = f,
			icon = Theme.icon(
				f,
				icon,
				50,
				{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04) }
			),
			dist = Theme.text(f, "", 18, C.ink, {
				Position = UDim2.fromOffset(-20, 53),
				Size = UDim2.fromOffset(110, 22),
				TextXAlignment = Enum.TextXAlignment.Center,
			}),
			x = 0,
			at = 0,
			half = 25,
			minor = false,
			fresh = true,
		}
		markers[id] = new
		Motion.enter(f, 0.2, 5, 0.5)
		return new
	end
	return m
end

local function place(
	id: string,
	icon: string,
	from: Vector3,
	yaw: number,
	at: Vector3,
	seen: { [string]: boolean },
	minor: boolean?
)
	local d = at - from
	local rel = math.atan2(-d.X, -d.Z) - yaw
	rel = (rel + math.pi) % (math.pi * 2) - math.pi
	local m = marker(id, icon)
	local goal = math.clamp(-rel / math.rad(105), -1, 1)
	m.x = if m.fresh then goal else m.x + (goal - m.x) * 0.25
	if m.fresh then
		m.fresh = false
		m.at = goal
	end
	m.dist.Text = tostring(math.floor(math.sqrt(d.X * d.X + d.Z * d.Z) / 5) * 5)
	m.minor = minor == true
	seen[id] = true
end

-- Marks never sit on each other: the important one stays on its true bearing, the rest slide aside.
local function rank(id: string): number
	return if id == "wreck"
		then 1
		elseif id == "beacon" then 2
		elseif id == "tower" then 3
		elseif id:sub(1, 3) == "foe" then 4
		else 5
end

local function untangle(seen: { [string]: boolean })
	local list: { { id: string, m: Mark } } = {}
	for id in seen do
		table.insert(list, { id = id, m = markers[id] })
	end
	table.sort(list, function(a: { id: string, m: Mark }, b: { id: string, m: Mark }): boolean
		local ra, rb = rank(a.id), rank(b.id)
		if ra ~= rb then
			return ra < rb
		elseif a.m.minor ~= b.m.minor then
			return b.m.minor
		end
		return a.id < b.id
	end)
	local unit = STRIP * 0.445
	local set: { Mark } = {}
	for _, it in list do
		local m = it.m
		local pinned = math.abs(m.x) > 0.97
		local px = if m.minor or pinned then 28 else 50
		m.icon.Size = UDim2.fromOffset(px, px)
		m.icon.Position = UDim2.new(0.5, 0, 0.04, (50 - px) / 2)
		m.half = px / 2
		m.frame.ZIndex = if px < 50 then 3 else 4
		local function free(x: number): boolean
			if math.abs(x) > 1.001 then
				return false
			end
			for _, o in set do
				if math.abs(o.at - x) * unit < math.max(42, o.half + m.half + 5) - 0.5 then
					return false
				end
			end
			return true
		end
		local best: number? = if free(m.x) then m.x else nil
		if not best then
			local cost = math.huge
			for _, o in set do
				local gap = math.max(42, o.half + m.half + 5) / unit
				for _, x in { o.at - gap, o.at + gap } do
					-- the side it is already on is a little cheaper, so it does not flicker across
					local c = math.abs(x - m.x) + math.abs(x - m.at) * 0.4
					if c < cost and free(x) then
						best, cost = x, c
					end
				end
			end
		end
		m.frame.Visible = best ~= nil
		if best then
			m.at = best
			-- no easing here: a mark still on its way would slide across the others
			m.frame.Position = UDim2.new(0.5 + best * 0.445, -3, 0, 2)
			-- a number needs more room than its icon
			local clear = not m.minor and (not pinned or rank(it.id) <= 2)
			for _, o in set do
				if o.dist.Visible and math.abs(o.at - m.at) * unit < 60 then
					clear = false
				end
			end
			m.dist.Visible = clear
			table.insert(set, m)
		end
	end
end

-- A crate keeps its own mark while the nearest three change places.
local crateIds: { [BasePart]: string } = setmetatable({}, { __mode = "k" }) :: any
local crateCount = 0
local function crateId(p: BasePart): string
	local id = crateIds[p]
	if not id then
		crateCount += 1
		id = "crate" .. crateCount
		crateIds[p] = id
	end
	return id
end

local lastTarget: Model? = nil
local wreckLeft = false
local compassAt = 0
local lastPips = -1
local lastBallLevel = -1
local cachedUiScale: UIScale? = nil
local cachedScaleParent: Instance? = nil
function VoyageHud.step(s: Sense)
	if not shown then
		return
	end
	local now = os.clock()
	-- reticle
	if reticle.Visible ~= s.aiming then
		reticle.Visible = s.aiming
	end
	if s.aiming then
		local m = UserInputService:GetMouseLocation()
		local parent = root.Parent
		if parent ~= cachedScaleParent then
			cachedScaleParent = parent
			cachedUiScale = if parent then parent:FindFirstChildOfClass("UIScale") else nil
		end
		local f = if cachedUiScale then cachedUiScale.Scale else 1
		reticle.Position = UDim2.fromOffset((m.X - root.AbsolutePosition.X) / f, (m.Y - root.AbsolutePosition.Y) / f)
		local t = math.clamp((now - reloadAt) / reloadFor, 0, 1)
		local n = if t >= 1 then 0 else math.ceil(t * 8)
		if n ~= lastPips then
			lastPips = n
			for i, p in pips do
				p.Visible = i <= n
			end
		end
		local ballLevel = math.floor(t * #balls)
		if ballLevel ~= lastBallLevel then
			lastBallLevel = ballLevel
			for i, b in balls do
				b.ImageTransparency = if i <= ballLevel then 0 else 0.72
			end
		end
		if t >= 1 and not loaded then
			loaded = true
			Motion.pop(reticle, 1.4)
			Sfx.play("ui_click", { pitch = 0.7, vol = 0.6 })
		end
		if s.target ~= lastTarget then
			lastTarget = s.target
			reticle.ImageColor3 = if s.target then C.coral else C.cream
			Motion.pop(reticle, 0.8)
		end
	end
	-- Throttle compass tag scans, crate sorting and untangle to 10 Hz.
	if now < compassAt then
		return
	end
	compassAt = now + 0.1
	local seen: { [string]: boolean } = {}
	-- nearest things worth steering at
	local crates: { { p: BasePart, d: number } } = {}
	for _, tag in { "Crate", "Flotsam" } do
		for _, c in CollectionService:GetTagged(tag) do
			if c:IsA("BasePart") and c:IsDescendantOf(workspace) then
				local d = (c.Position - s.pos) * Vector3.new(1, 0, 1)
				if d.Magnitude < 1600 then
					table.insert(crates, { p = c, d = d.Magnitude })
				end
			end
		end
	end
	table.sort(crates, function(a: { p: BasePart, d: number }, b: { p: BasePart, d: number }): boolean
		return a.d < b.d
	end)
	for i = 1, math.min(3, #crates) do
		place(crateId(crates[i].p), "crate", s.pos, s.yaw, crates[i].p.Position, seen, i > 1)
	end
	for _, b in CollectionService:GetTagged("Beacon") do
		if b:IsA("BasePart") and (b.Position - s.pos).Magnitude < 4000 then
			place("beacon", "beacon", s.pos, s.yaw, b.Position, seen)
		end
	end
	for _, b in CollectionService:GetTagged("OwnWreck") do
		if b:IsA("BasePart") and wreckLeft and (b.Position - s.pos).Magnitude < 4000 then
			place("wreck", "walker", s.pos, s.yaw, b.Position, seen)
		end
	end
	for _, b in CollectionService:GetTagged("SignalTower") do
		if offerOn and b:IsA("BasePart") and (b.Position - s.pos).Magnitude < 1500 then
			place("tower", "beacon", s.pos, s.yaw, b.Position, seen)
		end
	end
	local ships = workspace:FindFirstChild("Ships")
	if ships then
		local n = 0
		for _, m in ships:GetChildren() do
			if
				m:IsA("Model")
				and m ~= s.ship
				and m:GetAttribute("Team") == "raider"
				and not m:GetAttribute("Sinking")
			then
				local deck = m:FindFirstChild("Deck")
				if deck and deck:IsA("BasePart") and (deck.Position - s.pos).Magnitude < 700 and n < 3 then
					n += 1
					place("foe" .. n, "skull", s.pos, s.yaw, deck.Position, seen)
				end
			end
		end
	end
	untangle(seen)
	for id, m in markers do
		if not seen[id] then
			m.frame:Destroy()
			markers[id] = nil
		end
	end
end

function VoyageHud.fired(reload: number)
	reloadAt = os.clock()
	reloadFor = math.max(0.3, reload)
	loaded = false
	Motion.impulse(Motion.scaleOf(reticle), "Scale", 9, 5, 0.4)
end

-- Guns loaded on the spot, the reward for slipping a volley.
function VoyageHud.ready()
	reloadFor = 0.05
end

function VoyageHud.hurt()
	Motion.impulse(hullBox, "Rotation", math.random(-1, 1) * 40 + 20, 4, 0.3)
end

local beaconWas = false
function VoyageHud.update(v: any, guns: number)
	setBalls(guns)
	local frac = math.clamp(v.hull / math.max(1, v.maxHull), 0, 1)
	if v.hull ~= hullLast then
		if hullLast > v.hull then
			Motion.pop(hullNum, 1)
		end
		hullLast = v.hull
		hullNum.Text = tostring(v.hull)
		Motion.spring(hullFill, { Size = UDim2.fromScale(frac, 1) }, 5, 0.8)
		task.delay(0.35, function()
			Motion.tween(hullGhost, 0.5, { Size = UDim2.fromScale(frac, 1) })
		end)
		hullFill.BackgroundColor3 = if frac < 0.3 then C.plum else C.coral
	end
	Theme.tint(autoTag, if v.autopilot then C.sky else C.paper)
	local loot = v.cargoScrap or 0
	if loot ~= lootLast then
		Motion.count(lootNum, lootLast, loot, 0.6, Theme.number)
		if loot > lootLast then
			Motion.pop(lootNum, 1.6)
			Sfx.play("crate", { vol = 0.8 })
			Sfx.play("coin")
		end
		lootLast = loot
	end
	stack(if loot <= 0 then 0 else math.min(10, math.ceil(math.sqrt(loot / 22))))
	local relics = v.cargoRelics or 0
	relicIcon.Visible = relics > 0
	relicNum.Text = if relics > 0 then tostring(relics) else ""
	local plate = timer:FindFirstChild("Plate") :: ImageLabel
	VoyageHud.stormy = v.storm == true
	if v.storm and not v.beaconOpen then
		timerText.Text = Theme.clock(v.beaconAt or 0)
		timerSub.Text = "in the storm"
		plate.ImageColor3 = C.plum
	elseif v.beaconOpen then
		timerText.Text = Theme.clock(v.beaconCountdown or 0)
		timerSub.Text = "hold the ring"
		plate.ImageColor3 = C.leaf
	else
		-- always the nearest thing worth waiting for
		local m = v.milestone
		timerText.Text = Theme.clock(m.left)
		timerSub.Text = if m.kind == "tower"
			then "signal tower"
			elseif m.kind == "caravan" then "fat caravan"
			else "way home"
		plate.ImageColor3 = if m.kind == "caravan" then C.saffron else C.sky
	end
	wreckLeft = v.wreckLeft == true
	showOffer(v.offer)
	beats(if v.beaconOpen and v.holding then v.beaconCountdown else nil)
	if v.beaconOpen ~= beaconWas then
		beaconWas = v.beaconOpen
		Motion.pop(timer, 2)
		Motion.pop(timerIcon, 2)
	end
end

function VoyageHud.show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	root.Visible = on
	UserInputService.MouseIconEnabled = true
	if on then
		hullLast = -1
		lootLast = 0
		lootNum.Text = "0"
		stack(0)
		offerOn = false
		Caption.quiet = false
		if offerBox then
			offerBox.Position = UDim2.new(0.5, 0, 1, 260)
		end
		if dial then
			dial.Visible = false
		end
		for i, o in { strip, hullBox, lootBox, timer } :: { GuiObject } do
			Motion.scaleOf(o).Scale = 0
			task.delay(0.1 + i * 0.07, function()
				Motion.enter(o, 0.3, 4, 0.55)
			end)
		end
	end
end

return VoyageHud
