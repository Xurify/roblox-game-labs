--!strict
--!native
--[[ Marks: small drawings of the new game, written like the ones in Picto (a square from -1 to 1, y down; a main, b and c accents,
x cut out): the marks of the homes (Town.HOMES) as "mark_<name>", what you can do, what a kid wants, warnings. ]]
local Canvas = require(script.Parent.Canvas)

type Shape = Canvas.Shape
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
local cos, sin, rad = math.cos, math.sin, math.rad

local function bow(cx: number, cy: number, r: number, a0: number, a1: number): { number }
	local p = {}
	for i = 0, 14 do
		local a = rad(a0 + (a1 - a0) * i / 14)
		table.insert(p, cx + cos(a) * r)
		table.insert(p, cy + sin(a) * r)
	end
	return p
end
local function round(p: { number }, r: number?): Shape
	table.insert(p, p[1])
	table.insert(p, p[2])
	return poly(curve(p, 5), r or 0)
end

local D: { [string]: (Add) -> () } = {}

-- ---------------------------------------------------------------- the marks of the homes: big simple shapes
function D.mark_carrot(add)
	add("b", pen(curve({ -0.02, -0.38, -0.2, -0.62, -0.34, -0.8 }, 5), 0.15))
	add("b", pen(curve({ 0.02, -0.4, 0.04, -0.68, 0.02, -0.92 }, 5), 0.15))
	add("b", pen(curve({ 0.06, -0.38, 0.24, -0.6, 0.42, -0.72 }, 5), 0.15))
	add("a", poly({ -0.26, -0.24, 0.26, -0.24, 0.04, 0.82, -0.04, 0.82 }, 0.14))
	add("x", pen({ -0.36, -0.06, -0.06, -0.03 }, 0.06))
	add("x", pen({ 0.32, 0.12, 0.04, 0.16 }, 0.06))
	add("x", pen({ -0.22, 0.34, -0.04, 0.36 }, 0.055))
end
function D.mark_apple(add)
	add("a", both(oval(-0.26, 0.18, 0.44, 0.6), oval(0.26, 0.18, 0.44, 0.6)))
	add("x", poly({ -0.16, -0.5, 0.16, -0.5, 0, -0.24 }, 0.03))
	add("a", pen(curve({ 0, -0.24, 0.03, -0.52, 0.14, -0.72 }, 5), 0.11))
	add("b", oval(0.42, -0.62, 0.28, 0.13, -24))
	add("x", pen(bow(-0.26, 0.12, 0.3, 180, 250), 0.08))
end
function D.mark_bell(add)
	add("a", circle(0, -0.72, 0.13))
	add(
		"a",
		round(
			{ -0.14, -0.62, 0.14, -0.62, 0.4, -0.3, 0.44, 0.16, 0.7, 0.46, -0.7, 0.46, -0.44, 0.16, -0.4, -0.3 },
			0.03
		)
	)
	add("b", circle(0, 0.62, 0.17))
	add("x", pen({ -0.5, 0.24, 0.5, 0.24 }, 0.06))
end
function D.mark_cheese(add)
	add("a", poly({ -0.72, 0.02, 0.5, -0.5, 0.72, 0.0, 0.72, 0.5, -0.72, 0.5 }, 0.08))
	add("x", pen({ -0.8, 0.06, 0.8, 0.06 }, 0.055))
	add("x", circle(-0.32, 0.32, 0.13))
	add("x", circle(0.18, 0.28, 0.1))
	add("x", circle(0.52, 0.44, 0.11))
	add("x", oval(0.3, -0.2, 0.13, 0.08))
end
function D.mark_moon(add)
	add("a", minus(circle(-0.02, 0, 0.74), circle(0.34, -0.16, 0.6)))
	add("b", star(0.4, -0.1, 0.27, 0.11, 5, 10))
