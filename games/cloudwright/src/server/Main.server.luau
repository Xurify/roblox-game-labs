--!strict
-- Cloudwright authoritative server entry point.
-- Wires World, Ships, Creatures, Bots, Bazaar, Progression, WorldClock,
-- Data persistence, rate-limited Intents, and Studio-only Tester Panel actions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Bazaar = require(ReplicatedStorage.Shared.Sim.Bazaar)
local Economy = require(ReplicatedStorage.Shared.Sim.Economy)
local Lantern = require(ReplicatedStorage.Shared.Sim.Lantern)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local Shoal = require(ReplicatedStorage.Shared.Sim.Shoal)
local Swing = require(ReplicatedStorage.Shared.Sim.Swing)
local Wallet = require(ReplicatedStorage.Shared.Sim.Wallet)
local WorldClock = require(ReplicatedStorage.Shared.Sim.WorldClock)
local WorldGen = require(ReplicatedStorage.Shared.Sim.WorldGen)

local Build = require(script.Parent.Build)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Net = require(script.Parent.Net)
local World = require(script.Parent.World)
local Lights = require(script.Parent.Lights)
local Rounds = require(script.Parent.Rounds)
local Shoals = require(script.Parent.Shoals)
local Ships = require(script.Parent.Ships)
local Creatures = require(script.Parent.Creatures)
local Bots = require(script.Parent.Bots)

-- Server state
local profiles: { [Player]: Progression.Profile } = {}
local fireCooldowns: { [Player]: number } = {}
local forceMutationNext: { [Player]: boolean } = {}
local bazaar = Bazaar.new(Config, Wallet)

-- Swings in the air right now, and when each captain next sees a leviathan breach.
type Flight = { box: World.Strongbox, start: number }
local flights: { [Player]: Flight } = {}
local nextLeap: { [Player]: number } = {}
-- The page a sunk captain reads once the ship is patched up.
local sunkPages: { [Player]: { by: string, lost: Rounds.Lost, fee: number } } = {}

local lastClockNow = Clock.now()
local lastMerchantSlot = WorldClock.merchantSlot(Config.Economy, lastClockNow)
local lastSurgeActive = false
local stateSyncAccumulator = 0
local elapsedSeconds = 0

local function isSurgeActive(now: number): (boolean, number)
	if now < Clock.surgeUntil then
		return true, Clock.surgeUntil - now
	end
	return WorldClock.surge(Config.Events, now)
end

local function currentCharter(now: number): WorldClock.Charter
	return WorldClock.charter(Config, Rng, WorldClock.week(Config.Events, now))
end

local function currentMerchantOffers(now: number): ({ WorldClock.Offer }, number)
	local slot = WorldClock.merchantSlot(Config.Economy, now)
	local period = Config.Economy.MerchantSlotHours * 3600
	local remaining = WorldClock.untilNext(now, period)
	return WorldClock.merchantStock(Config, Rng, slot), remaining
end

local function nearestDockForShip(ship: Ships.Ship, profile: Progression.Profile?, now: number): (any, number)
	local pos = Ships.worldPosition(ship)
	return WorldGen.nearestDock(Config, pos.X, pos.Y, pos.Z, function(dock: any)
		if dock.zone == "abyss" then
			return profile ~= nil and Progression.keelState(profile, now) == "ready"
		end
		return true
	end)
end

local function buildMarketPayload(now: number): { [string]: any }
	local merchantOffers, merchantRemaining = currentMerchantOffers(now)
	local charter = currentCharter(now)
	return {
		merchant = merchantOffers,
		merchantRemaining = math.floor(merchantRemaining),
		offers = bazaar.offers,
		blueprints = bazaar.blueprints,
		charter = charter,
	}
end

local function broadcastMarket()
	Net.Market:FireAllClients(buildMarketPayload(Clock.now()))
end

local places = WorldGen.places(Config, Rng, World.Seed)

-- Ink any isle or dock the ship is passing.
local function chartNearby(player: Player, profile: any, pos: Vector3)
	for _, place in places do
		if not profile.seen[place.id] then
			local dx, dz = place.x - pos.X, place.z - pos.Z
			if
				dx * dx + dz * dz < Config.Economy.ChartRange ^ 2 and Progression.chartPlace(Config, profile, place.id)
			then
				Net.fx({ kind = "charted", id = place.id, name = place.name, gleam = Config.Economy.IsleGleam }, player)
				return -- one flourish at a time
			end
		end
	end
end

local function hunterFor(ship: Ships.Ship): any
	local hunter = Bots.hunterOf(ship)
	if not hunter then
		return nil
	end
	local at = Ships.worldPosition(hunter.ship)
	return { name = hunter.name, x = at.X, y = at.Y, z = at.Z, near = hunter.hunt ~= nil and hunter.hunt.near }
end

local function sendPlayerState(player: Player)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship then
		return
	end
	local now = Clock.now()
	local surgeActive, surgeTimer = isSurgeActive(now)
	local goal = Progression.nextGoal(Config, profile, Economy)
	local rank = goal.rank
	local pos = Ships.worldPosition(ship)
	local zone = World.zoneAt(pos.X, pos.Z)
	local dock, dockDist = nearestDockForShip(ship, profile, now)
	local canDock = dockDist <= Config.Ship.DockRadius + 15
	local charter = currentCharter(now)
	local otherPlayers = Ships.otherPlayersAboard(ship)
	chartNearby(player, profile, pos)
	local lantern: Lantern.Lantern = profile.lantern

	Net.State:FireClient(player, {
		now = now,
		shipId = ship.id,
		wallet = profile.wallet,
		rank = rank,
		xp = profile.xp,
		renown = profile.renown,
		renownOpen = Progression.renownOpen(Config, profile, now),
		renownCost = Economy.renownCost(Config.Economy, profile.renown),
		goal = goal,
		owned = profile.owned,
		loadout = profile.loadout,
		style = profile.style,
		dyes = profile.dyes,
		blueprints = profile.blueprints,
		slots = profile.slots,
		purchases = profile.purchases,
		holdCount = #profile.hold,
		holdValue = Economy.holdValue(profile.hold),
		cargoMax = ship.stats.cargo,
		hp = math.ceil(ship.hp),
		maxHp = ship.maxHp,
		breaches = #ship.breaches,
		sinking = ship.sinking,
		circleTest = ship.circleTest,
		zoneId = zone.id,
		zoneName = zone.name,
		zonePvp = zone.pvp == true,
		dockName = dock.name,
		dockDist = math.floor(dockDist),
		canDock = canDock,
		charts = profile.charts,
		chartsNeeded = Config.Economy.DailyChartsNeeded,
		keelState = Progression.keelState(profile, now),
		keelRemaining = math.max(0, math.floor(profile.keelReadyAt - now)),
		expeditionState = Progression.expeditionState(profile, now),
		expeditionRemaining = math.max(0, math.floor(profile.expeditionReadyAt - now)),
		streak = profile.streak,
		weeklyCount = if profile.weekly.week == charter.week then profile.weekly.count else 0,
		weeklyGoal = charter.goal,
		weeklyClaimed = profile.weekly.week == charter.week and profile.weekly.claimed,
		charter = charter,
		surgeActive = surgeActive,
		surgeTimer = math.floor(surgeTimer),
		coplayCount = #otherPlayers,
		botCount = Bots.count(),
		hunter = hunterFor(ship),
		tutorial = profile.tutorial,
		shoals = (profile.stats :: any).shoals or 0,
		seen = profile.seen,
		winchRange = ship.stats.winchRange,
		mounts = ship.stats.mounts,
		best = profile.best,
		lantern = {
			lit = lantern.lit,
			x = lantern.x,
			y = lantern.y,
			z = lantern.z,
			crates = Lantern.crates(Config.Lantern, lantern, now),
			flames = #(lantern.flames or {}),
			who = Lantern.who(lantern),
			nextIn = Lantern.nextIn(Config.Lantern, lantern, now),
			clear = dockDist > Config.Lantern.Clear,
			near = Lantern.near(lantern, pos.X, pos.Y, pos.Z, Config.Lantern.Take),
		},
	})
