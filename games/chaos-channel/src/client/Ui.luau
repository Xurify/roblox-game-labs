--!strict
-- The show's graphics department: lettering, stripes, key-caps, studio buttons, meters and cards.
-- Every screen is built from these, so the whole interface reads as one 70s broadcast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Paint = require(script.Parent.Kit.Paint)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)

local Config = require(ReplicatedStorage.Shared.Config)

local Ui = {}

local W = Enum.FontWeight
Ui.Display = Font.new("rbxasset://fonts/families/JosefinSans.json", W.Bold)
Ui.Wide = Font.new("rbxasset://fonts/families/BuilderExtended.json", W.ExtraBold)
Ui.Body = Font.new("rbxasset://fonts/families/BuilderSans.json", W.Medium)
Ui.Strong = Font.new("rbxasset://fonts/families/BuilderSans.json", W.Bold)

-- Instance.new with properties. "Corner" and "Stroke" are shorthands.
function Ui.new(class: string, parent: Instance?, props: { [string]: any }?): any
	local x: any = Instance.new(class :: any)
	if x:IsA("GuiObject") then
		x.BorderSizePixel = 0
		if class ~= "Frame" and class ~= "ScrollingFrame" then
			x.BackgroundTransparency = 1
		end
		if x:IsA("TextButton") or x:IsA("ImageButton") then
			x.AutoButtonColor = false
		end
		if x:IsA("TextLabel") or x:IsA("TextButton") then
			x.Text = ""
		end
	end
	for k, v in props or {} do
		if k == "Corner" then
			Ui.corner(x, v)
		elseif k == "Stroke" then
			Ui.stroke(x, v[1], v[2], v[3])
		else
			x[k] = v
		end
	end
	x.Parent = parent
	return x
end
local new = Ui.new

