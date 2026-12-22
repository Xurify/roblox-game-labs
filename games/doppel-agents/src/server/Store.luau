--!strict
-- Safe DataStore wrapper with in-memory fallback for unpublished local Studio places.
-- Also tracks per-player clock offsets so the Tester Panel can fast-forward time.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dossier = require(Shared.Sim.Dossier)
local Economy = require(Shared.Sim.Economy)

export type Profile = Economy.Profile

local Store = {}

local DATASTORE_NAME = "DoppelAgents_v1"
local dataStore: DataStore? = nil
local memoryStore: { [number]: Profile } = {}
local profiles: { [number]: Profile } = {}
local timeOffsets: { [number]: number } = {}
local globalTimeOffset = 0
local dataStoreAvailable = false

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok and result then
		dataStore = result
		dataStoreAvailable = true
	else
		warn("[Doppel Agents] DataStore unavailable; using in-memory profiles.")
	end
end

function Store.now(player: Player?): number
	local offset = globalTimeOffset
	if player then
		offset += timeOffsets[player.UserId] or 0
	end
	return os.time() + offset
end

function Store.globalNow(): number
	return os.time() + globalTimeOffset
end

function Store.shiftGlobal(seconds: number)
	globalTimeOffset += seconds
end

function Store.shiftPlayer(player: Player, seconds: number)
	timeOffsets[player.UserId] = (timeOffsets[player.UserId] or 0) + seconds
end

function Store.getOffset(player: Player): number
	return globalTimeOffset + (timeOffsets[player.UserId] or 0)
end

local away: { [number]: number } = {}

local function cloneValue(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy: { [any]: any } = {}
	for key, entry in value do
		copy[key] = cloneValue(entry)
	end
	return copy
end

function Store.load(player: Player): Profile
	local userId = player.UserId
	local currentTime = Store.now(player)
	local raw: any = nil

	if dataStoreAvailable and dataStore then
		local ok, result = pcall(function()
			return (dataStore :: DataStore):GetAsync("u_" .. tostring(userId))
		end)
		if ok then
			raw = result
		else
			dataStoreAvailable = false
		end
	end

	if raw == nil and memoryStore[userId] ~= nil then
		raw = cloneValue(memoryStore[userId])
	end

	local profile = Economy.migrate(raw, currentTime, Config.Economy)
	profile.dossier = Dossier.book(profile.dossier)
	away[userId] = if raw == nil then 0 else math.max(0, currentTime - profile.lastLogin)
	profile.lastLogin = currentTime
	profiles[userId] = profile
	memoryStore[userId] = cloneValue(profile)
	return profile
end

-- How long this player had been gone when they walked in.
function Store.away(player: Player): number
	return away[player.UserId] or 0
end

function Store.get(player: Player): Profile
	local profile = profiles[player.UserId]
	if not profile then
		return Store.load(player)
	end
	return profile
end

function Store.save(player: Player)
	local userId = player.UserId
	local profile = profiles[userId]
	if not profile then
		return
	end
	profile.lastLogin = Store.now(player)
	memoryStore[userId] = cloneValue(profile)

	if dataStoreAvailable and dataStore then
		pcall(function()
			(dataStore :: DataStore):SetAsync("u_" .. tostring(userId), profile)
		end)
	end
end

function Store.unload(player: Player)
	Store.save(player)
	profiles[player.UserId] = nil
	timeOffsets[player.UserId] = nil
	away[player.UserId] = nil
end

function Store.reset(player: Player): Profile
	local userId = player.UserId
	local currentTime = Store.now(player)
	local profile = Economy.newProfile(currentTime, Config.Economy)
	profiles[userId] = profile
	memoryStore[userId] = cloneValue(profile)
	if dataStoreAvailable and dataStore then
		pcall(function()
			(dataStore :: DataStore):SetAsync("u_" .. tostring(userId), profile)
		end)
	end
	return profile
end

-- Saved, gone for a while, back again (tester).
function Store.leave(player: Player, seconds: number)
	Store.save(player)
	profiles[player.UserId] = nil
	Store.shiftPlayer(player, seconds)
	Store.load(player)
end

function Store.reload(player: Player): Profile
	Store.save(player)
	profiles[player.UserId] = nil
	return Store.load(player)
end

return Store
