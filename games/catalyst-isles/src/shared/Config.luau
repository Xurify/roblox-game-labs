--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.

export type Gauntlet = {
	element: string,
	name: string,
	shape: string, -- Cone | Zone | Chain | Cloud | Slam
	range: number,
	radius: number,
	angle: number,
	damage: number,
	cooldown: number,
	cost: number,
	island: number, -- island that must be unlocked before it can be bought
	blurb: string,
}

export type Island = { name: string, renown: number, perk: string }

local Config = {
	Title = "Catalyst Isles",
	Build = "0.4.0",
}

Config.Gauntlets = {
	Fire = {
		element = "Fire",
		name = "Cinder",
		shape = "Cone",
		range = 22,
		radius = 0,
		angle = 60,
		damage = 14,
		cooldown = 0.8,
		cost = 0,
		island = 1,
		blurb = "Wide flame cone. Ignites toxic clouds and oil.",
	},
	Frost = {
		element = "Frost",
		name = "Rime",
		shape = "Zone",
		range = 34,
		radius = 9,
		angle = 0,
		damage = 10,
		cooldown = 1.0,
		cost = 0,
		island = 1,
		blurb = "Ground zone. Freezes targets and water into skate paths.",
	},
	Storm = {
		element = "Storm",
		name = "Tempest",
		shape = "Chain",
		range = 38,
		radius = 14,
		angle = 0,
		damage = 12,
		cooldown = 1.0,
		cost = 250,
		island = 3,
		blurb = "Locks on and arcs between up to 3 targets. Conducts through water.",
	},
	Toxic = {
		element = "Toxic",
		name = "Miasma",
		shape = "Cloud",
		range = 30,
		radius = 10,
		angle = 0,
		damage = 5,
		cooldown = 1.5,
		cost = 400,
		island = 4,
		blurb = "Lingering cloud. Light it with fire for Dragonfire.",
	},
	Wind = {
		element = "Wind",
		name = "Gale",
		shape = "Cone",
		range = 24,
		radius = 0,
		angle = 75,
		damage = 8,
		cooldown = 0.8,
		cost = 600,
		island = 5,
		blurb = "Knockback cone. Spins fire or storm auras into tornadoes.",
	},
	Stone = {
		element = "Stone",
		name = "Bedrock",
		shape = "Slam",
		range = 28,
		radius = 8,
		angle = 0,
		damage = 16,
		cooldown = 1.3,
		cost = 900,
		island = 6,
		blurb = "Ground slam. Shatters frozen targets for huge damage.",
	},
} :: { [string]: Gauntlet }

Config.GauntletOrder = { "Fire", "Frost", "Storm", "Toxic", "Wind", "Stone" }
Config.StarterGauntlets = { "Fire", "Frost" }

Config.Combat = {
	PlayerHealth = 100,
	ReactionBaseDamage = 18,
	MasteryDamagePerLevel = 0.02, -- +2% per mastery level, capped (earned, never sold)
	MasteryDamageCapLevel = 10,
	SoftLockRange = 40,
	SoftLockConeDegrees = 70,
	CastRateLimit = 8, -- casts per second accepted from one client across all slots
	MaxCastDistanceSlack = 12,
	RespawnSeconds = 3,
	SpawnShieldSeconds = 3,
	HitStopSeconds = 0.06,
	TornadoSeconds = 6,
	TornadoTick = 0.5,
	CloudSeconds = 4,
	CloudTick = 0.8,
	BurningTick = 1.0,
	BurningDamage = 4,
	MiasmaDamage = 3,
	IceSpeedBonus = 14,
	MudSpeedPenalty = 8,
	BaseWalkSpeed = 18,
	DashCooldown = 2.5,
	DashPower = 70,
}

-- Both flasks at once: see Sim/Catalyst.
Config.Catalyst = {
	Need = 8, -- reactions to fill the dish
	Gap = 0.25,
	BotShare = 0.5,
	Windup = 0.95, -- seconds between the throw and the landing: time to run, or to be frozen in place
	Pull = 0.3, -- the star drags everyone inward this long before it lands
	Radius = 13,
	Range = 30,
	Damage = 14, -- per flask, before the reactions
	Throw = 62,
}

Config.Rewards = {
	KillShards = 10,
	AssistShards = 6,
	ReactionShards = 1,
	CrossPlayerReactionShards = 3,
	CodexShards = 5, -- once per reaction, when it is first painted into the codex
	KillRenown = 30,
	AssistRenown = 15,
	ReactionRenown = 4,
	FirstSparkChest = 60, -- guaranteed reward for the first knockout ever
	RaidClearShards = 120,
	RaidClearRenown = 220,
	RankedWinShards = 60,
	RankedWinRenown = 90,
	RankedLossShards = 25,
	RankedLossRenown = 40,
	SparkCourtShards = 2, -- One Spark: for every new court reached
	SparkHourShards = 24, -- and never more than this in an hour: less than one lost duel
	WeatherBossShards = 150,
	WeatherBossRenown = 250,
	CoPlayBonus = 0.2, -- +20% when playing with another real player
	MasteryXpPerHit = 2,
	MasteryXpPerReaction = 6,
	UnbankedLossFraction = 0.5, -- only unbanked run shards are at risk on knockout
	BankAtShrineSeconds = 0, -- banking is instant at any shrine / mode end
}

