--!strict
--!native
--[[ StockNew: the third part of Stock: the roll of the title, the shift report, the drawing of the kids, signs of what you can
do, masking tape, cloth labels, the ring that runs out. ]]
local Canvas = require(script.Parent.Canvas)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)

local New = {}
type Canvas = Canvas.Canvas
type Shape = Canvas.Shape
type Shader = Canvas.Shader
local box, circle, ring, pen, curve, poly, minus, oval, grow, both, rough, star, within, moved =
	Canvas.box,
	Canvas.circle,
	Canvas.ring,
	Canvas.pen,
	Canvas.curve,
	Canvas.poly,
	Canvas.minus,
	Canvas.oval,
	Canvas.grow,
	Canvas.both,
	Canvas.rough,
	Canvas.star,
	Canvas.within,
	Canvas.moved
local smooth, fbm, noise = Canvas.smooth, Canvas.fbm, math.noise
local hex = Color3.fromHex
local paint = Goods.paint
local WHITE = Color3.new(1, 1, 1)

-- ---------------------------------------------------------------- wax crayon
-- strokes that all lean one way, the grain of the paper shows through. deep: how much wax lies on it
local function wax(colour: Color3, seed: number, deep: number?, lean: number?): Shader
	local q, w, l = seed, deep or 1, lean or 0.7
	return function(x, y)
		local along, across = x * 0.7 + y * l, x * l - y * 0.7
		local stroke = noise(across * 0.42, along * 0.035, q) * 0.9 + noise(across * 1.1, along * 0.06, q + 4) * 0.5
		local grain = noise(x * 0.9, y * 0.9, q + 2) * 0.7 + noise(x * 2.3, y * 2.3, q + 7) * 0.45
		local a = smooth(-0.95, 0.35, stroke + grain + 0.12 * w)
		local k = 1 + stroke * 0.12
		return colour.R * k, colour.G * k, colour.B * k, math.min(0.97, 0.16 + a * 0.82 * w)
	end
end
-- a thing in a kid's drawing: coloured in, not quite to the edge, then its outline
local function draw(c: Canvas, s: Shape, colour: Color3, seed: number, line: Color3?, w: number?)
	local wob = rough(s, 2.4, 22, seed)
	c:fill(rough(grow(s, 0.6), 3, 9, seed + 3), wax(colour, seed, 1, if seed % 2 == 0 then 0.7 else -0.5))
	c:fill(function(x, y)
		return math.abs(wob(x, y)) - (w or 1.7)
	end, wax(line or colour:Lerp(Color3.new(0.1, 0.04, 0.02), 0.45), seed + 1, 1.25))
end
local function stroke(c: Canvas, p: { number }, w: number, colour: Color3, seed: number)
	c:fill(rough(pen(p, w), 1.1, 7, seed), wax(colour, seed, 1.25))
end
local BROWN, YELLOW, BLACK = hex("7A4B2C"), hex("F2C21E"), hex("3A2A26")

local animal: { [string]: (Canvas) -> () } = {}
function animal.bear(c)
	for _, s in { -1, 1 } do
		draw(c, circle(140 + s * 30, 62, 12), BROWN, 3 + s)
	end
	draw(c, oval(140, 88, 38, 33), BROWN, 6)
	c:fill(rough(oval(140, 100, 17, 12), 1.5, 8, 2), wax(hex("D9B48A"), 3, 1.2))
	draw(c, oval(140, 94, 6, 4.4), BLACK, 7)
end
function animal.goose(c)
	draw(c, box(140, 118, 13, 26, 10), hex("D9DADC"), 4, hex("8A8F98"))
	draw(c, oval(140, 84, 29, 26), hex("E4E5E6"), 6, hex("8A8F98"))
	draw(c, poly({ 122, 93, 158, 93, 140, 112 }, 3), hex("F08A1E"), 5)
end
function animal.toad(c)
	for _, s in { -1, 1 } do
		draw(c, circle(140 + s * 22, 62, 14), hex("6FA046"), 3 + s)
	end
	draw(c, oval(140, 92, 44, 30), hex("6FA046"), 6)
	for _, p in { { 112, 98 }, { 168, 96 }, { 150, 114 } } do
		c:fill(circle(p[1], p[2], 3.4), wax(hex("44702C"), 5, 1.2))
	end
