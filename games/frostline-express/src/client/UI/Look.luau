--!strict
-- Look: the railway's print shop and workshop. Fonts, sizes, painted plates and the small parts every
-- screen is assembled from. Plates are painted once, behind the title, and shared.
local Kit = script.Parent.Parent.Kit
local UIS = game:GetService("UserInputService")
local Paint = require(Kit.Paint)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Icons = require(Kit.Icons)
local Sfx = require(Kit.Sfx)
local P = require(script.Parent.Parent.Art.Palette)

local Look = {}

local function font(name: string, weight: Enum.FontWeight, style: Enum.FontStyle?): Font
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight, style or Enum.FontStyle.Normal)
end
Look.Display = font("Merriweather", Enum.FontWeight.Heavy)
Look.Italic = font("Merriweather", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
Look.Text = font("RobotoCondensed", Enum.FontWeight.Medium)
Look.Bold = font("RobotoCondensed", Enum.FontWeight.Bold)
Look.Flap = font("Inconsolata", Enum.FontWeight.Bold)
-- The type scale, in design pixels: title, heading, sub-heading, body, small caps.
Look.Size = { Huge = 58, Title = 36, Head = 27, Body = 21, Small = 20 }

export type Props = { [string]: any }
local function set(inst: any, props: Props?)
	if props then
		for k, v in props do
			inst[k] = v
		end
	end
end

function Look.frame(parent: Instance?, props: Props?): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	set(f, props)
	f.Parent = parent
	return f
end

function Look.text(parent: Instance?, text: string, size: number, color: Color3, props: Props?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Look.Text
	l.Text = text
	-- sheets shrink to fit a phone, so their small print starts bigger there
	local big = if size <= 22 and Screen.compact() then math.floor(size * 1.2) else size
	l.TextSize = big
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextTruncate = Enum.TextTruncate.AtEnd
	set(l, props)
	if l.TextWrapped then
		l.TextTruncate = Enum.TextTruncate.None
	end
	l.Parent = parent
	if big > size then
		-- but never so big that words are lost
		local function fit()
			if not l.TextFits and l.TextSize == big and l.AbsoluteSize.X > 0 then
				l.TextSize = size
			end
		end
		l:GetPropertyChangedSignal("TextFits"):Connect(fit)
		l:GetPropertyChangedSignal("Text"):Connect(function()
			task.delay(0.05, fit)
		end)
		task.delay(0.05, fit)
	end
	return l
end

function Look.round(inst: GuiObject, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = if r then UDim.new(0, r) else UDim.new(0.5, 0)
	c.Parent = inst
	return c
end
function Look.line(inst: GuiObject, color: Color3, thick: number, alpha: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick
	s.Transparency = alpha or 0
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end
function Look.ink(label: TextLabel, color: Color3, thick: number, alpha: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick
	s.Transparency = alpha or 0
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = label
	return s
end
function Look.fade(inst: GuiObject, a: Color3, b: Color3, rot: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = rot or 90
	g.Parent = inst
	return g
end
function Look.list(parent: Instance, gap: number, across: boolean?, center: boolean?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = if across then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	if center then
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
		l.VerticalAlignment = Enum.VerticalAlignment.Center
	end
	l.Parent = parent
	return l
end

-- A design-space canvas: at 1600x900 it is about 1524x857 units; on phones units are pixels.
function Look.canvas(name: string, order: number): (Frame, ScreenGui)
	local gui = Screen.layer(name, order, true)
	local root = Look.frame(gui, { Name = "Canvas", Size = UDim2.fromScale(1, 1) })
	local scale = Instance.new("UIScale")
	scale.Parent = root
	Screen.onLayout(function()
		local k = Screen.scale()
		scale.Scale = k
		root.Size = UDim2.fromScale(1 / k, 1 / k)
	end)
	return root, gui
end
-- Keeps a designed panel inside the canvas, never larger than drawn.
function Look.fit(panel: GuiObject, w: number, h: number, most: number?)
	local holder = Instance.new("UIScale")
	holder.Name = "Fit"
	holder.Parent = panel
	Screen.onLayout(function()
		local v = Screen.viewport() / Screen.scale()
		holder.Scale = math.min((v.X - 12) / w, (v.Y - 10) / h, most or 1.12)
	end)
end

---------------------------------------------------------------- painted plates
local plates: { [string]: Paint.Plate } = {}
local recipes: { [string]: Paint.Options } = {
	-- structure
	wood = {
		w = 420,
		h = 180,
		look = "wood",
		shape = "round",
		color = P.Mahogany,
		color2 = P.MahoganyDark,
		edge = P.Brass,
		border = 5,
		radius = 16,
		planks = 1,
		grain = 0.8,
		wear = 0.2,
		bevel = 0.5,
		rivets = true,
		shadow = 12,
	},
	board = {
		w = 420,
		h = 132,
		look = "enamel",
		shape = "round",
		color = P.Lacquer,
		color2 = P.LacquerDark,
		edge = P.Brass,
		border = 5,
		radius = 18,
		gloss = 0.35,
		grain = 0.3,
		wear = 0.2,
		bevel = 0.6,
		rivets = true,
		shadow = 12,
	},
	sign = {
		w = 260,
		h = 72,
		look = "enamel",
		shape = "round",
		color = P.Lacquer,
		color2 = P.LacquerDark,
		edge = P.Cream,
		border = 3,
		radius = 12,
		gloss = 0.4,
		wear = 0.25,
		shadow = 7,
	},
	signRed = {
		w = 260,
		h = 72,
		look = "enamel",
		shape = "round",
		color = P.Velvet,
		color2 = P.VelvetDark,
		edge = P.Cream,
		border = 3,
		radius = 12,
		gloss = 0.4,
		wear = 0.25,
		shadow = 7,
	},
	signCream = {
		w = 260,
		h = 72,
		look = "enamel",
		shape = "round",
		color = P.Cream,
		color2 = P.CreamDark,
		edge = P.Lacquer,
		border = 3,
		radius = 12,
		gloss = 0.35,
		wear = 0.3,
		shadow = 7,
	},
	signGrey = {
		w = 260,
		h = 72,
		look = "enamel",
		shape = "round",
		color = Color3.fromRGB(116, 106, 100),
		color2 = Color3.fromRGB(84, 76, 74),
		edge = Color3.fromRGB(168, 156, 142),
		border = 3,
		radius = 12,
		gloss = 0.15,
		wear = 0.7,
		shadow = 5,
	},
	brass = {
		w = 260,
		h = 72,
		look = "metal",
		shape = "round",
		color = P.BrassLight,
		color2 = P.Brass,
		edge = P.BrassDark,
		border = 3,
		radius = 12,
		gloss = 0.4,
		bevel = 0.8,
		wear = 0.2,
		shadow = 7,
	},
	-- paper
	ticket = {
		w = 330,
		h = 140,
		look = "paper",
		shape = "notch",
		color = P.Cream,
		color2 = P.Paper,
		edge = Color3.fromRGB(150, 112, 72),
		border = 2,
		radius = 13,
		grain = 0.7,
		wear = 0.4,
		shadow = 10,
	},
	ticketRed = {
		w = 330,
		h = 140,
		look = "paper",
		shape = "notch",
		color = Color3.fromRGB(150, 44, 46),
		color2 = Color3.fromRGB(104, 26, 36),
		edge = P.Brass,
		border = 2,
		radius = 13,
		grain = 0.7,
		wear = 0.5,
		shadow = 10,
	},
	slip = {
		w = 300,
		h = 72,
		look = "paper",
		shape = "torn",
		color = Color3.fromRGB(240, 226, 188),
		color2 = Color3.fromRGB(228, 208, 164),
		radius = 6,
		grain = 0.6,
		wear = 0.4,
		rough = 0.6,
		shadow = 9,
	},
	strip = {
		w = 420,
		h = 48,
		look = "paper",
		shape = "round",
		color = P.Paper,
		color2 = Color3.fromRGB(220, 198, 152),
		edge = Color3.fromRGB(140, 104, 64),
		border = 1,
		radius = 5,
		grain = 0.7,
		wear = 0.5,
		shadow = 6,
	},
	card = {
		w = 220,
		h = 260,
		look = "paper",
		shape = "round",
		color = P.Cream,
		color2 = P.Paper,
		radius = 5,
		grain = 0.6,
		wear = 0.35,
		shadow = 8,
		seed = 4,
	},
	page = {
		w = 420,
		h = 500,
		look = "paper",
		shape = "round",
		color = Color3.fromRGB(244, 230, 198),
		color2 = Color3.fromRGB(232, 212, 172),
		radius = 8,
		grain = 0.7,
		wear = 0.4,
		shadow = 6,
		seed = 7,
	},
	news = {
		w = 460,
		h = 520,
		look = "paper",
		shape = "torn",
		color = Color3.fromRGB(236, 230, 212),
		color2 = Color3.fromRGB(222, 212, 186),
		radius = 6,
		grain = 0.8,
		wear = 0.5,
		rough = 0.5,
		shadow = 14,
		seed = 9,
	},
	tag = {
		w = 300,
		h = 64,
		look = "paper",
		shape = "chamfer",
		color = Color3.fromRGB(222, 184, 124),
		color2 = Color3.fromRGB(202, 158, 98),
		edge = Color3.fromRGB(122, 82, 46),
		border = 2,
		radius = 20,
		grain = 0.8,
		wear = 0.5,
		shadow = 8,
	},
	leather = {
		w = 460,
		h = 420,
		look = "leather",
		shape = "round",
		color = Color3.fromRGB(104, 48, 38),
		color2 = Color3.fromRGB(70, 30, 28),
		edge = Color3.fromRGB(54, 24, 22),
		border = 3,
		radius = 22,
		grain = 0.8,
		stitch = Color3.fromRGB(214, 168, 96),
		shadow = 16,
	},
	-- small hardware
	key = {
		w = 40,
		h = 40,
		look = "enamel",
		shape = "round",
		color = Color3.fromRGB(250, 242, 222),
		color2 = Color3.fromRGB(214, 196, 158),
		edge = Color3.fromRGB(62, 40, 30),
		border = 2,
		radius = 9,
		gloss = 0.3,
		bevel = 0.8,
		wear = 0,
		shadow = 3,
	},
	slot = {
		w = 120,
		h = 60,
		look = "plain",
		shape = "round",
		color = Color3.fromRGB(26, 20, 22),
		color2 = Color3.fromRGB(38, 30, 30),
		edge = P.BrassDark,
		border = 2,
		radius = 9,
		bevel = -0.5,
		shadow = 0,
	},
}
local images: { [string]: Content } = {}

local smooth = Paint.smooth
local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function over(r: number, g: number, b: number, c: Color3, k: number): (number, number, number)
	return mix(r, c.R, k), mix(g, c.G, k), mix(b, c.B, k)
end

-- A brass bezel around whatever `face` paints. d is distance from the centre, 0 to 1.
local function bezel(
	size: number,
	inner: number,
	face: (nx: number, ny: number, d: number) -> (number, number, number)
): Content?
	local half = size / 2
	return Paint.image(size, size, function(x, y)
		local nx, ny = (x - half + 0.5) / (half - 6), (y - half + 0.5) / (half - 6)
		local d = math.sqrt(nx * nx + ny * ny)
		local px = 1 / (half - 6)
		if d > 1 then
			local sy = ny - 0.05
			local s = math.sqrt(nx * nx + sy * sy)
			return 0.04, 0.02, 0.03, 0.55 * (1 - smooth(0.98, 1.1, s))
		end
		if d > inner then
			local t = (d - inner) / (1 - inner)
			local ridge = math.sin(t * math.pi)
			local lit = 0.5 - 0.5 * (nx * 0.5 + ny) / math.max(d, 0.01) * (if t > 0.5 then 1 else -1)
			local r, g, b = over(P.BrassDark.R, P.BrassDark.G, P.BrassDark.B, P.Brass, 0.3 + 0.7 * ridge)
			r, g, b = over(r, g, b, P.BrassLight, math.clamp(lit * ridge, 0, 1) * 0.9)
			return r, g, b, 1 - smooth(1 - px * 1.5, 1, d)
		end
		local r, g, b = face(nx, ny, d / inner)
		local shade = 0.55 * smooth(0.8, 1, d / inner) * (0.6 - 0.4 * ny)
		return r * (1 - shade), g * (1 - shade), b * (1 - shade), 1
	end)
end

local painters: { [string]: () -> Content? } = {
	-- warmth gauge: cream enamel, cobalt on the cold side, amber on the warm side
	gauge = function()
		return bezel(200, 0.86, function(nx, ny, d)
			local r, g, b = over(P.Cream.R, P.Cream.G, P.Cream.B, P.CreamDark, d * d * 0.5)
			local a = math.deg(math.atan2(nx, -ny)) -- 0 at the top, clockwise
			if math.abs(a) < 126 then
				local band = smooth(0.7, 0.72, d) * (1 - smooth(0.86, 0.88, d))
				local col = if a < -66
					then P.Cobalt:Lerp(P.Snow, 0.15)
					elseif a < 0 then Color3.fromRGB(150, 176, 196)
					elseif a < 70 then Color3.fromRGB(240, 186, 98)
					else P.Flame
				r, g, b = over(r, g, b, col, band)
				local step = (a + 120) % 24
				local major = math.min(step, 24 - step)
				local tick = (1 - smooth(1.0, 2.0, major * d)) * smooth(0.56, 0.58, d) * (1 - smooth(0.9, 0.92, d))
				if math.abs(a) < 121 then
					r, g, b = over(r, g, b, P.Ink, tick)
				end
			end
			return r, g, b
		end)
	end,
	-- round push button: lacquer dome in a brass ring
	knob = function()
		return bezel(150, 0.8, function(nx, ny, _)
			local lit = math.clamp(0.55 - ny * 0.45, 0, 1)
			local r, g, b = over(P.LacquerDark.R, P.LacquerDark.G, P.LacquerDark.B, P.Lacquer, lit)
			local gx, gy = nx / 0.62, (ny + 0.42) / 0.3
			r, g, b =
				over(r, g, b, Color3.fromRGB(190, 230, 210), 0.32 * (1 - smooth(0.2, 1, math.sqrt(gx * gx + gy * gy))))
			return r, g, b
		end)
	end,
	knobRed = function()
		return bezel(150, 0.8, function(nx, ny, _)
			local lit = math.clamp(0.55 - ny * 0.45, 0, 1)
			local r, g, b = over(P.VelvetDark.R, P.VelvetDark.G, P.VelvetDark.B, P.Red, lit)
			local gx, gy = nx / 0.62, (ny + 0.42) / 0.3
			r, g, b =
				over(r, g, b, Color3.fromRGB(255, 214, 196), 0.32 * (1 - smooth(0.2, 1, math.sqrt(gx * gx + gy * gy))))
			return r, g, b
		end)
	end,
	-- the engine-order telegraph: six enamel wedges
	telegraph = function()
		local cols = { P.Lacquer, P.Cream, P.Velvet, P.Cream, P.Cobalt, P.Cream }
		return bezel(420, 0.9, function(nx, ny, d)
			local a = (math.deg(math.atan2(nx, -ny)) + 30) % 360
			local i = math.floor(a / 60)
			local c = cols[i + 1]
			local r, g, b = over(c.R, c.G, c.B, Color3.new(0, 0, 0), 0.22 * d * d + 0.06 * Paint.fbm(nx * 9, ny * 9, 3))
			local e = math.min(a % 60, 60 - a % 60) * d
			local line = 1 - smooth(0.7, 1.3, e)
			line = math.max(line, 1 - smooth(0.006, 0.014, math.abs(d - 0.36)))
			line = math.max(line, 1 - smooth(0.006, 0.014, math.abs(d - 0.97)))
			return over(r, g, b, P.Brass, line)
		end)
	end,
	-- wax seal
	seal = function()
		return Paint.image(96, 96, function(x, y)
			local nx, ny = (x - 47.5) / 44, (y - 47.5) / 44
			local a = math.atan2(ny, nx)
			local rim = 0.9 + 0.06 * math.sin(a * 5 + 1) + 0.035 * math.sin(a * 9)
			local d = math.sqrt(nx * nx + ny * ny) / rim
			if d > 1.08 then
				return 0, 0, 0, 0
			end
			local t = if d > 0.72 then math.sin((d - 0.72) / 0.28 * math.pi) else 0
			local lit = 0.5 - 0.5 * (nx + ny) / math.max(d, 0.05) * (if d > 0.86 then 1 else -1) * t
			local r, g, b = over(0.55, 0.09, 0.1, Color3.fromRGB(236, 92, 74), math.clamp(lit, 0, 1) * 0.75)
			return r, g, b, 1 - smooth(0.96, 1.02, d)
		end)
	end,
	cork = function()
		return Paint.image(256, 256, function(x, y)
			local n = Paint.fbm(x / 9, y / 9, 5)
			local s = Paint.fbm(x / 2.4, y / 2.4, 9)
			local r, g, b = over(0.66, 0.45, 0.27, Color3.fromRGB(122, 76, 44), math.clamp(n * 1.1, 0, 1))
			local k = smooth(0.62, 0.72, s) * 0.5
			return r * (1 - k), g * (1 - k), b * (1 - k), 1
		end)
	end,
	-- frost that creeps in from the edges of the glass
	frost = function()
		return Paint.image(320, 180, function(x, y)
			local ex = math.min(x, 319 - x) / 160
			local ey = math.min(y, 179 - y) / 90
			local e = math.min(ex, ey * 0.9)
			local n = Paint.fbm(x / 26, y / 26, 11, 4)
			local fern = math.abs(Paint.fbm(x / 9, y / 9, 21, 3) - 0.5) * 2
			local k = 1 - smooth(0, 0.42, e + (n - 0.5) * 0.3)
			return 0.8, 0.9, 1, math.clamp(k * (0.45 + 0.6 * (1 - fern)), 0, 1)
		end)
	end,
	vignette = function()
		return Paint.image(160, 90, function(x, y)
			local nx, ny = (x - 79.5) / 80, (y - 44.5) / 45
			return 0.02, 0.02, 0.06, smooth(0.5, 1.45, math.sqrt(nx * nx + ny * ny))
		end)
	end,
	glow = function()
		return Paint.image(96, 96, function(x, y)
			local nx, ny = (x - 47.5) / 48, (y - 47.5) / 48
			local d = math.clamp(1 - math.sqrt(nx * nx + ny * ny), 0, 1)
			return 1, 1, 1, d * d
		end)
	end,
	-- loco silhouette for the route map
	engine = function()
		return Paint.image(76, 44, function(x, y)
			local function box(cx: number, cy: number, hw: number, hh: number, r: number): number
				return 1 - smooth(-0.8, 0.8, Paint.roundBox(x - cx, y - cy, hw, hh, r))
			end
			local a = math.max(
				box(32, 21, 22, 8, 7),
				box(58, 17, 11, 13, 2),
				box(17, 9, 4, 8, 1),
				box(17, 3, 6, 2, 1),
				box(32, 11, 5, 5, 4),
				box(58, 4, 14, 2, 1),
				box(38, 31, 32, 3, 1)
			)
			for _, c in { 18, 34, 52 } do
				a = math.max(a, 1 - smooth(6.4, 8, math.sqrt((x - c) ^ 2 + (y - 35) ^ 2)))
			end
			local window = box(58, 13, 6, 5, 1)
			a *= 1 - window
			return 1, 1, 1, a
		end)
	end,
}

-- Paints everything, reporting 0..1. Called once behind the title.
function Look.bake(step: ((number) -> ())?)
	local n, total = 0, 0
	for _ in recipes do
		total += 1
	end
	for _ in painters do
		total += 1
	end
	local function done()
		n += 1
		if step then
			step(n / total)
		end
		task.wait()
	end
	-- the curtain is down, so a few brushes may share each frame
	local jobs: { () -> () } = {}
	for name in painters do
		table.insert(jobs, function()
			Look.image(name)
		end)
	end
	for name in recipes do
		table.insert(jobs, function()
			Look.plateOf(name)
		end)
	end
	local nextJob, busy = 0, 4
	for _ = 1, busy do
		task.spawn(function()
			while nextJob < #jobs do
				nextJob += 1
				jobs[nextJob]()
				done()
			end
			busy -= 1
		end)
	end
	while busy > 0 do
		task.wait()
	end
end
function Look.plateOf(name: string): Paint.Plate
	local p = plates[name]
	if not p then
		p = Paint.plate(recipes[name])
		plates[name] = p
	end
	return p
end
function Look.image(name: string): Content?
	if not images[name] then
		local c = painters[name]()
		if c then
			images[name] = c
		end
	end
	return images[name]
end

-- An image painted above, as a label.
function Look.picture(parent: Instance?, name: string, props: Props?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	set(i, props)
	i.Parent = parent
	local function apply()
		local c = Look.image(name)
		if c then
			i.ImageContent = c
		end
	end
	if images[name] then
		apply()
	else
		task.spawn(apply)
	end
	return i
end
-- A painted plate as a nine-sliced label. Children sit inside its true edge (the shadow is outside).
function Look.plate(parent: Instance?, name: string, props: Props?): Frame
	local holder = Look.frame(nil, props)
	local img = Instance.new("ImageLabel")
	img.Name = "Plate"
	img.BackgroundTransparency = 1
	img.ZIndex = 0
	img.Parent = holder
	local function apply()
		Look.dress(holder, name)
	end
	if plates[name] then
		apply()
	else
		task.spawn(apply)
	end
	holder.Parent = parent
	return holder
end
-- Swaps the plate behind a holder made by Look.plate or Look.button.
function Look.dress(holder: GuiObject, name: string)
	local img = holder:FindFirstChild("Plate") :: ImageLabel?
	if not img then
		local made = Instance.new("ImageLabel")
		made.Name = "Plate"
		made.BackgroundTransparency = 1
		made.ZIndex = 0
		made.Parent = holder
		img = made
	end
	assert(img, "plate")
	if img:GetAttribute("Name") == name then
		return
	end
	img:SetAttribute("Name", name)
	local p = Look.plateOf(name)
	Paint.apply(img, p)
	img.Size = UDim2.new(1, p.pad * 2, 1, p.pad * 2)
	img.Position = UDim2.fromOffset(-p.pad, -p.pad)
end

function Look.icon(parent: Instance?, name: string, size: number, color: Color3, props: Props?): TextLabel
	local i = Icons.make(nil, name, size, color)
	set(i, props)
	i.Parent = parent
	return i
end

-- A phone or tablet: no key names, bigger round buttons.
function Look.touch(): boolean
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

-- A bakelite key cap. Hidden on touch.
function Look.key(parent: Instance?, text: string, props: Props?): Frame
	local wide = math.max(28, 14 + #text * 11)
	local k = Look.plate(parent, "key", { Name = "Key", Size = UDim2.fromOffset(wide, 28) })
	set(k, props)
	Look.text(k, text, 17, P.Ink, {
		Name = "Cap",
		FontFace = Look.Bold,
		Size = UDim2.new(1, 0, 1, -2),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
	})
	local shown = props == nil or props.Visible ~= false
	local function hands()
		k.Visible = shown and not Look.touch()
	end
	hands()
	local a = UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(hands)
	local b = UIS:GetPropertyChangedSignal("KeyboardEnabled"):Connect(hands)
	k.Destroying:Once(function()
		a:Disconnect()
		b:Disconnect()
	end)
	return k
end

-- A plate you can press. `plate` nil gives an invisible hit area.
function Look.button(parent: Instance?, plate: string?, props: Props?, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	set(b, props)
	if plate then
		local img = Instance.new("ImageLabel")
		img.Name = "Plate"
		img.BackgroundTransparency = 1
		img.ZIndex = 0
		img.Parent = b
		if plates[plate] then
			Look.dress(b, plate)
		else
			task.spawn(Look.dress, b, plate)
		end
	end
	b.Parent = parent
	Motion.button(
		b,
		{
			onDown = function()
				Sfx.play("tap")
			end,
			onHover = function()
				Sfx.play("hover")
			end,
		} :: any
	)
	b.Activated:Connect(function()
		onClick()
	end)
	return b
end
-- A labelled enamel button: icon and words, centred.
function Look.sign(
	parent: Instance?,
	plate: string,
	text: string,
	icon: string?,
	color: Color3,
	props: Props?,
	onClick: () -> ()
): TextButton
	local b = Look.button(parent, plate, props, onClick)
	local row = Look.frame(b, { Name = "Row", Size = UDim2.fromScale(1, 1) })
	Look.list(row, 8, true, true)
	if icon then
		Look.icon(row, icon, 22, color, { LayoutOrder = 1 })
	end
	Look.text(row, text, 20, color, {
		Name = "Words",
		FontFace = Look.Bold,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.None,
	})
	return b
end

function Look.scroll(parent: Instance?, props: Props?): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 6
	s.ScrollBarImageColor3 = P.BrassDark
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	set(s, props)
	s.Parent = parent
	return s
end

function Look.clock(sec: number): string
	local s = math.max(0, math.ceil(sec))
	return string.format("%d:%02d", s // 60, s % 60)
end
function Look.long(sec: number): string
	local s = math.max(0, math.ceil(sec))
	if s >= 86400 then
		return string.format("%dd %dh", s // 86400, s % 86400 // 3600)
	elseif s >= 3600 then
		return string.format("%dh %dm", s // 3600, s % 3600 // 60)
	end
	return Look.clock(s)
end

Look.P = P
return Look
