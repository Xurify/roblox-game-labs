--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.

export type BallSpec = {
	name: string,
	speed: number,
	hitRadius: number,
	damage: number,
	color: { number },
	special: boolean,
	fuse: number?,
	blastRadius: number?,
	cageSeconds: number?,
	wellRadius: number?,
	holderLift: number?,
	returns: boolean?,
	splashRadius: number?,
	straightOnly: boolean?,
}

export type Mutation = { id: string, name: string, color: { number }, sparkBonus: number }

export type Item = {
	id: string,
	kind: string, -- "skin" | "outfit" | "banner" | "trail"
	name: string,
	price: number,
	robux: number?,
	color: { number },
	color2: { number }?,
	material: string?,
	level: number?, -- unlocked for free at this level instead of bought
}

export type Unlock = { level: number, name: string, kind: string, id: string? }

export type BotSkill = {
	reaction: number, -- seconds before the bot reacts to a pickup or throw
	catchMean: number, -- press lateness mean (s) relative to impact
	catchSpread: number, -- press lateness spread (s)
	catchAttempt: number, -- chance it tries to catch at all
	dodgeChance: number, -- chance it dashes instead when not catching
	throwDelay: number, -- seconds it holds a ball before throwing
	lead: number, -- 0..1 lead accuracy
	fakeChance: number,
	biteChance: number, -- chance it bites on a fake
	passChance: number,
	curlChance: number,
	curveChance: number,
}

