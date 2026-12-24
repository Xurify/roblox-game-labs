--!strict
--!native
-- Weave: painted cloth and felt, almost white, so that the colour of the mesh shows. With them large surfaces do not shine and
-- are never empty: from near you see threads, from far a soft unevenness.
local Paint = require(script.Parent.Paint)

local Weave = {}

-- threads over and under each other
function Weave.cloth(): Content?
	local n = 256
	return Paint.image(n, n, function(px: number, py: number)
		local u, v = px / n * 32, py / n * 32
		local over = (math.floor(u) + math.floor(v)) % 2 == 0
		local a = math.sin((if over then u else v) % 1 * math.pi) ^ 0.7
		local b = math.sin((if over then v else u) % 1 * math.pi) ^ 0.35
		local soft = Paint.fbm(px / n * 6, py / n * 6, 3, 3) * 0.05
		local k = 0.8 + 0.2 * a * b + soft
		return k, k, k, 1
	end)
end

-- short grass or felt: clumps, lighter tips, here and there a darker hollow. Repeats without a seam
function Weave.felt(): Content?
	local n = 256
	local function round(x: number, y: number, f: number, z: number): number
		-- noise on a ring in both directions, so that the edges fit
		local a, b = x / n * math.pi * 2, y / n * math.pi * 2
		return math.noise(math.cos(a) * f + math.sin(b) * f * 0.7, math.sin(a) * f + z, math.cos(b) * f)
	end
	return Paint.image(n, n, function(px: number, py: number)
		local big = round(px, py, 0.9, 3)
		local mid = round(px, py, 2.6, 7)
		local fine = round(px, py, 11, 1)
		local blade = round(px * 3 % n, py, 9, 5)
		local k = 0.9 + big * 0.16 + mid * 0.12 + fine * 0.12 + blade * 0.1
		return k * (1 + mid * 0.05), k, k * (1 - big * 0.08), 1
	end)
end

-- a crown of leaves: small pointed leaves thrown over each other in all directions, bright, each with its own shade
function Weave.leaves(): Content?
	local n, cells = 256, 11
	local rng = Random.new(4)
	type Leaf = { x: number, y: number, c: number, s: number, long: number, k: number, warm: number, z: number }
	local grid: { { Leaf } } = {}
	for i = 0, cells * cells - 1 do
		local cell = {}
		for q = 1, 3 do
			local a = rng:NextNumber(0, math.pi * 2)
			cell[q] = {
				x = i % cells + rng:NextNumber(),
				y = i // cells + rng:NextNumber(),
				c = math.cos(a),
				s = math.sin(a),
				long = rng:NextNumber(0.62, 0.95),
				k = rng:NextNumber(0.8, 1.02),
				warm = rng:NextNumber(-0.07, 0.07),
				z = rng:NextNumber(),
			}
		end
		grid[i] = cell
	end
	return Paint.image(n, n, function(px: number, py: number)
		local u, v = px / n * cells, py / n * cells
		local cx, cy = math.floor(u), math.floor(v)
		local top, k, warm = -1, 0.62, 0
		for oy = -1, 1 do
			for ox = -1, 1 do
				for _, l in grid[(cx + ox) % cells + ((cy + oy) % cells) * cells] do
					if l.z > top then
						local dx = (u - l.x + cells / 2) % cells - cells / 2
						local dy = (v - l.y + cells / 2) % cells - cells / 2
						local along, across = (dx * l.c + dy * l.s) / l.long, math.abs(dy * l.c - dx * l.s)
						local half = 0.3 * l.long * (1 - along * along) * (1 - along * 0.3)
						if along > -1 and along < 1 and across < half then
							top = l.z
							k = l.k * (0.9 + along * 0.12)
								- math.clamp(1 - across * 22, 0, 1) * 0.07
								- math.clamp((across - half + 0.07) * 9, 0, 1) * 0.16
							k -= (1 - l.z) * 0.14
							warm = l.warm
						end
					end
				end
			end
		end
		return k * (1 + warm), k, k * (1 - warm), 1
	end)
end

-- old bricks, almost white: every one a little different, light joints, here and there one that sticks out
function Weave.brick(): Content?
	local n, rows, cols = 256, 12, 5
	return Paint.image(n, n, function(px: number, py: number)
		local fy = py / n * rows
		local row = math.floor(fy)
		local fx = px / n * cols + (row % 2) * 0.5
		local col = math.floor(fx)
		local id = math.noise((col % cols) * 4.7 + 0.5, row * 3.3 + 0.5, 6)
		local two = math.noise((col % cols) * 2.9 + 0.2, row * 7.1 + 0.5, 1)
		local x, y = fx - col - 0.5, fy - row - 0.5
		local d = Paint.roundBox(x * 2.3, y, 1.06, 0.41, 0.12)
		local k = math.clamp(-d * 9, 0, 1)
		local grain = Paint.fbm(px * 0.12, py * 0.12, 2, 2) * 0.09
		local light = 0.66 + k * (0.2 + id * 0.5 + grain)
		light += k * (math.clamp(1 - math.abs(y + 0.3) * 9, 0, 1) * 0.08 - math.clamp(1 - math.abs(y - 0.34) * 9, 0, 1) * 0.12)
		return light * (1 + two * k * 0.18), light, light * (1 - two * k * 0.12), 1
	end)
end

return Weave
