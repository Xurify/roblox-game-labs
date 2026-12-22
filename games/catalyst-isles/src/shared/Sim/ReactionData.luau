--!strict
-- Data-only reaction matrix for the Elemental Chemistry Engine. No requires, no Roblox globals.
-- Three families:
--   pair:    incoming element meets an element aura (symmetric, every pair incl. self).
--   status:  incoming element meets a status aura (Frozen, Wet).
--   surface: incoming element meets the ground under the target (Water, Oil, Grass, ...).

export type Element = "Fire" | "Frost" | "Storm" | "Toxic" | "Wind" | "Stone"
export type AuraKind = Element | "Frozen" | "Wet"
export type Surface = "None" | "Water" | "Oil" | "Grass" | "Ice" | "Burning" | "Mud" | "Miasma"
export type Kind =
	"Blast"
	| "Tornado"
	| "Field"
	| "Freeze"
	| "Stun"
	| "Slow"
	| "Pull"
	| "Shred"
	| "Spread"
	| "Launch"
	| "Wall"
	| "Burn"
	| "Steam"
export type Family = "pair" | "status" | "surface"

-- Stored fields are plain strings so the engine (which sees only strings) can accept the data.
export type Reaction = {
	id: string,
	name: string,
	family: string,
	incoming: string,
	on: string, -- element, status or surface name
	kind: string,
	power: number, -- multiplier on Config base reaction damage
	radius: number, -- studs; 0 means single target
	armorBreak: number, -- raid armor pips removed
	tier: number, -- 1..3 spectacle (hit-stop, announcement)
	color: { number },
	leaveAura: string?, -- aura left on the target afterwards (nil clears it)
	keepAura: boolean?, -- leave the existing aura untouched
	setSurface: string?,
	emit: string?, -- follow-up application
	emitScope: string?,
	statusSeconds: number?,
	tornadoElement: string?,
}

local Data = {}

Data.Elements = { "Fire", "Frost", "Storm", "Toxic", "Wind", "Stone" } :: { string }
Data.Statuses = { "Frozen", "Wet" } :: { string }
Data.Surfaces = { "None", "Water", "Oil", "Grass", "Ice", "Burning", "Mud", "Miasma" } :: { string }
-- World states every element must have a defined reaction with.
Data.CoreSurfaces = { "Water", "Oil", "Grass" } :: { string }

Data.ElementColor = {
	Fire = { 255, 110, 40 },
	Frost = { 120, 210, 255 },
	Storm = { 190, 140, 255 },
	Toxic = { 120, 230, 70 },
	Wind = { 220, 245, 235 },
	Stone = { 170, 130, 90 },
} :: { [string]: { number } }

Data.SurfaceColor = {
	None = { 92, 140, 84 },
	Water = { 60, 130, 200 },
	Oil = { 214, 170, 58 },
	Grass = { 76, 170, 70 },
	Ice = { 190, 235, 255 },
	Burning = { 255, 90, 30 },
	Mud = { 110, 80, 50 },
	Miasma = { 110, 190, 60 },
} :: { [string]: { number } }

type Extra = {
	leaveAura: AuraKind?,
	keepAura: boolean?,
	setSurface: Surface?,
	emit: Element?,
	emitScope: ("Self" | "Area")?,
	statusSeconds: number?,
	tornadoElement: Element?,
	color: { number }?,
}

local list: { Reaction } = {}

local function add(
	family: Family,
	id: string,
	name: string,
	incoming: Element,
	on: string,
	kind: Kind,
	power: number,
	radius: number,
	armorBreak: number,
	tier: number,
	extra: Extra?
)
	local e: Extra = extra or {}
	table.insert(list, {
		id = id,
		name = name,
		family = family,
		incoming = incoming,
		on = on,
		kind = kind,
		power = power,
		radius = radius,
		armorBreak = armorBreak,
		tier = tier,
		color = e.color or Data.ElementColor[incoming],
		leaveAura = e.leaveAura,
		keepAura = e.keepAura,
		setSurface = e.setSurface,
		emit = e.emit,
		emitScope = e.emitScope,
		statusSeconds = e.statusSeconds,
		tornadoElement = e.tornadoElement,
	})
end

