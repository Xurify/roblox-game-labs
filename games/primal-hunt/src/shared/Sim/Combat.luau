--!strict
-- Pure combat rules shared by the live server and the Lune match sim:
-- health, armor, shields, weak-point crystals, downed/revive, evolution.
-- Config is passed in; no Roblox globals.

export type Fighter = {
	id: string,
	side: string, -- "hunter" | "monster"
	role: string, -- hunter role or monster species
	hp: number,
	maxHp: number,
	armor: number,
	maxArmor: number,
	state: string, -- "up" | "downed" | "out" | "dead"
	stage: number,
	evo: number,
	evolvingUntil: number,
	cocoonHp: number,
	cocoonMax: number,
	hadCocoon: boolean,
	reduce: number,
	reduceUntil: number,
	invulnUntil: number,
	buffs: { [string]: number },
	lastHitAt: number,
	downedAt: number,
	outAt: number,
	crystals: { number },
	staggerUntil: number,
	stealthUntil: number,
	slowUntil: number, -- harpooned: dragging a line
	trappedUntil: number,
	perks: { [string]: boolean },
	mutation: string?,
	power: number, -- Chaos Mode scaling for HP, armor and outgoing damage
	-- stats for rewards
	damageDealt: number,
	revives: number,
	downs: number,
	kills: number,
}

export type DamageResult = {
	dealt: number,
	toArmor: number,
	toHp: number,
	crystalBroken: boolean,
	cocoonBroken: boolean,
	downed: boolean,
	killed: boolean,
}

local Combat = {}

local function blank(id: string, side: string, role: string): Fighter
	return {
		id = id,
		side = side,
		role = role,
		hp = 1,
		maxHp = 1,
		armor = 0,
		maxArmor = 0,
		state = "up",
		stage = 1,
		evo = 0,
		evolvingUntil = -1,
		cocoonHp = 0,
		cocoonMax = 0,
		hadCocoon = false,
		reduce = 0,
		reduceUntil = -1,
		invulnUntil = -1,
		buffs = {},
		lastHitAt = -1000,
		downedAt = -1,
		outAt = -1,
		crystals = {},
		staggerUntil = -1,
		stealthUntil = -1,
		slowUntil = -1,
		trappedUntil = -1,
		perks = {},
		mutation = nil,
		power = 1,
		damageDealt = 0,
		revives = 0,
		downs = 0,
		kills = 0,
	}
end

function Combat.newHunter(cfg: any, id: string, role: string): Fighter
	local f = blank(id, "hunter", role)
	local hp = cfg.Roles[role].Hp
	f.hp, f.maxHp = hp, hp
	return f
end

function Combat.stageStats(cfg: any, species: string, stage: number): any
	return cfg.Species[species].Stages[math.clamp(stage, 1, 3)]
end

function Combat.armorMult(f: Fighter): number
	return if f.perks.Bastion or f.perks.Umbral then 1.2 else 1
end

function Combat.newMonster(cfg: any, id: string, species: string, stage: number?, power: number?): Fighter
	local f = blank(id, "monster", species)
	f.stage = stage or 1
	f.power = power or 1
	local s = Combat.stageStats(cfg, species, f.stage)
	f.hp, f.maxHp = s.Hp * f.power, s.Hp * f.power
	f.maxArmor = s.Armor * f.power
	f.armor = f.maxArmor
	if f.stage >= 3 then
		for i = 1, cfg.Weakpoints.Count do
			f.crystals[i] = cfg.Weakpoints.Hp
		end
	end
	return f
end

function Combat.isUp(f: Fighter): boolean
	return f.state == "up"
end

function Combat.hasBuff(f: Fighter, buff: string, now: number): boolean
	local untilT = f.buffs[buff]
	return untilT ~= nil and untilT > now
end

function Combat.giveBuff(cfg: any, f: Fighter, buff: string, now: number)
	f.buffs[buff] = now + cfg.Buffs[buff].Duration
end

-- Damage multiplier for an attacker (fury buff, perks).
function Combat.outgoingMult(cfg: any, f: Fighter, now: number): number
	local m = f.power
	if Combat.hasBuff(f, "Fury", now) then
		m *= cfg.Buffs.Fury.Damage
	end
	return m
end

