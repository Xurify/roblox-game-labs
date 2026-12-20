--!strict
-- Rotating stock, deterministic per 2-hour slot so every server shows the same shelf.

local Merchant = {}

function Merchant.stock(slot: number, day: number, cfg: any, rngNew: (number) -> any): { any }
	local rng = rngNew(slot * 7919 + 13)
	local pool = {}
	for _, item in cfg.Merchant.Pool do
		if day >= (item.day or 1) then
			table.insert(pool, item)
		end
	end
	local out = {}
	for _ = 1, math.min(cfg.Merchant.Slots, #pool) do
		local i = rng:int(1, #pool)
		table.insert(out, table.remove(pool, i))
	end
	return out
end

return Merchant
