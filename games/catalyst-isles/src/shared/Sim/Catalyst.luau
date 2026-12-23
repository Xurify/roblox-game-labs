-- The Catalyst: every reaction drops a bead of gold into the dish between the two flasks.
-- A full dish lets a mage pour both at once: a slow, telegraphed star that lands their whole mix on everyone
-- inside its circle and throws them outward. Pure bookkeeping; time comes in from the caller.
export type Rules = { Need: number, Gap: number, BotShare: number }

local Catalyst = {}

-- One bead per reaction, and at most one per Gap seconds, so a single lucky cast never fills the dish.
function Catalyst.gain(rules: Rules, charge: number, lastAt: number, now: number, isPlayer: boolean): (number, number)
	if charge >= rules.Need or now - lastAt < rules.Gap then
		return charge, lastAt
	end
	return math.min(rules.Need, charge + (if isPlayer then 1 else rules.BotShare)), now
end

function Catalyst.full(rules: Rules, charge: number): boolean
	return charge >= rules.Need
end

return Catalyst
