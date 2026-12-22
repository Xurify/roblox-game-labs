--!strict
-- Felt: the sewing box every screen is made from. Stitched felt, sewn-on buttons, craft paper, brass and
-- key-caps, all painted at run time in Willow House colours.
local Kit = script.Parent.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Paint = require(Kit.Paint)
local Sfx = require(Kit.Sfx)

local Felt = {}

local RGB = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

Felt.Night = RGB(42, 29, 66)
Felt.Plum = RGB(74, 52, 108)
Felt.Violet = RGB(112, 82, 160)
Felt.Lavender = RGB(183, 166, 232)
Felt.Butter = RGB(255, 217, 138)
Felt.Honey = RGB(244, 178, 84)
Felt.Mint = RGB(140, 214, 180)
Felt.Leaf = RGB(82, 164, 132)
Felt.Coral = RGB(255, 134, 112)
Felt.Berry = RGB(206, 76, 92)
Felt.Cream = RGB(255, 244, 224)
Felt.Paper = RGB(248, 232, 204)
Felt.Ink = RGB(70, 46, 86)
Felt.Faint = RGB(140, 112, 140)

Felt.Display = Font.new("rbxasset://fonts/families/FredokaOne.json")
Felt.Hand = Font.new("rbxasset://fonts/families/PatrickHand.json")

local clamp, sqrt, abs, max, min, floor = math.clamp, math.sqrt, math.abs, math.max, math.min, math.floor
local function smooth(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function Felt.box(parent: Instance?, name: string, size: UDim2, position: UDim2?, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = size
	f.Position = position or UDim2.new()
	f.AnchorPoint = anchor or Vector2.zero
	f.Parent = parent
	return f
end

export type TextStyle = {
	font: Font?,
	x: Enum.TextXAlignment?,
	y: Enum.TextYAlignment?,
	wrap: boolean?,
	outline: Color3?,
	thick: number?,
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	z: number?,
	rich: boolean?,
	fit: boolean?,
}
function Felt.text(parent: Instance?, text: string, size: number, color: Color3, style: TextStyle?): TextLabel
	local o: TextStyle = style or {}
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.BackgroundTransparency = 1
	l.FontFace = o.font or Felt.Hand
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = o.x or Enum.TextXAlignment.Center
	l.TextYAlignment = o.y or Enum.TextYAlignment.Center
	l.TextWrapped = o.wrap == true
	l.RichText = o.rich == true
	l.Size = o.size or UDim2.fromScale(1, 1)
	l.Position = o.position or UDim2.new()
	l.AnchorPoint = o.anchor or Vector2.zero
	l.ZIndex = o.z or 2
	if o.fit then
		l.TextScaled = true
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = size
		c.MinTextSize = 12
		c.Parent = l
	end
	if o.outline then
		local s = Instance.new("UIStroke")
		s.Color = o.outline
		s.Thickness = o.thick or 2.5
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = l
	end
	l.Parent = parent
	return l
end

-- An image that fills itself in once its painter is done, so screens can be built in one go.
local images: { [string]: any } = {}
local waiting: { [string]: { any } } = {}
function Felt.picture(
	key: string,
	w: number,
	h: number,
	target: any,
	paint: (number, number) -> (number, number, number, number)
)
	target.BackgroundTransparency = 1
	target.BorderSizePixel = 0
	local ready = images[key]
	if ready then
		target.ImageContent = ready
		return
	end
	local line = waiting[key]
	if line then
		table.insert(line, target)
		return
	end
	local list = { target }
	waiting[key] = list
	task.spawn(function()
		local content = Paint.image(w, h, paint)
		waiting[key] = nil
		if content then
			images[key] = content
			for _, t in list do
				t.ImageContent = content
			end
		end
	end)
end

export type Patch = {
	stitch: (Color3 | boolean)?,
	radius: number?,
	look: string?,
	shadow: number?,
	bevel: number?,
	wear: number?,
	grain: number?,
	color2: Color3?,
	border: number?,
	edge: Color3?,
	shape: string?,
	gloss: number?,
	planks: number?,
	z: number?,
	seed: number?,
	button: boolean?,
	res: number?,
}

local busy = 0
local function plateOf(w: number, h: number, color: Color3, o: Patch): any
	local stitch: any = o.stitch
	if stitch == nil then
		stitch = color:Lerp(Felt.Cream, 0.62)
	elseif stitch == false then
		stitch = nil
	end
	local shadow = o.shadow or 8
	-- pictures stop at 1023 pixels; a wider cloth is woven a little smaller and stretched
	local k = math.min(1, 1016 / (math.max(w, h) + shadow * 2 + 2))
	shadow *= k
	local options: any = {
		w = w * k + shadow * 2 + 2,
		h = h * k + shadow * 2 + 2,
		look = o.look or "cloth",
		shape = o.shape or "round",
		color = color,
		color2 = o.color2 or color:Lerp(BLACK, 0.14),
		border = o.border or 0,
		edge = o.edge,
		radius = (o.radius or 18) * k,
		bevel = o.bevel or 0.34,
		grain = o.grain or 1.25,
		wear = o.wear or 0.2,
		gloss = o.gloss or 0,
		planks = o.planks,
		stitch = stitch,
		shadow = shadow,
		seed = o.seed or 1,
	}
	return Paint.plate(options)
end

-- A patch of felt (or paper, or wood). `w` x `h` is the visible cloth; the painted shadow hangs outside.
function Felt.cloth(parent: Instance, w: number, h: number, color: Color3, opts: Patch?): ImageLabel
	local o: Patch = opts or {}
	local pad = (o.shadow or 8) + (if o.shape == "torn" then 6 else 1)
	local l: any = Instance.new("ImageLabel")
	l.Name = "Cloth"
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, pad * 2, 1, pad * 2)
	l.Position = UDim2.fromOffset(-pad, -pad)
	l.ZIndex = o.z or 0
	l.Parent = parent
	-- plain cloth until the painted one is ready, so words never lie on the wrong colour
	local plain = Instance.new("Frame")
	plain.Name = "Plain"
	plain.BackgroundColor3 = color
	plain.BorderSizePixel = 0
	plain.Position = UDim2.fromOffset(pad, pad)
	plain.Size = UDim2.new(1, -pad * 2, 1, -pad * 2)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, o.radius or 12)
	round.Parent = plain
	plain.Parent = l
	Felt.dye(l, w, h, color, o)
	return l
