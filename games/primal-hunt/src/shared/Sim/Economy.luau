--!strict
-- Progression and economy rules: rank curve, match rewards, daily streak, workshop timers,
-- the 2-hour merchant, weekly contracts and the profile shape. No Roblox globals; callers
-- pass time, randomness and the Catalog in.

local Economy = {}

export type Trophy = {
	Uid: string,
	Kind: string, -- "Pelt" (hunters beat a monster) | "Tag" (monster beat the squad) | "Tooth" (consolation)
	Species: string,
	Mutation: string?,
	Mounted: boolean,
	At: number,
}

export type Bench = {
	Recipe: string?,
	TrophyUid: string?,
	EndsAt: number,
}

export type Profile = {
	V: number,
	FirstJoin: number,
	LastDay: number,
	Streak: number,
	Xp: number,
	Bones: number,
	Owned: { [string]: boolean },
	Equipped: { [string]: string },
	Trophies: { Trophy },
	TrophySeq: number,
	Displayed: { string },
	Benches: { Bench },
	Pity: number,
	Sessions: number,
	Matches: number,
	Wins: number,
	Mastery: { [string]: number },
	Weekly: { Week: number, Progress: { [string]: number }, Claimed: boolean },
	Passes: { [string]: boolean },
	Features: { [string]: boolean },
	PreferredSide: string,
	PreferredRole: string,
	PreferredSpecies: string,
	Quarry: any, -- see Quarry.luau
}

export type Level = {
	rank: number,
	into: number,
	need: number,
	progress: number,
	stars: number,
}

export type MatchStats = {
	side: string, -- "hunter" | "monster"
	won: boolean,
	damage: number,
	revives: number,
	kills: number,
	stage: number,
	downs: number,
	firstBlood: boolean,
	marked: boolean,
	humans: number,
	friends: number,
	rookie: boolean,
}

export type Reward = {
	xp: number,
	bones: number,
	mult: number,
	lines: { { label: string, xp: number } },
}

function Economy.newProfile(now: number): Profile
	return {
		V = 1,
		FirstJoin = now,
		LastDay = -1,
		Streak = 0,
		Xp = 0,
		Bones = 0,
		Owned = {},
		Equipped = {},
		Trophies = {},
		TrophySeq = 0,
		Displayed = {},
		Benches = { { EndsAt = 0 }, { EndsAt = 0 }, { EndsAt = 0 } },
		Pity = 0,
		Sessions = 0,
		Matches = 0,
		Wins = 0,
		Mastery = {},
		Weekly = { Week = -1, Progress = {}, Claimed = false },
		Passes = {},
		Features = {},
		PreferredSide = "hunter",
		PreferredRole = "Striker",
		PreferredSpecies = "Thornmaw",
		Quarry = {},
	}
end

-- Fill in fields a stored profile is missing (older saves, corrupt data). Never throws.
function Economy.migrate(data: any, now: number): Profile
	local fresh = Economy.newProfile(now)
	if type(data) ~= "table" then
		return fresh
	end
	for k, v in fresh :: any do
		if type(data[k]) ~= type(v) then
			data[k] = v
		end
	end
	while #data.Benches < 3 do
		table.insert(data.Benches, { EndsAt = 0 })
	end
	data.Bones = math.max(0, math.floor(tonumber(data.Bones) or 0))
	data.Xp = math.max(0, math.floor(tonumber(data.Xp) or 0))
	return data :: Profile
end

-- XP to climb from `rank` to `rank + 1`.
function Economy.rankCost(cfg: any, rank: number): number
	local e = cfg.Economy
	return math.floor(e.RankXpBase + e.RankXpGrowth * (math.max(0, rank - 1) ^ e.RankXpExponent))
end

function Economy.totalXpFor(cfg: any, rank: number): number
	local total = 0
	for r = 1, rank - 1 do
		total += Economy.rankCost(cfg, r)
	end
	return total
end

function Economy.level(cfg: any, xp: number): Level
	local e = cfg.Economy
	local rank, left = 1, xp
	while rank < e.MaxRank do
		local cost = Economy.rankCost(cfg, rank)
		if left < cost then
			return { rank = rank, into = left, need = cost, progress = left / cost, stars = 0 }
		end
		left -= cost
		rank += 1
	end
	-- past max rank: endless Apex Stars, so there is always a next bar to fill
	local stars = math.floor(left / e.ApexStarXp)
	local into = left - stars * e.ApexStarXp
	return { rank = rank, into = into, need = e.ApexStarXp, progress = into / e.ApexStarXp, stars = stars }
