--!strict
-- The server's half of the world: invisible colliders, tile states and tags. The client dresses
-- everything it finds tagged here in porcelain, tile and chalk (see client/Scenery and client/Ground).
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

export type Tile = {
	part: BasePart,
	surface: string,
	base: string,
	revertAt: number,
	source: string?,
	i: number,
	j: number,
}
export type Prop = {
	part: BasePart,
	kind: string, -- "pillar" | "barrel"
	flavor: string, -- barrels: "oil" | "toxic" | "gale"
	hp: number,
	maxHp: number,
	alive: boolean,
	respawnAt: number,
	cframe: CFrame,
	size: Vector3,
	kettle: boolean, -- one of the three urns by the landing
}
export type Arena = {
	kind: string,
	slot: number,
	origin: Vector3,
	n: number,
	tileSize: number,
	half: number,
	tiles: { { Tile } },
	props: { Prop },
	spawns: { Vector3 },
	teamSpawns: { { Vector3 } },
	shrines: { BasePart },
	folder: Folder,
}

local World = {}
World.arenas = {} :: { [string]: Arena }

-- Seconds a reaction-made surface lasts before reverting to the tile's base.
local SURFACE_SECONDS: { [string]: number } = {
	Burning = 6,
	Ice = 12,
	Mud = 10,
	Miasma = 8,
	Water = 16,
	Oil = 16,
	Grass = 20,
	None = 14,
}

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end
World.part = part

function World.paintTile(tile: Tile)
	tile.part:SetAttribute("Surface", tile.surface)
end

function World.setSurface(tile: Tile, surface: string, now: number, source: string?)
	tile.surface = surface
	tile.source = source
	tile.revertAt = if surface == tile.base then math.huge else now + (SURFACE_SECONDS[surface] or 12)
	World.paintTile(tile)
end

function World.tileAt(arena: Arena, pos: Vector3): Tile?
	local i = math.floor((pos.X - arena.origin.X + arena.half) / arena.tileSize) + 1
	local j = math.floor((pos.Z - arena.origin.Z + arena.half) / arena.tileSize) + 1
	local row = arena.tiles[i]
	return if row then row[j] else nil
end

function World.tilesInRadius(arena: Arena, pos: Vector3, radius: number): { Tile }
	local out = {}
	local reach = math.ceil(radius / arena.tileSize) + 1
	local center = World.tileAt(arena, pos)
	local ci = if center then center.i else math.floor((pos.X - arena.origin.X + arena.half) / arena.tileSize) + 1
	local cj = if center then center.j else math.floor((pos.Z - arena.origin.Z + arena.half) / arena.tileSize) + 1
	for i = ci - reach, ci + reach do
		local row = arena.tiles[i]
		if row then
			for j = cj - reach, cj + reach do
				local t = row[j]
				if t then
					local d = Vector3.new(t.part.Position.X - pos.X, 0, t.part.Position.Z - pos.Z).Magnitude
					if d <= radius + arena.tileSize * 0.5 then
						table.insert(out, t)
					end
				end
			end
		end
	end
	return out
end

-- Clamps to the arena square, then to the nearest existing tile (the isle has coves bitten out of it).
function World.inBounds(arena: Arena, pos: Vector3, margin: number): Vector3
	local o = arena.origin
	local h = arena.half - margin
	local at = Vector3.new(math.clamp(pos.X, o.X - h, o.X + h), pos.Y, math.clamp(pos.Z, o.Z - h, o.Z + h))
	if World.tileAt(arena, at) then
		return at
	end
	local best, bestD = at, math.huge
	local r = arena.tileSize / 2 - math.min(margin, 3)
	for _, t in World.tilesInRadius(arena, at, 45) do
		local c = t.part.Position
		local q = Vector3.new(math.clamp(at.X, c.X - r, c.X + r), at.Y, math.clamp(at.Z, c.Z - r, c.Z + r))
		local d = (q - at).Magnitude
		if d < bestD then
			best, bestD = q, d
		end
	end
	return best
end

-- True while there is floor under the point.
function World.grounded(arena: Arena, pos: Vector3): boolean
	return World.tileAt(arena, pos) ~= nil
end

function World.randomPoint(arena: Arena, rng: Random, margin: number): Vector3
	local h = arena.half - margin
	local p = arena.origin
	for _ = 1, 12 do
		p = arena.origin + Vector3.new(rng:NextNumber(-h, h), 3, rng:NextNumber(-h, h))
		if World.tileAt(arena, p) then
			return p
		end
	end
	return World.inBounds(arena, p, margin)
