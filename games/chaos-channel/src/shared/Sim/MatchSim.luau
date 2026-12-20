--!strict
-- Abstract 2D episode: 10 contestants driven by BotBrain, a bot Director driven by
-- DirectorAI, the shrinking Zone, chests, meteors, supply drops and audience votes.
-- Used by the signature spec (1,000 episodes) and the pacing spec (a rookie's view).
-- Dependencies are injected: { Rng, Zone, Director, DirectorAI, BotBrain }.

export type Beat = { at: number, kind: "action" | "reward" | "unlock" }

export type Options = {
	seed: number,
	dt: number?,
	focusRookie: boolean?, -- contestant 1 is a rookie with a Co-Star and a Stagehand nearby
	perks: { [string]: boolean }?,
}

export type Result = {
	duration: number,
	directorEvents: number,
	audienceEvents: number,
	maxColdGap: number, -- longest stretch any live contestant went without an encounter
	winnerFaction: number,
	focusPlacement: number,
	focusKills: number,
	focusSurvived: number,
	focusFirstKillAt: number?,
	beats: { Beat },
	eventLog: { string },
}

type C = {
	id: number,
	x: number,
	z: number,
	hp: number,
	maxHp: number,
	faction: number,
	aggression: number,
	lastEncounter: number,
	lastDamaged: number,
	wood: number,
	scrap: number,
	medkits: number,
	traps: number,
	hasBow: boolean,
	sharpAxe: boolean,
	role: string,
	allyId: number?,
	alive: boolean,
	giantUntil: number,
	kills: number,
	diedAt: number?,
	maxGap: number,
	engaged: boolean,
	lastHitBy: number?,
}

local MatchSim = {}

-- Hit rates model strafing/dodging that a 2D point sim cannot see.
local SIM_MELEE_HIT = 0.35
local SIM_BOW_HIT = 0.35

function MatchSim.run(deps: any, config: any, opts: Options): Result
	local Rng, Zone, Director, DirectorAI, BotBrain = deps.Rng, deps.Zone, deps.Director, deps.DirectorAI, deps.BotBrain
	local rng = Rng.new(opts.seed)
	local dt = opts.dt or 1
	local M, Cb = config.Match, config.Combat
	local brainCfg = BotBrain.makeCfg(config)
	local n = M.Contestants
	local contestants: { C } = {}
	local spin = rng:next() * math.pi * 2
	for i = 1, n do
		local a = spin + (i - 1) / n * math.pi * 2
		table.insert(contestants, {
			id = i,
			x = math.cos(a) * M.SpawnRingRadius,
			z = math.sin(a) * M.SpawnRingRadius,
			hp = Cb.MaxHealth,
			maxHp = Cb.MaxHealth,
			faction = i,
			aggression = rng:range(0.3, 0.9),
			lastEncounter = 0,
			lastDamaged = -100,
			wood = 0,
			scrap = 0,
			medkits = 0,
			traps = 0,
			hasBow = false,
			sharpAxe = false,
			role = "bot",
			allyId = nil,
			alive = true,
			giantUntil = -1,
			kills = 0,
			diedAt = nil,
			maxGap = 0,
			engaged = false,
			lastHitBy = nil,
		})
	end
	local focus = contestants[1]
	if opts.focusRookie then
		-- Co-Star spawns beside the rookie and shares its faction
		local costar = contestants[2]
		costar.faction = focus.faction
		costar.role = "costar"
		costar.allyId = focus.id
		costar.x, costar.z = focus.x + 4, focus.z + 4
		-- Stagehand: soft target placed near the rookie
		local stage = contestants[3]
		stage.role = "stagehand"
		stage.hp, stage.maxHp = Cb.StagehandHealth, Cb.StagehandHealth
		stage.aggression = 0.1
		stage.allyId = focus.id
		stage.x, stage.z = focus.x * 0.82, focus.z * 0.82
	end

	-- chests
	local chests: { { x: number, z: number, respawnAt: number } } = {}
	local function placeChest(radius: number): (number, number)
		local a = rng:next() * math.pi * 2
		local r = math.sqrt(rng:next()) * math.max(radius - 8, 4)
		return math.cos(a) * r, math.sin(a) * r
	end
	for _ = 1, M.ChestCount do
		local x, z = placeChest(M.ArenaRadius)
		table.insert(chests, { x = x, z = z, respawnAt = 0 })
	end

	local director = Director.new(config.Director, opts.perks)
	local zoneMult, zoneTarget = 1, 1
	local supply: { x: number, z: number }? = nil
	local lowGravUntil = -1
	local meteors: { { x: number, z: number, at: number } } = {}
	local nextVoteAt = config.Votes.Interval
	local audienceEvents = 0
	local beats: { Beat } = {}
	local eventLog: { string } = {}
	local placementOrder: { C } = {}
	local focusFirstKillAt: number? = nil
	local focusLastBeat = -1
	local deaths: { string } = {}

	local function beat(t: number, kind: "action" | "reward")
		-- collapse duplicate beats within one tick
		if t ~= focusLastBeat or kind == "reward" then
			table.insert(beats, { at = t, kind = kind })
			focusLastBeat = t
		end
	end

	local function aliveList(): { C }
		local list: { C } = {}
		for _, c in contestants do
			if c.alive then
				table.insert(list, c)
			end
		end
		return list
	end

	local function aliveFactions(): number
		local seen: { [number]: boolean } = {}
		local count = 0
		for _, c in contestants do
			if c.alive and not seen[c.faction] then
				seen[c.faction] = true
				count += 1
			end
		end
		return count
	end

	local function damage(target: C, amount: number, t: number, by: C?)
		if not target.alive then
			return
		end
		if target == focus and opts.focusRookie then
			amount *= Cb.RookieDamageTakenMult
		end
		target.hp -= amount
		target.lastDamaged = t
		if by then
			target.lastHitBy = by.id
		end
		if target.hp <= 0 then
			target.alive = false
			target.diedAt = t
			table.insert(placementOrder, 1, target)
			table.insert(deaths, string.format("%d%s", t, if by then "k" else "z"))
			local killer = if target.lastHitBy then contestants[target.lastHitBy] else nil
			if killer and killer.alive and killer.faction ~= target.faction then
				killer.kills += 1
				if killer == focus then
					beat(t, "reward")
					if focusFirstKillAt == nil then
						focusFirstKillAt = t
					end
				end
			end
		end
	end

	local function fireEvent(id: string, t: number, radius: number)
		table.insert(eventLog, id)
		local alive = aliveList()
		if #alive == 0 then
			return
		end
		if id == "SupplyDrop" then
			-- lure: midway between the coldest contestant and its nearest rival
			local coldest = alive[1]
			for _, c in alive do
				if c.lastEncounter < coldest.lastEncounter then
					coldest = c
				end
			end
			local best, bestD = nil :: C?, math.huge
			for _, c in alive do
				if c.faction ~= coldest.faction then
					local d = (c.x - coldest.x) ^ 2 + (c.z - coldest.z) ^ 2
					if d < bestD then
						best, bestD = c, d
					end
				end
			end
			local sx, sz = coldest.x, coldest.z
			if best then
				sx, sz = (coldest.x + best.x) / 2, (coldest.z + best.z) / 2
			end
			local d = math.sqrt(sx * sx + sz * sz)
			if d > radius - 10 then
				sx, sz = sx / d * (radius - 10), sz / d * (radius - 10)
			end
			supply = { x = sx, z = sz }
		elseif id == "LowGravity" then
			lowGravUntil = t + config.Director.Events.LowGravity.duration
		elseif id == "GiantSize" then
			local who = rng:pick(alive)
			who.giantUntil = t + config.Director.Events.GiantSize.duration
			who.maxHp += Cb.GiantBonusHealth
			who.hp += Cb.GiantBonusHealth
		elseif id == "MeteorShower" then
			local m = config.Director.Meteor
			for i = 1, m.count do
				local x, z
				if rng:next() < 0.6 then
					local who = rng:pick(alive)
					x, z = who.x + rng:range(-m.spread, m.spread), who.z + rng:range(-m.spread, m.spread)
				else
					x, z = placeChest(radius)
				end
				table.insert(meteors, { x = x, z = z, at = t + m.telegraph + (i - 1) * 0.9 })
			end
		elseif id == "SuddenDeath" then
			zoneTarget *= config.Zone.SuddenDeathFactor
		end
	end

	local t = 0
	local maxT = M.MaxSeconds
	while t < maxT do
		t += dt
		local alive = aliveList()
		local zoneR = Zone.radius(config.Zone, t, zoneMult)
		zoneMult = Zone.approach(zoneMult, zoneTarget, dt, config.Director.Events.SuddenDeath.duration)

		-- AI and movement
		local others = {}
		for _, c in alive do
			table.insert(
				others,
				{ id = c.id, x = c.x, z = c.z, hp = c.hp, faction = c.faction, soft = c.role == "stagehand" }
			)
		end
		local openChests = {}
		for _, ch in chests do
			if ch.respawnAt <= t then
				table.insert(openChests, ch)
			end
		end
		for _, c in alive do
			local view = {}
			for _, o in others do
				if o.id ~= c.id then
					table.insert(view, o)
				end
			end
			local intent = BotBrain.decide(brainCfg, {
				id = c.id,
				x = c.x,
				z = c.z,
				hp = c.hp,
				maxHp = c.maxHp,
				faction = c.faction,
				aggression = c.aggression,
				sinceEncounter = t - c.lastEncounter,
				sinceDamaged = t - c.lastDamaged,
				wood = c.wood,
				scrap = c.scrap,
				medkits = c.medkits,
				traps = c.traps,
				hasBow = c.hasBow,
				sharpAxe = c.sharpAxe,
				role = c.role,
				allyId = c.allyId,
				rookie = opts.focusRookie == true and c == focus,
			}, {
				t = t,
				cx = 0,
				cz = 0,
				zoneRadius = zoneR,
				others = view,
				chests = openChests,
				supply = supply,
				wanderSeed = c.id * 1.7,
			})
			if intent.craft then
				local r = config.Recipes[intent.craft]
				c.wood -= r.wood
				c.scrap -= r.scrap
				if intent.craft == "Bow" then
					c.hasBow = true
				elseif intent.craft == "SharpAxe" then
					c.sharpAxe = true
				elseif intent.craft == "Medkit" then
					c.medkits += 1
				elseif intent.craft == "Trap" then
					c.traps += 1
				end
			end
			if intent.medkit and c.medkits > 0 then
				c.medkits -= 1
				c.hp = math.min(c.maxHp, c.hp + Cb.Medkit.heal)
			end
			if intent.trap and c.traps > 0 then
				c.traps -= 1
				-- a placed trap catches the chaser half the time
				local target = intent.targetId and contestants[intent.targetId]
				if target and target.alive and rng:next() < 0.5 then
					damage(target, Cb.Trap.damage, t, c)
				end
			end
			local speed = Cb.WalkSpeed
			if c.giantUntil > t then
				speed *= Cb.GiantSpeedMult
			end
			if lowGravUntil > t then
				speed *= 1.1
			end
			if intent.moveX and intent.moveZ then
				local dx, dz = intent.moveX - c.x, intent.moveZ - c.z
				local d = math.sqrt(dx * dx + dz * dz)
				local step = math.min(d, speed * dt)
				if d > 0.01 then
					c.x += dx / d * step
					c.z += dz / d * step
				end
			end
			-- attacks (expected-value combat with a hit roll)
			if intent.attack and intent.targetId then
				local target = contestants[intent.targetId]
				if target and target.alive then
					local d = math.sqrt((target.x - c.x) ^ 2 + (target.z - c.z) ^ 2)
					local mult = (if c.giantUntil > t then Cb.GiantDamageMult else 1)
					if target.role ~= "stagehand" then
						mult *= Zone.heat(Cb.Heat, t) -- studio padding never protects the Stagehand
					end
					if c.role == "stagehand" then
						mult *= 0.3
					end
					if intent.attack == "melee" and d <= brainCfg.meleeRange then
						local w = if c.sharpAxe then Cb.SharpAxe else Cb.Axe
						if rng:next() < SIM_MELEE_HIT then
							damage(target, w.damage * mult * dt / w.cooldown, t, c)
						end
					elseif intent.attack == "bow" and c.hasBow and d <= brainCfg.bowRange then
						if rng:next() < math.max(0.1, SIM_BOW_HIT - d / 200) then
							damage(target, Cb.Bow.damage * mult * dt / Cb.Bow.cooldown, t, c)
						end
					end
					if c == focus then
						beat(t, "action")
					end
				end
			end
		end

		-- chests
		for _, ch in chests do
			if ch.respawnAt <= t then
				for _, c in alive do
					if
						c.alive
						and (c.x - ch.x) ^ 2 + (c.z - ch.z) ^ 2 <= M.ChestPickupRange ^ 2 + (Cb.WalkSpeed * dt) ^ 2
					then
						local L = config.Loot
						if rng:next() < L.Wood.chance then
							c.wood += rng:int(L.Wood.min, L.Wood.max)
						end
						if rng:next() < L.Scrap.chance then
							c.scrap += rng:int(L.Scrap.min, L.Scrap.max)
						end
						if rng:next() < L.Medkit.chance then
							c.medkits += 1
						end
						ch.respawnAt = t + M.ChestRespawnSeconds
						ch.x, ch.z = placeChest(zoneR)
						if c == focus then
							beat(t, "reward")
						end
						break
					end
				end
			end
		end

		-- supply drop pickup
		local sup = supply
		if sup then
			for _, c in alive do
				if c.alive and (c.x - sup.x) ^ 2 + (c.z - sup.z) ^ 2 <= 36 + (Cb.WalkSpeed * dt) ^ 2 then
					c.hasBow, c.sharpAxe = true, true
					c.medkits += 1
					supply = nil
					if c == focus then
						beat(t, "reward")
					end
					break
				end
			end
		end

		-- meteors
		for i = #meteors, 1, -1 do
			local m = meteors[i]
			if m.at <= t then
				table.remove(meteors, i)
				local cfgM = config.Director.Meteor
				for _, c in alive do
					local d2 = (c.x - m.x) ^ 2 + (c.z - m.z) ^ 2
					if d2 <= cfgM.radius ^ 2 and rng:next() < 0.4 then -- telegraph lets most dodge
						damage(c, cfgM.damage, t, nil)
					end
					if d2 <= 25 ^ 2 and c.alive then
						c.lastEncounter = t
					end
				end
			end
		end

		-- zone damage and regen
		local zoneDps = Zone.damagePerSecond(config.Zone, t)
		for _, c in alive do
			if c.alive then
				if c.x * c.x + c.z * c.z > zoneR * zoneR then
					damage(c, zoneDps * dt, t, nil)
				elseif t - c.lastDamaged >= Cb.RegenDelay then
					c.hp = math.min(c.maxHp, c.hp + Cb.RegenPerSecond * dt)
				end
				if c.giantUntil > 0 and c.giantUntil <= t then
					c.giantUntil = -1
					c.maxHp -= Cb.GiantBonusHealth
					c.hp = math.min(c.hp, c.maxHp)
				end
			end
		end

		-- encounters
		alive = aliveList()
		local engagedCount = 0
		local range2 = M.EncounterRange ^ 2
		for i = 1, #alive do
			alive[i].engaged = false
		end
		for i = 1, #alive do
			local a = alive[i]
			for j = i + 1, #alive do
				local b = alive[j]
				if a.faction ~= b.faction and (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 <= range2 then
					a.engaged, b.engaged = true, true
				end
			end
			if supply then
				local s = supply :: { x: number, z: number }
				if (a.x - s.x) ^ 2 + (a.z - s.z) ^ 2 <= range2 then
					a.engaged = true
				end
			end
		end
		local coldest = 0
		for _, c in alive do
			if c.engaged then
				engagedCount += 1
				if c == focus then
					beat(t, "action") -- in a fight (stand-off, chase or trade)
				end
				c.lastEncounter = t
			end
			local gap = t - c.lastEncounter
			c.maxGap = math.max(c.maxGap, gap)
			coldest = math.max(coldest, gap)
		end

		-- end check
		if aliveFactions() <= 1 then
			break
		end

		-- bot Director
		Director.tick(config.Director, director, dt)
		local pick = DirectorAI.choose(Director, config.Director, director, {
			now = t,
			alive = #alive,
			coldestSeconds = coldest,
			recentEncounters = engagedCount,
			zoneRadius = zoneR,
			matchSeconds = t,
		}, rng)
		if pick then
			Director.fire(config.Director, director, pick, t, false)
			fireEvent(pick, t, zoneR)
			beat(t, "action") -- every contestant and spectator reacts to a broadcast event
		end

		-- audience vote (eliminated contestants pick a free event)
		if t >= nextVoteAt then
			nextVoteAt = t + config.Votes.Interval
			if #placementOrder > 0 then
				local options = {}
				for _, id in config.Director.EventOrder do
					if t >= (director.readyAt[id] or -math.huge) and id ~= "SuddenDeath" then
						table.insert(options, id)
					end
				end
				if #options > 0 then
					local id = rng:pick(options)
					Director.fire(config.Director, director, id, t, true)
					fireEvent(id, t, zoneR)
					audienceEvents += 1
				end
				if not focus.alive then
					beat(t, "action") -- the rookie votes as a spectator
				end
			end
		end
	end

	-- final ranking: survivors by hp, then the eliminated in reverse order
	local survivors = aliveList()
	table.sort(survivors, function(a: C, b: C)
		return a.hp > b.hp
	end)
	local ranking: { C } = {}
	for _, c in survivors do
		table.insert(ranking, c)
	end
	for _, c in placementOrder do
		table.insert(ranking, c)
	end
	local focusPlacement = n
	for i, c in ranking do
		if c == focus then
			focusPlacement = i
		end
	end
	-- a rookie whose Co-Star wins shares the win
	if opts.focusRookie and ranking[1] and ranking[1].faction == focus.faction then
		focusPlacement = 1
	end
	beat(t, "reward")

	local maxColdGap = 0
	for _, c in contestants do
		maxColdGap = math.max(maxColdGap, c.maxGap)
	end
	return {
		duration = t,
		directorEvents = director.eventsFired,
		audienceEvents = audienceEvents,
		maxColdGap = maxColdGap,
		winnerFaction = if ranking[1] then ranking[1].faction else 0,
		focusPlacement = focusPlacement,
		focusKills = focus.kills,
		focusSurvived = focus.diedAt or t,
		focusFirstKillAt = focusFirstKillAt,
		beats = beats,
		eventLog = eventLog,
		deaths = deaths,
	} :: any
end

return MatchSim
