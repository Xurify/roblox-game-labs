--!strict
-- Loads and saves a player's profile. In a place without data stores it keeps it in memory for this server.
-- What happens when the store fails is in Sim/Vault.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Vault = require(ReplicatedStorage.Shared.Sim.Vault)

local Save = {}
Save.told = function(_: number, _: boolean) end -- set by Trip: saving this player fails now, or works again

local memory: { [number]: any } = {}
local store: any = nil
-- an unpublished place has no data stores; asking would only fill the output
local real = game.GameId ~= 0 and not RunService:IsStudio()
local ME = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)

local function copy(data: any): any
	return HttpService:JSONDecode(HttpService:JSONEncode(data)) -- as a store would keep it
end
local vault = Vault.new({
	open = function(): any?
		if not store then
			store = DataStoreService:GetDataStore("bus_v3")
		end
		return store
	end,
	me = ME,
	clock = os.clock,
	wait = function(seconds: number)
		task.wait(seconds)
	end,
	spawn = function(f: () -> ())
		task.spawn(f)
	end,
	copy = copy,
	merge = Profile.merge,
	told = function(id: number, ok: boolean)
		Save.told(id, ok)
	end,
	warn = function(text: string)
		warn(text)
	end,
})

-- ok is false when the store could not be read: then nothing may be written over it. Use Save.again or Save.owe
function Save.load(id: number): (Profile.Data, boolean)
	if not real then
		return Profile.read(memory[id]), true
	end
	local data, ok = vault:load(id)
	return Profile.read(data), ok
end
-- `last`: the player leaves, another server may have the save from now on
function Save.store(id: number, data: Profile.Data, last: boolean?)
	if real then
		vault:store(id, data, last)
	else
		memory[id] = copy(data)
	end
end
-- asks for a save that could not be read, until it is there
function Save.again(id: number, here: () -> boolean, got: (any) -> ())
	vault:again(id, here, got)
end
-- somebody leaves whose save never came: what they earned is added to it as soon as the store answers
function Save.owe(id: number, data: Profile.Data)
	vault:owe(id, data)
end
-- somebody who was gone before their save was there
function Save.free(id: number)
	if real then
		vault:free(id)
	end
end
function Save.fails(id: number): boolean
	return vault.bad[id] == true
end
-- when the server closes: waits until everything is written, at most so many seconds
function Save.flush(seconds: number)
	vault:flush(seconds)
end
function Save.forget(id: number)
	memory[id] = nil
end

-- Only for tests in Studio: a data store that can be switched off. It begins with what is in memory
local off = false
local kept: { [string]: any } = {}
function Save.test(on: boolean)
	if not RunService:IsStudio() then
		return
	end
	off = not on
	if not real then
		real = true
		store = {
			UpdateAsync = function(_: any, key: string, change: (any) -> any): any
				task.wait(0.1)
				if off then
					error("the test store is switched off")
				end
				local id = tonumber(string.sub(key, 2)) or 0
				local new = change(if kept[key] then copy(kept[key]) else { owner = ME, data = memory[id] })
				if new then
					kept[key] = copy(new)
				end
				return new
			end,
		}
	end
end
function Save.kept(id: number): any
	return kept["p" .. id]
end

return Save
