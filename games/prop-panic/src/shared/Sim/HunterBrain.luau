--!strict
-- Bot hunter decisions. Pure: the server gathers what the bot can perceive
-- (sight, noise, memory of the map) and asks this module what to do.

export type Candidate = {
	id: string,
	distance: number,
	visible: boolean,
	moving: boolean, -- moved in the last second (a tell)
	noise: number, -- 0..1, decays after a key, taunt, ability or rattle
	unfamiliar: boolean, -- not where the bot remembers an object
	checkedAgo: number?, -- seconds since the bot last checked it
}
export type Rng = { next: (self: any) -> number }
export type Decision = { action: "swing" | "investigate" | "patrol", id: string?, score: number }

local HunterBrain = {}

function HunterBrain.score(cfg: any, c: Candidate): number
	local b = cfg.Bot
	local s = c.noise * b.NoiseWeight
	if c.visible then
		if c.moving then
			s += b.MovingWeight
		end
		if c.unfamiliar then
			s += b.UnfamiliarWeight
		end
	end
	s /= 1 + c.distance / b.DistanceFalloff
	if c.checkedAgo ~= nil and c.checkedAgo < 20 then
		s -= b.CheckedPenalty * (1 - c.checkedAgo / 20)
	end
	return s
end

-- Does the bot remember this object's original spot? Rolled once per object per
-- round. A disguised prop the bot remembers looks "unfamiliar".
function HunterBrain.remembers(cfg: any, rng: Rng, rookie: boolean): boolean
	local recall = if rookie then cfg.Bot.RookieMemoryRecall else cfg.Bot.HunterMemoryRecall
	return rng:next() < recall
end

function HunterBrain.decide(cfg: any, candidates: { Candidate }, rng: Rng, rookie: boolean): Decision
	local bestId: string? = nil
	local best = -math.huge
	for _, c in candidates do
		local s = HunterBrain.score(cfg, c) + rng:next() * 0.4
		if s > best then
			best = s
			bestId = c.id
		end
	end
	if bestId == nil then
		return { action = "patrol", id = nil, score = 0 }
	end
	local threshold = cfg.Bot.SwingThreshold
	if rookie then
		threshold *= 1.25
	end
	if best >= threshold then
		return { action = "swing", id = bestId, score = best }
	elseif best >= threshold * 0.35 then
		return { action = "investigate", id = bestId, score = best }
	end
	return { action = "patrol", id = nil, score = best }
end

return HunterBrain