end

function Felt.dye(label: any, w: number, h: number, color: Color3, opts: Patch?)
	local o: Patch = opts or {}
	label:SetAttribute("Dye", color)
	busy += 1
	task.spawn(function()
		local plate = plateOf(w, h, color, o)
		busy -= 1
		if label:GetAttribute("Dye") == color then
			Paint.apply(label, plate)
			local plain = label:FindFirstChild("Plain")
			if plain then
				plain:Destroy()
			end
			label.BackgroundTransparency = 1
		end
	end)
end

-- A framed patch: transparent holder plus its cloth.
function Felt.patch(parent: Instance?, name: string, w: number, h: number, color: Color3, opts: Patch?): Frame
	local f = Felt.box(parent, name, UDim2.fromOffset(w, h))
	Felt.cloth(f, w, h, color, opts)
	return f
end

-- Ribbon with swallow-tail ends.
function Felt.ribbon(parent: Instance, w: number, h: number, color: Color3): ImageLabel
	local l: any = Instance.new("ImageLabel")
	l.Name = "Ribbon"
	l.Size = UDim2.fromScale(1, 1)
	l.ZIndex = 0
	l.Parent = parent
	local thread = color:Lerp(Felt.Cream, 0.6)
	local dark = color:Lerp(BLACK, 0.34)
	local W, H = w, h
	Felt.picture("ribbon" .. w .. "x" .. h .. color:ToHex(), W, H, l, function(x, y)
		local cx, cy = abs(x - W / 2), abs(y - H / 2)
		local tail = 34
		local bandH = H / 2 - 9
		local bodyW = W / 2 - tail - 12
		local weave = 1 + math.sin(x * 2.1) * math.sin(y * 2.1) * 0.05 + Paint.fbm(x * 0.02, y * 0.05, 3, 2) * 0.16
		-- the folded tails, a bit lower and darker
		local ty = abs(y - H / 2 - 6)
		local notch = W / 2 - 2 - (1 - min(1, ty / bandH)) * 17
		if cx < bodyW then
			local d = cy - bandH
			if d < 0 then
				local k = weave * (1.05 - (y / H) * 0.22) * (1 + smooth(-3, 0, d) * (if y < H / 2 then 0.2 else -0.25))
				local r, g, b = color.R * k, color.G * k, color.B * k
				if abs(d + 6) < 1.1 and x % 11 < 6.5 then
					r, g, b = thread.R, thread.G, thread.B
				end
				local fold = 1 - smooth(0, 10, bodyW - cx) * 0
				return r * fold, g * fold, b * fold, clamp(-d, 0, 1)
			end
			local s = 1 - (cy - bandH) / 8
			if y > H / 2 and s > 0 then
				return 0, 0, 0, s * s * 0.3
			end
			return 0, 0, 0, 0
		end
		if ty < bandH and cx < notch then
			local near = smooth(0, 14, cx - bodyW)
			local k = weave * (0.62 + near * 0.38)
			return dark.R * k * 1.25, dark.G * k * 1.25, dark.B * k * 1.25, clamp(min(bandH - ty, notch - cx), 0, 1)
		end
		return 0, 0, 0, 0
	end)
	return l
