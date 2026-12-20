--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.
local Config = {
	Title = "Frostline Express",
	Build = "proto-1",
	Pacing = {
		FirstActionSeconds = 4, -- spawn beside the glowing coal pile
		FirstRewardSeconds = 30, -- "First Shovel" bonus after the first job
	},
}

-- Voyage (match) tuning. Times in seconds, meters 0-100.
Config.Match = {
	CrewSize = 8,
	Traitors = 2,
	DepotSeconds = 12,
	LegSeconds = 60,
	Legs = 5, -- 4 stops between 5 legs, then the terminus
	StopSeconds = 90,
	HearingSeconds = 20,
	HornWarning = 10,
	ClearLineSpeed = 1.8, -- speed once both traitors are caught

	-- meters
	StartFirebox = 70,
	StartCoalStock = 80,
	StartFood = 70,
	StartWarmth = 80,
	StartMeat = 2,
	FireboxBurn = 1.15,
	FireboxIdle = 0.4, -- per second while idling at a stop
	WarmthDrain = 0.42,
	WarmthDrainStop = 0.3,
	FoodDrain = 0.12,
	HungerWarmthMult = 1.6,
	-- Frost: the traitors' win meter. It fills from sabotage and engine downtime and barely thaws.
	-- Gains scale x(1 + FrostPerLeg per leg after the first), so late sabotage decides voyages.
	FreezeRise = 0.3, -- per second while the engine is down in travel
	FreezeRiseStop = 0.2, -- per second while the engine is down at a stop
	FreezeFall = 0.05, -- thaw per second while the engine runs
	FrostPerLeg = 1,
	FrostOnSabotage = { Engine = 6, Brakes = 4, Poison = 3, Snap = 4 }, -- instant frost per success
	FreezeLimit = 42,
	ColdVictimEvery = 22, -- seconds at 0 warmth per frozen crew member
	BrakeSpeed = 0.35,
	PoisonDelay = 25, -- seconds until the poisoned meal bell
	PoisonWarmthHit = 30,
	PoisonFoodHit = 20,

	-- sabotage + clues
	SabotageCooldown = 45,
	SabotageFirstDelay = 100,
	BotApprehendScore = 9, -- evidence a crew bot needs before tackling a suspect
	BotApprehendMargin = 3,
	ResidueWindow = 40, -- seconds after a sabotage that a Doctor can still detect residue
	SabotageGap = 30, -- seconds after any sabotage before the next one (team-wide)
	SnapCooldown = 80,
	SnapFirstDelay = 70,
	RookieCooldownMult = 1.6,
	RookieFrostMult = 0.6, -- rookie voyages: sabotage bites less
	WitnessRadius = 20, -- studs (server); in the sim: another crew in the same car
	ClueLife = { Tread = 110, Fibre = 150 },
	BlizzardClueMult = 0.7,
	AuroraClueMult = 1.5,
	AuroraBonusChance = 0.3, -- Aurora Night: chance a sabotage leaves an extra glowing clue
	MinDiscoverableLife = 60,
	FibreOnEngineChance = 0.4,
	DiscoverChance = 0.55, -- per investigate task, bots
	SkilledDiscoverChance = 1.0, -- Hunter, Conductor

	-- anti random kill
	StrikeHitsToKO = 3,
	StrikeCooldown = 0.8,
	StrikeRange = 8,
	KOReviveSeconds = 10,
	MutineerDisarmSeconds = 120,
	MutineerBounty = 50,

	-- hearings
	EjectMinVotes = 3,
	ConductorVoteWeight = 2,

	-- junction route (day 4-6 layer)
	JunctionLeg = 3,
	RidgeLengthMult = 0.6,
	ValleyLengthMult = 1.35,
	BlizzardWarmthMult = 1.8,
	BlizzardSpeed = 0.9,
}

export type TaskDef = { car: number, dur: number, stop: boolean?, travel: boolean?, traitorOnly: boolean? }

