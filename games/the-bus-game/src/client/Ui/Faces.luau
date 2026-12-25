--!strict
--!native
--[[ Faces: painted portraits, 120 x 120 units, for bus cards, the ticket, photographs, the coat picker and the speech bubble.
  Faces.draw[kind](canvas, eyes, wear?)   eyes "two" or "one" (somebody who is not what it says)
      wear = Folk/Wears.of(kind, look): this very kid, its fur, ears, coat and glasses. Without it any kid of that kind
  Faces.cap / band / coat / stripe     things to wear, painted on layers of their own (cap, band and stripe white, to be coloured)
  Faces.CAP[kind]                      where the cap sits: x, y, degrees, and how big it is when it is not 1
A storybook drawing: brown line, gouache with brush strokes, light from above left. ]]
local Canvas = require(script.Parent.Canvas)
local Goods = require(script.Parent.Goods)
local Wears = require(script.Parent.Parent.Folk.Wears)

local Faces = {}
type Canvas = Canvas.Canvas
type Shape = Canvas.Shape
type Wear = Wears.Wear
local circle, oval, pen, curve, poly, both, minus, within, rough, grow, box =
	Canvas.circle,
	Canvas.oval,
	Canvas.pen,
	Canvas.curve,
	Canvas.poly,
	Canvas.both,
	Canvas.minus,
	Canvas.within,
	Canvas.rough,
	Canvas.grow,
	Canvas.box
local noise, exp, max, cos, sin = math.noise, math.exp, math.max, math.cos, math.sin
local hex = Color3.fromHex
local INK = hex("3A2230")

-- The name of the portrait of one kid: "face_" and "hand_" before it (Stock). On the trip where all are hedgehogs it is one, too
function Faces.name(kid: string, kind: string): string
	return kid .. "_" .. kind
end

export type Dab = { y0: number?, y1: number?, line: number?, area: Canvas.Box?, seed: number?, flat: boolean? }
-- one piece of the drawing: line around it, then paint
local function dab(c: Canvas, s: Shape, colour: Color3, o: Dab?)
	local p: Dab = o or {}
	local line = p.line or 1.5
	if line > 0 then
		c:fill(function(x, y)
			-- the line is thicker on the side away from the light
			return s(x, y) - line * (0.8 + noise(x * 0.07, y * 0.07, 4) * 0.5)
		end, INK, p.area)
	end
	local y0, y1, q = p.y0 or 20, p.y1 or 110, p.seed or 1
	c:fill(s, function(x, y, d)
		local v = (y - y0) / (y1 - y0)
		local k = 1.1 - v * 0.24
		if not p.flat then
			k += noise(x * 0.05 + y * 0.03, y * 0.16, q) * 0.13 + noise(x * 0.4, y * 0.13, q + 3) * 0.06
			k += Goods.facing(s, x, y) * exp(-((d + 3) / 3.4) ^ 2) * 0.17
		end
		-- shadows are a little violet, lights a little yellow
		local cold = max(0, 1 - k)
		return colour.R * k, colour.G * (k - cold * 0.1), colour.B * (k + cold * 0.5), 1
	end, p.area)
end
Faces.dab = dab
local function soft(c: Canvas, x: number, y: number, r: number, colour: Color3, a: number)
	c:fill(circle(x, y, r * 0.5), function()
		return colour.R, colour.G, colour.B, a
	end, { x - r * 1.2, y - r * 1.2, x + r * 1.2, y + r * 1.2 }, r)
end
local function eye(c: Canvas, x: number, y: number, r: number, tone: Color3?)
	local glow = tone or hex("9E5C33")
	local area = { x - r * 2, y - r * 2, x + r * 2, y + r * 2 }
	c:fill(oval(x, y, r * 0.92, r * 1.08), hex("241420"), area)
	c:fill(oval(x + r * 0.1, y + r * 0.5, r * 0.55, r * 0.34), function()
		return glow.R, glow.G, glow.B, 0.75
	end, area, 1.6)
	c:fill(circle(x - r * 0.3, y - r * 0.42, r * 0.34), Color3.new(1, 1, 1), area)
	c:fill(circle(x + r * 0.34, y + r * 0.2, r * 0.15), function()
		return 1, 1, 1, 0.8
	end, area)
end
-- the big one of somebody who is no kid at all
local function big(c: Canvas, x: number, y: number, r: number)
	local area = { x - r * 2.4, y - r * 2.4, x + r * 2.4, y + r * 2.4 }
	soft(c, x, y, r * 2.2, hex("B8F05A"), 0.55)
	dab(c, circle(x, y, r), hex("F4F7DC"), { y0 = y - r, y1 = y + r, area = area, line = 1.8 })
	c:fill(circle(x + r * 0.08, y + r * 0.06, r * 0.62), function(px, py)
		local a = math.atan2(py - y, px - x)
		local k = 0.9 + noise(a * 3, 1.5, 2) * 0.35
		return 0.42 * k, 0.8 * k, 0.24 * k, 1
	end, area)
	c:fill(oval(x + r * 0.08, y + r * 0.06, r * 0.27, r * 0.36), hex("16210F"), area)
	c:fill(circle(x - r * 0.26, y - r * 0.32, r * 0.22), Color3.new(1, 1, 1), area)
	c:fill(pen(curve({ x - r, y - r * 0.5, x, y - r * 1.12, x + r, y - r * 0.5 }, 6), 2.4), INK, area)
end
local function eyes(c: Canvas, how: string, x: number, y: number, gap: number, r: number, w: Wear?)
	local iris = (if w then w.fur.eye else INK) :: Color3
	local tone = if w then iris:Lerp(hex("C98A50"), 0.3) else nil
	if how == "one" then
		big(c, x, y - 1, r * 2.1)
	else
		eye(c, x - gap, y, r, tone)
		eye(c, x + gap, y, r, tone)
	end
