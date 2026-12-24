--!strict
-- What stands in the living room. Every drawing stands on its origin; its front looks to -z.
-- Outlines follow Room.Solids: a small person walks on these tops and stops at these sides.
local Make = require(script.Parent.Parent.Kit.Make)

local F = {}
type Pen = Make.Pen
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rgb, dim = Color3.fromRGB, Make.dim
local pi, sin, cos = math.pi, math.sin, math.cos
local W = rgb(255, 255, 255)
local CREAM, RED, GOLD = rgb(246, 232, 202), rgb(190, 50, 46), rgb(228, 164, 62)
local WALNUT, OAK, PINE = rgb(112, 62, 40), rgb(158, 100, 58), rgb(214, 160, 98)
local curve = Make.Mesh.curve

local function turned(p: Pen, stuff: string, r: number, h: number, at: CFrame, c: Color3)
	p(stuff):lathe({
		v2(r * 0.55, 0),
		v2(r * 0.8, h * 0.05),
		v2(r * 0.55, h * 0.12),
		v2(r * 0.7, h * 0.3),
		v2(r, h * 0.55),
		v2(r * 0.6, h * 0.74),
		v2(r * 0.95, h * 0.8),
		v2(r * 0.95, h),
	}, 16, at, c)
end

-- buttoned cloth facing -z
local function buttoned(
	p: Pen,
	stuff: string,
	w: number,
	h: number,
	at: CFrame,
	deep: number,
	sx: number,
	sy: number,
	c: Color3
)
	p(stuff):sheet(w, h, math.round(w * 1.5), math.round(h * 1.5), function(x: number, y: number): (number, Color3?)
		local best = math.huge
		local row = math.round(y / sy)
		for r = row - 1, row + 1 do
			local off = (r % 2) * 0.5
			local dx, dy = x - (math.round(x / sx - off) + off) * sx, y - r * sy
			best = math.min(best, dx * dx + dy * dy)
		end
		local a, b = x / sx + y / (2 * sy), x / sx - y / (2 * sy)
		local fa, fb = math.abs(a - math.round(a)), math.abs(b - math.round(b))
		local rim = math.min(1, (w / 2 - math.abs(x)) * 0.7) * math.min(1, (h / 2 - math.abs(y)) * 0.7)
		return (1 - math.exp(-best / 1.6)) * (0.68 + 0.32 * math.min(1, math.min(fa, fb) * 6)) * deep * math.max(0, rim),
			c
	end, at * ang(pi / 2, 0, 0) * ang(0, pi, 0))
end

-- a cushion standing on its corner or lying
local function cushion(p: Pen, stuff: string, w: number, h: number, d: number, at: CFrame, c: Color3)
	p(stuff):blob(v3(w, h, d), 3, at, c, function(q: Vector3): number
		local m = math.max(math.abs(q.X), math.abs(q.Y))
		return 0.86 + 0.42 * (m - 0.7) * (1 - math.abs(q.Z))
	end)
end

-- the sofa: 51 wide, 28 deep, seat at 14, back 30, arms 20
function F.sofa(p: Pen)
	local c = rgb(48, 116, 86)
	for _, x in { -24.5, 24.5 } do
		for _, z in { -13, 12 } do
			turned(p, "fine", 1.3, 4.8, cf(x, 0, z), WALNUT)
		end
	end
	p("velvet"):box(v3(50.6, 4.4, 27.4), 1.2, cf(0, 7, 0), c)
	for i = -1, 1 do
		p("velvet"):box(v3(13.4, 5, 21), 1.7, cf(i * 13.7, 11.5, -3.2), dim(c, 1.06))
	end
	p("velvet"):box(v3(42, 17, 6.4), 2, cf(0, 21, 10.6) * ang(-0.05, 0, 0), c)
	buttoned(p, "velvet", 40, 14, cf(0, 21.6, 7.2) * ang(-0.05, 0, 0), 1.7, 6.4, 5, dim(c, 1.06))
	p("velvet"):tube(
		curve({ v3(-23, 28, 10.6), v3(-8, 28.8, 10.6), v3(8, 28.8, 10.6), v3(23, 28, 10.6) }, 6),
		1.9,
		14,
		c
	)
	for _, s in { -1, 1 } do
		p("velvet"):box(v3(4.8, 11, 26), 1.5, cf(s * 22.9, 11, -0.4), c)
		p("velvet"):tube(
			curve({ v3(s * 23, 24, 10), v3(s * 23, 19, 3), v3(s * 23, 17.7, -4), v3(s * 23, 17.7, -12.6) }, 6),
			2.3,
			14,
			c
		)
		p("brass"):lathe(
			{ v2(0.0005, 0.6), v2(1, 0.5), v2(1.7, 0.1), v2(1.7, 0) },
			18,
			cf(s * 23, 17.7, -13) * ang(-pi / 2, 0, 0),
			W
		)
		for i = 0, 8 do
			p("brass"):blob(v3(0.7, 0.7, 0.5), 1, cf(s * 23, 6 + i * 1.15, -13.6), W)
		end
	end
	for i = -20, 20 do -- fringe
		p("cloth"):tube({ v3(i * 1.2, 5, -13.7), v3(i * 1.2, 3.6, -13.7) }, 0.3, 5, GOLD)
	end
	cushion(p, "velvet#2", 12, 12, 5, cf(-15, 20, 3.4) * ang(-0.3, 0.2, 0.24), rgb(212, 92, 58))
	cushion(p, "linen", 11, 11, 4.6, cf(14, 19.6, 3) * ang(-0.3, -0.24, -0.3), rgb(240, 214, 160))
	cushion(p, "velvet#3", 10, 10, 4.4, cf(-7, 18.6, 1.6) * ang(-0.34, 0.1, 0.6), rgb(44, 84, 128))
	-- a knitted throw over the arm
	p("bigknit"):sheet(10, 30, 12, 34, function(x: number): (number, Color3?)
		return sin(x * 0.9) * 0.24, rgb(236, 208, 150)
	end, cf(23, 20, -2), true)
	for i, q in p("bigknit").p do
		local over = q.X - 23
		local along = (q.Z + 2) / 30 -- wrapped across the arm
		local a = along * 2.4 * pi / 1.25
		local side = math.clamp(a, -pi / 2, pi / 2)
		local rest = a - side
		p("bigknit").p[i] = v3(
			23 + sin(side) * 2.9 + (if rest ~= 0 then math.sign(rest) * 0.3 else 0),
			17.9 + cos(side) * 2.6 - math.abs(rest) * 3.6,
			-4 + over * 1.05 + (q.Y - 20)
		)
	end