end

-- A sewing button: rim, dish, four holes and the thread that holds it on.
local function buttonFace(color: Color3): (number, number) -> (number, number, number, number)
	return function(px, py)
		local x, y = (px - 80) / 68, (py - 78) / 68
		local r = sqrt(x * x + y * y)
		if r > 1 then
			local sy = (py - 86) / 72
			local sr = sqrt((x * 0.96) ^ 2 + sy * sy)
			local s = 1 - (sr - 0.9) / 0.2
			return 0, 0, 0, if s > 0 then min(1, s) ^ 2 * 0.5 else 0
		end
		-- height profile: round rim, a groove, a shallow dish
		local slope
		if r > 0.76 then
			slope = -math.cos((r - 0.76) / 0.24 * math.pi) * 0.95
		elseif r > 0.7 then
			slope = 1.1
		else
			slope = r * 0.35
		end
		slope = -slope
		local nx, ny = if r > 0 then x / r else 0, if r > 0 then y / r else 0
		local light = -(nx * 0.4 + ny * 0.92) * -slope
		local k = 1 + light * 0.34 - (if r < 0.7 then 0.1 else 0)
		local R, G, B = color.R * k, color.G * k, color.B * k
		if r > 0.78 and r < 0.97 and y < -0.2 then
			local g = (1 - abs(r - 0.875) / 0.06) * smooth(-0.2, -0.8, y)
			if g > 0 then
				R, G, B = R + g * 0.3, G + g * 0.3, B + g * 0.3
			end
		end
		return R, G, B, clamp((1 - r) * 60, 0, 1)
	end
end
local function threadFace(px: number, py: number): (number, number, number, number)
	-- four stitches from the holes out over the rim
	local x, y = (px - 80) / 68, (py - 78) / 68
	local u, v = abs(x) * 0.7071 + abs(y) * 0.7071, abs(abs(x) - abs(y)) * 0.7071
	local hole = sqrt((u - 0.6) ^ 2 + v * v)
	if u > 0.6 and u < 1.12 and v < 0.05 then
		local twist = 0.86 + math.sin(u * 60 + v * 40) * 0.14
		local side = 1 - (v / 0.05) ^ 2 * 0.35
		return 1 * twist * side, 0.95 * twist * side, 0.86 * twist * side, clamp((0.05 - v) * 70, 0, 1)
	end
	if hole < 0.1 then
		return 0.16, 0.09, 0.22, clamp((0.1 - hole) * 60, 0, 1) * 0.9
	end
	return 0, 0, 0, 0