end

local function creditPlayerOrOffline(userId: number, gleam: number, reason: string)
	if gleam <= 0 then
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	if target and profiles[target] then
		Wallet.add(profiles[target].wallet, { gleam = gleam })
		profiles[target].stats.royalties += gleam
		Net.announce(string.format("+%d Gleam (%s)", gleam, reason), Color3.fromRGB(255, 224, 96), target)
		sendPlayerState(target)
	elseif userId > 0 then
		Data.addPending(userId, gleam)
	end
end

-- Wire Ships, Creatures, and Bots callbacks
Ships.canCrossStormWall = function(ship: Ships.Ship): boolean
	if ship.isBot then
		return false
	end
	local owner = ship.ownerPlayer
	if not owner then
		return false
	end
	local profile = profiles[owner]
	return profile ~= nil and Progression.keelState(profile, Clock.now()) == "ready"
end

Ships.onShipSunk = function(ship: Ships.Ship)
	local now = Clock.now()
	local owner = ship.ownerPlayer
	local pos = Ships.worldPosition(ship)
	local zone = World.zoneAt(pos.X, pos.Z)
	if owner and profiles[owner] then
		local profile = profiles[owner]
		profile.stats.sinks += 1
		local droppedCount = #profile.hold
		for index, crate in profile.hold do
			local angle = (index / math.max(droppedCount, 1)) * math.pi * 2
			local dropPos = pos + Vector3.new(math.cos(angle) * 14, 4, math.sin(angle) * 14)
			World.spawnLootCrate(dropPos, zone.id, crate, now, Config.Voyage.LostFor)
		end
		sunkPages[owner] = {
			by = ship.hurtBy or "the leaks in your hull",
			lost = { n = droppedCount, x = pos.X, y = pos.Y, z = pos.Z },
			fee = 0,
		}
		profile.hold = {}
		ship.holdCount = 0
		ship.model:SetAttribute("HoldCount", 0)
		local fee = Economy.repairFee(Config.Ship, profile.loadout.Hull, profile.wallet.gleam or 0)
		Wallet.pay(profile.wallet, { gleam = fee })
		sunkPages[owner].fee = fee
		Data.save(owner.UserId, profile)
		sendPlayerState(owner)
	else
		ship.holdCount = 0
		ship.model:SetAttribute("HoldCount", 0)
	end
end

Ships.onShipRespawned = function(ship: Ships.Ship)
	local owner = ship.ownerPlayer
	if owner then
		local profile, sunk = profiles[owner], sunkPages[owner]
		sunkPages[owner] = nil
		if profile and sunk then
			local page = Rounds.page(owner, profile, ship, 0, sunk.lost.n, Clock.now(), sunk.by, sunk.lost)
			page.kind = "voyage"
			page.fee = sunk.fee
			Net.fx(page, owner)
			Rounds.start(ship)
		end
		sendPlayerState(owner)
	end
end

local function shooterName(ship: Ships.Ship): string
	local owner = ship.ownerPlayer
	return if owner then owner.DisplayName else (ship.ownerName:gsub(" %(Rival%)$", ""))
end

Ships.onCrewFire = function(ship: Ships.Ship, mountWorld: Vector3, targetPos: Vector3)
	local now = Clock.now()
	local creature = Creatures.nearestTo(targetPos, 45)
	if creature then
		Creatures.damage(creature, math.max(8, ship.stats.damage), now)
		Net.fx({ kind = "cannon", from = mountWorld, to = creature.position })
		return
	end
	-- A rival on this ship's tail is fair game anywhere
	local hunter = Bots.hunterOf(ship)
	if hunter and (Ships.worldPosition(hunter.ship) - targetPos).Magnitude < 45 then
		Ships.damage(hunter.ship, ship.stats.damage * 0.6, now, false, shooterName(ship))
		Net.fx({ kind = "cannon", from = mountWorld, to = Ships.worldPosition(hunter.ship) })
		return
	end
	-- Contested Storm Zone PvP crew fire
	local pos = Ships.worldPosition(ship)
	local zone = World.zoneAt(pos.X, pos.Z)
	if zone.pvp then
		for _, other in Ships.all() do
			if other.id ~= ship.id and not other.sinking then
				if (Ships.worldPosition(other) - targetPos).Magnitude < 45 then
					local rookie = Creatures.isRookieShip(other)
					if not rookie then
						Ships.damage(other, ship.stats.damage * 0.6, now, false, shooterName(ship))
						Net.fx({ kind = "cannon", from = mountWorld, to = Ships.worldPosition(other) })
					end
					break
				end
			end
		end
	end
end

Creatures.isRookieShip = function(ship: Ships.Ship): boolean
	if ship.isBot or not ship.ownerPlayer then
		return false
	end
	local profile = profiles[ship.ownerPlayer]
	if not profile then
		return true
	end
	local rank = Economy.rankFromXp(Config.Economy, profile.xp)
	return rank < 5
end

Bots.onBazaarBoughtByBot = function(sellerUserId: number, owedGleam: number, item: string, qty: number)
	creditPlayerOrOffline(
		sellerUserId,
		owedGleam,
		string.format("Bazaar sold %d %s", qty, Config.MaterialNames[item] or item)
	)
end

