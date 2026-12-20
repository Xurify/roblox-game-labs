--!strict
-- Sky Bazaar: escrowed player trades and style blueprints that pay royalties.
-- Items leave the seller's wallet when listed, so a trade can never duplicate
-- or overdraw. The Wallet module is injected.

export type Offer = {
	id: number,
	seller: number,
	sellerName: string,
	item: string,
	qty: number,
	price: number,
	isBot: boolean,
}
export type Blueprint = {
	id: number,
	author: number,
	authorName: string,
	name: string,
	hull: number,
	sail: number,
	sales: number,
}
export type Bazaar = {
	offers: { Offer },
	blueprints: { Blueprint },
	nextId: number,
	Wallet: any,
	cfg: any,
}

local Bazaar = {}

local MAX_OFFERS = 24
local MAX_PER_SELLER = 4

function Bazaar.new(cfg: any, Wallet: any): Bazaar
	return { offers = {}, blueprints = {}, nextId = 1, Wallet = Wallet, cfg = cfg }
end

-- Price band keeps the bazaar from becoming an inflation pump: 0.4x-3x reference.
function Bazaar.priceBand(cfg: any, item: string, qty: number): (number, number)
	local ref = (cfg.ReferencePrice[item] or 10) * qty
	return math.max(1, math.floor(ref * 0.4)), math.ceil(ref * 3)
end

function Bazaar.list(
	b: Bazaar,
	seller: number,
	sellerName: string,
	wallet: { [string]: number },
	item: string,
	qty: number,
	price: number,
	isBot: boolean?
): (Offer?, string)
	if b.cfg.ReferencePrice[item] == nil then
		return nil, "Can't trade that"
	end
	if qty ~= math.floor(qty) or qty < 1 or qty > 99 or price ~= math.floor(price) then
		return nil, "Bad amount"
	end
	local lo, hi = Bazaar.priceBand(b.cfg, item, qty)
	if price < lo or price > hi then
		return nil, string.format("Price must be %d-%d", lo, hi)
	end
	if #b.offers >= MAX_OFFERS then
		return nil, "Bazaar board is full"
	end
	local mine = 0
	for _, o in b.offers do
		if o.seller == seller then
			mine += 1
		end
	end
	if mine >= MAX_PER_SELLER then
		return nil, "You already have 4 offers up"
	end
	if not b.Wallet.pay(wallet, { [item] = qty }) then
		return nil, "You don't have that many"
	end
	local o: Offer = {
		id = b.nextId,
		seller = seller,
		sellerName = sellerName,
		item = item,
		qty = qty,
		price = price,
		isBot = isBot == true,
	}
	b.nextId += 1
	table.insert(b.offers, o)
	return o, "ok"
end

function Bazaar.find(b: Bazaar, id: number): (Offer?, number)
	for i, o in b.offers do
		if o.id == id then
			return o, i
		end
	end
	return nil, 0
end

-- Buyer pays; buyer receives the escrowed items. Returns what the seller is owed
-- (after the trade tax, a gleam sink) so the caller can credit them even offline.
function Bazaar.accept(
	b: Bazaar,
	id: number,
	buyer: number,
	buyerWallet: { [string]: number }
): (Offer?, number, string)
	local o, i = Bazaar.find(b, id)
	if not o then
		return nil, 0, "Offer is gone"
	end
	if o.seller == buyer then
		return nil, 0, "That's your own offer"
	end
	if not b.Wallet.pay(buyerWallet, { gleam = o.price }) then
		return nil, 0, "Not enough Gleam"
	end
	table.remove(b.offers, i)
	b.Wallet.add(buyerWallet, { [o.item] = o.qty })
	local owed = o.price - math.floor(o.price * b.cfg.Economy.TradeTaxPct)
	return o, owed, "ok"
end

function Bazaar.cancel(b: Bazaar, id: number, seller: number, wallet: { [string]: number }): boolean
	local o, i = Bazaar.find(b, id)
	if not o or o.seller ~= seller then
		return false
	end
	table.remove(b.offers, i)
	b.Wallet.add(wallet, { [o.item] = o.qty })
	return true
end

-- Returns escrow for a seller that left (their items go back on rejoin).
function Bazaar.withdrawAll(b: Bazaar, seller: number): { [string]: number }
	local back: { [string]: number } = {}
	for i = #b.offers, 1, -1 do
		local o = b.offers[i]
		if o.seller == seller then
			back[o.item] = (back[o.item] or 0) + o.qty
			table.remove(b.offers, i)
		end
	end
	return back
end

function Bazaar.publish(
	b: Bazaar,
	author: number,
	authorName: string,
	name: string,
	hull: number,
	sail: number
): (Blueprint?, string)
	for _, bp in b.blueprints do
		if bp.author == author and bp.hull == hull and bp.sail == sail then
			return nil, "You already published this style"
		end
	end
	local clean = string.sub(string.gsub(name, "[^%w%s%-']", ""), 1, 24)
	if #clean == 0 then
		clean = authorName .. "'s Style"
	end
	local bp: Blueprint = {
		id = b.nextId,
		author = author,
		authorName = authorName,
		name = clean,
		hull = hull,
		sail = sail,
		sales = 0,
	}
	b.nextId += 1
	table.insert(b.blueprints, 1, bp)
	while #b.blueprints > 16 do
		table.remove(b.blueprints)
	end
	return bp, "ok"
end

-- Buying a blueprint applies its style; the author earns a royalty.
function Bazaar.buyBlueprint(
	b: Bazaar,
	id: number,
	buyer: number,
	wallet: { [string]: number }
): (Blueprint?, number, string)
	for _, bp in b.blueprints do
		if bp.id == id then
			if bp.author == buyer then
				return bp, 0, "ok"
			end
			if not b.Wallet.pay(wallet, { gleam = b.cfg.Economy.BlueprintPrice }) then
				return nil, 0, "Not enough Gleam"
			end
			bp.sales += 1
			return bp, b.cfg.Economy.BlueprintRoyalty, "ok"
		end
	end
	return nil, 0, "Blueprint is gone"
end

return Bazaar
