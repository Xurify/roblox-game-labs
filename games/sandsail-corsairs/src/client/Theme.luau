--!strict
--!native
-- Theme: the comic-page interface kit. Every plate and icon is inked per pixel once, in white where it
-- can be tinted, then reused. Flat colour, uneven ink borders, a hard drop shadow, halftone dots.
local TextService = game:GetService("TextService")

local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Paint = require(Kit.Paint)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)

local Theme = {}
local C = Color3.fromRGB

Theme.C = {
	ink = C(43, 27, 46),
	cream = C(255, 243, 220),
	paper = C(250, 226, 188),
	coral = C(238, 104, 78),
	dune = C(244, 146, 98),
	sky = C(88, 204, 200),
	skyDeep = C(34, 128, 138),
	saffron = C(255, 190, 70),
	sun = C(255, 216, 128),
	plum = C(140, 74, 107),
	plumDeep = C(84, 42, 78),
	indigo = C(74, 78, 160),
	leaf = C(98, 190, 128),
	white = C(255, 255, 255),
	mute = C(142, 108, 116),
	off = C(233, 214, 192), -- a button you cannot use yet
}
Theme.Display = Font.new("rbxasset://fonts/families/Sarpanch.json", Enum.FontWeight.ExtraBold)
Theme.Body = Font.new("rbxasset://fonts/families/ComicNeueAngular.json", Enum.FontWeight.Bold)

-- Shapes -------------------------------------------------------------------
export type Layer = {
	pts: { number }?, -- polygon as x, y, x, y ...
	circle: { number }?, -- cx, cy, r
	line: { number }?, -- x1, y1, x2, y2, half width
	fill: Color3?,
	ink: number?, -- border width in pixels
	inkColor: Color3?,
	wob: number?,
}

local min, max, sqrt, clamp, noise = math.min, math.max, math.sqrt, math.clamp, math.noise

local function polyDistance(p: { number }, x: number, y: number): number
	local n = #p
	local best, inside = 1e9, false
	local jx, jy = p[n - 1], p[n]
	for i = 1, n, 2 do
		local ix, iy = p[i], p[i + 1]
		local ex, ey = jx - ix, jy - iy
		local wx, wy = x - ix, y - iy
		local len = ex * ex + ey * ey
		local t = if len > 0 then clamp((wx * ex + wy * ey) / len, 0, 1) else 0
		local dx, dy = wx - ex * t, wy - ey * t
		best = min(best, dx * dx + dy * dy)
		if (iy > y) ~= (jy > y) and x < (jx - ix) * (y - iy) / (jy - iy) + ix then
			inside = not inside
		end
		jx, jy = ix, iy
	end
	local d = sqrt(best)
	return if inside then -d else d
end

local function distance(l: Layer, x: number, y: number): number
	if l.pts then
		return polyDistance(l.pts, x, y)
	elseif l.circle then
		local c = l.circle
		local dx, dy = x - c[1], y - c[2]
		return sqrt(dx * dx + dy * dy) - c[3]
	elseif l.line then
		local a = l.line
		local ex, ey = a[3] - a[1], a[4] - a[2]
		local wx, wy = x - a[1], y - a[2]
		local t = clamp((wx * ex + wy * ey) / max(1e-6, ex * ex + ey * ey), 0, 1)
		local dx, dy = wx - ex * t, wy - ey * t
		return sqrt(dx * dx + dy * dy) - a[5]
	end
	return 1e9
end

-- Paints layers bottom to top. Coordinates are pixels of the finished image.
function Theme.layers(w: number, h: number, list: { Layer }, seed: number?): Content?
	local s = seed or 1
	return Paint.image(w, h, function(px, py)
		local r, g, b, a = 0, 0, 0, 0
		for i, l in list do
			local wob = l.wob or 0.9
			local d = distance(l, px, py) + noise(px * 0.045 + i, py * 0.045, s) * wob * 1.6
			if d < 1 then
				local ink = (l.ink or 0) * (1 + 0.45 * noise(px * 0.03, py * 0.03, s + 7 + i))
				local cover = clamp(0.5 - d, 0, 1)
				local col = l.inkColor or Theme.C.ink
				local cr, cg, cb = col.R, col.G, col.B
				if l.fill then
					local k = if ink > 0 then clamp(0.5 - (d + ink), 0, 1) else 1
					cr += (l.fill.R - cr) * k
					cg += (l.fill.G - cg) * k
					cb += (l.fill.B - cb) * k
				elseif ink > 0 then
					cover *= 1 - clamp(0.5 - (d + ink), 0, 1)
				end
				local na = cover + a * (1 - cover)
				if na > 0 then
					r = (cr * cover + r * a * (1 - cover)) / na
					g = (cg * cover + g * a * (1 - cover)) / na
					b = (cb * cover + b * a * (1 - cover)) / na
				end
				a = na
			end
		end
		return r, g, b, a
	end)
end

type Plate = { content: Content?, slice: Rect?, w: number, h: number, pad: { number } }
local plates: { [string]: Plate } = {}
local W = C(255, 255, 255)