-- Spawn or reload a player's profile and ship
local function setupPlayer(player: Player, existingRaw: any?)
	local now = Clock.now()
	local raw = if existingRaw ~= nil then existingRaw else Data.load(player.UserId)
	local profile = Progression.migrate(Config, raw, now)
	profiles[player] = profile

	-- Credit offline royalties & login streak
	local pending = Data.takePending(player.UserId) + (profile.pendingGleam or 0)
	profile.pendingGleam = 0
	if pending > 0 then
		Wallet.add(profile.wallet, { gleam = pending })
		Net.announce(
			string.format("While you slept, your stall earned %d gleam", pending),
			Color3.fromRGB(255, 224, 96),
			player
		)
	end

	local streakBonus = Progression.login(profile, now)
	if streakBonus > 0 then
		Net.announce(
			string.format("Day %d at sea: %d gleam from the harbourmaster", profile.streak, streakBonus),
			Color3.fromRGB(130, 245, 190),
			player
		)
	end

	-- Remove existing ship if rejoining via Tester
	local oldShip = Ships.getByPlayer(player)
	if oldShip then
		Ships.destroy(oldShip)
	end

	-- Spread multiple players slightly along Haven Spire's berth
	local slotOffset = (#Players:GetPlayers() - 1) % 4
	local spawnPos =
		Vector3.new(WorldGen.Spawn.x + slotOffset * 26, WorldGen.Spawn.y, WorldGen.Spawn.z - slotOffset * 8)
	local ship = Ships.create(
		"p_" .. tostring(player.UserId),
		player,
		player.Name .. "'s Ship",
		false,
		profile.loadout :: any,
		profile.style,
		spawnPos,
		WorldGen.Spawn.yaw
	)
	ship.holdCount = #profile.hold
	ship.model:SetAttribute("HoldCount", ship.holdCount)

	-- The lantern is still burning where it was left. If this server kept it, that one knows every flame.
	local lantern = Lantern.sane(profile.lantern)
	local burning = Lights.of(player.UserId)
	if burning and burning.lantern.at == lantern.at and #burning.lantern.flames > #lantern.flames then
		lantern.flames = burning.lantern.flames
	end
	profile.lantern = lantern
	Lights.light(player.UserId, player.DisplayName, lantern, profile.style.sail, now)
	Rounds.start(ship)
	local news = Lantern.news(Config.Lantern, lantern, now)
	if news then
		local flames = #lantern.flames
		Net.fx({
			kind = "lantern",
			stage = "news",
			text = news,
			x = lantern.x,
			y = lantern.y,
			z = lantern.z,
			crates = Lantern.crates(Config.Lantern, lantern, now),
			flames = flames,
			who = Lantern.who(lantern),
			bonus = math.floor(Config.Lantern.FlameWorth * flames * 100 + 0.5),
		}, player)
	end

	if player.Character then
		task.defer(function()
			Ships.placePlayerOnDeck(player, ship)
		end)
	end

	sendPlayerState(player)
	Net.Market:FireClient(player, buildMarketPayload(now))
	Bots.maintainPopulation()
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function()
		task.wait(0.15)
		local ship = Ships.getByPlayer(player)
		if ship then
			Ships.placePlayerOnDeck(player, ship)
		end
	end)
	setupPlayer(player, nil)
	nextLeap[player] = os.clock() + Config.Leap.FirstAfter
end

local function onPlayerRemoving(player: Player)
	flights[player] = nil
	nextLeap[player] = nil
	Shoals.forget(player)
	sunkPages[player] = nil
	Rounds.stop(player.UserId)
	local profile = profiles[player]
	if profile then
		Lantern.news(Config.Lantern, profile.lantern, Clock.now()) -- seen up to here
		local returned = Bazaar.withdrawAll(bazaar, player.UserId)
		Wallet.add(profile.wallet, returned)
		profile.lastSeen = Clock.now()
		Data.save(player.UserId, profile)
		profiles[player] = nil
	end
	fireCooldowns[player] = nil
	forceMutationNext[player] = nil
	local ship = Ships.getByPlayer(player)
	if ship then
		Ships.destroy(ship)
	end
	broadcastMarket()
	task.defer(Bots.maintainPopulation)
end

-- === AUTHORITATIVE INTENT HANDLERS ===

Net.on("helm", function(player: Player, payload: any)
	local ship = Ships.getByPlayer(player)
	if not ship or ship.sinking or type(payload) ~= "table" then
		return
	end
	local throttle = math.clamp(tonumber(payload.throttle) or 0, -1, 1)
	local steer = math.clamp(tonumber(payload.steer) or 0, -1, 1)
	local lift = math.clamp(tonumber(payload.lift) or 0, -1, 1)
	if math.abs(throttle) > 0.05 or math.abs(steer) > 0.05 or math.abs(lift) > 0.05 then
		ship.circleTest = false
	end
	ship.controls = { throttle = throttle, steer = steer, lift = lift }
end)

Net.on("grapple", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or ship.sinking then
		return
	end
	local now = Clock.now()
	local shipPos = Ships.worldPosition(ship)

	-- If the player fell off their ship and no crate is right next to them, reel them back aboard
	local character = player.Character
	local hrp = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		local distFromShip = (hrp.Position - shipPos).Magnitude
		if distFromShip > ship.stats.length * 0.8 + 18 and distFromShip < 220 then
			Ships.placePlayerOnDeck(player, ship)
			Net.fx({ kind = "grapple", from = hrp.Position, to = ship.winchTip.Position, crate = false }, player)
			Net.announce("Back aboard", Color3.fromRGB(160, 230, 255), player)
			return
		end
	end

	if #profile.hold >= ship.stats.cargo then
		Net.announce("Your hold is full. Follow the bell to a dock", Color3.fromRGB(255, 210, 95), player)
		return
	end

	local range = ship.stats.winchRange + 18
	local targetCrate: World.CrateRecord? = nil
	if type(payload) == "table" and type(payload.crateId) == "string" then
		local candidate = World.getCrates()[payload.crateId]
		if candidate and candidate.available and (candidate.position - shipPos).Magnitude <= range then
			targetCrate = candidate
		end
	end
	if not targetCrate then
		targetCrate = World.nearestCrate(shipPos, range)
	end
	if not targetCrate then
		Net.announce("Nothing in reach. Fly closer to a crate", Color3.fromRGB(220, 230, 245), player)
		return
	end

	local taken = World.takeCrate(targetCrate.id, now)
	if not taken then
		return
	end

	local surgeActive = isSurgeActive(now)
	local charter = currentCharter(now)
	local crateData: Economy.Crate
	local mutInfo: Economy.Mutation? = nil

	if taken.customCrate then
		crateData = taken.customCrate
		mutInfo = Economy.findMutation(Config.Mutations, crateData.mutation)
	else
		local zone = World.zoneAt(taken.position.X, taken.position.Z)
		local forced = forceMutationNext[player] == true
		if forced then
			forceMutationNext[player] = false
		end
		local function rollUniform(): number
			return math.random()
		end
		local mutation, newPity = Economy.rollMutation(
			Config.Mutations,
			if forced
				then function()
					return 0.0001
				end
				else rollUniform,
			zone.id,
			surgeActive,
			if forced then Config.Mutations.PityCrates else profile.pity,
			charter.featured
		)
		profile.pity = newPity
		mutInfo = mutation
		crateData = Economy.makeCrate(Config, zone, rollUniform, mutation, surgeActive)
	end

	table.insert(profile.hold, crateData)
	profile.stats.crates += 1
	ship.holdCount = #profile.hold
	ship.model:SetAttribute("HoldCount", ship.holdCount)

	Net.fx({
		kind = "grapple",
		shipId = ship.id,
		from = ship.winchTip.Position,
		to = taken.position,
		mutated = mutInfo ~= nil,
		mutation = if mutInfo then mutInfo.name else nil,
		mult = if mutInfo then mutInfo.mult else 1,
		material = crateData.material,
		value = crateData.value,
		count = #profile.hold,
		color = if mutInfo then Build.rgb(mutInfo.color) else Color3.fromRGB(255, 224, 110),
	})

	if mutInfo then
		profile.stats.mutations += 1
		Net.announce(
			string.format(
				"%s hauled up %s %s: %dx value, %d gleam",
				player.Name,
				mutInfo.name,
				Config.MaterialNames[crateData.material] or crateData.material,
				mutInfo.mult,
				crateData.value
			),
			-- Gold for every find: a note as red as a Volcanic crate would read as a warning.
			Color3.fromRGB(255, 214, 120)
		)
	end

	sendPlayerState(player)
end)

