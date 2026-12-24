--!strict
-- What stands between the houses of the tiny town: books and blocks as terraces, buttons as paving, pegs as fences,
-- crochet hooks as street lamps, twigs as trees, and the dark inside of the wall around it.
local Make = require(script.Parent.Parent.Kit.Make)
local Homes = require(script.Parent.Homes)

local Street = {}
type Pen = Make.Pen
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rgb, dim = Color3.fromRGB, Make.dim
local pi, sin, cos = math.pi, math.sin, math.cos
local PINE, OAK, CREAM = rgb(214, 170, 112), rgb(120, 76, 48), rgb(246, 232, 202)
local WARM = Homes.WARM

-- a book, 10 wide, 3 high, 12 deep: a step of the hill
function Street.step(i: number): (Pen) -> ()
	return function(p: Pen)
		Homes.book(p, 10.2, 3, 12, cf(0, 0, 0), Homes.COVERS[i])
	end
end
-- a wooden block with a picture, 6 high
function Street.block(cell: number, c: Color3): (Pen) -> ()
	return function(p: Pen)
		p("wood"):box(v3(9.6, 6, 12), 0.3, cf(0, 3, 0), PINE)
		for _, s in { -1, 1 } do
			p("wood"):box(v3(0.8, 5.6, 0.3), 0.1, cf(s * 4.2, 3, -6.05), c)
			p("wood"):box(v3(9.2, 0.8, 0.3), 0.1, cf(0, 3 + s * 2.4, -6.05), c)
		end
		Make.card(p("print"), cell, 4, 4, cf(0, 3, -6.03))
	end
end
-- a chest of matchbox drawers, 6 high
function Street.drawers(p: Pen)
	p("paper"):box(v3(10, 6, 12), 0.08, cf(0, 3, 0), rgb(196, 160, 108))
	for ix = -1, 1 do
		for iy = 0, 1 do
			local c = ({ rgb(190, 58, 48), rgb(226, 162, 58), rgb(66, 122, 92), rgb(52, 98, 140) })[(ix + iy * 2) % 4 + 1]
			local out = if ix == 0 and iy == 1 then 0.9 else 0.2
			local at = cf(ix * 3.2, 1.5 + iy * 2.95, -6 - out / 2)
			p("paper"):box(v3(2.9, 2.6, 0.3 + out), 0.06, at, c)
			p("paper"):box(v3(2.2, 1.6, 0.1), 0.03, at * cf(0, 0, -out / 2 - 0.16), CREAM)
			p("brass"):blob(v3(0.5, 0.5, 0.5), 1, at * cf(0, 0, -out / 2 - 0.34))
		end
	end
end

-- buttons to walk on
function Street.button(c: Color3, holes: number): (Pen) -> ()
	return function(p: Pen)
		p("paint"):lathe(
			{ v2(1, 0), v2(1.02, 0.12), v2(0.96, 0.22), v2(0.8, 0.24), v2(0.72, 0.17), v2(0, 0.17) },
			20,
			nil,
			c
		)
		for i = 0, holes - 1 do
			local a = i / holes * 2 * pi + 0.78
			p("paint"):lathe(
				{ v2(0.13, 0.17), v2(0.13, 0.19), v2(0, 0.19) },
				8,
				cf(cos(a) * 0.27, 0.002, sin(a) * 0.27),
				dim(c, 0.3)
			)
		end
	end
end

-- six studs of fence: pegs on a thread
function Street.fence(p: Pen)
	for i = 0, 4 do
		local at = cf(-2.4 + i * 1.2, 0, 0) * ang(0, (i % 3 - 1) * 0.12, (i % 2 - 0.5) * 0.08)
		for _, s in { -1, 1 } do
			p("wood"):box(v3(0.24, 2.3, 0.42), 0.06, at * cf(s * 0.17, 1.15, 0) * ang(0, 0, s * 0.03), PINE)
		end
		p("silver"):tube({ at * v3(-0.36, 1.3, 0), at * v3(0.36, 1.36, 0) }, 0.1, 6)
	end
	p("cloth"):tube(Make.hang(v3(-3, 1.8, -0.3), v3(3, 1.8, -0.3), 0.14, 6), 0.06, 5, rgb(190, 58, 48))
end

