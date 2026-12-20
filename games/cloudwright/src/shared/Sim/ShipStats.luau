--!strict
-- Turns a module loadout into handling numbers. Pure: Config tables are passed in.

export type Loadout = { Hull: number, Rig: number, Engine: number, Cannons: number, Winch: number }
export type Stats = {
	maxSpeed: number,
	accel: number,
	turnRate: number, -- rad/s
	turnAccel: number,
	climbRate: number,
	climbAccel: number,
	minAlt: number,
	maxAlt: number,
	bankMax: number,
	pitchMax: number,
	reverseFactor: number,
	gustResist: number,
	hp: number,
	cargo: number,
	length: number,
	beam: number,
	mounts: number,
	damage: number,
	winchRange: number,
	winchReel: number,
}

local ShipStats = {}

local KINDS = { "Hull", "Rig", "Engine", "Cannons", "Winch" }

function ShipStats.default(): Loadout
	return { Hull = 1, Rig = 1, Engine = 1, Cannons = 1, Winch = 1 }
end

function ShipStats.clamp(shipCfg: any, l: Loadout): Loadout
	local out: any = {}
	for _, kind in KINDS do
		local levels = shipCfg[kind]
		out[kind] = math.clamp(math.floor(tonumber((l :: any)[kind]) or 1), 1, #levels)
	end
	return out :: Loadout
end

function ShipStats.encode(l: Loadout): string
	return string.format("%d,%d,%d,%d,%d", l.Hull, l.Rig, l.Engine, l.Cannons, l.Winch)
end

function ShipStats.decode(s: string): Loadout
	local parts = string.split(s, ",")
	local function n(i: number): number
		return tonumber(parts[i]) or 1
	end
	return { Hull = n(1), Rig = n(2), Engine = n(3), Cannons = n(4), Winch = n(5) }
end

function ShipStats.compute(shipCfg: any, loadout: Loadout): Stats
	local l = ShipStats.clamp(shipCfg, loadout)
	local hull = shipCfg.Hull[l.Hull]
	local rig = shipCfg.Rig[l.Rig]
	local engine = shipCfg.Engine[l.Engine]
	local cannons = shipCfg.Cannons[l.Cannons]
	local winch = shipCfg.Winch[l.Winch]
	local mass = hull.mass
	return {
		maxSpeed = engine.speed / mass ^ 0.25,
		accel = engine.accel / mass ^ 0.5,
		turnRate = math.rad(rig.turn) / mass ^ 0.5,
		turnAccel = shipCfg.TurnAccel,
		climbRate = rig.climb,
		climbAccel = shipCfg.ClimbAccel,
		minAlt = shipCfg.MinAltitude,
		maxAlt = rig.maxAlt,
		bankMax = shipCfg.BankMax,
		pitchMax = shipCfg.PitchMax,
		reverseFactor = shipCfg.ReverseFactor,
		gustResist = rig.gustResist,
		hp = hull.hp,
		cargo = hull.cargo,
		length = hull.length,
		beam = hull.beam,
		mounts = cannons.mounts,
		damage = cannons.damage,
		winchRange = winch.range,
		winchReel = winch.reel,
	}
end

return ShipStats
