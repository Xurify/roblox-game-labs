--!strict
-- Green Room systems: rewards + levels, wardrobe crates, Prop Cart merchant, Costume Workshop,
-- trading (players + the bot trader Fennel), weekly challenges, daily call sheet, Prime Time,
-- emotes, stage themes, Director perks + queue, and the Robux shop stubs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local Mutations = require(ReplicatedStorage.Shared.Sim.Mutations)
local Schedule = require(ReplicatedStorage.Shared.Sim.Schedule)
local Trade = require(ReplicatedStorage.Shared.Sim.Trade)
local Workshop = require(ReplicatedStorage.Shared.Sim.Workshop)
local Record = require(ReplicatedStorage.Shared.Sim.Record)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local RateLimit = require(ReplicatedStorage.Shared.Sim.RateLimit)

local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Net = require(script.Parent.Net)
local Rig = require(script.Parent.Rig)
local World = require(script.Parent.World)

local Meta = {}

local ROLL: any = Config -- Config satisfies Mutations.RollCfg
local rng = Rng.new(Random.new():NextInteger(1, 2 ^ 30))
local cooldowns: { [Player]: { [string]: number } } = {}

Meta.directorQueue = {} :: { Player }

local function cd(player: Player, key: string, seconds: number): boolean
	local map = cooldowns[player]
	if not map then
		map = {}
		cooldowns[player] = map
	end
	return RateLimit.cooldown(map, key, os.clock(), seconds)
end

function Meta.toast(player: Player, text: string, color: string?)
	Net.send(player, "toast", { text = text, color = color or "info" })
end

function Meta.announce(text: string, color: string?)
	Net.broadcast("announce", { text = text, color = color or "gold" })
end

function Meta.isPrimeTime(): boolean
	return Clock.primeTimeForced or Schedule.isPrimeTime(Clock.now(), Config.PrimeTime.WindowMinutes)
end

function Meta.accountDay(p: Profile.Data): number
	return Schedule.accountDay(p.firstJoin, Clock.now())
end

local function inHub(player: Player): boolean
	return not player:GetAttribute("InMatch")
end

local function ensureWeek(p: Profile.Data)
	local w = Schedule.weekEpoch(Clock.now(), Config.Weekly.EpochOffset)
	if p.weekly.week ~= w then
		p.weekly = { week = w, progress = {}, claimed = {} }
	end
end

local function itemView(it: Profile.InvItem): { [string]: any }
	local o = (Config.Outfits :: any)[it.outfit]
	return {
		uid = it.uid,
		outfit = it.outfit,
		mutation = it.mutation,
		label = Mutations.label(ROLL, it),
		rarity = if o then o.rarity else "Common",
		value = Mutations.value(ROLL, it),
	}
end

local function fennelStock(epoch: number): { Mutations.Item }
	local r = Rng.new(epoch * 31 + 7)
	local out = {}
	for _ = 1, 3 do
		local item = Mutations.rollItem(ROLL, r, 0, 3)
		table.insert(out, item)
	end
	return out
end

local function merchantStock(epoch: number): { Schedule.StockSlot }
	return Schedule.merchantStock(
		Rng,
		epoch,
		Config.CratePool,
		ROLL.Outfits,
		ROLL.Merchant.PriceByRarity,
		ROLL.Mutations,
		Config.Merchant.Slots,
		Config.Merchant.MutationChance
	)
end