end
-- glasses, a plaster on the cheek, a bow: on whom and where as on the model
local function extras(c: Canvas, w: Wear?, x: number, y: number, gap: number, r: number, bowY: number?)
	local what = if w then w.extra else ""
	local frame, silk = w and w.frame or hex("4A2F2A"), w and w.bow or hex("E8674F")
	if what == "glasses" then
		for s = -1, 1, 2 do
			c:fill(Canvas.ring(x + s * gap, y, r * 1.75, 2.2), frame)
			c:fill(pen({ x + s * (gap + r * 1.7), y - 1, x + s * (gap + r * 1.7 + 6), y - 3 }, 2), frame)
		end
		c:fill(pen(curve({ x - gap + r * 1.7, y, x, y - 2.4, x + gap - r * 1.7, y }, 5), 2), frame)
	elseif what == "plaster" then
		dab(c, box(x - gap - 4, y + 16, 7.5, 3, 1.4, -28), hex("F2C08E"), { y0 = y, y1 = y + 30, line = 0.8 })
		c:fill(box(x - gap - 4, y + 16, 2.6, 2.4, 0.6, -28), hex("FFE7CC"))
	elseif what == "bow" then
		local bx, by = x - gap - 4, bowY or y - 21
		for s = -1, 1, 2 do
			local loop = poly(curve({ bx, by, bx + s * 10, by - 6, bx + s * 11, by + 5, bx, by }, 5), 1)
			dab(c, loop, silk, { y0 = by - 8, y1 = by + 8, line = 1 })
		end
		dab(c, circle(bx, by, 2.6), silk:Lerp(INK, 0.2), { y0 = by - 4, y1 = by + 4, line = 0.8 })
	end
end
local function tone(w: Wear?, name: string, plain: string): Color3
	return if w and w.fur[name] then w.fur[name] else hex(plain)
end
local function mouth(c: Canvas, x: number, y: number, w: number, d: number?)
	c:fill(
		pen(curve({ x - w, y, x - w * 0.4, y + (d or 2.6), x, y, x + w * 0.4, y + (d or 2.6), x + w, y }, 5), 1.5),
		INK
	)
end
local function blush(c: Canvas, x: number, y: number, gap: number)
	soft(c, x - gap, y, 9, hex("F0705A"), 0.4)
	soft(c, x + gap, y, 9, hex("F0705A"), 0.4)
end
local function jumper(c: Canvas, plain: string, wide: number, w: Wear?)
	local coat = if w then w.coat else nil
	local colour: Color3 = if coat then coat.base else hex(plain)
	local s = oval(60, 128, wide, 30)
	dab(c, s, colour, { y0 = 98, y1 = 126, seed = 6 })
	if coat and coat.front == "bands" then
		c:fill(within(grow(s, -0.6), box(60, 119, 60, 2.2)), Goods.felt(s, coat.second, 6))
	elseif coat and coat.front == "bib" then
		c:fill(within(grow(s, -0.6), box(60, 124, 60, 6)), Goods.felt(s, coat.second, 6))
		dab(c, within(grow(s, -0.6), box(60, 118, 14, 10, 2)), coat.second, { y0 = 104, y1 = 126, line = 0.9 })
		for q = -1, 1, 2 do
			c:fill(pen({ 60 + q * 12, 110, 60 + q * 19, 99 }, 5), coat.second)
			c:fill(circle(60 + q * 11.5, 111, 2), hex("E9B95A"))
		end
	end
	-- the cloth: knitted small v, or stripes, or checks
	local cloth = if coat then coat.cloth else "knit"
	c:fill(grow(s, -3), function(x, y)
		local a
		if cloth == "stripe" then
			a = if y % 6 < 3 then 0.3 else 0
		elseif cloth == "plaid" then
			a = (if x % 9 < 3.6 then 0.16 else 0) + (if y % 9 < 3.6 then 0.16 else 0)
		elseif cloth == "cord" then
			a = if x % 3 < 1 then 0.2 else 0
		else
			a = if (y + math.abs((x % 5) - 2.5) * 1.2) % 4 < 1 then 0.2 else 0
		end
		return 0.1, 0.05, 0.15, a
	end)
	if coat and (coat.front == "buttons" or coat.front == "toggles") then
		c:fill(pen({ 61, 104, 61, 120 }, 1), colour:Lerp(INK, 0.4))
		c:fill(circle(58, 115, 2.3), coat.button or (if coat.front == "toggles" then hex("8A5A33") else coat.trim))
	end
	if coat and coat.bag then
		for q = -1, 1, 2 do
			c:fill(within(grow(s, -0.6), pen({ 60 + q * 24, 100, 60 + q * 27, 122 }, 4.4)), coat.bag)
		end
	end
	if not coat or coat.collar ~= "none" then
		local collar = if not coat or coat.collar == "hood" then colour else coat.trim
		local ring = within(minus(oval(60, 100, 19, 8), oval(60, 97, 15, 6)), box(60, 106, 40, 8))
		dab(c, ring, collar, { y0 = 92, y1 = 110 })
	end
end

local draw: { [string]: (Canvas, string, Wear?) -> () } = {}
Faces.draw = draw

function draw.hare(c, how, w)
	local fur, light, pink = tone(w, "fur", "C48A5A"), tone(w, "pale", "F3DFC0"), tone(w, "inner", "E79A92")
	-- we see it from the front: the ear on its right side is on our left
	local bent = if w then w.bent or 0 else -1
	for s = -1, 1, 2 do
		local function side(x: number): number
			return 60 + s * x
		end
		if bent == -s then
			dab(
				c,
				pen(curve({ side(13), 56, side(20), 32, side(26), 17, side(41), 25 }, 6), 13),
				fur,
				{ y0 = 0, y1 = 60 }
			)
			c:fill(pen(curve({ side(14), 50, side(20), 33, side(25), 22 }, 6), 5), pink)
		else
			dab(c, pen(curve({ side(13), 56, side(19), 32, side(22), 9 }, 6), 14), fur, { y0 = 0, y1 = 60 })
			c:fill(pen(curve({ side(14), 50, side(19), 30, side(21), 13 }, 6), 5.5), pink)
		end
	end
	jumper(c, "3F7F86", 37, w)
	local head = rough(both(oval(60, 71, 29, 26), oval(60, 82, 31, 20)), 0.6, 4, 2)
	dab(c, head, fur, { y0 = 42, y1 = 104 })
	c:fill(rough(oval(60, 88, 17, 13), 1, 4, 3), Goods.felt(oval(60, 88, 17, 13), light, 3))
	eyes(c, how, 60, 71, 15, 6.6, w)
	blush(c, 60, 84, 22)
	dab(c, oval(60, 81, 4.6, 3.3), pink, { y0 = 77, y1 = 85, line = 1 })
	c:fill(pen({ 60, 84, 60, 88 }, 1.4), INK)
	mouth(c, 60, 88, 7)
	for _, s in { -1, 1 } do
		c:fill(pen({ 60 + s * 21, 85, 60 + s * 36, 81 }, 0.9), hex("7A4A34"))
		c:fill(pen({ 60 + s * 21, 88, 60 + s * 36, 89 }, 0.9), hex("7A4A34"))
	end
	extras(c, w, 60, 71, 15, 6.6)
