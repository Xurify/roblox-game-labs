--!strict
-- Kinematic land-sailer integrator plus autopilot. The server feeds the result into
-- AlignPosition/AlignOrientation so the physics assembly (and everyone on deck) follows it.

export type MotionState = { x: number, z: number, heading: number, speed: number }
export type Input = { throttle: number, steer: number }
export type MotionStats = { maxSpeed: number, accel: number, turnRate: number }

local ShipMotion = {}

-- heading: radians, 0 faces +Z, positive turns toward +X.
function ShipMotion.step(s: MotionState, input: Input, stats: MotionStats, dt: number): MotionState
	local throttle = math.clamp(input.throttle, -0.4, 1)
	local steer = math.clamp(input.steer, -1, 1)
	local target = throttle * stats.maxSpeed
	local speed = s.speed
	local rate = stats.accel * dt
	if target > speed then
		speed = math.min(target, speed + rate)
	else
		speed = math.max(target, speed - rate * 1.6)
	end
	-- turning bites harder at low speed so docking feels responsive
	local turnScale = 0.55 + 0.45 * (1 - math.clamp(math.abs(speed) / math.max(stats.maxSpeed, 1), 0, 1))
	local heading = s.heading + steer * stats.turnRate * turnScale * dt
	return {
		x = s.x + math.sin(heading) * speed * dt,
		z = s.z + math.cos(heading) * speed * dt,
		heading = heading,
		speed = speed,
	}
end

local function wrap(a: number): number
	while a > math.pi do
		a -= 2 * math.pi
	end
	while a < -math.pi do
		a += 2 * math.pi
	end
	return a
end
ShipMotion.wrap = wrap

-- Steer toward (tx, tz); slow down inside arriveRadius ("heave to").
function ShipMotion.autopilot(s: MotionState, tx: number, tz: number, arriveRadius: number, cruise: number?): Input
	local dx, dz = tx - s.x, tz - s.z
	local dist = math.sqrt(dx * dx + dz * dz)
	local desired = math.atan2(dx, dz)
	local err = wrap(desired - s.heading)
	local steer = math.clamp(err * 2.2, -1, 1)
	local throttle = cruise or 1
	if dist < arriveRadius then
		throttle = 0
	elseif dist < arriveRadius * 3 then
		throttle *= math.clamp((dist - arriveRadius) / (arriveRadius * 2), 0.25, 1)
	end
	-- don't race off while pointing the wrong way
	if math.abs(err) > 1.6 then
		throttle = math.min(throttle, 0.35)
	end
	return { throttle = throttle, steer = steer }
end

-- Turn the bow onto something while the wheel is pushed ahead; steering away from it wins.
function ShipMotion.bearDown(s: MotionState, tx: number, tz: number, input: Input): Input
	local err = wrap(math.atan2(tx - s.x, tz - s.z) - s.heading)
	local away = math.abs(input.steer) > 0.25 and input.steer * err < 0 and math.abs(err) > 0.15
	if input.throttle < 0.3 or away then
		return input
	end
	return {
		throttle = input.throttle * math.clamp(math.cos(err) ^ 3, 0.36, 1),
		steer = math.clamp(err * 2.6, -1, 1),
	}
end

-- Orbit a target at radius r (raider circling, escort guarding).
function ShipMotion.orbit(s: MotionState, tx: number, tz: number, r: number, dirSign: number): Input
	local dx, dz = s.x - tx, s.z - tz
	local dist = math.max(1, math.sqrt(dx * dx + dz * dz))
	local tangent = math.atan2(dx, dz) + dirSign * math.pi / 2
	local radial = (dist - r) / r
	local desired = tangent - dirSign * math.clamp(radial, -0.8, 0.8)
	local err = wrap(desired - s.heading)
	return { throttle = 0.85, steer = math.clamp(err * 2, -1, 1) }
end

return ShipMotion
