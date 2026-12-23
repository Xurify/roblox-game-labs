--!strict
-- The interface is forged from the same stuff as the fairground: riveted cast iron, enamel plates,
-- hot metal bars and stamped lettering. Every screen builds from these pieces.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Paint = require(Kit.Paint)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Palette = require(script.Parent.Art.Palette)
local P = Palette.C

local UI = {}
UI.P = P
UI.C = {
	bg = P.IronDeep,
	panel = P.IronDark,
	panel2 = P.Iron,
	line = P.IronPale,
	text = P.Bone,
	dim = P.BoneDim,
	accent = P.Ember,
	good = Color3.fromRGB(122, 214, 168),
	bad = Color3.fromRGB(255, 104, 84),
	info = Color3.fromRGB(136, 214, 204),
	rare = Color3.fromRGB(198, 146, 255),
	fever = Color3.fromRGB(255, 122, 31),
	gold = P.Molten,
}
UI.MinTap = 56
UI.Display = Palette.Display
UI.Body = Palette.Text

local DARK = Color3.fromRGB(38, 24, 26)

---------------------------------------------------------------------------------------------------- plates

local skins: { [string]: any } = {
	-- big riveted cast-iron slab
	iron = {
		w = 200,
		h = 150,
		look = "metal",
		shape = "chamfer",
		color = Color3.fromRGB(74, 64, 84),
		color2 = Color3.fromRGB(46, 38, 54),
		edge = Color3.fromRGB(24, 19, 30),
		border = 4,
		radius = 18,
		bevel = 0.55,
		grain = 0.75,
		wear = 0.45,
		rivets = true,
		shadow = 12,
		seed = 3,
	},
	-- small tags and counters
	tag = {
		w = 120,
		h = 60,
		look = "metal",
		shape = "chamfer",
		color = Color3.fromRGB(70, 60, 80),
		color2 = Color3.fromRGB(44, 36, 52),
		edge = Color3.fromRGB(24, 19, 30),
		border = 3,
		radius = 12,
		bevel = 0.55,
		grain = 0.6,
		wear = 0.35,
		shadow = 7,
		seed = 5,
	},
	-- pressed-in tray
	tray = {
		w = 110,
		h = 90,
		look = "metal",
		shape = "round",
		color = Color3.fromRGB(28, 23, 34),
		color2 = Color3.fromRGB(38, 31, 45),
		edge = Color3.fromRGB(17, 13, 22),
		border = 3,
		radius = 10,
		bevel = -0.5,
		grain = 0.35,
		wear = 0.2,
		shadow = 0,
		seed = 7,
	},
	-- a bar straight from the coals, and the same bar white-hot
	hot = {
		w = 170,
		h = 70,
		look = "metal",
		shape = "chamfer",
		color = Color3.fromRGB(255, 138, 40),
		color2 = Color3.fromRGB(206, 62, 22),
		edge = Color3.fromRGB(70, 22, 20),
		border = 4,
		radius = 13,
		bevel = 0.7,
		gloss = 0.25,
		grain = 0.45,
		wear = 0.2,
		shadow = 9,
		seed = 9,
	},
	white = {
		w = 170,
		h = 70,
		look = "metal",
		shape = "chamfer",
		color = Color3.fromRGB(255, 236, 160),
		color2 = Color3.fromRGB(255, 150, 44),
		edge = Color3.fromRGB(120, 40, 20),
		border = 4,
		radius = 13,
		bevel = 0.7,
		gloss = 0.3,
		grain = 0.35,
		wear = 0.1,
		shadow = 9,
		seed = 9,
	},
	bar = { -- cold iron bar button
		w = 150,
		h = 64,
		look = "metal",
		shape = "chamfer",
		color = Color3.fromRGB(98, 87, 110),
		color2 = Color3.fromRGB(62, 53, 72),
		edge = Color3.fromRGB(24, 19, 30),
		border = 4,
		radius = 12,
		bevel = 0.65,
		grain = 0.6,
		wear = 0.35,
		shadow = 8,
		seed = 11,
	},
	teal = {
		w = 170,
		h = 90,
		look = "enamel",
		shape = "round",
		color = Color3.fromRGB(56, 152, 138),
		color2 = Color3.fromRGB(30, 98, 94),
		edge = Color3.fromRGB(222, 164, 74),
		border = 4,
		radius = 14,
		bevel = 0.45,
		gloss = 0.35,
		grain = 0.4,
		wear = 0.4,
		shadow = 9,
		seed = 13,
	},
	coral = {
		w = 170,
		h = 90,
		look = "enamel",
		shape = "round",
		color = Color3.fromRGB(222, 86, 62),
		color2 = Color3.fromRGB(158, 44, 40),
		edge = Color3.fromRGB(222, 164, 74),
		border = 4,
		radius = 14,
		bevel = 0.45,
		gloss = 0.35,
		grain = 0.4,
		wear = 0.4,
		shadow = 9,
		seed = 15,
	},
	bone = {
		w = 170,
		h = 90,
		look = "enamel",
		shape = "round",
		color = Color3.fromRGB(255, 238, 208),
		color2 = Color3.fromRGB(226, 196, 156),
		edge = Color3.fromRGB(120, 66, 40),
		border = 3,
		radius = 10,
		bevel = 0.4,
		gloss = 0.2,
		grain = 0.4,
		wear = 0.4,
		shadow = 7,
		seed = 17,
	},
	key = {
		w = 48,
		h = 48,
		look = "enamel",
		shape = "round",
		color = Color3.fromRGB(255, 240, 214),
		color2 = Color3.fromRGB(214, 186, 156),
		edge = Color3.fromRGB(58, 40, 44),
		border = 3,
		radius = 9,
		bevel = 0.6,
		gloss = 0.1,
		grain = 0.2,
		wear = 0.1,
		shadow = 3,
		seed = 19,
	},
	wood = {
		w = 320,
		h = 190,
		look = "wood",
		shape = "round",
		color = Color3.fromRGB(126, 80, 56),
		color2 = Color3.fromRGB(88, 53, 42),
		edge = Color3.fromRGB(44, 26, 26),
		border = 5,
		radius = 12,
		bevel = 0.5,
		grain = 0.8,
		wear = 0.5,
		planks = 3,
		rivets = true,
		shadow = 12,
		seed = 21,
	},
	print = { -- blueprint cloth
		w = 220,
		h = 160,
		look = "cloth",
		shape = "round",
		color = Color3.fromRGB(34, 104, 112),
		color2 = Color3.fromRGB(24, 76, 88),
		edge = Color3.fromRGB(14, 48, 58),
		border = 3,
		radius = 8,
		bevel = 0.2,
		grain = 0.5,
		wear = 0.3,
		stitch = Color3.fromRGB(160, 220, 210),
		shadow = 8,
		seed = 23,
	},
	leather = {
		w = 180,
		h = 100,
		look = "leather",
		shape = "round",
		color = Color3.fromRGB(142, 80, 48),
		color2 = Color3.fromRGB(96, 52, 38),
		edge = Color3.fromRGB(48, 25, 24),
		border = 3,
		radius = 14,
		bevel = 0.4,
		grain = 0.7,
		wear = 0.4,
		stitch = Color3.fromRGB(240, 196, 130),
		shadow = 8,
		seed = 25,
	},
}