local function box(name: string, w: number, h: number, pts: { number }, ink: number, drop: number, seed: number)
	local list: { Layer } = {}
	if drop > 0 then
		local shade = table.clone(pts)
		for i = 1, #shade, 2 do
			shade[i] += drop
			shade[i + 1] += drop
		end
		table.insert(list, { pts = shade, fill = Theme.C.ink, ink = 0 })
	end
	table.insert(list, { pts = pts, fill = W, ink = ink })
	plates[name] = {
		content = Theme.layers(w, h, list, seed),
		slice = Rect.new(w * 0.4, h * 0.4, w * 0.6, h * 0.6),
		w = w,
		h = h,
		pad = { 0, 0, drop, drop },
	}
end

local function star(cx: number, cy: number, rx: number, ry: number, n: number, k: number, seed: number): { number }
	local rng = Random.new(seed)
	local pts = {}
	for i = 0, n * 2 - 1 do
		local a = i / (n * 2) * math.pi * 2 - 0.2
		local m = if i % 2 == 0 then 0.86 + rng:NextNumber() * 0.14 else k
		table.insert(pts, cx + math.cos(a) * rx * m)
		table.insert(pts, cy + math.sin(a) * ry * m)
	end
	return pts
end
Theme.star = star

local function ring(cx: number, cy: number, rx: number, ry: number, n: number): { number }
	local pts = {}
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		table.insert(pts, cx + math.cos(a) * rx)
		table.insert(pts, cy + math.sin(a) * ry)
	end
	return pts
end

local started = false
-- Paints every shared plate. Yields for about a third of a second.
function Theme.start()
	if started then
		return
	end
	started = true
	box("box1", 150, 120, { 6, 7, 143, 3, 140, 112, 3, 110 }, 4, 0, 1)
	box("box2", 150, 120, { 3, 4, 141, 7, 144, 110, 7, 114 }, 4, 0, 2)
	box("card1", 150, 120, { 5, 6, 138, 3, 136, 106, 3, 107 }, 4, 6, 3)
	box("card2", 150, 120, { 3, 3, 137, 6, 138, 105, 6, 108 }, 4, 6, 4)
	box("btn", 150, 72, { 12, 4, 143, 3, 134, 60, 3, 62 }, 4, 5, 5)
	box("key", 64, 64, { 8, 4, 54, 4, 58, 10, 58, 48, 53, 53, 8, 53, 4, 48, 4, 9 }, 3, 4, 6)
	box("thin", 90, 60, { 3, 3, 87, 3, 86, 56, 4, 57 }, 2.6, 0, 7)
	box("bar", 90, 36, { 7, 3, 87, 3, 82, 32, 3, 32 }, 3, 0, 8)
	box("block", 90, 60, { 3, 3, 87, 3, 86, 56, 4, 57 }, 0, 0, 7)
	plates.rim = {
		content = Theme.layers(120, 44, {
			{ pts = { 8, 4, 117, 3, 111, 40, 3, 41 }, ink = 4.5 },
		}, 8),
		slice = Rect.new(48, 18, 72, 26),
		w = 120,
		h = 44,
		pad = { 0, 0, 0, 0 },
	}
	plates.frame = {
		content = Theme.layers(150, 120, {
			{ pts = { 4, 5, 146, 3, 145, 116, 3, 115 }, ink = 6.5 },
		}, 11),
		slice = Rect.new(60, 50, 90, 70),
		w = 150,
		h = 120,
		pad = { 0, 0, 0, 0 },
	}
	plates.reticle = {
		content = Theme.layers(96, 96, {
			{ line = { 48, 4, 48, 22, 5.5 }, fill = W, ink = 3 },
			{ line = { 48, 74, 48, 92, 5.5 }, fill = W, ink = 3 },
			{ line = { 4, 48, 22, 48, 5.5 }, fill = W, ink = 3 },
			{ line = { 74, 48, 92, 48, 5.5 }, fill = W, ink = 3 },
			{ circle = { 48, 48, 6.5 }, fill = W, ink = 3 },
		}),
		w = 96,
		h = 96,
		pad = { 0, 0, 0, 0 },
	}
	box("tag", 120, 60, { 22, 3, 112, 4, 113, 52, 21, 52, 3, 28 }, 3.4, 4, 9)
	plates.burst = {
		content = Theme.layers(240, 170, {
			{ pts = star(126, 91, 112, 78, 13, 0.7, 3), fill = Theme.C.ink },
			{ pts = star(118, 82, 112, 78, 13, 0.7, 3), fill = W, ink = 4.5 },
		}),
		w = 240,
		h = 170,
		pad = { 0, 0, 0, 0 },
	}
	plates.disc = {
		content = Theme.layers(128, 128, {
			{ circle = { 67, 67, 57 }, fill = Theme.C.ink },
			{ circle = { 61, 61, 57 }, fill = W, ink = 4.5 },
		}),
		w = 128,
		h = 128,
		pad = { 0, 0, 0, 0 },
	}
	plates.dot = {
		content = Theme.layers(32, 32, { { circle = { 16, 16, 13 }, fill = W, ink = 3 } }),
		w = 32,
		h = 32,
		pad = { 0, 0, 0, 0 },
	}
	plates.tail = {
		content = Theme.layers(40, 34, {
			{ pts = { 4, -8, 36, -8, 14, 30 }, fill = W, ink = 4 },
		}),
		w = 40,
		h = 34,
		pad = { 0, 0, 0, 0 },
	}
	plates.stamp = {
		content = Theme.layers(200, 90, {
			{ pts = { 6, 8, 194, 4, 191, 82, 9, 86 }, ink = 7, inkColor = W, wob = 2.4 },
		}),
		w = 200,
		h = 90,
		pad = { 0, 0, 0, 0 },
	}
	-- halftone: dots shrink going up; tiled sideways, stretched to fit
	local content = Paint.image(64, 256, function(x, y)
		local row = math.floor(y / 8)
		local ox = (x + (row % 2) * 4) % 8 - 4
		local oy = y % 8 - 4
		local r = 0.3 + 4.6 * (y / 256) ^ 1.3
		local a = clamp(r - sqrt(ox * ox + oy * oy) + 0.5, 0, 1)
		return 1, 1, 1, a
	end)
	plates.tone = { content = content, w = 64, h = 256, pad = { 0, 0, 0, 0 } }
