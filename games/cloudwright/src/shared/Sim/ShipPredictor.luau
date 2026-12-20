--!strict
-- Client-side dead reckoning for one ship. The server sends 10 Hz snapshots
-- (state + controls + server time). We replay the shared integrator from the
-- snapshot to "now", then bleed the visual correction off exponentially so the
-- deck never snaps under a passenger. Dependencies (the integrator) are injected.

type State = {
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
type Controls = { throttle: number, steer: number, lift: number }
type Env = { windX: number, windZ: number }

export type Motion = {
	copy: (State) -> State,
	advance: (State, Controls, any, Env?, number, number?) -> State,
	step: (State, Controls, any, Env?, number) -> State,
}

export type Predictor = {
	motion: Motion,
	stats: any,
	display: State?,
	controls: Controls,
	localControls: Controls?, -- the pilot's own input overrides lagging server controls
	offset: { x: number, y: number, z: number, yaw: number, pitch: number, roll: number },
	decay: number,
	lastSnapTime: number,
	snapCount: number,
	maxCorrection: number,
}

local ShipPredictor = {}

local MAX_REPLAY = 0.6
local TELEPORT = 40 -- corrections bigger than this snap instead of blending

local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

function ShipPredictor.new(motion: Motion, stats: any, decayPerSecond: number?): Predictor
	return {
		motion = motion,
		stats = stats,
		display = nil,
		controls = { throttle = 0, steer = 0, lift = 0 },
		localControls = nil,
		offset = { x = 0, y = 0, z = 0, yaw = 0, pitch = 0, roll = 0 },
		decay = decayPerSecond or 9,
		lastSnapTime = -math.huge,
		snapCount = 0,
		maxCorrection = 0,
	}
end

function ShipPredictor.onSnapshot(
	p: Predictor,
	snap: State,
	controls: Controls,
	snapTime: number,
	now: number,
	env: Env?
)
	if snapTime <= p.lastSnapTime then
		return -- out-of-order packet
	end
	p.lastSnapTime = snapTime
	p.snapCount += 1
	p.controls = controls
	local useControls = p.localControls or controls
	local predicted = p.motion.copy(snap)
	local lag = math.clamp(now - snapTime, 0, MAX_REPLAY)
	p.motion.advance(predicted, useControls, p.stats, env, lag, 1 / 60)
	local cur = p.display
	if cur then
		local o = p.offset
		local dx, dy, dz = cur.x + o.x - predicted.x, cur.y + o.y - predicted.y, cur.z + o.z - predicted.z
		local err = math.sqrt(dx * dx + dy * dy + dz * dz)
		if err < TELEPORT then
			o.x, o.y, o.z = dx, dy, dz
			o.yaw = wrap(cur.yaw + o.yaw - predicted.yaw)
			o.pitch = cur.pitch + o.pitch - predicted.pitch
			o.roll = cur.roll + o.roll - predicted.roll
			p.maxCorrection = math.max(p.maxCorrection, err)
		else
			o.x, o.y, o.z, o.yaw, o.pitch, o.roll = 0, 0, 0, 0, 0, 0
		end
	end
	p.display = predicted
end

-- Advance the local simulation by dt and return the pose state to render.
function ShipPredictor.advance(p: Predictor, dt: number, env: Env?): State?
	local d = p.display
	if not d then
		return nil
	end
	p.motion.step(d, p.localControls or p.controls, p.stats, env, dt)
	local k = math.exp(-p.decay * dt)
	local o = p.offset
	o.x *= k
	o.y *= k
	o.z *= k
	o.yaw *= k
	o.pitch *= k
	o.roll *= k
	return {
		x = d.x + o.x,
		y = d.y + o.y,
		z = d.z + o.z,
		yaw = d.yaw + o.yaw,
		pitch = d.pitch + o.pitch,
		roll = d.roll + o.roll,
		speed = d.speed,
		vy = d.vy,
		yawRate = d.yawRate,
	}
end

return ShipPredictor