end
function animal.badger(c)
	for _, s in { -1, 1 } do
		draw(c, circle(140 + s * 30, 66, 9), hex("54505C"), 3 + s)
	end
	draw(c, oval(140, 90, 36, 34), hex("E9E6DE"), 6, hex("54505C"))
	for _, s in { -1, 1 } do
		stroke(c, { 140 + s * 13, 58, 140 + s * 18, 104 }, 13, hex("46424E"), 5 + s)
	end
	draw(c, oval(140, 104, 6, 4.4), BLACK, 7)
end
function animal.goat(c)
	for _, s in { -1, 1 } do
		stroke(c, curve({ 140 + s * 14, 62, 140 + s * 24, 44, 140 + s * 40, 42 }, 5), 7, hex("8A7A5C"), 4 + s)
		draw(c, oval(140 + s * 42, 84, 14, 7, s * 20), hex("DCCBA4"), 3 + s)
	end
	draw(c, oval(140, 92, 29, 36), hex("DCCBA4"), 6)
	stroke(c, curve({ 140, 126, 137, 136, 143, 146 }, 4), 9, hex("B79C6C"), 9)
	draw(c, oval(140, 104, 6, 3.6), BLACK, 7)
end
local function body(c: Canvas, kind: string)
	-- legs, coat, arms wide open, then the head and a cap that is too small
	for _, s in { -1, 1 } do
		draw(c, box(140 + s * 19, 252, 9, 18, 4), hex("8A5A3A"), 11 + s)
		draw(c, oval(140 + s * 22, 270, 14, 7), hex("4A5A8A"), 13 + s)
	end
	local edge, paw = hex("B07A10"), hex("A8763A")
	draw(c, pen({ 112, 152, 58, 176 }, 25), YELLOW, 21, edge)
	draw(c, pen({ 168, 152, 224, 168 }, 25), YELLOW, 22, edge)
	draw(c, poly({ 114, 130, 166, 130, 190, 238, 90, 238 }, 6), YELLOW, 20, edge)
	draw(c, circle(50, 180, 12), paw, 24)
	draw(c, circle(232, 170, 12), paw, 25)
	for i = 0, 2 do
		c:fill(circle(140, 150 + i * 17, 3), wax(hex("8A4A1A"), 8, 1.4))
	end
	animal[kind](c)
	for _, s in { -1, 1 } do
		c:fill(circle(140 + s * 13, if kind == "toad" then 64 else 82, 4.6), wax(BLACK, 6, 1.6))
	end
	local y = if kind == "goose" then 118 elseif kind == "goat" then 114 else 108
	stroke(c, curve({ 126, y - 3, 140, y + 5, 154, y - 3 }, 6), 2.6, hex("B4302A"), 12)
	draw(c, poly(curve({ 108, 62, 114, 40, 140, 32, 166, 40, 172, 62 }, 5), 2), YELLOW, 27, edge)
	stroke(c, { 98, 64, 182, 62 }, 7, hex("D9A012"), 28)
end

local function zzz(c: Canvas, x0: number, y0: number, dx: number)
	for i = 0, 2 do
		local x, y, k = x0 + i * dx, y0 - i * 22, 7 + i * 3
		stroke(c, { x, y, x + k, y, x, y + k * 1.2, x + k, y + k * 1.2 }, 3, hex("8A55B0"), i)
	end
end
local prop: { [string]: (Canvas) -> () } = {}
function prop.driver(c)
	draw(c, minus(circle(252, 152, 34), circle(252, 152, 25)), hex("5A3A6A"), 3)
	for i = 0, 2 do
		local a = math.rad(90 + i * 120)
		stroke(c, { 252, 152, 252 + math.cos(a) * 28, 152 + math.sin(a) * 28 }, 6, hex("5A3A6A"), i + 2)
	end
end
function prop.blankets(c)
	for i, col in { "D3402F", "3F7FC0", "E58AA0" } do
		draw(c, box(246, 177 - i * 17, 36, 9, 5), hex(col), i + 2)
	end
end
function prop.cocoa(c)
	draw(c, minus(circle(276, 158, 15), circle(276, 158, 8)), hex("3F7FC0"), 4)
	draw(c, box(248, 156, 25, 25, 4), hex("3F7FC0"), 3)
	stroke(c, { 226, 134, 270, 133 }, 7, hex("6A3A22"), 2)
	for i = -1, 1 do
		local x = 248 + i * 13
		stroke(c, curve({ x, 122, x + 5, 110, x - 5, 100, x + 2, 86 }, 5), 2.6, hex("8A8F98"), i + 4)
	end
