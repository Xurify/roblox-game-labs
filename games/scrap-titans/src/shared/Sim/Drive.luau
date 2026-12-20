--!strict
-- Drivetrain numbers and logic-block effects. Pure.

export type DriveCfg = {
	Accel: number,
	MaxAccel: number,
	TurnRate: number,
	BoostSpeed: number,
	BoostSeconds: number,
	BoostCooldown: number,
}

export type DriveInput = {
	thrust: number,
	mass: number,
	propulsion: number,
	propulsionAtStart: number,
	driveKind: string,
	boosters: number,
	kindSpeed: number, -- top speed of the dominant propulsion block
	kindRide: number, -- ride height of the dominant propulsion block
}

export type DriveParams = {
	maxSpeed: number,
	accel: number,
	turnRate: number,
	rideHeight: number,
	strafe: boolean, -- hover and legs move sideways without turning first
	boostCharges: number,
	gait: number, -- leg bob amplitude
}

local Drive = {}

function Drive.params(cfg: DriveCfg, d: DriveInput): DriveParams
	if d.propulsion <= 0 or d.mass <= 0 then
		return { maxSpeed = 0, accel = 0, turnRate = 0.4, rideHeight = 0, strafe = false, boostCharges = 0, gait = 0 }
	end
	local accel = math.min(cfg.MaxAccel, cfg.Accel * d.thrust / d.mass * 10)
	-- Losing propulsion costs top speed (limping), never below 35%.
	local health = math.clamp(d.propulsion / math.max(1, d.propulsionAtStart), 0.35, 1)
	-- Heavier per unit thrust means a lower top speed.
	local load = math.clamp(d.thrust / (d.mass * 6), 0.55, 1.1)
	return {
		maxSpeed = d.kindSpeed * load * health,
		accel = accel,
		turnRate = cfg.TurnRate * (if d.driveKind == "hover" then 1.3 else 1) * math.clamp(load, 0.7, 1),
		rideHeight = d.kindRide,
		strafe = d.driveKind == "hover" or d.driveKind == "leg",
		boostCharges = d.boosters,
		gait = if d.driveKind == "leg" then 0.6 else 0,
	}
end

export type LogicCfg = {
	TimerPeriod: number,
	TimerOverdrive: number,
	OverdriveMult: number,
	Radius: number,
	SensorRange: number,
}
export type Cellish = { key: number, x: number, y: number, z: number, id: string }

-- For each weapon key: fire-rate multiplier from Pulse Clocks and whether a
-- Proximity Eye makes it auto-fire.
function Drive.logic(
	cfg: LogicCfg,
	now: number,
	weapons: { Cellish },
	logic: { Cellish }
): ({ [number]: number }, { [number]: boolean })
	local mult: { [number]: number } = {}
	local auto: { [number]: boolean } = {}
	local pulsing = (now % cfg.TimerPeriod) < cfg.TimerOverdrive
	for _, w in weapons do
		mult[w.key] = 1
		for _, l in logic do
			local d = math.abs(w.x - l.x) + math.abs(w.y - l.y) + math.abs(w.z - l.z)
			if d <= cfg.Radius then
				if l.id == "timer" and pulsing then
					mult[w.key] = cfg.OverdriveMult
				elseif l.id == "sensor" then
					auto[w.key] = true
				end
			end
		end
	end
	return mult, auto
end

return Drive
