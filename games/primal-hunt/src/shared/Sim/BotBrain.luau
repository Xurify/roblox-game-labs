--!strict
-- Bot decisions for monsters and hunters. Pure: the caller builds a view of the world
-- (live server from instances, Lune sim from tables) and executes the returned intent.

export type V2 = { x: number, z: number }

export type Seen = { id: string, pos: V2, state: string, hpRatio: number, role: string, you: boolean? }

export type Food = { id: string, pos: V2, carcass: boolean, kind: string }

export type MonsterView = {
	now: number,
	pos: V2,
	stage: number,
	hpRatio: number,
	armorRatio: number,
	canEvolve: boolean,
	ready: { [string]: boolean },
	trapped: boolean,
	trapCenter: V2?,
	hunters: { Seen },
	food: { Food },
	hotspot: V2,
	beacon: V2,
	beaconAlive: boolean,
	rookie: boolean,
	pack: V2?, -- where the hunters are, known only in protected hunts
	bounds: number,
	wander: V2,
}

export type MonsterIntel = {
	pos: V2?,
	seenAgo: number,
	stage: number,
	hpRatio: number,
	trapped: boolean,
	staggered: boolean,
	evolving: boolean,
	burrowed: boolean,
	crystals: boolean,
	id: string,
}

export type HunterView = {
	now: number,
	id: string,
	role: string,
	pos: V2,
	hpRatio: number,
	ready: { [string]: boolean },
	allies: { Seen },
	monster: MonsterIntel?,
	wildlife: { Food },
	hotspot: V2,
	beacon: V2,
	beaconThreatened: boolean,
	memory: number,
}

export type Intent = {
	move: V2?,
	target: string?,
	ability: string?,
	abilityAt: V2?,
	abilityTarget: string?,
	eat: string?,
	evolve: boolean?,
	stealth: boolean?,
	aimCrystal: boolean?,
	revive: string?,
}

local BotBrain = {}

local function dist(a: V2, b: V2): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end
BotBrain.dist = dist

local function clampToBounds(p: V2, bounds: number): V2
	return { x = math.clamp(p.x, -bounds, bounds), z = math.clamp(p.z, -bounds, bounds) }
end

local function upHunters(list: { Seen }): { Seen }
	local out = {}
	for _, h in list do
		if h.state == "up" then
			table.insert(out, h)
		end
	end
	return out
end

local function nearestOf<T>(pos: V2, list: { T }, getPos: (T) -> V2): (T?, number)
	local best: T? = nil
	local bd = math.huge
	for _, item in list do
		local d = dist(pos, getPos(item))
		if d < bd then
			best, bd = item, d
		end
	end
	return best, bd
end

local function seenPos(s: Seen): V2
	return s.pos
end
local function foodPos(f: Food): V2
	return f.pos
end

-- Where to run: away from the hunters' centroid, sliding along walls, biased toward food.
local function fleePoint(v: MonsterView, threats: { Seen }): V2
	local cx, cz = 0, 0
	for _, h in threats do
		cx += h.pos.x
		cz += h.pos.z
	end
	cx /= #threats
	cz /= #threats
	local dx, dz = v.pos.x - cx, v.pos.z - cz
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 0.01 then
		dx, dz, len = 1, 0, 1
	end
	dx, dz = dx / len, dz / len
	local target = { x = v.pos.x + dx * 70, z = v.pos.z + dz * 70 }
	local margin = v.bounds - 15
	if math.abs(target.x) > margin or math.abs(target.z) > margin then
		-- slide along the wall: rotate 90 degrees toward the open side
		local rx, rz = -dz, dx
		if (v.pos.x + rx * 50) ^ 2 + (v.pos.z + rz * 50) ^ 2 > (v.pos.x - rx * 50) ^ 2 + (v.pos.z - rz * 50) ^ 2 then
			rx, rz = -rx, -rz
		end
		target = { x = v.pos.x + rx * 70, z = v.pos.z + rz * 70 }
	end
	return clampToBounds(target, margin)
end