-- ------------------------------------------------------------------ view
function Meta.view(player: Player): { [string]: any }?
	local p = Data.get(player)
	if not p then
		return nil
	end
	local now = Clock.now()
	ensureWeek(p)
	local day = Meta.accountDay(p)
	local nextLevel, nextUnlock = Progression.nextUnlock(Config.Progression, Config.Unlocks, p.level)
	local inv = {}
	for _, it in p.inventory do
		table.insert(inv, itemView(it))
	end
	local perks = {}
	for _, id in Config.Director.PerkOrder do
		local def = (Config.Director.Perks :: any)[id]
		table.insert(perks, {
			id = id,
			name = def.name,
			desc = def.desc,
			unlockDay = def.unlockDay,
			unlocked = day >= def.unlockDay,
			equipped = table.find(p.equippedPerks, id) ~= nil,
		})
	end
	local jobs = {}
	for _, j in p.workshop do
		local def = (Config.Workshop.Jobs :: any)[j.job]
		table.insert(jobs, { job = j.job, name = if def then def.name else j.job, readyAt = j.readyAt })
	end
	local week = p.weekly.week
	local challenges = {}
	for _, ch in Config.Weekly.Challenges do
		table.insert(challenges, {
			id = ch.id,
			label = ch.label,
			goal = ch.goal,
			progress = math.min(ch.goal, p.weekly.progress[ch.id] or 0),
			claimed = p.weekly.claimed[ch.id] == true,
		})
	end
	local mEpoch = Schedule.merchantEpoch(now, Config.Merchant.RotationSeconds)
	local stock = {}
	for i, s in merchantStock(mEpoch) do
		local view = itemView({ uid = 0, outfit = s.outfit, mutation = s.mutation })
		view.price = s.price
		view.bought = p.boughtEpoch[`{mEpoch}:{i}`] == true
		table.insert(stock, view)
	end
	local fStock = {}
	for i, it in fennelStock(mEpoch) do
		local view = itemView({ uid = 0, outfit = it.outfit, mutation = it.mutation })
		view.bought = p.boughtEpoch[`F{mEpoch}:{i}`] == true
		table.insert(fStock, view)
	end
	local emotes, themes = {}, {}
	for id in p.emotes do
		table.insert(emotes, id)
	end
	for id in p.themes do
		table.insert(themes, id)
	end
	table.sort(emotes)
	table.sort(themes)
	local queuePos = table.find(Meta.directorQueue, player)
	local g = p.grudges[p.rival]
	local primeLeft = Schedule.primeTimeLeft(now, Config.PrimeTime.WindowMinutes)
	return {
		now = now,
		rival = if g then { name = p.rival, you = g.you, them = g.them, outfit = g.outfit } else nil,
		coins = p.coins,
		level = p.level,
		xp = p.xp,
		xpToNext = Progression.xpToNext(Config.Progression, p.level),
		unlockProgress = Progression.unlockProgress(Config.Progression, Config.Unlocks, p),
		nextUnlockLevel = nextLevel,
		nextUnlockLabel = nextUnlock.label,
		tokens = p.tokens,
		inventory = inv,
		equipped = p.equipped,
		emotes = emotes,
		themes = themes,
		equippedTheme = p.equippedTheme,
		perks = perks,
		accountDay = day,
		workshop = jobs,
		workshopSlots = p.workshopSlots,
		weekly = {
			week = week,
			endsAt = now + Schedule.weekSecondsLeft(now, Config.Weekly.EpochOffset),
			featured = Schedule.weeklyFeatured(Config.Weekly.FeaturedMutations, week),
			challenges = challenges,
			bonusClaimed = p.weekly.claimed.Bonus == true,
		},
		merchant = {
			epoch = mEpoch,
			endsAt = now + Schedule.merchantSecondsLeft(now, Config.Merchant.RotationSeconds),
			stock = stock,
		},
		fennel = { epoch = mEpoch, stock = fStock },
		primeTime = Meta.isPrimeTime(),
		primeEndsAt = if Clock.primeTimeForced then now + 600 else now + primeLeft,
		primeStartsAt = now + Schedule.secondsToPrimeTime(now, Config.PrimeTime.WindowMinutes),
		freeCrates = p.freeCrates,
		encoreCrates = p.encoreCrates,
		starterOpened = p.starterOpened,
		pity = p.pity,
		matches = p.matches,
		kills = p.kills,
		wins = p.wins,
		directed = p.directed,
		directorQueue = queuePos,
		rookie = p.matches < Config.Match.RookieMatches,
		marshUnlocked = day >= Config.Days.MarshUnlockDay,
		mutationsSeen = p.mutationsSeen,
		purchases = p.purchases,
		usingDataStore = Data.usingDataStore(),
		studio = RunService:IsStudio(),
	}
