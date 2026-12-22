--!strict
-- Rewards, banking, shops, forge, mutations, trading and the per-player State sync.
-- Every request here is an intent: the server checks ownership, price and gates first.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Merchant = require(ReplicatedStorage.Shared.Sim.Merchant)
local Mutations = require(ReplicatedStorage.Shared.Sim.Mutations)
local Schedule = require(ReplicatedStorage.Shared.Sim.Schedule)
local Trading = require(ReplicatedStorage.Shared.Sim.Trading)
local Chemistry = require(ReplicatedStorage.Shared.Sim.Chemistry)
local Clock = require(script.Parent.Clock)
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Combat = require(script.Parent.Combat)

type Profile = Profile.Profile
type Combatant = Combat.Combatant

export type Grant = {
	shards: number?,
	unbanked: number?,
	renown: number?,
	xp: number?,
	element: string?,
	relic: string?,
}

type TradeOffer = { from: Player, give: Trading.Offer, want: Trading.Offer, at: number }

local SimCfg: any = Config
local R = Config.Rewards

local Economy = {}
Economy.dirty = {} :: { [Player]: boolean }
Economy.sessionStart = {} :: { [Player]: { at: number, renown: number, shards: number } }
Economy.trades = {} :: { [Player]: TradeOffer } -- keyed by the receiving player
Economy.forceCoplay = false
Economy.extra = function(_player: Player): { [string]: any }
	return {}
end
Economy.onIsland = function(_player: Player, _index: number) end

local rng = Random.new()
local rewardWindow: { [Player]: { at: number, n: number } } = {}

local function rgb3(t: { number }): { number }
	return t
end

function Economy.profile(player: Player): Profile?
	return PlayerData.get(player)
end

function Economy.mark(player: Player)
	Economy.dirty[player] = true
end

function Economy.coplay(player: Player): boolean
	if Economy.forceCoplay then
		return true
	end
	local c = Combat.byPlayer[player]
	if not c or not c.arena then
		return false
	end
	for other, oc in Combat.byPlayer do
		if other ~= player and oc.arena == c.arena and (c.team == 0 or oc.team == c.team) then
			return true
		end
	end
	return false
end

local function season(): Schedule.Season
	local s = Schedule.season(Config.Weekly.Seasons, Config.Weekly.EpochOffset, Clock.now())
	return s
end

local function prismatic(p: Profile): boolean
	for _, e in p.loadout do
		local g = p.gauntlets[e]
		if g and g.mutation == "Prismatic" then
			return true
		end
	end
	return false
end

function Economy.relicDef(id: string): { id: string, name: string, rarity: string, value: number }?
	for _, r in Config.Relics do
		if r.id == id then
			return r
		end
	end
	return nil
end

function Economy.rollRelic(p: Profile): string
	local island = Progression.islandIndex(SimCfg, p.renown)
	local weights: { [string]: number } = table.clone(Config.RelicWeights :: any)
	if island >= #Config.Islands then
		weights.Mythic *= 2
	end
	local total = 0
	for _, r in Config.Relics do
		total += weights[r.rarity] or 0
	end
	local roll = rng:NextNumber() * total
	for _, r in Config.Relics do
		roll -= weights[r.rarity] or 0
		if roll <= 0 then
			return r.id
		end
	end
	return Config.Relics[1].id
end

function Economy.giveRelic(player: Player, p: Profile, id: string, source: string)
	p.relics[id] = (p.relics[id] or 0) + 1
	local def = Economy.relicDef(id)
	if def then
		Net.notify(player, `{source}: {def.rarity} relic, {def.name}!`, "reward")
		if def.rarity == "Mythic" or def.rarity == "Epic" then
			Net.announce(`{player.DisplayName} found a {def.rarity} relic, {def.name}!`, { 255, 200, 90 })
		end
	end
end