local ready: { [string]: any } = {}
local waiting: { [string]: { (any) -> () } } = {}

local function withPlate(name: string, fn: (any) -> ())
	if ready[name] then
		fn(ready[name])
		return
	end
	local q = waiting[name]
	if q then
		table.insert(q, fn)
		return
	end
	waiting[name] = { fn }
	task.spawn(function()
		local plate = Paint.plate(skins[name])
		ready[name] = plate
		for _, f in waiting[name] or {} do
			f(plate)
		end
		waiting[name] = nil :: any
	end)
end

function UI.paintAll()
	for name in skins do
		withPlate(name, function() end)
	end
end

-- Puts a painted plate on an image. Size given is the visible plate; the shadow spills outside it.
function UI.skin(image: ImageLabel | ImageButton, name: string)
	image.BackgroundTransparency = 1
	image:SetAttribute("Skin", name)
	withPlate(name, function(plate)
		if image:GetAttribute("Skin") == name then
			Paint.apply(image, plate)
		end
	end)
end

-- A plate whose drop shadow hangs outside its own bounds, so layout stays exact.
function UI.plate(parent: Instance, name: string, size: UDim2, pos: UDim2?, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = size
	f.Position = pos or UDim2.new()
	f.AnchorPoint = anchor or Vector2.zero
	f.Parent = parent
	UI.back(f, name)
	return f
end

function UI.back(f: GuiObject, name: string): ImageLabel
	local spill = (skins[name].shadow or 8) + 1
	local img = Instance.new("ImageLabel")
	img.Name = "Plate"
	img.Size = UDim2.new(1, spill * 2, 1, spill * 2)
	img.Position = UDim2.fromOffset(-spill, -spill)
	img.ZIndex = 0
	img.Parent = f
	UI.skin(img, name)
	return img
end

---------------------------------------------------------------------------------------------------- text and icons

export type LabelOptions = {
	face: ("display" | "text")?,
	x: ("left" | "center" | "right")?,
	y: ("top" | "center" | "bottom")?,
	size: UDim2?,
	pos: UDim2?,
	anchor: Vector2?,
	stamp: boolean?, -- pressed-into-metal look
	outline: number?,
	wrap: boolean?,
	z: number?,
}

function UI.label(parent: Instance, text: string, px: number, color: Color3?, o: LabelOptions?): TextLabel
	local opt: LabelOptions = o or {}
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextSize = px
	t.FontFace = if opt.face == "text" then UI.Body elseif opt.face == "display" or px >= 22 then UI.Display else UI.Body
	t.TextColor3 = color or P.Bone
	t.TextWrapped = opt.wrap == true
	t.Size = opt.size or UDim2.new(1, 0, 0, px + 6)
	t.Position = opt.pos or UDim2.new()
	t.AnchorPoint = opt.anchor or Vector2.zero
	t.TextXAlignment = if opt.x == "left"
		then Enum.TextXAlignment.Left
		elseif opt.x == "right" then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Center
	t.TextYAlignment = if opt.y == "top"
		then Enum.TextYAlignment.Top
		elseif opt.y == "bottom" then Enum.TextYAlignment.Bottom
		else Enum.TextYAlignment.Center
	t.ZIndex = opt.z or 1
	if opt.outline then
		local s = Instance.new("UIStroke")
		s.Thickness = opt.outline
		s.Color = DARK
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = t
	end
	if opt.stamp then
		local shadow = Instance.new("UIStroke")
		shadow.Thickness = 1.2
		shadow.Color = Color3.fromRGB(20, 14, 24)
		shadow.Transparency = 0.25
		shadow.Parent = t
	end
	t.Parent = parent
	return t
end

function UI.icon(parent: Instance, name: string, px: number, color: Color3?, pos: UDim2?, anchor: Vector2?): GuiObject
	local i = Icons.make(parent, name, px, color or P.Bone) :: any
	i.Position = pos or UDim2.fromScale(0.5, 0.5)
	i.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	return i
end

-- Currency: a painted brass hex nut.
local nutContent: any = nil
local nutWaiting: { ImageLabel } = {}
local nutStarted = false
local function paintNut()
	local n = 96
	return Paint.image(n, n, function(x, y)
		local px, py = (x - n / 2) / (n / 2), (y - n / 2) / (n / 2)
		local r = math.sqrt(px * px + py * py)
		local ang = math.atan2(py, px)
		local k = math.cos((ang + math.pi / 6) % (math.pi / 3) - math.pi / 6)
		local hex = r * k -- 0 centre .. edge at 0.8
		local a = math.clamp((0.84 - hex) * n / 3, 0, 1) * math.clamp((r - 0.34) * n / 3, 0, 1)
		if a <= 0 then
			return 0, 0, 0, 0
		end
		local rim = Paint.smooth(0.84, 0.74, hex) * Paint.smooth(0.34, 0.42, r)
		local light = 0.78 + 0.34 * (-px * 0.55 - py * 0.85) + 0.05 * Paint.fbm(x / 9, y / 9, 3)
		local bevel = if hex > 0.62 then 0.12 * (-py - px * 0.4) else 0
		if r < 0.5 then
			light -= 0.3 * Paint.smooth(0.5, 0.36, r) * (if py < 0 then 1 else -0.4)
		end
		light = math.clamp(light + bevel, 0.3, 1.2)
		local R, G, B = 1 * light, 0.77 * light, 0.33 * light
		return R * rim + 0.24 * (1 - rim), G * rim + 0.1 * (1 - rim), B * rim + 0.08 * (1 - rim), a
	end)
end
function UI.nut(parent: Instance, px: number, pos: UDim2?, anchor: Vector2?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = "Nut"
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromOffset(px, px)
	i.Position = pos or UDim2.fromScale(0.5, 0.5)
	i.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	i.Parent = parent
	if nutContent then
		(i :: any).ImageContent = nutContent
	else
		table.insert(nutWaiting, i)
		if not nutStarted then
			nutStarted = true
			task.spawn(function()
				nutContent = paintNut()
				for _, w in nutWaiting do
					if nutContent then
						(w :: any).ImageContent = nutContent
					end
				end
				table.clear(nutWaiting)
			end)
		end
	end
	return i
end

function UI.desktop(): boolean
	return UserInputService.KeyboardEnabled and UserInputService.MouseEnabled and not Screen.compact()
end

-- An enamel key-cap. "LMB"/"RMB" draw a mouse.
function UI.keycap(parent: Instance, key: string, px: number, pos: UDim2?, anchor: Vector2?): GuiObject
	local w = if #key > 1 and key ~= "LMB" and key ~= "RMB" then px + 9 * (#key - 1) else px
	local f = UI.plate(parent, "key", UDim2.fromOffset(w, px), pos, anchor or Vector2.new(0.5, 0.5))
	f.Name = "Key"
	if key == "LMB" or key == "RMB" then
		UI.icon(f, if key == "LMB" then "mouse-button-left" else "mouse-button-right", px * 0.72, DARK)
	else
		UI.label(f, key, math.floor(px * 0.56), DARK, { face = "display", size = UDim2.new(1, 0, 1, -2) })
	end
	return f
end

---------------------------------------------------------------------------------------------------- sparks

local fxLayer: ScreenGui? = nil
local function fx(): ScreenGui
	if not fxLayer then
		fxLayer = Screen.layer("Sparks", 90, true)
	end
	return fxLayer :: ScreenGui
end

type Spark = { f: Frame, x: number, y: number, vx: number, vy: number, t: number, life: number, len: number }
local sparks: { Spark } = {}
local pool: { Frame } = {}
local rng = Random.new()

function UI.center(obj: GuiObject): Vector2
	local layer = obj:FindFirstAncestorWhichIsA("ScreenGui")
	local base = fx().AbsolutePosition
	local _ = layer
	return obj.AbsolutePosition + obj.AbsoluteSize / 2 - base
end

function UI.sparks(at: Vector2, count: number, power: number?, color: Color3?)
	local k = power or 1
	for _ = 1, count do
		if #sparks > 160 then
			return
		end
		local f = table.remove(pool)
		if not f then
			local n = Instance.new("Frame")
			n.BorderSizePixel = 0
			n.AnchorPoint = Vector2.new(0.5, 0.5)
			n.Parent = fx()
			f = n
		end
		local a = rng:NextNumber(-math.pi, 0) + rng:NextNumber(-0.4, 0.4)
		local v = rng:NextNumber(180, 760) * k
		local fr = f :: Frame
		fr.BackgroundColor3 = color
			or (if rng:NextNumber() < 0.4 then P.White elseif rng:NextNumber() < 0.6 then P.Molten else P.Ember)
		fr.Visible = true
		table.insert(sparks, {
			f = fr,
			x = at.X,
			y = at.Y,
			vx = math.cos(a) * v,
			vy = math.sin(a) * v,
			t = 0,
			life = rng:NextNumber(0.25, 0.75),
			len = rng:NextNumber(0.018, 0.034),
		})
	end
end

RunService.RenderStepped:Connect(function(dt)
	if #sparks == 0 then
		return
	end
	for i = #sparks, 1, -1 do
		local s = sparks[i]
		s.t += dt
		if s.t >= s.life then
			s.f.Visible = false
			table.insert(pool, s.f)
			table.remove(sparks, i)
		else
			s.vy += 1500 * dt
			s.vx *= 1 - 1.5 * dt
			s.x += s.vx * dt
			s.y += s.vy * dt
			local speed = math.sqrt(s.vx * s.vx + s.vy * s.vy)
			local k = 1 - s.t / s.life
			s.f.Position = UDim2.fromOffset(s.x, s.y)
			s.f.Size = UDim2.fromOffset(math.max(3, speed * s.len), 1.5 + 2.5 * k)
			s.f.Rotation = math.deg(math.atan2(s.vy, s.vx))
			s.f.BackgroundTransparency = 1 - math.min(1, k * 2)
		end
	end
end)

-- Rewards arc from where they happened into the counter that holds them.
function UI.fly(from: Vector2, target: GuiObject, count: number, onArrive: (() -> ())?)
	for i = 1, math.min(count, 10) do
		task.delay((i - 1) * 0.045, function()
			local n = UI.nut(fx(), 34, UDim2.fromOffset(from.X, from.Y))
			local side = Vector2.new(rng:NextNumber(-120, 120), rng:NextNumber(-150, -30))
			local t0 = os.clock()
			local conn: RBXScriptConnection
			conn = RunService.RenderStepped:Connect(function()
				local t = math.min(1, (os.clock() - t0) / 0.55)
				local e = t * t * (3 - 2 * t)
				local to = UI.center(target)
				local mid = from + side
				local a = from:Lerp(mid, e)
				local b = mid:Lerp(to, e)
				local p = a:Lerp(b, e)
				n.Position = UDim2.fromOffset(p.X, p.Y)
				n.Rotation = t * 300
				if t >= 1 then
					conn:Disconnect()
					n:Destroy()
					if onArrive then
						onArrive()
					end
				end
			end)
		end)
	end
end

---------------------------------------------------------------------------------------------------- buttons

export type ButtonOptions = {
	icon: string?,
	key: string?,
	px: number?,
	pos: UDim2?,
	anchor: Vector2?,
	skin: string?, -- cold look for secondary buttons: bar | teal | coral | bone | tag
	quiet: boolean?,
	note: number?, -- semitone of the clang when struck
}
export type Button = {
	root: ImageButton,
	label: TextLabel,
	setText: (string) -> (),
	setEnabled: (boolean) -> (),
	enabled: boolean,
}

local function bareButton(parent: Instance, size: UDim2, o: ButtonOptions): ImageButton
	local b = Instance.new("ImageButton")
	b.BackgroundTransparency = 1
	b.ImageTransparency = 1
	b.AutoButtonColor = false
	b.Size = size
	b.Position = o.pos or UDim2.new()
	b.AnchorPoint = o.anchor or Vector2.zero
	b.Parent = parent
	return b
end

local function face(b: ImageButton, text: string, o: ButtonOptions, color: Color3): TextLabel
	local px = o.px or 24
	local row = Instance.new("Frame")
	row.Name = "Face"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 1, -2)
	row.ZIndex = 4
	row.Parent = b
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, 9)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = row
	if o.icon then
		local i = UI.icon(row, o.icon, px * 1.15, color)
		i.LayoutOrder = 1
	end
	local t = UI.label(row, text, px, color, { face = "display", size = UDim2.fromOffset(0, px + 6) })
	t.AutomaticSize = Enum.AutomaticSize.X
	t.LayoutOrder = 2
	t.Visible = text ~= ""
	if o.key and UI.desktop() then
		local k = UI.keycap(row, o.key, math.max(24, px))
		k.LayoutOrder = 3
	end
	return t
