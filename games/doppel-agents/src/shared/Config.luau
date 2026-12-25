--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.

export type Zone = "public" | "staff" | "security" | "vip"
export type Role = "guest" | "staff" | "security" | "vip"

local Config = {
	Title = "Doppel Agents",
	Build = "proto-0.1",

	Pacing = {
		FirstActionSeconds = 6, -- copy-look prompt is on screen at spawn
		FirstRewardSeconds = 40, -- first intel lands near here for a rookie
		IntroSeconds = 5,
	},

	Heist = {
		DurationSeconds = 360,
		ResultsSeconds = 4.5, -- the banner has its breath, then the lights go
		IntermissionSeconds = 26, -- the button ends it at once
		DoorsSeconds = 1.5, -- once everybody has pressed it
		TelegramAfter = 600, -- away this long and your rival writes
		SpiesPerHeist = 8,
		VaultIntelThreshold = 9, -- banked across the server
		VaultDeadlineSeconds = 150, -- vault opens by then regardless
		CrackSeconds = 6,
		CrackIntelRequired = 2,
		ExtractCountdownSeconds = 75,
		ExtractChannelSeconds = 3,
		HackSeconds = 2.5,
		TerminalCooldownSeconds = 40,
		RespawnSeconds = 5,
		CarrierPingEvery = 8,
		BlackoutChance = 0.5,
		BlackoutAt = 200,
		BlackoutSeconds = 18,
		ToastStart = 210,
		ToastEnd = 250,
	},

	Movement = {
		WalkSpeed = 10,
		SprintSpeed = 20,
		NpcSpeedMean = 10,
		NpcSpeedSd = 0.9,
		NpcSpeedMin = 8,
		NpcSpeedMax = 12,
		PauseMedian = 3.2,
		PauseSigma = 0.55,
		PauseMin = 0.8,
		PauseMax = 14,
		IdleBeforeAutopilot = 8,
	},

	Crowd = {
		BaseNpcs = 64,
		GalaNpcs = 88,
		RoleMix = { guest = 0.56, staff = 0.18, security = 0.12, vip = 0.14 },
		TickSeconds = 0.1,
		ArriveRadius = 1.6,
		FleeSpeed = 17,
		FleeSeconds = 4,
		StunSeconds = 6,
	},

	Suspicion = {
		Max = 100,
		DecayPerSecond = 3.5,
		SprintPerSecond = 14,
		TrespassPerSecond = 16,
		WatcherPerSecond = 6, -- per security NPC within WatchRadius while doing a tell
		WatchRadius = 14,
		HackPerSecond = 10,
		CrackPerSecond = 16,
		CarryPerSecond = 6,
		ChasePerSecond = 4,
		CopyWatched = 18,
		LoudShot = 45,
		GadgetUse = 8,
		TranqNpc = 25,
		AccuseRange = 28,
		AccuseCooldown = 8,
		AccuseHitCred = 40,
		AccuseHitXp = 60,
		AccuseHitCool = 15,
		AccuseMissHeat = 30,
		ExposeSeconds = 6,
		AfterExposeValue = 35,
		CalmSpeed = 13, -- moving faster than this counts as sprinting
	},

	-- A guard who notices you. He is slow for a player's first heists.
	Chase = {
		SpotSeconds = 0.9,
		LoseSeconds = 8,
		CatchRange = 4.5,
		BlindSeconds = 0.2,
		MaxSeconds = 45,
		HeatToNotice = 50,
		NoticeRange = 26,
		RookieSpeed = 8.6,
		Speed = 12.5,
		CooldownSeconds = 14,
		CatchDamage = 35,
		VanishXp = 40,
		VanishCred = 25,
		CrowdRadius = 7, -- this many studs around you...
		CrowdSize = 3, -- ...holding this many guests hides you
		CrowdBreak = 7, -- unless the guard is this close
		LessonGrace = 16, -- the first guard ever cannot grab you before this
	},
	-- The first heists: a longer telegraph, and he gives up sooner.
	ChaseRookie = {
		SpotSeconds = 1.7,
		LoseSeconds = 9,
		CatchRange = 3.6,
		BlindSeconds = 0.15,
		MaxSeconds = 30,
	},

	Combat = {
		MaxHealth = 100,
		LoudDamage = 25,
		LoudRange = 45,
		LoudCooldown = 0.45,
		TurretDamage = 18,
		TurretInterval = 0.5,
		TurretSpinUp = 0.6,
		TurretActiveSeconds = 6,
		TurretRestSeconds = 5,
		TurretRange = 34,
		TurretFloor = 18, -- a turret only covers its own floor
		RespawnSafeSeconds = 3,
		SoftLockConeDeg = 70,
	},

	Gadgets = {
		tranq = { name = "Tranq Dart", range = 32, cooldown = 9, damage = 55, backstab = 100, unlockRank = 1 },
		decoy = { name = "Decoy Hologram", range = 0, cooldown = 16, seconds = 10, heatDrop = 35, unlockRank = 1 },
		tripwire = { name = "Tripwire", range = 0, cooldown = 14, seconds = 40, radius = 3, stun = 3, unlockRank = 3 },
		emp = { name = "EMP", range = 22, cooldown = 24, seconds = 10, jam = 5, unlockRank = 5 },
	},
	GadgetOrder = { "tranq", "decoy", "tripwire", "emp" },

	CopyRange = 9,
	InteractRange = 8,

	Agents = {
		{
			id = "quill",
			name = "Quill",
			blurb = "Balanced infiltrator.",
			unlockRank = 1,
			unlockDay = 0,
			copyRange = 9,
			sprintHeat = 1,
		},
		{
			id = "lark",
			name = "Lark",
			blurb = "Light step: sprinting builds 40% less heat.",
			unlockRank = 7,
			unlockDay = 0,
			copyRange = 9,
			sprintHeat = 0.6,
		},
		{
			id = "moth",
			name = "Moth",
			blurb = "Long mimic: copy looks from 20 studs.",
			unlockRank = 1,
			unlockDay = 4,
			copyRange = 20,
			sprintHeat = 1,
		},
	},

	Rewards = {
		-- Cred / XP per action inside a heist.
		IntelCred = 12,
		IntelXp = 22,
		CopyXp = 4,
		TakedownCred = 15,
		TakedownXp = 25,
		CrackCred = 40,
		CrackXp = 60,
		ExtractCred = 160,
		ExtractXp = 120,
		ParticipationCred = 25,
		ParticipationXp = 20,
		ParticipationXpPerMinute = 22,
		FirstIntelBonusXp = 140, -- guaranteed first win: rank 2 on the first intel
		FirstIntelBonusCred = 100,
		CrewBonus = 0.2,
		GalaBonus = 0.5,
	},

	Progression = {
		BaseXp = 110,
		ScaleXp = 54,
		Exponent = 1.6,
		MaxRank = 60,
		RenownXp = 25000, -- past max rank every RenownXp grants a Renown star (infinite)
	},

	Economy = {
		MerchantRotateSeconds = 7200,
		MerchantSlots = 4,
		RerollMutationCost = 600,
		RerollMutationChance = 0.08,
		ExtraRackSlotCost = 1500,
		RackSlots = 2,
		MaxRackSlots = 4,
		DriveChance = 0.6, -- chance a heist drops an encrypted drive
		DecryptHours = { 6, 8, 12 },
		DecryptCred = { 180, 260, 420 },
		DecryptOutfitChance = 0.35,
		StartingCred = 150,
	},

	Mutation = {
		BaseChance = 0.03,
		GalaMultiplier = 3,
		PityCopies = 40,
		List = {
			{ id = "velvet", name = "Velvet Noir", weight = 30, value = 3 },
			{ id = "static", name = "Static-Woven", weight = 25, value = 3 },
			{ id = "bloom", name = "Midnight Bloom", weight = 18, value = 5 },
			{ id = "gilded", name = "Gilded", weight = 12, value = 6 },
			{ id = "ghost", name = "Ghost-Silk", weight = 9, value = 8 },
			{ id = "prism", name = "Prismatic", weight = 5, value = 12 },
			{ id = "solar", name = "Solar Flare", weight = 1, value = 30 },
		},
	},

	Events = {
		GalaPeriodSeconds = 3600,
		GalaWindowSeconds = 600,
		WeekSeconds = 604800,
		-- 1970-01-03 was a Saturday; weekly reset happens Saturday 16:00 UTC.
		WeekEpoch = 2 * 86400 + 16 * 3600,
		LayerUnlockDay = 4,
	},

	-- The photographer asks the whole room to hold still. Whoever moves is not a guest.
	Photo = {
		First = 52,
		Every = 82,
		Last = 330,
		Pose = 2.6,
		Shutter = 1.9,
		Grace = 0.5,
		Blur = 2.5,
		Patience = 20,
		Heat = 45, -- for a player who moved
		RookieHeat = 20,
		Cred = 20, -- for one who did not
		Walkers = 2, -- rivals near a player who forget to stop
		Reach = 70,
		HoldRival = 7, -- seconds a blurred rival stands there with his hands up, and anyone can take his mask
	},

	Bots = {
		RookieHeists = 3, -- bots leave a player alone and crack slower in their first heists
		RookieCrackMultiplier = 1.8,
		RookieVaultGrace = 75, -- seconds rivals leave an open vault to a beginner
		RookieCaseGrace = 25, -- and a dropped case
		AggroChance = 0.35,
		ThinkSeconds = 0.5,
	},

	Monetization = {
		-- Product ids are 0 in the prototype: purchases are stubbed (granted in Studio).
		Products = {
			{ id = "noir_pack", name = "Noir Outfit Pack", kind = "outfit", robux = 199, productId = 0 },
			{ id = "gilded_dart", name = "Gilded Dart Skin", kind = "gadgetSkin", robux = 99, productId = 0 },
			{ id = "neon_wire", name = "Neon Wire Skin", kind = "gadgetSkin", robux = 99, productId = 0 },
			{ id = "rack_pass", name = "Extra Rack Slot Pass", kind = "convenience", robux = 149, productId = 0 },
		},
	},
}

return Config
