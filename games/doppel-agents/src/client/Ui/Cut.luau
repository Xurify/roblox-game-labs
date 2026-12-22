--!strict
--!native
-- Cut paper: the one material the whole interface is made of. Flat colour, straight scissor cuts,
-- a hard shadow, crooked capitals, typewriter labels and rubber stamps.
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Paint = require(Kit.Paint)
local Sfx = require(Kit.Sfx)
local P = require(script.Parent.Parent.Palette)
local Glyphs = require(script.Parent.Glyphs)

local Cut = {}
local WHITE = Color3.new(1, 1, 1)
local abs, min, max, floor, sqrt = math.abs, math.min, math.max, math.floor, math.sqrt
local noise, clamp = math.noise, math.clamp

Cut.Oswald = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
Cut.OswaldMed = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium)
Cut.Elite = Font.new("rbxasset://fonts/families/SpecialElite.json")
Cut.pending = 0
Cut.done = 0

-- One shape in a picture. `poly` is a flat list x1, y1, x2, y2...; `oval` is cx, cy, rx, ry.
export type Layer = {
	poly: { number }?,
	oval: { number }?,
	color: Color3,
	alpha: number?,
	shadow: number?, -- hard drop shadow, pixels
	ring: number?, -- draw only an outline this thick
	rough: number?, -- 0..1 worn ink, for stamps
	grain: number?,
	soft: number?,
	hole: { number }?, -- flat list like poly; cut out of the shape
	hole2: { number }?,
}
type Baked = {
	hole: { number }?,
	hole2: { number }?,
	kind: number,
	d: { number },
	n: number,
	r: number,
	g: number,
	b: number,
	a: number,
	sh: number,
	ring: number,
	rough: number,
	grain: number,
	soft: number,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	deep: number,
	-- Along a row a distance changes by at most one per pixel, so far from an edge whole runs share one answer.
	row: number,
	till: number,
	held: number,
	rowS: number,
	tillS: number,
	heldS: number,
}

local function polyDist(d: { number }, n: number, x: number, y: number): number
	local best = 1e9
	local inside = false
	local jx, jy = d[n - 1], d[n]
	for i = 1, n, 2 do
		local ix, iy = d[i], d[i + 1]
		local ex, ey = jx - ix, jy - iy
		local wx, wy = x - ix, y - iy
		local t = clamp((wx * ex + wy * ey) / max(ex * ex + ey * ey, 1e-6), 0, 1)
		local bx, by = wx - ex * t, wy - ey * t
		best = min(best, bx * bx + by * by)
		if (iy > y) ~= (jy > y) and x < ex * (y - iy) / ey + ix then
			inside = not inside
		end
		jx, jy = ix, iy
	end
	local s = sqrt(best)
	return if inside then -s else s
end

local function ovalDist(d: { number }, x: number, y: number): number
	local dx, dy = (x - d[1]) / d[3], (y - d[2]) / d[4]
	return (sqrt(dx * dx + dy * dy) - 1) * min(d[3], d[4])
end

local cache: { [string]: Content } = {}
local waiting: { [string]: { any } } = {}

