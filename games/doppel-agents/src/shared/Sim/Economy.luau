--!strict
-- Profile shape, wallet rules and every Cred faucet and sink: merchant, decrypt rack,
-- mutation rolls with pity, rerolls, weekly Case File, stubbed purchases.
-- Pure: randomness, clock, catalog and tunables are passed in.

export type Outfit = { uid: string, base: string, mutation: string? }
export type Drive = { tier: number, readyAt: number }
export type Stats = {
	copies: number,
	intel: number,
	takedowns: number,
	cracks: number,
	extracts: number,
	galaHeists: number,
}
export type Dossier = {
	open: string,
	cover: number,
	nights: number,
	files: { [string]: { you: number, them: number, known: number } },
}
export type Profile = {
	v: number,
	cred: number,
	xp: number,
	rank: number,
	renown: number,
	firstJoin: number,
	lastLogin: number,
	heists: number,
	wins: number,
	outfits: { Outfit },
	nextUid: number,
	equipped: string,
	rack: { Drive },
	rackSlots: number,
	agent: string,
	skins: { string },
	skin: string,
	pity: number,
	weekly: { week: number, base: Stats, claimed: boolean },
	merchant: { index: number, bought: { string } },
	purchases: { string },
	stats: Stats,
	rankSeen: number, -- highest rank whose unlock has been granted
	dossier: Dossier, -- the file on your rival and your longest cover (Sim/Dossier)
}

export type CatalogItem = { id: string, name: string, tier: string, price: number }
export type MutationDef = { id: string, name: string, weight: number, value: number }
export type EconomyTuning = {
	MerchantRotateSeconds: number,
	MerchantSlots: number,
	RerollMutationCost: number,
	RerollMutationChance: number,
	ExtraRackSlotCost: number,
	RackSlots: number,
	MaxRackSlots: number,
	DriveChance: number,
	DecryptHours: { number },
	DecryptCred: { number },
	DecryptOutfitChance: number,
	StartingCred: number,
}
export type MutationTuning = {
	BaseChance: number,
	GalaMultiplier: number,
	PityCopies: number,
	List: { MutationDef },
}
export type Offer = { id: string, base: string, mutation: string?, price: number }

local Economy = {}
Economy.Version = 1

local function emptyStats(): Stats
	return { copies = 0, intel = 0, takedowns = 0, cracks = 0, extracts = 0, galaHeists = 0 }
end
Economy.emptyStats = emptyStats

function Economy.newProfile(now: number, e: EconomyTuning): Profile
	return {
		v = Economy.Version,
		cred = e.StartingCred,
		xp = 0,
		rank = 1,
		renown = 0,
		firstJoin = now,
		lastLogin = now,
		heists = 0,
		wins = 0,
		outfits = { { uid = "o1", base = "trench", mutation = nil } },
		nextUid = 2,
		equipped = "o1",
		rack = {},
		rackSlots = e.RackSlots,
		agent = "quill",
		skins = {},
		skin = "",
		pity = 0,
		weekly = { week = -1, base = emptyStats(), claimed = false },
		merchant = { index = -1, bought = {} },
		purchases = {},
		stats = emptyStats(),
		rankSeen = 1,
		dossier = { open = "", cover = 0, nights = 0, files = {} },
	}
end

