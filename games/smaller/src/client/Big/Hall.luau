--!strict
-- What stands in the hall: stairs, coats, shoes, the front door, umbrellas, and the little door in the skirting.
-- Every drawing stands on its origin; its front looks to -z.
local Make = require(script.Parent.Parent.Kit.Make)

local H = {}
type Pen = Make.Pen
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rgb, dim = Color3.fromRGB, Make.dim
local pi, sin, cos = math.pi, math.sin, math.cos
local W = rgb(255, 255, 255)
local curve = Make.Mesh.curve
local CREAM, RED, GOLD, OAK = rgb(246, 232, 202), rgb(190, 50, 46), rgb(228, 164, 62), rgb(134, 82, 54)

-- the stairs in their own place: step i from 0 to 6 begins at x = i * 12, 6 high each, 14 deep; the hall is at +z
function H.stairs(p: Pen)
	local white, tread = rgb(160, 176, 204), rgb(118, 70, 48)
	for i = 0, 6 do
		local x, y = i * 12, 6 * (i + 1)
		if i == 2 then -- the crack
			p("paint"):box(v3(6, y - 3.6, 14), 0.1, cf(x + 3, (y + 3.6) / 2, 0), white)
			p("paint"):box(v3(6, y, 14), 0.1, cf(x + 9, y / 2, 0), white)
		else
			p("paint"):box(v3(12, y, 14), 0.1, cf(x + 6, y / 2, 0), white)
		end
		p("fine"):box(v3(13, 1.1, 15.4), 0.4, cf(x + 5.6, y - 0.55, 0.4), tread)
		-- a runner with stripes
		p("linen"):box(v3(12.4, 0.24, 9), 0.1, cf(x + 5.7, y + 0.06, -1), rgb(150, 40, 52))
		p("linen"):box(v3(0.24, 5.2, 9), 0.1, cf(x - 0.76, y - 3, -1), rgb(150, 40, 52))
		p("brass"):tube({ v3(x - 0.9, y - 5.8, -6), v3(x - 0.9, y - 5.8, 4) }, 0.24, 6, W)
		-- balusters
		for k = 0, 1 do
			local bx = x + 3 + k * 6
			p("paint"):lathe({
				v2(0.6, 0),
				v2(0.7, 1),
				v2(0.4, 2),
				v2(0.6, 5),
				v2(0.84, 7),
				v2(0.44, 9),
				v2(0.6, 13),
				v2(0.5, 21 + k * 3),
			}, 10, cf(bx, y, 6), white)
		end
		-- a small panel on the side
		if y > 12 and i ~= 2 then
			p("paint"):box(v3(8, y - 9, 0.5), 0.2, cf(x + 6, (y - 1) / 2, 7.1), dim(white, 0.84))
			p("paint"):box(v3(6.6, y - 10.4, 0.6), 0.24, cf(x + 6, (y - 1) / 2, 7.2), white)
		end
	end
	p("fine#2"):tube({ v3(0, 28.6, 6), v3(84, 70.6, 6) }, 1.3, 12, tread)
	p("fine#2"):lathe({
		v2(2.4, 0),
		v2(2.5, 1),
		v2(1.8, 2),
		v2(1.5, 14),
		v2(2, 22),
		v2(1.4, 28),
		v2(2.3, 29),
		v2(2.3, 30.4),
		v2(1.2, 31),
		v2(2.4, 33),
		v2(2.2, 35),
		v2(0.0005, 36.4),
	}, 18, cf(-2, 0, 6), tread)
end