function Combat.meleeDamage(cfg: any, f: Fighter): number
	local s = Combat.stageStats(cfg, f.role, f.stage)
	local d = s.Melee
	if f.perks.Frenzy or f.perks.Talon then
		d *= 1.15
	end
	return d
end

function Combat.abilityDamage(cfg: any, f: Fighter, ability: string): number
	local a = cfg.Species[f.role].Abilities[ability]
	local d = a.Damage[math.clamp(f.stage, 1, 3)]
	if ability == "Breath" and (f.perks.Magma or f.perks.Echo) then
		d *= 1.25
	end
	return d
end

function Combat.abilityCooldown(cfg: any, f: Fighter, ability: string): number
	local cd = cfg.Species[f.role].Abilities[ability].Cooldown
	if ability == "Pounce" then
		if f.perks.Spring then
			cd -= 3
		elseif f.perks.Draft then
			cd -= 2
		end
	end
	return cd
end

function Combat.speed(cfg: any, f: Fighter, now: number): number
	local base
	if f.side == "monster" then
		base = Combat.stageStats(cfg, f.role, f.stage).Speed
	else
		base = cfg.Hunter.Speed
	end
	if Combat.hasBuff(f, "Swift", now) then
		base *= cfg.Buffs.Swift.Speed
	end
	if now < f.slowUntil then
		base *= cfg.Harpoon.Slow[f.stage] or 0.5
	end
	if f.state == "downed" then
		base = 4
	end
	return base
end

-- Apply damage. opts.crystal (index) routes the hit into a weak-point crystal.
function Combat.applyDamage(
	cfg: any,
	f: Fighter,
	amount: number,
	now: number,
	crystal: number?,
	floor: number?, -- share of its health it cannot lose yet
	canBreakCocoon: boolean? -- false on the first rookie cocoon so the first hunt guarantees growth
): DamageResult
	local result: DamageResult = {
		dealt = 0,
		toArmor = 0,
		toHp = 0,
		crystalBroken = false,
		cocoonBroken = false,
		downed = false,
		killed = false,
	}
	if f.state ~= "up" or amount <= 0 or now < f.invulnUntil then
		return result
	end
	local dmg = amount
	if now < f.reduceUntil then
		dmg *= (1 - f.reduce)
	end
	if Combat.hasBuff(f, "Ironhide", now) then
		dmg *= (1 - cfg.Buffs.Ironhide.Reduce)
	end
	if f.side == "monster" and now < f.evolvingUntil then
		dmg *= 1.25 -- cocoon is a burst window
		if canBreakCocoon ~= false and f.cocoonHp > 0 then
			f.cocoonHp -= dmg
			if f.cocoonHp <= 0 then
				f.cocoonHp = 0
				f.evolvingUntil = -1
				f.staggerUntil = math.max(f.staggerUntil, now + (cfg.Monster.CocoonStagger or 3.5))
				f.armor = 0
				f.evo = math.floor(Combat.evoNeeded(cfg, f) * 0.45)
				result.cocoonBroken = true
			end
		end
	end
	f.lastHitAt = now
	result.dealt = dmg

	if f.side == "monster" and crystal ~= nil and f.crystals[crystal] ~= nil and f.crystals[crystal] > 0 then
		f.crystals[crystal] -= dmg
		if f.crystals[crystal] <= 0 then
			f.crystals[crystal] = 0
			result.crystalBroken = true
			f.staggerUntil = now + cfg.Weakpoints.StaggerSeconds
			local bonus = cfg.Weakpoints.BonusDamage
			f.hp -= bonus
			result.toHp += bonus
		end
	else
		if f.armor > 0 then
			local a = math.min(f.armor, dmg)
			f.armor -= a
			dmg -= a
			result.toArmor = a
		end
		if dmg > 0 then
			f.hp -= dmg
			result.toHp += dmg
		end
	end

	if floor then
		f.hp = math.max(f.hp, f.maxHp * floor)
	end
	if f.hp <= 0 then
		f.hp = 0
		if f.side == "hunter" then
			f.state = "downed"
			f.downedAt = now
			result.downed = true
		else
			f.state = "dead"
			result.killed = true
		end
	end
	return result
end

