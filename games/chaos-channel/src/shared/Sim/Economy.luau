--!strict
-- 28-day player economy model. Plays abstract episodes (outcomes drawn from the rookie/normal
-- distributions MatchSim produces), pays them through Progression, and spends coins the way a
-- player would: Workshop jobs, Wardrobe crates, Prop Cart deals. Weekly challenges and Prime Time
-- feed in through Schedule. deps = { Rng, Progression, Mutations, Schedule, Workshop, Profile }.

export type Plan = {
	minutesPerDay: number,
	days: number,
	seed: number,
	otherHumans: number, -- friends usually online with them (co-play bonus)
	startHourOffset: number, -- seconds into the day they log in
}

export type DaySnap = {
	day: number,
	coins: number,
	level: number,
	outfits: number,
	mutations: number,
	earned: number,
	spent: number,
	episodes: number,
	coinsPerEpisode: number,
	complete: boolean,
	goals: { string },
}

export type Report = {
	days: { DaySnap },
	minCoins: number,
	completedOnDay: number?,
	totalEarned: number,
	totalSpent: number,
	marshDay: number?,
	perkDay: number?,
}

local Economy = {}

local EPISODE_SECONDS = 330
local DAY = 86400

function Economy.goals(config: any, deps: any, p: any): { string }
	local goals = {}
	if p.level < config.Progression.MaxUnlockLevel then
		local lvl, u = deps.Progression.nextUnlock(config.Progression, config.Unlocks, p.level)
		table.insert(goals, `Level {lvl}: {u.label}`)
	end
	for id in config.Outfits do
		if not deps.Profile.ownsOutfit(p, id) then
			table.insert(goals, "Collect every outfit")
			break
		end
	end
	for _, m in config.Mutations do
		if not p.mutationsSeen[m.id] then
			table.insert(goals, "Find every mutation")
			break
		end
	end
	return goals
end

