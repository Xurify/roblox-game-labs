--!strict
-- The things that can be brought to the town, the tools, and what else can be held. Every model stands on its origin.
-- Sizes are studs beside a person of 50; Things.scale makes them smaller together with whoever holds them.
-- On the shelf the front (-z) looks at you.
local Look = require(script.Parent.Look)
local Make = require(script.Parent.Kit.Make)

local Things = {}
type Pen = Make.Pen
local rgb, v2, v3, cf, ang = Color3.fromRGB, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local dim = Make.dim
local WARM = rgb(232, 110, 50)
local CREAM, RED, OAK, PINE = rgb(246, 234, 208), rgb(192, 54, 48), rgb(128, 76, 46), rgb(214, 162, 100)
local BLUE, GREEN, GOLD = rgb(54, 100, 156), rgb(62, 124, 82), rgb(232, 172, 72)

local draw: { [string]: (Pen) -> () } = {}
-- a lamp with a pleated shade and a fringe
draw.lamp = function(p: Pen): ()
	p("brass"):lathe({
		v2(3.2, 0),
		v2(3.3, 0.3),
		v2(3, 0.7),
		v2(1.6, 1.2),
		v2(0.8, 1.8),
		v2(1.2, 2.6),
		v2(1.5, 3.6),
		v2(1.1, 4.8),
		v2(0.5, 5.6),
		v2(0.8, 6),
		v2(0.4, 6.4),
		v2(0.4, 8.6),
	}, 26)
	local shade = p("glow")
	local prof = { v2(4.6, 7.4), v2(4.3, 8.4), v2(3.4, 11), v2(2.5, 13) }
	shade:lathe(prof, 36, nil, { rgb(204, 84, 40), rgb(212, 94, 50), rgb(196, 76, 40), rgb(156, 54, 34) })
	for i = 0, 17 do -- ribs of the shade
		local a = i / 18 * 2 * pi
		local d = v3(cos(a), 0, sin(a))
		p("cloth"):tube(
			{ d * 4.66 + v3(0, 7.4, 0), d * 4.36 + v3(0, 8.4, 0), d * 3.46 + v3(0, 11, 0), d * 2.56 + v3(0, 13, 0) },
			0.11,
			5,
			RED
		)
	end
	for _, r in { { 4.7, 7.4 }, { 2.6, 13 } } do
		p("cloth"):lathe({
			v2(r[1] - 0.2, r[2] - 0.2),
			v2(r[1] + 0.12, r[2] - 0.2),
			v2(r[1] + 0.12, r[2] + 0.25),
			v2(r[1] - 0.2, r[2] + 0.25),
		}, 36, nil, RED)
	end
	for i = 0, 35 do
		local a = i / 36 * 2 * pi
		p("cloth"):tube({ v3(cos(a) * 4.7, 7.3, sin(a) * 4.7), v3(cos(a) * 4.7, 6.5, sin(a) * 4.7) }, 0.1, 4, GOLD)
	end
	p("brass"):lathe({ v2(0.3, 13), v2(0.5, 13.3), v2(0.2, 13.6), v2(0.4, 13.9), v2(0.0005, 14.2) }, 12)
end
-- a cake with cream, cherries and a slice missing
draw.cake = function(p: Pen): ()
	p("china"):lathe(
		{ v2(3, 0), v2(3.2, 0.2), v2(6.2, 0.7), v2(6.5, 1), v2(6.2, 1), v2(0, 0.7) },
		36,
		nil,
		rgb(240, 238, 232)
	)
	p("china"):lathe({ v2(6.4, 0.92), v2(6.58, 1), v2(6.4, 1.08) }, 36, nil, BLUE)
	local function tier(r: number, y: number, h: number)
		p("plaster"):lathe({ v2(r, y), v2(r + 0.05, y + h * 0.42) }, 32, nil, rgb(142, 84, 50))
		p("paint"):lathe(
			{ v2(r, y + h * 0.4), v2(r + 0.2, y + h * 0.46), v2(r + 0.2, y + h * 0.56), v2(r, y + h * 0.62) },
			32,
			nil,
			rgb(214, 72, 78)
		)
		p("plaster"):lathe({ v2(r + 0.05, y + h * 0.6), v2(r, y + h) }, 32, nil, rgb(142, 84, 50))
		-- icing that runs down
		local b = p("china")
		b:lathe({
			v2(r + 0.1, y + h - 0.3),
			v2(r + 0.34, y + h),
			v2(r + 0.2, y + h + 0.4),
			v2(r - 0.4, y + h + 0.6),
			v2(0, y + h + 0.6),
		}, 32, nil, rgb(255, 238, 226))
		for i = 0, 13 do
			local a = i / 14 * 2 * pi
			local long = 0.7 + ((i * 7) % 5) * 0.26
			b:tube({
				v3(cos(a) * (r + 0.12), y + h, sin(a) * (r + 0.12)),
				v3(cos(a) * (r + 0.24), y + h - long, sin(a) * (r + 0.24)),
			}, function(t: number)
				return 0.3 + 0.1 * sin(t * 3)
			end, 7, rgb(255, 238, 226))
			b:blob(
				v3(0.74, 0.8, 0.74),
				1,
				cf(cos(a) * (r + 0.24), y + h - long, sin(a) * (r + 0.24)),
				rgb(255, 238, 226)
			)
		end
		for i = 0, 7 do
			local a = i / 8 * 2 * pi + 0.2
			local at = cf(cos(a) * (r - 0.8), y + h + 0.6, sin(a) * (r - 0.8))
			b:lathe(
				{ v2(0.62, 0), v2(0.66, 0.2), v2(0.4, 0.5), v2(0.46, 0.6), v2(0.0005, 1) },
				9,
				at,
				rgb(255, 246, 238)
			)
			p("ink"):blob(v3(0.7, 0.7, 0.7), 2, at * cf(0, 1.05, 0), rgb(206, 26, 44))
		end
	end
	tier(4.9, 0.8, 3.4)
	tier(3, 4.8, 2.6)
	p("ink"):blob(v3(1.5, 1.5, 1.5), 2, cf(0, 8.7, 0), rgb(206, 26, 44))
	p("leaf"):tube({ v3(0, 9.3, 0), v3(0.2, 10.2, 0), v3(0.7, 11, 0.1) }, 0.09, 5, GREEN)
