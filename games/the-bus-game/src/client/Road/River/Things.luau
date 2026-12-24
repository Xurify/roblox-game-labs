--!strict
--!native
-- Things: what stands in and beside the river. The broken bridge, mooring posts with lanterns, herons, drowned roofs, reeds.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Homes = require(Kit.Homes)
local Shore = require(script.Parent.Shore)

local Things = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin = math.pi, math.cos, math.sin
local tone = Homes.tone
local WHITE = Color3.new(1, 1, 1)
type B = Carve.Builder

local STONE, PALE, MOSS = c(176, 160, 160), c(214, 198, 188), c(104, 120, 84)
local WOOD, WET = c(134, 100, 80), c(70, 62, 66)
local IRON = c(58, 60, 80)

Things.DECK = 17 -- over the water
Things.SPAN = 46

-- One arch of the old bridge: its length lies along z, the foot is the surface of the water.
-- broken: the end at -z has fallen into the river
function Things.span(seed: number, broken: boolean): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local wide, half, r = 8.5, Things.SPAN / 2, 16.5
	local top = Things.DECK
	local function gone(z: number, y: number): boolean
		if not broken then
			return false
		end
		-- a ragged line from the deck down to the pier
		return z < -2 - (top - y) * 0.5 + rng:NextNumber() * 3
	end
	local y, row = -7, 0
	while y < top - 1 do
		local h = math.min(2.2 + (row % 3) * 0.35, top - 1 - y)
		local z = -half - (row % 2) * 2
		while z < half do
			local w = rng:NextNumber(3, 5)
			local a, e = math.max(z, -half), math.min(z + w, half)
			local mid = y + h / 2
			local hole = if mid < r - 1 and mid > -20
				then math.sqrt(math.max(0, r * r - math.max(0, mid + 1.5) ^ 2))
				else 0
			if a < -hole and e > -hole and hole > 0 then
				e = -hole + 0.3
			elseif a < hole and e > hole and hole > 0 then
				a = hole - 0.3
			end
			local m = (a + e) / 2
			if e - a > 0.4 and math.abs(m) > hole - 0.6 and not gone(m, mid) then
				local wet = mid < 1.6
				for _, s in { -1, 1 } do
					b:box(
						v3(0.9, h - 0.1, e - a - 0.12),
						0.07,
						cf(s * (wide + rng:NextNumber(-0.14, 0.14)), mid, m),
						tone(
							if wet then MOSS:Lerp(STONE, 0.4) else STONE:Lerp(PALE, rng:NextNumber(0, 0.5)),
							rng:NextNumber(0.78, 1.06)
						)
					)
				end
			end
			z += w
		end
		y += h
		row += 1
	end
	-- the ring of long stones and the belly of the arch
	local n = 16
	for i = 0, n - 1 do
		local a0, a1 = i / n * pi, (i + 1) / n * pi
		local a = (a0 + a1) / 2
		local p, q = v3(0, sin(a0) * r - 1.5, cos(a0) * r), v3(0, sin(a1) * r - 1.5, cos(a1) * r)
		if not gone((p.Z + q.Z) / 2, (p.Y + q.Y) / 2) then
			for _, s in { -1, 1 } do
				b:box(
					v3(1.2, 2, r * pi / n - 0.1),
					0.1,
					cf(s * wide, sin(a) * (r + 0.8) - 1.5, cos(a) * (r + 0.8)) * ang(pi / 2 - a, 0, 0),
					tone(PALE, 0.88 + (i % 2) * 0.12)
				)
			end
			local dark = tone(STONE, 0.5 + (i % 2) * 0.05)
			Carve.face(
				b,
				b:vert(p - v3(wide, 0, 0), dark),
				b:vert(q - v3(wide, 0, 0), dark),
				b:vert(q + v3(wide, 0, 0), dark),
				b:vert(p + v3(wide, 0, 0), dark),
				v3(0, -sin(a), -cos(a))
			)
		end
	end
	-- the pier with its breakwater
	for _, s in if broken then { 1 } else { -1, 1 } do
		b:lathe(
			{ v2(5.2, -8), v2(5, 3.4), v2(4.3, 4.6), v2(3.4, 5.2), v2(0, 5.8) },
			10,
			cf(-wide - 0.4, 0, s * half),
			STONE:Lerp(MOSS, 0.35)
		)
	end
	-- deck, kerbs and parapet
	local from = if broken then -4 else -half
	b:box(v3(wide * 2 + 2, 1.6, half - from), 0.2, cf(0, top - 0.8, (half + from) / 2), tone(PALE, 0.95))
	for _, s in { -1, 1 } do
		local z = from
		while z < half - 0.5 do
			local w = math.min(3.8, half - z)
			b:box(
				v3(1.1, 2.6 - (if broken and z < from + 4 then 1.3 else 0), w - 0.1),
				0.1,
				cf(s * (wide + 0.3), top + 1.2, z + w / 2),
				tone(PALE, rng:NextNumber(0.86, 1.04))
			)
			z += w
		end
	end
	if broken then
		-- the edge where it broke: stones that hang on, and those that lie in the water
		for i = 1, 16 do
			local x = rng:NextNumber(-wide, wide)
			b:box(
				v3(rng:NextNumber(1.6, 3.2), rng:NextNumber(1.2, 2), rng:NextNumber(1.6, 3)),
				0.14,
				cf(x, top - 0.9 - rng:NextNumber(0, 0.6), from + rng:NextNumber(-0.7, 0.6))
					* ang(rng:NextNumber(-0.16, 0.16), rng:NextNumber(-0.4, 0.4), 0),
				tone(STONE, rng:NextNumber(0.7, 1))
			)
			b:box(
				v3(rng:NextNumber(2, 4.4), rng:NextNumber(1.6, 3), rng:NextNumber(2, 4)),
				0.16,
				cf(rng:NextNumber(-10, 10), rng:NextNumber(-1.8, 0.7), -8 - rng:NextNumber(0, 22))
					* ang(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 3), rng:NextNumber(-0.5, 0.5)),
				tone(if i % 3 == 0 then PALE else MOSS:Lerp(STONE, 0.5), rng:NextNumber(0.7, 1))
			)
		end
		-- a rail that nobody holds any more
		b:tube(
			Mesh.curve({
				v3(-wide, top + 2.6, 2),
				v3(-wide, top + 2.7, -4),
				v3(-wide + 0.5, top + 1.2, -9),
				v3(-wide + 1, top - 2, -10.5),
			}, 4),
			0.16,
			6,
			IRON
		)
	end
	b:shade({ low = 0.62, high = 1.08, under = 0.4, grain = 0.05, tint = c(70, 90, 130) })
	return b
