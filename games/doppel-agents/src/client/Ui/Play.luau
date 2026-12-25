--!strict
-- Everything on screen while you play: a watching eye, one manila folder with your orders, your gadgets,
-- a note pinned to the thing you can touch, and a paper arrow to where you are going.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Sim.Looks)
local Suspicion = require(ReplicatedStorage.Shared.Sim.Suspicion)
local Kit = script.Parent.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Stage = require(Kit.Stage)
local Cast = require(script.Parent.Parent.Cast)
local Tailor = require(script.Parent.Parent.Tailor)
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)
local MaskOff = require(script.Parent.MaskOff)
local Photograph = require(script.Parent.Photograph)
local Sounds = require(script.Parent.Sounds)
local Trail = require(script.Parent.Trail)
local You = require(script.Parent.You)

local Play = {}

export type Callbacks = {
	onAction: () -> (),
	onSprintToggle: (active: boolean) -> (),
	onGadget: (id: string) -> (),
	onLoud: () -> (),
	onMenu: () -> (),
}

local WHITE = Color3.new(1, 1, 1)
local CENTER = Enum.TextXAlignment.Center
local RoleNames: { [string]: string } = { guest = "GUEST", staff = "WAITER", security = "GUARD", vip = "PATRON" }
local GadgetIcons: { [string]: string } =
	{ tranq = "moon-with-stars", decoy = "two-people", tripwire = "triangle-exclamation", emp = "lightning-bolt" }
local GadgetNames: { [string]: string } =
	{ tranq = "SLEEP DART", decoy = "DECOY", tripwire = "TRIPWIRE", emp = "BLACKOUT" }

-- Points of a star with uneven teeth.
local function burst(cx: number, cy: number, inner: number, outer: number, teeth: number, seed: number): { number }
	local rng = Random.new(seed)
	local out = {}
	for i = 0, teeth * 2 - 1 do
		local a = i / (teeth * 2) * math.pi * 2 + rng:NextNumber(-0.05, 0.05)
		local r = if i % 2 == 0 then outer * rng:NextNumber(0.8, 1) else inner * rng:NextNumber(0.92, 1.04)
		table.insert(out, cx + math.cos(a) * r)
		table.insert(out, cy + math.sin(a) * r)
	end
	return out
end

-- An almond: the opening between two lids.
local function almond(cx: number, cy: number, w: number, up: number, down: number): { number }
	local out = {}
	for i = 0, 8 do
		local t = i / 8
		table.insert(out, cx - w + 2 * w * t)
		table.insert(out, cy - math.sin(t * math.pi) ^ 0.8 * up)
	end
	for i = 7, 1, -1 do
		local t = i / 8
		table.insert(out, cx - w + 2 * w * t)
		table.insert(out, cy + math.sin(t * math.pi) ^ 0.8 * down)
	end
	return out
end

local LIDS = 7
local function lidLayers(k: number): { Cut.Layer }
	local open = 5 + k / (LIDS - 1) * 41
	local hole = almond(110, 82, 76, open, open * 0.78)
	local layers: { Cut.Layer } = {}
	-- Lashes, longer as the eye opens.
	for i = 1, 7 do
		local t = i / 8
		local x = 110 - 76 + 152 * t
		local y = 82 - math.sin(t * math.pi) ^ 0.8 * open - 6
		local lean = (t - 0.5) * 34
		local long = 16 + open * 0.42
		table.insert(layers, {
			poly = { x - 8, y + 4, x + lean, y - long, x + 8, y + 4 },
			color = P.ink,
		})
	end
	table.insert(layers, {
		poly = almond(110, 82, 96, open + 17, open * 0.78 + 13),
		hole = hole,
		color = P.ink,
		shadow = 5,
	})
	table.insert(layers, {
		poly = almond(110, 82, 84, open + 7, open * 0.78 + 5),
		hole = hole,
		color = P.burgundy,
		grain = 1.6,
	})
	return layers
end