end

-- The battle isle's outline: a deep south-east cove by the landing, a bite in the north-west.
local function missing(kind: string, i: number, j: number, n: number): boolean
	if kind == "battle" then
		return (i >= 12 and j <= 8)
			or (i == 11 and j <= 3)
			or (i <= 3 and j >= 14)
			or (i <= 1 and j >= 12)
			or (i >= 15 and j >= 15)
			or (i <= 1 and j <= 2)
	end
	local e = if kind == "raid" then 3 else 2
	local ci = math.min(i, n + 1 - i)
	local cj = math.min(j, n + 1 - j)
	return ci + cj <= e
end

local function baseSurface(kind: string, i: number, j: number, n: number, seed: number): string
	local ci, cj = i - (n + 1) / 2, j - (n + 1) / 2
	if math.abs(ci) <= 1.5 and math.abs(cj) <= 1.5 and kind ~= "raid" then
		return "None"
	end
	local a = math.noise(i * 0.21 + seed, j * 0.21 - seed, 0.37)
	local b = math.noise(i * 0.27 - seed, j * 0.27 + seed, 4.1)
	if a > 0.28 then
		return "Water"
	elseif a < -0.3 then
		return "Grass"
	elseif b > (if kind == "battle" then 0.42 else 0.33) then
		-- The plaza is crowded enough; the small duel court would lose all its oil at 0.42.
		return "Oil"
	end
	return "None"
end

local function addProp(arena: Arena, kind: string, pos: Vector3, flavor: string?)
	local size = if kind == "pillar" then Vector3.new(5, 16, 5) else Vector3.new(4, 5.4, 4)
	local hp = if kind == "pillar" then 90 else 24
	local p = part({
		Name = if kind == "pillar" then "Pillar" else "Urn",
		Size = size,
		CFrame = CFrame.new(pos + Vector3.new(0, size.Y / 2, 0)),
		Transparency = 1,
	})
	p:SetAttribute("PropKind", kind)
	p:SetAttribute("Flavor", flavor or "oil")
	p:SetAttribute("Alive", true)
	p.Parent = arena.folder
	CollectionService:AddTag(p, "Prop")
	table.insert(arena.props, {
		part = p,
		kind = kind,
		flavor = flavor or "oil",
		hp = hp,
		maxHp = hp,
		alive = true,
		respawnAt = 0,
		cframe = p.CFrame,
		size = p.Size,
		kettle = kind == "barrel" and arena.kind == "battle" and (pos - arena.origin - World.Kettle).Magnitude < 14,
	})
end

function World.restoreProp(_arena: Arena, prop: Prop)
	prop.alive = true
	prop.hp = prop.maxHp
	prop.part.CanCollide = true
	prop.part:SetAttribute("Alive", true)
end

function World.breakProp(prop: Prop, now: number)
	prop.alive = false
	prop.respawnAt = now + (if prop.kind == "pillar" then 25 else 14)
	prop.part.CanCollide = false
	prop.part:SetAttribute("Alive", false)
end

local ORIGINS: { [string]: (slot: number) -> Vector3 } = {
	battle = function(_slot: number): Vector3
		return Vector3.new(0, 0, 0)
	end,
	ranked = function(slot: number): Vector3
		return Vector3.new(420 + slot * 190, 0, 0)
	end,
	raid = function(slot: number): Vector3
		return Vector3.new(0, 0, 420 + slot * 210)
	end,
}

-- Hand-placed: the Kettle Trio (toxic, oil, gale urns) waits by the cove, straight ahead of the landing.
World.Kettle = Vector3.new(14, 0, -14)
World.kettleKept = 0 -- until then only players can set the Kettle Trio off
World.Landing = Vector3.new(-30, 4, -68)
World.LandingLook = Vector3.new(0.64, 0, 0.77)
local PILLARS = {
	Vector3.new(-46, 0, -32),
	Vector3.new(-18, 0, 18),
	Vector3.new(-52, 0, 30),
	Vector3.new(8, 0, 56),
	Vector3.new(38, 0, 22),
	Vector3.new(66, 0, 58),
	Vector3.new(-6, 0, -52),
}
local URNS = {
	{ at = Vector3.new(14, 0, -14), flavor = "toxic" },
	{ at = Vector3.new(20.5, 0, -8), flavor = "gale" },
	{ at = Vector3.new(15.5, 0, -22), flavor = "oil" },
	{ at = Vector3.new(-40, 0, 6), flavor = "oil" },
	{ at = Vector3.new(-34, 0, 10), flavor = "toxic" },
	{ at = Vector3.new(24, 0, 44), flavor = "toxic" },
	{ at = Vector3.new(30, 0, 50), flavor = "gale" },
	{ at = Vector3.new(66, 0, 26), flavor = "oil" },
	{ at = Vector3.new(-22, 0, 62), flavor = "gale" },
	{ at = Vector3.new(-16, 0, 58), flavor = "oil" },
}
local SHRINES = { Vector3.new(-60, 0, -8), Vector3.new(52, 0, 44) }

