--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.

local Config = {}

Config.Title = "Prop Panic"
Config.Build = "0.1.0"

-- Round flow (seconds). The clock covers hide + hunt.
Config.Round = {
	PropSlots = 4,
	HunterSlots = 1,
	ClockSeconds = 240,
	HideSeconds = 15,
	FirstHideSeconds = 30, -- a player's very first round
	IntermissionSeconds = 10,
	ResultsSeconds = 14, -- the big button skips the rest
	ResultsTypical = 6, -- what the pacing models assume: photo, number, press
	KeyWindSeconds = 5,
	KeyClockCut = 15,
	KeysPerRound = 5, -- each key winds once; a full sweep ends the round at 2:45
	KeysActive = 3, -- keys shown at once; the next spawns when one is wound
	KeyRadius = 7,
	PropHearts = 2,
	ExposedSeconds = 3,
	RescueSeconds = 3,
	RescueRadius = 8,
	RadarWindowSeconds = 60,
	RadarIntervalSeconds = 10,
	RadarJitter = 6,
	RattleCooldown = 10,
	LateJoinGraceSeconds = 3,
}

-- The sneeze meter: 1 is a sneeze. Rates are per second.
Config.Tickle = {
	Reach = 9,
	SniffRate = 0.42,
	NearRate = 0.1,
	RookieScale = 0.62,
	FirstCap = 0.94,
	Fade = 0.45,
	Pinch = 0.17,
	PinchGap = 0.14,
}

-- After a clean sniff he turns his back. Jump out, or keep still.
Config.Boo = {
	Window = 5.5, -- seconds the chance stays open; the first one goes to the camera coming back
	Turned = 3.2, -- he stands there with his back to you this long
	Reach = 16,
	Stun = 2.6,
	StunHuman = 1.1,
	Dash = 3.5, -- seconds of quick feet afterwards
	ClockCut = 5,
	Coins = 12,
	Xp = 12,
	BotReach = 8.5, -- toys played by the game do it to a human Collector
	BotGap = 25,
	BotMax = 2, -- per round
	BotChance = 0.5,
}

Config.Hunter = {
	TagRange = 10,
	TagCooldown = 0.8,
	SoftLockConeDeg = 40,
	WhiffSlowSeconds = 1.5,
	WhiffSlowSpeed = 8,
	DecoyStunSeconds = 2.5,
	WalkSpeed = 18,
	-- Warden (day-4 layer): ranged net instead of a melee swing.
	NetRange = 32,
	NetCooldown = 5,
	NetSpeed = 70,
}

Config.Prop = {
	WalkSpeed = 16,
	DisguiseRange = 24,
	DisguiseCooldown = 1.0,
	ExposedBoostSpeed = 24,
	TauntCoins = 5,
	TauntMaxPerRound = 3,
}

export type ClassDef = {
	id: string,
	name: string,
	blurb: string,
	cooldown: number,
	price: number,
	level: number,
}

Config.Classes = {
	{
		id = "Decoy",
		name = "Decoy Dropper",
		blurb = "Drop a fake copy. Hunters who hit it are stunned.",
		cooldown = 20,
		price = 0,
		level = 1,
	},
	{
		id = "Shifter",
		name = "Size Shifter",
		blurb = "Shrink to half size for 8 s.",
		cooldown = 18,
		price = 250,
		level = 3,
	},
	{
		id = "Smoke",
		name = "Smoke Dasher",
		blurb = "Dash 30 studs and leave a smoke cloud.",
		cooldown = 16,
		price = 600,
		level = 5,
	},
	{
		id = "Spring",
		name = "Spring Bouncer",
		blurb = "Launch high. Landing on a hunter stuns them.",
		cooldown = 14,
		price = 1200,
		level = 8,
	},
} :: { ClassDef }

Config.ShifterScale = 0.5
Config.ShifterSeconds = 8
Config.DashDistance = 30
Config.SmokeSeconds = 5
Config.SmokeRadius = 12
Config.SpringVelocity = 90
Config.SpringStunSeconds = 2

export type HunterTypeDef = { id: string, name: string, blurb: string, unlockDay: number }
Config.HunterTypes = {
	{ id = "Collector", name = "The Collector", blurb = "Melee swing with soft lock-on.", unlockDay = 0 },
	{
		id = "Warden",
		name = "The Warden",
		blurb = "Throws a slow net from range. Lantern sees shimmer.",
		unlockDay = 4,
	},
} :: { HunterTypeDef }

export type MapDef = { id: string, name: string, unlockDay: number, night: boolean }
Config.Maps = {
	{ id = "Willow", name = "Willow House", unlockDay = 0, night = false },
	{ id = "Manor", name = "Moonlit Manor", unlockDay = 4, night = true },
} :: { MapDef }