-- a coat on its hook. The loop is at the origin; 22 long
function H.coat(c: Color3, lining: Color3): (Pen) -> ()
	return function(p: Pen)
		p("linen"):lathe({
			v2(1.2, 0),
			v2(2.4, -0.6),
			v2(4.6, -2.4),
			v2(5, -5),
			v2(4.7, -10),
			v2(5.2, -16),
			v2(5.8, -21.6),
			v2(5.6, -22),
		}, 44, nil, c)
		for i, q in p("linen").p do
			local a = math.atan2(q.Z, q.X)
			local t = math.clamp(-q.Y / 22, 0, 1)
			local fold = 1 + (sin(a * 9 + q.Y * 0.06) * 0.1 + sin(a * 5 + 1) * 0.06) * t
			p("linen").p[i] = v3(q.X * fold, q.Y, q.Z * fold * 0.42)
		end
		for _, s in { -1, 1 } do
			p("linen"):tube(
				curve({ v3(s * 4.2, -2.6, 0), v3(s * 5.6, -7, -0.6), v3(s * 5.4, -14, -0.9) }, 6),
				function(t: number)
					return 1.5 - t * 0.25
				end,
				12,
				c
			)
			p("linen"):lathe({ v2(1.2, 0), v2(1.5, 0.1), v2(1.5, 1.6), v2(1.2, 1.7) }, 12, cf(s * 5.4, -14.6, -0.9), c)
			p("fur"):tube(
				curve({ v3(s * 0.3, -0.6, 1), v3(s * 2.6, -1.4, 0), v3(s * 1.4, -4.4, -2) }, 5),
				0.9,
				9,
				lining
			)
			p("linen"):box(v3(2.6, 0.7, 0.5), 0.2, cf(s * 2.8, -14, -2.3), dim(c, 0.8))
		end
		for i = 0, 4 do
			p("ink"):blob(v3(0.8, 0.8, 0.4), 1, cf(0.3, -5.4 - i * 3, -2.2), GOLD)
		end
	end
end
-- the board of the coats: `w` wide, 1.5 thick, 8 deep, its top at 0, the wall at +z
function H.shelf(w: number): (Pen) -> ()
	return function(p: Pen)
		p("fine"):box(v3(w, 1.5, 8), 0.36, cf(0, -0.75, 0), rgb(150, 92, 60))
		p("fine"):box(v3(w - 1, 3.4, 0.8), 0.2, cf(0, -4, 3.7), rgb(150, 92, 60))
		for _, s in { -1, 1 } do
			p("fine"):tube(
				curve(
					{ v3(s * (w / 2 - 3), -6.6, 3.6), v3(s * (w / 2 - 3), -4, 1.4), v3(s * (w / 2 - 3), -1.6, -2.4) },
					5
				),
				0.6,
				8,
				rgb(150, 92, 60)
			)
		end
		for i = 0, math.floor(w / 10) - 1 do
			local x = -w / 2 + 6 + i * 10
			p("brass"):tube(curve({ v3(x, -3.6, 3.3), v3(x, -5.6, 1.8), v3(x, -5, 0.6), v3(x, -4, 0.6) }, 5), 0.3, 7, W)
			p("brass"):blob(v3(1, 1, 1), 1, cf(x, -3.6, 0.6), W)
		end
	end
end
-- hats, radius 2.2, 3 to 4 high
function H.hat(c: Color3, high: number): (Pen) -> ()
	return function(p: Pen)
		p("linen"):lathe({
			v2(3.6, 0.1),
			v2(3.7, 0.3),
			v2(2.2, 0.5),
			v2(2.1, high * 0.7),
			v2(1.7, high * 0.96),
			v2(0.6, high),
			v2(0, high * 0.94),
		}, 26, nil, c)
		p("cloth"):lathe({ v2(2.1, 0.5), v2(2.3, 0.6), v2(2.3, 1.3), v2(2.1, 1.4) }, 26, nil, dim(c, 1.6))
		p("leaf"):tube(curve({ v3(2.1, 0.9, 0), v3(2.6, 2.6, 0.4), v3(2.2, 4.4, 1) }, 5), function(t: number)
			return 0.1 + 0.3 * sin(t * pi)
		end, 6, GOLD)
	end
end