end
function draw.fox(c, how, w)
	local fur, dark, pink = tone(w, "fur", "F4EFE8"), tone(w, "dark", "8C93A8"), tone(w, "inner", "F0A5A0")
	-- the tail looks out behind one shoulder
	dab(c, both(oval(22, 96, 13, 24, 14), circle(20, 76, 9)), fur, { y0 = 64, y1 = 122, seed = 5 })
	c:fill(circle(19, 72, 7), dark)
	for _, s in { -1, 1 } do
		dab(c, pen(curve({ 60 + s * 17, 56, 60 + s * 23, 42, 60 + s * 27, 31 }, 6), 15), fur, { y0 = 20, y1 = 60 })
		c:fill(circle(60 + s * 27.5, 28, 6.2), dark)
		c:fill(pen(curve({ 60 + s * 18, 52, 60 + s * 22, 43, 60 + s * 24.5, 37 }, 6), 6), pink)
	end
	jumper(c, "5F84BC", 36, w)
	local head = rough(both(oval(60, 71, 29, 26), oval(60, 82, 32, 19)), 0.6, 4, 2)
	dab(c, head, fur, { y0 = 42, y1 = 104 })
	eyes(c, how, 60, 72, 15, 7.4, w)
	blush(c, 60, 86, 22)
	dab(c, oval(60, 82, 5, 3.6), hex("4A3A48"), { y0 = 77, y1 = 86, line = 1 })
	mouth(c, 60, 88, 6)
	extras(c, w, 60, 72, 15, 7.4)
end
function draw.hedgehog(c, how, w)
	local spike, face = tone(w, "quill", "7A4E3A"), tone(w, "fur", "EFD2A6")
	local quillTip = tone(w, "tip", "E3BE8E")
	local function mane(r: number, n: number, turn: number, short: number): Shape
		local p = {}
		for i = 0, n * 2 - 1 do
			local a = i / (n * 2) * math.pi * 2 + turn
			local q = if i % 2 == 0 then r * (1 + noise(i * 1.7, turn, 3) * 0.13) else r * short
			table.insert(p, 60 + cos(a) * q * 1.04)
			table.insert(p, 66 + sin(a) * q)
		end
		return poly(p, 0.5)
	end
	dab(c, mane(48, 23, 0.1, 0.74), spike, { y0 = 18, y1 = 118 })
	jumper(c, "9C4A3E", 34, w)
	dab(c, mane(39, 19, 0.3, 0.78), spike:Lerp(quillTip, 0.25), { y0 = 26, y1 = 104, line = 0.8 })
	for i = 0, 26 do
		local a = i / 27 * math.pi * 2
		c:fill(pen({ 60 + cos(a) * 34, 66 + sin(a) * 33, 60 + cos(a) * 39.5, 66 + sin(a) * 38 }, 1.5), quillTip)
	end
	for _, s in { -1, 1 } do
		dab(c, circle(60 + s * 25, 54, 7.5), face:Lerp(spike, 0.35), { y0 = 44, y1 = 64 })
		c:fill(circle(60 + s * 25, 55, 4), hex("E79A92"))
	end
	local f = rough(both(circle(48, 70, 17), circle(72, 70, 17), oval(60, 83, 24, 17)), 0.7, 4, 3)
	dab(c, f, face, { y0 = 52, y1 = 102, line = 1.1 })
	eyes(c, how, 60, 71, 12.5, 6, w)
	blush(c, 60, 85, 18)
	local nose = oval(60, 82, 6, 4.8)
	dab(c, nose, hex("33222C"), { line = 0.6, y0 = 76, y1 = 90 })
	c:fill(oval(58, 80, 2, 1.2), Color3.new(1, 1, 1))
	mouth(c, 60, 90, 6)
	extras(c, w, 60, 71, 12.5, 6, 48)
end
function draw.duckling(c, how, w)
	local down, beak = tone(w, "fur", "F7CB45"), tone(w, "beak", "EC7F2E")
	jumper(c, "5B6FA8", 34, w)
	for i = -1, 1 do
		dab(
			c,
			pen(curve({ 60 + i * 3, 48, 60 + i * 7, 36, 60 + i * 13, 31 + math.abs(i) * 4 }, 5), 5),
			down,
			{ y0 = 22, y1 = 60 }
		)
	end
	local head = rough(oval(60, 72, 31, 29), 0.9, 4, 4)
	dab(c, head, down, { y0 = 40, y1 = 104 })
	eyes(c, how, 60, 66, 18, 6.6, w)
	blush(c, 60, 81, 25)
	local low = oval(60, 87, 12, 6)
	dab(c, low, beak:Lerp(INK, 0.2), { y0 = 80, y1 = 94 })
	local up = both(oval(60, 80.5, 17, 6), oval(60, 77.5, 9, 6))
	dab(c, up, beak, { y0 = 72, y1 = 90 })
	c:fill(circle(56, 77, 1.1), INK)
	c:fill(circle(64, 77, 1.1), INK)
	c:fill(pen(curve({ 45, 81, 52, 85, 60, 84, 68, 85, 75, 81 }, 5), 1.3), INK)
	extras(c, w, 60, 66, 18, 6.6)
end
-- beside the head, behind it: what is left of a tail
local function whisk(c: Canvas, list: { number }, w: number, colour: Color3)
	dab(c, pen(curve(list, 6), w), colour, { y0 = 50, y1 = 120, line = 1.2 })
