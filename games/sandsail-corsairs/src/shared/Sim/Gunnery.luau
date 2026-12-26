--!strict
-- The enemy's marked volley, and what a beating does to a walker's legs.
-- A raider picks the patch of sand you will be standing on if you hold your course, marks it, waits, then fires at
-- the patch and never corrects. Hold course and it lands; brake or turn and it does not.

export type Mark = { x: number, z: number }
type State = { x: number, z: number, heading: number, speed: number }

local Gunnery = {}

function Gunnery.flight(distance: number, ballSpeed: number): number
	return math.max(0.18, distance / ballSpeed)
end

-- Where a ship on a straight course will be after `secs`.
function Gunnery.mark(s: State, secs: number): Mark
	return { x = s.x + math.sin(s.heading) * s.speed * secs, z = s.z + math.cos(s.heading) * s.speed * secs }
end

function Gunnery.caught(m: Mark, x: number, z: number, radius: number): boolean
	return math.sqrt((x - m.x) ^ 2 + (z - m.z) ^ 2) <= radius
end

-- Marked volleys come less often than the guns reload. They hit harder to match, so holding still costs the same.
function Gunnery.cycle(reload: number, warn: number, rest: number): (number, number)
	local every = math.max(reload, warn + rest)
	return every, every / math.max(0.1, reload)
end

-- Legs shot away at this much hull. A walker always keeps one leg on each side to stand on.
function Gunnery.legsLost(hull: number, pairsOfLegs: number, steps: { number }): number
	local n = 0
	for _, at in steps do
		if hull <= at then
			n += 1
		end
	end
	return math.min(n, math.max(0, pairsOfLegs * 2 - 2))
end

function Gunnery.limp(lost: number, perLeg: number): number
	return math.max(0.5, 1 - lost * perLeg)
end

-- Returns how many legs this shot just snapped off (0 if no threshold was crossed).
function Gunnery.legHit(beforeHull: number, afterHull: number, pairsOfLegs: number, steps: { number }): number
	local beforeLost = Gunnery.legsLost(beforeHull, pairsOfLegs, steps)
	local afterLost = Gunnery.legsLost(afterHull, pairsOfLegs, steps)
	return math.max(0, afterLost - beforeLost)
end

-- Down to the last pair of legs: it crawls, and it can be walked over.
function Gunnery.lame(hull: number, steps: { number }): boolean
	return hull > 0 and hull <= steps[#steps]
end

type Reach = { Speed: number, Ahead: number, Behind: number, Across: number }
-- Is the walker's own stride about to come down on something at x, z?
function Gunnery.tramples(s: State, x: number, z: number, reach: Reach): boolean
	if s.speed < reach.Speed then
		return false
	end
	local fx, fz = math.sin(s.heading), math.cos(s.heading)
	local dx, dz = x - s.x, z - s.z
	local ahead, across = dx * fx + dz * fz, dx * fz - dz * fx
	return ahead <= reach.Ahead and ahead >= -reach.Behind and math.abs(across) <= reach.Across
end

return Gunnery