-- Weapon damage falls off past 25 studs, down to 45% at max range (rewards closing in).
function Combat.falloff(distance: number, range: number): number
	if distance <= 25 then
		return 1
	end
	if distance > range then
		return 0
	end
	return 1 - 0.55 * (distance - 25) / math.max(1, range - 25)
end

function Combat.heal(f: Fighter, amount: number)
	if f.state == "up" then
		f.hp = math.min(f.maxHp, f.hp + amount)
	end
end

function Combat.revive(f: Fighter)
	if f.state == "downed" then
		f.state = "up"
		f.hp = math.floor(f.maxHp * 0.4)
		f.downedAt = -1
	end
end

function Combat.respawn(f: Fighter, now: number)
	f.state = "up"
	f.hp = f.maxHp
	f.downedAt = -1
	f.outAt = -1
	f.invulnUntil = now + 3
end

-- Per-tick upkeep. Returns "out" when a downed hunter bleeds out this tick.
function Combat.tick(cfg: any, f: Fighter, now: number, dt: number): string?
	if f.side == "monster" then
		if f.state == "up" and now - f.lastHitAt >= cfg.Monster.ArmorRegenDelay then
			f.armor = math.min(f.maxArmor, f.armor + cfg.Monster.ArmorRegen * dt)
		end
		return nil
	end
	if f.state == "downed" and now - f.downedAt >= cfg.Match.BleedOut then
		f.state = "out"
		f.outAt = now
		return "out"
	end
	return nil
end

function Combat.evoNeeded(cfg: any, f: Fighter): number
	return cfg.Evo.Needed[f.stage] or math.huge
end

-- Adds evo points. Returns true when the monster can evolve.
function Combat.addEvo(cfg: any, f: Fighter, amount: number, bloodMoon: boolean): boolean
	if f.stage >= 3 then
		return false
	end
	local mult = if bloodMoon then cfg.Evo.BloodMoonMult else 1
	f.evo = math.min(Combat.evoNeeded(cfg, f), f.evo + amount * mult)
	return f.evo >= Combat.evoNeeded(cfg, f)
end

function Combat.canEvolve(cfg: any, f: Fighter): boolean
	return f.stage < 3 and f.evo >= Combat.evoNeeded(cfg, f)
end

-- Starts the evolve cocoon; finishEvolve applies the stage-up.
function Combat.startEvolve(cfg: any, f: Fighter, now: number)
	f.evolvingUntil = now + cfg.Monster.EvolveSeconds
	f.cocoonMax = math.max(1, math.floor(f.maxHp * (cfg.Monster.CocoonBreakShare or 0.42)))
	f.cocoonHp = f.cocoonMax
	f.hadCocoon = true
end

-- Distant silhouette readability past 25 m so the beast never reads as a dark blob between trunks.
function Combat.distantGlow(distance: number, hitFlash: number): (number, number)
	local far = math.clamp((distance - 15) / 25, 0, 1)
	local fillTransparency = 1 - math.max(hitFlash * 0.5, far * 0.38)
	local outlineTransparency = math.max(0.02, 0.3 - hitFlash * 0.3 - far * 0.28)
	return fillTransparency, outlineTransparency
end

function Combat.finishEvolve(cfg: any, f: Fighter, perk: string?)
	local hpRatio = f.hp / f.maxHp
	f.stage = math.min(3, f.stage + 1)
	f.evo = 0
	f.evolvingUntil = -1
	if perk then
		f.perks[perk] = true
	end
	local s = Combat.stageStats(cfg, f.role, f.stage)
	f.maxHp = s.Hp * f.power
	f.hp = math.max(1, math.floor(f.maxHp * math.min(1, hpRatio + 0.15)))
	f.maxArmor = s.Armor * f.power * Combat.armorMult(f)
	f.armor = f.maxArmor
	if f.stage >= 3 then
		for i = 1, cfg.Weakpoints.Count do
			f.crystals[i] = cfg.Weakpoints.Hp
		end
	end
end

function Combat.liveCrystal(f: Fighter): number?
	for i, hp in f.crystals do
		if hp > 0 then
			return i
		end
	end
	return nil
end

-- True when no hunter is standing (all downed or out): a squad wipe.
function Combat.squadWiped(hunters: { Fighter }): boolean
	if #hunters == 0 then
		return false
	end
	for _, h in hunters do
		if h.state == "up" then
			return false
		end
	end
	return true
end

return Combat
