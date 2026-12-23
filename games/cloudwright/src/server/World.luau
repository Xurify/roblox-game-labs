--!strict
-- Owns the sky's gameplay geometry: invisible colliders for docks, isles and wrecks, wind,
-- and every crate record (respawning salvage, isle relics, dropped loot).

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

World.StrongboxLift = 11
World.WorldFolder = worldFolder
World.CratesFolder = cratesFolder
World.ShipsFolder = shipsFolder
World.CreaturesFolder = creaturesFolder

local cratesById: { [string]: CrateRecord } = {}
local sitesList: { SiteRecord } = {}
local docksList: { DockRecord } = {}
export type Strongbox = { siteId: string, zoneId: string, position: Vector3, readyAt: number, part: BasePart }
local boxes: { [string]: Strongbox } = {}
local nextLootId = 1

World.Seed = 4242

local islandsList: { WorldGen.Island } = {}

-- The server owns only invisible colliders and crate records. Every client sculpts the visible world
-- from the same seed (see client/Env and client/ThingArt).
local function collider(parent: Instance, name: string, size: Vector3, cf: CFrame, shape: Enum.PartType?): BasePart
	local part = Build.part(parent, name, size, cf, {
		color = Color3.fromRGB(138, 90, 59),
		material = Enum.Material.WoodPlanks,
		shape = shape,
		transparency = 1,
	})
	part.CastShadow = false
	return part
end

local function buildDock(dockDef: any)
	local folder = Build.folder(worldFolder, "Dock_" .. dockDef.id)
	local position = Vector3.new(dockDef.pos[1], dockDef.pos[2], dockDef.pos[3])
	local lay = WorldGen.dockLayout(dockDef)
	local s = lay.scale
	local deck = collider(folder, "Deck", Vector3.new(64 * s, 3, 64 * s), CFrame.new(position))
	deck:SetAttribute("DockId", dockDef.id)
	collider(
		folder,
		"IsleTop",
		Vector3.new(20, lay.isleR * 1.86, lay.isleR * 1.86),
		CFrame.new(lay.isleX, position.Y - 10, lay.isleZ) * CFrame.Angles(0, 0, math.pi / 2),
		Enum.PartType.Cylinder
	)
	collider(
		folder,
		"Tower",
		Vector3.new(140 * s, 27 * s, 27 * s),
		CFrame.new(lay.isleX, position.Y + 70 * s, lay.isleZ) * CFrame.Angles(0, 0, math.pi / 2),
		Enum.PartType.Cylinder
	)
	table.insert(docksList, { id = dockDef.id, name = dockDef.name, zone = dockDef.zone, position = position })
end

local function createCratePart(
	id: string,
	position: Vector3,
	zoneId: string,
	tutorial: boolean,
	customCrate: any?
): BasePart
	local part = Build.part(cratesFolder, id, Vector3.new(5, 5, 5), CFrame.new(position), {
		color = Color3.fromRGB(192, 113, 58),
		material = Enum.Material.WoodPlanks,
		collide = false,
		transparency = 1,
	})
	part:SetAttribute("CrateId", id)
	part:SetAttribute("ZoneId", zoneId)
	part:SetAttribute("Tutorial", tutorial)
	if customCrate and customCrate.mutation then
		part:SetAttribute("Mutation", customCrate.mutation)
	end
	part:AddTag("Crate")
	return part
end

local function addCrate(id: string, siteId: string, zoneId: string, position: Vector3, tutorial: boolean)
	cratesById[id] = {
		id = id,
		siteId = siteId,
		zoneId = zoneId,
		position = position,
		basePosition = position,
		available = true,
		respawnAt = 0,
		expiresAt = nil,
		customCrate = nil,
		part = createCratePart(id, position, zoneId, tutorial, nil),
		tutorial = tutorial,
	}
end

local function buildWrecks(rng: any)
	local folder = Build.folder(worldFolder, "Wrecks")
	for _, site in WorldGen.sites(Config, Rng, World.Seed) do
		local sitePos = Vector3.new(site.x, site.y, site.z)
		table.insert(sitesList, { id = site.id, zone = site.zone, position = sitePos, tutorial = site.tutorial })
		local hull =
			collider(folder, "Wreck_" .. site.id, Vector3.new(16, 6, 40), CFrame.new(sitePos + Vector3.new(0, -3, 0)))
		-- Attributes tell clients where the strongbox hangs and whether it is there.
		-- It floats clear of the rigging; the first one faces the player's ship.
		local turn = if site.tutorial then math.rad(143) else site.x * 0.13 + site.z * 0.07
		local boxAt = sitePos + Vector3.new(math.cos(turn) * 25, World.StrongboxLift, math.sin(turn) * 25)
		hull:SetAttribute("StrongboxAt", boxAt)
		hull:SetAttribute("Site", site.id)
		hull:SetAttribute("Strongbox", true)
		boxes[site.id] = { siteId = site.id, zoneId = site.zone, position = boxAt, readyAt = 0, part = hull }
		for crateIndex = 1, site.crates do
			local angle = (crateIndex / site.crates) * math.pi * 2 + Rng.range(rng, -0.25, 0.25)
			local dist = Rng.range(rng, 19, 28)
			local lift = Rng.range(rng, -4, 9)
			local cratePos = sitePos + Vector3.new(math.cos(angle) * dist, lift, math.sin(angle) * dist)
			addCrate(string.format("%s_c%d", site.id, crateIndex), site.id, site.zone, cratePos, site.tutorial)
		end
	end
