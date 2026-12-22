--!strict
-- Tickle: the sneeze meter. When the Collector leans in close his dust gets up your nose. Pinch in time or
-- sneeze, and he hears it. Pure numbers: the server owns the meter and passes time and distance in.

local Tickle = {}

export type State = { level: number, lastPinch: number }

function Tickle.new(): State
	return { level = 0, lastPinch = -10 }
end

-- Advances the meter. Returns true on the frame it turns into a sneeze.
-- `cap` holds it just short of a sneeze: a newcomer's first sniff is always a near miss.
function Tickle.step(
	cfg: any,
	s: State,
	dt: number,
	distance: number,
	sniffing: boolean,
	rookie: boolean,
	cap: number?
): boolean
	local c = cfg.Tickle
	if distance > c.Reach then
		s.level = math.max(0, s.level - c.Fade * dt)
		return false
	end
	local rate = if sniffing then c.SniffRate else c.NearRate
	if rookie then
		rate *= c.RookieScale
	end
	s.level += rate * dt
	if cap and s.level > cap then
		s.level = cap
	end
	if s.level >= 1 then
		s.level = 0
		return true
	end
	return false
end

-- One pinch. Pinches faster than the gap do nothing, so holding a macro gains nothing.
function Tickle.pinch(cfg: any, s: State, now: number): boolean
	local c = cfg.Tickle
	if s.level <= 0 or now - s.lastPinch < c.PinchGap then
		return false
	end
	s.lastPinch = now
	s.level = math.max(0, s.level - c.Pinch)
	return true
end

return Tickle
