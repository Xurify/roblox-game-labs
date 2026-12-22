--!strict
-- Procedural mech builds for bots, starter mechs and marketplace listings.
-- Pure: rng and block costs are injected. Forward is -Z, up is +Y.

export type Block = { x: number, y: number, z: number, id: string, mut: string?, paint: string? }
export type Blueprint = { name: string, blocks: { Block } }

export type Spec = {
	name: string,
	budget: number,
	weapon: string,
	drive: string,
	armor: string,
	weaponShare: number,
	booster: boolean,
	logic: string?,
}

local BotBuilds = {}

-- cpuOf(id) must return the block's CPU cost.
function BotBuilds.generate(spec: Spec, cpuOf: (string) -> number): Blueprint
	local blocks: { Block } = {}
	local used: { [string]: boolean } = {}
	local cpu = 0
	local budget = spec.budget

	local function k(x: number, y: number, z: number): string
		return x .. "," .. y .. "," .. z
	end
	local function add(x: number, y: number, z: number, id: string): boolean
		if used[k(x, y, z)] then
			return false
		end
		local c = cpuOf(id)
		if cpu + c > budget then
			return false
		end
		used[k(x, y, z)] = true
		cpu += c
		table.insert(blocks, { x = x, y = y, z = z, id = id })
		return true
	end
	-- Adds a mirrored pair only when both fit (keeps bots symmetric).
	local function addPair(x: number, y: number, z: number, id: string): boolean
		if x == 0 then
			return add(0, y, z, id)
		end
		if used[k(x, y, z)] or used[k(-x, y, z)] then
			return false
		end
		if cpu + 2 * cpuOf(id) > budget then
			return false
		end
		add(x, y, z, id)
		add(-x, y, z, id)
		return true
	end

	-- Skeleton: hips, chest cavity with the pilot inside, one joint block per shoulder. The column at
	-- x = +-2 holds nothing but that joint, so breaking it always drops the whole arm.
	add(0, 2, 0, "cockpit")
	add(0, 1, 0, "frame")
	add(0, 0, 0, "frame")
	local big = budget > 250
	if spec.drive == "leg" then
		if big then
			addPair(1, 0, 0, "frame")
			addPair(1, 0, -1, "frame")
			addPair(1, 0, 1, "frame")
			addPair(2, 0, -1, "leg")
			addPair(2, 0, 1, "leg")
		else
			addPair(1, 0, 0, "leg")
		end
	elseif spec.drive == "hover" then
		addPair(1, 0, 0, "frame")
		addPair(1, 0, -1, spec.drive)
		addPair(1, 0, 1, spec.drive)
	else
		addPair(1, 0, 0, "frame")
		addPair(2, 0, 0, spec.drive)
		addPair(2, 0, 1, spec.drive)
		if budget >= 130 then
			addPair(2, 0, -1, spec.drive)
		end
	end
	addPair(1, 1, 0, "frame")
	addPair(1, 2, 0, "frame")
	for _, x in { 2, -2 } do
		if add(x, 2, 0, "frame") then
			blocks[#blocks].paint = "hazard"
		end
	end
	addPair(3, 2, 0, "frame")
	addPair(3, 1, 0, "frame")

	-- Weapons: forearms first, then shoulder tops, then more on the arms.
	local wanted = math.clamp(math.floor(budget * spec.weaponShare / cpuOf(spec.weapon) + 0.001), 1, 8)
	local placed = 0
	for _, s in { { 3, 1, -1 }, { 1, 3, 0 }, { 3, 2, -1 }, { 4, 2, 0 } } do
		if wanted - placed >= 2 and addPair(s[1], s[2], s[3], spec.weapon) then
			placed += 2
		end
	end
	if placed == 0 then
		add(3, 1, -1, spec.weapon)
	end
	if spec.booster then
		addPair(1, 2, 1, "booster")
	end
	if spec.logic then
		add(0, 1, 1, "frame")
		add(0, 2, 1, spec.logic)
	end
	-- Armour, most useful plates first; a plate needs something to hang on.
	local function hangs(x: number, y: number, z: number): boolean
		return used[k(x + 1, y, z)]
			or used[k(x - 1, y, z)]
			or used[k(x, y + 1, z)]
			or used[k(x, y - 1, z)]
			or used[k(x, y, z + 1)]
			or used[k(x, y, z - 1)]
	end
	local function plate(x: number, y: number, z: number)
		if y >= 0 and hangs(x, y, z) then
			addPair(x, y, z, spec.armor)
		end
	end
	for _, c in
		{
			{ 0, 2, -1 },
			{ 0, 1, -1 },
			{ 1, 2, -1 },
			{ 1, 1, -1 },
			{ 3, 3, 0 },
			{ 0, 2, 1 },
			{ 1, 2, 1 },
			{ 1, 1, 1 },
			{ 0, 1, 1 },
			{ 3, 2, 1 },
			{ 3, 1, 1 },
			{ 4, 2, 0 },
			{ 0, 0, -1 },
			{ 0, 0, 1 },
			{ 4, 3, 0 },
			{ 4, 1, 0 },
			{ 1, 3, 1 },
			{ 0, 3, 1 },
			{ 3, 3, 1 },
		}
	do
		plate(c[1], c[2], c[3])
	end
	-- Second skin for the big CPU tiers.
	for _, z in { -2, 2, -3, 3 } do
		for _, y in { 2, 1, 3, 0 } do
			for _, x in { 1, 0, 3, 4 } do
				plate(x, y, z)
			end
		end
	end
	for _, z in { -1, 1 } do
		for _, y in { 2, 3, 1 } do
			plate(4, y, z)
		end
	end
	return { name = spec.name, blocks = blocks }
end

export type Archetype = {
	id: string,
	weapon: string,
	drive: string,
	armor: string,
	weaponShare: number,
	booster: boolean,
	logic: string?,
	minRank: number,
}

local ARCHETYPES: { Archetype } = {
	{
		id = "Scrapper",
		weapon = "blaster",
		drive = "leg",
		armor = "frame",
		weaponShare = 0.45,
		booster = false,
		minRank = 1,
	},
	{
		id = "Longshot",
		weapon = "rail",
		drive = "leg",
		armor = "frame",
		weaponShare = 0.42,
		booster = false,
		minRank = 1,
	},
	{
		id = "Bulwark",
		weapon = "blaster",
		drive = "leg",
		armor = "plate",
		weaponShare = 0.3,
		booster = false,
		minRank = 2,
	},
	{
		id = "Skirmisher",
		weapon = "blaster",
		drive = "wheel",
		armor = "plate",
		weaponShare = 0.4,
		booster = true,
		minRank = 3,
	},
	{
		id = "Crawler",
		weapon = "rail",
		drive = "tread",
		armor = "plate",
		weaponShare = 0.36,
		booster = false,
		minRank = 4,
	},
	{
		id = "Shellback",
		weapon = "mortar",
		drive = "tread",
		armor = "plate",
		weaponShare = 0.4,
		booster = false,
		minRank = 5,
	},
	{
		id = "Ironclad",
		weapon = "mortar",
		drive = "leg",
		armor = "bulwark",
		weaponShare = 0.34,
		booster = true,
		minRank = 6,
	},
	{
		id = "Stormcoil",
		weapon = "arc",
		drive = "leg",
		armor = "bulwark",
		weaponShare = 0.4,
		booster = true,
		minRank = 7,
	},
	{
		id = "Glider",
		weapon = "blaster",
		drive = "hover",
		armor = "plate",
		weaponShare = 0.4,
		booster = true,
		minRank = 8,
		logic = "timer",
	},
	{
		id = "Strider",
		weapon = "rail",
		drive = "leg",
		armor = "plate",
		weaponShare = 0.38,
		booster = false,
		minRank = 8,
		logic = "sensor",
	},
}
BotBuilds.Archetypes = ARCHETYPES

-- The three one-tap starters use only rank-1 blocks.
BotBuilds.Starters = {
	{ id = "Scrapper", blurb = "Fast brawler, 4 Pulse Blasters", budget = 76 },
	{ id = "Longshot", blurb = "Sniper, 2 Rail Lances", budget = 80 },
	{ id = "Bruiser", blurb = "Tough tank, thick frame", budget = 86 },
}

function BotBuilds.starter(id: string, cpuOf: (string) -> number): Blueprint
	if id == "Longshot" then
		return BotBuilds.generate({
			name = "Longshot",
			budget = 80,
			weapon = "rail",
			drive = "leg",
			armor = "frame",
			weaponShare = 0.36,
			booster = false,
		}, cpuOf)
	elseif id == "Bruiser" then
		return BotBuilds.generate({
			name = "Bruiser",
			budget = 86,
			weapon = "blaster",
			drive = "leg",
			armor = "frame",
			weaponShare = 0.2,
			booster = false,
		}, cpuOf)
	end
	return BotBuilds.generate({
		name = "Scrapper",
		budget = 76,
		weapon = "blaster",
		drive = "leg",
		armor = "frame",
		weaponShare = 0.45,
		booster = false,
	}, cpuOf)
end

-- A random sensible build for a CPU tier, restricted to archetypes the rank allows.
function BotBuilds.forTier(budget: number, rank: number, rng: () -> number, cpuOf: (string) -> number): Blueprint
	local pool: { Archetype } = {}
	for _, a in ARCHETYPES do
		if a.minRank <= rank then
			table.insert(pool, a)
		end
	end
	local a = pool[math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)]
	local b = math.floor(budget * (0.82 + rng() * 0.18))
	return BotBuilds.generate({
		name = a.id,
		budget = b,
		weapon = a.weapon,
		drive = a.drive,
		armor = a.armor,
		weaponShare = a.weaponShare,
		booster = a.booster,
		logic = a.logic,
	}, cpuOf)
end

local FIRST = {
	"Rivet",
	"Cog",
	"Sprocket",
	"Bolt",
	"Gasket",
	"Torque",
	"Ferro",
	"Piston",
	"Static",
	"Weld",
	"Flux",
	"Ratchet",
}
local LAST = { "Queen", "Jack", "Wren", "Moth", "Fox", "Brute", "Kid", "Hound", "Vex", "Nova", "Mako", "Pike" }
local MECH = { "Grinder", "Wrecker", "Howler", "Needle", "Anvil", "Crowbar", "Lantern", "Hornet", "Mule", "Sledge" }

function BotBuilds.pilotName(rng: () -> number): string
	local a = FIRST[math.floor(rng() * #FIRST) + 1] or FIRST[1]
	local b = LAST[math.floor(rng() * #LAST) + 1] or LAST[1]
	-- A character, never something that reads like a real account.
	return `{a} {b}`
end

function BotBuilds.mechName(rng: () -> number): string
	return MECH[math.floor(rng() * #MECH) + 1] or MECH[1]
end

return BotBuilds