end
function D.mark_candle(add)
	add("b", round({ 0, -0.94, 0.17, -0.62, 0.13, -0.42, 0, -0.36, -0.13, -0.42, -0.17, -0.62 }))
	add("a", box(0, 0.16, 0.21, 0.42, 0.06))
	add("a", box(0, 0.66, 0.6, 0.1, 0.09))
	add("a", ring(0.6, 0.5, 0.17, 0.1))
	add("x", pen(curve({ -0.1, -0.16, -0.09, 0.08, -0.12, 0.14 }, 4), 0.06))
end
function D.mark_anchor(add)
	add("a", ring(0, -0.66, 0.16, 0.12))
	add("a", pen({ 0, -0.5, 0, 0.7 }, 0.17))
	add("a", pen({ -0.36, -0.28, 0.36, -0.28 }, 0.14))
	add("a", pen(bow(0, 0.1, 0.62, 8, 172), 0.17))
	add("a", poly({ -0.84, 0.32, -0.6, -0.1, -0.38, 0.26 }, 0.03))
	add("a", poly({ 0.84, 0.32, 0.6, -0.1, 0.38, 0.26 }, 0.03))
end
function D.mark_leaf(add)
	add("a", within(circle(-0.4, -0.3, 1.0), circle(0.42, 0.34, 1.0)))
	add("x", pen(curve({ -0.58, 0.6, 0, 0.02, 0.52, -0.56 }, 6), 0.07))
	for i = -1, 1 do
		add("x", pen({ i * 0.26, -i * 0.28 + 0.02, i * 0.26 + 0.3, -i * 0.28 + 0.06 }, 0.055))
		add("x", pen({ i * 0.26, -i * 0.28 + 0.02, i * 0.26 - 0.04, -i * 0.28 - 0.3 }, 0.055))
	end
	add("a", pen({ -0.56, 0.58, -0.76, 0.78 }, 0.12))
end
function D.mark_daisy(add)
	for i = 0, 7 do
		local a = i / 8 * 2 * math.pi
		add("a", oval(math.cos(a) * 0.54, math.sin(a) * 0.54, 0.33, 0.17, math.deg(a)))
	end
	add("b", circle(0, 0, 0.27))
end
function D.mark_star(add)
	add("a", Canvas.grow(star(0, 0.05, 0.78, 0.38, 5), 0.06))
end
function D.mark_bread(add)
	add(
		"a",
		both(
			box(0, 0.16, 0.7, 0.36, 0.2),
			oval(-0.4, -0.12, 0.34, 0.3),
			oval(0, -0.2, 0.36, 0.32),
			oval(0.4, -0.12, 0.34, 0.3)
		)
	)
	for i = -1, 1 do
		add("x", pen({ i * 0.38 - 0.1, -0.3, i * 0.38 + 0.12, 0.04 }, 0.075))
	end
end
function D.mark_shell(add)
	add("a", round({ -0.72, -0.1, -0.4, -0.62, 0, -0.74, 0.4, -0.62, 0.72, -0.1, 0.26, 0.5, -0.26, 0.5 }, 0.04))
	add("a", box(0, 0.62, 0.32, 0.12, 0.08))
	for _, x in { -0.44, -0.16, 0.16, 0.44 } do
		add("x", pen({ x * 0.3, 0.44, x, -0.44 + math.abs(x) * 0.5 }, 0.06))
	end
end
function D.mark_clock(add)
	add("a", circle(0, 0, 0.74))
	add("x", ring(0, 0, 0.58, 0.06))
	add("x", pen({ 0, 0.02, 0, -0.42 }, 0.12))
	add("x", pen({ 0, 0.02, 0.28, 0.16 }, 0.12))
end
function D.mark_mitten(add)
	add("a", both(oval(0.1, -0.22, 0.46, 0.6), box(0.1, 0.16, 0.44, 0.26, 0.1)))
	add("a", pen({ -0.24, 0.16, -0.6, -0.2 }, 0.3))
	add("b", box(0.1, 0.58, 0.5, 0.18, 0.08))
end
function D.mark_kite(add)
	add("a", poly({ 0.1, -0.86, 0.66, -0.3, -0.12, 0.46, -0.5, -0.34 }, 0.04))
	add("x", pen({ 0.1, -0.86, -0.12, 0.46 }, 0.06))
	add("x", pen({ 0.66, -0.3, -0.5, -0.34 }, 0.06))
	add("b", pen(curve({ -0.12, 0.46, 0.08, 0.62, -0.14, 0.76, 0.06, 0.92 }, 6), 0.1))
