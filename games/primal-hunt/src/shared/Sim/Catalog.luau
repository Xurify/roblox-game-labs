--!strict
-- Every unlockable in Primal Hunt: cosmetics, titles, trophy displays and rank rewards.
-- Pure data plus lookups; the server, the client and the Lune specs all read it.

export type Item = {
	Id: string,
	Display: string,
	Kind: string, -- "HunterPaint" | "JetTrail" | "ThornmawSkin" | "GloomwingSkin" | "Display" | "Title"
	Rarity: string, -- "Common" | "Rare" | "Epic" | "Legendary"
	Price: number, -- Bones at the merchant (0 = not sold for Bones)
	Source: string, -- "Merchant" | "Rank" | "Weekly" | "Shop"
	Tradeable: boolean,
	Color: { number },
}

export type RankReward = {
	Rank: number,
	Bones: number,
	Item: string?,
	Feature: string?, -- a system that opens at this rank
	Label: string,
}

local Catalog = {}

Catalog.RarityPrice = { Common = 140, Rare = 320, Epic = 720, Legendary = 1600 }
Catalog.RarityColor = {
	Common = { 0.75, 0.75, 0.75 },
	Rare = { 0.3, 0.6, 1 },
	Epic = { 0.7, 0.35, 1 },
	Legendary = { 1, 0.7, 0.15 },
}

local PALETTES = {
	{ "Ember", { 0.95, 0.35, 0.1 }, "Common" },
	{ "Frost", { 0.6, 0.85, 1 }, "Common" },
	{ "Moss", { 0.35, 0.6, 0.25 }, "Common" },
	{ "Dusk", { 0.45, 0.3, 0.6 }, "Rare" },
	{ "Bone", { 0.92, 0.88, 0.75 }, "Rare" },
	{ "Storm", { 0.35, 0.45, 0.6 }, "Rare" },
	{ "Tide", { 0.1, 0.55, 0.6 }, "Epic" },
	{ "Ash", { 0.25, 0.25, 0.27 }, "Epic" },
	{ "Venom", { 0.55, 0.9, 0.2 }, "Epic" },
	{ "Gilded", { 1, 0.78, 0.25 }, "Legendary" },
}

local KINDS = {
	{ "HunterPaint", "Armor Paint" },
	{ "JetTrail", "Jet Trail" },
	{ "ThornmawSkin", "Thornmaw Hide" },
	{ "GloomwingSkin", "Gloomwing Veil" },
	{ "Display", "Trophy Plinth" },
}

local TITLES = {
	"Fresh Tracker",
	"Trail Reader",
	"Dome Warden",
	"Flock Whisperer",
	"Crystal Breaker",
	"Beacon Keeper",
	"Night Stalker",
	"Apex Hunter",
	"Moonblooded",
	"Lodge Legend",
	"Mutation Chaser",
	"Thornbreaker",
	"Wingclipper",
	"Unbowed",
}

Catalog.Items = {} :: { Item }
Catalog.ById = {} :: { [string]: Item }

local function add(item: Item)
	table.insert(Catalog.Items, item)
	Catalog.ById[item.Id] = item
end

for _, kind in KINDS do
	for _, pal in PALETTES do
		local name, color, rarity = pal[1] :: string, pal[2] :: { number }, pal[3] :: string
		add({
			Id = kind[1] .. ":" .. name,
			Display = name .. " " .. kind[2],
			Kind = kind[1],
			Rarity = rarity,
			Price = Catalog.RarityPrice[rarity],
			Source = "Merchant",
			Tradeable = true,
			Color = color,
		})
	end
end
for i, title in TITLES do
	add({
		Id = "Title:" .. i,
		Display = title,
		Kind = "Title",
		Rarity = if i % 4 == 0 then "Epic" else "Rare",
		Price = 0,
		Source = "Rank",
		Tradeable = false,
		Color = { 1, 0.9, 0.6 },
	})
end
-- Shop cosmetics (Robux, stubbed in Studio). Cosmetic only, never power.
for _, s in
	{
		{ "Shop:Obsidian", "Obsidian Thornmaw Hide", "ThornmawSkin", { 0.08, 0.06, 0.1 } },
		{ "Shop:Aurora", "Aurora Gloomwing Veil", "GloomwingSkin", { 0.3, 1, 0.75 } },
		{ "Shop:Sunforged", "Sunforged Armor Paint", "HunterPaint", { 1, 0.6, 0.2 } },
		{ "Shop:Comet", "Comet Jet Trail", "JetTrail", { 0.8, 0.9, 1 } },
		{ "Shop:Antler", "Antler Throne Plinth", "Display", { 0.6, 0.45, 0.3 } },
	}
do
	add({
		Id = s[1] :: string,
		Display = s[2] :: string,
		Kind = s[3] :: string,
		Rarity = "Legendary",
		Price = 0,
		Source = "Shop",
		Tradeable = false,
		Color = s[4] :: { number },
	})
end

Catalog.Passes = {
	{ Id = "Pass:ExtraBench", Display = "Third Workshop Bench", Kind = "Convenience", Robux = 149 },
	{ Id = "Pass:TrophyHall", Display = "Grand Trophy Hall (+12 display slots)", Kind = "Slots", Robux = 99 },
	{ Id = "Pass:HuntPass", Display = "Season Hunt Pass (cosmetic track)", Kind = "Pass", Robux = 399 },
}

-- Rank rewards: every rank gives something you can see; features open early, titles pace the long tail.
local FEATURES: { [number]: { string } } = {
	[2] = { "Chaos", "Two beasts at once" },
	[3] = { "Bench2", "Second workshop bench" },
	[4] = { "Trading", "Trading trophies" },
	[6] = { "Slots6", "Six places on the trophy wall" },
	[8] = { "Perks", "Choose your beast's perk" },
	[10] = { "Slots10", "Ten places on the trophy wall" },
}

function Catalog.rankReward(cfg: any, rank: number): RankReward
	local feature = FEATURES[rank]
	local item: string? = nil
	local label: string
	if feature then
		label = feature[2]
	else
		local titleIdx = math.floor((rank - 1) / 3) + 1
		if rank % 3 == 0 and titleIdx <= #TITLES then
			item = "Title:" .. titleIdx
			label = "Title: " .. TITLES[titleIdx]
		else
			-- cycle the merchant pool so rank-ups hand out real cosmetics
			local pool: { string } = {}
			for _, it in Catalog.Items do
				if it.Source == "Merchant" and it.Rarity ~= "Legendary" then
					table.insert(pool, it.Id)
				end
			end
			item = pool[((rank * 7) % #pool) + 1]
			label = Catalog.ById[item :: string].Display
		end
	end
	if rank > cfg.Economy.MaxRank then
		label = "Apex Star"
	end
	return {
		Rank = rank,
		Bones = 40 + rank * 12,
		Item = item,
		Feature = if feature then feature[1] else nil,
		Label = label,
	}
end

function Catalog.merchantPool(): { string }
	local pool = {}
	for _, it in Catalog.Items do
		if it.Source == "Merchant" then
			table.insert(pool, it.Id)
		end
	end
	return pool
end

return Catalog
