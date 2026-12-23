--!strict
-- The few things you see while you walk: the goal tape, the thread with one bead per doll, what you carry, and one
-- gold button on the thing you can use. Pictures and sizes come from Kit/Sewing.
--   Hud.show(on)                       everything below, or nothing (menus and views from above turn it off)
--   Hud.goal(face, text, colour?)      face: "Nell" ... or "" for the player. A new text turns the tape over
--   Hud.beads(list, fill)              one id per doll in the house, in the order they came in; fill 0 to 1 is the
--                                      clock of the next one. Call it every frame if you like
--   Hud.split(id)                      that doll broke: its bead falls apart. Take it out of the list after this
--   Hud.buttons(n, from?)              what you carry. from: a world position (Vector3), it flies up from there
--   Hud.treasure({ { what, got } }, from?)   ring, thimble, locket
--   Hud.close(pay, row) / Hud.crash(pay)     the yellow tape measure. pay 0 shows no number
--   Hud.marker(position or nil, icon?) the gold button in the world, with E, X or, on touch, the icon
--   Hud.use(icon or nil)               the thumb button, touch only: "hand", "trap", "lever". nil = nothing in reach
--   Hud.edge(angle, strength)          a doll you cannot see: 0 ahead, math.pi / 2 right, math.pi behind. 0 to 1
--   Hud.caption(text)                  "[footsteps] left"; only when Hud.captions is on
--   Hud.fade(to, seconds, wait?) / Hud.cut(to)   0 clear, 1 dark
--   Hud.onUse, Hud.onPause             what the touch buttons do: set them once
-- Nothing in here is Modal, so the mouse stays free for looking.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sewing = require(script.Parent.Kit.Sewing)

local Hud = {}
Hud.captions = false
Hud.onUse = function() end
Hud.onPause = function() end

local px = Sewing.px
local glowGui = Screen.layer("Glow", 1, true)
local dark = Screen.layer("Dark", 5, true)
local view = Screen.layer("View", 8)
local menu = Screen.layer("Menu", 20)
local wide = Screen.layer("MenuBack", 19, true) -- behind menus, right to the edge of the glass
Hud.view, Hud.menu, Hud.back = view, menu, wide
-- for the tester's plain list
Hud.pale, Hud.ink, Hud.serif = Sewing.cotton, Sewing.night, Sewing.font

for _, t in
	{
		Enum.CoreGuiType.PlayerList,
		Enum.CoreGuiType.Health,
		Enum.CoreGuiType.Backpack,
		Enum.CoreGuiType.EmotesMenu,
		Enum.CoreGuiType.Chat,
	}
do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(t, false)
	end)
end

local function tween(o: Instance, time: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, goal: any): Tween
	local t = TweenService:Create(o, TweenInfo.new(time, style, dir), goal)
	t:Play()
	return t
end
local function calm(): boolean
	return GuiService.ReducedMotionEnabled
end
local IN, OUT = Enum.EasingDirection.In, Enum.EasingDirection.Out
local QUAD, BACK = Enum.EasingStyle.Quad, Enum.EasingStyle.Back

-- ---------------------------------------------------------------- light and dark
local black = Instance.new("Frame")
black.Name = "Black"
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Sewing.night:Lerp(Color3.new(0, 0, 0), 0.5)
black.BorderSizePixel = 0
black.Parent = dark
local blackTween: Tween? = nil
function Hud.fade(to: number, time: number, wait: boolean?)
	if blackTween then
		blackTween:Cancel()
	end
	blackTween =
		tween(black, time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, { BackgroundTransparency = 1 - to })
	if wait then
		task.wait(time)
	end
end
function Hud.cut(to: number)
	if blackTween then
		blackTween:Cancel()
		blackTween = nil
	end
	black.BackgroundTransparency = 1 - to
end

-- a doll out of view: the edge of the picture on its side glows
local glow = Sewing.glow(glowGui, Sewing.red)
glow.Name = "Edge"
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.ImageTransparency = 1
local glowNow, glowAngle, glowWant, glowTo = 0, 0, 0, 0
function Hud.edge(angle: number, strength: number)
	glowWant, glowTo = math.clamp(strength, 0, 1), angle
end

-- ---------------------------------------------------------------- what it knows
local on = false
local goalFace, goalText, goalColour = nil :: string?, "", nil :: Color3?
local ids: { any } = {}
local fill = 0
local have = 0
local loot: { { what: string, got: boolean } } = {}
local markAt: Vector3?, markIcon = nil, "hand"
local useIcon: string? = nil