Config.Islands = {
	{ name = "Ember Atoll", renown = 0, perk = "Cinder + Rime gauntlets, the Battlegrounds" },
	{ name = "Frostfen Reach", renown = 250, perk = "Raid: Glacier Warden, the Relic Forge, trail colors" },
	{ name = "Stormspire", renown = 650, perk = "Tempest gauntlet, ranked 2v2, Awakening trial (day 4+)" },
	{ name = "Miasma Marsh", renown = 1700, perk = "Miasma gauntlet, raid: Cinder Hydra" },
	{ name = "Galecrest", renown = 3000, perk = "Gale gauntlet, ranked 3v3" },
	{ name = "Stoneheart", renown = 4600, perk = "Bedrock gauntlet, raid: Basalt Tyrant" },
	{ name = "Awakening Sanctum", renown = 6600, perk = "Mythic relic odds up; the endless Rift Isles beyond" },
} :: { Island }
Config.RiftIsle = { base = 6600, step = 2600, exponent = 1.2 } -- islands 8+ are endless Rift Isles

Config.Mastery = {
	XpBase = 240,
	XpExponent = 1.5,
	AttuneShardBase = 120,
	AttuneShardExponent = 1.4,
	PerkLevels = { [3] = "Empowered radius +15%", [5] = "Signature trail", [10] = "Mastery aura" },
}

Config.Awakening = {
	UnlockDay = 4, -- account day the trial opens (day-4 to day-6 layer)
	MinIsland = 3,
	TrialShards = 300,
}

Config.Session = {
	-- Model of a first session used by the pacing/economy sims (mirrors the live tuning).
	FirstCastSeconds = 4,
	CastIntervalSeconds = 3,
	FirstKillSeconds = 32, -- the first opponent is a Rookie bot with low HP
	KillIntervalSeconds = 34,
	AssistsPerKill = 0.6,
	ReactionsPerMinute = 5,
	CrossReactionsPerMinute = 1.2,
	FfaMinutes = 5,
	RaidMinutes = 4,
	RankedMinutes = 3,
	TransitionSeconds = 6,
}

Config.Pacing = {
	FirstActionSeconds = 4,
	FirstRewardSeconds = 32,
}

Config.Bots = {
	FillFfaTo = 6,
	FirstVisitRivals = 3, -- in the town while everyone there is on their first visit
	RookieHealth = 55,
	Health = 100,
	RookieCastInterval = 2.6,
	CastInterval = 1.6,
	ThinkInterval = 0.25,
	AggroRange = 70,
	Names = {
		"Ashwyn",
		"Brisk",
		"Cobalt",
		"Dune",
		"Ember",
		"Fennick",
		"Gale",
		"Hollow",
		"Ivo",
		"Juno",
		"Kestrel",
		"Lumen",
		"Moss",
		"Nyx",
		"Oriel",
		"Pike",
	},
}

Config.Ranked = {
	StartRating = 1000,
	K = 32,
	RookieMatches = 5,
	ScoreToWin = 5,
	MatchSeconds = 120,
	Sizes = { 1, 2, 3 },
	SizeIsland = { 1, 3, 5 }, -- island needed for 1v1 / 2v2 / 3v3
	FormingSeconds = 4,
}

Config.Raid = {
	Bosses = {
		{
			name = "Glacier Warden",
			aura = "Frozen",
			health = 2200,
			armor = 10,
			island = 2,
			color = { 150, 220, 255 },
		},
		{
			name = "Cinder Hydra",
			aura = "Fire",
			health = 2800,
			armor = 12,
			island = 4,
			color = { 255, 120, 50 },
		},
		{
			name = "Basalt Tyrant",
			aura = "Stone",
			health = 3400,
			armor = 14,
			island = 6,
			color = { 140, 110, 90 },
		},
	},
	PartySize = 4,
	RawDamageWhileArmored = 0.1,
	ExposedSeconds = 8,
	ExposedMultiplier = 1.5,
	ArmorRegenFraction = 0.5,
	SlamInterval = 5,
	SlamTelegraph = 1.2,
	SlamDamage = 22,
	SlamRadius = 12,
	AuraCycleSeconds = 9,
	TimeLimit = 300,
	FormingSeconds = 4,
	BossAuraCycles = {
		{ "Frozen", "Wet" },
		{ "Fire", "Toxic" },
		{ "Stone", "Fire" },
	},
	FailShards = 30,
	Trial = { name = "Catalyst Echo", health = 2600, armor = 12, color = { 255, 240, 160 } },
}

