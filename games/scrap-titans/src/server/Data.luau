--!strict
-- Player saves. DataStore when available (published place with API access),
-- otherwise an in-memory store so Studio never errors.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)

export type Profile = Profile.Profile

local Data = {}

Data.profiles = {} :: { [Player]: Profile }
Data.dirty = {} :: { [Player]: boolean }

local memory: { [number]: string } = {}
local store: GlobalDataStore? = nil
local storeOk = true

local function getStore(): GlobalDataStore?
	if not storeOk then
		return nil
	end
	if store then
		return store
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("ScrapTitans_v1")
	end)
	if ok and result then
		store = result
		return result
	end
	storeOk = false
	return nil
end

local function keyOf(player: Player): string
	return "p_" .. tostring(player.UserId)
end

local function readRaw(player: Player): any
	local s = getStore()
	if s then
		local ok, result = pcall(function()
			return s:GetAsync(keyOf(player))
		end)
		if ok then
			if result ~= nil then
				return result
			end
		else
			storeOk = false
		end
	end
	local saved = memory[player.UserId]
	if saved then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(saved)
		end)
		if ok then
			return decoded
		end
	end
	return nil
end

function Data.load(player: Player, now: number): (Profile, boolean)
	local raw = readRaw(player)
	local fresh = raw == nil
	local p = Profile.migrate(raw, now, Config.Economy.StartCoins, Config.Economy.StartScrap)
	Data.profiles[player] = p
	Data.dirty[player] = true
	return p, fresh
end

function Data.get(player: Player): Profile?
	return Data.profiles[player]
end

function Data.markDirty(player: Player)
	Data.dirty[player] = true
end

function Data.save(player: Player, now: number)
	local p = Data.profiles[player]
	if p == nil then
		return
	end
	p.lastSeen = now
	local okEncode, encoded = pcall(function()
		return HttpService:JSONEncode(p)
	end)
	if okEncode then
		memory[player.UserId] = encoded
	end
	local s = getStore()
	if s then
		local ok = pcall(function()
			s:SetAsync(keyOf(player), p)
		end)
		if not ok then
			storeOk = false
		end
	end
end

-- Tester: forget the live copy (as if the player left the server).
function Data.release(player: Player)
	Data.profiles[player] = nil
	Data.dirty[player] = nil
end

-- Tester: wipe everything for this player.
function Data.wipe(player: Player, now: number): Profile
	memory[player.UserId] = nil
	local p = Profile.new(now, Config.Economy.StartCoins, Config.Economy.StartScrap)
	Data.profiles[player] = p
	local s = getStore()
	if s then
		pcall(function()
			s:RemoveAsync(keyOf(player))
		end)
	end
	Data.dirty[player] = true
	return p
end

function Data.saveAll(now: number)
	for _, player in Players:GetPlayers() do
		Data.save(player, now)
	end
end

function Data.usingDataStore(): boolean
	return storeOk and store ~= nil
end

return Data