-- ---------------------------------------------------------------- and what it shows
type Bead = { frame: Frame, x: number }
local ui: {
	root: Frame,
	goal: Sewing.Tape?,
	line: Frame,
	thread: ImageLabel,
	beads: { [any]: Bead },
	next: Frame,
	nextClip: Frame,
	more: TextLabel,
	count: TextLabel,
	purse: ImageLabel,
	loot: Frame,
	marker: ImageButton,
	use: ImageButton?,
	pause: ImageButton,
	captions: Frame,
	tape: Frame?,
}? =
	nil
local MOST = 7

local function goalTape(u: any)
	if u.goal then
		u.goal.root:Destroy()
		u.goal = nil
	end
	if goalText == "" then
		return
	end
	local t = Sewing.tape(u.root, {
		text = goalText,
		h = px(42, 78),
		size = px(24, 45),
		face = goalFace,
		colour = goalColour,
	})
	t.root.Name = "Goal"
	t.root.AnchorPoint = Vector2.new(0.5, 0)
	t.root.Position = UDim2.new(0.5, 0, 0, px(7, 18))
	t.root.ZIndex = 3
	u.goal = t
end

function Hud.goal(face: string?, text: string, colour: Color3?)
	if text == goalText and face == goalFace then
		return
	end
	local fresh = goalText == ""
	goalFace, goalText, goalColour = face, text, colour or (face and Sewing.people[face]) or goalColour
	local u = ui
	if not u then
		return
	end
	local old = u.goal
	if fresh or not old or calm() then
		goalTape(u)
		local t = u.goal
		if t and not calm() then
			local at = t.root.Position
			t.root.Position = at - UDim2.fromOffset(0, px(60, 110))
			tween(t.root, 0.28, BACK, OUT, { Position = at })
		end
		return
	end
	-- turned over like a label
	u.goal = nil
	local root = old.root
	local h = root.Size.Y.Offset
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position += UDim2.fromOffset(0, h / 2)
	root.ClipsDescendants = true
	tween(root, 0.12, QUAD, IN, { Size = UDim2.fromOffset(root.Size.X.Offset, 0) })
	task.delay(0.12, function()
		root:Destroy()
		if ui ~= u or u.goal then
			return
		end
		goalTape(u)
		local t = u.goal
		if not t then
			return
		end
		local r = t.root
		local size, at = r.Size, r.Position
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.ClipsDescendants = true
		r.Size = UDim2.fromOffset(size.X.Offset, 0)
		r.Position = at + UDim2.fromOffset(0, h / 2)
		tween(r, 0.18, BACK, OUT, { Size = size })
		task.delay(0.2, function()
			if r.Parent then
				r.ClipsDescendants = false
				r.Size, r.Position, r.AnchorPoint = size, at, Vector2.new(0.5, 0)
			end
		end)
	end)
end