function BotBrain.monster(cfg: any, v: MonsterView): Intent
	local it: Intent = {}
	local up = upHunters(v.hunters)
	local nearest, nd = nearestOf(v.pos, up, seenPos)
	local close = 0
	for _, h in up do
		if dist(v.pos, h.pos) < 45 then
			close += 1
		end
	end

	-- New hunters should see it happen, so a protected hunt lets the beast cocoon right in front of them.
	if
		v.canEvolve
		and (nearest == nil or nd > (if v.rookie then (if v.hpRatio < 0.35 then 0 else 14) else 60))
		and (v.rookie or not v.trapped)
	then
		it.evolve = true
		return it
	end

	-- In a protected hunt the young beast has a rhythm the eye can learn: it charges the pack,
	-- breaks off, circles just out of reach, then charges again.
	local young = v.rookie and v.stage == 1
	local bold = young and v.now % 24 < 13 and v.hpRatio > 0.3

	local engage = false
	if nearest ~= nil then
		if v.trapped then
			-- an early-stage beast caught in the dome kites and burrows once its armor breaks
			engage = v.stage >= 2 or v.armorRatio > 0.25 or nd < 12
		elseif bold then
			engage = nd < 110
		elseif v.stage == 1 then
			engage = nd < 40 and close <= 1 and v.armorRatio > 0.5 and not v.rookie
		elseif v.stage == 2 then
			local armorGate = if v.rookie then 0.6 else 0.3
			engage = nd < 55 and v.armorRatio > armorGate and v.hpRatio > 0.4
		else
			engage = nd < 40 or (#up <= 2 and nd < 90)
		end
	end

	if engage and nearest ~= nil then
		-- focus the weakest nearby hunter, healers first
		local target: Seen = nearest
		local bestScore = math.huge
		for _, h in up do
			local d = dist(v.pos, h.pos)
			if d < 35 then
				local score = h.hpRatio * 40 + d + (if h.role == "Mender" then -15 else 0)
				if score < bestScore then
					target, bestScore = h, score
				end
			end
		end
		local td = dist(v.pos, target.pos)
		it.target = target.id
		it.move = target.pos
		-- It would rather leap at a person: that is the hunter who can answer it. In a first
		-- hunt it leaps at nobody else.
		local prey: Seen? = if td > 14 and td < 46 and not v.rookie then target else nil
		for _, h in up do
			local d = dist(v.pos, h.pos)
			if h.you and d > 9 and d < 46 then
				prey = h
			end
		end
		if v.ready.Pounce and prey ~= nil then
			it.ability = "Pounce"
			it.abilityAt = prey.pos
			it.abilityTarget = prey.id
		elseif v.ready.Breath and td < 24 then
			local inCone = 0
			for _, h in up do
				if dist(v.pos, h.pos) < 26 then
					inCone += 1
				end
			end
			if inCone >= 2 or v.stage >= 3 or (v.trapped and inCone >= 1) then
				it.ability = "Breath"
				it.abilityAt = target.pos
			end
		end
		return it
	end

	local fleeRange = if v.stage == 1 then 75 else 60
	if nearest ~= nil and nd < fleeRange and v.stage < 3 then
		local threats = {}
		for _, h in up do
			if dist(v.pos, h.pos) < 80 then
				table.insert(threats, h)
			end
		end
		if young and v.pack ~= nil then
			local dx, dz = v.pos.x - v.pack.x, v.pos.z - v.pack.z
			local a = math.atan2(dz, dx) + 0.8
			it.move = clampToBounds({ x = v.pack.x + math.cos(a) * 58, z = v.pack.z + math.sin(a) * 58 }, v.bounds - 15)
			return it
		end
		if v.ready.Stealth then
			it.stealth = true
		end
		if v.ready.Burrow and nd < 24 then
			it.ability = "Burrow"
		end
		it.move = fleePoint(v, threats)
		return it
	end

	if v.stage >= 3 and v.beaconAlive then
		it.move = v.beacon
		it.target = "beacon"
		return it
	end

	-- feed: carcass first, then hunt the nearest wildlife, else head for the active hotspot
	local carcasses: { Food }, live: { Food } = {}, {}
	for _, f in v.food do
		if f.carcass then
			table.insert(carcasses, f)
		else
			table.insert(live, f)
		end
	end
	local c, cd = nearestOf(v.pos, carcasses, foodPos)
	if c ~= nil and cd < 60 then
		it.move = c.pos
		if cd <= cfg.Monster.EatRange then
			it.eat = c.id
		end
		return it
	end
	-- In a protected hunt the beast grazes close to the pack instead of vanishing across the valley.
	local w = nearestOf(v.pos, live, foodPos)
	if v.rookie and v.pack ~= nil then
		local best = math.huge
		for _, f in live do
			local score = dist(v.pos, f.pos) + 2 * math.max(0, dist(f.pos, v.pack) - 85)
			if score < best then
				w, best = f, score
			end
		end
	end
	if w ~= nil then
		it.move = w.pos
		it.target = w.id
		return it
	end
	if dist(v.pos, v.hotspot) > 20 then
		it.move = v.hotspot
	else
		it.move = v.wander
	end
	return it
end

local DESIRED: { [string]: number } = { Snarer = 22, Mender = 38, Warden = 36, Striker = 24 }

function BotBrain.hunter(cfg: any, v: HunterView, aimRoll: number): Intent
	local it: Intent = {}
	local m = v.monster
	local role = cfg.Roles[v.role]

	-- revive the nearest downed ally when the monster is not standing on them
	local downedAlly, dd = nil :: Seen?, math.huge
	for _, a in v.allies do
		if a.state == "downed" then
			local d = dist(v.pos, a.pos)
			if d < dd then
				downedAlly, dd = a, d
			end
		end
	end
	if downedAlly ~= nil and dd < 80 then
		local monsterOnIt = m ~= nil and m.pos ~= nil and m.seenAgo < 3 and dist(m.pos, downedAlly.pos) < 14
		if not monsterOnIt or (m ~= nil and m.trapped) then
			it.move = downedAlly.pos
			if dd <= cfg.Match.ReviveRange then
				it.revive = downedAlly.id
			end
		end
	end

	-- squad heal is always worth checking
	if v.role == "Mender" and v.ready.Heal then
		local hurt = v.hpRatio < 0.65
		for _, a in v.allies do
			if a.state == "up" and a.hpRatio < 0.65 and dist(v.pos, a.pos) < role.Abilities.Heal.Radius then
				hurt = true
			end
		end
		if hurt then
			it.ability = "Heal"
		end
	end

	if m ~= nil and m.pos ~= nil and m.seenAgo <= 2 then
		local mp = m.pos :: V2
		local d = dist(v.pos, mp)
		local desired = DESIRED[v.role] or 30
		if it.revive == nil and it.move == nil then
			if d > desired + 8 then
				it.move = mp
			elseif d < desired - 10 then
				local dx, dz = v.pos.x - mp.x, v.pos.z - mp.z
				local len = math.max(0.01, math.sqrt(dx * dx + dz * dz))
				it.move = { x = v.pos.x + dx / len * 20, z = v.pos.z + dz / len * 20 }
			else
				-- strafe around the monster
				local dx, dz = v.pos.x - mp.x, v.pos.z - mp.z
				it.move = { x = mp.x - dz * 0.5 + dx * 0.9, z = mp.z + dx * 0.5 + dz * 0.9 }
			end
		end
		if d <= role.Range and not m.burrowed then
			it.target = m.id
			it.aimCrystal = m.crystals and aimRoll < cfg.Weakpoints.BotAimChance
		end
		if it.ability == nil then
			if v.role == "Snarer" and v.ready.Dome and d < 30 and not m.trapped then
				it.ability = "Dome"
				it.abilityAt = mp
			elseif v.role == "Warden" then
				if v.ready.Orbital and d < 75 and (m.trapped or m.staggered or m.evolving) then
					it.ability = "Orbital"
					it.abilityAt = mp
				elseif v.ready.Shield then
					local best, bd = nil :: Seen?, math.huge
					for _, a in v.allies do
						if a.state == "up" and a.hpRatio < 0.7 then
							local ad = dist(a.pos, mp)
							if ad < bd then
								best, bd = a, ad
							end
						end
					end
					if best ~= nil and bd < 30 then
						it.ability = "Shield"
						it.abilityTarget = best.id
					elseif v.hpRatio < 0.7 and d < 30 then
						it.ability = "Shield"
						it.abilityTarget = v.id
					end
				end
			elseif v.role == "Striker" and v.ready.Guard and v.hpRatio < 0.5 and d < 25 then
				it.ability = "Guard"
			end
		end
		return it
	end

	if it.move ~= nil then
		return it
	end

	if v.beaconThreatened then
		it.move = v.beacon
	elseif m ~= nil and m.pos ~= nil and m.seenAgo <= v.memory then
		it.move = m.pos
	else
		it.move = v.hotspot
		-- deny food: shoot wildlife near the hotspot while tracking
		local w, wd = nearestOf(v.pos, v.wildlife, foodPos)
		if w ~= nil and wd < 35 and not w.carcass then
			it.target = w.id
		end
	end

	-- squad cohesion: drift toward allies when strung out
	local cx, cz, n = 0, 0, 0
	for _, a in v.allies do
		if a.state == "up" then
			cx += a.pos.x
			cz += a.pos.z
			n += 1
		end
	end
	if n > 0 and it.move ~= nil then
		cx /= n
		cz /= n
		local mv = it.move :: V2
		if dist(v.pos, { x = cx, z = cz }) > 45 then
			it.move = { x = (mv.x + cx) / 2, z = (mv.z + cz) / 2 }
		end
	end
	return it
end

return BotBrain