end
function draw.cat(c, how, w)
	local fur, light, dark, pink =
		tone(w, "fur", "E9B777"), tone(w, "pale", "FFF1D8"), tone(w, "deep", "BE7C42"), tone(w, "inner", "F0A08C")
	local mark = if w then w.fur.mark else "stripes"
	whisk(c, { 92, 118, 104, 96, 101, 78, 109, 70, 114, 77 }, 7, fur)
	for _, s in { -1, 1 } do
		dab(c, pen(curve({ 60 + s * 19, 56, 60 + s * 23, 46, 60 + s * 25, 40 }, 5), 16), fur, { y0 = 26, y1 = 60 })
		c:fill(pen(curve({ 60 + s * 20, 54, 60 + s * 23, 47, 60 + s * 24.5, 42 }, 5), 7), pink)
	end
	jumper(c, "6FA58E", 36, w)
	local head = rough(both(oval(60, 71, 30, 26), oval(60, 81, 32, 19)), 0.6, 4, 2)
	dab(c, head, fur, { y0 = 42, y1 = 104 })
	if mark == "patch" then
		local blot = rough(oval(41, 59, 13, 12), 1.2, 5, 4)
		c:fill(within(grow(head, -0.8), blot), Goods.felt(blot, hex("E3A469"), 3))
	elseif mark == "bib" then
		c:fill(within(grow(head, -0.8), poly(curve({ 60, 58, 68, 80, 60, 98, 52, 80, 60, 58 }, 5), 2)), light)
	end
	c:fill(rough(oval(60, 87, 16, 12), 1, 4, 3), Goods.felt(oval(60, 87, 16, 12), light, 3))
	if mark == "stripes" then
		for i = -1, 1 do
			local x = 60 + i * 7
			c:fill(pen(curve({ x, 47, x + i, 53, x + i * 0.6, 58 }, 4), 3), dark)
		end
		for _, s in { -1, 1 } do
			c:fill(pen({ 60 + s * 30, 72, 60 + s * 24, 73.5 }, 3), dark)
			c:fill(pen({ 60 + s * 31, 80, 60 + s * 26, 80 }, 3), dark)
		end
	end
	eyes(c, how, 60, 71, 15, 6.8, w)
	blush(c, 60, 85, 22)
	dab(c, oval(60, 81, 4.2, 2.8), hex("DB7B80"), { y0 = 77, y1 = 85, line = 0.9 })
	c:fill(pen({ 60, 83, 60, 87 }, 1.3), INK)
	c:fill(pen(curve({ 51, 86, 53, 90, 57, 90.5, 60, 87, 63, 90.5, 67, 90, 69, 86 }, 5), 1.5), INK)
	for _, s in { -1, 1 } do
		c:fill(pen({ 60 + s * 20, 84, 60 + s * 38, 80 }, 0.9), hex("7A4A34"))
		c:fill(pen({ 60 + s * 20, 87, 60 + s * 38, 88 }, 0.9), hex("7A4A34"))
	end
	extras(c, w, 60, 71, 15, 6.8)
end
function draw.mouse(c, how, w)
	local fur, light, pink = tone(w, "fur", "B9AFB2"), tone(w, "pale", "F7EDE6"), tone(w, "inner", "F0A9A8")
	whisk(c, { 28, 118, 15, 104, 18, 90, 10, 80 }, 3.6, hex("E8A9A6"))
	for _, s in { -1, 1 } do
		dab(c, circle(60 + s * 32, 50, 17.5), fur, { y0 = 30, y1 = 72 })
		c:fill(circle(60 + s * 32.5, 51, 11), pink)
	end
	jumper(c, "5F8FB0", 33, w)
	local head = rough(both(oval(60, 74, 26, 24), oval(60, 84, 25, 17)), 0.6, 4, 2)
	dab(c, head, fur, { y0 = 46, y1 = 104 })
	c:fill(rough(oval(60, 90, 13, 10), 1, 4, 3), Goods.felt(oval(60, 90, 13, 10), light, 3))
	eyes(c, how, 60, 74, 13, 6.4, w)
	blush(c, 60, 87, 19)
	dab(c, circle(60, 84.5, 3.4), hex("E58A90"), { y0 = 80, y1 = 89, line = 0.9 })
	c:fill(pen({ 60, 87, 60, 91 }, 1.2), INK)
	mouth(c, 60, 91, 5)
	for _, s in { -1, 1 } do
		c:fill(pen({ 60 + s * 15, 87, 60 + s * 29, 84 }, 0.8), hex("6E5A62"))
		c:fill(pen({ 60 + s * 15, 90, 60 + s * 29, 91 }, 0.8), hex("6E5A62"))
	end
	extras(c, w, 60, 74, 13, 6.4)
end
function draw.owl(c, how, w)
	local fur, dark, light = tone(w, "fur", "9C91B0"), tone(w, "deep", "6C6288"), tone(w, "pale", "FBF4F2")
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			local x, y = 60 + s * (22 + i * 5), 38 + i * 6
			dab(c, oval(x, y, 4, 9, s * (18 + i * 20)), if i == 0 then dark else fur, { y0 = 26, y1 = 60, line = 1.2 })
		end
	end
	jumper(c, "D9A03F", 37, w)
	local head = rough(both(oval(60, 71, 32, 27), oval(60, 80, 32, 21)), 0.7, 4, 4)
	dab(c, head, fur, { y0 = 40, y1 = 104 })
	-- the heart of pale feathers
	local heart = both(
		circle(47, 69, 16),
		circle(73, 69, 16),
		poly(curve({ 33, 75, 60, 62, 87, 75, 72, 92, 60, 101, 48, 92 }, 5), 1)
	)
	c:fill(grow(heart, 1.6), dark)
	c:fill(heart, Goods.felt(heart, light, 4))
	eyes(c, how, 60, 70, 14, 7.2, w)
	blush(c, 60, 85, 21)
	dab(c, poly(curve({ 60, 75, 65, 79, 60, 88, 55, 79, 60, 75 }, 5), 1), hex("F0A63E"), { y0 = 72, y1 = 92, line = 1 })
	mouth(c, 60, 92, 5)
	extras(c, w, 60, 70, 14, 7.2)
end
function draw.frog(c, how, w)
	local skin, light = tone(w, "fur", "93BF6E"), tone(w, "pale", "F3F0CC")
	local dot = tone(w, "deep", "4F7A3C")
	jumper(c, "E2A23C", 36, w)
	local head = rough(both(circle(37, 56, 14), circle(83, 56, 14), oval(60, 78, 36, 24)), 0.5, 5, 2)
	dab(c, head, skin, { y0 = 42, y1 = 104 })
	c:fill(within(grow(head, -0.8), oval(60, 101, 34, 15)), Goods.felt(oval(60, 101, 34, 15), light, 3))
	if how == "one" then
		big(c, 60, 66, 14)
	else
		eyes(c, how, 60, 56, 23, 7.6, w)
	end
	blush(c, 60, 82, 27)
	c:fill(circle(57, 77, 0.9), dot)
	c:fill(circle(63, 77, 0.9), dot)
	c:fill(pen(curve({ 42, 85, 50, 90, 60, 91.5, 70, 90, 78, 85 }, 6), 1.8), INK)
	extras(c, w, 60, 56, 23, 7.6, 66)