end
-- a snow globe with a mountain, three firs and a hut with a light
draw.globe = function(p: Pen): ()
	p("wood"):lathe(
		{ v2(4.8, 0), v2(5, 0.3), v2(4.8, 0.9), v2(4.4, 1.2), v2(4.6, 1.6), v2(4.2, 2.3), v2(0, 2.4) },
		30,
		nil,
		OAK
	)
	p("brass"):lathe({ v2(4.3, 2.2), v2(4.5, 2.4), v2(4.3, 2.7), v2(4.1, 2.8) }, 30)
	local snow = rgb(236, 242, 255)
	p("paint"):blob(v3(9, 3.2, 9), 3, cf(0, 3.2, 0), snow, Make.Mesh.rough(0.04, 2, 3))
	for _, q in { { 0.6, 0.8, 3, 6.4 }, { -1.6, 1.4, 2.2, 4.6 }, { 2.3, 1.7, 1.8, 3.6 } } do
		local rock = Make.Mesh.rough(0.12, 3, q[1])
		p("stone"):lathe(
			{ v2(q[3], 0), v2(q[3] * 0.62, q[4] * 0.4), v2(q[3] * 0.32, q[4] * 0.7) },
			7,
			cf(q[1], 3.2, q[2]) * ang(0, q[1], 0),
			rgb(120, 130, 168)
		)
		p("paint"):lathe(
			{ v2(q[3] * 0.4, q[4] * 0.64), v2(q[3] * 0.3, q[4] * 0.74), v2(0.0005, q[4]) },
			7,
			cf(q[1], 3.2, q[2]) * ang(0, q[1], 0),
			snow
		)
		local _ = rock
	end
	for _, q in { { -2.2, -1.6, 1 }, { 2.4, -1.5, 0.8 }, { -3, 0.2, 0.8 } } do
		for i = 0, 3 do
			p("leaf"):lathe(
				{ v2((1 - i * 0.22) * q[3], 0), v2(0.1, 0.9 * q[3]) },
				9,
				cf(q[1], 4.2 + i * 0.55 * q[3], q[2]),
				dim(rgb(50, 112, 88), 0.8 + i * 0.12)
			)
		end
	end
	p("wood"):box(v3(1.5, 1.1, 1.2), 0.04, cf(0.3, 5, -2.4), OAK)
	for _, s in { -1, 1 } do
		p("paint"):box(v3(1.9, 0.2, 1.05), 0.04, cf(0.3, 5.8, -2.4 + s * 0.4) * ang(s * 0.7, 0, 0), snow)
	end
	p("glow"):box(v3(0.4, 0.46, 0.06), 0, cf(0.3, 5.05, -3.02), WARM)
	for i = 0, 50 do
		local a, y = i * 2.4, 5 + (i * 0.618 % 1) * 6
		local r = math.sqrt(math.max(0, 25 - (y - 7.4) ^ 2)) * (0.3 + (i * 0.37 % 1) * 0.6)
		p("paint"):blob(v3(0.2, 0.2, 0.2), 0, cf(cos(a) * r, y, sin(a) * r), snow)
	end
	p("glass"):blob(v3(11, 11, 11), 3, cf(0, 7.4, 0), rgb(206, 228, 255))