-- a crochet hook with a bulb on it. The light hangs at (0, 7.2, -1.5)
function Street.lamp(p: Pen)
	local path = Make.Mesh.curve(
		{ v3(0, 0, 0), v3(0, 5, 0), v3(0, 8.4, 0), v3(0, 9.6, -0.6), v3(0, 9.4, -1.5), v3(0, 8.7, -1.5) },
		5
	)
	p("brass"):tube(path, function(t: number)
		return 0.26 - t * 0.12
	end, 8)
	p("wood"):lathe({ v2(1.2, 0), v2(1.2, 0.5), v2(0.7, 0.9), v2(0.5, 1.6), v2(0.3, 1.9) }, 14, nil, OAK)
	p("paint"):lathe({ v2(0.34, 8.7), v2(0.4, 8.6), v2(0.4, 8), v2(0.3, 7.9) }, 10, cf(0, 0, -1.5), rgb(38, 78, 58))
	p("glow"):blob(v3(0.95, 1.5, 0.95), 2, cf(0, 7.2, -1.5), rgb(244, 130, 46))
end

-- a fir twig in a cork
function Street.twig(p: Pen)
	p("plaster"):lathe({ v2(1.2, 0), v2(1.3, 0.2), v2(1.2, 1.5), v2(1, 1.6) }, 14, nil, rgb(186, 140, 92))
	p("wood"):tube({ v3(0, 1.2, 0), v3(0.1, 5, 0.1), v3(0, 9, 0) }, function(t: number)
		return 0.24 - t * 0.16
	end, 6, OAK)
	local n = p("leaf")
	for i = 0, 150 do
		local t = i / 150
		local y = 2.6 + t * 7
		local a = i * 2.39996
		local r = 2.7 * (1 - t) + 0.35 + ((i * 37) % 10) * 0.05
		local d = v3(cos(a), 0.42 + t * 0.5, sin(a)).Unit
		local at = v3(0, y - 0.5, 0)
		local c = dim(rgb(58, 122, 84), 0.7 + ((i * 13) % 7) * 0.09)
		n:tube({ at, at + d * r * 0.6, at + d * r + v3(0, -0.14 * r, 0) }, function(u: number)
			return 0.17 * (1 - u * 0.8)
		end, 4, c)
	end
	n:blob(v3(0.7, 1.4, 0.7), 1, cf(0, 9.6, 0), rgb(92, 160, 104))
end

-- a ladder of matches
function Street.ladder(p: Pen)
	for _, s in { -1, 1 } do
		p("wood"):box(v3(0.26, 8, 0.26), 0.03, cf(s * 0.8, 4, 0), PINE)
		p("paint"):blob(v3(0.44, 0.7, 0.44), 1, cf(s * 0.8, 8.1, 0), rgb(196, 56, 46))
	end
	for i = 0, 7 do
		p("wood"):box(v3(1.9, 0.2, 0.2), 0.03, cf(0, 0.7 + i * 0.95, -0.14), dim(PINE, 0.9))
	end
end

-- a place that waits: a lid from a jam jar with a thread around it
function Street.plinth(p: Pen)
	p("brass"):lathe({ v2(5.2, 0), v2(5.3, 0.2), v2(5.2, 0.7), v2(4.9, 0.85), v2(0, 0.85) }, 36, nil, rgb(176, 130, 92))
	Make.card(p("print"), 14, 6.4, 6.4, cf(0, 0.88, 0) * ang(pi / 2, 0, 0))
	for i = 0, 7 do
		local a = i / 8 * 2 * pi + pi / 8
		local x, z = cos(a) * 5.9, sin(a) * 5.9
		p("silver"):tube({ v3(x, 0, z), v3(x, 2, z) }, 0.07, 5)
		p("ink"):blob(v3(0.5, 0.5, 0.5), 1, cf(x, 2.1, z), rgb(196, 56, 46))
		local b = (i + 1) / 8 * 2 * pi + pi / 8
		if i ~= 5 then
			p("cloth"):tube(Make.hang(v3(x, 1.7, z), v3(cos(b) * 5.9, 1.7, sin(b) * 5.9), 0.24, 5), 0.06, 4, CREAM)
		end
	end
end

