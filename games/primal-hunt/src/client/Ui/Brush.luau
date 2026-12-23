--!strict
-- The lodge's own interface kit: brush strokes, scraped hides and bone, lettered in blackletter.
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Art = require(script.Parent.Art)
local Input = require(Client.Input)
local Look = require(Client.World.Look)

local Brush = {}

local hex = Color3.fromHex
Brush.Ink = hex("23150D")
Brush.Soot = hex("0E1614")
Brush.Bone = hex("F1E6CF")
Brush.Faded = hex("6B4B33")
Brush.Blood = Look.Blood
Brush.Amber = Look.Amber
Brush.Glow = Look.Glow
Brush.Ash = hex("9FB0A8")

local FACE = "rbxasset://fonts/families/GrenzeGotisch.json"
local BODY = "rbxasset://fonts/families/TitilliumWeb.json"
Brush.Display = Font.new(FACE, Enum.FontWeight.Bold)
Brush.Heavy = Font.new(FACE, Enum.FontWeight.Heavy)
Brush.Body = Font.new(BODY, Enum.FontWeight.SemiBold)
Brush.Strong = Font.new(BODY, Enum.FontWeight.Bold)

function Brush.scale(): number
	return if Screen.compact() then Screen.viewport().Y / 610 else Screen.scale()
end

-- A layer and a canvas on it measured in design points (860 tall on a desktop, 610 on a phone).
function Brush.canvas(name: string, order: number, full: boolean?): (Frame, ScreenGui)
	local layer = Screen.layer(name, order, full)
	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.BackgroundTransparency = 1
	local s = Instance.new("UIScale")
	s.Parent = canvas
	Screen.onLayout(function()
		local k = Brush.scale()
		s.Scale = k
		local v = layer.AbsoluteSize
		if v.X < 10 then
			v = Screen.viewport()
		end
		canvas.Size = UDim2.fromOffset(v.X / k, v.Y / k)
	end)
	layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local k = Brush.scale()
		s.Scale = k
		canvas.Size = UDim2.fromOffset(layer.AbsoluteSize.X / k, layer.AbsoluteSize.Y / k)
	end)
	canvas.Parent = layer
	return canvas, layer
end

export type Spot = { size: UDim2?, pos: UDim2?, anchor: Vector2?, z: number? }

local function seat(o: GuiObject, at: Spot, parent: Instance)
	o.Size = at.size or UDim2.fromScale(1, 1)
	o.Position = at.pos or UDim2.new()
	o.AnchorPoint = at.anchor or Vector2.zero
	o.ZIndex = at.z or 1
	o.Parent = parent
end

function Brush.box(parent: Instance, at: Spot, name: string?): Frame
	local f = Instance.new("Frame")
	f.Name = name or "Group"
	f.BackgroundTransparency = 1
	seat(f, at, parent)
	return f
end

function Brush.group(parent: Instance, at: Spot, name: string?): CanvasGroup
	local f = Instance.new("CanvasGroup")
	f.Name = name or "Group"
	f.BackgroundTransparency = 1
	seat(f, at, parent)
	return f
end