function Economy.simulate(deps: any, config: any, plan: Plan): Report
	local Rng, Progression, Mutations, Schedule, Workshop, Profile =
		deps.Rng, deps.Progression, deps.Mutations, deps.Schedule, deps.Workshop, deps.Profile
	local rng = Rng.new(plan.seed)
	local start = 1_766_000_000 -- fixed calendar anchor (a Monday-ish), only differences matter
	local p = Profile.new(start + plan.startHourOffset)
	local R = config.Rewards
	local rollCfg = config
	local minCoins = 0
	local totalEarned, totalSpent = 0, 0
	local completedOnDay: number? = nil
	local marshDay: number? = nil
	local perkDay: number? = nil
	local days: { DaySnap } = {}
	local weekly = { week = -1, done = {} :: { [string]: number }, claimed = {} :: { [string]: boolean } }

	local function earn(c: number)
		p.coins += c
		totalEarned += c
	end
	local function spend(c: number): boolean
		if Profile.spend(p, c) then
			totalSpent += c
			minCoins = math.min(minCoins, p.coins)
			return true
		end
		return false
	end
	local function grantItem(luck: number?)
		local item, pity = Mutations.rollItem(rollCfg, rng, p.pity, luck)
		p.pity = pity
		Profile.addItem(p, item.outfit, item.mutation)
	end
	local function onLevels(reached: { number })
		for _, lvl in reached do
			local u = Progression.unlockAt(config.Progression, config.Unlocks, lvl)
			if u then
				if u.kind == "outfit" then
					Profile.addItem(p, u.id, nil)
				elseif u.kind == "crate" then
					grantItem(if u.id == "Encore" then config.Crates.Encore.luck else nil)
				elseif u.kind == "slot" then
					p.workshopSlots += 1
				elseif u.kind == "emote" then
					p.emotes[u.id] = true
				elseif u.kind == "theme" then
					p.themes[u.id] = true
				end
			end
		end
	end

	for day = 1, plan.days do
		local dayStart = start + (day - 1) * DAY + plan.startHourOffset
		local now = dayStart
		local earnedBefore, spentBefore = totalEarned, totalSpent
		local accountDay = Schedule.accountDay(p.firstJoin, now)
		if accountDay >= config.Days.MarshUnlockDay and marshDay == nil then
			marshDay = day
		end
		if accountDay >= config.Director.Perks.Overclock.unlockDay and perkDay == nil then
			perkDay = day
		end
		-- weekly reset
		local week = Schedule.weekEpoch(now, config.Weekly.EpochOffset)
		if week ~= weekly.week then
			weekly = { week = week, done = {}, claimed = {} }
		end
		-- collect overnight jobs
		for _, j in Workshop.collect(p.workshop, now) do
			grantItem(j.luck)
		end
		-- the Prop Cart: buy the first missing outfit we can afford (keep a workshop reserve)
		local function shopMerchant()
			local epoch = Schedule.merchantEpoch(now, config.Merchant.RotationSeconds)
			local stock = Schedule.merchantStock(
				Rng,
				epoch,
				config.CratePool,
				config.Outfits,
				config.Merchant.PriceByRarity,
				config.Mutations,
				config.Merchant.Slots,
				config.Merchant.MutationChance
			)
			for i, s in stock do
				local key = `{epoch}:{i}`
				local wanted = not Profile.ownsOutfit(p, s.outfit) or (s.mutation and not p.mutationsSeen[s.mutation])
				if wanted and not p.boughtEpoch[key] and p.coins >= s.price + 120 then
					if spend(s.price) then
						p.boughtEpoch[key] = true
						Profile.addItem(p, s.outfit, s.mutation)
					end
				end
			end
		end

		local sessionSeconds = plan.minutesPerDay * 60
		local episodes = 0
		local nextMerchantCheck = now
		local quickJobsDone = 0
		while now - dayStart + EPISODE_SECONDS <= sessionSeconds + 60 do
			episodes += 1
			local rookie = p.matches < config.Match.RookieMatches
			local prime = Schedule.isPrimeTime(now, config.PrimeTime.WindowMinutes)
			local duration = 270 + rng:next() * 140
			local pay
			if p.tokens >= config.Director.TokenCost and rng:next() < 0.3 then
				p.tokens -= config.Director.TokenCost
				p.directed += 1
				weekly.done.Director = (weekly.done.Director or 0) + 1
				pay = Progression.episodePayout(R, {
					role = "director",
					directorEvents = 8 + rng:int(0, 8),
					primeTime = prime,
					otherHumans = plan.otherHumans,
				})
			else
				-- placement: rookies ride with a Co-Star (top 3 most games); later it is a 1-in-10 field
				local placement = if rookie then rng:int(1, 4) else rng:int(1, 10)
				local survived = duration * (11 - placement) / 10
				local kills = if rookie then 1 + rng:int(0, 1) else math.max(0, rng:int(-1, 3))
				pay = Progression.episodePayout(R, {
					role = "contestant",
					placement = placement,
					kills = kills,
					survivedSeconds = survived,
					episodeSeconds = duration,
					primeTime = prime,
					otherHumans = plan.otherHumans,
					firstEverElimination = kills > 0 and p.kills == 0,
				})
				p.kills += kills
				p.chests += 6
				weekly.done.Kills = (weekly.done.Kills or 0) + kills
				weekly.done.Chests = (weekly.done.Chests or 0) + 6
				if placement <= 3 then
					weekly.done.TopThree = (weekly.done.TopThree or 0) + 1
				end
			end
			p.matches += 1
			p.tokens += pay.tokens
			earn(pay.coins)
			onLevels(Progression.addXp(config.Progression, p :: any, pay.xp))
			now += duration + config.Match.ResultsSeconds + config.Match.IntermissionSeconds
			-- weekly claims
			for _, ch in config.Weekly.Challenges do
				if not weekly.claimed[ch.id] and (weekly.done[ch.id] or 0) >= ch.goal then
					weekly.claimed[ch.id] = true
					earn(config.Weekly.RewardCoins // #config.Weekly.Challenges)
				end
			end
			-- intermission spending
			for _, j in Workshop.collect(p.workshop, now) do
				grantItem(j.luck)
				quickJobsDone += 1
			end
			if now >= nextMerchantCheck then
				shopMerchant()
				nextMerchantCheck = now + config.Merchant.RotationSeconds
			end
			if #p.workshop < p.workshopSlots and sessionSeconds - (now - dayStart) > 1800 then
				local cfg = config.Workshop.Jobs.Quick
				if Workshop.canStart(p.workshop, p.workshopSlots, p.coins, cfg) and spend(cfg.cost) then
					Workshop.start(p.workshop, "Quick", cfg, now)
				end
			end
			while p.coins >= config.Crates.Wardrobe.price + config.Workshop.Jobs.Overnight.cost + 100 do
				spend(config.Crates.Wardrobe.price)
				grantItem(nil)
			end
		end
		-- log off: fill every bench with an overnight job
		while #p.workshop < p.workshopSlots do
			local cfg = config.Workshop.Jobs.Overnight
			if not (Workshop.canStart(p.workshop, p.workshopSlots, p.coins, cfg) and spend(cfg.cost)) then
				break
			end
			Workshop.start(p.workshop, "Overnight", cfg, now)
		end
		local goals = Economy.goals(config, deps, p)
		local complete = #goals == 0
		if complete and completedOnDay == nil then
			completedOnDay = day
		end
		table.insert(days, {
			day = day,
			coins = p.coins,
			level = p.level,
			outfits = Profile.uniqueOutfits(p),
			mutations = (function()
				local n = 0
				for _ in p.mutationsSeen do
					n += 1
				end
				return n
			end)(),
			earned = totalEarned - earnedBefore,
			spent = totalSpent - spentBefore,
			episodes = episodes,
			coinsPerEpisode = (totalEarned - earnedBefore) / math.max(1, episodes),
			complete = complete,
			goals = goals,
		})
	end
	return {
		days = days,
		minCoins = minCoins,
		completedOnDay = completedOnDay,
		totalEarned = totalEarned,
		totalSpent = totalSpent,
		marshDay = marshDay,
		perkDay = perkDay,
	}
end

return Economy