end
function draw.cow(c, how, w)
	local fur, light, patch, pink =
		tone(w, "fur", "B9794F"), tone(w, "pale", "FBE3D2"), tone(w, "patch", "FFF3DF"), tone(w, "inner", "EFA596")
	local side = if w then -w.fur.side else -1 -- its left is on our right
	whisk(c, { 92, 118, 105, 104, 110, 98 }, 4.5, fur)
	dab(c, oval(111, 101, 5.4, 7), tone(w, "deep", "7E4A30"), { y0 = 92, y1 = 110, line = 1.1 })
	for _, s in { -1, 1 } do
		-- the ears hang to the sides, below the cap
		local leaf = poly(
			curve(
				{ 60 + s * 26, 55, 60 + s * 42, 54, 60 + s * 52, 66, 60 + s * 49, 76, 60 + s * 37, 70, 60 + s * 26, 63 },
				5
			),
			1
		)
		dab(c, leaf, if s == side then patch else fur, { y0 = 50, y1 = 78 })
		c:fill(pen(curve({ 60 + s * 33, 60, 60 + s * 41, 62, 60 + s * 46, 69 }, 5), 6), pink)
		dab(c, oval(60 + s * 27, 46, 5, 6.4, s * 28), hex("F3DDB4"), { y0 = 38, y1 = 54, line = 1.1 })
	end
	jumper(c, "5E86AE", 37, w)
	local head = rough(both(oval(60, 70, 30, 26), oval(60, 83, 32, 20)), 0.6, 4, 2)
	dab(c, head, fur, { y0 = 42, y1 = 104 })
	local blot = oval(60 + side * 17, 62, 17, 18)
	c:fill(within(grow(head, -0.8), rough(blot, 1.4, 5, 4)), Goods.felt(blot, patch, 3))
	c:fill(within(grow(head, -0.8), oval(60, 91, 27, 14)), Goods.felt(oval(60, 91, 27, 14), light, 3))
	eyes(c, how, 60, 70, 15.5, 6.9, w)
	blush(c, 60, 82, 25)
	for _, s in { -1, 1 } do
		c:fill(oval(60 + s * 6.5, 84, 2.1, 1.5, s * 20), hex("C0735F"))
	end
	c:fill(pen(curve({ 51, 89, 55, 92.4, 60, 93.4, 65, 92.4, 69, 89 }, 5), 1.6), INK)
	extras(c, w, 60, 70, 15.5, 6.9, 40)
end
-- A fish kid: the glass bowl of water is over the head, so it is drawn in three layers: water, face, glass
local function bowl(c: Canvas, face: () -> ())
	local glass = circle(60, 68, 45)
	c:fill(glass, function(_, y)
		return 0.72, 0.9, 0.95, if y < 46 then 0.16 else 0.42
	end)
	face()
	-- the water line, clear in front of the eyes and a little blue at the bottom
	c:fill(within(glass, box(60, 46, 46, 1.2)), function()
		return 1, 1, 1, 0.75
	end)
	c:fill(glass, function(_, y)
		return 0.25, 0.66, 0.8, math.clamp((y - 78) / 34, 0, 1) * 0.3
	end)
	c:fill(Canvas.ring(60, 68, 45, 2.4), hex("7FA9B8"))
	c:fill(pen(curve({ 24, 62, 27, 48, 37, 36 }, 6), 4.6), function()
		return 1, 1, 1, 0.8
	end)
	c:fill(circle(25, 72, 2.4), function()
		return 1, 1, 1, 0.7
	end)
end
-- the thick scarf that closes the bowl
local function scarf(c: Canvas, colour: Color3)
	dab(c, rough(oval(60, 109, 27, 7.5), 0.6, 3, 5), colour, { y0 = 100, y1 = 118 })
end
local function fins(c: Canvas, x: number, y: number, long: number, colour: Color3, tip: Color3)
	for _, s in { -1, 1 } do
		for i = -1, 1 do
			local px, py = 60 + s * (x + long * (1 - math.abs(i) * 0.12)), y + i * 7
			dab(
				c,
				pen(curve({ 60 + s * x, y, (60 + s * x + px) / 2, y + i * 4, px, py }, 4), 7),
				colour,
				{ y0 = y - 14, y1 = y + 14, line = 1 }
			)
			c:fill(circle(px, py, 2.6), tip)
		end
	end
end
function draw.goldfish(c, how, w)
	local fur, light, fin, tip =
		tone(w, "fur", "F2914A"), tone(w, "pale", "FFEBCB"), tone(w, "fin", "F6A65E"), tone(w, "tip", "FFE0AE")
	jumper(c, "4E9A90", 36, w)
	bowl(c, function()
		fins(c, 24, 72, 12, fin, tip)
		dab(c, pen(curve({ 60, 52, 61, 42, 65, 35 }, 5), 8), fin, { y0 = 30, y1 = 56 })
		local head = rough(both(oval(60, 72, 27, 24), oval(60, 82, 29, 17)), 0.6, 4, 2)
		dab(c, head, fur, { y0 = 44, y1 = 102 })
		c:fill(rough(oval(60, 88, 13, 9), 1, 4, 3), Goods.felt(oval(60, 88, 13, 9), light, 3))
		eyes(c, how, 60, 72, 14, 6.8, w)
		blush(c, 60, 85, 20)
		mouth(c, 60, 86, 6)
		extras(c, w, 60, 72, 14, 6.8)
	end)
	scarf(c, if w and w.scarf then w.scarf else hex("EDB53E"))