end

local function buildIslands()
	local folder = Build.folder(worldFolder, "Islands")
	islandsList = WorldGen.islands(Config, Rng, World.Seed)
	for index, isle in islandsList do
		collider(
			folder,
			"Isle_" .. tostring(index),
			Vector3.new(8, isle.r * 1.7, isle.r * 1.7),
			CFrame.new(isle.x, isle.y - 4, isle.z) * CFrame.Angles(0, 0, math.pi / 2),
			Enum.PartType.Cylinder
		)
		if Config.World.RelicPerIsland > 0 then
			-- Relics hover off the shore so a winch can reach them past the isle's headwind.
			local out = Vector3.new(isle.x, 0, isle.z).Unit * -(isle.r + 8)
			addCrate(
				string.format("island_%d_relic", index),
				"island_" .. tostring(index),
				isle.zone,
				Vector3.new(isle.x, isle.y + 9, isle.z) + out,
				false
			)
		end
	end
end

function World.init()
	local rng = Rng.new(4242)
	for _, dockDef in Config.World.Docks :: { any } do
		buildDock(dockDef)
	end
	buildWrecks(rng)
	buildIslands()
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
	y: number,
	z: number,
	elapsedSeconds: number,
	surgeActive: boolean,
	gustResist: number,
	hold: number?
): { windX: number, windZ: number }
	local zone = World.zoneAt(x, z)
	local baseWind = zone.wind + (if surgeActive then 5 else 0)
	local gustStrength = (zone.gust + (if surgeActive then 4 else 0)) * (1 - math.clamp(gustResist, 0, 0.95))
	local gustWave = math.sin(elapsedSeconds * 0.45 + x * 0.004)
	local speed = (baseWind + gustStrength * gustWave) * (1 - (hold or 0))
	local dirAngle = elapsedSeconds * 0.03
	local pushX, pushZ = WorldGen.repel(Config, islandsList, x, y, z)
	return {
		windX = math.cos(dirAngle) * speed + pushX,
		windZ = math.sin(dirAngle) * speed + pushZ,
	}
end

-- Spawns a temporary floating loot crate (from whales, leviathans, or sunk ships).
function World.spawnLootCrate(
	position: Vector3,
	zoneId: string,
	customCrate: any?,
	now: number,
	lasts: number?
): CrateRecord
	local crateId = "loot_" .. tostring(nextLootId)
	nextLootId += 1
	local part = createCratePart(crateId, position, zoneId, false, customCrate)

	local record: CrateRecord = {
		id = crateId,
		siteId = "loot",
		zoneId = zoneId,
		position = position,
		basePosition = position,
		available = true,
		respawnAt = 0,
		expiresAt = now + (lasts or 120),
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
		record.part:SetAttribute("Taken", true)
		record.part.CFrame = CFrame.new(record.basePosition + Vector3.new(0, -500, 0))
	end
	return record
end

function World.strongbox(siteId: string): Strongbox?
	return boxes[siteId]
end

-- Empties a wreck's strongbox if it is there; another floats up later.
function World.takeStrongbox(siteId: string, now: number): Strongbox?
	local box = boxes[siteId]
	if not box or now < box.readyAt then
		return nil
	end
	box.readyAt = now + Config.Swing.Refill
	box.part:SetAttribute("Strongbox", false)
	return box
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

-- Updates crate bobbing, respawns, and loot expiration at 10 Hz.
local lastStepAt = 0
function World.step(now: number, elapsedSeconds: number)
	if elapsedSeconds - lastStepAt < 0.1 then
		return
	end
	lastStepAt = elapsedSeconds
	for _, box in boxes do
		if box.readyAt > 0 and now >= box.readyAt then
			box.readyAt = 0
			box.part:SetAttribute("Strongbox", true)
		end
	end
	local expiredIds: { string } = {}
	for crateId, record in cratesById do
		if record.available then
			local bob = math.sin(elapsedSeconds * 1.8 + record.basePosition.X * 0.05) * 1.1
			local newPos = record.basePosition + Vector3.new(0, bob, 0)
			record.position = newPos -- the part itself stays put; clients animate the visible crate
			if record.expiresAt and now >= record.expiresAt then
				table.insert(expiredIds, crateId)
			end
		elseif record.respawnAt > 0 and now >= record.respawnAt then
			record.available = true
			record.respawnAt = 0
			record.part:SetAttribute("Taken", nil)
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
