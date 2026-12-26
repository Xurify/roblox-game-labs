--!strict
--!native
--[[ Ground: the pictures of grass and of worn stone, nearly white, so that the colour of the mesh shows. They repeat without a
seam. No engine in here: Road/Kit/Weave bakes them.

  Ground.grass(n, rest) -> buffer, one f32 a point: how bright it is      rest() is called now and then, the work may pause there
  Ground.stone(n, rest) -> the same ]]
local Ground = {}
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
