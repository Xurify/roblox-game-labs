--!strict
-- Server entry point: build world, bind late references, wire validated remotes
-- and step round, actors, combat and bots.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Actors = require(script.Parent.Actors)
local Combat = require(script.Parent.Combat)
local Abilities = require(script.Parent.Abilities)
local Album = require(script.Parent.Album)
local Bots = require(script.Parent.Bots)
local Payout = require(script.Parent.Payout)
local Round = require(script.Parent.Round)
local Shop = require(script.Parent.Shop)
local Tester = require(script.Parent.Tester)
local World = require(script.Parent.World.World)

local Config = Deps.Config
local Net = Deps.Net
local Profile = Deps.Profile

-- Fill late-bound context so modules call each other with zero require cycles.
Ctx.Actors = Actors
Ctx.Combat = Combat
Ctx.Abilities = Abilities
Ctx.Album = Album
Ctx.Bots = Bots
Ctx.Payout = Payout
Ctx.Round = Round
Ctx.Shop = Shop

World.build()
Data.onChanged = function(player: Player)
	Shop.push(player)
end
Data.start()
Round.sync()

-- Rate limiting per player for RemoteEvents
local lastIntentAt: { [Player]: number } = {}

local function allowIntent(player: Player): boolean
	local now = os.clock()
	local prev = lastIntentAt[player] or 0
	if now - prev < 0.08 then
		return false
	end
	lastIntentAt[player] = now
	return true
end

-- One line for somebody who has been here before. The client asks for it when the curtain is open.
local welcomes: { [Player]: { coins: number, hatched: number } } = {}

local function onPlayerAdded(player: Player)
	local p = Data.load(player)
	local streakCoins = Profile.login(Config, p, Clock.now())
	local hatched = Profile.collectCrates(Config, p, Clock.now())
	if streakCoins > 0 or hatched > 0 then
		Data.touch(player)
	end
	welcomes[player] = { coins = streakCoins, hatched = hatched }
	local a = Actors.forPlayer(player)
	Payout.leaderstats(player)

	player.CharacterAdded:Connect(function(char)
		task.defer(function()
			local root = char:WaitForChild("HumanoidRootPart", 5)
			if root and root:IsA("BasePart") then
				if Round.phase == "Lobby" or a.role == "none" then
					char:PivotTo(CFrame.new(World.hubSpawn + Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.pi, 0))
				end
			end
		end)
	end)

	task.delay(0.8, function()
		if player.Parent then
			Shop.push(player)
			Round.sync()
		end
	end)
end

for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerAdded:Connect(onPlayerAdded)

Players.PlayerRemoving:Connect(function(player)
	lastIntentAt[player] = nil
	Round.forcedRole[player] = nil
	Round.left(player)
	welcomes[player] = nil
end)

-- Validated client intents (server is authoritative on range/cooldown/role/state)
Net.Intent.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
	if type(action) ~= "string" then
		return
	end
	if not allowIntent(player) then
		return
	end
	local a = Actors.forPlayer(player)
	local data = if type(payload) == "table" then payload else {}

	if action == "curtain" then
		Round.curtainUp(player)
		local w = welcomes[player]
		welcomes[player] = nil
		if w then
			Payout.welcome(player, w.coins, w.hatched)
		end
	elseif action == "disguise" then
		Round.disguise(a, data.target)
	elseif action == "lock" then
		Round.toggleLock(a, data.on)
	elseif action == "ability" then
		Abilities.use(a)
	elseif action == "tag" then
		Combat.tag(a, data.target)
	elseif action == "interact" then
		Round.interact(a)
	elseif action == "taunt" then
		Round.taunt(a)
	elseif action == "pinch" then
		Round.pinch(a)
	elseif action == "boo" then
		Round.boo(a)
	elseif action == "shift" then
		Round.shift(a)
	elseif action == "rattle" then
		Round.rattle(a)
	elseif action == "ready" then
		Round.ready(player, data.kind, data.hunter == true)
	elseif action == "cancelChannel" then
		Round.cancelChannel(a)
	end
end)

Net.Request.OnServerInvoke = function(player: Player, action: any, payload: any): { [string]: any }
	if type(action) ~= "string" then
		return { ok = false, message = "Invalid action" }
	end
	local ok, message, state = Shop.handle(player, tostring(action), payload)
	return { ok = ok, message = message, state = state }
end

Net.Tester.OnServerInvoke = function(player: Player, action: any, payload: any): { [string]: any }
	if not RunService:IsStudio() then
		return { ok = false, message = "Studio only" }
	end
	if type(action) ~= "string" then
		return { ok = false, message = "Invalid action" }
	end
	local ok, message = Tester.handle(player, tostring(action), payload)
	return { ok = ok, message = message }
end

RunService.Heartbeat:Connect(function(dt: number)
	local clamped = math.min(dt, 0.1)
	Actors.step(clamped)
	Combat.step(clamped)
	Bots.step(clamped)
	Round.step(clamped)
end)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