end
function D.mark_key(add)
	add("a", ring(0, -0.48, 0.3, 0.2))
	add("a", pen({ 0, -0.16, 0, 0.84 }, 0.2))
	add("a", pen({ 0, 0.74, 0.4, 0.74 }, 0.18))
	add("a", pen({ 0, 0.4, 0.32, 0.4 }, 0.16))
end
function D.mark_acorn(add)
	add("a", round({ -0.5, -0.06, 0.5, -0.06, 0.44, 0.4, 0, 0.88, -0.44, 0.4 }, 0.03))
	add("b", both(oval(0, -0.3, 0.64, 0.3), pen({ 0, -0.5, 0.1, -0.86 }, 0.14)))
	add("x", pen({ -0.7, -0.03, 0.7, -0.03 }, 0.06))
end
function D.mark_lantern(add)
	add("a", pen(bow(0, -0.6, 0.2, 180, 360), 0.09))
	add("a", poly({ -0.18, -0.6, 0.18, -0.6, 0.42, -0.34, -0.42, -0.34 }, 0.05))
	add("a", both(pen({ -0.38, -0.3, -0.38, 0.52 }, 0.1), pen({ 0.38, -0.3, 0.38, 0.52 }, 0.1)))
	add("b", round({ 0, -0.24, 0.2, 0.1, 0.16, 0.36, 0, 0.44, -0.16, 0.36, -0.2, 0.1 }))
	add("a", box(0, 0.66, 0.5, 0.11, 0.06))
end

-- ---------------------------------------------------------------- what a kid wants
function D.cocoa(add)
	-- a fat mug with a heart, cream on top, steam
	add("a", minus(oval(0.5, 0.2, 0.3, 0.29), oval(0.48, 0.2, 0.15, 0.15)))
	add("a", box(-0.08, 0.24, 0.5, 0.48, 0.15))
	add("b", oval(-0.08, -0.22, 0.5, 0.13))
	add(
		"c",
		both(circle(-0.18, 0.2, 0.125), circle(0.02, 0.2, 0.125), poly({ -0.27, 0.26, 0.11, 0.26, -0.08, 0.48 }, 0.03))
	)
	for i = -1, 1 do
		local x = -0.08 + i * 0.26
		add("a", pen(curve({ x, -0.44, x + 0.08, -0.56, x - 0.06, -0.72, x + 0.04, -0.88 }, 5), 0.09))
	end
end
function D.bowl(add)
	-- a round glass, only a little water at the bottom, a fish in it, and the drop that is missing
	local glass = circle(0, 0.2, 0.66)
	add("a", minus(glass, circle(0, 0.2, 0.55), box(0, -0.52, 0.5, 0.2)))
	add("a", pen({ -0.44, -0.36, 0.44, -0.36 }, 0.13))
	add("b", within(circle(0, 0.2, 0.52), box(0, 0.62, 0.7, 0.28)))
	add("c", both(oval(-0.06, 0.42, 0.25, 0.16), poly({ 0.12, 0.42, 0.38, 0.26, 0.38, 0.58 }, 0.03)))
	add("x", circle(-0.18, 0.38, 0.05))
	add("b", round({ 0, -0.98, 0.13, -0.72, 0.1, -0.56, -0.1, -0.56, -0.13, -0.72 }))
end
function D.jug(add)
	add("a", minus(oval(0.46, 0.06, 0.34, 0.42), oval(0.42, 0.06, 0.2, 0.28)))
	add(
		"a",
		round(
			{ -0.46, -0.66, 0.34, -0.66, 0.24, -0.34, 0.46, 0.16, 0.36, 0.72, -0.44, 0.72, -0.54, 0.16, -0.32, -0.34 },
			0.03
		)
	)
	add("a", poly({ -0.4, -0.7, -0.74, -0.62, -0.36, -0.36 }, 0.04))
	add("b", both(oval(-0.12, 0.28, 0.24, 0.15), poly({ 0.06, 0.28, 0.26, 0.14, 0.26, 0.42 }, 0.03)))
	add("x", pen({ -0.42, -0.42, 0.26, -0.42 }, 0.07))
