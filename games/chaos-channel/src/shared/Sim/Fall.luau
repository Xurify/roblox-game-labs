--!strict
-- Falling scenery: who can push a set wall over, who stands where it lands, and how it tips.
-- Everything is in the wall's own space: x along it, z through it, the wall standing at z = 0.
local Fall = {}

export type Cfg = {
	Reach: number, -- how close a mallet has to be
	WarnSeconds: number, -- the wobble, when people still have time to run
	DropSeconds: number,
	DownSeconds: number, -- how long it lies there
	RaiseSeconds: number,
	Rest: number?, -- how far it tips; a card comes to lie on the next one, not flat
}
export type Card = { Damage: number, WarnSeconds: number, DropSeconds: number, Lean: number }
export type Set = {
	Reach: number,
	WarnSeconds: number,
	DropSeconds: number,
	DownSeconds: number,
	RaiseSeconds: number,
	Card: Card,
}

-- A wall that another one fell against goes at once; `link` counts from the one somebody hit (0).
function Fall.timing(set: Set, card: boolean, link: number): Cfg
	local warn = if card then set.Card.WarnSeconds else set.WarnSeconds
	return {
		Reach = set.Reach,
		WarnSeconds = if link <= 0 then warn elseif card then 0.02 else 0.2,
		DropSeconds = if card then set.Card.DropSeconds else set.DropSeconds,
		DownSeconds = set.DownSeconds,
		RaiseSeconds = set.RaiseSeconds,
		Rest = if card then math.pi / 2 - set.Card.Lean else nil,
	}
end

local LEAN, CURVE = 0.06, 2.3

-- Seconds until something this tall touches the next piece, `gap` studs on. Nil when it falls short.
function Fall.touches(cfg: Cfg, height: number, gap: number): number?
	if gap >= height then
		return nil
	end
	local flat = cfg.Rest or math.pi / 2
	local u = math.clamp((math.asin(gap / height) - LEAN) / (flat - LEAN), 0, 1)
	return cfg.WarnSeconds + cfg.DropSeconds * u ^ (1 / CURVE)
end

-- Which way it goes when hit from (x, z): away from whoever hit it. Nil when out of reach.
function Fall.push(x: number, z: number, halfWidth: number, reach: number): number?
	if math.abs(x) > halfWidth + 1.5 or math.abs(z) > reach then
		return nil
	end
	return if z > 0 then -1 else 1
end

-- Does the wall stand between two points?
function Fall.between(ax: number, az: number, bx: number, bz: number, halfWidth: number): boolean
	if az * bz >= 0 then
		return false
	end
	local u = az / (az - bz)
	return math.abs(ax + (bx - ax) * u) <= halfWidth
end

function Fall.under(x: number, z: number, side: number, halfWidth: number, height: number): boolean
	local out = z * side
	return math.abs(x) <= halfWidth + 0.8 and out >= 0 and out <= height + 0.8
end

function Fall.landsAt(cfg: Cfg): number
	return cfg.WarnSeconds + cfg.DropSeconds
end

-- Tip in radians, `t` seconds after the hit: a wobble that leans further each time, the drop, two small bounces.
function Fall.tip(cfg: Cfg, t: number): number
	if t <= 0 then
		return 0
	end
	local flat = cfg.Rest or math.pi / 2
	if t < cfg.WarnSeconds then
		local u = t / cfg.WarnSeconds
		return math.sin(u * math.pi * 3.5) * 0.05 * (1 - u * 0.4) + 0.06 * u * u + 0.03 * u * u
	end
	local u = (t - cfg.WarnSeconds) / cfg.DropSeconds
	if u < 1 then
		return LEAN + (flat - LEAN) * u ^ CURVE
	end
	local after = t - cfg.WarnSeconds - cfg.DropSeconds
	local raise = after - cfg.DownSeconds
	if raise > 0 then
		local k = math.min(1, raise / cfg.RaiseSeconds)
		return flat * (1 - k * k * (3 - 2 * k))
	end
	if after < 0.42 then
		return flat - math.abs(math.sin(after / 0.21 * math.pi)) * 0.1 * (1 - after / 0.42)
	end
	return flat
end

return Fall
