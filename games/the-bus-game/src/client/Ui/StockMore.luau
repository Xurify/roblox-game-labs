--!strict
--!native
-- StockMore: the second half of Stock: paper strips, wishes, clipboard, log book, photographs, gauges.
local Canvas = require(script.Parent.Canvas)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)

local More = {}
type Canvas = Canvas.Canvas
type Shape = Canvas.Shape
type Sky = (Color3, Color3, number, number, number) -> Canvas.Shader
type Dab = (Canvas, Shape, Color3, any?) -> ()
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
local INK = hex("3A2230")

-- fine wavy lines like on old tickets
function More.guilloche(c: Canvas, s: Shape, colour: Color3, k: number, gap: number, wave: number, seed: number)
	c:fill(s, function(x, y)
		local v = y + math.sin(x / wave + seed) * 5 + math.sin(x / wave * 2.3 + seed * 2 + y * 0.02) * 2.4
		local d = math.abs(v % gap - gap / 2)
		local u = y - math.sin(x / wave + seed) * 5 - math.sin(x / wave * 1.7 + 2) * 3
		local e = math.abs(u % gap - gap / 2)
		local a = smooth(0.75, 0.25, d) + smooth(0.75, 0.25, e) * 0.8
		return colour.R, colour.G, colour.B, math.min(1, a) * k
	end)
end

