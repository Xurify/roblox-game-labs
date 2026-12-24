--!strict
-- Studio-only Tester Panel server actions: time skip, grants, world events,
-- bot controls, progression stage jumps and save/reset/rejoin simulation.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Calendar = require(ReplicatedStorage.Shared.Sim.Calendar)
local Economy = require(ReplicatedStorage.Shared.Sim.Economy)

local Bots = require(script.Parent.Bots)
local Builder = require(script.Parent.Builder)
local Climb = require(script.Parent.Climb)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Events = require(script.Parent.Events)
local Hangar = require(script.Parent.Hangar)
local Matches = require(script.Parent.Matches)
local Net = require(script.Parent.Net)
local Progression = require(script.Parent.Progression)
local Raids = require(script.Parent.Raids)
local Session = require(script.Parent.Session)

local Tester = {}

local function leaveCombat(player: Player)
	Hangar.leave(player)
	Climb.leave(player)
	Matches.leave(player)
	Raids.leave(player)
	Builder.leave(player)
end

function Tester.handle(player: Player, cmd: string, arg: any)
	if not RunService:IsStudio() then
		return
	end
	local now = Clock.now()
	local prof = Data.get(player)
	local st = Session.get(player)
	if prof == nil or st == nil then
		return
	end

	if cmd == "skip" then
		local secs = if type(arg) == "number" then math.clamp(arg, 60, 30 * 86400) else 3600
		Clock.skip(secs)
		local newNow = Clock.now()
		-- Accrue royalties for all players with published listings.
		for _, p in Players:GetPlayers() do
			local rentals, coins = Progression.accruePlayer(p, newNow)
			if rentals > 0 then
				Net.notify(
					p,
					"good",
					`Time skipped +{Calendar.fmt(secs)}: {rentals} bots rented your mech (+{coins} Coins)!`
				)
			end
		end
		Net.notify(
			player,
			"info",
			`Clock skipped +{Calendar.fmt(secs)} (Day {Calendar.dayNumber(prof.firstJoin, newNow)})`
		)
		Progression.syncAll(newNow)
	elseif cmd == "grant" then
		if arg == "scrap" then
			prof.scrap += 1000
			Net.notify(player, "good", "[Tester] +1000 Scrap")
		elseif arg == "coins" then
			prof.coins += 250
			Net.notify(player, "good", "[Tester] +250 Coins")
		elseif arg == "xp" then
			prof.xp += 500
			Net.notify(player, "good", "[Tester] +500 XP")
		elseif arg == "mutation" then
			Progression.forceMutationRoll(player, now)
			return
		end
		Data.markDirty(player)
		Progression.sync(player, now)
		Builder.refresh(player, now)
	elseif cmd == "event" then
		if arg == "storm" then
			Events.forceStorm(600)
		elseif arg == "rampage" then
			Events.forceRampage(600)
		elseif arg == "clear" then
			Events.clearForced()
			Net.notify(player, "info", "[Tester] Cleared forced events")
		end
		Progression.syncAll(Clock.now())
	elseif cmd == "bots" then
		if arg == "spawn" then
			Bots.spawnHubBots(3, now)
			Net.notify(player, "info", "[Tester] Spawned +3 Hub bots")
		elseif arg == "clear" then
			Bots.clearHubBots()
			Net.notify(player, "info", "[Tester] Cleared Hub bots")
		elseif arg == "dummies" then
			Bots.initDummies(now)
			Net.notify(player, "info", "[Tester] Respawned Test Range dummies")
		end
	elseif cmd == "autopsy" then
		if st.mode == "results" then
			Session.toHub(st)
		end
		Matches.settle(player, arg == "win", now)
	elseif cmd == "stage" then
		if arg == "rookie" then
			prof.xp = 0
			prof.cpuLevel = 0
			prof.matches = 0
			prof.firstJoin = now
			Net.notify(player, "info", "[Tester] Jumped to Stage 1: Fresh Rookie (Rank 1, Day 1)")
		elseif arg == "mid" then
			prof.xp = Economy.totalXpForRank(Config.Progression, 4)
			prof.cpuLevel = 4
			prof.scrap = math.max(prof.scrap, 1200)
			prof.coins = math.max(prof.coins, 180)
			prof.matches = math.max(prof.matches, 6)
			Net.notify(player, "good", "[Tester] Jumped to Rank 4 (Raids + Blueprint Publishing + Crawler Treads)")
		elseif arg == "lab" then
			prof.xp = math.max(prof.xp, Economy.totalXpForRank(Config.Progression, 4))
			prof.cpuLevel = math.max(prof.cpuLevel, 5)
			prof.firstJoin = now - 4 * 86400
			prof.scrap = math.max(prof.scrap, 1800)
			Net.notify(
				player,
				"big",
				"[Tester] Jumped to Day 4 Lab! Hover Pad, Walker Strut, Pulse Clock & Proximity Eye unlocked!"
			)
		elseif arg == "late" then
			prof.xp = Economy.totalXpForRank(Config.Progression, 8)
			prof.cpuLevel = 12
			prof.firstJoin = now - 14 * 86400
			prof.scrap = math.max(prof.scrap, 4000)
			prof.coins = math.max(prof.coins, 500)
			prof.matches = math.max(prof.matches, 25)
			prof.weekly.wins = Config.Events.WeeklyWinGoal
			Net.notify(player, "big", "[Tester] Jumped to Rank 8 Endgame (All blocks + Weekly claimable)!")
		end
		Data.markDirty(player)
		Progression.sync(player, now)
		Builder.refresh(player, now)
	elseif cmd == "climb" then
		if arg == "start" then
			leaveCombat(player)
			Climb.start(player)
		else
			Climb.jump(player, arg)
		end
	elseif cmd == "rejoin" then
		leaveCombat(player)
		Session.despawn(st)
		if arg == "wipe" then
			Data.wipe(player, now)
			st.useRental = false
			Progression.sync(player, now)
			Hangar.enter(player)
			Net.notify(player, "warn", "[Tester] Profile wiped — simulating brand-new first join!")
		else
			-- Save, release live copy, skip +8h, reload & run welcome-back settle!
			prof.matches = math.max(prof.matches, 1)
			Data.save(player, now)
			Data.release(player)
			Clock.skip(8 * 3600)
			local later = Clock.now()
			Progression.onJoin(player, later)
			Hangar.enter(player)
			Progression.sync(player, later)
			Net.notify(player, "good", "[Tester] Simulated Save → Leave → +8h Overnight → Rejoin!")
		end
	end
end

return Tester