end
function prop.catcher(c)
	local blob = curve({ 218, 176, 222, 136, 250, 116, 278, 138, 282, 176, 262, 168, 250, 180, 236, 168, 218, 176 }, 5)
	draw(c, poly(blob, 2), hex("5FBF4A"), 3)
	draw(c, circle(250, 144, 13), hex("F4F0E4"), 4, BLACK)
	c:fill(circle(252, 146, 5), wax(BLACK, 5, 1.6))
	stroke(c, curve({ 240, 164, 250, 169, 262, 163 }, 4), 2.4, BLACK, 6)
	stroke(c, curve({ 250, 116, 252, 100, 264, 94 }, 4), 3, hex("5FBF4A"), 7)
end
function prop.comfort(c)
	-- a small one holds the paw
	local fur = hex("D98A4A")
	draw(c, oval(256, 206, 20, 18), fur, 3)
	for _, s in { -1, 1 } do
		draw(c, oval(256 + s * 8, 178, 5, 16, s * 10), fur, 4 + s)
		c:fill(circle(256 + s * 7, 203, 2.8), wax(BLACK, 5, 1.6))
	end
	stroke(c, curve({ 250, 213, 256, 217, 262, 213 }, 4), 2.2, BLACK, 6)
	draw(c, poly({ 246, 224, 266, 224, 274, 262, 238, 262 }, 4), hex("3F7FC0"), 7)
	stroke(c, { 246, 230, 236, 184 }, 6, fur, 8)
	local heart = both(circle(206, 112, 9), circle(222, 112, 9), poly({ 197, 115, 231, 115, 214, 137 }, 2))
	c:fill(rough(heart, 1, 6, 2), wax(hex("D3402F"), 3, 1.3))
end
function prop.fixer(c)
	stroke(c, { 236, 178, 268, 118 }, 11, hex("7A8494"), 3)
	draw(c, minus(circle(272, 108, 18), poly({ 272, 108, 268, 80, 296, 92 }, 1)), hex("7A8494"), 4)
	for i, p in { { 216, 118 }, { 226, 98 }, { 298, 142 } } do
		c:fill(rough(star(p[1], p[2], 10, 4, 5, i * 20), 0.6, 5, i), wax(hex("F08A1E"), i, 1.3))
	end
end
function prop.rescuer(c)
	draw(c, box(246, 162, 16, 21, 5), hex("F2B632"), 3, BROWN)
	stroke(c, curve({ 232, 140, 246, 122, 260, 140 }, 5), 3, BROWN, 4)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local x, y = math.cos(a), math.sin(a)
		stroke(c, { 246 + x * 27, 162 + y * 31, 246 + x * 38, 162 + y * 42 }, 2.6, hex("F2B632"), i)
	end
	for i = 0, 15 do
		local x, y = 20 + (i * 71) % 270, 22 + (i * 37) % 150
		if x < 80 or x > 200 then
			stroke(c, { x, y, x - 4, y + 15 }, 2.2, hex("5F9AD0"), i)
		end
	end
end
function prop.lamps(c)
	draw(c, circle(248, 134, 23), hex("F7DC4A"), 3, hex("C98A12"))
	draw(c, box(248, 164, 9, 9, 2), hex("8A8F98"), 4)
	for i = 0, 8 do
		local a = math.rad(150 + i * 30)
		local x, y = math.cos(a), math.sin(a)
		stroke(c, { 248 + x * 31, 134 + y * 31, 248 + x * 45, 134 + y * 45 }, 3, hex("F2A81E"), i)
	end
end
function prop.friend(c)
	-- a yellow ball with two feet: somebody whose hood is shut
	draw(c, circle(254, 226, 30), YELLOW, 3, hex("B07A10"))
	c:fill(rough(circle(248, 224, 13), 1, 6, 2), wax(BLACK, 4, 1.1))
	for _, s in { -1, 1 } do
		c:fill(circle(248 + s * 5, 222, 2.4), wax(WHITE, 5, 1.6))
		draw(c, oval(254 + s * 14, 262, 11, 6), hex("4A5A8A"), 6 + s)
	end
	stroke(c, { 236, 178, 244, 200 }, 6, hex("8A5A3A"), 7)
