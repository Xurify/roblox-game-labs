--!strict
--!native
--[[ Picto: the small drawings: what you can do, what somebody wants, who came home, what the depot sells.
Every drawing is a list of shapes in a square from -1 to 1 (y down) with a colour letter:
  a main, b and c accents, x cut out. The material decides what a, b and c look like (enamel, felt, ink, chalk). ]]
local Canvas = require(script.Parent.Canvas)
local Marks = require(script.Parent.Marks)
local Places = require(script.Parent.Places)

local Picto = {}
type Shape = Canvas.Shape
export type Piece = { shape: Shape, kind: string }
type Add = (kind: string, shape: Shape) -> ()

local circle, ring, box, oval, pen, curve, poly, both, minus, within, star =
	Canvas.circle,
	Canvas.ring,
	Canvas.box,
	Canvas.oval,
	Canvas.pen,
	Canvas.curve,
	Canvas.poly,
	Canvas.both,
	Canvas.minus,
	Canvas.within,
	Canvas.star

-- a bow from a0 to a1 (degrees, 0 = right, clockwise)
local function bow(cx: number, cy: number, r: number, a0: number, a1: number): { number }
	local p = {}
	for i = 0, 14 do
		local a = math.rad(a0 + (a1 - a0) * i / 14)
		table.insert(p, cx + math.cos(a) * r)
		table.insert(p, cy + math.sin(a) * r)
	end
	return p
end
local function arrow(x0: number, y0: number, x1: number, y1: number, w: number): Shape
	local dx, dy = x1 - x0, y1 - y0
	local l = math.sqrt(dx * dx + dy * dy)
	dx, dy = dx / l, dy / l
	local h = w * 1.75
	local bx, by = x1 - dx * h * 1.15, y1 - dy * h * 1.15
	return both(pen({ x0, y0, bx, by }, w), poly({ x1, y1, bx - dy * h, by + dx * h, bx + dy * h, by - dx * h }, 0.05))
end

local DRAW: { [string]: (Add) -> () } = {}

-- ---------------------------------------------------------------- what they want, what you carry
function DRAW.blanket(add)
	-- folded, three layers, a fringe
	add("a", box(0, 0.36, 0.64, 0.2, 0.18))
	add("b", box(0.02, 0.02, 0.62, 0.19, 0.17))
	add("c", box(-0.01, -0.31, 0.6, 0.19, 0.17))
	for i = -1, 1 do
		add("x", pen({ -0.62, 0.19 + i * 0.335 - 0.335 / 2 - 0.02, 0.62, 0.19 + i * 0.335 - 0.335 / 2 - 0.02 }, 0.045))
	end
	for _, x in { -0.3, 0, 0.3 } do
		add("x", box(x, -0.31, 0.055, 0.055, 0.01, 45))
	end
	for i = 0, 5 do
		add("a", pen({ -0.5 + i * 0.2, 0.54, -0.5 + i * 0.2, 0.7 }, 0.07))
	end
end
function DRAW.tea(add)
	add("a", minus(oval(0.44, 0.22, 0.27, 0.27), oval(0.44, 0.22, 0.13, 0.13)))
	local glass = poly({ -0.5, -0.2, 0.36, -0.2, 0.27, 0.62, -0.41, 0.62 }, 0.07)
	add("a", glass)
	add("b", within(Canvas.grow(glass, -0.1), box(0, 0.32, 1, 0.33, 0)))
	add("a", box(-0.07, 0.36, 0.46, 0.05, 0.03))
	add("a", box(-0.07, 0.72, 0.5, 0.07, 0.06))
	for i = -1, 1 do
		local x = -0.07 + i * 0.22
		add("c", pen(curve({ x, -0.38, x + 0.07, -0.5, x - 0.05, -0.64, x + 0.04, -0.8 }, 5), 0.085))
	end