-- Apply rewards with co-play and season multipliers. Renown and XP are never at risk.
-- Returns the shards and renown really added, so a result card can show them.
function Economy.grant(player: Player, g: Grant, reason: string?): (number, number)
	local p = PlayerData.get(player)
	if not p then
		return 0, 0
	end
	local gotShards, gotRenown = 0, 0
	local mult = 1 + (if Economy.coplay(player) then R.CoPlayBonus else 0)
	local shardMult = mult * (if prismatic(p) then 1.1 else 1)
	local s = season()
	local parts = {}
	if g.renown and g.renown > 0 then
		local before = Progression.islandIndex(SimCfg, p.renown)
		local add = math.floor(g.renown * mult + 0.5)
		p.renown += add
		gotRenown = add
		table.insert(parts, `+{add} renown`)
		local after = Progression.islandIndex(SimCfg, p.renown)
		if after > before then
			local name = Progression.islandName(SimCfg, after)
			local isl = Config.Islands[after]
			local perk = if isl then isl.perk else "A new Rift Isle and richer relic odds"
			Net.notify(player, perk, "unlock", { 44, 181, 184 }, `{name} is open`)
			Net.announce(`{player.DisplayName} reached {name}!`, { 140, 255, 160 })
			Economy.onIsland(player, after)
		end
	end
	if g.shards and g.shards > 0 then
		local add = math.floor(g.shards * shardMult + 0.5)
		p.shards += add
		gotShards = add
		table.insert(parts, `+{add} shards`)
	end
	if g.unbanked and g.unbanked > 0 then
		local c = Combat.byPlayer[player]
		local add = math.floor(g.unbanked * shardMult + 0.5)
		if c then
			c.unbanked += add
			Combat.refresh(c)
		end
		table.insert(parts, `+{add} unbanked`)
	end
	if g.xp and g.xp > 0 and g.element then
		local gs = p.gauntlets[g.element]
		if gs and gs.owned then
			local add = g.xp * (if s.element == g.element then Config.Weekly.FeaturedMultiplier else 1)
			gs.xp += math.floor(add * mult + 0.5)
		end
	end
	if g.relic then
		Economy.giveRelic(player, p, g.relic, reason or "Reward")
	end
	if reason and #parts > 0 then
		Net.notify(player, `{reason}  {table.concat(parts, "  ")}`, "reward")
	end
	Economy.mark(player)
	return gotShards, gotRenown
end

-- Unbanked run shards move into the bank at a shrine, in the Haven, or when a match ends.
function Economy.bank(c: Combatant, where: string)
	local player = c.player
	if not player or c.unbanked <= 0 then
		return
	end
	local p = PlayerData.get(player)
	if not p then
		return
	end
	local n, chain, kos = c.unbanked, c.runChain, c.runKos
	local wasBank, wasChain = p.bestBank, p.bestChain
	p.shards += n
	p.bestBank = math.max(wasBank, n)
	p.bestChain = math.max(wasChain, chain)
	c.unbanked, c.runChain, c.runKos = 0, 0, 0
	Combat.refresh(c)
	-- The run's closing beat: what it made, against the best so far, and the next mark worth chasing.
	Net.Notify:FireClient(player, {
		kind = "bank",
		text = where,
		shards = n,
		chain = chain,
		kos = kos,
		bestBank = p.bestBank,
		bestChain = p.bestChain,
		newBank = n > wasBank,
		newChain = chain > wasChain,
		nextChain = Progression.nextMark(p.bestChain),
	})
	Economy.mark(player)
end

local function allowReward(player: Player, now: number): boolean
	local w = rewardWindow[player]
	if not w or now - w.at >= 1 then
		rewardWindow[player] = { at = now, n = 1 }
		return true
	end
	w.n += 1
	return w.n <= 6
end

local function isRun(c: Combatant): boolean
	return c.mode == "battle"
end

