--!strict
-- Bot spell choice: detonate an aura when possible, otherwise prime one an ally can cash in.

export type Reaction = { power: number, armorBreak: number }
export type Engine = {
	lookupAura: (self: any, incoming: string, aura: string) -> any,
	lookupSurface: (self: any, incoming: string, surface: string) -> any,
}
export type Choice = { element: string, intent: string, score: number }

local BotBrain = {}

-- raidFocus weights armor break (raids); setupBias makes "primer" bots favor laying auras.
function BotBrain.choose(
	engine: Engine,
	gauntlets: { string },
	targetAura: string?,
	targetSurface: string,
	allyElements: { string },
	raidFocus: boolean,
	setupBias: number
): Choice
	local best: Choice = { element = gauntlets[1], intent = "poke", score = -1 }
	for _, e in gauntlets do
		local score, intent = 1, "poke"
		local direct: Reaction? = if targetAura then engine:lookupAura(e, targetAura) else nil
		local ground: Reaction? = engine:lookupSurface(e, targetSurface)
		if direct then
			score = 10 * direct.power + (if raidFocus then 8 * direct.armorBreak else 0)
			intent = "detonate"
		elseif ground then
			score = 5 * ground.power
			intent = "ground"
		end
		if targetAura == nil then
			-- Prime: lay aura e that a teammate's element reacts with strongly.
			for _, ally in allyElements do
				local r: Reaction? = engine:lookupAura(ally, e)
				if r then
					local s = (6 * r.power + (if raidFocus then 6 * r.armorBreak else 0)) * setupBias
					if s > score then
						score, intent = s, "prime"
					end
				end
			end
		end
		if score > best.score or (score == best.score and e < best.element) then
			best = { element = e, intent = intent, score = score }
		end
	end
	return best
end

local ROOKIE_PAIRS: { { { string } } } = {
	{ { "Fire", "Wind" }, { "Frost", "Water" } },
	{ { "Storm", "Water" }, { "Stone", "Fire" } },
	{ { "Toxic", "Frost" }, { "Fire", "Wind" } },
}

-- Returns two rookie loadouts with contrasting elements so newcomers immediately encounter reactions.
function BotBrain.rookiePair(step: number): { { string } }
	local idx = ((math.max(1, step) - 1) % #ROOKIE_PAIRS) + 1
	return ROOKIE_PAIRS[idx]
end

-- Computes blast cloud transparency veil so explosions never hide either the player or a rival fighter.
function BotBrain.blastVeil(
	eyeX: number,
	eyeY: number,
	eyeZ: number,
	atX: number,
	atY: number,
	atZ: number,
	radius: number,
	fighters: { { x: number, y: number, z: number } }
): number
	local maxVeil = 0
	for _, fighter in fighters do
		local lx = fighter.x - eyeX
		local ly = fighter.y - eyeY
		local lz = fighter.z - eyeZ
		local lenSq = lx * lx + ly * ly + lz * lz
		if lenSq > 1 then
			local along = math.clamp(((atX - eyeX) * lx + (atY - eyeY) * ly + (atZ - eyeZ) * lz) / lenSq, 0, 1)
			local px = eyeX + lx * along - atX
			local py = eyeY + ly * along - atY
			local pz = eyeZ + lz * along - atZ
			local off = math.sqrt(px * px + py * py + pz * pz)
			local veil = 0.78 * math.clamp(1 - (off - radius) / 6, 0, 1)
			if veil > maxVeil then
				maxVeil = veil
			end
		end
	end
	return maxVeil
end

-- Rivals bait and break chains: when primed with an aura, they evade the follow-up and look for a counter-cast.
function BotBrain.counterChain(
	selfAura: string?,
	targetAura: string?,
	ready: { string },
	engine: Engine
): { evade: boolean, counterElement: string? }
	if selfAura == nil then
		return { evade = false, counterElement = nil }
	end
	local counter: string? = nil
	if targetAura then
		for _, element in ready do
			if engine:lookupAura(element, targetAura) then
				counter = element
				break
			end
		end
	end
	if counter == nil then
		for _, element in ready do
			if element == "Wind" or element == "Water" or element == "Frost" then
				counter = element
				break
			end
		end
	end
	return { evade = true, counterElement = counter }
end

return BotBrain