end

-- The primary button: a bar out of the coals. Hover drives it white-hot, a click is a hammer blow.
function UI.hot(parent: Instance, text: string, size: UDim2, onClick: () -> (), options: ButtonOptions?): Button
	local o: ButtonOptions = options or {}
	local b = bareButton(parent, size, o)
	b.Name = text
	local cold = UI.back(b, "bar")
	local hot = UI.back(b, "hot")
	hot.ZIndex = 1
	local white = UI.back(b, "white")
	white.ZIndex = 2
	white.ImageTransparency = 1
	local t = face(b, text, o, Color3.fromRGB(66, 20, 16))
	local self: any = { root = b, label = t, enabled = true }
	Motion.button(b, {
		down = 0.93,
		hover = 1.04,
		onHover = function()
			if self.enabled then
				Motion.tween(white, 0.16, { ImageTransparency = 0 })
				Sfx.play("hover")
			end
		end,
	})
	b.MouseLeave:Connect(function()
		Motion.tween(white, 0.45, { ImageTransparency = 1 })
	end)
	b.Activated:Connect(function()
		if not self.enabled then
			Sfx.play("error")
			return
		end
		if not o.quiet then
			Sfx.play("clangUi", { pitch = 2 ^ ((o.note or 0) / 12) })
		end
		UI.sparks(UI.center(b), 16, 0.9)
		white.ImageTransparency = 0
		Motion.tween(white, 0.5, { ImageTransparency = 1 })
		onClick()
	end)
	function self.setText(s: string)
		t.Text = s
		t.Visible = s ~= ""
	end
	function self.setEnabled(on: boolean)
		if self.enabled == on then
			return
		end
		self.enabled = on
		Motion.tween(hot, 0.35, { ImageTransparency = if on then 0 else 1 })
		t.TextColor3 = if on then Color3.fromRGB(66, 20, 16) else P.BoneDim
	end
	local _ = cold
	return self
