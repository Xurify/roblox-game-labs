--!strict
-- Player-to-player trading of cosmetics and trophies. Pure rules over two profiles:
-- validate both offers, then swap atomically (either everything moves or nothing does).
-- Deps: { Config, Catalog, Economy }.

local Trade = {}

export type Offer = { items: { string }, trophies: { string } }

function Trade.emptyOffer(): Offer
	return { items = {}, trophies = {} }
end

function Trade.canTrade(deps: any, p: any): (boolean, string?)
	local lv = deps.Economy.level(deps.Config, p.Xp)
	if lv.rank < deps.Config.Economy.TradeRank and not p.Features.Trading then
		return false, string.format("Trading opens at rank %d", deps.Config.Economy.TradeRank)
	end
	return true, nil
end

function Trade.validate(deps: any, p: any, offer: Offer): (boolean, string?)
	local ok, err = Trade.canTrade(deps, p)
	if not ok then
		return false, err
	end
	local count = #offer.items + #offer.trophies
	if count > deps.Config.Economy.TradeMaxItems then
		return false, "Too many things in one trade"
	end
	local seen: { [string]: boolean } = {}
	for _, id in offer.items do
		if seen[id] then
			return false, "Duplicate item"
		end
		seen[id] = true
		local item = deps.Catalog.ById[id]
		if item == nil or not p.Owned[id] then
			return false, "You don't own that"
		end
		if not item.Tradeable then
			return false, item.Display .. " can't be traded"
		end
	end
	for _, uid in offer.trophies do
		if seen[uid] then
			return false, "Duplicate trophy"
		end
		seen[uid] = true
		local tr = deps.Economy.findTrophy(p, uid)
		if tr == nil then
			return false, "You don't own that trophy"
		end
		if deps.Economy.trophyLocked(p, uid) then
			return false, "That trophy is curing on a bench"
		end
	end
	return true, nil
end

local function moveItems(from: any, to: any, ids: { string })
	for _, id in ids do
		from.Owned[id] = nil
		to.Owned[id] = true
		for slot, eq in from.Equipped do
			if eq == id then
				from.Equipped[slot] = nil
			end
		end
	end
end

local function moveTrophies(deps: any, from: any, to: any, uids: { string }, t: number)
	for _, uid in uids do
		local tr, idx = deps.Economy.findTrophy(from, uid)
		if tr then
			table.remove(from.Trophies, idx)
			local i = table.find(from.Displayed, uid)
			if i then
				table.remove(from.Displayed, i)
			end
			-- the receiver gets a fresh uid so sequences never collide
			to.TrophySeq += 1
			tr.Uid = string.format("T%d_%d", to.TrophySeq, t % 100000)
			table.insert(to.Trophies, tr)
		end
	end
end

-- Both sides must have confirmed the exact same pair of offers. Returns ok, error.
function Trade.execute(deps: any, a: any, b: any, offerA: Offer, offerB: Offer, t: number): (boolean, string?)
	if #offerA.items + #offerA.trophies + #offerB.items + #offerB.trophies == 0 then
		return false, "Empty trade"
	end
	local okA, errA = Trade.validate(deps, a, offerA)
	if not okA then
		return false, errA
	end
	local okB, errB = Trade.validate(deps, b, offerB)
	if not okB then
		return false, errB
	end
	-- a cosmetic the receiver already owns would vanish; refuse instead
	for _, id in offerA.items do
		if b.Owned[id] then
			return false, "They already own " .. deps.Catalog.ById[id].Display
		end
	end
	for _, id in offerB.items do
		if a.Owned[id] then
			return false, "You already own " .. deps.Catalog.ById[id].Display
		end
	end
	moveItems(a, b, offerA.items)
	moveItems(b, a, offerB.items)
	moveTrophies(deps, a, b, offerA.trophies, t)
	moveTrophies(deps, b, a, offerB.trophies, t)
	return true, nil
end

return Trade
