--!strict
-- Hub economy, merchant rotation, overnight crates, weekly challenges,
-- trophy shelf, Studio-stubbed store purchases and skin trading (bot & player).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Payout = require(script.Parent.Payout)
local World = require(script.Parent.World.World)

local Config = Deps.Config
local Net = Deps.Net
local Profile = Deps.Profile
local Progression = Deps.Progression
local Merchant = Deps.Merchant
local Trade = Deps.Trade
local Events = Deps.Events

local Shop = {}

local tradeRng = Deps.Rng.new(os.time() % 100000 + 91)
local pendingOffers: { [number]: { id: number, fromUserId: number, toUserId: number, fromName: string, give: string, ask: string } } =
	{}
local nextOfferId = 0

-- Rotating bot trader inventory so solo players can trade skins immediately.
local function botTraderInventory(): { [string]: number }
	local slot = Merchant.slotIndex(Config, Clock.now())
	local rng = Deps.Rng.new(slot * 3137 + 11)
	local inv: { [string]: number } = {}
	local pool = {}
	for _, s in Config.Skins do
		if s.value > 0 then
			table.insert(pool, s.id)
		end
	end
	for _ = 1, math.min(5, #pool) do
		local idx = rng:int(1, #pool)
		local id = table.remove(pool, idx) :: string
		inv[id] = 2
	end
	return inv
end

local function updateTrophyShelf(p: any)
	local anchor = World.trophyAnchor
	if anchor == nil then
		return
	end
	local shelf = anchor.Parent and anchor.Parent:FindFirstChild("Trophies")
	if shelf == nil then
		local f = Instance.new("Folder")
		f.Name = "Trophies"
		f.Parent = anchor.Parent
		shelf = f
	end
	local count = math.min(p.trophies, 16)
	local current = #(shelf :: Instance):GetChildren()
	while current < count do
		current += 1
		local cup = Instance.new("Part")
		cup.Name = "Trophy_" .. current
		cup.Size = Vector3.new(1.2, 2.2, 1.2)
		local col = (current - 1) % 8
		local row = math.floor((current - 1) / 8)
		cup.CFrame = anchor.CFrame * CFrame.new((col - 3.5) * 1.9, 1.6 + row * 2.8, 0)
		cup.Color = Color3.fromRGB(255, 210, 65)
		cup.Material = Enum.Material.Metal
		cup.Anchored = true
		cup.Parent = shelf
	end
end

function Shop.buildState(player: Player): { [string]: any }?
	local p = Data.get(player)
	if p == nil then
		return nil
	end
	local now = Clock.now()
	Profile.collectCrates(Config, p, now)
	local week = Events.weekIndex(Config, now)
	Profile.ensureWeek(p, week)
	local challenges = Events.weeklyChallenges(Config, Deps.Rng.new, week)
	local unlocked = Profile.unlockedByDay(Config, p, now)
	local levelInfo = Progression.fromXp(Config, p.xp)
	local stock = Merchant.stock(Config, Deps.Rng.new, now)
	local cratesLeft: { number } = {}
	for _, c in p.crates do
		table.insert(cratesLeft, math.ceil(Profile.crateSecondsLeft(Config, c, now)))
	end
	local botInv = botTraderInventory()
	local myOffers = {}
	for _, o in pendingOffers do
		if o.toUserId == player.UserId then
			table.insert(myOffers, o)
		end
	end
	local otherPlayers = {}
	for _, pl in Players:GetPlayers() do
		if pl ~= player then
			local op = Data.get(pl)
			local skins = if op then op.skins else {}
			table.insert(otherPlayers, { userId = pl.UserId, name = pl.DisplayName, skins = skins })
		end
	end
	return {
		profile = p,
		now = now,
		daysSinceJoin = Profile.daysSinceJoin(p, now),
		unlockedHunters = unlocked.hunters,
		unlockedMaps = unlocked.maps,
		levelInfo = levelInfo,
		merchantStock = stock,
		merchantSecondsLeft = math.ceil(Merchant.secondsLeft(Config, now)),
		weeklyChallenges = challenges,
		featuredKind = Events.featuredKind(Config, week),
		secondsToWeekReset = math.ceil(Events.secondsToWeekReset(Config, now)),
		secondsToLightsOut = math.ceil(Events.secondsToLightsOut(Config, now)),
		nextTrophyPrice = Profile.trophyPrice(Config, p.trophies),
		cratesLeft = cratesLeft,
		botTrader = botInv,
		pendingOffers = myOffers,
		otherPlayers = otherPlayers,
		selectedMapId = Ctx.Round.selectedMapId,
		modifiers = Ctx.Round.modifiers,
	}
end

function Shop.push(player: Player)
	if not player.Parent then
		return
	end
	local st = Shop.buildState(player)
	if st then
		Net.Profile:FireClient(player, st)
	end
end

function Shop.pushAll()
	for _, pl in Players:GetPlayers() do
		Shop.push(pl)
	end
end

local function newRngForCrate(): any
	return Deps.Rng.new(math.floor(Clock.now() * 100) % 1000000 + tradeRng:int(1, 9999))
end

local function findStoreItem(id: string): any
	for _, item in Config.Store do
		if item.id == id then
			return item
		end
	end
	return nil
end

function Shop.handle(player: Player, action: string, payload: any): (boolean, string?, any?)
	local p = Data.get(player)
	if p == nil then
		return false, "Profile not loaded", nil
	end
	local data: { [string]: any } = if type(payload) == "table" then payload else {}
	local now = Clock.now()

	if action == "getState" then
		return true, nil, Shop.buildState(player)
	elseif action == "buyClass" then
		local id = tostring(data.id or "")
		local ok, why = Profile.buyClass(Config, p, id)
		if ok then
			p.class = id
			Data.touch(player)
			Payout.leaderstats(player)
		end
		return ok, why, Shop.buildState(player)
	elseif action == "equipClass" then
		local id = tostring(data.id or "")
		if not p.classes[id] then
			return false, "Not owned", nil
		end
		p.class = id
		Data.touch(player)
		return true, nil, Shop.buildState(player)
	elseif action == "equipHunterType" then
		local id = tostring(data.id or "")
		local unlocked = Profile.unlockedByDay(Config, p, now)
		if not table.find(unlocked.hunters, id) then
			return false, "Unlocks on Day 4", nil
		end
		p.hunterType = id
		Data.touch(player)
		return true, nil, Shop.buildState(player)
	elseif action == "equipSkin" then
		local id = tostring(data.id or "")
		if (p.skins[id] or 0) < 1 then
			return false, "Not owned", nil
		end
		p.skin = id
		Data.touch(player)
		return true, nil, Shop.buildState(player)
	elseif action == "equipEmote" then
		local id = tostring(data.id or "")
		if not p.emotes[id] then
			return false, "Not owned", nil
		end
		p.emote = id
		Data.touch(player)
		return true, nil, Shop.buildState(player)
	elseif action == "equipHunterHat" then
		local id = tostring(data.id or "")
		if id ~= "" and not p.hunterCos[id] then
			return false, "Not owned", nil
		end
		p.hunterHat = id
		Data.touch(player)
		return true, nil, Shop.buildState(player)
	elseif action == "setRolePref" then
		local pref = tostring(data.pref or "Either")
		if pref ~= "Prop" and pref ~= "Hunter" and pref ~= "Either" then
			return false, "Invalid role", nil
		end
		p.rolePref = pref
		Data.touch(player)
		return true, nil, Shop.buildState(player)
	elseif action == "buyMerchant" then
		local id = tostring(data.id or "")
		local stock = Merchant.stock(Config, Deps.Rng.new, now)
		local offer = nil
		for _, o in stock do
			if o.id == id then
				offer = o
				break
			end
		end
		if offer == nil then
			return false, "Not in stock right now", nil
		end
		if not Profile.spend(p, offer.price) then
			return false, "Not enough coins", nil
		end
		if offer.kind == "skin" then
			p.skins[offer.id] = (p.skins[offer.id] or 0) + 1
		elseif offer.kind == "emote" then
			p.emotes[offer.id] = true
		end
		Data.touch(player)
		Payout.leaderstats(player)
		return true, "Bought " .. offer.id .. "!", Shop.buildState(player)
	elseif action == "startCrate" then
		local ok, why = Profile.startCrate(Config, p, now)
		if ok then
			Data.touch(player)
			Payout.leaderstats(player)
		end
		return ok, why, Shop.buildState(player)
	elseif action == "openCrate" then
		Profile.collectCrates(Config, p, now)
		local skin, coins = Profile.openCrate(Config, p, newRngForCrate())
		if skin == nil then
			return false, "No crate ready yet", nil
		end
		Data.touch(player)
		Payout.leaderstats(player)
		return true, string.format("Opened %s + %d coins!", skin, coins), Shop.buildState(player)
	elseif action == "claimWeekly" then
		local week = Events.weekIndex(Config, now)
		Profile.ensureWeek(p, week)
		if p.weeklyClaimed then
			return false, "Already claimed this week", nil
		end
		local challenges = Events.weeklyChallenges(Config, Deps.Rng.new, week)
		local goals: { { id: string, goal: number } } = {}
		for _, c in challenges do
			table.insert(goals, { id = c.id, goal = c.goal })
		end
		if not Profile.weeklyDone(p, goals) then
			return false, "Finish all 3 challenges first", nil
		end
		p.weeklyClaimed = true
		Profile.addCoins(p, Config.WeeklyRewardCoins)
		Data.touch(player)
		Payout.leaderstats(player)
		return true, string.format("+%d weekly bonus coins!", Config.WeeklyRewardCoins), Shop.buildState(player)
	elseif action == "buyTrophy" then
		local ok, why = Profile.buyTrophy(Config, p)
		if ok then
			updateTrophyShelf(p)
			Data.touch(player)
			Payout.leaderstats(player)
		end
		return ok, why, Shop.buildState(player)
	elseif action == "buyStore" then
		local id = tostring(data.id or "")
		local item = findStoreItem(id)
		if item == nil then
			return false, "Unknown item", nil
		end
		-- Cosmetics/slots only; stubbed in Studio so reviewers can test without Robux.
		if not RunService:IsStudio() then
			pcall(function()
				MarketplaceService:PromptProductPurchase(player, 0)
			end)
			return false, "Purchases are stubbed in Studio.", nil
		end
		Profile.applyGrant(p, { kind = item.kind, id = item.item, amount = 1 })
		Data.touch(player)
		Payout.toast(player, "[Studio stub] Unlocked " .. item.name .. "!", Color3.fromRGB(160, 255, 190))
		return true, "Unlocked " .. item.name, Shop.buildState(player)
	elseif action == "tradeBot" then
		local give = tostring(data.give or "")
		local ask = tostring(data.ask or "")
		local botInv = botTraderInventory()
		local offer = { give = give, ask = ask }
		if not Trade.botAccepts(Config, offer) then
			return false, "Rummage Bot says: offer at least 90% of its value!", nil
		end
		local ok, why = Trade.apply(Config, offer, p.skins, botInv)
		if ok then
			Data.touch(player)
			Payout.toast(player, string.format("Traded %s for %s!", give, ask), Color3.fromRGB(170, 255, 180))
		end
		return ok, why, Shop.buildState(player)
	elseif action == "tradePropose" then
		local toUserId = tonumber(data.toUserId)
		local give = tostring(data.give or "")
		local ask = tostring(data.ask or "")
		local targetPlayer = toUserId and Players:GetPlayerByUserId(toUserId)
		if targetPlayer == nil or targetPlayer == player then
			return false, "Player not in server", nil
		end
		local tp = Data.get(targetPlayer)
		if tp == nil then
			return false, "Target profile loading", nil
		end
		local ok, why = Trade.validate(Config, { give = give, ask = ask }, p.skins, tp.skins)
		if not ok then
			return false, why, nil
		end
		nextOfferId += 1
		pendingOffers[nextOfferId] = {
			id = nextOfferId,
			fromUserId = player.UserId,
			toUserId = targetPlayer.UserId,
			fromName = player.DisplayName,
			give = give,
			ask = ask,
		}
		Shop.push(targetPlayer)
		Payout.toast(targetPlayer, player.DisplayName .. " sent a skin trade!", Color3.fromRGB(150, 225, 255))
		return true, "Trade offer sent!", Shop.buildState(player)
	elseif action == "tradeAccept" then
		local offerId = tonumber(data.offerId)
		local offer = offerId and pendingOffers[offerId]
		if offer == nil or offer.toUserId ~= player.UserId then
			return false, "Offer expired", nil
		end
		local fromPlayer = Players:GetPlayerByUserId(offer.fromUserId)
		if fromPlayer == nil then
			pendingOffers[offerId :: number] = nil
			return false, "Sender left", nil
		end
		local fp = Data.get(fromPlayer)
		if fp == nil then
			return false, "Sender profile missing", nil
		end
		local ok, why = Trade.apply(Config, { give = offer.give, ask = offer.ask }, fp.skins, p.skins)
		pendingOffers[offerId :: number] = nil
		if ok then
			Data.touch(fromPlayer)
			Data.touch(player)
			Shop.push(fromPlayer)
			Payout.toast(fromPlayer, player.DisplayName .. " accepted your trade!", Color3.fromRGB(160, 255, 180))
		end
		return ok, why, Shop.buildState(player)
	elseif action == "tradeDecline" then
		local offerId = tonumber(data.offerId)
		local offer = offerId and pendingOffers[offerId]
		if offer and offer.toUserId == player.UserId then
			pendingOffers[offerId :: number] = nil
		end
		return true, "Declined", Shop.buildState(player)
	elseif action == "selectMap" then
		local id = tostring(data.id or "")
		local unlocked = Profile.unlockedByDay(Config, p, now)
		if not table.find(unlocked.maps, id) then
			return false, "Unlocks on Day 4", nil
		end
		Ctx.Round.selectedMapId = id
		Ctx.Round.sync()
		Shop.pushAll()
		return true, "Next map: " .. id, Shop.buildState(player)
	elseif action == "toggleModifier" then
		local name = tostring(data.name or "")
		if Ctx.Round.modifiers[name] == nil then
			return false, "Unknown modifier", nil
		end
		Ctx.Round.modifiers[name] = not Ctx.Round.modifiers[name]
		Ctx.Round.sync()
		Shop.pushAll()
		return true, nil, Shop.buildState(player)
	end

	return false, "Unknown action: " .. action, nil
end

return Shop
