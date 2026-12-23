--!strict
-- Hud: what you see while you play. A felt strip with the hall clock, your friends and the brass keys; a
-- stuffed heart that beats faster when he is near; sewn-on buttons; a shelf of shapes to borrow.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Kit = Client.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Paint = require(Kit.Paint)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Felt = require(script.Parent.Felt)
local Toy = require(script.Parent.Toy)

local Hud = {}

local RGB = Color3.fromRGB
local V2 = Vector2.new
local off, scl = UDim2.fromOffset, UDim2.fromScale

export type Friend = { id: string, name: string, kind: string, boxed: boolean, me: boolean }
export type Shelf = { kind: string, name: string }
export type View = {
	phase: string,
	left: number,
	total: number,
	mapName: string,
	keys: number,
	keysTotal: number,
	friends: { Friend },
	hunter: boolean,
	playing: boolean,
	boxed: boolean,
	kind: string,
	kindName: string,
	hearts: number,
	locked: boolean,
	hidden: boolean,
	danger: number,
	pulse: number, -- how loud your heart is; under 0.45 nobody hears it
	sneeze: number,
	ability: string,
	abilityIcon: string,
	cool: number,
	coolLeft: number,
	coins: number,
	level: number,
	xp: number,
	nextUp: string,
	shelf: { Shelf },
	aimed: number,
	context: string?,
	contextIcon: string?,
	channel: number,
	channelText: string,
	lightsIn: number,
	lightsOut: boolean,
}

export type Actions = {
	context: () -> (),
	lock: () -> (),
	ability: () -> (),
	taunt: () -> (),
	menu: () -> (),
	pick: (number) -> (),
	pinch: () -> (),
	tag: () -> (),
}

local gui: ScreenGui
local root: Frame
local scale: UIScale
local shown = false

local function touch(): boolean
	if not UserInputService.TouchEnabled then
		return false
	end
	local last = UserInputService:GetLastInputType()
	-- a phone-sized screen always gets thumb buttons, even with a keyboard on the side: the desk row does not fit it
	return not UserInputService.KeyboardEnabled
		or last == Enum.UserInputType.Touch
		or (last ~= Enum.UserInputType.Gamepad1 and Screen.compact())
end
Hud.touch = touch
local function pad(): boolean
	return UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1
end

-- ---------------------------------------------------------------- clock strip
local strip: Frame
local dial: Frame
local hand: ImageLabel
local timeText: TextLabel
local beads: { Frame } = {}
local friendRow: Frame
local keyRow: Frame
local keyFills: { { hold: Frame, fill: Frame, done: boolean } } = {}
local friendSlots: { [string]: { frame: Frame, kind: string, boxed: boolean, view: ViewportFrame?, cross: TextLabel } } =
	{}

local function buildStrip()
	strip = Felt.box(root, "Strip", off(700, 66), UDim2.new(0.5, 0, 0, 12), V2(0.5, 0))
	Felt.cloth(strip, 700, 66, Felt.Plum, { radius = 24 })
	friendRow = Felt.box(strip, "Friends", off(270, 66), off(14, 0))
	local fl = Instance.new("UIListLayout")
	fl.FillDirection = Enum.FillDirection.Horizontal
	fl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	fl.VerticalAlignment = Enum.VerticalAlignment.Center
	fl.Padding = UDim.new(0, 4)
	fl.SortOrder = Enum.SortOrder.Name
	fl.Parent = friendRow
	keyRow = Felt.box(strip, "Keys", off(270, 66), UDim2.new(1, -14, 0, 0), V2(1, 0))
	local kl = fl:Clone()
	kl.Padding = UDim.new(0, 6)
	kl.Parent = keyRow

	dial = Felt.box(strip, "Dial", off(118, 118), UDim2.new(0.5, 0, 0, 52), V2(0.5, 0.5))
	dial.ZIndex = 5
	local face: any = Instance.new("ImageLabel")
	face.Size = scl(1.12, 1.12)
	face.Position = scl(0.5, 0.5)
	face.AnchorPoint = V2(0.5, 0.5)
	face.Parent = dial
	Felt.picture("dial", 180, 180, face, function(px, py)
		local x, y = (px - 90) / 80, (py - 88) / 80
		local r = math.sqrt(x * x + y * y)
		if r > 1 then
			local s = 1 - (math.sqrt(x * x + ((py - 95) / 80) ^ 2) - 0.96) / 0.13
			return 0, 0, 0, if s > 0 then math.min(1, s) ^ 2 * 0.5 else 0
		end
		local nx, ny = if r > 0 then x / r else 0, if r > 0 then y / r else 0
		if r > 0.8 then
			local k = 0.94 + (nx * 0.4 + ny * 0.9) * math.cos((r - 0.8) / 0.2 * math.pi) * 0.34
			k += Paint.fbm(math.atan2(y, x) * 2, r * 14, 2, 2) * 0.24
			return 0.72 * k, 0.36 * k, 0.24 * k, math.clamp((1 - r) * 70, 0, 1)
		end
		local shade = 1 - math.clamp((r - 0.62) / 0.18, 0, 1) * 0.16 - (if y < -0.4 then 0.05 else 0)
		-- a sleeping face, faint, like the clock in the hall
		for s = -1, 1, 2 do
			local ex, ey = x - s * 0.3, y + 0.02
			local lash = math.abs(math.sqrt(ex * ex + ey * ey) - 0.13)
			if lash < 0.022 and ey > 0 then
				return 0.76, 0.5, 0.36, 1
			end
		end
		return 1 * shade, 0.88 * shade, 0.62 * shade, 1
	end)
	for i = 1, 12 do
		local a = math.rad(i * 30)
		local b = Instance.new("Frame")
		b.Size = off(8, 8)
		b.AnchorPoint = V2(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5 + math.sin(a) * 0.445, 0.49 - math.cos(a) * 0.445)
		b.BorderSizePixel = 0
		b.ZIndex = 3
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = b
		b.Parent = dial
		beads[i] = b
	end
	hand = Instance.new("ImageLabel")
	hand.Name = "Hand"
	hand.Size = scl(1, 1)
	hand.Position = scl(0.5, 0.49)
	hand.AnchorPoint = V2(0.5, 0.5)
	hand.ZIndex = 4
	hand.Parent = dial
	Felt.picture("hand", 128, 128, hand, function(px, py)
		local x, y = px - 64, py - 64
		local w = if y < 0 then 3 + math.clamp(1 - math.abs(y + 30) / 12, 0, 1) * 4 else 3
		if y > -44 and y < 6 then
			local tip = math.clamp((y + 44) / 10, 0, 1)
			local d = math.abs(x) - w * tip
			if d < 1 then
				return 0.36, 0.2, 0.44, math.clamp(1 - d, 0, 1)
			end
		end
		local d = math.sqrt(x * x + y * y) - 7
		return 0.36, 0.2, 0.44, math.clamp(-d, 0, 1)
	end)
	local tag = Felt.box(dial, "Tag", off(112, 40), UDim2.new(0.5, 0, 1, 12), V2(0.5, 0.5))
	tag.ZIndex = 6
	Felt.cloth(tag, 112, 40, Felt.Cream, { radius = 14, shadow = 5, stitch = Felt.Coral })
	timeText = Felt.text(tag, "0:00", 30, Felt.Ink, { font = Felt.Display, size = UDim2.new(1, 0, 1, -1) })
