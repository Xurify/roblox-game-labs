--!strict
-- The rope swing: leap off your ship, snatch the captain's strongbox off a wreck, ride the
-- rope home. Pure rules shared by the server (which pays out) and the client (which draws it).

export type Rules = {
	Reach: number,
	Out: number,
	Grab: number,
	Back: number,
	Refill: number,
	Value: number,
	Clean: number,
	CleanWindow: number,
	Slack: number,
}

local Swing = {}

function Swing.total(r: Rules): number
	return r.Out + r.Grab + r.Back
end

-- Pendulum timing: slow at both ends, fastest through the bottom.
function Swing.ease(k: number): number
	k = math.clamp(k, 0, 1)
	return (1 - math.cos(k * math.pi)) / 2
end

-- How far the rope dips below the straight line, `k` of the way across.
function Swing.dip(distance: number, k: number): number
	return math.sin(Swing.ease(k) * math.pi) * math.clamp(distance * 0.26, 6, 24)
end

-- Did the player let go close enough to the moment their boots meet the deck?
function Swing.isClean(r: Rules, elapsed: number): boolean
	return math.abs(elapsed - Swing.total(r)) <= r.CleanWindow
end

-- The server only sees when the message lands, so it allows for the trip there.
function Swing.believable(r: Rules, elapsed: number): boolean
	return elapsed >= Swing.total(r) - r.CleanWindow - r.Slack and elapsed <= Swing.total(r) + r.CleanWindow + r.Slack
end

function Swing.worth(r: Rules, crateValue: number, clean: boolean): number
	return math.floor(crateValue * r.Value * (if clean then r.Clean else 1) + 0.5)
end

return Swing