end
function draw.pufferfish(c, how, w)
	local fur, light, fin, tip =
		tone(w, "fur", "EBC66C"), tone(w, "pale", "FFF8E6"), tone(w, "fin", "E2B152"), tone(w, "tip", "FBE7AE")
	local spot = tone(w, "spot", "A8743A")
	jumper(c, "C9604A", 36, w)
	bowl(c, function()
		fins(c, 27, 76, 8, fin, tip)
		for i = 0, 6 do
			local a = math.rad(200 + i * 23.3)
			dab(c, circle(60 + cos(a) * 28, 73 + sin(a) * 26, 4.2), fin:Lerp(tip, 0.35), { y0 = 40, y1 = 80, line = 1 })
		end
		local head = rough(oval(60, 75, 30, 26), 0.6, 4, 2)
		dab(c, head, fur, { y0 = 46, y1 = 104 })
		c:fill(within(grow(head, -0.6), oval(60, 97, 26, 15)), Goods.felt(oval(60, 97, 26, 15), light, 3))
		for _, p in { { 60, 53, 2.2 }, { 50, 55, 1.7 }, { 71, 56, 2 }, { 36, 70, 1.8 }, { 84, 68, 2.1 } } do
			c:fill(circle(p[1], p[2], p[3]), spot)
		end
		eyes(c, how, 60, 73, 15, 6.8, w)
		blush(c, 60, 87, 22)
		mouth(c, 60, 87, 5)
		extras(c, w, 60, 73, 15, 6.8)
	end)
	scarf(c, if w and w.scarf then w.scarf else hex("5DA79E"))
end
function draw.seahorse(c, how, w)
	local fur, light, fin, tip =
		tone(w, "fur", "B79BDC"), tone(w, "pale", "F3E8FB"), tone(w, "fin", "C9B0EA"), tone(w, "tip", "F0E4FC")
	jumper(c, "E3A43E", 35, w)
	bowl(c, function()
		fins(c, 22, 72, 9, fin, tip)
		for i = -2, 2 do
			local x = 60 + i * 9
			dab(c, oval(x, 48 + math.abs(i) * 2.4, 4.4, 8, i * 14), fin:Lerp(tip, 0.5), { y0 = 36, y1 = 60, line = 1 })
		end
		local head = rough(both(oval(60, 71, 25, 23), oval(60, 82, 25, 17)), 0.6, 4, 2)
		dab(c, head, fur, { y0 = 44, y1 = 102 })
		eyes(c, how, 60, 71, 13.5, 6.8, w)
		blush(c, 60, 84, 19)
		dab(c, rough(oval(60, 87, 9.5, 8), 0.5, 3, 7), light, { y0 = 76, y1 = 98, line = 1 })
		mouth(c, 60, 88, 3.6)
		extras(c, w, 60, 71, 13.5, 6.8)
	end)
	scarf(c, if w and w.scarf then w.scarf else hex("D46A80"))
end
function draw.shark(c, how, w)
	local fur, light, fin = tone(w, "fur", "A497C6"), tone(w, "pale", "FFF8F6"), tone(w, "fin", "8D7FB4")
	jumper(c, "F3E3C4", 36, w)
	bowl(c, function()
		for _, s in { -1, 1 } do
			dab(c, oval(60 + s * 32, 80, 9, 5, s * 24), fin, { y0 = 72, y1 = 90, line = 1 })
		end
		-- between the head and the cap, as on the model
		dab(c, poly(curve({ 48, 56, 53, 42, 60, 30, 70, 26, 70, 40, 75, 56 }, 5), 1), fin, { y0 = 24, y1 = 60 })
		local head = rough(both(oval(60, 72, 28, 24), oval(60, 82, 30, 17)), 0.6, 4, 2)
		dab(c, head, fur, { y0 = 44, y1 = 102 })
		c:fill(within(grow(head, -0.6), oval(60, 97, 30, 17)), Goods.felt(oval(60, 97, 30, 17), light, 3))
		for _, s in { -1, 1 } do
			for i = 0, 2 do
				c:fill(pen({ 60 + s * (26.5 - i * 2.6), 76, 60 + s * (26 - i * 2.6), 81 }, 0.8), hex("6E6299"))
			end
		end
		eyes(c, how, 60, 72, 14.5, 7, w)
		blush(c, 60, 86, 20)
		mouth(c, 60, 86, 9)
		extras(c, w, 60, 72, 14.5, 7)
	end)
	scarf(c, if w and w.scarf then w.scarf else hex("F0B94A"))
end
function draw.mole(c, how)
	local fur = hex("6C5A66")
	dab(c, oval(60, 128, 42, 32), hex("A8603C"), { y0 = 96, y1 = 126 })
	c:fill(within(oval(60, 128, 42, 32), box(60, 120, 7, 30)), hex("EFE3C8"))
	dab(c, rough(both(oval(60, 70, 32, 28), oval(60, 84, 26, 20)), 0.8, 4, 2), fur, { y0 = 40, y1 = 104 })
	dab(c, rough(oval(60, 88, 21, 13), 0.8, 3, 7), hex("CDB9A8"), { y0 = 74, y1 = 102, line = 0 })
	if how == "one" then
		big(c, 60, 66, 14)
	else
		for _, s in { -1, 1 } do
			c:fill(circle(60 + s * 14, 66, 10.5), function()
				return 0.95, 0.96, 0.9, 0.32
			end)
			eye(c, 60 + s * 14, 66, 3.4)
			c:fill(Canvas.ring(60 + s * 14, 66, 10.5, 2), hex("E2AA4E"))
		end
		c:fill(pen({ 56, 65, 64, 65 }, 1.8), hex("E2AA4E"))
	end
	dab(c, oval(60, 80, 9, 6.8), hex("EE9C96"), { y0 = 72, y1 = 90 })
	c:fill(oval(57, 77.5, 3, 1.6), Color3.new(1, 0.93, 0.9))
	mouth(c, 60, 91, 8)
	for i = -3, 3 do
		c:fill(pen({ 60 + i * 5, 97 - math.abs(i), 60 + i * 5.5, 104 - math.abs(i) * 1.6 }, 2.2), hex("E6D8C6"))
	end
end
-- without any disguise: one eye, green, soft, two ears cut out of a paper bag and held on with tape
function draw.alien(c, _)
	local skin = hex("7FC46A")
	for _, s in { -1, 1 } do
		local ear = poly({ 60 + s * 15, 50, 60 + s * 13, 14, 60 + s * 24, 12, 60 + s * 27, 48 }, 2)
		dab(c, ear, hex("C9A070"), { y0 = 8, y1 = 60 })
		c:fill(pen({ 60 + s * 19, 40, 60 + s * 19, 20 }, 3.4), hex("DE8E86"))
	end
	dab(c, both(oval(60, 124, 30, 24), oval(60, 108, 18, 12)), skin, { y0 = 92, y1 = 124 })
	dab(c, both(oval(60, 72, 33, 28), oval(60, 86, 29, 17)), skin, { y0 = 42, y1 = 106 })
	for _, s in { -1, 1 } do
		local tape = box(60 + s * 20, 49, 9, 3.6, 0.5, s * 18)
		c:fill(tape, function()
			return 0.98, 0.95, 0.8, 0.85
		end)
	end
	big(c, 60, 69, 17)
	c:fill(pen(curve({ 47, 92, 54, 96, 60, 94, 67, 97, 74, 91 }, 5), 1.8), INK)
	for _, p in { { 36, 84, 3.4 }, { 85, 80, 2.6 }, { 80, 92, 3.8 }, { 40, 60, 2.2 } } do
		c:fill(circle(p[1], p[2], p[3]), hex("5DA556"))
		c:fill(circle(p[1] - 0.8, p[2] - 1, p[3] * 0.4), hex("D9F5B4"))
	end