end
function D.fight(add)
	-- two heads together, sparks between them
	for _, s in { -1, 1 } do
		add("a", circle(s * 0.46, 0.22, 0.42))
		add("a", pen({ s * 0.62, -0.1, s * 0.74, -0.42 }, 0.17))
		add("a", pen({ s * 0.36, -0.12, s * 0.36, -0.44 }, 0.17))
		add("x", pen({ s * 0.18, 0.02, s * 0.44, 0.13 }, 0.09))
		add("x", circle(s * 0.32, 0.26, 0.075))
		add("x", pen({ s * 0.2, 0.46, s * 0.4, 0.42 }, 0.07))
	end
	add("b", star(0, -0.52, 0.42, 0.17, 7, 12))
end
function D.zzz(add)
	local function z(x: number, y: number, r: number, w: number, kind: string)
		add(kind, pen({ x - r, y - r, x + r, y - r, x - r, y + r, x + r, y + r }, w))
	end
	z(-0.3, 0.32, 0.36, 0.2, "a")
	z(0.36, -0.12, 0.24, 0.15, "b")
	z(0.1, -0.64, 0.16, 0.11, "a")
end
function D.thunder(add)
	add(
		"a",
		both(
			circle(-0.36, -0.24, 0.32),
			circle(0.06, -0.42, 0.38),
			circle(0.44, -0.2, 0.28),
			box(0, -0.1, 0.68, 0.19, 0.18)
		)
	)
	add("b", poly({ 0.1, 0.02, -0.28, 0.46, -0.02, 0.44, -0.16, 0.94, 0.32, 0.32, 0.06, 0.34, 0.24, 0.02 }, 0.03))
	add("c", pen({ -0.48, 0.24, -0.56, 0.44 }, 0.09))
	add("c", pen({ 0.52, 0.24, 0.44, 0.44 }, 0.09))
end

-- light as a balloon
function D.balloon(add)
	add("c", pen(curve({ 0, 0.4, 0.14, 0.56, -0.12, 0.74, 0.04, 0.94 }, 6), 0.08))
	add("a", oval(0, -0.24, 0.52, 0.6))
	add("a", poly({ 0, 0.28, 0.15, 0.48, -0.15, 0.48 }, 0.04))
	add("b", pen(bow(0, -0.24, 0.34, 190, 245), 0.11))
end

-- ---------------------------------------------------------------- what you can do
local function paw(add: Add, x: number, y: number, k: number, kind: string)
	add(kind, both(oval(x, y + 0.24 * k, 0.44 * k, 0.36 * k), circle(x, y + 0.36 * k, 0.32 * k)))
	for _, p in { { -0.52, -0.08, -18 }, { -0.19, -0.44, -6 }, { 0.19, -0.44, 6 }, { 0.52, -0.08, 18 } } do
		add(kind, oval(x + p[1] * k, y + p[2] * k, 0.16 * k, 0.22 * k, p[3]))
	end
end
function D.paw(add)
	paw(add, 0, 0.02, 1.15, "a")
end
function D.wave(add)
	paw(add, -0.06, 0.1, 0.92, "a")
	add("b", pen(bow(0, 0, 0.88, -58, -18), 0.1))
	add("b", pen(bow(0, 0, 0.88, 198, 238), 0.1))
end
function D.stop(add)
	local p = {}
	for i = 0, 7 do
		table.insert(p, cos(rad(22.5 + i * 45)) * 0.86)
		table.insert(p, sin(rad(22.5 + i * 45)) * 0.86)
	end
	add("c", poly(p, 0.04))
	paw(add, 0, 0.04, 0.82, "a")
