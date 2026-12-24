--!strict
-- Loads and saves a player's profile. In a place without data stores it keeps it in memory for this server.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Profile = require(ReplicatedStorage.Shared.Sim.Profile)

local Save = {}

local memory: { [number]: any } = {}
local store: DataStore? = nil
local tried = false

local function open(): DataStore?
	if not tried then
		tried = true
		-- an unpublished place has no data stores; asking would only fill the output
		if game.GameId ~= 0 and not RunService:IsStudio() then
			local ok, s = pcall(function()
				return DataStoreService:GetDataStore("bus_v2")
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
		return Profile.read(memory[id]), true
	end
	for try = 1, 3 do
		local ok, raw = pcall(function()
			return s:GetAsync("p" .. id)
		end)
		if ok then
			return Profile.read(raw), true
		end
		task.wait(try)
	end
	return Profile.new(), false
end

-- One writer for each player, and it always writes the newest: a slow second try can never put an old profile over a new one.
local waiting: { [number]: any } = {}
local writing: { [number]: boolean } = {}
local function write(s: DataStore, id: number)
	writing[id] = true
	local tries = 0
	while waiting[id] do
		local copy = waiting[id]
		waiting[id] = nil
		local ok = pcall(function()
			s:SetAsync("p" .. id, copy)
		end)
		tries = if ok then 0 else tries + 1
		if not ok and tries < 5 then
			waiting[id] = waiting[id] or copy
			task.wait(tries * 2)
		end
	end
	writing[id] = nil
end

function Save.store(id: number, data: Profile.Data)
	local copy = HttpService:JSONDecode(HttpService:JSONEncode(data)) -- as a store would keep it
	memory[id] = copy
	local s = open()
	if s then
		waiting[id] = copy
		if not writing[id] then
			task.spawn(write, s, id)
		end
	end
end

-- when the server closes: waits until everything is written, at most so many seconds
function Save.flush(seconds: number)
	local till = os.clock() + seconds
	while next(writing) and os.clock() < till do
		task.wait(0.2)
	end
end

function Save.forget(id: number)
	memory[id] = nil
end

return Save