function Ui.corner(x: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = if r > 0 and r <= 1 then UDim.new(r, 0) else UDim.new(0, r)
	c.Parent = x
end

function Ui.stroke(x: Instance, color: Color3, thick: number, clear: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick
	s.Transparency = clear or 0
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = x
	return s
end

-- Vertical light-to-dark wash that keeps the base colour.
function Ui.wash(x: Instance, top: number, bottom: number)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(top, top, top), Color3.new(bottom, bottom, bottom))
	g.Parent = x
end

export type TextOpts = {
	font: Font?,
	size: UDim2?,
	pos: UDim2?,
	anchor: Vector2?,
	align: ("left" | "center" | "right")?,
	valign: ("top" | "center" | "bottom")?,
	wrap: boolean?,
	z: number?,
	ink: Color3?, -- outline
	inkWidth: number?,
	auto: boolean?, -- width follows the text
	name: string?,
	line: number?,
}
function Ui.label(parent: Instance?, text: string, px: number, color: Color3, o: TextOpts?): TextLabel
	local q: TextOpts = o or {}
	local l = Instance.new("TextLabel")
	l.Name = q.name or "Label"
	l.BackgroundTransparency = 1
	l.FontFace = q.font or Ui.Body
	l.Text = text
	l.TextSize = px
	l.TextColor3 = color
	l.TextWrapped = q.wrap == true
	l.LineHeight = q.line or 1
	l.AnchorPoint = q.anchor or Vector2.zero
	l.Position = q.pos or UDim2.new()
	if q.auto then
		l.AutomaticSize = Enum.AutomaticSize.X
		l.Size = q.size or UDim2.fromOffset(0, math.ceil(px * 1.2))
	else
		l.Size = q.size or UDim2.fromScale(1, 1)
	end
	l.TextXAlignment = if q.align == "left"
		then Enum.TextXAlignment.Left
		elseif q.align == "right" then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Center
	l.TextYAlignment = if q.valign == "top"
		then Enum.TextYAlignment.Top
		elseif q.valign == "bottom" then Enum.TextYAlignment.Bottom
		else Enum.TextYAlignment.Center
	l.ZIndex = q.z or 1
	if q.ink then
		local s = Instance.new("UIStroke")
		s.Color = q.ink
		s.Thickness = q.inkWidth or 2
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = l
	end
	l.Parent = parent
	return l
end

-- Parallel bands of colour, the show's signature. Bands run along the long side.
function Ui.stripes(parent: Instance?, colors: { Color3 }, props: { [string]: any }?, vertical: boolean?): Frame
	local f: Frame = new("Frame", parent, props)
	f.BackgroundTransparency = 1
	local n = #colors
	for i, c in colors do
		local b = Instance.new("Frame")
		b.BorderSizePixel = 0
		b.BackgroundColor3 = c
		if vertical then
			b.Position = UDim2.fromScale((i - 1) / n, 0)
			b.Size = UDim2.new(1 / n, 1, 1, 0)
		else
			b.Position = UDim2.fromScale(0, (i - 1) / n)
			b.Size = UDim2.new(1, 0, 1 / n, 1)
		end
		b.Parent = f
	end
	return f
end
Ui.Four = { P.Tomato, P.Orange, P.Mustard, P.Teal }

-- Title lettering with the rainbow stacked behind it.
export type Lettering = { root: Frame, layers: { TextLabel }, set: (string) -> () }
function Ui.lettering(
	parent: Instance?,
	text: string,
	px: number,
	o: TextOpts?,
	bands: { Color3 }?,
	step: number?
): Lettering
	local q: TextOpts = table.clone(o or {}) :: any
	local root: Frame = new("Frame", parent, {
		BackgroundTransparency = 1,
		Size = q.size or UDim2.fromOffset(600, px * 1.4),
		Position = q.pos or UDim2.new(),
		AnchorPoint = q.anchor or Vector2.zero,
		ZIndex = q.z or 1,
		Name = q.name or "Lettering",
	})
	local list = bands or { P.ChocolateDark, P.Tomato, P.Orange, P.Mustard }
	local gap = step or math.max(2, px * 0.055)
	local layers = {}
	for i = 1, #list + 1 do
		local top = i == #list + 1
		local l = Ui.label(root, text, px, if top then P.Cream else list[i], {
			font = q.font or Ui.Display,
			align = q.align,
			z = i,
		})
		if not top then
			local s = Instance.new("UIStroke")
			s.Color = list[i]
			s.Thickness = gap * (#list + 1 - i)
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = l
			l.Position = UDim2.fromOffset(0, gap * 0.5 * (#list + 1 - i))
		end
		layers[i] = l
	end
	return {
		root = root,
		layers = layers,
		set = function(t: string)
			for _, l in layers do
				l.Text = t
			end
		end,
	}
end

-- ---------------------------------------------------------------- input-aware key-caps
export type InputKind = "keys" | "pad" | "touch"
local kind: InputKind = "keys"
local kindChanged = Instance.new("BindableEvent")
Ui.InputChanged = kindChanged.Event
local function readKind(t: Enum.UserInputType)
	local k: InputKind = kind
	if t == Enum.UserInputType.Touch then
		k = "touch"
	elseif t.Name:sub(1, 7) == "Gamepad" then
		k = "pad"
	elseif t == Enum.UserInputType.Keyboard or t.Name:sub(1, 5) == "Mouse" then
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			return
		end
		k = "keys"
	end
	if k ~= kind then
		kind = k
		kindChanged:Fire()
	end
end
if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
	kind = "touch"
end
UserInputService.LastInputTypeChanged:Connect(readKind)
function Ui.input(): InputKind
	return kind
end

local GLYPH = { LMB = "mouse-button-left", RMB = "mouse-button-right" } :: { [string]: string }
-- A little keyboard key with a lip. Shows the controller face when a pad is in use; hides on touch.
function Ui.key(parent: Instance?, key: string, padKey: string?, px: number?, props: { [string]: any }?): Frame
	local h = px or 26
	local lip: Frame = new("Frame", parent, {
		Name = "Key",
		Size = UDim2.fromOffset(h, h + 4),
		BackgroundColor3 = P.CreamDark,
		Corner = h * 0.24,
		Stroke = { P.ChocolateDark, 2 },
	})
	for k, v in props or {} do
		(lip :: any)[k] = v
	end
	local face: Frame = new("Frame", lip, {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -4),
		BackgroundColor3 = P.Cream,
		Corner = h * 0.24,
	})
	local text = Ui.label(face, "", h * 0.6, P.ChocolateDark, { font = Ui.Wide })
	local icon = Icons.make(face, "circle", h * 0.72, P.ChocolateDark)
	icon.Size = UDim2.fromScale(1, 1)
	local function draw()
		local k = if kind == "pad" then padKey or key else key
		lip.Visible = kind ~= "touch" and not (kind == "pad" and padKey == nil)
		local g: string? = if kind == "pad" then padKey else GLYPH[key]
		icon.Visible = g ~= nil
		text.Visible = g == nil
		if g then
			Icons.set(icon, g)
		else
			text.Text = k
			local w = if #k > 1 then h * (0.5 + #k * 0.36) else h
			lip.Size = UDim2.fromOffset(w, h + 4)
		end
	end
	draw()
	local c = kindChanged.Event:Connect(draw)
	lip.Destroying:Connect(function()
		c:Disconnect()
	end)
	return lip
end

-- ---------------------------------------------------------------- studio push-button
export type ButtonOpts = {
	text: string?,
	icon: string?,
	color: Color3?,
	ink: Color3?,
	size: UDim2?,
	pos: UDim2?,
	anchor: Vector2?,
	px: number?,
	key: string?,
	pad: string?,
	coins: number?, -- shows a coin and a price after the text
	radius: number?,
	sound: string?,
	name: string?,
	z: number?,
	on: (() -> ())?,
}
export type Button = {
	root: TextButton,
	face: Frame,
	text: TextLabel,
	icon: TextLabel?,
	set: (string) -> (),
	enable: (boolean) -> (),
	tint: (Color3, Color3?) -> (),
}
local LIP = 6
function Ui.button(parent: Instance?, o: ButtonOpts): Button
	local color = o.color or P.Tomato
	local ink = o.ink or P.Cream
	local px = o.px or 20
	local r = o.radius or 14
	local root: TextButton = new("TextButton", parent, {
		Name = o.name or (if o.text then (o.text:gsub("%W", "")) else "Button"),
		Size = o.size or UDim2.fromOffset(180, 54),
		Position = o.pos or UDim2.new(),
		AnchorPoint = o.anchor or Vector2.zero,
		ZIndex = o.z or 1,
	})
	local base: Frame = new("Frame", root, {
		Name = "Base",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = P.dark(color, 0.52),
		Corner = r,
		Stroke = { P.ChocolateDark, 3 },
	})
	local face: Frame = new("Frame", root, {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -LIP),
		BackgroundColor3 = color,
		Corner = r,
		ZIndex = 2,
	})
	Ui.wash(face, 1, 0.86)
	new("Frame", face, {
		Name = "Shine",
		Size = UDim2.new(1, -r * 1.4, 0, 3),
		Position = UDim2.fromOffset(r * 0.7, 4),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.6,
		Corner = 2,
	})
	local row: Frame = new("Frame", face, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
	new("UIListLayout", row, {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	})
	if o.key then
		Ui.key(row, o.key, o.pad, 24, { LayoutOrder = 0 })
	end
	local icon: TextLabel? = nil
	if o.icon then
		local i = Icons.make(row, o.icon, px * 1.3, ink)
		i.LayoutOrder = 1
		icon = i
	end
	local text = Ui.label(row, o.text or "", px, ink, { font = Ui.Display, auto = true })
	text.LayoutOrder = 2
	text.Visible = (o.text or "") ~= ""
	if o.coins then
		local c = Icons.make(row, "circle-dollar-sign", px * 1.15, P.Mustard)
		c.LayoutOrder = 3
		if color == P.Mustard then
			c.TextColor3 = ink
		end
		local n = Ui.label(row, Ui.commas(o.coins), px, ink, { font = Ui.Wide, auto = true })
		n.LayoutOrder = 4
		n.Name = "Price"
	end
	local on = true
	Motion.button(root, {
		down = 0.97,
		hover = 1.03,
		onDown = function()
			Motion.spring(face, { Position = UDim2.fromOffset(0, LIP - 1) }, 14, 1)
			Sfx.play(if on then (o.sound or "press") else "deny")
		end,
		onHover = function()
			if on then
				Sfx.play("hover")
			end
		end,
	})
	local function up()
		Motion.spring(face, { Position = UDim2.new() }, 9, 0.45)
	end
	root.MouseButton1Up:Connect(up)
	root.MouseLeave:Connect(up)
	root.InputEnded:Connect(up)
	root.Activated:Connect(function()
		if on and o.on then
			o.on()
		elseif not on then
			Motion.impulse(root, "Rotation", 60, 7, 0.3)
		end
	end)
	local now, nowInk = color, ink
	local function paint()
		local c = if on then now else Color3.fromRGB(158, 138, 116)
		face.BackgroundColor3 = c
		base.BackgroundColor3 = P.dark(c, 0.52)
		for _, d in row:GetChildren() do
			if d:IsA("TextLabel") then
				d.TextColor3 = if on then nowInk else Color3.fromRGB(226, 212, 190)
			end
		end
	end
	return {
		root = root,
		face = face,
		text = text,
		icon = icon,
		set = function(t: string)
			text.Text = t
			text.Visible = t ~= ""
		end,
		enable = function(v: boolean)
			if v ~= on then
				on = v
				paint()
			end
		end,
		tint = function(c: Color3, i: Color3?)
			now, nowInk = c, i or nowInk
			paint()
		end,
	}
end

-- ---------------------------------------------------------------- striped meter
export type Meter = { root: Frame, fill: Frame, set: (number, boolean?) -> () }
function Ui.meter(parent: Instance?, props: { [string]: any }, a: Color3, b: Color3): Meter
	local root: Frame = new("Frame", parent, { BackgroundColor3 = P.ChocolateDark, Corner = 8, Name = "Meter" })
	for k, v in props do
		(root :: any)[k] = v
	end
	local lag: Frame = new("Frame", root, { BackgroundColor3 = P.Cream, Size = UDim2.fromScale(1, 1), Corner = 8 })
	local fill: Frame = new("Frame", root, {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromScale(1, 1),
		Corner = 8,
		ZIndex = 2,
	})
	new("UIGradient", fill, {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, a),
			ColorSequenceKeypoint.new(0.49, a),
			ColorSequenceKeypoint.new(0.5, b),
			ColorSequenceKeypoint.new(1, b),
		}),
	})
	local last = -1
	return {
		root = root,
		fill = fill,
		set = function(v: number, snap: boolean?)
			local x = math.clamp(v, 0, 1)
			if math.abs(x - last) < 0.002 then
				return
			end
			local size = UDim2.fromScale(x, 1)
			fill.Visible = x > 0.02
			if snap or last < 0 then
				fill.Size, lag.Size = size, size
			else
				Motion.spring(fill, { Size = size }, 5, 0.8)
				task.delay(0.35, function()
					Motion.spring(lag, { Size = size }, 2.2, 1)
				end)
			end
			last = x
		end,
	}
