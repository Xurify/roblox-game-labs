--!strict
-- The few things you see while you walk: the goal tape, the thread with one bead per doll, what you carry, and one
-- gold button on the thing you can use. Pictures and sizes come from Kit/Sewing.
--   Hud.show(on)                       everything below, or nothing (menus and views from above turn it off)
--   Hud.goal(face, text, colour?)      face: "Leah" ... or "" for the player. A new text turns the tape over
--   Hud.beads(list, fill)              one id per doll in the house, in the order they came in; fill 0 to 1 is the
--                                      clock of the next one. Call it every frame if you like
--   Hud.smash(a, b?)                   those dolls broke: their beads run into each other and burst. One alone just bursts
--   Hud.ripple(position)               a red ring around a crash that is far away or behind walls
--   Hud.goals(words or nil)            the three stars of the night under the tape, before the clock starts; nil folds them
--   Hud.all(icon or nil)               everything is found: a small gold sign on the goal tape
--   Hud.buttons(n, from?)              what you carry. from: a world position (Vector3), it flies up from there
--   Hud.treasure({ { what, got } }, from?)   ring, thimble, locket
--   Hud.close(pay, row) / Hud.crash(pay) / Hud.snap(pay)   the yellow tape measure. pay 0 shows no number
--   Hud.marker(position or nil, icon?, held?)   the gold button in the world, with E, X or, on touch, the icon. held: the
--                                      position is in front of the camera, on what you hold (keys only)
--   Hud.use(icon or nil)               the thumb button, touch only: "hand", "trap", "lever", "dance". nil = nothing in reach
--   Hud.edge(angle, strength)          a doll you cannot see: 0 ahead, math.pi / 2 right, math.pi behind. 0 to 1
--   Hud.caption(text)                  "[footsteps] left"; only when Hud.captions is on
--   Hud.fade(to, seconds, wait?)   1: the cloth covers everything, 0: it goes on to the other side
--   Hud.cover()   the same after a jump: the old picture stands still until it is covered. Yields. Hud.shut()   at once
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
-- A picture of a doll's head for the beads: fn(id) gives a fresh one, id nil = your own. Without it they show a plain
-- wooden face.
Hud.head = nil :: ((any?) -> ViewportFrame?)?
local QUAD, BACK = Enum.EasingStyle.Quad, Enum.EasingStyle.Back

-- ---------------------------------------------------------------- light and dark
-- Never a black screen: a cloth is drawn across, always the same way, in from the right and out to the left. While it
-- comes the picture stands still, so that nobody sees the jump behind it.
local EDGE = 0.05 -- so much wider than the screen on each side
local WIDE = 1 + EDGE * 2
local sheet = Instance.new("Frame")
sheet.Name = "Cloth"
sheet.Size = UDim2.fromScale(WIDE, 1)
sheet.BackgroundColor3 = Color3.new(1, 1, 1)
sheet.BorderSizePixel = 0
sheet.Active = true
sheet.Visible = false
sheet.Parent = Screen.layer("Cloth", 60, true) -- over everything, menus too
local folds = Instance.new("UIGradient")
do
	-- soft folds, not evenly wide
	local at = { 0, 0.05, 0.13, 0.2, 0.29, 0.35, 0.46, 0.53, 0.61, 0.7, 0.76, 0.86, 0.93, 1 }
	local keys = {}
	for i, t in at do
		local c = if i % 2 == 0
			then Sewing.navy:Lerp(Color3.new(1, 1, 1), 0.07)
			else Sewing.navy:Lerp(Sewing.night, 0.45)
		table.insert(keys, ColorSequenceKeypoint.new(t, c))
	end
	folds.Color = ColorSequence.new(keys)
	folds.Rotation = 4
	folds.Parent = sheet
	-- a hem on both sides: red yarn along the edge, cream stitches inside
	for side = 0, 1 do
		local hem = Instance.new("Frame")
		hem.BorderSizePixel = 0
		hem.BackgroundColor3 = Sewing.red
		hem.AnchorPoint = Vector2.new(side, 0)
		hem.Position = UDim2.fromScale(side, 0)
		hem.Size = UDim2.new(0, 7, 1, 0)
		hem.Parent = sheet
		for i = 0, 15 do
			local st = Instance.new("Frame")
			st.BorderSizePixel = 0
			st.BackgroundColor3 = Sewing.cream
			st.AnchorPoint = Vector2.new(0.5, 0.5)
			st.Position = UDim2.new(side, if side == 0 then 26 else -26, (i + 0.5) / 16, 0)
			st.Size = UDim2.new(0, 5, 0.036, 0)
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = st
			st.Parent = sheet
		end
	end
