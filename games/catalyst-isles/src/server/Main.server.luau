--!strict
-- Server entry point: build the world, wire hooks, own the remotes and the heartbeat.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Arrival = require(script.Parent.Arrival)
local Clock = require(script.Parent.Clock)
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.World)
local Combat = require(script.Parent.Combat)
local Bots = require(script.Parent.Bots)
local Economy = require(script.Parent.Economy)
local Modes = require(script.Parent.Modes)
local Tester = require(script.Parent.Tester)

World.buildEnvironment()
World.buildHaven()
World.arena("battle", 1)
World.arena("ranked", 1)
World.arena("raid", 1)

Combat.hooks.onKO = function(victim, killerId, assists, now)
	Economy.onKO(victim, killerId, assists, now)
	Modes.onKO(victim, killerId, assists, now)
end
Combat.hooks.onReaction = function(sourceId, contributors, cross, reaction, now)
	Economy.onReaction(sourceId, contributors, cross, reaction, now)
	Modes.onReaction(contributors, reaction)
end
Combat.hooks.onHit = function(c, element, count)
	Economy.onHit(c, element, count)
end
Combat.hooks.spawnPoint = function(c)
	return Modes.spawnPoint(c)
end
Combat.hooks.onRespawn = function(c: Combat.Combatant)
	local player = c.player
	if player then
		Economy.mark(player)
	end
end
Combat.hooks.onOrb = function(c: Combat.Combatant, value: number)
	local player = c.player
	if player then
		Net.notify(player, `+{value} shards picked up (unbanked)`, "reward")
	end
end
-- In a match the rivals read a pour like any other telegraph; frozen ones cannot run from it.
Combat.hooks.onPour = function(c: Combat.Combatant, arena, pos: Vector3, radius: number, landsAt: number)
	if c.player and c.matchId then
		Bots.warn(arena, pos, radius, landsAt)
	end
end
Combat.hooks.onUrn = function(c, chain)
	Modes.onUrn(c, chain)
end
Economy.extra = Modes.extra

---------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------

local landed: { [Player]: boolean } = {}
local function onCharacter(player: Player, character: Model)
	local c = Combat.byPlayer[player]
	if not c then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not root or not root:IsA("BasePart") or not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.BreakJointsOnDeath = false
	Combat.attach(c, character, root, humanoid)
	Economy.applyLoadout(player)
	if not c.matchId then
		Modes.toWorld(c, os.clock())
		if not landed[player] then
			-- Nobody can touch a player during the opening; the first cast drops the ward.
			landed[player] = true
			c.shieldUntil = os.clock() + 600 -- behind a pre-roll ad for now; the real 45 s start when they can see
			Arrival.when(player, function()
				if c.shieldUntil > 0 then
					c.shieldUntil = os.clock() + 45
				end
			end)
		end
	else
		Combat.teleport(c, Modes.spawnPoint(c))
	end
	humanoid.Died:Connect(function()
		task.delay(2, function()
			if player.Parent then
				player:LoadCharacterAsync()
			end
		end)
	end)
end

local function onPlayerAdded(player: Player)
	local p = PlayerData.load(player)
	local c = Combat.create(`p:{player.UserId}`, player.DisplayName, "player", Config.Combat.PlayerHealth)
	c.player = player
	Combat.byPlayer[player] = c
	-- Sessions 1-5: bots hit softer (skill-cliff protection).
	c.takenScale = if p.sessions <= 1 then 0.35 elseif p.sessions <= 5 then 0.6 else 1
	Economy.sessionStart[player] = { at = os.clock(), renown = p.renown, shards = p.shards }
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player:LoadCharacterAsync()
	Economy.mark(player)
	if p.sessions == 1 then
		Net.announce(`{player.DisplayName} washed ashore on the Catalyst Isles!`, { 255, 220, 140 }, player)
	end
end