-- Fill anything missing from older or corrupt saves; never trust stored types.
function Economy.migrate(raw: any, now: number, e: EconomyTuning): Profile
	local p = Economy.newProfile(now, e)
	if type(raw) ~= "table" then
		return p
	end
	local function num(key: string, default: number): number
		local v = raw[key]
		return if type(v) == "number" and v == v then v else default
	end
	local function str(key: string, default: string): string
		local v = raw[key]
		return if type(v) == "string" then v else default
	end
	p.cred = math.max(0, num("cred", p.cred))
	p.xp = math.max(0, num("xp", 0))
	p.rank = math.max(1, math.floor(num("rank", 1)))
	p.renown = math.max(0, num("renown", 0))
	p.firstJoin = num("firstJoin", now)
	p.lastLogin = num("lastLogin", now)
	p.heists = num("heists", 0)
	p.wins = num("wins", 0)
	p.nextUid = math.max(2, num("nextUid", 2))
	p.equipped = str("equipped", "o1")
	p.rackSlots = math.clamp(num("rackSlots", e.RackSlots), e.RackSlots, e.MaxRackSlots)
	p.agent = str("agent", "quill")
	p.skin = str("skin", "")
	p.pity = math.max(0, num("pity", 0))
	if type(raw.dossier) == "table" then
		p.dossier = raw.dossier -- checked field by field by Dossier.book when the store loads it
	end
	p.rankSeen = math.max(1, num("rankSeen", p.rank))
	if type(raw.outfits) == "table" then
		local list: { Outfit } = {}
		for _, o in raw.outfits do
			if type(o) == "table" and type(o.uid) == "string" and type(o.base) == "string" then
				table.insert(list, {
					uid = o.uid,
					base = o.base,
					mutation = if type(o.mutation) == "string" then o.mutation else nil,
				})
			end
		end
		if #list > 0 then
			p.outfits = list
		end
	end
	if type(raw.rack) == "table" then
		for _, d in raw.rack do
			if type(d) == "table" and type(d.tier) == "number" and type(d.readyAt) == "number" then
				table.insert(p.rack, { tier = d.tier, readyAt = d.readyAt })
			end
		end
	end
	local function strList(v: any): { string }
		local out: { string } = {}
		if type(v) == "table" then
			for _, s in v do
				if type(s) == "string" then
					table.insert(out, s)
				end
			end
		end
		return out
	end
	p.skins = strList(raw.skins)
	p.purchases = strList(raw.purchases)
	local function stats(v: any): Stats
		local s = emptyStats()
		if type(v) == "table" then
			for _, k in { "copies", "intel", "takedowns", "cracks", "extracts", "galaHeists" } do
				if type(v[k]) == "number" then
					(s :: any)[k] = v[k]
				end
			end
		end
		return s
	end
	p.stats = stats(raw.stats)
	if type(raw.weekly) == "table" then
		p.weekly = {
			week = if type(raw.weekly.week) == "number" then raw.weekly.week else -1,
			base = stats(raw.weekly.base),
			claimed = raw.weekly.claimed == true,
		}
	end
	if type(raw.merchant) == "table" and type(raw.merchant.index) == "number" then
		p.merchant = { index = raw.merchant.index, bought = strList(raw.merchant.bought) }
	end
	if not Economy.findOutfit(p, p.equipped) then
		p.equipped = p.outfits[1].uid
	end
	return p
end

-- Wallet ------------------------------------------------------------------

function Economy.grant(p: Profile, cred: number)
	p.cred = math.max(0, p.cred + math.floor(cred))
end

function Economy.spend(p: Profile, cost: number): boolean
	if cost < 0 or p.cred < cost then
		return false
	end
	p.cred -= cost
	return true
end

-- Wardrobe ----------------------------------------------------------------

function Economy.findOutfit(p: Profile, uid: string): (Outfit?, number)
	for i, o in p.outfits do
		if o.uid == uid then
			return o, i
		end
	end
	return nil, 0
end

function Economy.ownsBase(p: Profile, base: string): boolean
	for _, o in p.outfits do
		if o.base == base and o.mutation == nil then
			return true
		end
	end
	return false
end

function Economy.addOutfit(p: Profile, base: string, mutation: string?): Outfit
	local o: Outfit = { uid = "o" .. p.nextUid, base = base, mutation = mutation }
	p.nextUid += 1
	table.insert(p.outfits, o)
	return o
end

function Economy.equip(p: Profile, uid: string): boolean
	if Economy.findOutfit(p, uid) then
		p.equipped = uid
		return true
	end
	return false
end

function Economy.mutationDef(m: MutationTuning, id: string?): MutationDef?
	if id == nil then
		return nil
	end
	for _, def in m.List do
		if def.id == id then
			return def
		end
	end
	return nil
end

local TierValue = { common = 1, rare = 2, epic = 4, premium = 3 }

