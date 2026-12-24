--!strict
--!native
--[[ Scenes: the big things along the road that come one after the other: a viaduct with the train on it, a mill, an old oak on
a square, a pond, trees that close over the road. And the small ones: a scooter thrown down, chalk on the pavement, crates of
apples, somebody small on a ladder who lights the lamps. ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local House = require(Kit.House)

local Green = require(script.Parent.Green)

local Scenes = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin = math.pi, math.cos, math.sin
local WHITE = Color3.new(1, 1, 1)
local tone, CREAM, WOOD, IRON, STONE = House.tone, House.CREAM, House.WOOD, House.IRON, House.STONE
type B = Carve.Builder

Scenes.DECK = 40
-- Where the railway goes into the hill: two walls, a lintel, and the dark. The hill lies toward +x
function Scenes.portal(): B
	local b = Mesh.new()
	local col = c(206, 154, 128)
	for _, s in { -1, 1 } do
		for i = 0, 5 do
			b:box(
				v3(20, 5.6, 5.4 - i % 2 * 0.5),
				0.3,
				cf(2, Scenes.DECK - 5 + i * 5.7, s * 9.6),
				tone(col, 0.86 + (i % 3) * 0.09)
			)
		end
	end
	for i = -2, 2 do
		b:box(
			v3(20.6, if i == 0 then 7.4 else 6.2, 5),
			0.3,
			cf(2, Scenes.DECK + 28.6 - math.abs(i) * 0.8, i * 5.1) * ang(i * 0.09, 0, 0),
			tone(col, 0.9 + (i % 2) * 0.12)
		)
	end
	b:box(v3(1, 30, 16), 0.02, cf(4, Scenes.DECK + 12, 0), c(24, 18, 30))
	b:shade({ low = 0.8, high = 1.05, grain = 0.05 })
	return b
end

-- One arch of the viaduct, `wide` from the middle of one pier to the next, the foot at y = low. The road goes along z.
function Scenes.arch(wide: number, r: number, spring: number, low: number, seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local col, deep = c(222, 168, 138), 7
	local top = Scenes.DECK - 2
	local function hole(x: number, y: number): boolean
		return math.abs(x) < r and (y < spring or (x * x + (y - spring) ^ 2) < r * r)
	end
	-- stones on both faces, only where there is no hole
	local row = 0
	local y = low
	while y < top do
		local h = math.min(2.6 + (row % 3) * 0.3, top - y)
		local x = -wide / 2 - (row % 2) * 2
		while x < wide / 2 do
			local w = rng:NextNumber(3.4, 5.4)
			local a, e = math.max(x, -wide / 2), math.min(x + w, wide / 2)
			if e - a > 0.4 and not (hole(a + 0.5, y + h * 0.5) and hole(e - 0.5, y + h * 0.5)) then
				-- cut at the edge of the opening
				local mid = y + h / 2
				local half = if mid < spring
					then r
					elseif mid - spring < r then math.sqrt(r * r - (mid - spring) ^ 2)
					else 0
				if a < -half and e > -half and half > 0 then
					e = -half + 0.4
				elseif a < half and e > half and half > 0 then
					a = half - 0.4
				end
				if e - a > 0.3 then
					for _, s in { -1, 1 } do
						b:box(
							v3(e - a - 0.1, h - 0.1, 0.8),
							0.04,
							cf((a + e) / 2, mid, s * (deep + rng:NextNumber(-0.12, 0.12))),
							tone(col, rng:NextNumber(0.8, 1.08))
						)
					end
				end
			end
			x += w
		end
		y += h
		row += 1
	end
	-- the ring of long stones, and the inside of the arch
	local n = 18
	for i = 0, n - 1 do
		local a0, a1 = i / n * pi, (i + 1) / n * pi
		local a = (a0 + a1) / 2
		for _, s in { -1, 1 } do
			b:box(
				v3(r * pi / n - 0.12, 2.6, 1.3),
				0.1,
				cf(cos(a) * (r + 1), spring + sin(a) * (r + 1), s * deep) * ang(0, 0, a - pi / 2),
				tone(c(246, 212, 176), 0.86 + (i % 2) * 0.12)
			)
		end
		local p, q = v3(cos(a0) * r, spring + sin(a0) * r, 0), v3(cos(a1) * r, spring + sin(a1) * r, 0)
		local dark = tone(col, 0.62 + (i % 2) * 0.05)
		Carve.face(
			b,
			b:vert(p - v3(0, 0, deep), dark),
			b:vert(q - v3(0, 0, deep), dark),
			b:vert(q + v3(0, 0, deep), dark),
			b:vert(p + v3(0, 0, deep), dark),
			v3(-cos(a), -sin(a), 0)
		)
	end
	for _, s in { -1, 1 } do
		local dark = tone(col, 0.7)
		Carve.face(
			b,
			b:vert(v3(s * r, low, -deep), dark),
			b:vert(v3(s * r, spring, -deep), dark),
			b:vert(v3(s * r, spring, deep), dark),
			b:vert(v3(s * r, low, deep), dark),
			v3(-s, 0, 0)
		)
		b:box(
			v3((wide / 2 - r) * 2 + 1.6, 1.4, deep * 2 + 2.2),
			0.2,
			cf(s * wide / 2, spring - 0.6, 0),
			c(246, 212, 176)
		)
	end
	-- deck and parapet
	b:box(v3(wide, 2.4, deep * 2 + 3), 0.3, cf(0, Scenes.DECK - 1.2, 0), c(240, 204, 168))
	for _, s in { -1, 1 } do
		b:box(v3(wide, 2.6, 1), 0.2, cf(0, Scenes.DECK + 1.2, s * (deep + 0.8)), tone(col, 1.04))
		b:box(v3(wide, 0.6, 1.6), 0.15, cf(0, Scenes.DECK + 2.7, s * (deep + 0.8)), c(246, 212, 176))
	end
	b:shade({ low = 0.62, high = 1.05, grain = 0.05, tint = c(120, 70, 110) })
	return b
end

-- a mill that stands right beside the road. The sails are extra
function Scenes.mill(): (B, B)
	local h = House.new(7, 16)
	local b = h.b
	local wall = c(252, 236, 206)
	b:lathe(
		{ v2(9.4, -3), v2(8.6, 2), v2(7.6, 12), v2(6.6, 24), v2(6.2, 30), v2(7, 30.6), v2(7, 31.6) },
		20,
		nil,
		{ STONE, STONE, wall, wall, wall, c(196, 88, 66), c(196, 88, 66) }
	)
	b:lathe({ v2(7.2, 31.6), v2(6.6, 35), v2(4, 38.6), v2(0, 40.4) }, 20, nil, c(196, 88, 66))
	-- a gallery all round
	b:lathe({ v2(7, 12), v2(11.4, 12), v2(11.4, 12.6), v2(7, 12.6) }, 20, nil, WOOD)
	for i = 0, 19 do
		local a = i / 20 * pi * 2
		b:tube({ v3(cos(a) * 11, 12.4, sin(a) * 11), v3(cos(a) * 11, 15.4, sin(a) * 11) }, 0.16, 4, WOOD)
		if i % 2 == 0 then
			b:tube({ v3(cos(a) * 8, 7, sin(a) * 8), v3(cos(a) * 11, 12, sin(a) * 11) }, 0.26, 4, WOOD)
		end
	end
	local rail = {}
	for i = 0, 20 do
		rail[i + 1] = v3(cos(i / 10 * pi) * 11, 15.4, sin(i / 10 * pi) * 11)
	end
	b:tube(rail, 0.2, 5, WOOD)
	House.door(h, cf(0, 0, 8.9), 4, 7, c(74, 124, 120), { arch = true, steps = 2 })
	House.window(h, cf(0, 18.4, 7.2), 2.6, 3.4, { glow = "on", arch = true })
	House.window(h, cf(0, 26, 6.7), 2.2, 2.6, { glow = "on", arch = true })
	House.window(h, ang(0, 1.1, 0) * cf(0, 8, 8.1), 2.4, 3, { glow = "on", arch = true })
	for i = 0, 2 do
		b:blob(v3(2.6, 3.4, 2), 1, cf(5.6 + i * 2, 1.4, 8.6 - i * 0.8) * ang(0, 0, i * 0.2), c(236, 216, 180))
	end
	h.lit:add(h.dusk)
	b:shade({ low = 0.72, high = 1.06, grain = 0.03, tint = c(120, 70, 110) })
	return b, h.lit
end
function Scenes.sails(): B
	local b = Mesh.new()
	b:lathe({ v2(1.4, 0), v2(1.4, 3), v2(0.6, 4), v2(0, 4) }, 10, ang(0, 0, pi / 2), c(120, 74, 62))
	for i = 0, 3 do
		local at = cf(-3, 0, 0) * ang(i * pi / 2, 0, 0)
		b:box(v3(0.7, 27, 0.7), 0.08, at * cf(0, 13.5, 0), c(140, 92, 72))
		for k = 0, 8 do
			b:box(v3(0.3, 0.36, 5.6), 0.05, at * cf(0, 5.4 + k * 2.6, 2.9), c(170, 116, 86))
		end
		b:box(v3(0.3, 21.4, 0.36), 0.05, at * cf(0, 15.8, 5.6), c(170, 116, 86))
		-- cloth, patched
		for k = 0, 3 do
			b:box(
				v3(0.16, 5, 4.6),
				0.02,
				at * cf(0.3, 8 + k * 5.2, 3),
				if (k + i) % 3 == 0 then c(232, 110, 84) elseif (k + i) % 3 == 1 then CREAM else c(248, 214, 150)
			)
		end
	end
	return b
end

-- the old oak on the square: a bench all round, a swing, lanterns in its branches
function Scenes.oak(): (B, B)
	local b, lit = Mesh.new(), Mesh.new()
	local rng = Random.new(6)
	local bark = c(120, 80, 70)
	b:tube(Mesh.curve({ v3(0, -1, 0), v3(0.4, 5, 0), v3(-0.6, 13, 0.4), v3(0, 20, 0) }, 4), function(t)
		return 3 - t * 1.4
	end, 11, bark)
	for i = 0, 6 do
		local a = i / 7 * pi * 2
		b:tube(
			{ v3(cos(a) * 5.4, -0.8, sin(a) * 5.4), v3(cos(a) * 2.6, 0.8, sin(a) * 2.6), v3(0, 4.6, 0) },
			0.8,
			6,
			bark
		)
	end
	local leaf = c(236, 172, 62)
	local tips: { Vector3 } = {}
	for i = 0, 6 do
		local a = i / 7 * pi * 2 + 0.3
		local out = v3(cos(a) * 13, 19 + (i % 3) * 2.4, sin(a) * 13)
		b:tube(Mesh.curve({ v3(0, 12, 0), v3(cos(a) * 6, 15.6, sin(a) * 6), out }, 4), function(t)
			return 1.3 - t * 0.8
		end, 7, bark)
		tips[i + 1] = out
	end
	table.insert(tips, v3(0, 27, 0))
	table.insert(tips, v3(5, 26, -5))
	table.insert(tips, v3(-5, 25.6, 5))
	for i, p in tips do
		local r = 6.6 + (i % 3) * 0.7
		b:blob(v3(r * 1.8, r * 1.4, r * 1.8), 1, cf(p + v3(0, 1.4, 0)), tone(leaf, 0.7), Mesh.rough(0.1, 2, i))
		for k = 1, 11 do
			local y = 1 - (k - 0.5) / 11 * 1.7
			local f, a = math.sqrt(math.max(0, 1 - y * y)), k * 2.4 + i
			b:blob(
				v3(r, r * 0.8, r) * 0.72,
				1,
				cf(p + v3(cos(a) * f * r, y * r * 0.7 + 1.4, sin(a) * f * r) * 0.84),
				tone(leaf, 0.82 + (y + 1) * 0.15 + (k % 3) * 0.05)
			)
			for _ = 1, 4 do
				local way = (v3(cos(a) * f, y * 0.7, sin(a) * f) + v3(
					rng:NextNumber(-0.8, 0.8),
					rng:NextNumber(-0.6, 0.8),
					rng:NextNumber(-0.8, 0.8)
				)).Unit
				Green.sprig(
					b,
					p + v3(0, 1.4, 0) + way * r * 1.12,
					way,
					rng:NextNumber(1.1, 1.8),
					tone(leaf, 1.05 + y * 0.12),
					rng
				)
			end
		end
	end
	for i = 0, 11 do
		local a = i / 12 * pi * 2
		b:box(v3(3.1, 0.4, 1.7), 0.1, ang(0, a, 0) * cf(0, 1.9, 5.7), c(206, 134, 88))
		b:box(v3(0.4, 2, 1.2), 0.06, ang(0, a, 0) * cf(1.5, 0.9, 5.7), IRON)
	end
	-- the swing
	local s = tips[2]
	for _, x in { -1.2, 1.2 } do
		b:tube({ s + v3(x, -1.4, 0), v3(s.X + x, 3, s.Z) }, 0.1, 4, CREAM)
	end
	b:box(v3(3.2, 0.3, 1.1), 0.08, cf(s.X, 3, s.Z), c(214, 86, 66))
	for i, p in tips do
		if i <= 7 and i ~= 2 then
			b:tube({ p + v3(0, -2, 0), p + v3(0, -6.6, 0) }, 0.06, 4, IRON)
			b:lathe({ v2(0.7, 0), v2(0.2, 0.5), v2(0, 0.6) }, 6, cf(p + v3(0, -6.8, 0)), IRON)
			lit:blob(v3(1.2, 1.5, 1.2), 1, cf(p + v3(0, -7.4, 0)), WHITE)
		end
	end
	b:shade({ low = 0.66, high = 1.08, grain = 0.04, tint = c(130, 70, 100) })
	return b, lit
end
-- round paving with a pump, for the square
function Scenes.paving(): B
	local b = Mesh.new()
	local rng = Random.new(4)
	for r = 0, 8 do
		local n = math.max(6, r * 7)
		for i = 0, n - 1 do
			local a = (i + (r % 2) * 0.5) / n * pi * 2
			b:box(
				v3(2.6, 0.5, (r * 2.7 + 1.4) * pi * 2 / n - 0.16),
				0.06,
				ang(0, a, 0) * cf(r * 2.7 + 1.2, 0, 0),
				tone(c(226, 192, 168), rng:NextNumber(0.8, 1.05))
			)
		end
	end
	local p = cf(4, 0, 15)
	b:lathe({ v2(2.6, 0), v2(2.9, 1.6), v2(2.4, 1.6), v2(2.3, 0.9), v2(0, 0.9) }, 14, p * cf(0, 0, 2.6), STONE)
	b:lathe({ v2(0.8, 0), v2(0.6, 1), v2(0.5, 5), v2(0.8, 5.3), v2(0, 6.2) }, 10, p, c(70, 122, 118))
	b:tube({ p * v3(0, 4.4, 0), p * v3(0, 4.4, 1.6), p * v3(0, 3.6, 2) }, 0.24, 6, c(70, 122, 118))
	b:tube(Mesh.curve({ p * v3(0, 5, 0), p * v3(0, 5.6, -1.4), p * v3(0, 3, -2.4) }, 4), 0.16, 5, c(236, 190, 96))
	return b
end

-- trees that reach over the road and touch each other
function Scenes.lime(seed: number, col: Color3): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local bark = c(126, 88, 76)
	local bend = rng:NextNumber(-1, 1)
	b:tube(Mesh.curve({ v3(0, -2, 0), v3(bend, 10, 0), v3(-0.8, 22, bend), v3(-3, 33, 0) }, 4), function(t)
		return 1.7 - t * 0.9
	end, 9, bark)
	for _, q in { { -10, 33, 3 }, { 6, 34, -4 }, { -6, 36, -7 }, { 2, 37, 7 } } do
		b:tube(Mesh.curve({ v3(-0.6, 22, 0), v3(q[1] * 0.4, 28, q[3] * 0.4), v3(q[1], q[2], q[3]) }, 3), 0.55, 6, bark)
	end
	for i, q in
		{
			{ -12, 36, 3, 7.4 },
			{ -4, 39, -5, 8 },
			{ 5, 36, -4, 7 },
			{ 1, 39, 7, 7.4 },
			{ -9, 41, -1, 6.4 },
			{ 8, 33, 4, 5.6 },
		}
	do
		local p, r = v3(q[1], q[2], q[3]), q[4]
		b:blob(v3(r * 1.8, r * 1.3, r * 1.8), 1, cf(p), tone(col, 0.66), Mesh.rough(0.1, 2, i))
		for k = 1, 13 do
			local y = 1 - (k - 0.5) / 13 * 1.9
			local f, a = math.sqrt(math.max(0, 1 - y * y)), k * 2.4 + i
			b:blob(
				v3(r, r * 0.8, r) * 0.6,
				1,
				cf(p + v3(cos(a) * f * r, y * r * 0.68, sin(a) * f * r) * 0.86),
				tone(col, 0.8 + (y + 1) * 0.14 + rng:NextNumber(-0.06, 0.08))
			)
			for _ = 1, 4 do
				local way = (v3(cos(a) * f, y * 0.7, sin(a) * f) + v3(
					rng:NextNumber(-0.8, 0.8),
					rng:NextNumber(-0.6, 0.8),
					rng:NextNumber(-0.8, 0.8)
				)).Unit
				Green.sprig(b, p + way * r * 1.06, way, rng:NextNumber(1.2, 2), tone(col, 1.05 + y * 0.12), rng)
			end
		end
	end
	b:shade({ low = 0.7, high = 1.06, grain = 0.04, tint = c(130, 70, 100) })
	return b
end

-- a pond with a jetty and a boat. The water is extra
function Scenes.pond(): (B, B, B)
	local b, water, lit = Mesh.new(), Mesh.new(), Mesh.new()
	local rng = Random.new(12)
	local n = 30
	local function edge(a: number): number
		return 1 + 0.14 * sin(a * 2 + 1) + 0.08 * sin(a * 5)
	end
	local mid = water:vert(v3(0, 0, 0), WHITE)
	local ring = {}
	for i = 0, n - 1 do
		local a = i / n * pi * 2
		local k = edge(a)
		ring[i] = water:vert(v3(cos(a) * 17 * k, 0, sin(a) * 25 * k), WHITE)
		b:blob(
			v3(rng:NextNumber(1.6, 3.4), rng:NextNumber(1, 1.8), rng:NextNumber(1.6, 3)),
			1,
			cf(cos(a) * 17.6 * k, 0.1, sin(a) * 25.6 * k) * ang(0, a, 0),
			tone(STONE, rng:NextNumber(0.76, 1.1)),
			Mesh.rough(0.16, 2, i)
		)
		if i % 3 ~= 0 then
			for q = 1, 5 do
				local p = v3(cos(a) * (16 - q * 0.5) * k, -0.4, sin(a) * (24 - q * 0.5) * k)
					+ v3(sin(q * 3) * 0.9, 0, cos(q * 5) * 0.9)
				local tall = rng:NextNumber(3, 5.4)
				b:tube({ p, p + v3(sin(q) * 0.3, tall, 0) }, 0.1, 4, c(128, 146, 74))
				if q % 2 == 0 then
					b:tube(
						{ p + v3(sin(q) * 0.3, tall, 0), p + v3(sin(q) * 0.3, tall + 1.3, 0) },
						0.26,
						6,
						c(136, 82, 62)
					)
				end
			end
		end
	end
	for i = 0, n - 1 do
		Carve.tri(water, mid, ring[i], ring[(i + 1) % n], Vector3.yAxis)
	end
	for i = 0, 6 do
		local a, r = i * 2.2, 5 + i * 1.5
		b:lathe({ v2(1.5, 0), v2(0, 0.06) }, 10, cf(cos(a) * r, 0.08, sin(a) * r * 1.3), c(134, 164, 86))
		if i % 2 == 0 then
			for k = 0, 5 do
				b:blob(
					v3(0.5, 0.9, 0.3),
					1,
					cf(cos(a) * r, 0.4, sin(a) * r * 1.3) * ang(0, k * 1.05, 0) * ang(0.6, 0, 0) * cf(0, 0.2, 0.35),
					c(250, 176, 178)
				)
			end
		end
	end
	-- jetty on the side of the road, a boat tied to it, a lantern
	for i = 0, 8 do
		b:box(
			v3(1.3, 0.3, 3.4),
			0.05,
			cf(-18 + i * 1.4, 1.3, 3) * ang(0, rng:NextNumber(-0.04, 0.04), 0),
			tone(c(190, 130, 92), rng:NextNumber(0.84, 1.08))
		)
	end
	for _, x in { -14, -7 } do
		for _, z in { 1.2, 4.8 } do
			b:tube({ v3(x, -2, z), v3(x, 2.6, z) }, 0.3, 6, WOOD)
		end
	end
	b:tube({ v3(-7, 2.4, 4.8), v3(-7, 6.6, 4.8), v3(-6, 7, 4.8) }, 0.16, 5, IRON)
	lit:blob(v3(1, 1.3, 1), 1, cf(-5.9, 6.1, 4.8), WHITE)
	local rings = {}
	for i = 0, 10 do
		local t = i / 10 * 2 - 1
		local w = 2.4 * (1 - math.abs(t) ^ 2.4) ^ 0.6 + 0.05
		local r = {}
		for k = 0, 8 do
			local a = pi + k / 8 * pi
			r[k + 1] = cf(-2, 0.9, 9)
				* ang(0, 0.5, 0)
				* v3(cos(a) * w, sin(a) * 1.1 * (1 - t * t * 0.4) + t * t * 0.7 + 0.6, t * 5.6)
		end
		rings[i + 1] = r
	end
	for i = 1, 10 do
		for k = 1, 8 do
			for side = 1, 2 do
				local col = if side == 1
					then (if k == 1 or k == 8 then c(250, 236, 208) else c(212, 84, 66))
					else c(176, 116, 84)
				local p, q, r, w = rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]
				local out = (p + r) / 2 - cf(-2, 1.8, 9).Position
				Carve.face(
					b,
					b:vert(p, col),
					b:vert(q, col),
					b:vert(r, col),
					b:vert(w, col),
					if side == 1 then out else -out
				)
			end
		end
	end
	return b, water, lit
end

-- things for the orchard: a ladder in a tree, a cart full of apples
function Scenes.ladder(): B
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:tube({ v3(s * 1.1, 0, 0), v3(s * 0.7, 11, -4) }, 0.2, 5, c(214, 158, 104))
	end
	for i = 1, 8 do
		b:tube(
			{ v3(-1.1 + i * 0.04, i * 1.22, -i * 0.44), v3(1.1 - i * 0.04, i * 1.22, -i * 0.44) },
			0.14,
			5,
			c(190, 130, 88)
		)
	end
	return b
end
function Scenes.crates(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i, q in { { 0, 0, 0, 0.1 }, { 2.9, 0, 0.3, -0.2 }, { 1.2, 1.7, 0.1, 0.3 } } do
		local at = cf(q[1], q[2], q[3]) * ang(0, q[4], 0)
		for _, y in { 0.3, 0.86, 1.42 } do
			for _, s in { -1, 1 } do
				b:box(
					v3(2.6, 0.42, 0.16),
					0.03,
					at * cf(0, y, s * 0.95),
					tone(c(214, 156, 100), rng:NextNumber(0.84, 1.08))
				)
				b:box(
					v3(0.16, 0.42, 2),
					0.03,
					at * cf(s * 1.22, y, 0),
					tone(c(214, 156, 100), rng:NextNumber(0.84, 1.08))
				)
			end
		end
		for k = 0, 10 do
			b:blob(
				Vector3.one * 0.72,
				1,
				at * cf((k % 4 - 1.5) * 0.6, 1.5 + (k // 8) * 0.34, (k // 4 - 1) * 0.6),
				if (k + i) % 4 == 0 then c(238, 190, 72) else c(222, 62, 50)
			)
		end
	end
	b:blob(Vector3.one * 0.72, 1, cf(4.8, 0.36, 1.2), c(222, 62, 50))
	b:blob(Vector3.one * 0.72, 1, cf(-1.9, 0.36, 1.6), c(222, 62, 50))
	return b
end
function Scenes.cart(): B
	local b = Mesh.new()
	local wood = c(204, 140, 92)
	for i = 0, 4 do
		b:box(v3(1, 0.3, 8), 0.05, cf(-2 + i, 2.6, 0), tone(wood, 0.9 + (i % 2) * 0.1))
	end
	for _, s in { -1, 1 } do
		for i = 0, 1 do
			b:box(v3(0.3, 0.8, 8), 0.05, cf(s * 2.6, 3.4 + i * 1, 0) * ang(0, 0, -s * 0.16), tone(wood, 1 - i * 0.1))
		end
		local hub = cf(s * 3.3, 2.1, -0.6)
		local rim = {}
		for i = 0, 18 do
			rim[i + 1] = hub * v3(0, cos(i / 9 * pi) * 2.1, sin(i / 9 * pi) * 2.1)
		end
		b:tube(rim, 0.24, 6, c(196, 78, 62))
		for i = 0, 3 do
			b:box(v3(0.2, 4, 0.3), 0.05, hub * ang(i * pi / 4, 0, 0), c(196, 78, 62))
		end
		b:tube({ v3(s * 1.4, 2.4, -4), v3(s * 1, 0.6, -10) }, 0.2, 5, wood)
	end
	for i = 0, 46 do
		b:blob(
			Vector3.one * 1.1,
			1,
			cf(
				(i % 5 - 2) * 0.96,
				3.3 + (1 - math.abs(i % 5 - 2) / 3) * 1.2 * (1 - math.abs(i // 5 - 4) / 6),
				(i // 5 - 4) * 0.86
			),
			if i % 5 == 3 then c(240, 196, 80) else tone(c(222, 62, 50), 0.86 + (i % 3) * 0.1)
		)
	end
	b:shade({ low = 0.7, high = 1.05 })
	return b
end

-- a scooter that somebody dropped because it was time for dinner
function Scenes.scooter(): B
	local b = Mesh.new()
	local red = c(226, 74, 60)
	b:box(v3(1.1, 0.24, 4), 0.08, cf(0, 0.62, 0) * ang(0, 0, 0.12), red)
	b:tube({ v3(0, 0.7, -2), v3(0.7, 0.9, -2.8), v3(4.4, 1, -3.4) }, 0.17, 6, red)
	b:tube({ v3(4.5, 0.4, -4.4), v3(4.4, 1.6, -2.4) }, 0.2, 6, IRON)
	for _, z in { -2.5, 2.3 } do
		b:lathe(
			{ v2(0.75, 0), v2(0.75, 0.4), v2(0.34, 0.44), v2(0, 0.4) },
			12,
			cf(0.1, 0.36, z) * ang(0.1, 0, 0.12),
			IRON
		)
		b:lathe({ v2(0.34, 0.44), v2(0, 0.48) }, 8, cf(0.1, 0.38, z), CREAM)
	end
	for i = 0, 2 do
		b:tube(
			{ v3(4.6, 0.6, -4.5), v3(5 + i * 0.3, 0.2 + i * 0.2, -5.4 + i * 0.4) },
			0.07,
			4,
			if i == 1 then c(110, 170, 180) else c(250, 206, 90)
		)
	end
	local lowest = math.huge
	for _, p in b.p do
		if p.Y < lowest then
			lowest = p.Y
		end
	end
	if lowest < math.huge and lowest ~= 0 then
		for i, p in b.p do
			b.p[i] = p - v3(0, lowest, 0)
		end
	end
	return b
end

-- chalk on the pavement: squares to hop on, a sun, a bus with somebody looking out of it
function Scenes.chalk(seed: number): B
	local b = Mesh.new()
	local cols = { c(255, 250, 240), c(255, 206, 220), c(190, 228, 240), c(255, 236, 160) }
	local function line(pts: { Vector2 }, col: Color3)
		local path = {}
		for i, p in pts do
			path[i] = v3(p.X + sin(i * 5 + seed) * 0.03, 0.03, p.Y + cos(i * 3) * 0.03)
		end
		for i = 1, #path - 1 do
			local d = path[i + 1] - path[i]
			if d.Magnitude > 0.05 then
				b:box(
					v3(0.17, 0.05, d.Magnitude + 0.1),
					0.01,
					CFrame.lookAt((path[i] + path[i + 1]) / 2, path[i + 1]),
					col
				)
			end
		end
	end
	local function circle(x: number, y: number, r: number, col: Color3)
		local pts = {}
		for i = 0, 12 do
			pts[i + 1] = v2(x + cos(i / 6 * pi) * r, y + sin(i / 6 * pi) * r)
		end
		line(pts, col)
	end
	if seed % 2 == 1 then
		local y = -8
		for i = 1, 8 do
			local two = i % 3 == 0
			for k = 1, if two then 2 else 1 do
				local x = if two then (k - 1.5) * 1.8 else 0
				line(
					{ v2(x - 0.9, y), v2(x + 0.9, y), v2(x + 0.9, y + 1.8), v2(x - 0.9, y + 1.8), v2(x - 0.9, y) },
					cols[i % 4 + 1]
				)
			end
			y += 1.8
		end
	else
		line({ v2(-1.6, -4), v2(1.4, -4), v2(1.6, 3), v2(-1.6, 3), v2(-1.6, -4) }, cols[4])
		for i = -1, 1 do
			line(
				{ v2(-1.1, i * 2 - 1.2), v2(0.1, i * 2 - 1.2), v2(0.1, i * 2), v2(-1.1, i * 2), v2(-1.1, i * 2 - 1.2) },
				cols[1]
			)
			circle(-0.5, i * 2 - 0.6, 0.34, cols[2])
		end
		circle(1.9, -2.6, 0.6, cols[1])
		circle(1.9, 1.6, 0.6, cols[1])
		circle(-0.4, 6.4, 1, cols[4])
		for i = 0, 7 do
			local a = i / 4 * pi
			line({ v2(-0.4 + cos(a) * 1.3, 6.4 + sin(a) * 1.3), v2(-0.4 + cos(a) * 2, 6.4 + sin(a) * 2) }, cols[4])
		end
	end
	return b
end

-- somebody small in a big hat on a ladder, seen from behind, with a flame on a stick. No face: those are made elsewhere
function Scenes.lighter(): (B, B)
	local b, lit = Mesh.new(), Mesh.new()
	b:add(Scenes.ladder(), cf(0, 0, 3.6) * ang(-0.06, 0, 0) * cf(0, 0, 0))
	local coat = c(70, 88, 128)
	local at = cf(0, 5, 1.8)
	b:lathe({ v2(1.3, 0), v2(1.15, 1.4), v2(0.8, 2.8), v2(0.5, 3.2), v2(0, 3.3) }, 12, at * ang(0.1, 0, 0), coat)
	b:tube({ at * v3(-1.2, 1.3, 0.1), at * v3(1.2, 1.3, 0.1) }, 0.2, 6, c(236, 184, 88))
	b:blob(v3(1.5, 1.4, 1.4), 2, at * cf(0, 3.8, 0), c(196, 140, 100))
	b:tube({ at * v3(-0.6, 3.1, 0.3), at * v3(0.6, 3.1, 0.3), at * v3(0.9, 1.9, 1) }, 0.34, 6, c(214, 82, 66))
	b:lathe(
		{ v2(1.7, 0), v2(1.75, 0.2), v2(0.9, 0.3), v2(0.8, 2.1), v2(0, 2.2) },
		14,
		at * cf(0, 4.3, 0) * ang(0.1, 0, 0.1),
		c(58, 54, 78)
	)
	b:tube({ at * v3(0.8, 2.4, 0), at * v3(1.5, 3.4, -0.6), at * v3(1.6, 4.4, -1) }, 0.3, 6, coat)
	b:tube({ at * v3(1.6, 2.6, -0.4), at * v3(1.6, 7.4, -2.4) }, 0.1, 5, WOOD)
	lit:blob(v3(0.5, 0.9, 0.5), 1, at * cf(1.6, 7.8, -2.5), WHITE)
	for _, s in { -1, 1 } do
		b:box(v3(0.7, 1, 1.2), 0.2, at * cf(s * 0.5, -0.2, 0), c(80, 54, 56))
	end
	b:shade({ low = 0.75, high = 1.06 })
	return b, lit
end

return Scenes