function More.fill(patches: { [string]: any })
	-- the paper that rolls behind the glass of the strip: evening hills and a road, repeats every 400
	paint("strip", 400, 240, 1.2, function(c)
		local all = box(200, 120, 220, 140)
		local turn = math.pi * 2 / 400
		c:fill(all, function(x, y)
			local v = y / 240
			local k = 1 + noise(y * 0.2, math.sin(x * turn) * 1.5, math.cos(x * turn) * 1.5) * 0.1
			local t = hex("8FC0C4"):Lerp(hex("FBE0A6"), smooth(0.05, 0.62, v))
			return t.R * k, t.G * k, t.B * k, 1
		end)
		local function hill(base: number, h1: number, h2: number, off: number): Shape
			return function(x, y)
				return base - math.sin(x * turn + off) * h1 - math.sin(x * turn * 3 + off * 2) * h2 - y
			end
		end
		for i, l in
			{ { 128, 13, 6, 0.4, "A9C5A0" }, { 158, 9, 6, 2.2, "8DB27E" }, { 190, 4, 2, 4, "6F9A62" } } :: { any }
		do
			local s = hill(l[1], l[2], l[3], l[4])
			local col = hex(l[5])
			c:fill(s, function(x, y)
				local k = 1
					+ noise(math.sin(x * turn) * 6, y * 0.2, math.cos(x * turn) * 6 + i) * 0.16
					+ smooth(0, 14, -s(x, y)) * -0.06
				return col.R * k, col.G * k, col.B * k, 1
			end)
		end
		-- the road
		local road = box(200, 217, 240, 11)
		c:fill(grow(road, 2), INK)
		c:fill(road, function(x, y)
			local k = 1 + noise(math.sin(x * turn) * 9, y * 0.4, math.cos(x * turn) * 9) * 0.12
			return 0.5 * k, 0.43 * k, 0.47 * k, 1
		end)
		for i = 0, 9 do
			c:fill(box(20 + i * 40, 217, 9, 1.5, 1), hex("F6E3B4"))
		end
		c:fill(box(200, 236, 240, 6), hex("5E8A52"))
	end)
	paint("stripcase", 1000, 150, 1.02, function(c)
		-- painted wood, a brass lip around the glass, a knob at each end that winds the paper
		local s = box(500, 75, 498, 73, 16)
		c:fill(s, Goods.wood(hex("8A4A34"), 3))
		c:fill(minus(s, grow(s, -3)), function(x, y)
			local f = Goods.facing(s, x, y)
			return if f > 0 then 1 else 0.05,
				if f > 0 then 0.85 else 0.02,
				if f > 0 then 0.6 else 0.06,
				math.abs(f) * 0.45
		end)
		local hole = box(500, 75, 452, 61, 8)
		local lip = grow(hole, 6)
		c:fill(moved(lip, 0.6, 2), function()
			return 0.05, 0.03, 0.08, 0.5
		end, nil, 5)
		c:fill(minus(lip, hole), Goods.brass(lip, 8, 142, 3, 3))
		for _, x in { 21, 979 } do
			local area = { x - 20, 50, x + 20, 100 }
			c:fill(circle(x + 0.6, 78, 14.5), function()
				return 0.05, 0.03, 0.08, 0.55
			end, area, 5)
			c:fill(circle(x, 75, 13), Goods.brass(circle(x, 75, 13), 60, 90, 4, 3), area)
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				c:fill(
					pen(
						{ x + math.cos(a) * 10, 75 + math.sin(a) * 10, x + math.cos(a) * 13, 75 + math.sin(a) * 13 },
						1.3
					),
					hex("6A431F"),
					area
				)
			end
			c:fill(circle(x, 75, 4.4), Goods.brass(circle(x, 75, 4.4), 68, 82, 6, 2), area)
		end
		for _, p in { { 30, 24 }, { 970, 24 }, { 30, 126 }, { 970, 126 } } do
			Goods.screw(c, p[1], p[2], 4.4, p[1] + p[2])
		end
		c:cut(hole)
	end)
	paint("stripglass", 904, 122, 0.6, function(c)
		c:fill(box(452, 61, 452, 61, 8), function(x, y, d)
			local a = smooth(-14, 0, d) * 0.4 + smooth(16, 0, y) * 0.3
			local band = smooth(26, 18, math.abs(x + y * 0.6 - 610)) + smooth(10, 5, math.abs(x + y * 0.6 - 662))
			if band * 0.09 > a then
				return 1, 1, 1, band * 0.09
			end
			return 0.1, 0.05, 0.1, a
		end)
	end)
	-- ---------------------------------------------------- wishes, with all their stitches
	for _, want in { "cold", "thirsty", "fight", "asleep", "scared" } do
		local col = patches[want]
		local function cloth(c: Canvas, sewn: boolean)
			local s = rough(circle(80, 78, 70), 1.6, 9, 3)
			Goods.shadow(c, s, 8, 0.5)
			c:fill(s, Goods.felt(s, col.rim, 2))
			local ground = rough(circle(80, 78, 56), 0.9, 8, 5)
			c:fill(moved(ground, 0.5, 1.5), function()
				return 0.1, 0.05, 0.12, 0.35
			end, nil, 3)
			c:fill(ground, Goods.felt(ground, col.ground, 7))
			Goods.pictoFelt(c, col.draw, 80, 79, 46, col)
			if sewn then
				Goods.stitch(c, Goods.around(80, 78, 63.5, 17, 0.62, 2), hex("FFF1D2"), 4.4)
			end
		end
		paint("wish_" .. want, 160, 160, 1.4, function(c)
			cloth(c, true)
		end)
	end

	-- ---------------------------------------------------- what is said
	paint("bubble", 140, 110, 1.6, function(c)
		-- a piece of drawing paper, cut with small scissors. Stretched in the middle
		local s = function(x: number, y: number): number
			local a = box(70, 52, 60, 42, 26)(x, y)
			return a + noise(x * 0.09, y * 0.09, 2) * 1.2
		end
		Goods.shadow(c, s, 8, 0.45)
		c:fill(grow(s, 1.6), INK)
		c:fill(s, Goods.paper(s, hex("FFF8E6"), 5, 0.35))
	end)
	paint("bubbletail", 44, 40, 1.8, function(c)
		local s = poly(curve({ 6, 2, 12, 16, 12, 34, 24, 24, 36, 2 }, 5), 0.5)
		c:fill(grow(s, 1.6), INK)
		c:fill(s, hex("FBF1DA"))
		c:cut(box(22, 0, 24, 3.4))
	end)
	paint("tape", 300, 70, 1.5, function(c)
		-- the strip that comes out of the radio, with a row of small holes
		local s = function(x: number, y: number): number
			return math.abs(y - 31) - 25 + math.sin(x / 300 * math.pi * 6) * 0.3
		end
		Goods.shadow(c, s, 7, 0.45)
		local cut = function(x: number, y: number): number
			local dx, dy = x % 12 - 6, y - 50
			return math.sqrt(dx * dx + dy * dy) - 1.7
		end
		c:fill(minus(s, cut), Goods.paper(s, hex("FBEFCB"), 6, 0.4))
		c:fill(minus(within(s, box(150, 11.5, 150, 0.8)), cut), function()
			return 0.82, 0.29, 0.22, 0.7
		end)
	end)
	paint("tapeend", 40, 70, 1.5, function(c)
		-- torn off
		local s = function(x: number, y: number): number
			local e = 22 + math.abs((y % 7) - 3.5) * 1.6 + noise(y * 0.3, 2, 1) * 3
			return math.max(math.abs(y - 31) - 25, x - e, -x - 3)
		end
		Goods.shadow(c, s, 7, 0.45)
		c:fill(s, Goods.paper(s, hex("FBEFCB"), 6, 0.4))
		c:fill(within(s, box(10, 11.5, 40, 0.8)), function()
			return 0.82, 0.29, 0.22, 0.7
		end)
	end)
	paint("radio", 156, 132, 1.6, function(c)
		-- a small radio of brown bakelite
		local s = box(76, 66, 66, 52, 20)
		Goods.shadow(c, s, 9, 0.55)
		c:fill(s, function(x, y, d)
			local k = 1.12 - (y - 14) / 104 * 0.4 + noise(x * 0.05, y * 0.05, 3) * 0.12
			k += Goods.facing(s, x, y) * math.exp(-((d + 4) / 3.4) ^ 2) * 0.7
			return 0.5 * k, 0.21 * k, 0.15 * k, 1
		end)
		local cloth = box(62, 66, 40, 38, 12)
		c:fill(grow(cloth, 3.4), Goods.brass(grow(cloth, 3.4), 24, 108, 5, 2.4))
		c:fill(cloth, function(x, y, d)
			local w = (math.floor(x / 2.6) + math.floor(y / 2.6)) % 2
			local k = 0.75 + w * 0.22 + noise(x * 0.1, y * 0.1, 3) * 0.2 - smooth(-8, 0, d) * 0.35
			return 0.86 * k, 0.68 * k, 0.4 * k, 1
		end)
		for i = -1, 1 do
			c:fill(
				within(cloth, box(62, 66 + i * 19, 40, 2.4, 1)),
				Goods.brass(box(62, 66 + i * 19, 40, 2.4, 1), 60 + i * 19, 72 + i * 19, 3, 1.4)
			)
		end
		c:fill(circle(122, 92, 10), Goods.brass(circle(122, 92, 10), 80, 104, 6, 3))
		c:fill(pen({ 122, 92, 127, 85 }, 2), hex("4A2F1E"))
		c:fill(circle(122, 46, 8), Goods.brass(circle(122, 46, 8), 38, 54, 3, 2))
	end)
	paint("radioframe", 104, 104, 2, function(c)
		-- a round window in the front of the radio: what is behind it only shows in the round
		local hole = circle(52, 52, 36)
		local front = minus(box(52, 52, 44, 42, 13), hole)
		c:fill(front, function(x, y)
			local k = 1.05 - (y - 10) / 84 * 0.3 + noise(x * 0.05, y * 0.05, 3) * 0.12
			return 0.44 * k, 0.18 * k, 0.13 * k, 1
		end)
		c:fill(minus(hole, moved(hole, 0, 5)), function()
			return 0.1, 0.05, 0.08, 0.4
		end, nil, 5)
		local rim = Canvas.ring(52, 52, 38, 7)
		c:fill(grow(rim, 1.4), hex("2B1A20"))
		c:fill(rim, Goods.brass(rim, 12, 92, 3.5, 2))
		for i = 0, 3 do
			local a = math.rad(45 + i * 90)
			local x, y = 52 + math.cos(a) * 48, 52 + math.sin(a) * 48
			c:fill(circle(x, y, 2.6), Goods.brass(circle(x, y, 2.6), y - 3, y + 3, 1.4, 1))
		end
	end)
	paint("radiolamp", 40, 40, 1.8, function(c)
		c:fill(circle(20, 20, 17), function()
			return 1, 0.62, 0.2, 0.5
		end, nil, 14)
		c:fill(circle(20, 20, 5.4), hex("FFC04A"))
		c:fill(circle(18.4, 18, 1.8), hex("FFF6D8"))
	end)

	-- ---------------------------------------------------- pointing
	paint("pawmark", 128, 128, 1.6, function(c)
		-- wet paint, white: the colour comes from the coat
		local function s(x: number, y: number): number
			local d = both(oval(64, 82, 27, 22), circle(64, 89, 19))(x, y)
			for _, p in { { 31, 57, -20 }, { 52, 34, -7 }, { 76, 34, 7 }, { 97, 57, 20 } } do
				d = math.min(d, oval(p[1], p[2], 11, 15, p[3])(x, y))
			end
			return d + noise(x * 0.1, y * 0.1, 3) * 1.6
		end
		c:fill(function(x, y)
			return s(x, y) - 5
		end, hex("2B2030"))
		c:fill(function(x, y)
			return s(x, y) - 2.4
		end, hex("FFF6E2"))
		c:fill(s, function(x, y, d)
			local k = 0.98 - (y - 20) / 90 * 0.14 + Goods.facing(s, x, y) * math.exp(-((d + 3) / 3) ^ 2) * 0.3
			return k, k, k, 1
		end)
	end)
	paint("pawring", 128, 128, 1.2, function(c)
		c:fill(ring(64, 64, 56, 5), Color3.new(1, 1, 1))
	end)
	paint("doubt", 110, 140, 1.6, function(c)
		-- a luggage tag with a big question mark in red crayon
		local s = minus(poly({ 24, 40, 40, 20, 66, 20, 82, 40, 82, 122, 24, 122 }, 5), circle(53, 31, 5))
		Goods.shadow(c, s, 7, 0.5)
		c:fill(grow(s, 1.4), INK)
		c:fill(s, Goods.paper(s, hex("F6DFA8"), 5))
		c:fill(ring(53, 31, 7.4, 3), hex("B4473F"))
		local q =
			both(pen(curve({ 40, 66, 43, 54, 54, 50, 66, 57, 65, 70, 55, 78, 53, 90 }, 6), 9), circle(53, 105, 5.4))
		c:fill(rough(q, 1, 2.4, 4), function(x, y)
			local g = noise(x * 0.8, y * 0.8, 3) + noise(x * 1.9, y * 1.9, 5) * 0.6
			return 0.8, 0.22, 0.17, 0.5 + 0.5 * smooth(-0.5, 0.05, g)
		end)
	end)
	paint("word", 180, 46, 1.6, function(c)
		-- a narrow enamel strip for one or two words, cream on blue. Stretched in the middle
		local s = box(90, 21, 84, 16, 8)
		Goods.shadow(c, s, 6, 0.5)
		c:fill(s, Goods.enamel(s, Look.BLUE, 40, 2.6))
	end)
