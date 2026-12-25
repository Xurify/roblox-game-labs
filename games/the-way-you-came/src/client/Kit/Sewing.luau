--!strict
--!native
-- Sewing: everything on the screen is sewn. Three objects, three meanings:
--   name tape (white cotton)  = read me, never pressable      Sewing.tape(parent, { text, face, colour, h, size, red })
--   gold felt patch           = the one main action           Sewing.patch(parent, text, w, h) -> ImageButton
--   round coat button         = press me, a picture only      Sewing.coat(parent, icon, size, gold) -> ImageButton
-- And the small things:
--   Sewing.icon(parent, name, size, colour?)   names: Sewing.icons (pause settings again next prev trap lever hand paint
--                                              back door sound eye look caption ring thimble locket x)
--   Sewing.button(parent, size)                the gold button you collect
--   Sewing.star(parent, size, won)             felt star, or its dashed outline
--   Sewing.face(parent, name, colour, size)    Leah, Noah, Maya, Liam, "" = the player's own head shot
--   Sewing.bead(parent, size) / Sewing.dashes(parent, size)   a doll's head on the thread, and the empty place for one
--   Sewing.thread(parent) / Sewing.measure(parent, w, h)      the red thread, the yellow tape measure
--   Sewing.text(parent, text, size, colour, outline?)
-- Sizes: Sewing.px(phone, desk) gives pixels: phone sizes are for 844 x 390, desk sizes for 1080 lines.
-- Pictures are painted once (EditableImage) and shared. Until one is ready, or if the engine refuses, a flat shape in
-- the same colours stands there. Nothing in here yields. Nothing in here is ever Modal.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Paint = require(script.Parent.Paint)
local Screen = require(script.Parent.Screen)
local Motion = require(script.Parent.Motion)

local Sewing = {}

local function hex(s: string): Color3
	return Color3.fromHex(s)
end
Sewing.gold, Sewing.goldLow, Sewing.goldLight = hex("FFC94A"), hex("B9741C"), hex("FFE9A6")
Sewing.red, Sewing.redCore, Sewing.threadRed = hex("FF4B33"), hex("FF8A5C"), hex("E23A2A")
Sewing.cream, Sewing.cotton, Sewing.ink = hex("F6E8C8"), hex("FBF6EA"), hex("1F2A5A")
Sewing.navy, Sewing.dish, Sewing.navyLow, Sewing.night = hex("26306A"), hex("1C2458"), hex("10163C"), hex("0E1028")
Sewing.outline = hex("0B1030")
Sewing.font = Font.new("rbxasset://fonts/families/DenkOne.json")
Sewing.people = {
	Leah = hex("7FD6C2"),
	Noah = hex("B79BE8"),
	Maya = hex("F2EEE2"),
	Liam = hex("7FB6F2"),
} :: { [string]: Color3 }

local clamp, abs, max, min, sqrt, floor = math.clamp, math.abs, math.max, math.min, math.sqrt, math.floor

-- ---------------------------------------------------------------- sizes and input
function Sewing.scale(): number
	local v = Screen.viewport()
	if Screen.compact() then
		return clamp(v.Y / 390, 0.86, 1.3)
	end
	return clamp(v.Y / 1080, 0.67, 1.6)
end
function Sewing.px(phone: number, desk: number): number
	return floor((if Screen.compact() then phone else desk) * Sewing.scale() + 0.5)
end
function Sewing.touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
function Sewing.pad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end
-- What the key is called right now, to use something or to dance; "" on touch.
function Sewing.key(what: string?): string
	if what == "dance" then
		return if Sewing.touch() then "" elseif Sewing.pad() then "Y" else "Q"
	end
	return if Sewing.touch() then "" elseif Sewing.pad() then "X" else "E"
end
-- With a gamepad something has to be chosen before A does anything.
function Sewing.focus(b: GuiButton)
	if Sewing.pad() then
		GuiService.SelectedObject = b
	end
end

-- ---------------------------------------------------------------- drawing
type Shape = (number, number) -> number -- distance to the edge, negative inside
type Colour = Color3 | ((number, number) -> Color3)
type Layer = { d: Shape, c: Colour, a: number?, soft: number? }

local function disc(cx: number, cy: number, r: number): Shape
	return function(x, y)
		local dx, dy = x - cx, y - cy
		return sqrt(dx * dx + dy * dy) - r
	end
end
local function oval(cx: number, cy: number, rx: number, ry: number): Shape
	local r = min(rx, ry)
	return function(x, y)
		local dx, dy = (x - cx) / rx, (y - cy) / ry
		return (sqrt(dx * dx + dy * dy) - 1) * r
	end
end
local function box(x0: number, y0: number, w: number, h: number, r: number): Shape
	local cx, cy = x0 + w / 2, y0 + h / 2
	return function(x, y)
		return Paint.roundBox(x - cx, y - cy, w / 2, h / 2, r)
	end
end
local function seg(px: number, py: number, ax: number, ay: number, bx: number, by: number): number
	local vx, vy, wx, wy = bx - ax, by - ay, px - ax, py - ay
	local l = vx * vx + vy * vy
	local t = if l > 0 then clamp((wx * vx + wy * vy) / l, 0, 1) else 0
	local dx, dy = wx - vx * t, wy - vy * t
	return sqrt(dx * dx + dy * dy)
end
-- a round pen along points { x, y, x, y ... }
local function line(p: { number }, wide: number, closed: boolean?): Shape
	local n = #p
	return function(x, y)
		local d: number = math.huge
		for i = 1, n - 3, 2 do
			d = min(d, seg(x, y, p[i], p[i + 1], p[i + 2], p[i + 3]))
		end
		if closed then
			d = min(d, seg(x, y, p[n - 1], p[n], p[1], p[2]))
		end
		return d - wide / 2
	end
