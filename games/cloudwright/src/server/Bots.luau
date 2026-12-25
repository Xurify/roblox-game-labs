--!strict
-- Bot ecosystem:
-- 1. Rival salvager airships keeping skies populated (Bots.MinPopulation = 4),
--    salvaging wrecks, banking at docks, fleeing when hurt, fighting in Contested
--    Storm Zone, with soft rubber-banding around rookie players.
-- 2. Bazaar Trader bots seeding offers, buying fairly priced player offers so
--    solo trading stays liquid, and publishing starter style blueprints.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local BotBrain = require(ReplicatedStorage.Shared.Sim.BotBrain)
local Bazaar = require(ReplicatedStorage.Shared.Sim.Bazaar)
local Economy = require(ReplicatedStorage.Shared.Sim.Economy)
local ShipMotion = require(ReplicatedStorage.Shared.Sim.ShipMotion)
local ShipStats = require(ReplicatedStorage.Shared.Sim.ShipStats)
local WorldGen = require(ReplicatedStorage.Shared.Sim.WorldGen)

local Lights = require(script.Parent.Lights)
local Net = require(script.Parent.Net)
local Ships = require(script.Parent.Ships)
local World = require(script.Parent.World)

export type RivalBot = {
	id: string,
	name: string,
	ship: Ships.Ship,
	targetPos: Vector3,
	targetSiteId: string?,
	salvageCooldown: number,
	fireCooldown: number,
	replanAt: number,
	hold: { Economy.Crate }, -- what is really aboard, so a banked haul is a real number
	hunt: Hunt?,
}

type Hunt = { prey: Ships.Ship, till: number, near: boolean, shotAt: number, aim: Vector3?, hp: number }

local Bots = {}

local rivals: { RivalBot } = {}
local nextBotIndex = 1

local function roll(): number
	return math.random()
end
local marketTickAt = 0

Bots.onBazaarBoughtByBot = function(_sellerUserId: number, _owedGleam: number, _item: string, _qty: number) end

-- How often this ship's captain has sold a haul; Main knows.
Bots.banksOf = function(_ship: Ships.Ship): number
	return 0
end

local Hunter = Config.Hunter
local restUntil: { [string]: number } = {}

function Bots.hunterOf(ship: Ships.Ship): RivalBot?
	for _, rival in rivals do
		if rival.hunt and rival.hunt.prey == ship then
			return rival
		end
	end
	return nil
end

function Bots.hunt(prey: Ships.Ship, now: number, reach: number): boolean
	local at = Ships.worldPosition(prey)
	local best, dist = nil :: RivalBot?, reach
	for _, rival in rivals do
		local d = (Ships.worldPosition(rival.ship) - at).Magnitude
		if not rival.hunt and not rival.ship.sinking and rival.ship.hp > rival.ship.maxHp * 0.7 and d < dist then
			best, dist = rival, d
		end
	end
	if not best then
		return false
	end
	best.hunt = {
		prey = prey,
		till = now + Hunter.Seconds,
		near = false,
		shotAt = 0,
		aim = nil,
		hp = best.ship.hp,
	}
	if prey.ownerPlayer then
		Net.announce(
			best.name .. " wants your cargo. Race for the bell!",
			Color3.fromRGB(255, 120, 90),
			prey.ownerPlayer
		)
		Net.fx({ kind = "telegraph", pos = Ships.worldPosition(best.ship) }, prey.ownerPlayer)
	end
	return true
end

local function endHunt(rival: RivalBot, now: number, line: string?, color: Color3?)
	local hunt = rival.hunt
	if not hunt then
		return
	end
	rival.hunt = nil
	rival.replanAt = 0
	restUntil[hunt.prey.id] = now + Hunter.Rest
	if line and hunt.prey.ownerPlayer then
		Net.announce(line, color, hunt.prey.ownerPlayer)
	end
end

local function lookForPrey(now: number)
	for _, ship in Ships.all() do
		if
			ship.ownerPlayer
			and not ship.sinking
			and now >= (restUntil[ship.id] or 0)
			and BotBrain.worthHunting(Hunter, ship.holdCount, ship.stats.cargo, Bots.banksOf(ship))
			and not Bots.hunterOf(ship)
		then
			restUntil[ship.id] = now + 4
			local intensity = BotBrain.hunterIntensity(Hunter, ship.holdCount, ship.stats.cargo)
			Bots.hunt(ship, now, Hunter.Reach * intensity)
		end
	end
end

