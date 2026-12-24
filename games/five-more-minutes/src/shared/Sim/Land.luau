--!strict
--!native
--[[ The shape of the dream: your own bed, very large. The same function moves the picture, carries your feet and tells the
server where things lie, so everybody stands on the same wave.

  Land.new(seed)                     hills and pillows of one dream
  Land.height(land, x, z, t)         studs above the middle; t = seconds since the dream began
  Land.normal(land, x, z, t)         x, y, z of the slope
  Land.pushed(land, x, z, r)         the same spot, moved out of pillows and back inside the edge
]]
local Land = {}

export type Pillow = { x: number, z: number, r: number, yaw: number }
export type Land = { seed: number, a: number, b: number, c: number, pillows: { Pillow } }

Land.RADIUS = 150
Land.QUILT = 40 -- one square of the quilt
local LAYER = 30
local sin, cos, exp, abs, sqrt = math.sin, math.cos, math.exp, math.abs, math.sqrt

function Land.new(seed: number, Rng: any): Land
	local rng = Rng.new(seed)
	local land: Land =
		{ seed = seed, a = rng:next() * 6.28, b = rng:next() * 6.28, c = rng:next() * 6.28, pillows = {} }
	for _ = 1, 200 do
		if #land.pillows >= 11 then
			break
		end
		local ang, d, r = rng:next() * 6.2832, 46 + rng:next() * 72, 9 + rng:next() * 8
		local x, z = cos(ang) * d, sin(ang) * d
		local free = true
		for _, p in land.pillows do
			if (p.x - x) ^ 2 + (p.z - z) ^ 2 < (p.r + r + 16) ^ 2 then
				free = false
				break
			end
		end
		if free then
			table.insert(land.pillows, { x = x, z = z, r = r, yaw = rng:next() * 6.2832 })
		end
	end
	return land
end

function Land.height(land: Land, x: number, z: number, t: number): number
	local r = sqrt(x * x + z * z)
	-- hills of blankets, flat where the beds come down
	local y = 7.5 * sin(x * 0.0235 + land.a) * cos(z * 0.0205 + land.b) + 3.6 * sin(x * 0.041 + z * 0.033 + land.c)
	-- slow waves, higher in every layer
	local deep = math.max(0, t) / LAYER
	local size = 0.9 + 0.42 * deep
	y += size * sin((x * 0.8 + z * 0.6) * 0.062 - t * 0.62 + land.a)
	y += size * 0.5 * sin((z * 0.9 - x * 0.45) * 0.085 - t * 0.47 + land.b)
	if r < 34 then
		local k = r / 34
		y *= k * k * (3 - 2 * k)
	end
	-- quilted: every square is a little puffed up between its seams
	y += 1.5 * sqrt(abs(sin(x * math.pi / 40) * sin(z * math.pi / 40)))
	-- a new layer: one big wave runs out from the middle
	local since = t % LAYER
	if t >= LAYER and since < 4.5 then
		local at = (r - since * 46) / 13
		y += 5.5 * exp(-at * at) * (1 - since / 4.5) * math.min(1, since / 0.7) -- it swells, it does not pop
	end
	-- the edge of the bed: a rolled hem, then it hangs down into the dark
	if r > 128 then
		local k = (r - 128) / 18
		y += if k < 1 then 9 * k * k * (3 - 2 * k) else 9 - 40 * (k - 1) * (k - 1)
	end
	return y
end

function Land.normal(land: Land, x: number, z: number, t: number): (number, number, number)
	local h = Land.height
	local dx = h(land, x + 1.5, z, t) - h(land, x - 1.5, z, t)
	local dz = h(land, x, z + 1.5, t) - h(land, x, z - 1.5, t)
	local n = 1 / sqrt(dx * dx + 9 + dz * dz)
	return -dx * n, 3 * n, -dz * n
end

function Land.pushed(land: Land, x: number, z: number, r: number): (number, number)
	for _, p in land.pillows do
		local dx, dz = x - p.x, z - p.z
		local d = sqrt(dx * dx + dz * dz)
		local far = p.r + r
		if d < far then
			if d < 0.01 then
				dx, d = 1, 1
			end
			x, z = p.x + dx / d * far, p.z + dz / d * far
		end
	end
	local d = sqrt(x * x + z * z)
	local most = Land.RADIUS - 8 - r
	if d > most then
		x, z = x / d * most, z / d * most
	end
	return x, z
end

return Land