end
function DRAW.lamp(add)
	add("a", ring(0, -0.56, 0.2, 0.08))
	add("a", poly({ -0.12, -0.5, 0.12, -0.5, 0.36, -0.28, -0.36, -0.28 }, 0.05))
	add("b", box(0, 0.12, 0.27, 0.38, 0.09))
	add("x", minus(box(0, 0.12, 0.34, 0.4, 0.09), box(0, 0.12, 0.27, 0.4, 0.09)))
	add("a", pen({ -0.36, -0.25, -0.36, 0.5 }, 0.07))
	add("a", pen({ 0.36, -0.25, 0.36, 0.5 }, 0.07))
	add("a", box(0, 0.6, 0.45, 0.1, 0.06))
	add("c", poly({ 0, -0.14, 0.13, 0.14, 0.1, 0.32, -0.1, 0.32, -0.13, 0.14 }, 0.05))
	for _, s in { -1, 1 } do
		for i = -1, 1 do
			add("b", pen({ s * 0.56, 0.1 + i * 0.22, s * 0.76, 0.1 + i * 0.34 }, 0.07))
		end
	end
end
DRAW.cold, DRAW.thirst, DRAW.dark = DRAW.blanket, DRAW.tea, DRAW.lamp

-- ---------------------------------------------------------------- what you can do
function DRAW.come(add)
	-- our bus, seen from the front
	add("a", box(-0.42, 0.66, 0.14, 0.13, 0.05))
	add("a", box(0.42, 0.66, 0.14, 0.13, 0.05))
	add("a", box(0, 0.0, 0.62, 0.66, 0.24))
	add("b", box(0, -0.49, 0.36, 0.085, 0.05))
	add("x", minus(box(0, -0.09, 0.47, 0.24, 0.1), box(0, -0.09, 0.03, 0.3, 0)))
	add("x", pen({ -0.62, 0.27, 0.62, 0.27 }, 0.045))
	add("b", circle(-0.38, 0.45, 0.11))
	add("b", circle(0.38, 0.45, 0.11))
end
function DRAW.wheel(add)
	add("a", ring(0, 0, 0.62, 0.17))
	add("a", pen({ -0.6, -0.06, 0.6, -0.06 }, 0.13))
	add("a", pen({ 0, 0, 0, 0.6 }, 0.14))
	add("a", circle(0, 0, 0.23))
	add("b", circle(0, 0, 0.12))
end
function DRAW.cord(add)
	add("c", pen({ 0, -0.95, 0, -0.6 }, 0.07))
	add("a", ring(0, -0.55, 0.12, 0.08))
	add(
		"a",
		poly(
			curve({
				-0.1,
				-0.46,
				0.1,
				-0.46,
				0.33,
				-0.2,
				0.38,
				0.16,
				0.58,
				0.38,
				-0.58,
				0.38,
				-0.38,
				0.16,
				-0.33,
				-0.2,
				-0.1,
				-0.46,
			}, 4),
			0.03
		)
	)
	add("b", circle(0, 0.55, 0.13))
	add("x", pen({ -0.42, 0.22, 0.42, 0.22 }, 0.045))
	for _, s in { -1, 1 } do
		add("b", pen(bow(0, -0.05, 0.78, if s > 0 then -32 else 148, if s > 0 then 20 else 200), 0.08))
	end
end
function DRAW.off(add)
	add("a", minus(box(-0.26, 0, 0.42, 0.72, 0.08), box(-0.26, 0.05, 0.27, 0.58, 0.04)))
	add("b", arrow(-0.24, 0.05, 0.76, 0.05, 0.17))
end
function DRAW.ladder(add)
	add("a", pen({ -0.27, 0.74, -0.2, -0.74 }, 0.13))
	add("a", pen({ 0.27, 0.74, 0.2, -0.74 }, 0.13))
	for i = 0, 4 do
		add(if i == 0 then "b" else "a", pen({ -0.22, -0.5 + i * 0.26, 0.22, -0.5 + i * 0.26 }, 0.1))
	end
end
function DRAW.coin(add)
	add("a", circle(0, 0, 0.66))
	add("x", ring(0, 0, 0.52, 0.045))
	add("x", star(0, 0.01, 0.34, 0.15, 5))
