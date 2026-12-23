--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.

local Config = {}

Config.Title = "Sandsail Corsairs"
Config.Build = "0.3.0"

Config.Modules = { "sails", "legs", "hull", "cannons", "harpoon", "hold" }
Config.ModuleNames = {
	sails = "Sails",
	legs = "Walker Legs",
	hull = "Hull Plating",
	cannons = "Deck Cannons",
	harpoon = "Harpoon Rig",
	hold = "Cargo Hold",
}
Config.ModuleBlurb = {
	sails = "Top speed",
	legs = "Turn rate + evasion",
	hull = "Hull HP + repairs",
	cannons = "Damage, reload, barrels",
	harpoon = "Grapple + breach range",
	hold = "Loot multiplier",
}
Config.MaxTier = 15

-- Upgrade price for tier t -> t+1.
Config.Upgrade = {
	BaseScrap = 80,
	Growth = 1.55,
	CoresFromTier = 5, -- tiers >= this also cost cores
	CoresPerStep = 4,
	MasteryBaseScrap = 9000, -- past MaxTier: endless mastery stars (+1% each)
	MasteryGrowth = 1.12,
	MasteryCores = 24,
}

-- Ship stats per module tier: value = base + perTier * tier.
Config.ShipStats = {
	speedBase = 30,
	speedPerTier = 2.5,
	turnBase = 28, -- deg/s
	turnPerTier = 3,
	evasionPerTier = 0.018,
	hullBase = 480,
	hullPerTier = 64,
	repairBase = 5,
	repairPerTier = 0.6,
	cannonDamageBase = 32,
	cannonDamagePerTier = 5,
	reloadBase = 2.6,
	reloadPerTier = 0.05,
	cannonRangeBase = 176,
	cannonRangePerTier = 6,
	harpoonRangeBase = 80,
	harpoonRangePerTier = 8,
	harpoonCooldown = 5,
	breachRangeMul = 1.8,
	breachCooldown = 16,
	breachDamageBase = 60,
	breachDamagePerTier = 12,
	holdPerTier = 0.05,
	accelSeconds = 4,
	hover = 4.5,
}

Config.Sectors = {
	shallows = {
		id = "shallows",
		name = "Shallow Dunes",
		blurb = "Rookie bracket. Gear capped at tier 4. Raiders only, no rival crews.",
		recommendTier = 1, -- autopilot/bots and the economy sim pick sectors by this
		order = 1,
		gearCap = 4,
		minGear = 0,
		minRenown = 1,
		unlockDay = 1,
		pvp = false,
		sandstorm = false,
		dungeon = false,
		center = { x = 4200, z = 0 },
		size = 3000,
		ground = "Sand",
		lootMul = 1,
		coresPerCrate = 0,
		derelicts = 6,
		raider = { hp = 260, damage = 26, reload = 2.8, speed = 36, crew = 2, crewHp = 60, crewDamage = 8 },
		waveEvery = { 70, 95 },
		waveSize = { 1, 2 },
		surge = 2,
	},
	glassreach = {
		id = "glassreach",
		name = "Glassreach",
		blurb = "Gear capped at tier 9. Raider crews board your deck. Sun Cores drop here.",
		recommendTier = 6, -- autopilot/bots and the economy sim pick sectors by this
		order = 2,
		gearCap = 9,
		minGear = 14,
		minRenown = 4,
		unlockDay = 1,
		pvp = true,
		sandstorm = false,
		dungeon = false,
		center = { x = 8600, z = 0 },
		size = 3000,
		ground = "Glass",
		lootMul = 2.2,
		coresPerCrate = 0.5,
		derelicts = 6,
		raider = { hp = 560, damage = 46, reload = 2.6, speed = 46, crew = 3, crewHp = 110, crewDamage = 14 },
		waveEvery = { 65, 90 },
		waveSize = { 1, 2 },
		surge = 3,
	},
	deep = {
		id = "deep",
		name = "Deep Ergs",
		blurb = "No gear cap. Sandstorms, the Buried City vault, best mutations.",
		recommendTier = 12, -- autopilot/bots and the economy sim pick sectors by this
		order = 3,
		gearCap = 99,
		minGear = 30,
		minRenown = 6,
		unlockDay = 4,
		pvp = true,
		sandstorm = true,
		dungeon = true,
		center = { x = 13000, z = 0 },
		size = 3000,
		ground = "Sandstone",
		lootMul = 4,
		coresPerCrate = 1.4,
		derelicts = 5,
		raider = { hp = 1150, damage = 80, reload = 2.5, speed = 54, crew = 4, crewHp = 180, crewDamage = 22 },
		waveEvery = { 60, 85 },
		waveSize = { 1, 3 },
		surge = 3,
	},
}
Config.SectorOrder = { "shallows", "glassreach", "deep" }

