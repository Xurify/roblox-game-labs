--!strict
-- The navigator's kit: sailcloth, parchment, painted wood and brass, plus the lettering every screen uses.
local Art = require(script.Parent.Parent.Art)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Paint = require(script.Parent.Parent.Kit.Paint)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local C = Color3.fromRGB
local Look = {}

-- Five sizes only.
Look.Huge = 56
Look.Head = 34
Look.Num = 30
Look.Sub = 23
Look.Body = 17

local PLATES: { [string]: Paint.Options } = {
	sail = {
		w = 260,
		h = 90,
		look = "cloth",
		shape = "round",
		radius = 9,
		color = C(253, 238, 208),
		color2 = C(236, 208, 168),
		stitch = C(192, 113, 58),
		bevel = 0.25,
		grain = 0.55,
		wear = 0.25,
		shadow = 9,
		seed = 3,
	},
	teal = {
		w = 260,
		h = 90,
		look = "cloth",
		shape = "round",
		radius = 9,
		color = C(42, 116, 124),
		color2 = C(24, 78, 90),
		stitch = C(236, 208, 160),
		bevel = 0.25,
		grain = 0.6,
		wear = 0.2,
		shadow = 9,
		seed = 4,
	},
	red = {
		w = 260,
		h = 90,
		look = "cloth",
		shape = "round",
		radius = 9,
		color = C(222, 78, 54),
		color2 = C(178, 46, 40),
		stitch = C(255, 224, 178),
		bevel = 0.25,
		grain = 0.6,
		wear = 0.2,
		shadow = 9,
		seed = 5,
	},
	parch = {
		w = 420,
		h = 300,
		look = "paper",
		shape = "torn",
		radius = 12,
		color = C(250, 232, 196),
		color2 = C(236, 208, 160),
		edge = C(196, 146, 94),
		border = 2,
		bevel = 0.1,
		grain = 0.5,
		wear = 0.45,
		shadow = 12,
		rough = 0.7,
		seed = 8,
	},
	note = {
		w = 220,
		h = 110,
		look = "paper",
		shape = "round",
		radius = 7,
		color = C(255, 241, 212),
		color2 = C(243, 218, 174),
		edge = C(206, 160, 108),
		border = 2,
		bevel = 0.15,
		grain = 0.4,
		wear = 0.25,
		shadow = 6,
		seed = 9,
	},
	noteDark = {
		w = 220,
		h = 110,
		look = "paper",
		shape = "round",
		radius = 7,
		color = C(224, 198, 158),
		color2 = C(206, 174, 132),
		edge = C(172, 128, 88),
		border = 2,
		bevel = -0.2,
		grain = 0.5,
		wear = 0.35,
		shadow = 3,
		seed = 10,
	},
	wood = {
		w = 320,
		h = 120,
		look = "wood",
		shape = "round",
		radius = 16,
		color = C(150, 94, 58),
		color2 = C(104, 62, 42),
		edge = C(74, 42, 32),
		border = 3,
		bevel = 0.5,
		grain = 0.8,
		wear = 0.3,
		planks = 2,
		shadow = 12,
		seed = 12,
	},
	brass = {
		w = 120,
		h = 64,
		look = "metal",
		shape = "round",
		radius = 12,
		color = C(244, 198, 104),
		color2 = C(196, 134, 62),
		edge = C(122, 74, 40),
		border = 2,
		bevel = 0.7,
		gloss = 0.35,
		grain = 0.3,
		wear = 0.2,
		shadow = 7,
		seed = 14,
	},
	go = {
		w = 200,
		h = 66,
		look = "wood",
		shape = "round",
		radius = 13,
		color = C(232, 88, 58),
		color2 = C(186, 50, 42),
		edge = C(110, 34, 34),
		border = 3,
		bevel = 0.7,
		gloss = 0.2,
		grain = 0.45,
		wear = 0.15,
		shadow = 8,
		seed = 15,
	},
	calm = {
		w = 200,
		h = 66,
		look = "wood",
		shape = "round",
		radius = 13,
		color = C(52, 132, 138),
		color2 = C(28, 88, 100),
		edge = C(16, 52, 62),
		border = 3,
		bevel = 0.7,
		gloss = 0.2,
		grain = 0.45,
		wear = 0.15,
		shadow = 8,
		seed = 16,
	},
	off = {
		w = 200,
		h = 66,
		look = "wood",
		shape = "round",
		radius = 13,
		color = C(196, 172, 142),
		color2 = C(172, 146, 118),
		edge = C(140, 110, 86),
		border = 3,
		bevel = 0.2,
		grain = 0.5,
		wear = 0.3,
		shadow = 4,
		seed = 17,
	},
	key = {
		w = 56,
		h = 56,
		look = "enamel",
		shape = "round",
		radius = 11,
		color = C(255, 247, 228),
		color2 = C(232, 204, 160),
		edge = C(134, 84, 50),
		border = 3,
		bevel = 0.8,
		grain = 0.1,
		wear = 0.05,
		shadow = 5,
		seed = 18,
	},
	leather = {
		w = 200,
		h = 200,
		look = "leather",
		shape = "round",
		radius = 60,
		color = C(156, 88, 52),
		color2 = C(112, 58, 40),
		edge = C(226, 172, 84),
		border = 6,
		stitch = C(244, 206, 140),
		bevel = 0.6,
		grain = 0.6,
		wear = 0.3,
		shadow = 9,
		seed = 19,
	},
	groove = {
		w = 120,
		h = 26,
		look = "wood",
		shape = "round",
		radius = 12,
		color = C(92, 56, 42),
		color2 = C(116, 72, 50),
		edge = C(62, 36, 30),
		border = 2,
		bevel = -0.6,
		grain = 0.3,
		wear = 0,
		shadow = 0,
		seed = 20,
	},
}

