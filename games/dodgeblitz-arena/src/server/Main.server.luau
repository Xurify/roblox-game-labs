--!strict
-- Server entry point: builds the world, wires remotes, connects players and runs the main loop.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any

local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)
local WorldClock = require(script.Parent.WorldClock)
local Arena = require(script.Parent.Arena)
local Fighters = require(script.Parent.Fighters)
local Balls = require(script.Parent.Balls)
local Bots = require(script.Parent.Bots)
local Meta = require(script.Parent.Meta)
local Match = require(script.Parent.Match)
local Tester = require(script.Parent.Tester)

local F = Config.Fighter

Arena.build()
WorldClock.tick(true)
Bots.ensure(5, "rookie")

Ctx.hooks.prompt = function(player: Player, stallId: string)
	Net.hud(player, "openMenu", { tab = stallId })
end

-- Client gameplay intents (authoritative validation on server).
Net.Action.OnServerEvent:Connect(function(player: Player, kind: any, data: any)
	if type(kind) ~= "string" then
		return
	end
	if kind == "ready" then
		Match.ready(player) -- may arrive before the character does
		return
	elseif kind == "next" then
		if Net.allow(player, "next", 2, 3) then
			Match.pressNext(player)
		end
		return
	end
	local f = Fighters.byPlayer(player)
	if not f or Ctx.frozen then
		return
	end
	local d = if type(data) == "table" then data else {}
	if kind == "throw" then
		if not Net.allow(player, "throw", 5, 6) then
			return
		end
		local dir = if typeof(d.dir) == "Vector3" then d.dir else nil
		local target = if type(d.targetId) == "string" then Ctx.fighters[d.targetId] else nil
		local ok = Balls.throw(f, {
			dir = dir,
			target = target,
			style = if type(d.style) == "string" then d.style else "straight",
			charge = tonumber(d.charge) or 0,
			pass = d.pass == true,
		})
		if not ok and d.pass == true then
			-- Pass button with no teammate target falls back to nearest teammate.
			for _, o in Ctx.fighters do
				if o ~= f and o.team == f.team and o.inMatch and not o.ko and not o.curled then
					Balls.throw(f, { target = o, pass = true })
					break
				end
			end
		end
	elseif kind == "catch" then
		if not Net.allow(player, "catch", 6, 6) then
			return
		end
		local now = Ctx.now()
		local rtt = Net.rtt(player)
		local claimed = if type(d.at) == "number" then d.at else nil
		local estimated = Ctx.Sim.Catch.estimatePress(Config.Catch, claimed, now, rtt)
		local ok = Balls.press(f, estimated)
		if ok then
			Net.fx(player, "catchAck", { at = estimated })
		end
	elseif kind == "fake" then
		if not Net.allow(player, "fake", 4, 4) then
			return
		end
		Balls.fake(f, if type(d.targetId) == "string" then Ctx.fighters[d.targetId] else nil)
	elseif kind == "dash" then
		if not Net.allow(player, "dash", 4, 4) then
			return
		end
		local now = Ctx.now()
		local cd = if f.perk == "phantom" then F.DashCooldown * 0.7 else F.DashCooldown
		if f.ko or f.carriedBy or now - f.lastDash < cd or now < f.cagedUntil then
			return
		end
		f.lastDash = now
		f.iframesUntil = now + F.DashIFrames
		Net.fxAll("dash", { id = f.id })
	elseif kind == "curl" then
		if not Net.allow(player, "curl", 2, 3) then
			return
		end
		if f.curled then
			Fighters.uncurl(f, nil)
		else
			Fighters.curl(f)
		end
	end
end)

Net.Meta.OnServerEvent:Connect(Meta.onAction)
Net.Tester.OnServerEvent:Connect(Tester.onAction)

local function setupPlayer(player: Player)
	Meta.load(player)
	player.CharacterAdded:Connect(function(char)
		local f = Fighters.attachPlayer(player, char)
		if f then
			Meta.applyCosmetics(player)
			Match.playerJoined(f)
			-- the engine moves a fresh character to its own spawn point just after this event
			task.delay(0.15, function()
				if f.model.Parent and Fighters.byPlayer(player) == f then
					Match.settle(f)
				end
			end)
		end
	end)
	if player.Character then
		local f = Fighters.attachPlayer(player, player.Character)
		if f then
			Meta.applyCosmetics(player)
			Match.playerJoined(f)
		end
	end
end

Players.PlayerAdded:Connect(setupPlayer)
for _, pl in Players:GetPlayers() do
	task.spawn(setupPlayer, pl)
end

Players.PlayerRemoving:Connect(function(player: Player)
	local f = Fighters.byPlayer(player)
	if f then
		Fighters.remove(f)
	end
	Meta.unload(player)
	Match.isReady[player] = nil
	Match.left(player)
end)

game:BindToClose(function()
	for _, pl in Players:GetPlayers() do
		Meta.save(pl)
	end
end)

local clockAccum = 0
RunService.Heartbeat:Connect(function(dt)
	local stepDt = math.min(dt, 0.1)
	local now = Ctx.now()
	clockAccum += stepDt
	if clockAccum >= 1 then
		clockAccum = 0
		WorldClock.tick(false)
	end
	Arena.step(now)
	Fighters.step(now)
	Balls.step(now, stepDt)
	Bots.step(now)
	Match.step(stepDt)
end)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