end
function DRAW.take(add)
	-- an open hand in a conductor's glove
	for _, f in
		{
			{ -0.31, -0.34, -0.29, 0.1 },
			{ -0.11, -0.6, -0.1, 0.1 },
			{ 0.1, -0.58, 0.1, 0.1 },
			{ 0.31, -0.38, 0.29, 0.1 },
		}
	do
		add("a", pen(f, 0.185))
	end
	add("a", box(0, 0.17, 0.385, 0.28, 0.16))
	add("a", pen({ -0.28, 0.28, -0.62, -0.02 }, 0.19))
	add("b", box(0, 0.62, 0.36, 0.115, 0.05))
	for i = -1, 1 do
		add("x", pen({ i * 0.15, -0.02, i * 0.15, 0.2 }, 0.03))
	end
end
function DRAW.right(add)
	add("a", arrow(-0.6, 0, 0.72, 0, 0.26))
end
function DRAW.left(add)
	add("a", arrow(0.6, 0, -0.72, 0, 0.26))
end
function DRAW.push(add)
	add("a", arrow(-0.72, 0, 0.42, 0, 0.22))
	add("b", box(0.62, 0, 0.09, 0.56, 0.05))
end
function DRAW.pull(add)
	add("a", arrow(0.42, 0, -0.72, 0, 0.22))
	add("b", box(0.62, 0, 0.09, 0.56, 0.05))
end
function DRAW.throw(add)
	add("b", circle(-0.46, 0.44, 0.23))
	add("a", pen(curve({ -0.3, 0.02, -0.02, -0.34, 0.34, -0.42 }, 8), 0.17))
	add("a", poly({ 0.76, -0.4, 0.3, -0.72, 0.3, -0.12 }, 0.05))
end
function DRAW.again(add)
	add("a", pen(bow(0, 0.03, 0.5, -20, 250), 0.18))
	add("a", poly({ 0.62, -0.56, 0.74, 0.06, 0.16, -0.12 }, 0.05))
end
function DRAW.turn(add)
	DRAW.again(add)
	add("b", circle(0, 0.03, 0.15))
end
function DRAW.look(add)
	add("a", within(circle(0, 0.52, 0.94), circle(0, -0.52, 0.94)))
	add("x", circle(0, 0, 0.31))
	add("b", circle(0, 0, 0.21))
	for i = -1, 1 do
		add("a", pen({ i * 0.34, -0.5 + math.abs(i) * 0.09, i * 0.46, -0.7 + math.abs(i) * 0.12 }, 0.09))
	end
end
function DRAW.open(add)
	add("a", box(0, 0.32, 0.6, 0.34, 0.07))
	add("a", box(-0.06, -0.26, 0.64, 0.12, 0.05, -20))
	add("x", pen({ -0.6, 0.14, 0.6, 0.14 }, 0.045))
	add("b", box(0, 0.24, 0.1, 0.13, 0.04))
end
-- somebody with a hat and a bag
function DRAW.one(add)
	add("a", oval(0, -0.34, 0.5, 0.09))
	add("a", box(0, -0.56, 0.27, 0.22, 0.1))
	add("a", oval(0, -0.16, 0.27, 0.28))
	add("a", poly({ -0.34, 0.2, 0.34, 0.2, 0.5, 0.82, -0.5, 0.82 }, 0.09))
	add("x", pen({ 0, 0.3, 0, 0.8 }, 0.045))
	add("x", circle(-0.09, -0.18, 0.04))
	add("x", circle(0.09, -0.18, 0.04))
	add("a", box(0.72, 0.68, 0.17, 0.18, 0.05))
	add("a", pen(bow(0.72, 0.5, 0.09, 180, 360), 0.05))
end
-- the settings
function DRAW.sound(add)
	add("a", poly({ -0.7, -0.2, -0.4, -0.2, -0.02, -0.52, -0.02, 0.52, -0.4, 0.2, -0.7, 0.2 }, 0.05))
	add("b", pen(bow(-0.05, 0, 0.36, -42, 42), 0.11))
	add("b", pen(bow(-0.05, 0, 0.66, -42, 42), 0.11))