local function bake(w: number, h: number, layers: { Layer }, want: number): Content?
	local res = min(want, 1020 / max(w, h)) -- an EditableImage stops at 1024 a side
	local list: { Baked } = {}
	for i = #layers, 1, -1 do
		local l = layers[i]
		local d: { number } = (l.poly or l.oval or {}) :: any
		local x0: number, y0: number, x1: number, y1: number = 1e9, 1e9, -1e9, -1e9
		if l.poly then
			for k = 1, #d, 2 do
				x0, x1 = min(x0, d[k]), max(x1, d[k])
				y0, y1 = min(y0, d[k + 1]), max(y1, d[k + 1])
			end
		else
			x0, x1, y0, y1 = d[1] - d[3], d[1] + d[3], d[2] - d[4], d[2] + d[4]
		end
		local sh: number = l.shadow or 0
		local ring: number = l.ring or 0
		local soft: number = l.soft or 0
		local m = 2 / res + ring + soft
		table.insert(list, {
			kind = if l.poly then 1 else 2,
			d = d,
			n = #d,
			r = l.color.R,
			g = l.color.G,
			b = l.color.B,
			a = l.alpha or 1,
			sh = sh,
			ring = ring,
			rough = l.rough or 0,
			grain = l.grain or 1,
			soft = soft,
			hole = l.hole,
			hole2 = l.hole2,
			x0 = (x0 :: number) - m,
			y0 = (y0 :: number) - m,
			x1 = (x1 :: number) + m + sh,
			y1 = (y1 :: number) + m + sh * 1.2,
			deep = max(2.5, soft + 0.5, 3 / res),
			row = -1,
			till = 0,
			held = 0,
			rowS = -1,
			tillS = 0,
			heldS = 0,
		})
	end
	local clear = 2.5 / res
	return Paint.image(floor(w * res), floor(h * res), function(px: number, py: number)
		local x, y = px / res, py / res
		local r, g, b, a = 0, 0, 0, 0
		for _, l in list do
			if x >= l.x0 and x <= l.x1 and y >= l.y0 and y <= l.y1 then
				local hole = l.hole
				local dist = l.held
				if l.row ~= y or x >= l.till then
					dist = if l.kind == 1 then polyDist(l.d, l.n, x, y) else ovalDist(l.d, x, y)
					if hole then
						dist = max(dist, -polyDist(hole, #hole, x, y))
					end
					local hole2 = l.hole2
					if hole2 then
						dist = max(dist, -polyDist(hole2, #hole2, x, y))
					end
					if l.ring > 0 then
						dist = abs(dist + l.ring / 2) - l.ring / 2
					end
					l.row = y
					l.held = dist
					l.till = x + max(-dist - l.deep, dist - clear, 0)
				end
				local cover = if l.soft > 0 then clamp(-dist / l.soft, 0, 1) else clamp(0.5 - dist * res, 0, 1)
				if cover > 0 then
					local k = 1
						+ (noise(x * 0.45, y * 0.45, 3) * 0.05 + noise(x * 0.06, y * 0.05, 9) * 0.07) * l.grain
						+ (if dist > -1.6 and l.soft == 0 and l.ring == 0 then 0.1 else 0)
					local al = cover * l.a
					if l.rough > 0 then
						local wear = noise(x * 0.16, y * 0.16, 5) + noise(x * 0.55, y * 0.55, 7) * 0.7
						al *= clamp(1.25 - max(wear, 0) * 2.6 * l.rough, 0, 1)
					end
					local rest = (1 - a) * al
					r += l.r * k * rest
					g += l.g * k * rest
					b += l.b * k * rest
					a += rest
				end
				if l.sh > 0 and a < 0.99 then
					local sd: number = l.heldS
					if l.rowS ~= y or x >= l.tillS then
						sd = if l.kind == 1
							then polyDist(l.d, l.n, x - l.sh, y - l.sh * 1.2)
							else ovalDist(l.d, x - l.sh, y - l.sh * 1.2)
						if hole then
							sd = max(sd, -polyDist(hole, #hole, x - l.sh, y - l.sh * 1.2))
						end
						l.rowS = y
						l.heldS = sd
						l.tillS = x + max(abs(sd) - clear, 0)
					end
					local sc = clamp(0.5 - sd * res * 0.6, 0, 1) * 0.42
					local rest = (1 - a) * sc
					r += 0.05 * rest
					g += 0.03 * rest
					b += 0.07 * rest
					a += rest
				end
				if a > 0.995 then
					break
				end
			end
		end
		if a > 0 then
			return r / a, g / a, b / a, a
		end
		return 0, 0, 0, 0
	end)
end

-- Paints (once per key) and hands the picture to the image when it is ready.
function Cut.fill(image: ImageLabel | ImageButton, key: string, w: number, h: number, layers: { Layer }, res: number?)
	local target = image :: any
	target.BackgroundTransparency = 1
	target.BorderSizePixel = 0
	local hit = cache[key]
	if hit then
		target.ImageContent = hit
		return
	end
	if waiting[key] then
		table.insert(waiting[key], target)
		return
	end
	waiting[key] = { target }
	local count = if Paint.later then 0 else 1
	Cut.pending += count
	task.spawn(function()
		local content = bake(w, h, layers, res or 1.2)
		if content then
			cache[key] = content
			for _, t in waiting[key] do
				t.ImageContent = content
			end
		end
		waiting[key] = nil
		Cut.pending -= count
		Cut.done += 1
	end)
end

function Cut.picture(parent: Instance?, key: string, w: number, h: number, layers: { Layer }, res: number?): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Cut"
	image.Size = UDim2.fromOffset(w, h)
	image.BackgroundTransparency = 1
	Cut.fill(image, key, w, h, layers, res)
	image.Parent = parent
	return image
end

-- A crooked rectangle, as cut by somebody in a hurry. jag = how far corners wander, cuts = extra corners a side.
function Cut.outline(x: number, y: number, w: number, h: number, seed: number, jag: number, cuts: number?): { number }
	local rng = Random.new(seed * 7919 + 13)
	local out = {}
	local corners = { x, y, x + w, y, x + w, y + h, x, y + h }
	local extra = cuts or 1
	for i = 0, 3 do
		local ax, ay = corners[i * 2 + 1], corners[i * 2 + 2]
		local j = (i + 1) % 4
		local bx, by = corners[j * 2 + 1], corners[j * 2 + 2]
		local inX, inY = if ax > x then -1 else 1, if ay > y then -1 else 1
		table.insert(out, ax + inX * rng:NextNumber(0, jag))
		table.insert(out, ay + inY * rng:NextNumber(0, jag))
		local long = if i % 2 == 0 then w else h
		if long > 60 then
			for c = 1, extra do
				local t = (c + rng:NextNumber(-0.3, 0.3)) / (extra + 1)
				local dent = rng:NextNumber(0, jag * 0.8)
				local mx, my = ax + (bx - ax) * t, ay + (by - ay) * t
				if i == 0 then
					my += dent
				elseif i == 1 then
					mx -= dent
				elseif i == 2 then
					my -= dent
				else
					mx += dent
				end
				table.insert(out, mx)
				table.insert(out, my)
			end
		end
	end
	return out
end

export type Scrap = {
	w: number,
	h: number,
	color: Color3,
	seed: number?,
	jag: number?,
	cuts: number?,
	shadow: number?,
	under: Color3?, -- a second sheet peeking out below
	res: number?,
}

local function scrapLayers(o: Scrap): (string, { Layer })
	local seed, jag, sh = o.seed or 1, o.jag or 7, o.shadow or 5
	local w, h = o.w - sh - 2, o.h - sh * 1.2 - 2
	local layers: { Layer } = {}
	if o.under then
		table.insert(
			layers,
			{ poly = Cut.outline(1, 1, w, h, seed + 40, jag * 0.8, o.cuts), color = o.under, shadow = sh }
		)
		table.insert(
			layers,
			{ poly = Cut.outline(6, 5, w - 11, h - 11, seed, jag, o.cuts), color = o.color, shadow = 2 }
		)
	else
		table.insert(layers, { poly = Cut.outline(1, 1, w, h, seed, jag, o.cuts), color = o.color, shadow = sh })
	end
	local key = table.concat({
		"scrap",
		o.w,
		o.h,
		o.color:ToHex(),
		seed,
		jag,
		sh,
		o.cuts or 1,
		if o.under then o.under:ToHex() else "-",
	}, ":")
	return key, layers
end

function Cut.scrap(parent: Instance?, o: Scrap): ImageLabel
	local key, layers = scrapLayers(o)
	return Cut.picture(parent, key, o.w, o.h, layers, o.res)
end

function Cut.box(parent: Instance?, w: number, h: number, x: number?, y: number?): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(w, h)
	f.Position = UDim2.fromOffset(x or 0, y or 0)
	f.Parent = parent
	return f
end

export type TextOptions = {
	x: number?,
	y: number?,
	w: number?,
	h: number?,
	align: Enum.TextXAlignment?,
	wrap: boolean?,
	font: Font?,
	top: boolean?,
}
local function label(parent: Instance?, text: string, size: number, color: Color3, o: TextOptions?): TextLabel
	local opt: TextOptions = o or {}
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(opt.x or 0, opt.y or 0)
	l.Size = UDim2.new(if opt.w then 0 else 1, opt.w or 0, 0, opt.h or size * 1.25)
	l.FontFace = opt.font or Cut.Oswald
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = opt.align or Enum.TextXAlignment.Left
	l.TextYAlignment = if opt.top then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	l.TextWrapped = opt.wrap == true
	l.Text = text
	l.Parent = parent
	return l
end
-- Display caps.
Cut.head = label
-- Typewriter body.
function Cut.typed(parent: Instance?, text: string, size: number, color: Color3, o: TextOptions?): TextLabel
	local opt: TextOptions = if o then table.clone(o) else {}
	opt.font = Cut.Elite
	return label(parent, text, size, color, opt)
end

-- Paints one capital on a white sheet; tint it with ImageColor3.
local function glyph(ch: string): ImageLabel?
	local g = Glyphs[ch]
	if not g then
		return nil
	end
	local holes = g.holes or {}
	local w = g.w + 6
	local layers: { Layer } =
		{ { poly = g.cut, color = WHITE, shadow = 2.6, hole = holes[1], hole2 = holes[2], grain = 0.8 } }
	if ch == "!" then
		table.insert(layers, { poly = { 4, 73, 25, 72, 24, 98, 5, 100 }, color = WHITE, shadow = 2.6 })
	end
	return Cut.picture(nil, "glyph" .. ch, w, 108, layers, 2.5)
end

-- Paints the capitals of a phrase ahead of time so they never pop in late.
function Cut.ready(text: string)
	for ch in string.gmatch(text, "%w") do
		glyph(ch)
	end
end

-- Crooked cut-out capitals, `size` high. Returns the row; it sizes itself to the word.
-- Every child letter is an ImageLabel named "Letter".
function Cut.words(
	parent: Instance?,
	text: string,
	size: number,
	colors: { Color3 },
	seed: number?,
	wild: number?
): Frame
	local rng = Random.new(seed or #text * 31 + floor(size))
	local k = wild or 1
	local row = Instance.new("Frame")
	row.Name = "Words"
	row.BackgroundTransparency = 1
	local x = 0
	local n = 0
	for ch in string.gmatch(string.upper(text), ".") do
		local g = Glyphs[ch]
		local art = glyph(ch)
		if not g or not art then
			x += size * 0.3
			continue
		end
		n += 1
		local u = size / 100 * rng:NextNumber(1 - 0.05 * k, 1 + 0.05 * k)
		art.Name = "Letter"
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Size = UDim2.fromOffset((g.w + 6) * u, 108 * u)
		art.Position = UDim2.fromOffset(x + g.w * u / 2, size * (0.5 + rng:NextNumber(-0.05, 0.05) * k))
		art.Rotation = rng:NextNumber(-3, 3) * k
		art.ImageColor3 = colors[(n - 1) % #colors + 1]
		art.LayoutOrder = n
		art.Parent = row
		x += (g.w + 5) * u
	end
	row.Size = UDim2.fromOffset(x, size)
	row.Parent = parent
	return row
end

function Cut.icon(parent: Instance?, name: string, size: number, color: Color3, x: number?, y: number?): TextLabel
	local i = Icons.make(parent, name, size, color)
	i.Position = UDim2.fromOffset(x or 0, y or 0)
	return i
end

-- Rubber stamp: worn double border around crooked type.
function Cut.stamp(parent: Instance?, text: string, size: number, color: Color3, width: number, tilt: number?): Frame
	local h = floor(size * 1.75)
	local f = Cut.box(parent, width, h)
	f.Name = "Stamp"
	f.Rotation = tilt or -7
	local ring = Cut.picture(f, "stamp" .. width .. ":" .. h .. color:ToHex(), width, h, {
		{ poly = Cut.outline(2, 2, width - 4, h - 4, 3, 2, 0), color = color, ring = 3.4, rough = 0.8, grain = 0 },
		{ poly = Cut.outline(8, 8, width - 16, h - 16, 4, 1, 0), color = color, ring = 1.5, rough = 0.8, grain = 0 },
	}, 1.2)
	ring.Name = "Ring"
	local l = label(f, text, size, color, { align = Enum.TextXAlignment.Center, h = h })
	l.Name = "Label"
	l.TextTransparency = 0.08
	return f
end

-- Slams a stamp (or any card) onto the page.
function Cut.slam(f: GuiObject, from: number?)
	f.Visible = true
	local s = Motion.scaleOf(f)
	Motion.stop(s)
	s.Scale = from or 2.1
	Motion.spring(s, { Scale = 1 }, 7, 0.62)
end

-- A drawn key: "E", "TAB", "SHIFT".
function Cut.key(parent: Instance?, text: string, size: number): Frame
	local w = if #text > 1 then size * (0.5 + 0.36 * #text) else size
	local f = Instance.new("Frame")
	f.Name = "Key"
	f.Size = UDim2.fromOffset(w, size)
	f.BackgroundColor3 = P.ink
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, size * 0.2)
	c.Parent = f
	local top = Instance.new("TextLabel")
	top.Name = "Cap"
	top.Position = UDim2.fromOffset(size * 0.07, size * 0.05)
	top.Size = UDim2.new(1, -size * 0.14, 1, -size * 0.22)
	top.BackgroundColor3 = P.ivory
	top.BorderSizePixel = 0
	top.FontFace = Cut.Oswald
	top.TextSize = size * (if #text > 1 then 0.44 else 0.58)
	top.TextColor3 = P.ink
	top.Text = text
	top.Parent = f
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(0, size * 0.15)
	c2.Parent = top
	f.Parent = parent
	return f
end

function Cut.touch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

export type ButtonOptions = {
	text: string,
	w: number,
	h: number,
	color: Color3,
	ink: Color3?,
	size: number?,
	icon: string?,
	key: string?,
	seed: number?,
	onClick: (() -> ())?,
}
export type Button = { gui: ImageButton, label: TextLabel, set: (text: string?, enabled: boolean?) -> () }

function Cut.button(parent: Instance?, o: ButtonOptions): Button
	local b = Instance.new("ImageButton")
	b.Name = o.text
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(o.w, o.h)
	local seed = o.seed or #o.text * 3 + floor(o.w)
	local key, layers =
		scrapLayers({ w = o.w, h = o.h, color = o.color, seed = seed, jag = min(8, o.h * 0.13), shadow = 4 })
	Cut.fill(b, key, o.w, o.h, layers)
	local ink = o.ink or P.ivory
	local size = o.size or floor(o.h * 0.42)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -4, 1, -5)
	row.Parent = b
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, size * 0.35)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	if o.key and not Cut.touch() then
		Cut.key(row, o.key, size * 1.25).LayoutOrder = 1
	end
	if o.icon then
		Icons.make(row, o.icon, size * 1.1, ink).LayoutOrder = 2
	end
	local l = Instance.new("TextLabel")
	l.LayoutOrder = 3
	l.BackgroundTransparency = 1
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromOffset(0, size * 1.3)
	l.FontFace = Cut.Oswald
	l.TextSize = size
	l.TextColor3 = ink
	l.Text = o.text
	l.Parent = row
	local enabled = true
	Motion.button(b, {
		hover = 1.05,
		down = 0.93,
		onHover = function()
			if enabled then
				Sfx.play("paperHover")
				Motion.impulse(b, "Rotation", 40, 5, 0.35)
			end
		end,
		onDown = function()
			Sfx.play(if enabled then "snap" else "deny")
		end,
	})
	b.Activated:Connect(function()
		if enabled and o.onClick then
			o.onClick()
		end
	end)
	b.Parent = parent
	return {
		gui = b,
		label = l,
		set = function(text: string?, on: boolean?)
			if text then
				l.Text = text
			end
			if on ~= nil then
				enabled = on
				b.ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
				b.ImageTransparency = if on then 0 else 0.25
				l.TextTransparency = if on then 0 else 0.35
			end
		end,
	}
end

function Cut.clock(seconds: number): string
	local s = max(0, floor(seconds))
	if s >= 86400 then
		return string.format("%dd %dh", s // 86400, (s % 86400) // 3600)
	elseif s >= 3600 then
		return string.format("%dh %02dm", s // 3600, (s % 3600) // 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

return Cut
