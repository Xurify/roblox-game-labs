--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.
local Config = {
	Title = "Frostline Express",
	Build = "proto-1",
	Pacing = {
		FirstActionSeconds = 4, -- spawn beside the glowing coal pile
		FirstRewardSeconds = 30, -- "First Shovel" bonus after the first job
		DepartureShovels = 3, -- shovels at the depot that send the train off early
		IntermissionSeconds = 20, -- results screen + hub between voyages
		SpiritPingEvery = 12, -- pacing spec: how often a left-behind player finds something to do
	},
}

-- Voyage (match) tuning. Times in seconds, meters 0-100.
Config.Match = {
	CrewSize = 8,
	Traitors = 2,
	DepotSeconds = 45, -- departs early once the fire is stoked (Pacing.DepartureShovels)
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
	FreezeLimit = 38,
	ColdVictimEvery = 22, -- seconds at 0 warmth per frozen crew member
	BrakeSpeed = 0.35,
	PoisonDelay = 25, -- seconds until the poisoned meal bell
	PoisonWarmthHit = 30,
	PoisonFoodHit = 20,

	-- sabotage + clues
	LampNudge = 0.9, -- how far one red lamp from a left-behind player leans the bots
	SabotageCooldown = 45,
	SabotageFirstDelay = 100,
	BotApprehendScore = 9, -- evidence a crew bot needs before tackling a suspect
	BotApprehendMargin = 3,
	ResidueWindow = 40, -- seconds after a sabotage that a Doctor can still detect residue
	SabotageGap = 30, -- seconds after any sabotage before the next one (team-wide)
	BotRepairHeadStart = 9, -- seconds after an alarm before any bot can finish the repair
	SnapCooldown = 80,
	SnapFirstDelay = 70,
	TellEvery = 20, -- seconds between chances for a habit to show
	TellGuilty = 0.6,
	TellInnocent = 0.12,
	TunnelLegs = { 1, 3 }, -- legs that run under the mountain
	TunnelDelay = 9, -- seconds into the leg before it is announced
	TunnelWarn = 10, -- seconds from the warning to the dark
	TunnelDark = 7, -- seconds without lamps
	-- after the glimpse the saboteur bolts past in the dark: one snatch each, while the lamps are out
	ChaseDark = 8.2, -- seconds without lamps when there is a chase
	ChaseFrom = 1.2, -- seconds into the dark before a snatch can count (the glimpse can be skipped)
	RookieTornEvidence = 0.5, -- what the scrap is worth to the bots on a rookie voyage (any other clue: 3)
	ChaseUntil = 10.5, -- and the last moment, with room for a slow connection
	RookieCooldownMult = 1.6,
	RookieFrostMult = 0.68, -- rookie voyages: sabotage bites less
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

-- car 1 Engine Cab, 2 Mail Car, 3 Dining Car, 4 Sleeper, 5 Observation Car, 6 stop platform (stops only)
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
		blurb = "Repairs twice as fast. Overdrive adds 40% speed.",
		cooldown = 60,
		unlockRank = 1,
	},
	Cook = {
		name = "Cook",
		ability = "Hearty Stew",
		blurb = "Cooks big meals. A stew feeds, warms and cures poison.",
		cooldown = 50,
		unlockRank = 1,
	},
	Hunter = {
		name = "Hunter",
		ability = "Track",
		blurb = "Double meat at stops. Tracking shows every print and fibre nearby.",
		cooldown = 40,
		unlockRank = 2,
	},
	Doctor = {
		name = "Doctor",
		ability = "Diagnose",
		blurb = "Revives knocked-out crew. A diagnosis finds soot on guilty hands.",
		cooldown = 45,
		unlockRank = 3,
	},
	Conductor = {
		name = "Conductor",
		ability = "Inspection",
		blurb = "Double vote at hearings. An inspection reads the alarm log for a tread.",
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

-- The regulars. Same name, face and coat on every train, and one habit each. Roles and guilt are dealt fresh each time.
-- does: said of them while it shows. habit: how the notebook writes it down.
export type Regular = {
	id: string,
	known: string,
	coat: number,
	she: boolean,
	skin: number,
	hair: number,
	style: string,
	glasses: boolean?,
	tell: string,
	does: string,
	habit: string,
}
local function regular(
	id: string,
	known: string,
	coat: number,
	she: boolean,
	skin: number,
	hair: number,
	style: string,
	tell: string,
	does: string,
	habit: string
): Regular
	return {
		id = id,
		known = known,
		coat = coat,
		she = she,
		skin = skin,
		hair = hair,
		style = style,
		tell = tell,
		does = does,
		habit = habit,
	}
end
Config.Cast = {
	regular(
		"Ines",
		"the clockmaker",
		3,
		true,
		2,
		2,
		"hairBun",
		"glasses",
		"polishes her glasses",
		"Polishes her glasses"
	),
	regular("Hollis", "the undertaker", 3, false, 1, 4, "hairShort", "watch", "checks his watch", "Checks his watch"),
	regular(
		"Maren",
		"the lighthouse keeper",
		3,
		true,
		4,
		1,
		"hairBun",
		"shoulder",
		"looks over her shoulder",
		"Looks over her shoulder"
	),
	regular(
		"Katla",
		"the glass-blower",
		1,
		true,
		1,
		3,
		"hairBun",
		"hands",
		"rubs her hands together",
		"Rubs her hands together"
	),
	regular("Edda", "the opera singer", 1, true, 5, 5, "hairBun", "hair", "fixes her hair", "Fixes her hair"),
	regular("Pim", "the errand boy", 1, false, 3, 6, "hairShort", "foot", "taps his foot", "Taps his foot"),
	regular("Corwin", "the card sharp", 2, false, 3, 5, "hairMoustache", "coin", "flicks a coin", "Flicks a coin"),
	regular(
		"Lars",
		"the fur trader",
		2,
		false,
		1,
		2,
		"hairBeard",
		"beard",
		"scratches his beard",
		"Scratches his beard"
	),
	regular("Oda", "the night nurse", 2, true, 5, 1, "hairBun", "sleeve", "tugs at her sleeve", "Tugs at her sleeve"),
	regular("Gustav", "the retired captain", 4, false, 2, 4, "hairBeard", "hum", "hums a sea song", "Hums a sea song"),
	regular(
		"Dagny",
		"the postmistress",
		4,
		true,
		2,
		3,
		"hairBun",
		"count",
		"counts on her fingers",
		"Counts on her fingers"
	),
	regular(
		"Jory",
		"the photographer",
		4,
		false,
		4,
		1,
		"hairMoustache",
		"knuckles",
		"cracks his knuckles",
		"Cracks his knuckles"
	),
} :: { Regular }
Config.Cast[1].glasses = true
Config.CastById = {} :: { [string]: Regular }
for _, c in Config.Cast do
	Config.CastById[c.id] = c
end
Config.CaseFile = {
	TellKnown = 2, -- sightings before the notebook writes a habit down
	TellRange = 40, -- studs from which a habit can be seen
	AwayMinutes = 30, -- shorter absences say nothing
	NoseTop = 4, -- hearings in one voyage: the most anyone can call right
	NamedStep = 5, -- after that the mark is saboteurs named in all
	SameCrewDepot = 5, -- seconds at the platform when the same crew rides again
}

-- ---------------------------------------------------------------- meta (between voyages)
Config.Meta = {
	-- live XP during a voyage (so the first rank-up lands by minute 2)
	XpJob = 5,
	XpJobCap = 40, -- jobs per voyage that still pay XP
	XpLeg = 12,
	XpClue = 15,
	XpCorrectVote = 20,
	XpBounty = 25,
	XpLamp = 30, -- your red lamp pointed at a real traitor at the end
	XpSabotage = 18, -- traitor side
	XpWin = 60,
	XpLoss = 25,
	-- Embers (soft currency, cosmetics only)
	EmberBase = 20,
	EmberJob = 1,
	EmberClue = 5,
	EmberWin = 30,
	FirstShovelBonus = 25, -- the cold-open reward
	CrewBondPerHuman = 0.2,
	CrewBondCap = 0.6,
	-- rank curve: xp to go from rank r to r+1 = RankBase + RankGrowth * (r-1)^RankExp
	-- tuned so a 2-voyage first session (~680 XP) ends ~75% of the way from rank 4 to rank 5
	RankBase = 60,
	RankGrowth = 97.5,
	RankExp = 0.82,
	RookieVoyages = 2,
	-- Junction Route: the day 4-6 layer
	JunctionDay = 4,
	JunctionVoyages = 6,
	-- overnight Coat Loom
	LoomSeconds = 8 * 3600,
	LoomCost = 60,
	-- merchant
	MerchantPeriod = 2 * 3600,
	MerchantSlots = 4,
	-- mutations
	MutationChance = 0.05,
	AuroraMutationMult = 3,
	MutationPity = 15, -- guaranteed mutation after this many dry rolls
	ReforgeCost = 300, -- repeatable sink: reroll the mutation on an item
	VoyageDropChance = 0.35,
	-- trading
	SwapPostFee = 25,
	-- world clock
	AuroraEveryHour = true,
	AuroraMinutes = 15, -- the first 15 minutes of each hour are Aurora Night
	-- season pass
	PassTiers = 50,
	PassTierXp = 1200,
	PassFreeEmbers = 80, -- every 5th tier on the free track
	PassPremiumEmbers = 40, -- every tier on the premium track
	WeeklyReward = 250,
}

-- role unlocks by rank (Engineer and Cook are free)
Config.RankUnlocks = {
	[2] = { kind = "Role", id = "Hunter", text = "Hunter role" },
	[3] = { kind = "Role", id = "Doctor", text = "Doctor role" },
	[4] = { kind = "Item", id = "lan_tin", text = "Tin Lantern" },
	[5] = { kind = "Role", id = "Conductor", text = "Conductor role" },
	[6] = { kind = "Item", id = "trim_scarf", text = "Woolen Scarf" },
	[8] = { kind = "Item", id = "cab_quilt", text = "Patch Quilt" },
	[10] = { kind = "Item", id = "lan_ember", text = "Ember Lantern" },
	[12] = { kind = "Item", id = "trim_brass", text = "Brass Buttons" },
	[15] = { kind = "Item", id = "cab_samovar", text = "Copper Samovar" },
	[20] = { kind = "Item", id = "trim_aurora", text = "Aurora Stole" },
}

export type ItemDef = {
	id: string,
	name: string,
	slot: string, -- "Trim" | "Lantern" | "Cabin"
	rarity: string, -- "Common" | "Rare" | "Epic" | "Legendary"
	price: number,
	rgb: { number },
	loom: boolean?,
	shop: boolean?, -- merchant can stock it
}

Config.Catalog = {
	{
		id = "trim_fur",
		name = "Fur Collar",
		slot = "Trim",
		rarity = "Common",
		price = 120,
		rgb = { 0.55, 0.42, 0.3 },
		shop = true,
	},
	{
		id = "trim_scarf",
		name = "Woolen Scarf",
		slot = "Trim",
		rarity = "Common",
		price = 140,
		rgb = { 0.8, 0.2, 0.2 },
		shop = true,
	},
	{
		id = "trim_patch",
		name = "Patchwork Elbows",
		slot = "Trim",
		rarity = "Common",
		price = 130,
		rgb = { 0.5, 0.6, 0.4 },
		shop = true,
	},
	{
		id = "trim_brass",
		name = "Brass Buttons",
		slot = "Trim",
		rarity = "Rare",
		price = 260,
		rgb = { 0.85, 0.65, 0.25 },
		shop = true,
	},
	{
		id = "trim_sash",
		name = "Signal Sash",
		slot = "Trim",
		rarity = "Rare",
		price = 280,
		rgb = { 0.95, 0.55, 0.1 },
		shop = true,
		loom = true,
	},
	{
		id = "trim_frost",
		name = "Rime Mantle",
		slot = "Trim",
		rarity = "Epic",
		price = 520,
		rgb = { 0.7, 0.9, 1 },
		loom = true,
	},
	{
		id = "trim_aurora",
		name = "Aurora Stole",
		slot = "Trim",
		rarity = "Legendary",
		price = 900,
		rgb = { 0.3, 1, 0.7 },
		loom = true,
	},
	{
		id = "lan_tin",
		name = "Tin Lantern",
		slot = "Lantern",
		rarity = "Common",
		price = 110,
		rgb = { 1, 0.85, 0.5 },
		shop = true,
	},
	{
		id = "lan_ember",
		name = "Ember Lantern",
		slot = "Lantern",
		rarity = "Rare",
		price = 240,
		rgb = { 1, 0.45, 0.15 },
		shop = true,
	},
	{
		id = "lan_ice",
		name = "Ice Lantern",
		slot = "Lantern",
		rarity = "Rare",
		price = 260,
		rgb = { 0.5, 0.85, 1 },
		shop = true,
		loom = true,
	},
	{
		id = "lan_star",
		name = "Starlight Lantern",
		slot = "Lantern",
		rarity = "Epic",
		price = 560,
		rgb = { 0.9, 0.9, 1 },
		loom = true,
	},
	{
		id = "lan_void",
		name = "Hollow Lantern",
		slot = "Lantern",
		rarity = "Legendary",
		price = 950,
		rgb = { 0.45, 0.2, 0.8 },
		loom = true,
	},
	{
		id = "cab_quilt",
		name = "Patch Quilt",
		slot = "Cabin",
		rarity = "Common",
		price = 150,
		rgb = { 0.7, 0.35, 0.35 },
		shop = true,
	},
	{
		id = "cab_samovar",
		name = "Copper Samovar",
		slot = "Cabin",
		rarity = "Rare",
		price = 300,
		rgb = { 0.8, 0.45, 0.25 },
		shop = true,
	},
	{
		id = "cab_map",
		name = "Line Map Wall",
		slot = "Cabin",
		rarity = "Rare",
		price = 280,
		rgb = { 0.85, 0.8, 0.6 },
		shop = true,
		loom = true,
	},
	{
		id = "cab_globe",
		name = "Snow Globe",
		slot = "Cabin",
		rarity = "Epic",
		price = 540,
		rgb = { 0.8, 0.95, 1 },
		loom = true,
	},
	{
		id = "cab_stove",
		name = "Tiled Stove",
		slot = "Cabin",
		rarity = "Epic",
		price = 600,
		rgb = { 0.3, 0.5, 0.7 },
		shop = true,
		loom = true,
	},
	{
		id = "cab_aurora",
		name = "Aurora Skylight",
		slot = "Cabin",
		rarity = "Legendary",
		price = 1000,
		rgb = { 0.2, 0.9, 0.6 },
		loom = true,
	},
} :: { ItemDef }

Config.Mutations = {
	{ id = "Frostbitten", weight = 50, rgb = { 0.7, 0.9, 1 } },
	{ id = "Aurora", weight = 25, rgb = { 0.3, 1, 0.6 } },
	{ id = "Volcanic", weight = 17, rgb = { 1, 0.35, 0.1 } },
	{ id = "Void-Forged", weight = 8, rgb = { 0.5, 0.15, 0.9 } },
}

Config.Weekly = {
	{ stat = "clues", goal = 12, text = "Find 12 clues", item = "trim_sash" },
	{ stat = "wins", goal = 5, text = "Win 5 voyages", item = "lan_ice" },
	{ stat = "jobs", goal = 150, text = "Work 150 jobs", item = "cab_map" },
	{ stat = "votes", goal = 6, text = "Cast 6 correct votes", item = "trim_frost" },
}

-- Studio purchase stubs. Cosmetics, convenience and passes only: never power.
Config.Products = {
	{ id = "pass_season", name = "Season Pass", kind = "Pass", robux = 399, text = "Premium cosmetic track" },
	{
		id = "bundle_coat",
		name = "Conductor's Coat Bundle",
		kind = "Item",
		item = "trim_brass",
		robux = 149,
		text = "Trim cosmetic",
	},
	{
		id = "bundle_lantern",
		name = "Starlight Lantern",
		kind = "Item",
		item = "lan_star",
		robux = 199,
		text = "Lantern cosmetic",
	},
	{
		id = "bundle_cabin",
		name = "Cosy Cabin Set",
		kind = "Item",
		item = "cab_globe",
		robux = 179,
		text = "Cabin cosmetic",
	},
	{ id = "loom_rush", name = "Loom Rush", kind = "Rush", robux = 25, text = "Finish the current weave now" },
	{ id = "slot_locker", name = "+20 Locker Slots", kind = "Slots", robux = 49, text = "More cosmetic storage" },
}

return Config