end

function Meta.push(player: Player)
	local v = Meta.view(player)
	if v then
		Net.send(player, "profile", v)
	end
end

function Meta.pushAll()
	for _, pl in Players:GetPlayers() do
		Meta.push(pl)
	end
end

-- ------------------------------------------------------------------ costume
function Meta.dress(player: Player)
	local p = Data.get(player)
	local char = player.Character
	if not p or not char then
		return
	end
	local outfit, mutation = "Contestant", nil
	local item = if p.equipped then Profile.findItem(p, p.equipped) else nil
	if item then
		outfit, mutation = item.outfit, item.mutation
	end
	for _, acc in char:GetChildren() do
		if acc:IsA("Accessory") and acc.AccessoryType == Enum.AccessoryType.Hat then
			acc:Destroy()
		end
	end
	Rig.dress(char, outfit, mutation)
	player:SetAttribute("Outfit", outfit)
end

-- ------------------------------------------------------------------ grants
local function grantUnlock(player: Player, p: Profile.Data, u: Progression.Unlock)
	if u.kind == "outfit" then
		if not Profile.ownsOutfit(p, u.id) then
			Profile.addItem(p, u.id, nil)
		end
	elseif u.kind == "emote" then
		p.emotes[u.id] = true
	elseif u.kind == "theme" then
		p.themes[u.id] = true
	elseif u.kind == "crate" then
		if u.id == "Encore" then
			p.encoreCrates += 1
		else
			p.freeCrates += 1
		end
	elseif u.kind == "slot" then
		p.workshopSlots = math.max(p.workshopSlots, 2)
	end
	Meta.toast(player, `Unlocked: {u.label}!`, "unlock")
end

function Meta.addXp(player: Player, amount: number)
	local p = Data.get(player)
	if not p then
		return
	end
	local reached = Progression.addXp(Config.Progression, p, amount)
	for _, lvl in reached do
		Net.send(player, "levelUp", { level = lvl })
		local u = Progression.unlockAt(Config.Progression, Config.Unlocks, lvl)
		if u then
			grantUnlock(player, p, u)
		end
	end
end

function Meta.addCoins(player: Player, amount: number)
	local p = Data.get(player)
	if p then
		p.coins = math.max(0, p.coins + math.floor(amount))
	end
end

function Meta.weeklyAdd(player: Player, id: string, n: number)
	local p = Data.get(player)
	if not p then
		return
	end
	ensureWeek(p)
	p.weekly.progress[id] = (p.weekly.progress[id] or 0) + n
end

function Meta.recordItem(player: Player, item: Profile.InvItem, source: string)
	local p = Data.get(player)
	if not p then
		return
	end
	local o = (Config.Outfits :: any)[item.outfit]
	local m = Mutations.find(Config.Mutations, item.mutation)
	if item.mutation then
		p.mutationsSeen[item.mutation] = true
	end
	Net.send(player, "crate", {
		label = Mutations.label(ROLL, item),
		outfit = item.outfit,
		mutation = item.mutation,
		rarity = if o then o.rarity else "Common",
		color = if m then m.color else (if o then o.color else { 1, 1, 1 }),
		source = source,
		uid = item.uid,
	})
	if Mutations.isAnnounceWorthy(ROLL, item) then
		Meta.announce(`{player.DisplayName} pulled a {Mutations.label(ROLL, item)}!`, "mutation")
	end
end

-- "Previously on...": what happened last time, for somebody who has been away.
function Meta.previously(player: Player)
	local p = Data.get(player)
	local lines = if p then Record.previously(p.lastShow, Clock.now(), Config.Trailer.AwaySeconds) else nil
	if p and lines then
		local g = p.grudges[p.lastShow.by or ""]
		Net.send(player, "previously", {
			lines = lines,
			place = p.lastShow.place,
			arena = p.lastShow.arena,
			by = if g then p.lastShow.by else nil,
			outfit = if g then g.outfit else nil,
		})
	end
end

