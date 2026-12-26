--!strict
-- The hunt as a steppable state machine on the arena's ground plane (arena-local x/z).
-- MatchSim.run drives it bot-vs-bot at 1 s steps for the signature spec; the live server
-- drives it at 0.1 s steps, writes player positions in and reads bot positions and events out.
-- Any actor can be "controlled": its position comes from outside and its intent from an
-- Input the server fills from validated client requests. No Roblox globals.

export type V2 = { x: number, z: number }

export type Options = {
	seed: number,
	mode: string?, -- "standard" | "chaos"
	bloodMoon: boolean?,
	species: string?,
	species2: string?, -- Chaos Mode second monster
	rookie: boolean?,
	trace: boolean?,
	traceRole: string?,
	live: boolean?, -- collect FX events in S.out
	extraWildlife: number?,
	monsterSpawn: number?,
	mutation: string?,
	scar: string?, -- a named beast comes back with this zone still open
}

export type Event = { at: number, kind: string }

-- FX / announcement event for the live server.
export type Out = {
	kind: string,
	id: string?,
	by: string?,
	pos: V2?,
	value: number?,
	text: string?,
}

export type Input = {
	target: string?, -- hunter: monster or wildlife id being fired at
	aimCrystal: boolean?,
	attack: boolean?, -- monster: claw whatever is in reach
	ability: string?, -- one-shot
	abilityAt: V2?,
	abilityTarget: string?,
	eat: boolean?, -- one-shot
	evolve: boolean?, -- one-shot
	stealth: boolean?, -- one-shot
}

export type Hunter = {
	f: any,
	pos: V2,
	cds: { [string]: number },
	revive: { [string]: number },
	controlled: boolean,
	input: Input,
	hits: { [string]: number }, -- damage dealt to beasts, by where it landed
	plate: number,
	flesh: number,
	firing: string?, -- what it shot at this step (FX)
}

export type Monster = {
	f: any,
	pos: V2,
	cds: { [string]: number },
	eatingUntil: number,
	eatingId: string?,
	burrowUntil: number,
	domeCenter: V2?,
	domeRadius: number,
	wander: V2,
	wanderAt: number,
	controlled: boolean,
	input: Input,
	clawing: string?,
	face: V2,
	lastPos: V2,
	scar: string?,
	spot: number,
	roarUntil: number,
	coil: { at: V2, leapAt: number }?, -- gathering itself for a leap at this spot
}

export type Wild = {
	id: string,
	kind: string,
	pos: V2,
	home: V2,
	hp: number,
	alive: boolean,
	carcassUntil: number,
	respawnAt: number,
	angryAt: string?,
	angryUntil: number,
}

export type Deps = { Config: any, Combat: any, BotBrain: any, Rng: any, Quarry: any? }

export type State = {
	cfg: any,
	Combat: any,
	Brain: any,
	Quarry: any?,
	rng: any,
	opts: Options,
	now: number,
	bounds: number,
	chaos: boolean,
	bloodMoon: boolean,
	rookie: boolean,
	hunters: { Hunter },
	monsters: { Monster },
	wild: { Wild },
	wid: number,
	hotspot: number,
	nextRotate: number,
	beaconHp: number,
	beaconHitAt: number,
	intel: { [string]: { pos: V2, seenAt: number } },
	orbitals: { { pos: V2, at: number } },
	firstContact: number?,
	firstBloodBy: string?,
	stageReached: number,
	winner: string?,
	reason: string?,
	events: { Event },
	out: { Out },
	playerIdx: number,
	bestDrop: V2,
}

local Engine = {}

local function dist(a: V2, b: V2): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end
Engine.dist = dist

local function moveToward(p: V2, target: V2, step: number, stopAt: number): V2
	local d = dist(p, target)
	if d <= stopAt or d < 0.001 then
		return p
	end
	local s = math.min(step, d - stopAt)
	return { x = p.x + (target.x - p.x) / d * s, z = p.z + (target.z - p.z) / d * s }
end
Engine.moveToward = moveToward

local function clamp(p: V2, b: number): V2
	return { x = math.clamp(p.x, -b, b), z = math.clamp(p.z, -b, b) }
end

-- The first Feeding Hotspot best splits the distance between monster spawn and hunter drop.
function Engine.pickHotspot(hotspots: { V2 }, monsterPos: V2, hunterPos: V2): number
	local best, bestScore = 1, math.huge
	for i, h in hotspots do
		local score = math.max(dist(h, monsterPos), dist(h, hunterPos) * 1.15)
		if score < bestScore then
			best, bestScore = i, score
		end
	end
	return best
end

-- Later hotspots rotate to the one with the most living wildlife.
function Engine.rotateHotspot(hotspots: { V2 }, food: { V2 }, current: number): number
	local best, bestCount = current, -1
	for i, h in hotspots do
		if i ~= current then
			local n = 0
			for _, f in food do
				if dist(f, h) < 40 then
					n += 1
				end
			end
			if n > bestCount then
				best, bestCount = i, n
			end
		end
	end
	return best
end

local function emit(S: State, o: Out)
	if S.opts.live then
		table.insert(S.out, o)
	end
end

local function log(S: State, kind: string)
	if S.opts.trace then
		table.insert(S.events, { at = S.now, kind = kind })
	end
end

local function newWild(S: State, kind: string, home: V2): Wild
	S.wid += 1
	local p = { x = home.x + S.rng.range(-15, 15), z = home.z + S.rng.range(-15, 15) }
	return {
		id = "W" .. S.wid,
		kind = kind,
		pos = p,
		home = home,
		hp = S.cfg.Wildlife.Kinds[kind].Hp,
		alive = true,
		carcassUntil = -1,
		respawnAt = -1,
		angryAt = nil,
		angryUntil = -1,
	}
end

local function emptyInput(): Input
	return {}
end

