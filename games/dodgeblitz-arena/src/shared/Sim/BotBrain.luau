--!strict
-- Bot decisions, shared by the live server bots and the Lune match sim.
-- Pure: observations in, one decision out. Randomness is injected as a 0..1 function.

export type ThrowStyle = "straight" | "curveL" | "curveR" | "lob"

export type V3 = { x: number, y: number, z: number }

export type Skill = {
	reaction: number,
	catchMean: number,
	catchSpread: number,
	catchAttempt: number,
	dodgeChance: number,
	throwDelay: number,
	lead: number,
	fakeChance: number,
	biteChance: number,
	passChance: number,
	curlChance: number,
	curveChance: number,
}

export type Other = {
	id: string,
	pos: V3,
	holding: boolean,
	curled: boolean,
	isPlayer: boolean,
	rookie: boolean?,
}

export type Obs = {
	pos: V3,
	holding: boolean,
	holdingAlly: boolean, -- holding a curled teammate (cannonball)
	holdTime: number,
	enemies: { Other },
	allies: { Other },
	looseBalls: { { id: string, pos: V3 } },
	side: number, -- -1 or 1 for team halves, 0 for free-for-all
	center: V3,
	halfWidth: number,
	halfDepth: number,
	canCurl: boolean,
	passive: boolean, -- warmup rubber-band: do not attack
	lastFake: number, -- seconds since this bot last faked
}

export type Decision = {
	kind: "throw" | "pass" | "fake" | "curl" | "moveTo" | "idle",
	target: string?,
	pos: V3?,
	style: ThrowStyle?,
	charge: number?,
	soft: boolean?, -- deliberately harmless lob that hands the ball over (warmup)
}

export type Reaction = { kind: "catch", lateness: number } | { kind: "dash" } | { kind: "bite" } | { kind: "none" }

local BotBrain = {}

local function dist(a: V3, b: V3): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

local function nearest(pos: V3, list: { Other }, filter: ((Other) -> boolean)?): Other?
	local best: Other? = nil
	local bestD = math.huge
	for _, o in list do
		if filter == nil or filter(o) then
			local d = dist(pos, o.pos)
			if d < bestD then
				best, bestD = o, d
			end
		end
	end
	return best
end

-- A point on the bot's own half, close enough to the line that both teams can read each other.
local function strafePoint(obs: Obs, rand: () -> number): V3
	local c = obs.center
	local x: number
	if obs.side == 0 then
		x = c.x + (rand() * 2 - 1) * obs.halfWidth * 0.75
	else
		x = c.x + obs.side * (obs.halfWidth * (0.1 + rand() * 0.28))
	end
	local z = c.z + (rand() * 2 - 1) * obs.halfDepth * 0.8
	return { x = x, y = obs.pos.y, z = z }
end

local function onMySide(obs: Obs, p: V3): boolean
	if obs.side == 0 then
		return true
	end
	-- a little past the midline is fine
	return (p.x - obs.center.x) * obs.side > -6
end

local function pickStyle(skill: Skill, rand: () -> number): ThrowStyle
	local roll = rand()
	if roll < skill.curveChance then
		return if rand() < 0.5 then "curveL" else "curveR"
	elseif roll < skill.curveChance + 0.08 then
		return "lob"
	end
	return "straight"
end

function BotBrain.decide(skill: Skill, obs: Obs, rand: () -> number): Decision
	if obs.holding then
		local target = nearest(obs.pos, obs.enemies, function(o)
			return not o.curled
		end)
		if obs.holdingAlly then
			if target and obs.holdTime > 0.5 then
				return { kind = "throw", target = target.id, style = "straight", charge = 1 }
			end
			return { kind = "idle" }
		end
		if obs.passive then
			if target and obs.holdTime > skill.throwDelay then
				return { kind = "throw", target = target.id, style = "lob", charge = 0, soft = true }
			end
			return { kind = "moveTo", pos = strafePoint(obs, rand) }
		end
		if obs.holdTime < skill.throwDelay * (0.75 + rand() * 0.5) then
			if rand() < 0.3 then
				return { kind = "moveTo", pos = strafePoint(obs, rand) }
			end
			return { kind = "idle" }
		end
		local open = nearest(obs.pos, obs.allies, function(o)
			return not o.holding and not o.curled
		end)
		if open and rand() < skill.passChance then
			return { kind = "pass", target = open.id }
		end
		if target and obs.lastFake > 2.5 and rand() < skill.fakeChance then
			return { kind = "fake", target = target.id }
		end
		if target then
			return { kind = "throw", target = target.id, style = pickStyle(skill, rand), charge = 0.4 + rand() * 0.6 }
		end
		return { kind = "idle" }
	end

	-- empty hands: help a curled teammate first
	local curled = nearest(obs.pos, obs.allies, function(o)
		return o.curled
	end)
	if curled and dist(obs.pos, curled.pos) < 60 then
		return { kind = "moveTo", pos = curled.pos }
	end
	-- curl up when an empty-handed ally is close enough to throw us
	if obs.canCurl and not obs.passive then
		local thrower = nearest(obs.pos, obs.allies, function(o)
			return not o.holding and not o.curled and not o.isPlayer
		end)
		if thrower and dist(obs.pos, thrower.pos) < 25 and rand() < skill.curlChance then
			return { kind = "curl" }
		end
	end
	local bestBall, bestD = nil :: { id: string, pos: V3 }?, math.huge
	for _, b in obs.looseBalls do
		if onMySide(obs, b.pos) then
			local d = dist(obs.pos, b.pos)
			if d < bestD then
				bestBall, bestD = b, d
			end
		end
	end
	if bestBall then
		-- a teammate closer to it will grab it; keep spacing instead
		local closer = nearest(bestBall.pos, obs.allies, function(o)
			return not o.holding and not o.curled
		end)
		if closer == nil or dist(closer.pos, bestBall.pos) > bestD - 2 or rand() < 0.35 then
			return { kind = "moveTo", pos = bestBall.pos }
		end
	end
	return { kind = "moveTo", pos = strafePoint(obs, rand) }
end

-- How a bot responds to a ball (or a fake) coming at it.
-- flightTime lets very fast shots beat slow reactions.
function BotBrain.react(skill: Skill, rand: () -> number, isFake: boolean, flightTime: number, easy: boolean?): Reaction
	if isFake then
		if rand() < skill.biteChance then
			return { kind = "bite" }
		end
		return { kind = "none" }
	end
	local attempt = skill.catchAttempt
	if flightTime < skill.reaction then
		attempt *= 0.4
	end
	if easy then
		-- rookie bracket: bots go easy on rookies' throws
		attempt *= 0.5
	end
	if rand() < attempt then
		local lateness = skill.catchMean + (rand() + rand() - 1) * skill.catchSpread * 1.5
		return { kind = "catch", lateness = lateness }
	end
	if rand() < skill.dodgeChance and flightTime > skill.reaction * 0.6 then
		return { kind = "dash" }
	end
	return { kind = "none" }
end

-- Chance a throw misses a moving bot because of imperfect lead (abstract sim only;
-- the live game uses real positions).
function BotBrain.leadMiss(skill: Skill): number
	return (1 - skill.lead) * 0.35
end

return BotBrain
