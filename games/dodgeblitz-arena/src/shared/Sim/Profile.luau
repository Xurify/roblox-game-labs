--!strict
-- Saved player data: defaults, sanitizing untrusted/old saves, and daily/weekly rollover.
-- Pure: time is passed in; Economy is injected for quest rotation and login rewards.

local Profile = {}

export type Box = { tier: string, readyAt: number }
export type VaultBall = { uid: string, ball: string, mutation: string }
export type Feud = { key: string, name: string, me: number, them: number }
export type Data = {
	v: number,
	xp: number,
	sparks: number,
	rp: number,
	ranked: boolean,
	roundsPlayed: number,
	firstSeen: number,
	lastSeen: number,
	owned: { [string]: boolean },
	equipped: { skin: string?, outfit: string?, banner: string?, trail: string?, perk: string, vault: string? },
	vault: { VaultBall },
	stats: { [string]: number },
	daily: { day: number, progress: { [string]: number }, claimed: { [string]: boolean }, firstWin: boolean },
	loginDay: number,
	streakDays: number,
	winStreak: number,
	bestStreak: number,
	bestRally: number, -- longest run of quick returns you were part of
	feud: Feud?, -- the rival you called out, first to three
	settled: string?, -- the last rival you beat
	sticker: string?, -- their name, worn on your ball
	stickers: { [string]: number }, -- beaten rivals and how often
	boxes: { Box },
	weekly: { week: number, catches: number, claimed: boolean },
	crew: string?,
	nextUid: number,
}

local STAT_KEYS = { "rounds", "wins", "kos", "catches", "perfects", "specialKos", "mutations", "trades" }

function Profile.new(now: number): Data
	local stats = {}
	for _, k in STAT_KEYS do
		stats[k] = 0
	end
	return {
		v = 1,
		xp = 0,
		sparks = 0,
		rp = 0,
		ranked = false,
		roundsPlayed = 0,
		firstSeen = now,
		lastSeen = now,
		owned = {},
		equipped = { perk = "none" },
		vault = {},
		stats = stats,
		daily = { day = -1, progress = {}, claimed = {}, firstWin = false },
		loginDay = -1,
		streakDays = 0,
		winStreak = 0,
		bestStreak = 0,
		bestRally = 0,
		feud = nil,
		settled = nil,
		sticker = nil,
		stickers = {},
		boxes = {},
		weekly = { week = -1, catches = 0, claimed = false },
		crew = nil,
		nextUid = 1,
	}
end

local function num(v: any, fallback: number): number
	if type(v) == "number" and v == v and v > -1e12 and v < 1e12 then
		return v
	end
	return fallback
end

local function str(v: any): string?
	if type(v) == "string" and #v > 0 and #v <= 64 then
		return v
	end
	return nil
end

-- Accepts anything (a DataStore value, nil, a corrupt table) and returns valid data.
function Profile.sanitize(raw: any, now: number): Data
	local p = Profile.new(now)
	if type(raw) ~= "table" then
		return p
	end
	p.xp = math.max(0, math.floor(num(raw.xp, 0)))
	p.sparks = math.max(0, math.floor(num(raw.sparks, 0)))
	p.rp = math.max(0, math.floor(num(raw.rp, 0)))
	p.ranked = raw.ranked == true
	p.roundsPlayed = math.max(0, math.floor(num(raw.roundsPlayed, 0)))
	p.firstSeen = num(raw.firstSeen, now)
	p.lastSeen = num(raw.lastSeen, now)
	p.loginDay = math.floor(num(raw.loginDay, -1))
	p.streakDays = math.max(0, math.floor(num(raw.streakDays, 0)))
	p.winStreak = math.max(0, math.floor(num(raw.winStreak, 0)))
	p.bestStreak = math.max(p.winStreak, math.floor(num(raw.bestStreak, 0)))
	p.bestRally = math.max(0, math.floor(num(raw.bestRally, 0)))
	p.settled = str(raw.settled)
	p.sticker = str(raw.sticker)
	local fd = raw.feud
	if type(fd) == "table" then
		local key, name = str(fd.key), str(fd.name)
		if key and name then
			p.feud = {
				key = key,
				name = name,
				me = math.clamp(math.floor(num(fd.me, 0)), 0, 2),
				them = math.clamp(math.floor(num(fd.them, 0)), 0, 2),
			}
		end
	end
	if type(raw.stickers) == "table" then
		for k, v in raw.stickers do
			local name, n = str(k), math.floor(num(v, 0))
			if name and n > 0 then
				p.stickers[name] = n
			end
		end
	end
	p.nextUid = math.max(1, math.floor(num(raw.nextUid, 1)))
	p.crew = str(raw.crew)
	if type(raw.owned) == "table" then
		for k, v in raw.owned do
			if type(k) == "string" and v == true then
				p.owned[k] = true
			end
		end
	end
	if type(raw.equipped) == "table" then
		local e = raw.equipped
		p.equipped = {
			skin = str(e.skin),
			outfit = str(e.outfit),
			banner = str(e.banner),
			trail = str(e.trail),
			perk = str(e.perk) or "none",
			vault = str(e.vault),
		}
	end
	if type(raw.vault) == "table" then
		for _, b in raw.vault do
			if type(b) == "table" and str(b.uid) and str(b.ball) and str(b.mutation) and #p.vault < 200 then
				table.insert(p.vault, { uid = b.uid, ball = b.ball, mutation = b.mutation })
			end
		end
	end
	if type(raw.stats) == "table" then
		for _, k in STAT_KEYS do
			p.stats[k] = math.max(0, math.floor(num(raw.stats[k], 0)))
		end
	end
	if type(raw.daily) == "table" then
		local d = raw.daily
		p.daily.day = math.floor(num(d.day, -1))
		p.daily.firstWin = d.firstWin == true
		if type(d.progress) == "table" then
			for k, v in d.progress do
				if type(k) == "string" then
					p.daily.progress[k] = math.max(0, num(v, 0))
				end
			end
		end
		if type(d.claimed) == "table" then
			for k, v in d.claimed do
				if type(k) == "string" and v == true then
					p.daily.claimed[k] = true
				end
			end
		end
	end
	if type(raw.boxes) == "table" then
		for _, b in raw.boxes do
			if type(b) == "table" and str(b.tier) and #p.boxes < 3 then
				table.insert(p.boxes, { tier = b.tier, readyAt = num(b.readyAt, now) })
			end
		end
	end
	if type(raw.weekly) == "table" then
		p.weekly.week = math.floor(num(raw.weekly.week, -1))
		p.weekly.catches = math.max(0, num(raw.weekly.catches, 0))
		p.weekly.claimed = raw.weekly.claimed == true
	end
	return p