-- a boot or shoe lying along x: heel at -x, toe at +x, 13 long, 5 wide
function H.shoe(c: Color3, high: number): (Pen) -> ()
	return function(p: Pen)
		local b = p("ink")
		local rings: { { Vector3 } } = {}
		for i = 0, 14 do
			local t = i / 14
			local w = 2.1
				+ 0.5 * sin(math.min(1, t * 1.1) * pi)
				- (if t > 0.86 then (t - 0.86) * 9 else 0)
				- (if t < 0.1 then (0.1 - t) * 7 else 0)
			local top = if t < 0.45 then high else high - (high - 2.4) * math.min(1, (t - 0.45) / 0.3) ^ 0.8
			top -= if t > 0.86 then (t - 0.86) * 7 else 0
			table.insert(
				rings,
				Make.Mesh.ring(cf(6.4 - (1 - t) * 12.8, 0.7 + top / 2, 0) * ang(0, -pi / 2, 0), w * 2, top, 16, 2.6)
			)
		end
		b:loft(rings, c)
		p("paint"):box(v3(12.6, 0.8, 4.7), 0.36, cf(0, 0.4, 0), rgb(214, 176, 130))
		p("paint"):box(v3(3.6, 1, 4.4), 0.2, cf(-4.6, 0.5, 0), rgb(60, 40, 36))
		for i = 0, 3 do
			local x = 0.4 + i * 0.95
			local y = 0.9 + high - (high - 2.4) * math.min(1, math.max(0, (x / 12.8 + 0.05)) / 0.3) ^ 0.8
			p("paint"):tube({ v3(x, y - 0.2, -1), v3(x + 0.5, y + 0.1, 0), v3(x, y - 0.2, 1) }, 0.18, 5, CREAM)
		end
		p("fur"):lathe(
			{ v2(1.7, 0), v2(2.2, 0.1), v2(2.2, 0.8), v2(1.7, 0.9) },
			16,
			cf(-3, high + 0.2, 0),
			if high > 4.4 then rgb(236, 226, 206) else dim(c, 1.5)
		)
	end
end

-- a travelling bag, 14 x 16 x 8
function H.bag(p: Pen)
	local c = rgb(168, 96, 54)
	p("ink"):box(v3(13.8, 13.6, 7.8), 1.4, cf(0, 6.8, 0), c)
	for _, s in { -1, 1 } do
		p("ink"):box(v3(1.4, 13.9, 8.1), 0.3, cf(s * 4.4, 6.9, 0), dim(c, 0.62))
		p("brass"):box(v3(2, 1.6, 0.6), 0.2, cf(s * 4.4, 9.6, -4.1), W)
	end
	p("ink"):box(v3(14.1, 1.2, 8.1), 0.4, cf(0, 11, 0), dim(c, 0.62))
	p("ink"):tube(
		curve({ v3(-3, 13.4, 0), v3(-2.4, 15.6, 0), v3(2.4, 15.6, 0), v3(3, 13.4, 0) }, 6),
		0.55,
		9,
		dim(c, 0.62)
	)
	Make.card(p("print"), 1, 3.2, 3.2, cf(-0.4, 4, -3.96) * ang(0, 0, 0.14))
	Make.card(p("print"), 6, 2.8, 2.8, cf(1.4, 7.6, -3.98) * ang(0, 0, -0.2))
end
-- umbrellas in a stand, radius 4.4, 18 high
function H.umbrellas(p: Pen)
	p("brass"):lathe({
		v2(3.8, 0),
		v2(4.2, 0.4),
		v2(3.6, 1),
		v2(4, 9),
		v2(4.4, 10.4),
		v2(4, 10.4),
		v2(3.6, 9),
		v2(3.2, 1.2),
		v2(0, 1.2),
	}, 26, nil, rgb(190, 160, 130))
	for i, q in { { 1.4, 0.4, RED }, { -1.2, 1, rgb(44, 92, 110) }, { 0, -1.6, GOLD } } :: { { any } } do
		local at = cf(q[1], 1.4, q[2]) * ang(q[2] * 0.06, 0, -q[1] * 0.07)
		p("linen#" .. i):lathe({ v2(0.2, 0), v2(0.9, 3), v2(1.3, 9), v2(1.1, 13), v2(0.5, 15) }, 9, at, q[3])
		p("fine"):tube(
			curve({
				at * v3(0, 14, 0),
				at * v3(0, 19, 0),
				at * v3(0.8, 20.6, 0),
				at * v3(2, 19.8, 0),
				at * v3(2, 18.6, 0),
			}, 5),
			0.34,
			8,
			OAK
		)
	end
end