Config.Modifiers = { "GiantProps", "TwoHunters", "TinyMap" }
Config.ModifierNames = {
	GiantProps = "Giant Props",
	TwoHunters = "2 Hunters",
	TinyMap = "Tiny Map",
} :: { [string]: string }

-- Rewards per event. Coins and XP.
Config.Rewards = {
	KeyCoins = 15,
	KeyXp = 20,
	SurviveCoins = 40,
	SurviveXp = 60,
	RescueCoins = 20,
	RescueXp = 25,
	CatchCoins = 25,
	CatchXp = 30,
	HunterWinCoins = 60,
	HunterWinXp = 80,
	ParticipationCoins = 10,
	ParticipationXp = 25,
	FirstDisguiseCoins = 10,
	CoPlayBonusPerFriend = 0.25,
	CoPlayBonusCap = 0.5,
	LightsOutMultiplier = 2,
	RareFormMultiplier = 2,
	CloseCallCoins = 6, -- he sniffed you and walked away
	CloseCallXp = 8,
	CloseCallMax = 2, -- per round
	RookieXpBoost = 1.5, -- first RookieRounds rounds
	RookieRounds = 5,
	DailyStreakCoins = { 50, 75, 100, 125, 150, 200, 300 },
}

-- XP needed to go from level n to n+1: Base + Step * (n - 1), capped growth.
Config.Levels = {
	Base = 118,
	Step = 100,
	MaxStepLevel = 60,
}

-- Every level grants something visible. Beyond the table, rewards cycle (never a ceiling).
Config.LevelRewards = {
	[2] = { kind = "emote", id = "Wobble" },
	[3] = { kind = "class", id = "Shifter" },
	[4] = { kind = "skin", id = "Candy" },
	[5] = { kind = "class", id = "Smoke" },
	[6] = { kind = "coins", amount = 200 },
	[7] = { kind = "skin", id = "Polka" },
	[8] = { kind = "class", id = "Spring" },
	[9] = { kind = "emote", id = "Spin" },
	[10] = { kind = "skin", id = "Neon" },
	[12] = { kind = "skin", id = "Marble" },
	[15] = { kind = "skin", id = "Plaid" },
	[20] = { kind = "emote", id = "Moonwalk" },
	[25] = { kind = "skin", id = "Aurora" },
	[30] = { kind = "hunterCos", id = "Antlers" },
	[35] = { kind = "skin", id = "Frosted" },
	[40] = { kind = "hunterCos", id = "Halo" },
} :: { [number]: { kind: string, id: string?, amount: number? } }

export type SkinDef = { id: string, name: string, rarity: string, value: number }
Config.Skins = {
	{ id = "Classic", name = "Classic", rarity = "Common", value = 0 },
	{ id = "Candy", name = "Candy Stripe", rarity = "Common", value = 40 },
	{ id = "Polka", name = "Polka Pop", rarity = "Common", value = 50 },
	{ id = "Plaid", name = "Picnic Plaid", rarity = "Common", value = 60 },
	{ id = "Marble", name = "Marble", rarity = "Rare", value = 150 },
	{ id = "Neon", name = "Neon Pulse", rarity = "Rare", value = 180 },
	{ id = "Frosted", name = "Frosted", rarity = "Rare", value = 220 },
	{ id = "Aurora", name = "Aurora", rarity = "Epic", value = 400 },
	{ id = "Volcanic", name = "Volcanic", rarity = "Epic", value = 500 },
	{ id = "Glitched", name = "Glitched", rarity = "Epic", value = 550 },
	{ id = "VoidForged", name = "Void-Forged", rarity = "Legendary", value = 1200 },
	{ id = "Golden", name = "Golden", rarity = "Legendary", value = 1500 },
} :: { SkinDef }

-- Mutations rolled on each disguise. Weight within a hit; HitChance is the per-disguise chance.
Config.Mutations = {
	HitChance = 0.025,
	PityAfter = 45, -- a guaranteed hit on the 45th dry disguise
	FeaturedKindBoost = 3,
	List = {
		{ id = "Frosted", weight = 40 },
		{ id = "Volcanic", weight = 25 },
		{ id = "Glitched", weight = 20 },
		{ id = "VoidForged", weight = 10 },
		{ id = "Golden", weight = 5 },
	},
}

-- Disguisable object kinds, used for the album and the bot heuristics.
Config.PropKinds = {
	"Chair",
	"Stool",
	"Barrel",
	"Crate",
	"Lamp",
	"Teapot",
	"Mug",
	"Plant",
	"Bucket",
	"Cone",
	"Ball",
	"Books",
	"Toaster",
	"Pot",
	"Vase",
	"Cushion",
	"Clock",
	"Tv",
	"Bin",
	"Teddy",
	"Blocks",
	"Drum",
	"Toolbox",
	"Tire",
	"PaintCan",
	"Pumpkin",
	"Candelabra",
	"Bust",
	"Globe",
	"Kettle",
}

