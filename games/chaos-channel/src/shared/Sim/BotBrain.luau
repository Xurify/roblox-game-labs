--!strict
-- Contestant AI. Pure: the server feeds it a snapshot, it returns an intent.
-- The same brain drives server bots and the Lune MatchSim, so the signature spec
-- measures the behaviour players actually see.

export type BrainCfg = {
	encounterRange: number,
	meleeRange: number,
	bowRange: number,
	huntAfter: number,
	lootPhase: number,
	recipes: { [string]: { wood: number, scrap: number } },
}

export type Me = {
	id: number,
	x: number,
	z: number,
	hp: number,
	maxHp: number,
	faction: number,
	aggression: number, -- 0..1
	sinceEncounter: number,
	sinceDamaged: number,
	wood: number,
	scrap: number,
	medkits: number,
	traps: number,
	hasBow: boolean,
	sharpAxe: boolean,
	role: string, -- "bot" | "costar" | "stagehand"
	allyId: number?, -- costar: the rookie it escorts; stagehand: the rookie it seeks out
	rookie: boolean?, -- only a rookie may target its Stagehand
}

-- soft = a rookie's Stagehand: other bots leave it alone
export type Other = { id: number, x: number, z: number, hp: number, faction: number, soft: boolean? }
export type Point = { x: number, z: number }

export type World = {
	t: number,
	cx: number,
	cz: number,
	zoneRadius: number,
	others: { Other },
	chests: { Point },
	supply: Point?,
	wanderSeed: number,
}

export type Intent = {
	mode: string,
	moveX: number?,
	moveZ: number?,
	targetId: number?,
	attack: string?, -- "melee" | "bow"
	craft: string?,
	medkit: boolean,
	trap: boolean,
}

local BotBrain = {}

function BotBrain.makeCfg(config: any): BrainCfg
	return {
		encounterRange = config.Match.EncounterRange,
		meleeRange = config.Combat.Axe.range,
		bowRange = 60,
		huntAfter = config.Bots.HuntAfterSeconds,
		lootPhase = config.Bots.LootPhaseSeconds,
		recipes = config.Recipes,
	}
end