-- the thread is as long as it has to be, and the beads sit on it
local function lay(u: any, now: boolean?)
	local size, gap = px(32, 64), px(37, 75)
	local shown = math.min(#ids, MOST)
	local extra = #ids - shown
	local slots = shown + 1 + (if extra > 0 then 1 else 0)
	local long = math.max(px(210, 486), slots * gap + px(74, 190))
	local deep = px(34, 77)
	if now or calm() then
		u.line.Size = UDim2.fromOffset(long, deep)
	else
		tween(u.line, 0.3, QUAD, OUT, { Size = UDim2.fromOffset(long, deep) })
	end
	local function place(slot: number): UDim2
		local x = (slot - (slots + 1) / 2) * gap
		return UDim2.new(0.5, x, 0, Sewing.sag(0.5 + x / long) * deep * 40 / 56 + deep * 5 / 56)
	end
	local alive: { [any]: boolean } = {}
	for i = 1, shown do
		local id = ids[i]
		alive[id] = true
		local to = place(i)
		local b = u.beads[id]
		if not b then
			local f =
				Sewing.frame(u.line, "Doll", UDim2.fromOffset(size, size), place(shown + 1), Vector2.new(0.5, 0.5))
			local pic = Sewing.bead(f, size)
			pic.ZIndex = 2
			local own = Hud.head
			if own then
				own(f, size)
			end
			b = { frame = f, x = 0 }
			u.beads[id] = b
			if not now then
				Motion.enter(f, 1.35, 5, 0.45)
			end
			f.Position = to
		elseif now or calm() then
			b.frame.Position = to
		else
			tween(b.frame, 0.25, QUAD, OUT, { Position = to })
		end
	end
	for id, b in u.beads do
		if not alive[id] then
			u.beads[id] = nil
			b.frame:Destroy()
		end
	end
	u.more.Visible = extra > 0
	u.more.Text = "+" .. extra
	u.more.Position = place(shown + 1)
	u.next.Position = place(slots)
end
-- A picture of your own doll's head for the beads: fn(frame, size). Without it they show a plain wooden face.
Hud.head = nil :: ((Frame, number) -> ())?

function Hud.beads(list: { any }, full: number)
	local u = ui
	local same = #list == #ids
	if same then
		for i, id in list do
			if ids[i] ~= id then
				same = false
				break
			end
		end
	end
	if not same then
		ids = table.clone(list)
		if u then
			lay(u)
		end
	end
	full = math.clamp(full, 0, 1)
	if math.abs(full - fill) > 0.004 or full == 0 or full == 1 then
		fill = full
		if u then
			u.nextClip.Size = UDim2.fromScale(1, full)
		end
	end
end

function Hud.split(id: any)
	local u = ui
	local b = u and u.beads[id]
	if u and b then
		u.beads[id] = nil
		local size = px(32, 64)
		for i, half in { Sewing.halves(u.root, size) } do
			local p = b.frame.AbsolutePosition - u.root.AbsolutePosition
			half.Position = UDim2.fromOffset(p.X, p.Y)
			half.ZIndex = 6
			local out = if i == 1 then -1 else 1
			local t = tween(half, 0.5, QUAD, IN, {
				Position = UDim2.fromOffset(p.X + out * size * 0.55, p.Y + px(60, 135)),
				Rotation = out * 70,
				ImageTransparency = 1,
			})
			t.Completed:Once(function()
				half:Destroy()
			end)
		end
		b.frame:Destroy()
	end
	local i = table.find(ids, id)
	if i then
		table.remove(ids, i)
		if u then
			lay(u)
		end
	end
end

-- from the thing on the floor to its place in the corner
local function fly(u: any, make: (Instance) -> GuiObject, from: Vector3?, to: GuiObject, done: () -> ())
	local cam = workspace.CurrentCamera
	if not from or calm() or not on then
		done()
		return
	end
	local p, seen = cam:WorldToViewportPoint(from)
	local v = cam.ViewportSize
	local start = if seen then Vector2.new(p.X, p.Y) else Vector2.new(v.X / 2, v.Y * 0.8)
	local g = make(u.root)
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.ZIndex = 9
	start -= u.root.AbsolutePosition
	g.Position = UDim2.fromOffset(start.X, start.Y)
	local goal = to.AbsolutePosition + to.AbsoluteSize / 2 - u.root.AbsolutePosition
	local s = Motion.scaleOf(g)
	s.Scale = 1.5
	tween(s, 0.45, QUAD, IN, { Scale = 0.8 })
	-- up in an arc
	tween(g, 0.45, QUAD, IN, { Position = UDim2.fromOffset(goal.X, goal.Y) }).Completed:Once(function()
		g:Destroy()
		done()
	end)
end

function Hud.buttons(n: number, from: Vector3?)
	local more = n > have
	have = n
	local u = ui
	if not u then
		return
	end
	if more then
		fly(
			u,
			function(p)
				return Sewing.button(p, px(30, 58))
			end,
			from,
			u.purse,
			function()
				if ui == u then
					u.count.Text = tostring(have)
					Motion.pop(u.purse, 1.2)
					Motion.pop(u.count, 1)
				end
			end
		)
	else
		u.count.Text = tostring(n)
	end
end

local function lootRow(u: any)
	u.loot:ClearAllChildren()
	local size, step = px(24, 48), px(28, 57)
	for i, t in loot do
		local ic = Sewing.icon(u.loot, t.what, size, if t.got then Sewing.gold else Sewing.cotton)
		ic.Name = "Loot" .. i
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.new(1, -(#loot - i) * step - size / 2, 0.5, 0)
		ic.ImageTransparency = if t.got then 0 else 0.5
	end
end
function Hud.treasure(list: { { what: string, got: boolean } }, from: Vector3?)
	local fresh = 0
	for i, t in list do
		if t.got and loot[i] and not loot[i].got then
			fresh = i
		end
	end
	loot = {}
	for _, t in list do
		table.insert(loot, { what = t.what, got = t.got })
	end
	local u = ui
	if not u then
		return
	end
	local at = u.loot:FindFirstChild("Loot" .. fresh)
	if at and at:IsA("GuiObject") then
		fly(
			u,
			function(p)
				return Sewing.icon(p, loot[fresh].what, px(34, 66), Sewing.gold)
			end,
			from,
			at,
			function()
				if ui == u then
					lootRow(u)
					local now = u.loot:FindFirstChild("Loot" .. fresh)
					if now then
						Motion.pop(now :: GuiObject, 1.6)
					end
				end
			end
		)
	else
		lootRow(u)
	end
end

local tapes = 0
local function measure(word: string, pay: number)
	local u = ui
	if not u then
		return
	end
	tapes += 1
	local mine = tapes
	if u.tape then
		u.tape:Destroy()
	end
	local h = px(34, 70)
	local w = h * 258 / 46
	-- the clip grows, the tape behind it does not: it rolls out of its case
	local f = Sewing.frame(
		u.root,
		"Measure",
		UDim2.fromOffset(w + h * 0.5, h * 1.2),
		UDim2.new(0.5, 0, 0, px(96, 226)),
		Vector2.new(0.5, 0)
	)
	f.ZIndex = 4
	u.tape = f
	local clip = Sewing.frame(f, "Clip", UDim2.fromOffset(w, h))
	clip.ClipsDescendants = true
	clip.BackgroundColor3 = Color3.fromHex("FBD25A") -- the painted cloth arrives a few frames late the first time
	clip.BackgroundTransparency = 0
	local cloth = Sewing.measure(clip, w, h)
	local t = Sewing.text(cloth, word, math.round(h * 0.68), Sewing.ink)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = UDim2.fromOffset(h * 0.42, 0)
	t.Size = UDim2.fromScale(0.6, 0.86)
	if pay > 0 then
		local n = Sewing.text(cloth, "+" .. pay, math.round(h * 0.68), Sewing.ink)
		n.Size = UDim2.fromOffset(h * 1.2, h * 0.86)
		n.TextXAlignment = Enum.TextXAlignment.Right
		n.Position = UDim2.fromOffset(w - h * 2.35, 0)
		local b = Sewing.button(cloth, h * 0.68)
		b.Position = UDim2.fromOffset(w - h * 1.02, h * 0.08)
	end
	local case = Sewing.frame(f, "Case", UDim2.fromOffset(h * 0.3, h * 1.12), UDim2.fromOffset(w, h * -0.06))
	case.BackgroundTransparency = 0
	case.BackgroundColor3 = Color3.fromHex("B9C0D6")
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.2, 0)
	c.Parent = case
	local seam =
		Sewing.frame(case, "Seam", UDim2.fromScale(0.13, 0.74), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	seam.BackgroundTransparency = 0
	seam.BackgroundColor3 = Color3.fromHex("7C84A6")
	if not calm() then
		clip.Size = UDim2.fromOffset(0, h)
		case.Position = UDim2.fromOffset(0, h * -0.06)
		tween(clip, 0.18, BACK, OUT, { Size = UDim2.fromOffset(w, h) })
		tween(case, 0.18, BACK, OUT, { Position = UDim2.fromOffset(w, h * -0.06) })
	end
	task.delay(1.08, function()
		if tapes ~= mine or not f.Parent then
			return
		end
		if not calm() then
			tween(clip, 0.15, QUAD, IN, { Size = UDim2.fromOffset(0, h) })
			tween(case, 0.15, QUAD, IN, { Position = UDim2.fromOffset(0, h * -0.06) })
			task.wait(0.15)
		end
		f:Destroy()
		if ui == u and u.tape == f then
			u.tape = nil
		end
	end)
end
function Hud.close(pay: number, _row: number?)
	measure("Close!", pay)
end
function Hud.crash(pay: number)
	measure("Crash!", pay)
end

local function marked(u: any)
	local key = Sewing.key()
	Sewing.setCoat(u.marker, if key ~= "" then key else markIcon, true)
end
function Hud.marker(at: Vector3?, icon: string?)
	local new = icon or "hand"
	local changed = new ~= markIcon
	if at and not markAt and ui then
		Motion.enter(ui.marker, 0.6, 7, 0.55)
	end
	markAt, markIcon = at, new
	if ui and changed then
		marked(ui)
	end
end
function Hud.use(icon: string?)
	if icon == useIcon then
		return
	end
	local was = useIcon
	useIcon = icon
	local b = ui and ui.use
	if b then
		Sewing.setCoat(b, icon or was or "hand", icon ~= nil)
		b.ImageTransparency = if icon then 0 else 0.55
		local i = b:FindFirstChild("Icon") :: ImageLabel
		i.ImageTransparency = if icon then 0 else 1
		if icon then
			Motion.pop(b, 0.8)
		end
	end
end

-- captions: small, at most two, under Roblox's own buttons
local shown: { TextLabel } = {}
local lastSaid: { [string]: number } = {}
function Hud.caption(what: string, every: number?)
	local u = ui
	if not Hud.captions or not u then
		return
	end
	local t = os.clock()
	if t - (lastSaid[what] or -99) < (every or 1.5) then
		return
	end
	lastSaid[what] = t
	local l = Sewing.text(u.captions, what, px(18, 32), Sewing.cotton)
	l.Name = "Caption"
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.Size = UDim2.new()
	l.BackgroundColor3 = Sewing.night
	l.BackgroundTransparency = 0.35
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.25, 0)
	c.Parent = l
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, px(9, 16)), UDim.new(0, px(9, 16))
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, px(3, 6)), UDim.new(0, px(4, 8))
	pad.Parent = l
	table.insert(shown, l)
	while #shown > 2 do
		(table.remove(shown, 1) :: TextLabel):Destroy()
	end
	task.delay(2.2, function()
		local i = table.find(shown, l)
		if i then
			table.remove(shown, i)
		end
		l:Destroy()
	end)