Config.Voyage = {
	LaunchSeconds = 6, -- hub "Set Sail" -> deck in sector
	BeaconOpenAt = 760, -- seconds into voyage
	CountdownSeconds = 50,
	BeaconRadius = 90,
	BeaconHoldRadius = 140,
	TowerAt = { 300, 540 }, -- signal towers offer an early way home with half the hold
	TowerSeconds = 14, -- the offer stands this long, then the voyage goes on
	StormAt = 1020, -- sandstorm front closes in
	StormDamageFrac = 0.035, -- of max hull per second
	HardEndAt = 1200,
	FirstDerelictDistance = 340,
	DerelictSpacing = { 430, 620 },
	CratesPerDerelict = 3,
	CrateSeconds = 7, -- one crate, one salvager
	BotSalvageMul = 0.55, -- bot crew salvage speed vs a player
	HeaveToRadius = 45,
	DeadStretchGuard = 28, -- spawn flotsam if no beat for this long
	FlotsamAhead = 160,
	MaidenScoutAt = 60, -- weak scout raider: the guaranteed first win
	ScoutHpMul = 0.9,
	EngageRange = 260,
	BoardRange = 60,
	SurgeDelay = 8,
	CaravanMinute = 6, -- rookie mini-caravan arrives mid-voyage
	RecallCooldown = 4,
	CrewSize = 3, -- bot crewmates fill a ship up to this many hands
	CruiseFrac = 0.9, -- autopilot cruise vs top speed
	CombatSpeedFrac = 0.5, -- ships slow to fight
	RaiderApproachSeconds = 5, -- telegraph: raiders are visible this long before they open fire
	ScoutDamageMul = 0.5,
	CaravanHpScale = 0.6, -- in-voyage hauler is a lighter cousin of the hourly convoy
	CaravanEscorts = 1,
	CaravanEscapeSeconds = 120,
	BoardSuccess = 0.7,
	RepairDelay = 6, -- seconds out of combat before hull patches start
}

Config.Combat = {
	RippleSeconds = 0.085, -- gap between guns in a broadside
	AimCone = 0.86, -- cosine: how close the pointer must be to lock a hull
	PlayerAccuracyBase = 0.5,
	PlayerAccuracySkill = 0.45,
	BotGunnerRateMul = 0.6,
	IncomingHitBase = 0.78,
	IncomingHitSkill = 0.3,
	IncomingHitMin = 0.25,
	StrikeDamage = 34,
	StrikeRange = 9,
	StrikeArcDot = 0.2,
	StrikeCooldown = 0.45,
	CannonballSpeed = 220,
	HitRadius = 16,
	MarkSeconds = 2.2, -- an enemy volley shows its patch of sand this long before the guns go
	MarkRest = 1.6, -- and leaves at least this long before the next one
	MarkRadius = 15,
	LegSteps = { 0.66, 0.33 }, -- hull left when each leg is shot away
	LimpPerLeg = 0.13, -- raiders slow down by this much for each
	-- A raider on its last legs can be walked over: bigger plunder than the guns give, but you have to go and get it.
	Trample = {
		Crawl = 9, -- studs a second it can still manage
		HoldFire = 22, -- your crew leaves it to you for this long
		Haul = 190, -- hold W this close and the crew brings the bow round onto it
		Speed = 12, -- you have to be walking, not drifting
		Ahead = 30, -- how far in front of your deck the feet reach
		Behind = 12,
		Across = 17,
		Loot = 2,
	},
	CoplayGunPerHuman = 0.45, -- each extra human on the guns
	CoplayLootPerHuman = 0.2,
	CoplayLootMax = 0.6,
	CrewBotHp = 120,
	CrewBotDamage = 14,
	PlayerRespawnSeconds = 3,
}

