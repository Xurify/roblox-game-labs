--!strict
-- Profile persistence. DataStores only run in a published game (GameId ~= 0);
-- every call is pcall-wrapped and an in-memory copy is always kept, so Studio
-- play, Tester rejoin and DataStore outages all keep working.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Data = {}

local memory: { [number]: string } = {}
local pendingMemory: { [number]: number } = {}
local store: DataStore? = nil

if game.GameId ~= 0 then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("Cloudwright_v1")
	end)
	if ok then
		store = result
	end
end

local function key(userId: number): string
	return "p_" .. tostring(userId)
end

local function copy(value: any): any
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(value)
	end)
	if not ok then
		return nil
	end
	local ok2, decoded = pcall(function()
		return HttpService:JSONDecode(encoded)
	end)
	return if ok2 then decoded else nil
end

function Data.usingDataStore(): boolean
	return store ~= nil
end

function Data.load(userId: number): any
	local ds = store
	if ds then
		local ok, result = pcall(function()
			return ds:GetAsync(key(userId))
		end)
		if ok and type(result) == "table" then
			return result
		end
	end
	local raw = memory[userId]
	if raw then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok then
			return decoded
		end
	end
	return nil
end

function Data.save(userId: number, profile: any)
	local snapshot = copy(profile)
	if snapshot == nil then
		return
	end
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(snapshot)
	end)
	if ok then
		memory[userId] = encoded
	end
	local ds = store
	if ds then
		pcall(function()
			ds:SetAsync(key(userId), snapshot)
		end)
	end
end

-- Royalties for an author who is offline: credited on their next login.
function Data.addPending(userId: number, gleam: number)
	pendingMemory[userId] = (pendingMemory[userId] or 0) + gleam
	local ds = store
	if ds then
		task.spawn(function()
			pcall(function()
				ds:UpdateAsync(key(userId), function(old: any)
					if type(old) ~= "table" then
						return nil
					end
					old.pendingGleam = (tonumber(old.pendingGleam) or 0) + gleam
					return old
				end)
			end)
		end)
	end
end

function Data.takePending(userId: number): number
	local n = pendingMemory[userId] or 0
	pendingMemory[userId] = nil
	return n
end

return Data
