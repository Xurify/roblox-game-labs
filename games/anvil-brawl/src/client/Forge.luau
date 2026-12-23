--!strict
-- The Forge: the weapon hangs live over a real workbench (Art/Bench) while drawers of parts, a balance
-- scale, a boiler gauge and three dials sit around it. Drag or click a part onto a glowing ring.
-- The budget check is the same Blueprint.validate the server runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Paint = require(Kit.Paint)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Stage = require(Kit.Stage)
local Bench = require(script.Parent.Art.Bench)
local WeaponArt = require(script.Parent.Art.WeaponArt)
local Net = require(script.Parent.Net)
local Sound = require(script.Parent.Sound)
local UI = require(script.Parent.UI)
local Walk = require(script.Parent.Walk)
ReplicatedStorage:WaitForChild("Shared", 10)
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Blueprint = require(Shared.Sim.Blueprint)

local P = UI.P
local C = UI.C
local G = Config.Grid
local V2 = Vector2.new

local Forge = {}
Forge.onOpen = function() end :: () -> ()
Forge.onClose = function() end :: () -> ()

type Placement = { p: string, x: number, y: number }

local layer: ScreenGui
local groups: { [string]: { root: GuiObject, home: UDim2, off: UDim2 } } = {}
local cells: { { b: ImageButton, x: number, y: number } } = {}
local drawers: { [string]: any } = {}
local slotRow: Frame
local nameBox: TextBox
local guideTag: Frame
local guideText: TextLabel
local forgeBtn: UI.Button
local traitRow: Frame
local shade: Frame

local parts: { Placement } = {}
local selected = "handle"
local slotIx = 1
local built = false
local isOpen = false
local busy = false
local stepConn: RBXScriptConnection? = nil
local stepFrame: (number) -> ()
local focusCell: any = nil -- the cell the bell tower told you to change
local hoverCell: { x: number, y: number }? = nil
local drag: { id: string, moved: boolean, from: Vector2 }? = nil
local seenParts: { [string]: boolean } = {}
local undo: { { Placement } } = {}

local function find(x: number, y: number): number?
	for i, pl in parts do
		if pl.x == x and pl.y == y then
			return i
		end
	end
	return nil
end

local function unlockedSet(): { [string]: boolean }
	local set = {}
	local s = Net.state
	if s and s.unlocked then
		for _, id in s.unlocked do
			set[id] = true
		end
	end
	return set
end

local function guideStep(): Placement?
	local s = Net.state
	if not (s and s.tutorial == 1) then
		return nil
	end
	for _, want in Config.Presets.rocketHammer.parts do
		local i = find(want.x, want.y)
		if not i or parts[i].p ~= want.p then
			return want
		end
	end
	return nil
end

---------------------------------------------------------------------------------------------------- gauges

local dialFace: any = nil
local dialWaiting: { ImageLabel } = {}
local dialStarted = false
-- An enamel dial: brass bezel, bone face, ticks around 240 degrees and a red last fifth.
local function dialImage(img: ImageLabel)
	if dialFace then
		(img :: any).ImageContent = dialFace
		return
	end
	table.insert(dialWaiting, img)
	if dialStarted then
		return
	end
	dialStarted = true
	task.spawn(function()
		local n = 150
		local content = Paint.image(n, n, function(x, y)
			local px, py = (x - n / 2) / (n / 2), (y - n / 2) / (n / 2)
			local r = math.sqrt(px * px + py * py)
			local a = math.clamp((0.985 - r) * n / 2.4, 0, 1)
			if a <= 0 then
				return 0, 0, 0, 0
			end
			if r > 0.8 then
				local l = 0.72
					+ 0.4 * (-px * 0.5 - py * 0.8) * (if r > 0.89 then 1 else -1)
					+ 0.06 * Paint.fbm(x / 6, y / 6, 2)
				return 0.86 * l, 0.6 * l, 0.27 * l, a
			end
			local ang = math.deg(math.atan2(px, -py)) -- 0 up, clockwise
			local k = 1 - 0.16 * r * r - 0.2 * Paint.smooth(0.7, 0.8, r) + 0.04 * Paint.fbm(x / 10, y / 10, 3)
			local R, Gr, B = 1 * k, 0.93 * k, 0.8 * k
			if math.abs(ang) <= 122 then
				if r > 0.6 and r < 0.72 and ang > 72 then
					R, Gr, B = 0.86 * k, 0.24 * k, 0.16 * k
				end
				local step = 24
				local near = math.abs((ang + 120 + step / 2) % step - step / 2)
				if r > 0.54 and r < 0.74 and near * r < 1.5 then
					R, Gr, B = 0.2, 0.13, 0.14
				end
			end
			return R, Gr, B, a
		end)
		dialFace = content
		for _, w in dialWaiting do
			if content then
				(w :: any).ImageContent = content
			end
		end
		table.clear(dialWaiting)
	end)
end

