--!strict
-- Abstract bot-vs-bot match on the arena's ground plane. Uses the real Config numbers,
-- the shared Combat rules and the shared BotBrain, so balance measured here is the balance
-- the live server's bots play with. Dependencies are injected (no instance requires).

export type V2 = { x: number, z: number }

export type Options = {
	seed: number,
	mode: string?, -- "standard" | "chaos"
	bloodMoon: boolean?,
	species: string?,
	rookie: boolean?,
	trace: boolean?, -- record events for hunter #4 (the "player" slot)
	traceRole: string?,
	debug: ((string) -> ())?,
}

export type Event = { at: number, kind: string }

export type Result = {
	winner: string, -- "hunters" | "monster"
	reason: string,
	duration: number,
	firstContact: number?,
	stageReached: number,
	events: { Event },
	playerDamage: number,
	playerRevives: number,
	firstBloodByPlayer: boolean,
	playerKills: number,
	monsterDowns: number,
}

export type Deps = { Config: any, Combat: any, BotBrain: any, Rng: any }

local MatchSim = {}

local function dist(a: V2, b: V2): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

local function moveToward(p: V2, target: V2, step: number, stopAt: number): V2
	local d = dist(p, target)
	if d <= stopAt or d < 0.001 then
		return p
	end
	local s = math.min(step, d - stopAt)
	return { x = p.x + (target.x - p.x) / d * s, z = p.z + (target.z - p.z) / d * s }
end

local function clamp(p: V2, b: number): V2
	return { x = math.clamp(p.x, -b, b), z = math.clamp(p.z, -b, b) }
end

-- Shared with the live server: the first Feeding Hotspot is the one that best splits the
-- distance between the monster spawn and the hunter drop, so both sides converge fast.
function MatchSim.pickHotspot(hotspots: { V2 }, monsterPos: V2, hunterPos: V2): number
	local best, bestScore = 1, math.huge
	for i, h in hotspots do
		local score = math.max(dist(h, monsterPos), dist(h, hunterPos) * 1.15)
		if score < bestScore then
			best, bestScore = i, score
		end
	end
	return best
end

-- Later hotspots rotate to the one with the most living wildlife (ties: nearest the monster).
function MatchSim.rotateHotspot(hotspots: { V2 }, food: { V2 }, current: number): number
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