-- the front door: 34 wide, 62 high, stained glass above
function H.front(p: Pen)
	local c = rgb(46, 96, 100)
	p("paint"):box(v3(34, 62, 1.6), 0.2, cf(0, 31, 0), c)
	for _, s in { -1, 1 } do
		p("paint"):box(v3(3, 66, 3), 0.5, cf(s * 18.4, 33, -0.4), rgb(176, 190, 212))
		for _, q in { { 14, 19 }, { 33, 13 } } do
			p("paint"):box(v3(12.6, q[2], 1), 0.4, cf(s * 7.8, q[1], -0.7), dim(c, 0.8))
			p("paint"):box(v3(10.4, q[2] - 2.2, 1.2), 0.5, cf(s * 7.8, q[1], -0.8), dim(c, 1.1))
		end
	end
	p("paint"):box(v3(42, 4, 4), 0.8, cf(0, 66, -0.6), rgb(176, 190, 212))
	-- glass in lead: a sun over hills
	local cols = { rgb(255, 176, 72), rgb(96, 150, 220), rgb(214, 80, 60), rgb(70, 150, 120), rgb(150, 190, 240) }
	for i = 0, 8 do
		local a0, a1 = i / 9 * pi, (i + 1) / 9 * pi
		local o = v3(0, 44, -0.86)
		local g = p("glow")
		local r = 13
		local base = #g.p
		g:vert(o + v3(cos(a0) * 3.6, sin(a0) * 3.6, 0), dim(cols[i % 4 + 2], 0.6))
		g:vert(o + v3(cos(a0) * r, sin(a0) * r, 0), dim(cols[i % 4 + 2], 0.6))
		g:vert(o + v3(cos(a1) * r, sin(a1) * r, 0), dim(cols[i % 4 + 2], 0.6))
		g:vert(o + v3(cos(a1) * 3.6, sin(a1) * 3.6, 0), dim(cols[i % 4 + 2], 0.6))
		g:quad(base + 1, base + 4, base + 3, base + 2)
		p("ink"):tube(
			{ o + v3(cos(a0) * 3.6, sin(a0) * 3.6, -0.1), o + v3(cos(a0) * r, sin(a0) * r, -0.1) },
			0.26,
			5,
			rgb(30, 30, 40)
		)
	end
	p("glow"):lathe({ v2(0, 0.1), v2(3.6, 0) }, 20, cf(0, 44, -0.86) * ang(-pi / 2, 0, 0), dim(cols[1], 0.8))
	local arc = {}
	for i = 0, 20 do
		local a = i / 20 * pi
		table.insert(arc, v3(cos(a) * 13, 44 + sin(a) * 13, -1))
	end
	p("paint"):tube(arc, 0.9, 8, rgb(176, 190, 212))
	p("paint"):box(v3(28, 1.4, 1.6), 0.4, cf(0, 43.6, -0.8), rgb(176, 190, 212))
	p("brass"):blob(v3(2.6, 2.6, 2.6), 2, cf(13.6, 30, -2.4), W)
	p("brass"):box(v3(8, 2.6, 0.6), 0.3, cf(0, 24.6, -1.2), W)
	-- a wreath
	for i = 0, 39 do
		local a = i / 40 * 2 * pi
		for k = 0, 2 do
			local b = a + k * 0.9
			local o = v3(cos(a) * 5.4, 35 + sin(a) * 5.4, -2)
			p("leaf"):tube({ o, o + v3(cos(b + a) * 1.7, sin(b + a) * 1.7, -0.7) }, function(t: number)
				return 0.36 * (1 - t * 0.8)
			end, 4, dim(rgb(52, 112, 74), 0.7 + (i + k) % 4 * 0.14))
		end
		if i % 5 == 0 then
			p("ink"):blob(v3(1, 1, 1), 1, cf(cos(a) * 5.4, 35 + sin(a) * 5.4, -3), RED)
		end
	end
	p("cloth"):blob(v3(4, 2, 1.4), 1, cf(0, 29.4, -3), RED)
end