end
function DRAW.mouse(add)
	add("a", box(0, 0.05, 0.4, 0.62, 0.39))
	add("x", pen({ -0.4, -0.06, 0.4, -0.06 }, 0.05))
	add("x", pen({ 0, -0.6, 0, -0.06 }, 0.05))
	add("b", box(0, -0.3, 0.07, 0.13, 0.07))
end
function DRAW.gear(add)
	add("a", circle(0, 0, 0.5))
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		add("a", pen({ math.cos(a) * 0.4, math.sin(a) * 0.4, math.cos(a) * 0.7, math.sin(a) * 0.7 }, 0.24))
	end
	add("x", circle(0, 0, 0.21))
end
function DRAW.calm(add)
	add("a", pen(curve({ -0.75, 0.1, -0.5, -0.45, -0.25, 0.45, 0, -0.1, 0.25, 0.12, 0.5, 0, 0.75, 0 }, 8), 0.14))
end

-- ---------------------------------------------------------------- who came home (one ink)
function DRAW.hare(add)
	add("a", pen(curve({ -0.16, -0.1, -0.3, -0.5, -0.3, -0.86 }, 6), 0.26))
	add("a", pen(curve({ 0.16, -0.1, 0.34, -0.55, 0.58, -0.62, 0.66, -0.4 }, 6), 0.24))
	add("x", pen({ -0.25, -0.34, -0.3, -0.76 }, 0.08))
	add("a", oval(0, 0.16, 0.5, 0.44))
	add("a", box(0, 0.74, 0.44, 0.13, 0.11))
	add("x", pen({ -0.44, 0.585, 0.44, 0.585 }, 0.05))
	add("x", circle(-0.21, 0.08, 0.1))
	add("x", circle(0.21, 0.08, 0.1))
	add("a", circle(-0.2, 0.09, 0.055))
	add("a", circle(0.2, 0.09, 0.055))
	add("x", oval(0, 0.27, 0.07, 0.05))
	for _, s in { -1, 1 } do
		add("a", pen({ s * 0.4, 0.26, s * 0.76, 0.18 }, 0.035))
		add("a", pen({ s * 0.4, 0.33, s * 0.76, 0.36 }, 0.035))
	end
end
function DRAW.moth(add)
	for _, s in { -1, 1 } do
		add("a", pen(curve({ s * 0.14, -0.3, s * 0.3, -0.66, s * 0.62, -0.84 }, 6), 0.06))
		for i = 0, 4 do
			local t = i / 4
			local x, y = s * (0.2 + t * 0.36), -0.45 - t * 0.36
			add("a", pen({ x, y, x - s * 0.1, y - 0.15 }, 0.045))
			add("a", pen({ x, y, x + s * 0.16, y + 0.06 }, 0.045))
		end
	end
	local p = {}
	for i = 0, 25 do
		local a = i / 26 * math.pi * 2
		local r = if i % 2 == 0 then 0.62 else 0.52
		table.insert(p, math.cos(a) * r)
		table.insert(p, 0.2 + math.sin(a) * r)
	end
	add("a", poly(p, 0.03))
	add("x", circle(-0.22, 0.08, 0.17))
	add("x", circle(0.22, 0.08, 0.17))
	add("a", circle(-0.2, 0.1, 0.105))
	add("a", circle(0.2, 0.1, 0.105))
	add("x", pen(bow(0, 0.3, 0.1, 20, 160), 0.04))
	for i = -2, 2 do
		add("x", pen(bow(i * 0.2, 0.52, 0.09, 10, 170), 0.035))
	end
end
function DRAW.lantern(add)
	add("a", ring(0, -0.76, 0.13, 0.07))
	add("a", poly({ -0.1, -0.6, 0.1, -0.6, 0.54, -0.3, -0.54, -0.3 }, 0.05))
	add("a", box(0, 0.1, 0.44, 0.38, 0.05))
	add("x", box(0, 0.1, 0.35, 0.3, 0.04))
	add("a", poly(curve({ 0, -0.17, 0.17, 0.1, 0.13, 0.3, 0, 0.35, -0.13, 0.3, -0.17, 0.1, 0, -0.17 }, 5), 0.02))
	add("x", circle(-0.06, 0.15, 0.03))
	add("x", circle(0.06, 0.15, 0.03))
	add("a", box(0, 0.56, 0.54, 0.07, 0.05))
	add("a", box(0, 0.78, 0.36, 0.13, 0.1))
