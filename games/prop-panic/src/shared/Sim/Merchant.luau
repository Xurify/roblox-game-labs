--!strict
-- Rummage Cart: stock rotates every RotateSeconds, the same for every server. Pure.

export type Offer = { kind: string, id: string, price: number }
export type RngFactory = (seed: number) -> any

local Merchant = {}

function Merchant.slotIndex(cfg: any, now: number): number
	return math.floor(now / cfg.Merchant.RotateSeconds)
end

function Merchant.secondsLeft(cfg: any, now: number): number
	local period = cfg.Merchant.RotateSeconds
	return period - (now % period)
end

function Merchant.stock(cfg: any, newRng: RngFactory, now: number): { Offer }
	local rng = newRng(Merchant.slotIndex(cfg, now) * 7907 + 17)
	local pool: { Offer } = {}
	for _, s in cfg.Skins do
		if s.value > 0 then
			table.insert(
				pool,
				{ kind = "skin", id = s.id, price = math.max(60, math.floor(s.value * cfg.Merchant.PriceMultiplier)) }
			)
		end
	end
	for _, e in cfg.Emotes do
		if e ~= "Dance" then
			table.insert(pool, { kind = "emote", id = e, price = 300 })
		end
	end
	local out: { Offer } = {}
	for _ = 1, math.min(cfg.Merchant.Slots, #pool) do
		local i = rng:int(1, #pool)
		table.insert(out, table.remove(pool, i) :: Offer)
	end
	return out
end

return Merchant