export type Kind =
	"sail"
	| "teal"
	| "red"
	| "parch"
	| "note"
	| "noteDark"
	| "wood"
	| "brass"
	| "go"
	| "calm"
	| "off"
	| "key"
	| "leather"
	| "groove"

function Look.plate(kind: Kind): Paint.Plate
	return Paint.plate(PLATES[kind])
end

-- Paint everything behind the title card so no screen waits later.
function Look.prepare()
	for kind in PLATES do
		Look.plate(kind :: Kind)
	end
end

function Look.box(parent: Instance?, w: number, h: number, pos: UDim2?, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(w, h)
	f.Position = pos or UDim2.new()
	f.AnchorPoint = anchor or Vector2.zero
	f.Parent = parent
	return f
end

-- A plate whose VISIBLE edge is w x h; the painted shadow spills outside.
function Look.panel(parent: Instance?, kind: Kind, w: number, h: number, pos: UDim2?, anchor: Vector2?): ImageLabel
	local plate = Look.plate(kind)
	local a = anchor or Vector2.zero
	local p = pos or UDim2.new()
	local label = Instance.new("ImageLabel")
	label.Name = "Panel"
	Paint.apply(label, plate)
	label.AnchorPoint = a
	label.Size = UDim2.fromOffset(w + plate.pad * 2, h + plate.pad * 2)
	label.Position = p + UDim2.fromOffset(plate.pad * (a.X * 2 - 1), plate.pad * (a.Y * 2 - 1))
	label.Parent = parent
	return label
end

-- Swap the material of something made by panel() or button().
function Look.dress(image: ImageLabel | ImageButton, kind: Kind)
	Paint.apply(image, Look.plate(kind))
end

local function label(parent: Instance?, text: string, size: number, color: Color3, font: Font): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = font
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Size = UDim2.fromOffset(200, size + 6)
	l.Parent = parent
	return l
end

function Look.text(parent: Instance?, text: string, size: number?, color: Color3?, bold: boolean?): TextLabel
	return label(parent, text, size or Look.Body, color or Art.Ink, if bold then Art.TextBold else Art.Text)
end

function Look.title(parent: Instance?, text: string, size: number?, color: Color3?): TextLabel
	return label(parent, text, size or Look.Head, color or Art.Ink, Art.Display)
end

function Look.at(l: GuiObject, x: number, y: number, w: number, h: number)
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
end

function Look.centre(l: TextLabel)
	l.TextXAlignment = Enum.TextXAlignment.Center
end

function Look.right(l: TextLabel)
	l.TextXAlignment = Enum.TextXAlignment.Right
end

-- Lettering that has to stay readable over sky: a soft dark rim.
function Look.rim(l: TextLabel, color: Color3?, width: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Art.Ink
	s.Thickness = width or 2
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Transparency = 0.15
	s.Parent = l
	return s
end

-- A drawn key: letters for the keyboard, a mouse for clicks.
local KEY_ICON: { [string]: string } = { Space = "key-space", Shift = "key-shift", Tab = "key-tab" }
function Look.key(parent: Instance?, key: string, size: number?, pos: UDim2?, anchor: Vector2?): ImageLabel
	local s = size or 34
	local icon = KEY_ICON[key]
	local wide = #key > 1 and not icon and key:byte() < 128
	local cap = Look.panel(parent, "key", if icon or wide then s * 1.35 else s, s, pos, anchor)
	cap.Name = "Key" .. key
	if icon then
		local i = Icons.make(cap, icon, math.floor(s * 0.78), Art.Ink)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromScale(0.5, 0.47)
	else
		local l = Look.text(cap, key, math.floor(s * 0.6), Art.Ink, true)
		l.Size = UDim2.fromScale(1, 0.95)
		Look.centre(l)
	end
	return cap
end

export type Button = {
	face: ImageButton,
	label: TextLabel,
	kind: Kind,
	enabled: boolean,
	set: (text: string?, kind: Kind?, enabled: boolean?) -> (),
}

export type ButtonSpec = {
	name: string?,
	text: string,
	w: number,
	h: number,
	kind: Kind?,
	icon: string?,
	size: number?,
	pos: UDim2?,
	anchor: Vector2?,
	sound: string?,
	click: () -> (),
}

local INK_ON: { [string]: Color3 } = {
	go = C(255, 244, 222),
	calm = C(255, 244, 222),
	red = C(255, 244, 222),
	teal = C(255, 244, 222),
	off = C(112, 86, 68),
	brass = Art.Ink,
	sail = Art.Ink,
	note = Art.Ink,
}

function Look.button(parent: Instance?, spec: ButtonSpec): Button
	local kind: Kind = spec.kind or "go"
	local plate = Look.plate(kind)
	local a = spec.anchor or Vector2.zero
	-- The holder keeps the layout still while the face squashes and springs.
	local face = Instance.new("ImageButton")
	face.Name = spec.name or spec.text
	face.AutoButtonColor = false
	Paint.apply(face, plate)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Size = UDim2.fromOffset(spec.w + plate.pad * 2, spec.h + plate.pad * 2)
	local p = spec.pos or UDim2.new()
	face.Position = p + UDim2.fromOffset(spec.w * (0.5 - a.X), spec.h * (0.5 - a.Y))
	local text = Look.text(face, spec.text, spec.size or 20, INK_ON[kind] or Art.Ink, true)
	text.Size = UDim2.new(1, -plate.pad * 2, 1, -6)
	text.Position = UDim2.fromOffset(plate.pad, 1)
	Look.centre(text)
	if spec.icon then
		local s = math.floor((spec.size or 20) * 1.25)
		local icon = Icons.make(face, spec.icon, s, text.TextColor3)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		if spec.text == "" then
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.48)
		else
			-- Icon and words sit together in the middle, however wide the button is.
			local shift = s * 0.62
			text.Position = UDim2.fromOffset(plate.pad + shift, 1)
			text.Size = UDim2.new(1, -plate.pad * 2, 1, -6)
			icon.AnchorPoint = Vector2.new(1, 0.5)
			local function hug()
				local w = #text.Text * (spec.size or 20) * 0.53
				if text.TextBounds.X > 0 and face.AbsoluteSize.X > 0 then
					w = text.TextBounds.X * face.Size.X.Offset / face.AbsoluteSize.X
				end
				icon.Position = UDim2.new(0.5, shift - w / 2 - s * 0.34, 0.5, -2)
			end
			hug()
			text:GetPropertyChangedSignal("TextBounds"):Connect(hug)
		end
	end
	local self: Button
	self = {
		face = face,
		label = text,
		kind = kind,
		enabled = true,
		set = function(t: string?, k: Kind?, enabled: boolean?)
			if t and text.Text ~= t then
				text.Text = t
			end
			if k and k ~= self.kind then
				self.kind = k
				Look.dress(face, k)
				local ink = INK_ON[k] or Art.Ink
				text.TextColor3 = ink
				local icon = face:FindFirstChild("Icon")
				if icon and icon:IsA("TextLabel") then
					icon.TextColor3 = ink
				end
			end
			if enabled ~= nil then
				self.enabled = enabled
			end
		end,
	}
	Motion.button(face, {
		hover = 1.045,
		down = 0.92,
		onHover = function()
			Sfx.play("hover")
		end,
	})
	face.Activated:Connect(function()
		if self.enabled then
			Sfx.play(spec.sound or "tap")
			spec.click()
		else
			Sfx.play("deny")
			Motion.impulse(Motion.scaleOf(face), "Scale", -3, 6, 0.4)
		end
	end)
	face.Parent = parent
	return self
end

-- Rope-and-groove progress bar. Returns a setter that chases the value.
function Look.bar(parent: Instance?, w: number, h: number, color: Color3, pos: UDim2?): (Frame, (number) -> ())
	local holder = Look.box(parent, w, h, pos)
	local back = Look.panel(holder, "groove", w, h)
	back.ZIndex = 1
	local clip = Look.box(holder, w - 8, h - 8, UDim2.fromOffset(4, 4))
	clip.ZIndex = 2
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = clip
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = fill
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(Color3.new(1, 1, 1), 0.45)),
		ColorSequenceKeypoint.new(0.45, color),
		ColorSequenceKeypoint.new(1, color:Lerp(Art.Ink, 0.3)),
	})
	g.Parent = fill
	local last = -1
	return holder,
		function(k: number)
			k = math.clamp(k, 0, 1)
			if math.abs(k - last) < 0.002 then
				return
			end
			last = k
			fill.Visible = k > 0.005
			Motion.spring(fill, { Size = UDim2.fromScale(math.max(k, (h - 8) / (w - 8)), 1) }, 3, 0.85)
		end