end

function Theme.apply(image: ImageLabel | ImageButton, name: string, color: Color3?, scale: number?)
	local label = image :: any
	local p = plates[name]
	label.BorderSizePixel = 0
	if color then
		label.ImageColor3 = color
	end
	if p and p.content then
		label.BackgroundTransparency = 1
		label.ImageContent = p.content
		if p.slice then
			label.ScaleType = Enum.ScaleType.Slice
			label.SliceCenter = p.slice
			label.SliceScale = scale or 1
		end
	else
		label.BackgroundTransparency = 0
		label.BackgroundColor3 = color or W
	end
end

-- Instances ----------------------------------------------------------------
export type Props = { [string]: any }
local function set(inst: Instance, props: Props?)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
end

function Theme.frame(parent: Instance?, props: Props?): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	set(f, props)
	f.Parent = parent
	return f
end

function Theme.panel(parent: Instance?, plate: string, color: Color3, props: Props?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	set(l, props)
	Theme.apply(l, plate, color)
	l.Parent = parent
	return l
end

-- Halftone shading laid over a panel. Fades upward from the bottom edge.
function Theme.tone(parent: Instance, color: Color3, transparency: number?, props: Props?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = "Tone"
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, -12, 0.6, -6)
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.Position = UDim2.new(0.5, 0, 1, -6)
	l.ImageColor3 = color
	l.ImageTransparency = transparency or 0.75
	l.ScaleType = Enum.ScaleType.Tile
	set(l, props)
	local p = plates.tone
	if p and p.content then
		l.ImageContent = p.content
		l.TileSize = UDim2.new(0, 64, 1, 0)
	end
	l.Parent = parent
	return l
end

function Theme.text(parent: Instance?, text: string, size: number, color: Color3?, props: Props?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Theme.Body
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color or Theme.C.ink
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	set(l, props)
	if l.FontFace.Family == Theme.Display.Family then
		-- the display face draws its small "a" like an "o", so signs and numbers are lettered in capitals
		local function caps()
			local up = string.upper(l.Text)
			if up ~= l.Text then
				l.Text = up
			end
		end
		caps()
		l:GetPropertyChangedSignal("Text"):Connect(caps)
	end
	l.Parent = parent
	return l
end

function Theme.stroke(l: Instance, thick: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thick
	s.Color = color or Theme.C.ink
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Parent = l
	return s
end

-- Comic lettering: display face, ink outline and a hard extruded shadow.
function Theme.letter(
	parent: Instance?,
	text: string,
	size: number,
	color: Color3,
	props: Props?,
	stroke: number?,
	drop: number?
): TextLabel
	local l = Theme.text(parent, text, size, color, { FontFace = Theme.Display })
	set(l, props)
	Theme.stroke(l, stroke or math.max(2, size * 0.085))
	local d = drop or math.max(2, size * 0.07)
	if d > 0 then
		-- children always draw over their parent, so the label itself is the ink drop and a child is the face
		local face = Theme.text(l, text, size, l.TextColor3, {
			Name = "Face",
			FontFace = l.FontFace,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(-d, -d),
			TextXAlignment = l.TextXAlignment,
			TextYAlignment = l.TextYAlignment,
			TextWrapped = l.TextWrapped,
			TextTransparency = l.TextTransparency,
		})
		Theme.stroke(face, stroke or math.max(2, size * 0.085))
		l.TextColor3 = Theme.C.ink
		for _, prop in { "Text", "TextSize", "TextXAlignment", "TextTransparency", "TextWrapped" } do
			l:GetPropertyChangedSignal(prop):Connect(function()
				(face :: any)[prop] = (l :: any)[prop]
				if prop == "TextTransparency" then
					for _, x in { l, face } do
						local s = x:FindFirstChildOfClass("UIStroke")
						if s then
							s.Transparency = l.TextTransparency
						end
					end
				end
			end)
		end
		l:GetPropertyChangedSignal("TextColor3"):Connect(function()
			if l.TextColor3 ~= Theme.C.ink then
				face.TextColor3 = l.TextColor3
				l.TextColor3 = Theme.C.ink
			end
		end)
	end
	return l
end

function Theme.width(text: string, size: number, font: Font?): number
	local params = Instance.new("GetTextBoundsParams")
	params.Text = if font == Theme.Display then string.upper(text) else text
	params.Size = size
	params.Font = font or Theme.Body
	params.Width = 4000
	local ok, v = pcall(function()
		return TextService:GetTextBoundsAsync(params)
	end)
	return if ok then v.X else #text * size * 0.55
end

-- A drawn key-cap. Pass "LMB" / "RMB" for mouse buttons.
function Theme.key(parent: Instance?, key: string, size: number, props: Props?): Frame
	local wide = if #key > 1 and key ~= "LMB" and key ~= "RMB" then size * (0.5 + #key * 0.32) else size
	local f = Theme.frame(parent, { Name = "Key", Size = UDim2.fromOffset(wide, size) })
	set(f, props)
	Theme.panel(f, "key", Theme.C.white, { Size = UDim2.fromScale(1, 1), Name = "Cap" })
	local cap = f:FindFirstChild("Cap") :: ImageLabel
	cap.SliceScale = size / 64
	if key == "LMB" or key == "RMB" then
		local icon = Theme.icon(cap, if key == "LMB" then "mouseL" else "mouseR", size * 0.72, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.48, 0.46),
		})
		icon.ZIndex = 2
	else
		Theme.text(cap, key, size * 0.5, Theme.C.ink, {
			FontFace = Theme.Display,
			Size = UDim2.fromScale(0.94, 0.88),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	return f
end

export type ButtonOpts = {
	size: UDim2?,
	text: string?,
	color: Color3?,
	textColor: Color3?,
	textSize: number?,
	plate: string?,
	key: string?,
	icon: string?,
	props: Props?,
	sound: string?,
}

-- Every button in the game: lifts on hover, squashes on press, springs back, clicks.
function Theme.button(parent: Instance?, o: ButtonOpts, onClick: () -> ()): ImageButton
	local b = Instance.new("ImageButton")
	b.Name = o.text or "Button"
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Size = o.size or UDim2.fromOffset(180, 56)
	set(b, o.props)
	local color = o.color or Theme.C.saffron
	Theme.apply(b, o.plate or "btn", color)
	if o.text then
		local size = o.textSize or 22
		local row = Theme.frame(b, {
			Name = "Row",
			Size = UDim2.new(1, -5, 1, -5),
		})
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 8)
		list.Parent = row
		if o.icon then
			Theme.icon(row, o.icon, size * 1.35, { LayoutOrder = 1 })
		end
		Theme.text(row, o.text, size, o.textColor or Theme.C.ink, {
			Name = "Label",
			FontFace = Theme.Display,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 2,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		if o.key then
			Theme.key(row, o.key, math.max(26, size * 1.25), { LayoutOrder = 3 })
		end
	end
	Motion.button(b, {
		hover = 1.05,
		onHover = function()
			Sfx.play("ui_hover")
		end,
		onDown = function()
			Sfx.play(o.sound or "ui_click")
		end,
	})
	b.MouseEnter:Connect(function()
		b.ImageColor3 = (b:GetAttribute("Tint") :: Color3? or color):Lerp(W, 0.28)
	end)
	b.MouseLeave:Connect(function()
		b.ImageColor3 = b:GetAttribute("Tint") :: Color3? or color
	end)
	b.Activated:Connect(function()
		onClick()
	end)
	b.Parent = parent
	return b
end

function Theme.tint(b: ImageButton, color: Color3)
	b:SetAttribute("Tint", color)
	b.ImageColor3 = color
end

-- Icons --------------------------------------------------------------------
-- Drawn in a 100 x 100 box, inked like everything else.
local K = Theme.C
local function gear(): { number }
	local pts = {}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		for _, q in { { -0.2, 32 }, { -0.13, 44 }, { 0.13, 44 }, { 0.2, 32 } } do
			table.insert(pts, 50 + math.cos(a + q[1]) * q[2])
			table.insert(pts, 50 + math.sin(a + q[1]) * q[2])
		end
	end
	return pts
end

local icons: { [string]: () -> { Layer } } = {
	scrap = function()
		return {
			{ pts = gear(), fill = C(240, 170, 84), ink = 6 },
			{ circle = { 50, 50, 15 }, fill = C(150, 84, 62), ink = 6 },
			{ line = { 28, 34, 38, 26, 3 }, fill = C(255, 236, 190) },
		}
	end,
	core = function()
		return {
			{ pts = star(50, 50, 47, 47, 9, 0.68, 5), fill = C(255, 132, 62), ink = 6 },
			{ circle = { 50, 50, 21 }, fill = C(255, 226, 120), ink = 5 },
			{ line = { 41, 42, 45, 39, 3 }, fill = C(255, 255, 235) },
		}
	end,
	glass = function()
		return {
			{ pts = { 48, 4, 74, 34, 62, 94, 34, 92, 22, 40 }, fill = C(120, 226, 226), ink = 6 },
			{ pts = { 48, 10, 52, 40, 46, 86, 28, 42 }, fill = C(206, 255, 250), ink = 0 },
			{ line = { 48, 10, 53, 42, 1.6 }, fill = K.ink },
			{ line = { 53, 42, 48, 88, 1.6 }, fill = K.ink },
		}
	end,
	skull = function()
		return {
			{ pts = { 34, 66, 68, 66, 66, 92, 36, 92 }, fill = K.cream, ink = 6 },
			{ circle = { 50, 42, 34 }, fill = K.cream, ink = 6 },
			{ pts = { 36, 62, 66, 62, 64, 74, 38, 74 }, fill = K.cream, ink = 0 },
			{ circle = { 37, 46, 9 }, fill = K.ink },
			{ circle = { 64, 46, 9 }, fill = K.ink },
			{ pts = { 50, 56, 55, 65, 45, 65 }, fill = K.ink },
			{ line = { 45, 78, 45, 90, 1.6 }, fill = K.ink },
			{ line = { 55, 78, 55, 90, 1.6 }, fill = K.ink },
		}
	end,
	hull = function()
		return {
			{ pts = { 50, 5, 90, 20, 84, 62, 50, 95, 16, 62, 10, 20 }, fill = K.coral, ink = 6 },
			{ pts = { 50, 12, 50, 86, 22, 58, 17, 25 }, fill = C(255, 150, 110), ink = 0 },
			{ line = { 50, 12, 50, 88, 2.4 }, fill = K.ink },
			{ line = { 14, 44, 86, 44, 2.4 }, fill = K.ink },
		}
	end,
	ball = function()
		return {
			{ circle = { 50, 50, 40 }, fill = C(92, 78, 112), ink = 6 },
			{ circle = { 38, 36, 9 }, fill = C(196, 180, 214) },
		}
	end,
	crate = function()
		return {
			{ pts = { 10, 16, 90, 12, 92, 88, 8, 90 }, fill = C(222, 154, 96), ink = 6 },
			{ line = { 20, 80, 80, 22, 8 }, fill = C(246, 190, 126), ink = 4 },
			{ line = { 12, 24, 90, 21, 2 }, fill = K.ink },
			{ line = { 10, 80, 91, 78, 2 }, fill = K.ink },
		}
	end,
	relic = function()
		return {
			{
				pts = { 34, 8, 66, 8, 62, 28, 82, 46, 74, 88, 26, 88, 18, 46, 38, 28 },
				fill = C(120, 196, 190),
				ink = 6,
			},
			{ pts = { 24, 46, 76, 46, 74, 62, 26, 62 }, fill = K.saffron, ink = 4 },
			{ circle = { 50, 54, 5 }, fill = K.coral, ink = 2 },
		}
	end,
	relic_brass_astrolabe = function()
		return {
			{ circle = { 50, 54, 38 }, fill = K.saffron, ink = 6 },
			{ circle = { 50, 54, 25 }, fill = C(214, 138, 84), ink = 4 },
			{ circle = { 41, 62, 10 }, fill = K.saffron, ink = 3 },
			{ line = { 26, 80, 72, 30, 3 }, fill = K.paper, ink = 3 },
			{ circle = { 50, 10, 7 }, fill = K.coral, ink = 4 },
		}
	end,
	relic_saltbone_charm = function()
		return {
			{ line = { 30, 30, 70, 74, 8 }, fill = K.paper, ink = 5 },
			{ circle = { 22, 32, 11 }, fill = K.paper, ink = 5 },
			{ circle = { 34, 20, 11 }, fill = K.paper, ink = 5 },
			{ circle = { 66, 84, 11 }, fill = K.paper, ink = 5 },
			{ circle = { 78, 72, 11 }, fill = K.paper, ink = 5 },
			{ line = { 30, 30, 70, 74, 7 }, fill = K.paper },
			{ circle = { 50, 52, 7 }, fill = K.coral, ink = 3 },
		}
	end,
	relic_mirage_coin = function()
		return {
			{ circle = { 50, 50, 40 }, fill = K.saffron, ink = 6 },
			{ circle = { 50, 50, 29 }, fill = C(255, 226, 140), ink = 3 },
			{ pts = { 28, 60, 42, 42, 50, 52, 60, 38, 73, 60 }, fill = C(120, 196, 190), ink = 4 },
		}
	end,
	relic_storm_lantern = function()
		return {
			{ line = { 34, 26, 50, 9, 3 }, fill = K.saffron, ink = 4 },
			{ line = { 66, 26, 50, 9, 3 }, fill = K.saffron, ink = 4 },
			{ pts = { 28, 32, 72, 32, 66, 78, 34, 78 }, fill = C(150, 220, 226), ink = 5 },
			{ pts = { 54, 36, 40, 58, 50, 58, 45, 76, 62, 52, 52, 52 }, fill = K.saffron, ink = 3 },
			{ pts = { 24, 22, 76, 22, 76, 34, 24, 34 }, fill = K.coral, ink = 4 },
			{ pts = { 26, 76, 74, 76, 74, 90, 26, 90 }, fill = K.coral, ink = 4 },
		}
	end,
	relic_dune_pearl = function()
		return {
			{ pts = { 10, 60, 24, 36, 50, 24, 76, 36, 90, 60, 50, 90 }, fill = K.coral, ink = 6 },
			{ line = { 50, 84, 28, 46, 1 }, ink = 4 },
			{ line = { 50, 84, 72, 46, 1 }, ink = 4 },
			{ circle = { 50, 48, 21 }, fill = K.paper, ink = 5 },
			{ circle = { 43, 41, 5 }, fill = C(255, 255, 255) },
		}
	end,
	relic_wyrm_fang = function()
		return {
			{ pts = { 30, 26, 70, 26, 72, 48, 64, 72, 42, 94, 48, 66, 36, 46 }, fill = K.paper, ink = 6 },
			{ pts = { 24, 10, 76, 10, 74, 32, 26, 32 }, fill = K.plum, ink = 5 },
			{ circle = { 50, 21, 5 }, fill = K.saffron, ink = 3 },
		}
	end,
	relic_sun_dial_shard = function()
		return {
			{
				pts = { 12, 78, 20, 40, 48, 18, 60, 34, 56, 50, 84, 58, 88, 80, 48, 90 },
				fill = C(214, 138, 84),
				ink = 6,
			},
			{ line = { 28, 72, 34, 50, 2 }, ink = 3 },
			{ line = { 74, 74, 58, 66, 2 }, ink = 3 },
			{ pts = { 40, 74, 50, 30, 56, 74 }, fill = K.saffron, ink = 4 },
		}
	end,
	relic_gilded_compass = function()
		return {
			{ circle = { 50, 54, 38 }, fill = K.saffron, ink = 6 },
			{ circle = { 50, 54, 27 }, fill = K.paper, ink = 4 },
			{ pts = { 62, 32, 57, 58, 43, 50 }, fill = K.coral, ink = 3 },
			{ pts = { 38, 76, 43, 50, 57, 58 }, fill = C(79, 140, 150), ink = 3 },
			{ circle = { 50, 10, 7 }, fill = K.saffron, ink = 4 },
		}
	end,
	relic_old_sail_pin = function()
		return {
			{ line = { 26, 86, 68, 32, 4 }, fill = C(196, 200, 208), ink = 5 },
			{ pts = { 44, 14, 88, 24, 74, 58, 58, 44 }, fill = K.coral, ink = 5 },
			{ line = { 60, 24, 70, 48, 2 }, fill = K.paper },
			{ circle = { 24, 88, 6 }, fill = K.saffron, ink = 4 },
		}
	end,
	relic_scarab_idol = function()
		return {
			{ line = { 12, 40, 88, 74, 2 }, ink = 5 },
			{ line = { 88, 40, 12, 74, 2 }, ink = 5 },
			{ line = { 10, 57, 90, 57, 2 }, ink = 5 },
			{ circle = { 50, 24, 15 }, fill = K.saffron, ink = 5 },
			{
				pts = { 50, 28, 74, 40, 78, 64, 64, 86, 50, 92, 36, 86, 22, 64, 26, 40 },
				fill = C(79, 196, 196),
				ink = 6,
			},
			{ line = { 50, 36, 50, 88, 1 }, ink = 4 },
			{ line = { 28, 46, 72, 46, 1 }, ink = 4 },
		}
	end,
	star = function()
		return { { pts = star(50, 52, 46, 46, 5, 0.46, 9), fill = K.saffron, ink = 6 } }
	end,
	wheel = function()
		local l: { Layer } = {}
		for i = 0, 3 do
			local a = i / 4 * math.pi + 0.39
			local x, y = math.cos(a) * 44, math.sin(a) * 44
			table.insert(l, { line = { 50 - x, 50 - y, 50 + x, 50 + y, 7 }, fill = C(214, 138, 84), ink = 4 })
		end
		table.insert(l, { circle = { 50, 50, 31 }, ink = 14 })
		table.insert(l, { circle = { 50, 50, 28 }, ink = 7, inkColor = C(236, 164, 96) })
		table.insert(l, { circle = { 50, 50, 10 }, fill = K.saffron, ink = 4 })
		return l
	end,
	flag = function()
		return {
			{ line = { 24, 10, 24, 94, 5 }, fill = C(190, 116, 78), ink = 3 },
			{ pts = { 28, 12, 90, 20, 72, 36, 88, 56, 28, 54 }, fill = K.coral, ink = 6 },
		}
	end,
	beacon = function()
		return {
			{ pts = { 40, 44, 60, 44, 70, 94, 30, 94 }, fill = C(214, 148, 116), ink = 6 },
			{ pts = { 50, 4, 70, 30, 60, 46, 40, 46, 30, 28 }, fill = K.coral, ink = 5 },
			{ pts = { 50, 20, 58, 34, 50, 44, 42, 34 }, fill = K.sun },
		}
	end,
	wreck = function()
		return {
			{ pts = { 6, 60, 94, 48, 78, 88, 24, 92 }, fill = C(178, 104, 76), ink = 6 },
			{ line = { 46, 56, 62, 10, 4 }, fill = C(214, 150, 104), ink = 3 },
			{ pts = { 60, 16, 88, 26, 58, 38 }, fill = K.cream, ink = 4 },
		}
	end,
	walker = function()
		return {
			{ line = { 28, 58, 12, 92, 3 }, fill = K.ink },
			{ line = { 48, 60, 42, 94, 3 }, fill = K.ink },
			{ line = { 70, 58, 86, 92, 3 }, fill = K.ink },
			{ pts = { 4, 44, 96, 36, 82, 64, 22, 66 }, fill = K.dune, ink = 6 },
			{ pts = { 50, 4, 82, 14, 78, 38, 48, 40 }, fill = K.saffron, ink = 5 },
			{ line = { 48, 2, 48, 44, 2.4 }, fill = K.ink },
		}
	end,
	sail = function()
		-- a full square sail on its mast, belly out to the right, with a stripe and a sun
		return {
			{ line = { 24, 4, 24, 97, 4 }, fill = C(190, 116, 78), ink = 3 },
			{ line = { 22, 84, 64, 78, 1.5 }, fill = K.ink },
			{
				pts = { 20, 16, 62, 11, 80, 22, 91, 42, 90, 60, 80, 76, 62, 82, 22, 74, 34, 60, 38, 44, 33, 28 },
				fill = K.cream,
				ink = 6,
			},
			{ pts = { 36, 32, 86, 34, 90, 46, 38, 44 }, fill = K.indigo, ink = 0 },
			{ pts = { 36, 56, 89, 58, 83, 71, 30, 66 }, fill = K.saffron, ink = 0 },
			{ circle = { 63, 46, 11 }, fill = K.coral, ink = 4 },
			{ line = { 14, 15, 70, 8, 4 }, fill = C(190, 116, 78), ink = 3 },
		}
	end,
	leg = function()
		return {
			{ line = { 24, 24, 62, 22, 11 }, fill = K.indigo, ink = 5 },
			{ line = { 64, 28, 50, 82, 8 }, fill = K.dune, ink = 5 },
			{ circle = { 64, 24, 14 }, fill = K.saffron, ink = 5 },
			{ line = { 50, 86, 32, 94, 4 }, fill = K.ink },
			{ line = { 50, 86, 68, 94, 4 }, fill = K.ink },
		}
	end,
	cannon = function()
		return {
			{ line = { 24, 58, 84, 30, 15 }, fill = C(104, 88, 128), ink = 6 },
			{ line = { 80, 32, 90, 27, 18 }, fill = C(104, 88, 128), ink = 6 },
			{ circle = { 38, 74, 18 }, fill = C(214, 138, 84), ink = 6 },
			{ circle = { 38, 74, 5 }, fill = K.ink },
		}
	end,
	hook = function()
		return {
			{ line = { 50, 14, 50, 80, 5 }, fill = C(170, 154, 190), ink = 4 },
			{
				pts = { 14, 48, 26, 40, 30, 62, 50, 74, 70, 62, 74, 40, 86, 48, 78, 78, 50, 94, 22, 78 },
				fill = C(170, 154, 190),
				ink = 5,
			},
			{ circle = { 50, 13, 9 }, ink = 6 },
		}
	end,
	lock = function()
		return {
			{ circle = { 50, 38, 24 }, ink = 11 },
			{ pts = { 18, 42, 82, 42, 80, 92, 20, 92 }, fill = K.saffron, ink = 6 },
			{ circle = { 50, 62, 7 }, fill = K.ink },
			{ line = { 50, 62, 50, 76, 3 }, fill = K.ink },
		}
	end,
	check = function()
		return {
			{ pts = { 8, 54, 24, 38, 42, 54, 78, 14, 94, 28, 44, 86 }, fill = K.leaf, ink = 6 },
		}
	end,
	cross = function()
		return {
			{
				pts = { 14, 26, 28, 12, 50, 34, 72, 12, 88, 28, 66, 50, 88, 74, 74, 88, 50, 66, 26, 88, 12, 72, 34, 50 },
				fill = K.cream,
				ink = 6,
			},
		}
	end,
	flame = function()
		return {
			{ pts = { 50, 4, 74, 34, 84, 62, 68, 90, 34, 92, 16, 66, 26, 40, 36, 50 }, fill = K.coral, ink = 6 },
			{ pts = { 50, 46, 64, 66, 58, 84, 40, 84, 36, 66 }, fill = K.sun },
		}
	end,
	crew = function()
		return {
			{ pts = { 18, 94, 26, 64, 74, 64, 82, 94 }, fill = K.indigo, ink = 6 },
			{ circle = { 50, 44, 22 }, fill = C(236, 170, 130), ink = 6 },
			{ pts = { 12, 32, 50, 6, 88, 32, 74, 38, 26, 38 }, fill = K.coral, ink = 6 },
		}
	end,
	scroll = function()
		return {
			{ pts = { 18, 12, 82, 8, 80, 90, 20, 92 }, fill = K.cream, ink = 6 },
			{ line = { 32, 32, 68, 30, 2.6 }, fill = K.ink },
			{ line = { 32, 48, 68, 46, 2.6 }, fill = K.ink },
			{ line = { 32, 64, 56, 63, 2.6 }, fill = K.ink },
		}
	end,
	chart = function()
		return {
			{ pts = { 6, 20, 36, 10, 64, 20, 94, 10, 94, 80, 64, 92, 36, 82, 6, 92 }, fill = K.cream, ink = 6 },
			{ line = { 22, 66, 36, 52, 2.6 }, fill = K.coral },
			{ line = { 44, 50, 56, 56, 2.6 }, fill = K.coral },
			{ line = { 64, 50, 76, 34, 2.6 }, fill = K.coral },
			{ circle = { 78, 30, 7 }, fill = K.coral, ink = 3 },
		}
	end,
	market = function()
		return {
			{ pts = { 20, 44, 80, 44, 80, 92, 20, 92 }, fill = C(236, 178, 124), ink = 6 },
			{ pts = { 14, 12, 86, 12, 96, 48, 4, 48 }, fill = K.coral, ink = 6 },
			{ pts = { 38, 14, 62, 14, 66, 45, 34, 45 }, fill = K.cream },
			{ pts = { 40, 62, 60, 62, 60, 90, 40, 90 }, fill = K.plum, ink = 3 },
		}
	end,
	trade = function()
		return {
			{ pts = { 6, 34, 34, 8, 34, 22, 78, 22, 78, 44, 34, 44, 34, 58 }, fill = K.sky, ink = 6 },
			{ pts = { 94, 66, 66, 40, 66, 54, 22, 54, 22, 78, 66, 78, 66, 92 }, fill = K.saffron, ink = 6 },
		}
	end,
	mouseL = function()
		return {
			{ pts = ring(50, 52, 30, 42, 18), fill = K.cream, ink = 6 },
			{ pts = { 24, 46, 26, 26, 38, 13, 49, 10, 49, 46 }, fill = K.coral, ink = 2 },
		}
	end,
	mouseR = function()
		return {
			{ pts = ring(50, 52, 30, 42, 18), fill = K.cream, ink = 6 },
			{ pts = { 76, 46, 74, 26, 62, 13, 51, 10, 51, 46 }, fill = K.coral, ink = 2 },
		}
	end,
	bell = function()
		return {
			{ circle = { 50, 86, 9 }, fill = K.coral, ink = 4 },
			{ pts = { 50, 8, 70, 20, 76, 58, 90, 78, 10, 78, 24, 58, 30, 20 }, fill = K.saffron, ink = 6 },
		}
	end,
	storm = function()
		return {
			{ pts = { 54, 4, 20, 54, 44, 54, 34, 96, 80, 40, 54, 40, 70, 4 }, fill = K.saffron, ink = 6 },
		}
	end,
}

local painted: { [string]: Content | boolean } = {}
local waiting: { [string]: { ImageLabel } } = {}
function Theme.icon(parent: Instance?, name: string, size: number, props: Props?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = "Icon_" .. name
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromOffset(size, size)
	set(l, props)
	l.Parent = parent
	local have = painted[name]
	if typeof(have) == "Content" then
		l.ImageContent = have
	elseif icons[name] then
		local list = waiting[name] or {}
		waiting[name] = list
		table.insert(list, l)
		if have == nil then
			painted[name] = true
			task.spawn(function()
				local c = Theme.layers(100, 100, icons[name](), #name)
				if c then
					painted[name] = c
					for _, x in list do
						x.ImageContent = c
					end
					table.clear(list)
				end
			end)
		end
	end
	return l
end

-- Pre-paints core HUD/Haul/Log icons behind the loading screen so opening pages never stalls.
function Theme.warm(names: { string })
	for _, name in names do
		if painted[name] == nil and icons[name] then
			painted[name] = true
			local c = Theme.layers(100, 100, icons[name](), #name)
			if c then
				painted[name] = c
				local list = waiting[name]
				if list then
					for _, x in list do
						x.ImageContent = c
					end
					table.clear(list)
				end
			end
		end
	end
end

-- Every relic has its own picture; a name nobody has drawn falls back to the bottle.
function Theme.relic(name: string): string
	local key = string.gsub(string.lower(name), "%W+", "_")
	for id in icons do
		-- a mutation's name goes in front: "Volcanic Dune Pearl"
		if string.sub(id, 1, 6) == "relic_" and string.sub(key, 6 - #id) == string.sub(id, 7) then
			return id
		end
	end
	return "relic"
end

-- A full-window layer laid out in design units (860 tall on desktop), so sizes hold at any resolution.
function Theme.canvas(name: string, order: number, fullBleed: boolean?): (Frame, ScreenGui)
	local gui = Screen.layer(name, order, fullBleed)
	local f = Theme.frame(gui, { Name = "Canvas" })
	local scale = Instance.new("UIScale")
	scale.Parent = f
	Screen.onLayout(function()
		local s = if Screen.compact() then 0.62 else Screen.scale()
		scale.Scale = s
		f.Size = UDim2.fromScale(1 / s, 1 / s)
	end)
	return f, gui
end

function Theme.clock(sec: number): string
	local s = math.max(0, math.floor(sec))
	if s >= 3600 then
		return string.format("%dh %02dm", s // 3600, s % 3600 // 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

function Theme.number(n: number): string
	local v = math.round(n)
	if v >= 1e6 then
		return string.format("%.1fM", v / 1e6)
	elseif v >= 1e5 then
		return string.format("%.0fK", v / 1e3)
	end
	local s = tostring(v)
	while true do
		local k: number
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return s
end

return Theme
