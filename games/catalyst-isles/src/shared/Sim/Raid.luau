--!strict
-- Raid boss armor model: raw damage barely scratches armor; only reactions break it.

export type Boss = {
	health: number,
	maxHealth: number,
	armor: number,
	maxArmor: number,
	exposedUntil: number,
}
export type Cfg = {
	RawDamageWhileArmored: number,
	ExposedSeconds: number,
	ExposedMultiplier: number,
	ArmorRegenFraction: number,
}

local Raid = {}

function Raid.new(health: number, armor: number, partySize: number): Boss
	local scale = 0.6 + 0.4 * math.max(1, partySize) / 4
	local hp = math.floor(health * scale)
	return { health = hp, maxHealth = hp, armor = armor, maxArmor = armor, exposedUntil = -1 }
end

function Raid.isExposed(b: Boss, now: number): boolean
	return now < b.exposedUntil
end

-- Armor regrows (to a fraction) when the exposed window ends.
function Raid.tick(cfg: Cfg, b: Boss, now: number)
	if b.armor <= 0 and b.exposedUntil > 0 and now >= b.exposedUntil then
		b.armor = math.max(1, math.floor(b.maxArmor * cfg.ArmorRegenFraction))
		b.exposedUntil = -1
	end
end

-- Returns damage actually dealt.
function Raid.hit(cfg: Cfg, b: Boss, raw: number, now: number): number
	local dealt = raw
	if b.armor > 0 then
		dealt = raw * cfg.RawDamageWhileArmored
	elseif Raid.isExposed(b, now) then
		dealt = raw * cfg.ExposedMultiplier
	end
	b.health = math.max(0, b.health - dealt)
	return dealt
end

-- A reaction landed on the boss: strip armor; opening the exposed window when it hits zero.
function Raid.react(cfg: Cfg, b: Boss, armorBreak: number, damage: number, now: number): number
	if b.armor > 0 and armorBreak > 0 then
		b.armor = math.max(0, b.armor - armorBreak)
		if b.armor == 0 then
			b.exposedUntil = now + cfg.ExposedSeconds
		end
	end
	-- Reaction damage itself ignores armor: reactions are the way in.
	local mult = if Raid.isExposed(b, now) then cfg.ExposedMultiplier else 1
	local dealt = damage * mult
	b.health = math.max(0, b.health - dealt)
	return dealt
end

return Raid
