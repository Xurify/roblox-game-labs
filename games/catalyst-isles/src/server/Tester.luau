--!strict
-- Studio-only Tester Panel backend. Every retention hook can be triggered from here in minutes.
-- The remote is ignored outside Studio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local Clock = require(script.Parent.Clock)
local OneSpark = require(script.Parent.OneSpark)
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Combat = require(script.Parent.Combat)
local Economy = require(script.Parent.Economy)
local Modes = require(script.Parent.Modes)

local SimCfg: any = Config

local Tester = {}

local function markAll()
	for player in Combat.byPlayer do
		Economy.mark(player)
	end
end

local function skip(player: Player, seconds: number, label: string)
	Clock.skip(seconds)
	local p = PlayerData.get(player)
	local day = if p then Progression.accountDay(p.firstJoin, Clock.now()) else 0
	Net.notify(
		player,
		`Time skipped {label}. Account day {day}. Merchant, forge and bosses follow the new clock.`,
		"tester"
	)
	markAll()
end

local function setRenown(player: Player, index: number)
	local p = PlayerData.get(player)
	if not p then
		return
	end
	p.renown = Progression.threshold(SimCfg, index)
	Net.notify(player, `Jumped to {Progression.islandName(SimCfg, index)} ({p.renown} renown).`, "tester")
	Economy.applyLoadout(player)
end

-- Leave and rejoin: save, unload the live profile, reload it from the store.
local function rejoin(player: Player, now: number)
	local c = Combat.byPlayer[player]
	if c then
		Economy.bank(c, "leaving")
	end
	Modes.leave(player, now)
	PlayerData.release(player)
	PlayerData.load(player)
	Economy.sessionStart[player] = { at = now, renown = 0, shards = 0 }
	Economy.applyLoadout(player)
	local p = PlayerData.get(player)
	Net.notify(
		player,
		`Saved, unloaded and reloaded your profile (session {if p then p.sessions else 0}). Store: {if PlayerData.usingDataStore
			then "DataStore"
			else "in-memory fallback"}.`,
		"tester"
	)
end

local function wipe(player: Player, now: number)
	Modes.leave(player, now)
	PlayerData.reset(player)
	Modes.restartLesson(player)
	local c = Combat.byPlayer[player]
	if c then
		c.unbanked = 0
		Modes.toWorld(c, now)
	end
	Economy.applyLoadout(player)
	Net.notify(player, "Profile wiped: you are a brand-new player again.", "tester")
end

function Tester.handle(player: Player, action: string, arg: any, now: number)
	if not RunService:IsStudio() then
		return
	end
	local p = PlayerData.get(player)
	if not p then
		return
	end
	local n = tonumber(arg) or 1
	if action == "skip_hour" then
		skip(player, 3600, "+1 hour")
	elseif action == "skip_2h" then
		skip(player, 7200, "+2 hours")
	elseif action == "skip_day" then
		skip(player, 86400, "+1 day")
	elseif action == "skip_week" then
		skip(player, 7 * 86400, "+7 days")
	elseif action == "shards" then
		p.shards += 1000
		Net.notify(player, "+1000 shards", "tester")
	elseif action == "renown" then
		p.renown += 300
		Economy.grant(player, { renown = 1 }, nil)
		Net.notify(player, "+300 renown", "tester")
	elseif action == "relic" then
		Economy.giveRelic(player, p, Economy.rollRelic(p), "Tester")
	elseif action == "mythic" then
		Economy.giveRelic(player, p, "catalyst_core", "Tester")
	elseif action == "xp" then
		for _, e in p.loadout do
			p.gauntlets[e].xp += 500
		end
		Net.notify(player, "+500 mastery XP on equipped gauntlets", "tester")
	elseif action == "all_gauntlets" then
		for _, e in Config.GauntletOrder do
			p.gauntlets[e].owned = true
		end
		Net.notify(player, "All six gauntlets unlocked.", "tester")
		Economy.applyLoadout(player)
	elseif action == "mutation" then
		local e = p.loadout[1]
		Economy.rollMutation(player, p, e, true)
		Economy.applyLoadout(player)
	elseif action == "stage" then
		setRenown(player, math.clamp(math.floor(n), 1, #Config.Islands + 3))
	elseif action == "day4" then
		p.firstJoin = Clock.now() - (Config.Awakening.UnlockDay - 1) * 86400 - 60
		if Progression.islandIndex(SimCfg, p.renown) < Config.Awakening.MinIsland then
			p.renown = Progression.threshold(SimCfg, Config.Awakening.MinIsland)
		end
		Net.notify(player, "Account set to day 4 at Stormspire: the Awakening trial is open.", "tester")
	elseif action == "awaken" then
		p.awakened = true
		Net.notify(player, "Awakened: third gauntlet slot open.", "tester")
		Economy.applyLoadout(player)
	elseif action == "forge_ready" then
		for i in p.forge do
			p.forge[i] = Clock.now() - 1
		end
		Net.notify(player, "All infusions finished.", "tester")
	elseif action == "weekly_reset" then
		p.weeklyClaimed = -1
		Net.notify(player, "Weekly cache can be claimed again.", "tester")
	elseif action == "weather" then
		Modes.endWeather(now)
		Modes.startWeather(math.clamp(math.floor(n), 1, #Config.WeatherBosses), now)
	elseif action == "weather_end" then
		Modes.endWeather(now)
	elseif action == "raid" then
		Modes.forceRaid(player, math.floor(n), now)
	elseif action == "trial" then
		Modes.forceTrial(player, now)
	elseif action == "ranked" then
		Modes.forceRanked(player, math.floor(n), now)
	elseif action == "bots_add" then
		Modes.extraBots = math.min(Modes.extraBots + 2, 8)
		Net.notify(player, `Extra FFA bots: {Modes.extraBots}`, "tester")
	elseif action == "bots_remove" then
		Modes.removeExtraBots()
		Net.notify(player, "Bots cleared (base fill returns in a moment).", "tester")
	elseif action == "coplay" then
		Economy.forceCoplay = not Economy.forceCoplay
		Net.notify(player, `Co-play bonus forced: {Economy.forceCoplay}`, "tester")
		markAll()
	elseif action == "spark_open" or action == "spark_skip" or action == "spark_old" then
		if action == "spark_skip" then
			OneSpark.skip(player, 5)
		elseif action == "spark_old" then
			-- A save from the time of one court a day: 11 urns, 14 days. None of it may show up as a best.
			p.spark = { day = 20809, tries = 3, best = 11, lastDay = 20808, lastBest = 9, courts = 14, solved = 2 }
		end
		local c = Combat.byPlayer[player]
		if c and not c.matchId then
			Combat.teleport(c, OneSpark.Door, -Vector3.zAxis)
		end
		Economy.mark(player)
	elseif action == "rejoin" then
		rejoin(player, now)
	elseif action == "wipe" then
		wipe(player, now)
	elseif action == "heal" then
		local c = Combat.byPlayer[player]
		if c then
			c.hp = c.maxHp
			Combat.refresh(c)
		end
	elseif action == "catalyst" then
		local c = Combat.byPlayer[player]
		if c then
			c.charge = Config.Catalyst.Need
			Combat.refresh(c)
		end
	elseif action == "announce" then
		Net.announce(`{player.DisplayName} rolled a VOID-FORGED test gauntlet! (tester)`, { 90, 40, 160 })
	end
	Economy.mark(player)
end

return Tester