end
local RIGHT, OVER, LEFT = UDim2.fromScale(1, 0), UDim2.fromScale(-EDGE, 0), UDim2.fromScale(-WIDE, 0)
local state, ready = "off", 0 -- off, coming, on, going; ready = when it covers everything
local clothTween: Tween? = nil
local function draw(to: UDim2, time: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, after: () -> ())
	if clothTween then
		clothTween:Cancel()
	end
	local t = tween(sheet, time, style, dir, { Position = to })
	clothTween = t
	t.Completed:Connect(function(how)
		if how == Enum.PlaybackState.Completed and clothTween == t then
			after()
		end
	end)
end
local function hold(on: boolean)
	pcall(function()
		RunService:UnbindFromRenderStep("ClothHold")
	end)
	if on then
		local cam = workspace.CurrentCamera
		local still = cam.CFrame
		RunService:BindToRenderStep("ClothHold", Enum.RenderPriority.Camera.Value + 5, function()
			cam.CFrame = still
		end)
	end
end
function Hud.fade(to: number, time: number, wait: boolean?)
	if to >= 0.5 then
		if state == "off" or state == "going" then
			time = math.max(time, 0.32)
			if state == "off" then
				sheet.Position = RIGHT
			end
			state, ready = "coming", os.clock() + time
			sheet.Visible = true
			folds.Offset = Vector2.new(0.05, 0)
			tween(folds, time + 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Offset = Vector2.zero })
			draw(OVER, time, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, function()
				state = "on"
			end)
		end
		if wait and state == "coming" then
			task.wait(math.max(0, ready - os.clock()))
			hold(false)
		end
	elseif state == "coming" or state == "on" then
		local function go()
			hold(false)
			state = "going"
			tween(folds, 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Offset = Vector2.new(-0.05, 0) })
			draw(LEFT, math.clamp(time, 0.42, 0.6), Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut, function()
				state = "off"
				sheet.Visible = false
			end)
		end
		if state == "on" or os.clock() >= ready then
			go()
		else
			task.delay(ready - os.clock(), function()
				if state == "coming" or state == "on" then
					go()
				end
			end)
		end
	end
end
-- The world has just jumped, or is about to: the last picture stays until the cloth covers it. Yields.
function Hud.cover()
	if state == "on" then
		return
	end
	hold(true)
	Hud.fade(1, 0.26, true)
	hold(false)
end
-- At once, only for the very first moment.
function Hud.shut()
	sheet.Position = OVER
	sheet.Visible = true
	state = "on"
end

-- The open mirror of night 3, close to your eyes. 0 to 1.
local silver = Instance.new("Frame")
silver.Name = "Silver"
silver.Size = UDim2.fromScale(1, 1)
silver.BackgroundColor3 = Color3.fromRGB(206, 224, 240)
silver.BackgroundTransparency = 1
silver.BorderSizePixel = 0
silver.Parent = dark
local gone: Tween? = nil
function Hud.silver(a: number)
	if gone then
		gone:Cancel()
		gone = nil
	end
	silver.BackgroundTransparency = 1 - a
end
function Hud.clear(time: number)
	gone = tween(silver, time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 1 })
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
local markAt: Vector3?, markIcon, markHeld = nil, "hand", false
local goals: { string }? = nil
local allIcon: string? = nil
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
	nextRing: ImageLabel,
	nextBead: ImageLabel?,
	nextClip: Frame,
	goals: Frame?,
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
	if allIcon then
		local size = px(34, 62)
		local s = if allIcon == "button"
			then Sewing.button(t.root, size)
			else Sewing.icon(t.root, allIcon, size, Sewing.gold)
		s.Name = "All"
		s.AnchorPoint = Vector2.new(0, 0.5)
		s.Position = UDim2.new(1, px(5, 10), 0.5, 0)
	end