end

local coin: Content? = nil
-- Gleam: a sun-stamped gold coin.
function Look.coin(parent: Instance?, size: number, pos: UDim2?, anchor: Vector2?): ImageLabel
	if not coin then
		coin = Paint.image(64, 64, function(x, y)
			local dx, dy = x - 32, y - 32
			local r = math.sqrt(dx * dx + dy * dy)
			local a = 1 - Paint.smooth(29, 31, r)
			local lit = 0.5 - (dx + dy) / 90
			local base = C(255, 206, 92):Lerp(C(212, 134, 44), 1 - lit)
			if r > 25 then
				base = C(150, 86, 34):Lerp(C(255, 226, 136), Paint.smooth(0.25, 0.8, lit))
			else
				local ang = math.atan2(dy, dx)
				local ray = 11 + 5 * math.cos(ang * 8)
				local sun = 1 - Paint.smooth(ray - 1, ray + 1, r)
				base = base:Lerp(C(255, 240, 178), sun * 0.9)
				if r < 6.5 then
					base = C(226, 146, 52)
				end
			end
			local gleam = math.max(0, 1 - math.sqrt((dx + 12) ^ 2 + (dy + 14) ^ 2) / 9)
			base = base:Lerp(Color3.new(1, 1, 1), gleam * 0.7)
			return base.R, base.G, base.B, a
		end)
	end
	local i = Instance.new("ImageLabel")
	i.Name = "Coin"
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromOffset(size, size)
	i.Position = pos or UDim2.new()
	i.AnchorPoint = anchor or Vector2.zero
	if coin then
		i.ImageContent = coin
	end
	i.Parent = parent
	return i
