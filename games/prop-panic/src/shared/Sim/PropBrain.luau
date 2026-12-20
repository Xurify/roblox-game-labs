--!strict
-- Bot prop decisions. Pure. Bots blend in (pick common kinds in the room) and
-- only move when no hunter can see them.

export type Rng = { next: (self: any) -> number }
export type Situation = {
	hunterVisible: boolean, -- any hunter has line of sight to this prop
	hunterDistance: number,
	exposed: boolean, -- lost a heart recently: run
	keysAvailable: boolean,
	boxedAllies: number,
	hideTimer: number, -- seconds left before it wants to act
	moving: boolean,
}
export type Action = "stay" | "flee" | "key" | "rescue" | "reposition"

local PropBrain = {}

-- Weighted by how many of each kind already sit in the room: a fourth chair
-- among three chairs is far less suspicious than a lone barrel.
function PropBrain.pickDisguise(counts: { [string]: number }, rng: Rng): string?
	local total = 0
	local keys: { string } = {}
	for kind in counts do
		table.insert(keys, kind)
	end
	table.sort(keys)
	for _, kind in keys do
		total += counts[kind] * counts[kind]
	end
	if total <= 0 then
		return nil
	end
	local roll = rng:next() * total
	for _, kind in keys do
		roll -= counts[kind] * counts[kind]
		if roll <= 0 then
			return kind
		end
	end
	return keys[#keys]
end

function PropBrain.decide(cfg: any, s: Situation, rng: Rng): Action
	local b = cfg.Bot
	if s.hunterDistance < b.PropFleeDistance and (s.exposed or s.moving) then
		return "flee"
	end
	if s.hunterVisible then
		return "stay" -- freeze: never move while watched
	end
	if s.hideTimer > 0 then
		return "stay"
	end
	if s.boxedAllies > 0 and rng:next() < cfg.Balance.RescueAttemptChance then
		return "rescue"
	end
	if s.keysAvailable then
		return "key"
	end
	return "reposition"
end

return PropBrain