end

-- the armchair: 36 wide, 32 deep (front at -16), seat 12, back 34, arms 20
function F.armchair(p: Pen)
	local c = rgb(222, 148, 46)
	for _, x in { -16, 16 } do
		for _, z in { -14, 14 } do
			turned(p, "fine", 1.3, 5.2, cf(x, 0, z), WALNUT)
		end
	end
	p("velvet"):box(v3(35.6, 4, 31), 1.2, cf(0, 6.8, 0), c)
	p("velvet"):box(v3(25.6, 4.6, 24.6), 1.8, cf(0, 9.9, -3.4), dim(c, 1.06))
	p("velvet"):box(v3(31, 24, 6.4), 2.4, cf(0, 21, 12.4) * ang(-0.06, 0, 0), c)
	buttoned(p, "velvet", 26, 17, cf(0, 23, 9) * ang(-0.06, 0, 0), 1.8, 6, 5, dim(c, 1.06))
	p("velvet"):tube(curve({ v3(-14, 31, 12.4), v3(-6, 33, 12.4), v3(6, 33, 12.4), v3(14, 31, 12.4) }, 6), 2, 14, c)
	for _, s in { -1, 1 } do
		p("velvet"):box(v3(4.6, 11, 25), 1.5, cf(s * 15.5, 11.6, -3.4), c)
		p("velvet"):tube(
			curve(
				{ v3(s * 15.6, 25, 10.6), v3(s * 15.6, 19.5, 5), v3(s * 15.6, 17.9, -4), v3(s * 15.6, 17.9, -14.4) },
				6
			),
			2.2,
			14,
			c
		)
		p("brass"):lathe(
			{ v2(0.0005, 0.6), v2(1, 0.5), v2(1.7, 0.1), v2(1.7, 0) },
			18,
			cf(s * 15.6, 17.9, -14.8) * ang(-pi / 2, 0, 0),
			W
		)
		p("velvet"):blob(v3(5, 11, 6), 3, cf(s * 14.6, 27, 9.6), c)
	end
	for i = -13, 13 do
		p("cloth"):tube({ v3(i * 1.28, 5, -15.7), v3(i * 1.28, 3.6, -15.7) }, 0.3, 5, rgb(150, 60, 50))
	end
	-- the blanket of squares over the back
	local cols = { rgb(196, 60, 54), rgb(56, 112, 120), rgb(240, 220, 180), rgb(96, 70, 112), rgb(206, 120, 84) }
	for ix = 0, 3 do
		for iz = 0, 5 do
			local col = (ix * 2 + iz * 3) % 5 + 1
			local pen = p("bigknit#" .. col)
			local base = #pen.p
			pen:sheet(4.5, 4.5, 3, 3, function(): (number, Color3?)
				return 0, cols[col]
			end, cf(-6.9 + ix * 4.6, 0, -11.5 + iz * 4.6), true)
			for i = base + 1, #pen.p do
				local q = pen.p[i]
				local t = q.Z -- along the back: up the front, over the top, down behind
				local top = 34.9
				local pos: Vector3
				if t < 2 then
					pos = v3(q.X, top + (t - 2) * 1, 8.2 + (t - 2) * 0.05 + sin(q.X * 0.8) * 0.25)
				elseif t < 6 then
					local a = (t - 2) / 4 * pi
					pos = v3(q.X, top + sin(a) * 1.4, 12.4 - cos(a) * 3.9)
				else
					pos = v3(q.X, top - (t - 6), 16.3)
				end
				pen.p[i] = pos
			end
		end
	end
end

-- a round-cornered table, 46 x 24, top at 14
function F.table(p: Pen)
	p("fine"):box(v3(46, 1.7, 24), 0.7, cf(0, 13.15, 0), OAK)
	p("fine"):box(v3(42, 2.2, 20), 0.4, cf(0, 11.3, 0), dim(OAK, 0.9))
	for _, x in { -21, 21 } do
		for _, z in { -10, 10 } do
			turned(p, "fine", 1.25, 12, cf(x, 0, z), OAK)
		end
	end
	-- a runner with a fringe
	p("linen"):box(v3(11, 0.12, 24.3), 0.03, cf(-15, 14.02, 0), rgb(240, 226, 196))
	for _, s in { -1, 1 } do
		p("linen"):box(v3(11, 4.6, 0.14), 0.03, cf(-15, 11.8, s * 12.2), rgb(240, 226, 196))
		p("cloth"):box(v3(11, 0.7, 0.2), 0.03, cf(-15, 11, s * 12.24), RED)
		for i = -8, 8 do
			p("cloth"):tube({ v3(-15 + i * 0.64, 9.6, s * 12.2), v3(-15 + i * 0.64, 8.6, s * 12.2) }, 0.12, 4, RED)
		end
	end
