--!strict
-- Kinematic airship integrator shared by the server (authority), clients
-- (dead reckoning) and Lune specs. Deterministic for a given dt sequence.
-- Forward is -Z, yaw is about +Y, positive roll lifts the right side (bank left).

export type State = {
	x: number,
	y: number,
	z: number,
	yaw: number,
	pitch: number,
	roll: number,
	speed: number,
	vy: number,
	yawRate: number,
}
export type Controls = { throttle: number, steer: number, lift: number }
export type Env = { windX: number, windZ: number }
export type Stats = {
	maxSpeed: number,
	accel: number,
	turnRate: number,
	turnAccel: number,
	climbRate: number,
	climbAccel: number,
	minAlt: number,
	maxAlt: number,
	bankMax: number,
	pitchMax: number,
	reverseFactor: number,
}

local ShipMotion = {}

-- Height is speed: a dive gathers way, the cloud tops carry a low hull, and a fast bow climbs harder.
ShipMotion.Swoop = {
	Dive = 0.5, -- extra speed at a full dive
	Skim = 0.38, -- extra speed on the cloud tops
	SkimTop = 34, -- studs above the lowest height where the skim begins
	SkimFull = 14, -- and where it is whole
	Fall = 2, -- how much faster than a climb a ship under way comes down
	Zoom = 1.6, -- how much of the extra speed turns into climb
	Gather = 2.4, -- boost gathers this much faster than the engine pulls
	Keep = 0.42, -- and fades this much slower
}

-- 0..1, how much the cloud tops carry a ship at this height.
function ShipMotion.skim(y: number, minAlt: number): number
	local w = ShipMotion.Swoop
	return math.clamp((minAlt + w.SkimTop - y) / (w.SkimTop - w.SkimFull), 0, 1)
end

local function toward(current: number, target: number, maxDelta: number): number
	if current < target then
		return math.min(current + maxDelta, target)
	end
	return math.max(current - maxDelta, target)
end
ShipMotion.toward = toward

function ShipMotion.new(x: number, y: number, z: number, yaw: number): State
	return { x = x, y = y, z = z, yaw = yaw, pitch = 0, roll = 0, speed = 0, vy = 0, yawRate = 0 }
end

function ShipMotion.copy(s: State): State
	return {
		x = s.x,
		y = s.y,
		z = s.z,
		yaw = s.yaw,
		pitch = s.pitch,
		roll = s.roll,
		speed = s.speed,
		vy = s.vy,
		yawRate = s.yawRate,
	}
end

function ShipMotion.idle(): Controls
	return { throttle = 0, steer = 0, lift = 0 }
end

