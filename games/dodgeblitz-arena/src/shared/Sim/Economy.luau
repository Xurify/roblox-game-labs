--!strict
-- Rewards, lockboxes, merchant rotation, mutation rolls and the world-event clock.
-- Pure: config, time and randomness are passed in.

local Economy = {}

export type RoundStats = {
	won: boolean,
	kos: number,
	catches: number,
	firstWin: boolean,
	coplay: number, -- real players on your team besides you
	botCrew: boolean, -- in a crew, playing with crew-tagged bots
	frenzy: boolean,
	streak: number,
}
export type Reward = { xp: number, sparks: number, lines: { string } }

function Economy.roundReward(cfg: any, s: RoundStats): Reward
	local x, sp = cfg.Xp, cfg.Sparks
	local xp = x.Round + x.Ko * s.kos + x.Catch * s.catches
	local sparks = sp.Round + sp.Ko * s.kos + sp.Catch * s.catches
	local lines = { `Round +{sp.Round}` }
	if s.won then
		xp += x.Win
		sparks += sp.Win
		table.insert(lines, `Win +{sp.Win}`)
	end
	if s.firstWin then
		xp += x.FirstWinOfDay
		sparks += sp.FirstWinOfDay
		table.insert(lines, `First win today +{sp.FirstWinOfDay}`)
	end
	local mul = 1
	if s.coplay > 0 then
		mul += sp.CoplayBonus
		table.insert(lines, `Squad bonus +{math.floor(sp.CoplayBonus * 100)}%`)
	elseif s.botCrew then
		mul += sp.BotCrewBonus
		table.insert(lines, `Crew bonus +{math.floor(sp.BotCrewBonus * 100)}%`)
	end
	if s.frenzy then
		mul *= sp.FrenzyMul
		table.insert(lines, `Frenzy x{sp.FrenzyMul}`)
	end
	return { xp = math.floor(xp * mul), sparks = math.floor(sparks * mul), lines = lines }
end

function Economy.rollBoxTier(cfg: any, rand: () -> number): string
	local total = 0
	for _, t in cfg.Lockbox.Tiers do
		total += t.weight
	end
	local r = rand() * total
	for _, t in cfg.Lockbox.Tiers do
		r -= t.weight
		if r <= 0 then
			return t.id
		end
	end
	return cfg.Lockbox.Tiers[1].id
end

function Economy.boxTier(cfg: any, id: string): any?
	for _, t in cfg.Lockbox.Tiers do
		if t.id == id then
			return t
		end
	end
	return nil
end

export type BoxLoot = { sparks: number, item: string?, mutation: string?, ball: string? }

