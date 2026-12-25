--!strict
-- On-screen graphics that come and go: the announcer slab, disaster wipes, ticket stubs,
-- starburst numbers, the live-event chip and the hurt edge.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Zone = require(ReplicatedStorage.Shared.Sim.Zone)

local Burst = require(script.Parent.Live.Burst)
local Cast = require(script.Parent.Cast.Cast)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Paint = require(script.Parent.Kit.Paint)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Sound = require(script.Parent.Sound)
local Stage = require(script.Parent.Kit.Stage)
local Ui = require(script.Parent.Ui)

local Fx = {}
local new, label = Ui.new, Ui.label
local V2, off, scale = Vector2.new, UDim2.fromOffset, UDim2.fromScale

local gui: ScreenGui
local root: Frame -- scaled to the design height
local wide: Frame -- full width, unscaled
local rootScale: UIScale
local burst: Content? = nil

local KIND = {
	gold = { P.Mustard, "trophy" },
	mutation = { P.Orange, "star" },
	prime = { P.Mustard, "clock" },
	unlock = { P.Teal, "gift-box" },
	director = { P.Tomato, "megaphone" },
	good = { P.Teal, "check-large" },
	bad = { P.Tomato, "triangle-exclamation" },
	elim = { P.Tomato, "party-cracker" },
	cyan = { P.Teal, "two-arrows-left-right" },
	info = { P.Orange, "microphone" },
} :: { [string]: { any } }

-- ------------------------------------------------------------ announcer slab
-- Nothing is announced over a replay: tickets and slabs wait for the programme to come back.
local hushed = false
function Fx.hush(on: boolean)
	hushed = on
	root.Visible = not on
end
Fx.covered = nil :: (() -> boolean)? -- true while a menu is open: banners skip it and announcements wait
local function covered(): boolean
	local f = Fx.covered
	return f ~= nil and f()
end
local queue: { { text: string, kind: string } } = {}
local talking = false
local lastDisaster = 0
-- One lane under the score bug. News has it while it speaks and the disaster timer waits a row lower.
local LANE, ROW = 88, 62
local chip: Frame? = nil
local function chipAt(): UDim2
	return UDim2.new(0.5, 0, 0, if talking then LANE + ROW else LANE)
end
local function moveChip()
	if chip then
		Motion.spring(chip, { Position = chipAt() }, 5, 1)
	end