end

local function setKeys(done: number, total: number)
	if #keyFills ~= total then
		for _, k in keyFills do
			k.hold:Destroy()
		end
		keyFills = {}
		for i = 1, total do
			local hold = Felt.box(keyRow, "K" .. i, off(44, 55))
			Felt.key(hold, 44, true)
			local clip = Felt.box(hold, "Fill", scl(1, 0), scl(0, 1), V2(0, 1))
			clip.ClipsDescendants = true
			local k = Felt.key(clip, 44, false)
			k.AnchorPoint = V2(0, 1)
			k.Position = scl(0, 1)
			keyFills[i] = { hold = hold, fill = clip, done = false }
		end
	end
	for i, k in keyFills do
		local now = i <= done
		if now ~= k.done then
			k.done = now
			if now then
				Motion.spring(k.fill, { Size = scl(1, 1) }, 2.2, 0.7)
				Motion.pop(k.hold, 0.5)
			else
				k.fill.Size = scl(1, 0)
			end
		end
	end
end
function Hud.keyPart(index: number, part: number)
	local k = keyFills[index]
	if k and not k.done then
		k.fill.Size = scl(1, part)
	end
end

local function setFriends(list: { Friend }, hunter: boolean)
	local seen: { [string]: boolean } = {}
	for i, f in list do
		seen[f.id] = true
		local slot = friendSlots[f.id]
		local kind = if hunter then "?" else f.kind
		if not slot then
			local frame = Felt.box(friendRow, "F" .. i, off(60, 60))
			local ring: any = Instance.new("Frame")
			ring.Size = off(54, 54)
			ring.Position = scl(0.5, 0.5)
			ring.AnchorPoint = V2(0.5, 0.5)
			ring.BackgroundColor3 = if f.me then Felt.Butter else Felt.Night
			ring.BackgroundTransparency = if f.me then 0.1 else 0.45
			ring.BorderSizePixel = 0
			ring.ZIndex = 1
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = ring
			ring.Parent = frame
			local cross = Icons.make(frame, "lock-closed", 24, Felt.Coral)
			cross.AnchorPoint = V2(0.5, 0.5)
			cross.Position = scl(0.78, 0.76)
			cross.ZIndex = 6
			cross.Visible = false
			local st = Instance.new("UIStroke")
			st.Color = Felt.Night
			st.Thickness = 2.5
			st.Parent = cross
			local made = { frame = frame, kind = "", boxed = false, view = nil :: ViewportFrame?, cross = cross }
			friendSlots[f.id] = made
			slot = made
			Motion.enter(frame, 0.4)
		end
		if slot.kind ~= kind then
			slot.kind = kind
			if slot.view then
				slot.view:Destroy()
				slot.view = nil
			end
			local old = slot.frame:FindFirstChild("Guess")
			if old then
				old:Destroy()
			end
			if kind == "?" or kind == "" then
				local q = Icons.make(slot.frame, "cube-question-mark", 30, Felt.Lavender)
				q.Name = "Guess"
				q.AnchorPoint = V2(0.5, 0.5)
				q.Position = scl(0.5, 0.5)
				q.ZIndex = 3
			else
				local v = Toy.show(slot.frame, kind, { yaw = 18, zoom = 1.05 })
				if v then
					v.Size = off(56, 56)
					v.Position = off(2, 2)
					v.ZIndex = 3
					slot.view = v
				end
			end
			Motion.pop(slot.frame, 0.4)
		end
		if slot.boxed ~= f.boxed then
			slot.boxed = f.boxed
			if f.boxed then
				Sfx.play("boxed")
			end
			slot.cross.Visible = f.boxed
			if slot.view then
				slot.view.ImageColor3 = if f.boxed then RGB(110, 90, 130) else Color3.new(1, 1, 1)
			end
			Motion.pop(slot.frame, 0.7)
		end
	end
	for id, slot in friendSlots do
		if not seen[id] then
			slot.frame:Destroy()
			friendSlots[id] = nil
		end
	end
end