-- Pays an episode outcome. Returns the payout for the results card.
function Meta.payEpisode(player: Player, outcome: Progression.EpisodeOutcome): Progression.Payout?
	local p = Data.get(player)
	if not p then
		return nil
	end
	local pay = Progression.episodePayout(Config.Rewards, outcome)
	p.coins += pay.coins
	p.tokens += pay.tokens
	if outcome.role == "director" then
		p.directed += 1
		Meta.weeklyAdd(player, "Director", 1)
	else
		p.matches += 1
		p.kills += outcome.kills or 0
		if outcome.placement == 1 then
			p.wins += 1
		end
		if (outcome.placement or 99) <= 3 then
			Meta.weeklyAdd(player, "TopThree", 1)
		end
		Meta.weeklyAdd(player, "Kills", outcome.kills or 0)
	end
	Meta.addXp(player, pay.xp)
	Meta.push(player)
	return pay
end

-- ------------------------------------------------------------------ crates
local function rollInto(player: Player, p: Profile.Data, luck: number?, source: string): Profile.InvItem
	local item, pity = Mutations.rollItem(ROLL, rng, p.pity, luck)
	p.pity = pity
	local inv = Profile.addItem(p, item.outfit, item.mutation)
	Meta.recordItem(player, inv, source)
	return inv
end

function Meta.openStarter(player: Player)
	local p = Data.get(player)
	if not p or p.starterOpened then
		return
	end
	p.starterOpened = true
	-- guaranteed Rare or better, so the first reward feels special
	local item: Mutations.Item = { outfit = "Showrunner" }
	for _ = 1, 12 do
		local roll = Mutations.rollOutfit(ROLL, rng, 3)
		if (Config.Outfits :: any)[roll].rarity ~= "Common" then
			item.outfit = roll
			break
		end
	end
	local inv = Profile.addItem(p, item.outfit, nil)
	p.equipped = inv.uid
	p.coins += 50
	player:SetAttribute("StarterOpened", true)
	Meta.recordItem(player, inv, "Starter Crate")
	Meta.dress(player)
	Meta.toast(player, "Outfit equipped! +50 coins. The episode starts soon.", "good")
	Meta.push(player)
end

function Meta.checkStarter(player: Player)
	if player:GetAttribute("StarterOpened") then
		return
	end
	local p = Data.get(player)
	if not p then
		return
	end
	if p.starterOpened then
		player:SetAttribute("StarterOpened", true)
		return
	end
	local crate = World.starterCrate
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if crate and root and (root.Position - crate.Position).Magnitude <= 8 then
		Meta.openStarter(player)
	end
end

Net.on("openCrate", "Meta", function(player, payload)
	local kind = Net.str(payload.kind, 12)
	local p = Data.get(player)
	if not p or not kind or not cd(player, "crate", 0.8) then
		return
	end
	if kind == "Encore" then
		if p.encoreCrates <= 0 then
			return Meta.toast(player, "No Encore Crates", "bad")
		end
		p.encoreCrates -= 1
		rollInto(player, p, Config.Crates.Encore.luck, "Encore Crate")
	elseif kind == "Free" then
		if p.freeCrates <= 0 then
			return Meta.toast(player, "No free crates", "bad")
		end
		p.freeCrates -= 1
		rollInto(player, p, nil, "Free Wardrobe Crate")
	elseif kind == "Wardrobe" then
		if not Profile.spend(p, Config.Crates.Wardrobe.price) then
			return Meta.toast(player, `Need {Config.Crates.Wardrobe.price} coins`, "bad")
		end
		rollInto(player, p, nil, "Wardrobe Crate")
	else
		return
	end
	Meta.push(player)
end)

Net.on("equip", "Meta", function(player, payload)
	local p = Data.get(player)
	local uid = Net.int(payload.uid, 1, 1e9)
	if not p or not uid then
		return
	end
	if not Profile.findItem(p, uid) then
		return -- ownership check
	end
	p.equipped = uid
	if inHub(player) then
		Meta.dress(player)
	else
		Meta.toast(player, "Outfit will show after this episode", "info")
	end
	Meta.push(player)
end)