end
-- a music box with a dancer
draw.music = function(p: Pen): ()
	local w = rgb(120, 36, 48)
	p("wood"):box(v3(11, 4.6, 8), 0.25, cf(0, 2.5, 0), w)
	p("brass"):box(v3(11.3, 0.4, 8.3), 0.12, cf(0, 0.3, 0))
	p("brass"):box(v3(11.3, 0.4, 8.3), 0.12, cf(0, 4.7, 0))
	Make.card(p("print"), 14, 3.4, 3.4, cf(0, 2.5, -4.03))
	for _, s in { -1, 1 } do
		p("brass"):lathe({ v2(0.0005, 0.2), v2(1.1, 0.1), v2(1.2, 0) }, 16, cf(s * 3.6, 2.5, -4) * ang(-pi / 2, 0, 0))
		p("brass"):blob(v3(1, 0.7, 1), 1, cf(s * 4.8, 0, -3.2))
		p("brass"):blob(v3(1, 0.7, 1), 1, cf(s * 4.8, 0, 3.2))
	end
	local lid = cf(0, 4.9, 4) * ang(0.24, 0, 0)
	p("wood"):box(v3(11, 7.6, 0.7), 0.2, lid * cf(0, 3.8, 0), w)
	p("velvet"):box(v3(9.8, 6.4, 0.2), 0.08, lid * cf(0, 3.8, -0.4), rgb(238, 196, 170))
	p("silver"):lathe({ v2(0, 0.1), v2(2.4, 0.06), v2(2.5, 0) }, 24, lid * cf(0, 4, -0.5) * ang(-pi / 2, 0, 0))
	p("velvet"):box(v3(10, 0.2, 7), 0.05, cf(0, 4.9, 0), rgb(238, 196, 170))
	p("brass"):lathe({ v2(1.8, 4.9), v2(1.8, 5.2), v2(0.4, 5.3), v2(0.14, 5.5), v2(0.14, 6.6) }, 20)
	-- the dancer
	local skin, dress = rgb(255, 222, 200), rgb(250, 160, 176)
	p("paint"):tube({ v3(0, 6.4, 0), v3(0, 7.6, 0) }, 0.14, 7, skin)
	p("paint"):tube({ v3(0, 7.6, 0), v3(0.7, 7.3, 0.4), v3(0.2, 6.9, 0.3) }, 0.13, 7, skin)
	p("cloth"):lathe(
		{ v2(2.1, 7.5), v2(2.2, 7.65), v2(1.2, 7.95), v2(0.4, 8.2), v2(0.42, 8.8), v2(0.3, 9.1) },
		24,
		nil,
		dress
	)
	p("paint"):blob(v3(0.95, 1.05, 0.95), 2, cf(0, 9.8, 0), skin)
	p("paint"):blob(v3(1.06, 0.9, 1.06), 2, cf(0, 10, 0.1), rgb(92, 52, 40))
	p("paint"):blob(v3(0.5, 0.5, 0.5), 1, cf(0, 10.6, 0.2), rgb(92, 52, 40))
	for _, s in { -1, 1 } do
		p("paint"):tube(
			Make.Mesh.curve(
				{ v3(s * 0.3, 8.9, 0), v3(s * 1.1, 9.4, -0.1), v3(s * 0.9, 10.7, -0.1), v3(s * 0.12, 11.3, -0.1) },
				5
			),
			0.1,
			6,
			skin
		)
	end
	-- the key
	p("brass"):tube({ v3(5.4, 2.6, 0), v3(6.6, 2.6, 0) }, 0.24, 8)
	for _, s in { -1, 1 } do
		p("brass"):blob(v3(0.4, 1.2, 1.3), 1, cf(6.9, 2.6, s * 0.7))
	end
end
-- a line around something round (a lathe would close it with a lid)
local function hoop(b: Make.B, r: number, y: number, thick: number, c: Color3)
	local ring = {}
	for i = 0, 36 do
		local a = i / 36 * 2 * pi
		ring[i + 1] = v3(cos(a) * r, y, sin(a) * r)
	end
	b:tube(ring, thick, 7, c)
