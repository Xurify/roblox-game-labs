--!strict
-- Deterministic ball flights: quadratic Bezier curves stamped in server time.
-- Plain {x,y,z} vectors keep this testable in Lune; Roblox code converts to Vector3.

export type V3 = { x: number, y: number, z: number }
export type Style = "straight" | "curveL" | "curveR" | "lob"
export type Plan = { p0: V3, p1: V3, p2: V3, duration: number, length: number }

export type ThrowConfig = {
	Lead: number,
	CurveOffset: number,
	LobHeight: number,
	LobSpeedMul: number,
	MinDuration: number,
}

local Trajectory = {}

function Trajectory.v(x: number, y: number, z: number): V3
	return { x = x, y = y, z = z }
end

function Trajectory.add(a: V3, b: V3): V3
	return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }
end

function Trajectory.sub(a: V3, b: V3): V3
	return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }
end

function Trajectory.scale(a: V3, s: number): V3
	return { x = a.x * s, y = a.y * s, z = a.z * s }
end

function Trajectory.len(a: V3): number
	return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
end

function Trajectory.dist(a: V3, b: V3): number
	return Trajectory.len(Trajectory.sub(a, b))
end

function Trajectory.lerp(a: V3, b: V3, t: number): V3
	return { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t, z = a.z + (b.z - a.z) * t }
end

function Trajectory.sample(plan: Plan, t: number): V3
	local u = math.clamp(t, 0, 1)
	local a = Trajectory.lerp(plan.p0, plan.p1, u)
	local b = Trajectory.lerp(plan.p1, plan.p2, u)
	return Trajectory.lerp(a, b, u)
end

-- Approximate arc length by sampling.
function Trajectory.arcLength(p0: V3, p1: V3, p2: V3): number
	local total = 0
	local prev = p0
	local plan: Plan = { p0 = p0, p1 = p1, p2 = p2, duration = 1, length = 0 }
	for i = 1, 12 do
		local p = Trajectory.sample(plan, i / 12)
		total += Trajectory.dist(prev, p)
		prev = p
	end
	return total
end

-- Plan a throw. lead is 0..1: how much of the target's predicted travel to aim at.
function Trajectory.plan(
	cfg: ThrowConfig,
	from: V3,
	targetPos: V3,
	targetVel: V3,
	speed: number,
	style: Style,
	lead: number
): Plan
	local straightDist = Trajectory.dist(from, targetPos)
	local mul = if style == "lob" then cfg.LobSpeedMul else 1
	local guess = math.max(straightDist / (speed * mul), cfg.MinDuration)
	local flat = { x = targetVel.x, y = 0, z = targetVel.z }
	local aim = Trajectory.add(targetPos, Trajectory.scale(flat, guess * lead * cfg.Lead / 0.6))
	local mid = Trajectory.lerp(from, aim, 0.5)
	local dir = Trajectory.sub(aim, from)
	local flatLen = math.max(math.sqrt(dir.x * dir.x + dir.z * dir.z), 0.001)
	local side = { x = -dir.z / flatLen, y = 0, z = dir.x / flatLen }
	local d = Trajectory.len(dir)
	local p1 = mid
	if style == "curveL" then
		p1 = Trajectory.add(mid, Trajectory.scale(side, d * cfg.CurveOffset))
	elseif style == "curveR" then
		p1 = Trajectory.add(mid, Trajectory.scale(side, -d * cfg.CurveOffset))
	elseif style == "lob" then
		p1 = Trajectory.add(mid, { x = 0, y = d * cfg.LobHeight + 6, z = 0 })
	end
	local length = Trajectory.arcLength(from, p1, aim)
	local duration = math.max(length / (speed * mul), cfg.MinDuration)
	return { p0 = from, p1 = p1, p2 = aim, duration = duration, length = length }
end

-- Does a target standing at `pos` get hit by a ball ending at p2?
function Trajectory.hits(plan: Plan, pos: V3, radius: number): boolean
	local dx = pos.x - plan.p2.x
	local dz = pos.z - plan.p2.z
	local dy = math.abs(pos.y - plan.p2.y)
	return math.sqrt(dx * dx + dz * dz) <= radius and dy <= radius + 3
end

return Trajectory
