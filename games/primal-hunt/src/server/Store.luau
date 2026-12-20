--!strict
-- Safe persistence layer with pcall-wrapped DataStore and automatic in-memory fallback
-- for unpublished local Studio places. Also tracks Studio Tester time offsets and forced events.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Store = {}

local STORE_NAME = "PrimalHuntProfiles_v1"

local dataStore: DataStore? = nil
local memoryStore: { [string]: any } = {}
local timeOffset = 0
local forcedEvents: { [string]: number } = {}

if not RunService:IsStudio() then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		dataStore = result
	end
end

local function cloneTable(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = cloneTable(v)
	end
	return copy
end

function Store.now(): number
	return os.time() + timeOffset
end

function Store.skipTime(seconds: number)
	timeOffset += seconds
end

function Store.getForcedEvents(): { [string]: number }
	return forcedEvents
end

function Store.forceEvent(eventId: string, durationSeconds: number)
	forcedEvents[eventId] = Store.now() + durationSeconds
end

function Store.clearForcedEvents()
	table.clear(forcedEvents)
end

function Store.keyFor(player: Player): string
	return "p_" .. tostring(player.UserId)
end

function Store.load(Economy: any, player: Player): any
	local key = Store.keyFor(player)
	local raw: any = nil
	if dataStore ~= nil then
		local ok, result = pcall(function()
			return (dataStore :: DataStore):GetAsync(key)
		end)
		if ok then
			raw = result
		end
	end
	if raw == nil then
		raw = cloneTable(memoryStore[key])
	end
	return Economy.migrate(raw, Store.now())
end

function Store.save(player: Player, profile: any): boolean
	local key = Store.keyFor(player)
	local snapshot = cloneTable(profile)
	memoryStore[key] = snapshot
	if dataStore ~= nil then
		local ok = pcall(function()
			(dataStore :: DataStore):SetAsync(key, snapshot)
		end)
		return ok
	end
	return true
end

-- Used by the Studio Tester Panel to simulate leaving and rejoining cleanly.
function Store.simulateRejoin(Economy: any, player: Player, currentProfile: any): any
	Store.save(player, currentProfile)
	return Store.load(Economy, player)
end

return Store
