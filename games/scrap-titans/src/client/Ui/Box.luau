--!strict
-- The model-kit box as a UI toolkit: printed card, blueprint paper, moulded runners you snap parts off,
-- enamel buttons with a lip they press into, decals, key-caps and grade badges.
local Art = require(script.Parent.Parent.Art)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Paint = require(script.Parent.Parent.Kit.Paint)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Box = {}
local rgb = Color3.fromRGB
local INK = Art.Black

-- ------------------------------------------------------------- painted skins, shared by every widget
type Skin = { make: () -> Paint.Plate?, plate: Paint.Plate?, waiting: { ImageLabel | ImageButton }, busy: boolean }
local skins: { [string]: Skin } = {}

local function skin(name: string, make: () -> Paint.Plate?)
	skins[name] = { make = make, plate = nil, waiting = {}, busy = false }
end

local function card(color: Color3, seed: number, edge: Color3?): () -> Paint.Plate?
	return function(): Paint.Plate?
		return Paint.plate({
			w = 260,
			h = 200,
			look = "paper",
			shape = "chamfer",
			color = color,
			color2 = color:Lerp(INK, 0.1),
			edge = edge or INK,
			border = 5,
			radius = 16,
			bevel = 0.12,
			grain = 0.45,
			wear = 0.32,
			shadow = 9,
			seed = seed,
		})
	end
end
local function enamel(color: Color3, gloss: number?): () -> Paint.Plate?
	return function(): Paint.Plate?
		return Paint.plate({
			w = 132,
			h = 72,
			look = "enamel",
			shape = "chamfer",
			color = color:Lerp(Color3.new(1, 1, 1), 0.08),
			color2 = color:Lerp(INK, 0.14),
			edge = INK,
			border = 4,
			radius = 14,
			bevel = 0.7,
			gloss = gloss or 0.35,
			grain = 0.12,
			wear = 0.08,
			shadow = 0,
		})
	end
end
local function flat(color: Color3, shape: string?, border: number?): () -> Paint.Plate?
	return function(): Paint.Plate?
		return Paint.plate({
			w = 132,
			h = 72,
			look = "plain",
			shape = (shape or "chamfer") :: any,
			color = color,
			color2 = color,
			edge = INK,
			border = border or 4,
			radius = 14,
			bevel = 0,
			grain = 0,
			wear = 0,
			shadow = 0,
		})
	end
end

local COLORS: { [string]: Color3 } = {
	red = Art.Red,
	blue = Art.Blue,
	yellow = Art.Yellow,
	cream = rgb(238, 230, 210),
	grey = rgb(150, 150, 156),
	gun = rgb(82, 88, 102),
	green = rgb(78, 178, 76),
	orange = rgb(240, 122, 50),
}
Box.Colors = COLORS
for k, c in COLORS do
	skin("b-" .. k, enamel(c))
	skin("lip-" .. k, flat(c:Lerp(INK, 0.55)))
end
skin("card", card(rgb(240, 232, 212), 3))
skin("blueprint", card(rgb(34, 84, 188), 5))
skin("redprint", card(rgb(190, 44, 36), 6))
skin("inkcard", card(rgb(44, 46, 58), 7))
skin("yellowcard", card(rgb(250, 194, 34), 8))
skin("tag", flat(INK, "slant", 0))
skin("tag-red", flat(Art.Red, "slant", 4))
skin("tag-blue", flat(Art.Blue, "slant", 4))
skin("tag-yellow", flat(Art.Yellow, "slant", 4))
skin("tag-cream", flat(rgb(240, 232, 212), "slant", 4))
skin("well", function(): Paint.Plate?
	return Paint.plate({
		w = 120,
		h = 80,
		look = "plain",
		shape = "chamfer",
		color = rgb(202, 192, 170),
		color2 = rgb(222, 213, 192),
		edge = INK,
		border = 3,
		radius = 10,
		bevel = -0.5,
		grain = 0.1,
		wear = 0.1,
		shadow = 0,
	})
end)
skin("wellon", function(): Paint.Plate?
	return Paint.plate({
		w = 120,
		h = 80,
		look = "plain",
		shape = "chamfer",
		color = rgb(255, 184, 24),
		color2 = rgb(255, 214, 70),
		edge = INK,
		border = 5,
		radius = 10,
		bevel = 0.4,
		grain = 0.1,
		wear = 0.1,
		shadow = 0,
	})
end)
skin("inkwell", function(): Paint.Plate?
	return Paint.plate({
		w = 120,
		h = 80,
		look = "plain",
		shape = "chamfer",
		color = rgb(24, 25, 34),
		color2 = rgb(40, 42, 56),
		edge = INK,
		border = 3,
		radius = 10,
		bevel = -0.5,
		grain = 0.1,
		wear = 0.1,
		shadow = 0,
	})
end)
-- A moulded plastic runner: hollow frame with a round cross-section.
local function runner(color: Color3): () -> Paint.Plate?
	return function(): Paint.Plate?
		local w, h, r = 96, 96, 8
		local content = Paint.image(w, h, function(x: number, y: number): (number, number, number, number)
			local d = Paint.roundBox(x - w / 2, y - h / 2, w / 2 - 4 - r, h / 2 - 4 - r, 12)
			local t = d / r
			local a = 1 - Paint.smooth(0.9, 1.12, math.abs(t))
			-- light from above: which way does the tube face here?
			local ny = if y < h / 2 then t else -t
			local nx = if x < w / 2 then t else -t
			local inTop = math.abs(y - h / 2) > math.abs(x - w / 2)
			local n = if inTop then ny else nx * 0.7
			local l = 0.62 + n * 0.34 + math.max(0, 1 - math.abs(n - 0.45) * 4) * 0.3
			if math.abs(t) > 0.82 then
				l *= 0.25
			end
			return math.min(1, color.R * l), math.min(1, color.G * l), math.min(1, color.B * l), a
		end)
		return { content = content, w = w, h = h, slice = Rect.new(34, 34, 62, 62), pad = 0, color = color }
	end
