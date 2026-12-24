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

function More.fill(patches: { [string]: any }, sky: Sky, dab: Dab)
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
	paint("stripcase", 820, 156, 1.2, function(c)
		-- painted wood, a brass lip around the glass, a knob at each end that winds the paper
		local s = box(410, 74, 402, 68, 16)
		Goods.shadow(c, s, 8, 0.5)
		c:fill(s, Goods.wood(hex("8A4A34"), 3))
		c:fill(minus(s, grow(s, -3)), function(x, y)
			local f = Goods.facing(s, x, y)
			return if f > 0 then 1 else 0.05,
				if f > 0 then 0.85 else 0.02,
				if f > 0 then 0.6 else 0.06,
				math.abs(f) * 0.45
		end)
		local hole = box(410, 74, 367, 57, 8)
		local lip = grow(hole, 6)
		c:fill(moved(lip, 0.6, 2), function()
			return 0.05, 0.03, 0.08, 0.5
		end, nil, 5)
		c:fill(minus(lip, hole), Goods.brass(lip, 8, 142, 3, 3))
		for _, x in { 21, 799 } do
			c:fill(circle(x + 0.6, 76, 13.5), function()
				return 0.05, 0.03, 0.08, 0.55
			end, nil, 5)
			c:fill(circle(x, 74, 12), Goods.brass(circle(x, 74, 12), 60, 88, 4, 3))
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				c:fill(
					pen({ x + math.cos(a) * 9, 74 + math.sin(a) * 9, x + math.cos(a) * 12, 74 + math.sin(a) * 12 }, 1.3),
					hex("6A431F")
				)
			end
			c:fill(circle(x, 74, 4), Goods.brass(circle(x, 74, 4), 68, 80, 6, 2))
		end
		for _, p in { { 34, 24 }, { 786, 24 }, { 34, 124 }, { 786, 124 } } do
			Goods.screw(c, p[1], p[2], 4.4, p[1] + p[2])
		end
		c:cut(hole)
	end)
	paint("stripglass", 734, 114, 0.8, function(c)
		c:fill(box(367, 57, 367, 57, 8), function(x, y, d)
			local a = smooth(-14, 0, d) * 0.4 + smooth(16, 0, y) * 0.35
			local band = smooth(26, 18, math.abs(x + y * 0.6 - 180)) + smooth(10, 5, math.abs(x + y * 0.6 - 232))
			if band * 0.1 > a then
				return 1, 1, 1, band * 0.1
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
			return math.max(math.abs(y - 31) - 25 + noise(x * 0.05, 1, 2) * 0.6, math.abs(x - 150) - 146)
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

function More.late(_sky: Sky, _dab: Dab) end

return More