end
-- on the table: teapot, cup, an open book, glasses
function F.tea(p: Pen)
	local white, blue = rgb(240, 238, 230), rgb(56, 100, 160)
	local c = p("china")
	c:lathe({
		v2(1.5, 0),
		v2(1.6, 0.2),
		v2(2.7, 1.2),
		v2(3, 2.4),
		v2(2.4, 3.8),
		v2(1.6, 4.3),
		v2(1.7, 4.5),
		v2(1, 5),
		v2(0.3, 5.2),
		v2(0.5, 5.6),
		v2(0.0005, 5.8),
	}, 28, nil, white)
	c:lathe({ v2(2.98, 2.1), v2(3.08, 2.3), v2(3, 2.6) }, 28, nil, blue)
	c:lathe({ v2(2.1, 0.7), v2(2.3, 0.8), v2(2.4, 1) }, 28, nil, blue)
	c:tube(curve({ v3(2.6, 1.6, 0), v3(4, 2.4, 0), v3(4.6, 4.2, 0) }, 6), function(t: number)
		return 0.62 - t * 0.3
	end, 10, white)
	c:tube(curve({ v3(-2.4, 3.6, 0), v3(-4.4, 3.8, 0), v3(-4.4, 1.7, 0), v3(-2.6, 1.3, 0) }, 6), 0.26, 8, white)
end
function F.openbook(p: Pen)
	p("cloth"):box(v3(12.4, 0.24, 8.6), 0.08, cf(0, 0.12, 0), rgb(150, 50, 46))
	for _, s in { -1, 1 } do
		p("paper"):sheet(5.8, 8, 10, 2, function(x: number): (number, Color3?)
			local t = (x * s + 2.9) / 5.8
			return 0.25 + sin(t * pi * 0.7 + 0.5) * 0.8 * (1 - t * 0.5), rgb(244, 232, 204)
		end, cf(s * 2.95, 0.1, 0))
		p("paper"):box(v3(5.7, 0.5, 7.9), 0.05, cf(s * 2.95, 0.3, 0), rgb(222, 206, 170))
		Make.card(
			p("print"),
			if s < 0 then 12 else 6,
			4.4,
			5.6,
			cf(s * 3.1, 1.12, 0) * ang(0, 0, -s * 0.06) * ang(pi / 2, 0, 0)
		)
	end
end
function F.glasses(p: Pen)
	for _, s in { -1, 1 } do
		local ring = {}
		for i = 0, 16 do
			local a = i / 16 * 2 * pi
			table.insert(ring, v3(s * 1.5 + cos(a) * 1.1, 1.1 + sin(a) * 1.05, 0))
		end
		p("brass"):tube(ring, 0.12, 6, W)
		p("glass"):lathe(
			{ v2(1.05, 0.03), v2(0, 0.06) },
			16,
			cf(s * 1.5, 1.1, 0) * ang(pi / 2, 0, 0),
			rgb(200, 226, 250)
		)
		p("brass"):tube(curve({ v3(s * 2.6, 1.3, 0), v3(s * 2.7, 1.2, 2.4), v3(s * 2.5, 0.2, 4.6) }, 5), 0.1, 6, W)
	end
	p("brass"):tube({ v3(-0.42, 1.3, 0), v3(0, 1.6, 0), v3(0.42, 1.3, 0) }, 0.11, 6, W)
end
-- a book, w along the back, h thick, d deep, lying
function F.lying(c: Color3, w: number, h: number, d: number): (Pen) -> ()
	return function(p: Pen)
		p("paper"):box(v3(w - 0.4, h - 0.4, d - 0.4), 0.06, cf(0, h / 2, 0.1), rgb(236, 220, 184))
		for _, y in { 0.14, h - 0.14 } do
			p("cloth"):box(v3(w, 0.28, d), 0.08, cf(0, y, 0), c)
		end
		p("cloth"):box(v3(w, h, 0.4), 0.18, cf(0, h / 2, -d / 2 + 0.1), c)
		for _, k in { -0.36, 0.36 } do
			p("brass"):box(v3(0.2, h * 0.9, 0.12), 0.03, cf(k * w, h / 2, -d / 2 - 0.12), W)
		end
	end
end

-- cupboard and shelves: 58 wide, 14 deep; the back at z = +7. Lower part to 22, boards with tops at 31.5 and 53.5
function F.shelves(p: Pen)
	local c, light = rgb(116, 62, 42), rgb(140, 78, 50)
	p("fine"):box(v3(57.6, 18.6, 13), 0.4, cf(0, 11, 0.4), c)
	p("fine"):box(v3(58, 1.5, 14), 0.5, cf(0, 21.25, 0), light)
	p("fine"):box(v3(57, 2, 12.6), 0.4, cf(0, 1, 0.6), dim(c, 0.8))
	for i = -1, 1 do
		local x = i * 18.8
		p("fine#2"):box(v3(17.6, 15.6, 0.9), 0.3, cf(x, 11.6, -6.3), light)
		p("fine"):box(v3(13, 11, 0.6), 0.28, cf(x, 11.6, -6.9), c)
		p("fine#2"):box(v3(10, 8, 0.7), 0.4, cf(x, 11.6, -7), light)
		p("brass"):blob(v3(1.3, 1.3, 1.3), 2, cf(x + (if i == 1 then -7.6 else 7.6), 11.6, -7.4), W)
	end
	-- sides, back and boards
	for _, s in { -1, 1 } do
		p("fine"):box(v3(1.6, 52, 11.4), 0.3, cf(s * 28.3, 47, 1.1), c)
	end
	p("fine#3"):box(v3(56, 52, 0.8), 0.1, cf(0, 47, 6.7), rgb(54, 88, 92))
	p("fine#2"):box(v3(58, 1.5, 12), 0.36, cf(0, 30.75, 1), light)
	p("fine#2"):box(v3(58, 1.5, 12), 0.36, cf(0, 52.75, 1), light)
	p("fine"):box(v3(60, 2.6, 13), 0.7, cf(0, 74, 0.6), c)
	p("fine"):extrude(
		{ v2(24, 0), v2(16, 3), v2(8, 3.6), v2(0, 6.6), v2(-8, 3.6), v2(-16, 3), v2(-24, 0) },
		1.6,
		0.4,
		cf(0, 75, -4),
		light
	)
	-- brackets
	for _, y in { 30, 52 } do
		for _, s in { -1, 1 } do
			p("fine"):box(v3(1.4, 4.4, 6), 0.6, cf(s * 26.8, y - 2.4, 3), c)
		end
	end
	-- a row of lights under the upper board
	for i = -4, 4 do
		p("glow"):blob(v3(0.9, 0.9, 0.9), 1, cf(i * 6, 51.4, -3.6), rgb(255, 212, 140))
	end
