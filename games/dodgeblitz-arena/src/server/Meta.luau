--!strict
-- Persistent profiles, rewards, lockboxes, rotating merchant, vault/mutations, trading,
-- crews, cosmetics/perks and Studio-stubbed purchases. Falls back to memory when offline.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)
local WorldClock = require(script.Parent.WorldClock)
local Fighters = require(script.Parent.Fighters)

type Fighter = Ctx.Fighter

local Config = Ctx.Config
local Economy = Ctx.Sim.Economy
local Profile = Ctx.Sim.Profile
local Progression = Ctx.Sim.Progression
local Trade = Ctx.Sim.Trade
local Crew = Ctx.Sim.Crew
local Rng = Ctx.Sim.Rng

local Meta = {}

local store: DataStore? = nil
do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("DodgeblitzProfiles_v1")
	end)
	if ok then
		store = ds
	end
end

-- In-memory backup so unpublished Studio places and leave/rejoin tests work cleanly.
local savedMemory: { [number]: any } = {}
local profiles: { [number]: any } = {}
local crews: { [string]: any } = {}
local activeTrades: { [number]: { partner: Player, myVault: { string }, mySparks: number, ready: boolean } } = {}
local nextCrewId = 1

-- Seed the three bot crews so solo players immediately see live crew banners and tags.
for _, c in Config.BotCrews do
	crews[c.id] = {
		id = c.id,
		name = c.name,
		tag = c.tag,
		pattern = c.pattern,
		c1 = c.c1,
		c2 = c.c2,
		xp = 1200,
		owner = 0,
		bot = true,
	}
end

