--!strict
-- Round payout math shared by the server and the economy/pacing sims. Pure.

export type RoundStats = {
	role: "prop" | "hunter",
	won: boolean,
	keys: number,
	rescues: number,
	catches: number,
	taunts: number,
	lightsOut: boolean,
	rareForm: boolean,
	friends: number, -- other humans in the round (co-play)
	rookie: boolean,
}

export type Payout = { coins: number, xp: number, multiplier: number }

local Rewards = {}

function Rewards.coPlayMultiplier(cfg: any, friends: number): number
	return 1 + math.min(cfg.Rewards.CoPlayBonusCap, friends * cfg.Rewards.CoPlayBonusPerFriend)
end

-- Coins and xp already earned live during the round (keys, catches) are
-- included here so the end screen shows one total; the server pays the
-- live parts immediately and the remainder at the end.
function Rewards.liveKey(cfg: any): (number, number)
	return cfg.Rewards.KeyCoins, cfg.Rewards.KeyXp
end

function Rewards.payout(cfg: any, s: RoundStats): Payout
	local r = cfg.Rewards
	local coins = r.ParticipationCoins
	local xp = r.ParticipationXp
	if s.role == "prop" then
		coins += s.keys * r.KeyCoins + s.rescues * r.RescueCoins + math.min(s.taunts, cfg.Prop.TauntMaxPerRound) * cfg.Prop.TauntCoins
		xp += s.keys * r.KeyXp + s.rescues * r.RescueXp
		if s.won then
			coins += r.SurviveCoins
			xp += r.SurviveXp
		end
	else
		coins += s.catches * r.CatchCoins
		xp += s.catches * r.CatchXp
		if s.won then
			coins += r.HunterWinCoins
			xp += r.HunterWinXp
		end
	end
	local mult = Rewards.coPlayMultiplier(cfg, s.friends)
	if s.lightsOut then
		mult *= r.LightsOutMultiplier
	end
	if s.rareForm then
		mult *= r.RareFormMultiplier
	end
	local xpMult = mult
	if s.rookie then
		xpMult *= r.RookieXpBoost
	end
	return { coins = math.floor(coins * mult), xp = math.floor(xp * xpMult), multiplier = mult }
end

return Rewards