Config.WeatherBosses = {
	{ name = "Storm Leviathan", weather = "Rain", aura = "Wet", color = { 120, 120, 255 } },
	{ name = "Cinder Colossus", weather = "Heatwave", aura = "Fire", color = { 255, 110, 40 } },
	{ name = "Rime Wyrm", weather = "Snow", aura = "Frost", color = { 180, 240, 255 } },
	{ name = "Blight Matron", weather = "Smog", aura = "Toxic", color = { 140, 220, 60 } },
}
Config.WeatherBoss = { Health = 3000, Armor = 8, Minutes = 4, PeriodSeconds = 3600 }

Config.Mutations = {
	BaseChance = 0.05,
	PityRolls = 20,
	List = {
		{ name = "Volcanic", color = { 255, 80, 20 }, bonus = "Reaction radius +10%" },
		{ name = "Void-Forged", color = { 90, 40, 160 }, bonus = "Reactions pull targets in" },
		{ name = "Prismatic", color = { 255, 255, 255 }, bonus = "Rainbow casts, +10% shards" },
		{ name = "Tempest-Born", color = { 170, 140, 255 }, bonus = "Chains jump once more" },
		{ name = "Glacial Heart", color = { 160, 240, 255 }, bonus = "Freezes last 20% longer" },
		{ name = "Plaguebloom", color = { 130, 230, 60 }, bonus = "Clouds linger 1 s longer" },
	},
}

Config.Relics = {
	{ id = "ember_idol", name = "Ember Idol", rarity = "Common", value = 40 },
	{ id = "frost_lens", name = "Frost Lens", rarity = "Common", value = 40 },
	{ id = "storm_coil", name = "Storm Coil", rarity = "Rare", value = 110 },
	{ id = "toxic_censer", name = "Toxic Censer", rarity = "Rare", value = 110 },
	{ id = "gale_feather", name = "Gale Feather", rarity = "Epic", value = 260 },
	{ id = "basalt_heart", name = "Basalt Heart", rarity = "Epic", value = 260 },
	{ id = "catalyst_core", name = "Catalyst Core", rarity = "Mythic", value = 700 },
}
Config.RelicWeights = { Common = 60, Rare = 28, Epic = 10, Mythic = 2 }

Config.Forge = {
	InfusionSeconds = 8 * 3600,
	Cost = 80,
	Slots = 1,
	PassSlots = 2,
	MinIsland = 2,
}

Config.Merchant = {
	RotationSeconds = 2 * 3600,
	OfferCount = 4,
	Pool = {
		{ id = "relic_roll", name = "Sealed Relic", price = 120, kind = "relic" },
		{ id = "trail_ember", name = "Ember trail color", price = 150, kind = "trail", value = "Ember" },
		{ id = "trail_aurora", name = "Aurora trail color", price = 220, kind = "trail", value = "Aurora" },
		{ id = "trail_void", name = "Void trail color", price = 300, kind = "trail", value = "Void" },
		{ id = "mutation_roll", name = "Mutation Catalyst", price = 260, kind = "mutation" },
		{ id = "forge_rush", name = "Forge Rush (-4 h)", price = 90, kind = "rush" },
		{ id = "xp_tonic", name = "Mastery Tonic (+150 XP)", price = 100, kind = "xp" },
		{ id = "skin_obsidian", name = "Obsidian gauntlet skin", price = 400, kind = "skin", value = "Obsidian" },
	},
}

Config.Weekly = {
	EpochOffset = 345600, -- Monday 00:00 UTC alignment
	Seasons = {
		{ name = "Season of Embers", element = "Fire" },
		{ name = "Season of Rime", element = "Frost" },
		{ name = "Season of Storms", element = "Storm" },
		{ name = "Season of Blight", element = "Toxic" },
		{ name = "Season of Gales", element = "Wind" },
		{ name = "Season of Stone", element = "Stone" },
	},
	FeaturedMultiplier = 1.5,
	ClaimShards = 100,
}

Config.Shop = {
	-- Monetization stubs: cosmetics, convenience and passes only. Granted for free in Studio.
	Products = {
		{ id = "skin_aurora", name = "Aurora gauntlet skin", robux = 149, kind = "skin", value = "Aurora" },
		{ id = "skin_obsidian", name = "Obsidian gauntlet skin", robux = 149, kind = "skin", value = "Obsidian" },
		{ id = "trail_rainbow", name = "Rainbow spell trail", robux = 99, kind = "trail", value = "Rainbow" },
		{ id = "trail_gold", name = "Gilded spell trail", robux = 99, kind = "trail", value = "Gilded" },
		{ id = "raid_pass", name = "Raid Pass (extra chest roll)", robux = 299, kind = "pass", value = "RaidPass" },
		{ id = "forge_slot", name = "Second forge slot", robux = 199, kind = "pass", value = "ForgeSlot" },
	},
}

Config.Trails = {
	Default = { 255, 255, 255 },
	Ember = { 255, 120, 40 },
	Aurora = { 90, 255, 200 },
	Void = { 110, 40, 200 },
	Rainbow = { 255, 80, 200 },
	Gilded = { 255, 210, 80 },
}

Config.Skins = {
	Default = { 200, 200, 210 },
	Aurora = { 90, 255, 200 },
	Obsidian = { 30, 26, 40 },
}

return Config