-- Overnight crate and merchant.
Config.Crate = {
	HatchSeconds = 8 * 3600,
	StartCost = 50,
	Coins = { 120, 300 },
	SkinWeights = { Common = 60, Rare = 30, Epic = 9, Legendary = 1 },
}

Config.Merchant = {
	RotateSeconds = 2 * 3600,
	Slots = 4,
	PriceMultiplier = 1.4,
}

Config.Events = {
	LightsOutEverySeconds = 3600,
	LightsOutRounds = 1,
	WeekSeconds = 7 * 24 * 3600,
	-- Epoch anchor for week numbering: a Monday 00:00 UTC.
	WeekAnchor = 1735516800,
}

Config.WeeklyChallenges = {
	{ id = "keys", text = "Wind %d keys", goals = { 15, 20, 25 } },
	{ id = "survive", text = "Survive %d rounds", goals = { 4, 6, 8 } },
	{ id = "catch", text = "Box %d props as hunter", goals = { 6, 8, 10 } },
	{ id = "forms", text = "Disguise as %d different objects", goals = { 10, 14, 18 } },
	{ id = "rescue", text = "Rescue %d props", goals = { 3, 4, 5 } },
	{ id = "taunt", text = "Taunt %d times", goals = { 10, 15, 20 } },
}
Config.WeeklyRewardCoins = 400

-- Monetization stubs (Robux): cosmetics, emotes, convenience only.
Config.Store = {
	{ id = "skin_Aurora", name = "Aurora Prop Skin", robux = 149, kind = "skin", item = "Aurora" },
	{ id = "skin_Neon", name = "Neon Prop Skin", robux = 99, kind = "skin", item = "Neon" },
	{ id = "hunter_Lantern", name = "Ghost Lantern (hunter)", robux = 129, kind = "hunterCos", item = "Lantern" },
	{ id = "hunter_Crown", name = "Pumpkin Crown (hunter)", robux = 99, kind = "hunterCos", item = "Crown" },
	{ id = "emote_Dance", name = "Teapot Dance emote", robux = 49, kind = "emote", item = "Dance" },
	{ id = "crate_slot", name = "Second crate slot", robux = 199, kind = "slot", item = "crate2" },
}

Config.Emotes = { "Wobble", "Spin", "Moonwalk", "Dance" }

-- Pacing model used by the Session sim (seconds).
Config.Pacing = {
	FirstActionSeconds = 4, -- glowing objects + big button: tap within a few seconds
	SessionMinutes = 18,
	HubDisguiseAvailable = true,
	WalkToKeySeconds = 14,
	FirstRewardSeconds = 0, -- derived in Session sim
}

-- Abstract round model for the 1,000-round balance sim. Rates are per second.
Config.Balance = {
	-- Chance per second that the hunter finds a given prop, by what the prop is doing.
	FindHidden = 0.046,
	FindWinding = 0.21,
	FindMoving = 0.11,
	FindRescuing = 0.45,
	RadarFindBoost = 2.6, -- multiplier in the radar window
	RookieFindScale = 0.7,
	-- Once found, chance that a chase converts a heart; otherwise the prop escapes.
	ChaseHitChance = 0.58,
	ChaseSeconds = 6,
	DecoyEscapeChance = 0.2,
	-- Prop behaviour.
	MoveToKeySeconds = { 10, 22 },
	HideSeconds = { 25, 50 },
	RescueAttemptChance = 0.5,
	TwoHunterFindScale = 1.15,
}

-- Bot tuning (used by Sim/HunterBrain and Sim/PropBrain).
Config.Bot = {
	HunterViewRange = 70,
	HunterMemoryRecall = 0.75, -- chance the bot remembers an object's original spot
	RookieMemoryRecall = 0.45,
	-- Once a round the bot Collector comes to sniff a real player, wherever they hide.
	VisitRookieSeconds = 16,
	VisitSeconds = 40,
	VisitAgainSeconds = 75,
	SniffDistance = 5,
	SniffSeconds = 4.2,
	MovingWeight = 6,
	NoiseWeight = 3,
	UnfamiliarWeight = 4,
	DistanceFalloff = 40,
	CheckedPenalty = 5,
	SwingThreshold = 3.2,
	CheckPauseSeconds = 0.9,
	RookieCheckPauseSeconds = 1.6,
	WalkSpeed = 15,
	RookieWalkSpeed = 12,
	PropWalkSpeed = 13,
	PropFleeDistance = 18,
	PropSafeDistance = 40,
	FillDelaySeconds = 1,
}

-- Endless coin sink: hub trophy shelf, pure flex, escalating price.
Config.Trophies = {
	BasePrice = 400,
	Growth = 1.18,
}

-- Studio tester defaults.
Config.Tester = {
	GrantCoins = 1000,
	GrantXp = 500,
}

return Config
