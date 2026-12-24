--!strict
--!native
--[[ ShelterGreen: what grows at the first stop, the one cloud that rains on it, and light that is painted on.
  Green.turf() -> Content            short grass, painted once, repeats without a seam
  Green.mat(kind) -> Builder         a patch of short grass, about 7 studs wide
  Green.high(kind) -> Builder        a clump of high grass: 1 with plumes, 2 with flowers, 3 plain
  Green.pebbles(kind) -> Builder     for the edge of the water
  Green.cloud() -> Builder
  Green.moonlit(b, low, high)        colours a shape as the moon would light it. For far things made of Neon, which
                                     take no light from the engine ]]
local Road = script.Parent.Parent.Road
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Paint = require(Road.Kit.Paint)

local Green = {}
local v3, v2, cf = Vector3.new, Vector2.new, CFrame.new
local sin, cos, pi, floor = math.sin, math.cos, math.pi, math.floor
local c = Color3.fromRGB

-- ---------------------------------------------------------------- the picture
local SIZE = 512
local turf: Content? = nil
function Green.turf(): Content?
	if turf then
		return turf
	end
	local lay = buffer.create(SIZE * SIZE * 4)
	for i = 0, SIZE * SIZE - 1 do
		buffer.writef32(lay, i * 4, 0.6)
	end
	local rng = Random.new(12)
	local clock = os.clock()
	for n = 1, 5600 do
		local x, y = rng:NextNumber(0, SIZE), rng:NextNumber(0, SIZE)
		-- neighbours lie the same way, like hair
		local u, v = x / SIZE * 2 * pi, y / SIZE * 2 * pi
		local a = sin(u + cos(v * 2)) * 1.5 + cos(v + sin(u * 2)) * 1.3 + rng:NextNumber(-0.7, 0.7)
		local long, wide = rng:NextNumber(13, 34), rng:NextNumber(1, 2.4)
		local tone = 0.62 + (n / 5600) * 0.2 + rng:NextNumber(-0.12, 0.16)
		local bend = rng:NextNumber(-0.03, 0.03)
		for s = 0, floor(long) do
			local t = s / long
			x += cos(a)
			y += sin(a)
			a += bend
			local w = wide * (1 - t) ^ 0.7
			local col = tone * (0.7 + t * 0.42)
			for o = -2, 2 do
				local k = math.clamp(w - math.abs(o) + 0.5, 0, 1)
				if k > 0 then
					local px, py = floor(x - sin(a) * o) % SIZE, floor(y + cos(a) * o) % SIZE
					local at = (py * SIZE + px) * 4
					buffer.writef32(lay, at, buffer.readf32(lay, at) * (1 - k * 0.85) + col * k * 0.85)
				end
			end
		end
		if n % 60 == 0 and os.clock() - clock > 0.004 then
			task.wait()
			clock = os.clock()
		end
	end
	turf = Paint.image(SIZE, SIZE, function(x, y)
		local k = buffer.readf32(lay, (floor(y) * SIZE + floor(x)) * 4)
		return k * (0.9 + k * 0.14), k * 1.02, k * (1.12 - k * 0.2), 1
	end)
	return turf
end

