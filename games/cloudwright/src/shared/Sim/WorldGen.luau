--!strict
-- Deterministic world layout: docks, wreck sites, islands and zone lookup.
-- Angles: 0 deg = north (-Z, the way you face at spawn), 90 deg = east (+X).

export type Site = { id: string, zone: string, x: number, y: number, z: number, crates: number, tutorial: boolean }
export type Island = { x: number, y: number, z: number, r: number, zone: string }

local WorldGen = {}

WorldGen.Spawn = { x = 40, y = 124, z = -22, yaw = 0 }
WorldGen.TutorialWreck = { x = 40, y = 118, z = -190 }

local function polar(deg: number, r: number): (number, number)
	local a = math.rad(deg)
	return math.sin(a) * r, -math.cos(a) * r
end
WorldGen.polar = polar

function WorldGen.angleOf(x: number, z: number): number
	return (math.deg(math.atan2(x, -z)) + 360) % 360
end

local function inSector(deg: number, sector: { number }?): boolean
	if not sector then
		return true
	end
	return deg >= sector[1] and deg <= sector[2]
end

function WorldGen.zoneAt(cfg: any, x: number, z: number): any?
	local r = math.sqrt(x * x + z * z)
	local deg = WorldGen.angleOf(x, z)
	-- Sector zones win over the ring they sit in.
	for _, zone in cfg.World.Zones :: { any } do
		if zone.sector and r >= zone.innerRadius and r <= zone.outerRadius and inSector(deg, zone.sector) then
			return zone
		end
	end
	for _, zone in cfg.World.Zones :: { any } do
		if
			not zone.sector
			and r >= zone.innerRadius - (if zone.id == "calm" then 90 else 0)
			and r <= zone.outerRadius
		then
			return zone
		end
	end
	return nil -- inside the Storm Wall band or beyond the map
end

function WorldGen.inStormWall(cfg: any, x: number, z: number): boolean
	local r = math.sqrt(x * x + z * z)
	local half = cfg.World.StormWallThickness / 2
	return math.abs(r - cfg.World.StormWallRadius) <= half
end

function WorldGen.sites(cfg: any, Rng: any, seed: number): { Site }
	local r = Rng.new(seed)
	local out: { Site } = {}
	local t = WorldGen.TutorialWreck
	table.insert(out, { id = "calm_0", zone = "calm", x = t.x, y = t.y, z = t.z, crates = 4, tutorial = true })
	for _, zone in cfg.World.Zones :: { any } do
		local count = zone.wrecks
		local from, to = 0, 360
		if zone.sector then
			from, to = zone.sector[1], zone.sector[2]
		end
		for i = 1, count do
			local deg, rad
			local tries = 0
			repeat
				deg = from + (to - from) * ((i - 0.5) / count) + Rng.range(r, -8, 8)
				deg = (deg + 360) % 360
				rad = Rng.range(r, zone.innerRadius + 70, zone.outerRadius - 70)
				tries += 1
				local blocked = false
				if not zone.sector then
					-- keep ring zones out of sector zones
					for _, other in cfg.World.Zones :: { any } do
						if
							other.sector
							and other.id ~= zone.id
							and inSector(deg, other.sector)
							and rad >= other.innerRadius
						then
							blocked = true
						end
					end
				end
			until not blocked or tries > 20
			local x, z = polar(deg, rad)
			local y = Rng.range(r, zone.minAlt + 20, zone.maxAlt - 60)
			table.insert(out, {
				id = string.format("%s_%d", zone.id, i),
				zone = zone.id,
				x = x,
				y = y,
				z = z,
				crates = Rng.int(r, cfg.World.CratesPerWreck[1], cfg.World.CratesPerWreck[2]),
				tutorial = false,
			})
		end
	end
	return out
end

function WorldGen.islands(cfg: any, Rng: any, seed: number): { Island }
	local r = Rng.new(seed + 17)
	local out: { Island } = {}
	local zones = { "calm", "calm", "calm", "calm", "calm", "gale", "gale", "gale", "gale", "abyss", "abyss", "abyss" }
	for i = 1, cfg.World.IslandCount do
		local zoneId = zones[(i - 1) % #zones + 1]
		local zone = cfg.World.Zones[1]
		for _, zz in cfg.World.Zones :: { any } do
			if zz.id == zoneId then
				zone = zz
			end
		end
		local deg = Rng.range(r, 0, 360)
		local rad = Rng.range(r, zone.innerRadius + 60, zone.outerRadius - 60)
		local x, z = polar(deg, rad)
		table.insert(out, {
			x = x,
			y = Rng.range(r, zone.minAlt - 40, zone.minAlt + 40),
			z = z,
			r = Rng.range(r, 26, 58),
			zone = zoneId,
		})
	end
	return out
end

function WorldGen.nearestDock(cfg: any, x: number, y: number, z: number, allowed: ((any) -> boolean)?): (any, number)
	local best, bestD = cfg.World.Docks[1], math.huge
	for _, d in cfg.World.Docks :: { any } do
		if not allowed or allowed(d) then
			local dx, dy, dz = d.pos[1] - x, d.pos[2] - y, d.pos[3] - z
			local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
			if dist < bestD then
				best, bestD = d, dist
			end
		end
	end
	return best, bestD
end

return WorldGen