-- ------------------------------------------------------------------ Prop Cart merchant
Net.on("buyCart", "Meta", function(player, payload)
	local p = Data.get(player)
	local slot = Net.int(payload.slot, 1, Config.Merchant.Slots)
	local epoch = Net.int(payload.epoch, 0, 1e9)
	if not p or not slot or not epoch then
		return
	end
	local now = Clock.now()
	if epoch ~= Schedule.merchantEpoch(now, Config.Merchant.RotationSeconds) then
		return Meta.toast(player, "The Prop Cart just restocked!", "bad")
	end
	local key = `{epoch}:{slot}`
	if p.boughtEpoch[key] then
		return
	end
	local s = merchantStock(epoch)[slot]
	if not s or not Profile.spend(p, s.price) then
		return Meta.toast(player, "Not enough coins", "bad")
	end
	p.boughtEpoch[key] = true
	local inv = Profile.addItem(p, s.outfit, s.mutation)
	Meta.recordItem(player, inv, "Prop Cart")
	Meta.push(player)
end)

-- ------------------------------------------------------------------ Workshop (overnight timers)
Net.on("workshopStart", "Meta", function(player, payload)
	local p = Data.get(player)
	local job = Net.str(payload.job, 16)
	if not p or not job then
		return
	end
	local cfg = (Config.Workshop.Jobs :: any)[job]
	local ok, why = Workshop.canStart(p.workshop, p.workshopSlots, p.coins, cfg)
	if not ok or not cfg then
		return Meta.toast(player, why or "Can't start", "bad")
	end
	Profile.spend(p, cfg.cost)
	Workshop.start(p.workshop, job, cfg, Clock.now())
	Meta.toast(player, `{cfg.name} started. Come back when it's done!`, "good")
	Meta.push(player)
end)

Net.on("workshopCollect", "Meta", function(player, _payload)
	local p = Data.get(player)
	if not p then
		return
	end
	local done = Workshop.collect(p.workshop, Clock.now())
	if #done == 0 then
		return Meta.toast(player, "Nothing ready yet", "info")
	end
	for _, j in done do
		rollInto(player, p, j.luck, "Workshop")
	end
	Meta.push(player)
end)

-- ------------------------------------------------------------------ trading
type TradeLink = { session: Trade.Session, a: Player, b: Player }
local trades: { [Player]: TradeLink } = {}
local invites: { [Player]: Player } = {} -- invitee -> inviter

local function tradeState(link: TradeLink, me: Player): { [string]: any }
	local other = if link.a == me then link.b else link.a
	local myKey, theirKey = tostring(me.UserId), tostring(other.UserId)
	local function items(pl: Player, key: string)
		local p = Data.get(pl)
		local out = {}
		if p then
			for _, uid in link.session.offers[key] do
				local it = Profile.findItem(p, uid)
				if it then
					table.insert(out, itemView(it))
				end
			end
		end
		return out
	end
	return {
		open = true,
		partner = other.DisplayName,
		version = link.session.version,
		mine = items(me, myKey),
		theirs = items(other, theirKey),
		myConfirmed = link.session.confirmed[myKey],
		theirConfirmed = link.session.confirmed[theirKey],
	}
end

local function pushTrade(link: TradeLink)
	Net.send(link.a, "trade", tradeState(link, link.a))
	Net.send(link.b, "trade", tradeState(link, link.b))
end

local function closeTrade(player: Player, reason: string?)
	local link = trades[player]
	if not link then
		return
	end
	trades[link.a] = nil
	trades[link.b] = nil
	for _, pl in { link.a, link.b } do
		Net.send(pl, "trade", { open = false })
		if reason then
			Meta.toast(pl, reason, "info")
		end
	end
end

