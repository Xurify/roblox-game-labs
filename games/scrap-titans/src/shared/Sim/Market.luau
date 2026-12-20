--!strict
-- Community Blueprint Marketplace: listing score, rentals, royalties and
-- offline accrual from bot renters. Pure: time and rng injected.

export type MarketCfg = {
	RentCost: number,
	RentMatches: number,
	RoyaltyShare: number,
	OfflineCapHours: number,
	BaseRentalsPerHour: number,
	PublishRank: number,
}

export type Listing = {
	id: string,
	author: string,
	authorId: number, -- 0 for bots
	name: string,
	code: string, -- encoded blueprint
	cpu: number,
	score: number,
	rentals: number,
	pending: number, -- unclaimed royalty coins
	lastAccrue: number,
	publishedAt: number,
}

local Market = {}

-- Quality score 0..1 from the build's numbers: weapons, propulsion, symmetry, armor.
function Market.score(weapons: number, propulsion: number, symmetry: number, blocks: number): number
	local w = math.min(1, weapons / 4)
	local p = math.min(1, propulsion / 6)
	local size = math.min(1, blocks / 60)
	return math.clamp(0.15 + 0.3 * w + 0.2 * p + 0.2 * symmetry + 0.15 * size, 0, 1)
end

function Market.royaltyPerRental(cfg: MarketCfg): number
	return math.max(1, math.floor(cfg.RentCost * cfg.RoyaltyShare + 0.5))
end

-- Simulates bot renters since lastAccrue (capped). Returns rentals and coins earned.
function Market.accrue(cfg: MarketCfg, listing: Listing, now: number, rng: () -> number): (number, number)
	local elapsed = math.max(0, now - listing.lastAccrue)
	listing.lastAccrue = now
	local hours = math.min(elapsed / 3600, cfg.OfflineCapHours)
	if hours <= 0 then
		return 0, 0
	end
	local rate = cfg.BaseRentalsPerHour * (0.5 + 1.5 * listing.score)
	local expected = rate * hours
	-- Variance without going negative: +-25%.
	local rentals = math.max(0, math.floor(expected * (0.75 + rng() * 0.5) + rng()))
	local coins = rentals * Market.royaltyPerRental(cfg)
	listing.rentals += rentals
	listing.pending += coins
	return rentals, coins
end

function Market.claim(listing: Listing): number
	local c = listing.pending
	listing.pending = 0
	return c
end

return Market
