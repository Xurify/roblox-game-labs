--!strict
--!native
-- Weave: painted cloth and felt, almost white, so that the colour of the mesh shows. With them large surfaces do not shine and
-- are never empty: from near you see threads, from far a soft unevenness.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ground = require(ReplicatedStorage.Shared.Sim.Ground)
local Pace = require(script.Parent.Parent.Parent.Kit.Pace)
local Paint = require(script.Parent.Paint)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)

local Weave = {}

-- threads over and under each other
function Weave.cloth(): Content?
	if not Surface.woven() then
		return nil -- threads and hairs belong to the old look (docs/look.md)
	end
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

-- a picture of Sim/Ground, painted once for all lands
local grounds: { [string]: Content } = {}
local function ground(name: string, n: number, make: (number, () -> ()) -> buffer, warm: number?): Content?
	if not grounds[name] then
		local k = make(n, Pace.rest)
		local image = Paint.image(n, n, function(px: number, py: number)
			local v = buffer.readf32(k, (py // 1 * n + px // 1) * 4)
			local w = if warm then (v - 0.86) / 0.14 * warm * 0.5 else 0
			return v * (1.01 + w), v, v * (0.97 - w), 1
		end)
		if not image then
			return nil
		end
		grounds[name] = image
	end
	return grounds[name]
end
-- a meadow: large soft-toned patches with torn edges and short dashes of the brush (docs/look.md, "Grass"). FIELD studs wide.
-- Dark is a little cooler, light a little warmer
Weave.FIELD = 80
function Weave.meadow(): Content?
	return ground("meadow", 1024, Ground.meadow, 0.11)
end
-- short grass: tufts of blades. A smear of noise lay there before, blurred beside everything that stands on it
function Weave.felt(): Content?
	return ground("grass", 512, Ground.grass)
end
-- the road, over its whole width (Ground.WIDE by Ground.LONG studs)
function Weave.lane(): Content?
	return ground("lane", 1024, Ground.lane, 0.05)
end
-- large quiet paving stones, 16 studs wide
function Weave.setts(): Content?
	return ground("setts", 512, Ground.setts, 0.05)
end
-- a worn slab
function Weave.stone(): Content?
	return ground("stone", 256, Ground.stone)
end

-- a crown of leaves: small pointed leaves thrown over each other in all directions, bright, each with its own shade
function Weave.leaves(): Content?
	if not Surface.woven() then
		return nil -- streaks and threads belong to the old look (docs/look.md)
	end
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

-- farmland from above, repeating without a seam: crooked fields with furrows, hedges and single trees between them
function Weave.land(cloth: { Color3 }, hedge: Color3): Content?
	local n, cells = 512, 6
	local rng = Random.new(12)
	local col, dir, wide, grove = {}, {}, {}, {}
	for i = 0, cells * cells - 1 do
		col[i] = cloth[rng:NextInteger(1, #cloth)]
		dir[i] = rng:NextInteger(0, 3)
		wide[i] = rng:NextInteger(9, 15)
		grove[i] = rng:NextNumber() < 0.16
	end
	local pi2 = math.pi * 2
	return Paint.image(n, n, function(px: number, py: number)
		local a, b = px / n * pi2, py / n * pi2
		local u = px / n * cells + 0.16 * math.sin(b * 2 + 1) + 0.07 * math.sin(b * 5 + a)
		local v = py / n * cells + 0.18 * math.sin(a * 2) + 0.06 * math.sin(a * 7 + b)
		-- every second column is shifted: a wall of bricks, not a chessboard
		v += (math.floor(u) % 2) * 0.5
		local cx, cy = math.floor(u) % cells, math.floor(v) % cells
		local i = cx + cy * cells
		local x, y = u % 1, v % 1
		local edge = math.min(x, 1 - x, y, 1 - y)
		local c, q = col[i], dir[i]
		local line = if q == 0 then x elseif q == 1 then y else (x + y) / 2
		local k = 0.9 + 0.1 * math.sin(line * wide[i] * pi2) + 0.08 * math.noise(px * 0.03, py * 0.03, 4)
		if q == 3 then
			k = 0.98 + 0.12 * math.noise(px * 0.09, py * 0.09, 2)
		end
		-- the shadow beside the hedge, then the hedge with its bumps
		k *= math.clamp(0.5 + edge * 7, 0, 1)
		local bump = 0.045 + 0.02 * math.noise(px * 0.16, py * 0.16, 9)
		local tree = false
		if grove[i] then
			local tx, ty = (x * 5) % 1 - 0.5, (y * 5) % 1 - 0.5
			local r = math.sqrt(tx * tx + ty * ty)
			tree = r < 0.36
			k *= if r < 0.5 then 0.72 else 1
			if tree then
				k = 1.1 - r * 1.2 - (tx + ty) * 0.5
			end
		end
		if edge < bump or tree then
			local l = if tree then k else 0.8 + 0.5 * math.noise(px * 0.2, py * 0.2, 1)
			return hedge.R * l, hedge.G * l, hedge.B * l, 1
		end
		return c.R * k, c.G * k, c.B * k, 1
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