end
skin("runner", runner(rgb(226, 222, 212)))
skin("runner-red", runner(rgb(236, 70, 56)))
skin("runner-blue", runner(rgb(70, 124, 236)))
skin("runner-yellow", runner(rgb(255, 204, 50)))

local function paintSkin(s: Skin)
	if s.busy or s.plate then
		return
	end
	s.busy = true
	task.spawn(function()
		local ok, plate = pcall(s.make)
		if ok and plate then
			s.plate = plate
			for _, img in s.waiting do
				if img.Parent then
					Paint.apply(img, plate)
				end
			end
		end
		s.waiting = {}
	end)
end

function Box.skin(img: ImageLabel | ImageButton, name: string, scale: number?)
	local s = skins[name]
	if s == nil then
		return
	end
	img.BackgroundTransparency = 1
	if s.plate then
		Paint.apply(img, s.plate, scale)
	else
		table.insert(s.waiting, img)
		paintSkin(s)
	end
end

local grid: Content? = nil
local dots: Content? = nil
-- Paints the whole set up front (behind the title card) so no screen ever pops in unpainted.
function Box.preload()
	grid = Paint.image(48, 48, function(x: number, y: number): (number, number, number, number)
		local major = x < 1.5 or y < 1.5
		local minor = x % 12 < 1 or y % 12 < 1
		return 1, 1, 1, if major then 0.34 elseif minor then 0.13 else 0
	end)
	dots = Paint.image(16, 16, function(x: number, y: number): (number, number, number, number)
		local d = math.sqrt((x - 8) ^ 2 + (y - 8) ^ 2)
		return 0, 0, 0, 0.13 * (1 - Paint.smooth(2.6, 3.8, d))
	end)
	for _, s in skins do
		if not s.plate and not s.busy then
			paintSkin(s)
			task.wait()
		end
	end
end