end
draw.teacup = function(p: Pen): ()
	local white, blue = rgb(244, 242, 236), rgb(46, 92, 160)
	local c = p("china")
	c:lathe(
		{ v2(2.6, 0), v2(2.8, 0.2), v2(5.8, 0.9), v2(6.3, 1.3), v2(6.1, 1.4), v2(2.6, 0.8), v2(0, 0.8) },
		36,
		nil,
		white
	)
	hoop(c, 6.24, 1.36, 0.13, blue)
	c:lathe({
		v2(1.9, 0.8),
		v2(2, 1.2),
		v2(1.7, 1.4),
		v2(3.2, 2.4),
		v2(4.2, 4.2),
		v2(4.5, 6.6),
		v2(4.75, 7.6),
		v2(4.55, 7.7),
		v2(4.2, 6.8),
		v2(0, 6.7),
	}, 36, nil, white)
	hoop(c, 4.68, 7.66, 0.15, blue)
	p("ink"):lathe({ v2(4.36, 6.86), v2(0, 6.9) }, 30, nil, rgb(164, 84, 34))
	c:tube(
		Make.Mesh.curve({ v3(4.3, 6.6, 0), v3(6.4, 7, 0), v3(6.7, 4.6, 0), v3(5, 3.2, 0), v3(3.9, 3.4, 0) }, 6),
		0.36,
		9,
		white
	)
	for i = 0, 6 do
		local a = i / 7 * 2 * pi
		local at = cf(cos(a) * 4.32, 5, sin(a) * 4.32) * ang(0, -a - pi / 2, 0) * ang(-0.14, 0, 0)
		if i ~= 0 then
			for k = 0, 4 do
				local q = k / 5 * 2 * pi
				c:blob(v3(0.7, 0.7, 0.16), 1, at * cf(cos(q) * 0.46, sin(q) * 0.46, 0), blue)
			end
			c:blob(v3(0.5, 0.5, 0.26), 1, at, GOLD)
			c:tube({ at * v3(0, -0.7, 0), at * v3(0.4, -1.5, 0.2) }, 0.09, 5, blue)
		end
	end
	-- a spoon on the saucer
	p("silver"):tube({ v3(-5.6, 1.6, -2.6), v3(-2.4, 1.9, -5) }, 0.2, 7)
	p("silver"):blob(v3(2, 0.5, 1.3), 2, cf(-1.7, 1.7, -5.5) * ang(0, 0.64, 0))
end
draw.candle = function(p: Pen): ()
	p("brass"):lathe({
		v2(4.2, 0),
		v2(4.4, 0.4),
		v2(4.5, 1.1),
		v2(4.2, 1.1),
		v2(3.9, 0.5),
		v2(1.6, 0.5),
		v2(1.8, 1.4),
		v2(2.1, 2.2),
		v2(1.9, 2.4),
		v2(1.6, 1.8),
	}, 32)
	p("brass"):tube(
		Make.Mesh.curve({ v3(4.2, 0.9, 0), v3(6.2, 1.8, 0), v3(6.2, 3.4, 0), v3(4.6, 3, 0), v3(4.3, 1.4, 0) }, 6),
		0.3,
		8
	)
	local wax = rgb(250, 232, 196)
	p("paint"):lathe(
		{ v2(1.6, 0.6), v2(1.62, 8.6), v2(1.75, 9.4), v2(1.6, 10), v2(1.1, 9.7), v2(0, 9.6) },
		22,
		nil,
		wax
	)
	for i = 0, 6 do
		local a = i * 1.1
		local long = 1.4 + (i * 1.7) % 3.4
		p("paint"):tube(
			{ v3(cos(a) * 1.55, 9.7, sin(a) * 1.55), v3(cos(a) * 1.72, 9.7 - long, sin(a) * 1.72) },
			function(t: number)
				return 0.22 + t * 0.16
			end,
			7,
			wax
		)
		p("paint"):blob(v3(0.8, 0.9, 0.8), 1, cf(cos(a) * 1.72, 9.6 - long, sin(a) * 1.72), wax)
	end
	p("paint"):tube({ v3(0, 9.4, 0), v3(0.1, 10.6, 0) }, 0.12, 5, rgb(40, 30, 30))
	p("glow"):lathe(
		{ v2(0.0005, 10.1), v2(0.6, 10.7), v2(0.76, 11.4), v2(0.5, 12.6), v2(0.0005, 14.4) },
		14,
		nil,
		{ rgb(190, 50, 20), rgb(224, 80, 30), rgb(236, 104, 48), rgb(236, 112, 56), rgb(226, 88, 36) }
	)