end
local function speak()
	if talking then
		return
	end
	talking = true
	while hushed or covered() do
		task.wait(0.2)
	end
	if chip then
		moveChip()
		task.wait(0.16)
	end
	while #queue > 0 do
		while hushed or covered() do
			task.wait(0.2)
		end
		local item = table.remove(queue, 1) :: any
		local k = KIND[item.kind] or KIND.info
		local slab: Frame = new("Frame", root, {
			Name = "Slab",
			AnchorPoint = V2(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, LANE),
			Size = off(0, 52),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = P.Cream,
			Corner = 10,
			Stroke = { P.ChocolateDark, 3 },
			ZIndex = 1,
		})
		new("UIListLayout", slab, {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
		})
		new("UIPadding", slab, { PaddingRight = UDim.new(0, 20) })
		local lead: Frame =
			new("Frame", slab, { Size = UDim2.new(0, 58, 1, 0), BackgroundColor3 = k[1], Corner = 10, LayoutOrder = 1 })
		local i = Icons.make(lead, k[2], 30, if k[1] == P.Mustard then P.ChocolateDark else P.Cream)
		i.Size = scale(1, 1)
		local t = label(slab, item.text, 27, P.ChocolateDark, { font = Ui.Strong, auto = true })
		t.LayoutOrder = 2
		Motion.enter(slab, 0.5, 4.4, 0.6)
		Sfx.play("slab")
		task.wait(if #queue > 1 then 1.3 else 2.5)
		-- goes where it stands: sliding away would cross the score bug
		Motion.spring(Motion.scaleOf(slab), { Scale = 0 }, 5, 1)
		task.wait(0.15)
		slab:Destroy()
	end
	talking = false
	moveChip()
end
function Fx.announce(text: string, kind: string?)
	local k = kind or "info"
	task.spawn(function()
		if k == "director" then
			task.wait(0.15)
			if os.clock() - lastDisaster < 1.5 then
				return
			end
		end
		if #queue >= 3 then
			table.remove(queue, 1)
		end
		table.insert(queue, { text = text, kind = k })
		speak()
	end)
end

-- ------------------------------------------------------------ ticket stubs
local stubs: { Frame } = {}
local function stack()
	for i, s in stubs do
		Motion.spring(s, { Position = UDim2.new(0, 20, 1, -(164 + (#stubs - i) * 62)) }, 4, 0.7)
	end
end
local ticket
function Fx.toast(text: string, kind: string?)
	task.spawn(function()
		while hushed do
			task.wait(0.2)
		end
		ticket(text, kind)
	end)
end
function ticket(text: string, kind: string?)
	local k = KIND[kind or "info"] or KIND.info
	local t: Frame = new("Frame", root, {
		Name = "Ticket",
		AnchorPoint = V2(0, 1),
		Position = UDim2.new(0, -500, 1, -164),
		Size = off(0, 52),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = P.Cream,
		Corner = 8,
		Stroke = { P.ChocolateDark, 3 },
	})
	new("UIListLayout", t, {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	})
	new("UIPadding", t, { PaddingRight = UDim.new(0, 18) })
	local stub: Frame =
		new("Frame", t, { Size = UDim2.new(0, 44, 1, 0), BackgroundColor3 = k[1], Corner = 8, LayoutOrder = 1 })
	Icons.make(stub, k[2], 23, if k[1] == P.Mustard then P.ChocolateDark else P.Cream).Size = scale(1, 1)
	for i = 0, 3 do
		new("Frame", stub, {
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.new(1, 0, 0, 8 + i * 12),
			Size = off(5, 5),
			BackgroundColor3 = P.ChocolateDark,
			Corner = 3,
			ZIndex = 3,
		})
	end
	label(t, text, 24, P.ChocolateDark, { font = Ui.Strong, auto = true }).LayoutOrder = 2
	table.insert(stubs, t)
	if #stubs > 3 then
		local old = table.remove(stubs, 1) :: Frame
		old:Destroy()
	end
	stack()
	Sfx.play(if kind == "bad" then "deny" else "ticket")
	task.delay(3.4, function()
		local at = table.find(stubs, t)
		if at then
			table.remove(stubs, at)
			Motion.spring(t, { Position = UDim2.new(0, -560, 1, t.Position.Y.Offset) }, 3, 1, function()
				t:Destroy()
			end)
			stack()
		end
	end)
end

-- ------------------------------------------------------------ rainbow wipe with a title on it
local wiping = false
local function wipe(title: string, sub: string, icon: string, hold: number)
	if wiping then
		return
	end
	wiping = true
	local k = Screen.scale() * (if Screen.compact() then 0.62 else 1)
	local host: Frame = new("Frame", wide, {
		Name = "Wipe",
		AnchorPoint = V2(0, 0.5),
		Position = scale(0, 0.27),
		Size = UDim2.new(1, 0, 0, 132 * k),
		BackgroundTransparency = 1,
	})
	local bands = { P.ChocolateDark, P.Tomato, P.Orange, P.Mustard, P.Teal, P.ChocolateDark }
	local parts = {}
	for i, c in bands do
		local tall = if i == 1 or i == 6 then 0.06 else 0.22
		local y = if i == 1 then 0 elseif i == 6 then 0.94 else 0.06 + (i - 2) * 0.22
		local f: Frame =
			new("Frame", host, { Position = scale(0, y), Size = UDim2.new(0, 0, tall, 1), BackgroundColor3 = c })
		parts[i] = f
		task.delay(i * 0.035, function()
			Motion.tween(f, 0.26, { Size = UDim2.new(1, 0, tall, 1) }, Enum.EasingStyle.Quart)
		end)
	end
	Sfx.play("whoosh")
	task.wait(0.2)
	local body: Frame = new("Frame", host, { Size = scale(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
	local disc: Frame = new("Frame", body, {
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.5),
		Size = off(150 * k, 150 * k),
		BackgroundColor3 = P.Cream,
		Corner = 75 * k,
		Stroke = { P.ChocolateDark, 6 * k },
		ZIndex = 6,
	})
	new("Frame", disc, {
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.5),
		Size = scale(0.84, 0.84),
		BackgroundTransparency = 1,
		Corner = 63 * k,
		Stroke = { P.Tomato, 5 * k },
	})
	Icons.make(disc, icon, 84 * k, P.TomatoDark).Size = scale(1, 1)
	local word = Ui.lettering(body, title, 76 * k, {
		size = off(900 * k, 90 * k),
		pos = UDim2.new(0.5, -70 * k, 0.5, if sub ~= "" then -14 * k else 6 * k),
		anchor = V2(0, 0.5),
		align = "left",
		z = 5,
	}, { P.ChocolateDark }, 5 * k)
	local bounds = word.layers[1].TextBounds.X
	-- keep the disc and the word centred together
	local total = bounds + 170 * k
	disc.Position = UDim2.new(0.5, -total / 2 + 75 * k, 0.5, 0)
	word.root.Position = UDim2.new(0.5, -total / 2 + 172 * k, 0.5, if sub ~= "" then -12 * k else 6 * k)
	if sub ~= "" then
		label(body, sub, 30 * k, P.Cream, {
			font = Ui.Strong,
			size = off(700 * k, 36 * k),
			pos = UDim2.new(0.5, -total / 2 + 174 * k, 0.5, 26 * k),
			align = "left",
			z = 6,
			ink = P.ChocolateDark,
			inkWidth = 3 * k,
		})
	end
	Motion.enter(disc, 0.2, 4, 0.42)
	Motion.enter(word.root, 0.6, 4, 0.5)
	Motion.impulse(disc, "Rotation", 240, 3, 0.4)
	task.wait(hold)
	body:Destroy()
	for i, f in parts do
		f.AnchorPoint = V2(1, 0)
		f.Position = UDim2.fromScale(1, f.Position.Y.Scale)
		task.delay(i * 0.03, function()
			Motion.tween(
				f,
				0.22,
				{ Size = UDim2.new(0, 0, f.Size.Y.Scale, 1) },
				Enum.EasingStyle.Quart,
				Enum.EasingDirection.In
			)
		end)
	end
	task.wait(0.45)
	host:Destroy()
	wiping = false
end
Fx.wipe = function(title: string, sub: string?, icon: string?, hold: number?)
	if covered() then
		return
	end
	task.spawn(wipe, title, sub or "", icon or "star", hold or 1.3)
end

-- ------------------------------------------------------------ live-event chip under the score bug
local wordUntil = 0
local WIPE_SECONDS = 2
local function timer(name: string, icon: string, life: number, left: number)
	local c: Frame = new("Frame", root, {
		Name = "Chip",
		AnchorPoint = V2(0.5, 0),
		Position = chipAt(),
		Size = off(math.max(230, #name * 16 + 84), 42),
		BackgroundColor3 = P.ChocolateDark,
		Corner = 21,
		Stroke = { P.Cream, 3 },
		ClipsDescendants = false,
		ZIndex = 0,
	})
	chip = c
	local fill: Frame = new("Frame", c, { Size = scale(left / life, 1), BackgroundColor3 = P.TomatoDark, Corner = 21 })
	local ic = Icons.make(c, icon, 26, P.Mustard)
	ic.Position = off(14, 8)
	ic.ZIndex = 3
	label(
		c,
		string.upper(name),
		23,
		P.Cream,
		{ font = Ui.Display, pos = off(48, 2), size = UDim2.new(1, -60, 1, 0), z = 3 }
	)
	Motion.tween(fill, left, { Size = scale(0, 1) }, Enum.EasingStyle.Linear)
	task.delay(left, function()
		if chip == c then
			chip = nil
		end
		c:Destroy()
	end)
end
local introduced = 0 -- disasters that already had the full banner
function Fx.disaster(d: any)
	local now = os.clock()
	lastDisaster = now
	local icon = Show.EVENT_ICON[d.id] or "circle-star"
	local by = if d.free then "The audience voted for it" else `Courtesy of {d.by}`
	-- a knockout word keeps the screen to itself; the alarm does not wait
	local hold = math.max(0, wordUntil - now)
	introduced += 1
	local small = Zone.bannerMode(introduced, Config.Zone.FullBanners) == "pill"
	task.delay(hold, function()
		-- nor does a banner cross a replay; the timer chip is there when the show comes back
		if not hushed and not small then
			Fx.wipe(string.upper(d.name) .. "!", by, icon, 1.35)
		end
	end)
	Sfx.play("alarm")
	Show.flash(icon, d.name)
	Show.talk(2.4, "evil")
	Motion.shake(0.25)
	if chip then
		chip:Destroy()
		chip = nil
	end
	-- the timer takes over when the banner with the same name has gone
	local life = d.duration or 0
	local left = life - hold - (if small then 0 else WIPE_SECONDS)
	if small then
		left = math.max(left, 2.4)
		life = math.max(life, left)
	end
	if left > 1 then
		task.delay(life - left, function()
			if lastDisaster == now then
				timer(d.name, icon, life, left)
			end
		end)
	end
end

-- ------------------------------------------------------------ in-world numbers
local function board(pos: Vector3, w: number, h: number): (BillboardGui, Frame)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	local b = Instance.new("BillboardGui")
	b.Adornee = a
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.Size = off(w, h)
	b.MaxDistance = 160
	b.Parent = gui
	local f: Frame = new("Frame", b, { Size = scale(1, 1), BackgroundTransparency = 1 })
	b.Destroying:Connect(function()
		a:Destroy()
	end)
	return b, f
end
local function rise(b: BillboardGui, life: number)
	Motion.tween(b, life, { StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0) }, Enum.EasingStyle.Quad)
	task.delay(life, function()
		b:Destroy()
	end)
end

function Fx.popup(pos: Vector3, text: string, color: Color3?, px: number?)
	local k = Screen.scale()
	local size = px or 28
	local b, f = board(pos, 320 * k, size * 2.1 * k)
	label(f, text, size * k, color or P.Mustard, { font = Ui.Wide, ink = P.ChocolateDark, inkWidth = 4 * k })
	Motion.enter(f, 0.3, 4.5, 0.4)
	rise(b, 1)
end

-- What came out of a prize trunk: little pictures, not words.
function Fx.loot(d: any)
	local k = Screen.scale()
	local list: { { id: string, n: number } } = {}
	for _, it in
		{ { id = "Plank", n = d.wood or 0 }, { id = "Tape", n = d.scrap or 0 }, { id = "Dinner", n = d.dinner or 0 } }
	do
		if it.n > 0 then
			table.insert(list, it)
		end
	end
	if #list == 0 then
		return
	end
	local b, f = board(d.pos + Vector3.new(0, 1, 0), #list * 104 * k, 74 * k)
	for i, it in list do
		local c: Frame = new("Frame", f, {
			Position = off((i - 1) * 104 * k, 0),
			Size = off(98 * k, 64 * k),
			BackgroundColor3 = P.Cream,
			Corner = 16 * k,
			Stroke = { P.ChocolateDark, 3 * k },
		})
		local t: MeshPart? = Cast.templates[it.id]
		if t then
			Stage.show(c, t, { yaw = 35, pitch = 28, zoom = 1.1 }).Size = scale(0.62, 1)
		end
		label(
			c,
			`+{it.n}`,
			26 * k,
			P.TomatoDark,
			{ font = Ui.Wide, pos = scale(0.52, 0), size = scale(0.44, 1), z = 3 }
		)
	end
	Motion.enter(f, 0.3, 4, 0.42)
	rise(b, 1.5)
end

local hurt: { Frame } = {}
function Fx.hit(d: any)
	if d.taken then
		for _, f in hurt do
			f.BackgroundTransparency = math.clamp(0.92 - (d.amount or 0) * 0.03, 0.45, 0.92)
			Motion.tween(f, 0.6, { BackgroundTransparency = 1 })
		end
		Motion.shake(math.clamp((d.amount or 0) * 0.025, 0.08, 0.4))
		Sfx.play("ouch", { power = math.clamp((d.amount or 0) / 30, 0.2, 1) })
		return
	end
	if typeof(d.pos) ~= "Vector3" then
		return
	end
	local k = Screen.scale()
	local big = (d.amount or 0) >= 20
	local size = (if big then 128 else 104) * k
	local b, f = board(d.pos + Vector3.new(math.random() - 0.5, 1.2, math.random() - 0.5), size, size)
	if burst then
		local im: ImageLabel = new(
			"ImageLabel",
			f,
			{ Size = scale(1, 1), Rotation = math.random(-20, 20), ImageColor3 = if big then P.Tomato else P.Mustard }
		)
		im.ImageContent = burst :: Content
	end
	label(
		f,
		tostring(math.floor(d.amount or 0)),
		(if big then 42 else 34) * k,
		if big then P.Cream else P.ChocolateDark,
		{ font = Ui.Wide, z = 3, ink = if big then P.ChocolateDark else P.Cream, inkWidth = 2 * k }
	)
	Motion.enter(f, 0.2, 5, 0.36)
	rise(b, 0.75)
	Motion.shake(if big then 0.28 else 0.18)
	Motion.kickFov(if big then -2.4 else -1.4)
	Burst.stars(d.pos, if big then 6 else 4, 1)
	Sfx.play("bonk", { at = d.pos, power = math.clamp((d.amount or 0) / 30, 0.3, 1) })
end

-- A big word leaves where it stands, so it never crosses the score bug or the news on its way out.
local function strike(obj: GuiObject)
	Motion.spring(Motion.scaleOf(obj), { Scale = 0 }, 4, 1)
	task.delay(0.3, function()
		obj:Destroy()
	end)
end
local WORDS = { "CANCELLED!", "WRITTEN OUT!", "OFF AIR!", "BONKED!", "NO ENCORE!" }
local wordAt = 0
-- A wall came down on somebody and it was you who dropped it.
local wallAt = 0
function Fx.timber(hits: number)
	wallAt = os.clock()
	Sound.applause(1.4, 0.8)
	Sfx.play("laugh")
	if hits > 1 then
		Fx.announce(`{hits} contestants under the scenery`, "gold")
	end
end
-- You set off a countdown and it went all the way.
function Fx.run(count: number)
	local w = Ui.lettering(
		root,
		"ALL FALL DOWN!",
		74,
		{ size = off(1000, 110), pos = UDim2.fromScale(0.5, 0.27), anchor = V2(0.5, 0.5), z = 7 }
	)
	w.root.Rotation = 3
	Motion.enter(w.root, 0.3, 4.2, 0.38)
	Motion.kickFov(-5)
	Sound.applause(2.4, 1)
	Sfx.play("fanfare")
	Fx.announce(`{count} pieces of scenery, one bonk`, "gold")
	task.delay(1.6, function()
		strike(w.root)
	end)
end
function Fx.knockout(n: number)
	wordAt = wordAt % #WORDS + 1
	local y = if os.clock() - lastDisaster < 1.8 then 0.48 else 0.3
	wordUntil = os.clock() + 1.3
	local w = Ui.lettering(
		root,
		if n == 2
			then "DOUBLE BILL!"
			elseif n == 3 then "HAT TRICK!"
			elseif os.clock() - wallAt < 0.6 then "FLATTENED!"
			else WORDS[wordAt],
		78,
		{ size = off(900, 110), pos = UDim2.fromScale(0.5, y), anchor = V2(0.5, 0.5), z = 8 }
	)
	w.root.Rotation = -4
	Motion.enter(w.root, 0.3, 4.2, 0.38)
	Motion.shake(0.45)
	Motion.kickFov(-5)
	Sfx.play("ko")
	Sound.applause(1.8, 1)
	task.delay(1.15, function()
		strike(w.root)
	end)
end

function Fx.init()
	gui = Screen.layer("Graphics", 34)
	local bleed = Screen.layer("GraphicsWide", 35, true)
	wide = new("Frame", bleed, { Size = scale(1, 1), BackgroundTransparency = 1, Name = "Wide" })
	root = new("Frame", gui, {
		Size = scale(1, 1),
		BackgroundTransparency = 1,
		Name = "Root",
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.5),
	})
	rootScale = Instance.new("UIScale")
	rootScale.Parent = root
	Screen.onLayout(function()
		local k = Screen.scale() * (if Screen.compact() then 0.72 else 1)
		if Screen.compact() then
			k = 0.66
		end
		rootScale.Scale = k
		root.Size = scale(1 / k, 1 / k)
	end)
	for i, a in
		{
			{ V2(0, 0), scale(0.12, 1), 0 },
			{ V2(1, 0), scale(0.12, 1), 180 },
			{ V2(0, 0), scale(1, 0.16), 90 },
			{ V2(0, 1), scale(1, 0.2), 270 },
		}
	do
		local f: Frame = new("Frame", wide, {
			Name = "Hurt" .. i,
			AnchorPoint = a[1] :: any,
			Position = scale((a[1] :: any).X, (a[1] :: any).Y),
			Size = a[2] :: any,
			BackgroundColor3 = P.Tomato,
			BackgroundTransparency = 1,
			ZIndex = 0,
		})
		new("UIGradient", f, { Rotation = a[3], Transparency = NumberSequence.new(0.2, 1) })
		hurt[i] = f
	end
	Lighting:SetAttribute("Show", true)
end
-- Paints the comic starburst used behind numbers. Runs behind the title card.
function Fx.prepare()
	burst = Paint.image(160, 160, function(x, y)
		local dx, dy = x - 80, y - 80
		local r = math.sqrt(dx * dx + dy * dy)
		local a = math.atan2(dy, dx)
		local saw = math.abs((a / math.pi * 6) % 1 - 0.5) * 2
		local edge = 52 + 24 * saw
		local out = 1 - Paint.smooth(edge - 1.2, edge + 1.2, r)
		local inner = 1 - Paint.smooth(edge * 0.88 - 1, edge * 0.88 + 1, r)
		-- white face (tinted by ImageColor3) with a dark rim
		local v = 0.18 + 0.82 * inner
		return v, v * (0.9 + 0.1 * inner), v, out
	end)
end

return Fx
