--!strict
-- Crew Trading Post: player-to-player relic listings with an atomic buy.
-- The market owns listed relics in escrow, so a seller who leaves can't double-spend them,
-- and a buyer either gets the relic and pays, or nothing changes.

export type Listing = {
	id: string,
	seller: string,
	sellerName: string,
	relic: any,
	price: number,
	listedAt: number,
	bot: boolean,
}
export type Market = { listings: { Listing }, serial: number, proceeds: { [string]: number } }

local Trading = {}

function Trading.new(): Market
	return { listings = {}, serial = 0, proceeds = {} }
end

function Trading.countBy(m: Market, seller: string): number
	local n = 0
	for _, l in m.listings do
		if l.seller == seller then
			n += 1
		end
	end
	return n
end

-- Moves a relic from the seller's profile into escrow.
function Trading.list(
	cfg: any,
	Hangar: any,
	m: Market,
	seller: string,
	sellerName: string,
	p: any,
	relicId: string,
	price: number,
	now: number
): (boolean, string)
	local T = cfg.Trading
	if price ~= price or price < T.MinPrice or price > T.MaxPrice then
		return false, string.format("Price must be %d-%d", T.MinPrice, T.MaxPrice)
	end
	if Trading.countBy(m, seller) >= T.MaxListings then
		return false, "Listing limit reached"
	end
	local index, relic = Hangar.findRelic(p, relicId)
	if not index or not relic then
		return false, "You don't own that relic"
	end
	table.remove(p.relics, index)
	m.serial += 1
	table.insert(m.listings, {
		id = string.format("L%d", m.serial),
		seller = seller,
		sellerName = sellerName,
		relic = relic,
		price = math.floor(price),
		listedAt = now,
		bot = false,
	})
	return true, "Listed"
end

function Trading.listBot(m: Market, botName: string, relic: any, price: number, now: number)
	m.serial += 1
	table.insert(m.listings, {
		id = string.format("L%d", m.serial),
		seller = "bot:" .. botName,
		sellerName = botName,
		relic = relic,
		price = math.floor(price),
		listedAt = now,
		bot = true,
	})
end

local function findListing(m: Market, id: string): (number?, Listing?)
	for i, l in m.listings do
		if l.id == id then
			return i, l
		end
	end
	return nil, nil
end

-- Atomic: validate everything first, then mutate. Seller proceeds (minus fee) are held
-- until the seller next loads (claimProceeds), so offline sellers still get paid.
function Trading.buy(cfg: any, m: Market, buyer: string, p: any, listingId: string): (boolean, string)
	local index, l = findListing(m, listingId)
	if not index or not l then
		return false, "Already sold"
	end
	if l.seller == buyer then
		return false, "That's your own listing"
	end
	if p.scrap < l.price then
		return false, string.format("Need %d scrap", l.price)
	end
	p.scrap -= l.price
	table.insert(p.relics, l.relic)
	table.remove(m.listings, index)
	if not l.bot then
		local net = math.floor(l.price * (1 - cfg.Trading.FeeFrac))
		m.proceeds[l.seller] = (m.proceeds[l.seller] or 0) + net
	end
	return true, "Bought " .. l.relic.name
end

-- Seller pulls a listing back: relic returns from escrow.
function Trading.cancel(m: Market, seller: string, p: any, listingId: string): (boolean, string)
	local index, l = findListing(m, listingId)
	if not index or not l or l.seller ~= seller then
		return false, "Not your listing"
	end
	table.remove(m.listings, index)
	table.insert(p.relics, l.relic)
	return true, "Returned to hangar"
end

function Trading.claimProceeds(m: Market, seller: string, p: any): number
	local got = m.proceeds[seller] or 0
	m.proceeds[seller] = nil
	p.scrap += got
	return got
end

-- Bot bids: a relic's fair price for bots listing (value x small markup).
function Trading.fairPrice(relic: any, markup: number): number
	return math.max(10, math.floor(relic.value * markup))
end

return Trading