end

-- a mooring post with a lantern: they mark the way over the water. The foot is the surface
function Things.post(seed: number): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	local tall = 8 + seed
	for i = 0, 2 do
		local a = i / 3 * pi * 2 + 0.4
		local h = tall - i * 1.5
		b:tube({
			v3(cos(a) * 1.5, -8, sin(a) * 1.5),
			v3(cos(a) * 0.52, h * 0.7, sin(a) * 0.52),
			v3(cos(a) * 0.4, h, sin(a) * 0.4),
		}, 0.5, 8, tone(WOOD, rng:NextNumber(0.8, 1)))
		b:lathe({ v2(0.56, 0), v2(0.4, 0.24), v2(0, 0.3) }, 12, cf(cos(a) * 0.4, h, sin(a) * 0.4), PALE)
	end
	for i = 0, 3 do
		b:lathe({ v2(1.06, -0.2), v2(1.26, 0), v2(1.06, 0.2) }, 12, cf(0, tall * 0.62 + i * 0.36, 0), c(210, 178, 128))
	end
	-- the arm with the lantern
	b:tube(Mesh.curve({ v3(0, tall - 1, 0), v3(0.6, tall + 0.9, 0), v3(2.2, tall + 1.1, 0) }, 4), 0.13, 6, IRON)
	local at = cf(2.2, tall - 1.2, 0)
	b:tube({ v3(2.2, tall + 1.1, 0), v3(2.2, tall + 0.5, 0) }, 0.06, 4, IRON)
	b:lathe({ v2(0.75, 1.2), v2(0.5, 1.5), v2(0.14, 1.75), v2(0, 1.8) }, 8, at, IRON)
	b:lathe({ v2(0, -0.25), v2(0.5, -0.15), v2(0.62, 0.05), v2(0.5, 0.1) }, 8, at, IRON)
	g:lathe({ v2(0.42, 0.08), v2(0.56, 0.6), v2(0.42, 1.24), v2(0, 1.26) }, 8, at, WHITE)
	b:paint(function(p, col)
		return if p.Y < 1.4 then col:Lerp(WET, 0.65 * (1 - math.max(p.Y, 0) / 1.4)) else col
	end)
	b:shade({ low = 0.75, high = 1.06, grain = 0.06 })
	return b, g
