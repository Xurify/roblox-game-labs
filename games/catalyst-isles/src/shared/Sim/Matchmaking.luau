--!strict
-- Ranked brackets, bot fill, rookie protection and Elo.

export type BotTier = { label: string, healthScale: number, castScale: number, aggression: number }

local Matchmaking = {}

function Matchmaking.botsNeeded(teamSize: number, humansPerTeam: { number }): { number }
	local out = {}
	for i, humans in humansPerTeam do
		out[i] = math.max(0, teamSize - humans)
	end
	return out
end

function Matchmaking.isRookie(rankedPlayed: number, rookieMatches: number): boolean
	return rankedPlayed < rookieMatches
end

-- Rookies face soft bots; a losing streak eases aggression (rubber-banding); ratings scale up.
function Matchmaking.botTier(rating: number, rookie: boolean, lossStreak: number): BotTier
	if rookie then
		return { label = "Rookie", healthScale = 0.55, castScale = 1.6, aggression = 0.45 }
	end
	local skill = math.clamp((rating - 900) / 600, 0, 1)
	local ease = math.clamp(lossStreak * 0.12, 0, 0.36)
	local aggression = math.clamp(0.55 + 0.4 * skill - ease, 0.3, 1)
	local label = if skill > 0.66 then "Veteran" elseif skill > 0.33 then "Adept" else "Initiate"
	return { label = label, healthScale = 0.8 + 0.4 * skill, castScale = 1.25 - 0.35 * skill, aggression = aggression }
end

function Matchmaking.expected(ra: number, rb: number): number
	return 1 / (1 + 10 ^ ((rb - ra) / 400))
end

function Matchmaking.elo(ra: number, rb: number, score: number, k: number): number
	return math.floor(ra + k * (score - Matchmaking.expected(ra, rb)) + 0.5)
end

return Matchmaking