function Economy.onKO(victim: Combatant, killerId: string?, assists: { string }, now: number)
	-- Victim drops half of their unbanked run loot as a shard orb (only run loot is ever at risk).
	if victim.player and victim.unbanked > 0 and victim.arena and victim.mode == "battle" then
		local lost = math.floor(victim.unbanked * R.UnbankedLossFraction)
		victim.unbanked -= lost
		local pos = Combat.pos(victim)
		if pos and lost > 0 then
			Combat.dropOrb(victim.arena, pos, lost, now)
			Net.notify(
				victim.player,
				`Knocked out! Dropped {lost} unbanked shards. Bank at a shrine to keep them safe.`,
				"warn"
			)
		end
		Combat.refresh(victim)
	end
	local killer = if killerId then Combat.all[killerId] else nil
	local inBossFight = victim.kind == "boss"
	if killer and killer.player and not inBossFight then
		local player = killer.player
		local p = PlayerData.get(player)
		if p then
			p.kills += 1
			if not p.firstSparkClaimed then
				p.firstSparkClaimed = true
				Economy.grant(player, { shards = R.FirstSparkChest }, "First Spark chest!")
				Net.announce(`{player.DisplayName} earned their First Spark!`, { 255, 220, 120 }, player)
			end
			if isRun(killer) then
				Economy.grant(player, { unbanked = R.KillShards, renown = R.KillRenown }, `Knocked out {victim.name}`)
			else
				Economy.grant(player, { shards = R.KillShards, renown = R.KillRenown }, `Knocked out {victim.name}`)
			end
		end
	end
	if not inBossFight then
		for _, id in assists do
			local a = Combat.all[id]
			if a and a.player then
				if isRun(a) then
					Economy.grant(a.player, { unbanked = R.AssistShards, renown = R.AssistRenown }, "Assist")
				else
					Economy.grant(a.player, { shards = R.AssistShards, renown = R.AssistRenown }, "Assist")
				end
			end
		end
	end
end

function Economy.onReaction(
	_sourceId: string,
	contributors: { string },
	cross: boolean,
	r: Chemistry.Reaction,
	now: number
)
	for _, id in contributors do
		local c = Combat.all[id]
		local player = if c then c.player else nil
		if c and player and allowReward(player, now) then
			local p = PlayerData.get(player)
			if p then
				p.reactions += 1
				if player and c.player == player and not p.codex[r.id] then
					p.codex[r.id] = true
					p.shards += R.CodexShards
					Net.notify(player, r.name, "discover", r.color, nil, r.id)
				end
				if cross then
					p.crossReactions += 1
				end
				local shards = R.ReactionShards + (if cross then R.CrossPlayerReactionShards else 0)
				local g: Grant = {
					renown = R.ReactionRenown,
					xp = R.MasteryXpPerReaction,
					element = r.incoming,
				}
				if isRun(c) then
					g.unbanked = shards
				else
					g.shards = shards
				end
				Economy.grant(player, g, if cross then `Combo {r.name}` else nil)
			end
		end
	end
end

function Economy.onHit(c: Combatant, element: string, count: number)
	local player = c.player
	if player then
		Economy.grant(player, { xp = R.MasteryXpPerHit * math.min(count, 3), element = element }, nil)
	end
end