local function dist(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = ax - bx, az - bz
	return math.sqrt(dx * dx + dz * dz)
end

local function canCraft(cfg: BrainCfg, me: Me, recipe: string): boolean
	local r = cfg.recipes[recipe]
	return r ~= nil and me.wood >= r.wood and me.scrap >= r.scrap
end

function BotBrain.chooseCraft(cfg: BrainCfg, me: Me): string?
	if not me.hasBow and canCraft(cfg, me, "Bow") then
		return "Bow"
	end
	if not me.sharpAxe and canCraft(cfg, me, "SharpAxe") then
		return "SharpAxe"
	end
	if me.medkits < 1 and canCraft(cfg, me, "Medkit") then
		return "Medkit"
	end
	if me.traps < 1 and me.scrap >= 4 and canCraft(cfg, me, "Trap") then
		return "Trap"
	end
	return nil
end

local function clampToZone(world: World, x: number, z: number, margin: number): (number, number)
	local dx, dz = x - world.cx, z - world.cz
	local d = math.sqrt(dx * dx + dz * dz)
	local limit = math.max(world.zoneRadius - margin, 2)
	if d > limit then
		return world.cx + dx / d * limit, world.cz + dz / d * limit
	end
	return x, z
end

function BotBrain.decide(cfg: BrainCfg, me: Me, world: World): Intent
	local intent: Intent = { mode = "idle", medkit = false, trap = false }
	intent.craft = BotBrain.chooseCraft(cfg, me)
	local hpFrac = me.hp / math.max(me.maxHp, 1)
	if hpFrac < 0.5 and me.medkits > 0 then
		intent.medkit = true
	end

	-- nearest enemy and ally
	local enemy: Other? = nil
	local enemyDist = math.huge
	local ally: Other? = nil
	local mark: Other? = nil
	for _, o in world.others do
		if me.role == "stagehand" and o.id == me.allyId then
			mark = o
		end
		if o.soft and not me.rookie then
			continue
		end
		if o.faction ~= me.faction then
			local d = dist(me.x, me.z, o.x, o.z)
			if d < enemyDist then
				enemy, enemyDist = o, d
			end
		elseif me.allyId ~= nil and o.id == me.allyId then
			ally = o
		end
	end

	local fromCenter = dist(me.x, me.z, world.cx, world.cz)
	local outside = fromCenter > world.zoneRadius - 6

	local function goTo(mode: string, x: number, z: number)
		local cx, cz = clampToZone(world, x, z, 5)
		intent.mode, intent.moveX, intent.moveZ = mode, cx, cz
	end

	-- 1. Stagehands (rookie fodder) amble around and swing back weakly.
	if me.role == "stagehand" then
		-- a newcomer gets the first swing: no bonks back until the show has settled or they start it
		if enemy and enemyDist <= cfg.meleeRange and (world.t > 16 or me.sinceDamaged < 2) then
			intent.attack = "melee"
			intent.targetId = enemy.id
		end
		-- walk up to the rookie so their first fight happens in the opening minute
		if mark and dist(me.x, me.z, mark.x, mark.z) > 6 then
			goTo("seek", mark.x, mark.z)
			return intent
		end
		local ang = (world.wanderSeed + world.t * 0.07) % (math.pi * 2)
		goTo(
			"wander",
			world.cx + math.cos(ang) * world.zoneRadius * 0.4,
			world.cz + math.sin(ang) * world.zoneRadius * 0.4
		)
		if outside then
			goTo("zone", world.cx, world.cz)
		end
		return intent
	end

	-- 2. Zone safety beats everything except an enemy in swing range.
	if outside and not (enemy and enemyDist <= cfg.meleeRange) then
		goTo("zone", world.cx, world.cz)
		if enemy and me.hasBow and enemyDist <= cfg.bowRange then
			intent.attack, intent.targetId = "bow", enemy.id
		end
		return intent
	end

	-- early in the episode bots skirmish and peel off; late they commit
	local caution = math.clamp(1 - (world.t - 60) / 240, 0, 1)
	local fleeAt = 0.25 + (1 - me.aggression) * 0.25 + caution * 0.3
	-- 3. Engaged: fight or flee
	if enemy and enemyDist <= cfg.encounterRange then
		local fleeing = hpFrac < fleeAt and enemy.hp > me.hp * 0.8
		if fleeing then
			local dx, dz = me.x - enemy.x, me.z - enemy.z
			local d = math.max(enemyDist, 0.1)
			goTo("flee", me.x + dx / d * 30, me.z + dz / d * 30)
			intent.trap = me.traps > 0
			if me.hasBow and enemyDist > 10 then
				intent.attack, intent.targetId = "bow", enemy.id
			end
			return intent
		end
		intent.targetId = enemy.id
		-- Stand-off: circle at bow range until committed (aggressive bots commit sooner,
		-- everyone commits once hit, when clearly ahead, or late in the episode)
		local commitAt = 30 + (1 - me.aggression) * 380
		local committed = world.t >= commitAt or me.sinceDamaged < 3 or me.hp > enemy.hp + 35 or enemy.soft == true
		if not committed then
			local dx, dz = me.x - enemy.x, me.z - enemy.z
			local d = math.max(enemyDist, 0.1)
			local side = if me.id % 2 == 0 then 1 else -1
			local hold = 26
			goTo(
				"standoff",
				enemy.x + dx / d * hold + (-dz / d) * 8 * side,
				enemy.z + dz / d * hold + (dx / d) * 8 * side
			)
			if me.hasBow and enemyDist <= cfg.bowRange then
				intent.attack = "bow"
			end
			return intent
		end
		if enemyDist <= cfg.meleeRange - 1 then
			intent.attack = "melee"
			goTo("fight", enemy.x, enemy.z)
		elseif me.hasBow and enemyDist <= cfg.bowRange and enemyDist > 12 then
			intent.attack = "bow"
			-- strafe: hold range instead of charging in
			local dx, dz = enemy.x - me.x, enemy.z - me.z
			local d = math.max(enemyDist, 0.1)
			local side = if me.id % 2 == 0 then 1 else -1
			goTo("fight", me.x + (-dz / d) * 6 * side + dx / d * 4, me.z + (dx / d) * 6 * side + dz / d * 4)
		else
			goTo("fight", enemy.x, enemy.z)
		end
		return intent
	end

	-- 4. Co-stars stick with their rookie
	if ally and me.role == "costar" then
		local d = dist(me.x, me.z, ally.x, ally.z)
		if d > 14 then
			goTo("escort", ally.x, ally.z)
			return intent
		end
	end

	-- 5. Supply drops are magnets
	if world.supply then
		local s = world.supply
		if dist(me.x, me.z, s.x, s.z) < 160 then
			goTo("supply", s.x, s.z)
			return intent
		end
	end

	-- 6. Hunt drive: never stay cold for long
	if enemy and me.sinceEncounter >= cfg.huntAfter then
		goTo("hunt", enemy.x, enemy.z)
		intent.targetId = enemy.id
		return intent
	end

	-- 7. Loot: early, or when a chest is close
	local chest: Point? = nil
	local chestDist = math.huge
	for _, c in world.chests do
		local d = dist(me.x, me.z, c.x, c.z)
		if d < chestDist then
			chest, chestDist = c, d
		end
	end
	if chest and (world.t < cfg.lootPhase or chestDist < 45) then
		goTo("loot", chest.x, chest.z)
		return intent
	end

	-- 8. Drift toward the nearest enemy's tracks
	if enemy then
		goTo("track", enemy.x, enemy.z)
		intent.targetId = enemy.id
		return intent
	end
	goTo("idle", world.cx, world.cz)
	return intent
end

return BotBrain
