--!strict
-- Boo: he sniffed you, found nothing and turned his back. For a few seconds you may jump out at him.
-- It pays and costs the clock time, but then he knows where you are. Pure rules, the server passes the facts.

local Boo = {}

-- May this toy shout now? `openUntil` is set when a sniff ends clean.
function Boo.allowed(cfg: any, now: number, openUntil: number, distance: number): boolean
	return now < openUntil and distance <= cfg.Boo.Reach
end

-- How long he stays dizzy. A person in the coat is let go sooner than the bot.
function Boo.dizzy(cfg: any, human: boolean): number
	return if human then cfg.Boo.StunHuman else cfg.Boo.Stun
end

-- Would a bot toy jump out at a person who walks past with his back turned? `behind` is -1 straight behind
-- him, 1 in front of his nose. `roll` is a 0..1 random number.
function Boo.dares(cfg: any, distance: number, behind: number, sinceLast: number, done: number, roll: number): boolean
	local c = cfg.Boo
	return distance <= c.BotReach
		and behind < -0.35
		and done < c.BotMax
		and sinceLast >= c.BotGap
		and roll < c.BotChance
end

return Boo