-- ---------------------------------------------------------------- heart corner
local me: Frame
local heart: ImageLabel
local heartScale: UIScale
local heartEyes: { Frame } = {}
local nameText: TextLabel
local hintText: TextLabel
local lives: { ImageLabel } = {}
local lifeOn: { boolean } = {}
local bpmClock = 0
local vignette: ImageLabel

local function buildMe()
	me = Felt.box(root, "Me", off(390, 92), UDim2.new(0, 22, 1, -22), V2(0, 1))
	local cloth = Felt.box(me, "Cloth", off(330, 84), off(58, 4))
	Felt.cloth(cloth, 330, 84, Felt.Plum, { radius = 24 })
	nameText = Felt.text(cloth, "", 32, Felt.Cream, {
		font = Felt.Display,
		x = Enum.TextXAlignment.Left,
		position = off(60, 8),
		size = off(184, 36),
		fit = true,
	})
	hintText = Felt.text(cloth, "", 29, RGB(232, 222, 252), {
		x = Enum.TextXAlignment.Left,
		position = off(60, 43),
		size = off(260, 34),
		fit = true,
	})
	for i = 1, 2 do
		local h = Felt.heart(cloth, 32, Felt.Coral)
		h.AnchorPoint = V2(0.5, 0.5)
		h.Position = off(330 - 26 - (2 - i) * 33, 27)
		h.ZIndex = 3
		lives[i] = h
		lifeOn[i] = true
	end
	local hold = Felt.box(me, "Beat", off(112, 112), off(52, 40), V2(0.5, 0.5))
	hold.ZIndex = 4
	heart = Felt.heart(hold, 112, Felt.Coral)
	heart.AnchorPoint = V2(0.5, 0.5)
	heart.Position = scl(0.5, 0.5)
	heartScale = Motion.scaleOf(heart)
	for i = -1, 1, 2 do
		-- it is a creature too
		local e = Instance.new("Frame")
		e.Name = "Eye"
		e.Size = scl(0.075, 0.115)
		e.Position = scl(0.5 + i * 0.115, 0.44)
		e.AnchorPoint = V2(0.5, 0.5)
		e.BackgroundColor3 = Felt.Night
		e.BorderSizePixel = 0
		e.ZIndex = 5
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = e
		e.Parent = heart
		table.insert(heartEyes, e)
	end
end

-- ---------------------------------------------------------------- buttons
type Act = { sewn: Felt.Sewn, hold: Frame, cap: Frame?, label: TextLabel, key: string, padKey: string }
local acts: { [string]: Act } = {}
local actRow: Frame

local function addAct(
	name: string,
	size: number,
	color: Color3,
	icon: string,
	key: string,
	padKey: string,
	fn: () -> ()
)
	local hold = Felt.box(actRow, name, off(size, size))
	local s = Felt.sewn(hold, name .. "Button", size, color, icon, fn)
	s.button.AnchorPoint = V2(0.5, 0.5)
	s.button.Position = scl(0.5, 0.5)
	local cap = Felt.cap(hold, key, 30)
	cap.AnchorPoint = V2(0.5, 0.5)
	cap.Position = scl(0.5, 0)
	local label = Felt.text(hold, "", 30, Felt.Cream, {
		outline = Felt.Night,
		thick = 3,
		size = off(140, 32),
		position = UDim2.new(0.5, 0, 1, 14),
		anchor = V2(0.5, 0.5),
		z = 6,
	})
	acts[name] = { sewn = s, hold = hold, cap = cap, label = label, key = key, padKey = padKey }
end

-- ---------------------------------------------------------------- purse
local purse: Frame
local coinText: TextLabel
local xpSeam: Felt.Seam
local coinIcon: ImageLabel
local coinsShown = -1
local bookHold: Frame
local slips: Frame

