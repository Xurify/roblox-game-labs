--!strict
-- Loads and saves a player's profile. In a place without data stores it keeps it in memory for this server.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Claim = require(ReplicatedStorage.Shared.Sim.Claim)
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
				return DataStoreService:GetDataStore("bus_v3")
			end)
			store = if ok then s else nil
		end
	end
	return store
end

local ME = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)
local TRIES = 6 -- so often another server is asked to let go, 3 seconds apart. After that it must have crashed

type Job = { data: any, last: boolean }
-- One writer for each player, and it always writes the newest: a slow second try can never put an old profile over a new one.
local waiting: { [number]: Job } = {}
local writing: { [number]: boolean } = {}

-- ok is false when the store could not be read: then nothing may be written over it either.
function Save.load(id: number): (Profile.Data, boolean)
	local s = open()
	if not s then
		return Profile.read(memory[id]), true
	end
	-- somebody who left this same server a moment ago: first their last save has to be written
	local till = os.clock() + 20
	while writing[id] and os.clock() < till do
		task.wait(0.2)
	end
	local failed = 0
	for try = 1, TRIES do
		local got: any = nil
		local ok, why = pcall(function()
			got = s:UpdateAsync("p" .. id, function(raw)
				return Claim.take(raw, ME, try == TRIES) :: any, { id }
			end)
		end)
		if ok and type(got) == "table" and got.owner == ME then
			return Profile.read(got.data), true
		end
		if not ok then
			failed += 1
			warn("save of a player could not be read: " .. tostring(why))
			if failed == 3 then
				break
			end
		end
		if try < TRIES then
			task.wait(if ok then 3 else failed)
		end
	end
	return Profile.new(), false
end

local function write(s: DataStore, id: number)
	writing[id] = true
	local tries = 0
	while waiting[id] do
		local job = waiting[id]
		waiting[id] = nil :: any
		local ok, why = pcall(function()
			s:UpdateAsync("p" .. id, function(raw)
				return Claim.put(raw, ME, job.data, job.last) :: any, { id }
			end)
		end)
		tries = if ok then 0 else tries + 1
		if not ok then
			warn("save of a player could not be written: " .. tostring(why))
			if tries < 5 then
				waiting[id] = waiting[id] or job
				task.wait(tries * 2)
			end
		end
	end
	writing[id] = nil :: any
end

-- `last`: the player leaves, another server may have the save from now on
function Save.store(id: number, data: Profile.Data, last: boolean?)
	local copy = HttpService:JSONDecode(HttpService:JSONEncode(data)) -- as a store would keep it
	memory[id] = copy
	local s = open()
	if s then
		waiting[id] = { data = copy, last = last == true }
		if not writing[id] then
			task.spawn(write, s, id)
		end
	end
end

-- somebody who was gone before their save was there
function Save.free(id: number)
	local s = open()
	if s then
		pcall(function()
			s:UpdateAsync("p" .. id, function(raw)
				return Claim.free(raw, ME) :: any, { id }
			end)
		end)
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
