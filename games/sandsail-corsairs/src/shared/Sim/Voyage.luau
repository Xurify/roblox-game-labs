--!strict
-- Voyage model: one extraction run, second by second, from the real config.
-- The server runs the same rules live (Director plan, wave scaling, beacon countdown,
-- storm, out-of-combat repairs). This module is the abstract twin the specs use for
-- 1,000-voyage statistics, pacing beats and the 28-day economy.

export type RngLike = {
	float: () -> number,
	range: (number, number) -> number,
	int: (number, number) -> number,
	chance: (number) -> boolean,
	weighted: ({ number }) -> number,
}
export type Beat = { at: number, kind: "action" | "reward" | "unlock" }
export type Params = {
	sector: string,
	tiers: { [string]: number },
	mastery: { [string]: number }?,
	humans: number,
	bots: number,
	skill: number, -- 0..1, aim + dodging
	rng: RngLike,
	pity: { sinceMutation: number, serial: number },
	mutationMul: number?,
	ownerTag: string?,
	canBreach: boolean?,
}
export type Result = {
	outcome: string, -- "extracted" | "wrecked"
	duration: number,
	cargo: any,
	beats: { Beat },
	raidersSunk: number,
	boarded: number,
	crates: number,
	caravan: boolean,
	minHullFrac: number,
	firstWinAt: number?,
}

type Raider = { hp: number, damage: number, reload: number, timer: number, engageAt: number, caravan: boolean }

local Voyage = {}

-- Who is effectively crewing the ship: solo players get bot crewmates up to CrewSize.
function Voyage.crewBots(cfg: any, humans: number): number
	return math.max(0, cfg.Voyage.CrewSize - humans)
end

-- Chance a raider shot lands on this ship. Skill and legs (evasion) both help.
function Voyage.incomingHitChance(cfg: any, skill: number, evasion: number): number
	local C = cfg.Combat
	return math.max(C.IncomingHitMin, C.IncomingHitBase - C.IncomingHitSkill * skill - evasion)
end

function Voyage.playerHitChance(cfg: any, skill: number): number
	local C = cfg.Combat
	return math.clamp(C.PlayerAccuracyBase + C.PlayerAccuracySkill * skill, 0.05, 0.98)
end

-- Seconds between volleys for the ship's battery, given who is on the guns.
function Voyage.volleySeconds(cfg: any, reload: number, humans: number, bots: number): number
	local C = cfg.Combat
	local gunners = 1 + C.BotGunnerRateMul * math.min(bots, 2) * 0.5 + C.CoplayGunPerHuman * math.max(0, humans - 1)
	return reload / gunners
end

