--!strict
-- Studio-only Tester Panel backend. Every call is rejected outside Studio.
-- Covers time skips, grants, rare rolls, events, bots, progression jumps and
-- save/reset/load rejoin simulation.

local RunService = game:GetService("RunService")

local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Actors = require(script.Parent.Actors)
local Bots = require(script.Parent.Bots)
local Payout = require(script.Parent.Payout)
local Shop = require(script.Parent.Shop)
local World = require(script.Parent.World.World)

local Config = Deps.Config
local Profile = Deps.Profile
local Net = Deps.Net

local Tester = {}

function Tester.handle(player: Player, action: string, payload: any): (boolean, string?)
	if not RunService:IsStudio() then
		return false, "Studio only"
	end
	local p = Data.get(player)
	if p == nil then
		return false, "Profile missing"
	end
	local data: { [string]: any } = if type(payload) == "table" then payload else {}
	local round = Ctx.Round

	if action == "skipTime" then
		local seconds = tonumber(data.seconds) or 3600
		Clock.skip(seconds)
		local now = Clock.now()
		local hatched = Profile.collectCrates(Config, p, now)
		local streakCoins = Profile.login(Config, p, now)
		Payout.welcome(player, streakCoins, hatched)
		Data.touch(player)
		Payout.leaderstats(player)
		round.sync()
		Shop.pushAll()
		local label = if seconds >= 604800 then "+7 days" elseif seconds >= 86400 then "+1 day" else "+1 hour"
		return true, string.format("Skipped %s (Day %d)", label, Profile.daysSinceJoin(p, now))
	elseif action == "grantCoins" then
		local amount = tonumber(data.amount) or Config.Tester.GrantCoins
		Payout.give(player, amount, 0, "Tester grant")
		Shop.push(player)
		return true, string.format("+%d coins", amount)
	elseif action == "grantXp" then
		local amount = tonumber(data.amount) or Config.Tester.GrantXp
		Payout.give(player, 0, amount, "Tester grant")
		Shop.push(player)
		return true, string.format("+%d XP (Lv %d)", amount, p.level)
	elseif action == "grantSkin" then
		local id = tostring(data.id or "Aurora")
		p.skins[id] = (p.skins[id] or 0) + 1
		Data.touch(player)
		Shop.push(player)
		return true, "Granted skin: " .. id
	elseif action == "grantAllClasses" then
		for _, c in Config.Classes do
			p.classes[c.id] = true
		end
		Data.touch(player)
		Shop.push(player)
		return true, "All classes unlocked"
	elseif action == "readyCrate" then
		p.readyCrates += 1
		Data.touch(player)
		Shop.push(player)
		return true, "+1 ready crate"
	elseif action == "grantRareForm" then
		local a = Actors.forPlayer(player)
		Actors.dress(a, "Teapot", { roll = true, forceRare = true })
		Shop.push(player)
		return true, "Forced rare Golden Teapot roll!"
	elseif action == "triggerLightsOut" then
		if round.phase == "Hunt" then
			round.lightsOut = true
			if round.map then
				World.setLighting("dark")
				World.setRoomLights(round.map, false)
			end
			for _, a in Actors.list do
				if a.role == "hunter" and a.flashlight == nil then
					Actors.giveFlashlight(a)
				end
			end
			round.sync()
			Net.Notify:FireAllClients("announce", {
				text = "Lights out! Double pay. Mind the lantern.",
				color = Color3.fromRGB(255, 195, 80),
			})
			return true, "Lights Out active now!"
		end
		round.start(true)
		return true, "Started Lights Out round!"
	elseif action == "triggerRadar" then
		if round.phase ~= "Hunt" then
			return false, "Start a round first (Hunt phase)"
		end
		round.triggerRadarNow()
		return true, "Heartbeat Radar triggered (60s left)!"
	elseif action == "boo" then
		local a = Actors.forPlayer(player)
		local at = Actors.position(a)
		if round.phase ~= "Hunt" or a.role ~= "prop" or not at then
			return false, "Hide first, then wait for the hunt"
		end
		for _, h in Actors.list do
			if h.role == "hunter" and h.isBot then
				local room = World.roomOf(round.map, at)
				local middle = if room then round.map.rooms[room].center else at + Vector3.new(0, 0, 8)
				local dir = Vector3.new(middle.X - at.X, 0, middle.Z - at.Z)
				Bots.placeHunter(h, at + (if dir.Magnitude > 1 then dir.Unit else Vector3.zAxis) * 6)
				break
			end
		end
		round.openBoo(a, Actors.rt())
		return true, "His back is turned. Press E."
	elseif action == "startRound" then
		round.start(false)
		return true, "Started round on " .. (if round.map then round.map.name else "Willow")
	elseif action == "showPhoto" then
		local a = Actors.forPlayer(player)
		local metres = 0.4 + Random.new():NextInteger(0, 16) / 10
		local story = Ctx.Album.demo(a, metres, data.caught == true)
		Data.touch(player)
		Shop.push(player)
		Net.Notify:FireClient(player, "results", {
			winner = if data.caught then "hunter" else "props",
			won = data.caught ~= true,
			role = "prop",
			coins = 120,
			xp = 60,
			multiplier = 1,
			friends = 1,
			story = story,
			turn = true,
		})
		return true, string.format("Photo of the %s, %.1f m", tostring(story.kind), metres)
	elseif action == "endRound" then
		local winner = tostring(data.winner or "props")
		if round.phase == "Hunt" or round.phase == "Hide" then
			round.finish(winner)
			return true, "Round ended: " .. winner .. " win!"
		end
		return false, "No active round"
	elseif action == "spawnBot" then
		local role = tostring(data.role or "prop")
		local bot = Actors.newBot(role)
		local pos = if round.map
			then (if role == "hunter" then round.map.hunterSpawn else round.map.propSpawns[1])
			else World.hubSpawn + Vector3.new(6, 0, 6)
		if role == "hunter" then
			Bots.startHunter(bot, pos)
		else
			Bots.startProp(bot, pos)
		end
		round.sync()
		return true, "Spawned bot " .. role
	elseif action == "removeBot" then
		for i = #Actors.list, 1, -1 do
			if Actors.list[i].isBot then
				Actors.remove(Actors.list[i])
				round.sync()
				return true, "Removed a bot"
			end
		end
		return false, "No bots to remove"
	elseif action == "jumpStage" then
		local stage = tostring(data.stage or "day4")
		if stage == "rookie" then
			p.rounds = 0
			p.level = 1
			p.xp = 0
			p.firstJoin = Clock.now()
		elseif stage == "level5" then
			p.rounds = 6
			Payout.give(player, 500, 1200, "Jumped to Lv 5+")
		elseif stage == "day4" then
			p.firstJoin = Clock.now() - 4 * 86400
			p.rounds = 8
			p.coins += 600
			Payout.give(player, 0, 1200, "Day 4 unlocked: Warden & Moonlit Manor!")
		elseif stage == "endgame" then
			p.firstJoin = Clock.now() - 28 * 86400
			p.rounds = 60
			for _, c in Config.Classes do
				p.classes[c.id] = true
			end
			for _, s in Config.Skins do
				if s.value > 0 then
					p.skins[s.id] = (p.skins[s.id] or 0) + 1
				end
			end
			p.coins += 5000
			Payout.give(player, 0, 12000, "Day 28 endgame")
		end
		Data.touch(player)
		Payout.leaderstats(player)
		Shop.push(player)
		return true, "Jumped to stage: " .. stage
	elseif action == "setRoleNext" then
		local r = tostring(data.role or "Either")
		round.forcedRole[player] = string.lower(r)
		return true, "Next round role: " .. r
	elseif action == "simulateRejoin" then
		local beforeCoins = p.coins
		local beforeLevel = p.level
		local reloaded = Data.simulateRejoin(player)
		Payout.leaderstats(player)
		Shop.push(player)
		return true,
			string.format(
				"Rejoin OK: %d->%d coins, Lv %d->%d",
				beforeCoins,
				reloaded.coins,
				beforeLevel,
				reloaded.level
			)
	elseif action == "wipeProfile" then
		Data.wipe(player)
		Payout.leaderstats(player)
		Shop.push(player)
		return true, "Profile wiped to fresh Day 0"
	elseif action == "toggleModifier" then
		local name = tostring(data.name or "")
		if round.modifiers[name] == nil then
			return false, "Unknown modifier"
		end
		round.modifiers[name] = not round.modifiers[name]
		round.sync()
		Shop.pushAll()
		return true, string.format("%s: %s", name, if round.modifiers[name] then "ON" else "OFF")
	end

	return false, "Unknown tester action: " .. action
end

return Tester
