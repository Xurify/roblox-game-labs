--!strict
--!native
--[[ Ground: the pictures of grass and of worn stone, nearly white, so that the colour of the mesh shows. They repeat without a
seam. No engine in here: Road/Kit/Weave bakes them.

  Ground.grass(n, rest) -> buffer, one f32 a point: how bright it is      rest() is called now and then, the work may pause there
  Ground.meadow(n, rest) -> the same; Weave.FIELD studs wide, x runs across the road
  Ground.lane(n, rest) -> the same; the whole width of a road (x) and Ground.LONG studs of it (y)
  Ground.setts(n, rest) -> the same; large quiet paving stones, 16 studs wide
  Ground.stone(n, rest) -> the same ]]
local Ground = {}
-- the green of flat ground beside the road and at the stops: one number, or one sees a line where the land of a stop begins
Ground.LAWN = { 158, 184, 80 }
local pi2 = math.pi * 2
local noise, sin, cos, clamp, floor = math.noise, math.sin, math.cos, math.clamp, math.floor

-- noise on a ring in both directions, so that the edges fit
local function round(x: number, y: number, f: number, z: number): number
	local a, b = x * pi2, y * pi2
	return noise(cos(a) * f + sin(b) * f * 0.7, sin(a) * f + z, cos(b) * f)
end
Ground.round = round

-- tufts of short blades laid over each other: dark at the root, light at the tip. What lies on top is drawn last
Ground.TUFTS = 2600 -- on 512 x 512
function Ground.grass(n: number, rest: (() -> ())?): buffer
	local out = buffer.create(n * n * 4)
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			buffer.writef32(out, (y * n + x) * 4, 0.76 + 0.1 * round(x / n, y / n, 0.9, 3))
		end
		if rest then
			rest()
		end
	end
	local rng = 7
	local function r(a: number, b: number): number
		rng = (rng * 16807) % 2147483647
		return a + (b - a) * (rng / 2147483647)
	end
	local s = n / 512
	for i = 1, floor(Ground.TUFTS) do
		local x, y, lean = r(0, n), r(0, n), r(0, pi2)
		-- whole patches of the meadow are lighter or darker: that is what one sees from far away
		local tone = 0.92 + 0.06 * round(x / n, y / n, 0.9, 3) + 0.1 * round(x / n, y / n, 3.4, 7) + r(-0.06, 0.06)
		for _ = 1, 6 do
			local a = lean + r(-0.75, 0.75)
			local long, wide, bend = r(15, 30) * s, r(1.5, 2.5) * s, r(-0.022, 0.022) / s
			local px, py, k = x + r(-6, 6) * s, y + r(-6, 6) * s, tone + r(-0.06, 0.06)
			for step = 0, floor(long * 1.3) do
				local t = step / (long * 1.3)
				local c, d = cos(a), sin(a)
				local half = wide * (1 - t) ^ 0.7
				local shade = k * (0.8 + 0.3 * t)
				for q = -floor(half + 0.5), floor(half + 0.5) do
					local cover = clamp(half + 0.6 - math.abs(q), 0, 1)
					local at = (floor(px - d * q) % n + floor(py + c * q) % n * n) * 4
					local was = buffer.readf32(out, at)
					-- one side of the blade lies in the light
					buffer.writef32(out, at, was + (shade * (1 + 0.04 * q / (half + 0.5)) - was) * cover)
				end
				px, py, a = px + c * 0.77, py + d * 0.77, a + bend
			end
		end
		if rest and i % 24 == 0 then
			rest()
		end
	end
	return out
end

-- One calm green that gets a little lighter and darker without an edge anywhere, and thousands of short faint blades in it, each
-- its own way (tufts of five looked like the tracks of birds). Patches with an edge looked like camouflage or like the shadow of nothing, and long strokes that all lie one
-- way like a blurred photograph (seen in Roblox, 26 December 2026)
Ground.FLECKS = 11000 -- on 1024 x 1024
function Ground.meadow(n: number, rest: (() -> ())?): buffer
	local out = buffer.create(n * n * 4)
	local rng = 11
	local function r(a: number, b: number): number
		rng = (rng * 16807) % 2147483647
		return a + (b - a) * (rng / 2147483647)
	end
	local s = n / 1024
	local function soft(x: number, y: number): number
		return 0.9 + 0.035 * round(x / n, y / n, 0.9, 5) + 0.02 * round(x / n, y / n, 2.6, 9)
	end
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			buffer.writef32(out, (y * n + x) * 4, soft(x, y))
		end
		if rest then
			rest()
		end
	end
	for i = 1, Ground.FLECKS do
		local x, y, a = r(0, n), r(0, n), r(0, pi2)
		local long, half = r(5, 11) * s, r(0.8, 1.3) * s
		local k = soft(x, y) + (if i % 2 == 0 then r(-0.06, -0.03) else r(0.03, 0.055))
		local c, d = cos(a), sin(a)
		for step = 0, math.ceil(long) do
			local w = half * (1 - step / math.ceil(long)) ^ 0.6
			for e = -floor(w + 1), floor(w + 1) do
				local cover = clamp(w + 0.5 - math.abs(e), 0, 1) * 0.85
				if cover > 0 then
					local at = (floor(x + c * step - d * e) % n + floor(y + d * step + c * e) % n * n) * 4
					local was = buffer.readf32(out, at)
					buffer.writef32(out, at, was + (k - was) * cover)
				end
			end
		end
		if rest and i % 250 == 0 then
			rest()
		end
	end
	return out
end