end

-- ---------------------------------------------------------------- building it for this screen
local function build()
	if ui then
		ui.root:Destroy()
		ui = nil
	end
	table.clear(shown)
	local touch = Sewing.touch()
	local root = Sewing.frame(view, "Hud", UDim2.fromScale(1, 1))
	root.Visible = on
	local line = Sewing.frame(
		root,
		"Line",
		UDim2.fromOffset(100, px(34, 77)),
		UDim2.new(0.5, 0, 0, px(37, 70)),
		Vector2.new(0.5, 0)
	)
	local thread = Sewing.thread(line)
	thread.Size = UDim2.fromScale(1, 1)
	local size = px(32, 64)
	local nextOne = Sewing.frame(line, "Next", UDim2.fromOffset(size, size), nil, Vector2.new(0.5, 0.5))
	nextOne.ZIndex = 2
	local empty = Sewing.dashes(nextOne, size)
	empty.ZIndex = 1
	local clip = Sewing.frame(nextOne, "Clip", UDim2.fromScale(1, fill), UDim2.fromScale(0, 1), Vector2.new(0, 1))
	clip.ClipsDescendants = true
	clip.ZIndex = 2
	local inner = Sewing.bead(clip, size * 0.82)
	inner.AnchorPoint = Vector2.new(0.5, 1)
	inner.Position = UDim2.new(0.5, 0, 1, -size * 0.05)
	local more = Sewing.text(line, "", px(22, 40), Sewing.cotton, true)
	more.Size = UDim2.fromOffset(size, size)
	more.AnchorPoint = Vector2.new(0.5, 0.5)
	-- top right: pause, what you carry
	local edge = px(10, 27)
	local pause = Sewing.coat(root, "pause", px(56, 90))
	pause.Name = "Pause"
	pause.AnchorPoint = Vector2.new(1, 0)
	pause.Position = UDim2.new(1, -edge, 0, px(8, 21))
	pause.Selectable = false
	pause.Activated:Connect(function()
		Hud.onPause()
	end)
	local count = Sewing.text(root, tostring(have), px(27, 51), Sewing.cotton, true)
	count.Name = "Count"
	count.AnchorPoint = Vector2.new(1, 0)
	count.Size = UDim2.fromOffset(px(44, 88), px(34, 66))
	count.Position = UDim2.new(1, -px(72, 144), 0, px(13, 25))
	count.TextXAlignment = Enum.TextXAlignment.Left
	local purse = Sewing.button(root, px(34, 66))
	purse.Name = "Purse"
	purse.AnchorPoint = Vector2.new(1, 0)
	purse.Position = UDim2.new(1, -px(122, 246), 0, px(14, 26))
	local lootAt = Sewing.frame(
		root,
		"Loot",
		UDim2.fromOffset(px(110, 220), px(26, 52)),
		UDim2.new(1, -px(76, 147), 0, px(54, 104)),
		Vector2.new(1, 0)
	)
	-- in the world
	local mark = Sewing.coat(root, "E", px(56, 80), true)
	mark.Name = "Marker"
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.ZIndex = 0
	mark.Visible = false
	mark.Selectable = false
	mark.Active = touch
	mark.Interactable = touch
	mark.InputBegan:Connect(function(i)
		if touch and i.UserInputType == Enum.UserInputType.Touch then
			Hud.onUse()
		end
	end)
	local use: ImageButton? = nil
	if touch then
		local b = Sewing.coat(root, useIcon or "hand", px(96, 150), useIcon ~= nil)
		b.Name = "Use"
		b.AnchorPoint = Vector2.new(1, 1)
		b.Position = UDim2.new(1, -px(22, 40), 1, -px(22, 40))
		b.Selectable = false
		b.ImageTransparency = if useIcon then 0 else 0.55
		(b:FindFirstChild("Icon") :: ImageLabel).ImageTransparency = if useIcon then 0 else 1
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				Hud.onUse()
			end
		end)
		use = b
	end
	local said =
		Sewing.frame(root, "Captions", UDim2.new(0.4, 0, 0, px(70, 130)), UDim2.fromOffset(px(14, 26), px(66, 100)))
	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, px(4, 8))
	stack.Parent = said
	local u = {
		root = root,
		goal = nil,
		line = line,
		thread = thread,
		beads = {},
		next = nextOne,
		nextClip = clip,
		more = more,
		count = count,
		purse = purse,
		loot = lootAt,
		marker = mark,
		use = use,
		pause = pause,
		captions = said,
		tape = nil,
	}
	ui = u :: any
	goalTape(u)
	lay(u, true)
	lootRow(u)
	marked(u)