Net.on("tradeInvite", "Meta", function(player, payload)
	local uid = Net.int(payload.userId, -1e12, 1e12)
	if not uid or trades[player] or not cd(player, "invite", 3) then
		return
	end
	local target = Players:GetPlayerByUserId(uid)
	if not target or target == player or trades[target] then
		return Meta.toast(player, "That player is busy", "bad")
	end
	if not inHub(player) or not inHub(target) then
		return Meta.toast(player, "Trades happen in the Green Room", "bad")
	end
	invites[target] = player
	Net.send(target, "tradeInvite", { from = player.DisplayName, userId = player.UserId })
	Meta.toast(player, `Trade invite sent to {target.DisplayName}`, "info")
end)

Net.on("tradeAccept", "Meta", function(player, payload)
	local uid = Net.int(payload.userId, -1e12, 1e12)
	local inviter = invites[player]
	if not uid or not inviter or inviter.UserId ~= uid or trades[player] or trades[inviter] then
		return
	end
	invites[player] = nil
	if inviter.Parent ~= Players then
		return
	end
	local link = { session = Trade.open(tostring(inviter.UserId), tostring(player.UserId)), a = inviter, b = player }
	trades[inviter] = link
	trades[player] = link
	pushTrade(link)
end)

Net.on("tradeOffer", "Meta", function(player, payload)
	local link = trades[player]
	local p = Data.get(player)
	if not link or not p or type(payload.uids) ~= "table" then
		return
	end
	local uids = {}
	for _, v in payload.uids do
		local n = Net.int(v, 1, 1e9)
		if n and not table.find(uids, n) then
			table.insert(uids, n)
		end
	end
	local ok, why = Trade.setOffer(link.session, tostring(player.UserId), p, uids)
	if not ok then
		return Meta.toast(player, why or "Invalid offer", "bad")
	end
	pushTrade(link)
end)

Net.on("tradeConfirm", "Meta", function(player, payload)
	local link = trades[player]
	local version = Net.int(payload.version, 0, 1e9)
	if not link or not version then
		return
	end
	local both = Trade.confirm(link.session, tostring(player.UserId), version)
	if not both then
		return pushTrade(link)
	end
	local pa, pb = Data.get(link.a), Data.get(link.b)
	if not pa or not pb then
		return closeTrade(player, "Trade cancelled")
	end
	local ok, why = Trade.execute(link.session, pa, pb)
	if ok then
		for _, pair in { { link.a, pa }, { link.b, pb } } do
			local pl, pp = pair[1] :: Player, pair[2] :: Profile.Data
			if pp.equipped == nil and #pp.inventory > 0 then
				pp.equipped = pp.inventory[1].uid
			end
			Meta.dress(pl)
			Meta.push(pl)
			Data.save(pl)
		end
		closeTrade(player, "Trade complete!")
	else
		closeTrade(player, `Trade failed: {why or "?"}`)
	end
end)

Net.on("tradeCancel", "Meta", function(player, _payload)
	closeTrade(player, "Trade cancelled")
end)

-- Fennel, the always-online bot trader: accepts when your offer is worth >= 90% of what you take.
Net.on("fennelTrade", "Meta", function(player, payload)
	local p = Data.get(player)
	local slot = Net.int(payload.slot, 1, 3)
	if not p or not slot or type(payload.uids) ~= "table" or not cd(player, "fennel", 1) then
		return
	end
	local uids = {}
	for _, v in payload.uids do
		local n = Net.int(v, 1, 1e9)
		if n and not table.find(uids, n) then
			table.insert(uids, n)
		end
	end
	local ok, why = Trade.validOffer(p, uids)
	if not ok or #uids == 0 then
		return Meta.toast(player, why or "Offer at least one outfit", "bad")
	end
	local epoch = Schedule.merchantEpoch(Clock.now(), Config.Merchant.RotationSeconds)
	local key = `F{epoch}:{slot}`
	if p.boughtEpoch[key] then
		return Meta.toast(player, "Fennel already traded that one", "bad")
	end
	local want = fennelStock(epoch)[slot]
	local offered = 0
	for _, uid in uids do
		local it = Profile.findItem(p, uid)
		if it then
			offered += Mutations.value(ROLL, it)
		end
	end
	local need = math.ceil(Mutations.value(ROLL, want) * 0.9)
	if offered < need then
		return Meta.toast(player, `Fennel: "Not enough! I need {need} value, you offered {offered}."`, "bad")
	end
	for _, uid in uids do
		Profile.removeItem(p, uid)
	end
	p.boughtEpoch[key] = true
	local inv = Profile.addItem(p, want.outfit, want.mutation)
	if p.equipped == nil or not Profile.findItem(p, p.equipped) then
		p.equipped = inv.uid
		Meta.dress(player)
	end
	Meta.recordItem(player, inv, "Trade with Fennel")
	Meta.push(player)
end)

