--!strict
-- Relic trading: validate and atomically swap two offers. Nothing moves unless both sides can pay.

export type Inventory = { shards: number, relics: { [string]: number } }
export type Offer = { shards: number, relics: { [string]: number } }

local Trading = {}

function Trading.canPay(inv: Inventory, offer: Offer): (boolean, string)
	if offer.shards < 0 or offer.shards ~= math.floor(offer.shards) then
		return false, "bad shard amount"
	end
	if inv.shards < offer.shards then
		return false, "not enough shards"
	end
	for id, n in offer.relics do
		if n <= 0 or n ~= math.floor(n) then
			return false, "bad relic amount"
		end
		if (inv.relics[id] or 0) < n then
			return false, "missing relic " .. id
		end
	end
	return true, "ok"
end

function Trading.isEmpty(offer: Offer): boolean
	return offer.shards == 0 and next(offer.relics) == nil
end

local function move(from: Inventory, to: Inventory, offer: Offer)
	from.shards -= offer.shards
	to.shards += offer.shards
	for id, n in offer.relics do
		from.relics[id] = (from.relics[id] or 0) - n
		if from.relics[id] == 0 then
			from.relics[id] = nil
		end
		to.relics[id] = (to.relics[id] or 0) + n
	end
end

function Trading.execute(a: Inventory, offerA: Offer, b: Inventory, offerB: Offer): (boolean, string)
	if Trading.isEmpty(offerA) and Trading.isEmpty(offerB) then
		return false, "empty trade"
	end
	local okA, whyA = Trading.canPay(a, offerA)
	if not okA then
		return false, "A: " .. whyA
	end
	local okB, whyB = Trading.canPay(b, offerB)
	if not okB then
		return false, "B: " .. whyB
	end
	move(a, b, offerA)
	move(b, a, offerB)
	return true, "ok"
end

-- Value a bot trader will accept: it wants at least 90% of what it gives, in shard terms.
function Trading.fair(valueGiven: number, valueReceived: number): boolean
	return valueReceived >= valueGiven * 0.9
end

return Trading
