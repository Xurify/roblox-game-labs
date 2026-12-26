--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.
-- Sim modules never require this file; callers pass the slice they need.

local Config = {
	Title = "Chaos Channel",
	Build = "0.1.0",

	Pacing = {
		FirstActionSeconds = 4, -- starter crate sits on the spawn pad
		FirstRewardSeconds = 5, -- the crate pays out an outfit instantly
		SessionMinutes = 20,
		MaxGapSeconds = 45,
	},

	Match = {
		Contestants = 10,
		FirstContestants = 6, -- a newcomer's very first episode: few faces to learn
		FirstCalmSeconds = 60, -- and no disasters until their first win, or this long
		FirstIntermissionSeconds = 12,
		TitleSeconds = 11, -- the first show leaves the title at least this long
		HoldForTitleSeconds = 40, -- and waits this long for a slow computer to finish loading
		IntermissionSeconds = 10,
		ResultsSeconds = 22, -- everyone pressing Roll it! cuts this short
		WrapUpSeconds = 11, -- the episode ends this long after the last human is out
		MaxSeconds = 420, -- Final Bell at 7:00
		ArenaRadius = 170,
		SpawnRingRadius = 135,
		EncounterRange = 40,
		ChestCount = 30,
		ChestRespawnSeconds = 20,
		ChestPickupRange = 6,
		RookieMatches = 3,
	},

	-- Zone radius over time (linear between keys). SuddenDeath multiplies the target radius.
	Zone = {
		Schedule = {
			{ t = 0, r = 170 },
			{ t = 100, r = 170 },
			{ t = 160, r = 120 },
			{ t = 220, r = 120 },
			{ t = 280, r = 75 },
			{ t = 330, r = 75 },
			{ t = 390, r = 28 },
			{ t = 420, r = 10 },
		},
		RushAt = 5, -- kicks in after first KO in a 6-cast episode so the middle never sags
		RushBy = 2.2,
		RushAfter = 15,
		FullBanners = 1, -- pill after first show so fights stay clear
		DisasterPullMinGap = 18,
		DisasterPullSpeed = 42,
		DisasterPullLift = 24,
		DamagePerSecond = 5,
		LateDamagePerSecond = 12, -- after LateAfter seconds
		LateAfter = 330,
		SuddenDeathFactor = 0.78,
		MinRadius = 10,
	},

	Combat = {
		MaxHealth = 100,
		WalkSpeed = 16,
		Axe = { damage = 16, range = 9, cooldown = 0.75 },
		SharpAxe = { damage = 24, range = 9.5, cooldown = 0.7 },
		Bow = { damage = 13, range = 130, cooldown = 1.0, speed = 170, gravity = 25 },
		Trap = { damage = 22, rootSeconds = 2, armSeconds = 1, triggerRange = 4, maxPlaced = 2 },
		Medkit = { heal = 40 },
		RegenDelay = 5,
		RegenPerSecond = 4,
		RookieDamageTakenMult = 0.55,
		-- Newcomer's clause: for the first stretch of a rookie's episode no hit can finish them.
		RookieFloorSeconds = 75,
		RookieFloorHealth = 15,
		StagehandDamageMult = 1.0, -- the practice opponent ignores show heat: three good bonks
		NoHumansDamageMult = 3.5, -- once every human is out, the cast wraps the episode up
		StagehandHealth = 45,
		StagehandReserved = 75, -- until then only the newcomer can bonk their practice opponent
		StagehandBonkMult = 0.4, -- what a rookie takes from their practice opponent
		GiantDamageMult = 1.5,
		GiantBonusHealth = 50,
		GiantSpeedMult = 0.85,
		SoftLockDegrees = 12,
		MeleeConeDot = 0.35,
		StarHeat = 1, -- people hit show-business opponents at full strength from the first bell
		-- Show Heat: contestant-vs-contestant damage ramps as the episode heats up (studio padding fades)
		Heat = { startMult = 0.35, endMult = 1.0, rampFrom = 30, rampTo = 360 },
	},

	-- Set walls are painted flats: a mallet knocks one over onto whoever is behind it.
	Timber = {
		Kinds = {
			Diner = true,
			Motel = true,
			Hills = true,
			Record = true,
			Moon = true,
			Reeds = true,
			Count = true,
		} :: { [string]: boolean },
		Damage = 44,
		StunSeconds = 1.1, -- bots stay where they are
		Reach = 7,
		WarnSeconds = 0.45,
		DropSeconds = 0.55,
		DownSeconds = 11,
		RaiseSeconds = 1.4,
		BotCooldown = 9,
		-- the countdown cards: light, quick, and each one takes the next with it
		Card = { Damage = 24, WarnSeconds = 0.26, DropSeconds = 0.4, Lean = 0.17 },
	},

	Recipes = {
		Bow = { wood = 3, scrap = 0 },
		SharpAxe = { wood = 2, scrap = 2 },
		Trap = { wood = 0, scrap = 2 },
		Medkit = { wood = 1, scrap = 1 },
	},

	Loot = {
		Wood = { chance = 0.8, min = 1, max = 3 },
		Scrap = { chance = 0.55, min = 1, max = 2 },
		Medkit = { chance = 0.15 },
	},

	Director = {
		MaxEnergy = 100,
		StartEnergy = 45,
		RegenPerSecond = 1.0,
		GlobalCooldown = 26,
		Events = {
			SupplyDrop = { name = "Supply Drop", cost = 25, cooldown = 25, duration = 0, scope = "semi" },
			LowGravity = { name = "Low Gravity", cost = 30, cooldown = 45, duration = 20, scope = "global" },
			GiantSize = { name = "Giant Size", cost = 40, cooldown = 45, duration = 18, scope = "semi" },
			MeteorShower = { name = "Meteor Shower", cost = 45, cooldown = 35, duration = 10, scope = "semi" },
			SuddenDeath = { name = "Sudden Death Zone", cost = 55, cooldown = 70, duration = 10, scope = "global" },
		},
		EventOrder = { "SupplyDrop", "LowGravity", "GiantSize", "MeteorShower", "SuddenDeath" },
		Meteor = { count = 10, radius = 9, damage = 28, telegraph = 1.5, spread = 35 },
		LowGravity = 70,
		Perks = {
			Overclock = { name = "Overclock", desc = "+25% energy recharge", unlockDay = 4 },
			SecondAct = { name = "Second Act", desc = "Every 3rd event refunds 15 energy", unlockDay = 5 },
			Pyro = { name = "Pyrotechnician", desc = "Meteor Shower costs 20% less", unlockDay = 6 },
		},
		PerkOrder = { "Overclock", "SecondAct", "Pyro" },
		MaxEquippedPerks = 2,
		BotName = "Mx. Volt",
		TokenCost = 2, -- Director Tokens spent to take the Director seat for one episode
	},

	Votes = { Interval = 35, Duration = 12, Options = 3 },

	-- Next time on...: the audience books the next show from three cards.
	Trailer = {
		Cards = 3,
		LockSeconds = 3.8, -- the winning card plays as a teaser for this long, then the show starts
		RollSeconds = 2.6, -- a shorter cut when everyone in the room pressed ROLL IT!
		RuleAt = 3.2, -- the host reads the house rule
		OpenerAt = 6, -- the promised disaster
		AwaySeconds = 1800, -- "Previously on..." needs a real break
		TwistOrder = { "Moon", "Peels", "Launchers", "Rush", "Refill", "Giants" },
		Twists = {
			Moon = { name = "Moon Shoes", line = "Low gravity from minute one", clash = "LowGravity", from = 60 },
			Peels = { name = "Banana Season", line = "Everyone starts with two peels", count = 2 },
			Launchers = { name = "Open Fire", line = "Everyone starts with a launcher" },
			Rush = { name = "Short Episode", line = "The ring closes faster", clash = "SuddenDeath", clock = 1.4 },
			Refill = { name = "Full Trunks", line = "Trunks refill in five seconds", seconds = 5 },
			Giants = { name = "Big Night", line = "A new giant every 40 seconds", clash = "GiantSize", every = 40 },
		},
	},

	Bots = {
		Names = {
			"Rizzo",
			"Pepper",
			"Juno",
			"Brick",
			"Moxie",
			"Tango",
			"Sable",
			"Quill",
			"Nova",
			"Biscuit",
			"Echo",
			"Marlow",
			"Pixel",
			"Fennel",
		},
		ThinkHz = 4,
		HuntAfterSeconds = 9,
		LootPhaseSeconds = 14,
	},

	Rewards = {
		Participation = { coins = 20, xp = 40 },
		PerKill = { coins = 18, xp = 20 },
		PerSurvivedMinute = { coins = 6, xp = 8 },
		PerAirMinute = { coins = 0, xp = 35 }, -- every minute of the episode, spectators included (they vote)
		Placement = {
			{ coins = 110, xp = 90 },
			{ coins = 60, xp = 60 },
			{ coins = 40, xp = 45 },
			{ coins = 20, xp = 30 },
			{ coins = 20, xp = 30 },
		},
		DirectorBase = { coins = 45, xp = 120 },
		DirectorPerEvent = { coins = 6, xp = 12 },
		PrimeTimeMult = 2,
		CoPlayPerHuman = 0.2,
		CoPlayCap = 0.6,
		TokensPerMatch = 1,
		TokensTopThree = 1,
		FirstEliminationBonus = 50,
	},

	Progression = {
		-- XP needed to go from level L to L+1: Base + Growth * (L-1)^Exponent
		Base = 80,
		Growth = 95,
		Exponent = 1.25,
		MaxUnlockLevel = 40, -- after this every level pays an Encore crate (no ceiling)
	},

	-- Level unlocks (the "next unlock" bar always points at one of these).
	-- Level 5 is deliberately empty: session 1 ends on the long 4 -> 6 stretch (cliffhanger unlock).
	Unlocks = {
		[2] = { kind = "outfit", id = "Showrunner", label = "Showrunner outfit" },
		[3] = { kind = "emote", id = "MicDrop", label = "Mic Drop emote" },
		[4] = { kind = "crate", id = "Wardrobe", label = "Free Wardrobe Crate" },
		[6] = { kind = "outfit", id = "Stuntdouble", label = "Stunt Double outfit" },
		[7] = { kind = "slot", id = "Workshop2", label = "2nd Workshop bench" },
		[8] = { kind = "emote", id = "Confetti", label = "Confetti Pop emote" },
		[9] = { kind = "crate", id = "Wardrobe", label = "Free Wardrobe Crate" },
		[10] = { kind = "outfit", id = "Anchorwoman", label = "News Anchor outfit" },
		[11] = { kind = "theme", id = "SunsetGala", label = "Sunset Gala stage theme" },
		[12] = { kind = "theme", id = "NeonNoir", label = "Neon Noir stage theme" },
		[14] = { kind = "outfit", id = "Lavalamp", label = "Lava Lamp outfit" },
		[16] = { kind = "emote", id = "VictoryLap", label = "Victory Lap emote" },
		[18] = { kind = "crate", id = "Wardrobe", label = "Free Wardrobe Crate" },
		[20] = { kind = "outfit", id = "Starlet", label = "Starlet outfit" },
		[23] = { kind = "theme", id = "ToxicTelethon", label = "Toxic Telethon stage theme" },
		[26] = { kind = "outfit", id = "Hologram", label = "Hologram outfit" },
		[29] = { kind = "crate", id = "Wardrobe", label = "Free Wardrobe Crate" },
		[32] = { kind = "outfit", id = "Ringmaster", label = "Ringmaster outfit" },
		[36] = { kind = "emote", id = "Encore", label = "Encore Bow emote" },
		[40] = { kind = "outfit", id = "Legend", label = "Hall of Fame outfit" },
	},

	Outfits = {
		Contestant = { name = "Contestant", rarity = "Common", color = { 0.95, 0.75, 0.2 }, hat = "Cap" },
		Stagehand = { name = "Stagehand", rarity = "Common", color = { 0.25, 0.25, 0.3 }, hat = "Beanie" },
		Lifeguard = { name = "Lifeguard", rarity = "Common", color = { 0.9, 0.2, 0.2 }, hat = "Visor" },
		Gardener = { name = "Gardener", rarity = "Common", color = { 0.35, 0.65, 0.3 }, hat = "Bucket" },
		Mailcarrier = { name = "Mail Carrier", rarity = "Common", color = { 0.2, 0.4, 0.8 }, hat = "Cap" },
		Chef = { name = "Chef", rarity = "Common", color = { 0.95, 0.95, 0.95 }, hat = "Tall" },
		Showrunner = { name = "Showrunner", rarity = "Rare", color = { 0.55, 0.2, 0.75 }, hat = "Beret" },
		Stuntdouble = { name = "Stunt Double", rarity = "Rare", color = { 0.95, 0.45, 0.1 }, hat = "Helmet" },
		Cowpoke = { name = "Cowpoke", rarity = "Rare", color = { 0.6, 0.4, 0.2 }, hat = "Wide" },
		Astronaut = { name = "Astronaut", rarity = "Rare", color = { 0.85, 0.85, 0.9 }, hat = "Helmet" },
		Lumberjack = { name = "Lumberjack", rarity = "Rare", color = { 0.7, 0.15, 0.15 }, hat = "Beanie" },
		Anchorwoman = { name = "News Anchor", rarity = "Epic", color = { 0.15, 0.2, 0.45 }, hat = "Bob" },
		Lavalamp = { name = "Lava Lamp", rarity = "Epic", color = { 0.95, 0.3, 0.6 }, hat = "Tall" },
		Beekeeper = { name = "Beekeeper", rarity = "Epic", color = { 0.98, 0.85, 0.2 }, hat = "Wide" },
		Magician = { name = "Magician", rarity = "Epic", color = { 0.1, 0.1, 0.12 }, hat = "Tall" },
		Starlet = { name = "Starlet", rarity = "Epic", color = { 0.95, 0.8, 0.85 }, hat = "Bob" },
		Hologram = { name = "Hologram", rarity = "Legendary", color = { 0.3, 0.9, 0.95 }, hat = "Visor" },
		Ringmaster = { name = "Ringmaster", rarity = "Legendary", color = { 0.8, 0.1, 0.2 }, hat = "Tall" },
		Discoball = { name = "Disco Ball", rarity = "Legendary", color = { 0.8, 0.8, 0.85 }, hat = "Helmet" },
		Legend = { name = "Hall of Famer", rarity = "Legendary", color = { 1, 0.84, 0.3 }, hat = "Crown" },
	},
	-- Crate pool (level/shop-only outfits are excluded)
	CratePool = {
		"Contestant",
		"Stagehand",
		"Lifeguard",
		"Gardener",
		"Mailcarrier",
		"Chef",
		"Cowpoke",
		"Astronaut",
		"Lumberjack",
		"Beekeeper",
		"Magician",
		"Discoball",
	},
	RarityWeights = { Common = 64, Rare = 26, Epic = 8.5, Legendary = 1.5 },
	RarityValue = { Common = 10, Rare = 30, Epic = 90, Legendary = 260 },

	Mutations = {
		-- odds are "1 in N" per roll; checked rarest first
		{ id = "Golden", name = "Golden", oneIn = 400, valueMult = 12, color = { 1, 0.84, 0.25 } },
		{ id = "VoidForged", name = "Void-Forged", oneIn = 160, valueMult = 8, color = { 0.35, 0.1, 0.55 } },
		{ id = "Prismatic", name = "Prismatic", oneIn = 80, valueMult = 5, color = { 0.6, 0.95, 1 } },
		{ id = "Volcanic", name = "Volcanic", oneIn = 40, valueMult = 3, color = { 1, 0.35, 0.1 } },
		{ id = "Static", name = "Static", oneIn = 18, valueMult = 2, color = { 0.95, 0.95, 0.4 } },
	},
	PityRolls = 30,

	Crates = {
		Wardrobe = { name = "Wardrobe Crate", price = 150 },
		Encore = { name = "Encore Crate", price = 0, luck = 2 },
	},

	Merchant = {
		RotationSeconds = 7200,
		Slots = 4,
		PriceByRarity = { Common = 120, Rare = 320, Epic = 900, Legendary = 2400 },
		MutationChance = 0.35, -- each slot may carry a guaranteed mutation (price x mutation valueMult/2)
	},

	Workshop = {
		Jobs = {
			Quick = { name = "Quick Stitch", seconds = 1800, cost = 60, luck = 1 },
			Overnight = { name = "Overnight Couture", seconds = 28800, cost = 120, luck = 3 },
		},
		BaseSlots = 1,
	},

	PrimeTime = { WindowMinutes = 10 }, -- first N minutes of every real hour

	Weekly = {
		EpochOffset = 345600, -- Unix epoch is a Thursday; shift so weeks start Monday 00:00 UTC
		Challenges = {
			{ id = "Kills", label = "Eliminate 25 contestants", goal = 25 },
			{ id = "Chests", label = "Open 80 chests", goal = 80 },
			{ id = "Director", label = "Direct 3 episodes", goal = 3 },
			{ id = "TopThree", label = "Finish top 3 eight times", goal = 8 },
		},
		FeaturedMutations = { "Volcanic", "Prismatic", "VoidForged", "Static" },
		RewardCoins = 600,
	},

	Days = {
		MarshUnlockDay = 4,
	},

	Emotes = {
		Wave = { name = "Wave to Camera", icon = "👋" },
		MicDrop = { name = "Mic Drop", icon = "🎤" },
		Confetti = { name = "Confetti Pop", icon = "🎉" },
		VictoryLap = { name = "Victory Lap", icon = "🏁" },
		Encore = { name = "Encore Bow", icon = "🎭" },
		Applause = { name = "Applause", icon = "👏" },
	},

	Themes = {
		Default = { name = "House Lights", color = { 1, 0.85, 0.6 } },
		SunsetGala = { name = "Sunset Gala", color = { 1, 0.5, 0.3 } },
		NeonNoir = { name = "Neon Noir", color = { 0.5, 0.3, 1 } },
		ToxicTelethon = { name = "Toxic Telethon", color = { 0.4, 1, 0.3 } },
		Spotlight = { name = "Golden Spotlight", color = { 1, 0.9, 0.4 } },
	},

	-- Robux shop stubs. Cosmetic/convenience only. Purchases are simulated in Studio.
	Shop = {
		{ id = "outfit_Discoball", kind = "outfit", item = "Discoball", label = "Disco Ball outfit", robux = 249 },
		{ id = "outfit_Magician", kind = "outfit", item = "Magician", label = "Magician outfit", robux = 149 },
		{ id = "theme_Spotlight", kind = "theme", item = "Spotlight", label = "Golden Spotlight theme", robux = 199 },
		{ id = "theme_NeonNoir", kind = "theme", item = "NeonNoir", label = "Neon Noir theme", robux = 129 },
		{ id = "emote_Applause", kind = "emote", item = "Applause", label = "Applause emote", robux = 49 },
		{ id = "emote_Confetti", kind = "emote", item = "Confetti", label = "Confetti Pop emote", robux = 49 },
		{ id = "slot_Workshop", kind = "slot", item = "Workshop2", label = "Extra Workshop bench", robux = 99 },
	},

	Net = {
		Buckets = {
			Combat = { capacity = 6, refill = 4 },
			Meta = { capacity = 8, refill = 2 },
			Director = { capacity = 3, refill = 1 },
			Tester = { capacity = 20, refill = 10 },
		},
	},
}

return Config