end
function prop.song(c)
	local notes: { { any } } =
		{ { 218, 128, "D3402F" }, { 256, 106, "3F7FC0" }, { 284, 146, "5FA04A" }, { 34, 128, "8A55B0" } }
	for i, p in notes do
		local x, y, col = p[1], p[2], hex(p[3])
		draw(c, oval(x, y, 8, 6, -20), col, i)
		stroke(c, { x + 7, y - 2, x + 7, y - 31, x + 18, y - 24 }, 3.4, col, i + 2)
	end
end
function prop.passenger(c)
	draw(c, box(246, 196, 34, 10, 4), hex("3F9A8A"), 3)
	draw(c, box(276, 168, 9, 34, 4), hex("3F9A8A"), 4)
	stroke(c, { 220, 206, 220, 240 }, 5, hex("6A5A50"), 5)
	stroke(c, { 276, 206, 276, 240 }, 5, hex("6A5A50"), 6)
	zzz(c, 216, 134, 24)
end
-- carried a kid that was asleep
prop["sleep"] = function(c)
	draw(c, oval(214, 190, 40, 16), hex("5F9AD0"), 3)
	draw(c, oval(252, 180, 19, 17), hex("D98A4A"), 4)
	stroke(c, { 246, 180, 254, 182 }, 2.6, BLACK, 5)
	zzz(c, 246, 148, 18)
end
New.animals, New.props = animal, prop

function New.first()
	-- ---------------------------------------------------- the title: the box of the destination roll
	paint("rollcase", 940, 300, 1.05, function(c)
		local case = box(466, 142, 448, 122, 34)
		local window = box(466, 142, 392, 74, 12)
		Goods.shadow(c, case, 20, 0.75)
		c:fill(minus(case, window), Goods.enamel(case, hex("B4362A"), 290, 5))
		-- a brass frame around the glass
		local frame = minus(box(466, 142, 404, 86, 18), window)
		c:fill(minus(grow(frame, 2), window), function()
			return 0.14, 0.05, 0.05, 0.55
		end, nil, 3)
		c:fill(frame, Goods.brass(frame, 50, 232, 4, 4))
		c:cut(window)
		Goods.gloss(c, box(466, 38, 440, 14, 10), 466, 34, 820, 34, 0.75)
		for _, x in { 40, 892 } do
			for _, y in { 44, 240 } do
				Goods.screw(c, x, y, 7, x + y)
			end
		end
		for i, p in { { 118, 252 }, { 853, 50 }, { 640, 256 } } do
			Goods.chip(c, p[1], p[2], 3.4 + i * 0.8, i + 3)
		end
	end)
	paint("rollcloth", 400, 160, 1.1, function(c)
		-- black oiled cloth. Light from the lamp behind it, a fold where it goes round the bar
		c:fill(box(200, 80, 202, 82), function(x, y)
			local v = (y - 80) / 80
			local k = 0.105 + noise(x * 0.012, y * 0.02, 3) * 0.018
			k += math.abs((x * 1.3) % 3 - 1.5) * 0.006 + math.abs((y * 1.3) % 3 - 1.5) * 0.006
			k *= 1.16 - v * v * 0.95
			return k * 1.02, k * 0.92, k * 1.14, 1
		end)
	end)
	paint("rollglass", 784, 148, 0.7, function(c)
		-- shadow of the frame, a soft light lying over the glass
		c:fill(box(392, 74, 392, 74, 12), function(x, y, d)
			local e = smooth(-16, 0, d + (if y < 60 then 7 else 0))
			local t = x + y * 0.7
			local beam = math.exp(-((t - 190) / 46) ^ 2) * 0.1 + math.exp(-((t - 270) / 16) ^ 2) * 0.07
			local lit = if beam > e * 0.75 then 1 else 0
			return lit, lit, lit * 0.9, math.max(e * 0.75, beam)
		end)
	end)
	paint("chain", 26, 60, 1.6, function(c)
		-- two links that repeat
		local a = minus(box(12, 15, 7.5, 13, 7.5), box(12, 15, 3.4, 8.6, 3.4))
		for _, s in { a, box(12, 45, 2.6, 16, 2.6), box(12, -2, 2.6, 6, 2.6) } do
			c:fill(moved(s, 1.4, 2), function()
				return 0.05, 0.02, 0.05, 0.45
			end, nil, 2)
			c:fill(s, Goods.brass(s, 0, 60, 2, 1.6))
		end
	end)
	-- ---------------------------------------------------- what you can do: red stops, green lets in
	for name, colour in
		{ badge_red = hex("BC3A2C"), badge_green = hex("2C7A5C"), badge_teal = Look.TEAL } :: { [string]: Color3 }
	do
		paint(name, 104, 112, 1.6, function(c)
			local s = minus(box(52, 52, 44, 44, 13), circle(52, 17, 4.6))
			Goods.shadow(c, s, 9, 0.6)
			c:fill(s, Goods.enamel(s, colour, 100, 4.4))
			Goods.gloss(c, s, 52, 52, 64, 86, 0.9)
			Goods.chip(c, 88, 84, 3, 4)
		end)
	end
	-- a tin strip with a blue line for one word below the sign. Stretched in the middle
	paint("tin", 120, 52, 1.6, function(c)
		local s = box(59, 24, 55, 19, 9)
		Goods.shadow(c, s, 6, 0.6)
		c:fill(s, function(x, y, d)
			local k = 1.04 - (y - 5) / 38 * 0.14 + noise(x * 0.05, y * 0.2, 2) * 0.05
			local f = Goods.facing(s, x, y) * math.exp(-((d + 2) / 2) ^ 2) * 0.08
			if d > -1.2 then
				return 0.24, 0.18, 0.2, 1
			end
			return 0.97 * k + f, 0.91 * k + f, 0.77 * k + f, 1
		end)
		c:fill(minus(grow(s, -4), grow(s, -5.4)), function()
			return 0.13, 0.26, 0.54, 0.8
		end)
	end)
	-- ---------------------------------------------------- the ring that runs out. White halves, coloured by the label
	for i, name in { "ring_right", "ring_left" } do
		local side = if i == 1 then 1 else -1
		paint(name, 120, 120, 1.4, function(c)
			c:fill(
				within(ring(60, 60, 49, 11), function(x)
					return (60 - x) * side
				end),
				function(_, y)
					local k = 1.04 - y / 120 * 0.16
					return k, k, k, 1
				end
			)
		end)
	end
	paint("ring_back", 120, 120, 1.4, function(c)
		Goods.shadow(c, circle(60, 60, 57), 4, 0.35)
		c:fill(ring(60, 60, 49, 16), hex("3A2230"))
		-- the dial is light: a dark one was a black hole in the storm
		c:fill(ring(60, 60, 49, 12), function(_, y)
			local k = 1 - y / 120 * 0.12
			return 0.95 * k, 0.88 * k, 0.74 * k, 1
		end)
	end)