-- Items are only drawn from buyable (non-level, non-robux) catalog entries the player lacks.
function Economy.openBox(cfg: any, tierId: string, rand: () -> number, owned: { [string]: boolean }): BoxLoot
	local tier = Economy.boxTier(cfg, tierId) or cfg.Lockbox.Tiers[1]
	local loot: BoxLoot = { sparks = tier.sparks }
	if rand() < cfg.Lockbox.ItemChance[tier.id] then
		local pool = {}
		for _, it in cfg.Catalog do
			if not it.level and not it.robux and not owned[it.id] then
				table.insert(pool, it.id)
			end
		end
		if #pool > 0 then
			loot.item = pool[math.floor(rand() * #pool) + 1]
		else
			loot.sparks += tier.sparks
		end
	end
	if rand() < cfg.Lockbox.MutationChance[tier.id] then
		loot.mutation = cfg.Mutations[math.floor(rand() * #cfg.Mutations) + 1].id
		loot.ball = cfg.SpecialKinds[math.floor(rand() * #cfg.SpecialKinds) + 1]
	end
	return loot
end

-- Seconds a locked box still needs. Boxes tick in real time, also while offline.
function Economy.boxRemaining(readyAt: number, now: number): number
	return math.max(0, readyAt - now)
end

-- Speed-up cost: sparks scale with remaining minutes so a near-done box is cheap.
function Economy.rushCost(remaining: number): number
	return if remaining <= 0 then 0 else math.max(10, math.ceil(remaining / 60) * 2)
end

function Economy.merchantSlot(cfg: any, now: number): number
	return math.floor(now / cfg.Merchant.RotateSeconds)
end

function Economy.merchantEndsAt(cfg: any, now: number): number
	return (Economy.merchantSlot(cfg, now) + 1) * cfg.Merchant.RotateSeconds
end

-- Same slot -> same offers on every server. `rngNew` is Rng.new (injected).
function Economy.merchantOffers(cfg: any, slot: number, rngNew: (number) -> any): { { id: string, price: number } }
	local pool: { any } = {}
	for _, it in cfg.Catalog do
		if not it.level and it.price > 0 then
			table.insert(pool, it)
		end
	end
	local rng = rngNew(slot * 7919 + 17)
	local out: { { id: string, price: number } } = {}
	for i = 1, math.min(cfg.Merchant.Offers, #pool) do
		local j = rng:int(i, #pool)
		pool[i], pool[j] = pool[j], pool[i]
		local id: string = pool[i].id
		local price: number = pool[i].price
		if i == 1 then
			price = math.floor(price * (1 - cfg.Merchant.Discount))
		end
		table.insert(out, { id = id, price = price })
	end
	return out
end

-- Rolled once per ball spawn. `pity` counts spawns since the last mutation on this server.
function Economy.rollMutation(cfg: any, rand: () -> number, pity: number, mul: number): (string?, number)
	local chance = cfg.Spawning.MutationChance * mul
	if pity >= cfg.Spawning.PityAfter or rand() < chance then
		local m = cfg.Mutations[math.floor(rand() * #cfg.Mutations) + 1]
		return m.id, 0
	end
	return nil, pity + 1
end

function Economy.mutation(cfg: any, id: string): any?
	for _, m in cfg.Mutations do
		if m.id == id then
			return m
		end
	end
	return nil
end

export type EventInfo = { kind: string?, endsAt: number, nextKind: string, nextAt: number }

-- Hourly world events on the wall clock: Ball Frenzy at :00, Mutation Surge at :30.
function Economy.worldEvent(cfg: any, now: number, forced: { kind: string, endsAt: number }?): EventInfo
	local ev = cfg.Events
	local hour = math.floor(now / 3600) * 3600
	local frenzyAt = hour + ev.FrenzyMinute * 60
	local surgeAt = hour + ev.SurgeMinute * 60
	local kind: string? = nil
	local endsAt = 0
	if now >= frenzyAt and now < frenzyAt + ev.EventSeconds then
		kind, endsAt = "frenzy", frenzyAt + ev.EventSeconds
	elseif now >= surgeAt and now < surgeAt + ev.EventSeconds then
		kind, endsAt = "surge", surgeAt + ev.EventSeconds
	end
	if forced and now < forced.endsAt then
		kind, endsAt = forced.kind, forced.endsAt
	end
	local nextKind, nextAt
	if now < surgeAt then
		nextKind, nextAt = "surge", surgeAt
	else
		nextKind, nextAt = "frenzy", hour + 3600 + ev.FrenzyMinute * 60
	end
	return { kind = kind, endsAt = endsAt, nextKind = nextKind, nextAt = nextAt }
end

-- Weeks start Monday 00:00 UTC (unix day 4 was a Thursday).
function Economy.weekIndex(now: number): number
	return math.floor((math.floor(now / 86400) + 3) / 7)
end

function Economy.weekEndsAt(now: number): number
	return (Economy.weekIndex(now) + 1) * 7 * 86400 - 3 * 86400
end

function Economy.weeklyRemix(cfg: any, now: number): any
	local list = cfg.WeeklyRemixes
	return list[(Economy.weekIndex(now) % #list) + 1]
end

function Economy.dayNumber(now: number): number
	return math.floor(now / 86400)
end

-- Three of the five daily quests, rotating by calendar day.
function Economy.dailyQuests(cfg: any, day: number): { any }
	local q = cfg.DailyQuests
	local out = {}
	for i = 0, 2 do
		table.insert(out, q[((day + i * 2) % #q) + 1])
	end
	return out
end

function Economy.loginReward(cfg: any, streakDays: number): number
	return cfg.Sparks.DailyLogin + cfg.Sparks.StreakDayBonus * math.min(streakDays - 1, 6)
end

function Economy.findItem(cfg: any, id: string): any?
	for _, it in cfg.Catalog do
		if it.id == id then
			return it
		end
	end
	return nil
end

return Economy
