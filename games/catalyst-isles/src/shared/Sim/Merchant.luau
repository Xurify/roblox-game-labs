--!strict
-- Rotating merchant: a deterministic offer set per 2-hour window, same on every server.

export type Offer = { id: string, name: string, price: number, kind: string, value: string? }
export type Cfg = { RotationSeconds: number, OfferCount: number, Pool: { Offer } }

local Merchant = {}

local function lcg(seed: number): () -> number
	local state = seed % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function(): number
		state = (state * 48271) % 2147483647
		return state
	end
end

function Merchant.rotation(cfg: Cfg, now: number): (number, number)
	local index = math.floor(now / cfg.RotationSeconds)
	local endsIn = (index + 1) * cfg.RotationSeconds - now
	return index, endsIn
end

function Merchant.offers(cfg: Cfg, now: number): ({ Offer }, number, number)
	local index, endsIn = Merchant.rotation(cfg, now)
	local nextRand = lcg(index * 7919 + 17)
	local pool = table.clone(cfg.Pool)
	local out: { Offer } = {}
	for _ = 1, math.min(cfg.OfferCount, #pool) do
		local pick = nextRand() % #pool + 1
		table.insert(out, table.remove(pool, pick) :: Offer)
	end
	return out, index, endsIn
end

return Merchant