end
function D.grab(add)
	-- two paws from both sides
	for _, s in { -1, 1 } do
		add("a", pen(curve({ s * 0.9, 0.5, s * 0.72, 0.1, s * 0.5, -0.1 }, 5), 0.3))
		for i = -1, 1 do
			add("a", pen({ s * 0.52, -0.08, s * (0.24 - math.abs(i) * 0.02), -0.08 + i * 0.24 }, 0.17))
		end
	end
	add("b", star(0, -0.66, 0.2, 0.08, 4))
	add("b", star(-0.36, -0.6, 0.14, 0.05, 4))
	add("b", star(0.36, -0.6, 0.14, 0.05, 4))
end
function D.box(add)
	add("b", both(circle(0, -0.2, 0.3), box(0, 0, 0.3, 0.2, 0)))
	add("x", circle(0, -0.22, 0.17))
	add("a", circle(0.03, -0.2, 0.09))
	add("a", box(0, 0.4, 0.68, 0.38, 0.06))
	add("a", box(0.1, -0.62, 0.68, 0.1, 0.05, -14))
	add("x", pen({ -0.68, 0.2, 0.68, 0.2 }, 0.05))
	add("x", box(0, 0.42, 0.13, 0.1, 0.03))
end
function D.mop(add)
	add("a", pen({ 0.5, -0.86, -0.08, 0.16 }, 0.13))
	add("b", box(-0.14, 0.24, 0.26, 0.1, 0.05, 30))
	for i = -2, 2 do
		add(
			"a",
			pen(curve({ -0.16 + i * 0.1, 0.3 + i * 0.05, -0.24 + i * 0.16, 0.54, -0.22 + i * 0.22, 0.8 }, 4), 0.13)
		)
	end
end
function D.broom(add)
	add("a", pen({ 0.5, -0.86, -0.06, 0.12 }, 0.13))
	add("a", poly({ -0.26, 0.02, 0.18, 0.28, -0.02, 0.86, -0.72, 0.44 }, 0.05))
	add("b", pen({ -0.26, 0.1, 0.12, 0.33 }, 0.11))
	add("x", pen({ -0.2, 0.3, -0.42, 0.56 }, 0.05))
	add("x", pen({ -0.02, 0.4, -0.18, 0.7 }, 0.05))
end
function D.spray(add)
	add("c", box(-0.24, 0.26, 0.26, 0.52, 0.16))
	add("a", box(-0.24, -0.34, 0.13, 0.12, 0.03))
	add("a", pen({ -0.44, -0.5, 0, -0.5 }, 0.12))
	add("a", pen(curve({ -0.1, -0.34, 0.16, -0.2, 0.2, 0.08 }, 5), 0.09))
	add("a", box(-0.24, 0.22, 0.17, 0.14, 0.03))
	for i, p in
		{ { 0.42, -0.42, 0.14 }, { 0.66, -0.2, 0.18 }, { 0.44, 0.0, 0.12 }, { 0.78, -0.56, 0.11 }, { 0.8, 0.14, 0.1 } }
	do
		add(if i % 2 == 0 then "a" else "b", circle(p[1], p[2], p[3]))
	end
end
function D.relight(add)
	add("a", box(0, -0.72, 0.2, 0.12, 0.04))
	add("a", pen({ -0.13, -0.6, 0.13, -0.6 }, 0.07))
	add("b", both(circle(0, 0.02, 0.42), poly({ -0.2, -0.5, 0.2, -0.5, 0.36, -0.2, -0.36, -0.2 }, 0.03)))
	add("x", pen({ -0.16, -0.06, -0.06, 0.14, 0.06, -0.06, 0.16, 0.14 }, 0.06))
	for i = -2, 2 do
		local a = rad(90 + i * 38)
		add("a", pen({ cos(a) * 0.6, 0.02 + sin(a) * 0.6, cos(a) * 0.82, 0.02 + sin(a) * 0.82 }, 0.09))
	end
end
function D.sun(add)
	add("b", circle(0, 0, 0.4))
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local x, y = math.sin(a), math.cos(a)
		add("b", pen({ x * 0.58, y * 0.58, x * 0.86, y * 0.86 }, 0.13))
	end
