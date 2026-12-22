--!strict
-- Player profile shape, defaults and migration. Pure data, safe to serialize to a DataStore.

export type GauntletState = { owned: boolean, xp: number, level: number, mutation: string? }
export type Profile = {
	version: number,
	firstJoin: number,
	lastSeen: number,
	shards: number,
	renown: number,
	gauntlets: { [string]: GauntletState },
	loadout: { string },
	awakened: boolean,
	relics: { [string]: number },
	forge: { number }, -- readyAt timestamps of running infusions
	rating: number,
	rankedPlayed: number,
	rankedWins: number,
	lossStreak: number,
	mutationPity: number,
	skin: string,
	trail: string,
	skins: { [string]: boolean },
	trails: { [string]: boolean },
	passes: { [string]: boolean },
	firstSparkClaimed: boolean,
	trialPaid: boolean,
	kills: number,
	reactions: number,
	crossReactions: number,
	codex: { [string]: boolean }, -- reaction ids this player has caused
	raidsCleared: number,
	weatherBosses: number,
	merchantBought: { [string]: boolean },
	weeklyClaimed: number,
	sessions: number,
	spark: { [string]: number }, -- One Spark: today's tries and best, and the last court played
	bestChain: number,
	bestBank: number,
}

local Profile = {}
Profile.Version = 3

function Profile.new(now: number, elements: { string }, starters: { string }, startRating: number): Profile
	local gauntlets: { [string]: GauntletState } = {}
	for _, e in elements do
		gauntlets[e] = { owned = table.find(starters, e) ~= nil, xp = 0, level = 1, mutation = nil }
	end
	return {
		version = Profile.Version,
		firstJoin = now,
		lastSeen = now,
		shards = 0,
		renown = 0,
		gauntlets = gauntlets,
		loadout = table.clone(starters),
		awakened = false,
		relics = {},
		forge = {},
		rating = startRating,
		rankedPlayed = 0,
		rankedWins = 0,
		lossStreak = 0,
		mutationPity = 0,
		skin = "Default",
		trail = "Default",
		skins = { Default = true },
		trails = { Default = true },
		passes = {},
		firstSparkClaimed = false,
		trialPaid = false,
		kills = 0,
		reactions = 0,
		crossReactions = 0,
		codex = {},
		raidsCleared = 0,
		weatherBosses = 0,
		merchantBought = {},
		weeklyClaimed = -1,
		sessions = 0,
		spark = { day = -1, tries = 0, best = 0, lastDay = -1, lastBest = 0, courts = 0, solved = 0 },
		bestChain = 0,
		bestBank = 0,
	}
end

-- Fill any field missing from an older save with the default; drop nothing.
function Profile.migrate(saved: any, fresh: Profile): Profile
	if type(saved) ~= "table" then
		return fresh
	end
	local out: any = table.clone(fresh)
	for k, v in saved do
		if out[k] ~= nil and type(out[k]) == type(v) then
			out[k] = v
		end
	end
	for element, g in fresh.gauntlets do
		if type(out.gauntlets[element]) ~= "table" then
			out.gauntlets[element] = g
		end
	end
	out.version = Profile.Version
	return out :: Profile
end

function Profile.ownedElements(p: Profile, order: { string }): { string }
	local out = {}
	for _, e in order do
		local g = p.gauntlets[e]
		if g and g.owned then
			table.insert(out, e)
		end
	end
	return out
end

function Profile.slotCount(p: Profile): number
	return if p.awakened then 3 else 2
end

return Profile
