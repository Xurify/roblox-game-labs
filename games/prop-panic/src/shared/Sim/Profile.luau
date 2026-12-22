--!strict
-- Persistent player profile and every rule that changes it. Pure: time, rng and
-- the Progression module are passed in, so Lune specs and the server share it.

export type Crate = { startedAt: number }
export type Data = {
	version: number,
	coins: number,
	xp: number,
	level: number,
	firstJoin: number,
	lastLoginDay: number,
	streak: number,
	rounds: number,
	classes: { [string]: boolean },
	class: string,
	hunterType: string,
	skins: { [string]: number },
	skin: string,
	emotes: { [string]: boolean },
	emote: string,
	hunterCos: { [string]: boolean },
	hunterHat: string,
	forms: { [string]: boolean },
	rareForms: { [string]: boolean },
	pity: { dry: number },
	crates: { Crate },
	crateSlots: number,
	readyCrates: number,
	week: number,
	weekly: { [string]: number },
	weeklyClaimed: boolean,
	trophies: number,
	stats: { [string]: number },
	rolePref: string,
	roundsSinceHunter: number,
	photos: { [string]: any }, -- toy shape -> its closest shave
	lastPhoto: string,
}

export type Grant = { kind: string, id: string?, amount: number?, level: number? }

local DAY = 86400

local Profile = {}
Profile.VERSION = 1

function Profile.new(now: number): Data
	return {
		version = Profile.VERSION,
		coins = 0,
		xp = 0,
		level = 1,
		firstJoin = now,
		lastLoginDay = -1,
		streak = 0,
		rounds = 0,
		classes = { Decoy = true },
		class = "Decoy",
		hunterType = "Collector",
		skins = { Classic = 1 },
		skin = "Classic",
		emotes = {},
		emote = "",
		hunterCos = {},
		hunterHat = "",
		forms = {},
		rareForms = {},
		pity = { dry = 0 },
		crates = {},
		crateSlots = 1,
		readyCrates = 0,
		week = -1,
		weekly = {},
		weeklyClaimed = false,
		trophies = 0,
		stats = {},
		rolePref = "Either",
		roundsSinceHunter = 0,
		photos = {},
		lastPhoto = "",
	}
end

-- Fills fields missing from older saves; never drops data.
function Profile.reconcile(raw: any, now: number): Data
	local fresh = Profile.new(now)
	if type(raw) ~= "table" then
		return fresh
	end
	for k, v in fresh :: any do
		if raw[k] == nil or type(raw[k]) ~= type(v) then
			raw[k] = v
		end
	end
	raw.version = Profile.VERSION
	return raw :: Data
end

function Profile.dayIndex(now: number): number
	return math.floor(now / DAY)
end

function Profile.daysSinceJoin(p: Data, now: number): number
	return math.max(0, math.floor((now - p.firstJoin) / DAY))
end

-- Day 4+ layer: the Warden hunter and Moonlit Manor map.
function Profile.unlockedByDay(cfg: any, p: Data, now: number): { hunters: { string }, maps: { string } }
	local days = Profile.daysSinceJoin(p, now)
	local hunters, maps = {}, {}
	for _, h in cfg.HunterTypes do
		if days >= h.unlockDay then
			table.insert(hunters, h.id)
		end
	end
	for _, m in cfg.Maps do
		if days >= m.unlockDay then
			table.insert(maps, m.id)
		end
	end
	return { hunters = hunters, maps = maps }
end

function Profile.applyGrant(p: Data, g: Grant)
	if g.kind == "coins" then
		p.coins += g.amount or 0
	elseif g.kind == "class" and g.id then
		p.classes[g.id] = true
	elseif g.kind == "skin" and g.id then
		p.skins[g.id] = (p.skins[g.id] or 0) + 1
	elseif g.kind == "emote" and g.id then
		p.emotes[g.id] = true
	elseif g.kind == "hunterCos" and g.id then
		p.hunterCos[g.id] = true
	elseif g.kind == "crate" then
		p.readyCrates += g.amount or 1
	elseif g.kind == "slot" then
		p.crateSlots = math.max(p.crateSlots, 2)
	end
end

-- Adds xp, levels up and applies each level reward. Returns the grants made.
function Profile.addXp(cfg: any, progression: any, p: Data, amount: number): { Grant }
	p.xp += math.max(0, math.floor(amount))
	local info = progression.fromXp(cfg, p.xp)
	local grants: { Grant } = {}
	while p.level < info.level do
		p.level += 1
		local r = progression.rewardFor(cfg, p.level)
		local g: Grant = { kind = r.kind, id = r.id, amount = r.amount, level = p.level }
		Profile.applyGrant(p, g)
		table.insert(grants, g)
	end
	return grants
end

function Profile.addCoins(p: Data, amount: number)
	p.coins = math.max(0, p.coins + math.floor(amount))
end

