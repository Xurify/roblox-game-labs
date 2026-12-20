--!strict
-- Handles Emberwood Lodge economy, cosmetics, workshop timers, merchant rotations,
-- Trophy Wall displays, atomic Trading (plus a solo Lodge Trader fallback), stubbed
-- monetization passes, and Studio-only Tester Panel actions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Sim = Shared:WaitForChild("Sim", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Rng = require(Sim:WaitForChild("Rng", 10))
local Catalog = require(Sim:WaitForChild("Catalog", 10))
local Economy = require(Sim:WaitForChild("Economy", 10))
local Mutation = require(Sim:WaitForChild("Mutation", 10))
local Trade = require(Sim:WaitForChild("Trade", 10))
local WorldClock = require(Sim:WaitForChild("WorldClock", 10))

local Store = require(script.Parent:WaitForChild("Store", 10))
local World = require(script.Parent:WaitForChild("World", 10))
local MatchHost = require(script.Parent:WaitForChild("MatchHost", 10))

local LodgeService = {}

local worldHandles: any = nil
local pushRemote: RemoteEvent? = nil
local profiles: { [Player]: any } = {}
local lastActionAt: { [Player]: number } = {}

local function deps(): any
	return { Config = Config, Catalog = Catalog, Economy = Economy }
end

local function notify(player: Player, text: string, color: { number }?)
	if pushRemote then
		pushRemote:FireClient(player, { kind = "toast", text = text, color = color or { 1, 0.85, 0.4 } })
	end
end

function LodgeService.getProfile(player: Player): any
	local p = profiles[player]
	if p == nil then
		p = Economy.newProfile(Store.now())
		profiles[player] = p
	end
	return p
end

function LodgeService.buildClientState(player: Player): any
	local p = LodgeService.getProfile(player)
	local now = Store.now()
	local lv = Economy.level(Config, p.Xp)
	local nextLabel, nextProgress = Economy.nextUnlock(Config, Catalog, p)
	local slot, merchantEndsIn = Economy.merchantSlot(Config, now)
	local stock = Economy.merchantStock(Config, Catalog, Rng, now)
	local events = WorldClock.active(Config, now, Store.getForcedEvents())
	local nextEvent, nextEventIn = WorldClock.next(Config, now)
	local weekly = Economy.weekly(Config, Rng, now)
	local _ = slot

	return {
		kind = "profile",
		now = now,
		isStudio = RunService:IsStudio(),
		accountDay = Economy.accountDay(p, now),
		rank = lv.rank,
		stars = lv.stars,
		progress = lv.progress,
		nextLabel = nextLabel,
		nextProgress = nextProgress,
		bones = p.Bones,
		streak = p.Streak,
		sessions = p.Sessions,
		matches = p.Matches,
		wins = p.Wins,
		pity = p.Pity,
		owned = p.Owned,
		equipped = p.Equipped,
		trophies = p.Trophies,
		displayed = p.Displayed,
		displaySlots = Economy.displaySlots(p),
		benches = p.Benches,
		benchCount = Economy.benchCount(p),
		features = p.Features,
		passes = p.Passes,
		preferredSide = p.PreferredSide,
		preferredRole = p.PreferredRole,
		preferredSpecies = p.PreferredSpecies,
		gloomwingUnlocked = Economy.speciesUnlocked(Config, p, "Gloomwing", now),
		merchantStock = stock,
		merchantEndsIn = merchantEndsIn,
		events = events,
		nextEvent = nextEvent,
		nextEventIn = nextEventIn,
		weekly = weekly,
		weeklyProgress = p.Weekly,
		rookie = p.Sessions <= Config.Match.RookieSessions,
	}
end

function LodgeService.pushProfile(player: Player)
	local state = LodgeService.buildClientState(player)
	if pushRemote then
		pushRemote:FireClient(player, state)
	end
	if worldHandles then
		local p = LodgeService.getProfile(player)
		World.updateTrophyWall(worldHandles, Config, Mutation, p)
		World.updateBenches(worldHandles, Economy, WorldClock, p, Store.now())
	end
end

function LodgeService.onPlayerAdded(player: Player)
	local p = Store.load(Economy, player)
	profiles[player] = p
	local now = Store.now()
	local streakBones = Economy.login(Config, p, now)
	Store.save(player, p)
	LodgeService.pushProfile(player)
	if streakBones > 0 then
		notify(player, string.format("Daily streak day %d: +%d Bones!", p.Streak, streakBones), { 1, 0.85, 0.35 })
	end
	player.CharacterAdded:Connect(function(_char)
		task.wait(0.1)
		if not MatchHost.isPlayerInMatch(player) then
			LodgeService.pushProfile(player)
		end
	end)
end

function LodgeService.onPlayerRemoving(player: Player)
	MatchHost.removePlayer(player)
	local p = profiles[player]
	if p then
		Store.save(player, p)
	end
	profiles[player] = nil
	lastActionAt[player] = nil
end

function LodgeService.saveAll()
	for player, p in profiles do
		Store.save(player, p)
	end
end

-- Build a friendly NPC Lodge Trader profile so solo Studio players can test Trade.execute cleanly.
local function makeLodgeTrader(now: number): any
	local trader = Economy.newProfile(now)
	trader.Xp = Economy.totalXpFor(Config, 10)
	trader.Features.Trading = true
	trader.Owned["JetTrail:Dusk"] = true
	trader.Owned["HunterPaint:Storm"] = true
	trader.Owned["Display:Bone"] = true
	Economy.addTrophy(trader, "Pelt", "Gloomwing", "Glacial", now)
	return trader
end

local function handleTester(player: Player, msg: any)
	if not RunService:IsStudio() then
		return
	end
	local p = LodgeService.getProfile(player)
	local cmd = msg.cmd
	if cmd == "skipTime" then
		local sec = math.max(0, math.min(86400 * 30, tonumber(msg.seconds) or 3600))
		Store.skipTime(sec)
		notify(player, string.format("Clock skipped +%s", WorldClock.format(sec)), { 0.45, 0.9, 1 })
	elseif cmd == "grantBones" then
		local amt = math.clamp(math.floor(tonumber(msg.amount) or 1000), 1, 50000)
		p.Bones += amt
		notify(player, string.format("+%d Bones granted", amt), { 1, 0.85, 0.3 })
	elseif cmd == "grantItems" then
		local pool = Catalog.merchantPool()
		for _, id in pool do
			if not p.Owned[id] then
				p.Owned[id] = true
				notify(player, "Granted " .. Catalog.ById[id].Display, { 0.7, 0.9, 1 })
				break
			end
		end
		Economy.addTrophy(p, "Pelt", "Thornmaw", nil, Store.now())
		Economy.addTrophy(p, "Pelt", "Gloomwing", "Volcanic", Store.now())
	elseif cmd == "grantVolcanic" then
		Economy.addTrophy(p, "Pelt", "Thornmaw", "Volcanic", Store.now())
		if pushRemote then
			pushRemote:FireAllClients({
				kind = "announce",
				text = string.format("%s discovered a Volcanic Thornmaw trophy!", player.DisplayName),
				color = Mutation.color(Config, "Volcanic"),
			})
		end
	elseif cmd == "triggerEvent" then
		if msg.event == "BloodMoon" then
			Store.forceEvent("BloodMoon", Config.Events.BloodMoonSeconds)
			notify(player, "Blood Moon triggered!", { 1, 0.35, 0.3 })
		elseif msg.event == "Stampede" then
			Store.forceEvent("Stampede", Config.Events.StampedeSeconds)
			MatchHost.triggerStampede()
			notify(player, "Stampede triggered!", { 0.45, 0.95, 0.5 })
		elseif msg.event == "Chaos" then
			MatchHost.forceChaosNext()
			notify(player, "Next match forced to 2v8 Chaos Mode!", { 1, 0.6, 0.2 })
		elseif msg.event == "Clear" then
			Store.clearForcedEvents()
			notify(player, "Forced events cleared", { 0.8, 0.8, 0.85 })
		end
	elseif cmd == "spawnBot" then
		notify(player, MatchHost.spawnBotHunter(), { 0.45, 0.95, 0.65 })
	elseif cmd == "removeBot" then
		notify(player, MatchHost.removeBotHunter(), { 1, 0.65, 0.45 })
	elseif cmd == "jumpStage" then
		local target = msg.target
		if target == "rank4" then
			local need = Economy.totalXpFor(Config, 4) - p.Xp
			if need > 0 then
				Economy.grantXp(Config, Catalog, p, need)
			end
			notify(player, "Jumped to Rank 4 (Trading unlocked)", { 0.45, 0.9, 1 })
		elseif target == "rank10" then
			local need = Economy.totalXpFor(Config, 10) - p.Xp
			if need > 0 then
				Economy.grantXp(Config, Catalog, p, need)
			end
			notify(player, "Jumped to Rank 10 (10 trophy slots)", { 0.45, 0.9, 1 })
		elseif target == "day4" then
			p.FirstJoin = Store.now() - 3 * 86400
			notify(player, "Account jumped to Day 4 (Gloomwing unlocked!)", { 0.75, 0.5, 1 })
		elseif target == "maxRank" then
			local need = Economy.totalXpFor(Config, Config.Economy.MaxRank) - p.Xp
			if need > 0 then
				Economy.grantXp(Config, Catalog, p, need)
			end
			notify(player, "Jumped to Rank 40 (Apex Stars open!)", { 1, 0.8, 0.25 })
		elseif target == "finishBenches" then
			for _, b in p.Benches do
				if b.Recipe then
					b.EndsAt = Store.now() - 1
				end
			end
			notify(player, "All workshop benches finished!", { 0.45, 1, 0.65 })
		elseif target == "stage2" then
			notify(player, MatchHost.setMonsterStage(2), { 1, 0.65, 0.3 })
		elseif target == "stage3" then
			notify(player, MatchHost.setMonsterStage(3), { 1, 0.4, 0.3 })
		elseif target == "evolveReady" then
			notify(player, MatchHost.readyMonsterEvolve(), { 1, 0.75, 0.3 })
		end
	elseif cmd == "rejoin" then
		local reloaded = Store.simulateRejoin(Economy, player, p)
		profiles[player] = reloaded
		Economy.login(Config, reloaded, Store.now())
		notify(player, "Simulated leave + rejoin! Profile reloaded from store.", { 0.45, 1, 0.7 })
	end
	Store.save(player, LodgeService.getProfile(player))
	LodgeService.pushProfile(player)
end

function LodgeService.handleAction(player: Player, msg: any)
	if type(msg) ~= "table" or type(msg.action) ~= "string" then
		return
	end
	local action = msg.action
	if
		action == "fire"
		or action == "stopFire"
		or action == "ability"
		or action == "jet"
		or action == "attack"
		or action == "stopAttack"
		or action == "eat"
		or action == "evolve"
		or action == "stealth"
	then
		MatchHost.handleInput(player, msg)
		return
	end

	local nowClock = os.clock()
	if nowClock - (lastActionAt[player] or 0) < 0.08 then
		return
	end
	lastActionAt[player] = nowClock

	local p = LodgeService.getProfile(player)
	local now = Store.now()

	if action == "sync" then
		LodgeService.pushProfile(player)
		return
	elseif action == "deploy" then
		MatchHost.deploy(player, msg)
		return
	elseif action == "leaveMatch" then
		MatchHost.leaveMatch(player)
		return
	elseif action == "setPref" then
		if msg.side == "hunter" or msg.side == "monster" then
			p.PreferredSide = msg.side
		end
		if type(msg.role) == "string" and (Config.Roles :: any)[msg.role] then
			p.PreferredRole = msg.role
		end
		if type(msg.species) == "string" and (Config.Species :: any)[msg.species] then
			if Economy.speciesUnlocked(Config, p, msg.species, now) then
				p.PreferredSpecies = msg.species
			else
				notify(player, "Gloomwing unlocks on Account Day 4!", { 0.85, 0.55, 1 })
			end
		end
	elseif action == "startBench" then
		local ok, err =
			Economy.startBench(Config, p, tonumber(msg.bench) or 1, tostring(msg.recipe), tostring(msg.uid), now)
		if ok then
			notify(player, "Curing started!", { 0.5, 0.9, 1 })
		else
			notify(player, err or "Cannot start bench", { 1, 0.45, 0.4 })
		end
	elseif action == "claimBench" then
		local ok, res = Economy.claimBench(Config, p, tonumber(msg.bench) or 1, now, math.random())
		if ok then
			Economy.grantXp(Config, Catalog, p, res.xp)
			Economy.weeklyProgress(Config, Rng, p, now, "Mounted", 1)
			local mutText = if res.mutation then " • MUTATED: " .. res.mutation .. "!" else ""
			notify(player, string.format("Claimed +%d Bones, +%d XP%s", res.bones, res.xp, mutText), { 0.45, 1, 0.65 })
			if res.mutation and pushRemote then
				pushRemote:FireAllClients({
					kind = "announce",
					text = string.format("%s cured a %s trophy!", player.DisplayName, res.mutation),
					color = Mutation.color(Config, res.mutation),
				})
			end
		else
			notify(player, tostring(res), { 1, 0.45, 0.4 })
		end
	elseif action == "infuse" then
		local ok, res = Economy.infuse(Config, p, tostring(msg.uid), math.random(), math.random())
		if ok then
			if res.mutation then
				notify(player, "Infused! New mutation: " .. res.mutation, Mutation.color(Config, res.mutation))
			else
				notify(player, "Infusion fizzled (try again!)", { 0.8, 0.78, 0.85 })
			end
		else
			notify(player, tostring(res), { 1, 0.45, 0.4 })
		end
	elseif action == "buyItem" then
		local ok, err = Economy.buy(Config, Catalog, Rng, p, tostring(msg.itemId), now)
		if ok then
			notify(player, "Purchased " .. Catalog.ById[tostring(msg.itemId)].Display, { 0.45, 1, 0.65 })
		else
			notify(player, err or "Cannot buy", { 1, 0.45, 0.4 })
		end
	elseif action == "equipItem" then
		local item = Catalog.ById[tostring(msg.itemId)]
		if item and p.Owned[item.Id] then
			p.Equipped[item.Kind] = item.Id
			notify(player, "Equipped " .. item.Display, { 0.7, 0.9, 1 })
		end
	elseif action == "displayTrophy" then
		local uid = tostring(msg.uid)
		local tr = Economy.findTrophy(p, uid)
		if tr then
			local existingIdx = table.find(p.Displayed, uid)
			if existingIdx then
				table.remove(p.Displayed, existingIdx)
				notify(player, "Removed from Trophy Wall", { 0.8, 0.8, 0.85 })
			elseif #p.Displayed < Economy.displaySlots(p) then
				table.insert(p.Displayed, uid)
				notify(player, "Mounted on Trophy Wall!", { 1, 0.85, 0.35 })
			else
				notify(player, "Trophy Wall full! Rank up or unlock Grand Hall.", { 1, 0.5, 0.4 })
			end
		end
	elseif action == "buyShopStub" then
		local id = tostring(msg.itemId)
		local item = Catalog.ById[id]
		if item and item.Source == "Shop" then
			p.Owned[id] = true
			notify(player, "[Studio Stub] Unlocked " .. item.Display, { 1, 0.82, 0.28 })
		else
			for _, pass in Catalog.Passes do
				if pass.Id == id then
					p.Passes[id] = true
					notify(player, "[Studio Stub] Activated " .. pass.Display, { 1, 0.82, 0.28 })
					break
				end
			end
		end
	elseif action == "lodgeTrade" then
		local okGate, gateErr = Trade.canTrade(deps(), p)
		if not okGate then
			notify(player, gateErr or "Trading locked", { 1, 0.45, 0.4 })
		else
			local offerUid = tostring(msg.uid or "")
			local trader = makeLodgeTrader(now)
			local receiveItem = "JetTrail:Dusk"
			if p.Owned[receiveItem] then
				receiveItem = "HunterPaint:Storm"
			end
			local traderOffer = if p.Owned[receiveItem]
				then { items = {}, trophies = { trader.Trophies[1].Uid } }
				else { items = { receiveItem }, trophies = {} }
			local ok, err = Trade.execute(deps(), p, trader, { items = {}, trophies = { offerUid } }, traderOffer, now)
			if ok then
				notify(player, "Trade complete! Swapped trophy with Lodge Trader.", { 0.45, 1, 0.65 })
			else
				notify(player, err or "Trade failed", { 1, 0.45, 0.4 })
			end
		end
	elseif action == "tester" then
		handleTester(player, msg)
		return
	end

	Store.save(player, p)
	LodgeService.pushProfile(player)
end

function LodgeService.init(world: any, push: RemoteEvent)
	worldHandles = world
	pushRemote = push
end

function LodgeService.tick(dt: number)
	local _ = dt
	if worldHandles and #Players:GetPlayers() > 0 then
		local first = Players:GetPlayers()[1]
		local p = profiles[first]
		if p then
			World.updateBenches(worldHandles, Economy, WorldClock, p, Store.now())
		end
	end
end

return LodgeService