end

-- ---------------------------------------------------------------- painted plates (cached, filled in when ready)
local PLATES: { [string]: any } = {
	walnut = {
		w = 520,
		h = 360,
		look = "wood",
		planks = 4,
		color = P.Walnut,
		color2 = P.dark(P.Walnut, 0.62),
		edge = P.ChocolateDark,
		border = 5,
		radius = 34,
		bevel = 0.7,
		grain = 0.9,
		wear = 0.15,
		shadow = 18,
		seed = 4,
	},
	cream = {
		w = 200,
		h = 160,
		look = "paper",
		color = P.Cream,
		color2 = Color3.fromRGB(243, 224, 188),
		edge = P.Chocolate,
		border = 3,
		radius = 16,
		grain = 0.35,
		wear = 0.12,
		shadow = 8,
		seed = 9,
	},
}
local ready: { [string]: any } = {}
local waiting: { [string]: { any } } = {}
function Ui.plate(image: ImageLabel | ImageButton, name: string)
	local plate = ready[name]
	if plate then
		Paint.apply(image, plate)
		return
	end
	local o = PLATES[name]
	image.BackgroundTransparency = 0
	image.BackgroundColor3 = o.color
	local q: { any } = waiting[name] or {}
	waiting[name] = q
	table.insert(q, image)
