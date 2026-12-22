--!strict
-- Profiles: DataStore with pcall and an in-memory fallback (unpublished Studio
-- places have no DataStore access). Every rule lives in Sim/Profile.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10)) :: any
local Sim = Shared:WaitForChild("Sim", 10)
local Profile = require(Sim:WaitForChild("Profile", 10))
local Progression = require(Sim:WaitForChild("Progression", 10))

local Clock = require(script.Parent.Clock)

local Data = {}
Data.profiles = {} :: { [Player]: Profile.Data }
Data.onChanged = nil :: ((player: Player) -> ())?

local store: DataStore? = nil
local memory: { [string]: any } = {} -- in-memory fallback, survives "rejoin" in one server
local dirty: { [Player]: boolean } = {}

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("PropPanic_v1")
	end)
	if ok then
		store = result
	else
		print("[Prop Panic] DataStore unavailable, using in-memory saves")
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
	return "u" .. player.UserId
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
		raw = memory[key(player)]
	end
	local now = Clock.now()
	local p = if raw ~= nil then Profile.reconcile(deepCopy(raw), now) else Profile.new(now)
	Data.profiles[player] = p
	return p
end

function Data.save(player: Player): boolean
	local p = Data.profiles[player]
	if p == nil then
		return false
	end
	local snapshot = deepCopy(p)
	memory[key(player)] = snapshot
	local s = store
	if s == nil then
		return true
	end
	local ok = pcall(function()
		s:SetAsync(key(player), snapshot)
	end)
	return ok
end

function Data.get(player: Player): Profile.Data?
	return Data.profiles[player]
end

-- Mark a profile changed: the client gets a fresh snapshot on the next flush.
function Data.touch(player: Player)
	dirty[player] = true
end

function Data.flush()
	for player in dirty do
		dirty[player] = nil
		if player.Parent and Data.onChanged then
			(Data.onChanged :: (Player) -> ())(player)
		end
	end
end

function Data.addXp(player: Player, amount: number): { Profile.Grant }
	local p = Data.profiles[player]
	if p == nil then
		return {}
	end
	local grants = Profile.addXp(Config, Progression, p, amount)
	Data.touch(player)
	return grants
end

function Data.addCoins(player: Player, amount: number)
	local p = Data.profiles[player]
	if p then
		Profile.addCoins(p, amount)
		Data.touch(player)
	end
end

-- Tester: forget the live profile (as if the player left), then load it again.
function Data.simulateRejoin(player: Player): Profile.Data
	Data.save(player)
	Data.profiles[player] = nil
	return Data.load(player)
end

function Data.wipe(player: Player): Profile.Data
	memory[key(player)] = nil
	local p = Profile.new(Clock.now())
	Data.profiles[player] = p
	Data.save(player)
	Data.touch(player)
	return p
end

function Data.start()
	-- small awards reach the client a moment later, many at once as one snapshot
	task.spawn(function()
		while true do
			task.wait(0.25)
			Data.flush()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in Players:GetPlayers() do
				Data.save(player)
			end
		end
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			Data.save(player)
		end
	end)
end

return Data
