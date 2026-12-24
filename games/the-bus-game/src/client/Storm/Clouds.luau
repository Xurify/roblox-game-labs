--!strict
--!native
-- Clouds: the wall behind the bus, the ceiling that creeps over it, the light inside, the bolts. Clay clouds, not smoke.
local Road = script.Parent.Parent.Road
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Paint = require(Road.Kit.Paint)

local Clouds = {}
local v3 = Vector3.new
local c = Color3.fromRGB
local pi, sin, cos, clamp, noise = math.pi, math.sin, math.cos, math.clamp, math.noise
local WHITE = Color3.new(1, 1, 1)
type B = Carve.Builder

-- round heaps side by side, 0 in the creases and 1 on top: the shape of every cloud that means business
local function heaps(x: number, y: number, size: number, seed: number): number
	local gx, gy = x / size, y / size
	local ix, iy = math.floor(gx), math.floor(gy)
	local best = 1
	for i = ix - 1, ix + 1 do
		for j = iy - 1, iy + 1 do
			local px = gx - i - 0.5 - noise(i * 1.73 + 0.31, j * 2.37 + 0.17, seed) * 0.9
			local py = gy - j - 0.5 - noise(i * 2.91 + 0.53, j * 1.37 + 0.29, seed + 4.1) * 0.9
			best = math.min(best, (px * px + py * py) * 1.5)
		end
	end
	return math.sqrt(1 - best)
end

-- one heap that stands out of the skin: light from the evening on top, night below
local function heap(b: B, at: Vector3, size: number, dark: Color3, light: Color3, seed: number)
	local from = #b.p + 1
	b:blob(v3(size * 2.1, size * 1.7, size * 1.9), 2, CFrame.new(at), WHITE, Mesh.rough(0.05, 1.5, seed))
	for i = from, #b.p do
		local d = (b.p[i] - at) / size
		local k = clamp(0.34 + d.Y * 0.62 - d.Z * 0.16, 0, 1)
		b.c[i] = dark:Lerp(light, k * k * (3 - 2 * k))
	end
end

