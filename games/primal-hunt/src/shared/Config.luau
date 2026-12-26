--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.
-- Coordinates in Arena are local to the arena centre (x, z on the ground plane).

export type V2 = { x: number, z: number }

local function v(x: number, z: number): V2
	return { x = x, z = z }
end

-- Every hunter carries one: spear it, and it drags the line instead of running.
local HARPOON = { Cooldown = 8, Range = 78, Duration = 3.4, Damage = 40 }

local Config = {
	Title = "Primal Hunt",
	Build = "0.5.0",

	Arena = {
		Origin = { x = 0, y = 0, z = 460 },
		HalfSize = 190,
		Hotspots = { v(-110, -100), v(115, -95), v(-105, 115), v(110, 105), v(0, -20) },
		Beacon = v(0, 150),
		MonsterSpawns = { v(-165, 0), v(165, 0), v(0, -165), v(-160, -160), v(160, -160) },
		HunterDrops = { v(-150, 150), v(150, 150), v(0, 165), v(-165, 60), v(165, 60) },
		Perches = {
			v(-60, -60),
			v(60, -60),
			v(-60, 60),
			v(60, 60),
			v(-140, -20),
			v(140, -20),
			v(0, -120),
			v(0, 90),
			v(-130, 140),
			v(130, -150),
		},
	},

	Match = {
		LobbySeconds = 8,
		ResultsSeconds = 9, -- how long a player usually looks at the end screen
		ResultsHold = 25, -- the drawing waits this long for somebody to choose
		SpotWords = { -- one per monster spawn: where the beast was last seen, and where it will be
			"by the falls",
			"in the east woods",
			"in the north woods",
			"in the north-west woods",
			"in the north-east woods",
		},
		TimeCap = 720, -- 12 min: the hunt ends at dawn and the monster escapes
		HunterRespawn = 22,
		BleedOut = 20,
		ReviveSeconds = 3,
		ReviveRange = 9,
		HotspotRotate = 75,
		ChaosEvery = 4, -- every 4th match is 2v8 Chaos Mode
		ChaosMonsterPower = 1.4, -- each Chaos monster hits and soaks 40% harder
		DeployCountdown = 3, -- seconds before a lodge player auto-deploys
		RookieSessions = 5, -- protected sessions (gentler monster bot)
		SimStep = 1,
		BotHitChance = 0.7,
	},

	Hunter = {
		Speed = 20,
		JetFuel = 100,
		JetCost = 22, -- per burst
		JetRegen = 18, -- per second
		JetPower = 55,
		FireCone = 0.82, -- cos of soft lock-on cone (~35 deg)
		LockRange = 80,
		FiringMoveMult = 0.6,
	},

	Harpoon = { Slow = { 0.35, 0.5, 0.65 } }, -- speed left while speared, by stage

	Roles = {
		Snarer = {
			Display = "Snarer",
			Blurb = "Dome trap: cage the monster",
			Color = { 0.95, 0.6, 0.15 },
			Hp = 210,
			Dps = 11,
			FireRate = 5,
			Range = 70,
			Abilities = {
				Harpoon = HARPOON,
				Dome = { Cooldown = 45, Radius = 42, Duration = 12 },
			},
		},
		Mender = {
			Display = "Mender",
			Blurb = "Heal burst and fast revives",
			Color = { 0.35, 0.9, 0.45 },
			Hp = 190,
			Dps = 8,
			FireRate = 4,
			Range = 70,
			Abilities = {
				Harpoon = HARPOON,
				Heal = { Cooldown = 9, Radius = 32, Amount = 70 },
			},
		},
		Warden = {
			Display = "Warden",
			Blurb = "Shield allies, call orbital strikes",
			Color = { 0.35, 0.65, 1 },
			Hp = 210,
			Dps = 10,
			FireRate = 5,
			Range = 70,
			Abilities = {
				Harpoon = HARPOON,
				Shield = { Cooldown = 12, Duration = 6, Reduce = 0.7 },
				Orbital = { Cooldown = 40, Delay = 3, Radius = 22, Damage = 220 },
			},
		},
		Striker = {
			Display = "Striker",
			Blurb = "Fast rifle and a personal shield",
			Color = { 0.95, 0.3, 0.3 },
			Hp = 250,
			Dps = 17,
			FireRate = 6,
			Range = 65,
			Abilities = {
				Harpoon = HARPOON,
				Guard = { Cooldown = 16, Duration = 4, Reduce = 0.85 },
			},
		},
	},
	RoleOrder = { "Snarer", "Mender", "Warden", "Striker" },

	Monster = {
		ArmorRegen = 22, -- per second after ArmorRegenDelay without damage
		ArmorRegenDelay = 6,
		SightRange = 90,
		SmellRange = 160, -- wildlife it can sense
		EatSeconds = 2,
		EatHealPerEvo = 4,
		EvolveSeconds = 5,
		CocoonBreakShare = 0.56, -- coordinated pack burst shatters non-rookie cocoons in time
		CocoonStagger = 3.5,
		EatRange = 9,
		MeleeRange = 12,
		StealthSeconds = 6,
		StealthCooldown = 22,
	},

	Species = {
		Thornmaw = {
			Display = "Thornmaw",
			Blurb = "Ground brute: pounce, ember breath, burrow",
			Color = { 0.55, 0.25, 0.15 },
			UnlockDay = 1,
			Stages = {
				{ Hp = 760, Armor = 340, Speed = 27, Melee = 19, Scale = 1.5, Stealth = true },
				{ Hp = 1150, Armor = 560, Speed = 23, Melee = 27, Scale = 2.1, Stealth = true },
				{ Hp = 1650, Armor = 820, Speed = 20, Melee = 38, Scale = 2.8, Stealth = false },
			},
			Abilities = {
				Pounce = { Cooldown = 9, Range = 48, Damage = { 27, 39, 56 }, Radius = 10 },
				Breath = { Cooldown = 12, Range = 26, Damage = { 29, 46, 68 } },
				Burrow = { Cooldown = 18, Duration = 3, SpeedMult = 1.7 },
			},
			Ability3 = "Burrow",
			Perks = {
				[2] = {
					{ Id = "Magma", Name = "Magma Gullet", Text = "Breath +25% damage" },
					{ Id = "Spring", Name = "Spring Haunches", Text = "Pounce cooldown -3s" },
				},
				[3] = {
					{ Id = "Bastion", Name = "Bastion Hide", Text = "+20% armor" },
					{ Id = "Frenzy", Name = "Frenzy", Text = "+15% melee damage" },
				},
			},
		},
		Gloomwing = {
			Display = "Gloomwing",
			Blurb = "Glider: long pounce, sonic shriek, shadow veil",
			Color = { 0.3, 0.2, 0.45 },
			UnlockDay = 4,
			Stages = {
				{ Hp = 590, Armor = 240, Speed = 29, Melee = 18, Scale = 1.4, Stealth = true },
				{ Hp = 890, Armor = 420, Speed = 25, Melee = 25, Scale = 2.0, Stealth = true },
				{ Hp = 1330, Armor = 640, Speed = 22, Melee = 36, Scale = 2.6, Stealth = true },
			},
			Abilities = {
				Pounce = { Cooldown = 7, Range = 62, Damage = { 22, 34, 49 }, Radius = 9 },
				Breath = { Cooldown = 11, Range = 30, Damage = { 27, 42, 61 } },
				Burrow = { Cooldown = 16, Duration = 3.5, SpeedMult = 1.9 },
			},
			Ability3 = "Veil",
			Perks = {
				[2] = {
					{ Id = "Echo", Name = "Echo Shriek", Text = "Shriek +25% damage" },
					{ Id = "Draft", Name = "Updraft", Text = "Pounce cooldown -2s" },
				},
				[3] = {
					{ Id = "Umbral", Name = "Umbral Plates", Text = "+20% armor" },
					{ Id = "Talon", Name = "Razor Talons", Text = "+15% melee damage" },
				},
			},
		},
	},
	SpeciesOrder = { "Thornmaw", "Gloomwing" },

	Evo = {
		Needed = { 100, 150 }, -- evo points to reach stage 2 and stage 3
		BloodMoonMult = 1.6,
		RookieBy = 110, -- in protected hunts the first evolution is ready by this second, so nobody misses it
		RookieFloor = 0.25, -- and until it has grown, a protected hunt cannot end below this share of health
		RookieCornered = 0.45, -- or sooner, when the beast is hurt this badly
	},

	-- The beast coils before it leaps. Run out of the ring, or spear it while it is still.
	Leap = {
		Coil = 1.15,
		CoilPlayer = 0.45, -- when a person is the beast
		FellDamage = 150,
		FellSeconds = 2.6,
		MissSeconds = 0.9, -- it skids when it lands on nobody
	},
	Weakpoints = {
		Count = 3,
		Hp = 170,
		BonusDamage = 260,
		StaggerSeconds = 3,
		BotAimChance = 0.45,
	},

	Beacon = { Hp = 2600 },

	Wildlife = {
		Kinds = {
			Mossbuck = { Hp = 40, Speed = 17, Evo = 11, BuffChance = 0.3, Dps = 0, Bones = 2 },
			Bristleboar = { Hp = 130, Speed = 19, Evo = 26, BuffChance = 0.85, Dps = 16, Bones = 6 },
		},
		Count = { Mossbuck = 18, Bristleboar = 4 },
		HerdSize = 4,
		RespawnSeconds = 30,
		CarcassSeconds = 25,
		FleeRange = 30,
		AggroRange = 10,
	},

	Buffs = {
		Swift = { Display = "Swiftness", Duration = 30, Speed = 1.25, Color = { 0.3, 0.9, 1 } },
		Ironhide = { Display = "Ironhide", Duration = 30, Reduce = 0.25, Color = { 0.75, 0.75, 0.8 } },
		Keen = { Display = "Keen Sense", Duration = 20, Color = { 1, 0.9, 0.3 } },
		Fury = { Display = "Fury", Duration = 30, Damage = 1.25, Color = { 1, 0.35, 0.25 } },
	},
	BuffOrder = { "Swift", "Ironhide", "Keen", "Fury" },

	Tracking = {
		SightRange = 60,
		TrailRange = 130, -- hunters near the trail pick up glowing footprints
		TrailChance = 0.15, -- per second, in the abstract sim
		TrailNoise = 18,
		FlockChance = 0.14, -- per second while the monster moves in the open
		FlockRange = 28,
		FootprintEvery = 7, -- studs between prints
		FootprintLife = 22,
		RevealSeconds = 6,
		MemorySeconds = 18,
	},

	Mutations = {
		BaseChance = 0.035,
		PityRolls = 25,
		BloodMoonMult = 3,
		List = {
			{ Id = "Volcanic", Weight = 30, Color = { 1, 0.35, 0.05 } },
			{ Id = "Glacial", Weight = 30, Color = { 0.55, 0.85, 1 } },
			{ Id = "Stormborn", Weight = 20, Color = { 0.75, 0.6, 1 } },
			{ Id = "Void-Touched", Weight = 14, Color = { 0.35, 0.05, 0.55 } },
			{ Id = "Prismatic", Weight = 6, Color = { 1, 0.4, 0.9 } },
		},
	},

	Events = {
		BloodMoonMinute = 0, -- each hour at :00
		BloodMoonSeconds = 420,
		StampedeMinute = 30, -- each hour at :30
		StampedeSeconds = 180,
		StampedeExtraWildlife = 10,
	},

	Economy = {
		Match = {
			Base = 40,
			Win = 45,
			PerDamage = 0.06, -- xp per point of damage dealt
			DamageCap = 70,
			Revive = 12,
			Stage = 18, -- monster: per stage reached above 1
			Down = 8, -- monster: per hunter downed
			FirstBlood = 30, -- once per match, first hunter to hit
			WildlifeKill = 2,
			Mark = 10, -- first hit on the beast each hunt: the guaranteed early micro-win
		},
		BonesPerXp = 0.5,
		FirstSessionBonusXp = 0,
		CoPlayPerPlayer = 0.2,
		CoPlayFriend = 0.25,
		CoPlayCap = 0.6,
		DailyStreakBones = 40,
		DailyStreakCap = 7,
		RankXpBase = 55,
		RankXpGrowth = 42,
		RankXpExponent = 1.32,
		MaxRank = 40,
		ApexStarXp = 3200,
		MasteryXpPerMatch = 1,
		SpeciesUnlockDay = 4,
		RookieXpMult = 1.3, -- sessions 1-5: faster early ranks so the first unlocks land
		ApexStarBones = 300,
		WeeklyBones = 400,
		TradeRank = 4,
		TradeMaxItems = 6,
		InfuseCost = 300, -- Bones sink: re-roll a trophy's mutation at the workshop
		InfuseChance = 0.3,
		Workshop = {
			{
				Id = "Quick",
				Display = "Quick Mount",
				Seconds = 3600,
				Cost = 40,
				Bones = 90,
				Xp = 40,
				MutationChance = 0.05,
			},
			{
				Id = "Overnight",
				Display = "Overnight Cure",
				Seconds = 8 * 3600,
				Cost = 90,
				Bones = 260,
				Xp = 140,
				MutationChance = 0.2,
			},
		},
		MerchantRotateSeconds = 7200,
		MerchantSlots = 4,
	},

	Pacing = {
		FirstActionSeconds = 4,
		FirstRewardSeconds = 60,
		SessionMinutes = 18,
	},
}

return Config