-- an eggcup with water: the fountain
function Street.fountain(p: Pen)
	local white, blue = rgb(240, 238, 230), rgb(58, 104, 168)
	p("stone"):lathe(
		{ v2(4.6, 0), v2(4.7, 0.3), v2(4.5, 1.1), v2(4.1, 1.2), v2(4, 0.7), v2(0, 0.7) },
		28,
		nil,
		rgb(150, 140, 136)
	)
	p("glass"):lathe({ v2(4, 0.95), v2(0, 1) }, 28, nil, rgb(150, 210, 240))
	p("china"):lathe({
		v2(1.7, 0.6),
		v2(1.8, 0.8),
		v2(0.7, 1.6),
		v2(0.6, 2.6),
		v2(1.4, 3.3),
		v2(2.3, 4.4),
		v2(2.4, 5.4),
		v2(2.2, 5.5),
		v2(2, 5),
		v2(0, 4.9),
	}, 28, nil, white)
	p("china"):lathe({ v2(2.34, 5), v2(2.46, 5.1), v2(2.34, 5.2) }, 28, nil, blue)
	p("glow"):lathe({ v2(1.9, 5.15), v2(0, 5.2) }, 20, nil, rgb(110, 176, 210))
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		local d = v3(cos(a), 0, sin(a))
		p("glass"):tube(
			Make.Mesh.curve(
				{ v3(0, 5.2, 0) + d * 0.2, v3(0, 7, 0) + d * 1.3, v3(0, 5.8, 0) + d * 2.8, v3(0, 1.1, 0) + d * 3.3 },
				5
			),
			function(t: number)
				return 0.12 + 0.05 * t
			end,
			6,
			rgb(200, 232, 250)
		)
	end
end

-- a pencil standing on its end, 13 high: one post of the gate
function Street.pencil(c: Color3): (Pen) -> ()
	return function(p: Pen)
		p("wood"):lathe({ v2(0.8, 0), v2(0.8, 9.4) }, 6, nil, c)
		p("wood"):lathe({ v2(0.8, 9.4), v2(0.62, 9.9), v2(0.26, 11.6) }, 12, nil, rgb(232, 194, 142))
		p("paint"):lathe({ v2(0.26, 11.6), v2(0.0005, 12.6) }, 10, nil, dim(c, 0.6))
		p("brass"):lathe({ v2(0.86, 0.6), v2(0.92, 0.7), v2(0.92, 1.8), v2(0.86, 1.9) }, 14)
	end
end

-- things on a line: shirts, socks, squares
function Street.washing(p: Pen)
	local a, b = v3(-7, 0, 0), v3(7, 0, 0)
	p("paint"):tube(Make.hang(a, b, 0.9, 14), 0.06, 5, CREAM)
	local colours = { rgb(190, 58, 48), CREAM, rgb(52, 98, 140), rgb(226, 162, 58), rgb(222, 132, 116) }
	for i = -2, 2 do
		local x = i * 2.4
		local y = -0.9 * (1 - (x / 7) ^ 2)
		local c = colours[i + 3]
		local shirt = i % 2 == 0
		local w, h = if shirt then 1.5 else 1.2, if shirt then 1.7 else 1.3
		p("paint"):sheet(w, h, 5, 4, function(q: number, r: number): (number, Color3?)
			return sin(q * 4 + i) * 0.1 * (r / h + 0.6), nil
		end, cf(x, y - h / 2, 0) * ang(pi / 2, 0, 0), true)
		local n = #p("paint").c
		for k = n - 59, n do
			p("paint").c[k] = c
		end
		if shirt then
			for _, s in { -1, 1 } do
				p("paint"):box(v3(0.9, 0.5, 0.12), 0.05, cf(x + s * 1, y - 0.36, 0) * ang(0, 0, s * -0.5), c)
			end
		end
		for _, s in { -1, 1 } do
			p("wood"):box(v3(0.12, 0.5, 0.2), 0.02, cf(x + s * w * 0.4, y + 0.08, 0), PINE)
		end
	end
end

