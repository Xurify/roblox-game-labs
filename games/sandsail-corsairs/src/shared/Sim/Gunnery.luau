--!strict
-- The enemy's marked volley.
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

return Gunnery
