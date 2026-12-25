--!strict
--!native
--[[ Gates: the two ways out of the workshop. Each pair of doors is one big picture, painted on the planks: left the calm road
over the hills, right the road that pays more, through the crooked side of town. From the wheel you look straight at them.
  Gates.leaf(pay, right) -> MeshPart?    hinge at the origin, foot at y 0, the picture looks along +z
  Gates.hatch() -> MeshPart?             the way in: hangs from its upper edge, the origin is the hinge ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Hall = require(script.Parent.Hall)

local Gates = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, exp = math.pi, math.sin, math.cos, math.exp
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type B = Craft.B

local HALF, HIGH = Hall.GATE_WIDE / 2, Hall.GATE_HIGH - 0.2
local K = Hall.COLOURS
local OUT = Vector3.zAxis

-- a painter for one leaf: everything outside x0 to x1 is cut off, every layer lies a hair in front of the one before
export type Brush = { b: B, x0: number, x1: number, layer: number }
local function deep(q: Brush): number
	q.layer += 1
	return 0.24 + q.layer * 0.005
end

local function field(
	q: Brush,
	x0: number,
	x1: number,
	low: (x: number) -> number,
	high: (x: number) -> number,
	nx: number,
	ny: number,
	col: (x: number, t: number) -> Color3
)
	local a, d = math.max(x0, q.x0), math.min(x1, q.x1)
	if a >= d then
		return
	end
	local z = deep(q)
	local n = math.max(1, math.ceil(nx * (d - a) / (x1 - x0)))
	local ids: { { number } } = {}
	for i = 0, n do
		local x = a + (d - a) * i / n
		local y0, y1 = math.max(low(x), 0), math.min(high(x), HIGH)
		y1 = math.max(y0, y1)
		ids[i] = {}
		for j = 0, ny do
			ids[i][j] = q.b:vert(v3(x, y0 + (y1 - y0) * j / ny, z), col(x, j / ny))
		end
	end
	for i = 0, n - 1 do
		for j = 0, ny - 1 do
			Carve.face(q.b, ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1], OUT)
		end
	end
end

-- a convex shape
local function shape(q: Brush, pts: { Vector2 }, col: Color3, up: Color3?)
	local list: { Vector2 } = pts
	for _, side in { v2(q.x0, 1), v2(q.x1, -1) } :: { Vector2 } do
		local out: { Vector2 } = {}
		local function inside(p: Vector2): number
			return (p.X - side.X) * side.Y
		end
		for i, p in list do
			local n = list[i % #list + 1]
			local d0, d1 = inside(p), inside(n)
			if d0 >= 0 then
				table.insert(out, p)
			end
			if d0 * d1 < 0 then
				table.insert(out, p:Lerp(n, d0 / (d0 - d1)))
			end
		end
		list = out
	end
	if #list < 3 then
		return
	end
	local z = deep(q)
	local mid = Vector2.zero
	local y0, y1 = 1e6, -1e6
	for _, p in list do
		mid += p / #list
		y0 = math.min(y0, p.Y)
		y1 = math.max(y1, p.Y)
	end
	local function tint(p: Vector2): Color3
		return if up then col:Lerp(up, (p.Y - y0) / math.max(y1 - y0, 0.01)) else col
	end
	local m = q.b:vert(v3(mid.X, mid.Y, z), tint(mid))
	local ids = {}
	for i, p in list do
		ids[i] = q.b:vert(v3(p.X, p.Y, z), tint(p))
	end
	for i in ids do
		Carve.tri(q.b, m, ids[i], ids[i % #ids + 1], OUT)
	end
end
local function disc(q: Brush, x: number, y: number, r: number, col: Color3, up: Color3?, flat: number?)
	local pts = {}
	for i = 0, 27 do
		local a = i / 28 * 2 * pi
		pts[i + 1] = v2(x + cos(a) * r, y + sin(a) * r * (flat or 1))
	end
	shape(q, pts, col, up)
end
local function quad(q: Brush, x: number, y: number, w: number, h: number, col: Color3, lean: number?, up: Color3?)
	local l = lean or 0
	shape(q, { v2(x - w / 2, y), v2(x + w / 2, y), v2(x + w / 2 + l, y + h), v2(x - w / 2 + l, y + h) }, col, up)
end

-- the road: broad at your wheels, a thread at the horizon
local function road(q: Brush, line: (t: number) -> number, top: number, wide: number, col: Color3, edge: Color3)
	local n = 26
	-- the edge lies one layer behind the road, and neighbouring pieces of road take turns between two layers: pieces
	-- that overlap at one depth flicker in stripes when you move (the owner's pictures, 24 December)
	local base = q.layer
	for i = 0, n - 1 do
		local t0, t1 = i / n, (i + 1) / n
		local function row(t: number): (number, number, number)
			return line(t), top * (1 - (1 - t) ^ 1.7), wide * (1 - t) ^ 1.5 + 0.12
		end
		local x0, y0, w0 = row(t0)
		local x1, y1, w1 = row(t1)
		for k, more in { 1.16, 1 } do
			local tone = if k == 1 then edge else vary(col, 0.95 + hash(i, 7) * 0.1)
			q.layer = if k == 1 then base else base + 1 + i % 2
			shape(q, {
				v2(x0 - w0 * more, y0),
				v2(x0 + w0 * more, y0),
				v2(x1 + w1 * more, y1 + 0.03),
				v2(x1 - w1 * more, y1 + 0.03),
			}, tone)
		end
	end
	q.layer = base + 3
end

-- our bus, from behind, on its way
local function bus(q: Brush, x: number, y: number, k: number)
	quad(q, x, y - 0.1 * k, 2.5 * k, 0.3 * k, c(70, 50, 60))
	for _, e in { -0.8, 0.8 } do
		disc(q, x + e * k, y + 0.12 * k, 0.32 * k, c(58, 50, 62))
	end
	quad(q, x, y + 0.2 * k, 2.4 * k, 2.3 * k, c(236, 172, 62), 0, c(246, 200, 92))
	quad(q, x, y + 0.2 * k, 2.4 * k, 0.7 * k, K.teal)
	quad(q, x, y + 2.4 * k, 2.1 * k, 0.34 * k, c(240, 226, 196))
	quad(q, x, y + 1.2 * k, 1.5 * k, 0.9 * k, c(255, 226, 150))
	for _, e in { -0.95, 0.95 } do
		disc(q, x + e * k, y + 0.62 * k, 0.17 * k, c(210, 60, 48))
	end
end

local function tree(q: Brush, x: number, y: number, k: number, col: Color3)
	quad(q, x, y, 0.4 * k, 1.6 * k, c(112, 74, 62))
	disc(q, x, y + 2.4 * k, 1.25 * k, vary(col, 0.86), col, 1.15)
	disc(q, x - 0.3 * k, y + 2.8 * k, 0.7 * k, vary(col, 1.1))
end
local function house(q: Brush, x: number, y: number, w: number, h: number, wall: Color3, roof: Color3, lean: number)
	quad(q, x, y, w, h, vary(wall, 0.82), lean, wall)
	shape(q, {
		v2(x + lean - w * 0.66, y + h),
		v2(x + lean + w * 0.66, y + h),
		v2(x + lean * 1.5, y + h + w * 0.95),
	}, roof, vary(roof, 1.16))
end

local function calm(q: Brush)
	-- the sky from honey to rose
	field(
		q,
		-HALF,
		HALF,
		function()
			return 0
		end,
		function()
			return HIGH
		end,
		14,
		12,
		function(x, t)
			local k = t + sin(x * 0.4) * 0.02
			local a, d, e = c(250, 196, 118), c(238, 156, 122), c(150, 122, 160)
			return if k < 0.6 then a:Lerp(d, math.clamp((k - 0.3) / 0.3, 0, 1)) else d:Lerp(e, (k - 0.6) / 0.4)
		end
	)
	-- the sun with rays like on a child's drawing
	local sx, sy = 5.2, 16.4
	for i = 0, 15 do
		local a = i / 16 * 2 * pi + 0.1
		local long = if i % 2 == 0 then 7.4 else 5.9
		local p, d = v2(cos(a), sin(a)), v2(-sin(a), cos(a))
		shape(q, {
			v2(sx, sy) + p * 4.1 - d * 0.5,
			v2(sx, sy) + p * 4.1 + d * 0.5,
			v2(sx, sy) + p * long + d * 0.12,
			v2(sx, sy) + p * long - d * 0.12,
		}, c(252, 214, 130))
		q.layer -= 1
	end
	q.layer += 1
	disc(q, sx, sy, 3.6, c(250, 200, 96), c(255, 232, 160))
	-- clouds
	for _, w in { { -8.6, 20.2, 2.4 }, { -5.9, 20.6, 1.7 }, { -11, 20, 1.6 }, { 11.4, 21.6, 1.9 }, { 9.4, 21.2, 1.3 } } do
		-- every cloud on its own layer: two that overlap at one depth flicker when you move
		disc(q, w[1], w[2], w[3], c(246, 206, 176), c(255, 232, 206), 0.46)
	end
	q.layer += 1
	-- hills, each one stitched to the next
	local function hill(h: number, amp: number, f: number, p: number, low: Color3, up: Color3): (number) -> number
		local top = function(x: number): number
			return h + sin(x * f + p) * amp
		end
		field(
			q,
			-HALF,
			HALF,
			function()
				return 0
			end,
			top,
			28,
			3,
			function(x, t)
				return low:Lerp(up, t ^ 2 + hash(math.floor(x), 2) * 0.06)
			end
		)
		-- seam
		local z = deep(q)
		local x = q.x0 + 0.5
		while x < q.x1 - 0.5 do
			local y = top(x) - 0.42
			q.b:box(
				v3(0.5, 0.11, 0.02),
				0.005,
				cf(x, y, z) * ang(0, 0, math.atan(cos(x * f + p) * amp * f)),
				c(250, 226, 170)
			)
			x += 1
		end
		return top
	end
	hill(12.4, 1.2, 0.26, 2.2, c(150, 112, 130), c(190, 136, 132))
	local far = hill(9.8, 1.3, 0.3, 0.4, c(140, 128, 84), c(196, 156, 92))
	for i, x in { -11.6, -10, 9.2, 11.6 } do
		tree(q, x, far(x) - 0.4, 0.62 + i % 2 * 0.14, if i % 2 == 0 then c(206, 118, 58) else c(120, 134, 72))
	end
	house(q, -8.2, far(-8.2) - 0.3, 2.6, 2, c(244, 224, 186), c(196, 78, 58), 0)
	quad(q, -8.6, far(-8.2) + 0.5, 0.5, 0.7, c(255, 206, 110))
	quad(q, -7.6, far(-8.2) + 0.5, 0.5, 0.7, c(255, 206, 110))
	house(q, 2.2, far(2.2) - 0.3, 1.8, 1.3, c(226, 180, 146), c(120, 96, 118), 0)
	quad(q, 2.2, far(2.2) + 0.2, 0.4, 0.5, c(255, 206, 110))
	hill(6.4, 1, 0.24, 3.4, c(96, 118, 62), c(150, 162, 82))
	road(q, function(t)
		return -3.4 + sin(t * 4.6) * 4.6 * (1 - t * 0.55) + t * 2.2
	end, 9.2, 4.6, c(222, 186, 146), c(168, 122, 98))
	bus(q, -0.4, 3.3, 1.55)
	tree(q, 10, 3, 2, c(196, 104, 52))
	tree(q, -11.8, 2.4, 1.5, c(132, 146, 70))
	-- flowers at the foot
	for i = 0, 23 do
		local x = -13.4 + i * 1.17 + hash(i, 4) * 0.5
		if math.abs(x + 3.2) > 5.4 then
			disc(
				q,
				x,
				0.9 + hash(i, 5) * 1.5,
				0.2 + hash(i, 6) * 0.1,
				if i % 3 == 0 then c(214, 86, 66) else c(250, 230, 180)
			)
			q.layer -= 1
		end
	end
	q.layer += 1
end

local function pays(q: Brush)
	field(
		q,
		-HALF,
		HALF,
		function()
			return 0
		end,
		function()
			return HIGH
		end,
		14,
		12,
		function(x, t)
			local a, d, e = c(122, 134, 156), c(78, 88, 132), c(52, 54, 92)
			local k = t + sin(x * 0.5 + 1) * 0.02
			return if k < 0.5 then a:Lerp(d, math.clamp((k - 0.2) / 0.3, 0, 1)) else d:Lerp(e, (k - 0.5) / 0.5)
		end
	)
	-- a moon, half behind a cloud that curls
	disc(q, -3.6, 20.6, 2.7, c(236, 214, 158), c(250, 238, 200))
	for _, w in
		{
			{ -6.4, 19.4, 2.6 },
			{ -4, 18.9, 2.2 },
			{ -9, 19, 1.9 },
			{ 5.4, 22.4, 2.8 },
			{ 8.4, 22, 2.1 },
			{ 2.9, 22.1, 1.7 },
		}
	do
		-- every cloud on its own layer: two that overlap at one depth flicker when you move
		disc(q, w[1], w[2], w[3], c(92, 100, 140), c(132, 140, 172), 0.48)
	end
	q.layer += 1
	-- far roofs
	for i = 0, 8 do
		local x = -13 + i * 3.2 + hash(i, 1)
		house(
			q,
			x,
			4,
			2.4 + hash(i, 2),
			5.4 + hash(i, 3) * 2.4,
			c(92, 96, 134),
			c(78, 80, 118),
			(hash(i, 4) - 0.5) * 0.6
		)
	end
	-- the tall ones lean over the road and look down
	local WALLS = { c(70, 72, 104), c(84, 70, 100), c(62, 80, 104), c(78, 66, 92) }
	for i, h in
		{ { -11.6, 4.6, 13.4, 1.9 }, { -7.4, 3.2, 10.4, 1.3 }, { 7.6, 3.4, 11.4, -1.5 }, { 11.8, 4.4, 14.4, -2 } }
	do
		house(q, h[1], 1.6, h[2], h[3], WALLS[i], c(52, 48, 76), h[4])
		for j = 0, 3 do
			local t = (j + 0.7) / 4.4
			for _, e in { -0.24, 0.24 } do
				if h[2] < 4 and e < 0 then
					continue
				end
				local lit = hash(i * 3 + j, e * 50) > 0.42
				quad(
					q,
					h[1] + h[4] * t + (if h[2] < 4 then 0 else e * h[2]),
					1.6 + h[3] * t,
					0.8,
					1.3,
					if lit then c(252, 186, 88) else c(46, 46, 72),
					h[4] * 0.05,
					if lit then c(255, 222, 140) else nil
				)
			end
		end
	end
	field(
		q,
		-HALF,
		HALF,
		function()
			return 0
		end,
		function(x)
			return 3 + sin(x * 0.3) * 0.3
		end,
		20,
		2,
		function(_, t)
			return c(60, 60, 88):Lerp(c(92, 92, 124), t)
		end
	)
	road(q, function(t)
		return 2.6 - sin(t * 4.4) * 3.6 * (1 - t * 0.5) - t * 2.4
	end, 7.6, 4.4, c(120, 124, 156), c(72, 72, 104))
	bus(q, 0.3, 2.7, 1.5)
	-- one lamp
	quad(q, 4.9, 1.4, 0.26, 7.6, c(38, 38, 58))
	shape(q, { v2(4.3, 8.6), v2(5.5, 8.6), v2(5.7, 10), v2(4.1, 10) }, c(252, 190, 92), c(255, 226, 150))
	shape(q, { v2(3.9, 10), v2(5.9, 10), v2(4.9, 11) }, c(38, 38, 58))
	-- rain
	for i = 0, 43 do
		local x, y = -14 + hash(i, 11) * 28, 3 + hash(i, 12) * 21
		quad(q, x, y, 0.09, 1.3, c(168, 180, 208), 0.34)
		q.layer -= 1
	end
	q.layer += 1
	-- and the reason to go there anyway
	for i, w in
		{
			{ -11.4, 0.7, 1.35 },
			{ -8.9, 0.6, 1.2 },
			{ -10.2, 2.3, 1.3 },
			{ -12.7, 2.6, 1.1 },
			{ -11.2, 4.1, 1.25 },
			{ 11, 0.8, 1.4 },
			{ 8.7, 0.5, 1.15 },
			{ 12.7, 2.2, 1.1 },
			{ 10, 2.5, 1.2 },
		}
	do
		disc(q, w[1], w[2], w[3], c(150, 92, 48))
		disc(q, w[1] + 0.05, w[2] + 0.07, w[3] * 0.9, c(222, 154, 66), c(252, 212, 120))
		disc(q, w[1] + 0.05, w[2] + 0.07, w[3] * 0.62, c(206, 136, 56), c(236, 180, 88))
		quad(q, w[1] + 0.05, w[2] - w[3] * 0.24, w[3] * 0.62, w[3] * 0.5, c(250, 212, 126))
		if i % 2 == 0 then
			q.layer += 1
		end
	end
end

-- the same brush for whoever paints something flat: Board
Gates.brush = { shape = shape, disc = disc, quad = quad, house = house }

function Gates.leaf(pay: boolean, right: boolean): MeshPart?
	return Craft.piece("Leaf", "wood", function(b)
		local x0, x1 = if right then 0.06 else -HALF + 0.1, if right then HALF - 0.1 else -0.06
		local hinge = if right then HALF - 0.05 else -HALF + 0.05
		local wood = if pay then c(74, 84, 112) else c(150, 112, 84)
		local n = 9
		for i = 0, n - 1 do
			local w = (x1 - x0) / n
			b:box(
				v3(w - 0.05, HIGH, 0.44),
				0.05,
				cf(x0 + (i + 0.5) * w, HIGH / 2, 0),
				vary(wood, 0.88 + hash(i, 1) * 0.2)
			)
		end
		-- outside: beams across and one on the slant
		for _, y in { 1, 12.6, HIGH - 1 } do
			b:box(v3(x1 - x0 - 0.2, 1.2, 0.36), 0.1, cf((x0 + x1) / 2, y, -0.4), K.cream)
		end
		local a = v3(if right then x1 - 1 else x0 + 1, 1.8, -0.4)
		local d = v3(if right then x0 + 1 else x1 - 1, 12, -0.4)
		b:box(v3(0.34, 1, (a - d).Magnitude), 0.08, CFrame.lookAt((a + d) / 2, d), K.cream)
		-- inside: the picture
		local q: Brush = { b = b, x0 = x0 + 0.08, x1 = x1 - 0.08, layer = 0 }
		if pay then
			pays(q)
		else
			calm(q)
		end
		Craft.rest()
		-- it is painted on planks: the gaps go through everything, and here and there the paint is gone
		local z = deep(q)
		for i = 1, n - 1 do
			local x = x0 + i * (x1 - x0) / n
			b:box(v3(0.07, HIGH - 0.3, 0.02), 0.005, cf(x, HIGH / 2, z), vary(wood, 0.55))
		end
		for i = 0, 15 do
			local x, y =
				x0 + 0.7 + hash(i, 21) * (x1 - x0 - 1.4), if i < 9 then hash(i, 22) * 2.4 else hash(i, 22) * HIGH
			b:box(
				v3(0.1 + hash(i, 23) * 0.16, 0.5 + hash(i, 24) * 1.3, 0.02),
				0.005,
				cf(x, y + 0.5, z),
				vary(wood, 1.1)
			)
		end
		-- a frame, iron straps at the hinges, a ring to pull
		for _, y in { 0.35, HIGH - 0.35 } do
			b:box(v3(x1 - x0, 0.7, 0.5), 0.12, cf((x0 + x1) / 2, y, 0.3), K.rib)
		end
		for _, x in { x0 + 0.3, x1 - 0.3 } do
			b:box(v3(0.6, HIGH, 0.5), 0.12, cf(x, HIGH / 2, 0.3), K.rib)
		end
		local e = if right then -1 else 1
		for _, y in { 3.4, HIGH - 3.4 } do
			b:box(v3(4.2, 0.6, 0.16), 0.05, cf(hinge + e * 2.2, y, 0.62), K.iron)
			b:blob(v3(1, 1, 0.24), 1, cf(hinge + e * 4.3, y, 0.62), K.iron)
			for k = 0, 2 do
				b:blob(v3(0.24, 0.24, 0.2), 1, cf(hinge + e * (0.8 + k * 1.3), y, 0.72), K.brass)
			end
		end
		local ring = {}
		for i = 0, 14 do
			local w = i / 14 * 2 * pi
			ring[i + 1] =
				v3((if right then x0 else x1) + (if right then 1 else -1) * 1.2 + cos(w) * 0.6, 6 + sin(w) * 0.6, 0.72)
		end
		b:tube(ring, 0.12, 6, K.brass)
		-- the lamps over the gate light the picture from above, the corners stay dim
		for i, p in b.p do
			if p.Z > 0.2 then
				local k = 0
				for _, lx in { -7, 7 } do
					local dx, dy = p.X - lx, (HIGH + 1 - p.Y) * 0.6
					k += exp(-(dx * dx + dy * dy) / 90)
				end
				b.c[i] = vary(b.c[i], (if pay then 1.12 else 0.92) + (if pay then 0.62 else 0.4) * math.min(k, 1.15))
			end
			b.p[i] = p - v3(hinge, 0, 0)
		end
	end, { low = 1, high = 1, under = 0.1, grain = 0.03 })
end

function Gates.hatch(): MeshPart?
	return Craft.piece("Hatch", "wood", function(b)
		local W, H = Hall.GATE_WIDE - 0.2, Hall.GATE_HIGH - 0.1
		local n = 15
		-- three round windows; the planks go around them
		local eyes = { { -7.6, -9 }, { 0, -8.2 }, { 7.6, -9 } }
		for i = 0, n - 1 do
			local h = H / n
			local y = -(i + 0.5) * h
			local x = -W / 2
			while x < W / 2 - 0.01 do
				-- the next hole on this plank
				local stop, from = W / 2, W / 2
				for _, e in eyes do
					local dy = math.abs(y - e[2])
					if dy < 2.3 and e[1] + 2.3 > x then
						local r = math.sqrt(2.3 * 2.3 - dy * dy)
						if e[1] - r < stop and e[1] + r > x + 0.01 then
							stop, from = e[1] - r, e[1] + r
						end
					end
				end
				if stop > x then
					b:box(
						v3(stop - x, h + 0.02, 0.5),
						0.05,
						cf((x + stop) / 2, y, 0),
						vary(K.teal, 0.88 + hash(i, math.floor(x)) * 0.2)
					)
				end
				x = from
			end
		end
		for _, e in eyes do
			local ring = {}
			for i = 0, 24 do
				local a = i / 24 * 2 * pi
				ring[i + 1] = v3(e[1] + cos(a) * 2.45, e[2] + sin(a) * 2.45, 0)
			end
			b:tube(ring, 0.42, 8, K.brass)
			-- a flat wooden collar on both sides
			for _, side in { -1, 1 } do
				local rim, lip = {}, {}
				for i = 0, 28 do
					local a = i / 28 * 2 * pi
					local d = v3(cos(a), sin(a), 0)
					local col = vary(K.teal, 1.04 + sin(a) * 0.14)
					rim[i] = b:vert(v3(e[1], e[2], side * 0.34) + d * 3.4, col)
					lip[i] = b:vert(v3(e[1], e[2], side * 0.38) + d * 2.2, vary(col, 0.8))
				end
				for i = 0, 27 do
					Carve.face(b, rim[i], rim[i + 1], lip[i + 1], lip[i], v3(0, 0, side))
				end
			end
			for _, a in { 0, pi / 2 } do
				b:tube(
					{ v3(e[1] + cos(a) * 2.4, e[2] + sin(a) * 2.4, 0), v3(e[1] - cos(a) * 2.4, e[2] - sin(a) * 2.4, 0) },
					0.13,
					5,
					K.cream
				)
			end
		end
		for _, y in { -0.8, -14.4, -H + 0.9 } do
			b:box(v3(W, 1.3, 0.9), 0.14, cf(0, y, 0), K.cream)
		end
		for _, x in { -W / 2 + 0.7, -W / 6, W / 6, W / 2 - 0.7 } do
			b:box(
				v3(1.2, H - (if math.abs(x) > 6 then 0 else 14), 0.9),
				0.14,
				cf(x, if math.abs(x) > 6 then -H / 2 else -H + (H - 14) / 2, 0),
				K.cream
			)
		end
	end)
end

return Gates