end
-- Paints everything the menus need. Runs behind the title card.
function Ui.prepare()
	for name, o in PLATES do
		if not ready[name] then
			local plate = Paint.plate(o)
			ready[name] = plate
			for _, image in waiting[name] or {} do
				Paint.apply(image, plate)
			end
			task.wait()
		end
	end
end
function Ui.panel(parent: Instance?, name: string, size: UDim2, pos: UDim2?, anchor: Vector2?): ImageLabel
	local i: ImageLabel = new("ImageLabel", parent, {
		Name = name,
		Size = size,
		Position = pos or UDim2.new(),
		AnchorPoint = anchor or Vector2.zero,
	})
	Ui.plate(i, name)
	return i
end

-- ---------------------------------------------------------------- small print
function Ui.commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function Ui.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 86400 then
		return `{s // 86400}d {s % 86400 // 3600}h`
	elseif s >= 3600 then
		return `{s // 3600}h {s % 3600 // 60}m`
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

function Ui.rarity(name: string?): Color3
	return P.Rarity[name or "Common"] or P.Rarity.Common
end

-- Mutations get a louder look than any rarity: they are the pull everyone hears about.
export type Mutation = { color: Color3, ink: Color3, oneIn: number, name: string }
local MUTATION = {
	Golden = { color = Color3.fromRGB(255, 206, 64), ink = P.ChocolateDark, oneIn = 400, name = "Golden" },
	VoidForged = { color = Color3.fromRGB(150, 96, 236), ink = P.Cream, oneIn = 160, name = "Void-Forged" },
	Prismatic = { color = Color3.fromRGB(112, 214, 232), ink = P.ChocolateDark, oneIn = 80, name = "Prismatic" },
	Volcanic = { color = Color3.fromRGB(255, 112, 40), ink = P.ChocolateDark, oneIn = 40, name = "Volcanic" },
	Static = { color = Color3.fromRGB(244, 230, 96), ink = P.ChocolateDark, oneIn = 18, name = "Static" },
} :: { [string]: Mutation }
function Ui.mutation(id: string?): Mutation?
	return if id then MUTATION[id] else nil
end

-- Names the interface uses for props. Ids stay as the server knows them.
Ui.Prop = {
	Axe = { name = "Foam Mallet", mesh = "Mallet" },
	SharpAxe = { name = "Golden Mallet", mesh = "GoldMallet" },
	Bow = { name = "Plunger Launcher", mesh = "Launcher" },
	Trap = { name = "Banana Peel", mesh = "Peel" },
	Medkit = { name = "TV Dinner", mesh = "Dinner" },
	wood = { name = "Planks", mesh = "Plank" },
	scrap = { name = "Tape", mesh = "Tape" },
} :: { [string]: { name: string, mesh: string } }

Ui.EmoteIcon = {
	Wave = "square-face-waving-hand",
	MicDrop = "microphone",
	Confetti = "party-cracker",
	VictoryLap = "person-running",
	Encore = "person-dancing",
	Applause = "megaphone-cheer",
} :: { [string]: string }

Ui.Themes = Config.Themes
Ui.Scale = Screen.scale

return Ui
