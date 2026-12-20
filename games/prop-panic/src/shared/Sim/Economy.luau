--!strict
-- 28-day economy model for a player archetype. Pure: Profile, Progression,
-- Rewards, Merchant, Mutations and an rng factory are injected.

export type Deps = {
	Profile: any,
	Progression: any,
	Rewards: any,
	Merchant: any,
	Mutations: any,
	newRng: (seed: number) -> any,
}

export type Options = {
	minutesPerDay: number,
	days: number?,
	seed: number?,
	roundSeconds: number?,
	propWinRate: number?,
	hunterShare: number?, -- fraction of rounds played as hunter
}

export type DayLog = {
	day: number,
	coins: number,
	earned: number,
	spent: number,
	level: number,
	classes: number,
	skins: number,
	trophies: number,
	complete: boolean,
	minBalance: number,
}

export type Result = {
	days: { DayLog },
	completeDay: number?, -- first day every finite item is owned
	nextGoal: string?, -- a finite goal still open at the end
	profile: any,
}

local Economy = {}

local function countKeys(t: { [string]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Finite content: classes, every skin, the hand-made level track, every form, day layer.
function Economy.openGoal(cfg: any, deps: Deps, p: any, now: number): string?
	for _, c in cfg.Classes do
		if not p.classes[c.id] then
			return "class " .. c.id
		end
	end
	local top = deps.Progression.highestTableLevel(cfg)
	if p.level < top then
		return "reach level " .. top
	end
	for _, s in cfg.Skins do
		if (p.skins[s.id] or 0) < 1 then
			return "skin " .. s.id
		end
	end
	for _, k in cfg.PropKinds do
		if not p.forms[k] then
			return "form " .. k
		end
	end
	if deps.Profile.daysSinceJoin(p, now) < 4 then
		return "day-4 layer"
	end
	return nil
end

function Economy.simulate(cfg: any, deps: Deps, opts: Options): Result
	local Profile = deps.Profile
	local days = opts.days or 28
	local rng = deps.newRng(opts.seed or 1)
	local roundSeconds = opts.roundSeconds or 195
	local cycle = roundSeconds + cfg.Round.ResultsSeconds + cfg.Round.IntermissionSeconds
	local winRate = opts.propWinRate or 0.5
	local hunterShare = opts.hunterShare or 0.2
	local start = 1767225600 -- a fixed Thursday; the model only uses differences
	local p = Profile.new(start)
	local logs: { DayLog } = {}
	local completeDay: number? = nil
	local kindIndex = 1

	for day = 1, days do
		local now = start + (day - 1) * 86400 + 18 * 3600
		local before = p.coins
		local earned, spent = 0, 0
		local minBalance = p.coins

		earned += Profile.login(cfg, p, now)
		Profile.collectCrates(cfg, p, now)
		while p.readyCrates > 0 do
			local _, c = Profile.openCrate(cfg, p, rng)
			earned += c
		end

		local rounds = math.floor(opts.minutesPerDay * 60 / cycle)
		for _ = 1, rounds do
			local isHunter = rng:chance(hunterShare)
			local stats = {
				role = if isHunter then "hunter" else "prop",
				won = rng:chance(if isHunter then 1 - winRate else winRate),
				keys = if isHunter then 0 else rng:int(0, 2),
				rescues = if isHunter then 0 else (if rng:chance(0.2) then 1 else 0),
				catches = if isHunter then rng:int(1, 4) else 0,
				taunts = if isHunter then 0 else rng:int(0, 3),
				lightsOut = rng:chance(cycle / 3600),
				rareForm = false,
				friends = 0,
				rookie = Profile.isRookie(cfg, p),
			}
			if not isHunter then
				-- Two disguises per round on average: Propdex progress and rare rolls.
				for _ = 1, 2 do
					local kind = cfg.PropKinds[kindIndex]
					kindIndex = kindIndex % #cfg.PropKinds + 1
					if rng:chance(0.5) then
						p.forms[kind] = true
					end
					local m = deps.Mutations.roll(cfg, rng, p.pity, kind, nil)
					if m then
						stats.rareForm = true
						p.rareForms[m .. kind] = true
						p.skins[m] = (p.skins[m] or 0) + 1
					end
				end
			end
			local pay = deps.Rewards.payout(cfg, stats)
			p.coins += pay.coins
			earned += pay.coins
			p.rounds += 1
			local grants = Profile.addXp(cfg, deps.Progression, p, pay.xp)
			for _, g in grants do
				if g.kind == "coins" then
					earned += g.amount or 0
				end
			end
		end

		-- Spending policy of a sensible player.
		for _, c in cfg.Classes do
			local cost = c.price
			if Profile.buyClass(cfg, p, c.id) then
				spent += cost
			end
		end
		local stock = deps.Merchant.stock(cfg, deps.newRng, now)
		for _, offer in stock do
			if offer.kind == "skin" and (p.skins[offer.id] or 0) < 1 and Profile.spend(p, offer.price) then
				p.skins[offer.id] = 1
				spent += offer.price
			end
		end
		minBalance = math.min(minBalance, p.coins)
		if #p.crates < p.crateSlots then
			local c0 = p.coins
			if Profile.startCrate(cfg, p, now) then
				spent += c0 - p.coins
			end
		end
		-- Endless sink once the finite shelf is bought out.
		while p.coins >= Profile.trophyPrice(cfg, p.trophies) + 300 do
			local price = Profile.trophyPrice(cfg, p.trophies)
			Profile.buyTrophy(cfg, p)
			spent += price
		end
		minBalance = math.min(minBalance, p.coins)

		local complete = Economy.openGoal(cfg, deps, p, now) == nil
		if complete and completeDay == nil then
			completeDay = day
		end
		table.insert(logs, {
			day = day,
			coins = p.coins,
			earned = earned,
			spent = spent,
			level = p.level,
			classes = countKeys(p.classes),
			skins = countKeys(p.skins),
			trophies = p.trophies,
			complete = complete,
			minBalance = math.min(minBalance, before),
		})
	end

	local endNow = start + days * 86400
	return { days = logs, completeDay = completeDay, nextGoal = Economy.openGoal(cfg, deps, p, endNow), profile = p }
end

return Economy