-- ---------------------------------------------------------------- light that is painted on
local MOON = v3(-0.62, 0.42, -0.8).Unit
function Green.moonlit(b: Mesh.Builder, low: Color3, high: Color3, from: Vector3?)
	local normal = table.create(#b.p, Vector3.zero)
	for i = 1, #b.f, 3 do
		local p, q, r = b.f[i], b.f[i + 1], b.f[i + 2]
		local n = (b.p[q] - b.p[p]):Cross(b.p[r] - b.p[p])
		if n.Magnitude > 1e-6 then
			for _, v in { p, q, r } do
				normal[v] += n.Unit
			end
		end
	end
	local dir = from or MOON
	for i, col in b.c do
		local n = if normal[i].Magnitude > 1e-4 then normal[i].Unit else Vector3.yAxis
		local k = math.clamp(n:Dot(dir) * 0.62 + 0.38, 0, 1) ^ 1.3
		local l = low:Lerp(high, k)
		-- Neon makes every colour louder: it gets half of the colour and three quarters of the light
		local red, green, blue = col.R * l.R, col.G * l.G, col.B * l.B
		local grey = red * 0.3 + green * 0.55 + blue * 0.15
		b.c[i] = Color3.new(
			(grey + (red - grey) * 0.52) * 0.8,
			(grey + (green - grey) * 0.52) * 0.8,
			(grey + (blue - grey) * 0.52) * 0.8
		)
	end
end

-- ---------------------------------------------------------------- what grows
-- a blade with two sides that bends; for clumps you walk past
local function blade(
	b: Mesh.Builder,
	foot: Vector3,
	a: number,
	tall: number,
	bend: number,
	wide: number,
	low: Color3,
	high: Color3
)
	local out, side = v3(cos(a), 0, sin(a)), v3(-sin(a), 0, cos(a))
	local ids = {}
	for i = 0, 3 do
		local t = i / 3
		local p = foot + out * bend * t * t + v3(0, tall * (t - 0.12 * t * t * bend), 0)
		local col = low:Lerp(high, t ^ 1.3)
		local w = side * wide * (1 - t) * (0.6 + t * 0.6)
		if i == 3 then
			ids[i] = { b:vert(p, col) }
		else
			ids[i] = { b:vert(p - w, col), b:vert(p + w, col) }
		end
	end
	for i = 0, 1 do
		local p, q = ids[i], ids[i + 1]
		b:quad(p[1], p[2], q[2], q[1])
		b:quad(p[2], p[1], q[1], q[2])
	end
	b:tri(ids[2][1], ids[2][2], ids[3][1])
	b:tri(ids[2][2], ids[2][1], ids[3][1])
end

local LOW, HIGH = c(20, 52, 64), { c(110, 164, 128), c(134, 178, 140), c(92, 150, 132) }
function Green.high(kind: number): Mesh.Builder
	local b = Mesh.new()
	local rng = Random.new(kind * 11)
	for i = 1, 30 do
		local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber() ^ 0.6 * 1.5
		local tall = rng:NextNumber(2, 3.6) * (if kind == 3 then 0.62 else 1)
		blade(
			b,
			v3(cos(a) * r, -0.05, sin(a) * r),
			a + rng:NextNumber(-0.9, 0.9),
			tall,
			rng:NextNumber(0.4, 1.5),
			0.1,
			LOW,
			HIGH[i % 3 + 1]
		)
	end
	if kind == 1 then
		-- feathery plumes that take the light
		for _ = 1, 5 do
			local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber(0, 0.9)
			local tall = rng:NextNumber(3.6, 5)
			local foot = v3(cos(a) * r, 0, sin(a) * r)
			local top = foot + v3(cos(a) * 1.1, tall, sin(a) * 1.1)
			local path = Mesh.curve({ foot, foot:Lerp(top, 0.6) + v3(0, tall * 0.1, 0), top }, 3)
			b:tube(path, 0.03, 3, c(130, 132, 104))
			local dir = (top - path[#path - 1]).Unit
			for k = 0, 15 do
				local t = k / 15
				local long = 0.3 + sin((0.15 + t * 0.8) * pi) * 0.42
				blade(
					b,
					top - dir * (1.5 - t * 1.5),
					a + k * 2.4,
					long * 1.2,
					long * (0.75 - t * 0.5),
					0.1,
					c(120, 84, 96),
					if k % 3 == 0 then c(246, 214, 176) else c(208, 164, 142)
				)
			end
		end
	elseif kind == 2 then
		-- wild carrot: flat heads of tiny flowers
		for _ = 1, 4 do
			local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber(0.2, 1.3)
			local foot = v3(cos(a) * r, 0, sin(a) * r)
			local top = foot + v3(cos(a) * 0.5, rng:NextNumber(2.2, 3.5), sin(a) * 0.5)
			b:tube({ foot, top }, 0.03, 3, c(78, 124, 104))
			local size = rng:NextNumber(0.34, 0.56)
			for k = 0, 9 do
				local q = k * 2.4
				local w = size * math.sqrt(k / 9)
				local at = top + v3(cos(q) * w, 0.28 - w * w * 0.3, sin(q) * w)
				b:tube({ top, at }, 0.014, 3, c(110, 150, 116))
				b:lathe(
					{ v2(0.1, 0), v2(0.13, 0.05), v2(0, 0.1) },
					5,
					cf(at),
					if k % 4 == 0 then c(196, 170, 196) else c(222, 214, 206)
				)
			end
		end
	end
	return b
end

function Green.mat(kind: number): Mesh.Builder
	local b = Mesh.new()
	local rng = Random.new(kind * 7 + 3)
	local ROOT = c(38, 80, 82)
	local TIPS = { c(118, 176, 130), c(92, 152, 124), c(146, 192, 138), c(80, 138, 128) }
	for i = 1, 420 do
		local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber() ^ 0.62 * 3.6
		local foot = v3(cos(a) * r, 0, sin(a) * r)
		-- in small tufts, higher in the middle of each
		local tuft = math.noise(foot.X * 0.9, foot.Z * 0.9, kind * 3.3)
		local tall = (0.4 + math.max(tuft, -0.3) * 0.8) * rng:NextNumber(0.7, 1.25)
		local q = rng:NextNumber(0, 2 * pi)
		local out, side = v3(cos(q), 0, sin(q)), v3(-sin(q), 0, cos(q))
		local wide = rng:NextNumber(0.03, 0.062)
		local tip = TIPS[i % 4 + 1]
		Carve.tri(
			b,
			b:vert(foot - side * wide - v3(0, 0.03, 0), ROOT),
			b:vert(foot + side * wide - v3(0, 0.03, 0), ROOT),
			b:vert(foot + out * tall * rng:NextNumber(0.5, 0.95) + v3(0, tall, 0), tip),
			Vector3.yAxis
		)
	end
	if kind == 2 then
		for _ = 1, 6 do
			local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber(0.4, 3)
			local at = v3(cos(a) * r, rng:NextNumber(0.4, 0.7), sin(a) * r)
			b:tube({ v3(at.X, 0, at.Z), at }, 0.02, 3, TIPS[1])
			b:lathe({ v2(0.03, 0), v2(0.1, 0.08), v2(0.05, 0.22), v2(0, 0.25) }, 5, cf(at), c(236, 206, 214))
		end
	end
	return b
end

function Green.pebbles(kind: number): Mesh.Builder
	local b = Mesh.new()
	local rng = Random.new(kind * 5)
	for i = 1, 6 do
		local r = rng:NextNumber(0.2, 0.66)
		b:blob(
			v3(r * 1.3, r * 0.4, r),
			1,
			cf(rng:NextNumber(-1.3, 1.3), r * 0.08, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(0, i, 0),
			({ c(104, 104, 128), c(136, 120, 122), c(78, 84, 114) })[i % 3 + 1],
			Mesh.rough(0.1, 1.6, i + kind)
		)
	end
	b:shade({ low = 0.66, high = 1.06, grain = 0.06, tint = c(27, 42, 92) })
	return b
end

-- ---------------------------------------------------------------- the cloud. It rains only here
function Green.cloud(): Mesh.Builder
	local b = Mesh.new()
	for i, q in
		{
			{ 0, 5, 0, 34, 20 },
			{ -16, 2, -10, 24, 14 },
			{ -14, 3, 14, 26, 15 },
			{ 16, 4, -14, 28, 17 },
			{ 18, 2, 12, 26, 15 },
			{ 2, 13, -4, 24, 17 },
			{ -4, 1, -28, 24, 13 },
			{ 6, 1, 30, 25, 13 },
			{ 32, 0, -2, 22, 12 },
			{ 12, 0, -36, 18, 10 },
			{ -6, 0, 42, 17, 9 },
			{ 9, 11, 14, 20, 14 },
			{ 28, 1, 26, 17, 9 },
			{ 30, 0, -26, 18, 10 },
		}
	do
		b:blob(
			v3(q[4], q[5], q[4]),
			if q[4] > 23 then 3 else 2,
			cf(q[1], q[2], q[3]) * CFrame.Angles(0, i, 0),
			c(214, 218, 246),
			Mesh.rough(0.05, 2.6, i)
		)
	end
	-- flat below, as rain clouds are
	Carve.warp(b, function(p)
		return if p.Y < 0 then v3(p.X, p.Y * 0.35 + sin(p.X * 0.35) * cos(p.Z * 0.3) * 0.5, p.Z) else p
	end)
	Green.moonlit(b, Color3.new(0.3, 0.31, 0.5), Color3.new(0.72, 0.76, 0.98))
	return b
end

return Green
