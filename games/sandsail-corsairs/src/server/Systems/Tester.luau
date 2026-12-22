--!strict
-- Studio-only Tester Panel backend. Every action is double-gated by Ctx.IsStudio.
local Ctx = require(script.Parent.Ctx)
local Data = require(script.Parent.Data)
local Ships = require(script.Parent.Ships)

local Tester = {}

function Tester.handle(player: Player, action: string, payload: any)
	if not Ctx.IsStudio then
		return
	end
	local s = Data.get(player)
	if not s then
		return
	end
	if action == "skipTime" then
		local secs = if typeof(payload) == "number" then payload else 3600
		Ctx.timeOffset += secs
		Ctx.toast(player, string.format("Test: Skipped forward %.1f hours", secs / 3600), "gold")
	elseif action == "grantScrap" then
		s.profile.scrap += 1000
		Ctx.toast(player, "Test: +1,000 scrap", "gold")
	elseif action == "grantCores" then
		s.profile.cores += 20
		Ctx.toast(player, "Test: +20 Sun Cores", "gold")
	elseif action == "grantGlass" then
		s.profile.rawGlass += 10
		Ctx.toast(player, "Test: +10 Raw Glass", "gold")
	elseif action == "grantCharm" then
		s.profile.charms = (s.profile.charms or 0) + 1
		Ctx.toast(player, "Test: +1 Mirage Charm", "gold")
	elseif action == "rollMutation" then
		local rng = Ctx.Rng.new(Ctx.seed())
		s.profile.pity.sinceMutation = Ctx.Config.Loot.MutationPity
		local relic = Ctx.Loot.rollRelic(Ctx.Config, rng, "deep", s.profile.pity, 100, "test")
		table.insert(s.profile.relics, relic)
		Ctx.announce(
			string.format("[TEST] %s rolled a %s %s!", player.DisplayName, relic.mutation or "Sunforged", relic.name),
			"gold"
		)
	elseif action == "maxShip" then
		for _, id in Ctx.Config.Modules do
			s.profile.tiers[id] = Ctx.Config.MaxTier
		end
		if Ctx.Voyages then
			Ctx.Voyages.refreshShip(player, nil, true)
		end
		Ctx.toast(player, "Test: All modules set to Tier 15", "gold")
	elseif action == "eventCaravan" then
		local v = Ctx.Voyages and Ctx.Voyages.activeFor(player)
		Ctx.Events.triggerCaravan(v and v.sectorId or "shallows", v and v.ship or nil)
	elseif action == "eventGlassRain" then
		Ctx.Events.triggerGlassRain()
	elseif action == "eventSandstorm" then
		Ctx.Events.triggerSandstorm()
	elseif action == "openBeacon" then
		if Ctx.Voyages then
			Ctx.Voyages.forceBeacon(player)
		end
	elseif action == "spawnRaider" then
		local v = Ctx.Voyages and Ctx.Voyages.activeFor(player)
		if v then
			Ctx.Voyages.spawnWaveNow(v, 1, false)
			Ctx.toast(player, "Test: Spawned raider skiff", "warn")
		else
			Ctx.toast(player, "Test: Launch a voyage first", "info")
		end
	elseif action == "clearRaiders" then
		for _, ship in Ships.all() do
			if ship.team == "raider" then
				Ships.remove(ship)
			end
		end
		Ctx.toast(player, "Test: Cleared all raiders", "good")
	elseif action == "addBot" then
		local ship = s.aboard
		if ship then
			Ships.fillCrew(ship, math.min(4, #ship.bots + 1))
			Ctx.toast(player, "Test: Bot crew: " .. tostring(#ship.bots), "info")
		end
	elseif action == "removeBot" then
		local ship = s.aboard
		if ship then
			Ships.fillCrew(ship, math.max(0, #ship.bots - 1))
			Ctx.toast(player, "Test: Bot crew: " .. tostring(#ship.bots), "info")
		end
	elseif action == "seedMarket" then
		Ctx.Market.seedBots()
		Ctx.toast(player, "Test: Trading Post seeded with bot listings", "info")
	elseif action == "stageRookie" then
		local p = Ctx.Hangar.new(Ctx.Config, Ctx.now())
		Data.replace(player, p)
		if Ctx.Voyages then
			Ctx.Voyages.refreshShip(player, nil, true)
		end
		Ctx.toast(player, "Test: Reset to Rookie (Day 1, Tier 1)", "info")
	elseif action == "stageMid" then
		local p = Ctx.Hangar.new(Ctx.Config, Ctx.now() - 2 * 86400)
		p.scrap = 1800
		p.cores = 12
		p.rawGlass = 12
		p.xp = 1100 -- Renown 4 (Glassreach unlocked)
		for _, id in Ctx.Config.Modules do
			p.tiers[id] = 4
		end
		Data.replace(player, p)
		if Ctx.Voyages then
			Ctx.Voyages.refreshShip(player, nil, true)
		end
		Ctx.toast(player, "Test: Jumped to Mid (Day 3, R4 Glassreach)", "gold")
	elseif action == "stageEndgame" then
		local p = Ctx.Hangar.new(Ctx.Config, Ctx.now() - 5 * 86400)
		p.scrap = 12000
		p.cores = 60
		p.rawGlass = 30
		p.xp = 4200 -- Renown 7 (Deep Ergs + Vault Key)
		for _, id in Ctx.Config.Modules do
			p.tiers[id] = 9
		end
		Data.replace(player, p)
		if Ctx.Voyages then
			Ctx.Voyages.refreshShip(player, nil, true)
		end
		Ctx.toast(player, "Test: Jumped to Endgame (Day 6, R7 Deep Ergs)", "gold")
	elseif action == "completeBounty" then
		local week = Ctx.Clock.state(Ctx.Config, Ctx.now()).week
		local b = Ctx.Season.bounty(Ctx.Config, week)
		local r = Ctx.Season.progress(Ctx.Config, s.profile, week, b.id, b.goal)
		Ctx.toast(player, if r then "Test: Bounty complete! Unlocked " .. r else "Test: Already claimed", "gold")
	elseif action == "enterVault" then
		if Ctx.Voyages then
			Ctx.Voyages.enterVault(player)
		end
	elseif action == "forceExtract" then
		local v = Ctx.Voyages and Ctx.Voyages.activeFor(player)
		if v then
			Ctx.Voyages.finishVoyage(v, "extracted")
		else
			Ctx.toast(player, "Test: Launch a voyage first", "info")
		end
	elseif action == "forceWreck" then
		local v = Ctx.Voyages and Ctx.Voyages.activeFor(player)
		if v then
			Ctx.Voyages.finishVoyage(v, "wrecked")
		else
			Ctx.toast(player, "Test: Launch a voyage first", "info")
		end
	elseif action == "sunkBy" then
		-- lose this voyage to a named captain, with something in the hold
		local v = Ctx.Voyages and Ctx.Voyages.activeFor(player)
		if v then
			v.cargo.scrap = math.max(v.cargo.scrap, 420)
			v.ship.lastCause = { kind = "guns", captain = v.captain }
			v.ship.lastHitSide = -1
			Ships.damage(v.ship, v.ship.maxHull * 2, nil, v.elapsed)
		else
			Ctx.toast(player, "Test: Launch a voyage first", "info")
		end
	elseif action == "signalTower" then
		if Ctx.Voyages then
			Ctx.Voyages.forceTower(player)
		end
	elseif action == "lastSeconds" then
		local v = Ctx.Voyages and Ctx.Voyages.activeFor(player)
		if v then
			Ctx.Voyages.forceBeacon(player)
			local st = v.ship.state
			Ships.teleport(
				v.ship,
				Vector3.new(v.beaconPos.X, v.ship.deck.Position.Y, v.beaconPos.Z),
				st.heading,
				v.ship.crew
			)
			v.surgeSpawned = true
			v.beaconCountdown = 12
		end
	elseif action == "timeAway" then
		-- leave, let two days pass, come back
		s.profile.lastSeen = Ctx.now()
		s.cameFrom = Ctx.now()
		Ctx.timeOffset += 2 * 86400
		s.visit += 1
		Ctx.Market.onJoin(player)
	elseif action == "launchSector" then
		local sec = if typeof(payload) == "string" then payload else "shallows"
		if Ctx.Voyages then
			local ok, msg = Ctx.Voyages.launch(player, sec, true)
			if not ok then
				Ctx.toast(player, msg, "warn")
			end
		end
	elseif action == "healHull" then
		if s.aboard then
			Ships.repair(s.aboard, s.aboard.maxHull)
			Ctx.toast(player, "Test: Hull repaired to 100%", "good")
		end
	elseif action == "rejoin" then
		Data.save(player)
		local blank = Ctx.Hangar.new(Ctx.Config, Ctx.now())
		Data.replace(player, blank)
		Data.reload(player)
		if Ctx.Voyages then
			Ctx.Voyages.refreshShip(player, nil, true)
		end
		Ctx.toast(player, "Test: Simulated leave & rejoin: profile restored!", "good")
	end
	s.dirty = true
	Ctx.Market.push(player)
end

return Tester