end
-- standing books, from x = 0 to about `wide`, against the wall at z = +
function F.row(wide: number, seed: number): (Pen) -> ()
	return function(p: Pen)
		local cols = {
			RED,
			rgb(44, 92, 100),
			GOLD,
			rgb(104, 60, 90),
			rgb(62, 112, 80),
			rgb(52, 84, 132),
			rgb(146, 78, 48),
			rgb(228, 206, 168),
		}
		local x, i = 0, seed
		while x < wide - 1 do
			i += 1
			local w = 1.3 + (i * 0.618 % 1) * 1.6
			local h = 10.5 + (i * 0.371 % 1) * 5
			local d = 7.4 + (i * 0.77 % 1) * 1.4
			local lean = if i % 7 == 0 then 0.1 else 0
			local c = cols[(i * 5) % #cols + 1]
			local at = cf(x + w / 2, h / 2, 0) * ang(0, 0, lean)
			p("cloth"):box(v3(w, h, d), 0.24, at, c)
			p("paper"):box(v3(w - 0.4, 0.2, d - 0.8), 0.02, at * cf(0, h / 2, 0.2), rgb(236, 220, 184))
			for _, k in { -0.36, 0.28, 0.36 } do
				p("brass"):box(v3(w * 0.98, 0.18, 0.1), 0.02, at * cf(0, k * h, -d / 2 - 0.02), W)
			end
			if i % 3 == 0 then
				p("brass"):blob(v3(w * 0.5, w * 0.5, 0.1), 1, at * cf(0, 0, -d / 2 - 0.02), W)
			end
			x += w + 0.06
		end
	end
end

-- chest of drawers: 34 wide, 26 deep, 26 high, front at -13; the drawers are drawn apart
function F.chest(p: Pen)
	local c = rgb(172, 108, 62)
	p("fine"):box(v3(34, 1.8, 26), 0.6, cf(0, 25.1, 0), dim(c, 1.12))
	p("fine"):box(v3(33, 1.8, 25), 0.4, cf(0, 0.9, 0), dim(c, 0.8))
	for _, s in { -1, 1 } do
		p("fine"):box(v3(2.4, 23, 25), 0.4, cf(s * 15.4, 13, 0), c)
	end
	p("fine"):box(v3(30, 23, 1), 0.1, cf(0, 13, 12), dim(c, 0.7))
	for _, y in { 8.1, 15.1, 21.7 } do
		p("fine"):box(v3(29, 0.7, 24), 0.1, cf(0, y, 0), dim(c, 0.9))
	end
	p("fine#4"):box(v3(28.4, 2.2, 0.8), 0.2, cf(0, 23.2, -12.3), dim(c, 1.05))
end
-- a drawer 28 wide, h high, d deep, its front at -d/2; full of wool and cloth
function F.drawer(h: number, d: number): (Pen) -> ()
	return function(p: Pen)
		local c = rgb(192, 124, 72)
		p("fine"):box(v3(28, h - 0.5, 1.2), 0.4, cf(0, h / 2, -d / 2 + 0.6), c)
		p("fine#2"):box(v3(24, h - 3.4, 0.5), 0.2, cf(0, h / 2, -d / 2 - 0.1), dim(c, 0.86))
		for _, s in { -1, 1 } do
			p("fine"):box(v3(0.8, h - 1.4, d - 1), 0.1, cf(s * 13.4, h / 2 - 0.3, 0.4), dim(c, 0.8))
			p("brass"):tube(
				curve({
					v3(s * 7 - 1.6, h / 2 + 0.4, -d / 2 - 0.4),
					v3(s * 7 - 1.2, h / 2 - 0.8, -d / 2 - 1.2),
					v3(s * 7 + 1.2, h / 2 - 0.8, -d / 2 - 1.2),
					v3(s * 7 + 1.6, h / 2 + 0.4, -d / 2 - 0.4),
				}, 4),
				0.26,
				7,
				W
			)
			p("brass"):blob(v3(1, 1, 0.6), 1, cf(s * 7 - 1.6, h / 2 + 0.4, -d / 2 - 0.4), W)
			p("brass"):blob(v3(1, 1, 0.6), 1, cf(s * 7 + 1.6, h / 2 + 0.4, -d / 2 - 0.4), W)
		end
		-- folded cloth, flat on top: here you walk
		local cols = { CREAM, rgb(74, 132, 138), GOLD, rgb(206, 110, 90), rgb(120, 92, 140) }
		for i = 0, 4 do
			p("cloth"):box(
				v3(5.2, h - 0.7, d - 1.8),
				0.5,
				cf(-10.7 + i * 5.35, h / 2 - 0.1, 0.4),
				cols[(i + math.round(h)) % 5 + 1]
			)
			p("cloth"):box(
				v3(5.24, 0.1, d - 1.6),
				0.02,
				cf(-10.7 + i * 5.35, h * 0.62, 0.4),
				dim(cols[(i + math.round(h)) % 5 + 1], 0.7)
			)
		end
	end
end
-- wool that hangs over an edge: 8 wide, h high; you climb it on the -z side
function F.wool(h: number): (Pen) -> ()
	return function(p: Pen)
		for i = 0, 8 do
			local x = -3.6 + i * 0.9
			local long = h * (0.94 + (i * 0.37 % 1) * 0.06)
			p("bigknit"):tube(
				curve({
					v3(x, h + 0.1, 0.9),
					v3(x, h + 0.36, -0.1),
					v3(x + sin(i) * 0.3, h * 0.6, -0.3),
					v3(x - sin(i * 2) * 0.3, h - long, -0.2),
				}, 4),
				0.5,
				7,
				rgb(214, 74, 70)
			)
		end
		for i = 1, math.floor(h / 1.6) do
			p("bigknit"):tube(
				curve({ v3(-4, i * 1.6, -0.3), v3(0, i * 1.6 - 0.4, -0.55), v3(4, i * 1.6, -0.3) }, 4),
				0.34,
				6,
				rgb(214, 74, 70)
			)
		end
	end
end

-- the grandfather clock: 16 wide, 12 deep, 70 high
function F.clock(p: Pen)
	local c = rgb(104, 54, 36)
	p("fine"):box(v3(16, 14, 12), 0.6, cf(0, 7, 0), c)
	p("fine"):box(v3(16.8, 1.8, 12.6), 0.5, cf(0, 14.4, 0), dim(c, 1.2))
	for _, s in { -1, 1 } do
		p("fine"):box(v3(2, 30, 10), 0.3, cf(s * 5.8, 30, 0.6), c)
		p("fine#2"):lathe(
			{ v2(0.8, 0), v2(0.9, 1), v2(0.6, 2), v2(0.7, 14), v2(0.6, 26), v2(0.9, 27), v2(0.8, 28) },
			12,
			cf(s * 6.4, 16, -5),
			rgb(160, 96, 56)
		)
	end
	p("fine"):box(v3(11, 30, 1), 0.2, cf(0, 30, 5), dim(c, 0.6))
	p("fine"):box(v3(12, 2, 10), 0.3, cf(0, 45, 0.6), c)
	p("fine"):box(v3(17, 1.8, 12.6), 0.5, cf(0, 46.6, 0), dim(c, 1.2))
	p("fine"):box(v3(16, 18, 11.6), 0.6, cf(0, 56, 0), c)
	p("fine"):box(v3(17.4, 1.6, 12.8), 0.5, cf(0, 65.6, 0), dim(c, 1.2))
	for _, s in { -1, 1 } do
		p("fine"):tube(
			curve({ v3(s * 8, 66, -4.6), v3(s * 6, 70, -4.6), v3(s * 2.4, 68.6, -4.6), v3(s * 1.6, 67, -4.6) }, 6),
			0.9,
			9,
			dim(c, 1.2)
		)
		p("brass"):lathe(
			{ v2(0.9, 66), v2(1.1, 67), v2(0.4, 68), v2(0.9, 68.8), v2(0.0005, 70.4) },
			14,
			cf(s * 7.4, 0, -4.6),
			W
		)
	end
	p("brass"):lathe({ v2(1, 66), v2(1.3, 67.4), v2(0.5, 68.4), v2(1, 69.4), v2(0.0005, 71.6) }, 14, cf(0, 0, -4.6), W)
	p("brass"):lathe({ v2(6.2, 0.9), v2(7, 0.6), v2(7.1, 0), v2(6, 0) }, 36, cf(0, 58, -5.8) * ang(-pi / 2, 0, 0), W)
	Make.card(p("print"), 11, 12.4, 12.4, cf(0, 58, -6.2))
	p("glass"):box(v3(10, 28, 0.3), 0, cf(0, 30, -4.4), rgb(255, 236, 200))
	-- weights on chains
	for i, x in { -2.6, 2.6 } do
		p("brass"):tube({ v3(x, 44, 1), v3(x, 30 - i * 4, 1) }, 0.14, 5, W)
		p("brass"):lathe(
			{ v2(0.9, 0), v2(1.1, 0.4), v2(1.1, 5), v2(0.6, 5.6), v2(0, 5.8) },
			14,
			cf(x, 25 - i * 4, 1),
			W
		)
	end
end

-- sideboard 40 x 14 x 23 with the fish tank on it (to 40)
function F.sideboard(p: Pen)
	local c = rgb(126, 68, 48)
	p("fine"):box(v3(39.6, 18, 13.4), 0.5, cf(0, 12.6, 0), c)
	p("fine"):box(v3(40, 1.6, 14), 0.5, cf(0, 22.2, 0), dim(c, 1.2))
	for _, x in { -18, 18 } do
		for _, z in { -5.4, 5.4 } do
			turned(p, "fine", 1.1, 4.4, cf(x, 0, z), WALNUT)
		end
	end
	for _, s in { -1, 1 } do
		p("fine#2"):box(v3(17.6, 14, 0.8), 0.3, cf(s * 9.6, 12.6, -6.9), dim(c, 1.25))
		p("fine"):box(v3(13.6, 10, 0.6), 0.5, cf(s * 9.6, 12.6, -7.2), c)
		p("brass"):blob(v3(1.2, 1.2, 1.2), 1, cf(s * 1.9, 12.6, -7.8), W)
	end
end
function F.tank(p: Pen) -- 32 x 10 x 17
	p("ink"):box(v3(32.6, 1, 10.6), 0.3, cf(0, 0.5, 0), rgb(40, 34, 40))
	p("ink"):box(v3(32.8, 1.4, 10.8), 0.3, cf(0, 16.6, 0), rgb(40, 34, 40))
	p("glow"):box(v3(28, 0.4, 5), 0.1, cf(0, 15.8, 0), rgb(170, 226, 240))
	p("earth"):sheet(31.4, 9.4, 26, 8, function(x: number, z: number): (number, Color3?)
		return 1.8 + sin(x * 0.4) * 0.5 + math.noise(x * 0.6, z * 0.6) * 0.8, rgb(232, 204, 146)
	end)
	-- weeds
	for i = 0, 15 do
		local x, z = -14 + (i * 0.618 % 1) * 28, 1 + (i * 0.37 % 1) * 3
		local h = 6 + (i * 0.77 % 1) * 6
		local pts = {}
		for k = 0, 6 do
			table.insert(pts, v3(x + sin(k * 1.1 + i) * 0.7, 1.4 + k / 6 * h, z))
		end
		p("leaf"):tube(pts, function(t: number)
			return 0.44 * (1 - t * 0.8)
		end, 5, dim(rgb(60, 160, 90), 0.7 + i % 4 * 0.16))
	end
	-- a small castle
	local st = rgb(206, 150, 130)
	for _, q in { { -6, 6, 1.5 }, { -2.4, 8, 1.3 }, { -4.2, 5, 1.9 } } do
		p("stone"):lathe({
			v2(q[3], 1.4),
			v2(q[3] * 0.92, q[2]),
			v2(q[3] * 1.2, q[2] + 0.2),
			v2(q[3] * 1.2, q[2] + 1),
			v2(0, q[2] + 1),
		}, 12, cf(q[1], 0, -0.6), st)
		p("paint"):lathe({ v2(q[3] * 1.3, q[2] + 1), v2(0.0005, q[2] + 3.6) }, 12, cf(q[1], 0, -0.6), rgb(196, 70, 74))
		p("ink"):box(v3(0.7, 1.1, 0.2), 0.05, cf(q[1], q[2] - 1.4, -0.6 - q[3]), rgb(40, 40, 60))
	end
	p("glass#2"):box(v3(31.6, 15, 9.8), 0.1, cf(0, 8.6, 0), rgb(120, 200, 226))
end

-- a present, w x h x d
function F.present(w: number, h: number, d: number, c: Color3, r: Color3): (Pen) -> ()
	return function(p: Pen)
		p("paint"):box(v3(w, h - 0.4, d), 0.2, cf(0, (h - 0.4) / 2, 0), c)
		p("paint"):box(v3(w + 0.3, h * 0.22, d + 0.3), 0.1, cf(0, h - 0.4 - h * 0.11, 0), dim(c, 1.12))
		p("cloth"):box(v3(w * 0.16, h + 0.02, d + 0.4), 0.05, cf(0, h / 2 - 0.12, 0), r)
		p("cloth"):box(v3(w + 0.4, h + 0.02, d * 0.16), 0.05, cf(0, h / 2 - 0.12, 0), r)
		for i = 0, 4 do
			local a = i / 5 * 2 * pi
			local o = v3(cos(a), 0, sin(a))
			p("cloth"):tube(
				curve({
					v3(0, h - 0.2, 0),
					o * 1.3 + v3(0, h + 1.3, 0),
					o * 2 + v3(0, h + 0.7, 0),
					o * 1.2 + v3(0, h, 0),
					v3(0, h, 0),
				}, 4),
				0.3,
				6,
				r
			)
		end
		-- dots on the paper
		for i = 0, 24 do
			local x, y = (i * 0.618 % 1 - 0.5) * w * 0.9, (0.1 + (i * 0.371 % 1) * 0.6) * h
			p("paint"):blob(v3(0.6, 0.6, 0.1), 0, cf(x, y, -d / 2 - 0.02), CREAM)
			p("paint"):blob(v3(0.1, 0.6, 0.6), 0, cf(w / 2 + 0.02, y, x * d / w), CREAM)
			p("paint"):blob(v3(0.1, 0.6, 0.6), 0, cf(-w / 2 - 0.02, y, x * d / w), CREAM)
			p("paint"):blob(v3(0.6, 0.6, 0.1), 0, cf(x, y, d / 2 + 0.02), CREAM)
		end
	end
end

-- the toy box, 16 x 14 x 11
function F.toybox(p: Pen)
	local c = rgb(56, 104, 148)
	p("fine"):box(v3(15.6, 9.4, 13.6), 0.4, cf(0, 4.9, 0), c)
	p("fine#2"):box(v3(16, 1.4, 14), 0.5, cf(0, 10.3, 0), rgb(196, 62, 52))
	for _, s in { -1, 1 } do
		p("fine#2"):box(v3(1.6, 9.6, 0.5), 0.15, cf(s * 7.2, 4.9, -6.9), rgb(196, 62, 52))
		p("brass"):box(v3(1.4, 2.4, 0.5), 0.2, cf(s * 4, 9, -7.1), W)
	end
	Make.card(p("print"), 3, 6, 6, cf(0, 4.8, -6.86))
	Make.card(p("print"), 1, 6, 6, cf(7.86, 4.8, 0) * ang(0, -pi / 2, 0))
	Make.card(p("print"), 2, 6, 6, cf(-7.86, 4.8, 0) * ang(0, pi / 2, 0))
end

-- the basket of the cat: 22 wide, open to +z; rim 1.9 high
function F.basket(p: Pen)
	local c = rgb(196, 138, 78)
	for row = 0, 3 do
		local y = 0.34 + row * 0.44
		local path = {}
		for i = 0, 60 do
			local t = i / 60
			local x, z
			if t < 0.33 then
				x, z = -10, 11 - t / 0.33 * 19
			elseif t < 0.67 then
				local a = pi - (t - 0.33) / 0.34 * pi
				x, z = cos(a) * 10, -8 - sin(a) * 2.2
			else
				x, z = 10, -8 + (t - 0.67) / 0.33 * 19
			end
			local wave = sin(i * 1.6 + row * pi) * 0.3
			table.insert(
				path,
				v3(x + wave * (if math.abs(x) > 9 then 1 else 0), y, z + wave * (if math.abs(x) <= 9 then 1 else 0))
			)
		end
		p("wood"):tube(path, 0.42, 6, dim(c, 0.82 + row * 0.08))
	end
	cushion(p, "bigknit", 19, 26, 2, cf(0, 0.1, 1) * ang(pi / 2, 0, 0), rgb(96, 132, 160))
	-- its fish on a string, and a ball
	p("cloth"):blob(v3(3.4, 1.2, 1.4), 2, cf(-4, 1.3, 6) * ang(0, 0.5, 0), rgb(236, 130, 100))
	p("cloth"):blob(v3(0.7, 1, 1.6), 1, cf(-2.3, 1.3, 5) * ang(0, 0.5, 0), rgb(236, 130, 100))
end

-- a ball of wool with needles, radius 4
function F.yarn(c: Color3): (Pen) -> ()
	return function(p: Pen)
		p("linen#in"):blob(v3(7.4, 7.2, 7.4), 2, cf(0, 3.6, 0), dim(c, 0.6))
		for i = 0, 13 do
			local ring = {}
			local at = cf(0, 3.65, 0) * ang(i * 0.9, i * 1.7, i * 0.5)
			local off = ((i * 5) % 7 - 3) * 0.5
			local r = math.sqrt(3.9 ^ 2 - off * off)
			for k = 0, 20 do
				local a = k / 20 * 2 * pi
				table.insert(ring, at * v3(cos(a) * r, off, sin(a) * r))
			end
			p(if i % 2 == 0 then "linen" else "linen#b"):tube(ring, 0.36, 5, if i % 2 == 0 then c else dim(c, 0.86))
		end
		for _, s in { -1, 1 } do
			p("fine"):tube({ v3(-s * 3, 0.6, -5), v3(s * 4, 9.4, 4) }, 0.24, 7, PINE)
			p("ink"):blob(v3(0.9, 0.9, 0.9), 1, cf(s * 4, 9.4, 4), RED)
		end
		p("linen"):tube(
			curve({ v3(3, 0.4, -1), v3(7, 0.3, -4), v3(9, 0.3, 1), v3(14, 0.3, 0), v3(17, 0.3, 5) }, 6),
			0.3,
			5,
			c
		)
	end
end
-- a slipper, 9 long, toe to -z
function F.slipper(p: Pen)
	local c = rgb(150, 54, 60)
	p("fur"):blob(v3(4.4, 1.2, 9.6), 2, cf(0, 0.7, 0), rgb(236, 220, 190))
	p("velvet"):blob(v3(4.6, 4, 5.8), 3, cf(0, 1.3, -2.1), c, function(d: Vector3): number
		return if d.Y < -0.2 then 0.8 else 1
	end)
	p("fur"):tube(
		curve({ v3(-2, 1, 0.6), v3(-1.4, 2.6, 0.4), v3(0, 3.2, 0.3), v3(1.4, 2.6, 0.4), v3(2, 1, 0.6) }, 4),
		0.6,
		8,
		rgb(236, 220, 190)
	)
end
-- a floor lamp, 58 high
function F.floorlamp(p: Pen)
	p("brass"):lathe({
		v2(4.4, 0),
		v2(4.5, 0.5),
		v2(3.4, 1.1),
		v2(1, 1.6),
		v2(0.6, 2.6),
		v2(0.6, 20),
		v2(0.9, 20.6),
		v2(0.6, 21.2),
		v2(0.5, 46),
	}, 20, nil, W)
	p("glow"):lathe(
		{ v2(8, 43), v2(7.4, 46), v2(5.2, 53), v2(4, 56) },
		30,
		nil,
		{ rgb(222, 112, 58), rgb(230, 128, 74), rgb(214, 98, 54), rgb(170, 66, 42) }
	)
	for i = 0, 15 do
		local a = i / 16 * 2 * pi
		local d = v3(cos(a), 0, sin(a))
		p("cloth"):tube(
			{ d * 8.1 + v3(0, 43, 0), d * 7.5 + v3(0, 46, 0), d * 5.3 + v3(0, 53, 0), d * 4.1 + v3(0, 56, 0) },
			0.18,
			5,
			rgb(170, 70, 56)
		)
		for k = 0, 2 do
			local b = a + k / 48 * 2 * pi
			p("cloth"):tube(
				{ v3(cos(b) * 8, 43, sin(b) * 8), v3(cos(b) * 8, 41, sin(b) * 8) },
				0.18,
				4,
				rgb(170, 70, 56)
			)
		end
	end
	p("cloth"):lathe({ v2(7.9, 42.7), v2(8.3, 42.8), v2(8.2, 43.6), v2(7.9, 43.6) }, 30, nil, rgb(170, 70, 56))
end

-- ------------------------------------------------------------ the tree
-- one ring of boughs: `n` of them, `r` long. They hang, and curl up at the tip
function F.boughs(r: number, n: number, seed: number): (Pen) -> ()
	return function(p: Pen)
		for i = 0, n - 1 do
			local b = p(if i % 2 == 0 then "leaf" else "leaf#2")
			local a = i / n * 2 * pi + seed
			local d = v3(cos(a), 0, sin(a))
			local s = v3(-sin(a), 0, cos(a))
			local long = r * (0.88 + (i * 0.618 % 1) * 0.18)
			local spine = curve({
				v3(0, 3, 0),
				d * long * 0.4 + v3(0, 1.4, 0),
				d * long * 0.8 + v3(0, -1.9, 0),
				d * long + v3(0, -1.6, 0),
			}, 4)
			p("wood"):tube(spine, function(t: number)
				return 0.5 * (1 - t * 0.8)
			end, 5, rgb(74, 48, 34))
			for k = 2, #spine do
				local t = (k - 1) / (#spine - 1)
				local q = spine[k]
				local wide = (1.25 - t * 0.8) * r * 0.3
				for side = -1, 1, 2 do
					for m = 0, 1 do
						local tip = q
							+ s * side * wide * (1 - m * 0.3)
							+ d * wide * (0.55 + m * 0.4)
							+ v3(0, -0.5 - m * 0.7, 0)
						local c = dim(rgb(38, 98, 62), 0.62 + ((i * 7 + k * 3 + m) % 6) * 0.12 + t * 0.25)
						b:tube({ q + v3(0, 0.2, 0), q:Lerp(tip, 0.55) + v3(0, 0.36, 0), tip }, function(u: number)
							return 0.62 * (1 - u * 0.85)
						end, 5, c)
					end
				end
				b:tube({ q, q + d * r * 0.09 + v3(0, 0.6, 0) }, function(u: number)
					return 0.56 * (1 - u * 0.8)
				end, 5, dim(rgb(56, 124, 76), 1 + (k % 3) * 0.1))
			end
		end
	end
end
-- a glass ball, radius 1.6, its loop at the origin
function F.bauble(c: Color3, kind: number): (Pen) -> ()
	return function(p: Pen)
		if kind == 1 then
			p("brass#b"):blob(v3(3.4, 3.4, 3.4), 3, cf(0, -2.2, 0), c)
			p("china"):lathe({ v2(1.7, -2.5), v2(1.78, -2.2), v2(1.7, -1.9) }, 20, nil, CREAM)
		elseif kind == 2 then
			p("brass#b"):lathe({
				v2(0.0005, -5.6),
				v2(0.5, -4.6),
				v2(1.5, -3.2),
				v2(1.7, -2.4),
				v2(1.3, -1.6),
				v2(0.5, -0.9),
				v2(0.4, -0.4),
			}, 20, nil, c)
		else -- a small bird
			p("china"):blob(v3(1.8, 1.8, 3), 2, cf(0, -1.8, 0), c)
			p("china"):blob(v3(1.4, 1.4, 1.4), 2, cf(0, -1, -1.2), c)
			p("china"):lathe({ v2(0.2, 0), v2(0.0005, 0.7) }, 7, cf(0, -1, -1.8) * ang(-pi / 2, 0, 0), GOLD)
			p("china"):box(v3(1.3, 0.2, 2), 0.08, cf(0, -1.7, 2) * ang(0.4, 0, 0), dim(c, 0.8))
		end
		p("brass"):lathe({ v2(0.36, -0.6), v2(0.42, -0.4), v2(0.36, 0) }, 10, nil, W)
		p("brass"):tube({ v3(0, 0, 0), v3(0, 0.6, 0) }, 0.08, 4, W)
	end
end
function F.star(p: Pen)
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		local long = if i % 2 == 0 then 6 else 3.4
		p("glow"):lathe({ v2(1.3, 0), v2(0.0005, long) }, 4, ang(0, 0, a) * cf(0, 0.4, 0), rgb(236, 140, 66))
	end
	p("glow"):blob(v3(3, 3, 2.4), 1, nil, rgb(240, 160, 90))
end
function F.pot(p: Pen) -- radius 6, 8 high
	p("bigknit"):lathe(
		{ v2(5, 0), v2(5.8, 0.4), v2(6, 6.4), v2(6.3, 7), v2(6.1, 7.9), v2(5.4, 8), v2(5, 7), v2(0, 7) },
		26,
		nil,
		rgb(182, 52, 50)
	)
	p("cloth"):tube(
		(function()
			local ring = {}
			for i = 0, 24 do
				local a = i / 24 * 2 * pi
				table.insert(ring, v3(cos(a) * 6.1, 5.4, sin(a) * 6.1))
			end
			return ring
		end)(),
		0.4,
		6,
		GOLD
	)
	p("wood"):tube({ v3(0, 7, 0), v3(0.4, 30, 0), v3(0, 64, 0) }, function(t: number)
		return 2 - t * 1.5
	end, 10, rgb(82, 52, 36))
end

-- the small station: 22 long (along z), its high edge at -x
function F.station(w: number): (Pen) -> ()
	return function(p: Pen)
		local c = rgb(196, 62, 52)
		p("fine"):box(v3(w, 1.4, 22), 0.2, cf(2.5 - w / 2, 0.7, 0), c)
		p("fine#2"):box(v3(w, 0.3, 22.2), 0.1, cf(2.5 - w / 2, 1.46, 0), PINE)
		p("fine"):box(v3(1.4, 1.1, 22), 0.12, cf(3.2, 0.54, 0), c)
		p("fine"):box(v3(1.4, 0.55, 22), 0.1, cf(4.6, 0.26, 0), c)
		p("paint"):box(v3(0.7, 0.05, 21.6), 0.01, cf(3.1 - w, 1.62, 0), CREAM)
		for _, z in { -9.4, 9.4 } do
			p("fine#3"):tube({ v3(1.4, 1.4, z), v3(1.4, 9, z) }, 0.3, 8, rgb(52, 92, 84))
			p("glow"):blob(v3(1.3, 1.5, 1.3), 2, cf(1.4, 9.7, z), rgb(232, 112, 52))
			p("fine#3"):lathe({ v2(1.2, 10.3), v2(0.0005, 11.4) }, 10, cf(1.4, 0, z), rgb(52, 92, 84))
		end
	end
end

-- little things lost on the floor
function F.pencil(p: Pen) -- 20 long along x
	p("fine"):lathe({ v2(0.62, 0), v2(0.62, 16) }, 6, cf(8, 0.6, 0) * ang(0, 0, pi / 2), GOLD)
	p("fine#2"):lathe({ v2(0.62, 16), v2(0.2, 18) }, 10, cf(8, 0.6, 0) * ang(0, 0, pi / 2), rgb(236, 200, 150))
	p("ink"):lathe({ v2(0.2, 18), v2(0.0005, 18.8) }, 8, cf(8, 0.6, 0) * ang(0, 0, pi / 2), rgb(40, 36, 46))
	p("brass"):lathe({ v2(0.66, -1.4), v2(0.7, -1), v2(0.66, 0) }, 12, cf(8, 0.6, 0) * ang(0, 0, pi / 2), W)
	p("ink"):lathe(
		{ v2(0.0005, -2.6), v2(0.6, -2.4), v2(0.62, -1.4) },
		12,
		cf(8, 0.6, 0) * ang(0, 0, pi / 2),
		rgb(226, 120, 116)
	)
end
function F.crumbs(p: Pen)
	for i = 0, 13 do
		local a, r = i * 2.4, 0.6 + i * 0.32
		local s = 0.35 + (i * 0.618 % 1) * 0.8
		p("earth"):blob(
			v3(s, s * 0.8, s * 1.1),
			1,
			cf(cos(a) * r, s * 0.32, sin(a) * r) * ang(i, i, 0),
			dim(rgb(220, 162, 92), 0.8 + i % 3 * 0.12),
			Make.Mesh.rough(0.2, 3, i)
		)
	end
end

return F