-- Push profile + derived values to the client. Called by flush for dirty players.
function Economy.state(player: Player): { [string]: any }
	local p = PlayerData.get(player)
	if not p then
		return {}
	end
	local now = Clock.now()
	local island = Progression.islandIndex(SimCfg, p.renown)
	local frac, nextIndex = Progression.progress(SimCfg, p.renown)
	local offers, rotIndex, endsIn = Merchant.offers(SimCfg.Merchant, now)
	local offerList = {}
	for _, o in offers do
		table.insert(offerList, {
			id = o.id,
			name = o.name,
			price = o.price,
			kind = o.kind,
			bought = p.merchantBought[`{rotIndex}:{o.id}`] == true,
		})
	end
	local open, reason = Progression.awakeningOpen(SimCfg, p, now)
	local week, weekEnds = Schedule.week(Config.Weekly.EpochOffset, now)
	local s = season()
	local nextBoss, nextIn = Schedule.nextWeatherBoss(Config.WeatherBosses, Config.WeatherBoss.PeriodSeconds, now)
	local attune = {}
	for _, e in Config.GauntletOrder do
		local g = p.gauntlets[e]
		attune[e] = {
			xpNeed = Progression.xpForLevel(SimCfg, g.level),
			cost = Progression.attuneCost(SimCfg, g.level),
			mult = Progression.damageMultiplier(SimCfg, g.level),
		}
	end
	local incoming = Economy.trades[player]
	local c = Combat.byPlayer[player]
	local out: { [string]: any } = {
		shards = p.shards,
		renown = p.renown,
		island = island,
		islandName = Progression.islandName(SimCfg, island),
		nextIsland = nextIndex,
		nextIslandName = Progression.islandName(SimCfg, nextIndex),
		nextThreshold = Progression.threshold(SimCfg, nextIndex),
		progress = frac,
		nextGoal = Progression.nextGoal(SimCfg, p),
		gauntlets = p.gauntlets,
		attune = attune,
		loadout = p.loadout,
		slots = Profile.slotCount(p),
		awakened = p.awakened,
		accountDay = Progression.accountDay(p.firstJoin, now),
		awakening = { open = open, reason = reason, paid = p.trialPaid },
		relics = p.relics,
		forge = p.forge,
		forgeSlots = if p.passes.ForgeSlot then Config.Forge.PassSlots else Config.Forge.Slots,
		merchant = { offers = offerList, endsIn = endsIn, rotation = rotIndex },
		rating = p.rating,
		rankedPlayed = p.rankedPlayed,
		rankedWins = p.rankedWins,
		skins = p.skins,
		trails = p.trails,
		skin = p.skin,
		trail = p.trail,
		passes = p.passes,
		kills = p.kills,
		reactions = p.reactions,
		crossReactions = p.crossReactions,
		codex = p.codex,
		raidsCleared = p.raidsCleared,
		weatherBosses = p.weatherBosses,
		sessions = p.sessions,
		mutationPity = p.mutationPity,
		weekly = {
			week = week,
			claimed = p.weeklyClaimed == week,
			endsIn = weekEnds,
			season = s.name,
			element = s.element,
		},
		weatherNext = { name = nextBoss.name, inSeconds = nextIn },
		coplay = Economy.coplay(player),
		serverNow = now,
		isStudio = RunService:IsStudio(),
		unbanked = if c then c.unbanked else 0,
		trade = if incoming
			then {
				from = incoming.from.DisplayName,
				fromId = incoming.from.UserId,
				give = incoming.give,
				want = incoming.want,
			}
			else nil,
		usingDataStore = PlayerData.usingDataStore,
	}
	for k, v in Economy.extra(player) do
		out[k] = v
	end
	return out
end

local lastFlush = 0
function Economy.flush(now: number, force: boolean?)
	if not force and now - lastFlush < 0.2 then
		return
	end
	lastFlush = now
	for player in Economy.dirty do
		if player.Parent then
			Net.State:FireClient(player, Economy.state(player))
		end
	end
	table.clear(Economy.dirty)
end

-- Apply a profile's loadout/levels/mutations/cosmetics to the live combatant.
function Economy.applyLoadout(player: Player)
	local p = PlayerData.get(player)
	local c = Combat.byPlayer[player]
	if not p or not c then
		return
	end
	local slots = Profile.slotCount(p)
	local loadout = {}
	for _, e in p.loadout do
		local g = p.gauntlets[e]
		if g and g.owned and #loadout < slots and not table.find(loadout, e) then
			table.insert(loadout, e)
		end
	end
	if #loadout == 0 then
		loadout = table.clone(Config.StarterGauntlets)
	end
	p.loadout = loadout
	c.elements = table.clone(loadout)
	table.clear(c.levels)
	table.clear(c.mutations)
	for e, g in p.gauntlets do
		c.levels[e] = g.level
		if g.mutation then
			c.mutations[e] = g.mutation
		end
	end
	c.skin = p.skin
	c.trail = p.trail
	local m = c.model
	if m then
		m:SetAttribute("Skin", p.skin)
		m:SetAttribute("Trail", p.trail)
		m:SetAttribute("Loadout", table.concat(loadout, ","))
	end
	Combat.refresh(c)
	Economy.mark(player)
end