local function onPlayerRemoving(player: Player)
	local c = Combat.byPlayer[player]
	if c then
		Economy.bank(c, "leaving")
	end
	landed[player] = nil
	Modes.forget(player)
	Economy.forget(player)
	if c then
		Combat.remove(c)
	end
	PlayerData.release(player)
	Net.forget(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		pcall(PlayerData.save, player)
	end
end)

---------------------------------------------------------------------------
-- Remotes (intents only; the server validates rate, cooldown, distance and ownership)
---------------------------------------------------------------------------

Net.Cast.OnServerEvent:Connect(function(player: Player, slot: any, aim: any, lockId: any)
	if not Net.allow(player, "cast", 10, 10) then
		return
	end
	if type(slot) ~= "number" or typeof(aim) ~= "Vector3" then
		return
	end
	if lockId ~= nil and type(lockId) ~= "string" then
		return
	end
	local c = Combat.byPlayer[player]
	if not c or c.mode == "hub" then
		return
	end
	if aim.X ~= aim.X or aim.Y ~= aim.Y or aim.Z ~= aim.Z then
		return -- NaN guard
	end
	-- Slot 0 is both flasks at once: the Catalyst, once the dish between them is full.
	if slot == 0 then
		Combat.pour(c, aim, os.clock())
		return
	end
	Combat.cast(c, math.floor(slot), aim, lockId, os.clock())
end)

Net.Dash.OnServerEvent:Connect(function(player: Player, dir: any)
	if not Net.allow(player, "dash", 3, 2) or typeof(dir) ~= "Vector3" then
		return
	end
	local c = Combat.byPlayer[player]
	if c and dir.Magnitude > 0.01 and dir.Magnitude < 2 then
		Combat.dash(c, dir, os.clock())
	end
end)

local HAVEN_ONLY = { merchant = true, forge_start = true, forge_collect = true, exchange = true, sell = true }

Net.Request.OnServerEvent:Connect(function(player: Player, kind: any, args: any)
	if type(kind) ~= "string" or not Net.allow(player, "request", 6, 10) then
		return
	end
	local a: { [string]: any } = if type(args) == "table" then args else {}
	local c = Combat.byPlayer[player]
	if HAVEN_ONLY[kind] and c and c.matchId then
		Net.notify(player, "Finish your match first.", "warn")
		return
	end
	local now = os.clock()
	if not Modes.request(player, kind, a, now) then
		Economy.request(player, kind, a)
	end
end)

Net.Tester.OnServerEvent:Connect(function(player: Player, action: any, arg: any)
	if not RunService:IsStudio() or type(action) ~= "string" or not Net.allow(player, "tester", 6, 6) then
		return
	end
	Tester.handle(player, action, arg, os.clock())
end)

---------------------------------------------------------------------------
-- Heartbeat
---------------------------------------------------------------------------

local nextFallCheck = 0
local nextRefresh = 0
local nextSave = os.clock() + 120

RunService.Heartbeat:Connect(function(dt: number)
	local now = os.clock()
	Combat.tick(now, dt)
	Bots.step(now, dt)
	Modes.tick(now)
	if now >= nextFallCheck then
		nextFallCheck = now + 0.5
		for _, c in Combat.byPlayer do
			local pos = Combat.pos(c)
			if pos and pos.Y < -30 then
				Combat.teleport(c, Modes.spawnPoint(c))
			end
		end
	end
	if now >= nextRefresh then
		nextRefresh = now + 5
		for player in Combat.byPlayer do
			Economy.mark(player)
		end
	end
	if now >= nextSave then
		nextSave = now + 120
		for _, player in Players:GetPlayers() do
			task.spawn(PlayerData.save, player)
		end
	end
	Economy.flush(now)
end)

print(`[{Config.Title}] server ready {Config.Build}`)
print(`[{Config.Title}] clock {Clock.now()}, store: {if PlayerData.usingDataStore then "DataStore" else "memory"}`)
