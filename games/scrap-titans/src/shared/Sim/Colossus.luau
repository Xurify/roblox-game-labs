--!strict
-- The Colossus raid boss: a ~300-block walker whose limbs hang off single
-- joint blocks, plus its attack pattern. Pure: rng injected.

export type Block = { x: number, y: number, z: number, id: string, mut: string?, paint: string? }

export type Attack = {
	kind: string, -- "stomp" | "barrage" | "beam"
	windup: number, -- telegraph seconds
	radius: number,
	damage: number,
	count: number,
}

local Colossus = {}

-- Builds the boss. Joints are the only link between torso and each limb.
function Colossus.blueprint(): { Block }
	local blocks: { Block } = {}
	local used: { [string]: boolean } = {}
	local function add(x: number, y: number, z: number, id: string)
		local k = x .. "," .. y .. "," .. z
		if not used[k] then
			used[k] = true
			table.insert(blocks, { x = x, y = y, z = z, id = id })
		end
	end
	-- Torso: 7 wide, 5 tall, 3 deep, raised on legs. Core sits inside.
	for x = -3, 3 do
		for y = 6, 10 do
			for z = -1, 1 do
				add(x, y, z, if x == 0 and y == 8 and z == 0 then "boss_core" else "boss_armor")
			end
		end
	end
	-- Head with a cannon "eye".
	for x = -1, 1 do
		for y = 11, 12 do
			for z = -1, 1 do
				add(x, y, z, "boss_armor")
			end
		end
	end
	add(0, 12, -2, "boss_cannon")
	add(0, 11, -2, "boss_armor")
	-- Arms: joint at the shoulder, then a 2x2 limb running down with a cannon fist.
	for _, side in { -1, 1 } do
		local jx = side * 4
		add(jx, 9, 0, "boss_joint")
		for y = 3, 10 do
			for dx = 0, 1 do
				for z = 0, 1 do
					local x = jx + side * (1 + dx)
					add(x, y, z, if y <= 4 and z == 0 then "boss_cannon" else "boss_armor")
				end
			end
		end
	end
	-- Legs: hip joint under the torso, then a pillar down to the ground.
	for _, side in { -1, 1 } do
		local lx = side * 2
		add(lx, 5, 0, "boss_joint")
		for y = 0, 4 do
			for dx = -1, 0 do
				for z = -1, 1 do
					add(lx + dx * side, y, z, "boss_armor")
				end
			end
		end
	end
	-- Back fins (extra shed-able plating hanging off a joint).
	add(0, 9, 2, "boss_joint")
	for x = -2, 2 do
		for y = 8, 12 do
			add(x, y, 3, "boss_armor")
		end
	end
	return blocks
end

-- Next attack. Phase 2 (core exposed) adds the sweeping beam.
function Colossus.nextAttack(phase: number, cannons: number, rng: () -> number): Attack
	local r = rng()
	if phase >= 2 and r < 0.35 then
		return { kind = "beam", windup = 1.6, radius = 6, damage = 160, count = 1 }
	elseif cannons > 0 and r < 0.7 then
		return { kind = "barrage", windup = 1.4, radius = 10, damage = 90, count = math.clamp(cannons, 2, 7) }
	end
	return { kind = "stomp", windup = 1.3, radius = 26, damage = 120, count = 1 }
end

function Colossus.phase(count: number, initial: number, exposedFraction: number): number
	if count <= initial * exposedFraction then
		return 2
	end
	return 1
end

-- Seconds between attacks: the boss gets angrier as it loses mass.
function Colossus.cadence(count: number, initial: number): number
	return 3 + 3 * math.clamp(count / initial, 0, 1)
end

return Colossus