local function clone(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, val in v do
		out[k] = clone(val)
	end
	return out
end

local function saveRaw(userId: number, data: any)
	savedMemory[userId] = clone(data)
	local s = store
	if s then
		pcall(function()
			s:SetAsync("u_" .. userId, data)
		end)
	end
end

local function loadRaw(userId: number): any
	if savedMemory[userId] ~= nil then
		return clone(savedMemory[userId])
	end
	local s = store
	if s then
		local ok, val = pcall(function()
			return s:GetAsync("u_" .. userId)
		end)
		if ok and val ~= nil then
			return val
		end
	end
	return nil
end

function Meta.get(player: Player): any
	local p = profiles[player.UserId]
	if not p then
		p = Profile.new(WorldClock.now())
		profiles[player.UserId] = p
	end
	return p
end

local function bannerFromId(id: string?): any?
	if not id then
		return nil
	end
	local it = Economy.findItem(Config, id)
	if not it then
		return nil
	end
	return {
		pattern = it.pattern or (if it.id == "banner_star" then "star" else "stripes"),
		c1 = Ctx.color(it.color),
		c2 = Ctx.color(it.color2 or { 255, 255, 255 }),
		tag = "",
	}
end

local function materialOf(name: string?): Enum.Material
	if name == "Neon" then
		return Enum.Material.Neon
	elseif name == "Marble" then
		return Enum.Material.Marble
	elseif name == "Foil" then
		return Enum.Material.Foil
	elseif name == "Glass" then
		return Enum.Material.Glass
	elseif name == "Slate" then
		return Enum.Material.Slate
	elseif name == "CrackedLava" then
		return Enum.Material.CrackedLava
	elseif name == "DiamondPlate" then
		return Enum.Material.DiamondPlate
	elseif name == "ForceField" then
		return Enum.Material.ForceField
	end
	return Enum.Material.SmoothPlastic
end

function Meta.applyCosmetics(player: Player)
	local f = Fighters.byPlayer(player)
	if not f then
		return
	end
	local p = Meta.get(player)
	local eq = p.equipped
	local look: { [string]: any } = {}
	if eq.skin then
		local it = Economy.findItem(Config, eq.skin)
		if it then
			look.skin = { color = Ctx.color(it.color), material = materialOf(it.material) }
		end
	end
	if eq.outfit then
		local it = Economy.findItem(Config, eq.outfit)
		if it then
			look.outfit = Ctx.color(it.color)
		end
	end
	if eq.trail then
		local it = Economy.findItem(Config, eq.trail)
		if it then
			look.trail = { Ctx.color(it.color), Ctx.color(it.color2 or it.color) }
		end
	end
	local crew = if p.crew then crews[p.crew] else nil
	if crew then
		look.crewTag = crew.tag
		look.banner = {
			pattern = crew.pattern,
			c1 = Ctx.color(crew.c1),
			c2 = Ctx.color(crew.c2),
			tag = crew.tag,
		}
	elseif eq.banner then
		look.banner = bannerFromId(eq.banner)
	end
	local aura = Progression.streakAura(Config, p.winStreak)
	if aura then
		look.aura = Ctx.color(aura.color)
	end
	f.perk = eq.perk or "none"
	f.rookie = Progression.isRookie(Config, p.roundsPlayed)
	Fighters.applyLook(f, look)
end

function Meta.applyBotLook(f: Fighter, index: number)
	local list = Config.BotCrews
	-- the same character always wears the same colours
	index = table.find(Config.BotNames, f.name) or index
	local crew = list[((index - 1) % #list) + 1]
	Fighters.applyLook(f, {
		crewTag = crew.tag,
		banner = {
			pattern = crew.pattern,
			c1 = Ctx.color(crew.c1),
			c2 = Ctx.color(crew.c2),
			tag = crew.tag,
		},
	})
end

function Meta.layers(player: Player): { ranked: boolean, skyway: boolean }
	local p = Meta.get(player)
	local lv = Progression.level(Config, p.xp).level
	return Progression.layers(Config, p.firstSeen, WorldClock.now(), lv)
end

function Meta.isRookie(player: Player): boolean
	return Progression.isRookie(Config, Meta.get(player).roundsPlayed)
end

-- Both sides of the trade table, with the partner's balls spelled out so the client can draw them.
local function tradeView(player: Player): any
	local t = activeTrades[player.UserId]
	if not t then
		return nil
	end
	local other = activeTrades[t.partner.UserId]
	local theirs = {}
	if other and t.partner.Parent then
		for _, uid in other.myVault do
			for _, v in Meta.get(t.partner).vault do
				if v.uid == uid then
					table.insert(theirs, { uid = v.uid, ball = v.ball, mutation = v.mutation })
				end
			end
		end
	end
	return {
		partnerId = t.partner.UserId,
		partnerName = t.partner.DisplayName,
		myVault = t.myVault,
		mySparks = t.mySparks,
		ready = t.ready,
		theirVault = theirs,
		theirSparks = if other then other.mySparks else 0,
		theirReady = if other then other.ready else false,
	}
end

function Meta.snapshot(player: Player): any
	local now = WorldClock.now()
	local p = Meta.get(player)
	local lv = Progression.level(Config, p.xp)
	local nextUnlock = Progression.nextUnlock(Config, p.xp)
	local rankIdx, rankName, nextRp = Progression.rank(Config, p.rp)
	local layers = Progression.layers(Config, p.firstSeen, now, lv.level)
	local dayIdx = Progression.dayIndex(p.firstSeen, now)
	local slot = Economy.merchantSlot(Config, now)
	local offers = Economy.merchantOffers(Config, slot, Rng.new)
	local quests = {}
	for _, q in Economy.dailyQuests(Config, p.daily.day) do
		table.insert(quests, {
			id = q.id,
			name = q.name,
			goal = q.goal,
			progress = math.min(q.goal, p.daily.progress[q.id] or 0),
			claimed = p.daily.claimed[q.id] == true,
			sparks = q.sparks,
			xp = q.xp,
		})
	end
	local boxes = {}
	for i, b in p.boxes do
		local t = Economy.boxTier(Config, b.tier)
		local rem = Economy.boxRemaining(b.readyAt, now)
		table.insert(boxes, {
			index = i,
			tier = b.tier,
			name = t and t.name or b.tier,
			remaining = rem,
			readyAt = b.readyAt,
			rushCost = Economy.rushCost(rem),
		})
	end
	local crewList = {}
	for id, c in crews do
		local clv, cprog = Crew.level(c.xp)
		table.insert(crewList, {
			id = id,
			name = c.name,
			tag = c.tag,
			pattern = c.pattern,
			c1 = c.c1,
			c2 = c.c2,
			level = clv,
			progress = cprog,
			xp = c.xp,
		})
	end
	table.sort(crewList, function(a: any, b: any)
		return a.xp > b.xp
	end)
	local players = {}
	for _, o in Players:GetPlayers() do
		if o ~= player then
			table.insert(players, { id = o.UserId, name = o.DisplayName })
		end
	end
	local aura = Progression.streakAura(Config, p.winStreak)
	return {
		serverNow = now,
		sparks = p.sparks,
		xp = p.xp,
		level = lv.level,
		levelInto = lv.into,
		levelNeed = lv.need,
		nextUnlock = nextUnlock,
		rp = p.rp,
		rank = { index = rankIdx, name = rankName, nextRp = nextRp },
		ranked = p.ranked,
		roundsPlayed = p.roundsPlayed,
		rookie = Progression.isRookie(Config, p.roundsPlayed),
		dayIndex = dayIdx,
		layers = layers,
		streakDays = p.streakDays,
		winStreak = p.winStreak,
		bestStreak = p.bestStreak,
		bestRally = p.bestRally,
		feud = p.feud,
		stickers = p.stickers,
		aura = aura and aura.name or nil,
		owned = p.owned,
		equipped = p.equipped,
		vault = p.vault,
		stats = p.stats,
		boxes = boxes,
		weekly = {
			catches = p.weekly.catches,
			goal = Config.WeeklyGoal,
			claimed = p.weekly.claimed,
			remix = WorldClock.remix(),
			endsAt = Economy.weekEndsAt(now),
		},
		quests = quests,
		offers = offers,
		merchantEndsAt = Economy.merchantEndsAt(Config, now),
		event = WorldClock.event(),
		crew = p.crew,
		crews = crewList,
		players = players,
		trade = tradeView(player),
	}
end

function Meta.sync(player: Player)
	player:SetAttribute("Sticker", Meta.get(player).sticker)
	if player.Parent then
		Net.meta(player, "state", Meta.snapshot(player))
	end
end

function Meta.syncAll()
	for _, p in Players:GetPlayers() do
		Meta.sync(p)
	end
end

local function grantUnlockItems(player: Player, p: any, oldLv: number, newLv: number)
	local unlocked = Progression.unlocksBetween(Config, oldLv, newLv)
	for _, u in unlocked do
		if u.kind == "item" and u.id then
			p.owned[u.id] = true
		end
		Net.toast(player, `Unlocked: {u.name}!`, "good")
	end
end

function Meta.load(player: Player)
	local now = WorldClock.now()
	local raw = loadRaw(player.UserId)
	local p = Profile.sanitize(raw, now)
	profiles[player.UserId] = p
	local roll = Profile.rollover(p, Config, Economy, now)
	if roll.newDay then
		Net.toast(player, `Day {roll.streakDays} bonus: +{roll.sparks} Sparks`, "good")
	end
	if roll.newWeek then
		Net.toast(player, `New week: {WorldClock.remix().name}`, "info")
	end
	local fd = p.feud
	if fd and p.roundsPlayed > 0 and string.sub(fd.key, 1, 1) == "b" then
		-- one line about what is still open; nothing to say if nothing is
		Net.toast(player, `{fd.name} is on the roof. You {fd.me}, {fd.name} {fd.them}`, "info")
	end
	Meta.applyCosmetics(player)
	Meta.sync(player)
end

function Meta.save(player: Player)
	local p = profiles[player.UserId]
	if p then
		p.lastSeen = WorldClock.now()
		saveRaw(player.UserId, p)
	end
end

-- Studio Tester Panel helper: save, wipe memory, reload from store/memory.
function Meta.simulateRejoin(player: Player)
	Meta.save(player)
	profiles[player.UserId] = nil
	activeTrades[player.UserId] = nil
	Meta.load(player)
	Net.toast(player, "Left and came back. Save reloaded", "info")
end

function Meta.unload(player: Player)
	Meta.save(player)
	profiles[player.UserId] = nil
	activeTrades[player.UserId] = nil
end

function Meta.claimMutation(player: Player, ballKind: string, mutId: string)
	local p = Meta.get(player)
	local m = Economy.mutation(Config, mutId)
	Profile.addVault(p, ballKind, mutId)
	local bonus = m and m.sparkBonus or 30
	p.sparks += bonus
	Net.announce(`{player.DisplayName} claimed a {m and m.name or mutId} {ballKind}!`, m and m.color)
	Net.toast(player, `{m and m.name or mutId} {ballKind} kept: +{bonus} Sparks`, "good")
	Meta.sync(player)
end
Ctx.hooks.claimMutation = Meta.claimMutation

-- Round settlement for one player.
function Meta.recordRound(
	player: Player,
	info: {
		won: boolean,
		kos: number,
		catches: number,
		perfects: number,
		specialKos: number,
		coplay: number,
		ranked: boolean,
		rally: number,
	}
): any
	local p = Meta.get(player)
	local now = WorldClock.now()
	local oldLv = Progression.level(Config, p.xp).level
	local firstWin = info.won and not p.daily.firstWin
	if firstWin then
		p.daily.firstWin = true
	end
	local run = Ctx.Sim.Feud.run(p.winStreak, p.bestStreak, info.won)
	p.winStreak, p.bestStreak = run.now, run.best
	local bestRally = p.bestRally
	p.bestRally = math.max(bestRally, info.rally)
	local reward = Economy.roundReward(Config, {
		won = info.won,
		kos = info.kos,
		catches = info.catches,
		firstWin = firstWin,
		coplay = info.coplay,
		botCrew = p.crew ~= nil and info.coplay == 0,
		frenzy = WorldClock.eventKind() == "frenzy",
		streak = p.winStreak,
	})
	p.xp += reward.xp
	p.sparks += reward.sparks
	p.roundsPlayed += 1
	local doneQuests = Profile.addStats(p, Config, Economy, {
		rounds = 1,
		wins = if info.won then 1 else 0,
		kos = info.kos,
		catches = info.catches,
		perfects = info.perfects,
		specialKos = info.specialKos,
	})
	local rpDelta = 0
	if info.ranked then
		rpDelta = Progression.rankedDelta(Config, info.won, info.kos)
		p.rp = math.max(0, p.rp + rpDelta)
	end
	local boxMsg = ""
	if info.won then
		local tier = Economy.rollBoxTier(Config, Ctx.rand)
		local added, fallback = Profile.grantBox(p, Config, Economy, tier, now)
		if added then
			local t = Economy.boxTier(Config, tier)
			boxMsg = ` + {t and t.name or tier}`
		else
			boxMsg = ` + {fallback} Sparks (vault full)`
		end
	end
	if p.crew and crews[p.crew] then
		crews[p.crew].xp += reward.xp
	end
	local newLv = Progression.level(Config, p.xp).level
	grantUnlockItems(player, p, oldLv, newLv)
	for _, q in doneQuests do
		Net.toast(player, `Quest done: {q.name} (+{q.sparks} Sparks)`, "good")
	end
	Meta.applyCosmetics(player)
	Meta.save(player)
	Meta.sync(player)
	return {
		won = info.won,
		xp = reward.xp,
		sparks = reward.sparks,
		rpDelta = rpDelta,
		lines = reward.lines,
		box = boxMsg,
		level = newLv,
		winStreak = p.winStreak,
		run = run,
		rally = { n = info.rally, best = p.bestRally, isBest = info.rally > bestRally and info.rally > 1 },
		first = p.roundsPlayed == 1,
	}
end

-- Clock callbacks
Ctx.hooks.metaChanged = function(_p: Player?)
	Meta.syncAll()
end

Ctx.hooks.dayChanged = function()
	local now = WorldClock.now()
	for _, pl in Players:GetPlayers() do
		local p = Meta.get(pl)
		local roll = Profile.rollover(p, Config, Economy, now)
		if roll.newDay then
			Net.toast(pl, `Day {roll.streakDays} bonus: +{roll.sparks} Sparks`, "good")
		end
		Meta.sync(pl)
	end
end

-- Client meta action handlers --------------------------------------------------

local function buyItem(player: Player, itemId: any, fromMerchant: boolean)
	if type(itemId) ~= "string" then
		return
	end
	local p = Meta.get(player)
	local it = Economy.findItem(Config, itemId)
	if not it then
		Net.toast(player, "That item is gone", "bad")
		return
	end
	if p.owned[it.id] then
		Net.toast(player, "Already owned", "info")
		return
	end
	local price = it.price
	if fromMerchant then
		local offers = Economy.merchantOffers(Config, Economy.merchantSlot(Config, WorldClock.now()), Rng.new)
		local found = false
		for _, o in offers do
			if o.id == it.id then
				price = o.price
				found = true
				break
			end
		end
		if not found then
			Net.toast(player, "That one left the market. New stock soon", "bad")
			return
		end
	end
	if it.robux and price <= 0 then
		-- Studio-only purchase stub for cosmetics.
		p.owned[it.id] = true
		Net.toast(player, `{it.name} is yours`, "good")
		Meta.sync(player)
		return
	end
	if p.sparks < price then
		Net.toast(player, `Need {price} Sparks`, "bad")
		return
	end
	p.sparks -= price
	p.owned[it.id] = true
	Net.toast(player, `Bought {it.name}!`, "good")
	Meta.save(player)
	Meta.sync(player)
end

local function buyRobuxStub(player: Player, itemId: any)
	if type(itemId) ~= "string" then
		return
	end
	local p = Meta.get(player)
	local it = Economy.findItem(Config, itemId)
	if not it or not it.robux then
		return
	end
	if p.owned[it.id] then
		Net.toast(player, "Already owned", "info")
		return
	end
	p.owned[it.id] = true
	Net.toast(player, `{it.name} is yours`, "good")
	Meta.save(player)
	Meta.sync(player)
end

local function equip(player: Player, slot: any, id: any)
	local p = Meta.get(player)
	if slot == "perk" then
		if type(id) ~= "string" then
			return
		end
		local lv = Progression.level(Config, p.xp).level
		for _, perk in Config.Perks do
			if perk.id == id then
				if lv < perk.level then
					Net.toast(player, `Unlocks at level {perk.level}`, "bad")
					return
				end
				p.equipped.perk = id
				Meta.applyCosmetics(player)
				Net.toast(player, `Equipped perk: {perk.name}`, "good")
				Meta.sync(player)
				return
			end
		end
		return
	end
	if slot ~= "skin" and slot ~= "outfit" and slot ~= "banner" and slot ~= "trail" then
		return
	end
	if id == nil or id == "" then
		(p.equipped :: any)[slot] = nil
		Meta.applyCosmetics(player)
		Meta.sync(player)
		return
	end
	if type(id) ~= "string" or not p.owned[id] then
		Net.toast(player, "You do not own that yet", "bad")
		return
	end
	local it = Economy.findItem(Config, id)
	if not it or it.kind ~= slot then
		return
	end
	(p.equipped :: any)[slot] = id
	Meta.applyCosmetics(player)
	Net.toast(player, `Equipped {it.name}`, "good")
	Meta.sync(player)
end

local function openBox(player: Player, index: any, rush: boolean)
	if type(index) ~= "number" then
		return
	end
	local p = Meta.get(player)
	local box = p.boxes[index]
	if not box then
		return
	end
	local now = WorldClock.now()
	local rem = Economy.boxRemaining(box.readyAt, now)
	if rem > 0 then
		if not rush then
			Net.toast(player, "Box still unlocking", "info")
			return
		end
		local cost = Economy.rushCost(rem)
		if p.sparks < cost then
			Net.toast(player, `Need {cost} Sparks to rush`, "bad")
			return
		end
		p.sparks -= cost
	end
	table.remove(p.boxes, index)
	local loot = Economy.openBox(Config, box.tier, Ctx.rand, p.owned)
	p.sparks += loot.sparks
	if loot.item then
		p.owned[loot.item] = true
	end
	if loot.mutation and loot.ball then
		Profile.addVault(p, loot.ball, loot.mutation)
		local m = Economy.mutation(Config, loot.mutation)
		Net.announce(`{player.DisplayName} unboxed a {m and m.name or loot.mutation} {loot.ball}!`, m and m.color)
	end
	Net.meta(player, "loot", {
		tier = box.tier,
		sparks = loot.sparks,
		item = loot.item,
		mutation = loot.mutation,
		ball = loot.ball,
	})
	Meta.save(player)
	Meta.sync(player)
end

local function claimWeekly(player: Player)
	local p = Meta.get(player)
	if p.weekly.claimed then
		Net.toast(player, "Already claimed this week", "info")
		return
	end
	if p.weekly.catches < Config.WeeklyGoal then
		Net.toast(player, `Need {Config.WeeklyGoal - p.weekly.catches} more catches`, "info")
		return
	end
	p.weekly.claimed = true
	p.sparks += 250
	Profile.grantBox(p, Config, Economy, "rare", WorldClock.now())
	Net.toast(player, "Weekly chest claimed: +250 Sparks + Rare Box!", "good")
	Meta.save(player)
	Meta.sync(player)
end

local function sellVaultToBot(player: Player, uid: any)
	if type(uid) ~= "string" then
		return
	end
	local p = Meta.get(player)
	local item, idx = Profile.findVault(p, uid)
	if not item or not idx then
		return
	end
	local val = Trade.value(Config, item.ball, item.mutation)
	local taxed = math.floor(val * (1 - Config.Sparks.TradeTax))
	table.remove(p.vault, idx)
	p.sparks += taxed
	p.stats.trades = (p.stats.trades or 0) + 1
	Net.toast(player, `Sold for {taxed} Sparks`, "good")
	Meta.save(player)
	Meta.sync(player)
end

local function createCrew(player: Player, name: any, pattern: any, c1: any, c2: any)
	local p = Meta.get(player)
	local ok, why = Crew.validName(name)
	if not ok then
		Net.toast(player, why or "Invalid crew name", "bad")
		return
	end
	local banner = { pattern = pattern or "stripes", c1 = tonumber(c1) or 1, c2 = tonumber(c2) or 9 }
	if not Crew.validBanner(Config, banner) then
		Net.toast(player, "Invalid banner", "bad")
		return
	end
	if p.sparks < Config.Sparks.CrewCreateCost then
		Net.toast(player, `Need {Config.Sparks.CrewCreateCost} Sparks`, "bad")
		return
	end
	p.sparks -= Config.Sparks.CrewCreateCost
	local id = "c" .. nextCrewId
	nextCrewId += 1
	crews[id] = {
		id = id,
		name = name,
		tag = Crew.tagFrom(name),
		pattern = banner.pattern,
		c1 = Config.BannerColors[banner.c1],
		c2 = Config.BannerColors[banner.c2],
		xp = 0,
		owner = player.UserId,
		bot = false,
	}
	p.crew = id
	Meta.applyCosmetics(player)
	Net.announce(`New crew formed: [{crews[id].tag}] {name}!`, crews[id].c1)
	Meta.save(player)
	Meta.syncAll()
end

local function joinCrew(player: Player, id: any)
	if type(id) ~= "string" or not crews[id] then
		return
	end
	local p = Meta.get(player)
	p.crew = id
	Meta.applyCosmetics(player)
	Net.toast(player, `Joined [{crews[id].tag}] {crews[id].name}`, "good")
	Meta.save(player)
	Meta.sync(player)
end

local function leaveCrew(player: Player)
	local p = Meta.get(player)
	p.crew = nil
	Meta.applyCosmetics(player)
	Net.toast(player, "Left crew", "info")
	Meta.save(player)
	Meta.sync(player)
end

local function handleTrade(player: Player, cmd: string, data: any)
	if cmd == "tradeStart" then
		local tid = tonumber(data and data.targetId)
		local other = tid and Players:GetPlayerByUserId(tid)
		if not other or other == player then
			Net.toast(player, "Pick another player to trade", "bad")
			return
		end
		activeTrades[player.UserId] = { partner = other, myVault = {}, mySparks = 0, ready = false }
		activeTrades[other.UserId] = { partner = player, myVault = {}, mySparks = 0, ready = false }
		Meta.sync(player)
		Meta.sync(other)
		Net.toast(other, `{player.DisplayName} opened a trade with you`, "info")
	elseif cmd == "tradeCancel" then
		local t = activeTrades[player.UserId]
		activeTrades[player.UserId] = nil
		if t then
			activeTrades[t.partner.UserId] = nil
			Meta.sync(t.partner)
		end
		Meta.sync(player)
	elseif cmd == "tradeOffer" then
		local t = activeTrades[player.UserId]
		if not t then
			return
		end
		local vault = {}
		if type(data.vault) == "table" then
			for _, uid in data.vault do
				if type(uid) == "string" or type(uid) == "number" then
					table.insert(vault, uid)
				end
			end
		end
		local sparks = math.max(0, math.floor(tonumber(data.sparks) or 0))
		local changed = sparks ~= t.mySparks or #vault ~= #t.myVault
		for i, uid in vault do
			changed = changed or t.myVault[i] ~= uid
		end
		t.myVault = vault
		t.mySparks = sparks
		t.ready = data.ready == true
		local otherT = activeTrades[t.partner.UserId]
		if changed and otherT then
			-- a changed offer always needs a fresh yes from the other side
			otherT.ready = false
		end
		if otherT and t.ready and otherT.ready then
			local offer = {
				a = { vault = t.myVault, sparks = t.mySparks },
				b = { vault = otherT.myVault, sparks = otherT.mySparks },
			}
			local ok, why = Trade.apply(Config, offer, Meta.get(player), Meta.get(t.partner))
			if ok then
				Net.toast(player, "Trade complete!", "good")
				Net.toast(t.partner, "Trade complete!", "good")
				Meta.save(player)
				Meta.save(t.partner)
			else
				Net.toast(player, why or "Trade failed", "bad")
				Net.toast(t.partner, why or "Trade failed", "bad")
			end
			activeTrades[player.UserId] = nil
			activeTrades[t.partner.UserId] = nil
		end
		Meta.sync(player)
		if t.partner.Parent then
			Meta.sync(t.partner)
		end
	end
end

function Meta.onAction(player: Player, cmd: any, data: any)
	if not Net.allow(player, "meta", 6, 12) then
		return
	end
	if type(cmd) ~= "string" then
		return
	end
	local d = if type(data) == "table" then data else {}
	if cmd == "sync" then
		Meta.sync(player)
	elseif cmd == "buy" then
		buyItem(player, d.id, d.merchant == true)
	elseif cmd == "buyRobux" then
		buyRobuxStub(player, d.id)
	elseif cmd == "equip" then
		equip(player, d.slot, d.id)
	elseif cmd == "openBox" then
		openBox(player, d.index, d.rush == true)
	elseif cmd == "claimWeekly" then
		claimWeekly(player)
	elseif cmd == "sellVault" then
		sellVaultToBot(player, d.uid)
	elseif cmd == "createCrew" then
		createCrew(player, d.name, d.pattern, d.c1, d.c2)
	elseif cmd == "joinCrew" then
		joinCrew(player, d.id)
	elseif cmd == "leaveCrew" then
		leaveCrew(player)
	elseif cmd == "toggleRanked" then
		local p = Meta.get(player)
		local layers = Meta.layers(player)
		if not layers.ranked then
			Net.toast(player, "Ranked unlocks on Day 4 at level 5", "info")
			return
		end
		p.ranked = not p.ranked
		Meta.sync(player)
	elseif cmd == "tradeStart" or cmd == "tradeCancel" or cmd == "tradeOffer" then
		handleTrade(player, cmd, d)
	end
end

return Meta