local function rollMutation(player: Player, p: Profile, element: string, guaranteed: boolean)
	local m, pity = Mutations.roll(
		Config.Mutations,
		if guaranteed then Config.Mutations.PityRolls else p.mutationPity,
		rng:NextNumber(),
		rng:NextNumber()
	)
	p.mutationPity = if guaranteed then p.mutationPity else pity
	if m then
		local g = p.gauntlets[element]
		g.mutation = m.name
		local gname = Config.Gauntlets[element].name
		Net.notify(player, m.bonus, "unlock", rgb3(m.color), `{m.name} {gname}`)
		Net.announce(`{player.DisplayName} fired a {m.name} {gname} gauntlet!`, m.color)
		Net.fx({ t = "mutation", name = m.name, color = m.color, by = `p:{player.UserId}` })
	end
end
Economy.rollMutation = rollMutation

local function forgeSlots(p: Profile): number
	return if p.passes.ForgeSlot then Config.Forge.PassSlots else Config.Forge.Slots
end

local function readOffer(raw: any): Trading.Offer?
	if type(raw) ~= "table" then
		return nil
	end
	local shards = tonumber(raw.shards) or 0
	local relics: { [string]: number } = {}
	if type(raw.relics) == "table" then
		for id, n in raw.relics do
			if type(id) == "string" and Economy.relicDef(id) and type(n) == "number" then
				relics[id] = math.floor(n)
			end
		end
	end
	return { shards = math.floor(shards), relics = relics }
end

local function offerValue(o: Trading.Offer): number
	local v = o.shards
	for id, n in o.relics do
		local def = Economy.relicDef(id)
		v += (if def then def.value else 0) * n
	end
	return v
end