end
-- a cuckoo clock that stands: roof with shingles, face, bells
draw.clock = function(p: Pen): ()
	local w = rgb(116, 62, 38)
	p("wood"):box(v3(9.4, 1.2, 6.4), 0.3, cf(0, 0.6, 0), dim(w, 0.8))
	p("wood"):box(v3(8.2, 11.6, 5.4), 0.25, cf(0, 6.6, 0), w)
	for _, s in { -1, 1 } do
		p("wood"):lathe(
			{ v2(0.6, 1.2), v2(0.7, 1.6), v2(0.5, 2), v2(0.6, 6), v2(0.44, 10.6), v2(0.7, 11), v2(0.7, 11.8) },
			12,
			cf(s * 3.7, 0, -2.6),
			PINE
		)
	end
	p("wood"):extrude({ v2(4.4, 0), v2(0, 4.6), v2(-4.4, 0) }, 5.2, 0.1, cf(0, 12.2, 0), w)
	for _, s in { -1, 1 } do
		for r = 0, 4 do
			for i = -2, 2 do
				local at = cf(s * (0.5 + r * 1.06), 16.9 - r * 1.1, i * 1.4) * ang(0, 0, -s * 0.8)
				p("wood"):box(v3(1.7, 0.24, 1.3), 0.08, at, dim(rgb(168, 54, 44), 0.8 + ((i * 3 + r * 5) % 4) * 0.08))
			end
		end
	end
	p("brass"):lathe(
		{ v2(3.5, 0), v2(3.6, 0.3), v2(3.2, 0.5), v2(3.1, 0.3) },
		36,
		cf(0, 8.4, -2.7) * ang(-pi / 2, 0, 0)
	)
	Make.card(p("print"), 11, 6.4, 6.4, cf(0, 8.4, -2.96))
	p("paint"):box(v3(0.3, 2.4, 0.12), 0.05, cf(-0.42, 9.3, -3.05) * ang(0, 0, 0.4), rgb(40, 30, 40))
	p("paint"):box(v3(0.36, 1.7, 0.12), 0.05, cf(0.62, 8.9, -3.05) * ang(0, 0, -0.9), rgb(40, 30, 40))
	p("brass"):blob(v3(0.7, 0.7, 0.4), 1, cf(0, 8.4, -3.1))
	-- pendulum behind a small pane
	p("paint"):box(v3(3.4, 3.4, 0.1), 0.02, cf(0, 3.2, -2.72), rgb(46, 28, 26))
	p("brass"):lathe({ v2(0.0005, 0.3), v2(0.9, 0.2), v2(1, 0) }, 18, cf(0, 2.8, -2.8) * ang(-pi / 2, 0, 0))
	p("brass"):box(v3(0.2, 1.8, 0.1), 0.03, cf(0, 4, -2.82))
	for i = 0, 5 do
		p("leaf"):blob(
			v3(1.6, 0.9, 0.4),
			1,
			cf(-2.5 + i, 12.2 + sin(i * 0.63) * 1.5, -2.8) * ang(0, 0, i % 2 - 0.5),
			dim(GREEN, 0.8 + i % 2 * 0.3)
		)
	end
	p("ink"):blob(v3(0.6, 0.6, 0.6), 1, cf(0, 14, -2.9), RED)