-- ------------------------------------------------------------------ weekly + daily
Net.on("weeklyClaim", "Meta", function(player, payload)
	local p = Data.get(player)
	local id = Net.str(payload.id, 16)
	if not p or not id then
		return
	end
	ensureWeek(p)
	local reward = Config.Weekly.RewardCoins // #Config.Weekly.Challenges
	if id == "Bonus" then
		for _, ch in Config.Weekly.Challenges do
			if not p.weekly.claimed[ch.id] then
				return Meta.toast(player, "Claim all 4 challenges first", "bad")
			end
		end
		if p.weekly.claimed.Bonus then
			return
		end
		p.weekly.claimed.Bonus = true
		-- weekly hook: the featured mutation is guaranteed
		local featured = Schedule.weeklyFeatured(Config.Weekly.FeaturedMutations, p.weekly.week)
		local outfit = Mutations.rollOutfit(ROLL, rng, Config.Crates.Encore.luck)
		local inv = Profile.addItem(p, outfit, featured)
		Meta.recordItem(player, inv, "Weekly Finale")
	else
		local ch: any = nil
		for _, c in Config.Weekly.Challenges do
			if c.id == id then
				ch = c
			end
		end
		if not ch or p.weekly.claimed[id] or (p.weekly.progress[id] or 0) < ch.goal then
			return
		end
		p.weekly.claimed[id] = true
		p.coins += reward
		Meta.toast(player, `Weekly challenge done: +{reward} coins`, "good")
	end
	Meta.push(player)
end)

function Meta.checkDaily(player: Player)
	local p = Data.get(player)
	if not p then
		return
	end
	local day = Schedule.dayIndex(Clock.now())
	if day > p.lastDaily then
		p.lastDaily = day
		p.freeCrates += 1
		Meta.toast(player, "Daily Call Sheet: a free Wardrobe Crate is waiting!", "unlock")
		Meta.push(player)
	end
end

-- ------------------------------------------------------------------ emotes, themes, perks, shop
Net.on("emote", "Meta", function(player, payload)
	local p = Data.get(player)
	local id = Net.str(payload.id, 16)
	if not p or not id or not p.emotes[id] or not cd(player, "emote", 2.5) then
		return
	end
	local def = (Config.Emotes :: any)[id]
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not def or not head then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Emote"
	bb.Size = UDim2.fromScale(4, 4)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Text = def.icon
	t.Parent = bb
	bb.Parent = head
	Debris:AddItem(bb, 2.4)
	Net.broadcast("emote", { userId = player.UserId, id = id })
end)

Net.on("theme", "Meta", function(player, payload)
	local p = Data.get(player)
	local id = Net.str(payload.id, 20)
	if not p or not id or not p.themes[id] then
		return
	end
	p.equippedTheme = id
	Meta.toast(player, `Stage theme set: {(Config.Themes :: any)[id].name}. It plays when you direct.`, "good")
	Meta.push(player)
end)

Net.on("perk", "Meta", function(player, payload)
	local p = Data.get(player)
	local id = Net.str(payload.id, 16)
	if not p or not id then
		return
	end
	local def = (Config.Director.Perks :: any)[id]
	if not def then
		return
	end
	if Meta.accountDay(p) < def.unlockDay then
		return Meta.toast(player, `Unlocks on day {def.unlockDay}`, "bad")
	end
	local idx = table.find(p.equippedPerks, id)
	if idx then
		table.remove(p.equippedPerks, idx)
	elseif #p.equippedPerks >= Config.Director.MaxEquippedPerks then
		return Meta.toast(player, `Max {Config.Director.MaxEquippedPerks} perks`, "bad")
	else
		table.insert(p.equippedPerks, id)
	end
	Meta.push(player)
end)