-- True while the rival is on the chase and needs no other plan.
local function stepHunt(rival: RivalBot, now: number): boolean
	local hunt = rival.hunt
	if not hunt then
		return false
	end
	local ship, prey = rival.ship, hunt.prey
	local green = Color3.fromRGB(140, 255, 190)
	if not prey.model.Parent or prey.sinking then
		endHunt(rival, now)
		return false
	end
	local pos, at = Ships.worldPosition(ship), Ships.worldPosition(prey)
	if ship.hp <= ship.maxHp * Hunter.BreakAt then
		World.spawnLootCrate(pos:Lerp(at, 0.4), World.zoneAt(at.X, at.Z).id, nil, now)
		endHunt(rival, now, rival.name .. " breaks off and drops a crate!", green)
		return false
	elseif prey.holdCount == 0 then
		endHunt(rival, now, rival.name .. " came too late", green)
		return false
	elseif now > hunt.till then
		endHunt(rival, now, "You shook off " .. rival.name, green)
		return false
	end
	local to = (at - pos) * Vector3.new(1, 0, 1)
	local flat = to.Magnitude
	local way = if flat > 1 then to / flat else Vector3.zAxis
	rival.targetPos = at - way * Hunter.Stand + Vector3.new(0, 6, 0)
	local inRange = (at - pos).Magnitude < Hunter.Range
	if not hunt.near then
		if inRange then
			hunt.near = true
			hunt.shotAt = now + 2
		end
		return true
	end
	if hunt.aim then
		if now >= hunt.shotAt then
			local aim = hunt.aim
			hunt.aim = nil
			local intensity = BotBrain.hunterIntensity(Hunter, prey.holdCount, prey.stats.cargo)
			hunt.shotAt = now + Hunter.Reload / intensity
			local hit = BotBrain.shotHits(Hunter, aim.X, aim.Y, aim.Z, at.X, at.Y, at.Z)
			Net.fx({ kind = "cannon", from = pos, to = if hit then at else aim })
			if hit then
				Ships.damage(prey, Hunter.Damage, now, false, rival.name)
			end
		end
	elseif now >= hunt.shotAt and inRange and prey.hp > prey.maxHp * Hunter.Mercy then
		local s = prey.state
		local look = Ships.poseCFrame(prey).LookVector * Vector3.new(1, 0, 1)
		hunt.aim = at + look * (s.speed * Hunter.Aim) + Vector3.new(0, s.vy * Hunter.Aim, 0)
		hunt.shotAt = now + Hunter.Aim
		if prey.ownerPlayer then
			Net.fx({ kind = "telegraph", pos = pos }, prey.ownerPlayer)
			Net.fx({ kind = "aimed", pos = hunt.aim, seconds = Hunter.Aim }, prey.ownerPlayer)
		end
	end
	return true
end

Bots.onRivalBanked = function(_name: string, _gleam: number) end

