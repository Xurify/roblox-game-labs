--!strict
-- Profiles: DataStore with pcall and an in-memory fallback, plus the shared world clock
-- (os.time + a tester offset so overnight timers can be checked in seconds).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Meta = require(ReplicatedStorage.Shared.Sim.Meta)

local Profiles = {}

type Profile = Meta.Profile

local KEY_PREFIX = "p_"
local store: DataStore? = nil
local memory: { [string]: string } = {} -- serialized fallback (survives leave/rejoin in one server)
local live: { [number]: Profile } = {}
Profiles.offset = 0
Profiles.storeOk = false
-- seconds each player had been gone when their save was read; taken once by the conductor's greeting
Profiles.away = {} :: { [number]: number }

local HttpService = game:GetService("HttpService")

function Profiles.now(): number
	return os.time() + Profiles.offset
end

function Profiles.init()
	-- unpublished places have no DataStore access: skip quietly and keep everything in memory
	if game.GameId == 0 then
		return
	end
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("FrostlineProfiles_v1")
	end)
	if ok and ds then
		store = ds
		Profiles.storeOk = true
	end
end

local function encode(p: Profile): string?
	local ok, s = pcall(function()
		return HttpService:JSONEncode(p)
	end)
	return if ok then s else nil
end

local function decode(s: string): any
	local ok, v = pcall(function()
		return HttpService:JSONDecode(s)
	end)
	return if ok then v else nil
end

-- JSON turns sparse/number-keyed tables into strings; normalise what Meta expects.
local function fix(p: Profile): Profile
	local eq: { [string]: number } = {}
	for k, v in (p.equipped or {}) :: any do
		eq[tostring(k)] = tonumber(v) or 0
	end
	p.equipped = eq
	return p
end

function Profiles.load(player: Player): Profile
	local key = KEY_PREFIX .. player.UserId
	local raw: any = nil
	local s = store
	if s then
		local ok, v = pcall(function()
			return s:GetAsync(key)
		end)
		if ok and type(v) == "string" then
			raw = decode(v)
		end
	end
	if raw == nil and memory[key] then
		raw = decode(memory[key])
	end
	local p = fix(Meta.migrate(raw, Profiles.now()))
	Profiles.away[player.UserId] = if raw then math.max(0, Profiles.now() - p.lastPlay) else 0
	p.lastPlay = Profiles.now()
	live[player.UserId] = p
	return p
end

function Profiles.get(player: Player): Profile?
	return live[player.UserId]
end

function Profiles.save(player: Player): boolean
	local p = live[player.UserId]
	if not p then
		return false
	end
	local key = KEY_PREFIX .. player.UserId
	local data = encode(p)
	if not data then
		return false
	end
	memory[key] = data
	local s = store
	if s then
		local ok = pcall(function()
			s:SetAsync(key, data)
		end)
		return ok
	end
	return true
end

function Profiles.forget(player: Player)
	live[player.UserId] = nil
end

function Profiles.reset(player: Player): Profile
	local p = Meta.newProfile(Profiles.now())
	live[player.UserId] = p
	return p
end

function Profiles.set(player: Player, p: Profile)
	live[player.UserId] = p
end

function Profiles.autosave()
	task.spawn(function()
		while true do
			task.wait(60)
			for _, pl in Players:GetPlayers() do
				Profiles.save(pl)
			end
		end
	end)
	game:BindToClose(function()
		for _, pl in Players:GetPlayers() do
			Profiles.save(pl)
		end
	end)
end

return Profiles