-- ------------------------------------------------------------ the inside of the wall
-- laths with plaster pushed through, `long` wide; the room side is -z
function Street.laths(long: number, high: number, seed: number): (Pen) -> ()
	return function(p: Pen)
		local w = p("wood")
		p("plaster"):box(v3(long, high, 1), 0.02, cf(0, high / 2, 1.6), rgb(92, 78, 104))
		for i = 0, math.floor(high / 3.6) do
			local y = i * 3.6 + 1.8
			local t = y / high
			local c = rgb(150, 104, 84):Lerp(rgb(70, 62, 112), math.min(1, t * 1.7))
			local tilt = (math.sin(i * 12.9 + seed) * 0.006)
			w:box(
				v3(long, 3, 0.8),
				0.12,
				cf(0, y, (i % 3) * 0.12) * ang(0, 0, tilt),
				dim(c, 0.8 + ((i * 7 + seed) % 5) * 0.08)
			)
		end
		for i = 0, math.floor(long / 5) do
			local x = -long / 2 + (i + 0.5) * 5
			local y = (((i * 5 + seed) % math.floor(high / 3.6)) + 1) * 3.6
			p("plaster"):blob(v3(4.4, 1.3, 1.6), 2, cf(x, y, 0.1), rgb(150, 136, 156), Make.Mesh.rough(0.2, 2, i))
		end
	end
end
-- an upright beam
function Street.beam(high: number): (Pen) -> ()
	return function(p: Pen)
		p("wood"):box(v3(9, high, 9), 0.7, cf(0, high / 2, 0), rgb(255, 255, 255))
		p("wood"):paint(function(q: Vector3): Color3
			return rgb(134, 90, 70):Lerp(rgb(48, 44, 88), math.min(1, q.Y / 46))
		end)
	end
end
-- a nail as high as a tower, bent, with a lantern
function Street.nail(p: Pen)
	local path = Make.Mesh.curve({ v3(0, 0, 4), v3(0, 1, -2), v3(0, 2, -9), v3(0, 3.6, -14) }, 6)
	p("silver"):tube(path, 1.1, 12, rgb(150, 146, 166))
	p("silver"):lathe(
		{ v2(0, 0), v2(3, 0.1), v2(3.2, 0.5), v2(3, 1), v2(1, 1.4) },
		18,
		cf(0, 3.8, -14.6) * ang(pi / 2 + 0.3, 0, 0),
		rgb(130, 126, 146)
	)
end
-- a ruler as a bridge, 30 long, its middle at the origin
function Street.bridge(p: Pen)
	p("wood"):box(v3(3.6, 0.5, 34), 0.08, cf(0, 0, 0), rgb(236, 196, 116))
	for i = -16, 16 do
		p("paint"):box(
			v3(if i % 5 == 0 then 1.5 else 0.8, 0.04, 0.14),
			0.01,
			cf(1.75 - (if i % 5 == 0 then 0.75 else 0.4), 0.27, i),
			rgb(70, 46, 36)
		)
	end
	for _, s in { -1, 1 } do
		p("cloth"):tube(Make.hang(v3(s * 1.7, 2, -16.6), v3(s * 1.7, 2, 16.6), 0.4, 12), 0.08, 5, rgb(190, 58, 48))
		for i = -4, 4 do
			p("silver"):tube({ v3(s * 1.7, 0, i * 4.1), v3(s * 1.7, 2 - 0.4 * (1 - (i / 4) ^ 2), i * 4.1) }, 0.07, 5)
			p("ink"):blob(
				v3(0.36, 0.36, 0.36),
				1,
				cf(s * 1.7, 2.05 - 0.4 * (1 - (i / 4) ^ 2), i * 4.1),
				rgb(226, 162, 58)
			)
		end
	end
end
-- a crumpled moss cushion
function Street.moss(p: Pen)
	p("earth"):blob(v3(4, 2.2, 3.4), 2, cf(0, 0.4, 0), rgb(86, 128, 74), Make.Mesh.rough(0.14, 2.4, 4))
	p("earth"):blob(v3(2.4, 1.6, 2.4), 2, cf(1.9, 0.3, 0.7), rgb(108, 146, 78), Make.Mesh.rough(0.14, 2.4, 8))
	for i = 0, 6 do
		local x, z = sin(i * 2.4) * 1.5, cos(i * 2.4) * 1.1
		p("silver"):tube({ v3(x, 1, z), v3(x * 1.1, 2.3 + (i % 3) * 0.3, z * 1.1) }, 0.04, 4)
		p("ink"):blob(
			v3(0.36, 0.36, 0.36),
			1,
			cf(x * 1.1, 2.4 + (i % 3) * 0.3, z * 1.1),
			({ rgb(222, 82, 70), rgb(250, 214, 110), CREAM })[i % 3 + 1]
		)
	end
end

Street.WARM = WARM
return Street
