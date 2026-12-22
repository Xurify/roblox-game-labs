--!strict
-- Studio-only Tester Panel backend. Every retention hook can be reached in minutes:
-- time skips, grants, world events, bots, progression stages and simulated rejoin.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Progression = require(Shared.Sim.Progression)
local Ctx = require(script.Parent.Ctx)

local Tester = {}

-- Progression stages the panel can jump to: level and account day.
Tester.Stages = {
	{ id = "fresh", label = "New player", level = 1, day = 1 },
	{ id = "lv5", label = "Lv 5 (Gate II soon)", level = 5, day = 2 },
	{ id = "day4", label = "Day 4 layer", level = 10, day = 4 },
	{ id = "day6", label = "Day 6 (Tempest)", level = 16, day = 6 },
	{ id = "veteran", label = "Veteran day 14", level = 30, day = 14 },
	{ id = "endgame", label = "Day 28 endgame", level = 40, day = 28 },
}

local function setStage(player: Player, id: string)
	local stage
	for _, s in Tester.Stages do
		if s.id == id then
			stage = s
		end
	end
	if not stage then
		return
	end
	if stage.id == "fresh" then
		Ctx.Store.reset(player)
	else
		local d = Ctx.Store.get(player)
		if not d then
			return
		end
		d.xp = Progression.xpForLevel(stage.level, Config)
		d.firstJoin = Ctx.Store.now() - (stage.day - 1) * 86400 - 60
		d.tutorial = math.max(d.tutorial, 3)
		d.scrap = math.max(d.scrap, 200 * stage.level)
		if stage.day >= 4 then
			d.materials.magmasteel = true
		end
	end
	Ctx.Weapons.equipPlayer(player)
	Ctx.Store.markDirty(player)
	Ctx.Net.toast(player, "Tester: Stage: " .. stage.label, "info")
end

local function grantItems(player: Player)
	local d = Ctx.Store.get(player)
	if not d then
		return
	end
	for id in Config.Ores do
		d.ores[id] = (d.ores[id] or 0) + 3
	end
	d.catalysts += 3
	for _, id in Config.MaterialOrder do
		d.materials[id] = true
	end
	for id in Config.Skins do
		d.skins[id] = true
	end
	Ctx.Weapons.equipPlayer(player)
	Ctx.Net.toast(player, "Tester: +3 of each ore, +3 catalysts, all materials and skins", "good")
	Ctx.Store.markDirty(player)
end

local function royaltyTick(player: Player)
	local d = Ctx.Store.get(player)
	if not d then
		return
	end
	if #d.published == 0 then
		-- Publish the equipped blueprint for free so the royalty loop can be seen.
		d.scrap += Config.Royalty.PublishCost
		Ctx.Systems.publishFor(player, d.equipped)
	end
	for _ = 1, 3 do
		Ctx.Systems.botRentTick()
	end
end

local function rejoin(player: Player)
	-- Save, drop the in-memory profile, then load it back as a fresh join would.
	Ctx.Arenas.leave(player)
	Ctx.Store.release(player)
	task.wait(0.2)
	Ctx.Store.load(player)
	Ctx.Weapons.equipPlayer(player)
	Ctx.Net.toast(player, "Tester: Rejoined: profile saved, cleared and loaded", "good")
end

local handlers: { [string]: (Player, any) -> () } = {
	skip = function(player, p)
		local secs = tonumber(p and p.secs) or 3600
		Ctx.Store.skip(math.clamp(secs, 60, 30 * 86400))
		Ctx.Net.toast(player, string.format("Tester: +%.1f h", secs / 3600), "info")
	end,
	scrap = function(player, p)
		Ctx.Store.addScrap(player, math.clamp(tonumber(p and p.n) or 500, 1, 100000))
	end,
	xp = function(player, p)
		Ctx.Store.addXp(player, math.clamp(tonumber(p and p.n) or 500, 1, 1000000))
	end,
	items = grantItems,
	bell = function(player, p)
		Ctx.Bell.demo(player, tonumber(p and p.q) or 0.8)
	end,
	away = function(player, _p)
		local d = Ctx.Store.get(player)
		if d then
			if #d.published == 0 then
				Ctx.Systems.publishFor(player, d.equipped)
			end
			Ctx.Store.skip(8 * 3600)
		end
	end,
	fever = function()
		Ctx.Systems.force("fever", 600)
	end,
	meteor = function()
		Ctx.Systems.force("meteor", 300)
	end,
	merchant = function(player)
		Ctx.Systems.merchantShift += 1
		Ctx.Net.toast(player, "Tester: Merchant rotated", "info")
		for _, p in Players:GetPlayers() do
			Ctx.Store.markDirty(p)
		end
	end,
	week = function(player)
		Ctx.weekShift = (Ctx.weekShift or 0) + 1
		Ctx.Weapons.equipPlayer(player)
		Ctx.Net.toast(player, "Tester: Next weekly modifier", "info")
		for _, p in Players:GetPlayers() do
			Ctx.Store.markDirty(p)
		end
	end,
	royalty = royaltyTick,
	smelt = function(player)
		local d = Ctx.Store.get(player)
		if d and d.smelt then
			d.smelt.doneAt = Ctx.Store.now()
		else
			Ctx.Net.toast(player, "Tester: Nothing smelting. Grant items, then smelt at the Smelter.", "info")
		end
	end,
	pity = function(player)
		local d = Ctx.Store.get(player)
		if d then
			d.pity = Config.Temper.PityRolls - 1
			Ctx.Net.toast(player, "Tester: Next temper is a guaranteed rare", "info")
			Ctx.Store.markDirty(player)
		end
	end,
	bots = function(player, p)
		Ctx.Arenas.spawnBots(math.clamp(tonumber(p and p.n) or 2, 1, 6), player)
	end,
	unbots = function(player)
		local n = Ctx.Arenas.removeBots()
		Ctx.Net.toast(player, string.format("Tester: Removed %d bots", n), "info")
	end,
	wave = function(player)
		Ctx.Arenas.skipWave(player)
	end,
	ko = function(player)
		Ctx.Arenas.knockout(player)
	end,
	bout = function(player, p)
		Ctx.Arenas.bout(player, p ~= nil and p.win == true)
	end,
	stage = function(player, p)
		if p and type(p.id) == "string" then
			setStage(player, p.id)
		end
	end,
	save = function(player)
		Ctx.Store.save(player)
		Ctx.Net.toast(player, "Tester: Saved", "good")
	end,
	reset = function(player)
		Ctx.Store.reset(player)
		Ctx.Weapons.equipPlayer(player)
		Ctx.Net.toast(player, "Tester: Profile reset (not saved)", "info")
	end,
	load = function(player)
		task.spawn(rejoin, player)
	end,
}

function Tester.start()
	if not RunService:IsStudio() then
		return
	end
	for name, fn in handlers do
		Ctx.Net.on("t." .. name, function(player, payload)
			fn(player, if type(payload) == "table" then payload else nil)
		end)
	end
end

return Tester