end

-- Secondary: cold iron or enamel. The edge warms under the cursor.
function UI.cold(parent: Instance, text: string, size: UDim2, onClick: () -> (), options: ButtonOptions?): Button
	local o: ButtonOptions = options or {}
	local b = bareButton(parent, size, o)
	b.Name = text
	local skin = o.skin or "bar"
	UI.back(b, skin)
	local warm = UI.back(b, if skin == "bar" or skin == "tag" then "hot" else skin)
	warm.ZIndex = 1
	warm.ImageTransparency = 1
	if skin ~= "bar" and skin ~= "tag" then
		warm.ImageColor3 = Color3.fromRGB(255, 226, 170)
	end
	local base = if skin == "bone" then DARK else P.Bone
	local t = face(b, text, o, base)
	local self: any = { root = b, label = t, enabled = true }
	Motion.button(b, {
		down = 0.93,
		hover = 1.04,
		onHover = function()
			Motion.tween(warm, 0.14, { ImageTransparency = 0.45 })
			Sfx.play("hover")
		end,
	})
	b.MouseLeave:Connect(function()
		Motion.tween(warm, 0.4, { ImageTransparency = 1 })
	end)
	b.Activated:Connect(function()
		if not self.enabled then
			Sfx.play("error")
			return
		end
		if not o.quiet then
			Sfx.play("tapUi", { pitch = 2 ^ ((o.note or 0) / 12) })
		end
		UI.sparks(UI.center(b), 5, 0.6)
		onClick()
	end)
	function self.setText(s: string)
		t.Text = s
		t.Visible = s ~= ""
	end
	function self.setEnabled(on: boolean)
		self.enabled = on
		t.TextTransparency = if on then 0 else 0.5
	end
	return self