Net.on("directorQueue", "Director", function(player, payload)
	local p = Data.get(player)
	if not p then
		return
	end
	local idx = table.find(Meta.directorQueue, player)
	if payload.leave then
		if idx then
			table.remove(Meta.directorQueue, idx)
		end
	elseif not idx then
		if p.tokens < Config.Director.TokenCost then
			return Meta.toast(player, `Need {Config.Director.TokenCost} Director Tokens (earn 1 per episode)`, "bad")
		end
		table.insert(Meta.directorQueue, player)
		Meta.toast(player, `Queued for the Director's chair (#{#Meta.directorQueue})`, "good")
	end
	Meta.push(player)
end)

-- Called by Match at intermission: the first queued player who can still pay takes the seat.
function Meta.popDirector(): Player?
	while #Meta.directorQueue > 0 do
		local pl = table.remove(Meta.directorQueue, 1) :: Player
		local p = Data.get(pl)
		if pl.Parent == Players and p and p.tokens >= Config.Director.TokenCost then
			p.tokens -= Config.Director.TokenCost
			Meta.push(pl)
			return pl
		end
	end
	return nil
end

Net.on("shopBuy", "Meta", function(player, payload)
	local p = Data.get(player)
	local id = Net.str(payload.id, 32)
	if not p or not id then
		return
	end
	local entry: any = nil
	for _, e in Config.Shop do
		if e.id == id then
			entry = e
		end
	end
	if not entry or p.purchases[id] then
		return
	end
	if not RunService:IsStudio() then
		return Meta.toast(player, "The store opens at launch", "info")
	end
	p.purchases[id] = true
	if entry.kind == "outfit" then
		local inv = Profile.addItem(p, entry.item, nil)
		Meta.recordItem(player, inv, "Shop")
	elseif entry.kind == "theme" then
		p.themes[entry.item] = true
	elseif entry.kind == "emote" then
		p.emotes[entry.item] = true
	elseif entry.kind == "slot" then
		p.workshopSlots = math.min(3, p.workshopSlots + 1)
	end
	Meta.toast(player, `Studio: simulated purchase of {entry.label} (R${entry.robux})`, "good")
	Meta.push(player)
end)

Net.on("sitOut", "Meta", function(player, payload)
	player:SetAttribute("SitOut", payload.on == true)
	Meta.toast(player, if payload.on then "You'll sit out the next episode" else "You're back in the lineup", "info")
end)

Net.on("requestProfile", "Meta", function(player, _payload)
	Meta.push(player)
end)

-- ------------------------------------------------------------------ periodic
local lastPrime = Meta.isPrimeTime()
local lastEpoch = Schedule.merchantEpoch(Clock.now(), Config.Merchant.RotationSeconds)

function Meta.tick()
	local prime = Meta.isPrimeTime()
	if prime ~= lastPrime then
		lastPrime = prime
		if prime then
			Meta.announce("PRIME TIME is on air! Double rewards for the next 10 minutes.", "prime")
		end
		Meta.pushAll()
	end
	local epoch = Schedule.merchantEpoch(Clock.now(), Config.Merchant.RotationSeconds)
	if epoch ~= lastEpoch then
		lastEpoch = epoch
		Meta.announce("The Prop Cart restocked and Fennel has new outfits to trade!", "info")
		Meta.pushAll()
	end
	for _, pl in Players:GetPlayers() do
		Meta.checkDaily(pl)
		Meta.checkStarter(pl)
	end
end

function Meta.onLeave(player: Player)
	closeTrade(player, "Your trade partner left")
	invites[player] = nil
	cooldowns[player] = nil
	local idx = table.find(Meta.directorQueue, player)
	if idx then
		table.remove(Meta.directorQueue, idx)
	end
end

return Meta
