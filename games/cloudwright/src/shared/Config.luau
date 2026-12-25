--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.

export type Cost = { [string]: number }
export type ModuleLevel = {
	name: string,
	rank: number,
	cost: Cost,
	-- hull
	hp: number?,
	cargo: number?,
	length: number?,
	beam: number?,
	mass: number?,
	-- rig
	turn: number?,
	climb: number?,
	maxAlt: number?,
	gustResist: number?,
	-- engine
	speed: number?,
	accel: number?,
	-- cannons
	mounts: number?,
	damage: number?,
	-- winch
	range: number?,
	reel: number?,
	-- everyone
	blurb: string,
}

export type Zone = {
	id: string,
	name: string,
	tier: number,
	innerRadius: number,
	outerRadius: number,
	minAlt: number,
	maxAlt: number,
	crateValue: number,
	materials: { string },
	wrecks: number,
	hopDistance: number,
	wind: number,
	gust: number,
	pvp: boolean,
	sector: { number }?, -- {fromDeg, toDeg}; nil = full ring
	needsKeel: boolean,
	needsHull: number,
}

local Config = {
	Title = "Cloudwright",
	Build = "proto-0.9",
	Gravity = 196.2,
	JumpPower = 50,

	Pacing = {
		FirstActionSeconds = 3, -- spawn at the helm; touching the stick casts off
		FirstRewardSeconds = 30,
		SessionMinutes = 18,
		TargetEndProgress = 0.75,
		MaxDeadStretch = 45,
		SalvageAimSeconds = 1.2, -- line up a crate after arriving at a wreck
		BankSeconds = 3,
		HangarSeconds = 20, -- time spent browsing the hangar after a bank
		CratesPerVisit = 4,
	},

	Ship = {
		BankMax = math.rad(30),
		PitchMax = math.rad(12),
		TurnAccel = math.rad(90), -- rad/s^2 for yaw-rate changes
		ClimbAccel = 30,
		ReverseFactor = 0.35,
		MinAltitude = 40,
		SnapshotHz = 10,
		PassengerHz = 15,
		AttachGrace = 1.5, -- coyote grace after leaving the deck
		AttachMargin = 12, -- studs beyond the hull bounds that still count as aboard
		DockRadius = 70,
		DockMaxSpeed = 18,
		SinkSeconds = 5,
		RepairFeeBase = 15,
		RepairFeePerHull = 10,
		BreachDamage = 18, -- damage that opens a new breach
		BreachLeak = 1.5, -- hp/s lost per open breach
		BreachPatchSeconds = 3,
		Hull = {
			{
				name = "Driftskiff",
				rank = 1,
				cost = {},
				hp = 100,
				cargo = 8,
				length = 34,
				beam = 12,
				mass = 1.0,
				blurb = "Nimble starter hull. Room for 8 crates.",
			},
			{
				name = "Cloudcutter",
				rank = 3,
				cost = { gleam = 260, timber = 14 },
				hp = 170,
				cargo = 12,
				length = 42,
				beam = 14,
				mass = 1.15,
				blurb = "Longer deck, 12 crates, rated for Gale Reach.",
			},
			{
				name = "Brigantine",
				rank = 7,
				cost = { gleam = 2600, timber = 60, brass = 30, silk = 10 },
				hp = 260,
				cargo = 16,
				length = 52,
				beam = 16,
				mass = 1.35,
				blurb = "Broad deck for a full crew. 16 crates.",
			},
			{
				name = "Stormrunner",
				rank = 22,
				cost = { gleam = 16000, brass = 140, silk = 60, stormglass = 30 },
				hp = 380,
				cargo = 22,
				length = 62,
				beam = 18,
				mass = 1.55,
				blurb = "Storm-sealed hull. 22 crates.",
			},
			{
				name = "Skyreach Galleon",
				rank = 40,
				cost = { gleam = 72000, silk = 160, stormglass = 120, voidsteel = 60 },
				hp = 540,
				cargo = 30,
				length = 74,
				beam = 20,
				mass = 1.8,
				blurb = "Flagship. 30 crates and bulkheads everywhere.",
			},
		} :: { ModuleLevel },
		Rig = {
			{
				name = "Patch Sail",
				rank = 1,
				cost = {},
				turn = 40,
				climb = 16,
				maxAlt = 260,
				gustResist = 0.1,
				blurb = "One patched sail. Calm skies only.",
			},
			{
				name = "Twin Sails",
				rank = 2,
				cost = { gleam = 150, timber = 10 },
				turn = 44,
				climb = 20,
				maxAlt = 360,
				gustResist = 0.3,
				blurb = "Two masts: sharper turns, higher ceiling.",
			},
			{
				name = "Rotor Mast",
				rank = 6,
				cost = { gleam = 1800, brass = 40, silk = 12 },
				turn = 50,
				climb = 26,
				maxAlt = 460,
				gustResist = 0.5,
				blurb = "Spinning rotors shrug off gusts.",
			},
			{
				name = "Gale Rig",
				rank = 18,
				cost = { gleam = 9000, silk = 70, stormglass = 18 },
				turn = 56,
				climb = 32,
				maxAlt = 560,
				gustResist = 0.7,
				blurb = "Storm canvas and twin rotors.",
			},
			{
				name = "Storm Vanes",
				rank = 36,
				cost = { gleam = 48000, stormglass = 110, voidsteel = 40 },
				turn = 62,
				climb = 40,
				maxAlt = 680,
				gustResist = 0.9,
				blurb = "Vanes that bite the wind itself.",
			},
		} :: { ModuleLevel },
		Engine = {
			{
				name = "Steam Puffer",
				rank = 1,
				cost = {},
				speed = 46,
				accel = 16,
				blurb = "Puffs along at a steady clip.",
			},
			{
				name = "Twin Prop",
				rank = 2,
				cost = { gleam = 180, brass = 8 },
				speed = 56,
				accel = 20,
				blurb = "Two props, much quicker.",
			},
			{
				name = "Aether Turbine",
				rank = 5,
				cost = { gleam = 1300, brass = 45, timber = 30 },
				speed = 68,
				accel = 26,
				blurb = "Whining turbine, big top speed.",
			},
			{
				name = "Thunder Drive",
				rank = 16,
				cost = { gleam = 7000, brass = 90, stormglass = 14 },
				speed = 80,
				accel = 32,
				blurb = "Lightning-fed thrust.",
			},
			{
				name = "Void Furnace",
				rank = 33,
				cost = { gleam = 40000, stormglass = 80, voidsteel = 50 },
				speed = 94,
				accel = 40,
				blurb = "Burns abyssal ore. Very fast.",
			},
		} :: { ModuleLevel },
		Cannons = {
			{
				name = "No Cannons",
				rank = 1,
				cost = {},
				mounts = 0,
				damage = 0,
				blurb = "Unarmed. Crew can still patch breaches.",
			},
			{
				name = "Swivel Pair",
				rank = 2,
				cost = { gleam = 220, brass = 10 },
				mounts = 2,
				damage = 14,
				blurb = "Two swivel guns for whale hunts.",
			},
			{
				name = "Broadside Four",
				rank = 6,
				cost = { gleam = 2200, brass = 60, timber = 40 },
				mounts = 4,
				damage = 20,
				blurb = "Four cannons, crewed by your bots.",
			},
			{
				name = "Broadside Six",
				rank = 20,
				cost = { gleam = 12000, brass = 120, stormglass = 26 },
				mounts = 6,
				damage = 28,
				blurb = "Six cannons. Leviathans beware.",
			},
			{
				name = "Storm Battery",
				rank = 38,
				cost = { gleam = 60000, stormglass = 120, voidsteel = 70 },
				mounts = 8,
				damage = 38,
				blurb = "Arc-charged battery.",
			},
		} :: { ModuleLevel },
		Winch = {
			{
				name = "Hand Winch",
				rank = 1,
				cost = {},
				range = 70,
				reel = 1.4,
				blurb = "Grapple crates within 70 studs.",
			},
			{
				name = "Geared Winch",
				rank = 2,
				cost = { gleam = 120, timber = 8 },
				range = 85,
				reel = 1.1,
				blurb = "Longer line, faster reel.",
			},
			{
				name = "Steam Winch",
				rank = 4,
				cost = { gleam = 900, brass = 30, timber = 20 },
				range = 100,
				reel = 0.85,
				blurb = "Reels two crates at once.",
			},
			{
				name = "Magnet Winch",
				rank = 14,
				cost = { gleam = 5200, brass = 80, silk = 20 },
				range = 120,
				reel = 0.65,
				blurb = "Magnetic grab, huge reach.",
			},
			{
				name = "Void Tether",
				rank = 30,
				cost = { gleam = 32000, stormglass = 60, voidsteel = 30 },
				range = 145,
				reel = 0.5,
				blurb = "Pulls crates through storms.",
			},
		} :: { ModuleLevel },
	},

	ModuleKinds = { "Hull", "Rig", "Engine", "Cannons", "Winch" },

	Materials = { "timber", "brass", "silk", "stormglass", "voidsteel", "skyglow" },
	MaterialNames = {
		gleam = "Gleam",
		timber = "Timber",
		brass = "Brass",
		silk = "Aether Silk",
		stormglass = "Stormglass",
		voidsteel = "Voidsteel",
		skyglow = "Skyglow",
	} :: { [string]: string },
	-- Reference prices (gleam) used by bot traders and the inflation check.
	ReferencePrice = {
		timber = 4,
		brass = 7,
		silk = 16,
		stormglass = 40,
		voidsteel = 90,
		skyglow = 30,
	} :: { [string]: number },

	-- The rope swing to a wreck's strongbox.
	Swing = {
		Reach = 105, -- studs from ship to strongbox
		Out = 1.15,
		Grab = 0.3,
		Back = 1.35,
		Refill = 75, -- seconds until a wreck floats up another strongbox
		Value = 1.6, -- times a plain crate of that zone
		Clean = 1.5, -- times that again for a clean landing
		CleanWindow = 0.2, -- seconds either side of touchdown
		Slack = 0.35, -- network allowance
	},
	-- A leviathan heaves out of the clouds beside you and shakes loose a few gold scales.
	Leap = {
		FirstAfter = 125, -- seconds into a visit, if the first swing has not called it already
		Every = 260,
		Scales = 3,
		ScaleValue = 1.25, -- times a plain crate of that zone
	},
	-- A full hold is worth stealing: fuller cargo draws a faster, farther-reaching sky hunter.
	Hunter = {
		HoldShare = 0.6, -- of the hold, before anyone bothers after first sale
		FirstVoyageHoldShare = 0.75, -- a packed hold draws a hunter even on the first voyage
		Reach = 900, -- studs a rival will come from
		Stand = 90, -- studs it keeps behind its prey
		Range = 210, -- studs its gun carries
		Aim = 1.3, -- seconds between the warning and the shot
		Reload = 4.6,
		Damage = 11, -- below BreachDamage: a hit hurts, it never holes the hull
		Miss = 8, -- studs the prey must have left its line by
		Mercy = 0.3, -- of the hull: below this it stops shooting
		BreakAt = 0.5, -- of its own hull: beaten off, and it drops a crate
		Seconds = 45,
		Rest = 80,
	},
	-- Silver cloud-fish at the cloud tops: the reason to dive.
	Shoal = {
		Fish = 10,
		Reach = 80, -- studs from the hull at which the shoal takes up the race
		MinSkim = 0.3,
		MinSpeed = 0.55,
		GapFirst = 0.5,
		GapLast = 0.24,
		Grace = 1.1, -- seconds a ride forgives a climb or a brake
		Each = 0.2, -- of a plain crate of that zone, per fish
		Whole = 1, -- on top, for the whole shoal
		Lead = 26,
		First = 9, -- seconds under way after the first sale
		Every = { 38, 60 }, -- seconds under way between shoals
		Ahead = { 300, 380 },
		Side = 60,
		Lasts = 80,
	},
	-- The paper lantern left burning somewhere in the sky.
	Lantern = {
		Gather = { 120, 1200, 7200 }, -- seconds until the first, second and third crate; never more
		Take = 60, -- studs from ship to lantern to take it in
		Pass = 130, -- studs at which a passing skipper adds a flame
		Settle = 40, -- seconds a new lantern burns alone before skippers find it
		MaxFlames = 6,
		FlameWorth = 0.15, -- each flame adds this share to what the crates are worth
		Clear = 130, -- studs from a dock before it can be left
		Lured = 0.3, -- how often a rival sets course by a lantern
		MostInSky = 16,
	},
	Voyage = { Sight = 300, LostFor = 300 },
	World = {
		CloudSea = 0,
		HavenPosition = { 0, 120, 0 },
		Docks = {
			{ id = "haven", name = "Haven Spire", pos = { 0, 120, 0 }, zone = "calm" },
			{ id = "copper", name = "Copperbuoy", pos = { -420, 150, -380 }, zone = "calm" },
			{ id = "windmere", name = "Windmere Post", pos = { -260, 300, -1180 }, zone = "gale" },
			{ id = "deepreach", name = "Deepreach Anchorage", pos = { 120, 260, -2150 }, zone = "abyss" },
		},
		StormWallRadius = 1700,
		StormWallThickness = 120,
		Zones = {
			{
				id = "calm",
				name = "Calm Shallows",
				tier = 1,
				innerRadius = 90,
				outerRadius = 850,
				minAlt = 70,
				maxAlt = 230,
				crateValue = 14,
				materials = { "timber", "brass" },
				wrecks = 9,
				hopDistance = 260,
				wind = 2,
				gust = 1,
				pvp = false,
				needsKeel = false,
				needsHull = 1,
			},
			{
				id = "gale",
				name = "Gale Reach",
				tier = 2,
				innerRadius = 850,
				outerRadius = 1650,
				minAlt = 160,
				maxAlt = 420,
				crateValue = 34,
				materials = { "brass", "silk", "timber", "stormglass" },
				wrecks = 8,
				hopDistance = 360,
				wind = 6,
				gust = 6,
				pvp = false,
				needsKeel = false,
				needsHull = 2,
			},
			{
				id = "contested",
				name = "Contested Storm Zone",
				tier = 2,
				innerRadius = 900,
				outerRadius = 1650,
				minAlt = 160,
				maxAlt = 420,
				crateValue = 68,
				materials = { "silk", "stormglass", "brass" },
				wrecks = 4,
				hopDistance = 300,
				wind = 8,
				gust = 9,
				pvp = true,
				sector = { 50, 130 },
				needsKeel = false,
				needsHull = 2,
			},
			{
				id = "abyss",
				name = "Abyssal Isles",
				tier = 3,
				innerRadius = 1820,
				outerRadius = 2600,
				minAlt = 120,
				maxAlt = 520,
				crateValue = 80,
				materials = { "stormglass", "voidsteel", "silk" },
				wrecks = 7,
				hopDistance = 380,
				wind = 9,
				gust = 8,
				pvp = false,
				needsKeel = true,
				needsHull = 2,
			},
		} :: { Zone },
		CratesPerWreck = { 5, 7 },
		CrateRespawn = 45,
		IslandCount = 16,
		RelicPerIsland = 1,
	},

	Economy = {
		XpPerGleam = 1.0,
		-- A first haul tops the purse up to this, the price of the cheapest upgrade.
		FirstHaul = { topUp = { gleam = 190, brass = 8 }, line = "The harbour adds a little for your first haul" },
		RankBaseXp = 97,
		RankGrowth = 1.42,
		RankSoftCap = 18, -- past this rank the curve turns linear so late ranks keep coming
		RankLinear = 0.25,
		MaxRank = 60,
		BankBonus = 0.1, -- +10% for banking at a dock
		CrewBonusPerPlayer = 0.15, -- co-play: +15% per other real player aboard (max 3)
		CrewBonusMax = 3,
		ContestedMultiplier = 2,
		SurgeValueMultiplier = 1.5,
		RenownCostBase = 25000,
		RenownGrowth = 1.25,
		StartingGleam = 0,
		MerchantSlotHours = 2,
		HangarSlotsFree = 2,
		HangarSlotsMax = 6,
		TradeTaxPct = 0.05,
		BlueprintPrice = 40,
		BlueprintRoyalty = 12,
		DailyChartsNeeded = 4,
		IsleGleam = 12, -- paid once per place inked on the chart
		ChartRange = 260, -- fly this close to an isle or dock to ink it
		KeelForgeHours = 8,
		KeelCost = { gleam = 1500, brass = 40, silk = 20, stormglass = 6 },
	},

	Mutations = {
		BaseChance = 0.03,
		SurgeMultiplier = 3,
		PityCrates = 35,
		SurgePityCrates = 15,
		List = {
			{ id = "gilded", name = "Gilded", weight = 40, mult = 2, color = { 255, 205, 70 }, zone = nil },
			{ id = "volcanic", name = "Volcanic", weight = 26, mult = 3, color = { 255, 90, 30 }, zone = nil },
			{
				id = "stormcharged",
				name = "Stormcharged",
				weight = 18,
				mult = 3.5,
				color = { 120, 200, 255 },
				zone = "gale",
			},
			{
				id = "voidforged",
				name = "Void-Forged",
				weight = 10,
				mult = 5,
				color = { 150, 60, 255 },
				zone = "abyss",
			},
			{ id = "prismatic", name = "Prismatic", weight = 4, mult = 8, color = { 255, 120, 220 }, zone = nil },
			{ id = "auroral", name = "Auroral", weight = 2, mult = 12, color = { 90, 255, 180 }, zone = nil },
		} :: { { id: string, name: string, weight: number, mult: number, color: { number }, zone: string? } },
	},

	Events = {
		SurgeEveryMinutes = 60,
		SurgeDurationMinutes = 6,
		WhalePodEveryMinutes = 15,
		LeviathanEveryMinutes = 30,
		WeekLengthDays = 7,
	},

	Creatures = {
		Whale = { hp = 220, speed = 14, loot = 6, lootValue = 30, material = "skyglow" },
		Leviathan = {
			hp = 900,
			speed = 30,
			damage = 22,
			lungeCooldown = 7,
			telegraph = 1.5,
			loot = 12,
			lootValue = 70,
			material = "stormglass",
		},
	},

	Bots = {
		MinPopulation = 4, -- captains (players + rival bots) kept in the sky
		CrewPerShip = 2,
		CrewPerShipMax = 4,
		RivalNames = { "Marrow Gull", "Tinker Wren", "Old Ballast", "Copper Finch", "Saffron Kite", "Rook Vane" },
		TraderNames = { "Odessa Brine", "Quillon Fen", "Marisol Tack" },
		CrewNames = { "Pip", "Hobb", "Ness", "Tamsin", "Corwin", "Lark", "Bramble", "Juniper" },
	},

	Monetization = {
		{ id = "slot", name = "Hangar Slot", kind = "slot", robux = 99 },
		{ id = "hullAurora", name = "Aurora Hull Finish", kind = "cosmetic", robux = 149 },
		{ id = "sailEmber", name = "Ember Sail Set", kind = "cosmetic", robux = 99 },
		{ id = "guildDock", name = "Guild Sky-Dock", kind = "guild", robux = 399 },
		{ id = "pass", name = "Expedition Pass", kind = "pass", robux = 299 },
	},

	Styles = {
		HullColors = {
			{ 120, 86, 58 },
			{ 70, 90, 110 },
			{ 150, 40, 40 },
			{ 40, 110, 80 },
			{ 40, 40, 48 },
			{ 220, 210, 190 },
		},
		SailColors = {
			{ 236, 226, 200 },
			{ 200, 60, 50 },
			{ 60, 120, 200 },
			{ 240, 190, 60 },
			{ 70, 50, 90 },
			{ 30, 160, 150 },
		},
		PremiumHull = { 120, 255, 220 },
		PremiumSail = { 255, 120, 40 },
	},
}

return Config
