--!strict
-- Gleam + materials. Every spend is checked first, so balances never go negative.

export type Wallet = { [string]: number }
export type Cost = { [string]: number }

local Wallet = {}

function Wallet.get(w: Wallet, item: string): number
	return w[item] or 0
end

function Wallet.canAfford(w: Wallet, cost: Cost): boolean
	for item, qty in cost do
		if (w[item] or 0) < qty then
			return false
		end
	end
	return true
end

function Wallet.pay(w: Wallet, cost: Cost): boolean
	if not Wallet.canAfford(w, cost) then
		return false
	end
	for item, qty in cost do
		w[item] = (w[item] or 0) - qty
	end
	return true
end

function Wallet.add(w: Wallet, items: Cost)
	for item, qty in items do
		if qty > 0 then
			w[item] = (w[item] or 0) + qty
		end
	end
end

-- Takes up to `qty`, returns what was actually taken (never overdraws).
function Wallet.take(w: Wallet, item: string, qty: number): number
	local have = w[item] or 0
	local n = math.clamp(qty, 0, have)
	w[item] = have - n
	return n
end

function Wallet.anyNegative(w: Wallet): boolean
	for _, v in w do
		if v < 0 then
			return true
		end
	end
	return false
end

return Wallet
