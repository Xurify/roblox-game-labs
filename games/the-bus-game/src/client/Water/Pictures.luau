--!strict
--!native
-- Pictures of the water, painted in code. All of them repeat at their edges.
local Paint = require(script.Parent.Parent.Road.Kit.Paint)

local Pictures = {}
local N = 256
local floor, sqrt, min, max, abs, sin = math.floor, math.sqrt, math.min, math.max, math.abs, math.sin
local PI = math.pi

-- distances to the nearest and second nearest of cells x cells wandering points
local function cells(count: number, seed: number): (number, number) -> (number, number)
	local rng = Random.new(seed)
	local px: { number }, py: { number } = {}, {}
	for i = 1, count * count do
		px[i], py[i] = rng:NextNumber(), rng:NextNumber()
	end
	return function(x: number, y: number): (number, number)
		local u, v = x * count, y * count
		local i, j = floor(u), floor(v)
		local a, b = 9, 9
		for di = -1, 1 do
			for dj = -1, 1 do
				local ci, cj = i + di, j + dj
				local k = (cj % count) * count + ci % count + 1
				local dx, dy = ci + px[k] - u, cj + py[k] - v
				local d = dx * dx + dy * dy
				if d < a then
					a, b = d, a
				elseif d < b then
					b = d
				end
			end
		end
		return sqrt(a), sqrt(b)
	end
end

local function soft(a: number, b: number, x: number): number
	local t = min(max((x - a) / (b - a), 0), 1)
	return t * t * (3 - 2 * t)
end

-- white lace that drifts on the water: threads between bubbles, only here and there
function Pictures.lace(): Content?
	local small, large, where, gap = cells(13, 3), cells(7, 8), cells(3, 21), cells(10, 33)
	return Paint.image(N, N, function(px: number, py: number)
		local x, y = px / N, py / N
		-- drawn by hand, not by a ruler
		local wx = x + 0.017 * sin(y * PI * 6 + 1) + 0.008 * sin(y * PI * 14 + x * PI * 4)
		local wy = y + 0.017 * sin(x * PI * 6) + 0.008 * sin(x * PI * 12 + y * PI * 6)
		local a, b = small(wx, wy)
		local c, d = large(wx, wy)
		local w = where(x, y)
		local thread = max((1 - soft(0.005, 0.1, b - a)) * 0.75, 1 - soft(0, 0.055, d - c))
		local patch = 1 - soft(0.16, 0.5, w)
		-- no closed net, that would be cracked ice: the threads run out and begin again
		patch *= 1 - soft(0.32, 0.6, (gap(wy, wx)))
		return 1, 1, 1, thread * patch
	end)
end

-- short bright strokes for the way the sun takes over the water
function Pictures.glints(): Content?
	local at = cells(9, 5)
	return Paint.image(N, N, function(px: number, py: number)
		local x, y = px / N, py / N
		local a = at(x * 3 % 1, y * 4 % 1)
		local k = 1 - soft(0.08, 0.3, a)
		local b = at((x * 4 + 0.37) % 1, (y * 5 + 0.2) % 1)
		k = max(k, (1 - soft(0.05, 0.2, b)) * 0.8)
		-- soft at both sides, and a little light between the strokes
		local v = abs(y * 2 - 1)
		return 1, 1, 1, (0.16 + 0.84 * k) * (1 - v * v) ^ 1.8
	end)
end

-- small waves for the light: the slope of a sum of sines that all fit the tile
local WAVES: { { number } } = {}
do
	local rng = Random.new(12)
	for i = 1, 22 do
		local f = 1 + floor(i ^ 1.06)
		local a = rng:NextNumber(-1.1, 1.1)
		WAVES[i] = {
			floor(math.sin(a) * f + 0.5),
			floor(math.cos(a) * f + 0.5),
			rng:NextNumber(0, PI * 2),
			1 / (f + 1.5),
		}
	end
end
function Pictures.slopes(strong: number): Content?
	return Paint.image(N, N, function(px: number, py: number)
		local x, y = px / N * PI * 2, py / N * PI * 2
		local dx, dy = 0, 0
		for _, w in WAVES do
			local q = w[1] * x + w[2] * y + w[3]
			-- sharp crests: the slope of |sin|
			local s = math.cos(q) * (0.6 + 0.4 * sin(q))
			dx += w[1] * w[4] * s
			dy += w[2] * w[4] * s
		end
		dx *= strong
		dy *= strong
		local l = sqrt(dx * dx + dy * dy + 1)
		return 0.5 - dx / l * 0.5, 0.5 + dy / l * 0.5, 0.5 + 0.5 / l, 1
	end)
end

function Pictures.plain(k: number): Content?
	return Paint.image(16, 16, function()
		return k, k, k, 1
	end)
end

-- something very large, seen from above through the water. Its head is at the left
function Pictures.giant(): Content?
	return Paint.image(256, 128, function(px: number, py: number)
		local x, y = px / 256, abs(py / 64 - 1)
		local body = 0.44 * max(sin(PI * min(x / 0.86, 1) ^ 0.62), 0) ^ 0.7
		local d = body - y
		-- two fins, and a tail like a heart
		local fin = x - 0.3 - (y - 0.3) * 0.34
		d = max(d, 0.075 - abs(fin - 0.02) - max(0, y - 0.72) * 0.6)
		local fluke = x - 0.9 - (y - 0.08) * 0.13
		d = max(d, (0.05 - abs(fluke)) * 1.3 - max(0, y - 0.42) * 0.5)
		return 1, 1, 1, soft(-0.05, 0.13, d) * 0.9
	end)
end

-- a soft round light, or the edge of a shadow
function Pictures.soft(): Content?
	return Paint.image(128, 128, function(px: number, py: number)
		local x, y = px / 64 - 1, py / 64 - 1
		return 1, 1, 1, max(0, 1 - sqrt(x * x + y * y)) ^ 1.6
	end)
end

-- light that comes down through a hole in the clouds: stripes along it, soft at both sides
function Pictures.ray(): Content?
	return Paint.image(128, 64, function(px: number, py: number)
		local v = abs(py / 32 - 1)
		local stripes = 0.62 + 0.38 * sin(py * 0.55) * sin(py * 0.21 + 1)
		return 1, 1, 1, (1 - v * v) * stripes * (0.94 + 0.06 * sin(px * PI / 32))
	end)
end

return Pictures
