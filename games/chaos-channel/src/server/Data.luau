--!strict
-- Player saves. DataStore calls are pcall-wrapped; an unpublished place (GameId 0) or any
-- failure falls back to an in-memory store that survives leave/rejoin for this server.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Clock = require(script.Parent.Clock)

local Data = {}

local profiles: { [Player]: Profile.Data } = {}
local memory: { [number]: any } = {}
local store: DataStore? = nil

if game.GameId ~= 0 then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("ChaosChannel_v2")
	end)
	if ok then
		store = result
	end
end

local function deepCopy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = deepCopy(x)
	end
	return out
end

local function key(player: Player): string
	return "p_" .. tostring(player.UserId)
end

function Data.usingDataStore(): boolean
	return store ~= nil
end

function Data.load(player: Player): Profile.Data
	local raw: any = nil
	local s = store
	if s then
		local ok, result = pcall(function()
			return s:GetAsync(key(player))
		end)
		if ok then
			raw = result
		end
	end
	if raw == nil then
		raw = deepCopy(memory[player.UserId])
	end
	local p = Profile.migrate(raw, Clock.now())
	profiles[player] = p
	return p
end

function Data.get(player: Player): Profile.Data?
	return profiles[player]
end

function Data.save(player: Player): boolean
	local p = profiles[player]
	if not p then
		return false
	end
	p.lastSeen = Clock.now()
	memory[player.UserId] = deepCopy(p)
	local s = store
	if s then
		local snapshot = deepCopy(p)
		local ok = pcall(function()
			s:SetAsync(key(player), snapshot)
		end)
		return ok
	end
	return true
end

-- Tester: wipe the live profile (as if a brand-new player) without touching the saved copy.
function Data.reset(player: Player): Profile.Data
	local p = Profile.new(Clock.now())
	profiles[player] = p
	return p
end

function Data.release(player: Player)
	Data.save(player)
	profiles[player] = nil
end

function Data.all(): { [Player]: Profile.Data }
	return profiles
end

return Data