end
function Hud.all(icon: string?)
	if icon == allIcon then
		return
	end
	allIcon = icon
	local u = ui
	if not u then
		return
	end
	goalTape(u)
	local t = u.goal
	local s = t and t.root:FindFirstChild("All")
	if s then
		Motion.pop(s :: GuiObject, 1.8)
	end
end

-- star outlines with a few plain words, side by side
local function goalRow(u: any, fresh: boolean)
	if u.goals then
		u.goals:Destroy()
		u.goals = nil
	end
	u.line.Visible = goals == nil
	local list = goals
	if not list then
		return
	end
	local star, step = px(34, 74), px(128, 250)
	local tall = false
	for _, word in list do
		tall = tall or #word > 14
	end
	local f = Sewing.frame(
		u.root,
		"Goals",
		UDim2.fromOffset(step * #list + px(8, 20), px(if tall then 92 else 66, if tall then 186 else 138)),
		UDim2.new(0.5, 0, 0, px(54, 108)),
		Vector2.new(0.5, 0)
	)
	u.goals = f
	local cloth = Sewing.frame(f, "Cloth", UDim2.fromScale(1, 1), UDim2.new())
	cloth.BackgroundColor3 = Sewing.night
	cloth.BackgroundTransparency = 0.28
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, px(10, 20))
	corner.Parent = cloth
	for i, word in list do
		local x = (i - 0.5) * step + px(4, 10)
		local s = Sewing.star(f, star, false)
		s.AnchorPoint = Vector2.new(0.5, 0)
		s.Position = UDim2.fromOffset(x, px(3, 8))
		local t = Sewing.text(f, word, px(18, 34), Sewing.cotton, true)
		t.TextWrapped = true
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.LineHeight = 0.88
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Size = UDim2.fromOffset(step - px(8, 16), px(50, 96))
		t.Position = UDim2.fromOffset(x, star + px(4, 13))
		if fresh and not calm() then
			Motion.enter(s, 0.4 + i * 0.05, 5, 0.5)
		end
	end
end
function Hud.goals(list: { string }?)
	local was = goals
	goals = list
	local u = ui
	if not u then
		return
	end
	local f = u.goals
	if list or not was or not f or calm() then
		goalRow(u, true)
		return
	end
	-- folded up under the tape
	u.goals = nil
	f.ClipsDescendants = true
	tween(f, 0.22, QUAD, IN, {
		Size = UDim2.fromOffset(f.Size.X.Offset, 0),
		Position = f.Position - UDim2.fromOffset(0, px(14, 30)),
	}).Completed:Once(function()
		f:Destroy()
		if ui == u and not goals then
			u.line.Visible = true
			Motion.enter(u.line, 0.7, 6, 0.6)
		end
	end)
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

-- a bead with the head of the doll it stands for: your hair, your collar
local function face(pic: ImageLabel, size: number, id: any?)
	local own = Hud.head
	local bust = own and own(id)
	if not bust then
		return
	end
	Sewing.asBack(pic)
	-- as wide as the disc, standing on its lower edge; the hair may reach over the top
	bust.AnchorPoint = Vector2.new(0.5, 1)
	bust.Position = UDim2.fromScale(0.5, 0.93)
	bust.Size = UDim2.fromOffset(size, size * 2.4 / 2.05)
	bust.ZIndex = pic.ZIndex + 1
	bust.Parent = pic
	local lids = Sewing.lids(pic, size * 0.76)
	lids.AnchorPoint = Vector2.new(0.5, 0.5)
	lids.Position = UDim2.fromScale(0.5, 0.375)
	lids.ZIndex = pic.ZIndex + 2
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
			face(pic, size, id)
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
			-- red: the next one is about to come in
			local soon = full > 1 - 2.5 / 15
			u.nextRing.ImageColor3 = if soon then Sewing.red else Color3.new(1, 1, 1)
			local b = u.nextBead
			if b and full > 0.02 and Hud.head then
				u.nextBead = nil
				face(b, b.Size.X.Offset, nil)
			end
		end
	end
