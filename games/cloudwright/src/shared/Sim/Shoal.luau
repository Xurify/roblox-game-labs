--!strict
-- A shoal of silver cloud-fish. Plough through it low and fast and it runs with the ship, fish leaping
-- over the rail one after another for as long as the captain holds the skim.

export type Rules = {
	Fish: number,
	Reach: number,
	MinSkim: number,
	MinSpeed: number,
	GapFirst: number,
	GapLast: number,
	Grace: number,
	Each: number,
	Whole: number,
	Lead: number,
}
export type State = {
	x: number,
	z: number,
	left: number,
	landed: number,
	riding: boolean,
	gap: number, -- seconds to the next leap
	slack: number, -- seconds since the skim was last held
	over: boolean,
}
-- What the ship is doing, seen from the shoal.
export type Rider = {
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
	skim: number, -- 0..1 from ShipMotion.skim
	pace: number, -- speed as a share of her honest top speed
}

local Shoal = {}

function Shoal.new(rules: Rules, x: number, z: number): State
	return {
		x = x,
		z = z,
		left = rules.Fish,
		landed = 0,
		riding = false,
		gap = rules.GapFirst,
		slack = 0,
		over = false,
	}
end

-- Low and fast enough for fish to leap aboard.
function Shoal.holds(rules: Rules, r: Rider): boolean
	return r.skim >= rules.MinSkim and r.pace >= rules.MinSpeed
end

function Shoal.reaches(rules: Rules, s: State, r: Rider): boolean
	return (r.x - s.x) ^ 2 + (r.z - s.z) ^ 2 <= rules.Reach ^ 2
end

-- The gap shortens fish by fish, so the run builds instead of ticking.
function Shoal.gapAfter(rules: Rules, landed: number): number
	local k = math.clamp(landed / math.max(1, rules.Fish - 2), 0, 1)
	return rules.GapFirst + (rules.GapLast - rules.GapFirst) * k
end

-- Mutates `s`; returns true when a fish leaps aboard on this step.
function Shoal.step(rules: Rules, s: State, r: Rider?, dt: number): boolean
	if s.over or not r then
		if s.riding then
			s.over = true
		end
		return false
	end
	local good = Shoal.holds(rules, r)
	if not s.riding then
		if not (good and Shoal.reaches(rules, s, r)) then
			return false
		end
		s.riding = true
		s.gap = 0.25
	end
	s.x, s.z = r.x + r.dirX * rules.Lead, r.z + r.dirZ * rules.Lead
	if not good then
		s.slack += dt
		s.over = s.slack > rules.Grace
		return false
	end
	s.slack = 0
	s.gap -= dt
	if s.gap > 0 then
		return false
	end
	s.landed += 1
	s.left -= 1
	s.gap = Shoal.gapAfter(rules, s.landed)
	s.over = s.left <= 0
	return true
end

-- Gleam for the catch; the whole shoal pays a bonus.
function Shoal.worth(rules: Rules, landed: number, crateValue: number): number
	if landed <= 0 then
		return 0
	end
	local k = landed * rules.Each + (if landed >= rules.Fish then rules.Whole else 0)
	return math.max(1, math.floor(crateValue * k + 0.5))
end

return Shoal
