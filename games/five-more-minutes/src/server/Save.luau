--!strict
-- Loads and saves a player's profile. In a place without data stores it keeps it in memory for this server.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Things = require(ReplicatedStorage.Shared.Sim.Things)

local Save = {}

local function read(raw: any): Profile.Data
	return Profile.read(raw, Config, Things)
end

local memory: { [number]: any } = {}
local store: DataStore? = nil
local tried = false

local function open(): DataStore?
	if not tried then
		tried = true
		-- an unpublished place has no data stores; asking would only fill the output
		if game.GameId ~= 0 and not RunService:IsStudio() then
			local ok, s = pcall(function()
				return DataStoreService:GetDataStore("alarm_v1")
			end)
			store = if ok then s else nil
		end
	end
	return store
end

-- ok is false when the store could not be read: then nothing may be written over it either.
function Save.load(id: number): (Profile.Data, boolean)
	local s = open()
	if not s then
		return read(memory[id]), true
	end
	for try = 1, 3 do
		local ok, raw = pcall(function()
			return s:GetAsync("p" .. id)
		end)
		if ok then
			return read(raw), true
		end
		task.wait(try)
	end
	return Profile.new(), false
end

function Save.store(id: number, data: Profile.Data)
	memory[id] = HttpService:JSONDecode(HttpService:JSONEncode(data)) -- as a store would keep it
	local s = open()
	if not s then
		return
	end
	task.spawn(function()
		for try = 1, 3 do
			local ok = pcall(function()
				s:UpdateAsync("p" .. id, function(old)
					-- two servers at once: nobody loses anything
					if type(old) == "table" then
						Profile.merge(data, read(old))
					end
					return data
				end)
			end)
			if ok then
				return
			end
			task.wait(try * 2)
		end
	end)
end

function Save.forget(id: number)
	memory[id] = nil
end

return Save