type Hunter = {
	f: any,
	pos: V2,
	cds: { [string]: number },
	revive: { [string]: number },
}
type Monster = {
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
}
type Wild = {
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

function MatchSim.run(deps: Deps, opts: Options): Result
	local cfg = deps.Config
	local Combat = deps.Combat
	local Brain = deps.BotBrain
	local rng = deps.Rng.new(opts.seed)
	local A = cfg.Arena
	local bounds = A.HalfSize
	local chaos = opts.mode == "chaos"
	local nHunters = if chaos then 8 else 4
	local nMonsters = if chaos then 2 else 1
	local species = opts.species or "Thornmaw"
	local bloodMoon = opts.bloodMoon == true
	local dt = cfg.Match.SimStep
	local events: { Event } = {}
	local tracing = opts.trace == true

	local function log(kind: string, now: number)
		if tracing then
			table.insert(events, { at = now, kind = kind })
		end
	end

	-- spawn monsters and hunters on different sides
	local mIdx = rng.int(1, #A.MonsterSpawns)
	local monsters: { Monster } = {}
	for i = 1, nMonsters do
		local sp = A.MonsterSpawns[((mIdx + (i - 1) * 2 - 1) % #A.MonsterSpawns) + 1]
		table.insert(monsters, {
			f = Combat.newMonster(cfg, "M" .. i, species, 1, if chaos then cfg.Match.ChaosMonsterPower else 1),
			pos = { x = sp.x, z = sp.z },
			cds = {},
			eatingUntil = -1,
			eatingId = nil,
			burrowUntil = -1,
			domeCenter = nil,
			domeRadius = 0,
			wander = { x = sp.x, z = sp.z },
			wanderAt = 0,
		})
	end
	local bestDrop, bestD = A.HunterDrops[1], -1
	for _, d in A.HunterDrops do
		local dd = dist(d, monsters[1].pos)
		if dd > bestD and dd < 360 then
			bestDrop, bestD = d, dd
		end
	end
	local hunters: { Hunter } = {}
	for i = 1, nHunters do
		local role = cfg.RoleOrder[((i - 1) % 4) + 1]
		local a = (i / nHunters) * math.pi * 2
		table.insert(hunters, {
			f = Combat.newHunter(cfg, "H" .. i, role),
			pos = { x = bestDrop.x + math.cos(a) * 6, z = bestDrop.z + math.sin(a) * 6 },
			cds = {},
			revive = {},
		})
	end
	local playerIdx = 4
	if opts.traceRole then
		for i, h in hunters do
			if h.f.role == opts.traceRole then
				playerIdx = i
				break
			end
		end
	end

	-- wildlife herds around hotspots
	local wild: { Wild } = {}
	local wid = 0
	for kind, count in cfg.Wildlife.Count do
		for i = 1, count do
			wid += 1
			local home = A.Hotspots[((i - 1) % #A.Hotspots) + 1]
			local p = { x = home.x + rng.range(-15, 15), z = home.z + rng.range(-15, 15) }
			table.insert(wild, {
				id = "W" .. wid,
				kind = kind,
				pos = p,
				home = home,
				hp = cfg.Wildlife.Kinds[kind].Hp,
				alive = true,
				carcassUntil = -1,
				respawnAt = -1,
				angryAt = nil,
				angryUntil = -1,
			})
		end
	end
	table.sort(wild, function(a: Wild, b: Wild): boolean
		return a.id < b.id
	end)

	local hotspot = MatchSim.pickHotspot(A.Hotspots, monsters[1].pos, bestDrop)
	local nextRotate = cfg.Match.HotspotRotate
	local beaconHp = cfg.Beacon.Hp
	local beaconHitAt = -100
	local intel: { [string]: { pos: V2, seenAt: number } } = {}
	local orbitals: { { pos: V2, at: number } } = {}
	local firstContact: number? = nil
	local firstBloodBy: string? = nil
	local stageReached = 1
	local now = 0
	local winner, reason = "monster", "timeout"

	local function contact()
		if firstContact == nil then
			firstContact = now
		end
	end

	local function hunterById(id: string): Hunter?
		for _, h in hunters do
			if h.f.id == id then
				return h
			end
		end
		return nil
	end
	local function wildById(id: string): Wild?
		for _, w in wild do
			if w.id == id then
				return w
			end
		end
		return nil
	end

	local function damageHunter(h: Hunter, amount: number)
		local r = Combat.applyDamage(cfg, h.f, amount, now, nil)
		if r.dealt > 0 then
			contact()
		end
		if r.downed then
			for _, m in monsters do
				m.f.downs += 1
			end
		end
	end

	local function killWild(w: Wild, byHunter: Hunter?)
		w.alive = false
		w.hp = 0
		w.carcassUntil = now + cfg.Wildlife.CarcassSeconds
		w.respawnAt = now + cfg.Wildlife.RespawnSeconds
		if byHunter ~= nil then
			byHunter.f.kills += 1
			if rng.chance(cfg.Wildlife.Kinds[w.kind].BuffChance) then
				local buff = cfg.BuffOrder[rng.int(1, #cfg.BuffOrder)]
				Combat.giveBuff(cfg, byHunter.f, buff, now)
			end
			if byHunter == hunters[playerIdx] then
				log("kill", now)
			end
		end
	end

	while true do
		now += dt
		if now > cfg.Match.TimeCap then
			winner, reason = "monster", "timeout"
			now = cfg.Match.TimeCap
			break
		end

		-- upkeep
		local upCentroid = { x = 0, z = 0 }
		local upCount = 0
		for _, h in hunters do
			Combat.tick(cfg, h.f, now, dt)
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
			upCentroid = { x = bestDrop.x, z = bestDrop.z }
		end
		for _, h in hunters do
			if h.f.state == "out" and now - h.f.outAt >= cfg.Match.HunterRespawn then
				Combat.respawn(h.f, now)
				h.pos = { x = upCentroid.x + rng.range(-8, 8), z = upCentroid.z + rng.range(-8, 8) }
			end
		end
		for _, m in monsters do
			Combat.tick(cfg, m.f, now, dt)
		end

		-- hotspot rotation
		if now >= nextRotate then
			nextRotate = now + cfg.Match.HotspotRotate
			local food = {}
			for _, w in wild do
				if w.alive then
					table.insert(food, w.pos)
				end
			end
			hotspot = MatchSim.rotateHotspot(A.Hotspots, food, hotspot)
		end

		-- wildlife: respawn, flee, wander, fight back
		for _, w in wild do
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
				local victim = hunterById(w.angryAt)
				if victim ~= nil and victim.f.state == "up" then
					w.pos = moveToward(w.pos, victim.pos, kind.Speed * dt, 3)
					if dist(w.pos, victim.pos) < cfg.Wildlife.AggroRange then
						Combat.applyDamage(cfg, victim.f, kind.Dps * dt, now, nil)
					end
				else
					for _, m in monsters do
						if m.f.id == w.angryAt and dist(w.pos, m.pos) < cfg.Wildlife.AggroRange then
							Combat.applyDamage(cfg, m.f, kind.Dps * dt, now, nil)
						end
					end
				end
				continue
			end
			local fled = false
			for _, m in monsters do
				if m.f.state == "up" and now >= m.burrowUntil then
					local d = dist(w.pos, m.pos)
					if d < cfg.Wildlife.FleeRange then
						local away = { x = w.pos.x + (w.pos.x - m.pos.x), z = w.pos.z + (w.pos.z - m.pos.z) }
						w.pos = clamp(moveToward(w.pos, away, kind.Speed * dt, 0), bounds - 5)
						fled = true
						break
					end
				end
			end
			if not fled and dist(w.pos, w.home) > 20 then
				w.pos = moveToward(w.pos, w.home, kind.Speed * 0.4 * dt, 0)
			end
		end

		-- hunter intel on each monster
		for _, m in monsters do
			if m.f.state ~= "up" then
				continue
			end
			local hidden = now < m.burrowUntil or now < m.f.stealthUntil
			local nearestD = math.huge
			local keen = false
			for _, h in hunters do
				if h.f.state == "up" then
					nearestD = math.min(nearestD, dist(h.pos, m.pos))
					if Combat.hasBuff(h.f, "Keen", now) then
						keen = true
					end
				end
			end
			if keen or (not hidden and nearestD <= cfg.Tracking.SightRange) then
				intel[m.f.id] = { pos = { x = m.pos.x, z = m.pos.z }, seenAt = now }
			elseif not hidden then
				if nearestD <= cfg.Tracking.TrailRange and rng.chance(cfg.Tracking.TrailChance) then
					local n = cfg.Tracking.TrailNoise
					intel[m.f.id] =
						{ pos = { x = m.pos.x + rng.range(-n, n), z = m.pos.z + rng.range(-n, n) }, seenAt = now - 3 }
					log("track", now) -- footprint trail ping on the HUD
				elseif rng.chance(cfg.Tracking.FlockChance) then
					intel[m.f.id] = { pos = { x = m.pos.x, z = m.pos.z }, seenAt = now - 1 }
					log("track", now) -- startled flock ping
				end
			end
		end

		-- monsters act
		for _, m in monsters do
			local f = m.f
			if f.state ~= "up" then
				continue
			end
			stageReached = math.max(stageReached, f.stage)
			if f.evolvingUntil > 0 then
				if now >= f.evolvingUntil then
					local tree = cfg.Species[f.role].Perks[f.stage + 1]
					local perk = if tree then tree[rng.int(1, #tree)].Id else nil
					Combat.finishEvolve(cfg, f, perk)
					stageReached = math.max(stageReached, f.stage)
				end
				continue
			end
			if now < f.staggerUntil then
				continue
			end
			if m.eatingUntil > 0 then
				-- feeding is interrupted the moment a hunter closes in
				for _, h in hunters do
					if h.f.state == "up" and dist(h.pos, m.pos) < 45 then
						m.eatingUntil = -1
						m.eatingId = nil
						break
					end
				end
			end
			if m.eatingUntil > 0 then
				if now >= m.eatingUntil then
					m.eatingUntil = -1
					local w = if m.eatingId then wildById(m.eatingId) else nil
					if w ~= nil and w.carcassUntil > 0 then
						w.carcassUntil = -1
						local evo = cfg.Wildlife.Kinds[w.kind].Evo
						Combat.addEvo(cfg, f, evo, bloodMoon)
						f.hp = math.min(f.maxHp, f.hp + evo * cfg.Monster.EatHealPerEvo)
					end
					m.eatingId = nil
				end
				continue
			end
			local trapped = now < f.trappedUntil and m.domeCenter ~= nil
			if now >= m.wanderAt then
				local hs = A.Hotspots[hotspot]
				m.wander = { x = hs.x + rng.range(-30, 30), z = hs.z + rng.range(-30, 30) }
				m.wanderAt = now + 8
			end
			local seen = {}
			for _, h in hunters do
				if h.f.state ~= "out" and dist(h.pos, m.pos) <= cfg.Monster.SightRange then
					table.insert(seen, {
						id = h.f.id,
						pos = h.pos,
						state = h.f.state,
						hpRatio = h.f.hp / h.f.maxHp,
						role = h.f.role,
					})
				end
			end
			local food = {}
			for _, w in wild do
				if (w.alive or w.carcassUntil > 0) and dist(w.pos, m.pos) <= cfg.Monster.SmellRange then
					table.insert(food, { id = w.id, pos = w.pos, carcass = not w.alive, kind = w.kind })
				end
			end
			local stats = Combat.stageStats(cfg, f.role, f.stage)
			local ready = {
				Pounce = (m.cds.Pounce or 0) <= now,
				Breath = (m.cds.Breath or 0) <= now,
				Burrow = (m.cds.Burrow or 0) <= now,
				Stealth = stats.Stealth and (m.cds.Stealth or 0) <= now,
			}
			local intent = Brain.monster(cfg, {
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
				hotspot = A.Hotspots[hotspot],
				beacon = A.Beacon,
				beaconAlive = beaconHp > 0,
				rookie = opts.rookie == true,
				bounds = bounds,
				wander = m.wander,
			})
			if intent.evolve then
				Combat.startEvolve(cfg, f, now)
				continue
			end
			if intent.stealth then
				f.stealthUntil = now + cfg.Monster.StealthSeconds
				m.cds.Stealth = now + cfg.Monster.StealthCooldown
			end
			local abilities = cfg.Species[f.role].Abilities
			if intent.ability == "Burrow" then
				m.burrowUntil = now + abilities.Burrow.Duration
				f.invulnUntil = m.burrowUntil
				m.cds.Burrow = now + Combat.abilityCooldown(cfg, f, "Burrow")
			elseif intent.ability == "Pounce" and intent.abilityAt ~= nil then
				local at = intent.abilityAt :: V2
				if dist(m.pos, at) <= abilities.Pounce.Range then
					m.pos = { x = at.x, z = at.z }
					local dmg = Combat.abilityDamage(cfg, f, "Pounce") * Combat.outgoingMult(cfg, f, now)
					for _, h in hunters do
						if h.f.state == "up" and dist(h.pos, at) <= abilities.Pounce.Radius then
							damageHunter(h, dmg)
						end
					end
					m.cds.Pounce = now + Combat.abilityCooldown(cfg, f, "Pounce")
				end
			elseif intent.ability == "Breath" then
				local dmg = Combat.abilityDamage(cfg, f, "Breath") * Combat.outgoingMult(cfg, f, now)
				for _, h in hunters do
					if h.f.state == "up" and dist(h.pos, m.pos) <= abilities.Breath.Range then
						damageHunter(h, dmg)
					end
				end
				m.cds.Breath = now + Combat.abilityCooldown(cfg, f, "Breath")
			end

			if intent.move ~= nil then
				local spd = Combat.speed(cfg, f, now)
				if now < m.burrowUntil then
					spd *= abilities.Burrow.SpeedMult
				end
				local stop = if intent.target ~= nil then cfg.Monster.MeleeRange * 0.5 else 0
				m.pos = clamp(moveToward(m.pos, intent.move :: V2, spd * dt, stop), bounds)
			end
			if trapped and m.domeCenter ~= nil then
				local c = m.domeCenter :: V2
				local d = dist(m.pos, c)
				if d > m.domeRadius then
					m.pos = moveToward(c, m.pos, m.domeRadius, 0)
				end
			end

			if intent.target ~= nil and now >= m.burrowUntil then
				local melee = Combat.meleeDamage(cfg, f) * Combat.outgoingMult(cfg, f, now) * dt
				if intent.target == "beacon" then
					if dist(m.pos, A.Beacon) <= 16 then
						beaconHp -= melee
						beaconHitAt = now
					end
				else
					local h = hunterById(intent.target :: string)
					if h ~= nil then
						if h.f.state == "up" and dist(h.pos, m.pos) <= cfg.Monster.MeleeRange + 2 then
							damageHunter(h, melee)
						end
					else
						local w = wildById(intent.target :: string)
						if w ~= nil and w.alive and dist(w.pos, m.pos) <= cfg.Monster.MeleeRange then
							w.hp -= melee
							if cfg.Wildlife.Kinds[w.kind].Dps > 0 then
								w.angryAt = f.id
								w.angryUntil = now + 6
							end
							if w.hp <= 0 then
								killWild(w, nil)
							end
						end
					end
				end
			end
			if intent.eat ~= nil then
				local w = wildById(intent.eat :: string)
				if w ~= nil and w.carcassUntil > 0 and dist(w.pos, m.pos) <= cfg.Monster.EatRange + 2 then
					m.eatingUntil = now + cfg.Monster.EatSeconds
					m.eatingId = w.id
				end
			end
		end

		-- hunters act
		local beaconThreatened = now - beaconHitAt < 5
		for i, h in hunters do
			local f = h.f
			if f.state ~= "up" then
				continue
			end
			-- nearest monster we have intel on
			local best: Monster? = nil
			local bestIntelD = math.huge
			for _, m in monsters do
				local info = intel[m.f.id]
				if m.f.state == "up" and info ~= nil then
					local d = dist(h.pos, info.pos)
					if d < bestIntelD then
						best, bestIntelD = m, d
					end
				end
			end
			local mIntel = nil
			if best ~= nil then
				local mb = best :: Monster
				local info = intel[mb.f.id]
				mIntel = {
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
			local allies = {}
			for _, o in hunters do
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
			for _, w in wild do
				if w.alive and dist(w.pos, h.pos) < 40 then
					table.insert(nearWild, { id = w.id, pos = w.pos, carcass = false, kind = w.kind })
				end
			end
			local roleCfg = cfg.Roles[f.role]
			local ready = {}
			for name in roleCfg.Abilities do
				ready[name] = (h.cds[name] or 0) <= now
			end
			local intent = Brain.hunter(cfg, {
				now = now,
				id = f.id,
				role = f.role,
				pos = h.pos,
				hpRatio = f.hp / f.maxHp,
				ready = ready,
				allies = allies,
				monster = mIntel,
				wildlife = nearWild,
				hotspot = A.Hotspots[hotspot],
				beacon = A.Beacon,
				beaconThreatened = beaconThreatened,
				memory = cfg.Tracking.MemorySeconds,
			}, rng.next())
			local isPlayer = i == playerIdx

			if intent.move ~= nil then
				local spd = Combat.speed(cfg, f, now) * 1.1 -- jetpack bursts
				if intent.target ~= nil then
					spd *= cfg.Hunter.FiringMoveMult -- aiming slows you down
				end
				h.pos = clamp(moveToward(h.pos, intent.move :: V2, spd * dt, 2), bounds)
			end
			if intent.revive ~= nil then
				local ally = hunterById(intent.revive :: string)
				if ally ~= nil and ally.f.state == "downed" and dist(ally.pos, h.pos) <= cfg.Match.ReviveRange then
					local rate = if f.role == "Mender" then 1.6 else 1
					h.revive[ally.f.id] = (h.revive[ally.f.id] or 0) + dt * rate
					if h.revive[ally.f.id] >= cfg.Match.ReviveSeconds then
						h.revive[ally.f.id] = 0
						Combat.revive(ally.f)
						f.revives += 1
						if isPlayer then
							log("revive", now)
						end
					end
				end
			end
			if intent.target ~= nil and best ~= nil and intent.target == (best :: Monster).f.id then
				local mb = best :: Monster
				local md = dist(h.pos, mb.pos)
				if md <= roleCfg.Range and rng.chance(cfg.Match.BotHitChance) then
					local crystal = if intent.aimCrystal then Combat.liveCrystal(mb.f) else nil
					local dmg = roleCfg.Dps * dt * Combat.outgoingMult(cfg, f, now) * Combat.falloff(md, roleCfg.Range)
					local r = Combat.applyDamage(cfg, mb.f, dmg, now, crystal)
					if r.dealt > 0 then
						contact()
						f.damageDealt += r.dealt
						if firstBloodBy == nil then
							firstBloodBy = f.id
						end
						if isPlayer then
							log("hit", now)
						end
					end
				end
				if isPlayer then
					log("shot", now)
				end
			elseif intent.target ~= nil then
				local w = wildById(intent.target :: string)
				if w ~= nil and w.alive and dist(w.pos, h.pos) <= roleCfg.Range then
					w.hp -= roleCfg.Dps * dt
					if cfg.Wildlife.Kinds[w.kind].Dps > 0 then
						w.angryAt = f.id
						w.angryUntil = now + 6
					end
					if w.hp <= 0 then
						killWild(w, h)
					end
					if isPlayer then
						log("shot", now)
					end
				end
			end
			local ab = intent.ability
			if ab ~= nil and ready[ab] then
				local acfg = roleCfg.Abilities[ab]
				h.cds[ab] = now + acfg.Cooldown
				if isPlayer then
					log("ability", now)
				end
				if ab == "Dome" then
					local c = intent.abilityAt or h.pos
					for _, m in monsters do
						if m.f.state == "up" and dist(m.pos, c :: V2) <= acfg.Radius then
							m.f.trappedUntil = now + acfg.Duration
							m.domeCenter = { x = (c :: V2).x, z = (c :: V2).z }
							m.domeRadius = acfg.Radius
						end
					end
				elseif ab == "Heal" then
					Combat.heal(f, acfg.Amount)
					for _, o in hunters do
						if o ~= h and dist(o.pos, h.pos) <= acfg.Radius then
							Combat.heal(o.f, acfg.Amount)
						end
					end
				elseif ab == "Shield" then
					local t = hunterById(intent.abilityTarget or f.id) or h
					t.f.reduce = acfg.Reduce
					t.f.reduceUntil = now + acfg.Duration
				elseif ab == "Guard" then
					f.reduce = acfg.Reduce
					f.reduceUntil = now + acfg.Duration
				elseif ab == "Orbital" and intent.abilityAt ~= nil then
					table.insert(orbitals, { pos = intent.abilityAt :: V2, at = now + acfg.Delay })
				end
			end
		end

		-- orbital strikes land
		for k = #orbitals, 1, -1 do
			local o = orbitals[k]
			if now >= o.at then
				table.remove(orbitals, k)
				local oc = cfg.Roles.Warden.Abilities.Orbital
				for _, m in monsters do
					if m.f.state == "up" and dist(m.pos, o.pos) <= oc.Radius then
						Combat.applyDamage(cfg, m.f, oc.Damage, now, nil)
					end
				end
			end
		end

		if opts.debug then
			local m = monsters[1]
			local nh = ""
			for _, h in hunters do
				nh ..= string.format(
					" %s:%s%.0f@%.0f",
					h.f.role:sub(1, 2),
					h.f.state:sub(1, 1),
					h.f.hp,
					dist(h.pos, m.pos)
				)
			end
			opts.debug(
				string.format(
					"t=%d S%d hp=%.0f ar=%.0f evo=%.0f trap=%s stl=%s pos=%.0f,%.0f%s",
					now,
					m.f.stage,
					m.f.hp,
					m.f.armor,
					m.f.evo,
					tostring(now < m.f.trappedUntil),
					tostring(now < m.f.stealthUntil),
					m.pos.x,
					m.pos.z,
					nh
				)
			)
		end

		-- outcome
		local allDead = true
		for _, m in monsters do
			if m.f.state ~= "dead" then
				allDead = false
			end
		end
		if allDead then
			winner, reason = "hunters", "slain"
			break
		end
		local hf = {}
		for _, h in hunters do
			table.insert(hf, h.f)
		end
		if Combat.squadWiped(hf) then
			winner, reason = "monster", "wipe"
			break
		end
		if beaconHp <= 0 then
			winner, reason = "monster", "beacon"
			break
		end
	end

	local player = hunters[playerIdx]
	return {
		winner = winner,
		reason = reason,
		duration = now,
		firstContact = firstContact,
		stageReached = stageReached,
		events = events,
		playerDamage = player.f.damageDealt,
		playerRevives = player.f.revives,
		firstBloodByPlayer = firstBloodBy == player.f.id,
		playerKills = player.f.kills,
		monsterDowns = monsters[1].f.downs,
	}
end

-- Runs many matches and summarises them (signature spec + tuning).
function MatchSim.batch(deps: Deps, count: number, seed0: number, opts: Options?): any
	local monsterWins, contactOk = 0, 0
	local durations = {}
	local reasons: { [string]: number } = {}
	local stages = { 0, 0, 0 }
	for i = 1, count do
		local o: Options = {
			seed = seed0 + i * 7919,
			mode = if opts then opts.mode else nil,
			bloodMoon = if opts then opts.bloodMoon else nil,
			species = if opts then opts.species else nil,
			rookie = if opts then opts.rookie else nil,
		}
		local r = MatchSim.run(deps, o)
		if r.winner == "monster" then
			monsterWins += 1
		end
		if r.firstContact ~= nil and r.firstContact <= 45 then
			contactOk += 1
		end
		reasons[r.reason] = (reasons[r.reason] or 0) + 1
		stages[r.stageReached] += 1
		table.insert(durations, r.duration)
	end
	table.sort(durations)
	local median = (durations[math.floor((count + 1) / 2)] + durations[math.ceil((count + 1) / 2)]) / 2
	return {
		monsterWinRate = monsterWins / count,
		contactRate = contactOk / count,
		medianDuration = median,
		reasons = reasons,
		stages = stages,
		p10 = durations[math.max(1, math.floor(count * 0.1))],
		p90 = durations[math.max(1, math.floor(count * 0.9))],
	}
end

return MatchSim