end

export type Sewn = {
	button: ImageButton,
	icon: TextLabel?,
	thread: ImageLabel,
	set: (color: Color3) -> (),
	cool: (part: number) -> (),
}
function Felt.sewn(
	parent: Instance?,
	name: string,
	size: number,
	color: Color3,
	icon: string?,
	onClick: (() -> ())?
): Sewn
	local b: any = Instance.new("ImageButton")
	b.Name = name
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(size * 1.176, size * 1.176)
	b.BackgroundTransparency = 1
	b.Parent = parent
	Felt.picture("sewn" .. color:ToHex(), 160, 160, b, buttonFace(color))
	-- the cooldown: a dark felt cover that unwinds like a clock
	local cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.AnchorPoint = Vector2.new(0.5, 0.5)
	cover.Position = UDim2.fromScale(0.5, 0.487)
	cover.Size = UDim2.fromScale(0.86, 0.86)
	cover.BackgroundColor3 = Felt.Night
	cover.Visible = false
	cover.ZIndex = 2
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = cover
	local sweep: any = Instance.new("UIGradient")
	pcall(function()
		sweep.Type = (Enum :: any).UIGradientType.Conical
	end)
	sweep.Rotation = -90
	sweep.Parent = cover
	cover.Parent = b
	local thread: any = Instance.new("ImageLabel")
	thread.Name = "Thread"
	thread.AnchorPoint = Vector2.new(0.5, 0.5)
	thread.Position = UDim2.fromScale(0.5, 0.5)
	thread.Size = UDim2.fromScale(1, 1)
	thread.ZIndex = 3
	thread.Parent = b
	Felt.picture("thread", 160, 160, thread, threadFace)
	local mark: TextLabel? = nil
	if icon then
		local l = Icons.make(b, icon, size * 0.42, Felt.Cream)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.487)
		l.ZIndex = 4
		local s = Instance.new("UIStroke")
		s.Color = Felt.Night
		s.Transparency = 0.35
		s.Thickness = 1.6
		s.Parent = l
		mark = l
	end
	Motion.button(b, {
		down = 0.88,
		hover = 1.07,
		onDown = function()
			Sfx.play("press")
			Motion.stop(thread)
			thread.Rotation = 9
			Motion.spring(thread, { Rotation = 0 }, 4, 0.3)
		end,
		onHover = function()
			Sfx.play("hover")
		end,
	})
	if onClick then
		b.Activated:Connect(onClick)
	end
	return {
		button = b,
		icon = mark,
		thread = thread,
		set = function(c: Color3)
			Felt.picture("sewn" .. c:ToHex(), 160, 160, b, buttonFace(c))
		end,
		cool = function(part: number)
			local p = clamp(part, 0, 1)
			cover.Visible = p > 0.004
			if cover.Visible then
				local cut = clamp(1 - p, 0.002, 0.996)
				sweep.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(cut, 1),
					NumberSequenceKeypoint.new(min(0.999, cut + 0.002), 0.22),
					NumberSequenceKeypoint.new(1, 0.22),
				})
			end
		end,
	}
end

