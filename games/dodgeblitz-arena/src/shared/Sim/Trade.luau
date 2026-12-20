--!strict
-- Player-to-player trades of mutated vault balls and sparks. Pure and symmetric:
-- the server builds an Offer from two players' confirmed choices and calls apply().

local Trade = {}

export type Side = { vault: { string }, sparks: number }
export type Offer = { a: Side, b: Side }

local function hasAll(p: any, uids: { string }): boolean
	local seen = {}
	for _, uid in uids do
		if seen[uid] then
			return false
		end
		seen[uid] = true
		local found = false
		for _, v in p.vault do
			if v.uid == uid then
				found = true
				break
			end
		end
		if not found then
			return false
		end
	end
	return true
end

function Trade.validate(_cfg: any, offer: Offer, pa: any, pb: any): (boolean, string?)
	for _, side in { offer.a, offer.b } do
		if #side.vault > 6 then
			return false, "Max 6 balls per side"
		end
		if side.sparks < 0 or side.sparks ~= math.floor(side.sparks) then
			return false, "Bad sparks amount"
		end
	end
	if #offer.a.vault + #offer.b.vault + offer.a.sparks + offer.b.sparks == 0 then
		return false, "Empty trade"
	end
	if pa.sparks < offer.a.sparks or pb.sparks < offer.b.sparks then
		return false, "Not enough sparks"
	end
	if not hasAll(pa, offer.a.vault) or not hasAll(pb, offer.b.vault) then
		return false, "Item no longer owned"
	end
	return true, nil
end

local function take(p: any, uid: string): any?
	for i, v in p.vault do
		if v.uid == uid then
			return table.remove(p.vault, i)
		end
	end
	return nil
end

-- Moves everything at once after validate(). Sparks sent pay TradeTax (a sink).
-- Moved balls get fresh uids from the receiver so uids stay unique per profile.
function Trade.apply(cfg: any, offer: Offer, pa: any, pb: any): (boolean, string?)
	local ok, why = Trade.validate(cfg, offer, pa, pb)
	if not ok then
		return false, why
	end
	local tax = cfg.Sparks.TradeTax
	local toB, toA = {}, {}
	for _, uid in offer.a.vault do
		table.insert(toB, take(pa, uid))
	end
	for _, uid in offer.b.vault do
		table.insert(toA, take(pb, uid))
	end
	for _, v in toB do
		v.uid = `m{pb.nextUid}`
		pb.nextUid += 1
		table.insert(pb.vault, v)
	end
	for _, v in toA do
		v.uid = `m{pa.nextUid}`
		pa.nextUid += 1
		table.insert(pa.vault, v)
	end
	pa.sparks -= offer.a.sparks
	pb.sparks -= offer.b.sparks
	pb.sparks += math.floor(offer.a.sparks * (1 - tax))
	pa.sparks += math.floor(offer.b.sparks * (1 - tax))
	pa.stats.trades = (pa.stats.trades or 0) + 1
	pb.stats.trades = (pb.stats.trades or 0) + 1
	return true, nil
end

-- Market value used for bot bids on the trade board.
function Trade.value(cfg: any, ball: string, mutation: string): number
	local base = 300
	for _, m in cfg.Mutations do
		if m.id == mutation then
			base += m.sparkBonus * 10
		end
	end
	if ball == "sniper" or ball == "gravity" then
		base += 100
	end
	return base
end

return Trade