-- An old smooth road: two worn tracks where the wheels run, a darker border.
-- Everything is a flat tone with a torn edge, and all strokes run the way the bus goes
Ground.WIDE, Ground.LONG = 26, 64 -- studs in the picture
Ground.TRACK = 7 -- the wheels, studs from the middle
function Ground.lane(n: number, rest: (() -> ())?): buffer
	local out = buffer.create(n * n * 4)
	local rng = 23
	local function r(a: number, b: number): number
		rng = (rng * 16807) % 2147483647
		return a + (b - a) * (rng / 2147483647)
	end
	local X, Z = n / Ground.WIDE, n / Ground.LONG -- points in a stud
	-- a line that wanders and comes back to where it began
	local function wander(z: number, f: number, k: number): number
		local a = z / n * pi2
		return noise(cos(a) * f + k, sin(a) * f, k * 1.7)
	end
	local function level(x: number, z: number): number
		local s = x / X - Ground.WIDE / 2
		local side = if s < 0 then 1 else 2
		local far = math.abs(s)
		if far > 11.7 + wander(z, 2.2, side) * 1.1 then
			return 0.83
		end
		local a = z / n * pi2
		local patch = noise(s * 0.16 + cos(a) * 1.5, sin(a) * 1.5, 4.4)
		if math.abs(far - Ground.TRACK + wander(z, 1.4, side + 4) * 1.2) < 1.55 + wander(z, 3, side + 8) * 1.1 then
			return if patch < -0.36 then 0.92 else 0.965
		end
		return if patch > 0.2 then 0.93 elseif patch < -0.24 then 0.875 else 0.905
	end
	local wide = math.max(1, floor(0.1 * X + 0.5))
	for x0 = 0, n - 1, wide do
		local shift = r(-0.22, 0.22) * Z
		for z = 0, n - 1 do
			local v = level(x0 + wide / 2, (z + shift) % n)
			for x = x0, math.min(n - 1, x0 + wide - 1) do
				buffer.writef32(out, (z * n + x) * 4, v)
			end
		end
		if rest then
			rest()
		end
	end
	local function blend(x: number, z: number, v: number, cover: number)
		if x < 0 or x >= n or cover <= 0 then
			return
		end
		local at = (z % n * n + x) * 4
		local was = buffer.readf32(out, at)
		buffer.writef32(out, at, was + (v - was) * math.min(cover, 1))
	end
	-- strokes of the brush
	for i = 1, 300 do
		local x, z = r(0.03, 0.97) * n, floor(r(0, n))
		local long, half = r(1, 4) * Z, r(0.04, 0.085) * X
		local v = level(x, z) + (if i % 2 == 0 then 0.03 else -0.03)
		for q = 0, floor(long) do
			local w = half * math.min(1, (1 - math.abs(q / long * 2 - 1)) * 3 + 0.2)
			for k = -floor(w + 1), floor(w + 1) do
				blend(floor(x) + k, z + q, v, w + 0.5 - math.abs(k))
			end
		end
		if rest and i % 40 == 0 then
			rest()
		end
	end
	return out
end

-- Large paving stones in rows across the road, each one flat tone, the gaps only a little darker. No outline, no shine: 14 small
-- ones with black gaps were a flicker, and their arcs met in a fold along the middle of the road
function Ground.setts(n: number, rest: (() -> ())?): buffer
	local out = buffer.create(n * n * 4)
	local ROWS = 8
	local TONES = { 0.88, 0.925, 0.925, 0.97 }
	local rng = 5
	local function r(a: number, b: number): number
		rng = (rng * 16807) % 2147483647
		return a + (b - a) * (rng / 2147483647)
	end
	local high = n / ROWS
	for row = 0, ROWS - 1 do
		-- six stones of different widths, and where the first one begins
		local cuts, sum = {}, 0
		for i = 1, 6 do
			cuts[i] = r(0.8, 1.25)
			sum += cuts[i]
		end
		local from = r(0, 1)
		local tones = {}
		for i = 1, 6 do
			tones[i] = TONES[floor(r(1, 4.999))] + r(-0.008, 0.008)
		end
		for y = floor(row * high), floor((row + 1) * high) - 1 do
			for x = 0, n - 1 do
				local at, i = (x / n + from) % 1 * sum, 1
				while i < 6 and at > cuts[i] do
					at -= cuts[i]
					i += 1
				end
				local w = cuts[i] / sum * n / 2
				local dx = math.abs(at / sum * n - w) - w + 0.032 * n / 4 + 0.018 * n
				local dy = math.abs(y + 0.5 - (row + 0.5) * high) - high / 2 + 0.032 * n / 4 + 0.018 * n
				local d = math.sqrt(math.max(dx, 0) ^ 2 + math.max(dy, 0) ^ 2)
					+ math.min(math.max(dx, dy), 0)
					- 0.018 * n
				d += noise(x / n * 24, y / n * 24, row + i) * n * 0.003
				buffer.writef32(out, (y * n + x) * 4, 0.8 + (tones[i] - 0.8) * clamp(0.5 - d, 0, 1))
			end
			if rest then
				rest()
			end
		end
	end
	return out
end

-- a slab that many feet have walked over: soft patches, no pattern
function Ground.stone(n: number, rest: (() -> ())?): buffer
	local out = buffer.create(n * n * 4)
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local u, v = x / n, y / n
			local k = 0.93 + 0.1 * round(u, v, 1.3, 2) + 0.07 * round(u, v, 4, 9)
			k += 0.04 * round(u, v, 11, 5)
			buffer.writef32(out, (y * n + x) * 4, k)
		end
		if rest then
			rest()
		end
	end
	return out
end

return Ground
