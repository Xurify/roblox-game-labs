--!strict
-- Economy UI backend: upgrades, Drifting Merchant (2h rotation), Crew Trading Post (escrow),
-- Refinery (overnight timers), cosmetics, stubbed shop, crew co-play, weekly bounty,
-- seasonal leaderboard, and state snapshot push to clients.
local Ctx = require(script.Parent.Ctx)
local Data = require(script.Parent.Data)
local World = require(script.Parent.World)

local Market = {}

local market = Ctx.Trading.new()
local lastBotSeed = -100
local lastBoardUpdate = -100
local pushAccum = 0

local BOT_NAMES = Ctx.Wreck.CAPTAINS
local BOT_SCORES = { 14200, 11850, 9400, 7250, 5600, 4100, 2900 }

function Market.init()
	Market.seedBots()
end

function Market.seedBots()
	local rng = Ctx.Rng.new(Ctx.seed())
	local now = Ctx.now()
	local botListings = 0
	for _, l in market.listings do
		if l.bot then
			botListings += 1
		end
	end
	while botListings < 5 do
		local pity = { sinceMutation = 0, serial = math.random(1, 9999) }
		local sec = if math.random() < 0.4 then "glassreach" else "shallows"
		local relic = Ctx.Loot.rollRelic(Ctx.Config, rng, sec, pity, 2.5, "bot")
		local price = Ctx.Trading.fairPrice(relic, 1.25)
		local name = BOT_NAMES[rng.int(1, #BOT_NAMES)]
		Ctx.Trading.listBot(market, name, relic, price, now)
		botListings += 1
	end
end

function Market.updateBoard()
	local entries: { any } = {}
	for i, name in BOT_NAMES do
		table.insert(entries, { name = name .. " (bot)", points = BOT_SCORES[i] or 2000, bot = true })
	end
	for player, s in Data.sessions do
		table.insert(entries, { name = player.DisplayName, points = s.profile.season.points, bot = false })
	end
	local top = Ctx.Season.rank(entries, 8)
	for i = 1, 8 do
		local row = World.boardRows[i]
		if row then
			local e = top[i]
			row.Text = if e then string.format("%d. %s  —  %d", i, e.name, e.points) else ""
		end
	end
end

function Market.onJoin(player: Player)
	local s = Data.get(player)
	if not s then
		return
	end
	local now = Ctx.now()
	local st = Ctx.Clock.state(Ctx.Config, now)
	Ctx.Season.rollWeek(s.profile, st.week)
	Ctx.Season.rollSeason(s.profile, st.season)
	local day, streak, fresh = Ctx.Clock.touchDaily(s.profile.dailyDay, s.profile.streak, now)
	s.profile.dailyDay = day
	s.profile.streak = streak
	if fresh then
		local bonus = 60 + math.min(7, streak) * 20
		s.profile.scrap += bonus
		local charm = streak % 7 == 0
		if charm then
			s.profile.charms += 1
		end
		s.today = { day = streak, scrap = bonus, charm = charm }
	end
	local claimed = Ctx.Trading.claimProceeds(market, tostring(player.UserId), s.profile)
	if claimed > 0 then
		Ctx.toast(player, string.format("Your relics sold! +%d scrap", claimed), "gold")
	end
	s.back = Ctx.Wreck.returning(
		s.profile.loop,
		s.profile.stats.voyages,
		s.profile.stats.bestHaul,
		math.max(0, now - s.cameFrom),
		streak
	)
	s.dirty = true
end

function Market.upgrade(player: Player, moduleId: string)
	local s = Data.get(player)
	if not s then
		return
	end
	local ok, msg = Ctx.Hangar.tryUpgrade(Ctx.Config, Ctx.Economy, s.profile, moduleId)
	if ok then
		Data.addXp(player, 0) -- triggers dirty & check
		if Ctx.Voyages then
			Ctx.Voyages.refreshShip(player, nil, true)
		end
		Ctx.toast(player, (Ctx.Config.ModuleNames[moduleId] or moduleId) .. " upgraded!", "good")
	else
		Ctx.toast(player, msg, "warn")
	end
	s.dirty = true
end

function Market.buyMerchant(player: Player, offerId: string)
	local s = Data.get(player)
	if not s then
		return
	end
	local now = Ctx.now()
	local win = Ctx.Merchant.window(Ctx.Config, now)
	if s.profile.merchant.window ~= win then
		s.profile.merchant = { window = win, bought = {} }
	end
	if s.profile.merchant.bought[offerId] then
		Ctx.toast(player, "You bought that one already", "info")
		return
	end
	local stock = Ctx.Merchant.stock(Ctx.Config, Ctx.Rng, win)
	local offer: any = nil
	for _, o in stock do
		if o.id == offerId then
			offer = o
			break
		end
	end
	if not offer then
		Ctx.toast(player, "That one just left with the caravan", "warn")
		return
	end
	if s.profile.scrap < offer.price then
		Ctx.toast(player, string.format("Need %d scrap", offer.price), "warn")
		return
	end
	s.profile.scrap -= offer.price
	s.profile.merchant.bought[offerId] = true
	if offer.kind == "cores" then
		s.profile.cores += offer.qty
	elseif offer.kind == "glass" then
		s.profile.rawGlass += offer.qty
	elseif offer.kind == "charm" then
		s.profile.charms = (s.profile.charms or 0) + 1
	elseif offer.kind == "cosmetic" and offer.cosmetic then
		s.profile.cosmetics[offer.cosmetic] = true
		s.profile.sail = offer.cosmetic
		if Ctx.Voyages then
			Ctx.Voyages.refreshShip(player, nil, false)
		end
	elseif offer.kind == "relic" then
		table.insert(s.profile.relics, {
			id = string.format("m-%d-%d", win, math.random(1000, 9999)),
			name = offer.name,
			rarity = offer.rarity or "Uncommon",
			mutation = offer.mutation,
			value = math.floor(offer.price / Ctx.Config.Merchant.RelicMarkup),
			sector = "shallows",
		})
	end
	Ctx.toast(player, "Bought " .. offer.name, "good")
	s.dirty = true
end

function Market.tradeList(player: Player, relicId: string, price: number)
	local s = Data.get(player)
	if not s then
		return
	end
	local ok, msg = Ctx.Trading.list(
		Ctx.Config,
		Ctx.Hangar,
		market,
		tostring(player.UserId),
		player.DisplayName,
		s.profile,
		relicId,
		price,
		Ctx.now()
	)
	Ctx.toast(player, msg, if ok then "good" else "warn")
	s.dirty = true
end

function Market.tradeBuy(player: Player, listingId: string)
	local s = Data.get(player)
	if not s then
		return
	end
	local ok, msg = Ctx.Trading.buy(Ctx.Config, market, tostring(player.UserId), s.profile, listingId)
	Ctx.toast(player, msg, if ok then "good" else "warn")
	s.dirty = true
end

function Market.tradeCancel(player: Player, listingId: string)
	local s = Data.get(player)
	if not s then
		return
	end
	local ok, msg = Ctx.Trading.cancel(market, tostring(player.UserId), s.profile, listingId)
	Ctx.toast(player, msg, if ok then "good" else "warn")
	s.dirty = true
end

function Market.sellRelic(player: Player, relicId: string)
	local s = Data.get(player)
	if not s then
		return
	end
	local ok, val = Ctx.Hangar.sellRelic(s.profile, relicId)
	if ok then
		Ctx.toast(player, string.format("Sold relic for %d scrap", val), "good")
	else
		Ctx.toast(player, "Relic not found", "warn")
	end
	s.dirty = true
end

function Market.startRefine(player: Player)
	local s = Data.get(player)
	if not s then
		return
	end
	local ok, msg = Ctx.Hangar.startRefine(Ctx.Config, s.profile, Ctx.now())
	Ctx.toast(player, if ok then "Furnace lit. Come back in 8 hours" else msg, if ok then "good" else "warn")
	s.dirty = true
end

function Market.claimRefine(player: Player)
	local s = Data.get(player)
	if not s then
		return
	end
	local got = Ctx.Hangar.claimRefinery(Ctx.Config, s.profile, Ctx.now())
	Ctx.toast(
		player,
		if got > 0 then string.format("Claimed +%d Sun Cores from Refinery!", got) else "No batches ready yet",
		if got > 0 then "gold" else "info"
	)
	s.dirty = true
end

function Market.buyCosmetic(player: Player, id: string)
	local s = Data.get(player)
	if not s then
		return
	end
	local ok, msg = Ctx.Hangar.buyCosmetic(Ctx.Config, s.profile, id)
	if ok and Ctx.Voyages then
		Ctx.Voyages.refreshShip(player, nil, false)
	end
	Ctx.toast(player, msg, if ok then "good" else "warn")
	s.dirty = true
end

function Market.shopBuy(player: Player, productId: string)
	local s = Data.get(player)
	if not s then
		return
	end
	if not Ctx.IsStudio then
		Ctx.toast(player, "The gold shop is shut in this build", "info")
		return
	end
	for _, item in Ctx.Config.Shop do
		if item.id == productId then
			if item.kind == "bay" then
				s.profile.bays += 1
			elseif item.kind == "pass" then
				s.profile.pass = true
				s.profile.cosmetics.sail_gold = true
			elseif item.kind == "cosmetic" then
				s.profile.cosmetics[item.id] = true
				s.profile.sail = item.id
				if Ctx.Voyages then
					Ctx.Voyages.refreshShip(player, nil, false)
				end
			elseif item.kind == "emote" then
				s.profile.emotes[item.id] = true
			end
			Ctx.toast(player, "Studio gift: " .. item.name, "gold")
			s.dirty = true
			return
		end
	end
end

function Market.joinCrew(player: Player, targetName: string)
	local s = Data.get(player)
	if not s then
		return
	end
	for other, os_ in Data.sessions do
		if other ~= player and other.DisplayName == targetName and os_.aboard then
			local ship = os_.aboard
			if #ship.crew >= 4 then
				Ctx.toast(player, "That crew is full", "warn")
				return
			end
			if s.aboard and s.aboard ~= ship then
				for i = #s.aboard.crew, 1, -1 do
					if s.aboard.crew[i] == player then
						table.remove(s.aboard.crew, i)
					end
				end
			end
			table.insert(ship.crew, player)
			s.aboard = ship
			if player.Character and Ctx.root(player) then
				player.Character:PivotTo(ship.deck.CFrame * CFrame.new(0, 4, 10))
			end
			Ctx.toast(player, string.format("Aboard with %s! +20%% haul", other.DisplayName), "good")
			s.dirty = true
			return
		end
	end
end

-- What the clock in the corner is counting toward: always the nearest thing, never twelve minutes.
local function milestone(v: any): any
	local cfg = Ctx.Config.Voyage
	local tower = cfg.TowerAt[v.towerIdx]
	local at, kind = cfg.BeaconOpenAt, "home"
	if tower and tower < at then
		at, kind = tower, "tower"
	end
	if not v.caravanSpawned and v.plan.caravanAt and v.plan.caravanAt < at then
		at, kind = v.plan.caravanAt, "caravan"
	end
	return { kind = kind, left = math.max(0, math.ceil(at - v.elapsed)) }
end

-- The wreck and the running scores, in the words the harbour board uses.
local function loopOut(s: any): any
	local loop = s.profile.loop
	local r = loop.wreck
	local out: any = {
		captains = loop.captains,
		known = s.profile.stats.voyages > 0,
		next = Ctx.Wreck.next(loop, s.profile.stats.bestHaul, s.chosenSector),
	}
	if r then
		local them, you = 0, 0
		if r.captain then
			them, you = Ctx.Wreck.tally(loop, r.captain)
		end
		out.wreck = {
			value = r.value,
			captain = r.captain,
			them = them,
			you = you,
			side = r.side,
			sail = r.sail,
			truth = Ctx.Wreck.truth(r),
			sector = Ctx.Config.Sectors[r.sector].name,
			scrap = r.cargo.scrap,
			cores = r.cargo.cores,
			glass = r.cargo.rawGlass,
			relics = #r.cargo.relics,
		}
	end
	return out
end

function Market.buildState(player: Player): any?
	local s = Data.get(player)
	if not s then
		return nil
	end
	local now = Ctx.now()
	local st = Ctx.Clock.state(Ctx.Config, now)
	Ctx.Season.rollWeek(s.profile, st.week)
	Ctx.Season.rollSeason(s.profile, st.season)
	local info = Ctx.Hangar.levelInfo(Ctx.Config, s.profile.xp)
	local ship = s.aboard
	local voyageData: any = nil
	if ship and ship.voyage then
		local v = ship.voyage
		voyageData = {
			sectorId = v.sectorId,
			sectorName = Ctx.Config.Sectors[v.sectorId].name,
			gearCap = Ctx.Config.Sectors[v.sectorId].gearCap,
			elapsed = math.floor(v.elapsed),
			autopilot = v.autopilot,
			hull = math.ceil(ship.hull),
			maxHull = math.ceil(ship.maxHull),
			speed = math.floor(math.abs(ship.state.speed)),
			cargoScrap = v.cargo.scrap,
			cargoCores = v.cargo.cores,
			cargoGlass = v.cargo.rawGlass,
			cargoRelics = #v.cargo.relics,
			beaconOpen = v.beaconOpen,
			beaconAt = math.max(0, math.ceil(Ctx.Config.Voyage.BeaconOpenAt - v.elapsed)),
			shipId = ship.model:GetAttribute("ShipId"),
			reload = ship.stats.reload,
			beaconCountdown = math.ceil(v.beaconCountdown),
			stormIn = math.max(0, math.ceil(Ctx.Config.Voyage.StormAt - v.elapsed)),
			storm = v.elapsed >= Ctx.Config.Voyage.StormAt
				or v.stormActive
				or (Ctx.Events and Ctx.Events.sandstormActive),
			inVault = v.inVault[player] == true,
			charmActive = v.charmBonus > 1,
			offer = if v.offer and ship.owner == player
				then {
					home = v.offer.home,
					full = v.offer.full,
					next = v.offer.next,
					nextIn = math.floor(v.offer.nextIn + 0.5),
					left = math.max(0, v.offer.ends - v.elapsed),
				}
				else nil,
			milestone = milestone(v),
			wreckLeft = v.wreck ~= nil and not v.wreckTaken,
			captain = v.captain,
		}
	end
	-- Compact merchant stock
	local offers = Ctx.Merchant.stock(Ctx.Config, Ctx.Rng, st.merchantWindow)
	local merchantOut = {}
	for _, o in offers do
		table.insert(merchantOut, {
			id = o.id,
			kind = o.kind,
			name = o.name,
			price = o.price,
			bought = s.profile.merchant.window == st.merchantWindow and s.profile.merchant.bought[o.id] == true,
		})
	end
	-- Compact trading listings
	local listingsOut = {}
	for i = 1, math.min(20, #market.listings) do
		local l = market.listings[i]
		table.insert(listingsOut, {
			id = l.id,
			sellerName = l.sellerName,
			relicName = (if l.relic.mutation then l.relic.mutation .. " " else "") .. l.relic.name,
			rarity = l.relic.rarity,
			price = l.price,
			mine = l.seller == tostring(player.UserId),
		})
	end
	-- Module upgrade rows
	local modulesOut = {}
	for _, id in Ctx.Config.Modules do
		local t = s.profile.tiers[id] or 1
		local price = Ctx.Economy.nextPrice(Ctx.Config, t, s.profile.mastery[id])
		table.insert(modulesOut, {
			id = id,
			name = Ctx.Config.ModuleNames[id],
			blurb = Ctx.Config.ModuleBlurb[id],
			tier = t,
			mastery = s.profile.mastery[id] or 0,
			scrapCost = price.scrap,
			coreCost = price.cores,
		})
	end
	-- Refinery slots
	local batchesOut = {}
	for _, b in s.profile.refinery do
		local left = math.max(0, Ctx.Config.Refinery.BatchSeconds - (now - b.startedAt))
		table.insert(batchesOut, { left = left, ready = left <= 0 })
	end
	-- Sectors
	local sectorsOut = {}
	for _, id in Ctx.Config.SectorOrder do
		local sec = Ctx.Config.Sectors[id]
		local acc = Ctx.Economy.sectorAccess(Ctx.Config, id, s.profile.tiers, info.level, Data.accountDay(s))
		table.insert(sectorsOut, {
			id = id,
			name = sec.name,
			blurb = sec.blurb,
			gearCap = sec.gearCap,
			ok = acc.ok,
			reason = acc.reason,
		})
	end
	-- Crew list
	local crewPeers = {}
	for other, os_ in Data.sessions do
		if other ~= player then
			table.insert(crewPeers, { name = other.DisplayName, size = os_.aboard and #os_.aboard.crew or 1 })
		end
	end
	local b = Ctx.Season.bounty(Ctx.Config, st.week)
	local relicsOut = {}
	for i = 1, math.min(18, #s.profile.relics) do
		local r = s.profile.relics[i]
		table.insert(relicsOut, {
			id = r.id,
			name = (if r.mutation then r.mutation .. " " else "") .. r.name,
			rarity = r.rarity,
			value = r.value,
			sellPrice = math.floor(r.value * 0.6),
		})
	end
	return {
		isStudio = Ctx.IsStudio,
		accountDay = Data.accountDay(s),
		scrap = s.profile.scrap,
		cores = s.profile.cores,
		rawGlass = s.profile.rawGlass,
		charms = s.profile.charms or 0,
		bays = s.profile.bays,
		pass = s.profile.pass,
		sail = s.profile.sail,
		cosmetics = s.profile.cosmetics,
		emotes = s.profile.emotes,
		gearScore = Ctx.Economy.gearScore(Ctx.Config, s.profile.tiers),
		renown = info,
		stats = s.profile.stats,
		streak = s.profile.streak,
		loop = loopOut(s),
		back = s.back,
		today = s.today,
		visit = s.visit,
		voyage = voyageData,
		events = Ctx.Events and Ctx.Events.summary() or {},
		merchant = merchantOut,
		listings = listingsOut,
		modules = modulesOut,
		relics = relicsOut,
		refinery = { batches = batchesOut, slots = Ctx.Hangar.refinerySlots(Ctx.Config, s.profile) },
		sectors = sectorsOut,
		crew = {
			peers = crewPeers,
			bots = ship and #ship.bots or 0,
			humans = ship and #ship.crew or 1,
		},
		bounty = {
			text = string.format(b.text, b.goal),
			progress = s.profile.weekly.progress,
			goal = b.goal,
			reward = b.reward,
			claimed = s.profile.weekly.claimed,
		},
		seasonPoints = s.profile.season.points,
		shipId = ship and ship.model:GetAttribute("ShipId"),
	}
end

function Market.push(player: Player)
	local payload = Market.buildState(player)
	if payload then
		Ctx.Remotes.State:FireClient(player, payload)
	end
end

function Market.tick(dt: number, clock: number)
	if clock - lastBotSeed >= Ctx.Config.Trading.BotListEvery then
		lastBotSeed = clock
		Market.seedBots()
	end
	if clock - lastBoardUpdate >= 10 then
		lastBoardUpdate = clock
		Market.updateBoard()
	end
	pushAccum += dt
	if pushAccum >= 0.45 then
		pushAccum = 0
		for player, _ in Data.sessions do
			Market.push(player)
		end
	end
end

return Market