-- Mutates and returns `s`.
function ShipMotion.step(s: State, c: Controls, st: Stats, env: Env?, dt: number): State
	local throttle = math.clamp(c.throttle, -1, 1)
	local steer = math.clamp(c.steer, -1, 1)
	local lift = math.clamp(c.lift, -1, 1)

	local targetSpeed = if throttle >= 0 then throttle * st.maxSpeed else throttle * st.maxSpeed * st.reverseFactor
	local w = ShipMotion.Swoop
	local top = math.max(st.maxSpeed, 1)
	local way = math.clamp((s.speed / top - 0.3) / 0.5, 0, 1)
	local pull = st.accel
	if throttle > 0 then
		local dive = math.clamp(-s.vy / (st.climbRate * w.Fall), 0, 1) * way
		targetSpeed *= 1 + math.max(dive * w.Dive, ShipMotion.skim(s.y, st.minAlt) * way * w.Skim)
		if s.speed > throttle * st.maxSpeed and s.speed < targetSpeed then
			pull *= w.Gather
		elseif s.speed > st.maxSpeed then
			pull *= w.Keep
		end
	end
	s.speed = toward(s.speed, targetSpeed, pull * dt)

	-- Turning: rudder authority never drops below half so a stopped ship can still pivot.
	local authority = math.clamp(0.5 + 0.5 * math.abs(s.speed) / math.max(st.maxSpeed, 1), 0.5, 1)
	local targetYawRate = steer * st.turnRate * authority
	s.yawRate = toward(s.yawRate, targetYawRate, st.turnAccel * dt)
	s.yaw += s.yawRate * dt

	-- Coordinated bank: roll follows yaw rate, full bank at full turn rate.
	local targetRoll = st.bankMax * math.clamp(s.yawRate / math.max(st.turnRate, 1e-6), -1, 1)
	s.roll = toward(s.roll, targetRoll, st.bankMax * 2 * dt)

	-- Climb with soft altitude limits.
	local extra = math.max(0, s.speed / top - 1)
	local targetVy = lift * st.climbRate * (if lift < 0 then 1 + (w.Fall - 1) * way else 1 + extra * w.Zoom)
	if s.y > st.maxAlt then
		targetVy = math.min(targetVy, (st.maxAlt - s.y) * 0.8)
	elseif s.y < st.minAlt then
		targetVy = math.max(targetVy, (st.minAlt - s.y) * 0.8)
	else
		-- Round out of a dive in time to run along the cloud tops instead of falling through them.
		targetVy = math.max(targetVy, -math.sqrt(1.6 * st.climbAccel * (s.y - st.minAlt)))
	end
	s.vy = toward(s.vy, targetVy, st.climbAccel * dt)
	local targetPitch = math.clamp(math.atan2(s.vy, math.max(math.abs(s.speed), 20)), -st.pitchMax, st.pitchMax)
	s.pitch = toward(s.pitch, targetPitch, st.pitchMax * 2 * dt)

	local fx, fz = -math.sin(s.yaw), -math.cos(s.yaw)
	local wx, wz = 0, 0
	if env then
		wx, wz = env.windX, env.windZ
	end
	s.x += (fx * s.speed + wx) * dt
	s.z += (fz * s.speed + wz) * dt
	s.y += s.vy * dt
	return s
end

-- Advances with a fixed sub-step so server and clients integrate identically.
function ShipMotion.advance(s: State, c: Controls, st: Stats, env: Env?, seconds: number, fixedDt: number?): State
	local h = fixedDt or 1 / 60
	local remaining = seconds
	while remaining > 1e-9 do
		local d = math.min(h, remaining)
		ShipMotion.step(s, c, st, env, d)
		remaining -= d
	end
	return s
end

-- Steering helper for autopilots: controls that fly toward a point.
function ShipMotion.steerToward(s: State, tx: number, ty: number, tz: number, st: Stats, arriveRadius: number): Controls
	local dx, dz = tx - s.x, tz - s.z
	local dist = math.sqrt(dx * dx + dz * dz)
	local desiredYaw = math.atan2(-dx, -dz)
	local err = (desiredYaw - s.yaw + math.pi) % (2 * math.pi) - math.pi
	local steer = math.clamp(err * 2.2, -1, 1)
	local throttle = math.clamp(dist / math.max(arriveRadius * 2, 1), 0, 1)
		* math.clamp(1 - math.abs(err) / math.pi, 0.25, 1)
	if dist < arriveRadius then
		throttle = 0
	end
	local lift = math.clamp((ty - s.y) / math.max(st.climbRate, 1), -1, 1)
	return { throttle = throttle, steer = steer, lift = lift }
end

-- A wreck is solid: a ship that sails into it slides round its side and loses way.
-- The hulk is a line along z, `half` studs each way, and nothing comes nearer to it than `room`.
function ShipMotion.clear(s: State, x: number, y: number, z: number, half: number, room: number, dt: number): boolean
	if math.abs(s.y - y) > 12 then
		return false
	end
	local dx = s.x - x
	local dz = s.z - math.clamp(s.z, z - half, z + half)
	local flat = math.sqrt(dx * dx + dz * dz)
	if flat >= room then
		return false
	end
	local nx, nz = 1, 0
	if flat > 0.1 then
		nx, nz = dx / flat, dz / flat
	end
	local out = math.min(room - flat, 60 * dt)
	s.x += nx * out
	s.z += nz * out
	s.speed *= math.max(0, 1 - 1.6 * dt)
	return true
end

return ShipMotion