-- the little door: the frame stands in the skirting, the leaf is open. The way goes to +z; 6 wide, 2.7 high
function H.little(p: Pen)
	local wood = rgb(214, 148, 84)
	for _, s in { -1, 1 } do
		p("wood"):box(v3(0.6, 2.9, 0.8), 0.14, cf(s * 3.25, 1.45, -0.3), wood)
		p("wood"):box(v3(0.9, 0.4, 1), 0.12, cf(s * 3.25, 0.2, -0.3), dim(wood, 0.8))
	end
	p("wood"):box(v3(7.8, 0.5, 1.1), 0.18, cf(0, 3, -0.4), wood)
	p("wood"):extrude({ v2(3.6, 0), v2(0, 1.5), v2(-3.6, 0) }, 0.7, 0.12, cf(0, 3.2, -0.3), dim(wood, 0.9))
	for _, s in { -1, 1 } do -- a roof of three matches a side
		for i = 0, 6 do
			local at = cf(s * (0.3 + i * 0.6), 4.82 - i * 0.25, -0.6) * ang(0, 0, -s * 0.4)
			p("wood"):box(v3(0.66, 0.16, 1.7), 0.05, at, dim(rgb(190, 62, 50), 0.84 + i % 3 * 0.12))
		end
	end
	-- the leaf, wide open
	local leaf = cf(3.2, 0, -0.6) * ang(0, 1.95, 0) * cf(-1.45, 0, 0)
	p("wood"):box(v3(2.8, 2.6, 0.3), 0.1, leaf * cf(0, 1.32, 0), rgb(56, 118, 112))
	for _, x in { -0.7, 0, 0.7 } do
		p("wood"):box(v3(0.06, 2.5, 0.34), 0.01, leaf * cf(x, 1.32, 0), rgb(32, 74, 74))
	end
	p("brass"):blob(v3(0.4, 0.4, 0.6), 1, leaf * cf(-1.1, 1.3, 0), W)
	-- a lamp, a mat of felt, a pot with a sprig, a stamp for a sign
	p("brass"):tube(curve({ v3(-3.9, 2.4, -0.4), v3(-4, 3.4, -1), v3(-4, 3.3, -1.7) }, 4), 0.09, 6, W)
	p("glow"):blob(v3(0.7, 0.9, 0.7), 2, cf(-4, 2.8, -1.7), rgb(236, 124, 56))
	p("brass"):lathe({ v2(0.5, 3.2), v2(0.0005, 3.7) }, 10, cf(-4, 0, -1.7), W)
	p("cloth"):box(v3(5, 0.12, 2.6), 0.04, cf(0, 0.06, -2.4), RED)
	p("cloth"):box(v3(4.2, 0.14, 1.8), 0.04, cf(0, 0.065, -2.4), GOLD)
	p("plaster"):lathe({ v2(0.5, 0), v2(0.7, 0.9), v2(0.8, 1), v2(0.5, 1) }, 12, cf(4.8, 0, -1.7), rgb(196, 100, 62))
	for i = 0, 12 do
		local a = i * 2.4
		p("leaf"):tube(
			{ v3(4.8, 1, -1.7), v3(4.8 + cos(a) * 0.6, 1.8 + i % 4 * 0.2, -1.7 + sin(a) * 0.6) },
			function(t: number)
				return 0.1 * (1 - t * 0.7)
			end,
			4,
			dim(rgb(66, 132, 82), 0.8 + i % 3 * 0.2)
		)
	end
	Make.card(p("print"), 9, 0.9, 1, cf(-2.4, 3.6, -0.72))
end

-- the door between the rooms: leaf 24 wide, 66 high, with the hole for the flap at the foot (x from -4 to 4, 5.8 high)
function H.inner(p: Pen)
	local c = rgb(196, 178, 150)
	for _, s in { -1, 1 } do
		p("paint"):box(v3(8, 5.8, 3), 0.1, cf(s * 8, 2.9, 0), c)
	end
	p("paint"):box(v3(24, 60.2, 3), 0.1, cf(0, 35.9, 0), c)
	for side = -1, 1, 2 do
		local at = if side == -1 then CFrame.identity else ang(0, pi, 0)
		for _, s in { -1, 1 } do
			for _, q in { { 18, 17 }, { 46, 32 } } do
				p("paint"):box(v3(9, q[2], 0.7), 0.3, at * cf(s * 5.6, q[1], -1.6), dim(c, 0.84))
				p("paint"):box(v3(7, q[2] - 2, 0.9), 0.4, at * cf(s * 5.6, q[1], -1.7), c)
			end
			p("paint"):box(v3(2.6, 69, 2), 0.5, at * cf(s * 13.2, 34.5, -4), rgb(236, 220, 192))
		end
		p("paint"):box(v3(30, 3, 2.4), 0.6, at * cf(0, 68, -4), rgb(236, 220, 192))
		p("brass"):blob(v3(2.4, 2.4, 2.4), 2, at * cf(side * 9.6, 30, -3.4), W)
		-- brass around the flap
		for _, s in { -1, 1 } do
			p("brass"):box(v3(0.6, 6.4, 0.6), 0.2, at * cf(s * 4.3, 3.1, -1.7), W)
		end
		p("brass"):box(v3(9.2, 0.6, 0.6), 0.2, at * cf(0, 6.1, -1.7), W)
	end
