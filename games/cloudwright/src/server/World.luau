--!strict
-- Builds the Cloudwright sky world from pure engine primitives:
-- Lighting/Atmosphere, Cloud Sea, 4 Sky Docks with Bazaar Traders,
-- 16 Floating Islands with Sky Relics, Storm Wall ring, and Wreck Sites
-- with respawning salvage crates + dynamic dropped loot crates.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local WorldGen = require(ReplicatedStorage.Shared.Sim.WorldGen)

local Build = require(script.Parent.Build)

export type CrateRecord = {
	id: string,
	siteId: string,
	zoneId: string,
	position: Vector3,
	basePosition: Vector3,
	available: boolean,
	respawnAt: number,
	expiresAt: number?,
	customCrate: any?,
	part: BasePart,
	tutorial: boolean,
}

export type DockRecord = {
	id: string,
	name: string,
	zone: string,
	position: Vector3,
}

export type SiteRecord = {
	id: string,
	zone: string,
	position: Vector3,
	tutorial: boolean,
}

local World = {}

local worldFolder: Folder = Build.folder(workspace, "World")
local cratesFolder: Folder = Build.folder(workspace, "Crates")
local shipsFolder: Folder = Build.folder(workspace, "Ships")
local creaturesFolder: Folder = Build.folder(workspace, "Creatures")

World.WorldFolder = worldFolder
World.CratesFolder = cratesFolder
World.ShipsFolder = shipsFolder
World.CreaturesFolder = creaturesFolder

local cratesById: { [string]: CrateRecord } = {}
local sitesList: { SiteRecord } = {}
local docksList: { DockRecord } = {}
local nextLootId = 1

local ZONE_COLORS: { [string]: Color3 } = {
	calm = Color3.fromRGB(122, 184, 118),
	gale = Color3.fromRGB(168, 152, 114),
	contested = Color3.fromRGB(186, 86, 72),
	abyss = Color3.fromRGB(108, 86, 178),
}

local function setupAtmosphere()
	local existingAtmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local atmosphere = if existingAtmo then existingAtmo else Instance.new("Atmosphere")
	atmosphere.Parent = Lighting
	atmosphere.Density = 0.24
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(205, 226, 245)
	atmosphere.Decay = Color3.fromRGB(140, 178, 224)
	atmosphere.Glare = 0.35
	atmosphere.Haze = 1.4

	local existingSky = Lighting:FindFirstChildOfClass("Sky")
	local sky = if existingSky then existingSky else Instance.new("Sky")
	sky.Parent = Lighting
	sky.SunAngularSize = 18
	sky.StarCount = 1500
	sky.CelestialBodiesShown = true

	local existingBloom = Lighting:FindFirstChildOfClass("BloomEffect")
	local bloom = if existingBloom then existingBloom else Instance.new("BloomEffect")
	bloom.Parent = Lighting
	bloom.Intensity = 0.25
	bloom.Size = 20
	bloom.Threshold = 1.15
end

