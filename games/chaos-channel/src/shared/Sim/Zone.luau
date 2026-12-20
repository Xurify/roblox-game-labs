--!strict
-- Shrinking arena. Radius follows a keyed schedule; Sudden Death events multiply it.

export type ZoneCfg = {
	Schedule: { { t: number, r: number } },
	DamagePerSecond: number,
	LateDamagePerSecond: number,
	LateAfter: number,
	SuddenDeathFactor: number,
	MinRadius: number,
}

local Zone = {}

function Zone.scheduledRadius(cfg: ZoneCfg, t: number): number
	local keys = cfg.Schedule
	if t <= keys[1].t then
		return keys[1].r
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t >= a.t and t <= b.t then
			local alpha = (t - a.t) / math.max(b.t - a.t, 1e-6)
			return a.r + (b.r - a.r) * alpha
		end
	end
	return keys[#keys].r
end

-- multiplier: product of applied Sudden Death factors (1 if none)
function Zone.radius(cfg: ZoneCfg, t: number, multiplier: number): number
	return math.max(cfg.MinRadius, Zone.scheduledRadius(cfg, t) * multiplier)
end

function Zone.damagePerSecond(cfg: ZoneCfg, t: number): number
	return if t >= cfg.LateAfter then cfg.LateDamagePerSecond else cfg.DamagePerSecond
end

-- Ease a live multiplier toward its target so Sudden Death squeezes over a few seconds.
function Zone.approach(current: number, target: number, dt: number, lerpSeconds: number): number
	if current <= target then
		return target
	end
	local step = (1 - target) * dt / math.max(lerpSeconds, 1e-3)
	return math.max(target, current - step)
end

-- Show Heat: damage multiplier for contestant attacks at episode time t.
function Zone.heat(heat: { startMult: number, endMult: number, rampFrom: number, rampTo: number }, t: number): number
	local a = math.clamp((t - heat.rampFrom) / math.max(heat.rampTo - heat.rampFrom, 1), 0, 1)
	return heat.startMult + (heat.endMult - heat.startMult) * a
end

return Zone