end

-- A clickable plate for cards and slots.
function UI.card(parent: Instance, skin: string, size: UDim2, onClick: () -> (), options: ButtonOptions?): ImageButton
	local o: ButtonOptions = options or {}
	local b = bareButton(parent, size, o)
	UI.back(b, skin)
	Motion.button(b, {
		down = 0.96,
		hover = 1.03,
		onHover = function()
			Sfx.play("hover")
		end,
	})
	b.Activated:Connect(function()
		onClick()
	end)
	return b
end

---------------------------------------------------------------------------------------------------- bars

export type Bar = { root: Frame, set: (number, boolean?) -> () }
-- Heat bar: white-hot when full, cooling to a dull ember as it empties, with a chasing after-glow.
function UI.heatBar(
	parent: Instance,
	size: UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	tone: ("heat" | "teal" | "boss")?
): Bar
	local root = UI.plate(parent, "tray", size, pos, anchor)
	local inner = Instance.new("Frame")
	inner.BackgroundTransparency = 1
	inner.Size = UDim2.new(1, -8, 1, -8)
	inner.Position = UDim2.fromOffset(4, 4)
	inner.ClipsDescendants = true
	inner.ZIndex = 2
	inner.Parent = root
	local chase = UI.frame(inner, UDim2.fromScale(1, 1), nil, Color3.fromRGB(150, 40, 30))
	UI.corner(chase, 5)
	local fill = UI.frame(inner, UDim2.fromScale(1, 1), nil, Color3.new(1, 1, 1))
	fill.ZIndex = 2
	UI.corner(fill, 5)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Parent = fill
	local tip = UI.frame(fill, UDim2.new(0, 6, 1, 0), UDim2.fromScale(1, 0), P.White)
	tip.AnchorPoint = Vector2.new(1, 0)
	tip.ZIndex = 3
	UI.corner(tip, 3)
	local last = 1
	local function colors(f: number)
		local top, bottom
		if tone == "teal" then
			top, bottom = Color3.fromRGB(140, 224, 204), P.Teal
		elseif tone == "boss" then
			top, bottom = Color3.fromRGB(255, 170, 90), Color3.fromRGB(214, 50, 40)
		else
			local hot = Color3.fromRGB(255, 226, 140)
			local mid = Color3.fromRGB(255, 122, 40)
			local low = Color3.fromRGB(176, 40, 36)
			top = if f > 0.5 then mid:Lerp(hot, (f - 0.5) * 2) else low:Lerp(mid, f * 2)
			bottom = top:Lerp(Color3.fromRGB(150, 26, 24), 0.45)
		end
		g.Color = ColorSequence.new(top, bottom)
	end
	colors(1)
	local function set(f: number, instant: boolean?)
		f = math.clamp(f, 0, 1)
		colors(f)
		tip.Visible = f > 0.02
		if instant then
			fill.Size = UDim2.fromScale(f, 1)
			chase.Size = UDim2.fromScale(f, 1)
		elseif math.abs(f - last) > 0.0005 then
			Motion.tween(fill, 0.12, { Size = UDim2.fromScale(f, 1) })
			if f < last then
				task.delay(0.22, function()
					if last <= f + 0.0005 then
						Motion.tween(chase, 0.4, { Size = UDim2.fromScale(f, 1) })
					end
				end)
			else
				Motion.tween(chase, 0.12, { Size = UDim2.fromScale(f, 1) })
			end
		end
		last = f
	end
	return { root = root, set = set }
