--!strict
-- Profiles: DataStore when available (every call in pcall), in-memory fallback otherwise
-- (unpublished Studio places have no DataStore access). Only banked values live here.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Clock = require(script.Parent.Clock)

type Profile = Profile.Profile

local PlayerData = {}
PlayerData.profiles = {} :: { [Player]: Profile }
PlayerData.memory = {} :: { [string]: any } -- fallback store, survives leave/rejoin in one server
PlayerData.usingDataStore = false

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("CatalystIsles_v1")
	end)
	if ok and result then
		store = result
		PlayerData.usingDataStore = true
	end
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = deepCopy(v)
	end
	return out
end

local function key(player: Player): string
	return `p_{player.UserId}`
end

local function fresh(): Profile
	return Profile.new(Clock.now(), Config.GauntletOrder, Config.StarterGauntlets, Config.Ranked.StartRating)
end

local function readSaved(player: Player): any
	local k = key(player)
	if store then
		local ok, data = pcall(function()
			return (store :: DataStore):GetAsync(k)
		end)
		if ok and data ~= nil then
			return data
		end
		if not ok then
			store = nil -- no API access (unpublished place): use memory from here on
			PlayerData.usingDataStore = false
		end
	end
	return deepCopy(PlayerData.memory[k])
end

function PlayerData.load(player: Player): Profile
	local p = Profile.migrate(readSaved(player), fresh())
	p.sessions += 1
	p.lastSeen = Clock.now()
	PlayerData.profiles[player] = p
	return p
end

function PlayerData.get(player: Player): Profile?
	return PlayerData.profiles[player]
end

function PlayerData.save(player: Player): boolean
	local p = PlayerData.profiles[player]
	if not p then
		return false
	end
	p.lastSeen = Clock.now()
	local k = key(player)
	local copy = deepCopy(p)
	PlayerData.memory[k] = copy
	if store then
		local ok = pcall(function()
			(store :: DataStore):SetAsync(k, copy)
		end)
		return ok
	end
	return true
end

-- Tester: wipe the stored profile (simulates a brand-new account).
function PlayerData.reset(player: Player): Profile
	local k = key(player)
	PlayerData.memory[k] = nil
	if store then
		pcall(function()
			(store :: DataStore):RemoveAsync(k)
		end)
	end
	local p = fresh()
	PlayerData.profiles[player] = p
	return p
end

function PlayerData.release(player: Player)
	PlayerData.save(player)
	PlayerData.profiles[player] = nil
end

return PlayerData