-- A flat felt patch you can press. The stitches tighten under your finger.
export type Tab = {
	button: ImageButton,
	label: TextLabel,
	set: (text: string?, color: Color3?, ink: Color3?) -> (),
	enable: (on: boolean) -> (),
}
function Felt.tab(
	parent: Instance?,
	text: string,
	w: number,
	h: number,
	color: Color3,
	ink: Color3?,
	onClick: (() -> ())?,
	icon: string?
): Tab
	local b: any = Instance.new("ImageButton")
	b.Name = "Tab"
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundTransparency = 1
	b.Parent = parent
	local cloth = Felt.cloth(b, w, h, color, { radius = min(20, h * 0.42), shadow = 6 })
	local x = if icon then h * 0.78 else 0
	local size = min(28, floor(h * 0.46))
	local l = Felt.text(b, text, size, ink or Felt.Ink, {
		font = Felt.Display,
		size = UDim2.new(1, -20 - x, 1, -8),
		position = UDim2.fromOffset(10 + x * 0.72, 3),
		fit = true,
	})
	local mark: TextLabel? = nil
	if icon then
		local m = Icons.make(b, icon, h * 0.5, ink or Felt.Ink)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Position = UDim2.new(0, h * 0.62, 0.5, 0)
		m.ZIndex = 3
		mark = m
	end
	local on = true
	Motion.button(b, {
		down = 0.93,
		hover = 1.035,
		onDown = function()
			Sfx.play(if on then "press" else "dull")
			Motion.stop(cloth)
			cloth.Rotation = -1.2
			Motion.spring(cloth, { Rotation = 0 }, 5, 0.28)
		end,
		onHover = function()
			Sfx.play("hover")
		end,
	})
	if onClick then
		b.Activated:Connect(function()
			if on then
				onClick()
			end
		end)
	end
	local tint = color
	return {
		button = b,
		label = l,
		set = function(t: string?, c: Color3?, i: Color3?)
			if t then
				l.Text = t
			end
			if c and c ~= tint then
				tint = c
				Felt.dye(cloth, w, h, c, { radius = min(20, h * 0.42), shadow = 6 })
			end
			if i then
				l.TextColor3 = i
				if mark then
					mark.TextColor3 = i
				end
			end
		end,
		enable = function(v: boolean)
			on = v
			l.TextTransparency = if v then 0 else 0.35
		end,
	}
end

-- An ivory key-cap. Pressing the real key dips it (Felt.tapKey).
local caps: { [string]: { any } } = {}
function Felt.cap(parent: Instance?, key: string, size: number?): Frame
	local h = size or 30
	local w = if #key > 1 then h * 0.62 + #key * h * 0.36 else h
	local f = Felt.box(parent, "Cap", UDim2.fromOffset(w, h))
	f.ZIndex = 6
	Felt.cloth(f, floor(w), floor(h), RGB(255, 249, 236), {
		look = "plain",
		stitch = false,
		radius = floor(h * 0.26),
		bevel = 0.5,
		color2 = RGB(226, 208, 190),
		border = 2,
		edge = RGB(150, 118, 130),
		shadow = 4,
	})
	Felt.text(f, key, floor(h * 0.62), Felt.Ink, { font = Felt.Display, size = UDim2.new(1, 0, 1, -2) })
	local list = caps[key]
	if not list then
		list = {}
		caps[key] = list
	end
	table.insert(list, f)
	f.Destroying:Once(function()
		local i = table.find(list, f)
		if i then
			table.remove(list, i)
		end
	end)
	return f
end
function Felt.tapKey(key: string)
	for _, f in caps[key] or {} do
		local s = Motion.scaleOf(f)
		s.Scale = 0.78
		Motion.spring(s, { Scale = 1 }, 6, 0.4)
	end
end

local function heartDist(x: number, y: number): number
	-- x, y in -1..1, y down; negative inside
	local px, py = abs(x), -(y - 0.52)
	py = py * 0.98
	if py + px > 1 then
		return sqrt((px - 0.25) ^ 2 + (py - 0.75) ^ 2) - 0.3536
	end
	local a = px * px + (py - 1) ^ 2
	local m = max(px + py, 0) * 0.5
	local b = (px - m) ^ 2 + (py - m) ^ 2
	return sqrt(min(a, b)) * math.sign(px - py)
end

-- A stuffed felt heart, `size` pixels wide.
function Felt.heart(parent: Instance?, size: number, color: Color3): ImageLabel
	local l: any = Instance.new("ImageLabel")
	l.Name = "Heart"
	l.Size = UDim2.fromOffset(size, size)
	l.Parent = parent
	Felt.dyeHeart(l, color)
	return l
