--!strict
--!native
--[[ Valley: what lies on the left, below the road. Fields sewn together like a quilt, a river full of evening, a little train,
a balloon. And under the quilt somebody very large, asleep. ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Homes = require(Kit.Homes)
local Green = require(script.Parent.Green)

local Valley = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp, noise = math.pi, math.cos, math.sin, math.clamp, math.noise
local tone = Homes.tone
local WHITE = Color3.new(1, 1, 1)
type B = Carve.Builder

Valley.TILE = 120
Valley.FLOOR = -42
local TILE, FLOOR = Valley.TILE, Valley.FLOOR
local THREAD = c(255, 238, 200)
local CLOTH = {
	c(206, 176, 78),
	c(136, 154, 72),
	c(226, 146, 70),
	c(168, 178, 84),
	c(190, 104, 72),
	c(236, 200, 112),
	c(112, 140, 84),
	c(214, 130, 96),
}

Valley.CLOTH = CLOTH

-- fields between x0 and x1, the same at all four edges so that the pieces fit however they are laid out on the map
function Valley.quilt(seed: number, x0: number, x1: number, cols: number, houses: number): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	local function floor(x: number, z: number): number
		local a, e = z / TILE * pi * 2, x / (x1 - x0) * pi * 2
		return FLOOR + sin(a + sin(e)) * 2.6 + cos(a * 2 + e) * 1.4 + sin(e + 1) * 2.4
	end
	local rows = 3
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			local xa, xb = x0 + (x1 - x0) * i / cols, x0 + (x1 - x0) * (i + 1) / cols
			local za, zb = (j / rows - 0.5) * TILE, ((j + 1) / rows - 0.5) * TILE
			local col = CLOTH[rng:NextInteger(1, #CLOTH)]
			local look = rng:NextInteger(1, 4)
			local n = 8
			local ids: { { number } } = {}
			for q = 0, n do
				ids[q] = {}
				for w = 0, n do
					local x, z = xa + (xb - xa) * q / n, za + (zb - za) * w / n
					local puff = (sin(q / n * pi) * sin(w / n * pi)) ^ 0.45
					local k = 0.62 + 0.42 * puff
					if look == 1 and w % 2 == 0 then
						k *= 0.82
					elseif look == 2 and q % 2 == 0 then
						k *= 1.12
					elseif look == 3 and (q + w) % 2 == 0 then
						k *= 0.88
					end
					ids[q][w] = b:vert(v3(x, floor(x, z) + puff * 3, z), tone(col, k))
				end
			end
			for q = 0, n - 1 do
				for w = 0, n - 1 do
					Carve.face(b, ids[q][w], ids[q][w + 1], ids[q + 1][w + 1], ids[q + 1][w], Vector3.yAxis)
				end
			end
			-- thread along two of its sides
			for s = 0, 5 do
				local z = za + (zb - za) * (s + 0.5) / 6
				b:box(v3(0.8, 0.7, 4), 0.03, cf(xa + 1.6, floor(xa, z) + 1.2, z), THREAD)
				local x = xa + (xb - xa) * (s + 0.5) / 6
				b:box(v3(4, 0.7, 0.8), 0.03, cf(x, floor(x, za) + 1.2, za + 1.6), THREAD)
			end
			-- haystacks, or a row of trees at the edge
			local mx, mz = (xa + xb) / 2, (za + zb) / 2
			if look == 2 then
				for q = -1, 1 do
					local p = v3(mx + q * 9, 0, mz + q * 5)
					b:lathe(
						{ v2(3, -1), v2(3.4, 1.4), v2(2.4, 4), v2(0, 6) },
						9,
						cf(p.X, floor(p.X, p.Z) + 3, p.Z),
						c(246, 206, 112)
					)
				end
			elseif look == 4 then
				for q = 0, 4 do
					local x = xb - 3
					local z = za + 5 + q * 7.5
					local r = rng:NextNumber(2.4, 3.6)
					b:blob(
						v3(r * 2, r * 2.4, r * 2),
						1,
						cf(x, floor(x, z) + r + 1, z),
						Green.LEAVES[(q + i) % 4 + 1],
						Mesh.rough(0.12, 2, q)
					)
				end
			end
		end
	end
	for i = 1, houses do
		local x, z = x0 + (x1 - x0) * rng:NextNumber(0.2, 0.9), rng:NextNumber(-46, 46)
		Green.cottage(b, g, cf(x, floor(x, z) + 2.4, z) * ang(0, rng:NextNumber(0.4, 2.6), 0), 1.5, seed * 5 + i)
	end
	return b, g
end

-- one bend of the river and its banks
function Valley.river(): (B, B)
	local water, bank = Mesh.new(), Mesh.new()
	local poses = {}
	for i = 0, 16 do
		local z = (i / 16 - 0.5) * TILE
		poses[17 - i] = cf(sin(z / TILE * pi * 2) * 11, 0, z)
	end
	local gold = c(255, 214, 140)
	Carve.ribbon(water, poses, { { -20, 0, gold }, { -8, 0.1, WHITE }, { 6, 0.1, WHITE }, { 20, 0, gold } }, 0.02)
	Carve.ribbon(bank, poses, {
		{ 19, -0.5, c(120, 100, 76) },
		{ 21, 1.8, c(226, 200, 140) },
		{ 34, 1.6, c(150, 160, 74) },
		{ 74, 2.4, c(176, 172, 82) },
		{ 118, -4, c(146, 156, 74) },
	}, 0.1)
	Carve.ribbon(bank, poses, {
		{ -118, -4, c(146, 156, 74) },
		{ -74, 2.4, c(176, 172, 82) },
		{ -40, 1.6, c(150, 160, 74) },
		{ -21, 1.8, c(226, 200, 140) },
		{ -19, -0.5, c(120, 100, 76) },
	}, 0.1)
	-- willows and bushes along it
	local rng = Random.new(9)
	for i = 0, 9 do
		local z = (i / 9 - 0.5) * TILE
		local s = if i % 2 == 0 then 1 else -1
		local x = sin(z / TILE * pi * 2) * 11 + s * rng:NextNumber(28, 60)
		local r = rng:NextNumber(2.6, 5)
		bank:blob(
			v3(r * 2, r * 1.9, r * 2),
			1,
			cf(x, r * 0.8 + 1.4, z),
			Green.LEAVES[i % 4 + 1],
			Mesh.rough(0.14, 2, i)
		)
	end
	return water, bank
end

-- a small steam train of three pieces that looks good from far away
function Valley.train(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local red, cream, iron = c(190, 62, 54), c(248, 226, 184), c(66, 52, 70)
	b:lathe({ v2(3, 0), v2(3, 13), v2(2.4, 14), v2(0, 14.2) }, 14, cf(0, 5, 0) * ang(-pi / 2, 0, 0), red)
	b:box(v3(7, 9, 7), 0.4, cf(0, 6, 3), red)
	b:box(v3(8.4, 0.8, 8.6), 0.2, cf(0, 10.8, 3), iron)
	b:lathe({ v2(0.8, 0), v2(0.8, 4), v2(1.7, 6), v2(0, 5.4) }, 10, cf(0, 7, -11), iron)
	b:lathe({ v2(1.2, 0), v2(1, 1.6), v2(0, 2.2) }, 10, cf(0, 7.6, -5), c(240, 192, 90))
	b:box(v3(7.4, 1.4, 20), 0.2, cf(0, 1.8, -3), iron)
	g:blob(Vector3.one * 1.8, 1, cf(0, 6.4, -14.6), WHITE)
	g:box(v3(7.1, 3, 3.6), 0.02, cf(0, 7.4, 3), WHITE)
	for i = 0, 2 do
		local z = 18 + i * 21
		b:box(v3(7.4, 8, 19), 0.5, cf(0, 6.4, z), if i % 2 == 0 then cream else red)
		b:box(v3(8.2, 1.4, 20), 0.5, cf(0, 11, z), iron)
		b:box(v3(7.6, 1.2, 19.6), 0.2, cf(0, 2, z), iron)
		for k = -2, 2 do
			g:box(v3(7.6, 2.8, 2.5), 0.02, cf(0, 7.4, z + k * 3.6), WHITE)
		end
	end
	for i = 0, 11 do
		for _, s in { -1, 1 } do
			b:lathe(
				{ v2(1.5, 0), v2(1.5, 0.6), v2(0, 0.7) },
				10,
				cf(s * 3.3, 1, -9 + i * 6.6) * ang(0, 0, -s * pi / 2),
				iron
			)
		end
	end
	b:shade({ low = 0.7, high = 1.06, grain = 0.03 })
	return b, g
end
function Valley.puff(): B
	local b = Mesh.new()
	for i, q in { { 0, 0, 0, 5 }, { 2.6, 1, 1, 4 }, { -2.4, 0.6, 1.4, 4.2 }, { 0.4, 2.4, 0.6, 3.6 } } do
		b:blob(Vector3.one * q[4], 2, cf(q[1], q[2], q[3]), WHITE, Mesh.rough(0.08, 2, i))
	end
	b:shade({ low = 0.8, high = 1.1, tint = c(214, 130, 110) })
	return b
end

function Valley.balloon(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local cols =
		{ c(226, 84, 62), c(250, 230, 190), c(238, 174, 66), c(250, 230, 190), c(88, 150, 152), c(250, 230, 190) }
	local prof = { { 0.01, 34 }, { 7, 33 }, { 11.6, 28.6 }, { 13, 22.5 }, { 11, 15 }, { 6.6, 8 }, { 3.2, 3.4 } }
	local n = 24
	for i = 1, #prof - 1 do
		for k = 0, n - 1 do
			local function p(q: number, w: number): Vector3
				local a = w / n * pi * 2
				local bulge = 1 + 0.045 * math.abs(sin(a * n / 4 / 2 * 1))
				return v3(cos(a) * prof[q][1] * bulge, prof[q][2], sin(a) * prof[q][1] * bulge)
			end
			local col = tone(cols[k // 2 % 6 + 1], 0.72 + 0.34 * (prof[i][2] / 34))
			local m = (p(i, k) + p(i + 1, k + 1)) / 2 - v3(0, 20, 0)
			Carve.face(
				b,
				b:vert(p(i, k), col),
				b:vert(p(i, k + 1), col),
				b:vert(p(i + 1, k + 1), col),
				b:vert(p(i + 1, k), col),
				m
			)
		end
	end
	for i = 0, 3 do
		local a = i / 4 * pi * 2 + pi / 4
		b:tube({ v3(cos(a) * 3, 3.6, sin(a) * 3), v3(cos(a) * 1.9, -3, sin(a) * 1.9) }, 0.09, 4, c(120, 80, 60))
	end
	b:box(v3(4, 2.8, 4), 0.4, cf(0, -4, 0), c(176, 120, 76))
	b:box(v3(4.4, 0.6, 4.4), 0.2, cf(0, -2.6, 0), c(214, 160, 100))
	g:lathe({ v2(0.9, 0), v2(1, 1), v2(0, 3) }, 8, cf(0, 0.2, 0), WHITE)
	return b, g
end

-- ---------------------------------------------------------------- the sleeper
-- He lies on his side and looks at the road. x along his body (head at +x), y up, -z toward the bus.
function Valley.sleeper(): { [string]: B }
	local out: { [string]: B } = {}
	local fur, light, dark = c(150, 100, 78), c(226, 180, 138), c(92, 60, 62)
	-- a pillow of two hills
	local pillow = Mesh.new()
	Carve.cushion(pillow, v3(150, 54, 108), cf(150, 16, 6) * ang(0, 0, 0.05), c(250, 232, 204), 3, 28)
	for i = 0, 30 do
		local a = i / 31 * pi * 2
		pillow:box(
			v3(6, 1.6, 1.6),
			0.03,
			cf(150 + cos(a) * 71, 18, 6 + sin(a) * 50) * ang(0, -a + pi / 2, 0),
			c(214, 110, 88)
		)
	end
	pillow:shade({ low = 0.66, high = 1.04, tint = c(190, 110, 120) })
	out.pillow = pillow
	local head = Mesh.new()
	head:blob(v3(84, 76, 72), 3, cf(0, 0, 0), fur)
	for i = 0, 40 do
		-- tufts at the cheek and the forehead
		local a = i * 2.4
		local r = 0.55 + (i % 7) * 0.06
		head:blob(
			v3(18, 15, 14),
			1,
			cf(cos(a) * 40 * r, sin(a) * 36 * r, -20 + r * 8 - (1 - r) * 20),
			tone(fur, 0.9 + (i % 4) * 0.06)
		)
	end
	head:blob(v3(44, 34, 40), 3, cf(-2, -12, -30), light)
	head:blob(v3(17, 12, 10), 2, cf(-2, -3, -50), dark)
	head:blob(v3(5, 3, 3), 1, cf(-5, -0.5, -54), c(236, 220, 226))
	-- the mouth: asleep and pleased about something
	head:tube(
		Mesh.curve(
			{ v3(-17, -17, -45), v3(-10, -22, -48.5), v3(-2, -18, -50.5), v3(6, -22, -48.5), v3(13, -17, -45) },
			6
		),
		0.95,
		6,
		dark
	)
	for _, s in { -1, 1 } do
		head:blob(v3(30, 30, 14), 2, cf(s * 32, 33, 4), fur)
		head:blob(v3(19, 19, 9), 2, cf(s * 32, 33, -2.5), c(232, 160, 136))
		head:blob(v3(16, 10, 5), 2, cf(s * 26, -10, -26) * ang(0, -s * 0.6, 0), c(232, 132, 108))
		head:tube(
			Mesh.curve({ v3(s * 9, 21, -34), v3(s * 17, 24.5, -32), v3(s * 26, 21, -28) }, 4),
			1.7,
			6,
			tone(fur, 0.6)
		)
	end
	head:shade({ low = 0.74, high = 1.08, grain = 0.03, tint = c(130, 70, 110) })
	out.head = head
	-- eyes that are shut, and one that looks
	local lids = Mesh.new()
	for _, s in { -1, 1 } do
		lids:blob(v3(17, 13, 8), 2, cf(s * 17, 9, -31.5) * ang(0, -s * 0.45, 0), tone(fur, 1.08))
		lids:tube(
			Mesh.curve({ v3(s * 9, 7, -36.6), v3(s * 17, 3.2, -36.8), v3(s * 25.5, 7.4, -31.5) }, 6),
			0.95,
			6,
			dark
		)
		for i = 0, 2 do
			local x = s * (13 + i * 4.6)
			lids:tube({ v3(x, 4, -36.6 + i * 1.2), v3(x + s * 1.6, 0.4, -38.4 + i * 1.2) }, 0.6, 5, dark)
		end
	end
	out.lids = lids
	local eye = Mesh.new()
	eye:blob(v3(17, 15, 8), 2, cf(-17, 8.6, -33) * ang(0, 0.45, 0), c(255, 246, 226))
	eye:blob(v3(9.6, 10.6, 5), 2, cf(-17.6, 7.6, -36.4) * ang(0, 0.45, 0), c(120, 74, 42))
	eye:blob(v3(6, 7, 3), 2, cf(-17.8, 7.4, -38.2) * ang(0, 0.45, 0), c(40, 26, 36))
	eye:blob(v3(2.4, 2.6, 1.4), 1, cf(-16, 9.6, -39.6), WHITE)
	out.eye = eye
	-- a nightcap that hangs down
	local cap = Mesh.new()
	local path = Mesh.curve({ v3(6, 30, 4), v3(14, 52, 8), v3(34, 66, 4), v3(56, 56, -8), v3(62, 34, -18) }, 5)
	local wool = { c(94, 128, 168), c(246, 228, 196) }
	local colors = {}
	for i = 1, #path do
		colors[i] = wool[(i // 2) % 2 + 1]
	end
	cap:tube(path, function(t)
		return 34 * (1 - t) ^ 1.1 + 3
	end, 18, colors)
	local rim = {}
	for i = 0, 24 do
		local a = i / 24 * pi * 2
		rim[i + 1] = cf(5, 28, 3) * ang(0.05, 0, -0.35) * v3(cos(a) * 34, 0, sin(a) * 33)
	end
	cap:tube(rim, 5.4, 8, c(246, 228, 196))
	cap:blob(Vector3.one * 17, 2, cf(63, 27, -19), c(238, 176, 74), Mesh.rough(0.1, 4, 2))
	cap:shade({ low = 0.75, high = 1.05 })
	out.cap = cap
	-- the quilt: the same cloth as the fields. A long hill with a shoulder, a hip and two feet
	local quilt = Mesh.new()
	local function top(x: number, z: number): number
		local t = (x + 260) / 340 -- 0 feet, 1 neck
		local spine = 24 + 46 * math.exp(-((t - 0.86) / 0.2) ^ 2) + 34 * math.exp(-((t - 0.46) / 0.2) ^ 2)
		if t < 0.16 then
			spine += 16 * math.exp(-((t - 0.05) / 0.06) ^ 2)
		end
		local w = 56 + 14 * sin(t * 7)
		local r = clamp(math.abs(z) / w, 0, 1)
		return spine * cos(r * pi / 2) ^ 0.7 + noise(x * 0.03, z * 0.04, 3) * 4
	end
	local nx, nz = 17, 7
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local col = CLOTH[(i * 3 + j * 5 + (i * j) % 3) % 8 + 1]
			local ids: { { number } } = {}
			local n = 5
			for q = 0, n do
				ids[q] = {}
				for w = 0, n do
					local x, z = -266 + (i + q / n) / nx * 352, ((j + w / n) / nz - 0.5) * 142
					local puff = (sin(q / n * pi) * sin(w / n * pi)) ^ 0.5
					ids[q][w] = quilt:vert(v3(x, top(x, z) + puff * 3.4, z), tone(col, 0.6 + 0.44 * puff))
				end
			end
			for q = 0, n - 1 do
				for w = 0, n - 1 do
					Carve.face(quilt, ids[q][w], ids[q][w + 1], ids[q + 1][w + 1], ids[q + 1][w], v3(0, 1, 0))
				end
			end
			for w = 0, 2 do
				local x = -266 + (i + 0.06) / nx * 352
				local z = ((j + (w + 0.5) / 3) / nz - 0.5) * 142
				quilt:box(v3(1.1, 1.1, 4.4), 0.03, cf(x, top(x, z) + 1.6, z), THREAD)
			end
		end
	end
	out.quilt = quilt
	-- the turned-over edge of the quilt under his chin, and the paw that holds it
	local hem = Mesh.new()
	local line = {}
	for i = 0, 16 do
		local z = (i / 16 - 0.5) * 128
		line[i + 1] = v3(84 - math.abs(z) * 0.05, top(82, z) + 4, z)
	end
	hem:tube(line, 9, 10, c(252, 236, 208))
	hem:shade({ low = 0.7, high = 1.04, tint = c(190, 110, 120) })
	out.hem = hem
	local paw = Mesh.new()
	paw:tube(Mesh.curve({ v3(-30, 20, 14), v3(-14, 16, 2), v3(0, 0, 0) }, 5), function(t)
		return 17 - t * 2
	end, 12, fur)
	paw:blob(v3(36, 30, 30), 2, cf(2, -2, -2), fur)
	for i = 0, 3 do
		paw:blob(v3(11, 15, 13), 2, cf(-12 + i * 9, -13, -9), tone(fur, 1.08))
		paw:blob(v3(3.6, 5, 4), 1, cf(-12 + i * 9, -18.6, -14), dark)
	end
	paw:shade({ low = 0.76, high = 1.08, tint = c(130, 70, 110) })
	out.paw = paw
	return out
end

return Valley
