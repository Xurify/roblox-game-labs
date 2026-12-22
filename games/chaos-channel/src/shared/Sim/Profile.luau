--!strict
-- Saved player data: defaults, migration and inventory helpers. Pure tables only.

export type InvItem = { uid: number, outfit: string, mutation: string? }
export type Job = { job: string, startedAt: number, readyAt: number, luck: number }
export type Weekly = { week: number, progress: { [string]: number }, claimed: { [string]: boolean } }

export type Data = {
	version: number,
	coins: number,
	level: number,
	xp: number,
	tokens: number,
	firstJoin: number,
	lastSeen: number,
	matches: number,
	kills: number,
	wins: number,
	directed: number,
	chests: number,
	inventory: { InvItem },
	nextUid: number,
	equipped: number?,
	emotes: { [string]: boolean },
	themes: { [string]: boolean },
	equippedTheme: string,
	equippedPerks: { string },
	workshop: { Job },
	workshopSlots: number,
	pity: number,
	weekly: Weekly,
	starterOpened: boolean,
	purchases: { [string]: boolean },
	mutationsSeen: { [string]: boolean },
	freeCrates: number,
	encoreCrates: number,
	boughtEpoch: { [string]: boolean }, -- "<epoch>:<slot>" bought from the Prop Cart
	lastDaily: number, -- day index of the last Daily Call Sheet claimed
	bestPlace: number, -- 0 = no show finished yet
	bestKills: number,
	grudges: { [string]: { you: number, them: number, outfit: string } },
	rival: string, -- cast member booked on the next show, "" = nobody
	lastShow: {
		at: number?,
		place: number?,
		kills: number?,
		by: string?,
		how: string?,
		moment: string?,
		arena: string?,
	},
}

local VERSION = 2

local Profile = {}

Profile.VERSION = VERSION

function Profile.new(now: number): Data
	return {
		version = VERSION,
		coins = 0,
		level = 1,
		xp = 0,
		tokens = 0,
		firstJoin = now,
		lastSeen = now,
		matches = 0,
		kills = 0,
		wins = 0,
		directed = 0,
		chests = 0,
		inventory = { { uid = 1, outfit = "Contestant", mutation = nil } },
		nextUid = 2,
		equipped = 1,
		emotes = { Wave = true },
		themes = { Default = true },
		equippedTheme = "Default",
		equippedPerks = {},
		workshop = {},
		workshopSlots = 1,
		pity = 0,
		weekly = { week = -1, progress = {}, claimed = {} },
		starterOpened = false,
		purchases = {},
		mutationsSeen = {},
		freeCrates = 0,
		encoreCrates = 0,
		boughtEpoch = {},
		lastDaily = -1,
		bestPlace = 0,
		bestKills = 0,
		grudges = {},
		rival = "",
		lastShow = {},
	}
end

-- Fills any missing field from defaults so old saves (or junk) load safely.
function Profile.migrate(raw: any, now: number): Data
	local fresh = Profile.new(now)
	if type(raw) ~= "table" then
		return fresh
	end
	local out: any = fresh
	for k, v in raw do
		local sameType = out[k] ~= nil and type(out[k]) == type(v)
		if sameType or (k == "equipped" and type(v) == "number") then
			out[k] = v
		end
	end
	out.version = VERSION
	if out.coins < 0 then
		out.coins = 0
	end
	return out :: Data
end

function Profile.addItem(p: Data, outfit: string, mutation: string?): InvItem
	local item = { uid = p.nextUid, outfit = outfit, mutation = mutation }
	p.nextUid += 1
	table.insert(p.inventory, item)
	if mutation then
		p.mutationsSeen[mutation] = true
	end
	return item
end

function Profile.findItem(p: Data, uid: number): (InvItem?, number?)
	for i, it in p.inventory do
		if it.uid == uid then
			return it, i
		end
	end
	return nil, nil
end

function Profile.removeItem(p: Data, uid: number): InvItem?
	local it, i = Profile.findItem(p, uid)
	if it and i then
		table.remove(p.inventory, i)
		if p.equipped == uid then
			p.equipped = nil
		end
		return it
	end
	return nil
end

function Profile.ownsOutfit(p: Data, outfit: string): boolean
	for _, it in p.inventory do
		if it.outfit == outfit then
			return true
		end
	end
	return false
end

function Profile.uniqueOutfits(p: Data): number
	local seen: { [string]: boolean } = {}
	local n = 0
	for _, it in p.inventory do
		if not seen[it.outfit] then
			seen[it.outfit] = true
			n += 1
		end
	end
	return n
end

function Profile.spend(p: Data, amount: number): boolean
	if amount < 0 or p.coins < amount then
		return false
	end
	p.coins -= amount
	return true
end

return Profile