-- A piece of the wall, 330 wide and 340 high, leaning over like a wave that is about to break. Its foot is at y = 0, the bus
-- is toward -z. One skin with heaps on heaps, not a pile of balls: that one looked like boulders.
-- 13,700 triangles: the engine refused 17,000 ("Normal count above limit")
-- `rest` is called now and then, so that nobody has to wait for a cloud
function Clouds.wall(seed: number, rest: (() -> ())?): B
	local b = Mesh.new()
	local back = Mesh.curve({
		v3(0, -44, 6),
		v3(0, 30, 34),
		v3(0, 105, 46),
		v3(0, 175, 30),
		v3(0, 232, -14),
		v3(0, 278, -66),
		v3(0, 312, -84),
		v3(0, 336, -52),
		v3(0, 338, 10),
	}, 9)
	local COLS, WIDE = 64, 340
	-- below hangs the rain, a light curtain; above it the belly, which is the darkest; the top still has the sun
	local rain, belly, crest = c(112, 118, 138), c(66, 68, 88), c(112, 106, 130)
	local low, middle, top = c(124, 130, 150), c(146, 148, 170), c(206, 184, 190)
	local function dark(t: number): Color3
		return if t < 0.22
			then rain:Lerp(belly, t / 0.22)
			elseif t < 0.6 then belly:Lerp(c(82, 80, 104), (t - 0.22) / 0.38)
			else c(82, 80, 104):Lerp(crest, (t - 0.6) / 0.4)
	end
	local function light(t: number): Color3
		return if t < 0.5 then low:Lerp(middle, t * 2) else middle:Lerp(top, (t * 2 - 1) ^ 0.8)
	end
	local rows: { { number } } = {}
	local s = 0
	for i, p in back do
		if rest and i % 8 == 0 then
			rest()
		end
		local a, e = back[math.max(i - 1, 1)], back[math.min(i + 1, #back)]
		local along = (e - a).Unit
		local out = v3(0, along.Z, -along.Y) -- toward the bus
		s += (p - a).Magnitude
		local t = clamp((p.Y + 20) / 340, 0, 1)
		rows[i] = {}
		for j = 0, COLS do
			local u = j / COLS * 2 - 1
			local x = u * WIDE / 2
			local bend = noise(x * 0.012, s * 0.009, seed) * 22
			local one = heaps(x + bend, s, 88, seed)
			local two = heaps(x, s + bend, 40, seed + 11)
			local three = heaps(x + bend * 0.4, s, 18, seed + 23)
			-- the rain below has no heaps
			local dry = clamp((t - 0.05) / 0.2, 0, 1)
			local high = (one * 54 + two * 23 * (0.4 + 0.6 * one) + three * 8 * (0.3 + 0.7 * two)) * dry
			local q = v3(x, p.Y * (1 + noise(x * 0.013, seed * 3.1) * 0.16), p.Z + 84 * math.abs(u) ^ 4) + out * high
			-- in the creases it is night, on the heaps it is still evening
			local lit = clamp(one * 0.42 + two * 0.36 + three * 0.3 - 0.16, 0, 1) ^ 1.25
			rows[i][j] = b:vert(q, dark(t):Lerp(light(t), lit * (0.35 + 0.65 * dry)))
		end
	end
	for i = 1, #rows - 1 do
		for j = 0, COLS - 1 do
			b:quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1])
		end
	end
	-- heaps on the crest and out of the belly, so that the outline is round everywhere
	local rng = Random.new(seed)
	for i = 1, 10 do
		local x = ((i - 0.5) / 10 - 0.5) * WIDE * 0.96 + rng:NextNumber(-9, 9)
		local size = 16 + 26 * rng:NextNumber() ^ 1.4
		heap(
			b,
			v3(x, 326 + rng:NextNumber(-14, 22), -58 + rng:NextNumber(-26, 14) + 84 * math.abs(x / WIDE * 2) ^ 4),
			size,
			c(112, 106, 130),
			top,
			seed + i
		)
	end
	for i = 1, 4 do
		local x = ((i - 0.5) / 4 - 0.5) * WIDE * 0.8 + rng:NextNumber(-14, 14)
		local t = rng:NextNumber(0.42, 0.86)
		local p = back[math.floor(t * (#back - 1)) + 1]
		heap(b, v3(x, p.Y, p.Z - rng:NextNumber(34, 52)), rng:NextNumber(20, 34), dark(t), light(t + 0.12), seed - i)
	end
	b:shade({ low = 0.96, high = 1.04, under = 0.34, grain = 0, tint = c(58, 56, 80) })
	return b
end

-- The same piece as you see it from far away: towers of round heaps with the evening on them, a dark belly, rain below.
-- The skin above looked like a cliff from there, and these look like toys from near: Storm changes one for the other
function Clouds.tower(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local belly, shade, top = c(76, 78, 100), c(124, 118, 146), c(206, 184, 190)
	local function dark(t: number): Color3
		return belly:Lerp(shade, clamp(t, 0, 1))
	end
	local function light(t: number): Color3
		return c(136, 142, 164):Lerp(top, clamp(t * 1.25 - 0.1, 0, 1))
	end
	-- the rain: a smooth veil from the belly down into the ground
	local rows: { { number } } = {}
	for i = 0, 8 do
		rows[i] = {}
		for j = 0, 16 do
			local u = j / 8 - 1
			local y = -44 + i / 8 * 150
			local k = clamp((y + 10) / 96, 0, 1)
			local p = v3(u * 172 + (1 - i / 8) * 26, y, 40 + 70 * math.abs(u) ^ 4 + noise(u * 3, seed) * 14)
			rows[i][j] = b:vert(
				p,
				c(146, 146, 168):Lerp(c(84, 86, 110), k ^ 1.4):Lerp(WHITE, noise(u * 9, seed * 2) * 0.07 * (1 - k))
			)
		end
	end
	for i = 0, 7 do
		for j = 0, 15 do
			b:quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1])
		end
	end
	for i = 0, 3 do
		-- the belly, wide and low
		local x = (i - 1.5) * 88 + rng:NextNumber(-12, 12)
		heap(b, v3(x, 98 + rng:NextNumber(-7, 7), 26), rng:NextNumber(52, 62), dark(0), c(98, 102, 126), seed + i)
	end
	for n = 0, 2 do
		local x = (n - 1) * 112 + rng:NextNumber(-14, 14)
		local high = 262 + rng:NextNumber(-34, 46) + (if n == 1 then 34 else 0)
		for q = 1, 4 do
			-- one on the other, smaller toward the top, leaning over the road
			local t = q / 4
			local size = 66 - 30 * t + rng:NextNumber(-4, 5)
			local at = v3(x + rng:NextNumber(-16, 16), 110 + (high - 110) * t, 34 - 92 * t * t + rng:NextNumber(-8, 8))
			heap(b, at, size, dark(t * 0.8), light(t), seed * 3 + n * 7 + q)
			for w = 1, 2 do
				-- shoulders: to the left and to the right, toward the one who looks
				local a = (w - 1.5) * 2 * rng:NextNumber(0.55, 1.15)
				local p = at + v3(sin(a) * 0.92, rng:NextNumber(0.1, 0.62), -cos(a) * 0.62) * size
				local small = size * rng:NextNumber(0.42, 0.62)
				heap(b, p, small, dark(t * 0.8 + 0.1), light(t + 0.1), seed + n * 5 + q * 2 + w)
			end
		end
	end
	b:shade({ low = 1, high = 1, under = 0.3, grain = 0, tint = c(62, 60, 84) })
	return b
end

-- The ceiling: a sheet of hanging pouches, as before the worst storms. Its front edge is at z = 0, it reaches back to z = 900
function Clouds.lid(): B
	local b = Mesh.new()
	local nx, nz = 64, 44
	local W, L = 1700, 1000
	local rows: { { number } } = {}
	local function bump(x: number, z: number): number
		-- round pouches: the distance to the nearest of a crooked grid of points
		local best = 9
		local gx, gz = x / 86, z / 78
		for i = math.floor(gx) - 1, math.floor(gx) + 1 do
			for j = math.floor(gz) - 1, math.floor(gz) + 1 do
				local px = i + 0.5 + noise(i * 1.7, j * 2.3, 1) * 0.8
				local pz = j + 0.5 + noise(i * 2.9, j * 1.3, 5) * 0.8
				best = math.min(best, (gx - px) ^ 2 + (gz - pz) ^ 2)
			end
		end
		return math.sqrt(math.max(0, 1 - best * 1.7))
	end
	for i = 0, nz do
		rows[i] = {}
		for j = 0, nx do
			local t, u = i / nz, j / nx * 2 - 1
			local x = u * W / 2
			local edge = 46 * noise(x * 0.011, 7.7) + 30 * noise(x * 0.03, 2.2) + 130 * u * u
			local z = t ^ 1.25 * L + edge * (1 - t)
			local p = bump(x, z)
			-- thin and high at the very edge, then low and heavy
			local lip = clamp(t * 9, 0, 1)
			local y = 172 + (1 - lip) * 34 - p * 34 * lip - 26 * u * u + t * 60
			local k = clamp(p * 0.9 + noise(x * 0.02, z * 0.02, 3) * 0.3, 0, 1)
			-- the last light of the evening comes in low from the front and warms its lip from below
			-- it shines by itself, so these are the colours one sees: nothing in here may be brighter than the strip of evening
			local dark = c(78, 72, 96):Lerp(c(52, 52, 72), clamp(t * 6, 0, 1)):Lerp(c(34, 36, 52), t)
			local light = c(150, 130, 142)
				:Lerp(c(120, 108, 130), clamp(t * 11, 0, 1))
				:Lerp(c(88, 84, 108), clamp(t * 5 - 0.35, 0, 1))
				:Lerp(c(58, 60, 80), clamp(t * 1.7 - 0.3, 0, 1))
			rows[i][j] = b:vert(v3(x, y, z), dark:Lerp(light, k))
		end
	end
	for i = 0, nz - 1 do
		for j = 0, nx - 1 do
			Carve.face(b, rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], -Vector3.yAxis)
		end
	end
	local rng = Random.new(4)
	for i = 0, 25 do
		local u = i / 12.5 - 1 + rng:NextNumber(-0.04, 0.04)
		local x = u * W * 0.42
		local z = 46 * noise(x * 0.011, 7.7) + 30 * noise(x * 0.03, 2.2) + 130 * u * u
		local size = 18 + 44 * rng:NextNumber() ^ 2
		heap(
			b,
			v3(x, 206 - size * 0.4 - 26 * u * u, z + size * 0.7 + rng:NextNumber(-22, 14)),
			size,
			c(52, 44, 66),
			c(150, 96, 100),
			i
		)
	end
	return b
end

-- a bolt from y = 0 up to 260, with branches
function Clouds.bolt(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local function run(p: Vector3, dir: Vector3, long: number, r: number, depth: number)
		local n = math.max(3, long // 17)
		local path = { p }
		for i = 1, n do
			p += dir * (long / n) + v3(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * (long / n) * 0.62
			path[i + 1] = p
			if depth < 2 and rng:NextNumber() < 0.34 then
				local out = v3(rng:NextNumber(-1, 1), -0.75, rng:NextNumber(-0.5, 0.5)).Unit
				run(p, out, long * (1 - i / n) * 0.45 + 12, r * 0.5, depth + 1)
			end
		end
		b:tube(path, function(t)
			return r * (1 - t * 0.55)
		end, 5, WHITE)
	end
	run(v3(rng:NextNumber(-20, 20), 260, 0), v3(0, -1, 0), 262, 1.5, 0)
	return b
end

-- What you see in it for a blink: two whirls and a wide mouth. Nobody will believe you
function Clouds.face(): Content?
	return Paint.image(256, 192, function(px: number, py: number)
		local x, y = px / 128 - 1, py / 96 - 1
		local a = 0
		for _, s in { -1, 1 } do
			local ex, ey = (x - s * 0.45) / 0.34, (y + 0.28) / 0.44
			local d = math.sqrt(ex * ex + ey * ey)
			local t = math.atan2(ey, ex * s)
			local arm = math.abs(((t / (2 * pi) + d * 1.7) % 1) - 0.5) * 2
			local on = clamp((arm - 0.46) * 5, 0, 1) * clamp((1 - d) * 5, 0, 1)
			a = math.max(a, on, clamp((0.17 - d) * 12, 0, 1))
		end
		-- the mouth: a long crooked smile
		local bend = 0.42 + 0.2 * (1 - (x / 0.8) ^ 2) + 0.05 * sin(x * 16)
		local thick = 0.085 * math.sqrt(math.max(0, 1 - (x / 0.8) ^ 2))
		a = math.max(a, clamp((thick - math.abs(y - bend)) * 16, 0, 1))
		return 0.92, 0.96, 1, a * 0.95
	end)
end

function Clouds.soft(): Content?
	return Paint.image(128, 128, function(px: number, py: number)
		local x, y = px / 64 - 1, py / 64 - 1
		local d = math.sqrt(x * x + y * y)
		return 1, 1, 1, math.max(0, 1 - d) ^ 2
	end)
end

-- the strip of evening that the storm has not eaten yet: gold on the horizon, coral above it, torn into bands
function Clouds.evening(): Content?
	return Paint.image(256, 96, function(px: number, py: number)
		local x, up = px / 128 - 1, 1 - py / 96
		local bands = noise(x * 2.2, up * 9, 3) * 0.7 + noise(x * 5, up * 21, 8) * 0.35
		local gold, coral, plum = c(255, 204, 104), c(250, 116, 66), c(140, 66, 104)
		local col = gold:Lerp(coral, clamp(up * 2.6 - 0.55 + bands * 0.35, 0, 1))
			:Lerp(plum, clamp(up * 2.4 - 1.25 + bands * 0.4, 0, 1))
		-- lower than the hills it is never seen; its upper edge is cloud and not a line
		local a = clamp((1 - up) * 2.1 - 0.1 + bands * 0.75, 0, 1)
		a *= clamp((1 - math.abs(x)) * 1.7, 0, 1) ^ 1.3 * clamp((1 - up) * 5, 0, 1)
		return col.R, col.G, col.B, a * 0.95
	end)
end

local glow: Content? = nil
function Clouds.glow(): Content?
	glow = glow or Clouds.soft()
	return glow
end

return Clouds