local function buildPurse(actions: Actions)
	purse = Felt.box(root, "Purse", off(206, 66), UDim2.new(1, -112, 0, 12), V2(1, 0))
	Felt.cloth(purse, 206, 66, Felt.Plum, { radius = 24 })
	coinIcon = Felt.coin(purse, 50)
	coinIcon.AnchorPoint = V2(0.5, 0.5)
	coinIcon.Position = off(32, 32)
	coinIcon.ZIndex = 4
	coinText = Felt.text(purse, "0", 36, Felt.Butter, {
		font = Felt.Display,
		x = Enum.TextXAlignment.Left,
		position = off(64, 4),
		size = off(130, 38),
		fit = true,
	})
	xpSeam = Felt.seam(purse, 124, 13, Felt.Mint, RGB(42, 28, 70))
	xpSeam.frame.Position = off(66, 43)
	bookHold = Felt.box(root, "Book", off(74, 74), UDim2.new(1, -20, 0, 8), V2(1, 0))
	local s = Felt.sewn(bookHold, "BookButton", 74, Felt.Berry, "book-open", actions.menu)
	s.button.AnchorPoint = V2(0.5, 0.5)
	s.button.Position = scl(0.5, 0.5)
	local cap = Felt.cap(bookHold, "B", 28)
	cap.AnchorPoint = V2(0.5, 0.5)
	cap.Position = UDim2.new(0, 6, 1, -8)
	acts.Book = {
		sewn = s,
		hold = bookHold,
		cap = cap,
		label = Felt.text(bookHold, "", 18, Felt.Cream),
		key = "B",
		padKey = "+",
	}
	slips = Felt.box(root, "Slips", off(400, 300), UDim2.new(1, -20, 0, 96), V2(1, 0))
	local l = Instance.new("UIListLayout")
	l.HorizontalAlignment = Enum.HorizontalAlignment.Right
	l.Padding = UDim.new(0, 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = slips
end

-- ---------------------------------------------------------------- shelf
local shelf: Frame
local shelfSlots: { { hold: ImageButton, view: ViewportFrame?, kind: string, cap: Frame, name: TextLabel } } = {}
local shelfOn = false
local SLOT = 92

local function buildShelf(actions: Actions)
	shelf = Felt.box(root, "Shelf", off(5 * SLOT + 40, 128), UDim2.new(0.5, 0, 1, 170), V2(0.5, 1))
	local w = 5 * SLOT + 40
	local board = Felt.box(shelf, "Board", off(w, 30), off(0, 76))
	Felt.cloth(board, w, 30, RGB(168, 104, 74), {
		look = "wood",
		stitch = false,
		radius = 9,
		planks = 1,
		grain = 0.8,
		color2 = RGB(120, 66, 60),
		bevel = 0.5,
	})
	for i = -1, 1, 2 do
		local bracket = Felt.box(shelf, "Bracket", off(26, 26), UDim2.new(0.5, i * (w / 2 - 44), 0, 112), V2(0.5, 0.5))
		bracket.ZIndex = -1
		Felt.coin(bracket, 26)
	end
	for i = 1, 5 do
		local b = Instance.new("ImageButton")
		b.Name = "Slot" .. i
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.Size = off(SLOT, 108)
		b.Position = off(20 + (i - 1) * SLOT, -4)
		b.Visible = false
		b.ZIndex = 3
		b.Parent = shelf
		local cap = Felt.cap(b, tostring(i), 28)
		cap.AnchorPoint = V2(0.5, 0.5)
		cap.Position = off(SLOT / 2, 96)
		local name = Felt.text(b, "", 27, Felt.Cream, {
			outline = Felt.Night,
			size = off(SLOT + 60, 30),
			position = off(SLOT / 2, -12),
			anchor = V2(0.5, 0.5),
		})
		name.Visible = false
		Motion.button(b, {
			down = 0.9,
			hover = 1.12,
			onHover = function()
				Sfx.play("hover")
			end,
		})
		b.MouseEnter:Connect(function()
			name.Visible = true
		end)
		b.MouseLeave:Connect(function()
			name.Visible = false
		end)
		b.Activated:Connect(function()
			actions.pick(i)
		end)
		shelfSlots[i] = { hold = b, view = nil, kind = "", cap = cap, name = name }
	end
end

-- on a phone it stands clear of the big thumb button and its name
local function shelfSpot(y: number): UDim2
	return UDim2.new(0.5, if Screen.compact() then -74 else 0, 1, y)
end

local function setShelf(list: { Shelf }, aimed: number)
	local on = #list > 0
	if on ~= shelfOn then
		shelfOn = on
		if on then
			Motion.spring(shelf, { Position = shelfSpot(-6) }, 3.4, 0.7)
		else
			Motion.tween(shelf, 0.18, { Position = shelfSpot(170) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end
	for i, slot in shelfSlots do
		local item = list[i]
		if item and slot.kind ~= item.kind then
			slot.kind = item.kind
			slot.name.Text = item.name
			if slot.view then
				slot.view:Destroy()
			end
			slot.view = Toy.show(slot.hold, item.kind, { yaw = 20, pitch = 10, zoom = 1.02 })
			if slot.view then
				slot.view.Size = off(84, 84)
				slot.view.Position = off((SLOT - 84) / 2, 2)
			end
			slot.hold.Visible = true
			Motion.enter(slot.hold, 0.5)
		elseif not item and slot.kind ~= "" and on then
			slot.kind = ""
			slot.hold.Visible = false
			if slot.view then
				slot.view:Destroy()
				slot.view = nil
			end
		end
		if slot.view then
			slot.view.ImageColor3 = if aimed == i then Color3.new(1, 1, 1) else RGB(214, 200, 222)
		end
		local s = slot.view
		if s then
			local goal = if aimed == i then off(96, 96) else off(84, 84)
			if s.Size ~= goal then
				s.Size = goal
				s.Position = off((SLOT - goal.X.Offset) / 2, if aimed == i then -10 else 2)
			end
		end
	end
end

-- ---------------------------------------------------------------- centre bits
local sneezeCard: Frame
local sneezeSeam: Felt.Seam
local sneezeOn = false
local sneezeNose: TextLabel
local channelCard: Frame
local channelSeam: Felt.Seam
local channelText: TextLabel
local channelKey: ImageLabel
local channelOn = false

local function buildCentre(actions: Actions)
	sneezeCard = Felt.box(root, "Sneeze", off(420, 96), UDim2.new(0.5, 0, 1, -170), V2(0.5, 1))
	sneezeCard.Visible = false
	Felt.cloth(
		sneezeCard,
		420,
		96,
		Felt.Paper,
		{ look = "paper", stitch = false, radius = 10, shape = "torn", wear = 0.5 }
	)
	sneezeNose = Icons.make(sneezeCard, "nose", 46, Felt.Berry)
	sneezeNose.AnchorPoint = V2(0.5, 0.5)
	sneezeNose.Position = off(50, 48)
	sneezeNose.ZIndex = 3
	Felt.text(sneezeCard, "Don't sneeze! Pinch your nose", 29, Felt.Ink, {
		font = Felt.Hand,
		x = Enum.TextXAlignment.Left,
		position = off(90, 12),
		size = off(300, 30),
	})
	sneezeSeam = Felt.seam(sneezeCard, 236, 20, Felt.Coral, RGB(190, 160, 150))
	sneezeSeam.frame.Position = off(90, 52)
	local pinch = Instance.new("TextButton")
	pinch.Name = "Pinch"
	pinch.Text = ""
	pinch.BackgroundTransparency = 1
	pinch.Size = scl(1, 1)
	pinch.ZIndex = 8
	pinch.Parent = sneezeCard
	pinch.Activated:Connect(function()
		actions.pinch()
	end)
	local cap = Felt.cap(sneezeCard, "Z", 38)
	cap.AnchorPoint = V2(0.5, 0.5)
	cap.Position = off(366, 62)

	channelCard = Felt.box(root, "Channel", off(340, 82), UDim2.new(0.5, 0, 1, -170), V2(0.5, 1))
	channelCard.Visible = false
	Felt.cloth(channelCard, 340, 82, Felt.Plum, { radius = 24 })
	channelKey = Felt.key(channelCard, 52, false)
	channelKey.AnchorPoint = V2(0.5, 0.5)
	channelKey.Position = off(46, 42)
	channelKey.ZIndex = 3
	channelText = Felt.text(channelCard, "", 29, Felt.Cream, {
		font = Felt.Display,
		x = Enum.TextXAlignment.Left,
		position = off(88, 12),
		size = off(236, 30),
		fit = true,
	})
	channelSeam = Felt.seam(channelCard, 230, 18, Felt.Honey)
	channelSeam.frame.Position = off(88, 48)
end

-- ---------------------------------------------------------------- ribbons, slips, coins
local ribbonHold: Frame
local ribbonTurn = 0
local pending: { { text: string, color: Color3, sub: string?, hold: number? } } = {}
local ribbonBusy = false

local function nextRibbon()
	if ribbonBusy then
		return
	end
	local item = table.remove(pending, 1)
	if not item then
		return
	end
	ribbonBusy = true
	ribbonTurn += 1
	local w = if #item.text > 26 then 760 elseif #item.text > 14 then 600 else 440
	local f = Felt.box(ribbonHold, "Ribbon", off(w, 84), scl(0.5, 0), V2(0.5, 0))
	Felt.ribbon(f, w, 84, item.color)
	Felt.text(f, item.text, 36, Felt.Cream, {
		font = Felt.Display,
		size = UDim2.new(1, -130, 1, -14),
		position = off(65, 4),
		fit = true,
		outline = item.color:Lerp(Felt.Night, 0.6),
		thick = 2,
	})
	if item.sub then
		-- a paper slip pinned under the ribbon
		local wide = math.clamp(#item.sub * 14 + 64, 200, w)
		local s = Felt.box(f, "Sub", off(wide, 54), UDim2.new(0.5, 0, 1, 22), V2(0.5, 0.5))
		s.ZIndex = 0
		Felt.cloth(s, wide, 54, Felt.Paper, { look = "paper", stitch = false, shape = "torn", wear = 0.35, shadow = 4 })
		Felt.text(s, item.sub, 31, Felt.Ink, { font = Felt.Hand, size = scl(1, 1), fit = true, z = 3 })
	end
	local sc = Motion.scaleOf(f)
	sc.Scale = 0.3
	f.Rotation = -4
	Motion.spring(sc, { Scale = 1 }, 4.4, 0.55)
	Motion.spring(f, { Rotation = 0 }, 3, 0.35)
	Sfx.play("page")
	task.delay(item.hold or (if #pending > 0 then 1.5 else 2.3), function()
		Motion.tween(sc, 0.16, { Scale = 0.2 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.17)
		f:Destroy()
		ribbonBusy = false
		nextRibbon()
	end)
end
function Hud.ribboned(): boolean
	return ribbonBusy
end
function Hud.announce(text: string, color: Color3?, sub: string?, hold: number?)
	if #pending > 2 then
		table.remove(pending, 1)
	end
	table.insert(pending, { text = text, color = color or Felt.Violet, sub = sub, hold = hold })
	nextRibbon()
end

local slipCount = 0
function Hud.slip(text: string, icon: string?, color: Color3?)
	slipCount += 1
	local kids: { Frame } = {}
	for _, c in slips:GetChildren() do
		if c:IsA("Frame") then
			table.insert(kids, c)
		end
	end
	if #kids >= 3 then
		kids[1]:Destroy()
	end
	local w = 380
	local wide = #text > (if icon then 25 else 29)
	local h = if wide then 86 else 54
	local hold = Felt.box(slips, "Slip", off(w, h))
	hold.LayoutOrder = slipCount
	local f = Felt.box(hold, "Paper", scl(1, 1), off(430, 0))
	Felt.cloth(f, w, h, Felt.Paper, { look = "paper", stitch = false, shape = "torn", wear = 0.35, shadow = 6 })
	local x = 14
	if icon then
		local m = Icons.make(f, icon, 26, color or Felt.Berry)
		m.AnchorPoint = V2(0.5, 0.5)
		m.Position = UDim2.new(0, 28, 0.5, 0)
		m.ZIndex = 3
		x = 48
	end
	Felt.text(f, text, 31, Felt.Ink, {
		x = Enum.TextXAlignment.Left,
		wrap = true,
		position = off(x, 4),
		size = UDim2.new(1, -x - 24, 1, -8),
		fit = true,
	})
	f.Rotation = 3
	Motion.spring(f, { Position = off(0, 0), Rotation = (slipCount % 3 - 1) * 0.8 }, 3.4, 0.7)
	task.delay(4.2, function()
		if f.Parent then
			Motion.tween(f, 0.18, { Position = off(450, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.2)
			hold:Destroy()
		end
	end)
end

-- Coin buttons hop out of the middle of the screen and into the purse.
function Hud.flyCoins(count: number, from: Vector2?)
	local s = scale.Scale
	local start = from or (Screen.viewport() * V2(0.5, 0.56))
	for i = 1, math.clamp(count, 1, 9) do
		task.delay(i * 0.045, function()
			local c = Felt.coin(root, 34)
			c.ZIndex = 20
			c.AnchorPoint = V2(0.5, 0.5)
			local p0 = start / s
			local target = (coinIcon.AbsolutePosition + coinIcon.AbsoluteSize / 2 - root.AbsolutePosition) / s
			local mid = p0 + V2(math.random(-130, 130), math.random(-170, -50))
			local t0 = os.clock()
			local link: RBXScriptConnection
			link = RunService.RenderStepped:Connect(function()
				local k = (os.clock() - t0) / 0.62
				if k >= 1 or not c.Parent then
					link:Disconnect()
					c:Destroy()
					Sfx.play("coin")
					Motion.pop(coinIcon, 0.45)
					return
				end
				local e = k * k * (3 - 2 * k)
				local p = p0:Lerp(mid, e):Lerp(mid:Lerp(target, e), e)
				c.Position = off(p.X, p.Y)
				c.Rotation = k * 300
			end)
		end)
	end
end

-- ---------------------------------------------------------------- frame by frame
local last: { [string]: any } = {}
local function changed(key: string, value: any): boolean
	if last[key] ~= value then
		last[key] = value
		return true
	end
	return false
end

local beat = 0
-- the sneeze card takes the shelf's place, so neither ever covers the other
local cinema = false
local function sneezeSpot(): UDim2
	return UDim2.new(0.5, 0, 1, if channelOn then -134 else -26)
end
local function stripSpot(): UDim2
	local compact = Screen.compact()
	return UDim2.new(0.5, if compact then -64 else 0, 0, if cinema then -190 elseif compact then 6 else 12)
end
local function purseSpot(): UDim2
	local compact = Screen.compact()
	return UDim2.new(1, if compact then -66 else -112, 0, if cinema then -140 elseif compact then 6 else 12)
end
function Hud.cinema(on: boolean)
	cinema = on
end

function Hud.step(v: View, dt: number)
	if not shown then
		return
	end
	-- clock
	if changed("time", Felt.clock(v.left)) then
		timeText.Text = Felt.clock(v.left)
		local rush = v.left <= 10 and v.left > 0
		if rush then
			Motion.pop(timeText, 0.5)
			Sfx.play(if math.ceil(v.left) % 2 == 0 then "tick" else "tock")
		end
		if changed("rush", rush) then
			timeText.TextColor3 = if rush then Felt.Berry else Felt.Ink
		end
	end
	local part = if v.total > 0 then math.clamp(v.left / v.total, 0, 1) else 0
	local rot = 360 * (1 - part)
	if changed("handRot", math.floor(rot * 5)) then
		hand.Rotation = rot
	end
	local lit = math.ceil(part * 12)
	if changed("lit", lit) or changed("beadPhase", v.phase) then
		local on = if v.phase == "Hunt" then Felt.Coral elseif v.phase == "Hide" then Felt.Mint else Felt.Lavender
		for i, b in beads do
			local alive = i > 12 - lit
			b.BackgroundColor3 = if alive then on else RGB(110, 62, 60)
			b.Size = if alive then off(10, 10) else off(6, 6)
		end
	end
	if changed("tag", v.phase) then
		Motion.pop(dial, 0.5)
	end
	setKeys(v.keys, v.keysTotal)
	setFriends(v.friends, v.hunter)

	-- heart
	local nowClock = os.clock()
	bpmClock += dt * (0.75 + v.danger * 1.7)
	if bpmClock >= 1 then
		bpmClock = 0
		beat = 1
		if v.pulse > 0.45 and v.playing then
			Sfx.play("heart", { vol = 0.25 + v.pulse * 0.9, pitch = 1 + v.pulse * 0.2 })
		end
	end
	beat = math.max(0, beat - dt * 5.5)
	local second = math.max(0, 1 - math.abs(bpmClock - 0.2) * 14)
	heartScale.Scale = 0.94 + (beat * beat * 0.16 + second * 0.07) * (0.6 + v.danger)
	if v.danger > 0.01 then
		heart.Rotation = math.sin(nowClock * 26) * v.danger * 3.2
	elseif heart.Rotation ~= 0 then
		heart.Rotation = 0
	end
	local mood = if v.boxed then 4 elseif v.danger > 0.6 then 3 elseif v.danger > 0.2 then 2 else 1
	if changed("mood", mood) then
		Felt.dyeHeart(heart, ({ Felt.Coral, RGB(244, 96, 92), RGB(222, 54, 80), RGB(128, 112, 164) })[mood])
	end
	local wide = if v.danger > 0.6 then 1.5 elseif v.locked then 0.35 else 1
	local blink = nowClock % 3.4 < 0.12
	local eyeKey = wide * 10 + (if blink then 1 else 0)
	if changed("heartEyes", eyeKey) then
		local sz = scl(0.075 * (if wide > 1 then 1.25 else 1), 0.115 * wide * (if blink then 0.1 else 1))
		for _, e in heartEyes do
			e.Size = sz
		end
	end
	local vig = 1 - math.clamp(v.danger * 0.75 + beat * v.danger * 0.25, 0, 1) * 0.8
	if changed("vig", math.floor(vig * 200)) then
		vignette.ImageTransparency = vig
	end
	local title = if v.hunter then "The Collector" elseif v.kindName == "" then "Backstage" else v.kindName
	if changed("name", title) then
		nameText.Text = title
		Motion.pop(nameText, 0.25)
	end
	local hint = if v.boxed
		then "Rattle so a friend finds you"
		elseif v.hunter then "Bonk anything that breathes"
		elseif not v.playing then "Try on any shape you like"
		elseif v.sneeze > 0.05 then "Pinch that nose!"
		elseif v.locked and v.danger > 0.3 then "Not a sound..."
		elseif v.locked then "Still as furniture"
		elseif v.danger > 0.45 then "Freeze! He looks for movement"
		elseif v.phase == "Hide" then "Pick a shape, find a spot"
		else "Wind the brass keys"
	if changed("hint", hint) then
		hintText.Text = hint
	end
	local showLives = not v.hunter and v.playing
	local livesVisChanged = changed("showLives", showLives)
	for i, h in lives do
		local on = v.hearts >= i
		if livesVisChanged then
			h.Visible = showLives
		end
		if lifeOn[i] ~= on then
			lifeOn[i] = on
			Felt.dyeHeart(h, if on then Felt.Coral else RGB(66, 46, 92))
			Motion.pop(h, 1)
			Motion.shake(0.4)
		end
	end

	-- buttons
	local usePad, useTouch = pad(), touch()
	local device = if useTouch then "touch" elseif usePad then "pad" else "keys"
	if changed("device", device) then
		for _, a in acts do
			local cap = a.cap
			if cap then
				cap.Visible = not useTouch
				local t = cap:FindFirstChild("Text")
				if t and t:IsA("TextLabel") then
					t.Text = if usePad then a.padKey else a.key
				end
			end
		end
		for _, s in shelfSlots do
			s.cap.Visible = device == "keys"
		end
		Hud.layout()
	end
	local freeze = acts.Freeze
	local showFreeze = not v.hunter and not v.boxed and v.playing
	if changed("showFreeze", showFreeze) then
		freeze.hold.Visible = showFreeze
	end
	if changed("locked", v.locked) then
		freeze.sewn.set(if v.locked then Felt.Butter else Felt.Leaf)
		local mark = freeze.sewn.icon
		if mark then
			Icons.set(mark, if v.locked then "lock-closed" else "hand-grip")
		end
		freeze.label.Text = if v.locked then "Let go" else "Freeze"
	end
	local trick = acts.Trick
	local showTrick = v.playing and not v.boxed
	if changed("showTrick", showTrick) then
		trick.hold.Visible = showTrick
	end
	if changed("coolQ", math.floor(v.cool * 100)) then
		trick.sewn.cool(v.cool)
	end
	if changed("trick", v.ability) then
		trick.label.Text = v.ability
		if trick.sewn.icon then
			Icons.set(trick.sewn.icon, v.abilityIcon)
		end
	end
	if changed("ready", v.cool <= 0) and v.cool <= 0 and v.playing then
		Motion.pop(trick.hold, 0.6)
		Sfx.play("cooldown")
	end
	local showTaunt = v.playing and not v.hunter
	if changed("showTaunt", showTaunt) then
		acts.Taunt.hold.Visible = showTaunt
	end
	if changed("tauntName", v.boxed) then
		acts.Taunt.label.Text = if v.boxed then "Rattle" else "Taunt"
	end
	local ctx = acts.Context
	local showCtx = if v.hunter then v.playing else (useTouch and v.context ~= nil)
	if changed("showCtx", showCtx) then
		ctx.hold.Visible = showCtx
	end
	if showCtx and changed("ctx", v.context or if v.hunter then "Bonk" else "") then
		ctx.label.Text = v.context or if v.hunter then "Bonk" else ""
		if ctx.sewn.icon and v.contextIcon then
			Icons.set(ctx.sewn.icon, v.contextIcon)
		end
	end

	-- purse
	if changed("coins", v.coins) then
		if coinsShown < 0 then
			coinText.Text = Felt.commas(v.coins)
		else
			Motion.count(coinText, coinsShown, v.coins, 0.7, Felt.commas)
		end
		coinsShown = v.coins
	end
	if changed("xp", math.floor(v.xp * 200)) then
		xpSeam.set(v.xp)
	end

	-- a toy about to sneeze needs one thing only: the shelf goes away until the nose is calm
	local wantSneeze = v.sneeze > 0.02
	setShelf(if wantSneeze then {} else v.shelf, v.aimed)
	if wantSneeze ~= sneezeOn then
		sneezeOn = wantSneeze
		sneezeCard.Visible = true
		if wantSneeze then
			Motion.enter(sneezeCard, 0.7)
		else
			sneezeCard.Visible = false
		end
	end
	if sneezeOn then
		sneezeSeam.set(v.sneeze, true)
		sneezeNose.Rotation = math.sin(os.clock() * 34) * v.sneeze * 12
		sneezeCard.Rotation = math.sin(os.clock() * 40) * math.max(0, v.sneeze - 0.5) * 2
	end
	local wantChannel = v.channel >= 0
	if wantChannel ~= channelOn then
		channelOn = wantChannel
		channelCard.Visible = wantChannel
		if wantChannel then
			channelSeam.set(0, true)
			channelText.Text = v.channelText
			Motion.enter(channelCard, 0.7)
		end
	end
	if channelOn then
		channelSeam.set(v.channel, true)
		channelKey.Rotation = v.channel * 720
	end
	if changed("sneezeSpot", tostring(sneezeSpot())) then
		Motion.spring(sneezeCard, { Position = sneezeSpot() }, 3.4, 0.7)
	end
	if changed("cinema", cinema) then
		Motion.spring(actRow, { Position = off(0, if cinema then 220 else 0) }, 3, 0.8)
		Motion.spring(strip, { Position = stripSpot() }, 3, 0.8)
		Motion.spring(purse, { Position = purseSpot() }, 3, 0.8)
		ribbonHold.Visible = not cinema
		if not Screen.compact() then
			Motion.spring(me, { Position = UDim2.new(0, 22, 1, if cinema then 160 else -22) }, 3, 0.8)
		end
	end
	local low = channelOn or sneezeOn
	if changed("low", low) then
		ribbonHold.Position = UDim2.new(0.5, 0, 0, if Screen.compact() then 118 else 156)
	end
end

-- on a phone the thumb owns the bottom corner, so the badge hangs under the Roblox buttons
local function meSpot(): UDim2
	return if Screen.compact() and touch() then off(10, 70) else UDim2.new(0, 22, 1, -22)
end

function Hud.layout()
	local k = scale.Scale
	local compact = Screen.compact()
	root.Size = scl(1 / k, 1 / k)
	local t = touch()
	Motion.scaleOf(strip).Scale = if compact then 0.56 else 1
	-- a slide that is still under way must end at the new place, not the old one
	Motion.spring(strip, { Position = stripSpot() }, 6, 1)
	Motion.scaleOf(purse).Scale = if compact then 0.68 else 1
	-- the desk size would lie across the middle of a phone
	Motion.scaleOf(slips).Scale = if compact then 0.7 else 1
	Motion.spring(purse, { Position = purseSpot() }, 6, 1)
	bookHold.Size = if compact then off(58, 58) else off(74, 74)
	bookHold.Position = UDim2.new(1, if compact then -2 else -20, 0, if compact then 2 else 8)
	acts.Book.sewn.button.Size = if compact then off(58, 58) else off(87, 87)
	Motion.scaleOf(me).Scale = if compact then 0.62 else 1
	me.Position = meSpot()
	me.AnchorPoint = if compact and t then V2(0, 0) else V2(0, 1)
	Motion.scaleOf(shelf).Scale = if compact then 0.72 else 1
	Motion.scaleOf(slips).Scale = if compact then 0.7 else 1
	slips.Position = UDim2.new(1, -20, 0, if compact then 62 else 96)
	ribbonHold.Position = UDim2.new(0.5, 0, 0, if compact then 92 else 156)
	Motion.scaleOf(ribbonHold).Scale = if compact then 0.62 else 1
	Motion.scaleOf(sneezeCard).Scale = if compact then 0.74 else 1
	Motion.scaleOf(channelCard).Scale = if compact then 0.74 else 1
	sneezeCard.Position = sneezeSpot()
	channelCard.Position = UDim2.new(0.5, 0, 1, if compact then -108 else -158)
	-- buttons: a row on a desk, an arc round the thumb on a phone
	if t then
		local base = if compact then 0.92 else 1.15
		local spots: { [string]: Vector2 } = {
			Context = V2(-204, -90),
			Freeze = V2(-60, -190),
			Trick = V2(-160, -186),
			Taunt = V2(-66, -272),
		}
		for name, p in spots do
			local a = acts[name]
			a.hold.AnchorPoint = V2(0.5, 0.5)
			a.hold.Position = UDim2.new(1, p.X * base, 1, p.Y * base)
			a.label.Visible = name == "Context"
		end
	else
		local x = -64
		for _, name in { "Context", "Trick", "Freeze", "Taunt" } do
			local a = acts[name]
			a.hold.AnchorPoint = V2(0.5, 0.5)
			a.hold.Position = UDim2.new(1, x, 1, -72)
			a.label.Visible = true
			if name ~= "Context" or last.hunterRow then
				x -= 108
			end
		end
	end
end

function Hud.show(on: boolean)
	if shown == on then
		return
	end
	shown = on
	gui.Enabled = on
	if on then
		-- the window may have become a phone while the title was up
		Hud.layout()
		for i, o in { strip, purse, bookHold, me, actRow } do
			local home = if o == strip then stripSpot() elseif o == purse then purseSpot() else o.Position
			local from = if i <= 3 then -140 else 160
			o.Position = home + off(0, from)
			task.delay(i * 0.06, function()
				-- the screen may have changed shape since: spring to where it belongs now
				local now = if o == me
					then meSpot()
					elseif o == strip then stripSpot()
					elseif o == purse then purseSpot()
					else home
				Motion.spring(o, { Position = now }, 2.8, 0.7)
			end)
		end
	end
end

function Hud.shown(): boolean
	return shown
end
function Hud.setHunterRow(on: boolean)
	if last.hunterRow ~= on then
		last.hunterRow = on
		Hud.layout()
	end
end
function Hud.fade(on: boolean)
	gui.Enabled = shown and not on
end

function Hud.mount(actions: Actions)
	local bleed = Screen.layer("HeartEdge", 1, true)
	vignette = Instance.new("ImageLabel")
	vignette.Size = scl(1, 1)
	vignette.ImageTransparency = 1
	vignette.Parent = bleed
	Felt.picture("edge", 160, 90, vignette, function(x, y)
		local dx, dy = (x - 80) / 80, (y - 45) / 45
		local d = math.sqrt(dx * dx * 0.8 + dy * dy * 0.75)
		local k = math.clamp((d - 0.62) / 0.62, 0, 1)
		return 0.36, 0.04, 0.2, k * k * 0.95
	end)
	gui = Screen.layer("Hud", 5)
	gui.Enabled = false
	root = Felt.box(gui, "Root", scl(1, 1))
	scale = Instance.new("UIScale")
	scale.Parent = root
	buildStrip()
	buildMe()
	actRow = Felt.box(root, "Acts", scl(1, 1))
	addAct("Context", 84, Felt.Coral, "hammer-code", "E", "X", function()
		if last.hunterRow then
			actions.tag()
		else
			actions.context()
		end
	end)
	addAct("Trick", 78, Felt.Violet, "tag-sparkle", "F", "Y", actions.ability)
	addAct("Freeze", 78, Felt.Leaf, "hand-grip", "Q", "B", actions.lock)
	addAct("Taunt", 66, Felt.Honey, "music-note", "T", "R1", actions.taunt)
	buildPurse(actions)
	buildShelf(actions)
	buildCentre(actions)
	ribbonHold = Felt.box(root, "Ribbons", off(800, 100), UDim2.new(0.5, 0, 0, 156), V2(0.5, 0))
	ribbonHold.ZIndex = 9
	Screen.onLayout(function()
		scale.Scale = Screen.scale()
		if shown then
			Hud.layout()
		end
	end)
	Hud.layout()
end

return Hud