end

-- ---------------------------------------------------------------- the crew. Their coat is a layer of its own
function draw.bear(c, _)
	local fur = hex("8A5A3C")
	for _, s in { -1, 1 } do
		dab(c, circle(60 + s * 26, 44, 11), fur, { y0 = 30, y1 = 60 })
		c:fill(circle(60 + s * 26, 45, 6), hex("C98F6A"))
	end
	dab(c, rough(oval(60, 70, 36, 32), 1, 4, 3), fur, { y0 = 34, y1 = 104 })
	dab(c, rough(oval(60, 84, 18, 14), 0.7, 4, 8), hex("DDB48A"), { y0 = 68, y1 = 100, line = 0.8 })
	eyes(c, "two", 60, 66, 15, 5)
	dab(c, oval(60, 77, 7, 5), hex("33222C"), { line = 0.6 })
	c:fill(oval(57.6, 75, 2.4, 1.3), Color3.new(1, 1, 1))
	mouth(c, 60, 87, 8, 3)
end
function draw.goose(c, _)
	local white = hex("F2EEE2")
	dab(c, both(pen({ 60, 60, 60, 112 }, 30), oval(60, 58, 25, 24)), white, { y0 = 32, y1 = 116 })
	eyes(c, "two", 60, 53, 16, 5)
	dab(c, oval(60, 77, 10, 6), hex("C9601F"), { y0 = 70, y1 = 84 })
	dab(c, both(oval(60, 69, 14, 7), oval(60, 63, 9, 6)), hex("F08F32"), { y0 = 56, y1 = 78 })
	c:fill(circle(56.5, 64, 1.1), INK)
	c:fill(circle(63.5, 64, 1.1), INK)
	c:fill(pen({ 45, 43, 52, 45 }, 2.2), INK)
	c:fill(pen({ 75, 43, 68, 45 }, 2.2), INK)
end
function draw.toad(c, _)
	local skin = hex("86A054")
	for _, s in { -1, 1 } do
		dab(c, circle(60 + s * 20, 46, 13), skin, { y0 = 30, y1 = 64 })
	end
	dab(c, both(oval(60, 76, 39, 27), oval(60, 64, 30, 20)), skin, { y0 = 44, y1 = 106 })
	c:fill(rough(oval(60, 94, 30, 10), 1, 5, 2), function()
		return 0.93, 0.88, 0.62, 0.85
	end)
	for _, s in { -1, 1 } do
		c:fill(circle(60 + s * 20, 45, 9), hex("F2C445"))
		c:fill(oval(60 + s * 20, 45, 7, 3.4), hex("241420"))
		c:fill(circle(60 + s * 20 - 3, 42, 1.8), Color3.new(1, 1, 1))
		c:fill(circle(60 + s * 5, 70, 1.4), INK)
	end
	c:fill(pen(curve({ 27, 78, 42, 86, 60, 87, 78, 86, 93, 78 }, 6), 2.2), INK)
	for _, p in { { 34, 64, 3 }, { 84, 62, 3.6 }, { 77, 69, 2.2 }, { 42, 72, 2 }, { 60, 58, 2.4 } } do
		c:fill(circle(p[1], p[2], p[3]), hex("6A8442"))
		c:fill(circle(p[1] - 0.7, p[2] - 0.9, p[3] * 0.45), hex("C2D28A"))
	end
end
function draw.badger(c, _)
	local white, dark = hex("F0EADC"), hex("3B3440")
	for _, s in { -1, 1 } do
		dab(c, circle(60 + s * 27, 45, 8.5), dark, { y0 = 34, y1 = 60 })
		c:fill(circle(60 + s * 27, 46, 4), white)
	end
	local head = rough(both(oval(60, 68, 33, 30), oval(60, 86, 20, 16)), 0.9, 4, 3)
	dab(c, head, white, { y0 = 36, y1 = 104 })
	for _, s in { -1, 1 } do
		local band = pen(curve({ 60 + s * 17, 38, 60 + s * 19, 62, 60 + s * 12, 84 }, 6), 15)
		c:fill(within(grow(head, -0.4), rough(band, 1, 4, 5)), Goods.felt(band, dark, 4))
	end
	eyes(c, "two", 60, 66, 17, 5)
	c:fill(Canvas.ring(43, 66, 5.4, 0.9), hex("9A93A0"))
	c:fill(Canvas.ring(77, 66, 5.4, 0.9), hex("9A93A0"))
	dab(c, oval(60, 86, 7.4, 5.4), hex("2B1F2A"), { line = 0.6 })
	c:fill(oval(57.6, 84, 2.4, 1.3), Color3.new(1, 1, 1))
	mouth(c, 60, 95, 7)
end
function draw.goat(c, _)
	local fur = hex("E2D3B8")
	for _, s in { -1, 1 } do
		dab(
			c,
			pen(curve({ 60 + s * 12, 46, 60 + s * 17, 26, 60 + s * 32, 17 }, 6), 9),
			hex("8D7A6A"),
			{ y0 = 10, y1 = 50 }
		)
		for i = 0, 2 do
			c:fill(pen({ 60 + s * (11 + i * 4), 36 - i * 6, 60 + s * (18 + i * 5), 39 - i * 5 }, 1.2), INK)
		end
		dab(c, oval(60 + s * 36, 62, 14, 6.5, s * 20), fur, { y0 = 50, y1 = 74 })
		c:fill(oval(60 + s * 36, 63, 9, 3, s * 20), hex("E3A79A"))
	end
	-- beard first, chin over it
	dab(c, poly(curve({ 48, 96, 54, 112, 60, 118, 65, 110, 72, 96 }, 4), 1), hex("F6EFDF"), { y0 = 90, y1 = 120 })
	dab(c, rough(both(oval(60, 66, 26, 25), oval(60, 86, 19, 16)), 0.9, 4, 4), fur, { y0 = 40, y1 = 104 })
	for _, s in { -1, 1 } do
		c:fill(circle(60 + s * 14, 66, 6.4), hex("E9B23E"))
		c:fill(box(60 + s * 14, 66, 4.6, 1.8, 1.6), hex("241420"))
		c:fill(circle(60 + s * 14 - 2, 63.6, 1.4), Color3.new(1, 1, 1))
		c:fill(Canvas.ring(60 + s * 14, 66, 6.4, 1.3), INK)
		c:fill(circle(60 + s * 4, 85, 1.3), INK)
	end
	mouth(c, 60, 91, 8)
	dab(c, poly(curve({ 50, 50, 55, 40, 60, 52, 66, 40, 70, 50 }, 4), 2), hex("F6EFDF"), { y0 = 38, y1 = 58, line = 1 })