local Config = {
	Title = "Dodgeblitz Arena",
	Build = "0.1.0",

	-- Time model
	Round = {
		Duration = 180,
		KoTarget = 20,
		ScrambleKoTarget = 18,
		OvertimeMax = 30,
		Intermission = 5,
		Results = 8, -- the poster stays up; pressing its button ends it at once
		NextRound = 0.7, -- wait once everybody has pressed
		Versus = 2.6, -- the rival walks out
		WarmupDuration = 95,
		WarmupKoTarget = 6,
		TeamSize = 3,
		ScrambleSize = 8,
	},

	Fighter = {
		MaxHp = 3,
		KoSeconds = 3.5,
		RagdollSeconds = 1.4,
		SpawnShield = 1.5,
		WalkSpeed = 18,
		DashDistance = 20,
		DashSeconds = 0.22,
		DashCooldown = 1.3,
		DashIFrames = 0.3,
		CurlMaxSeconds = 7,
		CurlCooldown = 6,
		PickupRadius = 5,
		LockRange = 150,
		ThrowCooldown = 0.35,
		FakeCooldown = 0.8,
		WindupSeconds = 0.12,
	},

	-- Signature netcode: catch windows (seconds)
	Catch = {
		EarlyWindow = 0.30,
		BaseLateGrace = 0.10,
		RttFactor = 0.5,
		RttCap = 0.18,
		PerfectWindow = 0.07,
		WhiffLockout = 0.55,
		ClockSkew = 0.05,
		DeadlineMargin = 0.03,
		DeadlineCap = 0.42,
		ParrySpeedMul = 1.3,
		ChargedSpeedMul = 1.25,
	},

	Throw = {
		RallySpeed = 0.035, -- each quick return flies this much faster, up to six
		RallyHeavy = 4, -- from here a rally ball takes one heart more
		RallyHurry = 0.8, -- seconds sooner a bot returns a ball it has caught
		Lead = 0.6,
		CurveOffset = 0.32,
		LobHeight = 0.45,
		LobSpeedMul = 0.8,
		MinDuration = 0.28,
		ChargeSpeedMul = 0.3, -- extra speed at full charge
		PassSpeed = 70,
	},

	Balls = {
		standard = {
			name = "Dodgeball",
			speed = 62,
			hitRadius = 4.6,
			damage = 1,
			color = { 255, 181, 46 },
			special = false,
		},
		bomb = {
			name = "Fuse Bomb",
			speed = 72,
			hitRadius = 4.6,
			damage = 1,
			color = { 40, 40, 46 },
			special = true,
			fuse = 6,
			blastRadius = 11,
		},
		cage = {
			name = "Snare Cage",
			speed = 80,
			hitRadius = 4.6,
			damage = 1,
			color = { 80, 200, 255 },
			special = true,
			cageSeconds = 2.5,
		},
		gravity = {
			name = "Grav Well",
			speed = 62,
			hitRadius = 4.6,
			damage = 1,
			color = { 160, 90, 255 },
			special = true,
			wellRadius = 14,
			holderLift = 0.55,
		},
		sniper = {
			name = "Rail Sniper",
			speed = 175,
			hitRadius = 3.4,
			damage = 1,
			color = { 255, 220, 60 },
			special = true,
			straightOnly = true,
		},
		boomerang = {
			name = "Boomerang",
			speed = 82,
			hitRadius = 4.6,
			damage = 1,
			color = { 90, 230, 120 },
			special = true,
			returns = true,
		},
		cannonball = {
			name = "Cannonball",
			speed = 76,
			hitRadius = 5.5,
			damage = 2,
			color = { 255, 150, 40 },
			special = true,
			splashRadius = 9,
		},
	} :: { [string]: BallSpec },

	SpecialKinds = { "bomb", "cage", "gravity", "sniper", "boomerang" },

	Spawning = {
		StandardBalls = 4,
		SpecialCap = 2,
		SpecialEvery = 16,
		FrenzyCap = 7,
		MutationChance = 0.015,
		SurgeChance = 0.2,
		PityAfter = 80,
	},

	Mutations = {
		{ id = "volcanic", name = "Volcanic", color = { 255, 90, 20 }, sparkBonus = 30 },
		{ id = "void", name = "Void-Forged", color = { 90, 20, 160 }, sparkBonus = 40 },
		{ id = "glacial", name = "Glacial", color = { 150, 230, 255 }, sparkBonus = 30 },
		{ id = "prismatic", name = "Prismatic", color = { 255, 120, 220 }, sparkBonus = 35 },
		{ id = "solar", name = "Solar", color = { 255, 210, 80 }, sparkBonus = 30 },
		{ id = "toxic", name = "Toxic", color = { 120, 255, 60 }, sparkBonus = 30 },
	} :: { Mutation },

	-- Bot skill tiers. Lateness mean/spread feed Sim/Catch so bots obey the same windows as players.
	BotSkills = {
		rookie = {
			reaction = 0.7,
			catchMean = 0.12,
			catchSpread = 0.2,
			catchAttempt = 0.45,
			dodgeChance = 0.1,
			throwDelay = 2.4,
			lead = 0.3,
			fakeChance = 0.05,
			biteChance = 0.6,
			passChance = 0.05,
			curlChance = 0.02,
			curveChance = 0.2,
		},
		regular = {
			reaction = 0.45,
			catchMean = 0.06,
			catchSpread = 0.17,
			catchAttempt = 0.65,
			dodgeChance = 0.2,
			throwDelay = 1.9,
			lead = 0.55,
			fakeChance = 0.12,
			biteChance = 0.4,
			passChance = 0.12,
			curlChance = 0.05,
			curveChance = 0.35,
		},
		pro = {
			reaction = 0.3,
			catchMean = 0.03,
			catchSpread = 0.15,
			catchAttempt = 0.8,
			dodgeChance = 0.3,
			throwDelay = 1.6,
			lead = 0.7,
			fakeChance = 0.2,
			biteChance = 0.25,
			passChance = 0.18,
			curlChance = 0.08,
			curveChance = 0.45,
		},
	} :: { [string]: BotSkill },

	BotNames = {
		"Pip",
		"Rook",
		"Zinnia",
		"Moss",
		"Juno",
		"Tally",
		"Brix",
		"Nova",
		"Quill",
		"Sable",
		"Odo",
		"Wren",
		"Kip",
		"Vesper",
		"Dune",
		"Mako",
	},

	-- Progression
	Xp = {
		Round = 90,
		Win = 60,
		Ko = 18,
		Catch = 10,
		FirstWinOfDay = 150,
		LevelBase = 140,
		LevelStep = 40,
		LevelQuad = 6, -- xp to next level = base + step*(l-1) + quad*(l-1)^2
	},

	Sparks = {
		Round = 18,
		Win = 14,
		Ko = 3,
		Catch = 2,
		FirstWinOfDay = 120,
		DailyLogin = 60,
		StreakDayBonus = 15,
		CoplayBonus = 0.25,
		BotCrewBonus = 0.1,
		FrenzyMul = 2,
		TradeTax = 0.05,
		CrewCreateCost = 250,
		ReforgeCost = 1200,
		FullBoxSparks = 40,
	},

	-- Expected new-player performance, measured from MatchSim (a "regular" bot hits
	-- about 1.6 KOs/min) and discounted for a human still learning. Drives the pacing
	-- and economy specs; tune here, not in the specs.
	SessionModel = {
		SpawnToFirstThrow = 3, -- spawn holding a ball with a rival auto-locked
		WarmupSeconds = 75,
		WarmupKos = 2,
		WarmupCatches = 1,
		KoPerMinute = 1.4,
		CatchPerMinute = 1.1,
		RookieWinRate = 0.65,
		WinRate = 0.5,
		Countdown = 4,
		BoxOnWin = true,
	},

	RookieRounds = 5,
	RankedUnlockDay = 4,
	SkywayUnlockDay = 5,

	Ranks = {
		{ name = "Bronze", rp = 0 },
		{ name = "Silver", rp = 250 },
		{ name = "Gold", rp = 600 },
		{ name = "Platinum", rp = 1050 },
		{ name = "Diamond", rp = 1600 },
		{ name = "Apex", rp = 2300 },
	},
	RankedWin = 28,
	RankedLoss = -12,
	RankedKo = 3,

	Lockbox = {
		Slots = 3,
		Tiers = {
			{ id = "common", name = "Common Box", seconds = 3600, weight = 70, sparks = 70 },
			{ id = "rare", name = "Rare Box", seconds = 3 * 3600, weight = 25, sparks = 160 },
			{ id = "epic", name = "Epic Box", seconds = 8 * 3600, weight = 5, sparks = 380 },
		},
		ItemChance = { common = 0.08, rare = 0.22, epic = 0.5 },
		MutationChance = { common = 0.01, rare = 0.04, epic = 0.15 },
	},

	Merchant = {
		RotateSeconds = 2 * 3600,
		Offers = 4,
		Discount = 0.25,
	},

	Events = {
		FrenzyMinute = 0, -- every hour at :00
		SurgeMinute = 30, -- every hour at :30
		EventSeconds = 240,
	},

	WeeklyRemixes = {
		{ id = "giant", name = "Giant Ball Week", desc = "Balls are 1.6x bigger and easier to hit." },
		{ id = "lowgrav", name = "Low-Grav Week", desc = "Everyone floats: higher jumps, slower lobs." },
		{ id = "boomer", name = "Boomerang Week", desc = "Every special ball spawn is a Boomerang." },
		{ id = "mutant", name = "Mutation Week", desc = "Mutation odds are tripled." },
	},
	WeeklyGoal = 60, -- catches for the weekly chest

	DailyQuests = {
		{ id = "catch", name = "Catch 8 balls", stat = "catches", goal = 8, sparks = 70, xp = 80 },
		{ id = "ko", name = "Knock out 8 rivals", stat = "kos", goal = 8, sparks = 70, xp = 80 },
		{ id = "win", name = "Win 2 rounds", stat = "wins", goal = 2, sparks = 90, xp = 100 },
		{ id = "perfect", name = "Land 3 perfect catches", stat = "perfects", goal = 3, sparks = 80, xp = 90 },
		{ id = "special", name = "KO with 3 special balls", stat = "specialKos", goal = 3, sparks = 80, xp = 90 },
	},

	Perks = {
		{ id = "none", name = "No Perk", desc = "Standard kit.", level = 1 },
		{ id = "sprinter", name = "Sprinter", desc = "+12% run speed, -8% throw speed.", level = 4 },
		{ id = "anchor", name = "Anchor", desc = "+60 ms early catch window, -10% run speed.", level = 6 },
		{ id = "slinger", name = "Slinger", desc = "+10% throw speed, +0.2 s whiff lockout.", level = 9 },
		{ id = "phantom", name = "Phantom", desc = "-30% dash cooldown, -15% dash distance.", level = 12 },
	},

	Catalog = {
		{ id = "skin_ember", kind = "skin", name = "Ember Skin", price = 300, color = { 255, 120, 40 } },
		{ id = "skin_mint", kind = "skin", name = "Mint Skin", price = 300, color = { 120, 255, 190 } },
		{
			id = "skin_slate",
			kind = "skin",
			name = "Slate Skin",
			price = 450,
			color = { 90, 100, 120 },
			material = "Slate",
		},
		{
			id = "skin_neon",
			kind = "skin",
			name = "Neon Pulse",
			price = 900,
			color = { 60, 255, 255 },
			material = "Neon",
		},
		{
			id = "skin_marble",
			kind = "skin",
			name = "Marble Orb",
			price = 1400,
			color = { 240, 240, 245 },
			material = "Marble",
		},
		{
			id = "skin_foil",
			kind = "skin",
			name = "Chrome Foil",
			price = 2200,
			robux = 99,
			color = { 210, 210, 220 },
			material = "Foil",
		},
		{
			id = "skin_cosmic",
			kind = "skin",
			name = "Cosmic Glass",
			price = 3200,
			robux = 149,
			color = { 120, 80, 255 },
			material = "Glass",
		},
		{ id = "outfit_sun", kind = "outfit", name = "Sunburst Kit", price = 400, color = { 255, 200, 40 } },
		{ id = "outfit_tide", kind = "outfit", name = "Tidewater Kit", price = 400, color = { 40, 140, 255 } },
		{ id = "outfit_moss", kind = "outfit", name = "Moss Runner", price = 650, color = { 80, 170, 70 } },
		{ id = "outfit_dusk", kind = "outfit", name = "Dusk Rider", price = 1100, color = { 120, 60, 160 } },
		{
			id = "outfit_gold",
			kind = "outfit",
			name = "Gilded Pro",
			price = 2600,
			robux = 129,
			color = { 230, 180, 50 },
			material = "Foil",
		},
		{
			id = "outfit_ghost",
			kind = "outfit",
			name = "Afterimage",
			price = 3600,
			robux = 199,
			color = { 220, 240, 255 },
			material = "ForceField",
		},
		{
			id = "banner_stripes",
			kind = "banner",
			name = "Racing Stripes",
			pattern = "stripes",
			price = 500,
			color = { 255, 60, 60 },
			color2 = { 255, 255, 255 },
		},
		{
			id = "banner_wave",
			kind = "banner",
			name = "Tidal Wave",
			pattern = "chevron",
			price = 800,
			color = { 30, 90, 200 },
			color2 = { 140, 220, 255 },
		},
		{
			id = "banner_flame",
			kind = "banner",
			name = "Flame Crest",
			pattern = "split",
			price = 1300,
			color = { 255, 100, 20 },
			color2 = { 255, 220, 60 },
		},
		{
			id = "banner_royal",
			kind = "banner",
			name = "Royal Crest",
			pattern = "star",
			price = 2400,
			robux = 99,
			color = { 90, 30, 140 },
			color2 = { 255, 210, 80 },
		},
		{ id = "trail_spark", kind = "trail", name = "Spark Trail", price = 600, color = { 255, 230, 120 } },
		{ id = "trail_frost", kind = "trail", name = "Frost Trail", price = 950, color = { 160, 230, 255 } },
		{ id = "trail_venom", kind = "trail", name = "Venom Trail", price = 1500, color = { 120, 255, 80 } },
		{
			id = "trail_rainbow",
			kind = "trail",
			name = "Spectrum Trail",
			price = 2800,
			robux = 129,
			color = { 255, 80, 200 },
		},
		{ id = "skin_rookie", kind = "skin", name = "Rookie Stripe", price = 0, level = 3, color = { 255, 255, 255 } },
		{ id = "trail_comet", kind = "trail", name = "Comet Trail", price = 0, level = 5, color = { 255, 160, 60 } },
		{ id = "trail_wake", kind = "trail", name = "Ember Wake", price = 0, level = 7, color = { 255, 110, 60 } },
		{ id = "outfit_crew", kind = "outfit", name = "Crew Jacket", price = 0, level = 8, color = { 230, 60, 90 } },
		{ id = "banner_star", kind = "banner", name = "Star Banner", price = 0, level = 11, color = { 20, 20, 40 } },
		{
			id = "skin_lava",
			kind = "skin",
			name = "Lava Core",
			price = 0,
			level = 15,
			color = { 255, 80, 0 },
			material = "CrackedLava",
		},
		{
			id = "outfit_apex",
			kind = "outfit",
			name = "Apex Armor",
			price = 0,
			level = 20,
			color = { 40, 40, 50 },
			material = "DiamondPlate",
		},
		{
			id = "trail_aurora",
			kind = "trail",
			name = "Aurora Trail",
			price = 0,
			level = 25,
			color = { 80, 255, 200 },
		},
	} :: { Item },

	-- Visible unlock track. Every entry is shown as "Next unlock" with a progress bar.
	Unlocks = {
		{ level = 2, name = "Curve Mastery badge", kind = "badge" },
		{ level = 3, name = "Rookie Stripe ball skin", kind = "item", id = "skin_rookie" },
		{ level = 4, name = "Sprinter perk", kind = "perk", id = "sprinter" },
		{ level = 5, name = "Comet Trail", kind = "item", id = "trail_comet" },
		{ level = 6, name = "Anchor perk", kind = "perk", id = "anchor" },
		{ level = 7, name = "Ember Wake trail", kind = "item", id = "trail_wake" },
		{ level = 8, name = "Crew Jacket outfit", kind = "item", id = "outfit_crew" },
		{ level = 9, name = "Slinger perk", kind = "perk", id = "slinger" },
		{ level = 11, name = "Star Banner", kind = "item", id = "banner_star" },
		{ level = 12, name = "Phantom perk", kind = "perk", id = "phantom" },
		{ level = 15, name = "Lava Core ball skin", kind = "item", id = "skin_lava" },
		{ level = 20, name = "Apex Armor outfit", kind = "item", id = "outfit_apex" },
		{ level = 25, name = "Aurora Trail", kind = "item", id = "trail_aurora" },
		{ level = 30, name = "Prestige Star I", kind = "badge" },
		{ level = 40, name = "Prestige Star II", kind = "badge" },
		{ level = 50, name = "Prestige Star III", kind = "badge" },
	} :: { Unlock },
	PrestigeEvery = 10, -- after level 50, a new prestige star every 10 levels (no ceiling)

	StreakAuras = {
		{ wins = 2, name = "Spark Aura", color = { 255, 220, 90 } },
		{ wins = 3, name = "Blaze Aura", color = { 255, 120, 40 } },
		{ wins = 5, name = "Storm Aura", color = { 120, 180, 255 } },
		{ wins = 8, name = "Mythic Aura", color = { 220, 90, 255 } },
	},

	BotCrews = {
		{
			id = "bc_comets",
			name = "Comet Club",
			tag = "CMT",
			pattern = "stripes",
			c1 = { 255, 120, 40 },
			c2 = { 255, 240, 200 },
		},
		{
			id = "bc_tide",
			name = "Tide Breakers",
			tag = "TDB",
			pattern = "split",
			c1 = { 30, 120, 220 },
			c2 = { 200, 240, 255 },
		},
		{
			id = "bc_moss",
			name = "Moss Mob",
			tag = "MOS",
			pattern = "chevron",
			c1 = { 60, 140, 60 },
			c2 = { 230, 255, 170 },
		},
	},
	BannerPatterns = { "solid", "stripes", "split", "chevron", "star" },
	BannerColors = {
		{ 235, 70, 60 },
		{ 255, 150, 40 },
		{ 255, 220, 60 },
		{ 90, 220, 120 },
		{ 40, 160, 255 },
		{ 120, 80, 255 },
		{ 255, 100, 200 },
		{ 30, 30, 40 },
		{ 245, 245, 250 },
	},
}

-- Coyote windows: rookies (first rounds) and the practice lob forgive much more.
local function widen(early: number, late: number, perfect: number, lockout: number): { [string]: number }
	local c = table.clone(Config.Catch) :: any
	c.EarlyWindow, c.BaseLateGrace, c.PerfectWindow, c.WhiffLockout = early, late, perfect, lockout
	return c
end
local catch = Config.Catch :: any
catch.Rookie = widen(0.42, 0.16, 0.11, 0.25)
catch.Lesson = widen(0.55, 0.24, 0.24, 0.1)

return Config