-- car 1 Locomotive, 2 Tender, 3 Galley, 4 Bunk car, 5 Caboose, 6 stop platform (stops only)
Config.Tasks = {
	Shovel = { car = 1, dur = 3 },
	Stoke = { car = 4, dur = 3 },
	Cook = { car = 3, dur = 4 },
	Repair = { car = 1, dur = 12 },
	FixBrakes = { car = 5, dur = 5 },
	GatherCoal = { car = 6, dur = 4, stop = true },
	GatherMeat = { car = 6, dur = 4, stop = true },
	Search = { car = 6, dur = 3, stop = true },
	Investigate = { car = 0, dur = 4 },
	Patrol = { car = 0, dur = 4 },
	Ability = { car = 0, dur = 1 },
	Apprehend = { car = 0, dur = 2 },
	ThrowSwitch = { car = 6, dur = 3, stop = true },
	SabEngine = { car = 1, dur = 3, traitorOnly = true },
	SabBrakes = { car = 5, dur = 3, traitorOnly = true },
	Poison = { car = 3, dur = 3, traitorOnly = true },
	ColdSnap = { car = 0, dur = 2, traitorOnly = true },
} :: { [string]: TaskDef }

Config.TaskEffects = {
	ShovelMove = 8, -- coal stock -> firebox
	ShovelGain = 13,
	StokeCost = 3,
	StokeGain = 14,
	CookMeat = 1,
	CookGain = 16,
	GatherCoal = 12,
	GatherMeat = 1,
	EngineerRepairMult = 0.5,
	TraitorJobMult = 0.5,
}

export type RoleDef = { name: string, ability: string, blurb: string, cooldown: number, unlockRank: number }

Config.Roles = {
	Engineer = {
		name = "Engineer",
		ability = "Overdrive",
		blurb = "Repairs 2x faster. Overdrive: +40% speed for 15 s.",
		cooldown = 60,
		unlockRank = 1,
	},
	Cook = {
		name = "Cook",
		ability = "Hearty Stew",
		blurb = "Cooks big meals. Stew: +25 food, +10 warmth, purges poison.",
		cooldown = 50,
		unlockRank = 1,
	},
	Hunter = {
		name = "Hunter",
		ability = "Track",
		blurb = "Double meat at stops. Track: reveals every print and fibre nearby.",
		cooldown = 40,
		unlockRank = 2,
	},
	Doctor = {
		name = "Doctor",
		ability = "Diagnose",
		blurb = "Revives knocked-out crew. Diagnose: finds sabotage residue on a suspect.",
		cooldown = 45,
		unlockRank = 3,
	},
	Conductor = {
		name = "Conductor",
		ability = "Inspection",
		blurb = "Double vote at hearings. Inspection: reads the alarm log for a tread.",
		cooldown = 60,
		unlockRank = 5,
	},
} :: { [string]: RoleDef }

Config.RoleOrder = { "Engineer", "Cook", "Hunter", "Doctor", "Conductor", "Engineer", "Hunter", "Cook" }
Config.RoleList = { "Engineer", "Cook", "Hunter", "Doctor", "Conductor" }

Config.Treads = { "Chevron", "Hobnail", "Wave", "Diamond" }
Config.Coats = { "Crimson", "Moss", "Navy", "Mustard" }
Config.CoatRGB = {
	{ 0.72, 0.16, 0.18 },
	{ 0.33, 0.48, 0.25 },
	{ 0.16, 0.24, 0.5 },
	{ 0.86, 0.66, 0.18 },
}

Config.StopNames = { "Pinewhistle Halt", "Cinder Hollow", "Glasswater Depot", "Owlbreak Siding" }
Config.TerminusName = "Aurora Terminal"
Config.BotNames = {
	"Ansel",
	"Brindle",
	"Corwin",
	"Dagny",
	"Edda",
	"Fenna",
	"Gustav",
	"Hollis",
	"Ilse",
	"Jory",
	"Katla",
	"Lars",
	"Maren",
	"Nils",
	"Oda",
	"Pim",
}

return Config