end

-- ---------------------------------------------------------------- what they wear
Faces.CAP = {
	hare = { 60, 48, -6 },
	fox = { 60, 48, 5, 0.8 },
	hedgehog = { 60, 34, -5 },
	duckling = { 60, 43, 6 },
	cat = { 60, 45, 4, 0.82 },
	mouse = { 60, 49, -4, 0.86 },
	owl = { 60, 43, -5 },
	frog = { 60, 48, 3, 0.52 }, -- between the eyes
	cow = { 60, 43, 3, 0.92 },
	-- on top of the glass
	goldfish = { 62, 27, 6 },
	pufferfish = { 59, 27, -5 },
	seahorse = { 62, 27, 7 },
	shark = { 60, 27, 0 },
	mole = { 60, 42, 0 },
	alien = { 60, 44, 14 },
} :: { [string]: { number } }
-- the school cap of Folk/Dress, 60 x 40, the middle of its band at 30, 28: a wide soft crown on a ribbon, no peak, a ball on top
local crown =
	poly(Canvas.curve({ 9, 23, 2, 19, 3, 12, 13, 7, 30, 5, 47, 7, 57, 12, 58, 19, 51, 23, 30, 25.5, 9, 23 }, 5), 1)
local ribbon = poly({ 10, 20, 50, 20, 49.4, 32, 40, 34.4, 30, 35, 20, 34.4, 10.6, 32 }, 1.4)
function Faces.cap(c: Canvas)
	dab(c, crown, hex("F2F2F2"), { y0 = 2, y1 = 32 })
	c:fill(pen(curve({ 9, 15, 18, 10.5, 30, 9.4 }, 5), 1.4), function()
		return 1, 1, 1, 0.6
	end)
end
-- the ribbon and the ball: they stay light on every cap
function Faces.band(c: Canvas)
	dab(c, circle(30, 4.4, 3.4), hex("FFFFFF"), { line = 1, y0 = 0, y1 = 10 })
	dab(c, minus(ribbon, grow(crown, 1.2)), hex("FFFFFF"), { line = 1, y0 = 18, y1 = 44 })
end
-- the yellow raincoat of the crew, 120 x 60
local shoulders = both(oval(60, 52, 53, 36), box(60, 54, 53, 18, 12))
function Faces.coat(c: Canvas)
	dab(c, shoulders, hex("F6BE2C"), { y0 = 12, y1 = 66, seed = 3 })
	for _, s in { -1, 1 } do
		local lapel = poly({ 60, 40, 60 + s * 5, 13, 60 + s * 27, 21, 60 + s * 17, 40 }, 2)
		dab(c, lapel, hex("FFD152"), { y0 = 8, y1 = 48 })
	end
	c:fill(pen({ 60, 40, 60, 60 }, 1.6), INK)
	dab(c, circle(68, 47, 3), hex("E2AA4E"), { line = 1 })
	-- wet oilcloth shines
	c:fill(pen(curve({ 15, 42, 22, 28, 33, 21 }, 5), 3), function()
		return 1, 0.97, 0.8, 0.55
	end, nil, 3)
end
function Faces.stripe(c: Canvas)
	local s = within(grow(shoulders, -0.5), both(box(23, 50, 5.5, 40, 0, 8), box(97, 50, 5.5, 40, 0, -8)))
	c:fill(s, function(x, y)
		local k = 1.02 - y * 0.005 + noise(x * 0.4, y * 0.4, 2) * 0.05
		return k, k, k, 1
	end)
end
-- one paw that waves, 40 x 56, turns around its lower end
Faces.FUR = {
	hare = hex("C48A5A"),
	fox = hex("F4EFE8"),
	hedgehog = hex("C08E66"),
	duckling = hex("F7CB45"),
	cat = hex("E9B777"),
	mouse = hex("B9AFB2"),
	owl = hex("9C91B0"),
	frog = hex("93BF6E"),
	cow = hex("B9794F"),
	goldfish = hex("F2914A"),
	pufferfish = hex("EBC66C"),
	seahorse = hex("B79BDC"),
	shark = hex("A497C6"),
	mole = hex("8A7480"),
	alien = hex("7FC46A"),
	bear = hex("8A5A3C"),
	goose = hex("F2EEE2"),
	toad = hex("86A054"),
	badger = hex("5A5260"),
	goat = hex("E2D3B8"),
} :: { [string]: Color3 }
function Faces.paw(c: Canvas, kind: string, w: Wear?)
	local fur = if w then w.fur.fur else Faces.FUR[kind] or Faces.FUR.hare
	local s: Shape
	if kind == "duckling" then
		s = poly(curve({ 14, 52, 9, 30, 10, 12, 19, 5, 22, 13, 28, 9, 29, 17, 33, 18, 29, 34, 26, 52 }, 4), 1)
	else
		s = both(
			pen({ 20, 54, 20, 24 }, 13),
			circle(20, 18, 11),
			circle(12, 9.5, 4.2),
			circle(20, 6.5, 4.4),
			circle(28, 9.5, 4.2)
		)
	end
	dab(c, s, fur, { y0 = 0, y1 = 56 })
	if kind ~= "duckling" then
		c:fill(oval(20, 20, 5, 4.2), hex("E79A92"))
		for _, p in { { 12, 10.5 }, { 20, 8 }, { 28, 10.5 } } do
			c:fill(circle(p[1], p[2], 1.9), hex("E79A92"))
		end
	end
end

return Faces
