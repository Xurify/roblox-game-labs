--!strict
--!native
--[[ Things: what stands in the street on the wrong side of town. A railway bridge that swallows the bus, the old kiln that bends
over the street and looks at you, lamps that do not agree with each other, washing in the shape of people, a telephone box,
a swing, a coat that is taken for a man, cats behind the bins, and somebody very tall who is very polite. ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local House = require(Kit.House)
local Homes = require(Kit.Homes)
local Tree = require(script.Parent.Parent.Parent.Kit.Tree)

local Things = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)
local tone, card = House.tone, House.card
type B = Carve.Builder
local IRON, STONE, WOOD = c(38, 40, 62), c(150, 148, 178), c(76, 64, 84)

-- where no house stands: a low wall with a railing. 40 long, 20.4 beside the middle of the road
function Things.wall(): B
	local b = Mesh.new()
	local rng = Random.new(6)
	for row = 0, 1 do
		local z = -20
		while z < 19.9 do
			local w = math.min(rng:NextNumber(2.6, 4), 20 - z)
			b:box(
				v3(1.1, 1.1, w - 0.08),
				0.06,
				cf(rng:NextNumber(-0.05, 0.05), -1.2 + row * 1.12, z + w / 2),
				tone(c(112, 104, 134), rng:NextNumber(0.8, 1.1))
			)
			z += w
		end
	end
	b:box(v3(1.5, 0.3, 40), 0.08, cf(0, 0.75, 0), c(150, 144, 172))
	for i = 0, 12 do
		if i ~= 4 and i ~= 9 then
			local z = -18.5 + i * 3.08
			local bent = if i == 5 then 0.3 else rng:NextNumber(-0.04, 0.04)
			b:tube({ v3(0, 0.8, z), v3(bent, 4.4, z + bent * 2) }, 0.11, 5, IRON)
			b:lathe({ v2(0.24, 0), v2(0, 0.7) }, 5, cf(bent, 4.3, z + bent * 2), IRON)
		end
	end
	b:tube({ v3(0, 3.8, -20), v3(0, 3.8, 20) }, 0.09, 5, IRON)
	return b
end

-- a tree that lost its leaves long ago
function Things.tree(): B
	local b = Mesh.new()
	local rng = Random.new(6)
	local bark = c(112, 98, 128)
	local trunk = Mesh.curve({ v3(0, -0.6, 0), v3(-1, 6, 0.6), v3(1.4, 13, -1), v3(-0.6, 20, -2), v3(1, 27, -1) }, 5)
	Tree.trunk(b, trunk, function(t)
		return 1.7 * (1 - t) ^ 0.7 + 0.24
	end, 9, bark, { seed = 6, foot = 1.6 })
	for i = 0, 12 do
		local at = trunk[math.floor(#trunk * (0.42 + i * 0.045))]
		if at then
			local a, long = i * 2.4, rng:NextNumber(6, 11) * (1 - i * 0.03)
			local out = v3(cos(a), 0, sin(a))
			local tip = at + out * long + v3(0, long * 0.45, 0)
			Tree.limb(b, Mesh.curve({ at, at + out * long * 0.5 + v3(0, long * 0.06, 0), tip }, 3), 0.55, 0.1, bark, 5)
			for k = 0, 2 do
				local from = at:Lerp(tip, 0.55 + k * 0.16)
				local e = a + (if k % 2 == 0 then 0.9 else -0.9)
				b:tube({ from, from + v3(cos(e) * 2.6, 1.5 - k * 0.8, sin(e) * 2.6) }, 0.09, 4, bark)
			end
		end
	end
	return b
end

-- ---------------------------------------------------------------- the bridge
Things.ARCH = { half = 13.5, spring = 9, crown = 19.6, long = 23 } -- inside: half its width, its height, half its length
-- The road goes through along z. As wide as the street and not a hand wider.
function Things.arch(): B
	local b = Mesh.new()
	local rng = Random.new(4)
	local A = Things.ARCH
	local rise = A.crown - A.spring
	local brick = c(84, 78, 104)
	local low = -2.4
	local function edge(a: number, more: number): Vector3
		return v3(cos(a) * (A.half + more), A.spring + sin(a) * (rise + more), 0)
	end
	-- inside: almost black, ribs of brick
	local n, m = 16, 10
	for q = 0, m - 1 do
		local z0, z1 = (q / m * 2 - 1) * A.long, ((q + 1) / m * 2 - 1) * A.long
		local dim = 0.1 + 0.34 * math.abs((q + 0.5) / m * 2 - 1) ^ 3
		local ids: { { number } } = {}
		for i = -1, n + 1 do
			local p = if i == -1
				then v3(A.half, low, 0)
				elseif i == n + 1 then v3(-A.half, low, 0)
				else edge(i / n * pi, if q % 2 == 0 then 0 else 0.35)
			local col = tone(brick, dim * (0.85 + (i % 2) * 0.2))
			ids[i] = { b:vert(p + v3(0, 0, z0), col), b:vert(p + v3(0, 0, z1), col) }
		end
		for i = -1, n do
			local a = clamp(i / n, 0, 1) * pi
			Carve.face(b, ids[i][1], ids[i][2], ids[i + 1][2], ids[i + 1][1], v3(-cos(a), -sin(a), 0))
		end
	end
	for _, s in { -1, 1 } do
		-- the face: courses of brick with the opening left out
		local y, row = low, 0
		while y < 33 do
			local h = 1.9
			local mid = y + h / 2
			local x = -70 - (row % 2) * 2
			while x < 70 do
				local w = rng:NextNumber(3.2, 5.6)
				local a, e = x, math.min(x + w, 70)
				local half = 0
				if mid < A.spring then
					half = A.half + 1
				elseif mid < A.crown + 1 then
					half = (A.half + 1) * math.sqrt(math.max(0, 1 - ((mid - A.spring) / (rise + 1)) ^ 2))
				end
				if half > 0 then
					if a > -half and a < half then
						a = half
					end
					if e > -half and e < half and x < -half then
						e = -half
					end
				end
				if e - a > 0.3 and not (a > -half and e < half) then
					b:box(
						v3(e - a - 0.09, h - 0.09, 0.8),
						0.03,
						cf((a + e) / 2, mid, s * (A.long + rng:NextNumber(-0.08, 0.1))),
						tone(brick, rng:NextNumber(0.72, 1.12) * (0.76 + 0.3 * clamp(y / 30, 0, 1)))
					)
				end
				x += w
			end
			y += h
			row += 1
		end
		-- two rings of long bricks round the mouth
		for r = 0, 1 do
			local k = 26
			for i = 0, k - 1 do
				local a = (i + 0.5) / k * pi
				local p = edge(a, 0.9 + r * 1.7)
				b:box(
					v3(2.15, 1.55, 1.7 - r * 0.3),
					0.06,
					cf(p.X, p.Y, s * (A.long + 0.2))
						* ang(0, 0, math.atan2(sin(a) * (A.half + 1), cos(a) * (rise + 1)) - pi / 2),
					tone(c(136, 128, 156), rng:NextNumber(0.8, 1.1))
				)
			end
		end
		for _, x in { -1, 1 } do
			b:box(v3(3.4, 12, 2.4), 0.2, cf(x * (A.half + 2), 3.4, s * (A.long + 0.3)), tone(brick, 1.05))
			b:box(v3(4.2, 1, 3), 0.2, cf(x * (A.half + 2), 9.6, s * (A.long + 0.3)), c(142, 136, 164))
			-- two stone balls to keep carts away from the corner, worn by them
			b:blob(v3(2.2, 2.6, 2.2), 2, cf(x * (A.half - 0.2), -0.8, s * (A.long + 1.8)), c(150, 146, 172))
		end
		b:box(v3(140, 1.4, 2), 0.2, cf(0, 33.4, s * (A.long + 0.3)), c(140, 136, 164))
		b:box(v3(140, 3.4, 0.9), 0.1, cf(0, 35.6, s * (A.long + 0.2)), tone(brick, 1.1))
		b:box(v3(140, 0.7, 1.7), 0.14, cf(0, 37.4, s * (A.long + 0.2)), c(146, 142, 170))
	end
	b:box(v3(140, 1, A.long * 2), 0.1, cf(0, 33.4, 0), tone(brick, 0.7))
	-- moss hangs over the edge, and one drop never stops falling
	for i = 0, 22 do
		local x = -34 + i * 3.1 + rng:NextNumber(-1, 1)
		b:blob(
			v3(rng:NextNumber(1.4, 3), rng:NextNumber(1, 3.4), 1),
			1,
			cf(x, 32 - rng:NextNumber(0, 1.4), (if i % 2 == 0 then 1 else -1) * (A.long + 1)),
			tone(c(76, 98, 104), rng:NextNumber(0.7, 1.1))
		)
	end
	return b
end

-- ---------------------------------------------------------------- the kiln
Things.NECK = v3(24, 38.5, 0) -- where its head hangs, seen from its foot; +X is the street
function Things.kiln(): (B, B, B, B)
	local b, lit = Mesh.new(), Mesh.new()
	local rng = Random.new(12)
	local brick = c(132, 104, 112)
	-- a fat round belly, laid ring by ring, every ring a little crooked
	local prof = {}
	for i = 0, 15 do
		local t = i / 15
		local r = 11.5 * (1 - t) ^ 0.62 * (1 + 0.24 * sin(t * pi * 0.9)) + 3.1
		prof[i + 1] = { r, t * 32 }
	end
	local sides = 20
	local ids: { { number } } = {}
	for i, q in prof do
		ids[i] = {}
		for k = 0, sides - 1 do
			local a = k / sides * pi * 2
			local r = q[1] * (1 + math.noise(k * 0.7, i * 0.6, 3) * 0.06)
			ids[i][k] = b:vert(
				v3(cos(a) * r + (q[2] / 32) ^ 2 * 1.6, q[2] - 2, sin(a) * r),
				tone(brick, 0.56 + 0.5 * i / 16 + ((i + k) % 2) * 0.07)
			)
		end
	end
	for i = 1, #prof - 1 do
		for k = 0, sides - 1 do
			local a = (k + 0.5) / sides * pi * 2
			local j = (k + 1) % sides
			Carve.face(b, ids[i][k], ids[i][j], ids[i + 1][j], ids[i + 1][k], v3(cos(a), 0.2, sin(a)))
		end
	end
	-- iron bands hold it together
	for _, i in { 3, 7, 11 } do
		local r, y = prof[i][1], prof[i][2]
		b:lathe(
			{ v2(r + 0.1, -0.5), v2(r + 0.5, -0.4), v2(r + 0.5, 0.4), v2(r + 0.1, 0.5) },
			20,
			cf((y / 32) ^ 2 * 1.6, y - 2, 0),
			IRON
		)
	end
	-- the neck: far too long, and it bends over the street to have a look
	local path = Mesh.curve(
		{ v3(1.6, 29, 0), v3(3, 39, 0.4), v3(9, 47.6, 0.4), v3(18, 48.6, 0), v3(23.4, 44, 0), v3(24, 40, 0) },
		5
	)
	b:tube(path, function(t)
		return 3.2 - t * 1.5
	end, 12, tone(brick, 1.04))
	for i = 2, #path - 1, 3 do
		local d = (path[i + 1] - path[i - 1]).Unit
		b:lathe(
			{ v2(3.5 - i / #path * 1.5, -0.24), v2(3.5 - i / #path * 1.5, 0.24) },
			12,
			CFrame.lookAt(path[i], path[i] + d) * ang(-pi / 2, 0, 0),
			IRON
		)
	end
	-- the mouth of the oven, shut, glowing a little round its edge
	local mouth = cf(12.9, 1.4, 0) * ang(0, pi / 2, 0)
	b:box(v3(7, 8, 1.6), 0.3, mouth * cf(0, 1, -0.6), c(96, 84, 104))
	b:box(v3(4.6, 5.6, 0.5), 0.3, mouth * cf(0, 0.8, 0.5), IRON)
	for i = 0, 2 do
		card(lit, mouth * cf(0, -0.6 + i * 1.5, 0.78), 3.4, 0.28, tone(WHITE, 0.7), tone(WHITE, 0.7))
	end
	-- wood stacked neatly, a broom, a stool: somebody works here
	for i = 0, 17 do
		b:lathe(
			{ v2(0.55, 0), v2(0.55, 4), v2(0, 4) },
			7,
			cf(13.4, -1.4 + (i // 6) * 1.05, -9 + (i % 6) * 1.12 + (i // 6 % 2) * 0.5) * ang(0, 0, -pi / 2),
			tone(c(128, 98, 88), rng:NextNumber(0.7, 1.15))
		)
	end
	-- the head: a round window in a hood, with an eyelid of iron
	local head, eye = Mesh.new(), Mesh.new()
	head:lathe(
		{ v2(1.5, 1.6), v2(2.6, 0.4), v2(3.5, -1.6), v2(3.4, -4.4), v2(2.4, -6), v2(0, -6.4) },
		16,
		nil,
		tone(brick, 1.05)
	)
	local face = cf(0, -2.8, 2.9)
	head:lathe(
		{ v2(3.1, -0.6), v2(3.1, 0.5), v2(2.5, 0.8), v2(2.45, 0) },
		22,
		face * ang(pi / 2, 0, 0),
		c(112, 98, 116)
	)
	eye:lathe({ v2(2.5, 0.2), v2(2.5, 0.34), v2(0, 0.42) }, 22, face * ang(pi / 2, 0, 0), WHITE)
	for i = 0, 1 do
		head:box(v3(5, 0.24, 0.24), 0.04, face * cf(0, 0, 0.62) * ang(0, 0, i * pi / 2), IRON)
	end
	-- the lid
	for i = 0, 7 do
		local a = 0.32 + i / 7 * (pi - 0.64)
		head:box(v3(1.5, 0.5, 1.5), 0.1, face * cf(cos(a) * 3, sin(a) * 3, 0.6) * ang(0, 0, a - pi / 2), c(74, 70, 98))
	end
	b:shade({ low = 0.7, high = 1.1, under = 0.3, grain = 0.05, tint = c(60, 60, 110) })
	head:shade({ low = 0.8, high = 1.1, tint = c(60, 60, 110) })
	return b, lit, head, eye
end

-- ---------------------------------------------------------------- the small things
-- a lamp that bends its neck. Its light is at LAMP
Things.LAMP = v3(4.3, 11.1, 0)
function Things.lamp(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	b:lathe({ v2(0.9, 0), v2(0.8, 0.7), v2(0.44, 1), v2(0.4, 2.4), v2(0.56, 2.6), v2(0.24, 3) }, 8, nil, IRON)
	b:tube(
		Mesh.curve(
			{ v3(0, 2.6, 0), v3(-0.3, 8, 0.1), v3(0, 13, 0), v3(1.8, 15, 0), v3(3.8, 14.4, 0), v3(4.3, 13, 0) },
			5
		),
		function(t)
			return 0.26 - t * 0.12
		end,
		6,
		IRON
	)
	local at = cf(4.3, 9.9, 0)
	b:lathe({ v2(1.2, 2), v2(0.6, 2.5), v2(0.2, 2.8), v2(0, 3.2) }, 6, at, IRON)
	b:lathe({ v2(0, -0.1), v2(0.5, 0.1), v2(0.6, 0.36) }, 6, at, IRON)
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		b:tube({ at * v3(cos(a) * 0.58, 0.3, sin(a) * 0.58), at * v3(cos(a) * 1.14, 2, sin(a) * 1.14) }, 0.06, 4, IRON)
	end
	g:lathe({ v2(0.5, 0.36), v2(1, 1.94), v2(0, 2) }, 6, at, WHITE)
	return b, g
end

-- Somebody made of washing: a shirt with its arms out, trousers, socks. Hangs from y = 0
local PALE = { c(214, 208, 226), c(176, 188, 220), c(226, 208, 200), c(190, 176, 214), c(204, 214, 220) }
local DEEP = { c(74, 78, 118), c(96, 78, 110), c(86, 96, 124), c(110, 90, 104), c(66, 74, 104) }
function Things.person(b: B, at: CFrame, i: number)
	local shirt, legs = PALE[i % 5 + 1], DEEP[(i * 3) % 5 + 1]
	local k = ({ 1, 0.82, 1.1, 0.7, 0.95 })[i % 5 + 1]
	local p = at * cf(0, -0.3, 0)
	local function piece(outline: { Vector2 }, z: number, col: Color3)
		for q, o in outline do
			outline[q] = o * k
		end
		b:extrude(outline, 0.2, 0.04, p * cf(0, 0, z), col)
	end
	piece({ v2(-1.25, -3.9), v2(1.25, -3.9), v2(1.35, -0.7), v2(0.7, 0), v2(-0.7, 0), v2(-1.35, -0.7) }, 0, shirt)
	for _, s in { -1, 1 } do
		-- sleeves pegged to the line, hands of air
		b:extrude(
			{ v2(0, -0.5), v2(2.7 * k, -0.2), v2(2.7 * k, 0.5), v2(0, 0.6) },
			0.18,
			0.04,
			p * cf(s * 1.1 * k, -0.7 * k, 0.02) * ang(0, if s < 0 then pi else 0, 0) * ang(0, 0, 0.16),
			tone(shirt, 0.93)
		)
		b:box(v3(0.14, 0.6, 0.3), 0.03, p * cf(s * 3.6 * k, -0.02, 0), c(196, 158, 116))
		piece(
			{ v2(s * 0.66 - 0.56, -8.2), v2(s * 0.66 + 0.56, -8.2), v2(s * 0.62 + 0.6, -3.8), v2(s * 0.62 - 0.6, -3.8) },
			0.04 * s,
			legs
		)
		b:extrude(
			{ v2(-0.3, -1.5), v2(0.6, -1.5), v2(0.6, -1), v2(0.3, -0.9), v2(0.3, 0), v2(-0.3, 0) },
			0.2,
			0.04,
			p * cf(s * 0.7 * k, -8.2 * k, 0) * ang(0, if s < 0 then pi else 0, 0),
			PALE[(i + 2) % 5 + 1]
		)
	end
	-- buttons and a collar
	for q = 1, 3 do
		b:blob(Vector3.one * 0.2, 1, p * cf(0, -q * k, 0.13), DEEP[i % 5 + 1])
	end
	b:box(v3(1.3 * k, 0.4, 0.34), 0.06, p * cf(0, -0.1, 0), tone(shirt, 1.08))
end
-- the line across the street, 40 wide, and four of them on it who look along the street the other way
function Things.line(seed: number): B
	local b = Mesh.new()
	local pts = {}
	for i = 0, 12 do
		local x = -20 + i / 12 * 40
		pts[i + 1] = v3(x, -3 * (1 - (x / 20) ^ 2), 0)
	end
	b:tube(pts, 0.07, 4, c(170, 164, 190))
	for i, x in { -13.5, -5.4, 9.4 } do
		Things.person(b, cf(x, -3 * (1 - (x / 20) ^ 2), 0) * ang(0, 1.05 + i * 0.06, 0), i + seed)
	end
	return b
end
function Things.odd(): B
	local b = Mesh.new()
	Things.person(b, CFrame.identity, 2)
	return b
end

-- A telephone box, tall and thin. handset: hangs beside it on its cord
function Things.phone(): (B, B, B)
	local b, lit, hand = Mesh.new(), Mesh.new(), Mesh.new()
	local col = c(64, 84, 126)
	b:box(v3(4.4, 0.8, 4.4), 0.1, cf(0, 0.4, 0), STONE)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(v3(0.5, 10, 0.5), 0.08, cf(x * 1.8, 5.6, z * 1.8), col)
		end
	end
	for _, r in { 0, pi / 2, -pi / 2 } do
		local side = ang(0, r, 0) * cf(0, 0, 1.8)
		for i = 0, 5 do
			b:box(v3(3.2, 0.16, 0.2), 0.03, side * cf(0, 1.2 + i * 1.6, 0), col)
		end
		b:box(v3(0.14, 9, 0.18), 0.03, side * cf(0, 5.2, 0), col)
	end
	b:box(v3(3.6, 10, 0.3), 0.05, cf(0, 5.6, -1.8), tone(col, 0.8))
	b:box(v3(4.6, 0.9, 4.6), 0.14, cf(0, 10.9, 0), tone(col, 1.1))
	b:lathe(
		{ v2(3, 0), v2(2.4, 0.8), v2(0.6, 1.3), v2(0.3, 1.8), v2(0, 2) },
		4,
		cf(0, 11.3, 0) * ang(0, pi / 4, 0),
		tone(col, 1.1)
	)
	card(lit, cf(0, 5.8, -1.6), 3, 8.4, tone(WHITE, 0.34), tone(WHITE, 0.78))
	lit:box(v3(1.6, 0.3, 1.6), 0.03, cf(0, 10.2, 0), WHITE)
	b:box(v3(1.6, 2.4, 0.8), 0.12, cf(-0.3, 5.4, -1.2), IRON)
	b:lathe({ v2(0.5, 0), v2(0.5, 0.16), v2(0, 0.2) }, 12, cf(-0.3, 5.5, -0.8) * ang(pi / 2, 0, 0), c(204, 190, 160))
	hand:tube({ v3(-0.7, 0.3, 0), v3(-0.4, 0, 0), v3(0.4, 0, 0), v3(0.7, 0.3, 0) }, 0.2, 7, IRON)
	hand:blob(v3(0.6, 0.4, 0.6), 1, cf(-0.72, 0.3, 0), IRON)
	hand:blob(v3(0.6, 0.4, 0.6), 1, cf(0.72, 0.3, 0), IRON)
	return b, lit, hand
end

-- a playground of one swing. The seat hangs from y = 0
function Things.frame(): B
	local b = Mesh.new()
	for _, z in { -3.4, 3.4 } do
		for _, x in { -1, 1 } do
			b:tube({ v3(x * 3, 0, z), v3(0, 12, z) }, 0.3, 6, c(92, 98, 132))
		end
	end
	b:tube({ v3(0, 12, -4.4), v3(0, 12, 4.4) }, 0.34, 7, c(92, 98, 132))
	for i = 0, 6 do
		b:box(v3(0.4, 4.6, 1), 0.06, cf(5.4, 2, -9 + i * 3), tone(WOOD, 1.3 + (i % 2) * 0.2))
		b:box(v3(0.3, 0.5, 3.1), 0.05, cf(5.4, 3.2, -9 + i * 3), tone(WOOD, 1.1))
	end
	b:lathe({ v2(3.4, 0), v2(2, 0.12), v2(0, 0.14) }, 12, cf(0, 0, 0), c(96, 90, 116))
	return b
end
function Things.seat(): B
	local b = Mesh.new()
	for _, z in { -1, 1 } do
		b:tube({ v3(0, 0, z), v3(0, -9, z) }, 0.08, 4, c(150, 150, 178))
	end
	b:box(v3(1.1, 0.24, 2.5), 0.06, cf(0, -9, 0), c(178, 128, 96))
	return b
end

-- A tall man under a lamp. Look twice: it is a coat on a post, with a hat on it
function Things.coat(): B
	local b = Mesh.new()
	local cloth = c(58, 54, 84)
	b:tube({ v3(0, 0, 0), v3(0, 9.4, 0) }, 0.24, 6, WOOD)
	b:box(v3(3.6, 0.3, 0.3), 0.05, cf(0, 8, 0), WOOD)
	local rings = {}
	for i, q in { { 0.9, 8.6, 0.8 }, { 3.5, 7.9, 1.4 }, { 3, 6, 1.5 }, { 3.2, 4, 1.8 }, { 3.9, 1.6, 2.4 } } do
		rings[i] = Mesh.ring(cf(0, q[2], 0) * ang(-pi / 2, 0, 0), q[1], q[3], 14, 2.6)
	end
	b:loft(rings, cloth)
	for _, s in { -1, 1 } do
		b:tube({ v3(s * 1.6, 7.7, 0), v3(s * 2.1, 6, 0.2), v3(s * 2, 3.8, 0.5) }, function(t)
			return 0.62 - t * 0.1
		end, 8, tone(cloth, 0.9))
	end
	b:box(v3(0.2, 5.8, 0.1), 0.02, cf(0, 4.6, 1), tone(cloth, 0.6))
	for i = 0, 3 do
		b:blob(Vector3.one * 0.34, 1, cf(0.5, 6.8 - i * 1.4, 0.92 + i * 0.05), c(196, 168, 120))
	end
	-- a scarf, and no face
	b:lathe({ v2(0.9, 0), v2(1.05, 0.4), v2(0.8, 0.9), v2(0.4, 0.9) }, 12, cf(0, 8.3, 0), c(142, 104, 124))
	b:lathe(
		{ v2(1.7, 0), v2(1.75, 0.16), v2(0.95, 0.24), v2(1.05, 1.9), v2(0, 2) },
		16,
		cf(0, 9.4, 0) * ang(0.1, 0, 0.1),
		c(44, 42, 68)
	)
	return b
end

-- Three bins with their lids on, in a neat row, and the family that looks out from behind them. One wears a paper crown
function Things.bins(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	for i = -1, 1 do
		local at = cf(i * 2.7, 0, 0)
		local rows: { Vector2 }, cols: { Color3 } = {}, {}
		for k, q in { { 1, 0 }, { 1.12, 0.2 }, { 1.2, 2.8 }, { 1.3, 2.9 } } do
			rows[k], cols[k] = v2(q[1], q[2]), tone(c(116, 122, 150), 0.8 + k * 0.06)
		end
		b:lathe(rows, 14, at, cols)
		b:lathe(
			{ v2(1.4, 0), v2(1.36, 0.2), v2(0.5, 0.6), v2(0, 0.64) },
			14,
			at * cf(0, 2.9, 0) * ang(0.05 * i, 0, 0.06),
			c(138, 144, 172)
		)
		b:tube({ at * v3(-0.3, 3.5, 0), at * v3(0, 3.9, 0), at * v3(0.3, 3.5, 0) }, 0.08, 4, IRON)
	end
	for i, q in
		{
			{ -4.2, 0.1, 0.4, 1, 0.8 },
			{ -1.3, 2.4, -1.3, 2, 0.66 },
			{ 1.4, 2.6, -1.2, 3, 0.8 },
			{ 4.1, 0, 0.6, 1, 0.55 },
		}
	do
		local k, e = Homes.cat(q[4])
		local at = cf(q[1], q[2], q[3]) * ang(0, pi + (i - 2.5) * 0.14, 0)
		for _, o in { k, e } do
			for p = 1, #o.p do
				o.p[p] *= q[5]
			end
		end
		b:add(k, at)
		g:add(e, at)
		if i == 3 then
			for s = 0, 6 do
				local a = s / 7 * pi * 2
				b:extrude(
					{ v2(-0.2, 0), v2(0.2, 0), v2(0, 0.62) },
					0.05,
					0.01,
					at * cf(0, 2.21, -0.1) * ang(0, a, 0) * cf(0, 0, 0.32),
					c(250, 206, 104)
				)
			end
		end
	end
	return b, g
end

-- puddles beside the kerb: the only bright thing in the road
function Things.puddle(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for q = 1, 3 do
		local x, z = -rng:NextNumber(1.5, 9), rng:NextNumber(-9, 9)
		local rx, rz = rng:NextNumber(1, 2.6), rng:NextNumber(2, 5.4)
		local y = 0.02 + math.min(-x, 10) * 0.018
		local mid = b:vert(v3(x, y, z), WHITE)
		local first, last
		for i = 0, 17 do
			local a = i / 18 * pi * 2
			local k = 1 + 0.2 * sin(a * 3 + q) + 0.12 * sin(a * 5 + seed)
			local id = b:vert(v3(x + cos(a) * rx * k, y, z + sin(a) * rz * k), WHITE)
			if last then
				Carve.tri(b, mid, last, id, Vector3.yAxis)
			else
				first = id
			end
			last = id
		end
		Carve.tri(b, mid, last :: number, first :: number, Vector3.yAxis)
	end
	return b
end

-- ---------------------------------------------------------------- somebody tall
-- He walks behind the roofs; of him you know the hat. At the crossing you see that he is as long as a house, and has manners.
function Things.stranger(): { [string]: B }
	local cloth = c(66, 62, 98)
	local body = Mesh.new()
	local rings = {}
	for i, q in
		{
			{ 2.4, 50, 2.2, 0 },
			{ 9.4, 47.6, 4.4, 0 },
			{ 9, 40, 5, 0.3 },
			{ 8.4, 30, 5, 0.2 },
			{ 10, 18, 6.6, 0 },
			{ 13.5, 7, 9, -0.4 },
		}
	do
		rings[i] = Mesh.ring(cf(0, q[2], q[4]) * ang(-pi / 2, 0, 0), q[1], q[3], 18, 2.5)
	end
	body:loft(rings, cloth)
	body:box(v3(0.4, 40, 0.3), 0.05, cf(0.4, 27, 2.9), tone(cloth, 0.6))
	for i = 0, 5 do
		body:blob(Vector3.one * 1.1, 1, cf(1.5, 44 - i * 6, 2.7 + i * 0.24), c(196, 168, 120))
	end
	body:lathe({ v2(2.2, 0), v2(2.7, 1), v2(2.1, 2.4), v2(1.2, 2.6) }, 14, cf(0, 49, 0), c(150, 108, 130))
	-- the head stays in the dark; only a long nose and two small friendly lights
	body:blob(v3(4, 5.4, 4), 2, cf(0, 54, 0), c(48, 46, 74))
	body:tube({ v3(0, 53.8, 1.6), v3(0, 53, 3.4) }, 0.4, 6, c(60, 56, 88))
	for _, s in { -1, 1 } do
		body:lathe({ v2(1.1, -1.2), v2(1, 9) }, 8, cf(s * 2.6, 0, 0), IRON)
		body:blob(v3(2.6, 1.8, 6), 2, cf(s * 2.6, -0.6, 1.4), c(40, 38, 62))
	end
	local eyes = Mesh.new()
	for _, s in { -1, 1 } do
		eyes:blob(v3(0.55, 0.7, 0.3), 1, cf(s * 0.9, 54.6, 1.9), WHITE)
	end
	local hat = Mesh.new()
	hat:lathe({ v2(5.2, 0), v2(5.3, 0.5), v2(2.7, 0.8), v2(2.5, 4), v2(3, 8.4), v2(0, 8.7) }, 20, nil, c(52, 48, 78))
	hat:lathe({ v2(2.76, 0.8), v2(2.7, 2.4), v2(2.6, 2.4) }, 20, nil, c(150, 108, 130))
	-- an arm, its shoulder at 0
	local arm = Mesh.new()
	arm:tube(Mesh.curve({ v3(0, 0, 0), v3(1, -8, 0.4), v3(0.4, -16, 1.4) }, 4), function(t)
		return 1.5 - t * 0.3
	end, 9, tone(cloth, 0.94))
	arm:lathe({ v2(1.3, 0), v2(1.4, 0.9), v2(0, 1) }, 10, cf(0.4, -17, 1.5), c(204, 198, 218))
	arm:blob(v3(2, 2.6, 1.6), 2, cf(0.4, -18.4, 1.6), c(216, 210, 226))
	for i = -1, 1 do
		arm:tube({ v3(0.4 + i * 0.55, -19, 1.7), v3(0.4 + i * 0.7, -21.4, 1.9) }, 0.32, 6, c(216, 210, 226))
	end
	for _, b in { body, hat, arm } do
		b:shade({ low = 0.8, high = 1.12, tint = c(60, 60, 110) })
	end
	return { body = body, eyes = eyes, hat = hat, arm = arm }
end

-- a curtain in the wide window, x = its middle, hanging from y = 0, 7.8 long. peek: pulled aside, with the fingers that hold it
function Things.curtain(): (B, B)
	local whole, peek = Mesh.new(), Mesh.new()
	local col = c(196, 170, 178)
	local function folds(b: B, x0: number, x1: number, pinch: number)
		local n, rows = 22, 7
		local ids: { { number } } = {}
		for i = 0, n do
			ids[i] = {}
			for k = 0, rows do
				local t = k / rows
				local x = x0 + (x1 - x0) * i / n
				if pinch > 0 then
					x += (x0 - x) * pinch * math.exp(-((t - 0.56) * 3.4) ^ 2)
				end
				local wave = sin(i / n * pi * 9)
				ids[i][k] = b:vert(v3(x, -t * 7.8, 0.12 + wave * 0.16), tone(col, 0.72 + wave * 0.2 + t * 0.06))
			end
		end
		for i = 0, n - 1 do
			for k = 0, rows - 1 do
				Carve.face(b, ids[i][k], ids[i + 1][k], ids[i + 1][k + 1], ids[i][k + 1], v3(0, 0, 1))
			end
		end
	end
	folds(whole, -2.75, 2.75, 0)
	folds(peek, -2.75, -0.2, 0.42)
	folds(peek, 2.75, 1.5, 0.2)
	-- four fingers at its edge
	for i = 0, 3 do
		peek:tube(
			{ v3(-1.9, -3.9 - i * 0.3, 0.05), v3(-1.5, -3.8 - i * 0.3, 0.3), v3(-1.86, -3.86 - i * 0.3, 0.5) },
			0.13,
			6,
			c(108, 96, 128)
		)
	end
	-- and somebody's shape in the light behind it: a nose and a nightcap
	local shape = c(120, 84, 78)
	peek:blob(v3(1.4, 1.9, 0.05), 2, cf(-0.4, -4.4, -0.02), shape)
	peek:blob(v3(0.9, 0.34, 0.05), 1, cf(0.3, -4.5, -0.02), shape)
	peek:tube({ v3(-0.9, -3.7, -0.02), v3(-0.2, -2.6, -0.02), v3(0.7, -2.9, -0.02) }, 0.24, 5, shape)
	peek:blob(v3(2.4, 2.6, 0.05), 2, cf(-0.6, -6.7, -0.02), shape)
	return whole, peek
end

return Things