end
draw.boat = function(p: Pen): ()
	local hull = p("wood")
	local rings, cols = {}, {}
	for i = 0, 10 do
		local t = i / 10
		local w = sin(math.min(1, t * 1.25 + 0.12) * pi * 0.62)
			* 3
			* (if t > 0.86 then (1 - t) / 0.14 * 0.8 + 0.2 else 1)
		local ring = {}
		for k = 0, 11 do
			local a = -k / 12 * 2 * pi
			local y = sin(a)
			table.insert(
				ring,
				v3(
					6.4 - t * 12.8,
					2.9 + (if y < 0 then y * 2.7 * (0.5 + w / 6) else 0.5 + t * t * 0.9),
					cos(a) * math.max(0.12, w)
				)
			)
		end
		table.insert(rings, ring)
		table.insert(cols, if i % 2 == 0 then RED else dim(RED, 0.92))
	end
	hull:loft(rings, cols)
	hull:box(v3(1.4, 1.2, 1), 0.1, cf(6.2, 1.8, 0), dim(RED, 0.8))
	hull:box(v3(9.6, 0.16, 4.2), 0.05, cf(0.6, 3.5, 0), PINE)
	hull:box(v3(3, 1.8, 2.4), 0.16, cf(3.2, 4.4, 0), CREAM)
	hull:box(v3(3.4, 0.3, 2.8), 0.1, cf(3.2, 5.4, 0), BLUE)
	for _, s in { -1, 1 } do
		p("glow"):blob(v3(0.8, 0.8, 0.1), 1, cf(3.2, 4.5, s * 1.24), WARM)
	end
	hull:tube({ v3(0, 3, 0), v3(0, 14.4, 0) }, function(t: number)
		return 0.28 - t * 0.12
	end, 8, OAK)
	hull:tube({ v3(-0.1, 5.4, 0), v3(5.4, 5.8, 0) }, 0.15, 6, OAK)
	local function sail(a: Vector3, b: Vector3, c: Vector3, colour: Color3)
		for side = 1, 2 do
			local base = #p("cloth").p
			local n = 8
			for i = 0, n do
				for k = 0, n do
					local u, w = i / n, k / n * (1 - i / n)
					local q = a:Lerp(b, u) + (c - a) * w
					local belly = sin(u * pi) * sin(math.min(1, w + 0.1) * pi) * 0.9
					local stripe = if (k // 2) % 2 == 0 then colour else dim(colour, 0.94)
					p("cloth"):vert(q + v3(0, 0, belly), stripe)
				end
			end
			for i = 0, n - 1 do
				for k = 0, n - 1 do
					local q = base + i * (n + 1) + k + 1
					if side == 1 then
						p("cloth"):quad(q, q + 1, q + n + 2, q + n + 1)
					else
						p("cloth"):quad(q, q + n + 1, q + n + 2, q + 1)
					end
				end
			end
		end
	end
	sail(v3(0.3, 5.9, 0), v3(0.2, 14, 0), v3(5.4, 6.1, 0), CREAM)
	sail(v3(-0.3, 5, 0), v3(-0.2, 12.6, 0), v3(-5.8, 4, 0), rgb(226, 162, 58))
	p("cloth"):box(v3(1.6, 0.8, 0.1), 0.03, cf(0.8, 14.2, 0), BLUE)
	for _, s in { -1, 1 } do
		p("wood"):tube({ v3(-3.4, 0, s * 1.6), v3(-3.4, 1.4, s * 1.2) }, 0.2, 6, OAK)
		p("wood"):tube({ v3(3.4, 0, s * 1.6), v3(3.4, 1.4, s * 1.2) }, 0.2, 6, OAK)
	end
	p("wood"):box(v3(8, 0.4, 0.6), 0.1, cf(0, 0.2, 1.6), OAK)
	p("wood"):box(v3(8, 0.4, 0.6), 0.1, cf(0, 0.2, -1.6), OAK)
end
draw.plant = function(p: Pen): ()
	local clay = rgb(196, 100, 62)
	p("plaster"):lathe(
		{ v2(2.6, 0), v2(2.8, 0.2), v2(3.7, 4.2), v2(4.2, 4.3), v2(4.3, 5.6), v2(3.9, 5.7), v2(3.7, 5.1), v2(0, 5) },
		28,
		nil,
		clay
	)
	p("plaster"):lathe({ v2(3.02, 1.4), v2(3.2, 1.5), v2(3.36, 2.4), v2(3.3, 2.5) }, 28, nil, CREAM)
	p("earth"):blob(v3(7, 1.4, 7), 2, cf(0, 5, 0), rgb(74, 52, 40), Make.Mesh.rough(0.1, 3, 2))
	local function leaf(from: Vector3, to: Vector3, w: number, c: Color3)
		local path = Make.Mesh.curve({ from, from:Lerp(to, 0.5) + v3(0, 1.4, 0), to }, 5)
		local base = #p("leaf").p
		for i, q in path do
			local t = (i - 1) / (#path - 1)
			local d = (to - from) * v3(1, 0, 1)
			local s = d.Unit:Cross(v3(0, 1, 0)) * w * sin(math.min(1, t * 0.94 + 0.06) * pi) ^ 0.8
			for _, side in { -1, 0, 1 } do
				p("leaf"):vert(q + s * side + v3(0, math.abs(side) * 0.35, 0), if side == 0 then dim(c, 1.35) else c)
			end
		end
		for i = 0, #path - 2 do
			for k = 0, 1 do
				local a = base + i * 3 + k + 1
				p("leaf"):quad(a, a + 1, a + 4, a + 3)
				p("leaf"):quad(a, a + 3, a + 4, a + 1)
			end
		end
	end
	for i = 0, 13 do
		local a = i * 2.4
		local far = 3 + (i % 4) * 0.7
		leaf(
			v3(cos(a) * 0.4, 5.2, sin(a) * 0.4),
			v3(cos(a) * far, 7 + (i % 5) * 1.3, sin(a) * far),
			1.1,
			dim(GREEN, 0.8 + (i % 3) * 0.2)
		)
	end
	for i, q in { v3(0.4, 14.6, 0), v3(-2, 12.6, 1), v3(1.8, 12, -1.6) } do
		p("leaf"):tube(Make.Mesh.curve({ v3(0, 5, 0), v3(q.X * 0.3, 9, q.Z * 0.3), q }, 6), 0.16, 6, GREEN)
		for k = 0, 6 do
			local a = k / 7 * 2 * pi
			p("paint"):blob(
				v3(1, 0.5, 1.5),
				1,
				cf(q) * ang(0, a, 0) * cf(0, 0.1, -0.95) * ang(0.4, 0, 0),
				if i == 2 then rgb(248, 196, 90) else rgb(232, 98, 88)
			)
		end
		p("paint"):blob(v3(1, 0.9, 1), 1, cf(q + v3(0, 0.3, 0)), rgb(255, 224, 130))
	end
end
draw.drum = function(p: Pen): ()
	p("wood"):lathe({ v2(5.2, 0.4), v2(5.3, 6.6) }, 36, nil, BLUE)
	for _, y in { 0.2, 6.1 } do
		p("wood"):lathe(
			{ v2(5.2, y), v2(5.7, y), v2(5.8, y + 0.2), v2(5.8, y + 0.9), v2(5.7, y + 1.1), v2(5.2, y + 1.1) },
			36,
			nil,
			RED
		)
	end
	p("paper"):lathe({ v2(5.3, 7), v2(5, 7.3), v2(0, 7.4) }, 36, nil, CREAM)
	for i = 0, 11 do
		local a, b, c = i / 12 * 2 * pi, (i + 0.5) / 12 * 2 * pi, (i + 1) / 12 * 2 * pi
		p("cloth"):tube({
			v3(cos(a) * 5.6, 6.2, sin(a) * 5.6),
			v3(cos(b) * 5.5, 1.2, sin(b) * 5.5),
			v3(cos(c) * 5.6, 6.2, sin(c) * 5.6),
		}, 0.13, 5, CREAM)
		p("brass"):blob(v3(0.5, 0.7, 0.5), 1, cf(cos(b) * 5.74, 1, sin(b) * 5.74))
	end
	for _, s in { -1, 1 } do
		local at = cf(s * 0.8, 7.9, s * 0.6) * ang(0, s * 0.5, 0)
		p("wood"):tube({ at * v3(-5, 0, 0), at * v3(4.4, 0.2, 0) }, function(t: number)
			return 0.32 - t * 0.12
		end, 8, PINE)
		p("wood"):blob(v3(1.3, 0.9, 0.9), 1, at * cf(4.6, 0.2, 0), PINE)
	end
end

-- ------------------------------------------------------------ tools
draw.ruler = function(p: Pen): ()
	p("wood"):box(v3(3.4, 0.4, 22), 0.08, cf(0, 0.2, 0), rgb(236, 190, 104))
	for i = -21, 21 do
		local long = if i % 5 == 0 then 1.4 else 0.7
		p("paint"):box(v3(long, 0.03, 0.09), 0, cf(1.68 - long / 2, 0.41, i * 0.5), rgb(66, 42, 34))
	end
	p("brass"):box(v3(0.16, 0.44, 22.02), 0.04, cf(-1.68, 0.2, 0))
	p("brass"):lathe({ v2(0.6, 0.4), v2(0.5, 0.46), v2(0.3, 0.46), v2(0.3, 0.38) }, 14, cf(0, 0, 10))
end
local function wheel(p: Pen, x: number, z: number, r: number, c: Color3)
	local s = math.sign(x)
	local at = cf(x, r, z) * ang(0, 0, -s * pi / 2)
	p("wood"):lathe({
		v2(r, -0.2),
		v2(r + 0.04, 0),
		v2(r, 0.22),
		v2(r * 0.78, 0.26),
		v2(r * 0.74, 0.14),
		v2(r * 0.3, 0.14),
		v2(r * 0.26, 0.34),
		v2(0, 0.36),
	}, 20, at, c)
	for i = 0, 5 do
		p("wood"):box(v3(r * 1.5, 0.12, 0.2), 0.03, at * ang(0, i / 6 * pi, 0) * cf(0, 0.2, 0), dim(c, 1.25))
	end
end
Things.wheel = wheel
draw.wagon = function(p: Pen): ()
	p("wood"):box(v3(3.7, 0.5, 7.8), 0.1, cf(0, 1.35, 0), rgb(226, 160, 72))
	for _, s in { -1, 1 } do
		p("wood"):box(v3(3.8, 1.7, 0.36), 0.1, cf(0, 2.2, s * 3.75), RED)
		p("wood"):box(v3(0.3, 0.6, 7.4), 0.08, cf(s * 1.74, 1.85, 0), GREEN)
		for _, z in { -2.5, 0, 2.5 } do
			p("wood"):box(v3(0.36, 1.5, 0.4), 0.08, cf(s * 1.76, 2, z), GREEN)
		end
		wheel(p, s * 1.95, 2.4, 0.76, RED)
		wheel(p, s * 1.95, -2.4, 0.76, RED)
	end
	p("silver"):tube({ v3(0, 1, -4), v3(0, 0.9, -4.7), v3(0, 1.3, -4.9) }, 0.14, 6)
	Make.card(p("print"), 3, 1.3, 1.3, cf(0, 2.25, 3.95) * ang(0, pi, 0))
end
draw.biscuit = function(p: Pen): ()
	local c = rgb(216, 154, 84)
	p("plaster"):lathe({ v2(3.1, 0), v2(3.5, 0.3), v2(3.5, 0.7), v2(3.1, 1.05), v2(0, 1.1) }, 30, nil, c)
	for i = 0, 17 do
		local a = i / 18 * 2 * pi
		p("plaster"):blob(v3(1, 0.9, 1), 1, cf(cos(a) * 3.4, 0.5, sin(a) * 3.4), dim(c, 0.92))
	end
	for i = 0, 8 do
		local a, r = i * 2.4, 0.5 + (i * 0.3) % 2.3
		p("ink"):blob(v3(0.9, 0.7, 0.8), 1, cf(cos(a) * r, 1.1, sin(a) * r) * ang(0, i, 0), rgb(84, 46, 32))
	end
	for i = 0, 40 do
		local a, r = i * 2.4, math.sqrt(i / 40) * 3
		p("paint"):box(v3(0.16, 0.14, 0.16), 0.02, cf(cos(a) * r, 1.12, sin(a) * r) * ang(i, i, 0), rgb(255, 244, 224))
	end
end
-- a small glass of something violet, with a spoon of starlight in it
draw.cup = function(p: Pen): ()
	local white = rgb(238, 230, 246)
	p("china"):lathe({
		v2(1.1, 0),
		v2(1.2, 0.15),
		v2(0.8, 0.3),
		v2(1.5, 1),
		v2(1.8, 2.2),
		v2(1.9, 3.3),
		v2(1.75, 3.35),
		v2(1.6, 2.7),
		v2(0, 2.7),
	}, 28, nil, white)
	p("brass"):lathe({ v2(1.84, 3.16), v2(1.98, 3.3), v2(1.84, 3.42) }, 28)
	p("glow"):lathe({ v2(1.68, 2.9), v2(0, 2.95) }, 24, nil, rgb(190, 110, 236))
	p("china"):tube(
		Make.Mesh.curve({ v3(1.7, 2.7, 0), v3(2.8, 2.7, 0), v3(2.7, 1.4, 0), v3(1.6, 1.1, 0) }, 6),
		0.2,
		8,
		white
	)
	for i = 0, 4 do
		local a = i / 5 * 2 * pi + 0.5
		p("glow"):blob(
			v3(0.36, 0.36, 0.1),
			0,
			cf(cos(a) * 1.72, 1.9, sin(a) * 1.72) * ang(0, -a - pi / 2, 0),
			rgb(170, 110, 224)
		)
	end
end
draw.bulb = function(p: Pen): ()
	p("glow"):blob(v3(1, 1.5, 1), 2, cf(0, 0.55, 0) * ang(0, 0, 1.3), rgb(240, 140, 62))
	p("brass"):lathe(
		{ v2(0.3, 0), v2(0.34, 0.2), v2(0.28, 0.3), v2(0.34, 0.4), v2(0.2, 0.6) },
		10,
		cf(-0.6, 0.7, 0) * ang(0, 0, 1.3)
	)
end

Things.tall = {
	lamp = 14,
	cake = 11,
	globe = 13,
	music = 12,
	teacup = 8,
	candle = 14,
	clock = 18,
	boat = 14.5,
	plant = 16,
	drum = 9,
} :: { [string]: number }
local LIGHT = {
	lamp = { 10, WARM, 1.6 },
	candle = { 12, rgb(255, 170, 80), 1.6 },
	cup = { 4, rgb(190, 120, 255), 1 },
	bulb = { 0.8, WARM, 1 },
	globe = { 9, rgb(190, 214, 255), 0.8 },
} :: { [string]: { any } }

-- build every model once, behind the loading picture
function Things.load()
	local jobs = {}
	for id, fn in draw do
		table.insert(jobs, function()
			Make.get("thing_" .. id, fn)
		end)
	end
	Make.all(jobs)
end

function Things.make(what: string, parent: Instance?): Model
	local m = Look.model(nil, what)
	local root = Look.part(m, "box", v3(0.2, 0.2, 0.2), cf(), Color3.new(), nil, 1)
	root.Name = "Root"
	m.PrimaryPart = root
	local fn = draw[what]
	if fn then
		local s = Make.put("thing_" .. what, fn, CFrame.identity, nil)
		for _, part in s:GetChildren() do
			part.Parent = m
		end
		s:Destroy()
	end
	local l = LIGHT[what]
	if l then
		local at = Look.part(m, "box", v3(0.1, 0.1, 0.1), cf(0, l[1], 0), WARM, nil, 1)
		Look.light(at, l[2], l[3], if what == "bulb" then 9 elseif what == "cup" then 12 else 26).Name = "Glow"
	end
	root.PivotOffset = CFrame.new()
	m.Parent = parent
	return m
end

-- keeps a model at a scale without asking the engine for every tiny change
local scales: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
function Things.scale(m: Model, s: number)
	local was = scales[m] or 1
	if math.abs(s / was - 1) > 0.006 then
		scales[m] = s
		m:ScaleTo(s)
		for _, d in m:GetDescendants() do
			if d:IsA("PointLight") and d.Name == "Glow" then
				d.Range = math.clamp(26 * s, 7, 30)
			end
		end
	end
end

return Things