local function buildCloudSea(rng: any)
	local cloudFolder = Build.folder(worldFolder, "CloudSea")
	-- Main soft cloud deck far below the docks
	Build.part(cloudFolder, "CloudFloor", Vector3.new(2048, 8, 2048), CFrame.new(0, Config.World.CloudSea - 4, 0), {
		color = Color3.fromRGB(238, 244, 252),
		material = Enum.Material.SmoothPlastic,
		collide = false,
		query = false,
		transparency = 0.15,
	})
	-- Outer cloud tiles covering the Abyssal Isles radius (~2800 studs)
	local offsets = {
		{ 2048, 0 },
		{ -2048, 0 },
		{ 0, 2048 },
		{ 0, -2048 },
		{ 2048, 2048 },
		{ -2048, 2048 },
		{ 2048, -2048 },
		{ -2048, -2048 },
	}
	for index, offset in offsets do
		Build.part(
			cloudFolder,
			"CloudTile_" .. tostring(index),
			Vector3.new(2048, 8, 2048),
			CFrame.new(offset[1], Config.World.CloudSea - 6, offset[2]),
			{
				color = Color3.fromRGB(228, 236, 248),
				material = Enum.Material.SmoothPlastic,
				collide = false,
				query = false,
				transparency = 0.22,
			}
		)
	end

	-- Scattered fluffy volumetric cloud puffs across the sky
	for index = 1, 70 do
		local angle = Rng.range(rng, 0, math.pi * 2)
		local radius = Rng.range(rng, 140, 2500)
		local altitude = Rng.range(rng, 12, 65)
		local width = Rng.range(rng, 45, 130)
		local height = Rng.range(rng, 12, 26)
		Build.part(
			cloudFolder,
			"CloudPuff_" .. tostring(index),
			Vector3.new(width, height, width * 0.8),
			CFrame.new(math.cos(angle) * radius, altitude, math.sin(angle) * radius),
			{
				color = Color3.fromRGB(244, 248, 255),
				material = Enum.Material.SmoothPlastic,
				collide = false,
				query = false,
				transparency = 0.35,
			}
		)
	end
end