function Engine.new(deps: Deps, opts: Options): State
	local cfg = deps.Config
	local Combat = deps.Combat
	local rng = deps.Rng.new(opts.seed)
	local A = cfg.Arena
	local chaos = opts.mode == "chaos"
	local nHunters = if chaos then 8 else 4
	local nMonsters = if chaos then 2 else 1
	local species = opts.species or "Thornmaw"

	local S: State = {
		cfg = cfg,
		Combat = Combat,
		Brain = deps.BotBrain,
		Quarry = deps.Quarry,
		rng = rng,
		opts = opts,
		now = 0,
		bounds = A.HalfSize,
		chaos = chaos,
		bloodMoon = opts.bloodMoon == true,
		rookie = opts.rookie == true,
		hunters = {},
		monsters = {},
		wild = {},
		wid = 0,
		hotspot = 1,
		nextRotate = cfg.Match.HotspotRotate,
		beaconHp = cfg.Beacon.Hp,
		beaconHitAt = -100,
		intel = {},
		orbitals = {},
		firstContact = nil,
		firstBloodBy = nil,
		stageReached = 1,
		winner = nil,
		reason = nil,
		events = {},
		out = {},
		playerIdx = 4,
		bestDrop = A.HunterDrops[1],
	}

	local mIdx = opts.monsterSpawn or rng.int(1, #A.MonsterSpawns)
	for i = 1, nMonsters do
		local sp = A.MonsterSpawns[((mIdx + (i - 1) * 2 - 1) % #A.MonsterSpawns) + 1]
		local sp2 = if i == 2 and opts.species2 then opts.species2 else species
		table.insert(S.monsters, {
			f = Combat.newMonster(cfg, "M" .. i, sp2, 1, if chaos then cfg.Match.ChaosMonsterPower else 1),
			pos = { x = sp.x, z = sp.z },
			cds = {},
			eatingUntil = -1,
			eatingId = nil,
			burrowUntil = -1,
			domeCenter = nil,
			domeRadius = 0,
			wander = { x = sp.x, z = sp.z },
			wanderAt = 0,
			controlled = false,
			input = emptyInput(),
			clawing = nil,
			face = { x = 0, z = 1 },
			lastPos = { x = sp.x, z = sp.z },
			scar = if i == 1 then opts.scar else nil,
			spot = (mIdx + (i - 1) * 2 - 1) % #A.MonsterSpawns + 1,
			roarUntil = -1,
		})
		if i == 1 and opts.mutation then
			S.monsters[1].f.mutation = opts.mutation
		end
	end
	local bestDrop, bestD = A.HunterDrops[1], -1
	local farthest = if S.rookie then 190 else 360
	for _, d in A.HunterDrops do
		local dd = dist(d, S.monsters[1].pos)
		if dd > bestD and dd < farthest then
			bestDrop, bestD = d, dd
		end
	end
	S.bestDrop = bestDrop
	for i = 1, nHunters do
		local role = cfg.RoleOrder[((i - 1) % 4) + 1]
		local a = (i / nHunters) * math.pi * 2
		table.insert(S.hunters, {
			f = Combat.newHunter(cfg, "H" .. i, role),
			pos = { x = bestDrop.x + math.cos(a) * 6, z = bestDrop.z + math.sin(a) * 6 },
			cds = {},
			revive = {},
			controlled = false,
			input = emptyInput(),
			hits = {},
			plate = 0,
			flesh = 0,
			firing = nil,
		})
	end
	if opts.traceRole then
		for i, h in S.hunters do
			if h.f.role == opts.traceRole then
				S.playerIdx = i
				break
			end
		end
	end

	for kind, count in cfg.Wildlife.Count do
		for i = 1, count do
			table.insert(S.wild, newWild(S, kind, A.Hotspots[((i - 1) % #A.Hotspots) + 1]))
		end
	end
	table.sort(S.wild, function(a: Wild, b: Wild): boolean
		return a.id < b.id
	end)
	if opts.extraWildlife then
		Engine.addWildlife(S, opts.extraWildlife)
	end

	S.hotspot = Engine.pickHotspot(A.Hotspots, S.monsters[1].pos, bestDrop)
	return S
end

-- Stampede: extra herds pour into the arena.
function Engine.addWildlife(S: State, count: number)
	local A = S.cfg.Arena
	for i = 1, count do
		local kind = if i % 4 == 0 then "Bristleboar" else "Mossbuck"
		local w = newWild(S, kind, A.Hotspots[S.rng.int(1, #A.Hotspots)])
		table.insert(S.wild, w)
		emit(S, { kind = "wildSpawn", id = w.id, pos = w.pos, text = kind })
	end
end

function Engine.addHunter(S: State, role: string): Hunter
	local id = "H" .. (#S.hunters + 1)
	while Engine.hunterById(S, id) ~= nil do
		id ..= "b"
	end
	local h: Hunter = {
		f = S.Combat.newHunter(S.cfg, id, role),
		pos = { x = S.bestDrop.x + S.rng.range(-8, 8), z = S.bestDrop.z + S.rng.range(-8, 8) },
		cds = {},
		revive = {},
		controlled = false,
		input = emptyInput(),
		hits = {},
		plate = 0,
		flesh = 0,
		firing = nil,
	}
	-- join next to the squad when anyone is up
	for _, o in S.hunters do
		if o.f.state == "up" then
			h.pos = { x = o.pos.x + S.rng.range(-6, 6), z = o.pos.z + S.rng.range(-6, 6) }
			break
		end
	end
	table.insert(S.hunters, h)
	return h
end

function Engine.removeHunter(S: State, id: string): boolean
	if #S.hunters <= 1 then
		return false
	end
	for i, h in S.hunters do
		if h.f.id == id then
			table.remove(S.hunters, i)
			return true
		end
	end
	return false
end

function Engine.hunterById(S: State, id: string): Hunter?
	for _, h in S.hunters do
		if h.f.id == id then
			return h
		end
	end
	return nil
end

function Engine.monsterById(S: State, id: string): Monster?
	for _, m in S.monsters do
		if m.f.id == id then
			return m
		end
	end
	return nil
end

function Engine.wildById(S: State, id: string): Wild?
	for _, w in S.wild do
		if w.id == id then
			return w
		end
	end
	return nil
end

function Engine.hidden(S: State, m: Monster): boolean
	return S.now < m.burrowUntil or S.now < m.f.stealthUntil
end

function Engine.finish(S: State, winner: string, reason: string)
	if S.winner == nil then
		S.winner, S.reason = winner, reason
	end
end

local function contact(S: State)
	if S.firstContact == nil then
		S.firstContact = S.now
		emit(S, { kind = "contact" })
	end
end

local function damageHunter(S: State, h: Hunter, amount: number, by: string?)
	local r = S.Combat.applyDamage(S.cfg, h.f, amount, S.now, nil)
	if r.dealt > 0 then
		contact(S)
	end
	if r.downed then
		for _, m in S.monsters do
			if by == nil or m.f.id == by then
				m.f.downs += 1
			end
		end
		emit(S, { kind = "downed", id = h.f.id, by = by, pos = h.pos })
	end
end

local function damageMonster(S: State, m: Monster, amount: number, crystal: number?, by: string?): any
	-- A protected hunt always shows the beast grow: young, it can be beaten to its knees but not killed,
	-- and its very first rookie cocoon completes cleanly instead of stalling a high-damage pack.
	local firstRookie = S.rookie and m.f.stage == 1 and not m.controlled
	local floor = if firstRookie then S.cfg.Evo.RookieFloor else nil
	local r = S.Combat.applyDamage(S.cfg, m.f, amount, S.now, crystal, floor, not firstRookie)
	if r.crystalBroken then
		emit(S, { kind = "crystal", id = m.f.id, by = by, pos = m.pos })
	end
	if r.cocoonBroken then
		emit(S, { kind = "cocoonBroken", id = m.f.id, by = by, pos = m.pos })
	end
	if r.killed then
		emit(S, { kind = "monsterDead", id = m.f.id, by = by, pos = m.pos })
	end
	return r
end

-- Remembers where a hunter's damage lands; an open wound on a named beast takes more.
local function wound(S: State, h: Hunter, m: Monster, amount: number, crystal: number?): any
	local Quarry = S.Quarry
	local zone = if Quarry then Quarry.zone(m.face, m.pos, h.pos) else "snout"
	if Quarry and m.scar == zone then
		amount *= Quarry.ScarBonus
	end
	local r = damageMonster(S, m, amount, crystal, h.f.id)
	if r.dealt > 0 then
		h.hits[zone] = (h.hits[zone] or 0) + r.dealt
		h.plate += r.toArmor or 0
		h.flesh += r.toHp or 0
	end
	return r
end

local function killWild(S: State, w: Wild, byHunter: Hunter?)
	local cfg = S.cfg
	w.alive = false
	w.hp = 0
	w.carcassUntil = S.now + cfg.Wildlife.CarcassSeconds
	w.respawnAt = S.now + cfg.Wildlife.RespawnSeconds
	local buff: string? = nil
	if byHunter ~= nil then
		byHunter.f.kills += 1
		if S.rng.chance(cfg.Wildlife.Kinds[w.kind].BuffChance) then
			buff = cfg.BuffOrder[S.rng.int(1, #cfg.BuffOrder)]
			S.Combat.giveBuff(cfg, byHunter.f, buff, S.now)
		end
		if byHunter == S.hunters[S.playerIdx] then
			log(S, "kill")
		end
	end
	emit(S, { kind = "wildKill", id = w.id, by = if byHunter then byHunter.f.id else nil, pos = w.pos, text = buff })
end

local function upkeep(S: State, dt: number)
	local cfg, Combat, rng = S.cfg, S.Combat, S.rng
	local now = S.now
	local upCentroid = { x = 0, z = 0 }
	local upCount = 0
	for _, h in S.hunters do
		local was = h.f.state
		Combat.tick(cfg, h.f, now, dt)
		if was ~= "out" and h.f.state == "out" then
			emit(S, { kind = "out", id = h.f.id, pos = h.pos })
		end
		if h.f.state == "up" then
			upCentroid.x += h.pos.x
			upCentroid.z += h.pos.z
			upCount += 1
		end
	end
	if upCount > 0 then
		upCentroid.x /= upCount
		upCentroid.z /= upCount
	else
		upCentroid = { x = S.bestDrop.x, z = S.bestDrop.z }
	end
	for _, h in S.hunters do
		if h.f.state == "out" and now - h.f.outAt >= cfg.Match.HunterRespawn then
			Combat.respawn(h.f, now)
			h.pos = { x = upCentroid.x + rng.range(-8, 8), z = upCentroid.z + rng.range(-8, 8) }
			emit(S, { kind = "respawn", id = h.f.id, pos = h.pos })
		end
	end
	for _, m in S.monsters do
		Combat.tick(cfg, m.f, now, dt)
	end

	if now >= S.nextRotate then
		S.nextRotate = now + cfg.Match.HotspotRotate
		local food = {}
		for _, w in S.wild do
			if w.alive then
				table.insert(food, w.pos)
			end
		end
		S.hotspot = Engine.rotateHotspot(cfg.Arena.Hotspots, food, S.hotspot)
		emit(S, { kind = "hotspot", value = S.hotspot })
	end
end

local function wildlife(S: State, dt: number)
	local cfg, rng, Combat = S.cfg, S.rng, S.Combat
	local now = S.now
	for _, w in S.wild do
		if not w.alive then
			if w.carcassUntil > 0 and now >= w.carcassUntil then
				w.carcassUntil = -1
			end
			if now >= w.respawnAt then
				w.alive = true
				w.hp = cfg.Wildlife.Kinds[w.kind].Hp
				w.carcassUntil = -1
				w.pos = { x = w.home.x + rng.range(-12, 12), z = w.home.z + rng.range(-12, 12) }
			end
			continue
		end
		local kind = cfg.Wildlife.Kinds[w.kind]
		if w.angryAt ~= nil and now < w.angryUntil and kind.Dps > 0 then
			local victim = Engine.hunterById(S, w.angryAt)
			if victim ~= nil and victim.f.state == "up" then
				if not victim.controlled or dist(w.pos, victim.pos) > 3 then
					w.pos = moveToward(w.pos, victim.pos, kind.Speed * dt, 3)
				end
				if dist(w.pos, victim.pos) < cfg.Wildlife.AggroRange then
					Combat.applyDamage(cfg, victim.f, kind.Dps * dt, now, nil)
				end
			else
				for _, m in S.monsters do
					if m.f.id == w.angryAt then
						w.pos = moveToward(w.pos, m.pos, kind.Speed * dt * (if m.controlled then 1 else 0), 4)
						if dist(w.pos, m.pos) < cfg.Wildlife.AggroRange then
							Combat.applyDamage(cfg, m.f, kind.Dps * dt, now, nil)
						end
					end
				end
			end
			continue
		end
		local fled = false
		for _, m in S.monsters do
			if m.f.state == "up" and now >= m.burrowUntil then
				local d = dist(w.pos, m.pos)
				if d < cfg.Wildlife.FleeRange then
					local away = { x = w.pos.x + (w.pos.x - m.pos.x), z = w.pos.z + (w.pos.z - m.pos.z) }
					w.pos = clamp(moveToward(w.pos, away, kind.Speed * dt, 0), S.bounds - 5)
					fled = true
					break
				end
			end
		end
		if not fled and dist(w.pos, w.home) > 20 then
			w.pos = moveToward(w.pos, w.home, kind.Speed * 0.4 * dt, 0)
		end
	end
end

local function gatherIntel(S: State, dt: number)
	local cfg, rng, Combat = S.cfg, S.rng, S.Combat
	local now = S.now
	for _, m in S.monsters do
		if m.f.state ~= "up" then
			continue
		end
		local hidden = Engine.hidden(S, m)
		local nearestD = math.huge
		local keen = false
		for _, h in S.hunters do
			if h.f.state == "up" then
				nearestD = math.min(nearestD, dist(h.pos, m.pos))
				if Combat.hasBuff(h.f, "Keen", now) then
					keen = true
				end
			end
		end
		if keen or (not hidden and nearestD <= cfg.Tracking.SightRange) then
			S.intel[m.f.id] = { pos = { x = m.pos.x, z = m.pos.z }, seenAt = now }
		elseif not hidden then
			if nearestD <= cfg.Tracking.TrailRange and rng.chance(cfg.Tracking.TrailChance * dt) then
				local n = cfg.Tracking.TrailNoise
				local p = { x = m.pos.x + rng.range(-n, n), z = m.pos.z + rng.range(-n, n) }
				S.intel[m.f.id] = { pos = p, seenAt = now - 3 }
				log(S, "track")
				emit(S, { kind = "trail", id = m.f.id, pos = p })
			elseif rng.chance(cfg.Tracking.FlockChance * dt) then
				S.intel[m.f.id] = { pos = { x = m.pos.x, z = m.pos.z }, seenAt = now - 1 }
				log(S, "track")
				emit(S, { kind = "flock", id = m.f.id, pos = { x = m.pos.x, z = m.pos.z } })
			end
		end
	end
end

local function nearestHunterInReach(S: State, m: Monster, reach: number): Hunter?
	local best: Hunter? = nil
	local bd = reach
	for _, h in S.hunters do
		if h.f.state == "up" then
			local d = dist(h.pos, m.pos)
			if d <= bd then
				best, bd = h, d
			end
		end
	end
	return best
end

local function packCenter(S: State): V2?
	local x, z, n = 0, 0, 0
	for _, h in S.hunters do
		if h.f.state == "up" then
			x, z, n = x + h.pos.x, z + h.pos.z, n + 1
		end
	end
	return if n > 0 then { x = x / n, z = z / n } else nil
end

-- Builds the intent of a player-controlled monster from its Input.
local function playerMonsterIntent(S: State, m: Monster, ready: { [string]: boolean }): any
	local cfg = S.cfg
	local inp = m.input
	local intent: any = {}
	if inp.evolve and S.Combat.canEvolve(cfg, m.f) then
		intent.evolve = true
	end
	if inp.stealth and ready.Stealth then
		intent.stealth = true
	end
	local ab = inp.ability
	if ab ~= nil and ready[ab] then
		intent.ability = ab
		if ab == "Pounce" then
			local at = inp.abilityAt or m.pos
			local range = cfg.Species[m.f.role].Abilities.Pounce.Range
			if dist(m.pos, at) > range then
				at = moveToward(m.pos, at, range, 0)
			end
			intent.abilityAt = clamp(at, S.bounds)
		end
	end
	if inp.attack then
		local h = nearestHunterInReach(S, m, cfg.Monster.MeleeRange + 2)
		if h ~= nil then
			intent.target = h.f.id
		else
			local bw: Wild? = nil
			local bd = cfg.Monster.MeleeRange
			for _, w in S.wild do
				if w.alive then
					local d = dist(w.pos, m.pos)
					if d <= bd then
						bw, bd = w, d
					end
				end
			end
			if bw ~= nil then
				intent.target = bw.id
			elseif S.beaconHp > 0 and dist(m.pos, cfg.Arena.Beacon) <= 16 then
				intent.target = "beacon"
			end
		end
	end
	if inp.eat then
		local bw: Wild? = nil
		local bd = cfg.Monster.EatRange + 2
		for _, w in S.wild do
			if not w.alive and w.carcassUntil > 0 then
				local d = dist(w.pos, m.pos)
				if d <= bd then
					bw, bd = w, d
				end
			end
		end
		if bw ~= nil then
			intent.eat = bw.id
		end
	end
	inp.ability, inp.abilityAt, inp.eat, inp.evolve, inp.stealth = nil, nil, nil, nil, nil
	return intent
end

-- The cage holds a caught beast, whether it walks or leaps.
local function holdInDome(S: State, m: Monster)
	local c = m.domeCenter
	if c ~= nil and S.now < m.f.trappedUntil and dist(m.pos, c) > m.domeRadius then
		m.pos = moveToward(c, m.pos, m.domeRadius, 0)
	end
end

-- The end of a coil: it lands where it aimed, on whoever is still standing there.
local function leap(S: State, m: Monster, aim: V2)
	local cfg, Combat, f = S.cfg, S.Combat, m.f
	local from = m.pos
	m.pos = { x = aim.x, z = aim.z }
	holdInDome(S, m) -- a cage stops a leap, for a person playing the beast as well
	local at = { x = m.pos.x, z = m.pos.z }
	local dmg = Combat.abilityDamage(cfg, f, "Pounce") * Combat.outgoingMult(cfg, f, S.now)
	local struck = 0
	for _, h in S.hunters do
		if h.f.state == "up" and dist(h.pos, at) <= cfg.Species[f.role].Abilities.Pounce.Radius then
			damageHunter(S, h, dmg, f.id)
			struck += 1
		end
	end
	if struck == 0 and not m.controlled then
		m.roarUntil = S.now + cfg.Leap.MissSeconds
	end
	emit(S, { kind = "pounce", id = f.id, pos = at, by = nil, value = dist(from, at) })
end

local function monstersAct(S: State, dt: number)
	local cfg, rng, Combat, Brain = S.cfg, S.rng, S.Combat, S.Brain
	local A = cfg.Arena
	local now = S.now
	for _, m in S.monsters do
		local f = m.f
		m.clawing = nil
		if f.state ~= "up" then
			m.coil = nil
			continue
		end
		S.stageReached = math.max(S.stageReached, f.stage)
		if f.evolvingUntil > 0 then
			if now >= f.evolvingUntil then
				local tree = cfg.Species[f.role].Perks[f.stage + 1]
				local perk = if tree then tree[rng.int(1, #tree)].Id else nil
				Combat.finishEvolve(cfg, f, perk)
				f.stealthUntil = -1
				m.roarUntil = if m.controlled then -1 else now + 2.6 -- it stands and roars, so everyone sees what it became
				S.stageReached = math.max(S.stageReached, f.stage)
				emit(S, { kind = "evolved", id = f.id, pos = m.pos, value = f.stage, text = perk })
			end
			continue
		end
		if now < f.staggerUntil or now < m.roarUntil then
			m.coil = nil
			continue
		end
		local coil = m.coil
		if coil ~= nil then
			if now >= coil.leapAt then
				m.coil = nil
				leap(S, m, coil.at)
			end
			continue
		end
		if m.eatingUntil > 0 then
			for _, h in S.hunters do
				if h.f.state == "up" and dist(h.pos, m.pos) < 45 then
					m.eatingUntil = -1
					m.eatingId = nil
					emit(S, { kind = "eatInterrupted", id = f.id, pos = m.pos })
					break
				end
			end
		end
		if m.eatingUntil > 0 then
			if now >= m.eatingUntil then
				m.eatingUntil = -1
				local w = if m.eatingId then Engine.wildById(S, m.eatingId) else nil
				if w ~= nil and w.carcassUntil > 0 then
					w.carcassUntil = -1
					local evo = cfg.Wildlife.Kinds[w.kind].Evo
					Combat.addEvo(cfg, f, evo, S.bloodMoon)
					f.hp = math.min(f.maxHp, f.hp + evo * cfg.Monster.EatHealPerEvo)
					emit(S, { kind = "ate", id = f.id, by = w.id, pos = m.pos, value = evo })
				end
				m.eatingId = nil
			end
			continue
		end
		local trapped = now < f.trappedUntil and m.domeCenter ~= nil
		if now >= m.wanderAt then
			local hs = A.Hotspots[S.hotspot]
			m.wander = { x = hs.x + rng.range(-30, 30), z = hs.z + rng.range(-30, 30) }
			m.wanderAt = now + 8
		end
		local stats = Combat.stageStats(cfg, f.role, f.stage)
		local ready = {
			Pounce = (m.cds.Pounce or 0) <= now,
			Breath = (m.cds.Breath or 0) <= now,
			Burrow = (m.cds.Burrow or 0) <= now,
			Stealth = stats.Stealth and (m.cds.Stealth or 0) <= now,
		}
		local intent
		if S.rookie and f.stage == 1 and not m.controlled then
			local need = Combat.evoNeeded(cfg, f)
			f.evo = math.max(f.evo, math.min(need, need * now / cfg.Evo.RookieBy))
			if f.hp / f.maxHp < cfg.Evo.RookieCornered then
				f.evo = need
			end
		end
		if m.controlled then
			intent = playerMonsterIntent(S, m, ready)
		else
			local seen = {}
			for _, h in S.hunters do
				if h.f.state ~= "out" and dist(h.pos, m.pos) <= cfg.Monster.SightRange then
					table.insert(seen, {
						id = h.f.id,
						pos = h.pos,
						state = h.f.state,
						hpRatio = h.f.hp / h.f.maxHp,
						role = h.f.role,
						you = h.controlled,
					})
				end
			end
			local food = {}
			for _, w in S.wild do
				if (w.alive or w.carcassUntil > 0) and dist(w.pos, m.pos) <= cfg.Monster.SmellRange then
					table.insert(food, { id = w.id, pos = w.pos, carcass = not w.alive, kind = w.kind })
				end
			end
			intent = Brain.monster(cfg, {
				now = now,
				pos = m.pos,
				stage = f.stage,
				hpRatio = f.hp / f.maxHp,
				armorRatio = if f.maxArmor > 0 then f.armor / f.maxArmor else 0,
				canEvolve = Combat.canEvolve(cfg, f),
				ready = ready,
				trapped = trapped,
				trapCenter = m.domeCenter,
				hunters = seen,
				food = food,
				hotspot = A.Hotspots[S.hotspot],
				beacon = A.Beacon,
				beaconAlive = S.beaconHp > 0,
				rookie = S.rookie,
				pack = if S.rookie then packCenter(S) else nil,
				bounds = S.bounds,
				wander = m.wander,
			})
		end
		if intent.evolve then
			Combat.startEvolve(cfg, f, now)
			emit(S, { kind = "evolveStart", id = f.id, pos = m.pos, value = f.stage + 1 })
			continue
		end
		if intent.stealth then
			f.stealthUntil = now + cfg.Monster.StealthSeconds
			m.cds.Stealth = now + cfg.Monster.StealthCooldown
			emit(S, { kind = "stealth", id = f.id, pos = m.pos })
		end
		local abilities = cfg.Species[f.role].Abilities
		if intent.ability == "Burrow" then
			m.burrowUntil = now + abilities.Burrow.Duration
			f.invulnUntil = m.burrowUntil
			m.cds.Burrow = now + Combat.abilityCooldown(cfg, f, "Burrow")
			emit(S, { kind = "burrow", id = f.id, pos = m.pos, value = abilities.Burrow.Duration })
		elseif intent.ability == "Pounce" and intent.abilityAt ~= nil then
			local at = intent.abilityAt :: V2
			if dist(m.pos, at) <= abilities.Pounce.Range + 0.01 then
				-- It gathers itself first: long enough to run clear, or to put a spear in it.
				local wait = if m.controlled then cfg.Leap.CoilPlayer else cfg.Leap.Coil
				m.cds.Pounce = now + Combat.abilityCooldown(cfg, f, "Pounce")
				m.coil = { at = { x = at.x, z = at.z }, leapAt = now + wait }
				emit(S, { kind = "coil", id = f.id, pos = at, value = wait })
				continue
			end
		elseif intent.ability == "Breath" then
			local dmg = Combat.abilityDamage(cfg, f, "Breath") * Combat.outgoingMult(cfg, f, now)
			for _, h in S.hunters do
				if h.f.state == "up" and dist(h.pos, m.pos) <= abilities.Breath.Range then
					damageHunter(S, h, dmg, f.id)
				end
			end
			m.cds.Breath = now + Combat.abilityCooldown(cfg, f, "Breath")
			emit(S, { kind = "breath", id = f.id, pos = m.pos, value = abilities.Breath.Range })
		end

		if intent.move ~= nil and not m.controlled then
			local spd = Combat.speed(cfg, f, now)
			if now < m.burrowUntil then
				spd *= abilities.Burrow.SpeedMult
			end
			local stop = if intent.target ~= nil then cfg.Monster.MeleeRange * 0.5 else 0
			m.pos = clamp(moveToward(m.pos, intent.move :: V2, spd * dt, stop), S.bounds)
		end
		holdInDome(S, m)

		if intent.target ~= nil and now >= m.burrowUntil then
			local melee = Combat.meleeDamage(cfg, f) * Combat.outgoingMult(cfg, f, now) * dt
			if intent.target == "beacon" then
				if dist(m.pos, A.Beacon) <= 16 then
					S.beaconHp -= melee
					S.beaconHitAt = now
					m.clawing = "beacon"
				end
			else
				local h = Engine.hunterById(S, intent.target :: string)
				if h ~= nil then
					if h.f.state == "up" and dist(h.pos, m.pos) <= cfg.Monster.MeleeRange + 2 then
						damageHunter(S, h, melee, f.id)
						m.clawing = h.f.id
					end
				else
					local w = Engine.wildById(S, intent.target :: string)
					if w ~= nil and w.alive and dist(w.pos, m.pos) <= cfg.Monster.MeleeRange then
						w.hp -= melee
						m.clawing = w.id
						if cfg.Wildlife.Kinds[w.kind].Dps > 0 then
							w.angryAt = f.id
							w.angryUntil = now + 6
						end
						if w.hp <= 0 then
							killWild(S, w, nil)
						end
					end
				end
			end
		end
		if intent.eat ~= nil then
			local w = Engine.wildById(S, intent.eat :: string)
			if w ~= nil and w.carcassUntil > 0 and dist(w.pos, m.pos) <= cfg.Monster.EatRange + 2 then
				m.eatingUntil = now + cfg.Monster.EatSeconds
				m.eatingId = w.id
				emit(S, { kind = "eatStart", id = f.id, pos = w.pos })
			end
		end
	end
end

local function hunterIntel(S: State, h: Hunter): (Monster?, any)
	local Combat = S.Combat
	local now = S.now
	local best: Monster? = nil
	local bestIntelD = math.huge
	for _, m in S.monsters do
		local info = S.intel[m.f.id]
		if m.f.state == "up" and info ~= nil then
			local d = dist(h.pos, info.pos)
			if d < bestIntelD then
				best, bestIntelD = m, d
			end
		end
	end
	if best == nil then
		return nil, nil
	end
	local mb = best :: Monster
	local info = S.intel[mb.f.id]
	return mb,
		{
			id = mb.f.id,
			pos = info.pos,
			seenAgo = now - info.seenAt,
			stage = mb.f.stage,
			hpRatio = mb.f.hp / mb.f.maxHp,
			trapped = now < mb.f.trappedUntil,
			staggered = now < mb.f.staggerUntil,
			evolving = mb.f.evolvingUntil > 0,
			burrowed = now < mb.burrowUntil,
			crystals = Combat.liveCrystal(mb.f) ~= nil,
		}
end

-- Builds the intent of a player-controlled hunter from its Input (target and abilities were
-- already validated by the server for range, line of sight and cooldown).
local function playerHunterIntent(S: State, h: Hunter, ready: { [string]: boolean }): any
	local cfg = S.cfg
	local inp = h.input
	local intent: any = { target = inp.target, aimCrystal = inp.aimCrystal }
	-- revive is automatic: stand next to a downed ally
	local bd = cfg.Match.ReviveRange
	for _, o in S.hunters do
		if o ~= h and o.f.state == "downed" then
			local d = dist(o.pos, h.pos)
			if d <= bd then
				intent.revive, bd = o.f.id, d
			end
		end
	end
	local ab = inp.ability
	if ab ~= nil and ready[ab] then
		intent.ability = ab
		intent.abilityAt = inp.abilityAt
		intent.abilityTarget = inp.abilityTarget
		if ab == "Shield" and intent.abilityTarget == nil then
			-- shield the most hurt ally in reach, else yourself
			local worst, wr = h.f.id, h.f.hp / h.f.maxHp
			for _, o in S.hunters do
				if o.f.state == "up" and dist(o.pos, h.pos) <= 45 and o.f.hp / o.f.maxHp < wr then
					worst, wr = o.f.id, o.f.hp / o.f.maxHp
				end
			end
			intent.abilityTarget = worst
		end
		if ab == "Orbital" and intent.abilityAt == nil then
			local mb = hunterIntel(S, h)
			intent.abilityAt = if mb then { x = mb.pos.x, z = mb.pos.z } else { x = h.pos.x, z = h.pos.z }
		end
	end
	-- Pressed a breath too early: hold it instead of losing it.
	if ab == nil or ready[ab] or (h.cds[ab] or 0) - S.now > 0.35 then
		inp.ability, inp.abilityAt, inp.abilityTarget = nil, nil, nil
	end
	return intent
end

local function huntersAct(S: State, dt: number)
	local cfg, rng, Combat, Brain = S.cfg, S.rng, S.Combat, S.Brain
	local A = cfg.Arena
	local now = S.now
	local beaconThreatened = now - S.beaconHitAt < 5
	for i, h in S.hunters do
		local f = h.f
		h.firing = nil
		if f.state ~= "up" then
			continue
		end
		local best, mIntel = hunterIntel(S, h)
		local roleCfg = cfg.Roles[f.role]
		local ready = {}
		for name in roleCfg.Abilities do
			ready[name] = (h.cds[name] or 0) <= now
		end
		local intent
		if h.controlled then
			intent = playerHunterIntent(S, h, ready)
			-- a player shoots whatever monster they aim at, intel or not
			if intent.target ~= nil then
				local tm = Engine.monsterById(S, intent.target)
				if tm ~= nil then
					best = if tm.f.state == "up" and now >= tm.f.stealthUntil then tm else nil
					if best == nil then
						intent.target = nil
					end
				end
			end
		else
			local allies = {}
			for _, o in S.hunters do
				if o ~= h and o.f.state ~= "out" then
					table.insert(allies, {
						id = o.f.id,
						pos = o.pos,
						state = o.f.state,
						hpRatio = o.f.hp / o.f.maxHp,
						role = o.f.role,
					})
				end
			end
			local nearWild = {}
			for _, w in S.wild do
				if w.alive and dist(w.pos, h.pos) < 40 then
					table.insert(nearWild, { id = w.id, pos = w.pos, carcass = false, kind = w.kind })
				end
			end
			intent = Brain.hunter(cfg, {
				now = now,
				id = f.id,
				role = f.role,
				pos = h.pos,
				hpRatio = f.hp / f.maxHp,
				ready = ready,
				allies = allies,
				monster = mIntel,
				wildlife = nearWild,
				hotspot = A.Hotspots[S.hotspot],
				beacon = A.Beacon,
				beaconThreatened = beaconThreatened,
				memory = cfg.Tracking.MemorySeconds,
			}, rng.next())
		end
		local isPlayer = i == S.playerIdx

		if intent.move ~= nil and not h.controlled then
			local spd = Combat.speed(cfg, f, now) * 1.1
			if intent.target ~= nil then
				spd *= cfg.Hunter.FiringMoveMult
			end
			h.pos = clamp(moveToward(h.pos, intent.move :: V2, spd * dt, 2), S.bounds)
		end
		if intent.revive ~= nil then
			local ally = Engine.hunterById(S, intent.revive :: string)
			if ally ~= nil and ally.f.state == "downed" and dist(ally.pos, h.pos) <= cfg.Match.ReviveRange then
				local rate = if f.role == "Mender" then 1.6 else 1
				h.revive[ally.f.id] = (h.revive[ally.f.id] or 0) + dt * rate
				if h.revive[ally.f.id] >= cfg.Match.ReviveSeconds then
					h.revive[ally.f.id] = 0
					Combat.revive(ally.f)
					f.revives += 1
					emit(S, { kind = "revived", id = ally.f.id, by = f.id, pos = ally.pos })
					if isPlayer then
						log(S, "revive")
					end
				end
			end
		end
		if intent.target ~= nil and best ~= nil and intent.target == (best :: Monster).f.id then
			local mb = best :: Monster
			local md = dist(h.pos, mb.pos)
			local hit
			if h.controlled then
				hit = md <= roleCfg.Range
			else
				hit = md <= roleCfg.Range and rng.chance(cfg.Match.BotHitChance)
			end
			h.firing = mb.f.id
			if hit then
				local crystal = if intent.aimCrystal then Combat.liveCrystal(mb.f) else nil
				local dmg = roleCfg.Dps * dt * Combat.outgoingMult(cfg, f, now) * Combat.falloff(md, roleCfg.Range)
				if h.controlled then
					dmg *= cfg.Match.BotHitChance -- players hit every tick; same expected damage as bots
				end
				local r = wound(S, h, mb, dmg, crystal)
				if r.dealt > 0 then
					contact(S)
					f.damageDealt += r.dealt
					if S.firstBloodBy == nil then
						S.firstBloodBy = f.id
						emit(S, { kind = "firstBlood", id = mb.f.id, by = f.id, pos = mb.pos })
					end
					if isPlayer then
						log(S, "hit")
					end
				end
			end
			if isPlayer then
				log(S, "shot")
			end
		elseif intent.target ~= nil then
			local w = Engine.wildById(S, intent.target :: string)
			if w ~= nil and w.alive and dist(w.pos, h.pos) <= roleCfg.Range then
				h.firing = w.id
				w.hp -= roleCfg.Dps * dt
				if cfg.Wildlife.Kinds[w.kind].Dps > 0 then
					w.angryAt = f.id
					w.angryUntil = now + 6
				end
				if w.hp <= 0 then
					killWild(S, w, h)
				end
				if isPlayer then
					log(S, "shot")
				end
			end
		end
		local ab = intent.ability
		if ab ~= nil and ready[ab] then
			local acfg = roleCfg.Abilities[ab]
			h.cds[ab] = now + acfg.Cooldown
			if isPlayer then
				log(S, "ability")
			end
			if ab == "Harpoon" then
				local m = Engine.monsterById(S, intent.abilityTarget or "")
				local w = Engine.wildById(S, intent.abilityTarget or "")
				if
					m ~= nil
					and m.f.state == "up"
					and (m.coil ~= nil or not Engine.hidden(S, m))
					and dist(m.pos, h.pos) <= acfg.Range
				then
					m.f.slowUntil = now + acfg.Duration
					m.eatingUntil = -1
					-- A spear in a coiled beast brings it down. Bots only slow it, so the moment belongs to a person.
					local felled = m.coil ~= nil and h.controlled
					wound(S, h, m, if felled then cfg.Leap.FellDamage else acfg.Damage, nil)
					emit(S, { kind = "harpoon", id = m.f.id, by = f.id, pos = m.pos, value = acfg.Duration })
					if felled then
						m.coil = nil
						if m.f.state == "up" then
							m.f.staggerUntil = now + cfg.Leap.FellSeconds
							emit(
								S,
								{ kind = "felled", id = m.f.id, by = f.id, pos = m.pos, value = cfg.Leap.FellSeconds }
							)
						end
					end
				elseif w ~= nil and w.alive and dist(w.pos, h.pos) <= acfg.Range then
					w.hp -= acfg.Damage
					emit(S, { kind = "harpoon", id = w.id, by = f.id, pos = w.pos, value = 0.4 })
					if w.hp <= 0 then
						killWild(S, w, h)
					end
				else
					h.cds[ab] = now + 0.8 -- a miss only costs the reel-in
				end
			elseif ab == "Dome" then
				local c = intent.abilityAt or h.pos
				for _, m in S.monsters do
					if m.f.state == "up" and dist(m.pos, c :: V2) <= acfg.Radius then
						m.f.trappedUntil = now + acfg.Duration
						m.domeCenter = { x = (c :: V2).x, z = (c :: V2).z }
						m.domeRadius = acfg.Radius
					end
				end
				emit(S, { kind = "dome", by = f.id, pos = { x = (c :: V2).x, z = (c :: V2).z }, value = acfg.Radius })
			elseif ab == "Heal" then
				Combat.heal(f, acfg.Amount)
				for _, o in S.hunters do
					if o ~= h and dist(o.pos, h.pos) <= acfg.Radius then
						Combat.heal(o.f, acfg.Amount)
					end
				end
				emit(S, { kind = "heal", by = f.id, pos = h.pos, value = acfg.Radius })
			elseif ab == "Shield" then
				local t = Engine.hunterById(S, intent.abilityTarget or f.id) or h
				t.f.reduce = acfg.Reduce
				t.f.reduceUntil = now + acfg.Duration
				emit(S, { kind = "shield", id = t.f.id, by = f.id, pos = t.pos, value = acfg.Duration })
			elseif ab == "Guard" then
				f.reduce = acfg.Reduce
				f.reduceUntil = now + acfg.Duration
				emit(S, { kind = "guard", id = f.id, pos = h.pos, value = acfg.Duration })
			elseif ab == "Orbital" and intent.abilityAt ~= nil then
				local at = intent.abilityAt :: V2
				table.insert(S.orbitals, { pos = at, at = now + acfg.Delay })
				emit(S, { kind = "orbitalCall", by = f.id, pos = at, value = acfg.Delay })
			end
		end
	end

	for k = #S.orbitals, 1, -1 do
		local o = S.orbitals[k]
		if now >= o.at then
			table.remove(S.orbitals, k)
			local oc = cfg.Roles.Warden.Abilities.Orbital
			for _, m in S.monsters do
				if m.f.state == "up" and dist(m.pos, o.pos) <= oc.Radius then
					damageMonster(S, m, oc.Damage, nil, nil)
				end
			end
			emit(S, { kind = "orbitalHit", pos = o.pos, value = oc.Radius })
		end
	end
end

local function outcome(S: State)
	local allDead = true
	for _, m in S.monsters do
		if m.f.state ~= "dead" then
			allDead = false
		end
	end
	if allDead then
		Engine.finish(S, "hunters", "slain")
		return
	end
	local hf = {}
	for _, h in S.hunters do
		table.insert(hf, h.f)
	end
	if S.Combat.squadWiped(hf) then
		Engine.finish(S, "monster", "wipe")
		return
	end
	if S.beaconHp <= 0 then
		Engine.finish(S, "monster", "beacon")
	end
end

-- Advances the hunt by dt seconds. Returns true once the hunt has a winner.
function Engine.step(S: State, dt: number): boolean
	if S.winner ~= nil then
		return true
	end
	S.now += dt
	if S.now > S.cfg.Match.TimeCap then
		S.now = S.cfg.Match.TimeCap
		Engine.finish(S, "monster", "timeout")
		return true
	end
	for _, m in S.monsters do
		local dx, dz = m.pos.x - m.lastPos.x, m.pos.z - m.lastPos.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d > 0.15 then
			m.face = { x = dx / d, z = dz / d }
			m.lastPos = { x = m.pos.x, z = m.pos.z }
		end
	end
	upkeep(S, dt)
	wildlife(S, dt)
	gatherIntel(S, dt)
	monstersAct(S, dt)
	huntersAct(S, dt)
	outcome(S)
	return S.winner ~= nil
end

return Engine
