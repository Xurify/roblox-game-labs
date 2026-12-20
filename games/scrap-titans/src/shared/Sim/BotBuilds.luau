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

	local halfW = if budget < 130 then 1 else 2
	local halfL = if budget < 110 then 2 elseif budget < 260 then 3 else 4

	-- Chassis layer.
	add(0, 1, 0, "cockpit")
	for x = -halfW, halfW do
		for z = -halfL, halfL do
			add(x, 0, z, "frame")
		end
	end
	-- Propulsion on the flanks, front and back first.
	local driveZ = { -halfL, halfL }
	if halfL >= 3 then
		table.insert(driveZ, 0)
	end
	if halfL >= 4 then
		table.insert(driveZ, -2)
		table.insert(driveZ, 2)
	end
	for _, z in driveZ do
		addPair(halfW + 1, 0, z, spec.drive)
	end
	-- Weapons: front corners first, then inward and backward.
	local weaponBudget = budget * spec.weaponShare
	local weaponCost = cpuOf(spec.weapon)
	local wanted = math.clamp(math.floor(weaponBudget / weaponCost + 0.001), 1, 8)
	local slots = {}
	for z = -halfL, halfL do
		for x = halfW, 0, -1 do
			table.insert(slots, { x = x, z = z })
		end
	end
	local placed = 0
	for _, s in slots do
		if placed >= wanted then
			break
		end
		if s.x == 0 then
			if wanted - placed == 1 and add(0, 1, s.z, spec.weapon) then
				placed += 1
			end
		elseif wanted - placed >= 2 and addPair(s.x, 1, s.z, spec.weapon) then
			placed += 2
		end
	end
	if placed == 0 then
		add(0, 1, -halfL, spec.weapon)
	end
	if spec.booster then
		addPair(1, 1, halfL, "booster")
	end
	if spec.logic then
		add(0, 2, 0, spec.logic)
	end
	-- Armor shell: layer 1 around the core, then a roof on layer 2.
	for _, y in { 1, 2 } do
		for z = -halfL, halfL do
			for x = 0, halfW do
				if y == 1 or used[k(x, 1, z)] then
					addPair(x, y, z, spec.armor)
				end
			end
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
		drive = "wheel",
		armor = "frame",
		weaponShare = 0.45,
		booster = false,
		minRank = 1,
	},
	{
		id = "Longshot",
		weapon = "rail",
		drive = "wheel",
		armor = "frame",
		weaponShare = 0.42,
		booster = false,
		minRank = 1,
	},
	{
		id = "Bulwark",
		weapon = "blaster",
		drive = "wheel",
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
		drive = "tread",
		armor = "bulwark",
		weaponShare = 0.34,
		booster = true,
		minRank = 6,
	},
	{
		id = "Stormcoil",
		weapon = "arc",
		drive = "wheel",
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
			drive = "wheel",
			armor = "frame",
			weaponShare = 0.36,
			booster = false,
		}, cpuOf)
	elseif id == "Bruiser" then
		return BotBuilds.generate({
			name = "Bruiser",
			budget = 86,
			weapon = "blaster",
			drive = "wheel",
			armor = "frame",
			weaponShare = 0.2,
			booster = false,
		}, cpuOf)
	end
	return BotBuilds.generate({
		name = "Scrapper",
		budget = 76,
		weapon = "blaster",
		drive = "wheel",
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
	return `{a}{b}{math.floor(rng() * 90) + 10}`
end

function BotBuilds.mechName(rng: () -> number): string
	return MECH[math.floor(rng() * #MECH) + 1] or MECH[1]
end

return BotBuilds
