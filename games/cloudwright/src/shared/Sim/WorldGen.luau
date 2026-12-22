--!strict
-- Deterministic world layout: docks, wreck sites, islands and zone lookup.
-- Angles: 0 deg = north (-Z, the way you face at spawn), 90 deg = east (+X).

export type Site = { id: string, zone: string, x: number, y: number, z: number, crates: number, tutorial: boolean }
export type Island = { x: number, y: number, z: number, r: number, zone: string }

local WorldGen = {}

-- You wake south of Haven, bow pointing at its lighthouse, with a wreck glittering off the starboard bow.
WorldGen.Spawn = { x = 14, y = 142, z = 400, yaw = -0.2 }
WorldGen.TutorialWreck = { x = 80, y = 132, z = 350 }

export type DockLayout = { scale: number, isleX: number, isleZ: number, isleR: number, deckR: number }

-- Every dock is a timber quay with its isle and lighthouse directly north of it.
function WorldGen.dockLayout(dock: any): DockLayout
	local s = if dock.id == "haven" then 1 else 0.62
	return { scale = s, isleX = dock.pos[1], isleZ = dock.pos[3] - 104 * s, isleR = 80 * s, deckR = 34 * s }
end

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

-- True when (x, z) is too close to a dock, its isle or the opening flight line.
local function crowded(cfg: any, x: number, z: number, r: number): boolean
	for _, dock in cfg.World.Docks :: { any } do
		local lay = WorldGen.dockLayout(dock)
		local ix, iz = x - lay.isleX, z - lay.isleZ
		if math.sqrt(ix * ix + iz * iz) < lay.isleR + r + 70 then
			return true
		end
		local dx, dz = x - dock.pos[1], z - dock.pos[3]
		if math.sqrt(dx * dx + dz * dz) < r + 110 then
			return true
		end
	end
	return math.abs(x - 30) < r + 80 and z > 0 and z < 520
end

-- Soft headwind around solid ground: isles and lighthouses push hulls away before they touch.
function WorldGen.repel(cfg: any, islands: { Island }, x: number, y: number, z: number): (number, number)
	local wx, wz = 0, 0
	local function push(cx: number, cz: number, r: number, low: number, high: number)
		if y < low or y > high then
			return
		end
		local dx, dz = x - cx, z - cz
		local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		local band = 34
		if d < r + band then
			local k = math.clamp((r + band - d) / band, 0, 1.4)
			local force = k * k * 92
			wx += dx / d * force
			wz += dz / d * force
		end
	end
	for _, dock in cfg.World.Docks :: { any } do
		local lay = WorldGen.dockLayout(dock)
		push(lay.isleX, lay.isleZ, lay.isleR, dock.pos[2] - 90, dock.pos[2] + 200 * lay.scale)
		push(dock.pos[1], dock.pos[3], lay.deckR, dock.pos[2] - 18, dock.pos[2] + 26)
	end
	for _, isle in islands do
		push(isle.x, isle.z, isle.r * 0.8, isle.y - isle.r * 1.1, isle.y + 34)
	end
	return wx, wz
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
				local px, pz = polar(deg, rad)
				local blocked = crowded(cfg, px, pz, 30)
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
			until not blocked or tries > 60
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
	local sites = WorldGen.sites(cfg, Rng, seed)
	local zones = { "calm", "calm", "calm", "calm", "calm", "gale", "gale", "gale", "gale", "abyss", "abyss", "abyss" }
	for i = 1, cfg.World.IslandCount do
		local zoneId = zones[(i - 1) % #zones + 1]
		local zone = cfg.World.Zones[1]
		for _, zz in cfg.World.Zones :: { any } do
			if zz.id == zoneId then
				zone = zz
			end
		end
		local size = Rng.range(r, 26, 58)
		local x, z = 0, 0
		for _ = 1, 40 do
			x, z = polar(Rng.range(r, 0, 360), Rng.range(r, zone.innerRadius + 60, zone.outerRadius - 60))
			local blocked = crowded(cfg, x, z, size)
			for _, site in sites do
				blocked = blocked or math.sqrt((site.x - x) ^ 2 + (site.z - z) ^ 2) < size + 75
			end
			for _, isle in out do
				blocked = blocked or math.sqrt((isle.x - x) ^ 2 + (isle.z - z) ^ 2) < size + isle.r + 60
			end
			if not blocked then
				break
			end
		end
		table.insert(out, {
			x = x,
			y = Rng.range(r, zone.minAlt - 10, zone.minAlt + 60),
			z = z,
			r = size,
			zone = zoneId,
		})
	end
	return out
end

-- Isles are named in the order they were made, so a name never moves.
local ISLE_NAMES = {
	"Plum Rock",
	"Thistle Cay",
	"Kettle Isle",
	"Wren's Rest",
	"Marmalade Key",
	"Halfpenny Bluff",
	"Candlewick",
	"Old Tom's Tooth",
	"Lantern Holm",
	"The Crooked Nine",
	"Violet Hook",
	"Drowsy Anvil",
	"Barley Top",
	"Saltglass Spur",
	"Moth Harbour",
	"Foxglove Shelf",
	"Tinker's Knee",
	"Quillback",
	"Nightjar Isle",
	"Bramble Crown",
}

export type Place =
	{ id: string, name: string, x: number, y: number, z: number, r: number, zone: string, dock: boolean }

-- Everything worth drawing on the chart: docks first, then isles.
function WorldGen.places(cfg: any, Rng: any, seed: number): { Place }
	local out: { Place } = {}
	for _, d in cfg.World.Docks :: { any } do
		table.insert(out, {
			id = d.id,
			name = d.name,
			x = d.pos[1],
			y = d.pos[2],
			z = d.pos[3],
			r = 60,
			zone = d.zone,
			dock = true,
		})
	end
	for i, isle in WorldGen.islands(cfg, Rng, seed) do
		table.insert(out, {
			id = "isle" .. i,
			name = ISLE_NAMES[(i - 1) % #ISLE_NAMES + 1],
			x = isle.x,
			y = isle.y,
			z = isle.z,
			r = isle.r,
			zone = isle.zone,
			dock = false,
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