local SIZES: { [string]: number } = { battle = 16, ranked = 10, raid = 13 }

function World.arena(kind: string, slot: number): Arena
	local key = `{kind}{slot}`
	local existing = World.arenas[key]
	if existing then
		return existing
	end
	local n = SIZES[kind] or 12
	local tileSize = 10
	local origin = ORIGINS[kind](slot)
	local folder = Instance.new("Folder")
	folder.Name = `Arena_{key}`
	folder.Parent = Workspace
	local arena: Arena = {
		kind = kind,
		slot = slot,
		origin = origin,
		n = n,
		tileSize = tileSize,
		half = n * tileSize / 2,
		tiles = {},
		props = {},
		spawns = {},
		teamSpawns = { {}, {} },
		shrines = {},
		folder = folder,
	}
	local seed = (#kind * 13 + slot * 7) % 50 + 0.5
	for i = 1, n do
		arena.tiles[i] = {}
		for j = 1, n do
			if missing(kind, i, j, n) then
				continue
			end
			local surface = baseSurface(kind, i, j, n, seed)
			local p = part({
				Name = "Tile",
				Size = Vector3.new(tileSize, 4, tileSize),
				Position = origin
					+ Vector3.new((i - 0.5) * tileSize - arena.half, -2, (j - 0.5) * tileSize - arena.half),
				Transparency = 1,
			})
			p:SetAttribute("Surface", surface)
			p.Parent = folder
			CollectionService:AddTag(p, "Tile")
			local tile: Tile = {
				part = p,
				surface = surface,
				base = surface,
				revertAt = math.huge,
				source = nil,
				i = i,
				j = j,
			}
			World.paintTile(tile)
			arena.tiles[i][j] = tile
		end
	end
	-- Balustrades along the edge, with gaps to be launched through. The coves stay open.
	folder:SetAttribute("Kind", kind)
	folder:SetAttribute("Origin", origin)
	folder:SetAttribute("N", n)
	local count = 0
	for i = 1, n do
		for j = 1, n do
			if not arena.tiles[i][j] then
				continue
			end
			for side = 1, 4 do
				local di = if side == 1 then 1 elseif side == 2 then -1 else 0
				local dj = if side == 3 then 1 elseif side == 4 then -1 else 0
				local row = arena.tiles[i + di]
				if row and row[j + dj] then
					continue
				end
				count += 1
				local cove = kind == "battle" and i >= 9 and j <= 10
				local bridge = kind == "battle" and side == 4 and (i == 8 or i == 9 or i == 2 or i == 3)
				if cove or bridge or count % 5 == 0 then
					continue
				end
				local rail = part({
					Name = "Rail",
					Size = Vector3.new(tileSize, 3, 1),
					CFrame = CFrame.new(
						origin
							+ Vector3.new(
								(i - 0.5) * tileSize - arena.half + di * (tileSize / 2 - 0.6),
								1.5,
								(j - 0.5) * tileSize - arena.half + dj * (tileSize / 2 - 0.6)
							)
					) * CFrame.Angles(0, if di ~= 0 then math.pi / 2 else 0, 0),
					Transparency = 1,
				})
				rail.Parent = folder
				CollectionService:AddTag(rail, "Rail")
			end
		end
	end
	-- Spawns: a ring near the rim, and two team sides.
	for k = 1, 10 do
		local a = (k / 10) * math.pi * 2
		local r = arena.half - 12
		local at = origin + Vector3.new(math.cos(a) * r, 4, math.sin(a) * r)
		table.insert(arena.spawns, World.inBounds(arena, at, 10))
	end
	for k = 1, 4 do
		local x = (k - 2.5) * 10
		table.insert(arena.teamSpawns[1], origin + Vector3.new(x, 4, -arena.half + 10))
		table.insert(arena.teamSpawns[2], origin + Vector3.new(x, 4, arena.half - 10))
	end
	-- Props.
	local rng = Random.new(slot * 31 + #kind)
	if kind == "battle" then
		for _, at in PILLARS do
			addProp(arena, "pillar", origin + at)
		end
		for _, u in URNS do
			addProp(arena, "barrel", origin + u.at, u.flavor)
		end
		for _, at in SHRINES do
			local shrine = part({
				Name = "BankShrine",
				Size = Vector3.new(10, 1, 10),
				Position = origin + at + Vector3.new(0, 0.5, 0),
				Transparency = 1,
				CanCollide = false,
			})
			shrine.Parent = folder
			CollectionService:AddTag(shrine, "Shrine")
			table.insert(arena.shrines, shrine)
		end
	else
		for k = 1, 4 do
			local a = (k / 4) * math.pi * 2 + 0.3
			local r = arena.half * (if k % 2 == 0 then 0.35 else 0.62)
			addProp(arena, "pillar", origin + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
		end
		local flavors = { "oil", "toxic", "gale" }
		for k = 1, if kind == "raid" then 4 else 6 do
			local p = World.randomPoint(arena, rng, 14)
			addProp(arena, "barrel", Vector3.new(p.X, origin.Y, p.Z), flavors[(k - 1) % 3 + 1])
		end
	end
	World.arenas[key] = arena
	return arena
end

local function prompt(parent: BasePart, name: string, action: string)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name
	pp.ActionText = action
	pp.ObjectText = name
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = parent
end

-- The Haven: harbour terrace south of the battle isle with merchant, forge, exchange and map.
function World.buildHaven()
	local folder = Instance.new("Folder")
	folder.Name = "Haven"
	folder.Parent = Workspace
	local center = Vector3.new(0, 0, -128)
	part({
		Name = "Plaza",
		Size = Vector3.new(90, 4, 46),
		Position = center + Vector3.new(0, -2, 0),
		Transparency = 1,
		Parent = folder,
	})
	part({
		Name = "Bridge",
		Size = Vector3.new(16, 2, 30),
		Position = Vector3.new(0, -1, -95),
		Transparency = 1,
		Parent = folder,
	})
	-- The One Spark courtyard, west of the market and across its own bridge from the plaza.
	part({
		Name = "Court",
		Size = Vector3.new(66, 4, 42),
		Position = Vector3.new(-78, -2, -128),
		Transparency = 1,
		Parent = folder,
	})
	part({
		Name = "CourtBridge",
		Size = Vector3.new(16, 2, 30),
		Position = Vector3.new(-60, -1, -93),
		Transparency = 1,
		Parent = folder,
	})
	part({
		Name = "CourtWall",
		Size = Vector3.new(44, 10, 4),
		Position = Vector3.new(-78, 5, -147),
		Transparency = 1,
		Parent = folder,
	})
	local stations = {
		{ name = "Merchant", action = "Browse", x = -32 },
		{ name = "Relic Forge", action = "Infuse", x = -12 },
		{ name = "Relic Exchange", action = "Trade", x = 12 },
		{ name = "Archipelago", action = "Open the chart", x = 32 },
	}
	for _, s in stations do
		local stall = part({
			Name = s.name,
			Size = Vector3.new(10, 8, 7),
			Position = center + Vector3.new(s.x, 4, -12),
			Transparency = 1,
		})
		prompt(stall, s.name, s.action)
		stall.Parent = folder
		CollectionService:AddTag(stall, "Stall")
	end
end

World.SeaLevel = -30

function World.buildEnvironment()
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(28, 168, 176)
	terrain.WaterWaveSize = 0.16
	terrain.WaterWaveSpeed = 9
	terrain.WaterTransparency = 0.55
	terrain.WaterReflectance = 0.35
	terrain:FillBlock(CFrame.new(150, World.SeaLevel - 6, 150), Vector3.new(1800, 12, 1800), Enum.Material.Water)
	Lighting.ClockTime = 9.6
	Lighting.GeographicLatitude = 28
end

-- Weather for the hourly world boss. The client turns the attribute into sky, light and rain.
function World.setWeather(weather: string?)
	Workspace:SetAttribute("Weather", weather or "")
end

return World