-- Pairs: 15 distinct pairs + 6 self pairs = every element pair.
add("pair", "melt", "Melt", "Fire", "Frost", "Blast", 1.6, 8, 1, 2, { leaveAura = "Wet", setSurface = "Water" })
add("pair", "overload", "Overload", "Fire", "Storm", "Launch", 1.5, 10, 1, 2)
add("pair", "dragonfire", "Dragonfire", "Fire", "Toxic", "Blast", 2.2, 12, 2, 3, { setSurface = "Burning" })
add("pair", "firestorm", "Firestorm", "Fire", "Wind", "Tornado", 0.6, 7, 1, 3, { tornadoElement = "Fire" })
add("pair", "magma", "Magma Burst", "Fire", "Stone", "Field", 1.3, 8, 1, 2, { setSurface = "Burning" })
add("pair", "superconduct", "Superconduct", "Frost", "Storm", "Shred", 1.0, 8, 2, 2)
add("pair", "rimeblight", "Rimeblight", "Frost", "Toxic", "Slow", 1.1, 6, 1, 1, { statusSeconds = 3 })
add("pair", "blizzard", "Blizzard", "Frost", "Wind", "Spread", 0.8, 12, 1, 2, { emit = "Frost", emitScope = "Area" })
add("pair", "permafrost", "Permafrost Spike", "Frost", "Stone", "Stun", 1.2, 5, 1, 2, { statusSeconds = 1.2 })
add(
	"pair",
	"ionfog",
	"Ion Fog",
	"Storm",
	"Toxic",
	"Field",
	1.2,
	9,
	1,
	2,
	{ setSurface = "Miasma", leaveAura = "Storm" }
)
add("pair", "thundercyclone", "Thunder Cyclone", "Storm", "Wind", "Tornado", 0.7, 7, 1, 3, { tornadoElement = "Storm" })
add("pair", "lodestone", "Lodestone", "Storm", "Stone", "Pull", 1.0, 14, 1, 2)
add(
	"pair",
	"plaguegust",
	"Plague Gust",
	"Toxic",
	"Wind",
	"Spread",
	0.7,
	12,
	0,
	2,
	{ emit = "Toxic", emitScope = "Area" }
)
add("pair", "corrode", "Corrode", "Toxic", "Stone", "Shred", 1.0, 0, 3, 2)
add("pair", "sandstorm", "Sandstorm", "Wind", "Stone", "Slow", 0.9, 10, 1, 1, { statusSeconds = 2.5 })
add("pair", "ignite", "Ignite", "Fire", "Fire", "Burn", 0.8, 0, 0, 1, { keepAura = true, statusSeconds = 3 })
add("pair", "freeze", "Freeze", "Frost", "Frost", "Freeze", 0.5, 0, 1, 2, { leaveAura = "Frozen", statusSeconds = 2.5 })
add("pair", "overcharge", "Overcharge", "Storm", "Storm", "Stun", 0.9, 0, 1, 1, { statusSeconds = 1 })
add(
	"pair",
	"miasmabloom",
	"Miasma Bloom",
	"Toxic",
	"Toxic",
	"Field",
	0.7,
	8,
	0,
	1,
	{ keepAura = true, setSurface = "Miasma" }
)
add("pair", "updraft", "Updraft", "Wind", "Wind", "Launch", 0.6, 6, 0, 1)
add("pair", "quake", "Quake", "Stone", "Stone", "Stun", 1.0, 8, 1, 2, { statusSeconds = 0.8 })

-- Status auras: the Freeze -> Shatter -> Conduct chain lives here.
add(
	"status",
	"thawblast",
	"Thaw Blast",
	"Fire",
	"Frozen",
	"Blast",
	1.3,
	6,
	1,
	2,
	{ leaveAura = "Wet", setSurface = "Water" }
)
add(
	"status",
	"deepfreeze",
	"Deep Freeze",
	"Frost",
	"Frozen",
	"Freeze",
	0.6,
	0,
	1,
	1,
	{ keepAura = true, statusSeconds = 1.5 }
)
add("status", "fracture", "Fracture", "Storm", "Frozen", "Shred", 1.5, 6, 2, 2, { leaveAura = "Wet" })
add("status", "frostbite", "Frostbite", "Toxic", "Frozen", "Burn", 1.2, 0, 1, 1, { statusSeconds = 3 })
add("status", "shattergale", "Shatter Gale", "Wind", "Frozen", "Blast", 1.6, 8, 2, 2, { leaveAura = "Wet" })
add(
	"status",
	"shatter",
	"Shatter",
	"Stone",
	"Frozen",
	"Blast",
	2.4,
	8,
	3,
	3,
	{ leaveAura = "Wet", setSurface = "Water" }
)
add("status", "steamburst", "Steam Burst", "Fire", "Wet", "Steam", 0.9, 8, 0, 1)
add(
	"status",
	"flashfreeze",
	"Flash Freeze",
	"Frost",
	"Wet",
	"Freeze",
	0.8,
	6,
	1,
	2,
	{ leaveAura = "Frozen", setSurface = "Ice", statusSeconds = 2.5 }
)
add("status", "conduct", "Conduct", "Storm", "Wet", "Spread", 1.8, 14, 2, 3, { emit = "Storm", emitScope = "Area" })
add("status", "tainted", "Tainted", "Toxic", "Wet", "Burn", 1.1, 0, 1, 1, { setSurface = "Miasma", statusSeconds = 3 })
add(
	"status",
	"chillgust",
	"Chill Gust",
	"Wind",
	"Wet",
	"Slow",
	0.7,
	8,
	0,
	1,
	{ leaveAura = "Frost", statusSeconds = 2 }
)
add("status", "mudslide", "Mudslide", "Stone", "Wet", "Slow", 0.9, 8, 1, 1, { setSurface = "Mud", statusSeconds = 2 })

