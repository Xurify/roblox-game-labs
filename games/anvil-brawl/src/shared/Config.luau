--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.
-- Colors are {r, g, b} in 0-255 so Lune can read this file too.

local Config = {
	Title = "Anvil Brawl",
	Build = "0.4.0",

	Grid = { MinX = -2, MaxX = 2, MinY = 0, MaxY = 5, Cell = 1.15, MaxParts = 24 },

	-- Part catalogue. weight/power are budget costs; damage adds to swing damage.
	Parts = {
		handle = {
			name = "Haft",
			family = "core",
			weight = 2,
			power = 0,
			damage = 2,
			mass = 0.6,
			unlockLevel = 1,
			color = { 124, 86, 52 },
			material = "WoodPlanks",
			size = { 0.45, 1.15, 0.45 },
			blurb = "Structure. Longer reach.",
		},
		hammer = {
			name = "Hammer Head",
			family = "core",
			weight = 5,
			power = 0,
			damage = 12,
			knock = 30,
			mass = 2.0,
			unlockLevel = 1,
			color = { 90, 94, 102 },
			material = "DiamondPlate",
			size = { 1.6, 1.1, 1.1 },
			blurb = "Big hits, big knockback.",
		},
		rocket = {
			name = "Rocket",
			family = "core",
			weight = 2,
			power = 3,
			damage = 0,
			thrust = 70,
			mass = 0.5,
			unlockLevel = 1,
			color = { 214, 72, 52 },
			material = "Metal",
			size = { 0.7, 1.0, 0.7 },
			blurb = "Launch dash, faster swings.",
		},
		blade = {
			name = "Blade",
			family = "core",
			weight = 3,
			power = 0,
			damage = 9,
			crit = 0.2,
			mass = 0.8,
			unlockLevel = 2,
			color = { 200, 210, 220 },
			material = "Foil",
			size = { 0.25, 1.15, 0.9 },
			blurb = "Crits for double damage.",
		},
		spring = {
			name = "Spring Coil",
			family = "core",
			weight = 1,
			power = 1,
			damage = 0,
			mass = 0.3,
			unlockLevel = 3,
			color = { 230, 190, 60 },
			material = "Metal",
			size = { 0.6, 1.0, 0.6 },
			blurb = "Bouncy joint. Swing speed + knockback.",
		},
		chain = {
			name = "Chain Link",
			family = "core",
			weight = 2,
			power = 0,
			damage = 1,
			mass = 0.5,
			unlockLevel = 4,
			color = { 70, 70, 76 },
			material = "CorrodedMetal",
			size = { 0.35, 1.0, 0.35 },
			blurb = "Rope joint. Flail momentum.",
		},
		magnet = {
			name = "Magnet",
			family = "core",
			weight = 2,
			power = 3,
			damage = 0,
			radius = 18,
			mass = 0.7,
			unlockLevel = 5,
			color = { 200, 40, 40 },
			material = "SmoothPlastic",
			size = { 1.0, 0.8, 0.6 },
			blurb = "SPECIAL: yank foes and loot in.",
		},
		coil = {
			name = "Storm Coil",
			family = "storm",
			weight = 2,
			power = 4,
			damage = 4,
			arcs = 2,
			mass = 0.5,
			unlockLevel = 6,
			unlockDay = 4,
			color = { 90, 200, 255 },
			material = "Neon",
			size = { 0.6, 1.0, 0.6 },
			blurb = "Hits arc to 2 more foes.",
		},
		gyro = {
			name = "Gyro Core",
			family = "storm",
			weight = 3,
			power = 4,
			damage = 2,
			mass = 1.0,
			unlockLevel = 6,
			unlockDay = 4,
			color = { 160, 110, 255 },
			material = "Glass",
			size = { 0.9, 0.9, 0.9 },
			blurb = "SPECIAL: 360° whirl.",
		},
	} :: { [string]: any },
	PartOrder = { "handle", "hammer", "rocket", "blade", "spring", "chain", "magnet", "coil", "gyro" },

	-- Presets the ghost guide can walk a player through.
	Presets = {
		rocketHammer = {
			name = "Rocket Hammer",
			parts = {
				{ p = "handle", x = 0, y = 0 },
				{ p = "handle", x = 0, y = 1 },
				{ p = "hammer", x = 0, y = 2 },
				{ p = "rocket", x = -1, y = 2 },
			},
		},
		starter = {
			name = "Scrap Stick",
			parts = {
				{ p = "handle", x = 0, y = 0 },
				{ p = "handle", x = 0, y = 1 },
				{ p = "handle", x = 0, y = 2 },
			},
		},
	} :: { [string]: any },

	-- Swing model.
	Swing = {
		BaseCooldown = 0.35,
		WeightCooldown = 0.02,
		SpringCooldown = 0.04,
		RocketCooldown = 0.03,
		MinCooldown = 0.28,
		MaxCooldown = 1.2,
		ArmReach = 2.5,
		ConeDegrees = 130,
		WindUp = 0.12,
		ChainDamageMult = 1.15,
		SpringKnockMult = 0.25,
		BoostCooldown = 3.0,
		SlamRadius = 7, -- rocket landing, studs; a full charge adds 4
		SpecialCooldown = 6.0,
		CritMult = 2.0,
	},

	Budget = {
		BaseWeight = 14,
		WeightPerLevel = 1.5,
		MaxWeight = 60,
		BasePower = 5,
		PowerPerLevel = 1,
		MaxPower = 30,
	},

	Xp = { Base = 175, Exp = 1.7, LevelCap = 50 },

	Materials = {
		iron = { name = "Iron", dmg = 1.0, speed = 1.0, color = { 120, 120, 128 }, source = "default" },
		copper = { name = "Copper", dmg = 1.05, speed = 1.03, color = { 196, 120, 70 }, source = "merchant" },
		magmasteel = { name = "Magmasteel", dmg = 1.12, speed = 1.0, color = { 255, 110, 40 }, source = "ember" },
		voidglass = { name = "Voidglass", dmg = 1.08, speed = 1.08, color = { 110, 60, 200 }, source = "void" },
		starsilver = { name = "Starsilver", dmg = 1.18, speed = 1.05, color = { 240, 240, 200 }, source = "star" },
	} :: { [string]: any },
	MaterialOrder = { "iron", "copper", "magmasteel", "voidglass", "starsilver" },

	Ores = {
		ember = { name = "Ember Ore", material = "magmasteel", smeltHours = 8 },
		void = { name = "Void Ore", material = "voidglass", smeltHours = 8 },
		star = { name = "Star Ore", material = "starsilver", smeltHours = 12 },
	} :: { [string]: any },

	-- Mutation rolls when tempering. weight = relative odds.
	Mutations = {
		{ id = "none", name = "Plain", weight = 55, rare = false, dmg = 1.0, speed = 1.0, reach = 1.0 },
		{ id = "tempered", name = "Tempered", weight = 30, rare = false, dmg = 1.05, speed = 1.0, reach = 1.0 },
		{ id = "overclocked", name = "Overclocked", weight = 8, rare = false, dmg = 1.0, speed = 1.15, reach = 1.0 },
		{
			id = "volcanic",
			name = "Volcanic",
			weight = 4.5,
			rare = true,
			dmg = 1.1,
			speed = 1.0,
			reach = 1.0,
			burn = 4,
		},
		{ id = "voidforged", name = "Void-Forged", weight = 2, rare = true, dmg = 1.12, speed = 1.05, reach = 1.15 },
		{ id = "starforged", name = "Starforged", weight = 0.5, rare = true, dmg = 1.25, speed = 1.1, reach = 1.1 },
	},
	Temper = { BaseCost = 40, CostPerLevel = 6, PityRolls = 20, FeverRareMult = 2 },

	Enemies = {
		golem = { name = "Scrap Golem", hp = 18, dmg = 5, speed = 11, scrap = 1, xp = 6, size = 1.0 },
		imp = { name = "Ember Imp", hp = 10, dmg = 3, speed = 17, scrap = 1, xp = 4, size = 0.7 },
		-- Swarm filler: one good swing sends a whole knot of them flying. Pays xp, not scrap.
		scrapling = { name = "Cinderling", hp = 5, dmg = 2, speed = 15, scrap = 0, xp = 1, size = 0.5 },
		brute = { name = "Bulwark", hp = 55, dmg = 9, speed = 8, scrap = 3, xp = 14, size = 1.4 },
		dummy = { name = "Training Dummy", hp = 10, dmg = 0, speed = 0, scrap = 4, xp = 5, size = 1.0 },
	} :: { [string]: any },
	-- A foe with a long wind-up holds its weapon up before it lands. Strike it while the weapon is up: the blow breaks.
	Clang = {
		WindUp = 0.5,
		DuelWindUp = 0.55,
		Mult = 1.8,
		Knock = 26,
		Stun = 1.1,
		Punish = 0.35,
		Brace = 0.1,
		Guard = 6, -- seconds before the same foe can be broken again: timing pays, mashing does not
		ReadAfter = 3, -- swings in a row before a rival has your rhythm
		ReadWindUp = 0.36,
		ReadMult = 1.7,
		Patience = { 0.2, 0.8 }, -- how long a rival waits for its opening, times its rest
	},
	-- the foe you finish off flies on and hits like a share of your own blow
	Cannon = { Speed = 56, Secs = 0.6, Range = 28, Cone = 40, Radius = 2.6, Share = 0.8, Knock = 30 },
	Waves = {
		HpGrowth = 0.22,
		BossEvery = 5,
		CheckpointEvery = 5,
		Intermission = 4,
		BaseCount = 2,
		CountGrowth = 0.7,
		HeadcountExtra = 0.5,
		ClearScrap = 1,
		ClearXp = 4,
		DeathLoss = 0.5,
		SquadSize = 3,
		SpawnGap = 0.6,
		SwarmBase = 4,
		SwarmMax = 8,
		SwarmGap = 0.12,
		MaxAlive = 13,
		WalkSeconds = 2.0,
		Hunters = { 1, 2, 2, 3 }, -- foes per player that go past the squad, by wave
		HunterBite = { 1, 1, 1, 2.1 }, -- how hard they hit, by wave: gentle at first, standing still is fatal from wave 4
		HunterWindUp = 0.6, -- they lift their weapon long enough to be read, dodged or broken
		FirstBite = 0.6, -- the share of its blow any foe lands until you have one run behind you
		AllyLeaves = 0.3, -- share of a foe's health squadmates leave for you once they have half the kills
	},
	Bosses = {
		{
			id = "colossus",
			name = "Furnace Colossus",
			hp = 520,
			dmg = 14,
			level = 1,
			day = 1,
			ore = "ember",
			color = { 255, 120, 40 },
		},
		{
			id = "warden",
			name = "Void Warden",
			hp = 900,
			dmg = 20,
			level = 6,
			day = 4,
			ore = "void",
			color = { 120, 60, 220 },
		},
		{
			id = "tempest",
			name = "Tempest Engine",
			hp = 2200,
			dmg = 26,
			level = 14,
			day = 7,
			ore = "void",
			color = { 90, 200, 255 },
		},
		{
			id = "titan",
			name = "Anvil Titan",
			hp = 4800,
			dmg = 32,
			level = 24,
			day = 10,
			ore = "star",
			color = { 230, 200, 90 },
		},
		{
			id = "sovereign",
			name = "Star Sovereign",
			hp = 9000,
			dmg = 40,
			level = 34,
			day = 14,
			ore = "star",
			color = { 250, 250, 220 },
		},
	},
	BossReward = { Scrap = 120, Xp = 160, PitScrap = 20, PitXp = 40, SlamEvery = 4.0, Telegraph = 1.1, SlamRadius = 12 },

	Bots = {
		Names = { "Rivet", "Ingot", "Sprocket", "Clank", "Bellows", "Tongs", "Slag", "Cinder", "Quench", "Flux" },
		AllyDpsMult = 0.4,
		-- What bot allies carry in the Pit: small, readable shapes that leave the smith visible.
		AllyBuilds = {
			{ { p = "handle", x = 0, y = 0 }, { p = "handle", x = 0, y = 1 }, { p = "hammer", x = 0, y = 2 } },
			{ { p = "handle", x = 0, y = 0 }, { p = "blade", x = 0, y = 1 }, { p = "blade", x = 0, y = 2 } },
			{
				{ p = "handle", x = 0, y = 0 },
				{ p = "handle", x = 0, y = 1 },
				{ p = "hammer", x = 0, y = 2 },
				{ p = "rocket", x = -1, y = 2 },
			},
		},
		RookieBudgetMult = 0.8,
		RookieRest = 0.4, -- after each lost rookie duel the rival waits this much longer between blows
		RookieRestMax = 1.2,
		RookieDuels = 5,
		DuelWaitSeconds = 3,
		ThinkInterval = 0.25,
	},

	-- The Big Bell: a strength tester beside the forge. Heights are metres; the bell hangs at Top.
	Bell = {
		Period = 1.7, -- seconds for the hammer lamp to swing there and back
		Sweet = 0.16, -- how close to centre still counts as perfect
		Late = 0.55, -- share of the height a badly timed swing keeps
		Rest = 1.6, -- seconds between counted swings
		LagAllowance = 0.6, -- a client may report a press this many seconds old
		PadRange = 7,
		Damage = 0.8,
		Knock = 0.1,
		Mass = 0.8,
		Thrust = 0.06,
		Arc = 4,
		Burn = 1,
		Crit = 12,
		Scale = 0.64, -- the first hammer reaches 24 m; the swap its plaque suggests, well timed, rings the bell
		Curve = 0.65,
		Top = 30,
		PastTop = 1.5,
		Marks = {
			{ name = "Rivet", h = 8.5 },
			{ name = "Flux", h = 12 },
			{ name = "Tongs", h = 15 },
			{ name = "Sprocket", h = 17.5 },
			{ name = "Bellows", h = 20 },
			{ name = "Clank", h = 22.5 },
			{ name = "Quench", h = 24.2 },
			{ name = "Cinder", h = 25.9 },
			{ name = "Slag", h = 27.6 },
			{ name = "Ingot", h = 29.2 },
		},
	},

	Duel = { WinScrap = 40, WinXp = 60, LoseScrap = 10, LoseXp = 20, Countdown = 3, DamageMult = 0.3 },

	Coop = { PerExtraHuman = 0.25, MaxMult = 1.75 },

	Events = {
		FeverMinuteStart = 0,
		FeverMinutes = 10,
		FeverScrapMult = 2,
		MeteorMinuteStart = 30,
		MeteorMinutes = 5,
		MerchantRotateSeconds = 7200,
		WeekSeconds = 604800,
		Weekly = {
			{ id = "rocketweek", name = "Rocket Week", text = "Rockets thrust +50%", thrust = 1.5 },
			{ id = "heavyweek", name = "Heavy Metal Week", text = "Knockback +40%", knock = 1.4 },
			{ id = "magnetweek", name = "Magnet Mayhem", text = "Magnet radius +50%", magnet = 1.5 },
			{ id = "stormweek", name = "Storm Front", text = "Coil arcs +1", arcs = 1 },
		},
		WeeklyChestScrap = 300,
	},

	Merchant = {
		Pool = {
			{ id = "copper", kind = "material", item = "copper", price = 300, name = "Copper Ingots" },
			{ id = "ember", kind = "ore", item = "ember", price = 260, name = "Ember Ore" },
			{ id = "void", kind = "ore", item = "void", price = 650, name = "Void Ore", day = 4 },
			{ id = "star", kind = "ore", item = "star", price = 1400, name = "Star Ore", day = 7 },
			{ id = "catalyst", kind = "catalyst", item = "catalyst", price = 380, name = "Temper Catalyst" },
			{ id = "skin_gilded", kind = "skin", item = "gilded", price = 900, name = "Gilded Skin" },
			{ id = "skin_ember", kind = "skin", item = "emberglow", price = 700, name = "Emberglow Skin" },
		},
		Slots = 3,
	},

	Skins = {
		gilded = { name = "Gilded", color = { 255, 200, 60 }, material = "Foil", trail = { 255, 220, 120 } },
		emberglow = { name = "Emberglow", color = { 255, 100, 40 }, material = "Neon", trail = { 255, 140, 60 } },
		voidshimmer = { name = "Void Shimmer", color = { 120, 70, 255 }, material = "Glass", trail = { 160, 100, 255 } },
	} :: { [string]: any },

	Royalty = { RentCost = 10, PerRent = 6, DailyCap = 600, BotRentEverySeconds = 300, PublishCost = 50 },

	Slots = { Free = 3, Max = 8 },

	Monetization = {
		-- Stubs only. Real product ids would go here; Studio grants directly.
		BlueprintSlot = { name = "+1 Blueprint Slot", robux = 75 },
		Skins = { "gilded", "emberglow", "voidshimmer" },
	},

	Onboarding = {
		SwingPromptDelay = 1.5,
		ReactionSeconds = 2.0,
		DummyCount = 3,
		BuildSeconds = 45,
		WalkToForgeSeconds = 6,
		WalkToPitSeconds = 6,
	},

	Rates = { IntentPerSecond = 12, Burst = 20 },
	StationRange = 22,
}

return Config
