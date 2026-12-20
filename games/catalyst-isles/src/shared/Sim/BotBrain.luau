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

return BotBrain
