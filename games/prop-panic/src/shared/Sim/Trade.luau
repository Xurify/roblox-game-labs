--!strict
-- Skin trading: validation, atomic swap and bot fairness. Pure.
-- Inventories map skin id -> count. "Classic" is untradeable.

export type Inventory = { [string]: number }
export type Offer = { give: string, ask: string }

local Trade = {}

function Trade.value(cfg: any, skinId: string): number
	for _, s in cfg.Skins do
		if s.id == skinId then
			return s.value
		end
	end
	return 0
end

function Trade.isTradeable(cfg: any, skinId: string): boolean
	return skinId ~= "Classic" and Trade.value(cfg, skinId) > 0
end

function Trade.validate(cfg: any, offer: Offer, fromInv: Inventory, toInv: Inventory): (boolean, string?)
	if offer.give == offer.ask then
		return false, "same skin"
	end
	if not Trade.isTradeable(cfg, offer.give) or not Trade.isTradeable(cfg, offer.ask) then
		return false, "not tradeable"
	end
	if (fromInv[offer.give] or 0) < 1 then
		return false, "you no longer own it"
	end
	if (toInv[offer.ask] or 0) < 1 then
		return false, "they no longer own it"
	end
	return true, nil
end

-- Swaps one of each. Returns false and leaves both untouched when invalid.
function Trade.apply(cfg: any, offer: Offer, fromInv: Inventory, toInv: Inventory): (boolean, string?)
	local ok, why = Trade.validate(cfg, offer, fromInv, toInv)
	if not ok then
		return false, why
	end
	fromInv[offer.give] -= 1
	toInv[offer.ask] -= 1
	fromInv[offer.ask] = (fromInv[offer.ask] or 0) + 1
	toInv[offer.give] = (toInv[offer.give] or 0) + 1
	if fromInv[offer.give] == 0 then
		fromInv[offer.give] = nil
	end
	if toInv[offer.ask] == 0 then
		toInv[offer.ask] = nil
	end
	return true, nil
end

-- A bot accepts when it receives at least 90% of what it gives.
function Trade.botAccepts(cfg: any, offer: Offer): boolean
	return Trade.value(cfg, offer.give) >= 0.9 * Trade.value(cfg, offer.ask)
end

function Trade.count(inv: Inventory): number
	local n = 0
	for _, c in inv do
		n += c
	end
	return n
end

return Trade
