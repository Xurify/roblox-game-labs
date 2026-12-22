--!strict
-- When a turret may keep its aim. It only ever follows a spy who is out in the open, and it has to rest.
export type Sight = {
	revealed: boolean, -- exposed, or without a disguise after a loud shot
	downed: boolean,
	safe: boolean, -- just back on their feet
	clear: boolean, -- nothing solid between the barrel and the spy
	dist: number,
	drop: number, -- height between them
	aimed: number, -- seconds it has followed this spy
}

export type Tuning = { TurretRange: number, TurretFloor: number, TurretActiveSeconds: number }

local Turret = {}

function Turret.sees(s: Sight, t: Tuning): boolean
	return s.revealed
		and not s.downed
		and not s.safe
		and s.clear
		and s.dist <= t.TurretRange
		and math.abs(s.drop) < t.TurretFloor
end

-- "aim" keeps following, "lose" lets go at once, "rest" lets go and cools down.
function Turret.step(s: Sight, t: Tuning): string
	if not Turret.sees(s, t) then
		return "lose"
	end
	return if s.aimed >= t.TurretActiveSeconds then "rest" else "aim"
end

return Turret
