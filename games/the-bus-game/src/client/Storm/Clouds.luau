--!strict
--!native
-- Clouds: the ceiling that creeps over it, the light inside, the bolts. Clay clouds, not smoke.
local Road = script.Parent.Parent.Road
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Paint = require(Road.Kit.Paint)

local Clouds = {}
local v3 = Vector3.new
local c = Color3.fromRGB
local clamp, noise = math.clamp, math.noise
local WHITE = Color3.new(1, 1, 1)
type B = Carve.Builder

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
			-- one looks at them from below: darker than the lip they hang on, they were black holes in the sky
			c(104, 92, 118),
			c(156, 124, 136),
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
