--!strict
-- The shape of the land, as pure maths. The server writes Terrain from it, both sides stand actors on it.
-- World coordinates: the lodge sits at the origin, the skull gate at GATE_Z, the hunting ground at cfg.Arena.Origin.

local Ground = {}

Ground.GATE_Z = 118
Ground.MinX, Ground.MaxX = -272, 272
Ground.MinZ, Ground.MaxZ = -144, 720
Ground.MinY, Ground.MaxY = -20, 64

local noise = math.noise

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

export type Land = {
	height: (x: number, z: number) -> number,
	wet: (x: number, z: number) -> number, -- 0..1, how muddy the ground is
	wall: (x: number, z: number) -> number, -- 0..1, how far up the rim
	path: (x: number, z: number) -> number, -- 0..1, trodden trail
}

function Ground.new(arena: any): Land
	local oz = arena.Origin.z
	local half = arena.HalfSize
	local hot = arena.Hotspots
	local bx, bz = arena.Beacon.x, arena.Beacon.z

	-- 0 in the open, rising to 1 on the cliffs. The two bowls are joined by a valley under the gate.
	local function wall(x: number, z: number): number
		local ax, az = math.abs(x), math.abs(z - oz)
		local corner = math.sqrt(math.max(ax - 120, 0) ^ 2 + math.max(az - 120, 0) ^ 2) + 120
		local inArena = smooth(half + 6, half + 58, math.max(corner - 18, math.max(ax, az)))
		local inLodge = smooth(84, 140, math.sqrt(x * x + (z + 4) * (z + 4) * 0.92))
		local inValley = if z > 40 and z < oz - half + 60 then smooth(24, 66, ax + math.abs(z - 200) * 0.03) else 1
		return math.min(inArena, inLodge, inValley)
	end

	local function path(x: number, z: number): number
		local bend = math.sin(z / 46) * 3 * smooth(6, 60, z)
		local d = math.abs(x - bend)
		if z > -2 and z < oz - half + 70 then
			return (1 - smooth(5, 10, d)) * (1 - smooth(oz - half + 10, oz - half + 70, z))
		end
		return 0
	end

	local function wet(x: number, z: number): number
		local lz = z - oz
		local best = 0
		for i, h in hot do
			local d = math.sqrt((x - h.x) ^ 2 + (lz - h.z) ^ 2) + noise(x / 9, z / 9, i) * 6
			best = math.max(best, 1 - smooth(13, 21, d))
		end
		return best
	end

	local function height(x: number, z: number): number
		local lz = z - oz
		local open = noise(x / 86 + 3.1, z / 86) * 15
			+ noise(x / 34, z / 34 + 7.7) * 4.6
			+ noise(x / 13, z / 13, 2) * 0.9
		-- The lodge yard and the trail to the gate are nearly level.
		local yard = 1 - smooth(46, 92, math.sqrt(x * x + (z - 2) * (z - 2)))
		local trail = (1 - smooth(10, 40, math.abs(x))) * (1 - smooth(240, 312, z)) * smooth(-10, 10, z)
		local calm = math.max(yard, trail)
		local h = open * (1 - calm) + noise(x / 21, z / 21, 5) * 0.7 * calm
		-- Feeding hollows and the beacon mound.
		for _, s in hot do
			local d = math.sqrt((x - s.x) ^ 2 + (lz - s.z) ^ 2)
			if d < 40 then
				local base = noise(s.x / 86 + 3.1, (s.z + oz) / 86) * 15 - 3.2
				h = base + (h - base) * smooth(15, 40, d)
			end
		end
		local bd = math.sqrt((x - bx) ^ 2 + (lz - bz) ^ 2)
		if bd < 46 then
			h = 5 + (h - 5) * smooth(16, 46, bd)
		end
		local w = wall(x, z)
		if w > 0 then
			local crag = noise(x / 17, z / 17, 9) * 9 + noise(x / 7, z / 7, 4) * 3
			h += w * 44 + crag * math.min(w * 2.2, 1)
		end
		-- The hall stands on its own floor, clear of the grass.
		if math.abs(x) < 34 and z > -78 and z < 4 then
			h = math.min(h, -1.4)
		end
		return math.clamp(h, Ground.MinY + 6, Ground.MaxY - 6)
	end

	return { height = height, wet = wet, wall = wall, path = path }
end

return Ground