end

function Hud.show(yes: boolean)
	on = yes
	if ui then
		ui.root.Visible = yes
	end
	if not yes then
		glowWant = 0
	end
end
-- A new night: an empty thread, empty pockets.
function Hud.reset()
	ids, fill, have, loot = {}, 0, 0, {}
	goalText, goalFace, goalColour = "", nil, nil
	markAt = nil
	useIcon = nil
	build()
end

local lastSize = Vector2.zero
local function again()
	local v = Screen.viewport()
	if v ~= lastSize then
		lastSize = v
		build()
	end
end
Screen.Changed:Connect(again)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	build()
end)
again()

RunService.RenderStepped:Connect(function(dt)
	local u = ui
	if not u then
		return
	end
	local mark = u.marker
	if on and markAt then
		local cam = workspace.CurrentCamera
		local p, seen = cam:WorldToViewportPoint(markAt)
		mark.Visible = seen
		if seen then
			-- never under the tape or the thumbs
			local v = cam.ViewportSize
			local o = u.root.AbsolutePosition
			mark.Position = UDim2.fromOffset(
				math.clamp(p.X - o.X, px(40, 60), v.X - px(40, 60)),
				math.clamp(p.Y - o.Y, px(130, 200), v.Y * 0.8)
			)
		end
	elseif mark.Visible then
		mark.Visible = false
	end
	if glowNow > 0.004 or glowWant > 0.004 then
		glowNow += ((if on then glowWant else 0) - glowNow) * math.min(1, dt * 8)
		local turn = (glowTo - glowAngle + math.pi) % (2 * math.pi) - math.pi
		glowAngle += turn * math.min(1, dt * 10)
		local s, c = math.sin(glowAngle), math.cos(glowAngle)
		local v = glowGui.AbsoluteSize
		glow.Position = UDim2.fromScale(0.5 + s * 0.56, 0.5 - c * 0.56 * (1 - math.abs(s) * 0.4))
		glow.Size = UDim2.fromOffset(v.X * (0.34 + 0.3 * math.abs(c)), v.Y * (0.55 + 0.75 * math.abs(s)))
		glow.ImageTransparency = 1 - glowNow * 0.55
	elseif glow.ImageTransparency < 1 then
		glow.ImageTransparency = 1
	end
end)

return Hud