local function buildDock(dockDef: any)
	local dockFolder = Build.folder(worldFolder, "Dock_" .. dockDef.id)
	local position = Vector3.new(dockDef.pos[1], dockDef.pos[2], dockDef.pos[3])
	local accent = ZONE_COLORS[dockDef.zone] or Color3.fromRGB(110, 190, 240)

	-- Floating rock underside
	Build.part(dockFolder, "RockBase", Vector3.new(58, 18, 58), CFrame.new(position + Vector3.new(0, -10, 0)), {
		color = Color3.fromRGB(98, 94, 88),
		material = Enum.Material.Slate,
	})
	Build.part(dockFolder, "RockSpire", Vector3.new(34, 22, 34), CFrame.new(position + Vector3.new(0, -28, 0)), {
		color = Color3.fromRGB(78, 76, 72),
		material = Enum.Material.Slate,
	})

	-- Main timber & stone deck
	local deck = Build.part(dockFolder, "Deck", Vector3.new(64, 3, 64), CFrame.new(position), {
		color = Color3.fromRGB(154, 122, 86),
		material = Enum.Material.WoodPlanks,
	})

	-- Landing piers extending north & east so ships can pull alongside easily
	Build.part(dockFolder, "PierNorth", Vector3.new(12, 2, 32), CFrame.new(position + Vector3.new(0, 0.2, -42)), {
		color = Color3.fromRGB(138, 106, 72),
		material = Enum.Material.WoodPlanks,
	})
	Build.part(dockFolder, "PierEast", Vector3.new(32, 2, 12), CFrame.new(position + Vector3.new(42, 0.2, 0)), {
		color = Color3.fromRGB(138, 106, 72),
		material = Enum.Material.WoodPlanks,
	})

	-- Hangar arch gantry
	Build.part(dockFolder, "GantryLeft", Vector3.new(3, 22, 3), CFrame.new(position + Vector3.new(-16, 12, -16)), {
		color = Color3.fromRGB(84, 92, 102),
		material = Enum.Material.Metal,
	})
	Build.part(dockFolder, "GantryRight", Vector3.new(3, 22, 3), CFrame.new(position + Vector3.new(16, 12, -16)), {
		color = Color3.fromRGB(84, 92, 102),
		material = Enum.Material.Metal,
	})
	Build.part(dockFolder, "GantryBeam", Vector3.new(36, 3, 4), CFrame.new(position + Vector3.new(0, 23, -16)), {
		color = Color3.fromRGB(196, 154, 68),
		material = Enum.Material.Metal,
	})

	-- Sky beacon tower + glowing lantern so docks are visible from far away
	Build.part(dockFolder, "BeaconMast", Vector3.new(4, 38, 4), CFrame.new(position + Vector3.new(-22, 20, 18)), {
		color = Color3.fromRGB(115, 118, 125),
		material = Enum.Material.Metal,
	})
	local lantern =
		Build.part(dockFolder, "BeaconLantern", Vector3.new(8, 8, 8), CFrame.new(position + Vector3.new(-22, 42, 18)), {
			color = accent,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			collide = false,
		})
	Build.billboard(lantern, dockDef.name .. " (Sky Dock)", 10, Color3.fromRGB(255, 244, 200), 900, 280)

	-- Soft sky-dock ring indicator
	Build.part(dockFolder, "DockRing", Vector3.new(14, 1.5, 14), CFrame.new(position + Vector3.new(0, 2, 0)), {
		color = accent,
		material = Enum.Material.Neon,
		transparency = 0.5,
		collide = false,
	})

	-- Haven Spire gets the Sky Bazaar stalls and named Trader NPCs
	if dockDef.id == "haven" then
		local shirts = {
			Color3.fromRGB(186, 72, 62),
			Color3.fromRGB(54, 126, 178),
			Color3.fromRGB(64, 152, 98),
		}
		for index, traderName in Config.Bots.TraderNames :: { string } do
			local stallPos = position + Vector3.new(-16 + (index - 1) * 16, 4.2, 14)
			Build.part(
				dockFolder,
				"Stall_" .. tostring(index),
				Vector3.new(10, 3, 4),
				CFrame.new(stallPos + Vector3.new(0, -1, -2.5)),
				{
					color = Color3.fromRGB(132, 92, 54),
					material = Enum.Material.Wood,
				}
			)
			Build.part(
				dockFolder,
				"Awning_" .. tostring(index),
				Vector3.new(11, 0.8, 6),
				CFrame.new(stallPos + Vector3.new(0, 4.6, -1.5)),
				{
					color = shirts[(index - 1) % #shirts + 1],
					material = Enum.Material.Fabric,
					collide = false,
				}
			)
			local _, torso = Build.figure(
				dockFolder,
				"Trader_" .. traderName,
				CFrame.new(stallPos),
				shirts[(index - 1) % #shirts + 1],
				true
			)
			Build.billboard(torso, traderName .. " (Bazaar)", 4.2, Color3.fromRGB(255, 224, 128), 160, 200)
		end
	end

	-- Keep deck accessible for SpawnLocation safety
	deck:SetAttribute("DockId", dockDef.id)
	table.insert(docksList, {
		id = dockDef.id,
		name = dockDef.name,
		zone = dockDef.zone,
		position = position,
	})
end

local function createCratePart(
	id: string,
	position: Vector3,
	zoneId: string,
	tutorial: boolean,
	customCrate: any?
): BasePart
	local crateColor = if customCrate and customCrate.mutation
		then Color3.fromRGB(255, 196, 64)
		elseif tutorial then Color3.fromRGB(255, 214, 92)
		elseif zoneId == "abyss" then Color3.fromRGB(186, 120, 255)
		elseif zoneId == "contested" then Color3.fromRGB(255, 112, 92)
		elseif zoneId == "gale" then Color3.fromRGB(120, 216, 255)
		else Color3.fromRGB(240, 178, 86)

	local part = Build.part(cratesFolder, id, Vector3.new(5, 5, 5), CFrame.new(position), {
		color = crateColor,
		material = if tutorial or (customCrate and customCrate.mutation)
			then Enum.Material.Neon
			else Enum.Material.WoodPlanks,
		collide = false,
	})
	part:SetAttribute("CrateId", id)
	part:SetAttribute("ZoneId", zoneId)

	local highlight = Instance.new("Highlight")
	highlight.FillColor = crateColor
	highlight.FillTransparency = 0.72
	highlight.OutlineColor = Color3.fromRGB(255, 245, 200)
	highlight.OutlineTransparency = 0.2
	highlight.Adornee = part
	highlight.Parent = part

	if tutorial or (customCrate and customCrate.mutation) then
		Build.emitter(part, crateColor, 10, 1.4, 4, 1.2)
	end

	return part
end

local function buildWrecks(rng: any)
	local wreckFolder = Build.folder(worldFolder, "Wrecks")
	local generatedSites = WorldGen.sites(Config, rng, 4242)

	for _, site in generatedSites do
		local sitePos = Vector3.new(site.x, site.y, site.z)
		table.insert(sitesList, {
			id = site.id,
			zone = site.zone,
			position = sitePos,
			tutorial = site.tutorial,
		})

		local model = Instance.new("Model")
		model.Name = "Wreck_" .. site.id
		model.Parent = wreckFolder

		local yaw = Rng.range(rng, 0, math.pi * 2)
		local tilt = Rng.range(rng, -0.35, 0.35)
		local centerCf = CFrame.new(sitePos) * CFrame.Angles(tilt, yaw, tilt * 0.6)

		-- Broken airship ribs and hull keel
		local hullColor = if site.zone == "abyss"
			then Color3.fromRGB(78, 66, 112)
			elseif site.zone == "contested" then Color3.fromRGB(118, 64, 58)
			else Color3.fromRGB(110, 84, 62)

		local keel = Build.part(model, "Keel", Vector3.new(10, 4, 34), centerCf, {
			color = hullColor,
			material = Enum.Material.WoodPlanks,
		})
		Build.part(
			model,
			"BrokenMast",
			Vector3.new(2, 22, 2),
			centerCf * CFrame.new(0, 11, -3) * CFrame.Angles(0.25, 0, 0.18),
			{
				color = Color3.fromRGB(92, 70, 50),
				material = Enum.Material.Wood,
			}
		)
		Build.part(
			model,
			"TatteredSail",
			Vector3.new(14, 10, 0.6),
			centerCf * CFrame.new(2, 14, -4) * CFrame.Angles(0.2, 0.1, -0.15),
			{
				color = Color3.fromRGB(224, 212, 186),
				material = Enum.Material.Fabric,
				collide = false,
			}
		)

		if site.tutorial then
			Build.billboard(keel, "Starter Wreck - Grapple Crates (F)", 14, Color3.fromRGB(255, 232, 120), 420, 300)
		else
			local labelText = if site.zone == "contested"
				then "Contested Wreck (2x)"
				elseif site.zone == "abyss" then "Abyssal Wreck"
				elseif site.zone == "gale" then "Gale Wreck"
				else "Sky Wreck"
			Build.billboard(keel, labelText, 12, Color3.fromRGB(235, 240, 255), 320, 220)
		end

		-- Spawn salvage crates orbiting the wreck
		for crateIndex = 1, site.crates do
			local angle = (crateIndex / site.crates) * math.pi * 2 + Rng.range(rng, -0.25, 0.25)
			local dist = Rng.range(rng, 14, 24)
			local heightOffset = Rng.range(rng, -4, 9)
			local cratePos = sitePos + Vector3.new(math.cos(angle) * dist, heightOffset, math.sin(angle) * dist)
			local crateId = string.format("%s_c%d", site.id, crateIndex)
			local part = createCratePart(crateId, cratePos, site.zone, site.tutorial, nil)
			cratesById[crateId] = {
				id = crateId,
				siteId = site.id,
				zoneId = site.zone,
				position = cratePos,
				basePosition = cratePos,
				available = true,
				respawnAt = 0,
				expiresAt = nil,
				customCrate = nil,
				part = part,
				tutorial = site.tutorial,
			}
		end
	end
end

local function buildIslands(rng: any)
	local islandFolder = Build.folder(worldFolder, "Islands")
	local generatedIslands = WorldGen.islands(Config, rng, 4242)

	for index, island in generatedIslands do
		local position = Vector3.new(island.x, island.y, island.z)
		local radius = island.r
		local topColor = ZONE_COLORS[island.zone] or Color3.fromRGB(112, 176, 112)

		Build.part(
			islandFolder,
			"IslandTop_" .. tostring(index),
			Vector3.new(radius * 1.6, 8, radius * 1.6),
			CFrame.new(position),
			{
				color = topColor,
				material = Enum.Material.Grass,
			}
		)
		Build.part(
			islandFolder,
			"IslandRock_" .. tostring(index),
			Vector3.new(radius * 1.25, radius * 0.7, radius * 1.25),
			CFrame.new(position + Vector3.new(0, -radius * 0.35 - 3, 0)),
			{
				color = Color3.fromRGB(108, 102, 96),
				material = Enum.Material.Slate,
			}
		)

		-- Decorative spire or tree
		Build.part(
			islandFolder,
			"IslandPillar_" .. tostring(index),
			Vector3.new(6, 18, 6),
			CFrame.new(position + Vector3.new(radius * 0.25, 12, -radius * 0.15)),
			{
				color = Color3.fromRGB(154, 150, 144),
				material = Enum.Material.Rock,
			}
		)

		-- Glowing Sky Relic crate on each island
		if Config.World.RelicPerIsland > 0 then
			local relicPos = position + Vector3.new(0, 7.5, 0)
			local crateId = string.format("island_%d_relic", index)
			local part = createCratePart(crateId, relicPos, island.zone, false, nil)
			Build.billboard(part, "Island Relic", 5.5, Color3.fromRGB(220, 240, 255), 220, 160)
			cratesById[crateId] = {
				id = crateId,
				siteId = "island_" .. tostring(index),
				zoneId = island.zone,
				position = relicPos,
				basePosition = relicPos,
				available = true,
				respawnAt = 0,
				expiresAt = nil,
				customCrate = nil,
				part = part,
				tutorial = false,
			}
		end
	end
end

local function buildStormWall()
	local wallFolder = Build.folder(worldFolder, "StormWall")
	local wallRadius = Config.World.StormWallRadius
	local segments = 24
	for index = 1, segments do
		local angle = (index / segments) * math.pi * 2
		local x = math.sin(angle) * wallRadius
		local z = -math.cos(angle) * wallRadius
		local cf = CFrame.new(x, 260, z) * CFrame.Angles(0, -angle, 0)

		Build.part(wallFolder, "StormPillar_" .. tostring(index), Vector3.new(360, 460, 48), cf, {
			color = Color3.fromRGB(48, 56, 86),
			material = Enum.Material.SmoothPlastic,
			transparency = 0.62,
			collide = false,
			query = false,
		})

		-- Electric lightning core every second segment
		if index % 2 == 0 then
			local bolt = Build.part(wallFolder, "StormBolt_" .. tostring(index), Vector3.new(8, 340, 8), cf, {
				color = Color3.fromRGB(120, 200, 255),
				material = Enum.Material.Neon,
				transparency = 0.25,
				collide = false,
				query = false,
			})
			if index % 6 == 0 then
				Build.billboard(bolt, "STORM WALL (Needs Storm Keel)", 110, Color3.fromRGB(140, 215, 255), 950, 320)
			end
		end
	end
end

function World.init()
	local rng = Rng.new(4242)
	setupAtmosphere()
	buildCloudSea(rng)
	for _, dockDef in Config.World.Docks :: { any } do
		buildDock(dockDef)
	end
	buildWrecks(rng)
	buildIslands(rng)
	buildStormWall()
end

function World.getDocks(): { DockRecord }
	return docksList
end

function World.getSites(): { SiteRecord }
	return sitesList
end

function World.getCrates(): { [string]: CrateRecord }
	return cratesById
end

function World.zoneAt(x: number, z: number): any
	return WorldGen.zoneAt(Config, x, z) or Config.World.Zones[1]
end

function World.inStormWall(x: number, z: number): boolean
	return WorldGen.inStormWall(Config, x, z)
end

function World.windAt(
	x: number,
	z: number,
	elapsedSeconds: number,
	surgeActive: boolean,
	gustResist: number
): { windX: number, windZ: number }
	local zone = World.zoneAt(x, z)
	local baseWind = zone.wind + (if surgeActive then 5 else 0)
	local gustStrength = (zone.gust + (if surgeActive then 4 else 0)) * (1 - math.clamp(gustResist, 0, 0.95))
	local gustWave = math.sin(elapsedSeconds * 0.45 + x * 0.004)
	local speed = baseWind + gustStrength * gustWave
	local dirAngle = elapsedSeconds * 0.03
	return {
		windX = math.cos(dirAngle) * speed,
		windZ = math.sin(dirAngle) * speed,
	}
end

-- Spawns a temporary floating loot crate (from whales, leviathans, or sunk ships).
function World.spawnLootCrate(position: Vector3, zoneId: string, customCrate: any?, now: number): CrateRecord
	local crateId = "loot_" .. tostring(nextLootId)
	nextLootId += 1
	local part = createCratePart(crateId, position, zoneId, false, customCrate)
	local label = if customCrate and customCrate.mutation
		then string.upper(tostring(customCrate.mutation)) .. " CRATE"
		else "Dropped Salvage"
	Build.billboard(part, label, 5, Color3.fromRGB(255, 232, 130), 260, 190)

	local record: CrateRecord = {
		id = crateId,
		siteId = "loot",
		zoneId = zoneId,
		position = position,
		basePosition = position,
		available = true,
		respawnAt = 0,
		expiresAt = now + 120,
		customCrate = customCrate,
		part = part,
		tutorial = false,
	}
	cratesById[crateId] = record
	return record
end

-- Marks a crate collected; permanent wreck crates respawn after CrateRespawn seconds.
function World.takeCrate(crateId: string, now: number): CrateRecord?
	local record = cratesById[crateId]
	if not record or not record.available then
		return nil
	end
	record.available = false
	if record.expiresAt then
		cratesById[crateId] = nil
		if record.part.Parent then
			record.part:Destroy()
		end
	else
		record.respawnAt = now + Config.World.CrateRespawn
		record.part.Transparency = 1
		record.part.CFrame = CFrame.new(record.basePosition + Vector3.new(0, -500, 0))
	end
	return record
end

-- Finds the closest available crate within `maxRange` of `origin`.
function World.nearestCrate(origin: Vector3, maxRange: number): CrateRecord?
	local best: CrateRecord? = nil
	local bestDist = maxRange
	for _, record in cratesById do
		if record.available then
			local dist = (record.position - origin).Magnitude
			if dist <= bestDist then
				bestDist = dist
				best = record
			end
		end
	end
	return best
end

-- Updates crate bobbing, respawns, and loot expiration.
function World.step(now: number, elapsedSeconds: number)
	local expiredIds: { string } = {}
	for crateId, record in cratesById do
		if record.available then
			local bob = math.sin(elapsedSeconds * 1.8 + record.basePosition.X * 0.05) * 1.1
			local newPos = record.basePosition + Vector3.new(0, bob, 0)
			record.position = newPos
			record.part.CFrame = CFrame.new(newPos) * CFrame.Angles(0, elapsedSeconds * 0.6, 0)
			if record.expiresAt and now >= record.expiresAt then
				table.insert(expiredIds, crateId)
			end
		elseif record.respawnAt > 0 and now >= record.respawnAt then
			record.available = true
			record.respawnAt = 0
			record.part.Transparency = 0
			record.part.CFrame = CFrame.new(record.basePosition)
		end
	end
	for _, crateId in expiredIds do
		local record = cratesById[crateId]
		if record and record.part.Parent then
			record.part:Destroy()
		end
		cratesById[crateId] = nil
	end
end

return World