end

---------------------------------------------------------------------------------------------------- plain helpers

local gui: PlayerGui? = nil
function UI.playerGui(): PlayerGui
	if gui then
		return gui
	end
	local lp = Players.LocalPlayer
	local pg = lp:WaitForChild("PlayerGui", 10)
	assert(pg and pg:IsA("PlayerGui"), "PlayerGui missing")
	gui = pg
	return pg
end

function UI.screen(name: string, order: number, fullBleed: boolean?): ScreenGui
	return Screen.layer(name, order, fullBleed)
end

function UI.corner(inst: Instance, r: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = inst
	return c
end

function UI.stroke(inst: Instance, color: Color3?, thick: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or P.IronPale
	s.Thickness = thick or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

function UI.pad(inst: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.Parent = inst
end

function UI.list(inst: Instance, horizontal: boolean?, gap: number?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	l.Padding = UDim.new(0, gap or 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = inst
	return l
end

function UI.frame(parent: Instance, size: UDim2, pos: UDim2?, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos or UDim2.new()
	f.BackgroundColor3 = color or P.IronDark
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function UI.group(parent: Instance, size: UDim2, pos: UDim2?, anchor: Vector2?): Frame
	local f = UI.frame(parent, size, pos)
	f.BackgroundTransparency = 1
	f.AnchorPoint = anchor or Vector2.zero
	return f
end

function UI.clear(inst: Instance)
	for _, c in inst:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") and c.Name ~= "Plate" then
			c:Destroy()
		end
	end
end

function UI.viewport(): Vector2
	return Screen.viewport()
end

function UI.small(): boolean
	return Screen.compact()
end

function UI.fmtTime(secs: number): string
	secs = math.max(0, math.floor(secs))
	local h = secs // 3600
	local m = (secs % 3600) // 60
	local s = secs % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%d:%02d", m, s)
end

function UI.fmt(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end

function UI.rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

return UI
