--!strict
-- The Drifting Merchant: stock rotates every WindowSeconds (2 h). Stock is a pure function of
-- the window index, so every server shows the same offers without talking to each other.

export type Offer = {
	id: string,
	kind: string, -- "cores" | "glass" | "relic" | "cosmetic" | "charm"
	name: string,
	qty: number,
	price: number, -- scrap
	rarity: string?,
	mutation: string?,
	cosmetic: string?,
}

local Merchant = {}

function Merchant.window(cfg: any, now: number): number
	return math.floor(now / cfg.Merchant.WindowSeconds)
end

function Merchant.secondsLeft(cfg: any, now: number): number
	local w = cfg.Merchant.WindowSeconds
	return w - (now % w)
end

-- RngFactory: deps.Rng (with .new and .hash).
function Merchant.stock(cfg: any, RngLib: any, window: number): { Offer }
	local M = cfg.Merchant
	local rng = RngLib.new(RngLib.hash(window, 7331))
	local offers: { Offer } = {}
	-- slot 1 is always a core bundle: the scrap -> cores valve that keeps scrap from piling up
	local qty = rng.int(M.CoreBundle[1], M.CoreBundle[2])
	table.insert(offers, {
		id = string.format("w%d-cores", window),
		kind = "cores",
		name = string.format("%d Sun Cores", qty),
		qty = qty,
		price = math.floor(qty * M.CorePrice * rng.range(0.85, 1.15)),
	})
	local pool = { "glass", "relic", "cosmetic", "charm" }
	for i = 2, M.Offers do
		local kind: string = pool[rng.int(1, #pool)]
		local offer: Offer = { id = string.format("w%d-%d", window, i), kind = kind, name = "", qty = 1, price = 0 }
		if kind == "glass" then
			local g = rng.int(4, 9)
			offer.name = string.format("%d Raw Glass", g)
			offer.qty = g
			offer.price = g * M.GlassPrice
		elseif kind == "relic" then
			local rIndex = rng.weighted({ 0, 50, 35, 13, 2 })
			local rarity = cfg.Loot.Rarities[rIndex]
			local mutation: string? = nil
			if rng.chance(0.35) then
				mutation = cfg.Loot.Mutations[rng.int(1, #cfg.Loot.Mutations)].id
			end
			offer.name = (if mutation then mutation .. " " else "")
				.. cfg.Loot.RelicNames[rng.int(1, #cfg.Loot.RelicNames)]
			offer.price = math.floor(rarity.value * M.RelicMarkup * (if mutation then 2 else 1))
			offer.rarity = rarity.id
			offer.mutation = mutation
		elseif kind == "cosmetic" then
			local c = M.Cosmetics[rng.int(1, #M.Cosmetics)]
			offer.name = c.name
			offer.price = c.price
			offer.cosmetic = c.id
		else
			offer.name = "Mirage Charm (next voyage: x2 mutation odds)"
			offer.price = M.CharmPrice
		end
		table.insert(offers, offer)
	end
	return offers
end

return Merchant