end

function Economy.coPlayMult(cfg: any, humans: number, friends: number): number
	local e = cfg.Economy
	local bonus = math.max(0, humans - 1) * e.CoPlayPerPlayer + math.max(0, friends) * e.CoPlayFriend
	return 1 + math.min(e.CoPlayCap, bonus)
end

function Economy.matchReward(cfg: any, s: MatchStats): Reward
	local m = cfg.Economy.Match
	local lines = {}
	local function line(label: string, xp: number)
		if xp > 0 then
			table.insert(lines, { label = label, xp = math.floor(xp) })
		end
	end
	line("Hunt completed", m.Base)
	if s.won then
		line("Victory", m.Win)
	end
	line("Damage dealt", math.min(m.DamageCap, s.damage * m.PerDamage))
	line("Revives", s.revives * m.Revive)
	line("Wildlife", s.kills * m.WildlifeKill)
	if s.marked then
		line("Beast marked", m.Mark)
	end
	if s.firstBlood then
		line("First blood", m.FirstBlood)
	end
	if s.side == "monster" then
		line("Evolutions", math.max(0, s.stage - 1) * m.Stage)
		line("Hunters downed", s.downs * m.Down)
	end
	local base = 0
	for _, l in lines do
		base += l.xp
	end
	local mult = Economy.coPlayMult(cfg, s.humans, s.friends)
	if s.rookie then
		mult *= cfg.Economy.RookieXpMult
	end
	local xp = math.floor(base * mult)
	return { xp = xp, bones = math.floor(xp * cfg.Economy.BonesPerXp), mult = mult, lines = lines }
end

function Economy.dayIndex(t: number): number
	return math.floor(t / 86400)
end

-- Day 1 is the day of first join.
function Economy.accountDay(p: Profile, t: number): number
	return Economy.dayIndex(t) - Economy.dayIndex(p.FirstJoin) + 1
end

function Economy.speciesUnlocked(cfg: any, p: Profile, species: string, t: number): boolean
	local day = cfg.Species[species].UnlockDay
	return day == nil or Economy.accountDay(p, t) >= day
end

-- Called on join. Returns Bones granted by the days visited (0 if already counted today).
function Economy.login(cfg: any, p: Profile, t: number): number
	local today = Economy.dayIndex(t)
	p.Sessions += 1
	if p.LastDay == today then
		return 0
	end
	-- Days only ever count up: missing one costs nothing.
	p.Streak += 1
	p.LastDay = today
	local bones = cfg.Economy.DailyStreakBones * math.min(cfg.Economy.DailyStreakCap, p.Streak)
	p.Bones += bones
	return bones
end

-- Adds XP, applies every rank reward crossed, returns those rewards (for unlock toasts).
function Economy.grantXp(cfg: any, Catalog: any, p: Profile, xp: number): { any }
	local before = Economy.level(cfg, p.Xp)
	p.Xp += math.max(0, math.floor(xp))
	local after = Economy.level(cfg, p.Xp)
	local rewards = {}
	for r = before.rank + 1, after.rank do
		local reward = Catalog.rankReward(cfg, r)
		p.Bones += reward.Bones
		if reward.Item then
			p.Owned[reward.Item] = true
		end
		if reward.Feature then
			p.Features[reward.Feature] = true
		end
		table.insert(rewards, reward)
	end
	for _ = before.stars + 1, after.stars do
		p.Bones += cfg.Economy.ApexStarBones
		table.insert(rewards, { Rank = after.rank, Bones = cfg.Economy.ApexStarBones, Label = "Apex Star" })
	end
	return rewards
end

function Economy.nextUnlock(cfg: any, Catalog: any, p: Profile): (string, number)
	local lv = Economy.level(cfg, p.Xp)
	if lv.rank >= cfg.Economy.MaxRank then
		return "Apex Star " .. (lv.stars + 1), lv.progress
	end
	return Catalog.rankReward(cfg, lv.rank + 1).Label, lv.progress
end