function Voyage.simulate(cfg: any, deps: any, p: Params): Result
	local Economy, Loot, Director = deps.Economy, deps.Loot, deps.Director
	local V = cfg.Voyage
	local sector = cfg.Sectors[p.sector]
	local rng = p.rng
	local eff = Economy.effectiveTiers(cfg, p.tiers, sector.gearCap)
	local stats = Economy.shipStats(cfg, eff, p.mastery)
	local plan = Director.plan(cfg, p.sector, rng, 0)
	local cargo = Loot.emptyDrop()
	local beats: { Beat } = {}
	local hull = stats.maxHull
	local minHullFrac = 1
	local pos = { x = plan.start.x, z = plan.start.z }
	local target = 1
	local crateWork = 0
	local cratesLeft = plan.derelicts[1].crates
	local raiders: { Raider } = {}
	local waveIndex = 1
	local lastBeat = 0
	local lastHit = -100
	local volley = Voyage.volleySeconds(cfg, stats.reload, p.humans, p.bots)
	local volleyTimer = volley * 0.5
	local hitChance = Voyage.playerHitChance(cfg, p.skill)
	local incoming = Voyage.incomingHitChance(cfg, p.skill, stats.evasion)
	local cruise = stats.maxSpeed * V.CruiseFrac
	local salvagers = p.humans + p.bots * V.BotSalvageMul
	local beacon: { x: number, z: number }? = nil
	local countdown = -1
	local surged = false
	local caravanSpawned = false
	local caravanTaken = false
	local sunk, boarded, crates = 0, 0, 0
	local firstWinAt: number? = nil
	local breachTimer = 0
	local outcome = "wrecked"
	local t = 0

	local function beat(kind: "action" | "reward" | "unlock")
		table.insert(beats, { at = t, kind = kind })
		lastBeat = t
	end
	local function spawnRaider(hpMul: number, dmgMul: number, isCaravan: boolean)
		local r = sector.raider
		table.insert(raiders, {
			hp = r.hp * hpMul,
			damage = r.damage * dmgMul,
			reload = r.reload,
			timer = rng.range(0, r.reload),
			engageAt = t + V.RaiderApproachSeconds,
			caravan = isCaravan,
		})
	end

	beat("action") -- crew boards and the ship sets sail at once
	while t < V.HardEndAt do
		t += 1
		local engaged = 0
		for _, r in raiders do
			if t >= r.engageAt then
				engaged += 1
			end
		end
		local inCombat = engaged > 0

		-- waves (rubber-banded on hull and crew size)
		local w = plan.waves[waveIndex]
		while w and t >= w.at do
			if w.scout then
				spawnRaider(V.ScoutHpMul, V.ScoutDamageMul, false)
			else
				local n = Director.scaleWave(w.count, hull / stats.maxHull, p.humans, 3)
				for _ = 1, n do
					spawnRaider(1, 1, false)
				end
			end
			waveIndex += 1
			w = plan.waves[waveIndex]
		end

		-- mid-voyage caravan: a fat hauler and its escort; a pure bonus if you take it
		if not caravanSpawned and plan.caravanAt and t >= plan.caravanAt then
			caravanSpawned = true
			spawnRaider(cfg.Events.CaravanHpMul * V.CaravanHpScale, 0, true)
			for _ = 1, V.CaravanEscorts do
				spawnRaider(1, 1, false)
			end
		end

		-- movement: autopilot route, slowed while fighting
		local speed = if inCombat then cruise * V.CombatSpeedFrac else cruise
		local goal: { x: number, z: number }? = nil
		if beacon then
			goal = beacon
		elseif t >= V.BeaconOpenAt then
			local best, bestD = plan.beacons[1], math.huge
			for _, b in plan.beacons do
				local d = Director.distance(pos, b)
				if d < bestD then
					best, bestD = b, d
				end
			end
			beacon = best
			goal = best
			beat("unlock")
		elseif target <= #plan.derelicts then
			goal = plan.derelicts[target]
		end
		if goal then
			local d = Director.distance(pos, goal)
			local arrive = if beacon then V.BeaconRadius else V.HeaveToRadius
			if d > arrive then
				local step = math.min(speed, d - arrive * 0.5)
				pos = { x = pos.x + (goal.x - pos.x) / d * step, z = pos.z + (goal.z - pos.z) / d * step }
			elseif not beacon then
				-- hove to at a derelict: salvage crates (half speed while guns are busy)
				crateWork += salvagers * (if inCombat then 0.5 else 1)
				if crateWork >= V.CrateSeconds then
					crateWork -= V.CrateSeconds
					cratesLeft -= 1
					crates += 1
					Loot.merge(
						cargo,
						Loot.roll(cfg, rng, "crate", p.sector, stats.lootMul, p.pity, p.mutationMul, p.ownerTag)
					)
					beat("reward")
				else
					beat("action")
				end
				if cratesLeft <= 0 then
					target += 1
					crateWork = 0
					local nextD = plan.derelicts[target]
					cratesLeft = if nextD then nextD.crates else 0
				end
			end
		end

		-- extraction countdown: hold inside the ring
		if beacon and countdown < 0 and Director.distance(pos, beacon) <= V.BeaconHoldRadius then
			countdown = V.CountdownSeconds
			beat("action")
		end
		if countdown >= 0 then
			if not surged and countdown <= V.CountdownSeconds - V.SurgeDelay then
				surged = true
				local n = Director.scaleWave(
					rng.int(sector.surge - 1, sector.surge + 1),
					hull / stats.maxHull,
					p.humans,
					sector.surge + 1
				)
				for _ = 1, n do
					spawnRaider(1, 1, false)
				end
			end
			countdown -= 1
			if countdown <= 0 then
				outcome = "extracted"
				break
			end
		end

		-- our battery: focus the nearest engaged raider (escorts before the hauler)
		if inCombat then
			volleyTimer -= 1
			if volleyTimer <= 0 then
				volleyTimer += volley
				local focus: Raider? = nil
				for _, r in raiders do
					if t >= r.engageAt and (focus == nil or (focus.caravan and not r.caravan)) then
						focus = r
					end
				end
				if focus then
					for _ = 1, stats.barrels do
						if rng.chance(hitChance) then
							focus.hp -= stats.cannonDamage
						end
					end
				end
				beat("action")
			end
			-- breach pod: a boarding party guts a weakened raider
			breachTimer -= 1
			if p.canBreach and breachTimer <= 0 then
				for _, r in raiders do
					if not r.caravan and t >= r.engageAt and r.hp < sector.raider.hp * 0.5 then
						if rng.chance(V.BoardSuccess) then
							r.hp = -1
							boarded += 1
							Loot.merge(cargo, {
								scrap = 0,
								cores = 0,
								rawGlass = 0,
								relics = {},
								xp = cfg.Xp.RaiderBoarded - cfg.Xp.RaiderSunk,
							})
						end
						breachTimer = stats.breachCooldown
						break
					end
				end
			end
		end

		-- raider fire
		for _, r in raiders do
			if t >= r.engageAt and r.damage > 0 then
				r.timer -= 1
				if r.timer <= 0 then
					r.timer += r.reload
					if rng.chance(incoming) then
						hull -= r.damage
						lastHit = t
					end
				end
			end
		end

		-- the sandstorm front
		if t >= V.StormAt then
			hull -= stats.maxHull * V.StormDamageFrac
			lastHit = t
		end

		-- resolve kills
		local alive: { Raider } = {}
		for _, r in raiders do
			if r.hp <= 0 then
				if r.caravan then
					caravanTaken = true
					Loot.merge(
						cargo,
						Loot.roll(cfg, rng, "caravan", p.sector, stats.lootMul, p.pity, p.mutationMul, p.ownerTag)
					)
				else
					sunk += 1
					Loot.merge(
						cargo,
						Loot.roll(cfg, rng, "raider", p.sector, stats.lootMul, p.pity, p.mutationMul, p.ownerTag)
					)
				end
				if firstWinAt == nil then
					firstWinAt = t
				end
				beat("reward")
			elseif r.caravan and t - r.engageAt > V.CaravanEscapeSeconds then
				-- the hauler outruns you; nothing lost
				continue
			else
				table.insert(alive, r)
			end
		end
		raiders = alive

		if hull <= 0 then
			outcome = "wrecked"
			break
		end
		if t - lastHit >= V.RepairDelay and hull < stats.maxHull then
			hull = math.min(stats.maxHull, hull + stats.repair)
		end
		minHullFrac = math.min(minHullFrac, hull / stats.maxHull)

		if Director.needsFlotsam(cfg, t, lastBeat) then
			Loot.merge(
				cargo,
				Loot.roll(cfg, rng, "flotsam", p.sector, stats.lootMul, p.pity, p.mutationMul, p.ownerTag)
			)
			beat("reward")
		end
	end

	return {
		outcome = outcome,
		duration = t,
		cargo = cargo,
		beats = beats,
		raidersSunk = sunk,
		boarded = boarded,
		crates = crates,
		caravan = caravanTaken,
		minHullFrac = minHullFrac,
		firstWinAt = firstWinAt,
	}
end

return Voyage