end

-- A heron on one leg. Body and head are two pieces: the heads all turn together
function Things.heron(): (B, B)
	local b, h = Mesh.new(), Mesh.new()
	local back, belly, leg = c(148, 160, 188), c(238, 236, 236), c(214, 160, 92)
	b:blob(v3(1.5, 1.7, 3), 3, cf(0, 5.4, 0.3) * ang(-0.35, 0, 0), back)
	b:blob(v3(1.3, 1.3, 1.9), 2, cf(0, 5.5, -0.75) * ang(-0.4, 0, 0), belly)
	for _, s in { -1, 1 } do
		b:blob(v3(0.34, 1.2, 2.7), 2, cf(s * 0.68, 5.35, 0.65) * ang(-0.42, s * 0.08, 0), tone(back, 0.84))
	end
	b:lathe(
		{ v2(0.05, 0), v2(0.42, 0.5), v2(0.1, 1.9), v2(0, 2) },
		8,
		cf(0, 4.9, 1.4) * ang(pi / 2 + 0.35, 0, 0),
		c(74, 80, 116)
	)
	b:tube({ v3(0.12, -1, 0.2), v3(0.12, 2.3, 0.3), v3(0.14, 4.8, 0.2) }, 0.11, 6, leg)
	b:blob(v3(0.34, 0.34, 0.34), 1, cf(0.12, 2.3, 0.3), leg)
	b:tube({ v3(-0.2, 4.8, 0.2), v3(-0.25, 3.6, -0.6), v3(-0.05, 3.2, 0.3) }, 0.1, 6, leg)
	b:shade({ low = 0.84, high = 1.06, grain = 0.04 })
	-- the head turns about the foot of the neck
	h:tube(Mesh.curve({ v3(0, -0.3, 0.2), v3(0, 0.9, -0.75), v3(0, 1.9, -0.1), v3(0, 2.8, -0.35) }, 5), 0.3, 8, belly)
	h:blob(v3(0.86, 0.8, 1.2), 2, cf(0, 2.95, -0.55), belly)
	h:blob(v3(0.88, 0.36, 1.1), 2, cf(0, 3.24, -0.38), c(58, 64, 100))
	h:lathe({ v2(0.2, 0), v2(0.12, 1.1), v2(0, 2) }, 8, cf(0, 2.9, -1) * ang(-pi / 2 - 0.06, 0, 0), c(240, 176, 84))
	for _, s in { -1, 1 } do
		h:blob(v3(0.12, 0.2, 0.2), 1, cf(s * 0.4, 3, -0.78), c(30, 30, 48))
	end
	h:tube({ v3(0, 3.3, 0), v3(0, 3.1, 0.9), v3(0, 2.7, 1.5) }, 0.07, 5, c(58, 64, 100))
	h:shade({ low = 0.9, high = 1.05, grain = 0.03 })
	return b, h
end

-- a roof that looks out of the river. Somebody has moved up to the ridge: a chair, a kettle, a lit window in the gable
function Things.roof(seed: number, col: Color3): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	local w, d, rise = 17 + seed * 1.5, 24, 13
	for _, s in { -1, 1 } do
		local rows = 9
		for i = 0, rows - 1 do
			local t = i / rows
			local x, y = s * (1 - t) * (w / 2 + 1), -3.4 + t * (rise + 3.4)
			local slope = math.atan2(rise + 3.4, w / 2 + 1)
			local n = 9
			for j = 0, n - 1 do
				if rng:NextNumber() > 0.04 then
					b:box(
						v3(2.35, 0.4, d / n - 0.08),
						0.12,
						cf(x - s * 1.1, y + 0.9, (j + 0.5) / n * d - d / 2)
							* ang(0, 0, -s * slope)
							* ang(0, rng:NextNumber(-0.04, 0.04), rng:NextNumber(-0.03, 0.03) - s * 0.1),
						tone(col, rng:NextNumber(0.8, 1.1))
					)
				end
			end
		end
	end
	for i = 0, 7 do
		b:lathe(
			{ v2(0.7, -1.7), v2(0.76, 0), v2(0.7, 1.7) },
			8,
			cf(0, rise + 0.7, (i + 0.5) / 8 * d - d / 2) * ang(pi / 2, 0, 0),
			tone(col, 0.9)
		)
	end
	-- both gables, with a round window
	for _, s in { -1, 1 } do
		local wall = { v2(-w / 2 + 0.6, -4), v2(w / 2 - 0.6, -4), v2(0, rise + 0.2) }
		b:extrude(wall, 0.8, 0.05, cf(0, 0, s * (d / 2 - 1.4)), c(226, 206, 188))
		local at = cf(0, 4.6, s * (d / 2 - 0.9)) * ang(pi / 2, 0, 0)
		b:lathe(
			{ v2(2.3, -0.2), v2(2.4, 0.1), v2(2, 0.3), v2(1.8, 0.1) },
			16,
			if s > 0 then at else at * ang(pi, 0, 0),
			WOOD
		)
		g:blob(v3(3.7, 3.7, 0.5), 2, cf(0, 4.6, s * (d / 2 - 0.9)), WHITE)
	end
	b:box(v3(2.6, 7, 2.6), 0.15, cf(-w * 0.2, rise + 0.4, -d * 0.24), c(186, 116, 98))
	b:box(v3(3.2, 0.7, 3.2), 0.12, cf(-w * 0.2, rise + 4, -d * 0.24), tone(PALE, 0.9))
	b:lathe({ v2(0.7, 0), v2(0.56, 1.5), v2(0.72, 1.6) }, 10, cf(-w * 0.2, rise + 4.2, -d * 0.24), c(214, 128, 92))
	b:paint(function(p, q)
		return if p.Y < 1.8 then q:Lerp(MOSS, 0.6 * math.clamp((1.8 - p.Y) / 1.8, 0, 1)) else q
	end)
	b:shade({ low = 0.72, high = 1.06, under = 0.3, grain = 0.05, tint = c(80, 96, 140) })
	return b, g
