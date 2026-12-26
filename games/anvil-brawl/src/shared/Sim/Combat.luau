--!strict
-- Enemy scaling, wave composition, boss stats, rewards and the swing roll.

local Combat = {}

export type Enemy = { kind: string, hp: number, dmg: number, speed: number, scrap: number, xp: number, size: number }

function Combat.enemy(kind: string, wave: number, cfg: any): Enemy
	local def = cfg.Enemies[kind]
	local g = 1 + cfg.Waves.HpGrowth * (wave - 1)
	return {
		kind = kind,
		hp = math.floor(def.hp * g),
		dmg = math.floor(def.dmg * (1 + 0.08 * (wave - 1))),
		speed = def.speed,
		scrap = if def.scrap > 0 then def.scrap + math.floor(wave / 12) else 0,
		xp = def.xp + math.floor(wave / 3),
		size = def.size,
	}
end

-- Squadmates soften foes up but leave the finishing to you: once they have half the kills, or when the foe is
-- a boss, their blows stop at a last sliver of health. Returns the damage that is allowed through.
function Combat.allyBlow(
	amount: number,
	hp: number,
	maxHp: number,
	allyKills: number,
	heroKills: number,
	boss: boolean,
	cfg: any
): number
	if not boss and allyKills <= heroKills then
		return amount
	end
	return math.max(0, math.min(amount, hp - maxHp * cfg.Waves.AllyLeaves))
end

-- How many foes ignore the squad and come for each player.
function Combat.hunters(wave: number, cfg: any): number
	local h = cfg.Waves.Hunters
	return h[math.clamp(wave, 1, #h)]
end
function Combat.hunterBite(wave: number, firstRun: boolean, cfg: any): number
	local h = cfg.Waves.HunterBite
	local bite = h[math.clamp(wave, 1, #h)]
	return if firstRun then math.min(bite, cfg.Waves.FirstBite) else bite
end

function Combat.isBossWave(wave: number, cfg: any): boolean
	return wave % cfg.Waves.BossEvery == 0
end

-- Kinds to spawn for a wave. headcount = humans + bots in the squad.
function Combat.wave(wave: number, headcount: number, cfg: any): { string }
	local w = cfg.Waves
	local n = w.BaseCount + math.floor(wave * w.CountGrowth + (headcount - 1) * w.HeadcountExtra)
	local kinds: { string } = {}
	for i = 1, n do
		if wave >= 3 and i % 4 == 0 then
			table.insert(kinds, "brute")
		elseif wave >= 2 and i % 3 == 0 then
			table.insert(kinds, "imp")
		else
			table.insert(kinds, "golem")
		end
		-- The swarm runs in between the heavies, in knots of up to four.
		if i <= 3 then
			local swarm = math.min(w.SwarmMax, w.SwarmBase + wave)
			for _ = 1, math.floor(swarm / math.min(3, n)) do
				table.insert(kinds, "scrapling")
			end
		end
	end
	return kinds
end

function Combat.boss(tier: number, headcount: number, cfg: any): { hp: number, dmg: number, name: string, ore: string }
	local b = cfg.Bosses[math.clamp(tier, 1, #cfg.Bosses)]
	return {
		hp = math.floor(b.hp * (1 + 0.35 * (headcount - 1))),
		dmg = b.dmg,
		name = b.name,
		ore = b.ore,
	}
end

-- Mini-boss that appears every BossEvery waves inside the Wave Pit.
function Combat.pitBoss(wave: number, headcount: number, cfg: any): number
	return math.floor(Combat.boss(1, headcount, cfg).hp * (1 + cfg.Waves.HpGrowth * (wave - 1)) * 0.25)
end

function Combat.pitBossReward(wave: number, cfg: any): (number, number)
	return cfg.BossReward.PitScrap + 2 * wave, cfg.BossReward.PitXp + 4 * wave
end

function Combat.bossReward(tier: number, cfg: any): (number, number)
	return cfg.BossReward.Scrap * tier, cfg.BossReward.Xp * tier
end

function Combat.waveClear(wave: number, cfg: any): (number, number)
	return cfg.Waves.ClearScrap * wave, cfg.Waves.ClearXp * wave
end

function Combat.coopMult(humans: number, cfg: any): number
	return math.min(cfg.Coop.MaxMult, 1 + cfg.Coop.PerExtraHuman * math.max(0, humans - 1))
end

-- One swing against one target. roll in [0,1).
function Combat.hit(damage: number, crit: number, roll: number, cfg: any): (number, boolean)
	if roll < crit then
		return damage * cfg.Swing.CritMult, true
	end
	return damage, false
end

-- A foe you finish off flies on as a cannonball. Its path bends (never more than the cone allows) onto the
-- nearest foe ahead, so lining up two of them is all the aim it takes. Flat, unit in and out.
function Combat.bowl(dx: number, dz: number, foes: { { x: number, z: number } }, cfg: any): (number, number)
	local cosMax = math.cos(math.rad(cfg.Cannon.Cone))
	local best, bx, bz = math.huge, dx, dz
	for _, o in foes do
		local d = math.sqrt(o.x * o.x + o.z * o.z)
		if d > 0.1 and d < cfg.Cannon.Range and d < best and (o.x * dx + o.z * dz) / d >= cosMax then
			best, bx, bz = d, o.x / d, o.z / d
		end
	end
	return bx, bz
end

-- Has the ring lost this body? Offset from the ring's centre: under the floor, past the rail, or no real number.
function Combat.astray(x: number, y: number, z: number, radius: number): boolean
	local far = math.sqrt(x * x + z * z)
	return not (y > -8 and far <= radius + 4)
end

-- Run loot lost on death: only the unbanked part, never gear.
function Combat.deathLoss(unbanked: number, cfg: any): number
	return math.floor(unbanked * cfg.Waves.DeathLoss)
end

-- Is this foe's weapon still up, big enough a lift to be broken, and its last break long enough ago?
function Combat.breaks(now: number, landsAt: number?, windUp: number?, brokenAt: number?, cfg: any): boolean
	return landsAt ~= nil
		and now < landsAt
		and (windUp or 0) >= cfg.Clang.WindUp
		and now - (brokenAt or -math.huge) >= cfg.Clang.Guard
end

-- When a rival lifts its hammer: right behind a swing you wasted, or once it has waited long enough.
function Combat.opens(sinceTheirSwing: number, waited: number, patience: number, cfg: any): boolean
	return sinceTheirSwing <= cfg.Clang.Punish or waited >= patience
end

-- Tracks consecutive rapid swings from a target. On the Nth swing in a row (ReadAfter),
-- the rival has your rhythm and punishes immediately with a faster, harder counter.
function Combat.rhythm(
	mash: number,
	lastSwing: number,
	sawSwing: number,
	targetCooldown: number,
	cfg: any
): (number, number, boolean)
	local nextMash = mash
	local nextSaw = sawSwing
	if lastSwing > sawSwing then
		local beat = targetCooldown + 0.35
		nextMash = if sawSwing > 0 and (lastSwing - sawSwing) < beat then mash + 1 else 1
		nextSaw = lastSwing
	end
	return nextMash, nextSaw, nextMash >= cfg.Clang.ReadAfter
end

function Combat.punishStats(basePower: number, isRead: boolean, cfg: any): (number, number)
	if isRead then
		return cfg.Clang.ReadWindUp, basePower * cfg.Clang.ReadMult
	end
	return cfg.Clang.DuelWindUp, basePower
end

return Combat