function Box.texture(parent: Instance, kind: "grid" | "dots", inset: number?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = "Texture"
	i.BackgroundTransparency = 1
	local n = inset or 14
	i.Position = UDim2.fromOffset(n, n)
	i.Size = UDim2.new(1, -n * 2, 1, -n * 2)
	i.ScaleType = Enum.ScaleType.Tile
	i.TileSize = if kind == "grid" then UDim2.fromOffset(48, 48) else UDim2.fromOffset(12, 12)
	task.spawn(function()
		for _ = 1, 200 do
			local c = if kind == "grid" then grid else dots
			if c then
				(i :: any).ImageContent = c
				return
			end
			task.wait(0.05)
		end
	end)
	i.Parent = parent
	return i
end

-- ------------------------------------------------------------- parts of a layout
export type At = {
	pos: UDim2?,
	size: UDim2?,
	anchor: Vector2?,
	z: number?,
	rot: number?,
	name: string?,
}
local function place(g: GuiObject, o: At)
	g.Position = o.pos or UDim2.new()
	g.Size = o.size or UDim2.fromScale(1, 1)
	g.AnchorPoint = o.anchor or Vector2.zero
	g.ZIndex = o.z or 1
	g.Rotation = o.rot or 0
	if o.name then
		g.Name = o.name
	end
end

function Box.frame(parent: Instance, o: At, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	place(f, o)
	f.Parent = parent
	return f
end

function Box.panel(parent: Instance, look: string, o: At): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BorderSizePixel = 0
	place(i, o)
	Box.skin(i, look)
	i.Parent = parent
	return i
end

export type Text = At & {
	text: string,
	px: number?,
	color: Color3?,
	font: Font?,
	x: Enum.TextXAlignment?,
	y: Enum.TextYAlignment?,
	stroke: number?,
	strokeColor: Color3?,
	wrap: boolean?,
	fit: boolean?,
	line: number?,
	bare: boolean?,
	hug: boolean?,
}
function Box.text(parent: Instance, o: Text): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = o.text
	t.FontFace = o.font or Art.Text
	t.TextSize = o.px or 18
	t.TextColor3 = o.color or INK
	t.TextXAlignment = o.x or Enum.TextXAlignment.Left
	t.TextYAlignment = o.y or Enum.TextYAlignment.Center
	t.TextWrapped = o.wrap == true
	if o.line then
		t.LineHeight = o.line
	end
	place(t, o)
	if o.fit then
		t.TextScaled = true
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = o.px or 18
		c.MinTextSize = 6 -- a floor of 14 cut words off on phones
		c.Parent = t
	end
	if o.stroke then
		local s = Instance.new("UIStroke")
		s.Thickness = o.stroke
		s.Color = o.strokeColor or INK
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = t
	end
	t.Parent = parent
	return t
end

-- Loud box lettering: slanted, outlined, with a hard second shadow.
function Box.title(parent: Instance, o: Text): TextLabel
	local px = o.px or 52
	o.font = o.font or Art.DisplayItalic
	o.stroke = o.stroke or math.max(3, px * 0.09)
	local t = Box.text(parent, o)
	if o.bare then
		return t
	end
	-- Lettering is printed on an ink strip. A hugging strip is as long as its words.
	local pad = math.floor(px * 0.44)
	t.BackgroundColor3 = INK
	t.BackgroundTransparency = 0
	t.BorderSizePixel = 0
	local hug = o.hug
	if hug == nil then
		hug = t.TextXAlignment == Enum.TextXAlignment.Left and not o.fit and not o.line
	end
	if hug then
		t.AutomaticSize = Enum.AutomaticSize.X
		t.Size = UDim2.new(0, 0, t.Size.Y.Scale, t.Size.Y.Offset)
		local inset = Instance.new("UIPadding")
		inset.PaddingLeft, inset.PaddingRight = UDim.new(0, pad), UDim.new(0, pad)
		inset.Parent = t
	end
	-- Slanted ends sit in the margin, so they never cover a letter.
	local out = if hug then pad else 0
	for side = 0, 1 do
		local cap = Instance.new("Frame")
		cap.Name = "Cap"
		cap.BorderSizePixel = 0
		cap.BackgroundColor3 = INK
		cap.AnchorPoint = Vector2.new(0.5, 0.5)
		cap.Size = UDim2.new(0, math.max(6, px * 0.24), 1, 2)
		cap.Position = UDim2.new(side, if side == 0 then -out else out, 0.5, 0)
		cap.Rotation = 11
		cap.ZIndex = 0
		cap.Parent = t
	end
	return t
end

-- Hard-edged diagonal colour bands, the background of every box lid.
function Box.bands(parent: Instance, o: At, rotation: number, bands: { { any } }): Frame
	local f = Box.frame(parent, o, Color3.new(1, 1, 1))
	local keys: { ColorSequenceKeypoint } = {}
	local at = 0
	for i, b in bands do
		local color, stop = b[1] :: Color3, b[2] :: number
		table.insert(keys, ColorSequenceKeypoint.new(at, color))
		if i == #bands then
			table.insert(keys, ColorSequenceKeypoint.new(1, color))
		else
			table.insert(keys, ColorSequenceKeypoint.new(stop - 0.002, color))
			at = stop
		end
	end
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(keys)
	g.Rotation = rotation
	g.Parent = f
	return f
end

function Box.corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end
function Box.outline(parent: Instance, w: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = w
	s.Color = color or INK
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

-- A little moulded key, never a letter in brackets.
function Box.key(parent: Instance, label: string, o: At, px: number?): Frame
	local s = px or 34
	o.size = o.size or UDim2.fromOffset(math.max(s, #label * s * 0.42 + s * 0.5), s)
	local base = Box.frame(parent, o, rgb(150, 140, 120))
	Box.corner(base, 7)
	Box.outline(base, 2.5)
	local top = Box.frame(base, { size = UDim2.new(1, 0, 1, -5) }, rgb(246, 240, 226))
	Box.corner(top, 7)
	Box.text(top, { text = label, px = s * 0.56, font = Art.Text, x = Enum.TextXAlignment.Center })
	return base
end

-- Round printed badge with a serial, like the grade mark on a kit.
function Box.badge(parent: Instance, top: string, small: string, color: Color3, o: At): Frame
	o.size = o.size or UDim2.fromOffset(84, 84)
	local f = Box.frame(parent, o, color)
	Box.corner(f, 99)
	Box.outline(f, 4)
	local ring = Box.frame(
		f,
		{ pos = UDim2.fromScale(0.5, 0.5), size = UDim2.new(1, -12, 1, -12), anchor = Vector2.new(0.5, 0.5) }
	)
	Box.corner(ring, 99)
	Box.outline(ring, 2, Art.White)
	Box.text(f, {
		text = top,
		px = 34,
		font = Art.Display,
		color = Art.White,
		stroke = 3,
		x = Enum.TextXAlignment.Center,
		pos = UDim2.fromScale(0, 0.12),
		size = UDim2.fromScale(1, 0.5),
	})
	Box.text(f, {
		text = small,
		px = 19,
		font = Art.Text,
		color = Art.White,
		x = Enum.TextXAlignment.Center,
		pos = UDim2.fromScale(0, 0.58),
		size = UDim2.fromScale(1, 0.24),
	})
	return f
end

export type Button = {
	root: TextButton,
	face: ImageLabel,
	label: TextLabel,
	set: (enabled: boolean) -> (),
	color: (name: string) -> (),
	text: (string) -> (),
}
export type ButtonSpec = At & {
	text: string,
	px: number?,
	color: string?,
	click: (() -> ())?,
	key: string?,
	sound: string?,
	font: Font?,
	hold: boolean?, -- plain sound only, no click tick (touch controls)
}
-- An enamel key on a dark lip. Hover lifts it, pressing sinks it, release springs back.
function Box.button(parent: Instance, o: ButtonSpec): Button
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	place(b, o)
	b.Name = o.name or o.text
	local kind = o.color or "cream"
	local lip = Box.panel(b, "lip-" .. kind, { pos = UDim2.fromOffset(0, 7) })
	local face = Box.panel(b, "b-" .. kind, { z = 2, name = "Face" })
	local px = o.px or 24
	local function ink(k: string): Color3
		return if k == "yellow" or k == "cream" then INK else Art.White
	end
	local t = Box.text(face, {
		text = o.text,
		px = px,
		font = o.font or Art.Display,
		color = ink(kind),
		x = Enum.TextXAlignment.Center,
		pos = UDim2.fromOffset(10, 0),
		size = UDim2.new(1, -20, 1, -2),
	})
	if o.key then
		Box.key(face, o.key, { pos = UDim2.new(1, -12, 0.5, 0), anchor = Vector2.new(1, 0.5) }, math.min(32, px * 1.1))
		t.Size = UDim2.new(1, -64, 1, -2)
	end
	local on, over, held = true, false, false
	local function go()
		local y = if not on then 5 elseif held then 6 elseif over then -3 else 0
		Motion.spring(face, { Position = UDim2.fromOffset(0, y) }, if held then 14 else 7, if held then 1 else 0.45)
		face.ImageColor3 = if not on
			then rgb(170, 166, 160)
			elseif over and not held then Color3.new(1, 1, 1)
			else rgb(244, 244, 244)
	end
	b.MouseEnter:Connect(function()
		if on then
			over = true
			go()
		end
	end)
	b.MouseLeave:Connect(function()
		over, held = false, false
		go()
	end)
	b.InputBegan:Connect(function(io: InputObject)
		local u = io.UserInputType
		if
			u == Enum.UserInputType.MouseButton1
			or u == Enum.UserInputType.Touch
			or io.KeyCode == Enum.KeyCode.ButtonA
		then
			held = true
			go()
		end
	end)
	b.InputEnded:Connect(function(io: InputObject)
		local u = io.UserInputType
		if
			u == Enum.UserInputType.MouseButton1
			or u == Enum.UserInputType.Touch
			or io.KeyCode == Enum.KeyCode.ButtonA
		then
			held = false
			go()
		end
	end)
	b.SelectionGained:Connect(function()
		over = true
		go()
	end)
	b.SelectionLost:Connect(function()
		over = false
		go()
	end)
	b.Activated:Connect(function()
		if not on then
			Sfx.play("error")
			Motion.impulse(face, "Rotation", 60, 9, 0.3)
			return
		end
		Sfx.play(o.sound or "tap")
		if o.click then
			o.click()
		end
	end)
	b.Parent = parent
	return {
		root = b,
		face = face,
		label = t,
		set = function(enabled: boolean)
			if on ~= enabled then
				on = enabled
				t.TextTransparency = if enabled then 0 else 0.45
				go()
			end
		end,
		color = function(name: string)
			if name ~= kind then
				kind = name
				Box.skin(face, "b-" .. name)
				Box.skin(lip, "lip-" .. name)
				t.TextColor3 = ink(name)
			end
		end,
		text = function(s: string)
			t.Text = s
		end,
	}
end

export type Bar = { root: Frame, set: (v: number, instant: boolean?) -> (), color: (Color3) -> () }
-- A tape-measure bar: fill snaps, a pale ghost chases it.
function Box.bar(parent: Instance, o: At, color: Color3, ticks: number?): Bar
	local f = Box.frame(parent, o, rgb(30, 30, 40))
	Box.outline(f, 3)
	local ghost = Box.frame(f, { size = UDim2.fromScale(0, 1) }, Art.White)
	local fill = Box.frame(f, { size = UDim2.fromScale(0, 1), z = 2 }, color)
	Box.frame(fill, { size = UDim2.fromScale(1, 0.34) }, Color3.new(1, 1, 1)).BackgroundTransparency = 0.68
	for i = 1, (ticks or 1) - 1 do
		Box.frame(f, { pos = UDim2.fromScale(i / (ticks :: number), 0), size = UDim2.new(0, 2, 1, 0), z = 3 }, INK)
	end
	local now = 0
	return {
		root = f,
		set = function(v: number, instant: boolean?)
			v = math.clamp(v, 0, 1)
			if math.abs(v - now) < 0.001 then
				return
			end
			local down = v < now
			now = v
			if instant then
				fill.Size = UDim2.fromScale(v, 1)
				ghost.Size = fill.Size
			elseif down then
				fill.Size = UDim2.fromScale(v, 1)
				Motion.tween(ghost, 0.55, { Size = UDim2.fromScale(v, 1) }, Enum.EasingStyle.Quad)
			else
				ghost.Size = UDim2.fromScale(v, 1)
				Motion.tween(fill, 0.45, { Size = UDim2.fromScale(v, 1) }, Enum.EasingStyle.Quad)
			end
		end,
		color = function(c: Color3)
			fill.BackgroundColor3 = c
		end,
	}
end

-- A corner cluster that scales with the window. compactPos is where it sits on a phone.
function Box.cluster(
	gui: ScreenGui,
	anchor: Vector2,
	pos: UDim2,
	w: number,
	h: number,
	compactK: number?,
	compactPos: UDim2?
): Frame
	local f = Box.frame(gui, { anchor = anchor, pos = pos, size = UDim2.fromOffset(w, h) })
	Screen.autoScale(f, compactK or 0.62)
	if compactPos then
		Screen.onLayout(function()
			f.Position = if Screen.compact() then compactPos else pos
		end)
	end
	return Box.frame(f, {})
end

-- The small buttons at the top left, next to Roblox's own.
function Box.topLeft(gui: ScreenGui, w: number): Frame
	local f = Box.frame(gui, { size = UDim2.fromOffset(w, 50) })
	Screen.autoScale(f, 0.8)
	Screen.besideTopbar(f)
	return f
end

-- A full-screen page laid out on a fixed 1480 x 830 sheet, fitted to any window.
function Box.sheet(gui: ScreenGui, w: number?, h: number?): Frame
	local W, H = w or 1480, h or 830
	local f = Box.frame(
		gui,
		{ anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(W, H) }
	)
	local s = Instance.new("UIScale")
	s.Parent = f
	Screen.onLayout(function()
		local v = Screen.viewport()
		s.Scale = math.min(v.X / (W + 48), v.Y / (H + 30))
	end)
	return f
end

function Box.clear(parent: Instance)
	for _, c in parent:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

function Box.comma(n: number): string
	local s = tostring(math.floor(n + 0.5))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			return s
		end
	end
	return s
end

function Box.clock(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then
		return string.format("%dh %02dm", sec // 3600, sec % 3600 // 60)
	end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

return Box
