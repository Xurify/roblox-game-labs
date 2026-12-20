--!strict
-- Voyage director: lays out a sector route (derelicts, beacons) and schedules raider waves.
-- The server spawns exactly this plan; the Lune voyage sim replays it.

export type Point = { x: number, z: number }
export type Derelict = Point & { crates: number }
export type Wave = { at: number, count: number, scout: boolean }
export type Plan = {
	sector: string,
	start: Point,
	heading: number,
	derelicts: { Derelict },
	beacons: { Point },
	waves: { Wave },
	caravanAt: number?,
}
export type RngLike = {
	float: () -> number,
	range: (number, number) -> number,
	int: (number, number) -> number,
	chance: (number) -> boolean,
	weighted: ({ number }) -> number,
}

local Director = {}

local function clampToSector(p: Point, half: number): Point
	return { x = math.clamp(p.x, -half, half), z = math.clamp(p.z, -half, half) }
end

-- Positions are sector-local (sector center = 0,0). lane offsets crews sharing a sector.
function Director.plan(cfg: any, sectorId: string, rng: RngLike, lane: number?): Plan
	local sector = cfg.Sectors[sectorId]
	local V = cfg.Voyage
	local half = sector.size / 2 - 120
	local laneX = ((lane or 0) % 4 - 1.5) * 360
	local start = { x = laneX, z = -half + 60 }
	local heading = 0 -- facing +Z
	local derelicts: { Derelict } = {}
	local pos = { x = start.x, z = start.z }
	local dir = heading
	for i = 1, sector.derelicts do
		local dist = if i == 1 then V.FirstDerelictDistance else rng.range(V.DerelictSpacing[1], V.DerelictSpacing[2])
		dir += rng.range(-0.9, 0.9)
		-- steer back toward the middle when near an edge
		local nx = pos.x + math.sin(dir) * dist
		local nz = pos.z + math.cos(dir) * dist
		if math.abs(nx) > half * 0.8 or math.abs(nz) > half * 0.8 then
			dir = math.atan2(-pos.x, -pos.z) + rng.range(-0.4, 0.4)
			nx = pos.x + math.sin(dir) * dist
			nz = pos.z + math.cos(dir) * dist
		end
		local p = clampToSector({ x = nx, z = nz }, half)
		table.insert(derelicts, { x = p.x, z = p.z, crates = V.CratesPerDerelict })
		pos = p
	end
	local beacons: { Point } = {}
	for i = 1, 2 do
		local a = rng.range(0, math.pi * 2)
		local d = rng.range(380, 560)
		table.insert(
			beacons,
			clampToSector({ x = pos.x + math.sin(a) * d * i * 0.8, z = pos.z + math.cos(a) * d }, half)
		)
	end
	local waves: { Wave } = {}
	local t = V.MaidenScoutAt
	table.insert(waves, { at = t, count = 1, scout = true })
	while t < V.StormAt do
		t += rng.range(sector.waveEvery[1], sector.waveEvery[2])
		table.insert(waves, { at = t, count = rng.int(sector.waveSize[1], sector.waveSize[2]), scout = false })
	end
	return {
		sector = sectorId,
		start = start,
		heading = heading,
		derelicts = derelicts,
		beacons = beacons,
		waves = waves,
		caravanAt = V.CaravanMinute * 60 + rng.range(-30, 30),
	}
end

-- Rubber-banding: shrink a wave when the ship is hurting, grow it when the crew is strong.
function Director.scaleWave(count: number, hullFrac: number, humans: number, cap: number): number
	local n = count
	if hullFrac < 0.35 then
		n -= 1
	elseif hullFrac > 0.9 and humans >= 4 then
		n += 1
	end
	return math.clamp(n, 1, cap)
end

-- Dead-stretch guard: true when the crew has had nothing happen for too long.
function Director.needsFlotsam(cfg: any, now: number, lastBeat: number): boolean
	return now - lastBeat >= cfg.Voyage.DeadStretchGuard
end

function Director.distance(a: Point, b: Point): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

return Director
