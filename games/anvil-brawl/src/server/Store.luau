--!strict
-- Profiles, persistence and the server clock.
-- DataStore calls are pcall-wrapped; an in-memory copy keeps save/load working in an
-- unpublished place (and lets the Tester Panel simulate leave + rejoin).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local BellSim = require(Shared.Sim.Bell)
local Blueprint = require(Shared.Sim.Blueprint)
local Profile = require(Shared.Sim.Profile)
local Progression = require(Shared.Sim.Progression)
local Royalty = require(Shared.Sim.Royalty)
local Ctx = require(script.Parent.Ctx)

local Store = {}

local profiles: { [Player]: Profile.Data } = {}
local memory: { [number]: string } = {} -- userId -> serialized save (fallback store)
local dirty: { [Player]: boolean } = {}
local offset = 0 -- Tester Panel time skip (seconds)
local store: DataStore? = nil
local storeTried = false

local HttpService = game:GetService("HttpService")

function Store.now(): number
	return os.time() + offset
end

function Store.skip(seconds: number)
	offset += seconds
	for player, d in profiles do
		Store.applyOffline(player, d, true)
	end
end

function Store.offset(): number
	return offset
end

local function getStore(): DataStore?
	if storeTried then
		return store
	end
	storeTried = true
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("AnvilBrawl_v1")
	end)
	if ok then
		store = result
	else
		print("[Anvil Brawl] DataStore unavailable, using memory saves: " .. tostring(result))
	end
	return store
end

local function encode(d: Profile.Data): string
	local ok, s = pcall(function()
		return HttpService:JSONEncode(d)
	end)
	return if ok then s else "{}"
end

local function decode(s: string?): any
	if type(s) ~= "string" then
		return nil
	end
	local ok, v = pcall(function()
		return HttpService:JSONDecode(s)
	end)
	return if ok then v else nil
end

local function key(player: Player): string
	return "p_" .. tostring(player.UserId)
end

local function readSave(player: Player): any
	local ds = getStore()
	if ds then
		local ok, raw = pcall(function()
			return ds:GetAsync(key(player))
		end)
		if ok and type(raw) == "string" then
			return decode(raw)
		end
	end
	return decode(memory[player.UserId])
end

function Store.save(player: Player)
	local d = profiles[player]
	if not d then
		return
	end
	d.lastSeen = Store.now()
	local s = encode(d)
	memory[player.UserId] = s
	local ds = getStore()
	if ds then
		local ok, err = pcall(function()
			ds:SetAsync(key(player), s)
		end)
		if not ok then
			warn("[Anvil Brawl] save failed, kept in memory: " .. tostring(err))
		end
	end
end

-- Royalty trickle while away: bots keep renting published blueprints.
local function offlineRoyalties(player: Player, d: Profile.Data, now: number)
	if #d.published == 0 then
		return
	end
	local away = math.max(0, now - d.lastSeen)
	local rents = math.floor(away / Config.Royalty.BotRentEverySeconds)
	if rents <= 0 then
		return
	end
	local today = Progression.accountDay(d.firstJoin, now)
	if d.royaltyDay ~= today then
		d.royaltyDay = today
		d.royaltyPaid = 0
	end
	local amount, paid = Royalty.pay(rents, d.royaltyPaid, Config)
	d.royaltyPaid = paid
	d.royaltyBank += amount
	-- who carried it while you were gone: their chalk goes on the bell tower
	local entry = d.slots[d.equipped] or d.slots[1]
	local stats = Blueprint.stats({ parts = entry.parts }, Config, Ctx.Weapons.mods(entry.material, entry.mutation))
	d.renters = BellSim.renters(rents, now / 300, stats, Config)
	d.rentedName = entry.name
	Ctx.Net.push(player, "back", { renters = d.renters, weapon = entry.name, scrap = amount })
end

function Store.applyOffline(player: Player, d: Profile.Data, fromSkip: boolean)
	local now = Store.now()
	offlineRoyalties(player, d, now)
	local notes = Profile.offline(d, now, Config)
	for _, n in notes do
		Ctx.Net.toast(player, n, "good")
	end
	if fromSkip then
		Ctx.Net.toast(player, string.format("Time skipped. Account day %d", Store.day(player)), "info")
	end
	d.lastSeen = now
	Store.markDirty(player)
end

function Store.load(player: Player): Profile.Data
	local raw = readSave(player)
	local now = Store.now()
	local d = Profile.sanitize(raw, now, Config)
	profiles[player] = d
	if raw ~= nil then
		Store.applyOffline(player, d, false)
	end
	Store.markDirty(player)
	return d
end

function Store.reset(player: Player)
	profiles[player] = Profile.default(Store.now(), Config)
	Store.markDirty(player)
end

function Store.release(player: Player)
	Store.save(player)
	profiles[player] = nil
	dirty[player] = nil
end

function Store.get(player: Player): Profile.Data?
	return profiles[player]
end

function Store.markDirty(player: Player)
	dirty[player] = true
end

function Store.takeDirty(): { Player }
	local out = {}
	for p in dirty do
		table.insert(out, p)
	end
	table.clear(dirty)
	return out
end

function Store.level(player: Player): number
	local d = profiles[player]
	return if d then Progression.info(d.xp, Config).level else 1
end

function Store.day(player: Player): number
	local d = profiles[player]
	return if d then Progression.accountDay(d.firstJoin, Store.now()) else 1
end

function Store.unlocked(player: Player): ({ [string]: boolean }, { string })
	return Progression.unlocked(Store.level(player), Store.day(player), Config)
end

-- XP with level-up detection and unlock announcements.
function Store.addXp(player: Player, amount: number)
	local d = profiles[player]
	if not d or amount <= 0 then
		return
	end
	local before = Progression.info(d.xp, Config).level
	local beforeSet = Store.unlocked(player)
	d.xp += math.floor(amount)
	local after = Progression.info(d.xp, Config).level
	if after > before then
		local _, list = Store.unlocked(player)
		local fresh = {}
		for _, id in list do
			if not beforeSet[id] then
				table.insert(fresh, Config.Parts[id].name)
			end
		end
		local msg = if #fresh > 0 then "New part: " .. table.concat(fresh, ", ") else "You hit harder now"
		Ctx.Net.push(player, "levelup", { level = after, text = msg })
		Ctx.Weapons.refreshHealth(player)
	end
	Store.markDirty(player)
end

function Store.addScrap(player: Player, amount: number)
	local d = profiles[player]
	if not d then
		return
	end
	d.scrap = math.max(0, d.scrap + math.floor(amount))
	Store.markDirty(player)
end

function Store.spend(player: Player, amount: number): boolean
	local d = profiles[player]
	if not d or d.scrap < amount then
		return false
	end
	d.scrap -= amount
	Store.markDirty(player)
	return true
end

function Store.all(): { [Player]: Profile.Data }
	return profiles
end

function Store.start()
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				task.spawn(Store.save, p)
			end
		end
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			Store.save(p)
		end
	end)
end

return Store