end

-- Wood flying across the glass: splinters and halves of beads, each with its own speed.
type Bit = { g: GuiObject, x: number, y: number, vx: number, vy: number, spin: number, life: number }
local bits: { Bit } = {}
local function burst(u: any, x: number, y: number, size: number, beads: number)
	local rng = Random.new()
	local function fling(g: GuiObject, vx: number, vy: number, spin: number, life: number)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromOffset(x, y)
		g.ZIndex = 7
		table.insert(bits, { g = g, x = x, y = y, vx = vx, vy = vy, spin = spin, life = life })
	end
	for n = 1, beads do
		local l, r = Sewing.halves(u.root, size * 1.1)
		local out = if n == 1 then 1 else 0.55
		fling(l, -size * rng:NextNumber(5, 7) * out, -size * rng:NextNumber(3, 6), -rng:NextNumber(200, 420), 0.8)
		fling(r, size * rng:NextNumber(5, 7) * out, -size * rng:NextNumber(3, 6), rng:NextNumber(200, 420), 0.8)
	end
	for i = 1, 9 * beads do
		local a = rng:NextNumber(0, math.pi * 2)
		local fast = size * rng:NextNumber(5, 13)
		local g = Sewing.frame(
			u.root,
			"Splinter",
			UDim2.fromOffset(math.max(2, size * rng:NextNumber(0.06, 0.12)), size * rng:NextNumber(0.25, 0.6))
		)
		g.BackgroundTransparency = 0
		g.BackgroundColor3 = Color3.fromHex(if i % 3 == 0 then "F6D9A4" elseif i % 3 == 1 then "D9A56C" else "8E5A31")
		g.Rotation = math.deg(a) + 90
		fling(
			g,
			math.cos(a) * fast,
			math.sin(a) * fast - size * 3,
			rng:NextNumber(-500, 500),
			rng:NextNumber(0.5, 0.85)
		)
	end
	-- the ring of the hit
	local ring = Sewing.hoop(u.root, Sewing.red)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(x, y)
	ring.Size = UDim2.fromOffset(size * 0.8, size * 0.8)
	ring.ZIndex = 6
	tween(ring, 0.3, QUAD, OUT, { Size = UDim2.fromOffset(size * 3.4, size * 3.4), ImageTransparency = 1 }).Completed:Once(
		function()
			ring:Destroy()
		end
	)
end
local function flying(dt: number)
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.life -= dt
		if b.life <= 0 or not b.g.Parent then
			b.g:Destroy()
			table.remove(bits, i)
			continue
		end
		b.vy += px(700, 1400) * dt
		b.x += b.vx * dt
		b.y += b.vy * dt
		b.g.Position = UDim2.fromOffset(b.x, b.y)
		b.g.Rotation += b.spin * dt
		local fade = math.clamp(1 - b.life / 0.25, 0, 1)
		if b.g:IsA("ImageLabel") then
			b.g.ImageTransparency = fade
		else
			b.g.BackgroundTransparency = fade
		end
	end
end