end

export type LoginResult = { newDay: boolean, sparks: number, streakDays: number, newWeek: boolean }

-- Call on join and whenever the (tester-shiftable) clock crosses midnight.
function Profile.rollover(p: Data, cfg: any, econ: any, now: number): LoginResult
	local today = econ.dayNumber(now)
	local res: LoginResult = { newDay = false, sparks = 0, streakDays = p.streakDays, newWeek = false }
	if p.loginDay ~= today then
		-- Days on the roof only ever count up: a day away costs nothing.
		p.streakDays += 1
		p.loginDay = today
		res.newDay = true
		res.sparks = econ.loginReward(cfg, p.streakDays)
		p.sparks += res.sparks
		res.streakDays = p.streakDays
	end
	if p.daily.day ~= today then
		p.daily = { day = today, progress = {}, claimed = {}, firstWin = false }
	end
	local week = econ.weekIndex(now)
	if p.weekly.week ~= week then
		p.weekly = { week = week, catches = 0, claimed = false }
		res.newWeek = true
	end
	p.lastSeen = now
	return res
end

-- Adds round stats to lifetime stats and today's quests. Returns quests completed by this call.
function Profile.addStats(p: Data, cfg: any, econ: any, delta: { [string]: number }): { any }
	local done = {}
	for k, v in delta do
		p.stats[k] = (p.stats[k] or 0) + v
	end
	p.weekly.catches += delta.catches or 0
	for _, q in econ.dailyQuests(cfg, p.daily.day) do
		local before = p.daily.progress[q.id] or 0
		local after = before + (delta[q.stat] or 0)
		p.daily.progress[q.id] = after
		if before < q.goal and after >= q.goal and not p.daily.claimed[q.id] then
			p.daily.claimed[q.id] = true
			p.sparks += q.sparks
			p.xp += q.xp
			table.insert(done, q)
		end
	end
	return done
end

-- Puts a box into a free slot, or converts it to sparks when all slots are full.
function Profile.grantBox(p: Data, cfg: any, econ: any, tier: string, now: number): (boolean, number)
	if #p.boxes >= cfg.Lockbox.Slots then
		p.sparks += cfg.Sparks.FullBoxSparks
		return false, cfg.Sparks.FullBoxSparks
	end
	local t = econ.boxTier(cfg, tier) or cfg.Lockbox.Tiers[1]
	table.insert(p.boxes, { tier = t.id, readyAt = now + t.seconds })
	return true, 0
end

function Profile.addVault(p: Data, ball: string, mutation: string): VaultBall
	local entry = { uid = `m{p.nextUid}`, ball = ball, mutation = mutation }
	p.nextUid += 1
	table.insert(p.vault, entry)
	p.stats.mutations = (p.stats.mutations or 0) + 1
	return entry
end

function Profile.findVault(p: Data, uid: string): (VaultBall?, number?)
	for i, b in p.vault do
		if b.uid == uid then
			return b, i
		end
	end
	return nil, nil
end

return Profile