-- Surfaces: Water, Oil and Grass are complete for every element; the rest are partial.
add("surface", "steamveil", "Steam Veil", "Fire", "Water", "Steam", 0.6, 8, 0, 1, { setSurface = "None" })
add("surface", "skatepath", "Skate Path", "Frost", "Water", "Field", 0.4, 10, 0, 2, { setSurface = "Ice" })
add(
	"surface",
	"conductpool",
	"Conduct Pool",
	"Storm",
	"Water",
	"Spread",
	1.4,
	12,
	1,
	3,
	{ emit = "Storm", emitScope = "Area", leaveAura = "Wet" }
)
add("surface", "taintedpool", "Tainted Pool", "Toxic", "Water", "Field", 0.8, 10, 0, 1, { setSurface = "Miasma" })
add("surface", "waterspout", "Waterspout", "Wind", "Water", "Launch", 0.8, 6, 0, 2, { leaveAura = "Wet" })
add("surface", "mudpit", "Mud Pit", "Stone", "Water", "Slow", 0.6, 10, 0, 1, { setSurface = "Mud", statusSeconds = 2 })
add("surface", "inferno", "Inferno", "Fire", "Oil", "Blast", 2.0, 12, 2, 3, { setSurface = "Burning" })
add("surface", "congeal", "Congeal", "Frost", "Oil", "Slow", 0.6, 8, 0, 1, { statusSeconds = 2.5 })
add("surface", "spark", "Spark", "Storm", "Oil", "Blast", 0.8, 6, 0, 2, { emit = "Fire", emitScope = "Self" })
add("surface", "napalm", "Napalm Sludge", "Toxic", "Oil", "Burn", 1.2, 6, 1, 2, { statusSeconds = 3 })
add("surface", "oilspray", "Oil Spray", "Wind", "Oil", "Field", 0.5, 12, 0, 1, { leaveAura = "Wet" })
add("surface", "tartrap", "Tar Trap", "Stone", "Oil", "Stun", 0.8, 6, 0, 1, { setSurface = "Mud", statusSeconds = 1.5 })
add(
	"surface",
	"wildfire",
	"Wildfire",
	"Fire",
	"Grass",
	"Field",
	1.1,
	12,
	1,
	2,
	{ setSurface = "Burning", emit = "Fire", emitScope = "Area" }
)
add("surface", "frostbloom", "Frostbloom", "Frost", "Grass", "Slow", 0.5, 8, 0, 1, { statusSeconds = 2 })
add(
	"surface",
	"scorch",
	"Scorch",
	"Storm",
	"Grass",
	"Field",
	0.7,
	8,
	0,
	1,
	{ setSurface = "None", emit = "Fire", emitScope = "Self" }
)
add("surface", "blight", "Blight", "Toxic", "Grass", "Field", 0.9, 10, 0, 1, { setSurface = "Miasma" })
add("surface", "seedgale", "Seed Gale", "Wind", "Grass", "Launch", 0.5, 8, 0, 1)
add("surface", "thornwall", "Thornwall", "Stone", "Grass", "Wall", 0.7, 6, 0, 2)
add("surface", "meltwater", "Meltwater", "Fire", "Ice", "Steam", 0.7, 8, 0, 1, { setSurface = "Water" })
add("surface", "iceshatter", "Ice Shatter", "Stone", "Ice", "Blast", 1.5, 8, 1, 2, { setSurface = "Water" })
add("surface", "arcglaze", "Arc Glaze", "Storm", "Ice", "Stun", 1.2, 8, 1, 2, { statusSeconds = 1 })
add(
	"surface",
	"flamewhirl",
	"Flame Whirl",
	"Wind",
	"Burning",
	"Tornado",
	0.6,
	7,
	1,
	3,
	{ tornadoElement = "Fire", setSurface = "None" }
)
add("surface", "quench", "Quench", "Frost", "Burning", "Steam", 0.6, 8, 0, 1, { setSurface = "Water" })
add("surface", "ventblast", "Vent Blast", "Toxic", "Burning", "Blast", 1.8, 10, 2, 3, { setSurface = "None" })
add("surface", "miasmaignite", "Miasma Ignite", "Fire", "Miasma", "Blast", 2.0, 12, 2, 3, { setSurface = "Burning" })
add(
	"surface",
	"pestilence",
	"Pestilence",
	"Wind",
	"Miasma",
	"Spread",
	0.6,
	12,
	0,
	2,
	{ emit = "Toxic", emitScope = "Area", setSurface = "None" }
)
add("surface", "mireslam", "Mire Slam", "Stone", "Mud", "Stun", 0.9, 6, 1, 1, { statusSeconds = 1 })

Data.Reactions = list

return Data