end
function D.window(add)
	add("a", minus(box(0, 0, 0.72, 0.62, 0.12), box(0, 0, 0.56, 0.46, 0.05)))
	add("a", pen({ -0.6, -0.02, 0.6, -0.02 }, 0.12))
	add("b", poly({ 0, 0.44, -0.24, 0.14, 0.24, 0.14 }, 0.04))
	add("b", pen({ 0, -0.34, 0, 0.12 }, 0.13))
end
function D.curtain(add)
	add("a", pen({ -0.78, -0.68, 0.78, -0.68 }, 0.12))
	add("b", poly({ -0.66, -0.58, 0.02, -0.58, 0.06, 0.74, -0.62, 0.74 }, 0.04))
	for i = 0, 2 do
		add("x", pen({ -0.48 + i * 0.2, -0.5, -0.46 + i * 0.2, 0.7 }, 0.045))
	end
	add("a", pen({ 0.24, 0.06, 0.8, 0.06 }, 0.01))
	add("a", poly({ 0.16, 0.06, 0.46, -0.18, 0.46, 0.3 }, 0.03))
	add("a", pen({ 0.44, 0.06, 0.76, 0.06 }, 0.13))
end
function D.switch(add)
	add("a", minus(box(0, 0, 0.44, 0.66, 0.12), box(0, 0, 0.2, 0.36, 0.06)))
	add("b", box(0, -0.14, 0.14, 0.2, 0.05))
	add("x", circle(0, -0.52, 0.055))
	add("x", circle(0, 0.52, 0.055))
end
function D.horn(add)
	add("b", circle(-0.62, 0.1, 0.26))
	add("a", poly({ -0.36, 0.0, 0.3, -0.12, 0.62, -0.42, 0.62, 0.62, 0.3, 0.32, -0.36, 0.2 }, 0.05))
	add("a", pen(bow(0.5, 0.1, 0.42, -34, 34), 0.09))
	add("x", pen({ 0.44, -0.2, 0.44, 0.4 }, 0.05))
end
function D.lever(add)
	add("a", box(0, 0.62, 0.62, 0.16, 0.07))
	add("a", pen({ 0, 0.5, 0.36, -0.44 }, 0.15))
	add("c", circle(0.42, -0.58, 0.23))
	add("b", pen(bow(0, 0.5, 0.86, 196, 246), 0.09))
	add("b", poly({ -0.94, 0.12, -0.6, 0.12, -0.8, 0.42 }, 0.03))
end
function D.saw(add)
	add("a", poly({ -0.62, -0.24, 0.62, -0.24, 0.62, 0.06, -0.62, 0.06 }, 0.03))
	for i = -4, 3 do
		add("a", poly({ i * 0.155, 0.04, i * 0.155 + 0.155, 0.04, i * 0.155 + 0.077, 0.24 }))
	end
	add("b", pen({ -0.76, -0.5, -0.76, 0.06 }, 0.2))
	add("b", pen({ 0.76, -0.5, 0.76, 0.06 }, 0.2))
	add("x", pen({ -0.5, -0.14, 0.5, -0.14 }, 0.04))
	add("b", box(0, 0.66, 0.7, 0.16, 0.14))
end
function D.shove(add)
	paw(add, -0.46, 0.0, 0.6, "a")
	add("b", pen({ 0.0, 0.0, 0.42, 0.0 }, 0.16))
	add("b", poly({ 0.76, 0, 0.38, -0.3, 0.38, 0.3 }, 0.03))
	add("a", pen(curve({ -0.8, 0.76, -0.4, 0.66, 0, 0.76, 0.4, 0.66, 0.8, 0.76 }, 5), 0.13))
end
function D.plank(add)
	add("b", box(0, 0.02, 0.86, 0.2, 0.03, -16))
	add("x", pen({ -0.62, 0.14, 0.4, -0.15 }, 0.045))
	add("x", circle(-0.68, 0.2, 0.05))
	add("x", circle(0.68, -0.2, 0.05))
	add("a", pen(curve({ -0.8, 0.7, -0.4, 0.6, 0, 0.7, 0.4, 0.6, 0.8, 0.7 }, 5), 0.12))
