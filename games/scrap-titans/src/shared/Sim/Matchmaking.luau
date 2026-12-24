--!strict
-- CPU/Power-tier matchmaking with instant bot fill and a rookie bracket. Pure.

export type Entrant = { id: number, cpu: number, matches: number, isBot: boolean }

export type Difficulty = {
	accuracy: number, -- 0..1, scales aim spread
	reaction: number, -- seconds before engaging a new target
	damageMult: number,
	preferRange: number,
	aggression: number,
	lag: number?, -- seconds its aim trails a moving target, so moving is the way to be missed
	brave: boolean?, -- never backs off (rookie fights stay in your face)
}

local Matchmaking = {}

function Matchmaking.tier(tiers: { number }, cpu: number): number
	for i, cap in tiers do
		if cpu <= cap then
			return i
		end
	end
	return #tiers
end

function Matchmaking.tierCap(tiers: { number }, tier: number): number
	local cap = tiers[math.clamp(tier, 1, #tiers)]
	if cap > 5000 then
		return (tiers[#tiers - 1] or 460) + 140
	end
	return cap
end

function Matchmaking.isRookie(matches: number, rookieMatches: number): boolean
	return matches < rookieMatches
end

-- Enemy difficulty. Rookies face bots that miss more and hit softer; the very
-- first match is a guaranteed-win warmup (mercy) and allies stay competent.
function Matchmaking.difficulty(tier: number, rookie: boolean, firstMatch: boolean, ally: boolean): Difficulty
	if ally then
		if rookie then
			-- Squadmates keep the other side busy; the newcomer lands the wrecks.
			return {
				accuracy = 0.45,
				reaction = 1,
				damageMult = if firstMatch then 0.4 else 0.55,
				preferRange = 60,
				aggression = 0.6,
				brave = true,
			}
		end
		return { accuracy = 0.72, reaction = 0.6, damageMult = 1, preferRange = 70, aggression = 0.7 }
	end
	if firstMatch then
		return { accuracy = 0.25, reaction = 1.6, damageMult = 0.35, preferRange = 46, aggression = 0.6, brave = true }
	end
	if rookie then
		return { accuracy = 0.42, reaction = 1.1, damageMult = 0.6, preferRange = 58, aggression = 0.6, brave = true }
	end
	local a = math.clamp(0.55 + 0.05 * tier, 0.55, 0.85)
	return { accuracy = a, reaction = 0.7, damageMult = 1, preferRange = 75, aggression = 0.65 }
end

-- Fills two teams to `size`. Humans go to team 1 first (co-op vs bots), then alternate
-- to balance when there are many humans. Returns team lists with bot placeholders.
function Matchmaking.fill(humans: { Entrant }, size: number, botCpu: number): ({ Entrant }, { Entrant })
	local a: { Entrant } = {}
	local b: { Entrant } = {}
	for i, h in humans do
		if #humans <= size // 2 + 1 or i % 2 == 1 then
			if #a < size then
				table.insert(a, h)
			else
				table.insert(b, h)
			end
		else
			if #b < size then
				table.insert(b, h)
			else
				table.insert(a, h)
			end
		end
	end
	local nextBot = -1
	while #a < size do
		table.insert(a, { id = nextBot, cpu = botCpu, matches = 99, isBot = true })
		nextBot -= 1
	end
	while #b < size do
		table.insert(b, { id = nextBot, cpu = botCpu, matches = 99, isBot = true })
		nextBot -= 1
	end
	return a, b
end

-- Bots build to the match tier's budget, never above it.
function Matchmaking.botBudget(tiers: { number }, tier: number, rookie: boolean): number
	local cap = Matchmaking.tierCap(tiers, tier)
	local floor = if tier > 1 then tiers[tier - 1] else math.floor(cap * 0.7)
	local budget = math.floor((cap + floor) / 2)
	if rookie then
		budget = math.min(budget, math.floor(cap * 0.85))
	end
	return budget
end

return Matchmaking
