--!strict
-- Studio-only Tester Panel backend. Disabled outside Roblox Studio.
local RunService = game:GetService("RunService")

local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)
local WorldClock = require(script.Parent.WorldClock)
local Fighters = require(script.Parent.Fighters)
local Balls = require(script.Parent.Balls)
local Bots = require(script.Parent.Bots)
local Meta = require(script.Parent.Meta)
local Match = require(script.Parent.Match)
local Rivals = require(script.Parent.Rivals)

local Config = Ctx.Config
local Economy = Ctx.Sim.Economy
local Profile = Ctx.Sim.Profile
local Progression = Ctx.Sim.Progression

local Tester = {}

function Tester.onAction(player: Player, cmd: any, data: any)
	if not RunService:IsStudio() then
		return
	end
	if type(cmd) ~= "string" then
		return
	end
	local d = if type(data) == "table" then data else {}
	local p = Meta.get(player)
	if cmd == "skip" then
		local sec = tonumber(d.seconds) or 3600
		WorldClock.skip(sec)
		Net.toast(player, `Clock +{math.floor(sec / 3600)}h`, "info")
		Meta.syncAll()
	elseif cmd == "grantSparks" then
		local amt = tonumber(d.amount) or 500
		p.sparks += amt
		Net.toast(player, `+{amt} Sparks`, "good")
		Meta.sync(player)
	elseif cmd == "grantXp" then
		local amt = tonumber(d.amount) or 500
		p.xp += amt
		local lv = Progression.level(Config, p.xp).level
		for _, u in Config.Unlocks do
			if lv >= u.level and u.kind == "item" and u.id then
				p.owned[u.id] = true
			end
		end
		Net.toast(player, `+{amt} XP (Lv {lv})`, "good")
		Meta.applyCosmetics(player)
		Meta.sync(player)
	elseif cmd == "grantAllItems" then
		for _, it in Config.Catalog do
			p.owned[it.id] = true
		end
		Net.toast(player, "Granted all catalog cosmetics", "good")
		Meta.sync(player)
	elseif cmd == "grantBox" then
		local tier = d.tier or "rare"
		local ok = Profile.grantBox(p, Config, Economy, tier, WorldClock.now())
		Net.toast(player, if ok then `Granted {tier} lockbox` else "Box slots full (+Sparks)", "good")
		Meta.sync(player)
	elseif cmd == "grantMutation" then
		local ball = Config.SpecialKinds[Ctx.random:NextInteger(1, #Config.SpecialKinds)]
		local mut = Config.Mutations[Ctx.random:NextInteger(1, #Config.Mutations)].id
		Meta.claimMutation(player, ball, mut)
	elseif cmd == "spawnMutation" then
		local mut = Config.Mutations[Ctx.random:NextInteger(1, #Config.Mutations)].id
		local b = Balls.spawnSpecial(nil, mut)
		Net.toast(player, if b then `Spawned {mut} {b.kind}` else "Start a round first", "info")
	elseif cmd == "event" then
		local kind = if d.kind == "" or d.kind == "none" then nil else d.kind
		WorldClock.force(kind)
		Net.toast(player, if kind then `Event forced: {kind}` else "Event cleared", "info")
		Meta.syncAll()
	elseif cmd == "addBot" then
		local b = Fighters.addBot(nil, d.skill or "regular")
		Meta.applyBotLook(b, Bots.count())
		if Ctx.arena and Match.phase == "live" then
			b.inMatch = true
			Fighters.setTeam(b, if Ctx.rand() < 0.5 then "A" else "B", Bots.count())
			Fighters.spawnAt(b, Ctx.arena.center + Vector3.new(0, 4, 0), Ctx.arena.center, 1)
		end
		Net.toast(player, `Spawned bot {b.name}`, "info")
	elseif cmd == "removeBot" then
		local ok = Bots.removeOne()
		Net.toast(player, if ok then "Removed 1 bot" else "No bots to remove", "info")
	elseif cmd == "stage" then
		local s = d.stage
		if s == "rookie" then
			p.roundsPlayed = 0
			p.xp = 0
			p.firstSeen = WorldClock.now()
			p.ranked = false
			Net.toast(player, "Stage: Rookie (Round 1, Neon Yard)", "info")
		elseif s == "day4" then
			p.firstSeen = WorldClock.now() - 4 * 86400
			p.xp = math.max(p.xp, Progression.xpForLevel(Config, 6))
			p.roundsPlayed = math.max(p.roundsPlayed, Config.RookieRounds)
			Net.toast(player, "Stage: Day 4 (Ranked unlocked)", "good")
		elseif s == "day5" then
			p.firstSeen = WorldClock.now() - 5 * 86400
			p.xp = math.max(p.xp, Progression.xpForLevel(Config, 8))
			p.roundsPlayed = math.max(p.roundsPlayed, Config.RookieRounds)
			Net.toast(player, "Stage: Day 5 (Skyway unlocked)", "good")
		elseif s == "level15" then
			p.xp = Progression.xpForLevel(Config, 15)
			p.roundsPlayed = math.max(p.roundsPlayed, 20)
			for _, u in Config.Unlocks do
				if u.level <= 15 and u.kind == "item" and u.id then
					p.owned[u.id] = true
				end
			end
			Net.toast(player, "Stage: Level 15 (all perks unlocked)", "good")
		elseif s == "prestige" then
			p.xp = Progression.xpForLevel(Config, 31)
			p.roundsPlayed = math.max(p.roundsPlayed, 80)
			Net.toast(player, "Stage: Prestige Star I (Lv 31)", "good")
		end
		Meta.applyCosmetics(player)
		Meta.sync(player)
	elseif cmd == "round" then
		Match.forceStart(d.mode, d.arena, d.warmup == true)
	elseif cmd == "endRound" then
		Match.callIt()
	elseif cmd == "rally" then
		-- a ball that has already come back a few times, ready to be thrown straight away
		local f = Fighters.byPlayer(player)
		if f and f.inMatch then
			if not f.holding then
				Balls.give(f, "standard")
			end
			local b = f.holding
			if b then
				b.rally = math.clamp(tonumber(d.n) or 4, 1, 12)
				b.caughtAt = Ctx.now() + 3
			end
		end
	elseif cmd == "loop" then
		-- a whole results poster at once: who got you, how the feud stands, and who won
		local f = Fighters.byPlayer(player)
		if not f or Match.phase ~= "live" or not f.inMatch then
			Match.forceStart("3v3", "yard", false)
			f = Fighters.byPlayer(player)
		end
		local rival: Ctx.Fighter? = nil
		for _, o in Ctx.fighters do
			if f and o.isBot and o.inMatch and o.team ~= f.team then
				rival = o
				break
			end
		end
		if f and rival then
			for _ = 1, math.clamp(tonumber(d.got) or 0, 0, 9) do
				Rivals.onKo(f, rival, false)
			end
			for _ = 1, math.clamp(tonumber(d.gave) or 0, 0, 9) do
				Rivals.onKo(rival, f, false)
			end
			if d.me then
				local fd = Ctx.Sim.Feud.new(Rivals.keyOf(rival), rival.name)
				fd.me, fd.them = math.clamp(tonumber(d.me) or 0, 0, 2), math.clamp(tonumber(d.them) or 0, 0, 2)
				p.feud = fd
			end
			Match.callIt(if d.won == true then f.team else rival.team)
		end
	elseif cmd == "winStreak" then
		p.winStreak = (p.winStreak or 0) + 1
		Meta.applyCosmetics(player)
		Meta.sync(player)
		Net.toast(player, `Win streak: {p.winStreak}`, "good")
	elseif cmd == "rejoin" then
		Meta.simulateRejoin(player)
	end
end

return Tester