end
function D.bolt(add)
	add(
		"a",
		minus(
			both(circle(-0.4, -0.42, 0.36), pen({ -0.34, -0.36, 0.42, 0.42 }, 0.24)),
			poly({ -0.42, -0.4, -0.86, -0.54, -0.54, -0.88 }, 0.05)
		)
	)
	local p = {}
	for i = 0, 5 do
		table.insert(p, 0.5 + cos(rad(i * 60)) * 0.27)
		table.insert(p, 0.52 + sin(rad(i * 60)) * 0.27)
	end
	add("b", poly(p, 0.03))
	add("x", circle(0.5, 0.52, 0.11))
end
function D.carry(add)
	add("b", box(0, -0.32, 0.46, 0.34, 0.05))
	add("x", pen({ -0.46, -0.32, 0.46, -0.32 }, 0.05))
	add("x", pen({ 0, -0.66, 0, 0.02 }, 0.05))
	for _, s in { -1, 1 } do
		add("a", pen(curve({ s * 0.78, 0.7, s * 0.72, 0.28, s * 0.3, 0.2 }, 5), 0.24))
	end
end
function D.rope(add)
	add("b", pen(curve({ -0.9, -0.6, -0.5, -0.3, 0.0, -0.36, 0.3, -0.05 }, 6), 0.12))
	add("b", ring(0.42, 0.26, 0.34, 0.12))
	add("a", circle(0.42, 0.26, 0.17))
	add(
		"a",
		both(
			pen({ 0.42, 0.4, 0.42, 0.72 }, 0.26),
			pen({ 0.24, 0.92, 0.36, 0.7 }, 0.12),
			pen({ 0.6, 0.92, 0.48, 0.7 }, 0.12)
		)
	)
end
function D.sit(add)
	add("a", box(-0.4, 0.0, 0.12, 0.6, 0.08))
	add("a", box(0.02, 0.3, 0.5, 0.15, 0.08))
	add("a", pen({ -0.3, 0.5, -0.3, 0.82 }, 0.12))
	add("a", pen({ 0.4, 0.5, 0.4, 0.82 }, 0.12))
	add(
		"b",
		both(circle(0.12, -0.42, 0.16), circle(0.4, -0.42, 0.16), poly({ 0.0, -0.34, 0.52, -0.34, 0.26, -0.04 }, 0.03))
	)
end
function D.phone(add)
	-- a receiver lying on its side, and it rings
	add("a", pen(bow(0, 0.62, 0.78, -152, -28), 0.24))
	add("a", box(-0.62, 0.3, 0.24, 0.22, 0.09))
	add("a", box(0.62, 0.3, 0.24, 0.22, 0.09))
	add("b", pen(bow(0, 0.5, 1.12, -118, -62), 0.1))
end
function D.candy(add)
	add("a", poly({ -0.34, 0, -0.84, -0.36, -0.84, 0.36 }, 0.06))
	add("a", poly({ 0.34, 0, 0.84, -0.36, 0.84, 0.36 }, 0.06))
	add("a", circle(0, 0, 0.46))
	add("x", pen({ -0.16, 0.34, 0.16, -0.34 }, 0.1))
end
function D.bell(add)
	add("a", within(circle(0, 0.36, 0.7), box(0, -0.04, 1, 0.4)))
	add("a", box(0, 0.52, 0.82, 0.12, 0.06))
	add("b", circle(0, -0.42, 0.13))
	add("b", pen(bow(0, 0.2, 0.92, 206, 234), 0.09))
	add("b", pen(bow(0, 0.2, 0.92, -54, -26), 0.09))
end
function D.book(add)
	add("a", poly({ -0.06, -0.46, -0.76, -0.6, -0.76, 0.52, -0.06, 0.66 }, 0.05))
	add("a", poly({ 0.06, -0.46, 0.76, -0.6, 0.76, 0.52, 0.06, 0.66 }, 0.05))
	for i = 0, 2 do
		add("x", pen({ -0.62, -0.32 + i * 0.26, -0.2, -0.24 + i * 0.26 }, 0.06))
	end
	add("c", star(0.4, 0.02, 0.24, 0.1, 5))
