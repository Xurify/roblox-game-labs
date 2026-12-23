--!strict
--[[ Places: a small drawing for each of the 20 stops (docs/stops.md), for the line map. Written like the ones in Picto:
shapes in a square from -1 to 1 (y down), a = ink, b and c = accents, x = cut out. ]]
local Canvas = require(script.Parent.Canvas)

type Shape = Canvas.Shape
type Add = (kind: string, shape: Shape) -> ()
local circle, ring, box, oval, pen, curve, poly, both, minus, within =
	Canvas.circle,
	Canvas.ring,
	Canvas.box,
	Canvas.oval,
	Canvas.pen,
	Canvas.curve,
	Canvas.poly,
	Canvas.both,
	Canvas.minus,
	Canvas.within

local function house(x: number, y: number, w: number, h: number, up: number): Shape
	return both(
		box(x, y, w, h, 0.03),
		poly({ x - w - 0.14, y - h + 0.04, x, y - h - 0.5 * up, x + w + 0.14, y - h + 0.04 }, 0.05)
	)
end

return {
	-- 1 the shelter: a roof, a bench, rain
	function(add: Add)
		add("a", poly({ -0.86, -0.3, -0.6, -0.62, 0.86, -0.5, 0.78, -0.24 }, 0.05))
		add("a", both(pen({ -0.62, -0.3, -0.62, 0.78 }, 0.12), pen({ 0.6, -0.3, 0.6, 0.78 }, 0.12)))
		add("b", box(0, 0.36, 0.46, 0.09, 0.05))
		add("a", both(pen({ -0.34, 0.4, -0.34, 0.78 }, 0.09), pen({ 0.34, 0.4, 0.34, 0.78 }, 0.09)))
		for i = -1, 1 do
			add("c", pen({ i * 0.5 + 0.1, -0.98, i * 0.5, -0.74 }, 0.08))
		end
	end,
	-- 2 the school yard: a bell on the roof
	function(add: Add)
		add("a", house(0, 0.4, 0.78, 0.38, 0.9))
		add("a", box(0, -0.52, 0.2, 0.26, 0.03))
		add("x", box(0, -0.48, 0.1, 0.14, 0.02))
		add("a", poly({ -0.3, -0.72, 0, -1, 0.3, -0.72 }, 0.03))
		add("b", box(0, 0.54, 0.16, 0.25, 0.02))
		for _, x in { -0.5, 0.5 } do
			add("b", box(x, 0.36, 0.14, 0.14, 0.02))
		end
	end,
	-- 3 the paper valley: a book, a mountain stands up in it
	function(add: Add)
		add("b", poly({ -0.52, 0.28, -0.12, -0.72, 0.12, -0.3, 0.26, -0.46, 0.58, 0.28 }, 0.03))
		add("x", poly({ -0.24, -0.36, -0.12, -0.72, 0.03, -0.42, -0.1, -0.26 }, 0.02))
		add("a", poly({ -0.96, 0.18, 0, 0.42, 0, 0.8, -0.96, 0.54 }, 0.03))
		add("a", poly({ 0.96, 0.18, 0, 0.42, 0, 0.8, 0.96, 0.54 }, 0.03))
		add("x", pen({ 0, 0.4, 0, 0.8 }, 0.05))
	end,
	-- 4 the kitchen: the cat
	function(add: Add)
		add(
			"a",
			both(
				oval(0, 0.16, 0.7, 0.6),
				poly({ -0.7, 0.04, -0.62, -0.82, -0.12, -0.38 }, 0.05),
				poly({ 0.7, 0.04, 0.62, -0.82, 0.12, -0.38 }, 0.05)
			)
		)
		for _, s in { -1, 1 } do
			add("b", oval(s * 0.28, 0.06, 0.15, 0.17))
			add("a", oval(s * 0.28, 0.06, 0.045, 0.15))
			add("x", pen({ s * 0.3, 0.4, s * 0.66, 0.34 }, 0.045))
			add("x", pen({ s * 0.3, 0.48, s * 0.62, 0.54 }, 0.045))
		end
		add("c", poly({ -0.1, 0.3, 0.1, 0.3, 0, 0.42 }, 0.02))
	end,
	-- 5 the wires: birds
	function(add: Add)
		add("a", pen({ 0.62, -0.9, 0.62, 0.95 }, 0.13))
		add("a", pen({ 0.28, -0.6, 0.96, -0.6 }, 0.11))
		add("a", pen(curve({ -0.95, -0.2, -0.3, -0.18, 0.34, -0.55 }, 6), 0.06))
		add("a", pen(curve({ -0.95, 0.34, -0.2, 0.36, 0.6, -0.4 }, 6), 0.06))
		for i, p in { { -0.7, -0.38 }, { -0.28, -0.38 }, { -0.5, 0.16 } } do
			add(
				if i == 2 then "b" else "a",
				both(
					oval(p[1], p[2], 0.17, 0.13),
					circle(p[1] + 0.14, p[2] - 0.12, 0.1),
					poly({ p[1] - 0.1, p[2], p[1] - 0.32, p[2] + 0.12, p[1] - 0.08, p[2] + 0.1 }, 0.01)
				)
			)
		end
	end,
	-- 6 the crossing: the cross and its two lights
	function(add: Add)
		add("a", pen({ 0, -0.3, 0, 0.95 }, 0.14))
		add("a", both(pen({ -0.62, -0.88, 0.62, -0.2 }, 0.22), pen({ 0.62, -0.88, -0.62, -0.2 }, 0.22)))
		for _, s in { -1, 1 } do
			add("a", circle(s * 0.38, 0.34, 0.25))
			add(if s < 0 then "c" else "b", circle(s * 0.38, 0.34, 0.15))
		end
	end,
	-- 7 the theatre: curtains and a lamp
	function(add: Add)
		add("a", box(0, -0.74, 0.92, 0.14, 0.04))
		for _, s in { -1, 1 } do
			add(
				"c",
				poly(
					{ s * 0.9, -0.62, s * 0.16, -0.62, s * 0.36, 0.06, s * 0.68, 0.36, s * 0.62, 0.84, s * 0.92, 0.84 },
					0.04
				)
			)
			add("x", pen({ s * 0.66, -0.56, s * 0.72, 0.16 }, 0.05))
		end
		add("b", circle(0, 0.18, 0.17))
		add("a", pen({ 0, 0.34, 0, 0.84 }, 0.07))
		add("a", pen({ -0.2, 0.86, 0.2, 0.86 }, 0.1))
	end,
	-- 8 the flats: one window is lit
	function(add: Add)
		add("a", box(0, 0.05, 0.6, 0.88, 0.04))
		for r = 0, 3 do
			for c = 0, 2 do
				add(if r == 1 and c == 2 then "b" else "x", box((c - 1) * 0.36, -0.58 + r * 0.38, 0.11, 0.12, 0.01))
			end
		end
	end,
	-- 9 the hungry house: its door is a mouth
	function(add: Add)
		add("a", house(0, 0.2, 0.74, 0.6, 1.1))
		add("c", box(0, 0.44, 0.44, 0.27, 0.12))
		for i = -1, 1 do
			add("x", poly({ i * 0.28 - 0.13, 0.17, i * 0.28 + 0.13, 0.17, i * 0.28, 0.4 }, 0.01))
			add("x", poly({ i * 0.28 - 0.13, 0.71, i * 0.28 + 0.13, 0.71, i * 0.28, 0.5 }, 0.01))
		end
		for _, x in { -0.34, 0.34 } do
			add("b", circle(x, -0.14, 0.13))
		end
	end,
	-- 10 the inn: a dish under its cover
	function(add: Add)
		add("a", within(circle(0, 0.36, 0.74), box(0, -0.2, 1, 0.56, 0)))
		add("a", circle(0, -0.48, 0.12))
		add("a", box(0, 0.54, 0.94, 0.1, 0.08))
		add("x", pen(curve({ -0.5, 0.2, -0.42, -0.06, -0.2, -0.2 }, 6), 0.07))
		for i = -1, 1 do
			add(
				"b",
				pen(
					curve({ i * 0.3, -0.66, i * 0.3 + 0.07, -0.76, i * 0.3 - 0.04, -0.86, i * 0.3 + 0.03, -0.98 }, 5),
					0.07
				)
			)
		end
	end,
	-- 11 the other family: a house and the same one upside down
	function(add: Add)
		add("a", house(0, -0.24, 0.5, 0.2, 0.9))
		add("x", box(0, -0.2, 0.11, 0.16, 0.01))
		add("a", pen({ -0.92, 0.02, 0.92, 0.02 }, 0.06))
		add("c", function(x: number, y: number): number
			return house(0, -0.24, 0.5, 0.2, 0.9)(x, -y + 0.08)
		end)
		add("b", box(0, 0.28, 0.11, 0.15, 0.01))
	end,
	-- 12 the fog
	function(add: Add)
		add(
			"a",
			both(
				circle(-0.38, -0.26, 0.3),
				circle(0.08, -0.44, 0.38),
				circle(0.5, -0.2, 0.28),
				box(0.02, -0.12, 0.72, 0.18, 0.16)
			)
		)
		add("b", pen({ -0.7, 0.28, 0.42, 0.28 }, 0.12))
		add("a", pen({ -0.3, 0.52, 0.8, 0.52 }, 0.12))
		add("b", pen({ -0.6, 0.76, 0.24, 0.76 }, 0.12))
	end,
	-- 13 the shop: somebody is in the television
	function(add: Add)
		add("a", both(pen({ -0.4, -0.96, 0, -0.5 }, 0.08), pen({ 0.44, -0.92, 0, -0.5 }, 0.08)))
		add("a", box(0, 0.16, 0.86, 0.64, 0.14))
		add("b", box(-0.14, 0.16, 0.56, 0.46, 0.14))
		add("a", both(circle(-0.14, 0.12, 0.2), within(circle(-0.14, 0.72, 0.38), box(-0.14, 0.45, 0.6, 0.17, 0))))
		for _, y in { -0.12, 0.16 } do
			add("x", circle(0.62, y, 0.08))
		end
	end,
	-- 14 the workshop: a pencil draws
	function(add: Add)
		add("b", poly({ 0.44, -0.86, 0.8, -0.5, -0.24, 0.54, -0.6, 0.18 }, 0.03))
		add("a", poly({ -0.6, 0.18, -0.24, 0.54, -0.78, 0.7 }, 0.03))
		add("c", poly({ 0.44, -0.86, 0.8, -0.5, 0.94, -0.64, 0.58, -1 }, 0.04))
		add("a", pen(curve({ -0.78, 0.74, -0.3, 0.92, 0, 0.7, 0.36, 0.9, 0.86, 0.68 }, 6), 0.08))
	end,
	-- 15 the rider: his head
	function(add: Add)
		add("c", both(oval(-0.36, 0.14, 0.46, 0.6), oval(0.36, 0.14, 0.46, 0.6), oval(0, 0.14, 0.44, 0.64)))
		add("a", pen(curve({ 0, -0.46, 0.04, -0.7, 0.24, -0.84 }, 5), 0.15))
		for _, s in { -1, 1 } do
			add("b", poly({ s * 0.14, 0, s * 0.5, -0.06, s * 0.34, -0.3 }, 0.02))
		end
		add("b", poly({ -0.5, 0.26, -0.2, 0.36, 0, 0.26, 0.2, 0.36, 0.5, 0.26, 0.3, 0.58, -0.3, 0.58 }, 0.03))
	end,
	-- 16 the motel: a key
	function(add: Add)
		add("a", ring(-0.44, -0.44, 0.34, 0.16))
		add("a", pen({ -0.2, -0.2, 0.74, 0.74 }, 0.16))
		add("a", both(pen({ 0.42, 0.42, 0.66, 0.18 }, 0.14), pen({ 0.68, 0.68, 0.92, 0.44 }, 0.14)))
		add("b", box(-0.42, 0.5, 0.26, 0.38, 0.06, 14))
		add("x", circle(-0.36, 0.26, 0.06))
	end,
	-- 17 the ticket machine: it takes your letters
	function(add: Add)
		add("a", box(0, -0.12, 0.62, 0.82, 0.12))
		add("b", box(0, -0.42, 0.44, 0.26, 0.04))
		add("a", both(pen({ -0.16, -0.24, 0, -0.62, 0.16, -0.24 }, 0.08), pen({ -0.1, -0.36, 0.1, -0.36 }, 0.07)))
		add("x", box(0, 0.24, 0.36, 0.06, 0.02))
		add("c", poly({ -0.28, 0.26, 0.28, 0.26, 0.28, 0.94, 0.14, 0.86, 0, 0.94, -0.14, 0.86, -0.28, 0.94 }, 0.01))
	end,
	-- 18 the cold night
	function(add: Add)
		for i = 0, 2 do
			local a = i * math.pi / 3
			local c, s = math.cos(a), math.sin(a)
			add("a", pen({ -c * 0.86, -s * 0.86, c * 0.86, s * 0.86 }, 0.12))
			for _, k in { -1, 1 } do
				local x, y = c * 0.5 * k, s * 0.5 * k
				for _, t in { -0.75, 0.75 } do
					local b = a + t + (if k < 0 then math.pi else 0)
					add("a", pen({ x, y, x + math.cos(b) * 0.3, y + math.sin(b) * 0.3 }, 0.09))
				end
			end
		end
		add("b", circle(0, 0, 0.14))
	end,
	-- 19 the petrol station
	function(add: Add)
		add("a", box(-0.2, 0.06, 0.48, 0.84, 0.08))
		add("b", box(-0.2, -0.38, 0.32, 0.24, 0.03))
		add("a", box(-0.2, 0.9, 0.66, 0.08, 0.03))
		add("a", pen(curve({ 0.26, 0.2, 0.56, 0.3, 0.52, 0.66, 0.78, 0.6, 0.78, 0, 0.66, -0.42, 0.44, -0.62 }, 6), 0.1))
		add("c", poly({ -0.2, 0.02, -0.02, 0.34, -0.2, 0.54, -0.38, 0.34 }, 0.08))
	end,
	-- 20 the sleeper: the alarm clock
	function(add: Add)
		add("a", both(pen({ -0.44, 0.66, -0.62, 0.92 }, 0.12), pen({ 0.44, 0.66, 0.62, 0.92 }, 0.12)))
		for _, s in { -1, 1 } do
			add("c", minus(circle(s * 0.46, -0.6, 0.3), circle(0, 0.14, 0.76)))
		end
		add("a", circle(0, 0.14, 0.68))
		add("b", circle(0, 0.14, 0.5))
		add("a", both(pen({ 0, 0.14, 0, -0.18 }, 0.09), pen({ 0, 0.14, 0.24, 0.26 }, 0.09)))
	end,
} :: { (Add) -> () }