function Economy.addTrophy(p: Profile, kind: string, species: string, mutation: string?, t: number): Trophy
	p.TrophySeq += 1
	local trophy: Trophy = {
		Uid = string.format("T%d_%d", p.TrophySeq, t % 100000),
		Kind = kind,
		Species = species,
		Mutation = mutation,
		Mounted = false,
		At = t,
	}
	table.insert(p.Trophies, trophy)
	return trophy
end

function Economy.findTrophy(p: Profile, uid: string): (Trophy?, number)
	for i, tr in p.Trophies do
		if tr.Uid == uid then
			return tr, i
		end
	end
	return nil, 0
end

function Economy.trophyLocked(p: Profile, uid: string): boolean
	for _, b in p.Benches do
		if b.TrophyUid == uid then
			return true
		end
	end
	return false
end

function Economy.benchCount(p: Profile): number
	local n = 1
	if p.Features.Bench2 then
		n += 1
	end
	if p.Passes["Pass:ExtraBench"] then
		n += 1
	end
	return n
end

function Economy.displaySlots(p: Profile): number
	local n = 3
	if p.Features.Slots6 then
		n = 6
	end
	if p.Features.Slots10 then
		n = 10
	end
	if p.Passes["Pass:TrophyHall"] then
		n += 12
	end
	return n
end

local function recipe(cfg: any, id: string): any
	for _, r in cfg.Economy.Workshop do
		if r.Id == id then
			return r
		end
	end
	return nil
end

-- Start curing a trophy on a bench (an overnight timer). Returns ok, error.
function Economy.startBench(
	cfg: any,
	p: Profile,
	bench: number,
	recipeId: string,
	uid: string,
	t: number
): (boolean, string?)
	if bench < 1 or bench > Economy.benchCount(p) then
		return false, "That bench is locked"
	end
	local b = p.Benches[bench]
	if b.Recipe ~= nil then
		return false, "Bench busy"
	end
	local r = recipe(cfg, recipeId)
	if r == nil then
		return false, "Unknown recipe"
	end
	local tr = Economy.findTrophy(p, uid)
	if tr == nil then
		return false, "No such trophy"
	end
	if tr.Mounted then
		return false, "Already mounted"
	end
	if Economy.trophyLocked(p, uid) then
		return false, "Trophy already on a bench"
	end
	if p.Bones < r.Cost then
		return false, "Not enough bones"
	end
	p.Bones -= r.Cost
	b.Recipe = recipeId
	b.TrophyUid = uid
	b.EndsAt = t + r.Seconds
	return true, nil
end