end
function D.slow(add)
	-- a snail: go slowly
	add("a", pen(curve({ -0.8, 0.56, -0.2, 0.58, 0.44, 0.56, 0.62, 0.28, 0.6, 0.0 }, 6), 0.24))
	add("a", pen({ 0.6, -0.04, 0.76, -0.34 }, 0.07))
	add("a", pen({ 0.58, -0.04, 0.5, -0.36 }, 0.07))
	add("b", circle(-0.16, 0.04, 0.46))
	add("x", pen(curve({ -0.16, 0.06, -0.02, -0.02, -0.16, -0.18, -0.38, 0.02, -0.18, 0.3, 0.14, 0.14 }, 6), 0.075))
end
function D.crane(add)
	add("a", pen({ -0.7, 0.8, -0.46, -0.72 }, 0.14))
	add("a", pen({ -0.6, -0.66, 0.72, -0.66 }, 0.14))
	add("a", pen({ -0.5, -0.2, -0.08, -0.62 }, 0.1))
	add("a", pen({ 0.5, -0.6, 0.5, -0.06 }, 0.07))
	add("b", pen(bow(0.38, 0.2, 0.22, -70, 170), 0.13))
end
function D.drop(add)
	add("a", round({ 0, -0.8, 0.34, -0.1, 0.42, 0.3, 0.2, 0.68, -0.2, 0.68, -0.42, 0.3, -0.34, -0.1 }))
	add("x", pen(bow(-0.02, 0.26, 0.24, 100, 170), 0.09))
end
function D.heart(add)
	add(
		"a",
		both(
			circle(-0.3, -0.2, 0.34),
			circle(0.3, -0.2, 0.34),
			poly({ -0.56, 0.0, 0.56, 0.0, 0, 0.62 }, 0.06),
			box(0, -0.06, 0.3, 0.2)
		)
	)
end
function D.music(add)
	add("a", both(oval(-0.4, 0.5, 0.26, 0.2, -20), oval(0.42, 0.36, 0.26, 0.2, -20)))
	add("a", pen({ -0.18, 0.46, -0.18, -0.56, 0.64, -0.72, 0.64, 0.32 }, 0.13))
	add("a", pen({ -0.18, -0.34, 0.64, -0.5 }, 0.16))
end
function D.voice(add)
	add("a", both(box(0, -0.12, 0.74, 0.5, 0.26), poly({ -0.42, 0.3, -0.06, 0.34, -0.5, 0.76 }, 0.03)))
	for i = -1, 1 do
		add("b", circle(i * 0.34, -0.12, 0.11))
	end
end
function D.caption(add)
	add("a", box(-0.12, 0.1, 0.6, 0.42, 0.08))
	add("b", pen({ 0.3, -0.34, 0.66, -0.86 }, 0.09))
	add("x", circle(-0.36, 0.1, 0.2))
	add("x", pen({ 0.02, -0.08, 0.34, -0.08 }, 0.07))
	add("x", pen({ 0.02, 0.12, 0.34, 0.12 }, 0.07))
	add("x", pen({ 0.02, 0.32, 0.34, 0.32 }, 0.07))
end
function D.lock(add)
	add("a", pen(bow(0, -0.16, 0.32, 180, 360), 0.14))
	add("a", both(pen({ -0.32, -0.16, -0.32, 0.1 }, 0.14), pen({ 0.32, -0.16, 0.32, 0.1 }, 0.14)))
	add("a", box(0, 0.36, 0.52, 0.4, 0.09))
	add("x", both(circle(0, 0.28, 0.1), pen({ 0, 0.3, 0, 0.52 }, 0.08)))
end
function D.quest(add)
	add(
		"a",
		pen(curve({ -0.34, -0.38, -0.2, -0.72, 0.2, -0.72, 0.36, -0.38, 0.16, -0.06, 0.0, 0.1, 0.0, 0.32 }, 6), 0.21)
	)
	add("a", circle(0, 0.68, 0.14))
end
function D.check(add)
	add("a", pen(curve({ -0.6, 0.06, -0.2, 0.46, 0.66, -0.5 }, 3), 0.24))
end

return D