function Profile.spend(p: Data, price: number): boolean
	if price < 0 or p.coins < price then
		return false
	end
	p.coins -= price
	return true
end

-- Counts the days you came to play. A day away costs nothing: the count only goes up. Returns the coins granted today, or 0 if already claimed.
function Profile.login(cfg: any, p: Data, now: number): number
	local today = Profile.dayIndex(now)
	if p.lastLoginDay == today then
		return 0
	end
	p.streak += 1
	p.lastLoginDay = today
	local table_ = cfg.Rewards.DailyStreakCoins
	local coins = table_[math.min(p.streak, #table_)]
	p.coins += coins
	return coins
end

-- Overnight crates.
function Profile.startCrate(cfg: any, p: Data, now: number): (boolean, string?)
	if #p.crates >= p.crateSlots then
		return false, "all crate slots busy"
	end
	if not Profile.spend(p, cfg.Crate.StartCost) then
		return false, "not enough coins"
	end
	table.insert(p.crates, { startedAt = now })
	return true, nil
end

function Profile.crateSecondsLeft(cfg: any, crate: Crate, now: number): number
	return math.max(0, crate.startedAt + cfg.Crate.HatchSeconds - now)
end

-- Moves hatched crates into readyCrates. Returns how many hatched.
function Profile.collectCrates(cfg: any, p: Data, now: number): number
	local kept: { Crate } = {}
	local hatched = 0
	for _, c in p.crates do
		if Profile.crateSecondsLeft(cfg, c, now) <= 0 then
			hatched += 1
		else
			table.insert(kept, c)
		end
	end
	p.crates = kept
	p.readyCrates += hatched
	return hatched
end

function Profile.rollCrateSkin(cfg: any, roll: number): string
	local weights = cfg.Crate.SkinWeights
	local total = 0
	for _, w in weights do
		total += w
	end
	local target = roll * total
	local rarity = "Common"
	for _, r in { "Common", "Rare", "Epic", "Legendary" } do
		target -= weights[r]
		if target < 0 then
			rarity = r
			break
		end
	end
	local pool = {}
	for _, s in cfg.Skins do
		if s.rarity == rarity and s.value > 0 then
			table.insert(pool, s.id)
		end
	end
	local idx = 1 + math.floor((roll * 9973) % 1 * #pool)
	return pool[math.clamp(idx, 1, #pool)]
end

-- Opens one ready crate. Returns skin and coins, or nil when none is ready.
function Profile.openCrate(cfg: any, p: Data, rng: any): (string?, number)
	if p.readyCrates < 1 then
		return nil, 0
	end
	p.readyCrates -= 1
	local skin = Profile.rollCrateSkin(cfg, rng:next())
	local coins = rng:int(cfg.Crate.Coins[1], cfg.Crate.Coins[2])
	p.skins[skin] = (p.skins[skin] or 0) + 1
	p.coins += coins
	return skin, coins
end

-- Weekly challenges reset when the week index changes.
function Profile.ensureWeek(p: Data, week: number): boolean
	if p.week ~= week then
		p.week = week
		p.weekly = {}
		p.weeklyClaimed = false
		return true
	end
	return false
end

function Profile.bumpWeekly(p: Data, id: string, n: number)
	p.weekly[id] = (p.weekly[id] or 0) + n
end

function Profile.weeklyDone(p: Data, challenges: { { id: string, goal: number } }): boolean
	for _, c in challenges do
		if (p.weekly[c.id] or 0) < c.goal then
			return false
		end
	end
	return true
end

function Profile.bumpStat(p: Data, id: string, n: number)
	p.stats[id] = (p.stats[id] or 0) + n
end

function Profile.classDef(cfg: any, id: string): any
	for _, c in cfg.Classes do
		if c.id == id then
			return c
		end
	end
	return nil
end

function Profile.buyClass(cfg: any, p: Data, id: string): (boolean, string?)
	local def = Profile.classDef(cfg, id)
	if not def then
		return false, "unknown class"
	end
	if p.classes[id] then
		return false, "already owned"
	end
	if p.level < def.level then
		return false, "reach level " .. def.level
	end
	if not Profile.spend(p, def.price) then
		return false, "not enough coins"
	end
	p.classes[id] = true
	return true, nil
end

function Profile.trophyPrice(cfg: any, owned: number): number
	return math.floor(cfg.Trophies.BasePrice * cfg.Trophies.Growth ^ owned)
end

function Profile.buyTrophy(cfg: any, p: Data): (boolean, string?)
	if not Profile.spend(p, Profile.trophyPrice(cfg, p.trophies)) then
		return false, "not enough coins"
	end
	p.trophies += 1
	return true, nil
end

-- Rookie bracket: protects the first RookieRounds rounds.
function Profile.isRookie(cfg: any, p: Data): boolean
	return p.rounds < cfg.Rewards.RookieRounds
end

return Profile