function Bots.spawnRival(zoneHint: string?): RivalBot
	local idx = nextBotIndex
	nextBotIndex += 1
	local name = Config.Bots.RivalNames[(idx - 1) % #Config.Bots.RivalNames + 1]
	local id = "bot_" .. tostring(idx)

	local hullLvl = if zoneHint == "gale" or zoneHint == "contested" then 2 else 1
	local loadout: ShipStats.Loadout = {
		Hull = hullLvl,
		Rig = hullLvl,
		Engine = hullLvl,
		Cannons = 2,
		Winch = 2,
	}
	local style = {
		hull = ((idx - 1) % #Config.Styles.HullColors) + 1,
		-- Never the first sail: that one is every new captain's own.
		sail = (idx % (#Config.Styles.SailColors - 1)) + 2,
	}

	local angle = (idx * 1.9) % (math.pi * 2)
	local radius = if zoneHint == "gale" then 980 else 280
	local spawnPos = Vector3.new(math.cos(angle) * radius, 138 + (idx % 3) * 18, math.sin(angle) * radius)

	local ship = Ships.create(id, nil, name .. " (Rival)", true, loadout, style, spawnPos, angle + math.pi * 0.5)
	local rival: RivalBot = {
		id = id,
		name = name,
		ship = ship,
		targetPos = spawnPos,
		targetSiteId = nil,
		hold = {},
		salvageCooldown = 0,
		fireCooldown = 0,
		replanAt = 0,
		hunt = nil,
	}
	table.insert(rivals, rival)
	return rival
end

function Bots.removeRival(): boolean
	local rival = rivals[#rivals]
	if not rival then
		return false
	end
	table.remove(rivals)
	Ships.destroy(rival.ship)
	return true
end

function Bots.count(): number
	return #rivals
end

function Bots.maintainPopulation()
	local humanCount = #Players:GetPlayers()
	local targetBots = math.max(0, Config.Bots.MinPopulation - humanCount)
	while #rivals < targetBots do
		Bots.spawnRival(if #rivals == 2 then "gale" else "calm")
	end
end

local function pickSiteForRival(rival: RivalBot): Vector3
	local sites = World.getSites()
	local candidates: { World.SiteRecord } = {}
	for _, site in sites do
		if
			not site.tutorial
			and (
				site.zone == "calm"
				or (rival.ship.loadout.Hull >= 2 and (site.zone == "gale" or site.zone == "contested"))
			)
		then
			table.insert(candidates, site)
		end
	end
	if #candidates == 0 then
		return Vector3.new(0, 140, -240)
	end
	-- Lanterns draw skippers as well as salvage.
	local lantern = Lights.any()
	if lantern and lantern.zone == "calm" and math.random() < Config.Lantern.Lured then
		rival.targetSiteId = nil
		return Vector3.new(lantern.x + 40, lantern.y + 10, lantern.z + 40)
	end
	local pick = candidates[math.random(1, #candidates)]
	rival.targetSiteId = pick.id
	return pick.position + Vector3.new(0, 12, 0)
end

-- Soft rubber-banding: if a rival is racing toward the same wreck as a rookie player,
-- dial back throttle so the player always feels competitive.
local function nearHumanRookie(pos: Vector3): boolean
	for _, ship in Ships.all() do
		if not ship.isBot and ship.loadout.Hull <= 1 then
			if (Ships.worldPosition(ship) - pos).Magnitude < 140 then
				return true
			end
		end
	end
	return false
end

function Bots.stepRivals(dt: number, now: number, surgeActive: boolean)
	lookForPrey(now)
	for _, rival in rivals do
		local ship = rival.ship
		if ship.sinking then
			endHunt(rival, now)
			continue
		end
		rival.salvageCooldown = math.max(0, rival.salvageCooldown - dt)
		rival.fireCooldown = math.max(0, rival.fireCooldown - dt)

		local pos = Ships.worldPosition(ship)
		local zone = World.zoneAt(pos.X, pos.Z)

		-- Check if an enemy ship is nearby in Contested Storm Zone
		local enemyShip: Ships.Ship? = nil
		if zone.pvp then
			for _, other in Ships.all() do
				if other.id ~= ship.id and not other.sinking then
					local d = (Ships.worldPosition(other) - pos).Magnitude
					if d < 180 then
						enemyShip = other
						break
					end
				end
			end
		end

		local plan = BotBrain.rivalPlan({
			hold = ship.holdCount,
			cargo = ship.stats.cargo,
			hpFrac = ship.hp / math.max(ship.maxHp, 1),
			threatNear = enemyShip ~= nil,
			pvp = zone.pvp == true,
			enemyNear = enemyShip ~= nil,
			surge = surgeActive,
		})

		local hunting = stepHunt(rival, now)
		if hunting then
			rival.replanAt = 0
		elseif plan == "flee" or plan == "bank" then
			local dock = WorldGen.nearestDock(Config, pos.X, pos.Y, pos.Z, function(d: any)
				return d.zone ~= "abyss"
			end)
			local dockPos = Vector3.new(dock.pos[1], dock.pos[2] + 10, dock.pos[3])
			rival.targetPos = dockPos
			if (dockPos - pos).Magnitude < Config.Ship.DockRadius then
				if #rival.hold > 0 then
					Bots.onRivalBanked(rival.name, Economy.bankPayout(Config.Economy, rival.hold, 0).gleam)
					rival.hold = {}
				end
				ship.holdCount = 0
				ship.hp = ship.maxHp
				Ships.clearBreaches(ship)
				ship.model:SetAttribute("HoldCount", 0)
				ship.model:SetAttribute("Hp", ship.hp)
				rival.targetPos = pickSiteForRival(rival)
			end
		elseif plan == "attack" and enemyShip then
			local enemyPos = Ships.worldPosition(enemyShip)
			rival.targetPos = enemyPos + Vector3.new(45, 8, 0)
			if rival.fireCooldown <= 0 and (enemyPos - pos).Magnitude < 160 then
				rival.fireCooldown = 3.2
				Ships.damage(enemyShip, ship.stats.damage * 0.7, now, false, rival.name)
				Net.fx({ kind = "cannon", from = pos, to = enemyPos })
			end
		else
			-- Salvage mode
			if now >= rival.replanAt or (rival.targetPos - pos).Magnitude < 32 then
				if (rival.targetPos - pos).Magnitude < 45 and rival.salvageCooldown <= 0 then
					local crate = World.nearestCrate(pos, ship.stats.winchRange)
					if crate and not crate.tutorial then
						World.takeCrate(crate.id, now)
						if ship.holdCount < ship.stats.cargo then
							local from = World.zoneAt(crate.position.X, crate.position.Z)
							table.insert(
								rival.hold,
								crate.customCrate or Economy.makeCrate(Config, from, roll, nil, surgeActive)
							)
						end
						ship.holdCount = math.min(ship.stats.cargo, ship.holdCount + 1)
						ship.model:SetAttribute("HoldCount", ship.holdCount)
						rival.salvageCooldown = 4.5
						Net.fx({
							kind = "grapple",
							shipId = ship.id,
							from = ship.winchTip.Position,
							to = crate.position,
						})
					else
						rival.targetPos = pickSiteForRival(rival)
						rival.replanAt = now + 22
					end
				elseif now >= rival.replanAt then
					rival.targetPos = pickSiteForRival(rival)
					rival.replanAt = now + 26
				end
			end
		end

		local controls =
			ShipMotion.steerToward(ship.state, rival.targetPos.X, rival.targetPos.Y, rival.targetPos.Z, ship.stats, 24)
		if not hunting and nearHumanRookie(pos) then
			controls.throttle *= 0.65
		end
		ship.controls = controls

		-- Rivals give way: they slide aside rather than sail through a captain's deck or each other.
		for _, other in Ships.all() do
			if other.id ~= ship.id and not other.sinking then
				local at = Ships.worldPosition(other)
				local room = (ship.stats.length + other.stats.length) * 0.5 + (if other.isBot then 14 else 74)
				local x, y, z = BotBrain.giveWay(pos.X - at.X, pos.Y - at.Y, pos.Z - at.Z, room)
				ship.state.x += x * dt
				ship.state.y += y * dt
				ship.state.z += z * dt
			end
		end
	end
end

-- Keeps the Sky Bazaar stocked with trader offers and starter blueprints, and
-- buys fairly priced player listings so solo trading always works.
function Bots.seedBazaar(bazaar: Bazaar.Bazaar)
	local botWallet: { [string]: number } = {
		timber = 999,
		brass = 999,
		silk = 999,
		stormglass = 999,
		voidsteel = 999,
		skyglow = 999,
	}
	local items = { "timber", "brass", "silk", "stormglass", "skyglow" }
	for index = 1, 5 do
		local traderName = Config.Bots.TraderNames[(index - 1) % #Config.Bots.TraderNames + 1]
		local item = items[index]
		local qty = if Config.ReferencePrice[item] >= 30 then 3 else 8
		local price = BotBrain.traderPrice(Config, function()
			return math.random()
		end, item, qty)
		Bazaar.list(bazaar, -index, traderName .. " (Trader)", botWallet, item, qty, price, true)
	end

	-- Seed 3 starter style blueprints on the marketplace
	Bazaar.publish(bazaar, -101, "Odessa Brine", "Crimson Corsair", 3, 2)
	Bazaar.publish(bazaar, -102, "Quillon Fen", "Azure Skyfarer", 2, 3)
	Bazaar.publish(bazaar, -103, "Marisol Tack", "Emerald Wind", 4, 6)
end

function Bots.stepBazaar(bazaar: Bazaar.Bazaar, now: number): boolean
	if now < marketTickAt then
		return false
	end
	marketTickAt = now + 18

	local changed = false
	-- Bot traders buy fair player offers so solo players see instant trade liquidity
	local botBuyerWallet: { [string]: number } = { gleam = 1000000 }
	for _, offer in bazaar.offers do
		if not offer.isBot and BotBrain.traderWillBuy(Config, offer.item, offer.qty, offer.price) then
			local accepted, owed = Bazaar.accept(bazaar, offer.id, -999, botBuyerWallet)
			if accepted then
				Bots.onBazaarBoughtByBot(accepted.seller, owed, accepted.item, accepted.qty)
				changed = true
				break
			end
		end
	end

	-- Keep at least 4 bot trader offers active
	local botOffers = 0
	for _, offer in bazaar.offers do
		if offer.isBot then
			botOffers += 1
		end
	end
	if botOffers < 4 then
		local botWallet: { [string]: number } = {
			timber = 500,
			brass = 500,
			silk = 500,
			stormglass = 500,
			skyglow = 500,
		}
		local items = { "timber", "brass", "silk", "stormglass", "skyglow" }
		local item = items[math.random(1, #items)]
		local qty = if Config.ReferencePrice[item] >= 30 then 3 else 8
		local price = BotBrain.traderPrice(Config, function()
			return math.random()
		end, item, qty)
		local traderName = Config.Bots.TraderNames[math.random(1, #Config.Bots.TraderNames)]
		local listed =
			Bazaar.list(bazaar, -math.random(1, 3), traderName .. " (Trader)", botWallet, item, qty, price, true)
		if listed then
			changed = true
		end
	end

	return changed
end

return Bots
