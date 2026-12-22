--!strict
-- Server entry point: wire systems, build Driftport & sectors, connect remotes, run main loop.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Systems = script.Parent.Systems
local Ctx = require(Systems.Ctx)
local Data = require(Systems.Data)
local World = require(Systems.World)
local Ships = require(Systems.Ships)
local Figures = require(Systems.Figures)
local Combat = require(Systems.Combat)
local Voyages = require(Systems.Voyages)
local Events = require(Systems.Events)
local Market = require(Systems.Market)
local Tester = require(Systems.Tester)

-- Wire sibling references into Ctx so there are no require cycles.
Ctx.World = World
Ctx.Ships = Ships
Ctx.Figures = Figures
Ctx.Combat = Combat
Ctx.Voyages = Voyages
Ctx.Events = Events
Ctx.Market = Market
Ctx.Tester = Tester

Data.init()
World.init()
Market.init()
Voyages.spawnHubFolk()

Ships.onHelm = function(player: Player, ship: any)
	local s = Data.get(player)
	if s then
		s.helm = ship
		s.aboard = ship
		Ctx.toast(player, "The wheel is yours, captain", "info")
	end
end

local function onPlayerAdded(player: Player)
	Data.open(player)
	Market.onJoin(player)
	Voyages.spawnPlayerShip(player)
	player.CharacterAdded:Connect(function(char: Model)
		World.setCharacterGroup(char)
		task.delay(0.15, function()
			local s = Data.get(player)
			if s and s.aboard and s.aboard.voyage and player.Character == char then
				char:PivotTo(Ships.deckPoint(s.aboard, 0, s.aboard.length / 2 - 10))
			end
		end)
	end)
	if player.Character then
		World.setCharacterGroup(player.Character)
	end
	Market.push(player)
end

local function onPlayerRemoving(player: Player)
	Voyages.removePlayerShip(player)
	Data.close(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

game:BindToClose(function()
	Data.saveAll()
end)

-- Authoritative Intent handler with token-bucket rate limiting.
Ctx.Remotes.Intent.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
	if typeof(action) ~= "string" then
		return
	end
	local s = Data.get(player)
	if not s then
		return
	end
	local spec = Ctx.Config.Rates[action] or Ctx.Config.Rates.ui
	if action ~= "steer" and not Ctx.RateLimit.take(s.buckets, action, spec, os.clock()) then
		return
	end
	if action == "steer" then
		if typeof(payload) == "table" then
			local th = math.clamp(tonumber(payload.throttle) or 0, -0.4, 1)
			local st = math.clamp(tonumber(payload.steer) or 0, -1, 1)
			s.steer = { throttle = th, steer = st, at = os.clock() }
		end
	elseif action == "sail" then
		local sec = if typeof(payload) == "string"
			then payload
			elseif s.profile.loop.wreck then "wreck"
			else s.chosenSector
		local ok, msg = Voyages.launch(player, sec, false)
		if not ok then
			Ctx.toast(player, msg, "warn")
		end
	elseif action == "fire" then
		Combat.fireIntent(player, payload)
	elseif action == "strike" then
		Combat.strikeIntent(player)
	elseif action == "grapple" then
		Combat.boardIntent(player, "grapple")
	elseif action == "breach" then
		Combat.boardIntent(player, "breach")
	elseif action == "salvage" then
		Voyages.salvageIntent(player)
	elseif action == "autopilot" then
		Voyages.toggleAutopilot(player)
	elseif action == "pushon" then
		Voyages.pushOn(player)
	elseif action == "recall" then
		Voyages.recall(player)
	elseif action == "upgrade" and typeof(payload) == "string" then
		Market.upgrade(player, payload)
	elseif action == "buyMerchant" and typeof(payload) == "string" then
		Market.buyMerchant(player, payload)
	elseif action == "tradeList" and typeof(payload) == "table" then
		Market.tradeList(player, tostring(payload.id or ""), tonumber(payload.price) or 0)
	elseif action == "tradeBuy" and typeof(payload) == "string" then
		Market.tradeBuy(player, payload)
	elseif action == "tradeCancel" and typeof(payload) == "string" then
		Market.tradeCancel(player, payload)
	elseif action == "sellRelic" and typeof(payload) == "string" then
		Market.sellRelic(player, payload)
	elseif action == "startRefine" then
		Market.startRefine(player)
	elseif action == "claimRefine" then
		Market.claimRefine(player)
	elseif action == "buyCosmetic" and typeof(payload) == "string" then
		Market.buyCosmetic(player, payload)
	elseif action == "shopBuy" and typeof(payload) == "string" then
		Market.shopBuy(player, payload)
	elseif action == "joinCrew" and typeof(payload) == "string" then
		Market.joinCrew(player, payload)
	elseif action == "emote" then
		Ctx.fxAll("emote", { userId = player.UserId, name = player.DisplayName })
	end
	Market.push(player)
end)

Ctx.Remotes.Tester.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
	if not Ctx.IsStudio or typeof(action) ~= "string" then
		return
	end
	local s = Data.get(player)
	if s and not Ctx.RateLimit.take(s.buckets, "tester", Ctx.Config.Rates.tester, os.clock()) then
		return
	end
	Tester.handle(player, action, payload)
end)

local clock = 0
local pubAccum = 0
RunService.Heartbeat:Connect(function(rawDt: number)
	local dt = math.min(rawDt, 0.1)
	clock += dt
	Ships.step(dt, clock)
	Figures.tick(dt, clock)
	Voyages.tick(dt, clock)
	Combat.tick(dt, clock)
	Events.tick(dt)
	Market.tick(dt, clock)
	pubAccum += dt
	if pubAccum >= 0.25 then
		pubAccum = 0
		Ships.publish()
		Data.autosave()
	end
end)

print(string.format("[%s] server ready %s", Ctx.Config.Title, Ctx.Config.Build))