end
function Felt.dyeHeart(l: any, color: Color3)
	local thread = color:Lerp(Felt.Cream, 0.7)
	Felt.picture("heart" .. color:ToHex(), 128, 128, l, function(px, py)
		local x, y = (px - 64) / 88, (py - 62) / 88
		local d = heartDist(x, y) - 0.05
		if d > 0 then
			local s = 1 - (heartDist(x, y - 0.06) - 0.05) / 0.09
			return 0, 0, 0, if s > 0 then min(1, s) ^ 2 * 0.42 else 0
		end
		local gx = heartDist(x + 0.02, y) - heartDist(x - 0.02, y)
		local gy = heartDist(x, y + 0.02) - heartDist(x, y - 0.02)
		local puff = smooth(-0.24, 0, d)
		local k = 1.02 - (gx * 0.35 + gy * 0.9) * 25 * 0.32 * puff
		k += math.sin(px * 2.1) * math.sin(py * 2.1) * 0.05 + Paint.fbm(px * 0.05, py * 0.05, 4, 2) * 0.14
		local r, g, b = color.R * k, color.G * k, color.B * k
		local shine = 1 - sqrt((x + 0.23) ^ 2 * 1.4 + (y + 0.2) ^ 2 * 2.4) / 0.2
		if shine > 0 then
			r, g, b = r + shine * 0.2, g + shine * 0.2, b + shine * 0.2
		end
		if abs(d + 0.1) < 0.016 then
			local a = math.atan2(y - 0.02, x)
			if (a * 9.5) % 1 < 0.6 then
				r, g, b = thread.R, thread.G, thread.B
			end
		end
		return r, g, b, clamp(-d * 80, 0, 1)
	end)
end

-- A brass wind-up key standing on its shaft. empty = the hole it leaves in the cloth.
function Felt.key(parent: Instance?, w: number, empty: boolean): ImageLabel
	local l: any = Instance.new("ImageLabel")
	l.Name = if empty then "KeyHole" else "Key"
	l.Size = UDim2.fromOffset(w, w * 1.25)
	l.Parent = parent
	local function dist(x: number, y: number): number
		-- two loops, a collar and a square shaft
		local ex, ey = abs(x) - 24, y + 22
		local ring = abs(sqrt(ex * ex * 0.8 + ey * ey) - 14) - 8.5
		local collar = Paint.roundBox(x, y - 2, 11, 6, 3)
		local shaft = Paint.roundBox(x, y - 27, 6, 28, 3)
		return min(ring, min(collar, shaft))
	end
	Felt.picture(if empty then "keyhole" else "key", 104, 130, l, function(px, py)
		local x, y = px - 52, py - 60
		local d = dist(x, y)
		if empty then
			if d > 0 then
				return 1, 0.9, 1, max(0, 1 - d / 1.6) * 0.25
			end
			return 0.1, 0.05, 0.17, clamp(-d, 0, 1) * 0.62
		end
		if d > 0 then
			local s = 1 - dist(x, y - 5) / 6
			return 0, 0, 0, if s > 0 then min(1, s) ^ 2 * 0.45 else 0
		end
		local gx, gy = dist(x + 1, y) - dist(x - 1, y), dist(x, y + 1) - dist(x, y - 1)
		local rim = smooth(-7, 0, d)
		local k = 0.95 - (gx * 0.4 + gy * 0.9) * 0.5 * rim * 0.75
		local r, g, b = 0.98 * k, 0.76 * k, 0.36 * k
		if k > 1.18 then
			local s = (k - 1.18) * 1.6
			r, g, b = r + s, g + s, b + s
		end
		return r, g, b, clamp(-d, 0, 1)
	end)
	return l
end