function Play.create(cb: Callbacks): any
	local touch = Cut.touch()
	local gui = Screen.layer("Play", 10)
	local bleed = Screen.layer("Danger", 6, true)
	local you = You.create(bleed)
	local pool = You.pool(bleed)
	local trail = Trail.create(bleed)
	local world = Screen.layer("Marks", 8, true)
	local splash = Screen.layer("Splash", 30, true)
	local all = { gui, bleed, world, splash }

	-- `big` enlarges a corner piece on a desktop, where people sit further from the glass.
	-- The second value lets the piece shrink into its corner while it has nothing new to say.
	local function corner(
		anchor: Vector2,
		x: number,
		y: number,
		w: number,
		h: number,
		small: number,
		big: number?
	): (Frame, (rest: number) -> ())
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.AnchorPoint = anchor
		f.Position = UDim2.new(anchor.X, x, anchor.Y, y)
		f.Size = UDim2.fromOffset(w, h)
		f.Parent = gui
		local s = Instance.new("UIScale")
		s.Name = "AutoScale"
		local rest = 1
		local function fit()
			s.Scale = Screen.scale() * (if Screen.compact() then small else big or 1) * rest
		end
		Screen.onLayout(fit)
		s.Parent = f
		return f, function(to: number)
			if math.abs(to - rest) > 0.002 then
				rest = to
				fit()
			end
		end
	end

	----------------------------------------------------------------- the eye
	local eye, restEye = corner(Vector2.new(0, 1), 14, -10, 400, 230, 0.62, 1.05)
	local sun = Cut.picture(eye, "eyeSun", 230, 230, {
		{ poly = burst(112, 112, 74, 106, 15, 4), color = WHITE, shadow = 5 },
	})
	sun.AnchorPoint = Vector2.new(0.5, 0.5)
	sun.Position = UDim2.fromOffset(112, 104)
	sun.ImageColor3 = P.teal
	local ball = Cut.picture(eye, "eyeBall", 170, 120, {
		{ oval = { 85, 60, 82, 57 }, color = P.wine, alpha = 0.25, ring = 9, grain = 0 },
		{ oval = { 85, 60, 82, 57 }, color = P.ivory },
	})
	ball.Position = UDim2.fromOffset(27, 44)
	local look = Cut.box(eye, 78, 78, 73, 64)
	local rays: { Cut.Layer } = { { oval = { 39, 39, 37, 37 }, color = WHITE, shadow = 2 } }
	for i = 0, 10 do
		local a = i / 11 * math.pi * 2
		local c, s = math.cos(a), math.sin(a)
		table.insert(rays, {
			poly = {
				39 + c * 35,
				39 + s * 35,
				39 - s * 6 + c * 12,
				39 + c * 6 + s * 12,
				39 + s * 6 + c * 12,
				39 - c * 6 + s * 12,
			},
			color = Color3.new(0.6, 0.6, 0.6),
			grain = 0,
		})
	end
	local iris = Cut.picture(look, "iris", 78, 78, rays)
	iris.ImageColor3 = P.teal
	local pupil = Cut.picture(look, "pupil", 40, 40, {
		{ oval = { 20, 20, 18, 18 }, color = P.ink },
		{ poly = { 22, 7, 30, 11, 26, 18 }, color = P.ivory, grain = 0 },
	})
	pupil.AnchorPoint = Vector2.new(0.5, 0.5)
	pupil.Position = UDim2.fromScale(0.5, 0.5)
	local lids: { ImageLabel } = {}
	for k = 0, LIDS - 1 do
		local l = Cut.picture(eye, "lid" .. k, 220, 160, lidLayers(k))
		l.Position = UDim2.fromOffset(2, 22)
		l.Visible = k == 1
		table.insert(lids, l)
	end
	local moodTag = Cut.scrap(eye, { w = 200, h = 46, color = P.ink, seed = 8, jag = 7 })
	moodTag.Position = UDim2.fromOffset(14, 178)
	moodTag.Rotation = -2.5
	local moodText = Cut.head(moodTag, "UNNOTICED", 25, P.ivory, { align = CENTER, h = 40 })
	-- What you are wearing, as a paper doll: the same outfit, small, on a card.
	local coat = Cut.scrap(eye, { w = 124, h = 178, color = P.ivory, seed = 21, jag = 5, shadow = 5 })
	coat.Name = "Doll"
	coat.AnchorPoint = Vector2.new(0.5, 0.5)
	coat.Position = UDim2.fromOffset(282, 138)
	coat.Rotation = 3
	local dollBack = Cut.box(coat, 104, 124, 8, 9)
	dollBack.BackgroundTransparency = 0
	dollBack.BackgroundColor3 = P.teal
	dollBack.BorderSizePixel = 0
	local coatText = Cut.head(coat, "GUEST", 24, P.ink, { y = 135, w = 120, h = 36, align = CENTER })
	local worn = ""
	local function doll()
		local me = Players.LocalPlayer.Character
		local code = if me then me:GetAttribute("Look") else nil
		local rare = if me then me:GetAttribute("Mutation") else nil
		if type(code) ~= "string" or code .. tostring(rare) == worn or not Tailor.ready then
			return
		end
		local mine = Looks.decode(code)
		if not mine then
			return
		end
		local first = worn == ""
		worn = code .. tostring(rare)
		local old = dollBack:FindFirstChild("Stage")
		if old then
			old:Destroy()
		end
		local model = Cast.portrait(mine, if type(rare) == "string" then rare else nil)
		local view = Stage.show(dollBack, model, { yaw = 196, pitch = 3, zoom = 1.25 })
		view.LightDirection = Vector3.new(0.5, -0.8, 0.9)
		model:Destroy()
		if not first then
			coat.Rotation = -14
			Motion.spring(coat, { Rotation = 3 }, 4, 0.4)
			Motion.pop(coat, 0.25)
		end
	end
	local wrong = Cut.scrap(eye, { w = 218, h = 58, color = P.ivory, seed = 9, jag = 5, shadow = 4 })
	Cut.stamp(wrong, "WRONG OUTFIT", 25, P.red, 204, 0).Position = UDim2.fromOffset(5, 5)
	wrong.Rotation = -6
	wrong.Position = UDim2.fromOffset(186, 2)
	wrong.Visible = false
	local hurt = Cut.scrap(eye, { w = 104, h = 48, color = P.red, seed = 5, jag = 6 })
	hurt.Position = UDim2.fromOffset(130, 2)
	hurt.Rotation = 6
	hurt.Visible = false
	Cut.icon(hurt, "heart", 26, P.ivory, 13, 8)
	local hurtText = Cut.head(hurt, "100", 28, P.ivory, { x = 46, h = 42 })

	----------------------------------------------------------------- the orders
	local top = Screen.topbar()
	local orders, restOrders = corner(Vector2.new(0, 0), 16, top.h + 6, 400, 200, 0.66, 1.08)
	local folderHold = Cut.box(orders, 400, 200)
	folderHold.Rotation = -1.6
	local folder = Cut.picture(folderHold, "folder", 400, 200, {
		{ poly = { 268, 6, 372, 3, 386, 38, 256, 38 }, color = P.manila, shadow = 3 },
		{ poly = { 24, 24, 361, 20, 365, 170, 20, 173 }, color = P.ivory, shadow = 2 },
		{ poly = { 7, 32, 388, 29, 384, 181, 190, 186, 4, 182 }, color = P.manila, shadow = 7, grain = 1.6 },
		{ poly = { 7, 32, 20, 32, 17, 182, 4, 182 }, color = Color3.fromRGB(180, 140, 82), grain = 1 },
	})
	folder.ZIndex = 1
	local clip = Cut.picture(folderHold, "clip", 34, 78, {
		{ oval = { 16, 20, 11, 15 }, color = P.night, ring = 3.4, shadow = 2 },
		{ poly = { 5, 18, 27, 18, 27, 58, 16, 70, 5, 58 }, color = P.night, ring = 3.4, shadow = 2 },
	}, 1.6)
	clip.Position = UDim2.fromOffset(38, -2)
	clip.ZIndex = 5
	clip.Rotation = 4
	local clockIcon = Cut.icon(folderHold, "clock", 20, P.wine, 276, 9)
	clockIcon.ZIndex = 4
	local clockText = Cut.head(folderHold, "6:00", 26, P.wine, { x = 302, y = 3, w = 74, h = 34 })
	clockText.ZIndex = 4
	local page = Cut.box(folderHold, 360, 140, 26, 40)
	page.ZIndex = 3
	-- Sizes hold for the card at rest, when it is a third smaller: 17 px on a laptop, 13 on a phone.
	local orderWord = Cut.typed(page, "YOUR ORDERS", 22, P.burgundy, { x = 52, y = -1, h = 27 })
	local orderTitle = Cut.head(page, "", 38, P.ink, { x = 0, y = 25, h = 46 })
	local orderLine = Cut.typed(page, "", 23, Color3.fromRGB(56, 34, 24), { x = 1, y = 70, h = 29 })
	local pips: { TextLabel } = {}
	for i = 1, 3 do
		local d = Cut.icon(page, "document", 28, P.burgundy, 1 + (i - 1) * 31, 102)
		table.insert(pips, d)
	end
	local pipText = Cut.typed(page, "", 22, P.burgundy, { x = 100, y = 103, h = 28 })
	local done = Cut.stamp(folderHold, "DONE", 34, P.red, 130, -9)
	done.Position = UDim2.fromOffset(290, 42)
	done.ZIndex = 6
	done.Visible = false

	----------------------------------------------------------------- the dossier tab
	local menuTab = Instance.new("ImageButton")
	menuTab.AnchorPoint = Vector2.new(1, 0)
	menuTab.Position = UDim2.new(1, 10, 0, 18)
	menuTab.Size = UDim2.fromOffset(252, 64)
	menuTab.AutoButtonColor = false
	menuTab.Name = "OpenDossier"
	Cut.fill(menuTab, "menuTab", 252, 64, {
		{ poly = { 18, 4, 250, 2, 250, 56, 11, 58, 2, 31 }, color = P.burgundy, shadow = 4 },
	})
	menuTab.Parent = gui
	Screen.autoScale(menuTab, 0.72)
	Cut.icon(menuTab, "folder", 32, P.ochre, 26, 14)
	Cut.head(menuTab, "DOSSIER", 30, P.ivory, { x = 66, h = 60 })
	if not touch then
		local k = Cut.key(menuTab, "TAB", 34)
		k.Position = UDim2.fromOffset(166, 13)
	end
	local badge = Cut.picture(menuTab, "badge", 34, 34, {
		{ poly = burst(16, 16, 10, 15, 9, 2), color = P.ochre, shadow = 2 },
	}, 1.6)
	badge.Position = UDim2.fromOffset(-10, -8)
	badge.Visible = false
	Cut.head(badge, "!", 22, P.ink, { align = CENTER, h = 31 })
	Motion.button(menuTab, {
		hover = 1.06,
		down = 0.95,
		onHover = function()
			Sfx.play("paperHover")
		end,
		onDown = function()
			Sfx.play("snap")
		end,
	})
	menuTab.Activated:Connect(function()
		cb.onMenu()
	end)

	----------------------------------------------------------------- gadgets
	local tray = corner(Vector2.new(1, 1), if touch then -120 else -14, -10, 560, 146, 0.68, 1.1)
	local trayList = Instance.new("UIListLayout")
	trayList.FillDirection = Enum.FillDirection.Horizontal
	trayList.HorizontalAlignment = Enum.HorizontalAlignment.Right
	trayList.VerticalAlignment = Enum.VerticalAlignment.Bottom
	trayList.Padding = UDim.new(0, 8)
	trayList.SortOrder = Enum.SortOrder.LayoutOrder
	trayList.Parent = tray

	type Card = {
		root: Frame,
		button: ImageButton,
		shade: Frame,
		number: TextLabel,
		icon: TextLabel,
		total: number,
		left: number,
		at: number,
	}
	local function card(
		order: number,
		name: string,
		icon: string,
		key: string,
		color: Color3,
		act: () -> (),
		seed: number
	): Card
		local root = Cut.box(tray, 112, 142)
		root.LayoutOrder = order
		root.Name = name
		local b = Instance.new("ImageButton")
		b.AutoButtonColor = false
		b.Name = "Use"
		b.Size = UDim2.fromOffset(112, 132)
		b.Position = UDim2.fromOffset(0, 8)
		b.Rotation = ((seed * 37) % 5 - 2) * 0.9
		Cut.fill(b, "card" .. seed .. color:ToHex(), 112, 132, {
			{ poly = Cut.outline(2, 2, 103, 121, seed, 6, 1), color = P.ivory, shadow = 5 },
			{ poly = Cut.outline(9, 9, 89, 84, seed + 9, 7, 1), color = color, grain = 1.4 },
		})
		b.Parent = root
		local i = Icons.make(b, icon, 56, P.ivory)
		i.Position = UDim2.fromOffset(26, 23)
		Cut.head(b, name, 21, P.ink, { y = 93, w = 108, h = 30, align = CENTER })
		local shade = Instance.new("Frame")
		shade.BorderSizePixel = 0
		shade.BackgroundColor3 = P.ink
		shade.BackgroundTransparency = 0.28
		shade.AnchorPoint = Vector2.new(0, 1)
		shade.Position = UDim2.fromOffset(13, 91)
		shade.Size = UDim2.fromOffset(80, 0)
		shade.Parent = b
		local number = Cut.head(b, "", 44, P.ivory, { x = 0, y = 24, w = 108, h = 54, align = CENTER })
		if not touch then
			local k = Cut.key(b, key, 30)
			k.Position = UDim2.fromOffset(-4, -8)
			k.Rotation = -5
		end
		local c: Card =
			{ root = root, button = b, shade = shade, number = number, icon = i, total = 1, left = 0, at = 0 }
		Motion.button(b, {
			hover = 1.08,
			down = 0.9,
			onHover = function()
				Sfx.play("paperHover")
			end,
			onDown = function()
				Sfx.play(if c.left > 0 then "deny" else "snap")
			end,
		})
		b.Activated:Connect(function()
			act()
		end)
		return c
	end
	local colors = { P.teal, P.burgundy, P.ochre, P.night }
	local cards: { [string]: Card } = {}
	for i, id in Config.GadgetOrder do
		local c = card(i, GadgetNames[id], GadgetIcons[id], tostring(i), colors[i], function()
			cb.onGadget(id)
		end, i + 2)
		c.root.Visible = i <= 2
		cards[id] = c
	end
	local accuse = card(8, "ACCUSE", "eye", "Q", P.burgundy, function()
		cb.onGadget("accuse")
	end, 8)
	accuse.root.Visible = true
	local pistol = card(9, "PISTOL", "crosshairs", "F", P.red, cb.onLoud, 9)
	pistol.root.Visible = false

	----------------------------------------------------------------- touch: run and act
	local actButton: ImageButton? = nil
	local actWord: TextLabel? = nil
	if touch then
		local function round(name: string, icon: string, color: Color3, x: number, y: number, size: number): ImageButton
			local b = Instance.new("ImageButton")
			b.Name = name
			b.AutoButtonColor = false
			b.AnchorPoint = Vector2.new(1, 1)
			b.Position = UDim2.new(1, x, 1, y)
			b.Size = UDim2.fromOffset(size, size)
			Cut.fill(b, "round" .. name, size, size, {
				{
					poly = burst(size / 2 - 2, size / 2 - 2, size * 0.42, size * 0.47, 11, #name),
					color = color,
					shadow = 4,
				},
			}, 2)
			b.Parent = gui
			local i = Icons.make(b, icon, size * 0.46, if color == P.ochre then P.ink else P.ivory)
			i.Position = UDim2.fromScale(0.25, 0.25)
			Motion.button(b, { down = 0.88 })
			return b
		end
		local act = round("Act", "hand-grip", P.ochre, -20, -112, 84)
		act.Visible = false
		act.Activated:Connect(function()
			cb.onAction()
		end)
		actButton = act
		-- What the hand will do, for when the note over the guest or desk is out of view.
		local word = Cut.scrap(act, { w = 104, h = 32, color = P.ink, seed = 52, jag = 5, cuts = 1, shadow = 3 })
		word.AnchorPoint = Vector2.new(0.5, 0)
		word.Position = UDim2.new(0.5, 0, 1, -14)
		word.ZIndex = 4
		actWord = Cut.head(word, "", 20, P.ivory, { w = 104, h = 30, align = CENTER })
		local run = round("Run", "person-running", P.burgundy, -112, -112, 66)
		local running = false
		run.Activated:Connect(function()
			running = not running
			run.ImageColor3 = if running then P.ochre else WHITE
			cb.onSprintToggle(running)
		end)
	end

	----------------------------------------------------------------- the note on the thing you can touch
	local note = Instance.new("BillboardGui")
	note.Name = "Note"
	note.Size = UDim2.fromOffset(360, 130)
	note.AlwaysOnTop = true
	note.LightInfluence = 0
	note.MaxDistance = 80
	note.ResetOnSpawn = false
	note.Enabled = false
	note.Active = true
	local anchor = Instance.new("Attachment")
	anchor.Parent = workspace.Terrain
	note.Adornee = anchor
	note.Parent = gui
	local noteCard = Cut.box(note, 330, 104)
	noteCard.AnchorPoint = Vector2.new(0.5, 0.5)
	noteCard.Position = UDim2.fromScale(0.5, 0.5)
	local noteScale = Screen.autoScale(noteCard, 0.72)
	local strip = Instance.new("ImageButton")
	strip.AutoButtonColor = false
	strip.Size = UDim2.fromOffset(330, 78)
	strip.Name = "Strip"
	Cut.fill(strip, "noteStrip", 330, 78, {
		{ poly = Cut.outline(2, 2, 320, 66, 12, 9, 2), color = P.ink, shadow = 5 },
	})
	strip.Parent = noteCard
	strip.Activated:Connect(function()
		cb.onAction()
	end)
	local fillClip = Instance.new("Frame")
	fillClip.BackgroundTransparency = 1
	fillClip.ClipsDescendants = true
	fillClip.Size = UDim2.fromOffset(0, 78)
	fillClip.Parent = strip
	local fillStrip = Cut.picture(fillClip, "noteFill", 330, 78, {
		{ poly = Cut.outline(2, 2, 320, 66, 12, 9, 2), color = P.burgundy },
	})
	fillStrip.ZIndex = 1
	local noteKey: GuiObject
	if touch then
		local i = Cut.icon(strip, "hand-grip", 40, P.ochre, 14, 16)
		noteKey = i
	else
		local k = Cut.key(strip, "E", 48)
		k.Position = UDim2.fromOffset(14, 11)
		noteKey = k
	end
	noteKey.ZIndex = 3
	local noteTitle = Cut.head(strip, "", 29, P.ivory, { x = 74, y = 5, w = 246, h = 36 })
	noteTitle.ZIndex = 3
	local noteHint = Cut.typed(strip, "", 19, P.ochre, { x = 75, y = 40, w = 240, h = 26 })
	noteHint.ZIndex = 3
	local noteShown = false
	local noteSoft = false
	local lastNoteOffset: Vector2? = nil
	local tail = Cut.picture(noteCard, "noteTail", 36, 30, {
		{ poly = { 3, 0, 31, 0, 14, 26 }, color = P.ink, shadow = 2 },
	})
	tail.Position = UDim2.fromOffset(146, 68)
	tail.ZIndex = 0

	----------------------------------------------------------------- the arrow
	local mark = Cut.box(world, 90, 116)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Visible = false
	Screen.autoScale(mark, 0.7)
	local arrow = Cut.picture(mark, "arrow", 66, 66, {
		{ poly = { 7, 8, 31, 17, 56, 6, 32, 60 }, color = P.ochre, shadow = 4 },
		{ poly = { 31, 17, 56, 6, 32, 60 }, color = Color3.fromRGB(188, 118, 30), alpha = 0.8 },
	}, 1.6)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromOffset(45, 40)
	local farTag = Cut.scrap(mark, { w = 156, h = 50, color = P.ivory, seed = 31, jag = 5, shadow = 4 })
	farTag.Position = UDim2.fromOffset(-33, 76)
	local far = Cut.head(farTag, "", 32, P.ink, { align = CENTER, h = 45 })
	local floorTag = Cut.scrap(mark, { w = 156, h = 44, color = P.ochre, seed = 32, jag = 5, shadow = 4 })
	floorTag.Position = UDim2.fromOffset(-33, 121)
	floorTag.Visible = false
	local floorWord = Cut.head(floorTag, "", 26, P.ink, { align = CENTER, h = 39 })

	----------------------------------------------------------------- jaws: the frame closes in when hunted
	local function teeth(flip: boolean, color: Color3, key: string): ImageLabel
		local rng = Random.new(if flip then 5 else 11)
		local pts = { 0, 0 }
		local y = 0
		while y < 300 do
			local step = rng:NextNumber(18, 40)
			table.insert(pts, rng:NextNumber(58, 118))
			table.insert(pts, math.min(300, y + step * 0.5))
			y += step
			table.insert(pts, rng:NextNumber(18, 34))
			table.insert(pts, math.min(300, y))
		end
		table.insert(pts, 0)
		table.insert(pts, 300)
		local i = Cut.picture(bleed, key, 130, 300, {
			{ poly = pts, color = color, shadow = 5, grain = 0.6 },
		}, 1.6)
		i.Size = UDim2.fromScale(0.13, 1.02)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Rotation = if flip then 180 else 0
		i.Position = UDim2.fromScale(if flip then 1.1 else -0.1, 0.5)
		return i
	end
	local jawL, jawR = teeth(false, P.ink, "teethL"), teeth(true, P.ink, "teethR")
	-- A shot bites in red from the side it came from.
	local biteL, biteR = teeth(false, P.red, "biteL"), teeth(true, P.red, "biteR")
	local function bite(from: Vector3)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local right = cam.CFrame:PointToObjectSpace(from).X > 0
		local b, out = if right then biteR else biteL, if right then 1.1 else -0.1
		b.Position = UDim2.fromScale(if right then 0.95 else 0.05, 0.5)
		Motion.tween(b, 0.45, { Position = UDim2.fromScale(out, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end

	----------------------------------------------------------------- telegrams
	local wires = Cut.box(gui, 620, 60)
	wires.AnchorPoint = Vector2.new(0.5, 0)
	wires.Position = UDim2.new(0.5, 0, 0, 16)
	Screen.autoScale(wires, 0.66)
	local wireQueue: { { text: string, icon: string, color: Color3 } } = {}
	local wireBusy = false
	-- Telegrams and headlines share one lane at the top: while a headline is up, telegrams wait.
	local laneFree = 0
	local wireNow: { item: any, strip: ImageLabel, at: number }? = nil
	local function nextWire()
		if wireBusy or os.clock() < laneFree then
			return
		end
		local item = table.remove(wireQueue, 1)
		if not item then
			return
		end
		wireBusy = true
		local w = math.clamp(96 + #item.text * 12, 260, 620)
		w = math.ceil(w / 40) * 40
		local strip2 = Cut.scrap(wires, { w = w, h = 56, color = P.ivory, seed = w, jag = 6, cuts = 2, res = 1 })
		strip2.Position = UDim2.fromOffset(310 - w / 2, -90)
		strip2.Rotation = -4
		local block = Cut.picture(strip2, "wireBlock", 52, 44, {
			{ poly = Cut.outline(1, 1, 48, 40, 6, 5, 1), color = WHITE },
		})
		block.Position = UDim2.fromOffset(6, 4)
		block.ImageColor3 = item.color
		Cut.icon(block, item.icon, 26, P.ivory, 12, 8)
		local text = Cut.typed(strip2, item.text, 21, P.ink, { x = 68, w = w - 80, h = 52 })
		text.MaxVisibleGraphemes = 0
		local mine = { item = item, strip = strip2, at = os.clock() }
		wireNow = mine
		Motion.spring(strip2, { Position = UDim2.fromOffset(310 - w / 2, 0), Rotation = -0.8 }, 4.5, 0.7)
		Sfx.play("paper")
		task.spawn(function()
			for n = 1, utf8.len(item.text) or #item.text do
				text.MaxVisibleGraphemes = n
				if n % 3 == 1 then
					Sfx.play("typed")
				end
				task.wait(0.014)
				if wireNow ~= mine then
					return
				end
			end
			text.MaxVisibleGraphemes = -1
			task.wait(if #wireQueue > 0 then 1.1 else 2.6)
			if wireNow ~= mine then
				return
			end
			wireNow = nil
			Motion.tween(strip2, 0.16, { Position = UDim2.fromOffset(310 - w / 2, -100), Rotation = 3 })
			task.wait(0.18)
			strip2:Destroy()
			wireBusy = false
			nextWire()
		end)
	end
	local function wire(text: string, icon: string, color: Color3)
		for _, w in wireQueue do
			if w.text == text then
				return
			end
		end
		if #wireQueue >= 3 then
			table.remove(wireQueue, 1)
		end
		table.insert(wireQueue, { text = text, icon = icon, color = color })
		nextWire()
	end

	local function clearLane(hold: number)
		laneFree = os.clock() + hold
		local now = wireNow
		if now then
			wireNow = nil
			wireBusy = false
			if os.clock() - now.at < 1.8 then
				table.insert(wireQueue, 1, now.item) -- nobody has read it yet
			end
			Motion.tween(now.strip, 0.12, { Position = now.strip.Position - UDim2.fromOffset(0, 100) })
			task.delay(0.14, function()
				now.strip:Destroy()
			end)
		end
		task.delay(hold + 0.05, nextWire)
	end

	----------------------------------------------------------------- title cards across the frame
	local bandBusy = 0
	local function band(big: string, small: string, back: Color3, inkColors: { Color3 }, hold: number)
		bandBusy += 1
		local mine = bandBusy
		clearLane(hold + 0.3)
		-- The dossier tab steps aside for the headline.
		Motion.tween(menuTab, 0.15, { Position = UDim2.new(1, 300, 0, 18) })
		for _, c in splash:GetChildren() do
			c:Destroy()
		end
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		-- It shoots in from the right, stops short of the orders and stays above the middle of the picture,
		-- where you and the next job are.
		local phone = Screen.compact()
		local k = Screen.scale() * (if phone then 0.46 else 1)
		local lane = 112 * k
		f.AnchorPoint = Vector2.new(1, 0.5)
		f.Position = UDim2.new(1.03, 0, 0, lane)
		f.Rotation = -1.6
		f.Parent = splash
		local s = Instance.new("UIScale")
		s.Scale = k
		s.Parent = f
		f.Size = UDim2.new(0.7 / k, 0, 0, 230)
		local function sheet(key: string, color: Color3, seed: number, h: number, y: number): ImageLabel
			local i = Cut.picture(f, key, 800, h, {
				{ poly = Cut.outline(10, 6, 830, h - 20, seed, 14, 5), color = WHITE, shadow = 5 },
			}, 1)
			i.ImageColor3 = color
			i.Size = UDim2.new(1, 0, 0, h)
			i.Position = UDim2.new(1.1, 0, 0, y)
			return i
		end
		local poster = back == P.ochre -- these letters stand on the world itself
		local under = sheet("bandB", if back == P.ink then P.burgundy else P.ink, 14, 172, 16)
		local over = sheet("bandA", back, 15, 144, 30)
		Motion.spring(over, { Position = UDim2.fromOffset(0, 30) }, 3.6, 0.85)
		Motion.spring(under, { Position = UDim2.fromOffset(0, 16) }, 2.8, 0.85)
		over.Visible = not poster
		under.Visible = not poster
		local word = Cut.words(f, big, if poster then 156 else 108, inkColors, #big + 3, 1.6)
		word.AnchorPoint = Vector2.new(0.5, 0.5)
		word.Position = UDim2.new(0.5, 0, 0, if poster then 100 else 94)
		word.ZIndex = 3
		local n = 0
		for _, c in word:GetChildren() do
			if c:IsA("ImageLabel") then
				n += 1
				c.ImageTransparency = 1
				local sc = Instance.new("UIScale")
				sc.Scale = 2.4
				sc.Parent = c
				task.delay(0.12 + n * 0.035, function()
					c.ImageTransparency = 0
					Motion.spring(sc, { Scale = 1 }, 7, 0.55)
				end)
			end
		end
		if small ~= "" then
			local sub = Cut.scrap(f, {
				w = if phone then 760 else 600,
				h = if phone then 56 else 44,
				color = if back == P.ivory then P.ink else P.ivory,
				seed = 77,
				jag = 6,
				cuts = 2,
			})
			sub.AnchorPoint = Vector2.new(0.5, 0)
			sub.Position = UDim2.new(0.5, 0, 0, if poster then 166 else 148)
			sub.ZIndex = 4
			sub.Rotation = 1.4
			local line = Cut.typed(
				sub,
				small,
				if phone then 30 else 22,
				if back == P.ivory then P.ivory else P.ink,
				{ align = CENTER, h = if phone then 50 else 39 }
			)
			line.ZIndex = 5
			local sc = Motion.scaleOf(sub)
			sc.Scale = 0
			task.delay(0.4, function()
				Motion.spring(sc, { Scale = 1 }, 6, 0.6)
			end)
		end
		task.delay(hold, function()
			if bandBusy ~= mine or not f.Parent then
				return
			end
			Motion.tween(menuTab, 0.3, { Position = UDim2.new(1, 10, 0, 18) })
			Motion.tween(over, 0.22, { Position = UDim2.new(1.1, 0, 0, 30) })
			Motion.tween(under, 0.28, { Position = UDim2.new(1.1, 0, 0, 16) })
			Motion.tween(f, 0.24, { Position = UDim2.new(1.9, 0, 0, lane) })
			task.wait(0.32)
			f:Destroy()
		end)
	end

	-- A page flies from the desk into the folder.
	local function fly(from: Vector2, icon: string)
		local doc = Cut.scrap(splash, { w = 64, h = 78, color = P.ivory, seed = 3, jag = 6 })
		doc.AnchorPoint = Vector2.new(0.5, 0.5)
		doc.Position = UDim2.fromOffset(from.X, from.Y)
		Cut.icon(doc, icon, 36, P.burgundy, 11, 17)
		local s = Motion.scaleOf(doc)
		s.Scale = 0.3
		Motion.spring(s, { Scale = 1.5 }, 6, 0.55)
		Motion.spring(doc, { Rotation = 14 }, 3, 0.6)
		task.delay(0.32, function()
			local goal = orders.AbsolutePosition + orders.AbsoluteSize * Vector2.new(0.3, 0.7)
			Motion.tween(
				doc,
				0.42,
				{ Position = UDim2.fromOffset(goal.X, goal.Y), Rotation = -20 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Motion.tween(s, 0.42, { Scale = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.43)
			doc:Destroy()
			Motion.pop(folderHold, 0.16)
			Sfx.play("stamp")
		end)
	end

	----------------------------------------------------------------- state
	local state: any = nil
	local headAt: Vector3? = nil -- your head on the screen
	local crown = 0 -- the lowest a paper may hang without lying on your head or its tag
	local function studPx(cam: Camera, depth: number): number
		return cam.ViewportSize.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / math.max(depth, 1)
	end
	local rank = 1
	local lastGoal = ""
	local lastIntel = 0
	local lastRole = ""
	local lastHeat = 0
	local mood = ""
	local shownLid = 1
	local goalPos: Vector3? = nil
	local viaPos: Vector3? = nil -- the doorway on the way there
	local visible = true
	local spin = 0
	local eyeAwake, ordersAwake = os.clock() + 8, os.clock() + 8 -- until when each corner stays full size
	local eyeSize, ordersSize = 1, 1
	local wasSafe = false
	local posing = false -- the picture is on screen: everything else keeps off it
	local photo = Photograph.create(function(on: boolean)
		posing = not on
		for _, g in { gui, world, splash } do
			g.Enabled = on and visible
		end
		note.Enabled = on and visible and noteShown
	end)
	local shield = Instance.new("Highlight")
	shield.Name = "BackIn"
	shield.FillColor = P.teal
	shield.OutlineColor = P.ivory
	shield.OutlineTransparency = 0
	shield.DepthMode = Enum.HighlightDepthMode.Occluded
	shield.Enabled = false
	shield.Parent = workspace

	local function setOrders(g: any)
		orderTitle.Text = g.title
		orderLine.Text = g.detail
		orderTitle.TextSize = if #g.title > 18 then 32 else 38
		orderLine.TextSize = if #g.detail > 29 then 20 else 23
	end

	local self = {}

	function self.setVisible(on: boolean)
		visible = on
		for _, g in all do
			g.Enabled = on and not (posing and (g == gui or g == world or g == splash))
		end
		note.Enabled = on and noteShown and not posing
	end

	function self.visible(): boolean
		return visible
	end

	function self.moved(model: Model, seconds: number)
		photo.ring(model, seconds)
	end

	function self.maskOff(model: Model, mine: boolean)
		photo.unring(model)
		MaskOff.play(model, mine)
	end

	-- The room goes dark for the unmasking: nothing may shout over it. The gazette prints the rank.
	function self.quiet()
		photo.close()
		bandBusy += 1
		menuTab.Position = UDim2.new(1, 10, 0, 18)
		for _, c in splash:GetChildren() do
			c:Destroy()
		end
	end
	function self.badge(on: boolean)
		if on and not badge.Visible then
			Cut.slam(badge, 2)
		end
		badge.Visible = on
	end

	function self.profile(profile: any)
		rank = profile.rank or 1
		for _, id in Config.GadgetOrder do
			local def = (Config.Gadgets :: any)[id]
			local show = rank >= def.unlockRank
			local c = cards[id]
			if show and not c.root.Visible then
				c.root.Visible = true
				Cut.slam(c.root, 1.6)
			end
			c.root.Visible = show
			c.total = def.cooldown
		end
	end

	function self.event(kind: string, text: string)
		if kind == "ghosted" then
			Sfx.play("ghosted")
			band("GHOSTED", "He walked right past you.  +25 cred", P.ochre, { P.ivory, P.ochre }, 2.2)
			Motion.kickFov(-7)
		elseif kind == "masktaken" then
			local parts = string.split(text, "|")
			local name = string.upper(parts[1])
			local pages = tonumber(parts[2]) or 0
			local plain = #name <= 9 and not string.find(name, "%A")
			band(
				if plain then name else "UNMASKED",
				(if plain then "Unmasked!  " else parts[1] .. ".  ")
					.. (if pages > 1
						then pages .. " stolen pages are yours"
						elseif pages == 1 then "The stolen page is yours"
						else "The whole party saw")
					.. "  +"
					.. (parts[3] or "0")
					.. " cred",
				P.ochre,
				{ P.ivory, P.ochre },
				2.2
			)
		elseif kind == "pose" then
			band("HOLD STILL", "A photograph! Guests do not move", P.ink, { P.ivory, P.ochre }, 2.4)
			photo.pose(tonumber(text) or 2.6)
		elseif kind == "shutter" then
			photo.open(tonumber(text) or 1.9)
		elseif kind == "flash" then
			local parts = string.split(text, "|")
			photo.flash(parts[1], tonumber(parts[2]) or 0)
		elseif kind == "intel" or kind == "firstwin" then
			if kind == "firstwin" then
				Sfx.play("reward") -- The promotion that follows gets the title card.
				return
			end
			Sfx.play("intel")
			local v = Screen.viewport()
			local from = v * 0.5
			local cam = workspace.CurrentCamera
			if noteShown and cam then
				local q = cam:WorldToViewportPoint(anchor.WorldPosition)
				from = Vector2.new(q.X, q.Y)
			end
			fly(from, "document")
		elseif kind == "spotted" then
			Sfx.play("noticed")
			Motion.shake(0.25) -- The order card already says who.
		elseif kind == "exposed" then
			Sfx.play("bad")
			Motion.shake(0.5)
			band("EXPOSED", text, P.red, { P.ivory, P.ink }, 1.8)
		elseif kind == "aimed" then
			Sfx.riser(0.6, 0.5) -- A turret winds up for as long as it takes to aim.
			wire("A turret sees you. Get behind something", "triangle-exclamation", P.red)
		elseif kind == "shot" then
			local at = string.split(text, " ")
			Sfx.play("heavyHit")
			Motion.shake(0.35)
			bite(Vector3.new(tonumber(at[1]) or 0, 0, tonumber(at[2]) or 0))
		elseif kind == "down" then
			Sfx.play("caught")
			band(
				"CAUGHT",
				if text == "" then "Your pockets are empty. Try again" else text,
				P.ink,
				{ P.ivory, P.red },
				2.2
			)
		elseif kind == "vault" and string.find(text, "open") then
			Sfx.play("vault")
			local inChase = state ~= nil and (state.exposed > 0 or state.chase)
			if not Suspicion.bannerAllowedDuringChase("vault", inChase) then
				wire("Vault open. Bring two pages of intel", "lock-open", P.burgundy)
			else
				band("VAULT OPEN", "Bring two pages of intel", P.burgundy, { P.ivory, P.ochre }, 2.2)
			end
		elseif kind == "extract" then
			Sfx.play("reward")
			if string.find(text, Players.LocalPlayer.DisplayName, 1, true) == 1 then
				band("CLEAN AWAY", "The case is yours. Not one good photograph", P.teal, { P.ivory, P.ochre }, 2.6)
			else
				band("TOO LATE", text, P.burgundy, { P.ivory, P.ochre }, 2.4)
			end
		elseif kind == "rankup" then
			Sfx.play("reward")
			local parts = string.split(text, "|")
			task.spawn(function()
				-- Good news waits until nobody is after you.
				local till = os.clock() + 25
				while
					state
					and not Suspicion.bannerAllowedDuringChase("rankup", state.exposed > 0 or state.chase)
					and os.clock() < till
				do
					task.wait(0.4)
				end
				band(parts[1], "New for you: " .. (parts[2] or ""), P.ivory, { P.burgundy, P.teal, P.ink }, 2.8)
			end)
		elseif kind == "file" then
			-- What you know about tonight's rival: a banner for the name, the habit under it.
			local parts = string.split(text, "|")
			Sfx.play("telegram")
			wire(parts[1] .. ". " .. (parts[2] or ""), "eye", P.burgundy)
		elseif kind == "mutation" then
			Sfx.play("intel")
			wire((string.gsub(text, "★ ", "")), "star", P.ochre)
		elseif kind == "copy" then
			return -- The coat tag and the paper flip already say it.
		else
			local icon, color = "document", P.teal
			if kind == "warn" or kind == "hit" then
				icon, color = "triangle-exclamation", P.red
				Sfx.play("deny")
			elseif kind == "locked" then
				icon, color = "lock-closed", P.ink
				Sfx.play("deny")
			elseif kind == "package" or kind == "vault" then
				icon, color = "backpack", P.burgundy
				Sfx.play("paper")
			elseif kind == "blackout" or kind == "lights" then
				icon, color = "lightning-bolt", P.night
				Sfx.play("lights")
			elseif kind == "toast" then
				icon, color = "music-note", P.ochre
				Sfx.play("glass")
			elseif kind == "weekly" or kind == "buy" or kind == "rack" or kind == "shop" then
				icon, color = "circle-dollar-sign", P.ochre
				Sfx.play("coin")
			elseif kind == "lost" then
				icon = "eye-slash"
				Sfx.play("lost")
			elseif kind == "maskseen" then
				icon, color = "eye-slash", P.ochre
				Sfx.play("paper")
			elseif kind == "gadget" then
				icon = "lightning-bolt"
				Sfx.play("gadget")
			elseif kind == "tester" then
				icon, color = "gear", P.ink
			end
			wire(text, icon, color)
		end
	end

	function self.state(s: any)
		state = s
		local goal = s.goal or { kind = "wait", title = "STAND BY", detail = "" }
		goalPos = if goal.pos then Vector3.new(goal.pos[1], goal.pos[2], goal.pos[3]) else nil
		viaPos = if goal.via then Vector3.new(goal.via[1], goal.via[2], goal.via[3]) else nil
		local key = goal.kind .. goal.title
		if key ~= lastGoal then
			local first = lastGoal == ""
			local finished = not first
				and (lastGoal:sub(1, 4) == "copy" or lastGoal:sub(1, 5) == "intel" or lastGoal:sub(1, 5) == "vault")
				and goal.kind ~= "hide"
				and goal.kind ~= "down"
				and goal.kind ~= "wait"
			lastGoal = key
			ordersAwake = os.clock() + 6
			if finished then
				Cut.slam(done, 2.4)
				Sfx.play("stamp")
				task.delay(0.55, function()
					Sfx.play("paper")
					Motion.tween(folderHold, 0.13, { Size = UDim2.fromOffset(400, 200), Rotation = 7 })
					Motion.tween(folderHold, 0.13, { Position = UDim2.fromOffset(-460, 20) })
					task.wait(0.15)
					done.Visible = false
					if state and state.goal then
						setOrders(state.goal)
					end
					Motion.spring(folderHold, { Position = UDim2.fromOffset(0, 0), Rotation = -1.6 }, 4, 0.68)
				end)
			else
				setOrders(goal)
				if not first then
					Sfx.play("paper")
				end
				Motion.pop(folderHold, 0.12)
			end
		elseif not done.Visible then
			setOrders(goal)
		end
		orderWord.Text = if s.phase == "extract" then "LAST CHANCE" else "YOUR ORDERS"
		clockText.Text = Cut.clock(s.phaseLeft or 0)
		local late = (s.phaseLeft or 99) < 30 and s.phase ~= "intermission"
		clockText.TextColor3 = if late then P.red else P.wine
		clockIcon.TextColor3 = clockText.TextColor3
		if late then
			Motion.pop(clockText, 0.12)
			ordersAwake = os.clock() + 2
			Sfx.play("tick")
		end
		local intel = s.intel or 0
		for i, d in pips do
			d.TextColor3 = if i <= intel then P.burgundy else Color3.fromRGB(150, 116, 70)
			Icons.set(d, "document", i > intel)
		end
		pipText.Text = if s.carrying
			then "The case is yours"
			elseif s.vaultOpen then "Vault is open"
			else string.format(
				"Vault  %d of %d",
				math.min(s.banked or 0, s.vaultThreshold or 9),
				s.vaultThreshold or 9
			)
		if intel > lastIntel then
			ordersAwake = os.clock() + 4
			for i = lastIntel + 1, math.min(3, intel) do
				Motion.pop(pips[i], 0.5)
			end
		end
		lastIntel = intel

		-- Costume.
		if s.role ~= lastRole then
			coatText.Text = RoleNames[s.role] or "GUEST"
			lastRole = s.role
			eyeAwake = os.clock() + 5
		end
		doll()
		if s.trespassing and not wrong.Visible then
			Cut.slam(wrong)
			Sfx.play("stamp")
		end
		wrong.Visible = s.trespassing == true

		-- Health only matters once it is less than whole.
		local hp = math.floor(s.health or 100)
		local max = Config.Combat.MaxHealth
		if hp < max and not hurt.Visible then
			Cut.slam(hurt)
		end
		hurt.Visible = hp < max and not s.downed
		if hurtText.Text ~= tostring(hp) then
			hurtText.Text = tostring(hp)
			Motion.pop(hurt, 0.25)
		end

		-- How they see you.
		local heat = s.heat or 0
		local safe = (s.safe or 0) > 0 and not s.downed
		if safe and not wasSafe then
			wire("Back in. Nobody can touch you for a moment", "heart", P.teal)
		end
		wasSafe = safe
		-- Without a body to hang on, a Highlight would light whatever it is parented to.
		local body = if safe then Players.LocalPlayer.Character else nil
		shield.Adornee = body
		shield.Enabled = body ~= nil
		local want = if safe
			then "SAFE"
			elseif s.exposed > 0 then "EXPOSED"
			elseif s.chase and s.chase.hidden then "BLENDED IN"
			elseif s.chase and s.chase.stage ~= "spot" then "HUNTED"
			elseif heat >= 62 then "SUSPICIOUS"
			elseif heat >= 25 then "GLANCES"
			else "UNNOTICED"
		if want ~= mood then
			mood = want
			moodText.Text = want
			moodText.TextColor3 = if want == "UNNOTICED"
					or want == "BLENDED IN"
					or want == "SAFE"
				then P.ivory
				elseif want == "GLANCES" then P.ochre
				else Color3.fromRGB(255, 112, 92)
			Motion.pop(moodTag, 0.22)
		end
		if want ~= "UNNOTICED" or s.trespassing or hurt.Visible then
			eyeAwake = os.clock() + 3
		end
		if heat > lastHeat + 6 then
			spin += 40
		end
		lastHeat = heat
		Sounds.mood(
			if want == "EXPOSED"
					or want == "HUNTED"
					or want == "BLENDED IN"
				then "chase"
				elseif s.carrying then "tense"
				else "calm",
			-- Hiding inside a chase, the band holds its breath and leaves the long note.
			if want == "BLENDED IN" then 2 elseif want == "EXPOSED" or want == "HUNTED" then 1 else heat / 78
		)

		-- Gadgets.
		for id, c in cards do
			local cd = (s.cooldowns and s.cooldowns[id]) or 0
			if cd > c.left + 1 then
				Motion.pop(c.root, -0.12)
			end
			c.left = cd
			c.at = os.clock()
		end
		local armed = s.exposed > 0
		if armed and not pistol.root.Visible then
			Cut.slam(pistol.root, 1.8)
		end
		pistol.root.Visible = armed

		-- The note.
		local label = s.prompt or ""
		local show = s.promptPos ~= nil and (label ~= "" or (s.promptHint or "") ~= "") and not s.downed
		if show then
			local over = if label == "STEAL THIS LOOK" or label == "TAKE THE MASK" then 3.5 else 2
			local at = Vector3.new(s.promptPos[1], s.promptPos[2] + over, s.promptPos[3])
			anchor.WorldPosition = if noteShown then anchor.WorldPosition:Lerp(at, 0.6) else at
			-- The note stands on the thing. When you are in between it moves up over your head, off your back.
			local k = noteScale.Scale
			local up = 48 * k
			local cam = workspace.CurrentCamera
			if cam and headAt then
				local q = cam:WorldToViewportPoint(anchor.WorldPosition)
				local stud = studPx(cam, headAt.Z)
				if
					math.abs(q.X - headAt.X) < 165 * k + 1.4 * stud
					and q.Y > crown
					and q.Y - 100 * k < headAt.Y + 6 * stud
				then
					up += q.Y - crown
				end
				up = math.min(up, q.Y - 56 * k)
			end
			local offset = Vector2.new(0, up / note.Size.Y.Offset)
			if not noteShown then
				note.SizeOffset = offset
				lastNoteOffset = offset
			elseif not lastNoteOffset or (offset - lastNoteOffset).Magnitude > 0.005 then
				lastNoteOffset = offset
				Motion.tween(note, 0.14, { SizeOffset = offset })
			end
			local bigText = if label ~= "" then label else string.upper(s.promptHint)
			local hint = if label ~= "" then s.promptHint or "" else "Lift it from the desks"
			if label == "STEAL THIS LOOK" then
				hint = if s.chase and s.chase.seen then "Not yet, he is watching" else "Become a " .. string.lower(hint)
			elseif label == "LIFT THE INTEL" then
				local n = tonumber(string.match(hint, "%d+")) or 1
				hint = if n > 1 then n .. " pages here" else "One page here"
			end
			if noteTitle.Text ~= bigText then
				noteTitle.Text = bigText
				if noteShown then
					Motion.pop(noteCard, 0.1)
				end
			end
			noteHint.Text = hint
			noteKey.Visible = label ~= ""
			-- Any guest will do for a new look. While that is not the job, the note keeps to one short line.
			noteSoft = label == "STEAL THIS LOOK" and goal.kind ~= "copy" and goal.kind ~= "hide"
			noteHint.Visible = not noteSoft
			noteTitle.Position = UDim2.fromOffset(74, if noteSoft then 18 else 5)
			if not noteShown then
				noteCard.Rotation = -7
				Motion.spring(noteCard, { Rotation = -1.2 }, 5, 0.5)
				local ms = Motion.scaleOf(strip)
				ms.Scale = 0.5
				Motion.spring(ms, { Scale = 1 }, 7, 0.6)
				Sfx.play("paperHover")
			end
		end
		noteShown = show
		note.Enabled = visible and show and not posing
		noteScale.Scale = Screen.scale() * (if Screen.compact() then 0.72 else 1) * (if noteSoft then 0.72 else 1)
		if actButton then
			actButton.Visible = show and label ~= ""
			if actWord then
				actWord.Text = if #label <= 8 then label else string.match(label, "^%S+") or ""
			end
		end
		local total = if s.channel == "crack"
			then Config.Heist.CrackSeconds
			elseif s.channel == "extract" then Config.Heist.ExtractChannelSeconds
			else Config.Heist.HackSeconds
		local fill = if s.channel then 1 - math.clamp((s.channelLeft or 0) / total, 0, 1) else 0
		if s.channel then
			Motion.tween(fillClip, 0.26, { Size = UDim2.fromOffset(330 * fill, 78) }, Enum.EasingStyle.Linear)
			Sfx.play("typed")
		else
			fillClip.Size = UDim2.fromOffset(0, 78)
		end
	end

	-- Paper marks over the heads of guards who have an opinion about you.
	local AlertLook: { [string]: { any } } = {
		spot = { "!", P.ochre, P.ink },
		chase = { "!", P.red, P.ivory },
		search = { "?", P.ochre, P.ink },
		fooled = { "?", P.ivory, P.burgundy },
		lost = { "...", P.ivory, P.ink },
	}
	-- Pre-warm headline letters, band sheets, and guard alert bursts behind the title so vault open and
	-- big reveals never stall or drop missing letters during play.
	Cut.ready("GHOSTEDUNMASKEDHOLDSTILLEXPOSEDCAUGHTVAULTOPENCLEANAWAYTOOLATERANK")
	Cut.picture(nil, "bandB", 800, 172, {
		{ poly = Cut.outline(10, 6, 830, 152, 14, 14, 5), color = WHITE, shadow = 5 },
	}, 1):Destroy()
	Cut.picture(nil, "bandA", 800, 144, {
		{ poly = Cut.outline(10, 6, 830, 124, 15, 14, 5), color = WHITE, shadow = 5 },
	}, 1):Destroy()
	do
		local phone = Screen.compact()
		Cut.scrap(nil, {
			w = if phone then 760 else 600,
			h = if phone then 56 else 44,
			color = P.ivory,
			seed = 77,
			jag = 6,
			cuts = 2,
		}):Destroy()
	end
	local alertLayers: { [string]: { Cut.Layer } } = {}
	for key, spec in AlertLook do
		local layers: { Cut.Layer } = {
			{ poly = burst(48, 48, 32, 46, 11, 6), color = spec[2], shadow = 4 },
		}
		alertLayers[key] = layers
		Cut.picture(nil, "alert" .. key, 100, 100, layers):Destroy()
	end

	type AlertMark = { gui: BillboardGui, image: ImageLabel, label: TextLabel, kind: string }
	local alertMarks: { [Model]: AlertMark } = {}
	local alertPool: { AlertMark } = {}

	local function acquireAlert(): AlertMark
		local pooled = table.remove(alertPool)
		if pooled then
			return pooled
		end
		local b = Instance.new("BillboardGui")
		b.Name = "GuardAlert"
		b.Size = UDim2.fromScale(2.6, 2.6)
		b.StudsOffsetWorldSpace = Vector3.new(0, 2.9, 0)
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.ResetOnSpawn = false
		b.Enabled = false
		local i = Instance.new("ImageLabel")
		i.Name = "Cut"
		i.BackgroundTransparency = 1
		i.Size = UDim2.fromScale(1, 1)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromScale(0.5, 0.5)
		i.Parent = b
		-- It stops growing when he stands right beside the lens.
		local most = Instance.new("UISizeConstraint")
		most.MaxSize = Vector2.new(150, 150)
		most.Parent = i
		local l = Cut.head(i, "!", 60, P.ink, { align = CENTER })
		l.Size = UDim2.fromScale(0.96, 0.92)
		l.TextScaled = true
		b.Parent = gui
		return { gui = b, image = i, label = l, kind = "" }
	end

	local function releaseAlert(model: Model)
		local markObj = alertMarks[model]
		if not markObj then
			return
		end
		alertMarks[model] = nil
		markObj.gui.Enabled = false
		markObj.gui.Adornee = nil :: any
		markObj.kind = ""
		if #alertPool < 12 then
			table.insert(alertPool, markObj)
		else
			markObj.gui:Destroy()
		end
	end

	local cachedCrowd: Instance? = nil
	local function markGuards()
		if not (cachedCrowd and cachedCrowd.Parent) then
			cachedCrowd = workspace:FindFirstChild("Crowd")
		end
		local crowd = cachedCrowd
		if not crowd then
			return
		end
		for model in alertMarks do
			if not model.Parent then
				releaseAlert(model)
			end
		end
		for _, m in crowd:GetChildren() do
			local a = m:GetAttribute("Alert")
			local model = m :: Model
			local have = alertMarks[model]
			if type(a) == "string" and AlertLook[a] then
				if not have or have.kind ~= a then
					local head = m:FindFirstChild("Head")
					if head and head:IsA("BasePart") then
						local spec = AlertLook[a]
						local entry = have or acquireAlert()
						entry.kind = a
						entry.gui.Name = a
						entry.gui.Adornee = head
						entry.gui.Enabled = true
						Cut.fill(entry.image, "alert" .. a, 100, 100, alertLayers[a])
						entry.label.Text = spec[1]
						entry.label.TextColor3 = spec[3]
						alertMarks[model] = entry
						local s = Motion.scaleOf(entry.image)
						s.Scale = 0.2
						Motion.spring(s, { Scale = 1 }, 7, 0.45)
					end
				end
			elseif have then
				releaseAlert(model)
			end
		end
	end

	local blinkAt = os.clock() + 3
	local slow = 0
	local lastSunRot = -999
	local lastFarText = ""
	local lastFloorVis = false
	local lastFloorWord = ""
	local lastJawX = -999
	local lastMarkVis = false
	function self.step(dt: number)
		if not visible then
			headAt, crown = you(dt, P.teal, 0, false)
			pool(nil, dt)
			trail(nil, nil, dt)
			return
		end
		local now = os.clock()
		slow -= dt
		if slow <= 0 then
			slow = 0.1
			markGuards()
		end
		local s = state
		if not s then
			return
		end
		local heat = math.clamp((s.heat or 0) / 100, 0, 1)
		if s.exposed > 0 then
			heat = 1
		end
		-- With nothing new to say, both corners shrink and leave you the room.
		local small = if Screen.compact() then 0.88 else 0.7
		eyeSize += ((if now < eyeAwake then 1 else small) - eyeSize) * (1 - math.exp(-dt * 7))
		-- the orders are what a newcomer looks for, so they stay easy to read
		ordersSize += ((if now < ordersAwake then 1 else 0.88) - ordersSize) * (1 - math.exp(-dt * 7))
		restEye(eyeSize)
		restOrders(ordersSize)
		if shield.Enabled then
			shield.FillTransparency = 0.55 + 0.3 * math.sin(now * 14)
		end
		-- Lids: the calmer the room, the sleepier the eye.
		local lid = 1 + math.floor(1 + heat * (LIDS - 2) + 0.5)
		if now > blinkAt then
			lid = 1
			if now > blinkAt + 0.11 then
				blinkAt = now + 2 + math.random() * 4
			end
		end
		lid = math.clamp(lid, 1, LIDS)
		if lid ~= shownLid then
			lids[shownLid].Visible = false
			lids[lid].Visible = true
			shownLid = lid
		end
		local tone = if heat < 0.3
			then P.teal:Lerp(P.ochre, heat / 0.3)
			else P.ochre:Lerp(P.red, math.clamp((heat - 0.3) / 0.4, 0, 1))
		local nextIris = iris.ImageColor3:Lerp(tone, math.min(1, dt * 6))
		if nextIris ~= iris.ImageColor3 then
			iris.ImageColor3 = nextIris
		end
		local nextSun = sun.ImageColor3:Lerp(tone, math.min(1, dt * 5))
		if nextSun ~= sun.ImageColor3 then
			sun.ImageColor3 = nextSun
		end
		spin += dt * (6 + heat * 70)
		-- Stop-motion turn, eight poses a second.
		local sunRot = math.floor(spin / 5) * 5
		if sunRot ~= lastSunRot then
			lastSunRot = sunRot
			sun.Rotation = sunRot
		end
		headAt, crown = you(dt, sun.ImageColor3, sunRot, true)
		pool(if s.goal and s.goal.kind == "copy" then goalPos else nil, dt)
		local pulse = 1 + heat * 0.07 * math.sin(now * (3 + heat * 9))
		local sunPx = math.floor(230 * pulse + 0.5)
		if sun.Size.X.Offset ~= sunPx then
			sun.Size = UDim2.fromOffset(sunPx, sunPx)
		end
		local pupilPx = math.floor(40 - heat * 16 + 0.5)
		if pupil.Size.X.Offset ~= pupilPx then
			pupil.Size = UDim2.fromOffset(pupilPx, pupilPx)
		end

		-- The eye looks at whoever is most likely to be looking at you.
		local cam = workspace.CurrentCamera
		local player = Players.LocalPlayer
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		trail(
			if s.goal and not s.downed then s.goal.path else nil,
			if me and me:IsA("BasePart") then me.Position else nil,
			dt
		)
		local gx, gy = math.sin(now * 0.7) * 10, math.sin(now * 0.43) * 3
		if s.chase and typeof(s.chase.guard) == "Instance" and cam then
			local r = s.chase.guard:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				local rel = cam.CFrame:PointToObjectSpace(r.Position)
				local a = math.atan2(rel.X, -rel.Z)
				gx, gy = math.sin(a) * 26, -math.cos(a) * 9
			end
		end
		look.Position = look.Position:Lerp(UDim2.fromOffset(73 + gx, 65 + gy), math.min(1, dt * 8))

		-- Gadget timers run smoothly between server updates.
		for _, c in cards do
			if c.root.Visible then
				local left = math.max(0, c.left - (now - c.at))
				if left > 0 then
					c.shade.Size = UDim2.fromOffset(80, 78 * math.clamp(left / c.total, 0, 1))
					local numStr = tostring(math.ceil(left))
					if c.number.Text ~= numStr then
						c.number.Text = numStr
					end
					if c.icon.TextTransparency ~= 0.6 then
						c.icon.TextTransparency = 0.6
					end
				elseif c.number.Text ~= "" then
					c.number.Text = ""
					c.shade.Size = UDim2.fromOffset(80, 0)
					c.icon.TextTransparency = 0
					Motion.pop(c.root, 0.2)
					Sfx.play("paperHover")
				end
			end
		end

		-- Jaws.
		local close = if s.downed
			then 0.16
			elseif s.exposed > 0 then 0.055
			elseif s.chase then (if s.chase.stage == "spot" then 0.02 else 0.045)
			elseif heat > 0.6 then 0.01
			else -0.1
		if close > -0.05 then
			close += math.sin(math.floor(now * 8) * 1.7) * 0.006
		end
		local x = jawL.Position.X.Scale
		x += (close - x) * math.min(1, dt * 7)
		if math.abs(x - lastJawX) > 0.0005 then
			lastJawX = x
			jawL.Position = UDim2.fromScale(x, 0.5)
			jawR.Position = UDim2.fromScale(1 - x, 0.5)
		end

		-- The arrow: hangs over the goal, or slides along the edge of the frame pointing at it.
		local goal = goalPos
		local showMark = false
		if goal and cam and me and me:IsA("BasePart") and not s.downed then
			local d = (goal - me.Position).Magnitude
			if viaPos then
				goal = viaPos
			end
			local close2 = noteShown and (anchor.WorldPosition - goal).Magnitude < 9
			if not close2 and d > 7 then
				showMark = true
				local v = cam.ViewportSize
				local q = cam:WorldToViewportPoint(goal + Vector3.new(0, 3.2, 0))
				local k = Screen.scale()
				local mx, my = 96 * k, 120 * k
				local px, py = q.X, q.Y
				local off = q.Z < 0 or px < mx or px > v.X - mx or py < my or py > v.Y - my
				local rot = 0
				if off then
					local dx, dy = px - v.X / 2, py - v.Y / 2
					if q.Z < 0 then
						dx, dy = -dx, math.abs(dy) + v.Y * 0.3
					end
					local fit =
						math.min((v.X / 2 - mx) / math.max(math.abs(dx), 1), (v.Y / 2 - my) / math.max(math.abs(dy), 1))
					px, py = v.X / 2 + dx * fit, v.Y / 2 + dy * fit
					rot = math.deg(math.atan2(dy, dx)) - 90
					-- Stay off the folder and the eye.
					if px < 520 * k then
						local high, low = 340 * k, v.Y - 350 * k
						if high < low then
							py = math.clamp(py, high, low)
						else
							px = 520 * k -- a phone has no room between them
						end
					end
				end
				local rise = if goalPos then goalPos.Y - me.Position.Y else 0
				local floors = math.abs(rise) > 6
				-- A goal straight ahead is behind your own head: the marker hangs above it, never on it.
				if headAt then
					local stud = studPx(cam, headAt.Z)
					local size = if Screen.compact() then 0.7 * k else k
					local low = (if floors then 110 else 70) * size
					if
						math.abs(px - headAt.X) < 78 * size + 1.3 * stud
						and py + low > crown
						and py - 60 * size < headAt.Y + 6 * stud
					then
						py = math.max(62 * size, crown - low)
					end
				end
				local bob = math.abs(math.sin(now * 3.2)) * 9
				local rad = math.rad(rot)
				arrow.Position = UDim2.fromOffset(45 + math.sin(rad) * bob, 40 - math.cos(rad) * bob)
				arrow.Rotation = rot
				local to = UDim2.fromOffset(px, py)
				mark.Position = if lastMarkVis then mark.Position:Lerp(to, math.min(1, dt * 16)) else to
				local farStr = math.floor(d * 0.28 + 0.5) .. " m"
				if farStr ~= lastFarText then
					lastFarText = farStr
					far.Text = farStr
				end
				if floors ~= lastFloorVis then
					lastFloorVis = floors
					floorTag.Visible = floors
				end
				if floors then
					local word = if rise > 0 then "UPSTAIRS" else "DOWNSTAIRS"
					if word ~= lastFloorWord then
						lastFloorWord = word
						floorWord.Text = word
					end
				end
			end
		end
		if showMark and not lastMarkVis then
			Motion.pop(mark, 0.4)
		end
		if showMark ~= lastMarkVis then
			lastMarkVis = showMark
			mark.Visible = showMark
		end
	end

	Motion.enter(orders, 0.7)
	return self
end

return Play