function Economy.catalogItem(catalog: { CatalogItem }, id: string): CatalogItem?
	for _, item in catalog do
		if item.id == id then
			return item
		end
	end
	return nil
end

-- Trade value: base tier x mutation rarity. Used for the trade fairness meter.
function Economy.outfitValue(o: Outfit, catalog: { CatalogItem }, m: MutationTuning): number
	local item = Economy.catalogItem(catalog, o.base)
	local base = if item then (TierValue :: any)[item.tier] or 1 else 1
	local def = Economy.mutationDef(m, o.mutation)
	return base * (if def then def.value else 1)
end

-- Mutations: copying a look can roll a rare variant. Pity guarantees one by PityCopies.
function Economy.rollMutation(p: Profile, rand: () -> number, gala: boolean, m: MutationTuning): string?
	p.pity += 1
	local chance = m.BaseChance * (if gala then m.GalaMultiplier else 1)
	if p.pity < m.PityCopies and rand() >= chance then
		return nil
	end
	p.pity = 0
	local total = 0
	for _, def in m.List do
		total += def.weight
	end
	local r = rand() * total
	for _, def in m.List do
		r -= def.weight
		if r < 0 then
			return def.id
		end
	end
	return m.List[#m.List].id
end

-- Reroll a mutated outfit's mutation (or try to mutate a plain one). Pure Cred sink.
function Economy.reroll(
	p: Profile,
	uid: string,
	rand: () -> number,
	e: EconomyTuning,
	m: MutationTuning
): (boolean, string?)
	local o = Economy.findOutfit(p, uid)
	if not o then
		return false, "missing"
	end
	if o.base == "trench" and o.mutation == nil then
		return false, "starter"
	end
	if not Economy.spend(p, e.RerollMutationCost) then
		return false, "cred"
	end
	if o.mutation == nil and rand() >= e.RerollMutationChance * 4 then
		return true, nil
	end
	local before = o.mutation
	local pity = p.pity
	p.pity = m.PityCopies -- force a roll
	o.mutation = Economy.rollMutation(p, rand, false, m) or before
	p.pity = pity
	return true, o.mutation
end

-- Merchant: same stock on every server for a 2h window. 3 plain outfits + 1 mutated.
function Economy.merchantStock(
	index: number,
	catalog: { CatalogItem },
	e: EconomyTuning,
	m: MutationTuning,
	hash: (...number) -> number
): { Offer }
	local pool: { CatalogItem } = {}
	for _, item in catalog do
		if item.price > 0 then
			table.insert(pool, item)
		end
	end
	local offers: { Offer } = {}
	local used: { [string]: boolean } = {}
	local salt = 0
	while #offers < e.MerchantSlots - 1 and salt < 64 do
		local item = pool[(hash(index, salt, 31) % #pool) + 1]
		salt += 1
		if not used[item.id] then
			used[item.id] = true
			table.insert(offers, { id = "m" .. #offers + 1, base = item.id, mutation = nil, price = item.price })
		end
	end
	local item = pool[(hash(index, 977) % #pool) + 1]
	local total = 0
	for _, def in m.List do
		total += def.weight
	end
	local r = (hash(index, 1499) % 10000) / 10000 * total
	local mut = m.List[1]
	for _, def in m.List do
		r -= def.weight
		if r < 0 then
			mut = def
			break
		end
	end
	table.insert(
		offers,
		{ id = "m" .. e.MerchantSlots, base = item.id, mutation = mut.id, price = item.price + 450 * mut.value }
	)
	return offers
end

function Economy.buyOffer(p: Profile, index: number, offers: { Offer }, offerId: string): (boolean, string?, Outfit?)
	if p.merchant.index ~= index then
		p.merchant = { index = index, bought = {} }
	end
	if table.find(p.merchant.bought, offerId) then
		return false, "sold", nil
	end
	for _, offer in offers do
		if offer.id == offerId then
			if offer.mutation == nil and Economy.ownsBase(p, offer.base) then
				return false, "owned", nil
			end
			if not Economy.spend(p, offer.price) then
				return false, "cred", nil
			end
			table.insert(p.merchant.bought, offerId)
			return true, nil, Economy.addOutfit(p, offer.base, offer.mutation)
		end
	end
	return false, "missing", nil
end

-- Decrypt rack: drives from heists decrypt over real hours (overnight timers).
function Economy.addDrive(p: Profile, now: number, rand: () -> number, e: EconomyTuning): Drive?
	if #p.rack >= p.rackSlots then
		return nil
	end
	local r = rand()
	local tier = if r < 0.55 then 1 elseif r < 0.88 then 2 else 3
	local d: Drive = { tier = tier, readyAt = now + e.DecryptHours[tier] * 3600 }
	table.insert(p.rack, d)
	return d
end

export type DriveReward = { tier: number, cred: number, outfit: Outfit? }

function Economy.collectDrives(
	p: Profile,
	now: number,
	rand: () -> number,
	catalog: { CatalogItem },
	e: EconomyTuning,
	m: MutationTuning
): { DriveReward }
	local out: { DriveReward } = {}
	for i = #p.rack, 1, -1 do
		local d = p.rack[i]
		if now >= d.readyAt then
			table.remove(p.rack, i)
			local reward: DriveReward = { tier = d.tier, cred = e.DecryptCred[d.tier], outfit = nil }
			Economy.grant(p, reward.cred)
			if rand() < e.DecryptOutfitChance * d.tier / 2 then
				local pool: { CatalogItem } = {}
				for _, item in catalog do
					if item.price > 0 and not Economy.ownsBase(p, item.id) then
						table.insert(pool, item)
					end
				end
				if #pool > 0 then
					local item = pool[math.floor(rand() * #pool) + 1]
					local mut = if d.tier == 3 then Economy.rollMutation(p, rand, true, m) else nil
					reward.outfit = Economy.addOutfit(p, item.id, mut)
				end
			end
			table.insert(out, reward)
		end
	end
	return out
end

function Economy.buyRackSlot(p: Profile, e: EconomyTuning): boolean
	if p.rackSlots >= e.MaxRackSlots then
		return false
	end
	if not Economy.spend(p, e.ExtraRackSlotCost) then
		return false
	end
	p.rackSlots += 1
	return true
end

-- Weekly Case File progress = stat now minus stat at week start.
function Economy.weeklyProgress(p: Profile, week: number, stat: string): number
	if p.weekly.week ~= week then
		p.weekly = { week = week, base = table.clone(p.stats), claimed = false }
	end
	return ((p.stats :: any)[stat] or 0) - ((p.weekly.base :: any)[stat] or 0)
end

function Economy.claimWeekly(
	p: Profile,
	week: number,
	stat: string,
	target: number,
	cred: number,
	rand: () -> number,
	catalog: { CatalogItem },
	m: MutationTuning
): (boolean, Outfit?)
	if p.weekly.claimed or Economy.weeklyProgress(p, week, stat) < target then
		return false, nil
	end
	p.weekly.claimed = true
	Economy.grant(p, cred)
	local pool: { CatalogItem } = {}
	for _, item in catalog do
		if item.price > 0 then
			table.insert(pool, item)
		end
	end
	local item = pool[math.floor(rand() * #pool) + 1]
	local saved = p.pity
	p.pity = m.PityCopies
	local mut = Economy.rollMutation(p, rand, false, m)
	p.pity = saved
	return true, Economy.addOutfit(p, item.id, mut)
end

-- Robux products are cosmetic/convenience only and stubbed in Studio.
export type Product = { id: string, name: string, kind: string, robux: number, productId: number }

function Economy.grantProduct(p: Profile, product: Product, e: EconomyTuning): boolean
	if product.kind == "outfit" then
		if Economy.ownsBase(p, "noir") then
			return false
		end
		Economy.addOutfit(p, "noir", nil)
	elseif product.kind == "gadgetSkin" then
		if table.find(p.skins, product.id) then
			return false
		end
		table.insert(p.skins, product.id)
	elseif product.kind == "convenience" then
		if p.rackSlots >= e.MaxRackSlots then
			return false
		end
		p.rackSlots += 1
	end
	table.insert(p.purchases, product.id)
	return true
end

return Economy