end
function H.flap(p: Pen) -- hangs from its upper edge: 7.8 wide, 5.6 high
	p("wood"):box(v3(7.8, 5.6, 0.4), 0.14, cf(0, -2.8, 0), rgb(206, 146, 84))
	for _, z in { -0.24, 0.24 } do
		p("ink"):blob(v3(1.6, 1.3, 0.12), 1, cf(0, -3, z), rgb(80, 46, 36)) -- a paw
		for i = -1, 1 do
			p("ink"):blob(v3(0.6, 0.76, 0.12), 1, cf(i * 0.8, -2, z), rgb(80, 46, 36))
		end
	end
end

-- the inside of a wall: planks, nails, webs. A piece `long` along x, h high, d thick
function H.planks(long: number, h: number, d: number): (Pen) -> ()
	return function(p: Pen)
		local n = math.max(1, math.round(h / 1.5))
		for i = 0, n - 1 do
			local c = dim(rgb(126, 88, 62), 0.74 + (i * 5 % 4) * 0.12)
			p("wood"):box(v3(long, h / n - 0.1, d), 0.08, cf(0, (i + 0.5) * h / n, 0), c)
		end
		for i = 0, math.floor(long / 7) do
			local x = -long / 2 + 1 + i * 7
			if x < long / 2 then
				p("wood"):box(v3(0.8, h, d + 0.36), 0.1, cf(x, h / 2, 0), rgb(92, 62, 48))
				for _, z in { -1, 1 } do
					p("silver"):blob(v3(0.24, 0.24, 0.16), 0, cf(x, h * 0.7, z * (d / 2 + 0.2)), rgb(170, 170, 180))
				end
			end
		end
	end
end

-- what the tiny ones have put up along the way through the wall: 15 long, flat on the wall, facing -z
function H.alley(kind: number): (Pen) -> ()
	return function(p: Pen)
		local glow = rgb(214, 96, 40)
		local function stamp(x: number, y: number, cell: number, turn: number)
			local at = cf(x, y, -0.06) * ang(0, 0, turn)
			p("paper"):box(v3(1.1, 1.3, 0.05), 0.01, at, rgb(240, 226, 196))
			Make.card(p("print"), cell, 0.9, 1.1, at * cf(0, 0, -0.04))
			p("ink"):blob(v3(0.16, 0.16, 0.16), 1, at * cf(0, 0.55, -0.06), RED)
		end
		local function window(x: number, y: number)
			p("glow"):box(v3(1.1, 0.9, 0.06), 0.01, cf(x, y, -0.04), glow)
			for _, q in
				{
					{ 0, 0.5, 1.4, 0.14 },
					{ 0, -0.5, 1.5, 0.2 },
					{ -0.6, 0, 0.14, 1.1 },
					{ 0.6, 0, 0.14, 1.1 },
					{ 0, 0, 0.08, 1 },
				}
			do
				p("paint"):box(v3(q[3], q[4], 0.18), 0.03, cf(x + q[1], y + q[2], -0.1), rgb(226, 196, 150))
			end
			for i = -1, 1 do -- a box of green under it
				p("leaf"):blob(v3(0.46, 0.36, 0.26), 1, cf(x + i * 0.4, y - 0.56, -0.24), rgb(62, 122, 80))
				p("ink"):blob(
					v3(0.14, 0.14, 0.14),
					0,
					cf(x + i * 0.4 + 0.08, y - 0.42, -0.32),
					if i == 0 then GOLD else RED
				)
			end
		end
		local function door(x: number, c: Color3)
			p("paint"):box(v3(1.3, 2.1, 0.12), 0.04, cf(x, 1.05, -0.06), c)
			for _, s in { -1, 1 } do
				p("paint"):box(v3(0.18, 2.3, 0.22), 0.04, cf(x + s * 0.72, 1.15, -0.1), rgb(226, 196, 150))
			end
			p("paint"):box(v3(1.8, 0.22, 0.26), 0.05, cf(x, 2.3, -0.12), rgb(226, 196, 150))
			p("glow"):lathe({ v2(0, 0.05), v2(0.26, 0) }, 12, cf(x, 1.6, -0.14) * ang(-pi / 2, 0, 0), glow)
			p("brass"):blob(v3(0.16, 0.16, 0.16), 1, cf(x + 0.46, 1.02, -0.18), W)
			p("paint"):box(v3(1.4, 0.05, 0.6), 0.02, cf(x, 0.03, -0.42), RED)
		end
		if kind == 1 then
			door(-4.6, rgb(52, 112, 120))
			window(-2.3, 1.7)
			stamp(0.6, 1.9, 1, 0.06)
			stamp(2, 1.7, 5, -0.05)
			-- a reel for a barrel, with needles in it
			p("paint"):lathe({
				v2(0.36, 0),
				v2(0.36, 0.12),
				v2(0.28, 0.16),
				v2(0.28, 0.8),
				v2(0.36, 0.84),
				v2(0.36, 0.96),
				v2(0, 0.96),
			}, 14, cf(4.6, 0, -0.42), GOLD)
			for i = -1, 1 do
				p("silver"):tube({ v3(4.6 + i * 0.1, 0.9, -0.42), v3(4.6 + i * 0.4, 2.3, -0.34) }, 0.035, 4, W)
			end
		elseif kind == 2 then
			window(-4.4, 1.6)
			window(-1.6, 1.6)
			door(0.8, rgb(178, 62, 52))
			stamp(3.2, 1.8, 7, 0.04)
			stamp(5, 2, 8, -0.08)
		else
			stamp(-5, 1.9, 3, -0.04)
			-- pins for coats: a leaf, a scarf of wool
			p("paint"):box(v3(4, 0.22, 0.14), 0.04, cf(-1.6, 2.2, -0.07), OAK)
			for i = 0, 3 do
				p("brass"):tube({ v3(-3.1 + i, 2.2, -0.1), v3(-3.1 + i, 2.24, -0.34) }, 0.04, 5, W)
			end
			p("bigknit"):box(v3(0.4, 1.3, 0.1), 0.05, cf(-3.1, 1.5, -0.26), rgb(214, 148, 62))
			p("paint"):box(v3(0.7, 1, 0.12), 0.06, cf(-1.1, 1.66, -0.26), rgb(62, 100, 146))
			door(2.6, rgb(214, 148, 62))
			window(5, 1.7)
		end
		-- a string of the smallest lights under the ceiling
		local line = Make.hang(v3(-7.4, 3.3, -0.14), v3(7.4, 3.3, -0.14), 0.5, 20)
		p("paint"):tube(line, 0.03, 4, rgb(34, 60, 52))
		for i = 2, 20, 2 do
			p("glow"):blob(
				v3(0.18, 0.28, 0.18),
				1,
				cf(line[i] - v3(0, 0.16, 0)),
				if i % 6 == 0 then rgb(206, 44, 34) else rgb(232, 110, 50)
			)
		end
	end