end

function New.fill()
	-- ---------------------------------------------------- the shift report
	paint("repsheet", 560, 620, 1, function(c)
		local s = function(x: number, y: number): number
			return box(276, 304, 262, 290, 2)(x, y) + noise(x * 0.02, y * 0.02, 3) * 1.6
		end
		Goods.shadow(c, moved(s, 3, 3), 9, 0.4)
		-- the carbon copy below it
		c:fill(moved(s, 3.4, 4), hex("E3CFA2"))
		c:fill(s, Goods.paper(s, hex("F8ECD0"), 9, 0.8))
		c:fill(grow(s, -2), function(x, y)
			local k = fbm(x * 0.02, y * 0.02, 4, 3)
			return 0.62, 0.42, 0.22, smooth(0.05, 0.5, k) * 0.09
		end)
		-- somebody put a mug on it
		c:fill(within(s, rough(ring(486, 560, 44, 4), 1.4, 9, 2)), function(x, y)
			return 0.5, 0.29, 0.13, 0.14 + noise(x * 0.05, y * 0.05, 3) * 0.12
		end)
		Goods.fibres(c, s, 560, 620, 190, 7)
	end)
	paint("polaroid", 150, 176, 1.5, function(c)
		local s = rough(box(72, 84, 66, 78, 2), 0.3, 6, 2)
		Goods.shadow(c, s, 7, 0.55)
		c:fill(s, Goods.paper(s, hex("FFFBF0"), 7, 0.35))
		c:fill(box(72, 72, 57, 57, 1), function(x, y)
			-- the wall of the hall, a lamp somewhere above
			local g = smooth(90, 6, math.sqrt((x - 60) ^ 2 + (y - 40) ^ 2))
			local k = 0.72 + g * 0.42 + noise(x * 0.05, y * 0.09, 3) * 0.08
			return 0.27 * k, 0.5 * k, 0.45 * k, 1
		end)
	end)
	paint("polaglass", 150, 176, 1, function(c)
		local p = box(72, 72, 57, 57, 1)
		c:fill(
			within(p, function(x, y)
				return math.abs(x + y * 0.5 - 74) - 13
			end),
			function()
				return 1, 1, 1, 0.13
			end,
			nil,
			5
		)
		c:fill(minus(p, grow(p, -1.2)), function()
			return 0.15, 0.1, 0.12, 0.55
		end)
	end)
	-- what a rubber stamp with a word in it leaves: the frame, white, coloured by the label. Stretched in the middle
	paint("stampframe", 200, 100, 1.5, function(c)
		local s = box(100, 50, 92, 42, 9)
		c:fill(minus(s, grow(s, -5)), WHITE)
		c:fill(minus(grow(s, -9), grow(s, -10.8)), WHITE)
		c:each(function(x, y, r, g, b, a)
			local miss = smooth(0.14, 0.5, fbm(x * 0.07, y * 0.07, 8, 4) + noise(x * 0.9, y * 0.9, 3) * 0.32)
			return r, g, b, a * (0.96 - miss * 0.7)
		end)
	end)
	paint("homestamp", 130, 54, 1.7, function(c)
		-- on a photograph: cream below the ink, so that it can be read
		local s = box(65, 27, 59, 21, 6)
		c:fill(rough(s, 0.6, 5, 2), hex("FDF6E2"))
		c:fill(minus(grow(s, -2), grow(s, -5)), hex("2C7A5C"))
		c:each(function(x, y, r, g, b, a)
			local miss = smooth(0.2, 0.6, fbm(x * 0.1, y * 0.1, 5, 3) + noise(x * 1.1, y * 1.1, 3) * 0.3)
			return r, g, b, a * (0.98 - miss * 0.5)
		end)
	end)
	paint("squiggle", 150, 50, 1.6, function(c)
		-- a name nobody can read
		local p = curve({ 8, 34, 24, 12, 30, 36, 44, 14, 52, 34, 64, 18, 74, 32, 88, 20, 100, 30, 142, 16 }, 7)
		c:fill(pen(p, 3), Goods.ink(hex("2A4BA0"), 3, 0.5))
	end)
	-- ---------------------------------------------------- the drawing of the kids
	paint("kidpaper", 300, 372, 1.2, function(c)
		local s = function(x: number, y: number): number
			return box(146, 180, 138, 172, 2)(x, y) + noise(x * 0.03, y * 0.03, 8) * 1.4
		end
		Goods.shadow(c, s, 10, 0.5)
		c:fill(s, Goods.paper(s, hex("FBFAF2"), 6, 0.3))
		c:fill(grow(s, -1), function(x, y)
			local a = math.max(smooth(1, 0.35, math.abs((x - 6) % 18 - 9)), smooth(1, 0.35, math.abs((y - 4) % 18 - 9)))
			return 0.42, 0.62, 0.78, a * 0.34
		end)
		-- was folded once
		c:fill(within(s, box(146, 188, 140, 1.4)), function()
			return 0.3, 0.3, 0.4, 0.16
		end, nil, 2)
		c:fill(within(s, box(146, 190.4, 140, 1)), function()
			return 1, 1, 1, 0.5
		end, nil, 1)
	end)
	paint("dr_scene", 300, 300, 1.2, function(c)
		local sun, green = hex("F7A21E"), hex("4E9A3E")
		draw(c, circle(262, 40, 19), sun, 3)
		for i = 0, 8 do
			local a = i / 9 * math.pi * 2
			local x, y = math.cos(a), math.sin(a)
			stroke(c, { 262 + x * 25, 40 + y * 25, 262 + x * 35, 40 + y * 35 }, 4, sun, i)
		end
		stroke(c, curve({ 6, 282, 60, 274, 120, 284, 190, 276, 294, 284 }, 8), 9, green, 5)
		for i = 0, 8 do
			local x = 16 + i * 34 + (i * 17) % 11
			stroke(c, { x, 279, x + 4, 268 }, 3, green, i)
		end
		-- a flower
		stroke(c, { 30, 276, 32, 250 }, 3, green, 3)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			c:fill(circle(32 + math.cos(a) * 7, 243 + math.sin(a) * 7, 4.6), wax(hex("E0608A"), i, 1.2))
		end
		c:fill(circle(32, 243, 3.6), wax(YELLOW, 2, 1.5))
	end)
	for kind in animal do
		paint("dr_" .. kind, 300, 300, 1.2, function(c)
			body(c, kind)
		end)
	end
	paint("dr_stripe", 300, 300, 1.2, function(c)
		local coat = poly({ 114, 130, 166, 130, 190, 238, 90, 238 }, 6)
		c:fill(rough(within(coat, box(140, 216, 60, 8)), 1.2, 7, 2), wax(WHITE, 3, 1.5))
		for _, p in { { 78, 161, 84, 182 }, { 202, 157, 199, 178 } } do
			c:fill(rough(pen(p, 7), 0.8, 6, 2), wax(WHITE, 4, 1.5))
		end
	end)
	for what, fn in prop do
		paint("dr_p_" .. what, 300, 300, 1.2, fn)
	end
	-- ---------------------------------------------------- masking tape with handwriting. Stretched in the middle
	paint("mask", 220, 60, 1.6, function(c)
		local s = function(x: number, y: number): number
			local e = math.max(math.abs(y - 28) - 22, math.abs(x - 108) - 102 + math.abs((y * 0.9) % 6 - 3) * 0.9)
			return e + noise(x * 0.05, y * 0.05, 2) * 0.8
		end
		Goods.shadow(c, s, 3, 0.4)
		c:fill(s, function(x, y)
			local k = 1 + noise(x * 0.6, y * 0.05, 4) * 0.08 + noise(x * 0.04, y * 0.05, 7) * 0.09
			k -= smooth(0.1, 0.6, fbm(x * 0.03, y * 0.05, 9, 3)) * 0.16
			return 0.94 * k, 0.86 * k, 0.64 * k, 0.97
		end)
	end)
	-- ---------------------------------------------------- a cloth label, sewn on. Stretched
	for name, colour in
		{ label_bad = hex("9A3A34"), label_good = hex("2F7F6B"), label_job = hex("2B4A86") } :: { [string]: Color3 }
	do
		paint(name, 200, 64, 1.5, function(c)
			local s = rough(box(98, 30, 92, 24, 6), 0.5, 4, 3)
			Goods.shadow(c, s, 6, 0.5)
			c:fill(s, Goods.felt(s, colour, 4))
			local list: { { number } } = {}
			for i = 0, 11 do
				table.insert(list, { 14 + i * 14.4, 11.5, 22 + i * 14.4, 11.5 })
				table.insert(list, { 14 + i * 14.4, 48.5, 22 + i * 14.4, 48.5 })
			end
			for i = 0, 2 do
				table.insert(list, { 11, 17 + i * 11, 11, 23 + i * 11 })
				table.insert(list, { 185, 17 + i * 11, 185, 23 + i * 11 })
			end
			Goods.stitch(c, list, hex("F3E4C2"), 2)
		end)
	end
	paint("arrowedge", 96, 96, 1.6, function(c)
		-- at the edge of the picture: over there. A drop of blue enamel, its point outwards, a cream arrowhead in it
		local s = both(circle(40, 46, 28), poly({ 86, 46, 56, 22, 56, 70 }, 4))
		Goods.shadow(c, s, 8, 0.6)
		c:fill(s, Goods.enamel(s, Look.BLUE, 96, 3.6))
		Goods.gloss(c, circle(40, 46, 28), 40, 46, 44, 56, 0.8)
		c:fill(rough(pen({ 34, 32, 50, 46, 34, 60 }, 8), 0.3, 6, 2), hex("FFF3DA"))
	end)
	paint("roadsign", 620, 170, 0.9, function(c)
		-- the new trip: a road sign that shows for a moment. Stretched
		local s = box(306, 78, 296, 66, 16)
		Goods.shadow(c, s, 13, 0.6)
		c:fill(s, Goods.enamel(s, Look.BLUE, 160, 6))
		Goods.gloss(c, s, 306, 76, 480, 128, 0.8)
		Goods.screw(c, 34, 78, 7, 20)
		Goods.screw(c, 578, 78, 7, 70)
	end)
end

return New