end
function DRAW.matchbox(add)
	add("a", box(0, -0.62, 0.42, 0.05, 0.04))
	add("a", box(0, -0.76, 0.24, 0.16, 0.1))
	add("a", circle(0, -0.33, 0.27))
	add("x", circle(-0.09, -0.36, 0.05))
	add("x", circle(0.09, -0.36, 0.05))
	add("x", pen(curve({ -0.16, -0.2, 0, -0.25, 0.16, -0.2 }, 5), 0.055))
	add("a", box(0, 0.42, 0.5, 0.42, 0.05))
	add("x", minus(box(0, 0.42, 0.42, 0.34, 0.03), box(0, 0.42, 0.385, 0.305, 0.02)))
	add("x", star(0, 0.42, 0.24, 0.12, 8))
	add("a", circle(0, 0.42, 0.075))
end
function DRAW.paper(add)
	add("a", poly({ 0, -0.9, 0.4, -0.26, -0.4, -0.26 }, 0.02))
	add("x", pen({ 0, -0.86, 0.09, -0.26 }, 0.04))
	add("a", poly({ -0.28, -0.24, 0.28, -0.24, 0.32, 0.06, 0, 0.3, -0.32, 0.06 }, 0.02))
	add("x", pen({ -0.17, 0, -0.06, 0 }, 0.05))
	add("x", pen({ 0.17, 0, 0.06, 0 }, 0.05))
	local p = {}
	for i = 0, 8 do
		table.insert(p, -0.56 + i * 0.14)
		table.insert(p, if i % 2 == 0 then 0.4 else 0.24)
	end
	for _, q in { 0.62, 0.84, -0.62, 0.84 } do
		table.insert(p, q)
	end
	add("a", poly(p, 0.02))
	for i = -1, 1 do
		add("x", pen({ i * 0.2, 0.46, i * 0.28, 0.84 }, 0.035))
	end
end
function DRAW.snowman(add)
	add("a", oval(0, -0.3, 0.76, 0.13))
	add("a", poly({ -0.32, -0.34, -0.26, -0.68, 0.26, -0.68, 0.32, -0.34 }, 0.06))
	add("x", pen({ -0.31, -0.42, 0.31, -0.42 }, 0.05))
	add("a", oval(0, 0.05, 0.42, 0.37))
	add("x", circle(-0.15, -0.02, 0.055))
	add("x", circle(0.15, -0.02, 0.055))
	add("x", poly({ -0.02, 0.05, 0.3, 0.16, -0.02, 0.15 }, 0.02))
	add("a", minus(oval(0, 0.66, 0.68, 0.24), oval(0, 0.6, 0.36, 0.08)))
	for _, x in { -0.42, 0, 0.42 } do
		add("x", pen({ x - 0.04, 0.72, x + 0.05, 0.92 }, 0.11))
	end
end

-- ---------------------------------------------------------------- what the depot sells
function DRAW.stove(add)
	add("a", box(0.02, -0.62, 0.1, 0.36, 0.02))
	add("a", box(0, -0.22, 0.5, 0.08, 0.05))
	add("a", box(0, 0.24, 0.44, 0.4, 0.14))
	add("b", box(0, 0.24, 0.26, 0.22, 0.09))
	add("c", poly(curve({ 0, 0.04, 0.13, 0.24, 0.1, 0.4, -0.1, 0.4, -0.13, 0.24, 0, 0.04 }, 5), 0))
	add("a", pen({ -0.34, 0.64, -0.42, 0.84 }, 0.09))
	add("a", pen({ 0.34, 0.64, 0.42, 0.84 }, 0.09))
end
function DRAW.radio(add)
	add("a", pen({ 0.2, -0.4, 0.56, -0.84 }, 0.05))
	add("a", box(0, 0.12, 0.74, 0.46, 0.2))
	add("b", circle(-0.27, 0.14, 0.27))
	add("a", ring(-0.27, 0.14, 0.13, 0.05))
	add("b", box(0.36, -0.08, 0.22, 0.09, 0.03))
	add("c", circle(0.25, 0.3, 0.08))
	add("c", circle(0.49, 0.3, 0.08))