type Dial = { root: Frame, set: (number) -> () }
local function dial(parent: Instance, px: number, pos: UDim2, anchor: Vector2?): Dial
	local root = UI.group(parent, UDim2.fromOffset(px, px), pos, anchor or V2(0.5, 0.5))
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = root
	dialImage(img)
	local arm = UI.group(root, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	arm.ZIndex = 3
	local needle = UI.frame(
		arm,
		UDim2.new(0, math.max(3, px * 0.045), 0.4, 0),
		UDim2.fromScale(0.5, 0.56),
		Color3.fromRGB(196, 44, 30)
	)
	needle.AnchorPoint = V2(0.5, 1)
	UI.corner(needle, 3)
	local hub = UI.frame(root, UDim2.fromScale(0.17, 0.17), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(58, 40, 44))
	hub.AnchorPoint = V2(0.5, 0.5)
	hub.ZIndex = 4
	UI.corner(hub, 40)
	arm.Rotation = -120
	return {
		root = root,
		set = function(f: number)
			Motion.spring(arm, { Rotation = -120 + math.clamp(f, 0, 1.12) * 240 }, 3.4, 0.42)
		end,
	}
end

-- The balance: the weapon sits in the left pan, your strength in the right.
local scale: any = {}
local function buildScale(parent: Instance)
	local box = UI.group(parent, UDim2.fromOffset(220, 150), UDim2.fromOffset(20, 12))
	local post = UI.frame(box, UDim2.fromOffset(10, 104), UDim2.fromOffset(110, 26), P.Brass)
	post.AnchorPoint = V2(0.5, 0)
	UI.corner(post, 4)
	local foot = UI.frame(box, UDim2.fromOffset(84, 12), UDim2.fromOffset(110, 134), P.Brass)
	foot.AnchorPoint = V2(0.5, 0.5)
	UI.corner(foot, 6)
	local beam = UI.frame(box, UDim2.fromOffset(150, 9), UDim2.fromOffset(110, 30), Color3.fromRGB(255, 206, 110))
	beam.AnchorPoint = V2(0.5, 0.5)
	beam.ZIndex = 3
	UI.corner(beam, 5)
	local knob = UI.frame(box, UDim2.fromOffset(22, 22), UDim2.fromOffset(110, 30), P.Brass)
	knob.AnchorPoint = V2(0.5, 0.5)
	knob.ZIndex = 4
	UI.corner(knob, 11)
	local tilt = Instance.new("NumberValue")
	local pans = {}
	for i, s in { -1, 1 } do
		local pan = UI.group(box, UDim2.fromOffset(74, 62), nil, V2(0.5, 0))
		pan.ZIndex = 2
		for _, e in { -1, 1 } do
			local line = UI.frame(pan, UDim2.fromOffset(2, 48), UDim2.fromOffset(37 + e * 14, 23), P.BoneDim)
			line.AnchorPoint = V2(0.5, 0.5)
			line.Rotation = -e * 36
		end
		local dish = UI.frame(pan, UDim2.fromOffset(74, 13), UDim2.fromOffset(0, 43), P.Brass)
		dish.ZIndex = 3
		UI.corner(dish, 7)
		pans[i] = { root = pan, s = s }
	end
	local load = UI.frame(pans[1].root, UDim2.fromOffset(30, 10), UDim2.fromOffset(37, 44), P.Ember)
	load.AnchorPoint = V2(0.5, 1)
	load.ZIndex = 4
	UI.corner(load, 4)
	local own = UI.frame(pans[2].root, UDim2.fromOffset(34, 26), UDim2.fromOffset(37, 44), P.Teal)
	own.AnchorPoint = V2(0.5, 1)
	own.ZIndex = 4
	UI.corner(own, 5)
	local function draw()
		local a = tilt.Value
		beam.Rotation = a
		for _, p in pans do
			local r = math.rad(a)
			p.root.Position = UDim2.fromOffset(110 + math.cos(r) * 70 * p.s, 30 + math.sin(r) * 70 * p.s)
		end
	end
	tilt.Changed:Connect(draw)
	draw()
	scale.set = function(w: number, max: number)
		local f = w / math.max(1, max)
		-- lighter than the limit: your side is down. Over it: the weapon drops and turns red.
		local a = if f <= 1 then 17 * (1 - f) else -math.min(20, 6 + (f - 1) * 60)
		Motion.spring(tilt, { Value = a }, 1.9, 0.32)
		Motion.spring(load, { Size = UDim2.fromOffset(24 + math.min(1.2, f) * 26, 6 + math.min(1.2, f) * 26) }, 4, 0.5)
		load.BackgroundColor3 = if f > 1 then P.Red else P.Ember
	end
end

---------------------------------------------------------------------------------------------------- state to screen

local weightNum: TextLabel
local powerNum: TextLabel
local boiler: Dial
local stat: {
	[string]: { dial: Dial, num: TextLabel, delta: TextLabel, shown: number, fmt: string, max: number, invert: boolean? },
} =
	{}
local refresh: () -> ()

local function number(l: TextLabel, text: string, color: Color3)
	if l.Text ~= text then
		l.Text = text
		Motion.pop(l, 0.16)
	end
	l.TextColor3 = color
end

local function statNow(list: { Placement }): any
	local s = Net.state
	local slot = s and s.slots and s.slots[slotIx]
	local mods = nil
	if slot and s then
		mods = { material = Config.Materials[slot.material or "iron"], mutation = Config.Mutations and nil }
	end
	return Blueprint.stats({ parts = list }, Config, mods :: any)
end

local function setStats(st: any?, against: any?)
	for id, d in stat do
		local v = if st then st[id] :: number else 0
		if d.invert then
			d.dial.set(if st then 1 - (v - 0.28) / 0.9 else 0)
		else
			d.dial.set(v / d.max)
		end
		if math.abs(v - d.shown) > 0.001 then
			local fmt = d.fmt
			Motion.count(d.num, d.shown, v, 0.3, function(n: number)
				return string.format(fmt, n)
			end)
			d.shown = v
		end
		local diff = if against then v - (against[id] :: number) else 0
		if math.abs(diff) > 0.009 then
			local good = (diff > 0) ~= (d.invert == true)
			d.delta.Text = string.format(if d.invert then "%+.2f" else "%+.0f", diff)
			d.delta.TextColor3 = if good then C.good else C.bad
			d.delta.Visible = d.delta.Text ~= "+0"
		else
			d.delta.Visible = false
		end
	end
end

local TRAITS: { { id: string, icon: string, text: string } } = {
	{ id = "thrust", icon = "flame", text = "Launch" },
	{ id = "whirl", icon = "arrow-rotate-right", text = "Whirl" },
	{ id = "magnet", icon = "lightning-bolt", text = "Pull" },
	{ id = "arcs", icon = "lightning-bolt", text = "Arc" },
	{ id = "crit", icon = "star", text = "Crit" },
}
local traitTags: { [string]: Frame } = {}

local function setTraits(st: any?)
	for i, tr in TRAITS do
		local v = st and st[tr.id]
		local on = v == true or (type(v) == "number" and v > 0)
		local tag = traitTags[tr.id]
		if on and not tag then
			local f = UI.plate(traitRow, "teal", UDim2.fromOffset(132, 40))
			f.LayoutOrder = i
			UI.icon(f, tr.icon, 22, P.White, UDim2.new(0, 22, 0.5, 0)).ZIndex = 3
			UI.label(f, tr.text, 21, P.Bone, {
				face = "display",
				x = "left",
				size = UDim2.new(1, -44, 1, -2),
				pos = UDim2.fromOffset(40, 0),
				z = 3,
			})
			traitTags[tr.id] = f
			Motion.enter(f, 0.4, 6, 0.45)
		elseif not on and tag then
			tag:Destroy()
			traitTags[tr.id] = nil
		end
	end
end

local FRIENDLY = {
	{ "over weight", "Too heavy. Take a part off." },
	{ "over power", "The boiler can't feed that. Take a part off." },
	{ "floating", "A part is floating. Connect it." },
	{ "grip", "Start with a haft at the grip." },
	{ "empty", "Start with a haft at the grip." },
	{ "locked", "That part is still locked." },
}
local function friendly(err: string): string
	for _, f in FRIENDLY do
		if string.find(err, f[1], 1, true) then
			return f[2]
		end
	end
	return "That won't hold together yet."
end

local GUIDE = {
	handle = "Set a haft on the glowing ring",
	hammer = "Drop the hammer head on the glowing ring",
	rocket = "Now bolt the rocket on behind it",
}

local lastGuide = ""
local function say(text: string, color: Color3)
	if guideText.Text ~= text then
		guideText.Text = text
		guideTag.Size = UDim2.fromOffset(math.max(200, #text * 12 + 60), 46)
		Motion.pop(guideTag, 0.1)
	end
	guideText.TextColor3 = color
	guideTag.Visible = text ~= ""
end

refresh = function()
	if not isOpen or busy then
		return
	end
	local s = Net.state
	local budget = (s and s.budget) or { weight = Config.Budget.BaseWeight, power = Config.Budget.BasePower }
	local unlocked = unlockedSet()
	local bp: Blueprint.Blueprint = { parts = parts }
	local r = Blueprint.validate(bp, budget, Config, unlocked)
	local step = guideStep()

	Bench.show(parts)
	Bench.sockets(if step then {} else Blueprint.sockets(bp, Config), step)

	scale.set(r.weight, budget.weight)
	boiler.set(r.power / math.max(1, budget.power) * 0.8)
	number(
		weightNum,
		string.format("%d / %d", r.weight, budget.weight),
		if r.weight > budget.weight then C.bad else P.Bone
	)
	number(powerNum, string.format("%d / %d", r.power, budget.power), if r.power > budget.power then C.bad else P.Bone)

	local st = if #parts > 0 then statNow(parts) else nil
	local slot = s and s.slots and s.slots[slotIx]
	setStats(st, if slot and st then statNow(slot.parts) else nil)
	setTraits(st)

	for id, d in drawers do
		local open = unlocked[id] == true
		d.setOpen(open)
		d.select(id == selected and open)
	end
	forgeBtn.setEnabled(r.ok and not (step ~= nil))
	if step then
		say(GUIDE[step.p] or "Fill the glowing ring", P.Molten)
	elseif not r.ok then
		say(friendly(tostring(r.errors[1])), C.bad)
	elseif s and s.tutorial == 1 then
		say("It's ready. Strike it!", P.Molten)
	else
		say("", P.Bone)
	end
	local g = if step then step.p else ""
	if g ~= lastGuide then
		lastGuide = g
	end
end

local function pick(id: string)
	if not unlockedSet()[id] then
		return
	end
	selected = id
	Sfx.play("tapUi", { pitch = 1.2 })
	refresh()
end

local function snapshot()
	table.insert(undo, table.clone(parts))
	if #undo > 30 then
		table.remove(undo, 1)
	end
end

local function place(x: number, y: number, id: string)
	local i = find(x, y)
	if not i and #parts >= G.MaxParts then
		Sfx.play("error")
		return
	end
	snapshot()
	if i then
		parts[i] = { p = id, x = x, y = y }
	else
		table.insert(parts, { p = id, x = x, y = y })
	end
	Bench.hover(nil)
	local step = guideStep()
	refresh()
	if step then
		selected = step.p
		refresh()
	end
	task.delay(0.12, function()
		if not isOpen then
			return
		end
		Sound.part(id)
		Bench.spark(x, y, 26)
		Motion.shake(0.16)
	end)
end

local function takeOff(x: number, y: number)
	local i = find(x, y)
	if not i then
		return
	end
	snapshot()
	table.remove(parts, i)
	Sfx.play("scrap")
	refresh()
end

local function tapCell(x: number, y: number)
	if busy then
		return
	end
	local i = find(x, y)
	if i and parts[i].p == selected and not guideStep() then
		takeOff(x, y)
		return
	end
	local step = guideStep()
	if step and (step.x ~= x or step.y ~= y) then
		Sfx.play("error")
		return
	end
	place(x, y, if step then step.p else selected)
end

local function lookOf(slot: any): any
	return if slot
		then { material = slot.material, mutation = slot.mutation, skin = slot.skin }
		else { material = "iron" }
end

local drawSlots: () -> ()
local function loadSlot(i: number)
	slotIx = i
	parts = {}
	table.clear(undo)
	local s = Net.state
	local slot = s and s.slots and s.slots[i]
	if slot then
		for _, pl in slot.parts do
			table.insert(parts, { p = pl.p, x = pl.x, y = pl.y })
		end
		nameBox.Text = slot.name
	else
		parts = { { p = "handle", x = 0, y = 0 }, { p = "handle", x = 0, y = 1 } }
		nameBox.Text = "New Weapon"
	end
	local step = guideStep()
	if step then
		-- first lesson: two hafts are already on the bench, only the fun parts are left
		parts = { { p = "handle", x = 0, y = 0 }, { p = "handle", x = 0, y = 1 } }
		nameBox.Text = Config.Presets.rocketHammer.name
		local first = guideStep()
		selected = if first then first.p else "hammer"
	end
	Bench.setLook(lookOf(slot))
	Bench.show({}, true)
	refresh()
	drawSlots()
end

drawSlots = function()
	UI.clear(slotRow)
	local s = Net.state
	local have = if s then #(s.slots or {}) else 0
	local count = if s then math.min(s.slotCount or 3, have + 1) else 1
	if s and s.tutorial == 1 then
		count = 0
	end
	for i = 1, count do
		local slot = s and s.slots and s.slots[i]
		local b = UI.card(slotRow, if i == slotIx then "hot" else "tag", UDim2.fromOffset(78, 78), function()
			if busy then
				return
			end
			Sfx.play("tapUi")
			loadSlot(i)
		end)
		b.Name = "Slot" .. i
		b.LayoutOrder = i
		if slot then
			local v = Stage.show(
				b,
				WeaponArt.whole(slot.parts, lookOf(slot)),
				{ yaw = 24, pitch = 8, roll = -45, zoom = 1.15 }
			)
			v.ZIndex = 3
		else
			UI.icon(b, "plus-large", 30, P.BoneDim).ZIndex = 3
		end
	end
end

---------------------------------------------------------------------------------------------------- building the screen

local function group(name: string, root: GuiObject, off: UDim2)
	groups[name] = { root = root, home = root.Position, off = off }
end

local function drawer(parent: Instance, id: string, order: number)
	local def = Config.Parts[id]
	local b = UI.card(parent, "wood", UDim2.fromOffset(126, 150), function()
		if not unlockedSet()[id] then
			Sfx.play("error")
			return
		end
		local step = guideStep()
		if step and step.p == id then
			-- the first lesson forgives: tapping the drawer sets the part
			place(step.x, step.y, id)
			return
		end
		pick(id)
	end)
	b.Name = "Drawer_" .. id
	b.LayoutOrder = order
	local glow = UI.back(b, "hot")
	glow.ZIndex = 1
	glow.ImageTransparency = 1
	local tray = UI.plate(b, "tray", UDim2.fromOffset(108, 88), UDim2.new(0.5, 0, 0, 9), V2(0.5, 0))
	tray.ZIndex = 2
	local view: ViewportFrame? = nil
	local label = UI.label(b, def.name, 18, P.Bone, {
		face = "display",
		size = UDim2.new(1, -8, 0, 22),
		pos = UDim2.new(0.5, 0, 0, 100),
		anchor = V2(0.5, 0),
		z = 4,
	})
	local costs = UI.group(b, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 121))
	costs.ZIndex = 4
	local l = UI.list(costs, true, 5)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	local function pip(color: Color3, n: number)
		if n <= 0 then
			return
		end
		local d = UI.frame(costs, UDim2.fromOffset(12, 12), nil, color)
		UI.corner(d, 3)
		local t = UI.label(costs, tostring(n), 18, P.Bone, { face = "display", size = UDim2.fromOffset(14, 20) })
		t.AutomaticSize = Enum.AutomaticSize.X
	end
	pip(P.Ember, def.weight)
	pip(P.Teal, def.power)
	local lock = UI.group(b, UDim2.fromScale(1, 1))
	lock.ZIndex = 5
	lock.Visible = false
	UI.icon(lock, "lock-closed", 26, P.Molten, UDim2.new(0.5, 0, 0, 52)).ZIndex = 6
	local isOpenNow: boolean? = nil
	local entry = {}
	entry.root = b
	function entry.setOpen(open: boolean)
		if isOpenNow == open then
			return
		end
		local was = isOpenNow
		isOpenNow = open
		if view then
			view.ImageColor3 = if open then Color3.new(1, 1, 1) else Color3.fromRGB(28, 20, 30)
		end
		lock.Visible = not open
		costs.Visible = open
		label.Text = if open then def.name else "Level " .. def.unlockLevel
		label.TextColor3 = if open then P.Bone else P.BoneDim
		if was == false and open then
			seenParts[id] = false
			local new = UI.plate(b, "coral", UDim2.fromOffset(62, 30), UDim2.new(1, -2, 0, -8), V2(0.8, 0))
			new.Name = "New"
			new.ZIndex = 7
			UI.label(new, "NEW", 18, P.White, { face = "display", size = UDim2.new(1, 0, 1, -2), z = 8 })
		end
	end
	function entry.select(on: boolean)
		Motion.tween(glow, 0.15, { ImageTransparency = if on then 0 else 1 })
		label.TextColor3 = if on then Color3.fromRGB(66, 20, 16) elseif isOpenNow then P.Bone else P.BoneDim
		for _, c in costs:GetChildren() do
			if c:IsA("TextLabel") then
				c.TextColor3 = label.TextColor3
			end
		end
		if on then
			local n = b:FindFirstChild("New")
			if n then
				n:Destroy()
			end
		end
	end
	function entry.picture()
		if not view then
			local v = Stage.show(tray, WeaponArt.part(id, nil), {
				yaw = if id == "hammer" then 58 else 28,
				pitch = 16,
				roll = if id == "handle" then -40 else 0,
				zoom = 1.12,
				light = Color3.fromRGB(255, 226, 190),
				ambient = Color3.fromRGB(150, 146, 172),
			})
			v.ZIndex = 3
			v.ImageColor3 = if isOpenNow == false then Color3.fromRGB(28, 20, 30) else Color3.new(1, 1, 1)
			view = v
		end
	end
	b.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			if unlockedSet()[id] and not busy then
				drag = { id = id, moved = false, from = V2(input.Position.X, input.Position.Y) }
			end
		end
	end)
	b.MouseEnter:Connect(function()
		local v = view
		if v and isOpenNow then
			Motion.pop(v, 0.18)
		end
	end)
	drawers[id] = entry
end

local function build()
	layer = UI.screen("Forge", 20, true)
	layer.Enabled = false

	-- a soft vignette at the bottom so the drawers sit on darkness, not on the view
	shade = UI.frame(layer, UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0.66), Color3.fromRGB(18, 10, 18))
	local vg = Instance.new("UIGradient")
	vg.Rotation = 90
	vg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.25),
	})
	vg.Parent = shade

	-- one invisible button per cell, laid over the live weapon every frame
	local net = UI.group(layer, UDim2.fromScale(1, 1))
	net.Name = "Cells"
	for y = G.MinY, G.MaxY do
		for x = G.MinX, G.MaxX do
			local b = Instance.new("ImageButton")
			b.Name = string.format("Cell_%d_%d", x, y)
			b.BackgroundTransparency = 1
			b.ImageTransparency = 1
			b.AutoButtonColor = false
			b.AnchorPoint = V2(0.5, 0.5)
			b.Size = UDim2.fromOffset(80, 80)
			b.Parent = net
			b.Activated:Connect(function()
				tapCell(x, y)
			end)
			b.MouseButton2Click:Connect(function()
				if not busy and not guideStep() then
					takeOff(x, y)
				end
			end)
			b.MouseEnter:Connect(function()
				hoverCell = { x = x, y = y }
			end)
			b.MouseLeave:Connect(function()
				if hoverCell and hoverCell.x == x and hoverCell.y == y then
					hoverCell = nil
				end
			end)
			table.insert(cells, { b = b, x = x, y = y })
		end
	end

	-- name plate, top centre
	local plateBox = UI.group(layer, UDim2.fromOffset(470, 84), UDim2.new(0.5, 0, 0, 18), V2(0.5, 0))
	Screen.autoScale(plateBox, 0.62)
	group("name", plateBox, UDim2.new(0.5, 0, 0, -140))
	local plate = UI.plate(plateBox, "bone", UDim2.fromScale(1, 1))
	nameBox = Instance.new("TextBox")
	nameBox.Name = "WeaponName"
	nameBox.BackgroundTransparency = 1
	nameBox.Size = UDim2.new(1, -96, 1, -6)
	nameBox.Position = UDim2.fromOffset(48, 0)
	nameBox.FontFace = UI.Display
	nameBox.TextSize = 40
	nameBox.TextColor3 = Color3.fromRGB(72, 30, 26)
	nameBox.PlaceholderText = "Name it"
	nameBox.PlaceholderColor3 = Color3.fromRGB(170, 128, 104)
	nameBox.ClearTextOnFocus = false
	nameBox.TextTruncate = Enum.TextTruncate.AtEnd
	nameBox.ZIndex = 3
	nameBox.Parent = plate
	nameBox:GetPropertyChangedSignal("Text"):Connect(function()
		if #nameBox.Text > 20 then
			nameBox.Text = string.sub(nameBox.Text, 1, 20)
		end
	end)
	for _, x in { 0, 1 } do
		local riv =
			UI.frame(plate, UDim2.fromOffset(14, 14), UDim2.new(x, if x == 0 then 24 else -24, 0.5, -2), P.Brass)
		riv.AnchorPoint = V2(0.5, 0.5)
		riv.ZIndex = 3
		UI.corner(riv, 7)
		UI.stroke(riv, Color3.fromRGB(120, 66, 40), 2)
	end

	local guideBox = UI.group(layer, UDim2.fromOffset(700, 46), UDim2.new(0.5, 0, 0, 114), V2(0.5, 0))
	Screen.autoScale(guideBox, 0.7)
	Screen.onLayout(function()
		guideBox.Position = UDim2.new(0.5, 0, 0, if Screen.compact() then 74 else 112 * Screen.scale())
	end)
	guideTag = UI.plate(guideBox, "tag", UDim2.fromOffset(460, 46), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	guideText = UI.label(guideTag, "", 24, P.Molten, { face = "display", size = UDim2.new(1, 0, 1, -2), z = 3 })

	-- budgets, left
	local left = UI.plate(layer, "iron", UDim2.fromOffset(260, 392), UDim2.new(0, 28, 0.44, 0), V2(0, 0.5))
	Screen.autoScale(left, 0.56)
	group("left", left, UDim2.new(0, -360, 0.44, 0))
	buildScale(left)
	UI.label(
		left,
		"Weight",
		20,
		P.BoneDim,
		{ face = "display", x = "left", size = UDim2.fromOffset(100, 30), pos = UDim2.fromOffset(24, 170) }
	)
	weightNum = UI.label(
		left,
		"0 / 14",
		36,
		P.Bone,
		{ face = "display", x = "right", size = UDim2.fromOffset(150, 40), pos = UDim2.fromOffset(86, 164) }
	)
	boiler = dial(left, 124, UDim2.fromOffset(130, 274))
	UI.label(
		left,
		"Power",
		20,
		P.BoneDim,
		{ face = "display", x = "left", size = UDim2.fromOffset(100, 30), pos = UDim2.fromOffset(24, 346) }
	)
	powerNum = UI.label(
		left,
		"0 / 5",
		36,
		P.Bone,
		{ face = "display", x = "right", size = UDim2.fromOffset(150, 40), pos = UDim2.fromOffset(86, 340) }
	)

	-- dials, right
	local right = UI.plate(layer, "iron", UDim2.fromOffset(268, 330), UDim2.new(1, -28, 0.44, 0), V2(1, 0.5))
	Screen.autoScale(right, 0.56)
	group("right", right, UDim2.new(1, 360, 0.44, 0))
	local rows = {
		{ "damage", "Damage", "%.0f", 60, false },
		{ "cooldown", "Swing", "%.2fs", 1, true },
		{ "reach", "Reach", "%.1f", 10.5, false },
	} :: { { any } }
	for i, r in rows do
		local y = 14 + (i - 1) * 101
		local d = dial(right, 92, UDim2.fromOffset(62, y + 49))
		UI.label(
			right,
			r[2],
			20,
			P.BoneDim,
			{ face = "display", x = "left", size = UDim2.fromOffset(130, 26), pos = UDim2.fromOffset(122, y + 10) }
		)
		local num = UI.label(
			right,
			"0",
			40,
			P.Bone,
			{ face = "display", x = "left", size = UDim2.fromOffset(134, 44), pos = UDim2.fromOffset(122, y + 34) }
		)
		local delta = UI.label(
			right,
			"",
			21,
			C.good,
			{ face = "display", x = "right", size = UDim2.fromOffset(70, 26), pos = UDim2.fromOffset(180, y + 10) }
		)
		delta.Visible = false
		stat[r[1] :: string] = { dial = d, num = num, delta = delta, shown = 0, fmt = r[3], max = r[4], invert = r[5] }
	end
	traitRow = UI.group(right, UDim2.fromOffset(268, 90), UDim2.new(0, 0, 1, 16))
	local tl = UI.list(traitRow, true, 4)
	tl.Wraps = true

	-- the drawers
	local bench = UI.group(layer, UDim2.new(1, 0, 0, 176), UDim2.fromScale(0, 1), V2(0, 1))
	group("drawers", bench, UDim2.new(0, 0, 1, 240))
	local holder = Instance.new("ScrollingFrame")
	holder.Name = "Drawers"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.ScrollBarThickness = 0
	holder.ScrollingDirection = Enum.ScrollingDirection.X
	holder.AutomaticCanvasSize = Enum.AutomaticSize.X
	holder.CanvasSize = UDim2.new()
	holder.ClipsDescendants = false
	holder.Parent = bench
	Screen.autoScale(holder, 0.62)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 28)
	pad.PaddingTop = UDim.new(0, 10)
	pad.Parent = holder
	UI.list(holder, true, 8)
	for i, id in Config.PartOrder do
		drawer(holder, id, i)
	end
	-- The seat carries the screen scale: a button's own scale belongs to its press animation.
	local seat = UI.group(bench, UDim2.fromOffset(280, 104), UDim2.new(1, -28, 1, -36), V2(1, 1))
	Screen.autoScale(seat, 0.62)
	forgeBtn = UI.hot(seat, "Forge it", UDim2.fromScale(1, 1), function()
		Forge.strike()
	end, { px = 44, key = "Enter", note = -5, quiet = true })
	forgeBtn.root.Name = "ForgeIt"
	Screen.onLayout(function()
		local k = Screen.scale() * (if Screen.compact() then 0.62 else 1)
		local room = Screen.viewport().X / k - 28 - 280 - 20
		holder.Size = UDim2.fromOffset(math.min(room, 1260), 170)
		bench.Size = UDim2.new(1, 0, 0, 184 * k)
		holder.ClipsDescendants = room < 1236
	end)

	-- weapon rack, top right, with the way out
	local rack = UI.group(layer, UDim2.fromOffset(620, 84), UDim2.new(1, -28, 0, 20), V2(1, 0))
	Screen.autoScale(rack, 0.62)
	group("rack", rack, UDim2.new(1, -28, 0, -140))
	slotRow = UI.group(rack, UDim2.new(1, -82, 1, 0))
	local sl = UI.list(slotRow, true, 8)
	sl.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local out = UI.cold(rack, "", UDim2.fromOffset(70, 70), function()
		Forge.close()
	end, { icon = "circle-x", px = 30, pos = UDim2.new(1, 0, 0, 4), anchor = V2(1, 0) })
	out.root.Name = "CloseForge"
	local wide = UI.desktop()
	local undoSeat = UI.group(layer, UDim2.fromOffset(if wide then 132 else 74, 56), UDim2.new())
	Screen.autoScale(undoSeat)
	local back = UI.cold(undoSeat, "Undo", UDim2.fromScale(1, 1), function()
		local last = table.remove(undo)
		if last and not busy then
			parts = last
			refresh()
		end
	end, { icon = if wide then "arrow-rotate-left" else nil, px = 22 })
	back.root.Name = "Undo"
	Screen.onLayout(function()
		-- under the scales, or on a phone in the gap between the scales and the slate, clear of the drawers
		local home = if Screen.compact()
			then UDim2.new(0, 178, 0.44, -28)
			else UDim2.new(0, 28, 0.44, (196 + 18) * Screen.scale())
		groups.undo = { root = undoSeat, home = home, off = home - UDim2.fromOffset(280, 0) }
		if isOpen then
			undoSeat.Position = home
		end
	end)