Config.Loot = {
	CrateScrap = { 12, 22 },
	FlotsamScrap = { 6, 12 },
	RaiderScrap = { 18, 30 },
	CaravanScrap = { 140, 220 },
	CaravanCores = 3,
	RawGlassChance = 0.25,
	RelicChance = 0.18,
	RaiderRelicChance = 0.3,
	CaravanRelics = 2,
	MutationChance = 0.04,
	MutationPity = 28, -- guaranteed mutation after this many relic rolls without one
	Rarities = {
		{ id = "Common", weight = 60, value = 30 },
		{ id = "Uncommon", weight = 26, value = 70 },
		{ id = "Rare", weight = 10, value = 160 },
		{ id = "Epic", weight = 3.4, value = 420 },
		{ id = "Mythic", weight = 0.6, value = 1200 },
	},
	Mutations = {
		{ id = "Sunforged", weight = 40, mul = 2, color = { 255, 170, 60 } },
		{ id = "Glassborn", weight = 28, mul = 2.5, color = { 140, 230, 255 } },
		{ id = "Mirage", weight = 18, mul = 3, color = { 220, 140, 255 } },
		{ id = "Stormcalled", weight = 10, mul = 4, color = { 120, 200, 140 } },
		{ id = "Duneheart", weight = 4, mul = 8, color = { 255, 90, 90 } },
	},
	RelicNames = {
		"Brass Astrolabe",
		"Saltbone Charm",
		"Mirage Coin",
		"Storm Lantern",
		"Dune Pearl",
		"Wyrm Fang",
		"Sun Dial Shard",
		"Gilded Compass",
		"Old Sail Pin",
		"Scarab Idol",
	},
}

Config.Xp = {
	Crate = 6,
	Flotsam = 3,
	RaiderSunk = 14,
	RaiderBoarded = 20,
	Caravan = 40,
	Extracted = 60,
	Turned = 35, -- went home early with half the hold
	Wrecked = 20,
	Mutation = 10,
	Upgrade = 4,
}

-- Renown: endless levels. Each entry names the unlock it grants.
Config.Renown = {
	Thresholds = { 0, 90, 300, 870, 1450, 2100, 2900, 3900, 5100, 6500 },
	BeyondStep = 2600, -- extra XP per level past the table, growing 8% per level
	BeyondGrowth = 1.08,
	Unlocks = {
		[2] = "Refinery Furnace",
		[3] = "Breach Pod Launcher",
		[4] = "Glassreach Charter",
		[5] = "Second Cannon Crew",
		[6] = "Deep Ergs Charter",
		[7] = "Vault Key: Buried City",
		[8] = "Twin-Mast Rig (cosmetic)",
		[10] = "Corsair Title",
	},
	BreachLevel = 3,
	RefineryLevel = 2,
}

Config.Refinery = {
	BatchSeconds = 8 * 3600, -- overnight timer
	GlassPerBatch = 6,
	CoresPerBatch = 5,
	Slots = 1,
	PassSlots = 2,
}

Config.Merchant = {
	WindowSeconds = 2 * 3600,
	Offers = 4,
	CoreBundle = { 4, 8 },
	CorePrice = 260, -- scrap per core: the scrap sink that stops inflation
	GlassPrice = 45,
	RelicMarkup = 1.6,
	CharmPrice = 600,
	Cosmetics = {
		{ id = "sail_dusk", name = "Dusk Sails", price = 1800 },
		{ id = "sail_saffron", name = "Saffron Sails", price = 2400 },
		{ id = "sail_mirage", name = "Mirage Sails", price = 5200 },
	},
}

Config.Events = {
	CaravanEverySeconds = 3600, -- hourly Caravan Convoy
	CaravanWarnSeconds = 120,
	CaravanDuration = 420,
	GlassRainSeconds = 300,
	GlassRainMutationMul = 3,
	SandstormSeconds = 240,
	CaravanHpMul = 4, -- x the sector raider hp
	CaravanEscorts = 2,
}

