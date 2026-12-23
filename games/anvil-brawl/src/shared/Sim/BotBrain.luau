--!strict
-- Pure decision function for bot allies, enemies and duelists.

export type Sense = {
	hp: number,
	maxHp: number,
	dist: number?, -- distance to current target, nil if none
	reach: number,
	ready: boolean, -- swing cooldown elapsed
	boostReady: boolean,
	hasBoost: boolean,
	danger: boolean, -- standing inside a telegraph
	role: "ally" | "enemy" | "duelist",
	hold: boolean?, -- a duelist in reach that is waiting for its opening
	roll: number, -- [0,1) randomness from caller
}
export type Action = "idle" | "chase" | "swing" | "boost" | "retreat" | "dodge" | "strafe"

local BotBrain = {}

function BotBrain.decide(s: Sense): Action
	if s.danger then
		return "dodge"
	end
	if s.dist == nil then
		return "idle"
	end
	local dist = s.dist :: number
	local hpFrac = s.hp / math.max(1, s.maxHp)
	if s.role ~= "enemy" and hpFrac < 0.25 and not s.ready and s.roll < 0.6 then
		return "retreat"
	end
	if dist <= s.reach then
		if s.ready then
			return "swing"
		end
		if s.role == "duelist" and s.roll < (if s.hold then 0.8 else 0.35) then
			return "strafe"
		end
		return "chase"
	end
	if s.hasBoost and s.boostReady and dist > s.reach * 2.5 and dist < 40 then
		return "boost"
	end
	return "chase"
end

return BotBrain