end

local function slide(open: boolean)
	for name, g in groups do
		if open then
			g.root.Position = g.off
			task.delay(if name == "drawers" then 0.08 elseif name == "name" then 0.2 else 0.14, function()
				if isOpen then
					Motion.spring(g.root, { Position = g.home }, 3.6, 0.72)
				end
			end)
		else
			Motion.tween(g.root, 0.16, { Position = g.off }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end
end

---------------------------------------------------------------------------------------------------- the strike

local reply: any = nil
function Forge.strike()
	if busy or not isOpen or not forgeBtn.enabled then
		return
	end
	busy = true
	reply = nil
	local title = nameBox.Text
	Net.send("forge", { slot = slotIx, parts = parts, name = title })
	local t0 = os.clock()
	while not reply and os.clock() - t0 < 3 do
		task.wait()
	end
	if not reply or not reply.ok then
		busy = false
		Sfx.play("error")
		say(friendly(tostring(reply and reply.errors and reply.errors[1] or "")), C.bad)
		return
	end
	slide(false)
	guideTag.Visible = false
	local plate = groups.name
	Bench.strike(function(i: number)
		Sfx.play(if i == 3 then "strikeBig" else "strike", { pitch = 2 ^ ((i * 4 - 8) / 12) })
		Sfx.note(i * 4 - 4, 0.5, "ui", 0.5)
		if i == 3 then
			Motion.kickFov(-5)
			UI.sparks(layer.AbsoluteSize / 2, 40, 1.5)
		end
	end)
	-- the name is stamped in, letter by letter
	if isOpen then
		nameBox.TextEditable = false
		nameBox.Text = ""
		plate.root.Position = UDim2.fromScale(0.5, 0.13)
		Motion.enter(plate.root:FindFirstChild("bone") :: any, 1.5, 7, 0.6)
		for i = 1, #title do
			nameBox.Text = string.sub(title, 1, i)
			if string.sub(title, i, i) ~= " " then
				Sfx.play("stamp", { pitch = 1 + i * 0.03, vol = 0.6 })
				Motion.shake(0.05)
				task.wait(0.035)
			end
		end
		Sound.fanfare(true)
		UI.sparks(UI.center(plate.root), 46, 1.4)
		task.wait(0.75)
		nameBox.TextEditable = true
	end
	busy = false
	Forge.close()
end

---------------------------------------------------------------------------------------------------- opening and closing

function Forge.isOpen(): boolean
	return isOpen
end

local function ensureBuilt()
	if built then
		return
	end
	built = true
	build()
	-- pulse whatever the lesson wants next
	task.spawn(function()
		while true do
			task.wait(0.9)
			if isOpen and not busy then
				local g = guideStep()
				if g and drawers[g.p] then
					Motion.pop(drawers[g.p].root:FindFirstChild("tray") :: any, 0.12)
				elseif forgeBtn.enabled and Net.state and Net.state.tutorial == 1 then
					UI.sparks(UI.center(forgeBtn.root), 5, 0.7)
				end
			end
		end
	end)
end

-- `focus` is one cell to change: { x, y, better }. The better part is already in hand.
function Forge.open(slot: number?, focus: any?)
	local s = Net.state
	if isOpen or (s and s.arena and s.arena.ctx ~= "hub") or not Bench.ready then
		return
	end
	ensureBuilt()
	isOpen = true
	busy = false
	Forge.onOpen()
	task.spawn(function()
		local count = 0
		for _, id in Config.PartOrder do
			local d = drawers[id]
			if d then
				d.picture()
				count += 1
				if count % 2 == 0 then
					task.wait()
				end
			end
		end
	end)
	Bench.enter()
	layer.Enabled = true
	Sfx.play("bellows")
	slide(true)
	loadSlot(math.clamp(slot or (if s then s.equipped or 1 else 1), 1, 12))
	Walk.hold("forge", true)
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(stepFrame)
	end
	if focus and unlockedSet()[focus.better] then
		selected = focus.better
		focusCell = focus
		refresh()
	end
end

function Forge.close()
	if not isOpen or busy then
		return
	end
	isOpen = false
	drag = nil
	if stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
	slide(false)
	Sfx.play("back")
	Walk.hold("forge", false)
	Bench.sockets({}, nil)
	Bench.leave()
	Forge.onClose()
	task.delay(0.18, function()
		if not isOpen then
			layer.Enabled = false
		end
	end)
end

local function cellAt(at: Vector2): { x: number, y: number }?
	for _, c in cells do
		local p, s = c.b.AbsolutePosition - layer.AbsolutePosition, c.b.AbsoluteSize
		if at.X >= p.X and at.X <= p.X + s.X and at.Y >= p.Y and at.Y <= p.Y + s.Y then
			return { x = c.x, y = c.y }
		end
	end
	return nil
end

stepFrame = function(_dt: number)
	if not isOpen or busy then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	local origin = Bench.cellPosition(0, 0)
	local a = cam:WorldToViewportPoint(origin)
	local b = cam:WorldToViewportPoint(origin + Vector3.new(0, Bench.Cell, 0))
	local px = math.max(24, math.abs(a.Y - b.Y) - 4)
	for _, c in cells do
		local p = cam:WorldToViewportPoint(Bench.cellPosition(c.x, c.y))
		c.b.Position = UDim2.fromOffset(p.X, p.Y)
		c.b.Size = UDim2.fromOffset(px, px)
	end
	local at = UserInputService:GetMouseLocation()
	Bench.point(V2(math.clamp(at.X / vp.X * 2 - 1, -1, 1), math.clamp(at.Y / vp.Y * 2 - 1, -1, 1)))
	local d = drag
	local over = hoverCell
	if d then
		if not d.moved and (at - d.from).Magnitude > 26 then
			d.moved = true
			selected = d.id
			refresh()
		end
		if d.moved then
			over = cellAt(at)
		end
	end
	local guide = guideStep()
	if over and (d == nil or d.moved) and UserInputService.MouseEnabled then
		local taken = find(over.x, over.y)
		if taken and parts[taken].p == selected then
			Bench.hover(nil)
		else
			local bad = guide ~= nil and (guide.x ~= over.x or guide.y ~= over.y)
			Bench.hover(selected, over.x, over.y, bad)
		end
	elseif focusCell and selected == focusCell.better then
		Bench.hover(selected, focusCell.x, focusCell.y, false)
	else
		Bench.hover(nil)
	end
end

function Forge.start()
	Net.on("state", function()
		if built and isOpen then
			refresh()
		end
	end)
	Net.on("forged", function(d)
		reply = d
	end)
	Net.on("open", function(d)
		if d.panel == "forge" then
			Forge.open()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end
		local d = drag
		drag = nil
		if d and d.moved and isOpen and not busy then
			local c = cellAt(UserInputService:GetMouseLocation())
			if c then
				local g = guideStep()
				if g and (g.x ~= c.x or g.y ~= c.y or g.p ~= d.id) then
					Sfx.play("error")
				else
					place(c.x, c.y, d.id)
				end
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input, typed)
		if not isOpen or typed and input.KeyCode ~= Enum.KeyCode.Return then
			return
		end
		if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonX then
			if not nameBox:IsFocused() then
				Forge.strike()
			end
		elseif input.KeyCode == Enum.KeyCode.Z then
			local last = table.remove(undo)
			if last and not busy then
				parts = last
				refresh()
			end
		end
	end)
end

return Forge