function Brush.art(parent: Instance, name: string, at: Spot, color: Color3?, alpha: number?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = name
	l.ImageColor3 = color or Color3.new(1, 1, 1)
	l.ImageTransparency = alpha or 0
	Art.put(l, name)
	seat(l, at, parent)
	return l
end

export type Words = {
	size: number,
	face: Font?,
	color: Color3?,
	align: string?, -- left | center | right
	valign: string?, -- top | center | bottom
	outline: number?, -- a soot edge so words read over the forest
	wrap: boolean?,
	alpha: number?,
}

function Brush.text(parent: Instance, words: string, at: Spot, how: Words): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "Words"
	l.BackgroundTransparency = 1
	l.Text = words
	l.FontFace = how.face or Brush.Body
	l.TextSize = how.size
	l.TextColor3 = how.color or Brush.Bone
	l.TextTransparency = how.alpha or 0
	l.TextWrapped = how.wrap == true
	l.LineHeight = if how.wrap then 1 else 1
	l.TextXAlignment = if how.align == "center"
		then Enum.TextXAlignment.Center
		elseif how.align == "right" then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Left
	l.TextYAlignment = if how.valign == "top"
		then Enum.TextYAlignment.Top
		elseif how.valign == "bottom" then Enum.TextYAlignment.Bottom
		else Enum.TextYAlignment.Center
	if how.outline then
		local s = Instance.new("UIStroke")
		s.Color = Brush.Soot
		s.Thickness = how.outline
		s.Transparency = 0.25
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = l
	end
	seat(l, at, parent)
	return l
end

---------------------------------------------------------------- key caps

local PADS =
	{ LMB = "R2", RMB = "L2", Q = "X", E = "Y", R = "Y", C = "B", Tab = "Select", Space = "A", Enter = "A", Esc = "B" }
local caps: { { root: Frame, draw: () -> () } } = {}

function Brush.key(
	parent: Instance,
	key: string,
	at: { pos: UDim2?, anchor: Vector2?, z: number? },
	size: number?,
	pad: string?
): Frame
	local h = size or 34
	local root = Brush.box(parent, { pos = at.pos, anchor = at.anchor, z = at.z, size = UDim2.fromOffset(h, h) }, "Key")
	local function draw()
		root:ClearAllChildren()
		root.Visible = Input.device ~= "touch"
		if Input.device == "touch" then
			return
		end
		local name = if Input.device == "pad" then (pad or PADS[key] or key) else key
		if name == "LMB" or name == "RMB" then
			root.Size = UDim2.fromOffset(h * 0.86, h * 1.04)
			Brush.art(root, "mouse", {})
			local side = if name == "LMB" then 0.33 else 0.67
			local dot = Brush.art(root, "daub", {
				size = UDim2.fromScale(0.42, 0.42),
				pos = UDim2.fromScale(side, 0.29),
				anchor = Vector2.new(0.5, 0.5),
				z = 2,
			}, Brush.Blood)
			dot.Rotation = 20
			return
		end
		local w = h * math.max(1.12, 0.66 + #name * 0.42)
		root.Size = UDim2.fromOffset(w, h)
		Brush.art(root, "tile", {})
		Brush.text(root, name, { size = UDim2.fromScale(1, 0.9), z = 2 }, {
			size = math.max(22, h * 0.68),
			face = Brush.Strong,
			color = Brush.Ink,
			align = "center",
		})
	end
	draw()
	table.insert(caps, { root = root, draw = draw })
	return root
end

do
	local last = Input.device
	RunService.Heartbeat:Connect(function()
		if Input.device ~= last then
			last = Input.device
			for i = #caps, 1, -1 do
				if caps[i].root:IsDescendantOf(game) then
					caps[i].draw()
				else
					table.remove(caps, i)
				end
			end
		end
	end)
end

---------------------------------------------------------------- strokes that measure

export type Bar = {
	root: Frame,
	set: (number, boolean?) -> (),
	color: (Color3) -> (),
	value: number,
}

local function cutter(on: ImageLabel): UIGradient
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.488, 0),
		NumberSequenceKeypoint.new(0.512, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Rotation = 4
	g.Parent = on
	return g
end

-- A stroke of paint over a stroke of soot. What was just lost stays pale for a moment, then flakes off.
local activeBars: { [any]: boolean } = {}
RunService.RenderStepped:Connect(function(dt: number)
	if next(activeBars) == nil then
		return
	end
	for bar in activeBars do
		if not bar.root.Parent then
			activeBars[bar] = nil
			continue
		end
		bar.shown += (bar.value - bar.shown) * (1 - math.exp(-dt * 16))
		if math.abs(bar.shown - bar.value) < 0.002 then
			bar.shown = bar.value
		end
		bar.wait -= dt
		if bar.wait < 0 or bar.late < bar.shown then
			bar.late += (bar.shown - bar.late) * (1 - math.exp(-dt * 7))
			if math.abs(bar.late - bar.shown) < 0.002 then
				bar.late = bar.shown
			end
		end
		bar.paint()
		if bar.shown == bar.value and bar.late == bar.value then
			activeBars[bar] = nil
		end
	end
end)

function Brush.bar(parent: Instance, at: Spot, color: Color3, art: string?, back: Color3?, backAlpha: number?): Bar
	local name = art or "stroke"
	local root = Brush.box(parent, at, "Bar")
	Brush.art(root, name, { z = 1 }, back or Brush.Soot, backAlpha or 0.18)
	local ghost = Brush.art(root, name, { z = 2 }, Brush.Bone)
	local fill = Brush.art(root, name, { z = 3 }, color)
	local gGhost, gFill = cutter(ghost), cutter(fill)
	local bar: any = { root = root, value = 1, shown = 1, late = 1, wait = 0 }
	local function paint()
		gFill.Offset = Vector2.new(bar.shown * 0.97 - 0.485, 0)
		gGhost.Offset = Vector2.new(bar.late * 0.97 - 0.485, 0)
		fill.Visible = bar.shown > 0.005
		ghost.Visible = bar.late > bar.shown + 0.004
	end
	bar.paint = paint
	paint()
	function bar.set(v: number, now: boolean?)
		v = math.clamp(v, 0, 1)
		if v < bar.value - 0.001 then
			bar.wait = 0.35
		end
		bar.value = v
		if now then
			bar.shown, bar.late = v, v
			activeBars[bar] = nil
			paint()
		elseif bar.shown ~= bar.value or bar.late ~= bar.value then
			activeBars[bar] = true
		end
	end
	function bar.color(c: Color3)
		if fill.ImageColor3 ~= c then
			fill.ImageColor3 = c
		end
	end
	return bar
end

---------------------------------------------------------------- buttons

export type Button = {
	root: ImageButton,
	label: TextLabel?,
	enable: (boolean) -> (),
	text: (string) -> (),
}

-- kind: "blood" (the one thing to do), "bone" (everything else), "daub" (an icon)
function Brush.button(
	parent: Instance,
	at: Spot,
	o: {
		text: string?,
		kind: string?,
		icon: string?,
		size: number?,
		key: string?,
		sound: string?,
		off: boolean?,
	},
	click: () -> ()
): Button
	local kind = o.kind or "bone"
	local b = Instance.new("ImageButton")
	b.Name = o.text or o.icon or "Button"
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.ImageTransparency = 1
	seat(b, at, parent)
	local face: ImageLabel
	local base: Color3
	local under: ImageLabel? = nil
	if kind == "blood" then
		under = Brush.art(b, "stroke", {
			size = UDim2.fromScale(1.03, 1.12),
			pos = UDim2.new(0.5, 4, 0.5, 7),
			anchor = Vector2.new(0.5, 0.5),
		}, Brush.Soot, 0.35)
		base = Brush.Blood
		face = Brush.art(b, "stroke", { z = 2 }, base)
	elseif kind == "daub" then
		base = Brush.Ink
		face = Brush.art(b, "daub", { z = 2 }, base)
	else
		base = Color3.new(1, 1, 1)
		face = Brush.art(b, "long", { z = 2 }, base)
	end
	local ink = if kind == "bone" then Brush.Ink else Brush.Bone
	local row = Brush.box(b, { z = 3 }, "Row")
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = row
	local size = o.size or 30
	if o.icon then
		local icon = Brush.art(row, o.icon, {
			size = if kind == "daub" then UDim2.fromScale(0.56, 0.56) else UDim2.fromOffset(size * 1.05, size * 1.05),
		}, ink)
		icon.LayoutOrder = 1
	end
	local label: TextLabel? = nil
	if o.text then
		local l = Brush.text(row, o.text, { size = UDim2.fromScale(0, 1) }, {
			size = size,
			face = Brush.Display,
			color = ink,
			align = "center",
		})
		l.AutomaticSize = Enum.AutomaticSize.X
		l.LayoutOrder = 2
		local lift = Instance.new("UIPadding")
		lift.PaddingBottom = UDim.new(0, math.floor(size * 0.16))
		lift.Parent = l
		label = l
	end
	if o.key then
		local cap = Brush.key(row, o.key, {}, math.max(28, size * 0.9))
		cap.LayoutOrder = 3
	end
	local on = true
	Motion.button(b, {
		hover = 1.05,
		down = 0.93,
		onHover = function()
			if on then
				Sfx.play("hover")
				Motion.spring(
					face,
					{ ImageColor3 = base:Lerp(Color3.new(1, 1, 1), if kind == "bone" then 0 else 0.22) },
					8,
					1
				)
				Motion.spring(face, { Rotation = if kind == "blood" then -1.6 else 1.4 }, 6, 0.4)
			end
		end,
	})
	b.MouseLeave:Connect(function()
		if on then
			Motion.spring(face, { ImageColor3 = base, Rotation = 0 }, 6, 0.8)
		end
	end)
	b.Activated:Connect(function()
		if not on then
			Sfx.play("refuse")
			Motion.impulse(face, "Rotation", 90, 7, 0.25)
			return
		end
		Sfx.play(o.sound or "tap")
		click()
	end)
	local out: any = { root = b, label = label }
	function out.enable(yes: boolean)
		on = yes
		b.Selectable = yes
		face.ImageColor3 = if yes then base else (if kind == "bone" then hex("8E8576") else hex("4B443C"))
		face.ImageTransparency = if yes then 0 else 0.15
		if under then
			under.Visible = yes
		end
		if label then
			label.TextTransparency = if yes then 0 else 0.35
		end
	end
	function out.text(s: string)
		if label then
			label.Text = s
		end
	end
	if o.off then
		out.enable(false)
	end
	return out
end

-- Paint a list of things along a line, evenly.
function Brush.line(parent: Instance, gap: number, vertical: boolean?, align: string?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.FillDirection = if vertical then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.HorizontalAlignment = if align == "center"
		then Enum.HorizontalAlignment.Center
		elseif align == "right" then Enum.HorizontalAlignment.Right
		else Enum.HorizontalAlignment.Left
	l.VerticalAlignment = if vertical then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center
	l.Parent = parent
	return l
end

function Brush.time(seconds: number): string
	local s = math.max(0, math.floor(seconds + 0.5))
	if s >= 3600 then
		return string.format("%dh %02dm", s // 3600, s % 3600 // 60)
	elseif s >= 60 then
		return string.format("%d:%02d", s // 60, s % 60)
	end
	return s .. "s"
end

return Brush
