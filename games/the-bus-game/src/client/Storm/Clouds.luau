--!strict
--!native
-- Clouds: the wall behind the bus, the ceiling that creeps over it, the light inside, the bolts. Clay clouds, not smoke.
local Road = script.Parent.Parent.Road
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Paint = require(Road.Kit.Paint)

local Clouds = {}
local v3, cf = Vector3.new, CFrame.new
local c = Color3.fromRGB
local pi, cos, sin, clamp, noise = math.pi, math.cos, math.sin, math.clamp, math.noise
local WHITE = Color3.new(1, 1, 1)
type B = Carve.Builder

-- one ball of cloud, lit on top and toward the evening, dark violet below
local function puff(b: B, at: Vector3, r: number, detail: number, dark: Color3, light: Color3, seed: number)
	local from = #b.p + 1
	b:blob(v3(r * 2, r * 1.8, r * 2), detail, cf(at), WHITE, Mesh.rough(0.09, 2.2, seed))
	for i = from, #b.p do
		local d = (b.p[i] - at) / r
		local k = clamp(0.36 + d.Y * 0.5 - d.Z * 0.26, 0, 1)
		b.c[i] = dark:Lerp(light, k * k * (3 - 2 * k))
	end
end

-- A piece of the wall, 300 wide and 330 high, leaning over like a wave that is about to break. Its foot is at y = 0, the bus
-- is toward -z
function Clouds.wall(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local deep, mid, lit, rim = c(34, 34, 56), c(74, 84, 104), c(150, 176, 160), c(226, 232, 186)
	for row = 0, 5 do
		local t = row / 5
		local n = 6 - row // 3
		for i = 1, n do
			local x = ((i - 0.5) / n - 0.5) * 290 + rng:NextNumber(-16, 16)
			local y = 14 + t * 270 + rng:NextNumber(-16, 16)
			-- the belly goes back, the crest comes forward
			local z = 50 * sin(t * pi * 0.9) - 118 * t ^ 2.4 + rng:NextNumber(-14, 14)
			local r = 44 + 16 * sin(t * pi) + rng:NextNumber(-7, 10)
			puff(b, v3(x, y, z), r, 2, deep:Lerp(mid, t * 0.6), mid:Lerp(lit, 0.25 + t * 0.6), seed * 9 + row * 7 + i)
			if row >= 2 then
				-- small curls on the big ones
				for q = 1, 2 do
					local a = rng:NextNumber(-1.2, 1.2) + (q - 1.5)
					local p = v3(x + sin(a) * r * 0.8, y + r * rng:NextNumber(0.25, 0.7), z - r * 0.62)
					puff(
						b,
						p,
						r * rng:NextNumber(0.3, 0.46),
						1,
						deep:Lerp(mid, 0.5 + t * 0.4),
						lit:Lerp(rim, t * 0.8),
						seed + q * 3 + i
					)
				end
			end
		end
	end
	-- torn edge of the crest
	for i = 1, 9 do
		local x = ((i - 0.5) / 9 - 0.5) * 300
		puff(b, v3(x, 306 + sin(i * 2.1) * 14, -112 + cos(i * 1.7) * 12), rng:NextNumber(17, 30), 1, mid, rim, i + seed)
	end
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
			local dark = c(38, 44, 62):Lerp(c(30, 30, 50), t)
			local light = c(216, 220, 168)
				:Lerp(c(98, 118, 116), clamp(t * 4.2, 0, 1))
				:Lerp(c(58, 66, 84), clamp(t * 1.4 - 0.3, 0, 1))
			rows[i][j] = b:vert(v3(x, y, z), dark:Lerp(light, k))
		end
	end
	for i = 0, nz - 1 do
		for j = 0, nx - 1 do
			Carve.face(b, rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], -Vector3.yAxis)
		end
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
		return 0.86, 1, 0.8, a * 0.95
	end)
end

function Clouds.soft(): Content?
	return Paint.image(128, 128, function(px: number, py: number)
		local x, y = px / 64 - 1, py / 64 - 1
		local d = math.sqrt(x * x + y * y)
		return 1, 1, 1, math.max(0, 1 - d) ^ 2
	end)
end

local glow: Content? = nil
function Clouds.glow(): Content?
	glow = glow or Clouds.soft()
	return glow
end

return Clouds