-- A leviathan heaves out of the cloud sea beside a captain's ship and shakes loose gold scales.
local function leap(player: Player, away: Vector3?)
	local ship = Ships.getByPlayer(player)
	if not ship or ship.sinking then
		return
	end
	nextLeap[player] = os.clock() + Config.Leap.Every
	local pose = Ships.poseCFrame(ship)
	local here = pose.Position
	local dir = away or (pose.LookVector + pose.RightVector * 0.5)
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)
	Net.fx({ kind = "leap", at = here + dir * 120, across = dir:Cross(Vector3.yAxis), height = here.Y + 34 })
	task.delay(4.2, function()
		if Ships.getByPlayer(player) ~= ship then
			return
		end
		local now = Clock.now()
		local zone = World.zoneAt(here.X, here.Z)
		for i = 1, Config.Leap.Scales do
			local side = (i - (Config.Leap.Scales + 1) / 2) * 20
			local at = Ships.worldPosition(ship)
				+ dir * (44 + (i % 2) * 10)
				+ dir:Cross(Vector3.yAxis) * side
				+ Vector3.new(0, 4 + i * 3, 0)
			World.spawnLootCrate(at, zone.id, {
				value = math.floor(zone.crateValue * Config.Leap.ScaleValue + 0.5),
				material = zone.materials[#zone.materials],
				qty = 1,
				zone = zone.id,
			}, now)
		end
		Net.announce("The leviathan shook loose three gold scales", Color3.fromRGB(255, 214, 120), player)
	end)
end

-- The catch goes below as one crate of silver; a full hold packs it round the last crate instead.
Shoals.wants = function(player: Player): boolean
	local profile = profiles[player]
	return profile ~= nil and profile.tutorial >= 1
end
Shoals.onCaught = function(player: Player, ship: Ships.Ship, landed: number, whole: boolean)
	local profile = profiles[player]
	if not profile or ship.sinking then
		return
	end
	local at = Ships.worldPosition(ship)
	local zone = World.zoneAt(at.X, at.Z)
	local value = Shoal.worth(Config.Shoal, landed, zone.crateValue)
	local last = profile.hold[#profile.hold]
	if #profile.hold < ship.stats.cargo or not last then
		table.insert(profile.hold, { value = value, material = zone.materials[1], qty = 1, zone = zone.id })
		ship.holdCount = #profile.hold
		ship.model:SetAttribute("HoldCount", ship.holdCount)
	else
		last.value += value
	end
	if whole then
		local stats = profile.stats :: any
		stats.shoals = (stats.shoals or 0) + 1
	end
	Net.fx({ kind = "shoalEnd", shipId = ship.id, landed = landed, whole = whole, value = value })
	sendPlayerState(player)
end

local function endSwing(player: Player, clean: boolean)
	local flight = flights[player]
	if not flight then
		return
	end
	flights[player] = nil
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship then
		return
	end
	local zone = World.zoneAt(flight.box.position.X, flight.box.position.Z)
	local crate: Economy.Crate = {
		value = Swing.worth(Config.Swing, zone.crateValue, clean),
		material = zone.materials[#zone.materials],
		qty = 2,
		zone = zone.id,
	}
	table.insert(profile.hold, crate)
	profile.stats.crates += 1
	ship.holdCount = #profile.hold
	ship.model:SetAttribute("HoldCount", ship.holdCount)
	Net.fx({
		kind = "swing",
		stage = "home",
		userId = player.UserId,
		shipId = ship.id,
		clean = clean,
		value = crate.value,
		material = crate.material,
	})
	sendPlayerState(player)
end

Net.on("swing", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or ship.sinking or flights[player] then
		return
	end
	if type(payload) ~= "table" or type(payload.site) ~= "string" then
		return
	end
	local box = World.strongbox(payload.site)
	if not box or #profile.hold >= ship.stats.cargo then
		return
	end
	-- A little slack: the ship moves while the message travels.
	if (box.position - Ships.worldPosition(ship)).Magnitude > Config.Swing.Reach + 15 then
		return
	end
	if not World.takeStrongbox(payload.site, Clock.now()) then
		return
	end
	Rounds.took(player.UserId, payload.site)
	local flight: Flight = { box = box, start = os.clock() }
	flights[player] = flight
	Net.fx({
		kind = "swing",
		stage = "go",
		userId = player.UserId,
		shipId = ship.id,
		site = box.siteId,
		at = box.position,
	})
	-- The first swing of a visit always has company.
	if nextLeap[player] and not player:GetAttribute("SawLeap") then
		player:SetAttribute("SawLeap", true)
		leap(player, Ships.worldPosition(ship) - box.position)
	end
	task.delay(Swing.total(Config.Swing) + Config.Swing.CleanWindow + Config.Swing.Slack, function()
		if flights[player] == flight then
			endSwing(player, false)
		end
	end)
end)

Net.on("swingLand", function(player: Player, payload: any)
	local flight = flights[player]
	if flight then
		local clean = type(payload) == "table" and payload.clean == true
		endSwing(player, clean and Swing.believable(Config.Swing, os.clock() - flight.start))
	end
end)

Net.on("fire", function(player: Player, _payload: any)
	local ship = Ships.getByPlayer(player)
	local profile = profiles[player]
	if not ship or not profile or ship.sinking then
		return
	end
	if ship.stats.mounts <= 0 then
		Net.announce("No cannons yet. The shipyard sells a Swivel Pair", Color3.fromRGB(255, 200, 110), player)
		return
	end
	local nowClock = os.clock()
	if (fireCooldowns[player] or 0) > nowClock then
		return
	end
	fireCooldowns[player] = nowClock + 0.9

	local now = Clock.now()
	local origin = Ships.worldPosition(ship) + Vector3.new(0, 3, 0)
	local volleyDamage = ship.stats.damage * math.max(1, ship.stats.mounts * 0.5)

	-- Priority 1: PvE creatures (Sky-Whales & Leviathans)
	local creature = Creatures.nearestTo(origin, 260)
	if creature then
		Creatures.damage(creature, volleyDamage, now)
		Net.fx({ kind = "cannon", from = origin, to = creature.position, shooterId = player.UserId })
		return
	end

	local hunter = Bots.hunterOf(ship)
	if hunter and (Ships.worldPosition(hunter.ship) - origin).Magnitude < 260 then
		local at = Ships.worldPosition(hunter.ship)
		Ships.damage(hunter.ship, volleyDamage, now, false, player.DisplayName)
		Net.fx({ kind = "cannon", from = origin, to = at, shooterId = player.UserId })
		return
	end

	-- Priority 2: Contested Storm Zone PvP ships (respects rookie bracket < rank 5)
	local zone = World.zoneAt(origin.X, origin.Z)
	if zone.pvp then
		local rank = Economy.rankFromXp(Config.Economy, profile.xp)
		if rank < 5 then
			Net.announce("Cannons only bite other captains from rank 5", Color3.fromRGB(160, 225, 255), player)
			return
		end
		local bestShip: Ships.Ship? = nil
		local bestDist = 240
		for _, other in Ships.all() do
			if other.id ~= ship.id and not other.sinking and not Creatures.isRookieShip(other) then
				local d = (Ships.worldPosition(other) - origin).Magnitude
				if d < bestDist then
					bestDist = d
					bestShip = other
				end
			end
		end
		if bestShip then
			Ships.damage(bestShip, volleyDamage, now, false, player.DisplayName)
			Net.fx({ kind = "cannon", from = origin, to = Ships.worldPosition(bestShip), shooterId = player.UserId })
			return
		end
	end

	-- Warning shot forward if nothing in range so cannons still feel responsive
	local forward = Ships.poseCFrame(ship).LookVector
	Net.fx({ kind = "cannon", from = origin, to = origin + forward * 150, shooterId = player.UserId })
end)

Net.on("bank", function(player: Player)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or ship.sinking then
		return
	end
	local now = Clock.now()
	local dock, dist = nearestDockForShip(ship, profile, now)
	if dist > Config.Ship.DockRadius + 20 then
		Net.announce(
			string.format("%s is still %d away", dock.name, math.floor(dist)),
			Color3.fromRGB(255, 210, 120),
			player
		)
		return
	end

	-- Repair ship at dock for free while banking
	ship.hp = ship.maxHp
	Ships.clearBreaches(ship)
	ship.model:SetAttribute("Hp", ship.hp)
	profile.lastDock = dock.id

	if #profile.hold == 0 then
		Net.announce("Hull mended at " .. dock.name, Color3.fromRGB(165, 235, 255), player)
		sendPlayerState(player)
		return
	end

	local otherPlayers = Ships.otherPlayersAboard(ship)
	local payout = Economy.bankPayout(Config.Economy, profile.hold, #otherPlayers)
	local oldRank = Economy.rankFromXp(Config.Economy, profile.xp)

	Wallet.add(profile.wallet, { gleam = payout.gleam })
	Wallet.add(profile.wallet, payout.materials)
	profile.xp += payout.xp
	profile.stats.banks += 1
	local gift = Progression.firstHaul(Config, profile)
	if gift then
		Net.announce(gift, Color3.fromRGB(255, 226, 150), player)
	end

	-- Co-play crew share for other real players standing on deck
	if #otherPlayers > 0 then
		local share = Economy.crewShare(Config.Economy, payout.gleam)
		for _, mate in otherPlayers do
			if profiles[mate] then
				Wallet.add(profiles[mate].wallet, { gleam = share })
				profiles[mate].xp += math.floor(share * Config.Economy.XpPerGleam)
				Net.announce(
					string.format("Crew share: %d gleam from %s", share, player.Name),
					Color3.fromRGB(140, 255, 200),
					mate
				)
				sendPlayerState(mate)
			end
		end
	end

	-- Daily Storm Chart check (for banking Gale/Contested cargo)
	local gotChart = false
	for _, crate in profile.hold do
		if Progression.tryAwardChart(Config, profile, crate.zone, now) then
			gotChart = true
			break
		end
	end
	if gotChart then
		Net.announce(
			string.format("Storm chart %d of %d for your keel", profile.charts, Config.Economy.DailyChartsNeeded),
			Color3.fromRGB(130, 220, 255),
			player
		)
	end

	-- Weekly Charter progress
	local charter = currentCharter(now)
	if Progression.weeklyTick(profile, charter, profile.hold) then
		Net.announce(
			string.format("%s done: %d gleam and a rare dye", charter.title, charter.rewardGleam),
			Color3.fromRGB(255, 220, 95),
			player
		)
	end

	local crates = #profile.hold
	profile.hold = {}
	ship.holdCount = 0
	ship.model:SetAttribute("HoldCount", 0)
	local page = Rounds.page(player, profile, ship, payout.gleam, crates, now)
	Rounds.start(ship)

	local newRank = Economy.rankFromXp(Config.Economy, profile.xp)
	Net.fx({
		kind = "bank",
		pos = Ships.worldPosition(ship),
		dockId = dock.id,
		dockName = dock.name,
		gleam = payout.gleam,
		xp = payout.xp,
		rank = newRank,
		oldRank = oldRank,
		unlocks = if newRank > oldRank then Economy.unlocksAtRank(Config, newRank) else {},
		page = page,
	}, player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

-- One button for the lantern: leave it burning here, or take it in when alongside.
local function useLantern(player: Player)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or ship.sinking then
		return
	end
	local now = Clock.now()
	local pos = Ships.worldPosition(ship)
	local l: Lantern.Lantern = profile.lantern
	if Lantern.near(l, pos.X, pos.Y, pos.Z, Config.Lantern.Take) then
		local crates, flames = Lantern.crates(Config.Lantern, l, now), #l.flames
		local zone = World.zoneAt(l.x, l.z)
		local stowed = 0
		for i = 1, crates do
			local crate = Economy.makeCrate(Config, zone, function(): number
				return math.random()
			end, nil, false)
			crate.value = Lantern.worth(Config.Lantern, crate.value, flames)
			if #profile.hold < ship.stats.cargo then
				table.insert(profile.hold, crate)
				profile.stats.crates += 1
				stowed += 1
			else -- no room: it drifts here until it is winched up
				World.spawnLootCrate(Vector3.new(l.x + i * 7 - 14, l.y - 4, l.z), zone.id, crate, now, 300)
			end
		end
		ship.holdCount = #profile.hold
		ship.model:SetAttribute("HoldCount", ship.holdCount)
		Net.fx({
			kind = "lantern",
			stage = "home",
			x = l.x,
			y = l.y,
			z = l.z,
			shipId = ship.id,
			crates = crates,
			stowed = stowed,
			who = Lantern.who(l),
			bonus = math.floor(Config.Lantern.FlameWorth * flames * 100 + 0.5),
		}, player)
		profile.lantern = Lantern.none()
		Lights.out(player.UserId)
	else
		local dock, dist = nearestDockForShip(ship, profile, now)
		if dist <= Config.Lantern.Clear then
			Net.announce("Too close to " .. dock.name .. ". Leave it out in the open sky", nil, player)
			return
		end
		local moved = l.lit
		-- Off the starboard bow, where the captain can watch it catch.
		local len = math.min(ship.stats.length, 56)
		local side = Ships.poseCFrame(ship):PointToWorldSpace(Vector3.new(len * 0.42 + 8, 10, -len * 0.55))
		local at = World.zoneAt(side.X, side.Z)
		local fresh = Lantern.leave(side.X, side.Y, side.Z, at.id, now)
		profile.lantern = fresh
		Lights.light(player.UserId, player.DisplayName, fresh, profile.style.sail, now)
		Net.fx({
			kind = "lantern",
			stage = "left",
			x = side.X,
			y = side.Y,
			z = side.Z,
			shipId = ship.id,
			moved = moved,
			first = Config.Lantern.Gather[1],
		}, player)
	end
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end
Net.on("lantern", useLantern)

Lights.onFlame = function(light: Lights.Light, name: string, by: Player?)
	local owner = Players:GetPlayerByUserId(light.userId)
	if owner and profiles[owner] then
		Net.fx({ kind = "lantern", stage = "flame", name = name, n = #light.lantern.flames }, owner)
	end
	if by then
		Net.announce("You lit a flame on " .. light.name .. "'s lantern", nil, by)
	end
end
Bots.onRivalBanked = Rounds.rang
Bots.banksOf = function(ship: Ships.Ship): number
	local profile = ship.ownerPlayer and profiles[ship.ownerPlayer]
	return if profile then profile.stats.banks else 0
end

Net.on("buyModule", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or type(payload) ~= "table" or type(payload.kind) ~= "string" then
		return
	end
	local rank = Economy.rankFromXp(Config.Economy, profile.xp)
	local ok, result = Progression.buyModule(Config, profile, payload.kind, rank)
	if not ok then
		Net.announce(result, Color3.fromRGB(255, 140, 110), player)
		return
	end
	if profile.tutorial < 2 then
		profile.tutorial = 2
	end
	Ships.rebuild(ship, profile.loadout :: any, profile.style)
	Ships.placePlayerOnDeck(player, ship)
	Net.announce("Fitted: " .. result, Color3.fromRGB(135, 245, 195), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("equipModule", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or type(payload) ~= "table" or type(payload.kind) ~= "string" then
		return
	end
	local ownedLvl = profile.owned[payload.kind]
	local targetLvl = math.floor(tonumber(payload.level) or 1)
	if not ownedLvl or targetLvl < 1 or targetLvl > ownedLvl then
		return
	end
	profile.loadout[payload.kind] = targetLvl
	Ships.rebuild(ship, profile.loadout :: any, profile.style)
	Ships.placePlayerOnDeck(player, ship)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("setStyle", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or type(payload) ~= "table" then
		return
	end
	if payload.hull ~= nil then
		local h = math.floor(tonumber(payload.hull) or 1)
		if h == 99 and profile.purchases.hullAurora then
			profile.style.hull = 99
		else
			profile.style.hull = math.clamp(h, 1, #Config.Styles.HullColors)
		end
	end
	if payload.sail ~= nil then
		local s = math.floor(tonumber(payload.sail) or 1)
		if s == 99 and profile.purchases.sailEmber then
			profile.style.sail = 99
		else
			profile.style.sail = math.clamp(s, 1, #Config.Styles.SailColors)
		end
	end
	Ships.rebuild(ship, profile.loadout :: any, profile.style)
	Ships.placePlayerOnDeck(player, ship)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("saveBlueprint", function(player: Player, payload: any)
	local profile = profiles[player]
	if not profile then
		return
	end
	local rawName = if type(payload) == "table" and type(payload.name) == "string" then payload.name else "My Blueprint"
	local clean = string.sub(string.gsub(rawName, "[^%w%s%-']", ""), 1, 22)
	if #clean == 0 then
		clean = "Blueprint " .. tostring(#profile.blueprints + 1)
	end
	local copyLoadout: Progression.Loadout = table.clone(profile.loadout)
	local entry = {
		name = clean,
		loadout = copyLoadout,
		hull = profile.style.hull,
		sail = profile.style.sail,
	}
	if #profile.blueprints >= profile.slots then
		profile.blueprints[#profile.blueprints] = entry
	else
		table.insert(profile.blueprints, entry)
	end
	Net.announce("Saved " .. clean, Color3.fromRGB(145, 235, 255), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("loadBlueprint", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or type(payload) ~= "table" then
		return
	end
	local idx = math.floor(tonumber(payload.index) or 0)
	local entry = profile.blueprints[idx]
	if not entry then
		return
	end
	for _, kind in Config.ModuleKinds :: { string } do
		local req = tonumber(entry.loadout[kind]) or 1
		profile.loadout[kind] = math.clamp(req, 1, profile.owned[kind])
	end
	profile.style.hull = entry.hull
	profile.style.sail = entry.sail
	Ships.rebuild(ship, profile.loadout :: any, profile.style)
	Ships.placePlayerOnDeck(player, ship)
	Net.announce("Refitted as " .. entry.name, Color3.fromRGB(145, 235, 255), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("startKeel", function(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local ok, msg = Progression.startKeel(Config, profile, Clock.now())
	if not ok then
		Net.announce(msg, Color3.fromRGB(255, 145, 110), player)
		return
	end
	Net.announce(
		string.format("The keel is in the forge for %d hours", Config.Economy.KeelForgeHours),
		Color3.fromRGB(130, 220, 255),
		player
	)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("startExpedition", function(player: Player, payload: any)
	local profile = profiles[player]
	if not profile then
		return
	end
	local hours = if type(payload) == "table" and tonumber(payload.hours) == 8 then 8 else 4
	if not Progression.startExpedition(profile, Clock.now(), hours) then
		Net.announce("Your crew is still out", Color3.fromRGB(255, 200, 110), player)
		return
	end
	Net.announce(string.format("Your crew sails off for %d hours", hours), Color3.fromRGB(145, 235, 255), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("collectExpedition", function(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local reward = Progression.collectExpedition(Config, profile, Clock.now(), function()
		return math.random()
	end)
	if not reward then
		Net.announce("Your crew is not back yet", Color3.fromRGB(255, 200, 110), player)
		return
	end
	Net.announce(
		string.format("The crew is back with %d gleam and rare cargo", reward.gleam or 0),
		Color3.fromRGB(130, 255, 185),
		player
	)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("buyRenown", function(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local ok, msg = Progression.buyRenown(Config, Economy, profile, Clock.now())
	if not ok then
		Net.announce(msg, Color3.fromRGB(255, 145, 110), player)
		return
	end
	Net.announce("Renown earned: " .. msg, Color3.fromRGB(255, 224, 96), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("merchantBuy", function(player: Player, payload: any)
	local profile = profiles[player]
	if not profile or type(payload) ~= "table" or type(payload.offerId) ~= "string" then
		return
	end
	local offers = currentMerchantOffers(Clock.now())
	local found: WorldClock.Offer? = nil
	for _, o in offers do
		if o.id == payload.offerId then
			found = o
			break
		end
	end
	if not found then
		Net.announce("The merchant has new stock", Color3.fromRGB(255, 180, 110), player)
		return
	end
	if not Wallet.pay(profile.wallet, { gleam = found.price }) then
		Net.announce("Not enough gleam for " .. found.label, Color3.fromRGB(255, 145, 110), player)
		return
	end
	if found.kind == "material" then
		Wallet.add(profile.wallet, { [found.item] = found.qty })
	else
		profile.dyes[found.item] = true
	end
	Net.announce("Bought " .. found.label, Color3.fromRGB(140, 245, 185), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("bazaarList", function(player: Player, payload: any)
	local profile = profiles[player]
	if not profile or type(payload) ~= "table" then
		return
	end
	local item = tostring(payload.item or "")
	local qty = math.floor(tonumber(payload.qty) or 0)
	local price = math.floor(tonumber(payload.price) or 0)
	local offer, msg = Bazaar.list(bazaar, player.UserId, player.Name, profile.wallet, item, qty, price, false)
	if not offer then
		Net.announce(msg, Color3.fromRGB(255, 145, 110), player)
		return
	end
	Net.announce(
		string.format("%d %s on your stall for %d gleam", qty, Config.MaterialNames[item] or item, price),
		Color3.fromRGB(150, 235, 255),
		player
	)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
	broadcastMarket()
end)

Net.on("bazaarBuy", function(player: Player, payload: any)
	local profile = profiles[player]
	if not profile or type(payload) ~= "table" then
		return
	end
	local offerId = math.floor(tonumber(payload.offerId) or 0)
	local accepted, owed, msg = Bazaar.accept(bazaar, offerId, player.UserId, profile.wallet)
	if not accepted then
		Net.announce(msg, Color3.fromRGB(255, 145, 110), player)
		return
	end
	profile.stats.trades += 1
	if not accepted.isBot then
		creditPlayerOrOffline(accepted.seller, owed, "Bazaar sale to " .. player.Name)
	end
	Net.announce(
		string.format(
			"Bought %d %s for %d gleam",
			accepted.qty,
			Config.MaterialNames[accepted.item] or accepted.item,
			accepted.price
		),
		Color3.fromRGB(130, 255, 185),
		player
	)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
	broadcastMarket()
end)

Net.on("bazaarCancel", function(player: Player, payload: any)
	local profile = profiles[player]
	if not profile or type(payload) ~= "table" then
		return
	end
	local offerId = math.floor(tonumber(payload.offerId) or 0)
	if Bazaar.cancel(bazaar, offerId, player.UserId, profile.wallet) then
		Net.announce("Taken off your stall", Color3.fromRGB(210, 230, 250), player)
		Data.save(player.UserId, profile)
		sendPlayerState(player)
		broadcastMarket()
	end
end)

Net.on("publishBlueprint", function(player: Player, payload: any)
	local profile = profiles[player]
	if not profile then
		return
	end
	local name = if type(payload) == "table" and type(payload.name) == "string"
		then payload.name
		else player.Name .. "'s Style"
	local bp, msg = Bazaar.publish(bazaar, player.UserId, player.Name, name, profile.style.hull, profile.style.sail)
	if not bp then
		Net.announce(msg, Color3.fromRGB(255, 145, 110), player)
		return
	end
	Net.announce(
		string.format("%s is for sale. You earn %d gleam a copy", bp.name, Config.Economy.BlueprintRoyalty),
		Color3.fromRGB(255, 224, 110),
		player
	)
	broadcastMarket()
end)

Net.on("buyBlueprint", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or type(payload) ~= "table" then
		return
	end
	local bpId = math.floor(tonumber(payload.blueprintId) or 0)
	local bp, royalty, msg = Bazaar.buyBlueprint(bazaar, bpId, player.UserId, profile.wallet)
	if not bp then
		Net.announce(msg, Color3.fromRGB(255, 145, 110), player)
		return
	end
	profile.style.hull = bp.hull
	profile.style.sail = bp.sail
	Ships.rebuild(ship, profile.loadout :: any, profile.style)
	Ships.placePlayerOnDeck(player, ship)
	if royalty > 0 and bp.author > 0 then
		creditPlayerOrOffline(bp.author, royalty, "Blueprint royalty: " .. bp.name)
	end
	Net.announce("Painted as " .. bp.name, Color3.fromRGB(140, 245, 195), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
	broadcastMarket()
end)

Net.on("buyShop", function(player: Player, payload: any)
	local profile = profiles[player]
	local ship = Ships.getByPlayer(player)
	if not profile or not ship or type(payload) ~= "table" or type(payload.id) ~= "string" then
		return
	end
	local itemDef: any = nil
	for _, entry in Config.Monetization :: { any } do
		if entry.id == payload.id then
			itemDef = entry
			break
		end
	end
	if not itemDef then
		return
	end
	if itemDef.id == "slot" then
		if profile.slots >= Config.Economy.HangarSlotsMax then
			Net.announce("Every berth is already yours", Color3.fromRGB(255, 200, 110), player)
			return
		end
		profile.slots += 1
	else
		profile.purchases[itemDef.id] = true
		if itemDef.id == "hullAurora" then
			profile.style.hull = 99
			Ships.rebuild(ship, profile.loadout :: any, profile.style)
			Ships.placePlayerOnDeck(player, ship)
		elseif itemDef.id == "sailEmber" then
			profile.style.sail = 99
			Ships.rebuild(ship, profile.loadout :: any, profile.style)
			Ships.placePlayerOnDeck(player, ship)
		end
	end
	Net.announce(itemDef.name .. " unlocked (test purchase)", Color3.fromRGB(255, 224, 105), player)
	Data.save(player.UserId, profile)
	sendPlayerState(player)
end)

Net.on("patchBreach", function(player: Player)
	local ship = Ships.getByPlayer(player)
	if not ship then
		return
	end
	if Ships.patchOneBreach(ship) then
		Net.announce("Hole patched", Color3.fromRGB(130, 245, 185), player)
		sendPlayerState(player)
	end
end)

Net.on("recallToDeck", function(player: Player)
	local ship = Ships.getByPlayer(player)
	if ship then
		Ships.placePlayerOnDeck(player, ship)
	end
end)

Net.on("toggleCircle", function(player: Player)
	local ship = Ships.getByPlayer(player)
	if not ship or ship.sinking then
		return
	end
	ship.circleTest = not ship.circleTest
	if not ship.circleTest then
		ship.controls = { throttle = 0, steer = 0, lift = 0 }
	end
	Net.announce(
		if ship.circleTest then "The ship will circle on its own" else "Circling stopped",
		Color3.fromRGB(145, 230, 255),
		player
	)
	sendPlayerState(player)
end)

-- === STUDIO-ONLY TESTER PANEL HANDLER ===
if RunService:IsStudio() then
	Net.Tester.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
		if type(action) ~= "string" then
			return
		end
		local profile = profiles[player]
		local ship = Ships.getByPlayer(player)
		if not profile or not ship then
			return
		end

		if action == "skipTime" then
			local seconds = math.floor(tonumber(if type(payload) == "table" then payload.seconds else payload) or 3600)
			Clock.offset += seconds
			local now = Clock.now()
			local bonus = Progression.login(profile, now)
			Net.announce(
				string.format(
					"Test: Skipped +%dh%s",
					math.floor(seconds / 3600),
					if bonus > 0 then string.format(" (Day %d at sea, +%d Gleam)", profile.streak, bonus) else ""
				),
				Color3.fromRGB(170, 230, 255),
				player
			)
			broadcastMarket()
			sendPlayerState(player)
		elseif action == "grantGleam" then
			local amount = math.floor(tonumber(if type(payload) == "table" then payload.amount else payload) or 1000)
			Wallet.add(profile.wallet, { gleam = amount })
			Net.announce(string.format("Test: +%d Gleam", amount), Color3.fromRGB(255, 224, 96), player)
			sendPlayerState(player)
		elseif action == "grantMats" then
			local amount = math.floor(tonumber(if type(payload) == "table" then payload.amount else payload) or 50)
			local bundle: { [string]: number } = {}
			for _, m in Config.Materials :: { string } do
				bundle[m] = amount
			end
			Wallet.add(profile.wallet, bundle)
			Net.announce(string.format("Test: +%d of every material", amount), Color3.fromRGB(150, 245, 195), player)
			sendPlayerState(player)
		elseif action == "grantChart" then
			profile.charts = math.min(Config.Economy.DailyChartsNeeded, profile.charts + 1)
			Net.announce(
				string.format("Test: Storm Charts: %d/%d", profile.charts, Config.Economy.DailyChartsNeeded),
				Color3.fromRGB(130, 215, 255),
				player
			)
			sendPlayerState(player)
		elseif action == "forceMutation" then
			forceMutationNext[player] = true
			Net.announce("Test: Next grappled crate is guaranteed to mutate!", Color3.fromRGB(255, 145, 230), player)
		elseif action == "triggerSurge" then
			Clock.surgeUntil = Clock.now() + Config.Events.SurgeDurationMinutes * 60
			Net.announce(
				"STORM SURGE! 3x Mutation Chance & 1.5x Salvage Value for 6 minutes!",
				Color3.fromRGB(110, 215, 255)
			)
			sendPlayerState(player)
		elseif action == "spawnWhale" then
			Creatures.spawnWhalePod(Clock.now(), Ships.worldPosition(ship) + Vector3.new(0, 18, -110))
		elseif action == "spawnLeviathan" then
			Creatures.spawnLeviathan(Clock.now(), Ships.worldPosition(ship) + Vector3.new(0, 24, -145))
		elseif action == "pirate" then
			Bots.hunt(ship, Clock.now(), math.huge)
		elseif action == "leap" then
			leap(player, nil)
		elseif action == "shoal" then
			Shoals.spawn(ship)
		elseif action == "page" then
			local page = Rounds.page(player, profile, ship, 180, 4, Clock.now())
			page.first = false
			Net.fx({
				kind = "bank",
				pos = Ships.worldPosition(ship),
				dockId = "haven",
				dockName = "Haven Spire",
				gleam = 180,
				xp = 0,
				rank = 1,
				oldRank = 1,
				unlocks = {},
				page = page,
			}, player)
		elseif action == "lantern" then
			useLantern(player)
		elseif action == "flame" then
			local light = Lights.of(player.UserId)
			local name = Config.Bots.RivalNames[light and #light.lantern.flames % #Config.Bots.RivalNames + 1 or 1]
			if light and Lantern.flame(Config.Lantern, light.lantern, name, false) then
				Lights.onFlame(light, name, nil)
			end
		elseif action == "away" then
			-- Leave now, come back after `payload` seconds: the lantern keeps its own time.
			Lantern.news(Config.Lantern, profile.lantern, Clock.now())
			Data.save(player.UserId, profile)
			profiles[player] = nil
			Ships.destroy(ship)
			Clock.offset += tonumber(payload) or 10800
			setupPlayer(player, nil)
		elseif action == "spawnBreach" then
			Ships.addBreach(ship)
			Net.announce(
				"Test: Hull breach opened — watch your crewmates patch it!",
				Color3.fromRGB(255, 130, 90),
				player
			)
			sendPlayerState(player)
		elseif action == "sinkShip" then
			Ships.damage(ship, ship.hp + 999, Clock.now(), false, "Rook Vane")
		elseif action == "spawnBot" then
			local bot = Bots.spawnRival("calm")
			Net.announce("Test: Spawned rival bot: " .. bot.name, Color3.fromRGB(255, 215, 125), player)
			sendPlayerState(player)
		elseif action == "removeBot" then
			if Bots.removeRival() then
				Net.announce("Test: Removed 1 rival bot.", Color3.fromRGB(220, 220, 235), player)
			end
			sendPlayerState(player)
		elseif action == "stage" then
			local stageName = tostring(if type(payload) == "table" then payload.stage else payload)
			local newProfile = Progression.applyStage(Config, Economy, stageName, Clock.now())
			profiles[player] = newProfile
			Ships.rebuild(ship, newProfile.loadout :: any, newProfile.style)
			Ships.placePlayerOnDeck(player, ship)
			Data.save(player.UserId, newProfile)
			Net.announce("Test: Jumped to stage: " .. stageName, Color3.fromRGB(165, 245, 200), player)
			sendPlayerState(player)
		elseif action == "rejoin" then
			-- Simulate leave + rejoin: save, wipe runtime state, load back from Data
			profile.lastSeen = Clock.now()
			Data.save(player.UserId, profile)
			profiles[player] = nil
			Ships.destroy(ship)
			setupPlayer(player, nil)
			Net.announce(
				"Test: Simulated Leave & Rejoin complete (saved -> reset -> loaded)!",
				Color3.fromRGB(130, 255, 195),
				player
			)
		elseif action == "circleTest" then
			ship.circleTest = not ship.circleTest
			if not ship.circleTest then
				ship.controls = { throttle = 0, steer = 0, lift = 0 }
			end
			Net.announce(
				if ship.circleTest
					then "Test: 30° Bank Circle ON — walk & jump on deck!"
					else "Test: Bank Circle OFF",
				Color3.fromRGB(140, 235, 255),
				player
			)
			sendPlayerState(player)
		end
	end)
end

-- === BOOT & MAIN SIMULATION LOOP ===

World.init()
Bots.seedBazaar(bazaar)
Ships.startPassengerListener()
Net.start()
Bots.maintainPopulation()

-- Spawn a friendly initial Sky-Whale Pod in Calm Shallows so solo players see life immediately
Creatures.spawnWhalePod(Clock.now(), Vector3.new(-170, 175, -340))

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	for player, profile in profiles do
		profile.lastSeen = Clock.now()
		Data.save(player.UserId, profile)
	end
end)

RunService.Heartbeat:Connect(function(dt: number)
	local clampedDt = math.min(dt, 0.1)
	elapsedSeconds += clampedDt
	local now = Clock.now()
	local surgeActive = isSurgeActive(now)

	-- Periodic world clock events
	if surgeActive and not lastSurgeActive then
		Net.announce("Storm surge! Rare crates and richer wrecks", Color3.fromRGB(115, 215, 255))
	elseif not surgeActive and lastSurgeActive then
		Net.announce("The surge has passed", Color3.fromRGB(205, 225, 245))
	end
	lastSurgeActive = surgeActive

	if WorldClock.crossed(lastClockNow, now, Config.Events.WhalePodEveryMinutes * 60) then
		Creatures.spawnWhalePod(now, nil)
	end
	if WorldClock.crossed(lastClockNow, now, Config.Events.LeviathanEveryMinutes * 60) then
		Creatures.spawnLeviathan(now, nil)
	end
	local merchantSlot = WorldClock.merchantSlot(Config.Economy, now)
	if merchantSlot ~= lastMerchantSlot then
		lastMerchantSlot = merchantSlot
		Net.announce("The merchant has new stock", Color3.fromRGB(255, 225, 120))
		broadcastMarket()
	end
	lastClockNow = now

	for player, at in nextLeap do
		if os.clock() >= at then
			player:SetAttribute("SawLeap", true)
			leap(player, nil)
		end
	end

	World.step(now, elapsedSeconds)
	Creatures.step(clampedDt, now)
	Shoals.step(clampedDt)
	Bots.stepRivals(clampedDt, now, surgeActive)
	Lights.step(now)
	Rounds.step(now)
	if Bots.stepBazaar(bazaar, now) then
		broadcastMarket()
	end

	Ships.step(clampedDt, now, elapsedSeconds, surgeActive, function(ship: Ships.Ship): (Vector3?, Vector3?)
		local shipPos = Ships.worldPosition(ship)
		local creature = Creatures.nearestTo(shipPos, 230)
		if creature then
			return creature.position, creature.velocity
		end
		local hunter = Bots.hunterOf(ship)
		if hunter and (Ships.worldPosition(hunter.ship) - shipPos).Magnitude < 210 then
			return Ships.worldPosition(hunter.ship), Vector3.zero
		end
		local zone = World.zoneAt(shipPos.X, shipPos.Z)
		if zone.pvp then
			for _, other in Ships.all() do
				if other.id ~= ship.id and not other.sinking and not Creatures.isRookieShip(other) then
					local otherPos = Ships.worldPosition(other)
					if (otherPos - shipPos).Magnitude < 210 then
						return otherPos, Vector3.zero
					end
				end
			end
		end
		return nil, nil
	end)

	stateSyncAccumulator += clampedDt
	if stateSyncAccumulator >= 0.5 then
		stateSyncAccumulator = 0
		for _, player in Players:GetPlayers() do
			sendPlayerState(player)
		end
	end
end)

print(string.format("[%s] server ready %s", Config.Title, Config.Build))