-- Returns true when handled.
function Economy.request(player: Player, kind: string, args: { [string]: any }): boolean
	local p = PlayerData.get(player)
	if not p then
		return true
	end
	local now = Clock.now()
	local element = if type(args.element) == "string" then args.element else ""
	if kind == "buy" then
		local ok, why = Progression.canBuy(SimCfg, p, element)
		if ok and Progression.buy(SimCfg, p, element) then
			Net.notify(
				player,
				Config.Gauntlets[element].blurb,
				"unlock",
				Combat.elementColor(element),
				`{Config.Gauntlets[element].name} gauntlet is yours`
			)
			if #p.loadout < Profile.slotCount(p) and not table.find(p.loadout, element) then
				table.insert(p.loadout, element)
			end
			Economy.applyLoadout(player)
		else
			Net.notify(player, `Can't buy: {why}`, "warn")
		end
	elseif kind == "attune" then
		local ok, why = Progression.canAttune(SimCfg, p, element)
		if ok and Progression.attune(SimCfg, p, element) then
			local level = p.gauntlets[element].level
			Net.notify(
				player,
				"Stronger casts and reactions",
				"unlock",
				Combat.elementColor(element),
				`{Config.Gauntlets[element].name} reaches level {level}`
			)
			rollMutation(player, p, element, false)
			Economy.applyLoadout(player)
		else
			Net.notify(player, `Can't attune: {why}`, "warn")
		end
	elseif kind == "loadout" then
		local list = args.loadout
		if type(list) == "table" then
			local slots = Profile.slotCount(p)
			local out = {}
			for _, e in list do
				if
					type(e) == "string"
					and p.gauntlets[e]
					and p.gauntlets[e].owned
					and not table.find(out, e)
					and #out < slots
				then
					table.insert(out, e)
				end
			end
			if #out >= 1 then
				p.loadout = out
				Economy.applyLoadout(player)
			end
		end
	elseif kind == "merchant" then
		local offers, index = Merchant.offers(SimCfg.Merchant, now)
		local id = args.id
		local offer = nil
		for _, o in offers do
			if o.id == id then
				offer = o
			end
		end
		local key = `{index}:{id}`
		if not offer then
			Net.notify(player, "That offer has rotated out.", "warn")
		elseif p.merchantBought[key] then
			Net.notify(player, "Already bought this rotation.", "warn")
		elseif p.shards < offer.price then
			Net.notify(player, "Not enough shards.", "warn")
		else
			p.shards -= offer.price
			p.merchantBought[key] = true
			if offer.kind == "relic" then
				Economy.giveRelic(player, p, Economy.rollRelic(p), "Merchant")
			elseif offer.kind == "trail" and offer.value then
				p.trails[offer.value] = true
				Net.notify(player, `New trail color: {offer.value}`, "unlock")
			elseif offer.kind == "skin" and offer.value then
				p.skins[offer.value] = true
				Net.notify(player, `New gauntlet skin: {offer.value}`, "unlock")
			elseif offer.kind == "mutation" then
				local target = p.loadout[rng:NextInteger(1, #p.loadout)]
				rollMutation(player, p, target, true)
			elseif offer.kind == "rush" then
				if #p.forge > 0 then
					table.sort(p.forge)
					p.forge[1] -= 4 * 3600
					Net.notify(player, "Forge rushed by 4 hours.", "reward")
				else
					p.shards += offer.price
					p.merchantBought[key] = nil
					Net.notify(player, "No infusion running. Refunded.", "warn")
				end
			elseif offer.kind == "xp" then
				local best, lv = p.loadout[1], math.huge
				for _, e in p.loadout do
					if p.gauntlets[e].level < lv then
						best, lv = e, p.gauntlets[e].level
					end
				end
				p.gauntlets[best].xp += 150
				Net.notify(player, `+150 mastery XP to {Config.Gauntlets[best].name}`, "reward")
			end
			Economy.applyLoadout(player)
		end
	elseif kind == "forge_start" then
		local island = Progression.islandIndex(SimCfg, p.renown)
		if island < Config.Forge.MinIsland then
			Net.notify(
				player,
				`The Relic Forge opens at {Progression.islandName(SimCfg, Config.Forge.MinIsland)}.`,
				"warn"
			)
		elseif #p.forge >= forgeSlots(p) then
			Net.notify(player, "All forge slots are busy.", "warn")
		elseif p.shards < Config.Forge.Cost then
			Net.notify(player, "Not enough shards.", "warn")
		else
			p.shards -= Config.Forge.Cost
			table.insert(p.forge, now + Config.Forge.InfusionSeconds)
			Net.notify(player, "Infusion started: a relic will be ready in 8 hours.", "reward")
		end
	elseif kind == "forge_collect" then
		local kept = {}
		local got = 0
		for _, readyAt in p.forge do
			if readyAt <= now then
				got += 1
				Economy.giveRelic(player, p, Economy.rollRelic(p), "Forge")
			else
				table.insert(kept, readyAt)
			end
		end
		p.forge = kept
		if got == 0 then
			Net.notify(player, "Nothing ready yet.", "warn")
		end
	elseif kind == "equip" then
		local slot = args.slot
		local value = args.value
		if slot == "skin" and type(value) == "string" and p.skins[value] then
			p.skin = value
		elseif slot == "trail" and type(value) == "string" and p.trails[value] then
			p.trail = value
		end
		Economy.applyLoadout(player)
	elseif kind == "shop" then
		local product = nil
		for _, prod in Config.Shop.Products do
			if prod.id == args.id then
				product = prod
			end
		end
		if not product then
			return true
		end
		if RunService:IsStudio() then
			if product.kind == "skin" then
				p.skins[product.value] = true
			elseif product.kind == "trail" then
				p.trails[product.value] = true
			elseif product.kind == "pass" then
				p.passes[product.value] = true
			end
			Net.notify(player, `Studio purchase stub: granted {product.name} (R${product.robux} live).`, "unlock")
			Economy.applyLoadout(player)
		else
			Net.notify(player, "Store coming soon.", "warn")
		end
	elseif kind == "weekly_claim" then
		local week = Schedule.week(Config.Weekly.EpochOffset, now)
		if p.weeklyClaimed == week then
			Net.notify(player, "Weekly cache already claimed. New one next week.", "warn")
		else
			p.weeklyClaimed = week
			Economy.grant(player, { shards = Config.Weekly.ClaimShards, relic = Economy.rollRelic(p) }, "Weekly cache")
		end
	elseif kind == "trade_offer" then
		local target = Players:GetPlayerByUserId(tonumber(args.to) or 0)
		local give = readOffer(args.give)
		local want = readOffer(args.want)
		if not target or target == player or not give or not want then
			Net.notify(player, "Trade partner not found.", "warn")
		elseif Trading.isEmpty(give) and Trading.isEmpty(want) then
			Net.notify(player, "Empty trade.", "warn")
		else
			local ok, why = Trading.canPay(p, give)
			if not ok then
				Net.notify(player, `Can't offer: {why}`, "warn")
			else
				Economy.trades[target] = { from = player, give = give, want = want, at = now }
				Net.notify(target, `{player.DisplayName} sent you a trade offer. Open Trade to answer.`, "trade")
				Net.notify(player, `Offer sent to {target.DisplayName}.`, "reward")
				Economy.mark(target)
			end
		end
	elseif kind == "trade_accept" or kind == "trade_decline" then
		local offer = Economy.trades[player]
		Economy.trades[player] = nil
		Economy.mark(player)
		if not offer then
			return true
		end
		local from = offer.from
		local fp = PlayerData.get(from)
		if kind == "trade_decline" or not fp or not from.Parent then
			if from.Parent then
				Net.notify(from, `{player.DisplayName} declined your trade.`, "warn")
			end
			return true
		end
		local ok, why = Trading.execute(fp, offer.give, p, offer.want)
		if ok then
			Net.notify(player, "Trade complete!", "reward")
			Net.notify(from, "Trade complete!", "reward")
			Net.announce(`{from.DisplayName} and {player.DisplayName} traded relics.`, { 120, 220, 255 })
			PlayerData.save(player)
			PlayerData.save(from)
			Economy.mark(from)
		else
			Net.notify(player, `Trade failed: {why}`, "warn")
			Net.notify(from, `Trade failed: {why}`, "warn")
		end
	elseif kind == "exchange" then
		-- Bot Relic Exchange: always online, accepts fair swaps (it wants >= 90% value back).
		local give = readOffer(args.give)
		local wantId = args.want
		local wantDef = if type(wantId) == "string" then Economy.relicDef(wantId) else nil
		if not give or not wantDef then
			return true
		end
		local ok, why = Trading.canPay(p, give)
		if not ok then
			Net.notify(player, `Can't offer: {why}`, "warn")
		elseif not Trading.fair(wantDef.value, offerValue(give)) then
			Net.notify(
				player,
				`The Exchange wants about {math.ceil(wantDef.value * 0.9)} value for {wantDef.name}.`,
				"warn"
			)
		else
			local bank = { shards = 1e9, relics = { [wantDef.id] = 1 } }
			Trading.execute(p, give, bank, { shards = 0, relics = { [wantDef.id] = 1 } })
			Net.notify(player, `Exchanged for {wantDef.name}.`, "reward")
		end
	elseif kind == "sell" then
		local def = if type(args.id) == "string" then Economy.relicDef(args.id) else nil
		if def and (p.relics[def.id] or 0) > 0 then
			p.relics[def.id] -= 1
			if p.relics[def.id] == 0 then
				p.relics[def.id] = nil
			end
			local value = math.floor(def.value * 0.6)
			p.shards += value
			Net.notify(player, `Sold {def.name} for {value} shards.`, "reward")
		end
	elseif kind == "sync" then
		Economy.mark(player)
		return true
	else
		return false
	end
	Economy.mark(player)
	return true
end

function Economy.sessionMinutes(player: Player, now: number): number
	local s = Economy.sessionStart[player]
	return if s then (now - s.at) / 60 else 0
end

function Economy.forget(player: Player)
	Economy.dirty[player] = nil
	Economy.sessionStart[player] = nil
	Economy.trades[player] = nil
	rewardWindow[player] = nil
	for target, offer in Economy.trades do
		if offer.from == player then
			Economy.trades[target] = nil
		end
	end
end

return Economy