end

-- a stand of reeds with brown heads, foot on the bed
function Things.reeds(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 1, 46 do
		local a, r = i * 2.4, math.sqrt(i / 46) * 5
		local p = v3(cos(a) * r * 1.4, -2, sin(a) * r)
		local h = rng:NextNumber(4.4, 8)
		local lean = v3(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
		local col = c(150, 158, 92):Lerp(c(206, 180, 110), rng:NextNumber())
		local side = v3(sin(a * 3), 0, cos(a * 3)) * 0.13
		local q = p + v3(0, h, 0) + lean
		local mid = p + v3(0, h * 0.55, 0) + lean * 0.3
		local v = {
			b:vert(p - side, tone(col, 0.5)),
			b:vert(p + side, tone(col, 0.5)),
			b:vert(mid + side, col),
			b:vert(mid - side, col),
			b:vert(q, tone(col, 1.15)),
		}
		b:quad(v[1], v[2], v[3], v[4])
		b:quad(v[4], v[3], v[2], v[1])
		b:tri(v[4], v[3], v[5])
		b:tri(v[5], v[3], v[4])
		if i % 4 == 0 then
			b:tube({ p, q + v3(0, 0.4, 0) }, 0.06, 4, col)
			b:lathe({ v2(0, 0), v2(0.24, 0.12), v2(0.24, 1.3), v2(0, 1.45) }, 6, cf(q - v3(0, 0.3, 0)), c(122, 78, 58))
		end
	end
	return b
end

-- a rowing boat that has torn itself loose, with somebody's washing basket and an umbrella stand in it
function Things.boat(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local rings, inner = {}, {}
	for i = 0, 10 do
		local t = i / 10 * 2 - 1
		local w = (1 - math.abs(t) ^ 2.6) ^ 0.6 * 1.9 + 0.12
		local y = 0.9 + t * t * 0.8
		local z = -t * 5
		rings[i + 1] = { v3(-w, y, z), v3(-w * 0.72, -0.5, z), v3(0, -0.9, z), v3(w * 0.72, -0.5, z), v3(w, y, z) }
		inner[i + 1] = {
			v3(-w * 0.9, y - 0.02, z * 0.97),
			v3(-w * 0.6, -0.1, z * 0.97),
			v3(0, -0.3, z * 0.97),
			v3(w * 0.6, -0.1, z * 0.97),
			v3(w * 0.9, y - 0.02, z * 0.97),
		}
	end
	local function skin(r: { { Vector3 } }, col: Color3, out: number)
		for i = 1, #r - 1 do
			for k = 1, 4 do
				local mid = (r[i][k] + r[i + 1][k + 1]) / 2
				Carve.face(
					b,
					b:vert(r[i][k], col),
					b:vert(r[i][k + 1], col),
					b:vert(r[i + 1][k + 1], col),
					b:vert(r[i + 1][k], col),
					v3(mid.X, mid.Y - 1.4, 0) * out
				)
			end
		end
	end
	skin(rings, c(206, 92, 78), 1)
	skin(inner, c(232, 206, 168), -1)
	for _, s in { 1, 5 } do
		local rim = {}
		for i, r in rings do
			rim[i] = r[s]
		end
		b:tube(rim, 0.14, 6, c(250, 238, 214))
	end
	for _, z in { -1.8, 1.6 } do
		b:box(v3(3.2, 0.2, 1), 0.05, cf(0, 0.55, z), WOOD)
	end
	b:tube({ v3(-2.6, 1.3, 0.6), v3(2.2, 1, -0.4) }, 0.09, 6, WOOD)
	-- a lantern on a stick at the bow
	b:tube({ v3(0, 0.4, -4), v3(0, 3.6, -4.2) }, 0.09, 6, IRON)
	b:lathe({ v2(0.5, 0.8), v2(0.1, 1.2), v2(0, 1.24) }, 8, cf(0, 3.2, -4.2), IRON)
	g:blob(v3(0.7, 0.9, 0.7), 2, cf(0, 3.6, -4.2), WHITE)
	b:shade({ low = 0.8, high = 1.06, grain = 0.04 })
	return b, g
end

-- the old road to the bridge is closed: two trestles with striped boards and a red lamp on each
function Things.barrier(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	for i = -1, 1, 2 do
		local at = cf(i * 4.4, 0, 0) * ang(0, i * 0.14, i * 0.02)
		for _, x in { -3, 3 } do
			for _, z in { -0.9, 0.9 } do
				b:tube({ at * v3(x, -0.2, z), at * v3(x, 4.2, 0) }, 0.17, 7, WOOD)
			end
		end
		for r = 0, 1 do
			for k = 0, 7 do
				b:box(
					v3(1.02, 1, 0.34),
					0.05,
					at * cf(-3.6 + k * 1.03, 2 + r * 1.5, -0.35 + r * 0.16),
					if k % 2 == r then c(206, 84, 70) else c(244, 234, 214)
				)
			end
		end
		b:lathe({ v2(0.4, 0), v2(0.44, 0.16), v2(0.3, 0.2) }, 12, at * cf(i * 2.6, 4.1, 0), IRON)
		g:blob(v3(0.76, 0.9, 0.76), 2, at * cf(i * 2.6, 4.66, 0), WHITE)
	end
	b:shade({ low = 0.8, high = 1.05, grain = 0.06 })
	return b, g
end

-- one piece of the land beside the road, from s to s + LONG. Its origin is the road at the middle of it, height 0
Things.LONG = 80
function Things.ground(s: number, length: number): B?
	local b = Mesh.new()
	local xs = {
		-250,
		-170,
		-120,
		-92,
		-70,
		-54,
		-42,
		-32,
		-25,
		-19.5,
		-16,
		-14.4,
		14.4,
		16,
		19.5,
		25,
		32,
		42,
		54,
		70,
		92,
		120,
		160,
		210,
		270,
		340,
	}
	local rows = 11
	local ids: { { number } } = {}
	local high = -99
	local grass, straw = c(122, 142, 84), c(196, 180, 104)
	local mud, sand = c(88, 82, 80), c(164, 150, 130)
	for i = 0, rows do
		ids[i] = {}
		local on = -Things.LONG / 2 - 2 + i / rows * (Things.LONG + 4)
		for k, x in xs do
			local y = Shore.ground(x, s + on, length)
			high = math.max(high, y)
			local n = math.noise(x * 0.05, (s + on) * 0.05, 2) + math.noise(x * 0.2, (s + on) * 0.2, 5) * 0.5
			local col = grass:Lerp(straw, math.clamp(0.4 + n * 0.9, 0, 1))
			local wet = y - Shore.WATER
			if wet < 3.4 then
				col = (if wet < 1.2 then mud else sand:Lerp(mud, math.clamp((3.4 - wet) / 2.2, 0, 1))):Lerp(
					col,
					math.clamp((wet - 1.6) / 1.8, 0, 1)
				)
			end
			ids[i][k] = b:vert(v3(x, y, -on), tone(col, 0.9 + n * 0.12))
		end
	end
	if high < Shore.WATER - 0.5 then
		return nil
	end
	for i = 0, rows - 1 do
		for k = 1, #xs - 1 do
			if xs[k] ~= -14.4 then
				Carve.face(b, ids[i][k], ids[i][k + 1], ids[i + 1][k + 1], ids[i + 1][k], Vector3.yAxis)
			end
		end
	end
	return b
end

return Things