-- A brass coin button: two holes and a raised rim.
function Felt.coin(parent: Instance?, size: number): ImageLabel
	local l: any = Instance.new("ImageLabel")
	l.Name = "Coin"
	l.Size = UDim2.fromOffset(size, size)
	l.Parent = parent
	Felt.picture("coin", 96, 96, l, function(px, py)
		local x, y = (px - 48) / 42, (py - 46) / 42
		local r = sqrt(x * x + y * y)
		if r > 1 then
			local s = 1 - (sqrt(x * x + ((py - 51) / 42) ^ 2) - 0.96) / 0.14
			return 0, 0, 0, if s > 0 then min(1, s) ^ 2 * 0.45 else 0
		end
		local nx, ny = if r > 0 then x / r else 0, if r > 0 then y / r else 0
		local slope = if r > 0.76 then math.cos((r - 0.76) / 0.24 * math.pi) else (if r > 0.68 then -1 else 0)
		local k = 0.98 + (nx * 0.4 + ny * 0.9) * slope * 0.32 + (0.2 - y * 0.14)
		local hr = min(sqrt((x - 0.24) ^ 2 + y * y), sqrt((x + 0.24) ^ 2 + y * y))
		if hr < 0.14 then
			return 0.4, 0.2, 0.16, 1
		end
		if hr < 0.2 then
			k *= if y > 0 then 1.2 else 0.8
		end
		return 0.97 * k, 0.71 * k, 0.28 * k, clamp((1 - r) * 40, 0, 1)
	end)
	return l
end

-- A running-stitch progress bar: a groove with thread pulled through it.
export type Seam = { frame: Frame, set: (part: number, fast: boolean?) -> () }
function Felt.seam(parent: Instance?, w: number, h: number, color: Color3, back: Color3?): Seam
	local f = Felt.box(parent, "Seam", UDim2.fromOffset(w, h))
	local function bar(c: Color3, z: number): Frame
		local b = Instance.new("Frame")
		b.BackgroundColor3 = c
		b.Size = UDim2.fromScale(1, 1)
		b.ZIndex = z
		b.BorderSizePixel = 0
		local u = Instance.new("UICorner")
		u.CornerRadius = UDim.new(0.5, 0)
		u.Parent = b
		b.Parent = f
		return b
	end
	local under = bar(back or Felt.Night, 1)
	under.BackgroundTransparency = 0.25
	local s = Instance.new("UIStroke")
	s.Color = BLACK
	s.Transparency = 0.7
	s.Thickness = 1.5
	s.Parent = under
	local ghost = bar(color:Lerp(WHITE, 0.55), 2)
	local fill = bar(color, 3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(WHITE, RGB(214, 196, 214))
	g.Parent = fill
	-- stitches along the thread
	local dash = Instance.new("Frame")
	dash.BackgroundColor3 = WHITE
	dash.Size = UDim2.new(1, -h, 0, max(2, h * 0.14))
	dash.Position = UDim2.new(0, h * 0.5, 0.34, 0)
	dash.AnchorPoint = Vector2.new(0, 0.5)
	dash.BorderSizePixel = 0
	dash.ZIndex = 4
	dash.BackgroundTransparency = 0.45
	dash.Parent = fill
	ghost.Size = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(0, 1)
	return {
		frame = f,
		set = function(part: number, fast: boolean?)
			local p = clamp(part, 0, 1)
			local goal = if p <= 0 then 0 else max(h / w, p)
			dash.Visible = p * w > h * 1.6
			if fast then
				Motion.stop(fill)
				Motion.stop(ghost)
				fill.Size = UDim2.fromScale(goal, 1)
				ghost.Size = fill.Size
			else
				Motion.spring(fill, { Size = UDim2.fromScale(goal, 1) }, 4, 0.8)
				Motion.tween(ghost, 0.8, { Size = UDim2.fromScale(goal, 1) }, Enum.EasingStyle.Quint)
			end
		end,
	}
end

function Felt.idle(): boolean
	return busy <= 0 and next(waiting) == nil
end

function Felt.clock(seconds: number): string
	local s = max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end
function Felt.long(seconds: number): string
	local s = max(0, floor(seconds))
	if s >= 86400 then
		return string.format("%dd %dh", s // 86400, (s % 86400) // 3600)
	elseif s >= 3600 then
		return string.format("%dh %02dm", s // 3600, (s % 3600) // 60)
	end
	return string.format("%dm %02ds", s // 60, s % 60)
end
function Felt.commas(n: number): string
	local s = tostring(math.round(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

return Felt