end
function DRAW.lights(add)
	add("a", pen(curve({ -0.92, -0.42, -0.45, 0, 0, 0.1, 0.45, 0, 0.92, -0.42 }, 8), 0.05))
	for i, p in { { -0.66, -0.08 }, { -0.24, 0.16 }, { 0.24, 0.16 }, { 0.66, -0.08 } } do
		add("a", box(p[1], p[2], 0.06, 0.06, 0.02))
		add(if i % 2 == 0 then "b" else "c", oval(p[1], p[2] + 0.22, 0.12, 0.17))
	end
end
function DRAW.flags(add)
	add("a", pen(curve({ -0.95, -0.4, -0.45, -0.12, 0, -0.05, 0.45, -0.12, 0.95, -0.4 }, 8), 0.05))
	for i, p in { { -0.68, -0.2 }, { -0.24, -0.02 }, { 0.24, -0.02 }, { 0.68, -0.2 } } do
		add(if i % 2 == 0 then "b" else "c", poly({ p[1] - 0.19, p[2], p[1] + 0.19, p[2], p[1], p[2] + 0.48 }, 0.02))
	end
end
function DRAW.plants(add)
	for i, a in { -70, -35, 0, 35, 70 } do
		local r = math.rad(a - 90)
		local x, y = math.cos(r), math.sin(r)
		add(if i % 2 == 0 then "b" else "c", oval(x * 0.42, 0.1 + y * 0.5, 0.33, 0.13, a - 90))
	end
	add("a", poly({ -0.36, 0.16, 0.36, 0.16, 0.25, 0.76, -0.25, 0.76 }, 0.05))
	add("a", box(0, 0.2, 0.44, 0.08, 0.04))
end
function DRAW.curtains(add)
	add("a", pen({ -0.9, -0.72, 0.9, -0.72 }, 0.08))
	for _, s in { -1, 1 } do
		add(
			"b",
			poly(
				curve({
					s * 0.8,
					-0.66,
					s * 0.1,
					-0.66,
					s * 0.2,
					-0.2,
					s * 0.62,
					0.22,
					s * 0.44,
					0.74,
					s * 0.84,
					0.74,
					s * 0.8,
					-0.66,
				}, 4),
				0
			)
		)
		add("c", box(s * 0.66, 0.2, 0.14, 0.06, 0.03))
		add("x", pen(curve({ s * 0.5, -0.6, s * 0.52, -0.1, s * 0.7, 0.16 }, 5), 0.035))
	end
end
-- a pot of paint, b is the colour
function DRAW.pot(add)
	add("a", pen(bow(0, -0.18, 0.5, 190, 350), 0.05))
	add("a", box(0, 0.24, 0.5, 0.5, 0.08))
	add("b", oval(0, -0.24, 0.5, 0.14))
	add(
		"b",
		both(
			pen({ -0.28, -0.2, -0.28, 0.24 }, 0.17),
			pen({ -0.02, -0.2, -0.02, 0.46 }, 0.15),
			pen({ 0.23, -0.2, 0.23, 0.1 }, 0.16)
		)
	)
	add("a", pen({ 0.28, -0.42, 0.74, -0.86 }, 0.1))
end
DRAW.red, DRAW.green, DRAW.plum, DRAW.gold = DRAW.pot, DRAW.pot, DRAW.pot, DRAW.pot

local made: { [string]: { Piece } } = {}
for i, draw in Places do
	DRAW["place_" .. i] = draw
end
for name, draw in Marks do
	DRAW[name] = draw
end
function Picto.get(name: string): { Piece }
	local have = made[name]
	if have then
		return have
	end
	local list: { Piece } = {}
	local draw = DRAW[name] or DRAW.take
	draw(function(kind, shape)
		table.insert(list, { kind = kind, shape = shape })
	end)
	made[name] = list
	return list
end
function Picto.has(name: string): boolean
	return DRAW[name] ~= nil
end

return Picto