-- Collect a finished bench. `roll` is a 0..1 random number for the mutation chance.
function Economy.claimBench(cfg: any, p: Profile, bench: number, t: number, roll: number): (boolean, any)
	local b = p.Benches[bench]
	if b == nil or b.Recipe == nil then
		return false, "Bench empty"
	end
	if t < b.EndsAt then
		return false, "Still curing"
	end
	local r = recipe(cfg, b.Recipe :: string)
	local tr = Economy.findTrophy(p, b.TrophyUid :: string)
	local mutated: string? = nil
	if tr ~= nil then
		tr.Mounted = true
		if tr.Mutation == nil and roll < r.MutationChance then
			local list = cfg.Mutations.List
			mutated = list[math.floor(roll / r.MutationChance * #list) + 1].Id
			tr.Mutation = mutated
		end
	end
	p.Bones += r.Bones
	b.Recipe = nil
	b.TrophyUid = nil
	b.EndsAt = 0
	return true, { bones = r.Bones, xp = r.Xp, mutation = mutated }
end

-- Endless Bones sink: pay to roll a mutation onto a trophy (or re-roll an existing one).
-- `roll` and `pick` are 0..1 random numbers.
function Economy.infuse(cfg: any, p: Profile, uid: string, roll: number, pick: number): (boolean, any)
	local tr = Economy.findTrophy(p, uid)
	if tr == nil then
		return false, "No such trophy"
	end
	if Economy.trophyLocked(p, uid) then
		return false, "Trophy is on a bench"
	end
	local cost = cfg.Economy.InfuseCost
	if p.Bones < cost then
		return false, "Not enough bones"
	end
	p.Bones -= cost
	if roll < cfg.Economy.InfuseChance then
		local list = cfg.Mutations.List
		local total = 0
		for _, e in list do
			total += e.Weight
		end
		local x = pick * total
		local id = list[#list].Id
		for _, e in list do
			x -= e.Weight
			if x < 0 then
				id = e.Id
				break
			end
		end
		tr.Mutation = id
		return true, { mutation = id }
	end
	return true, { mutation = nil }
end

function Economy.merchantSlot(cfg: any, t: number): (number, number)
	local period = cfg.Economy.MerchantRotateSeconds
	local slot = math.floor(t / period)
	return slot, (slot + 1) * period - t
end

-- The merchant's stock for the 2-hour slot containing t; same for every server.
function Economy.merchantStock(cfg: any, Catalog: any, Rng: any, t: number): { string }
	local slot = Economy.merchantSlot(cfg, t)
	local pool = Catalog.merchantPool()
	local rng = Rng.new(slot * 7919 + 17)
	local picks = {}
	local taken = {}
	while #picks < cfg.Economy.MerchantSlots and #picks < #pool do
		local id = pool[rng.int(1, #pool)]
		if not taken[id] then
			taken[id] = true
			table.insert(picks, id)
		end
	end
	return picks
end

function Economy.buy(cfg: any, Catalog: any, Rng: any, p: Profile, itemId: string, t: number): (boolean, string?)
	local item = Catalog.ById[itemId]
	if item == nil then
		return false, "Unknown item"
	end
	if p.Owned[itemId] then
		return false, "Already owned"
	end
	if item.Source ~= "Merchant" then
		return false, "Not for sale here"
	end
	local inStock = false
	for _, id in Economy.merchantStock(cfg, Catalog, Rng, t) do
		if id == itemId then
			inStock = true
		end
	end
	if not inStock then
		return false, "The merchant moved on"
	end
	if p.Bones < item.Price then
		return false, "Not enough bones"
	end
	p.Bones -= item.Price
	p.Owned[itemId] = true
	return true, nil
end

function Economy.weekIndex(t: number): number
	-- weeks roll over Monday 00:00 UTC (the Unix epoch was a Thursday)
	return math.floor((t + 3 * 86400) / 604800)
end

local WEEKLY_TASKS = {
	{ Id = "Matches", Display = "Finish %d hunts", Goal = 8 },
	{ Id = "Wins", Display = "Win %d hunts", Goal = 4 },
	{ Id = "Crystals", Display = "Shatter %d weak-point crystals", Goal = 6 },
	{ Id = "Revives", Display = "Revive allies %d times", Goal = 6 },
	{ Id = "Evolve", Display = "Evolve as the beast %d times", Goal = 3 },
	{ Id = "Wildlife", Display = "Bag %d wildlife", Goal = 25 },
	{ Id = "Mounted", Display = "Mount %d trophies", Goal = 3 },
}

-- The weekly contract: three tasks, a featured mutation (doubled weight) and a crest cosmetic.
function Economy.weekly(cfg: any, Rng: any, t: number): any
	local week = Economy.weekIndex(t)
	local rng = Rng.new(week * 104729 + 3)
	local tasks = {}
	local used = {}
	while #tasks < 3 do
		local task = WEEKLY_TASKS[rng.int(1, #WEEKLY_TASKS)]
		if not used[task.Id] then
			used[task.Id] = true
			table.insert(tasks, { Id = task.Id, Display = string.format(task.Display, task.Goal), Goal = task.Goal })
		end
	end
	local list = cfg.Mutations.List
	return {
		Week = week,
		Tasks = tasks,
		Featured = list[(week % #list) + 1].Id,
		Crest = "Crest:" .. week,
		CrestBones = cfg.Economy.WeeklyBones,
		EndsIn = (week + 1) * 604800 - 3 * 86400 - t,
	}
end

function Economy.weeklyProgress(cfg: any, Rng: any, p: Profile, t: number, stat: string, amount: number): boolean
	local w = Economy.weekly(cfg, Rng, t)
	if p.Weekly.Week ~= w.Week then
		p.Weekly = { Week = w.Week, Progress = {}, Claimed = false }
	end
	p.Weekly.Progress[stat] = (p.Weekly.Progress[stat] or 0) + amount
	if p.Weekly.Claimed then
		return false
	end
	for _, task in w.Tasks do
		if (p.Weekly.Progress[task.Id] or 0) < task.Goal then
			return false
		end
	end
	p.Weekly.Claimed = true
	p.Owned[w.Crest] = true
	p.Bones += w.CrestBones
	return true
end

return Economy