Config.Season = {
	LengthDays = 28,
	WeekDays = 7,
	EpochOffset = 0,
}

Config.Bounties = {
	{ id = "sink", text = "Sink %d raider skiffs", goal = 25, reward = "Ember Sails" },
	{ id = "salvage", text = "Salvage %d crates", goal = 60, reward = "Bone Figurehead" },
	{ id = "extract", text = "Extract %d times", goal = 10, reward = "Starlit Sails" },
	{ id = "caravan", text = "Plunder %d caravan haulers", goal = 3, reward = "Gilded Lanterns" },
}

Config.Cosmetics = {
	{ id = "sail_canvas", name = "Canvas Sails", price = 0, color = { 236, 226, 200 } },
	{ id = "sail_crimson", name = "Crimson Sails", price = 400, color = { 190, 50, 50 } },
	{ id = "sail_indigo", name = "Indigo Sails", price = 400, color = { 60, 60, 170 } },
	{ id = "sail_jade", name = "Jade Sails", price = 900, color = { 40, 160, 110 } },
	{ id = "sail_ember", name = "Ember Sails", price = -1, color = { 255, 120, 30 } },
	{ id = "sail_starlit", name = "Starlit Sails", price = -1, color = { 30, 30, 60 } },
	{ id = "fig_bone", name = "Bone Figurehead", price = -1, color = { 235, 228, 210 } },
	{ id = "lantern_gilded", name = "Gilded Lanterns", price = -1, color = { 255, 200, 90 } },
	{ id = "sail_gold", name = "Pass: Gilded Sails", price = -2, color = { 230, 190, 60 } },
	{ id = "sail_dusk", name = "Dusk Sails", price = -3, color = { 120, 70, 110 } },
	{ id = "sail_saffron", name = "Saffron Sails", price = -3, color = { 240, 170, 40 } },
	{ id = "sail_mirage", name = "Mirage Sails", price = -3, color = { 170, 230, 240 } },
}

-- Stubbed Robux products. In Studio they grant for free; live they are disabled.
Config.Shop = {
	{ id = "bay", name = "Extra Hangar Bay", robux = 149, kind = "bay" },
	{ id = "sail_gold", name = "Gilded Sails", robux = 99, kind = "cosmetic" },
	{ id = "emote_cheer", name = "Crew Emote: Cheer", robux = 49, kind = "emote" },
	{ id = "pass", name = "Voyage Pass (season)", robux = 399, kind = "pass" },
}

Config.Trading = {
	MaxListings = 6,
	MinPrice = 10,
	MaxPrice = 250000,
	FeeFrac = 0.05,
	BotListEvery = 75,
}

Config.Rates = {
	-- token bucket per action: capacity, refill per second
	fire = { 4, 4 },
	strike = { 4, 4 },
	grapple = { 2, 0.5 },
	breach = { 2, 0.3 },
	salvage = { 6, 3 },
	ui = { 10, 5 },
	tester = { 20, 10 },
}

Config.Onboarding = {
	SetSailPulseAt = 1.5,
	ReactionSeconds = 3,
}

Config.Pacing = {
	FirstActionSeconds = 5,
	FirstRewardSeconds = 90,
	SessionSeconds = 1200,
	HubBetweenVoyages = 60, -- longest hangar stay between voyages
	HubMinSeconds = 20, -- haul reveal + Set Sail with nothing to buy
	HubPerUpgrade = 10,
	ReferenceSkill = 0.65,
}

Config.Dungeon = {
	Depth = -420,
	Guardians = 6,
	GuardianHp = 260,
	GuardianDamage = 18,
	VaultCrates = 4,
	VaultCoresPerCrate = 3,
	MutationMul = 2,
}

Config.Colors = {
	sand = { 222, 188, 132 },
	brass = { 200, 150, 70 },
	wood = { 120, 82, 50 },
	darkWood = { 74, 50, 32 },
	raider = { 120, 30, 30 },
	caravan = { 70, 90, 130 },
	ui = { 30, 24, 20 },
	accent = { 255, 196, 90 },
	good = { 110, 220, 120 },
	bad = { 240, 90, 80 },
}

return Config
