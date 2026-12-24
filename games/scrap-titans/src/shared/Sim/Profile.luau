--!strict
-- Player save data: defaults, migration and the "welcome back" settle step
-- (refinery, offline royalties). Pure: time and rng are passed in.

export type Refine = { job: string, startedAt: number, seconds: number }
export type Listing = {
	id: string,
	author: string,
	authorId: number,
	name: string,
	code: string,
	cpu: number,
	score: number,
	rentals: number,
	pending: number,
	lastAccrue: number,
	publishedAt: number,
}
export type Rental = { name: string, code: string, left: number, listingId: string }
export type Weekly = { week: number, wins: number, claimed: boolean }

export type Climb = {
	runs: number, -- finished climbs
	view: string, -- "out" over the shoulder, "in" from the seat
	told: boolean, -- has seen the hint about the other view
	best: number, -- tallest ever, in metres
	clears: number,
	shelf: { any }, -- Graft.Part, newest first; the first one is your second arm next time
}

export type Profile = {
	v: number,
	scrap: number,
	coins: number,
	xp: number,
	cpuLevel: number,
	matches: number,
	wins: number,
	kills: number,
	raids: number,
	firstJoin: number,
	lastSeen: number,
	lastWinDay: number,
	starter: string?,
	slots: number,
	active: number,
	blueprints: { string },
	names: { string },
	inv: { [string]: number },
	paints: { [string]: boolean },
	pity: number,
	refine: Refine?,
	listing: Listing?,
	rental: Rental?,
	weekly: Weekly,
	bought: { [string]: boolean },
	owned: { [string]: boolean },
	mastery: number,
	rolls: number,
	best: { wrecks: number, limb: number },
	rivals: { any }, -- Autopsy.Rival, newest first
	lastCut: { zone: string, share: number, fixed: boolean }, -- where the last autopsy pointed
	climb: Climb,
}

local Profile = {}

Profile.Version = 1

function Profile.new(now: number, startCoins: number, startScrap: number): Profile
	return {
		v = Profile.Version,
		scrap = startScrap,
		coins = startCoins,
		xp = 0,
		cpuLevel = 0,
		matches = 0,
		wins = 0,
		kills = 0,
		raids = 0,
		firstJoin = now,
		lastSeen = now,
		lastWinDay = -1,
		starter = nil,
		slots = 3,
		active = 1,
		blueprints = {},
		names = {},
		inv = {},
		paints = { stock = true, rust = true, olive = true, navy = true, hazard = true },
		pity = 0,
		refine = nil,
		listing = nil,
		rental = nil,
		weekly = { week = -1, wins = 0, claimed = false },
		bought = {},
		owned = {},
		mastery = 0,
		rolls = 0,
		best = { wrecks = 0, limb = 0 },
		rivals = {},
		lastCut = { zone = "", share = 0, fixed = false },
		climb = { runs = 0, best = 0, clears = 0, shelf = {}, view = "out", told = false },
	}
end

-- Fills missing fields from defaults so old saves keep loading.
function Profile.migrate(raw: any, now: number, startCoins: number, startScrap: number): Profile
	local fresh = Profile.new(now, startCoins, startScrap)
	if type(raw) ~= "table" then
		return fresh
	end
	local out: any = fresh
	local climb = table.clone(fresh.climb)
	for k, v in raw do
		local optional = k == "starter" or k == "refine" or k == "listing" or k == "rental"
		if type(k) == "string" and (optional or (out[k] ~= nil and type(out[k]) == type(v))) then
			out[k] = v
		end
	end
	for k, v in climb :: any do
		if type(out.climb[k]) ~= type(v) then
			out.climb[k] = v
		end
	end
	out.v = Profile.Version
	return out :: Profile
end

-- Settles time-based state on join: reports how long the player was away.
function Profile.awaySeconds(p: Profile, now: number): number
	return math.max(0, now - p.lastSeen)
end

-- Day index (0-based, UTC) used for "first win of the day".
function Profile.dayIndex(now: number): number
	return now // 86400
end

return Profile