end

-- drawn with a wax crayon: patchy, a little crooked
local function crayon(colour: Color3, seed: number): Canvas.Shader
	return function(x, y)
		local g = noise(x * 0.75, y * 0.75, seed)
			+ noise(x * 1.9, y * 1.9, seed + 3) * 0.6
			+ noise((x + y) * 0.3, 1, seed) * 0.4
		return colour.R, colour.G, colour.B, 0.35 + 0.6 * smooth(-0.55, 0.15, g)
	end
end

function More.late(sky: Sky, dab: Dab)
	-- ---------------------------------------------------- the clipboard of the driver
	paint("board", 620, 700, 0.9, function(c)
		local s = box(306, 362, 292, 318, 22)
		Goods.shadow(c, s, 16, 0.6)
		c:fill(s, Goods.wood(hex("9A5A3A"), 5))
		c:fill(minus(s, grow(s, -5)), function(x, y)
			local f = Goods.facing(s, x, y)
			return if f > 0 then 1 else 0.05,
				if f > 0 then 0.8 else 0.02,
				if f > 0 then 0.55 else 0.06,
				math.abs(f) * 0.5
		end)
	end)
	paint("sheet", 560, 620, 0.9, function(c)
		local s = function(x: number, y: number): number
			return box(276, 304, 262, 290, 3)(x, y) + noise(x * 0.02, y * 0.02, 3) * 1.2
		end
		Goods.shadow(c, s, 8, 0.45)
		c:fill(s, Goods.paper(s, hex("F7EBCD"), 9, 0.7))
		-- ruled like a page of a school book
		c:fill(grow(s, -14), function(_, y)
			return 0.36, 0.55, 0.68, smooth(0.9, 0.3, math.abs((y - 96) % 42 - 21)) * (if y > 100 then 0.26 else 0)
		end)
		c:fill(within(grow(s, -1), box(62, 304, 0.9, 300)), function()
			return 0.82, 0.3, 0.24, 0.45
		end)
		Goods.fibres(c, s, 560, 620, 150, 7)
	end)
	paint("clip", 260, 116, 1.3, function(c)
		local s = both(box(128, 66, 112, 26, 8), box(128, 34, 46, 24, 14))
		Goods.shadow(c, s, 9, 0.55)
		c:fill(s, Goods.brass(s, 8, 94, 5, 4))
		c:cut(circle(128, 30, 9))
		c:fill(ring(128, 30, 11, 3), Goods.brass(ring(128, 30, 11, 3), 18, 42, 3, 1.5))
		Goods.screw(c, 40, 66, 6, 30)
		Goods.screw(c, 216, 66, 6, 110)
	end)
	paint("tick", 60, 60, 1.6, function(c)
		-- a square to tick, drawn with ink
		c:fill(rough(minus(box(30, 30, 21, 21, 3), box(30, 30, 17.6, 17.6, 2)), 0.7, 4, 3), INK)
	end)
	paint("ticked", 60, 60, 1.6, function(c)
		c:fill(rough(pen(curve({ 14, 30, 26, 44, 52, 8 }, 5), 7), 0.8, 3, 2), crayon(hex("C9382B"), 4))
	end)
	paint("wire", 420, 130, 1.1, function(c)
		-- the telephone wire is torn: two poles, two ends, sparks
		for _, s in { -1, 1 } do
			local x = 210 + s * 170
			dab(c, box(x, 70, 5, 56, 1), hex("7A5238"), { y0 = 10, y1 = 130 })
			dab(c, box(x, 28, 24, 4, 1), hex("7A5238"), { y0 = 16, y1 = 46 })
			dab(c, circle(x - s * 18, 20, 5), hex("F2EEE2"), { y0 = 12, y1 = 30, line = 1.2 })
		end
		c:fill(pen(curve({ 58, 20, 90, 62, 130, 84, 168, 76, 180, 92 }, 7), 3), INK)
		c:fill(pen(curve({ 362, 20, 332, 58, 292, 86, 254, 74, 240, 94 }, 7), 3), INK)
		c:fill(star(196, 62, 14, 5, 5, 12), hex("EE9828"))
		c:fill(star(224, 80, 10, 4, 4, 30), hex("D34A38"))
		c:fill(star(214, 44, 7, 3, 4, 0), hex("EE9828"))
	end)
	-- ---------------------------------------------------- the log book
	paint("logbook", 900, 580, 0.9, function(c)
		local cover = box(448, 284, 436, 270, 18)
		Goods.shadow(c, cover, 14, 0.6)
		c:fill(cover, function(x, y, d)
			local k = 1
				+ fbm(x * 0.12, y * 0.12, 3, 3) * 0.35
				+ Goods.facing(cover, x, y) * math.exp(-((d + 4) / 4) ^ 2) * 0.5
			return 0.44 * k, 0.17 * k, 0.15 * k, 1
		end)
		for _, s in { -1, 1 } do
			for i = 2, 0, -1 do
				local p = box(448 + s * (206 + i * 2.6), 282 + i * 1.6, 205, 252, 6)
				c:fill(moved(p, 0, 2), function()
					return 0.1, 0.05, 0.08, 0.3
				end, nil, 4)
				c:fill(p, Goods.paper(p, hex("F4E6C4"), 4 + s + i))
			end
			-- the page bends into the fold
			c:fill(box(448 + s * 206, 282, 205, 252, 6), function(x)
				local v = math.abs(x - 448)
				return 0.16, 0.08, 0.06, smooth(46, 0, v) * 0.42
			end)
			c:fill(box(448 + s * 206, 282, 205, 252, 6), function(x)
				local v = math.abs(x - 448)
				return 1, 1, 0.95, math.exp(-((v - 74) / 30) ^ 2) * 0.18
			end)
			c:fill(grow(box(448 + s * 206, 282, 205, 252, 6), -16), function(_, y)
				return 0.36, 0.5, 0.62, smooth(0.9, 0.3, math.abs((y - 330) % 42 - 21)) * (if y > 330 then 0.3 else 0)
			end)
		end
		-- a ring from a cup, a wet paw
		c:fill(rough(ring(744, 466, 38, 4), 1.4, 9, 2), function()
			return 0.45, 0.25, 0.12, 0.2
		end)
	end)
	local function sketch(name: string, fn: (Canvas) -> ())
		paint("log_" .. name, 240, 220, 1.2, fn)
	end
	sketch("hitchhiker", function(c)
		local ink, blue = crayon(hex("2B2440"), 2), crayon(hex("4E7A9A"), 5)
		for i = 0, 22 do
			local x, y = 8 + (i * 53) % 224, 6 + (i * 37) % 190
			c:fill(pen({ x, y, x - 5, y + 17 }, 1.6), blue)
		end
		-- very tall, a hat, a coat to the ground
		c:fill(rough(poly({ 92, 84, 130, 84, 144, 204, 78, 204 }, 5), 2, 7, 3), ink)
		c:fill(rough(both(oval(111, 62, 15, 20), box(111, 43, 26, 3.4, 2), box(111, 32, 15, 12, 3)), 1.2, 5, 4), ink)
		c:cut(both(circle(105, 62, 3), circle(117, 62, 3)))
		c:fill(rough(pen(curve({ 96, 96, 74, 90, 66, 62 }, 5), 8), 1.2, 5, 2), ink)
		-- umbrella the wrong way round
		c:fill(rough(within(circle(62, 34, 34), box(62, 54, 40, 14)), 1.2, 5, 8), crayon(hex("B4473F"), 3))
		c:fill(pen({ 62, 78, 62, 28 }, 3), ink)
		-- the sign
		c:fill(rough(pen({ 130, 104, 158, 118 }, 8), 1.2, 5, 2), ink)
		c:fill(rough(box(180, 116, 34, 24, 2, -5), 1.2, 6, 2), crayon(hex("C99A5E"), 6))
		c:fill(minus(box(180, 116, 34, 24, 2, -5), box(180, 116, 32, 22, 2, -5)), ink)
		for i = 0, 2 do
			c:fill(rough(pen({ 156, 108 + i * 9, 202 - i * 6, 104 + i * 9 }, 2.6), 0.7, 3, i), ink)
		end
		c:fill(rough(pen({ 10, 206, 230, 204 }, 4), 1.6, 9, 3), ink)
	end)
	sketch("tapper", function(c)
		local ink = crayon(hex("2B2440"), 2)
		c:fill(rough(box(112, 104, 92, 88, 14), 1.4, 9, 3), crayon(hex("7FA6B4"), 4))
		c:fill(rough(minus(box(112, 104, 98, 94, 16), box(112, 104, 88, 84, 12)), 1.2, 8, 5), ink)
		-- a long hand knocks on the glass, three times
		for i = 0, 4 do
			local y = 78 + i * 13
			c:fill(
				rough(
					pen(
						curve(
							{ 178, 122, 142, y + 6, 108 + math.abs(i - 1) * 5, y, 100 + math.abs(i - 1) * 6, y + 10 },
							5
						),
						9
					),
					0.8,
					4,
					i
				),
				ink
			)
		end
		c:fill(rough(pen({ 176, 116, 236, 150 }, 26), 1.4, 6, 3), ink)
		for i = 0, 2 do
			c:fill(
				pen(curve({ 84 - i * 14, 66 - i * 6, 74 - i * 16, 88, 84 - i * 14, 110 + i * 6 }, 6), 3.4),
				crayon(hex("D34A38"), i + 2)
			)
		end
	end)
	sketch("fire", function(c)
		local ink = crayon(hex("2B2440"), 2)
		c:fill(rough(box(112, 138, 58, 62, 8), 1.4, 8, 2), crayon(hex("B07A3A"), 4))
		c:fill(minus(box(112, 138, 60, 64, 9), box(112, 138, 56, 60, 7)), ink)
		c:fill(rough(box(112, 164, 32, 18, 3), 1, 5, 2), ink)
		c:fill(circle(112, 116, 13), ink)
		c:fill(circle(112, 116, 9), crayon(hex("F3E4C2"), 2))
		c:fill(pen({ 112, 116, 119, 109 }, 2.6), crayon(hex("D34A38"), 2))
		for i, f in { { 78, 1 }, { 112, 1.35 }, { 146, 0.95 } } do
			local x, k = f[1], f[2]
			c:fill(
				rough(
					poly(
						curve({
							x,
							78 - 58 * k,
							x + 17 * k,
							78 - 20 * k,
							x + 13,
							78,
							x - 13,
							78,
							x - 17 * k,
							78 - 22 * k,
							x,
							78 - 58 * k,
						}, 5),
						1
					),
					1.6,
					6,
					i
				),
				crayon(hex("E2622F"), i)
			)
			c:fill(
				rough(poly(curve({ x, 78 - 32 * k, x + 8, 66, x, 78, x - 8, 66, x, 78 - 32 * k }, 5), 1), 1, 5, i),
				crayon(hex("F6C23E"), i + 4)
			)
		end
		c:fill(rough(box(202, 150, 17, 46, 9), 1.2, 6, 3), crayon(hex("C9382B"), 3))
		c:fill(pen(curve({ 202, 104, 202, 92, 184, 90 }, 4), 5), ink)
	end)
	-- ---------------------------------------------------- photographs, 250 x 230, picture 226 x 160 at 125, 96
	local PIC = box(125, 96, 110, 80, 1)
	paint("print", 250, 240, 1.2, function(c)
		local s = rough(box(123, 114, 119, 108, 3), 0.4, 8, 3)
		Goods.shadow(c, s, 9, 0.55)
		c:fill(s, Goods.paper(s, hex("FFFBF0"), 8, 0.35))
	end)
	paint("ph_room", 250, 200, 1.2, function(c)
		-- a kitchen at night: wallpaper, a window with rain, a lamp over the table
		c:fill(PIC, function(x, y)
			local stripe = if (x // 11) % 2 == 0 then 1 else 0.93
			local glow = smooth(130, 10, math.sqrt((x - 125) ^ 2 + (y - 50) ^ 2))
			local k = stripe * (0.62 + glow * 0.5) + noise(x * 0.2, y * 0.2, 3) * 0.04
			return 0.86 * k, 0.56 * k, 0.36 * k, 1
		end)
		local w = box(48, 58, 22, 26, 2)
		c:fill(within(PIC, grow(w, 4)), hex("6B4028"))
		c:fill(w, sky(hex("26335A"), hex("4A6A8C"), 30, 86, 3))
		c:fill(pen({ 48, 33, 48, 83 }, 2.4), hex("6B4028"))
		c:fill(pen({ 27, 58, 69, 58 }, 2.4), hex("6B4028"))
		-- plates on a shelf
		c:fill(pen({ 172, 66, 226, 66 }, 4), hex("6B4028"))
		for i = 0, 2 do
			dab(
				c,
				circle(182 + i * 17, 55, 8),
				hex(({ "E8DCC0", "8FC0C4", "E9A08C" })[i + 1]),
				{ y0 = 40, y1 = 70, line = 1.2 }
			)
		end
		c:fill(pen({ 125, 16, 125, 30 }, 1.6), INK)
		c:fill(circle(125, 44, 26), function()
			return 1, 0.85, 0.5, 0.45
		end, nil, 26)
		dab(c, poly({ 113, 30, 137, 30, 149, 46, 101, 46 }, 2), hex("2F7F6B"), { y0 = 22, y1 = 54, line = 1.4 })
	end)
	paint("ph_table", 250, 200, 1.2, function(c)
		local t = within(PIC, box(125, 164, 112, 28, 4))
		c:fill(t, function(x, y)
			local a, b = (x // 10) % 2, (y // 8) % 2
			local k = if (a + b) % 2 == 0 then 1 else 0.82
			local d = 1 - (y - 136) / 50 * 0.3
			return (if k == 1 then 0.95 else 0.8) * d,
				(if k == 1 then 0.9 else 0.33) * d,
				(if k == 1 then 0.78 else 0.27) * d,
				1
		end)
		c:fill(within(PIC, box(125, 136, 112, 1.4)), INK)
		for i, x in { 44, 206 } do
			dab(c, oval(x, 150, 23, 7), hex("F6F0E0"), { y0 = 142, y1 = 160, line = 1.3 })
			c:fill(oval(x, 148, 14, 4), hex(if i == 1 then "D9772E" else "8AA84E"))
		end
		dab(c, box(125, 146, 21, 15, 6), hex("3F7F86"), { y0 = 128, y1 = 166 })
		dab(c, oval(125, 131, 23, 5), hex("F0A050"), { y0 = 122, y1 = 140 })
		for i = -1, 1 do
			local x = 125 + i * 11
			c:fill(pen(curve({ x, 124, x + 4, 116, x - 4, 107, x + 2, 98 }, 5), 2.6), function()
				return 1, 1, 1, 0.55
			end)
		end
	end)
	paint("ph_hill", 250, 200, 1, function(c)
		c:fill(PIC, sky(hex("7FB4BC"), hex("F8D79A"), 16, 130, 4))
		c:fill(within(PIC, rough(both(oval(60, 170, 110, 50), oval(210, 178, 90, 56)), 2, 12, 3)), hex("86AD74"))
		c:fill(within(PIC, box(125, 166, 120, 14)), hex("7B6A76"))
		for i = 0, 6 do
			c:fill(within(PIC, box(26 + i * 36, 166, 9, 1.4)), hex("F6E3B4"))
		end
	end)
	paint("ph_water", 250, 200, 1, function(c)
		c:fill(PIC, sky(hex("7E93B4"), hex("F3C79A"), 16, 120, 6))
		c:fill(
			within(PIC, function(x, y)
				return 122 + math.sin(x * 0.13) * 3 - y
			end),
			function(x, y)
				local k = 1 + noise(x * 0.05, y * 0.3, 3) * 0.3 - (y - 120) / 60 * 0.3
				return 0.24 * k, 0.5 * k, 0.6 * k, 1
			end
		)
	end)
	paint("ph_waves", 250, 200, 1, function(c)
		c:fill(
			within(PIC, function(x, y)
				return 150 + math.sin(x * 0.17 + 1) * 4 - y
			end),
			function(x, y, d)
				local k = 1 + noise(x * 0.05, y * 0.3, 5) * 0.25
				local foam = smooth(-4, -1, d) * 0.6
				return 0.16 * k + foam, 0.4 * k + foam, 0.5 * k + foam, 1
			end
		)
	end)
	paint("ph_log", 160, 80, 1.3, function(c)
		-- a tree, cut clean
		dab(c, box(70, 44, 56, 22, 6), hex("7A5238"), { y0 = 16, y1 = 74 })
		dab(c, oval(127, 44, 14, 22), hex("E8C48C"), { y0 = 20, y1 = 70 })
		c:fill(oval(127, 44, 9, 15), hex("CFA066"))
		c:fill(oval(127, 44, 4.5, 8), hex("E8C48C"))
		dab(c, oval(34, 18, 11, 6, -30), hex("6FA05A"), { y0 = 8, y1 = 30 })
	end)
	paint("ph_tomato", 110, 140, 1.4, function(c)
		c:fill(pen(curve({ 54, 96, 50, 66, 58, 40, 50, 16 }, 6), 4), hex("4F7A42"))
		for i, p in { { 36, 62, -30 }, { 72, 52, 28 }, { 36, 34, -24 }, { 66, 22, 30 } } do
			dab(
				c,
				oval(p[1], p[2], 17, 7.5, p[3]),
				hex(if i % 2 == 0 then "6FA05A" else "5E8E4C"),
				{ y0 = p[2] - 14, y1 = p[2] + 14 }
			)
		end
		dab(c, circle(74, 72, 12), hex("9CC25A"), { y0 = 56, y1 = 88 })
		dab(c, box(55, 112, 28, 21, 3), hex("A6492F"), { y0 = 86, y1 = 136 })
		c:fill(box(55, 112, 27, 6, 0), hex("E9B44C"))
	end)
	paint("strap", 90, 34, 1.8, function(c)
		-- yellowed tape
		local s = function(x: number, y: number): number
			local e = 38 + math.abs((y % 5) - 2.5)
			return math.max(math.abs(y - 16) - 11, math.abs(x - 45) - e)
		end
		c:fill(s, function(x, y)
			local k = 1 + noise(x * 0.2, y * 0.2, 2) * 0.12
			return 0.93 * k, 0.84 * k, 0.58 * k, 0.78
		end)
	end)
	-- ---------------------------------------------------- caught: a storm glass
	paint("gauge", 280, 286, 1.2, function(c)
		local s = circle(139, 138, 128)
		Goods.shadow(c, s, 13, 0.6)
		c:fill(s, Goods.brass(s, 10, 266, 5, 9))
		local face = circle(139, 138, 108)
		c:fill(grow(face, 3), hex("4A2F1E"))
		c:fill(face, Goods.paper(face, hex("F6EBCE"), 3, 1.2))
		local function deg(x: number, y: number): number
			return (math.deg(math.atan2(y - 138, x - 139)) + 90 + 360) % 360
		end
		-- the storm fills the face from the left, light on the right
		c:fill(within(ring(139, 138, 82, 34), box(139, 138, 200, 200)), function(x, y)
			local a = deg(x, y)
			local k = if a > 180 then a - 360 else a
			if math.abs(k) > 122 then
				return 0, 0, 0, 0
			end
			local v = (k + 122) / 244
			local t = hex("262B45"):Lerp(hex("F2B63A"), v ^ 1.4)
			local n = 1 + noise(x * 0.06, y * 0.06, 3) * 0.3
			return t.R * n, t.G * n, t.B * n, 0.92
		end)
		for i = 0, 12 do
			local a = math.rad(-122 + i * 244 / 12 - 90)
			local l = if i % 3 == 0 then 15 else 8
			c:fill(
				pen({
					139 + math.cos(a) * 100,
					138 + math.sin(a) * 100,
					139 + math.cos(a) * (100 - l),
					138 + math.sin(a) * (100 - l),
				}, if i % 3 == 0 then 3.4 else 2),
				INK
			)
		end
		c:fill(face, function(_, y, d)
			return 0.1, 0.05, 0.1, smooth(-16, 0, d) * 0.4 + smooth(60, 0, y - 24) * 0.12
		end)
	end)
	paint("needle", 34, 220, 1.6, function(c)
		-- turns around its middle at 17, 110
		local s = both(
			poly({ 13.6, 116, 15.6, 16, 18.4, 16, 20.4, 116 }, 0.6),
			poly({ 14, 110, 20, 110, 22, 146, 12, 146 }, 2)
		)
		c:fill(moved(s, 1.4, 3), function()
			return 0.05, 0.03, 0.08, 0.4
		end, nil, 4)
		c:fill(s, hex("B4302A"))
		c:fill(circle(17, 110, 11), Goods.brass(circle(17, 110, 11), 98, 122, 3, 3))
	end)
	for _, on in { true, false } do
		paint(if on then "lampon" else "lampoff", 60, 74, 1.6, function(c)
			if on then
				c:fill(circle(30, 42, 27), function()
					return 1, 0.72, 0.28, 0.6
				end, nil, 22)
			end
			dab(c, circle(30, 42, 16), hex(if on then "FFD866" else "5E5668"), { y0 = 24, y1 = 62, line = 1.8 })
			c:fill(circle(24.6, 36, 4.4), function()
				return 1, 1, 0.94, if on then 0.95 else 0.35
			end)
			local cap = both(box(30, 18, 11, 7, 3), box(30, 25, 15, 3, 2))
			dab(c, cap, hex("E2AA4E"), { y0 = 8, y1 = 32, line = 1.4 })
		end)
	end
	-- ---------------------------------------------------- where to start: five blocks of tickets
	local grounds: { (Canvas, Shape) -> () } = {
		function(c, p)
			c:fill(p, sky(hex("8FC0C4"), hex("FBE0A6"), 20, 170, 2))
			c:fill(within(p, rough(both(oval(50, 226, 90, 74), oval(170, 232, 90, 66)), 2, 12, 3)), hex("7FAA6A"))
			-- three houses on the hill, somebody is at home in each
			for _, h in
				{
					{ 44, 150, 13, "D9705A", "7A3B4A" },
					{ 82, 156, 11, "EFD29A", "B4502E" },
					{ 152, 154, 15, "7FA6B8", "4A4268" },
				} :: { { any } }
			do
				local x, y, w = h[1], h[2], h[3]
				dab(
					c,
					box(x + w * 0.45, y - w * 1.5, w * 0.16, w * 0.5),
					hex(h[5]),
					{ y0 = y - w * 2, y1 = y, line = 1.2 }
				)
				dab(c, box(x, y, w * 0.82, w * 0.9, 1), hex(h[4]), { y0 = y - w, y1 = y + w, line = 1.4 })
				dab(c, poly({ x - w * 1.1, y - w * 0.8, x, y - w * 1.9, x + w * 1.1, y - w * 0.8 }, 1), hex(h[5]), {
					y0 = y - w * 2,
					y1 = y - w * 0.6,
					line = 1.4,
				})
				c:fill(circle(x, y - w * 0.05, w * 0.7), function()
					return 1, 0.8, 0.36, 0.3
				end, nil, 6)
				c:fill(box(x, y - w * 0.05, w * 0.28, w * 0.34, 1), hex("FFE08A"))
			end
			-- the road, and one puddle that does no harm yet
			c:fill(within(p, box(100, 220, 90, 15)), function(x, y)
				local k = 1 + noise(x * 0.09, y * 0.2, 3) * 0.2 - (y - 206) / 30 * 0.2
				return 0.74 * k, 0.64 * k, 0.54 * k, 1
			end)
			c:fill(within(p, box(100, 205.4, 90, 1.2)), INK)
			dab(c, within(p, oval(150, 224, 18, 4)), hex("7FB0BE"), { y0 = 218, y1 = 230, line = 1 })
		end,
		function(c, p)
			c:fill(p, sky(hex("7E93B4"), hex("EFC39A"), 20, 150, 5))
			c:fill(within(p, circle(142, 118, 26)), function()
				return 1, 0.86, 0.6, 0.35
			end, nil, 12)
			c:fill(within(p, circle(142, 118, 13)), hex("FFE9B0"))
			-- a lighthouse on its rock
			dab(
				c,
				within(p, poly({ 26, 152, 34, 138, 58, 138, 68, 152 }, 2)),
				hex("6A5A68"),
				{ y0 = 136, y1 = 152, line = 1.2 }
			)
			for k = 0, 3 do
				c:fill(
					within(
						p,
						poly(
							{ 39 + k, 138 - k * 11, 53 - k, 138 - k * 11, 52 - k, 127 - k * 11, 40 + k, 127 - k * 11 },
							0
						)
					),
					hex(if k % 2 == 0 then "F4E8D0" else "D34A38")
				)
			end
			c:fill(circle(46, 88, 11), function()
				return 1, 0.84, 0.4, 0.4
			end, nil, 7)
			dab(c, box(46, 89, 4.4, 5, 1), hex("FFE08A"), { y0 = 84, y1 = 94, line = 1.2 })
			dab(c, poly({ 40, 84, 46, 77, 52, 84 }, 1), hex("4A4268"), { y0 = 77, y1 = 84, line = 1.2 })
			c:fill(
				within(p, function(x, y)
					return 150 + math.sin(x * 0.14) * 4 - y
				end),
				function(x, y)
					local k = 1.1 + noise(x * 0.05, y * 0.25, 3) * 0.3 - (y - 150) / 90 * 0.4
					return 0.22 * k, 0.48 * k, 0.58 * k, 1
				end
			)
		end,
		function(c, p)
			c:fill(p, sky(hex("4FB3A6"), hex("173A56"), 20, 230, 7))
			for i = 0, 3 do
				c:fill(
					within(p, poly({ 30 + i * 34, 10, 46 + i * 34, 10, 20 + i * 30, 230, -14 + i * 30, 230 }, 0)),
					function(_, y)
						return 0.8, 1, 0.9, 0.12 * smooth(230, 20, y)
					end
				)
			end
			for i, x in { 26, 40, 156, 172 } do
				c:fill(
					within(p, pen(curve({ x, 238, x + 7, 214, x - 6, 194, x + 5, 168 + i * 5 }, 6), 6)),
					hex(if i % 2 == 0 then "3E8A62" else "57A46C")
				)
			end
			for i = 0, 6 do
				c:fill(within(p, ring(120 + (i * 17) % 36, 60 + i * 19, 3 + i % 3, 1.4)), hex("D8F4EC"))
			end
		end,
		function(c, p)
			c:fill(p, sky(hex("5E6FA8"), hex("F4B9A0"), 20, 220, 9))
			for _, q in
				{
					{ 40, 196, 26 },
					{ 74, 208, 30 },
					{ 112, 202, 24 },
					{ 150, 210, 32 },
					{ 178, 192, 22 },
					{ 54, 60, 14 },
					{ 74, 54, 17 },
					{ 94, 62, 12 },
				}
			do
				c:fill(within(p, circle(q[1], q[2], q[3])), function(_, y)
					local k = 1 - (y - q[2]) / q[3] * 0.1
					return k, 0.95 * k, 0.92 * k, 1
				end)
			end
		end,
		function(c, p)
			-- everything turns
			c:fill(p, function(x, y)
				local dx, dy = x - 100, y - 126
				local a = (math.atan2(dy, dx) / math.pi * 6 + math.sqrt(dx * dx + dy * dy) * 0.03) % 1
				local t = if a < 0.5 then hex("7A4E9A") else hex("E08A4A")
				local k = 1 + noise(x * 0.05, y * 0.05, 3) * 0.2
				return t.R * k, t.G * k, t.B * k, 1
			end)
			dab(c, circle(100, 126, 30), hex("FBE7A8"), { y0 = 90, y1 = 160 })
			c:fill(star(100, 126, 22, 9, 5, 12), hex("D34A38"))
		end,
	}
	for i, draw in grounds do
		paint("block" .. i, 206, 330, 1.05, function(c)
			local s = minus(box(100, 158, 92, 148, 5), both(circle(8, 252, 7), circle(192, 252, 7)))
			for k = 2, 1, -1 do
				-- more of the same below it
				local under = moved(s, k * 2.4, k * 3.4)
				Goods.shadow(c, under, 5, 0.4)
				c:fill(under, hex("D9C294"))
			end
			c:fill(moved(s, 0, 0.8), hex("9A7C54"))
			c:fill(s, Goods.paper(s, hex("F8EBCB"), i + 2))
			local p = box(100, 128, 78, 108, 3)
			draw(c, p)
			c:fill(minus(grow(p, 1.6), p), INK)
			for x = 0, 22 do
				c:cut(circle(17 + x * 7.6, 252, 1.5))
			end
		end)
	end
	-- what lies before the bus on them
	paint("blockfront2", 206, 330, 1.05, function(c)
		local p = box(100, 128, 78, 108, 3)
		local sea = within(p, function(x, y)
			return 168 + math.sin(x * 0.12 + 1) * 4 - y
		end)
		c:fill(sea, function(x, y, d)
			local k = 1.05 + noise(x * 0.05, y * 0.25, 9) * 0.3 - (y - 168) / 70 * 0.4
			local foam = smooth(-4.5, -1, d) * smooth(178, 170, y)
			return 0.2 * k + foam * 0.7, 0.46 * k + foam * 0.45, 0.56 * k + foam * 0.35, 1
		end)
	end)
	paint("blockfront4", 206, 330, 1.05, function(c)
		local p = box(100, 128, 78, 108, 3)
		for _, q in { { 30, 214, 22 }, { 62, 224, 26 }, { 104, 218, 23 }, { 142, 226, 27 }, { 174, 212, 20 } } do
			c:fill(within(p, circle(q[1], q[2], q[3])), function(_, y)
				local k = 1.02 - (y - q[2]) / q[3] * 0.12
				return k, 0.94 * k, 0.9 * k, 1
			end)
		end
	end)
	paint("blocklock", 206, 330, 1.05, function(c)
		-- not reached: bare grey card, the picture only a pencil line
		local s = minus(box(100, 158, 92, 148, 5), both(circle(8, 252, 7), circle(192, 252, 7)))
		Goods.shadow(c, s, 6, 0.45)
		c:fill(s, Goods.paper(s, hex("B9AFA6"), 6, 1.3))
		local p = box(100, 128, 78, 108, 3)
		c:fill(p, function(x, y)
			local k = 1 + noise(x * 0.04, y * 0.12, 4) * 0.2
			return 0.5 * k, 0.48 * k, 0.52 * k, 0.55
		end)
		for x = 0, 22 do
			c:cut(circle(17 + x * 7.6, 252, 1.5))
		end
	end)
	-- ---------------------------------------------------- the coat
	paint("oilcloth", 260, 200, 1.2, function(c)
		-- yellow raincoat cloth with a double seam. Stretched in the middle
		local s = box(130, 96, 122, 88, 26)
		Goods.shadow(c, s, 10, 0.55)
		c:fill(s, function(x, y, d)
			local k = 1.04 - y / 192 * 0.2 + noise(x * 0.02, y * 0.03, 3) * 0.1
			k += Goods.facing(s, x, y) * math.exp(-((d + 5) / 5) ^ 2) * 0.2
			return 0.96 * k, 0.72 * k, 0.17 * k, 1
		end)
		c:fill(minus(grow(s, -9), grow(s, -10.4)), function()
			return 0.45, 0.26, 0.05, 0.4
		end)
		c:fill(minus(grow(s, -13), grow(s, -15.6)), function(x, y)
			local a = (x + y) % 11
			return 1, 0.95, 0.78, if a < 7 then 0.95 else 0
		end)
	end)
	paint("swatch", 66, 92, 1.8, function(c)
		-- a piece of ribbon, white, cut with zigzag scissors
		local s = function(x: number, y: number): number
			return math.max(math.abs(x - 32) - 21, math.abs(y - 43) - 32 - math.abs((x % 7) - 3.5))
		end
		Goods.shadow(c, s, 5, 0.45)
		c:fill(s, function(x, y)
			local k = 1 - math.abs((x * 1.6) % 4 - 2) * 0.03 - math.abs((y * 1.6) % 4 - 2) * 0.03
			k -= math.exp(-((x - 13) / 2) ^ 2) * 0.12 + math.exp(-((x - 51) / 2) ^ 2) * 0.12
			return k, k, k, 1
		end)
	end)
	paint("pricetag", 262, 156, 1.5, function(c)
		-- a luggage tag, its hole at the left
		local s = minus(
			poly({ 40, 14, 244, 14, 250, 20, 250, 128, 244, 134, 40, 134, 10, 102, 10, 46 }, 3),
			circle(32, 74, 8)
		)
		Goods.shadow(c, s, 10, 0.5)
		c:fill(s, Goods.paper(s, hex("F0D9A4"), 5, 1.2))
		c:fill(ring(32, 74, 11.6, 5), hex("B4473F"))
		c:fill(minus(box(152, 74, 88, 50, 4), box(152, 74, 86.4, 48.4, 3)), Goods.ink(hex("6B4028"), 3))
		Goods.fibres(c, s, 262, 156, 40, 3)
	end)
	paint("heartstamp", 60, 60, 1.6, function(c)
		Goods.pictoInk(c, "heart", 30, 30, 24, hex("D34A38"))
	end)
	paint("starstamp", 60, 60, 1.6, function(c)
		c:fill(grow(star(30, 31, 22, 10, 5), 2), Goods.ink(hex("E08A1E"), 3, 0.6))
	end)
end

return More