end
-- the floor in there: lolly sticks side by side, and used matches overhead, along x
function H.sticks(long: number): (Pen) -> ()
	return function(p: Pen)
		local tints = { rgb(226, 178, 118), rgb(206, 156, 100), rgb(236, 194, 138), rgb(190, 140, 92) }
		local n = math.floor(long / 0.66)
		for i = 0, n - 1 do
			local x = -long / 2 + (i + 0.5) * long / n
			local c = tints[i * 7 % 4 + 1]
			if i % 11 == 4 then -- somebody ate a raspberry one
				c = rgb(196, 92, 84)
			elseif i % 17 == 9 then
				c = rgb(96, 140, 150)
			end
			p("wood"):box(v3(0.6, 0.16, 5.7), 0.03, cf(x, -0.05, i % 3 * 0.04) * ang(0, (i * 5 % 7 - 3) * 0.004, 0), c)
		end
		for i = 0, math.floor(long / 7) do
			local x, s = -long / 2 + 1.6 + i * 7, if i % 2 == 0 then 1 else -1
			if x < long / 2 then
				p("wood"):box(v3(0.26, 0.24, 5.4), 0.04, cf(x, 3.5, 0), rgb(222, 178, 122))
				p("ink"):blob(v3(0.42, 0.4, 0.7), 2, cf(x, 3.46, s * 2.2), if i % 3 == 1 then rgb(40, 34, 38) else RED)
			end
		end
	end
end

-- a ribbon laid down as a carpet, along x
function H.ribbon(long: number): (Pen) -> ()
	return function(p: Pen)
		p("velvet"):box(v3(long, 0.06, 2.4), 0.02, cf(0, 0.05, 0), rgb(168, 44, 50))
		for _, s in { -1, 1 } do
			p("paint"):box(v3(long, 0.08, 0.16), 0.02, cf(0, 0.05, s * 1.1), GOLD)
		end
	end
end

return H