end

local crate: Content? = nil
-- A small painted crate; tint it with ImageColor3 for its cargo.
function Look.crate(parent: Instance?, size: number, tint: Color3): ImageLabel
	if not crate then
		crate = Paint.image(48, 48, function(x, y)
			local e = Paint.roundBox(x - 24, y - 24, 21, 21, 4)
			local a = 1 - Paint.smooth(0, 1.4, e)
			local frame = math.max(math.abs(x - 24), math.abs(y - 24)) > 14
			local diag = math.abs((x - 24) - (y - 24)) < 5
			local plank = ((y - 10) % 9) < 1.2
			local v = 0.74 + Paint.fbm(x * 0.05, y * 0.4, 5, 2) * 0.16
			if frame or diag then
				v += 0.2
			elseif plank then
				v -= 0.26
			end
			if frame and (math.abs(x - 24) < 15.4 and math.abs(y - 24) < 15.4) then
				v -= 0.2
			end
			v += (24 - y) / 24 * 0.1
			if e > -2.2 then
				v *= 0.45
			end
			return v, v * 0.97, v * 0.92, a
		end)
	end
	local i = Instance.new("ImageLabel")
	i.Name = "Crate"
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromOffset(size, size)
	i.ImageColor3 = tint
	if crate then
		i.ImageContent = crate
	end
	i.Parent = parent
	return i
end

return Look
