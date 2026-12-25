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

-- Hide clock only begins once at least one arrived player has dismissed the title curtains.
function Boo.canStartHide(arrivedHumans: number, curtainReadyHumans: number): boolean
	return arrivedHumans > 0 and curtainReadyHumans > 0
end

export type PassChoice = {
	coins: number,
	xp: number,
	reveals: boolean,
	speedBoost: number,
	stunsHunter: boolean,
}

-- Risk-reward choice on every Collector pass: Stay Still (safe), Sly Shift (relocate), or Boo (bold stun).
function Boo.passChoice(cfg: any, action: "still" | "shift" | "boo", passes: number): PassChoice
	local streak = math.max(1, passes)
	local booCoins = (cfg.Boo and cfg.Boo.Coins) or 40
	local booXp = (cfg.Boo and cfg.Boo.Xp) or 60
	if action == "boo" then
		return {
			coins = booCoins,
			xp = booXp,
			reveals = true,
			speedBoost = 1.25,
			stunsHunter = true,
		}
	elseif action == "shift" then
		return {
			coins = math.min(booCoins - 1, math.max(2, math.floor(booCoins * 0.6) + math.min(streak, 3))),
			xp = math.max(5, math.floor(booXp * 0.6)),
			reveals = false,
			speedBoost = 1.45,
			stunsHunter = false,
		}
	end
	return {
		coins = math.max(1, math.floor(booCoins * 0.25)),
		xp = math.max(2, math.floor(booXp * 0.25)),
		reveals = false,
		speedBoost = 0,
		stunsHunter = false,
	}
end

return Boo
