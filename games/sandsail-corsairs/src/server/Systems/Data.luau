--!strict
-- Profiles and sessions. DataStore calls are pcall-wrapped with an in-memory fallback, so an
-- unpublished Studio place (no API access) plays and "rejoins" exactly like a live server.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Ctx = require(script.Parent.Ctx)

local Data = {}

export type Session = {
	player: Player,
	profile: any,
	buckets: { [string]: any },
	cooldowns: { [string]: number },
	chosenSector: string,
	aboard: any?, -- the ship this player crews (own or joined)
	helm: any?, -- ship whose helm this player holds
	steer: { throttle: number, steer: number, at: number },
	dirty: boolean,
	lastPush: number,
	lastSave: number,
	joinedAt: number,
	cameFrom: number, -- when this player was last here, read before any save overwrites it
	back: string?, -- the one line about what happened while they were gone
	today: { day: number, scrap: number, charm: boolean }?,
	visit: number, -- goes up with every arrival, so the client speaks once per visit
}

local STORE_NAME = "SandsailCorsairs_v1"
local store: DataStore? = nil
local memory: { [number]: any } = {}
Data.sessions = {} :: { [Player]: Session }

function Data.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok and result then
		store = result
	end
end

local function key(player: Player): string
	return "p_" .. tostring(player.UserId)
end

local function loadRaw(player: Player): any
	if store then
		local ok, data = pcall(function()
			return (store :: DataStore):GetAsync(key(player))
		end)
		if ok and data ~= nil then
			return data
		end
		if not ok then
			store = nil -- no API access in this place: stay on memory for the rest of the session
		end
	end
	return memory[player.UserId]
end

function Data.save(player: Player)
	local s = Data.sessions[player]
	if not s then
		return
	end
	s.profile.lastSeen = Ctx.now()
	local snapshot = Ctx.Hangar.copy(s.profile)
	memory[player.UserId] = snapshot
	s.lastSave = os.clock()
	if store then
		local ok = pcall(function()
			(store :: DataStore):SetAsync(key(player), snapshot)
		end)
		if not ok then
			store = nil
		end
	end
end

-- Tester: wipe the stored profile (memory + store) for a clean "new player".
function Data.wipe(player: Player)
	memory[player.UserId] = nil
	if store then
		pcall(function()
			(store :: DataStore):RemoveAsync(key(player))
		end)
	end
end

function Data.get(player: Player): Session?
	return Data.sessions[player]
end

function Data.open(player: Player): Session
	local now = Ctx.now()
	local profile = Ctx.Hangar.migrate(Ctx.Config, loadRaw(player), now)
	local session: Session = {
		player = player,
		profile = profile,
		buckets = {},
		cooldowns = {},
		chosenSector = "shallows",
		aboard = nil,
		helm = nil,
		steer = { throttle = 0, steer = 0, at = 0 },
		dirty = true,
		lastPush = 0,
		lastSave = os.clock(),
		joinedAt = os.clock(),
		cameFrom = profile.lastSeen,
		back = nil,
		today = nil,
		visit = 1,
	}
	Data.sessions[player] = session
	return session
end

-- Replace a live profile (tester stages / reset / rejoin) without touching the session itself.
function Data.replace(player: Player, profile: any)
	local s = Data.sessions[player]
	if s then
		s.profile = Ctx.Hangar.migrate(Ctx.Config, profile, Ctx.now())
		s.dirty = true
	end
end

function Data.reload(player: Player)
	local s = Data.sessions[player]
	if s then
		s.profile = Ctx.Hangar.migrate(Ctx.Config, loadRaw(player), Ctx.now())
		s.dirty = true
	end
end

function Data.close(player: Player)
	Data.save(player)
	Data.sessions[player] = nil
end

function Data.markDirty(player: Player)
	local s = Data.sessions[player]
	if s then
		s.dirty = true
	end
end

function Data.level(s: Session): number
	return Ctx.Hangar.levelInfo(Ctx.Config, s.profile.xp).level
end

function Data.accountDay(s: Session): number
	return Ctx.Clock.accountDay(s.profile.firstJoin, Ctx.now())
end

-- Grant renown XP live (never at risk) and fire the level-up reveal.
function Data.addXp(player: Player, amount: number)
	local s = Data.sessions[player]
	if not s or amount <= 0 then
		return
	end
	local before = Ctx.Hangar.levelInfo(Ctx.Config, s.profile.xp)
	s.profile.xp += amount
	local after = Ctx.Hangar.levelInfo(Ctx.Config, s.profile.xp)
	if after.level > before.level then
		local unlock = Ctx.Config.Renown.Unlocks[after.level]
		Ctx.Remotes.Fx:FireClient(player, "levelup", { level = after.level, unlock = unlock })
		if unlock then
			Ctx.announce(string.format("%s reached Renown %d: %s", player.DisplayName, after.level, unlock), "gold")
		end
	end
	s.dirty = true
end

function Data.autosave()
	for player, s in Data.sessions do
		if os.clock() - s.lastSave > 60 then
			task.spawn(Data.save, player)
		end
	end
end

function Data.saveAll()
	for _, player in Players:GetPlayers() do
		Data.save(player)
	end
end

return Data