function Hud.smash(a: any, b: any?)
	local u = ui
	local run: { Frame } = {}
	for _, id in { a, b } do
		local i = table.find(ids, id)
		if i then
			table.remove(ids, i)
		end
		local bead = u and u.beads[id]
		if u and bead then
			u.beads[id] = nil
			local f = bead.frame
			local p = f.AbsolutePosition - u.root.AbsolutePosition + f.AbsoluteSize / 2
			f.Parent = u.root
			f.Position = UDim2.fromOffset(p.X, p.Y)
			f.ZIndex = 5
			table.insert(run, f)
		end
	end
	if not u then
		return
	end
	if #run == 0 then
		lay(u)
		return
	end
	local size = px(32, 64)
	local x, y = 0, 0
	for _, f in run do
		x += f.Position.X.Offset / #run
		y += f.Position.Y.Offset / #run
	end
	if calm() then
		for _, f in run do
			f:Destroy()
		end
		lay(u)
		return
	end
	local shown = on
	-- a step back, then into each other
	for _, f in run do
		local s = Motion.scaleOf(f)
		s.Scale = 1
		tween(s, 0.28, QUAD, OUT, { Scale = 1.4 })
		local away = math.sign(f.Position.X.Offset - x) * size * 0.35
		tween(f, 0.12, QUAD, OUT, { Position = UDim2.fromOffset(f.Position.X.Offset + away, y) })
		task.delay(0.12, function()
			if f.Parent then
				tween(f, 0.16, QUAD, IN, { Position = UDim2.fromOffset(x + math.sign(away) * size * 0.4, y) })
			end
		end)
	end
	task.delay(0.28, function()
		for _, f in run do
			f:Destroy()
		end
		if ui == u then
			if shown and on then
				burst(u, x, y, size * 1.3, #run)
			end
			lay(u)
		end
	end)
end

-- A red ring on the glass around a crash far away: at 100 studs a doll is only 30 pixels tall.
function Hud.ripple(at: Vector3)
	local u = ui
	if not u or not on or calm() then
		return
	end
	local ring = Sewing.hoop(u.root, Sewing.red)
	ring.Name = "Ripple"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.ZIndex = 0
	local t0 = os.clock()
	local c: RBXScriptConnection
	c = RunService.RenderStepped:Connect(function()
		local k = (os.clock() - t0) / 0.9
		if k >= 1 or not ring.Parent then
			c:Disconnect()
			ring:Destroy()
			return
		end
		local p, seen = workspace.CurrentCamera:WorldToViewportPoint(at)
		local w = px(30, 60) + px(110, 220) * (1 - (1 - k) ^ 3)
		ring.Visible = seen
		ring.Size = UDim2.fromOffset(w, w)
		ring.Position = UDim2.fromOffset(p.X - u.root.AbsolutePosition.X, p.Y - u.root.AbsolutePosition.Y)
		ring.ImageTransparency = k * k
	end)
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
function Hud.snap(pay: number)
	measure("Snap!", pay)
end

local function marked(u: any)
	local key = Sewing.key(markIcon)
	Sewing.setCoat(u.marker, if key ~= "" then key else markIcon, true)
end
function Hud.marker(at: Vector3?, icon: string?, held: boolean?)
	if held and Sewing.touch() then
		at = nil -- the thumb button says it
	end
	markHeld = held == true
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
		UDim2.new(0.5, 0, 0, px(41, 82)),
		Vector2.new(0.5, 0)
	)
	local thread = Sewing.thread(line)
	thread.Size = UDim2.fromScale(1, 1)
	local size = px(32, 64)
	local nextOne = Sewing.frame(line, "Next", UDim2.fromOffset(size, size), nil, Vector2.new(0.5, 0.5))
	nextOne.ZIndex = 2
	local empty = Sewing.dashes(nextOne, size * 1.08)
	empty.AnchorPoint = Vector2.new(0.5, 0.5)
	empty.Position = UDim2.fromScale(0.5, 0.5)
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
	if Sewing.key() == "E" then
		local key = Sewing.text(root, "P", px(20, 36), Sewing.cotton, true)
		key.Name = "PauseKey"
		key.AnchorPoint = Vector2.new(0.5, 0)
		key.Size = UDim2.fromOffset(px(30, 50), px(24, 42))
		key.Position = UDim2.new(1, -edge - px(28, 45), 0, px(62, 108))
	end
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
		nextRing = empty,
		nextBead = inner,
		goals = nil,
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
	goalRow(u, false)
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
	goals, allIcon = nil, nil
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
	flying(dt)
	local mark = u.marker
	if on and markAt then
		local cam = workspace.CurrentCamera
		local p, seen = cam:WorldToViewportPoint(if markHeld then cam.CFrame * markAt else markAt)
		mark.Visible = seen
		if seen then
			-- never under the tape or the thumbs
			local v = cam.ViewportSize
			local o = u.root.AbsolutePosition
			mark.Position = UDim2.fromOffset(
				math.clamp(p.X - o.X, px(40, 60), v.X - px(40, 60)),
				math.clamp(p.Y - o.Y, px(130, 200), if markHeld then v.Y - o.Y - px(40, 60) else v.Y * 0.8)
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
