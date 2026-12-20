--!strict
-- Blueprint sharing royalties: author earns per rental, capped per day.

local Royalty = {}

-- Pays `rents` rentals given what was already paid today. Returns amount, newPaidToday.
function Royalty.pay(rents: number, paidToday: number, cfg: any): (number, number)
	local want = math.max(0, rents) * cfg.Royalty.PerRent
	local room = math.max(0, cfg.Royalty.DailyCap - paidToday)
	local amount = math.min(want, room)
	return amount, paidToday + amount
end

-- Bot taste: prefer high damage per cooldown, a little randomness. Returns index or nil.
function Royalty.botPick(board: { any }, roll: number): number?
	if #board == 0 then
		return nil
	end
	local best, bestScore = nil, -1
	for i, entry in board do
		local score = (entry.score or 1) * (0.6 + ((roll * 7919 * i) % 1) * 0.8)
		if score > bestScore then
			best, bestScore = i, score
		end
	end
	return best
end

return Royalty