end
local function poly(p: { number }, grow: number?): Shape
	local n = #p // 2
	return function(x, y)
		local d: number = math.huge
		local inside = false
		local j = n
		for i = 1, n do
			local ax, ay, bx, by = p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2]
			d = min(d, seg(x, y, ax, ay, bx, by))
			if (ay > y) ~= (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax then
				inside = not inside
			end
			j = i
		end
		return (if inside then -d else d) - (grow or 0)
	end
end
-- running stitches along a line
local function dashes(p: { number }, on: number, off: number, wide: number, closed: boolean?): Shape
	local pts: { number } = table.clone(p)
	if closed then
		table.insert(pts, p[1])
		table.insert(pts, p[2])
	end
	local total = 0
	for i = 1, #pts - 3, 2 do
		total += sqrt((pts[i + 2] - pts[i]) ^ 2 + (pts[i + 3] - pts[i + 1]) ^ 2)
	end
	-- a whole number of stitches, so that a closed seam has no short one
	local n = max(1, math.round(total / (on + off)))
	local step = total / n
	on *= step / (on + off)
	local list: { { number } } = {}
	local function at(s: number): (number, number)
		for i = 1, #pts - 3, 2 do
			local l = sqrt((pts[i + 2] - pts[i]) ^ 2 + (pts[i + 3] - pts[i + 1]) ^ 2)
			if s <= l or i >= #pts - 3 then
				local t = if l > 0 then min(1, s / l) else 0
				return pts[i] + (pts[i + 2] - pts[i]) * t, pts[i + 1] + (pts[i + 3] - pts[i + 1]) * t
			end
			s -= l
		end
		return pts[1], pts[2]
	end
	for i = 0, n - 1 do
		local a = i * step
		local ax, ay = at(a)
		local mx, my = at(a + on / 2)
		local bx, by = at(a + on)
		table.insert(list, { ax, ay, mx, my })
		table.insert(list, { mx, my, bx, by })
	end
	return function(x, y)
		local d: number = math.huge
		for _, s in list do
			if abs(x - s[1]) < 14 and abs(y - s[2]) < 14 then
				d = min(d, seg(x, y, s[1], s[2], s[3], s[4]))
			end
		end
		return d - wide / 2
	end
end
local function arc(cx: number, cy: number, r: number, from: number, to: number): { number }
	local out: { number } = {}
	local n = max(4, math.ceil(abs(to - from) / 0.2))
	for i = 0, n do
		local a = from + (to - from) * i / n
		table.insert(out, cx + math.cos(a) * r)
		table.insert(out, cy + math.sin(a) * r)
	end
	return out
end
local function curve(
	out: { number },
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	x3: number,
	y3: number
)
	for i = 0, 10 do
		local t = i / 10
		local u = 1 - t
		table.insert(out, u * u * u * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3)
		table.insert(out, u * u * u * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3)
	end
end
local function moved(d: Shape, dx: number, dy: number): Shape
	return function(x, y)
		return d(x - dx, y - dy)
	end
end
local function both(a: Shape, b: Shape): Shape
	return function(x, y)
		return max(a(x, y), b(x, y))
	end
end
local function shine(cx: number, cy: number, r: number, a: Color3, b: Color3, c: Color3, mid: number): Colour
	return function(x: number, y: number): Color3
		local t = sqrt((x - cx) ^ 2 + (y - cy) ^ 2) / r
		return if t < mid then a:Lerp(b, t / mid) else b:Lerp(c, min(1, (t - mid) / (1 - mid)))
	end
end
local function felt(top: Color3, low: Color3, h: number): Colour
	return function(x: number, y: number): Color3
		local k = 1
			+ Paint.fbm(x * 0.5, y * 0.5, 3, 2) * 0.05
			+ Paint.fbm(x * 0.05, y * 0.05, 8, 2) * 0.09
			+ math.noise(x * 1.3, y * 0.3, 4) * 0.035
		local c = top:Lerp(low, clamp(y / h, 0, 1))
		return Color3.new(min(1, c.R * k), min(1, c.G * k), min(1, c.B * k))
	end
end

-- layers from the back to the front, in units; the picture is w x h units at k pixels each
local function draw(w: number, h: number, k: number, layers: { Layer }): Content?
	return Paint.image(math.ceil(w * k), math.ceil(h * k), function(px, py)
		local x, y = px / k, py / k
		local r, g, b, a = 0, 0, 0, 0
		for _, l in layers do
			local d = l.d(x, y)
			local soft = l.soft
			local cover = if soft then clamp(1 - d / soft, 0, 1) else clamp(0.5 - d * k, 0, 1)
			if cover > 0 then
				if soft then
					cover *= cover
				end
				local t = cover * (l.a or 1)
				local c = l.c
				local col = if type(c) == "function" then c(x, y) else c :: Color3
				local na = t + a * (1 - t)
				if na > 0 then
					r = (col.R * t + r * a * (1 - t)) / na
					g = (col.G * t + g * a * (1 - t)) / na
					b = (col.B * t + b * a * (1 - t)) / na
				end
				a = na
			end
		end
		return r, g, b, a
	end)
end

-- ---------------------------------------------------------------- the pictures
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local STAR = { 60, 7, 75.5, 40.5, 112, 45, 84.5, 69.5, 92, 106, 60, 87.5, 28, 106, 35.5, 69.5, 8, 45, 44.5, 40.5 }
local STAR_IN =
	{ 60, 17, 72.5, 45.5, 101.5, 49, 79.5, 68.5, 85.5, 98, 60, 83, 34.5, 98, 40.5, 68.5, 18.5, 49, 47.5, 45.5 }
local STAR_OUT = { 60, 9, 75, 41.5, 110, 46, 83.5, 69.5, 91, 104, 60, 86.5, 29, 104, 36.5, 69.5, 10, 46, 45, 41.5 }
local PI = math.pi

local function coatLayers(gold: boolean): { Layer }
	local rim = if gold
		then shine(38, 30, 80, Sewing.goldLight, Sewing.gold, hex("C77F1E"), 0.55)
		else shine(40, 28, 84, hex("46539E"), hex("2B3676"), hex("171E4C"), 0.6)
	return {
		{ d = disc(50, 54, 43), c = BLACK, a = 0.5, soft = 5 },
		{ d = disc(50, 51.5, 45), c = if gold then hex("9A5E14") else Sewing.navyLow },
		{ d = disc(50, 47.5, 45), c = rim },
		{ d = disc(50, 48.5, 33.5), c = if gold then hex("F3B63A") else Sewing.dish },
		{
			d = line(arc(50, 48.5, 33.5, -PI + 0.22, -0.22), 3),
			c = if gold then hex("A8681A") else hex("0E1438"),
			a = 0.7,
		},
		{
			d = line(arc(50, 48.5, 33.5, 0.22, PI - 0.22), 2),
			c = if gold then hex("FFF0BF") else hex("6673BE"),
			a = if gold then 0.9 else 0.7,
		},
	}
end

local ink, cotton = Sewing.ink, Sewing.cotton
-- 32 x 32 units. A white shape takes any colour from ImageColor3.
local ICONS: { [string]: () -> { Layer } } = {
	pause = function()
		return { { d = box(8, 6, 6, 20, 2.5), c = WHITE }, { d = box(18, 6, 6, 20, 2.5), c = WHITE } }
	end,
	settings = function()
		local l: { Layer } = {}
		for _, y in { 9, 16, 23 } do
			table.insert(l, { d = line({ 5, y, 27, y }, 3), c = cotton })
		end
		for _, p in { { 20, 9 }, { 11, 16 }, { 22, 23 } } do
			table.insert(l, { d = disc(p[1], p[2], 5), c = Sewing.dish })
			table.insert(l, { d = disc(p[1], p[2], 3.4), c = Sewing.gold })
		end
		return l
	end,
	again = function()
		return {
			{ d = line(arc(16, 16, 9.5, 0, 2 * PI - 0.8), 3.8), c = WHITE },
			{ d = poly({ 25.5, 2.5, 25.5, 11.5, 16.5, 11.5 }, 0.6), c = WHITE },
		}
	end,
	next = function()
		return { { d = line({ 12, 7, 21, 16, 12, 25 }, 4.4), c = WHITE } }
	end,
	prev = function()
		return { { d = line({ 20, 7, 11, 16, 20, 25 }, 4.4), c = WHITE } }
	end,
	x = function()
		return { { d = line({ 8, 8, 24, 24 }, 5), c = WHITE }, { d = line({ 24, 8, 8, 24 }, 5), c = WHITE } }
	end,
	door = function()
		return {
			{ d = box(8, 4, 16, 25, 1.5), c = WHITE },
			{ d = box(11, 7.5, 10, 7, 1), c = ink, a = 0.55 },
			{ d = box(11, 17, 10, 9, 1), c = ink, a = 0.55 },
			{ d = disc(21.6, 16, 1.5), c = Sewing.goldLow },
		}
	end,
	hand = function()
		return {
			{ d = box(9.5, 13, 14, 14.5, 5.5), c = ink },
			{ d = line({ 11.5, 16, 11.5, 8.5 }, 3.6), c = ink },
			{ d = line({ 15.6, 15, 15.6, 6 }, 3.6), c = ink },
			{ d = line({ 19.7, 15, 19.7, 7 }, 3.6), c = ink },
			{ d = line({ 22.6, 20, 27, 14.5 }, 4.2), c = ink },
		}
	end,
	trap = function()
		return {
			{ d = poly({ 4, 19.2, 9.6, 11.2, 25.6, 11.2, 28.8, 19.2, 28.8, 23.2, 4, 23.2 }, 0.6), c = ink },
			{ d = poly({ 6.8, 18.8, 11, 12.8, 24.4, 12.8, 26.6, 18.8 }), c = hex("E8BC80") },
			{ d = line({ 8.8, 18, 11.6, 13.8, 23.2, 13.8, 24.8, 18 }, 1.4, true), c = ink },
			{ d = poly({ 12.4, 15.4, 20.4, 8.6, 20.4, 15.4 }, 0.9), c = ink },
			{ d = poly({ 13.6, 14.9, 19.6, 9.9, 19.6, 14.9 }), c = hex("FFE27A") },
		}
	end,
	lever = function()
		return {
			{ d = box(6, 21, 20, 6.5, 2.2), c = ink },
			{ d = line({ 16, 21, 23, 9 }, 3.6), c = ink },
			{ d = disc(23.4, 8.4, 4.4), c = ink },
			{ d = disc(22.4, 7.4, 1.4), c = Sewing.goldLight },
		}
	end,
	dance = function()
		-- somebody with both arms up
		return {
			{ d = disc(16, 7, 3.9), c = ink },
			{ d = line({ 16, 13, 15, 20 }, 5.4), c = ink },
			{ d = line({ 16, 13.4, 8.5, 11, 5.6, 4.6 }, 3), c = ink },
			{ d = line({ 16, 13.4, 23, 12, 26.6, 6 }, 3), c = ink },
			{ d = line({ 15, 20, 10, 24, 11, 29.4 }, 3.2), c = ink },
			{ d = line({ 15, 20, 21.6, 22, 20.6, 28.6 }, 3.2), c = ink },
		}
	end,
	paint = function()
		return {
			{ d = line({ 25.5, 5.5, 16.5, 15.5 }, 4), c = cotton },
			{ d = line({ 17.5, 14.5, 14.5, 17.5 }, 6), c = Sewing.gold },
			{ d = oval(10.6, 21.8, 6, 5), c = cotton },
			{ d = poly({ 6.5, 20, 4, 28, 13, 26 }, 0.8), c = cotton },
		}
	end,
	sound = function()
		return {
			{ d = poly({ 5, 12.5, 10, 12.5, 17, 6.5, 17, 25.5, 10, 19.5, 5, 19.5 }, 1), c = WHITE },
			{ d = line(arc(16.5, 16, 6.6, -0.8, 0.8), 2.6), c = WHITE },
			{ d = line(arc(16.5, 16, 11, -0.8, 0.8), 2.6), c = WHITE },
		}
	end,
	look = function()
		return {
			{ d = line({ 5, 16, 27, 16 }, 3), c = WHITE },
			{ d = poly({ 2.6, 16, 8.6, 10.8, 8.6, 21.2 }, 0.8), c = WHITE },
			{ d = poly({ 29.4, 16, 23.4, 10.8, 23.4, 21.2 }, 0.8), c = WHITE },
		}
	end,
	caption = function()
		return {
			{ d = box(4, 7, 24, 18, 4), c = WHITE },
			{ d = line({ 8.5, 14, 23.5, 14 }, 2.4), c = ink },
			{ d = line({ 8.5, 19.5, 17.5, 19.5 }, 2.4), c = ink },
		}
	end,
	-- treasure, white so that it can be gold or grey
	ring = function()
		local ring = disc(16, 20, 8.5)
		return {
			{
				d = function(x, y)
					return abs(ring(x, y)) - 1.8
				end,
				c = WHITE,
			},
			{ d = poly({ 10.5, 4.5, 21.5, 4.5, 24.5, 9, 16, 15.5, 7.5, 9 }), c = WHITE },
		}
	end,
	thimble = function()
		local p = {}
		curve(p, 10, 7, 11, 3, 21, 3, 22, 7)
		curve(p, 25, 24, 22, 27.5, 10, 27.5, 7, 24)
		local l: { Layer } = { { d = poly(p), c = WHITE } }
		for _, q in { { 13, 10 }, { 19, 10 }, { 16, 14 }, { 11.5, 17.5 }, { 20.5, 17.5 }, { 16, 20.5 } } do
			table.insert(l, { d = disc(q[1], q[2], 1.3), c = Sewing.outline, a = 0.45 })
		end
		return l
	end,
	locket = function()
		local p = {}
		curve(p, 16, 28, 5, 20, 4, 15.5, 4.5, 12.5)
		curve(p, 4.5, 12.5, 5.5, 7, 13, 6, 16, 11)
		curve(p, 16, 11, 19, 6, 26.5, 7, 27.5, 12.5)
		curve(p, 27.5, 12.5, 28, 15.5, 27, 20, 16, 28)
		local top = disc(16, 5, 2.6)
		return {
			{ d = poly(p), c = WHITE },
			{
				d = function(x, y)
					return abs(top(x, y)) - 1
				end,
				c = WHITE,
			},
		}
	end,
}
Sewing.icons = {} :: { string }
for name in ICONS do
	table.insert(Sewing.icons, name)
end

local SKIN: { [string]: Color3 } = {
	Leah = hex("F3C9A0"),
	Noah = hex("9A6644"),
	Maya = hex("F0C19A"),
	Liam = hex("FAD7B4"),
}
local HAIR: { [string]: Color3 } = {
	Leah = hex("6A3B22"),
	Noah = hex("2A1B1A"),
	Maya = hex("23202E"),
	Liam = hex("D9783A"),
}
Sewing.skin, Sewing.hair = SKIN, HAIR

-- 64 x 64 units, a child in its own colour on a navy disc
local function faceLayers(name: string, colour: Color3): { Layer }
	local skin, hair = SKIN[name] or hex("EBBE94"), HAIR[name] or hex("4A2E22")
	local dark = colour:Lerp(ink, 0.35)
	local round = disc(32, 32, 31)
	local coat = {}
	curve(coat, 13, 62, 13, 49, 21, 45, 32, 45)
	curve(coat, 32, 45, 43, 45, 51, 49, 51, 62)
	local cap = {}
	curve(cap, 15.5, 31, 15.5, 18, 22.5, 11.5, 32, 11.5)
	curve(cap, 32, 11.5, 41.5, 11.5, 48.5, 18, 48.5, 31)
	table.insert(cap, 32)
	table.insert(cap, 28.2)
	local l: { Layer } = {
		{ d = round, c = hex("2A3A86") },
		{ d = both(poly(coat), round), c = colour },
	}
	local function add(d: Shape, c: Colour, a: number?)
		table.insert(l, { d = d, c = c, a = a })
	end
	if name == "Noah" then
		add(oval(17, 35, 3, 5), skin)
		add(oval(47, 35, 3, 5), skin)
		add(oval(32, 30, 17, 14), hair)
	elseif name == "Maya" then
		add(box(13.5, 20, 37, 32, 12), hair)
	elseif name == "Liam" then
		for _, p in { { 16, 30 }, { 14.5, 36 }, { 48, 30 }, { 49.5, 36 }, { 20, 24 }, { 44, 24 } } do
			add(disc(p[1], p[2], 5), hair)
		end
	else
		add(oval(16.5, 43, 4.6, 11), hair)
		add(oval(47.5, 43, 4.6, 11), hair)
	end
	add(oval(32, 34.5, 16, 15.5), skin)
	if name == "Noah" then
		-- a bowler
		add(box(20.5, 6, 23, 19, 10), colour)
		add(box(20.5, 18.5, 23, 5, 0.5), dark)
		add(oval(32, 24.4, 20.5, 3.4), colour)
	elseif name == "Maya" then
		-- a fringe and a white hood
		local f = {}
		curve(f, 16.5, 31, 18, 18, 46, 18, 47.5, 31)
		curve(f, 47.5, 31, 42, 26.5, 22, 26.5, 16.5, 31)
		add(poly(f), hair)
		add(line(arc(32, 31, 18.6, -PI - 0.35, 0.35), 6.4), colour)
		add(line(arc(32, 31, 15.4, -PI - 0.3, 0.3), 1.4), dark, 0.45)
	elseif name == "Liam" then
		-- a folded paper boat
		add(poly({ 13.5, 25.5, 20, 13, 44, 13, 50.5, 25.5 }, 1), colour)
		add(poly({ 23, 14, 32, 2.5, 41, 14 }, 1), colour)
		add(poly({ 13.5, 25.5, 32, 11, 50.5, 25.5 }, 1), colour:Lerp(WHITE, 0.45))
		add(line({ 32, 11.5, 32, 25.5 }, 1), dark, 0.5)
	else
		add(poly(cap), colour)
		local band = {}
		curve(band, 14.5, 31.5, 24.5, 26.5, 39.5, 26.5, 49.5, 31.5)
		curve(band, 48.9, 36, 38.9, 31.5, 25.1, 31.5, 15.1, 36)
		add(poly(band, 0.4), cotton)
		add(disc(32, 10, 5), cotton)
	end
	add(disc(26, 38.5, 2.3), ink)
	add(disc(38, 38.5, 2.3), ink)
	local mouth = {}
	curve(mouth, 27.5, 44, 30, 46.4, 34, 46.4, 36.5, 44)
	add(line(mouth, 2), hex("9A4A34"))
	add(disc(21.5, 42, 2.6), hex("F09C86"), 0.6)
	add(disc(42.5, 42, 2.6), hex("F09C86"), 0.6)
	return l
end

local function woodFace(): { Layer }
	local lids = {}
	curve(lids, 11, 19.5, 12.5, 23, 16, 23, 17.5, 19.5)
	local lids2 = {}
	curve(lids2, 22.5, 19.5, 24, 23, 27.5, 23, 29, 19.5)
	local mouth = {}
	curve(mouth, 17, 27.5, 18.5, 28.9, 21.5, 28.9, 23, 27.5)
	local hair = {}
	curve(hair, 5.6, 19, 5, 3, 35, 3, 34.4, 19)
	curve(hair, 34.4, 19, 30, 12.5, 26, 11.5, 24, 9.5)
	curve(hair, 24, 9.5, 18, 14, 10, 13.5, 5.6, 19)
	local grain = function(x: number, y: number): Color3
		local k = 1 + math.noise(x * 0.35, y * 0.06, 2) * 0.16
		local c = hex("D9A56C"):Lerp(hex("A9713F"), clamp((x + y - 14) / 34, 0, 1))
		return Color3.new(c.R * k, c.G * k, c.B * k)
	end
	return {
		{ d = disc(20, 22.5, 17.5), c = BLACK, a = 0.55, soft = 2.5 },
		{ d = disc(20, 20, 19), c = hex("5E3719") },
		{ d = disc(20, 19.6, 17.6), c = shine(12, 10, 32, hex("E9BC85"), hex("C08A53"), hex("8E5A31"), 0.5) },
		{ d = disc(20, 20, 14.8), c = grain },
		{ d = both(poly(hair), disc(20, 20, 14.8)), c = hex("5A2C1A") },
		{ d = line(lids, 1.7), c = hex("2A1712") },
		{ d = line(lids2, 1.7), c = hex("2A1712") },
		{ d = disc(11.8, 25.4, 2.2), c = hex("D8553C"), a = 0.55 },
		{ d = disc(28.2, 25.4, 2.2), c = hex("D8553C"), a = 0.55 },
		{ d = line(mouth, 1.4), c = hex("6B2A1C") },
		{ d = line(arc(20, 20, 14.8, 0, 2 * PI), 1.4), c = hex("5E3719") },
	}
end

local jobs: { [string]: () -> Content? } = {
	coat = function()
		return draw(100, 100, 1.6, coatLayers(false))
	end,
	coatGold = function()
		return draw(100, 100, 1.6, coatLayers(true))
	end,
	button = function()
		return draw(48, 48, 2.6, {
			{ d = disc(24, 26, 20), c = Sewing.outline, a = 0.5, soft = 2 },
			{ d = disc(24, 24, 21.5), c = hex("9A5E14") },
			{ d = disc(24, 23, 21), c = shine(18, 14, 41, Sewing.goldLight, Sewing.gold, hex("C77F1E"), 0.55) },
			{ d = line(arc(24, 23, 14.5, 0, 2 * PI), 2), c = Sewing.goldLow, a = 0.75 },
			{ d = disc(19.4, 18.4, 2.7), c = hex("7A4510") },
			{ d = disc(28.6, 18.4, 2.7), c = hex("7A4510") },
			{ d = disc(19.4, 27.6, 2.7), c = hex("7A4510") },
			{ d = disc(28.6, 27.6, 2.7), c = hex("7A4510") },
			{ d = line({ 19.4, 18.4, 19.4, 27.6 }, 2.8), c = ink },
			{ d = line({ 28.6, 18.4, 28.6, 27.6 }, 2.8), c = ink },
		})
	end,
	star = function()
		return draw(124, 124, 1.8, {
			{ d = moved(poly(STAR, 4), 2, 10), c = Sewing.outline, a = 0.6, soft = 5 },
			{ d = moved(poly(STAR, 4.5), 2, 6.5), c = Sewing.goldLow },
			{ d = moved(poly(STAR, 4.5), 2, 2), c = felt(hex("FFD25C"), hex("F2B63A"), 110) },
			{ d = moved(dashes(STAR_IN, 7, 5, 3.4, true), 2, 2), c = cotton },
		})
	end,
	starOut = function()
		return draw(124, 124, 1.6, {
			{ d = moved(poly(STAR_OUT), 2, 2), c = Sewing.outline, a = 0.35 },
			{ d = moved(poly(STAR_OUT), 2, 2), c = cotton, a = 0.07 },
			{ d = moved(dashes(STAR_OUT, 8, 7, 3.6, true), 2, 2), c = cotton, a = 0.72 },
		})
	end,
	bead = function()
		return draw(40, 42, 3.4, woodFace())
	end,
	beadBack = function() -- behind a picture of your own doll's head
		return draw(40, 42, 3.4, {
			{ d = disc(20, 22.5, 17.5), c = BLACK, a = 0.55, soft = 2.5 },
			{ d = disc(20, 20, 19), c = hex("5E3719") },
			{ d = disc(20, 19.6, 17), c = shine(14, 11, 34, hex("F6E3BE"), hex("DDB98A"), hex("B08455"), 0.55) },
		})
	end,
	beadLids = function() -- the shut eyes and the mouth, strong enough to be read when they are tiny
		local lids, lids2, mouth = {}, {}, {}
		curve(lids, 10, 19, 11.5, 23.5, 16, 23.5, 17.5, 19)
		curve(lids2, 22.5, 19, 24, 23.5, 28.5, 23.5, 30, 19)
		curve(mouth, 16.5, 29.5, 18.5, 31.4, 21.5, 31.4, 23.5, 29.5)
		return draw(40, 42, 3.4, {
			{ d = line(lids, 2.3), c = hex("2A1712") },
			{ d = line(lids2, 2.3), c = hex("2A1712") },
			{ d = line(mouth, 1.9), c = hex("6B2A1C") },
		})
	end,
	ringed = function() -- the empty place for the next doll
		return draw(40, 40, 3.2, {
			{ d = disc(20, 20, 17), c = Sewing.outline, a = 0.6 },
			{ d = dashes(arc(20, 20, 17, 0, 2 * PI), 5, 4, 2.4, true), c = cotton, a = 0.95 },
		})
	end,
	halfLeft = function()
		return draw(40, 42, 3, {
			{
				d = both(disc(20, 20, 19), poly({ -9, -9, 22, -9, 17, 8, 23, 18, 17, 30, 21, 50, -9, 50 })),
				c = hex("5E3719"),
			},
			{
				d = both(disc(20, 20, 17), poly({ -9, -9, 20, -9, 15, 8, 21, 18, 15, 30, 19, 50, -9, 50 })),
				c = hex("D9A56C"),
			},
		})
	end,
	halfRight = function()
		return draw(40, 42, 3, {
			{
				d = both(disc(20, 20, 19), poly({ 49, -9, 22, -9, 17, 8, 23, 18, 17, 30, 21, 50, 49, 50 })),
				c = hex("5E3719"),
			},
			{
				d = both(disc(20, 20, 17), poly({ 49, -9, 24, -9, 19, 8, 25, 18, 19, 30, 23, 50, 49, 50 })),
				c = hex("BE8650"),
			},
		})
	end,
	thread = function() -- 0 at the ends, flat in the middle; stretched to fit the beads
		local p, q = {}, {}
		for i = 0, 40 do
			local t = i / 40
			table.insert(p, 6 + t * 388)
			table.insert(p, 5 + 40 * Sewing.sag(t))
			table.insert(q, 6 + t * 388)
			table.insert(q, 7.5 + 40 * Sewing.sag(t))
		end
		return draw(400, 56, 1.5, {
			{ d = line(q, 4), c = Sewing.outline, a = 0.5 },
			{ d = line(p, 3.4), c = Sewing.threadRed },
		})
	end,
	measure = function()
		local l: { Layer } = {
			{ d = box(0, 0, 258, 46, 1), c = felt(hex("FFDD70"), hex("F8CB4C"), 46) },
		}
		for i = 0, 19 do
			local x = 12 + i * 12
			table.insert(l, { d = line({ x, 45.5, x, if i % 4 == 0 then 36 else 40 }, 1.8), c = ink })
		end
		return draw(258, 46, 1.9, l)
	end,
	hoop = function()
		local round = disc(32, 32, 26)
		return draw(64, 64, 2, {
			{
				d = function(x, y)
					return abs(round(x, y)) - 3.4
				end,
				c = WHITE,
			},
		})
	end,
	weave = function() -- a tile
		return Paint.image(48, 48, function(x, y)
			local a = math.sin(x * PI / 1.5) * math.sin(y * PI / 1.5)
			local k = 0.5 + a * 0.5
			return 0.45, 0.4, 0.3, k * 0.07 + (if (x // 3 + y // 3) % 2 == 0 then 0.025 else 0)
		end)
	end,
	shadow = function()
		return Paint.image(64, 64, function(x, y)
			local d = Paint.roundBox(x - 32, y - 32, 18, 18, 4)
			local s = clamp(1 - d / 13, 0, 1)
			return 0, 0, 0, s * s * 0.55
		end)
	end,
	glow = function()
		return Paint.image(64, 64, function(x, y)
			local d = sqrt((x - 32) ^ 2 + (y - 32) ^ 2) / 32
			local s = clamp(1 - d, 0, 1)
			return 1, 1, 1, s * s * (3 - 2 * s)
		end)
	end,
}

local made: { [string]: Content } = {}
local waiting: { [string]: { (Content?) -> () } } = {}
local queue: { string } = {}
local busy = false
-- One picture after the other, so that a screen full of new things does not hold up a frame.
local function work()
	busy = true
	while #queue > 0 do
		local key = table.remove(queue, 1) :: string
		local ok, c = pcall(jobs[key])
		local got = if ok then c else nil
		if not ok then
			warn("[Sewing] " .. key .. ": " .. tostring(c))
		end
		if got then
			made[key] = got
		end
		local list = waiting[key] or {}
		waiting[key] = nil
		for _, f in list do
			f(got)
		end
	end
	busy = false
end
local function want(key: string, fn: (Content?) -> ())
	if made[key] then
		fn(made[key])
		return
	end
	local list = waiting[key]
	if list then
		table.insert(list, fn)
		return
	end
	waiting[key] = { fn }
	table.insert(queue, key)
	if not busy then
		task.spawn(work)
	end
end

-- Paints the usual things while nobody is looking. Call it once at the start.
function Sewing.load()
	for _, k in
		{
			"weave",
			"shadow",
			"coat",
			"coatGold",
			"button",
			"thread",
			"ringed",
			"bead",
			"measure",
			"star",
			"starOut",
			"glow",
		}
	do
		want(k, function() end)
	end
	for _, k in { "pause", "settings", "again", "trap", "lever", "hand", "dance", "ring", "thimble", "locket" } do
		Sewing.need(k)
	end
	for name, colour in Sewing.people do
		Sewing.setFace(Instance.new("ImageLabel"), name, colour)
	end
end
function Sewing.need(icon: string)
	local key = "icon_" .. icon
	if ICONS[icon] and not jobs[key] then
		jobs[key] = function()
			return draw(32, 32, 3, ICONS[icon]())
		end
	end
	if jobs[key] then
		want(key, function() end)
	end
end

-- how far the thread hangs at t, 0 to 1
function Sewing.sag(t: number): number
	return 1 - abs(2 * t - 1) ^ 3.2
end

-- ---------------------------------------------------------------- putting them on the screen
type Flat = { c: Color3, r: number?, edge: Color3?, t: number? }
local function flat(o: any, f: Flat)
	o.BackgroundColor3 = f.c
	o.BackgroundTransparency = f.t or 0
	local c = Instance.new("UICorner")
	c.Name = "FlatCorner"
	c.CornerRadius = UDim.new(f.r or 0.5, 0)
	c.Parent = o
	if f.edge then
		local s = Instance.new("UIStroke")
		s.Name = "FlatEdge"
		s.Color = f.edge
		s.Thickness = 3
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = o
	end
end
local function skin(o: ImageLabel | ImageButton, key: string, f: Flat?)
	local any = o :: any
	any.BorderSizePixel = 0
	any.BackgroundTransparency = 1
	any:SetAttribute("Skin", key)
	if not made[key] and f and not any:FindFirstChild("FlatCorner") then
		flat(any, f)
	end
	want(key, function(c)
		if not c or any:GetAttribute("Skin") ~= key then
			return
		end
		any.ImageContent = c
		any.BackgroundTransparency = 1
		for _, n in { "FlatCorner", "FlatEdge", "FlatSign" } do
			local x = any:FindFirstChild(n)
			if x then
				x:Destroy()
			end
		end
	end)
end

-- What a press, a star or a count sounds like: the game sets this once. Cues: press, tape, star, count, stitch, cross,
-- page, open, close.
Sewing.sound = function(_cue: string) end

local function image(parent: Instance?, name: string, w: number, h: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.Size = UDim2.fromOffset(w, h)
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	i.Parent = parent
	return i
end
Sewing.image = image

function Sewing.frame(parent: Instance?, name: string, size: UDim2, position: UDim2?, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = position or UDim2.new()
	f.AnchorPoint = anchor or Vector2.zero
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function Sewing.text(parent: Instance?, text: string, size: number, colour: Color3?, outline: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.BackgroundTransparency = 1
	l.FontFace = Sewing.font
	l.TextSize = min(100, size * 1.24) -- sizes are given by the letter, Roblox measures by the line
	l.TextColor3 = colour or cotton
	l.Text = text
	l.TextWrapped = false
	l.Size = UDim2.fromScale(1, 1)
	if outline then
		local s = Instance.new("UIStroke")
		s.Color = Sewing.outline
		s.Thickness = max(1.5, size * 0.065)
		s.Transparency = 0.1
		s.Parent = l
	end
	l.Parent = parent
	return l
end

-- Roblox stops at 100: above that the label is made smaller and scaled up. Call it after setting Size.
function Sewing.big(l: TextLabel, size: number)
	local k = size * 1.24 / 100
	if k > 1 then
		l.Size = UDim2.new(l.Size.X.Scale / k, l.Size.X.Offset / k, l.Size.Y.Scale / k, l.Size.Y.Offset / k)
		local s = Instance.new("UIScale")
		s.Scale = k
		s.Parent = l
	end
end

local SIGNS = { pause = "II", again = "R", next = ">", prev = "<", settings = "=", x = "x", back = "<" }
function Sewing.icon(parent: Instance?, name: string, size: number, colour: Color3?): ImageLabel
	local i = image(parent, "Icon", size, size)
	i.ImageColor3 = colour or WHITE
	Sewing.setIcon(i, name)
	return i
end
function Sewing.setIcon(i: ImageLabel, name: string)
	local key = "icon_" .. name
	Sewing.need(name)
	if jobs[key] then
		if not made[key] and SIGNS[name] and not i:FindFirstChild("FlatSign") then
			local t = Sewing.text(i, SIGNS[name], i.Size.Y.Offset * 0.8)
			t.Name = "FlatSign"
		end
		skin(i, key)
	end
end

function Sewing.button(parent: Instance?, size: number): ImageLabel
	local i = image(parent, "Button", size, size)
	skin(i, "button", { c = Sewing.gold, edge = Sewing.goldLow })
	return i
end
function Sewing.star(parent: Instance?, size: number, won: boolean): ImageLabel
	local i = image(parent, "Star", size, size)
	skin(i, if won then "star" else "starOut")
	return i
end
function Sewing.setStar(i: ImageLabel, won: boolean)
	skin(i, if won then "star" else "starOut")
end
function Sewing.bead(parent: Instance?, size: number): ImageLabel
	local i = image(parent, "Bead", size, size * 42 / 40)
	skin(i, "bead", { c = hex("C08A53"), edge = hex("5E3719") })
	return i
end
-- The plain disc behind a picture of a real head, and the shut eyes that go over it.
function Sewing.asBack(i: ImageLabel)
	skin(i, "beadBack", { c = Color3.fromHex("DDB98A") })
end
function Sewing.lids(parent: Instance?, size: number): ImageLabel
	local i = image(parent, "Lids", size, size * 1.05)
	skin(i, "beadLids")
	return i
end
function Sewing.halves(parent: Instance?, size: number): (ImageLabel, ImageLabel)
	local a, b = image(parent, "HalfA", size, size * 42 / 40), image(parent, "HalfB", size, size * 42 / 40)
	skin(a, "halfLeft")
	skin(b, "halfRight")
	return a, b
end
function Sewing.dashes(parent: Instance?, size: number): ImageLabel
	local i = image(parent, "Next", size, size)
	skin(i, "ringed", { c = Sewing.outline, t = 0.4, edge = cotton })
	return i
end
function Sewing.thread(parent: Instance?): ImageLabel
	local i = image(parent, "Thread", 100, 40)
	skin(i, "thread")
	return i
end
function Sewing.measure(parent: Instance?, w: number, h: number): ImageLabel
	local i = image(parent, "Measure", w, h)
	skin(i, "measure", { c = hex("FFD65C"), r = 0.04 })
	return i
end
function Sewing.glow(parent: Instance?, colour: Color3): ImageLabel
	local i = image(parent, "Glow", 100, 100)
	i.ImageColor3 = colour
	skin(i, "glow")
	return i
end
function Sewing.hoop(parent: Instance?, colour: Color3): ImageLabel
	local i = image(parent, "Hoop", 100, 100)
	i.ImageColor3 = colour
	skin(i, "hoop")
	return i
end
function Sewing.shadow(parent: Instance?, spread: number, drop: number): ImageLabel
	local i = image(parent, "Shadow", 0, 0)
	i.Size = UDim2.new(1, spread * 2, 1, spread * 2)
	i.Position = UDim2.fromOffset(-spread, -spread + drop)
	i.ZIndex = -1
	i.ScaleType = Enum.ScaleType.Slice
	i.SliceCenter = Rect.new(26, 26, 38, 38)
	i.SliceScale = max(0.2, spread / 14)
	skin(i, "shadow")
	return i
end

function Sewing.face(parent: Instance?, name: string, colour: Color3, size: number): ImageLabel
	local i = image(parent, "Face", size, size)
	Sewing.setFace(i, name, colour)
	return i
end
function Sewing.setFace(i: ImageLabel, name: string, colour: Color3)
	local old = i:FindFirstChild("Shot")
	if old then
		old:Destroy()
	end
	if name == "" then
		-- the fifth one is you
		i.ImageContent = Content.none
		i:SetAttribute("Skin", "shot")
		flat(i, { c = hex("2A3A86") })
		local s = image(i, "Shot", 0, 0)
		s.Size = UDim2.fromScale(1, 1)
		s.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", max(1, Players.LocalPlayer.UserId))
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = s
		return
	end
	local key = "face_" .. name .. "_" .. colour:ToHex()
	if not jobs[key] then
		jobs[key] = function()
			return draw(64, 64, 2.4, faceLayers(name, colour))
		end
	end
	skin(i, key, { c = colour, edge = hex("2A3A86") })
end

-- ---------------------------------------------------------------- tape
export type Tape = {
	root: Frame, -- move and turn this one
	label: TextLabel,
	face: ImageLabel?,
	h: number,
	set: (string) -> (),
}
export type TapeOptions = {
	text: string,
	h: number,
	size: number,
	face: string?, -- a person's name, "" for the player
	colour: Color3?, -- that person's colour
	red: boolean?,
	width: number?, -- fixed width; without it the tape is as long as its words
}
function Sewing.tape(parent: Instance?, o: TapeOptions): Tape
	local h = o.h
	local base = if o.red then Sewing.red else cotton
	local root = Sewing.frame(parent, "Tape", UDim2.fromOffset(o.width or 100, h))
	Sewing.shadow(root, h * 0.2, h * 0.1)
	local low = Sewing.frame(root, "Under", UDim2.fromScale(1, 1), UDim2.fromOffset(0, max(2, h * 0.04)))
	low.BackgroundTransparency = 0
	low.BackgroundColor3 = if o.red then hex("B52A1C") else hex("C9BD9E")
	local body = Sewing.frame(root, "Cloth", UDim2.fromScale(1, 1))
	body.BackgroundTransparency = 0
	body.BackgroundColor3 = base
	for _, f in { low, body } do
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, max(2, h * 0.06))
		c.Parent = f
	end
	local weave = image(body, "Weave", 0, 0)
	weave.Size = UDim2.fromScale(1, 1)
	weave.ScaleType = Enum.ScaleType.Tile
	weave.TileSize = UDim2.fromOffset(48, 48)
	skin(weave, "weave")
	-- the stitches that hold a label at both ends
	local n = max(4, math.round(h / 10))
	for i = 0, n - 1 do
		for side = 0, 1 do
			local s = Sewing.frame(
				body,
				"Stitch",
				UDim2.new(0, max(2, h * 0.045), 0.56 / n, 0),
				UDim2.new(side, (if side == 0 then 1 else -1) * h * 0.15, 0.1 + 0.8 * (i + 0.5) / n, 0),
				Vector2.new(0.5, 0.5)
			)
			s.BackgroundTransparency = 0.15
			s.BackgroundColor3 = ink
		end
	end
	local face: ImageLabel? = nil
	local gap = h * 0.32
	if o.face then
		local f = Sewing.face(body, o.face, o.colour or cotton, math.round(h * 0.8))
		f.AnchorPoint = Vector2.new(0, 0.5)
		f.Position = UDim2.new(0, gap, 0.5, 0)
		face = f
	end
	local label = Sewing.text(body, "", o.size, ink)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromScale(0, 1)
	local before = if face then gap + h * 0.8 + h * 0.18 else gap * 1.35
	local after = gap * 1.35
	label.Position = UDim2.fromOffset(before, 0)
	local function fit()
		local wide = label.TextBounds.X
		if o.width then
			-- both together in the middle
			local all = wide + (if face then h * 0.98 else 0)
			local left = (o.width - all) / 2
			if face then
				face.Position = UDim2.new(0, left, 0.5, 0)
			end
			label.Position = UDim2.fromOffset(left + (if face then h * 0.98 else 0), 0)
		else
			root.Size = UDim2.fromOffset(before + wide + after, h)
		end
	end
	label:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	local tape: Tape = {
		root = root,
		label = label,
		face = face,
		h = h,
		set = function(t: string)
			label.Text = t
			fit()
		end,
	}
	tape.set(o.text)
	return tape
end

-- ---------------------------------------------------------------- patch and coat button
local function press(b: ImageButton)
	b.AutoButtonColor = false
	Motion.button(b, {
		down = 0.94,
		hover = 1.04,
		onDown = function()
			Sewing.sound("press")
		end,
	})
end

local function seamOf(wide: number): { number }
	local seam: { number } = {}
	local i, r = 8, 13
	for _, c in
		{
			{ i + r, i + r, -PI, -PI / 2 },
			{ wide - i - r, i + r, -PI / 2, 0 },
			{ wide - i - r, 84 - i - r, 0, PI / 2 },
			{ i + r, 84 - i - r, PI / 2, PI },
		}
	do
		for _, v in arc(c[1], c[2], r, c[3], c[4]) do
			table.insert(seam, v)
		end
	end
	return seam
end

-- The stitches of a patch as a clock: fill(0 to 1) sews them in navy from left to right.
function Sewing.timer(b: ImageButton): (number) -> ()
	local w, h = b.Size.X.Offset, b.Size.Y.Offset
	local wide = math.round(w / h * 84 / 4) * 4
	local key = "seam_" .. wide
	if not jobs[key] then
		jobs[key] = function()
			return draw(wide, 84, 1.5, { { d = dashes(seamOf(wide), 11, 8, 4, true), c = ink } })
		end
	end
	local clip = Sewing.frame(b, "Timer", UDim2.fromScale(0, 1))
	clip.ClipsDescendants = true
	clip.ZIndex = 3
	local i = image(clip, "Seam", w, h)
	skin(i, key)
	return function(k)
		clip.Size = UDim2.fromScale(clamp(k, 0, 1), 1)
	end
end

function Sewing.patch(parent: Instance?, text: string, w: number, h: number): ImageButton
	local b = Instance.new("ImageButton")
	b.Name = "Patch"
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundTransparency = 1
	b.Parent = parent
	-- drawn as wide as it is shown, so that the stitches are never stretched
	local wide = math.round(w / h * 84 / 4) * 4
	local key = "patch_" .. wide
	if not jobs[key] then
		jobs[key] = function()
			local seam = seamOf(wide)
			local o = 12
			local plate = box(o, o, wide, 84, 20)
			local lip = box(o + 1.5, o + 1.5, wide - 3, 81, 18.5)
			return draw(wide + o * 2, 84 + o * 2 + 6, 1.5, {
				{ d = moved(plate, 0, 9), c = BLACK, a = 0.5, soft = 10 },
				{ d = moved(plate, 0, 6), c = Sewing.goldLow },
				{ d = plate, c = hex("FFE9AD") },
				{ d = moved(lip, 0, 1), c = felt(hex("FFCE55"), hex("F2B93E"), 100) },
				{ d = moved(dashes(seam, 11, 8, 3, true), o, o), c = hex("FFF6D6") },
			})
		end
	end
	local k = h / 84
	local pic = image(b, "Felt", 0, 0)
	pic.Size = UDim2.fromOffset((wide + 24) * w / wide, 114 * k)
	pic.Position = UDim2.fromOffset(-12 * w / wide, -12 * k)
	if not made[key] then
		-- until it is painted: a flat patch in the right place
		b.BackgroundColor3 = Sewing.gold
		b.BackgroundTransparency = 0
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 20 * k)
		c.Parent = b
		local s = Instance.new("UIStroke")
		s.Color = Sewing.goldLow
		s.Thickness = 3
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = b
		want(key, function(got)
			if got then
				b.BackgroundTransparency = 1
				s:Destroy()
			end
		end)
	end
	skin(pic, key)
	local l = Sewing.text(b, text, math.round(h * 0.595), ink)
	l.Name = "Label"
	l.Position = UDim2.fromScale(0, -0.015)
	Sewing.big(l, h * 0.595)
	press(b)
	return b
end

-- A sheet of navy felt with a cream seam, to lay rows on.
function Sewing.felt(parent: Instance?, w: number, h: number): ImageLabel
	local key = "felt_" .. math.round(w / 8) .. "_" .. math.round(h / 8)
	local k = min(1, 420 / w)
	if not jobs[key] then
		jobs[key] = function()
			local seam = {}
			local i, r = 14, 16
			for _, c in
				{
					{ i + r, i + r, -PI, -PI / 2 },
					{ w - i - r, i + r, -PI / 2, 0 },
					{ w - i - r, h - i - r, 0, PI / 2 },
					{ i + r, h - i - r, PI / 2, PI },
				}
			do
				for _, v in arc(c[1], c[2], r, c[3], c[4]) do
					table.insert(seam, v)
				end
			end
			return draw(w, h, k, {
				{ d = box(1, 1, w - 2, h - 2, 26), c = Sewing.navyLow },
				{ d = box(3, 2, w - 6, h - 8, 25), c = felt(hex("2A3574"), hex("20295C"), h) },
				{ d = dashes(seam, 13, 9, 2.6, true), c = hex("8E9AD6"), a = 0.8 },
			})
		end
	end
	local i = image(parent, "Sheet", w, h)
	skin(i, key, { c = hex("242E68"), r = 0.06, edge = Sewing.navyLow })
	return i
end

function Sewing.coat(parent: Instance?, icon: string, size: number, gold: boolean?): ImageButton
	local b = Instance.new("ImageButton")
	b.Name = "Coat"
	b.Size = UDim2.fromOffset(size, size)
	b.Parent = parent
	local i = image(b, "Icon", math.round(size * 0.46), math.round(size * 0.46))
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.fromScale(0.5, 0.485)
	Sewing.setCoat(b, icon, gold)
	press(b)
	return b
end
-- icon: a name from Sewing.icons, or a single letter
function Sewing.setCoat(b: ImageButton, icon: string, gold: boolean?)
	skin(b, if gold then "coatGold" else "coat", {
		c = if gold then Sewing.gold else Sewing.dish,
		edge = if gold then Sewing.goldLow else Sewing.navy,
	})
	local i = b:FindFirstChild("Icon") :: ImageLabel
	local old = b:FindFirstChild("Letter")
	if old then
		old:Destroy()
	end
	i.Visible = ICONS[icon] ~= nil
	if ICONS[icon] then
		local own = icon == "trap" or icon == "lever" or icon == "hand" or icon == "dance" -- drawn in navy, for gold buttons
		local s = b.Size.X.Offset * (if own then 0.6 else 0.46)
		i.Size = UDim2.fromOffset(s, s)
		i.ImageColor3 = if gold and not own then ink else WHITE
		Sewing.setIcon(i, icon)
	elseif icon ~= "" then
		local t = Sewing.text(b, icon, math.round(b.Size.X.Offset * 0.48), if gold then ink else cotton)
		t.Name = "Letter"
		t.Position = UDim2.fromScale(0, -0.02)
	end
end

-- Whose shirt: a steady colour for every player, for pegs and prints. set() overrides it.
local SHIRTS = { hex("2E8FC8"), hex("4FA36B"), hex("8E6BD0"), hex("D98BB4"), hex("5B6BC8"), hex("3FA7A0") }
local shirts: { [number]: Color3 } = {}
function Sewing.shirt(owner: number): Color3
	return shirts[owner] or SHIRTS[owner % #SHIRTS + 1]
end
function Sewing.setShirt(owner: number, colour: Color3)
	shirts[owner] = colour
end

return Sewing
