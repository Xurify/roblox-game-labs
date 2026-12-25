--!strict
-- Decisions for bot crewmates, rival salvager captains and bazaar traders.
-- Pure: world facts come in as plain tables, randomness as a roll function.

export type CrewTask = { kind: "patch" | "cannon" | "idle", target: number }
export type RivalContext = {
	hold: number,
	cargo: number,
	hpFrac: number,
	threatNear: boolean,
	pvp: boolean,
	enemyNear: boolean,
	surge: boolean,
}

local BotBrain = {}

-- Breaches first (one crewmate each), then cannons when something hostile is
-- near, otherwise idle posts around the deck.
function BotBrain.assignCrew(crewCount: number, breachIds: { number }, mounts: number, hostile: boolean): { CrewTask }
	local tasks: { CrewTask } = {}
	local b = 1
	local m = 1
	for i = 1, crewCount do
		if b <= #breachIds then
			tasks[i] = { kind = "patch", target = breachIds[b] }
			b += 1
		elseif hostile and m <= mounts then
			tasks[i] = { kind = "cannon", target = m }
			m += 1
		else
			tasks[i] = { kind = "idle", target = i }
		end
	end
	return tasks
end

-- Rival captain plan. Rivals are believable: they race you to wrecks, bank when
-- full, flee when hurt, and only fight in the opt-in Contested Storm Zone.
function BotBrain.rivalPlan(ctx: RivalContext): "salvage" | "bank" | "flee" | "attack"
	if ctx.hpFrac < 0.35 then
		return "flee"
	end
	if ctx.pvp and ctx.enemyNear and ctx.hpFrac > 0.6 then
		return "attack"
	end
	if ctx.hold >= ctx.cargo then
		return "bank"
	end
	return "salvage"
end

-- Bot trader asking price: within +-15% of reference, inside the bazaar band.
function BotBrain.traderPrice(cfg: any, roll: () -> number, item: string, qty: number): number
	local ref = (cfg.ReferencePrice[item] or 10) * qty
	return math.max(1, math.floor(ref * (0.85 + 0.3 * roll())))
end

-- Bot traders buy fair player offers, which keeps a solo bazaar liquid.
function BotBrain.traderWillBuy(cfg: any, item: string, qty: number, price: number): boolean
	local ref = (cfg.ReferencePrice[item] or 10) * qty
	return price <= ref * 1.15
end

-- Gunnery: lead a moving target. Returns aim point and flight time.
function BotBrain.leadTarget(
	fx: number,
	fy: number,
	fz: number,
	tx: number,
	ty: number,
	tz: number,
	vx: number,
	vy: number,
	vz: number,
	shotSpeed: number
): (number, number, number, number)
	local t = 0
	local ax, ay, az = tx, ty, tz
	for _ = 1, 4 do
		local dx, dy, dz = ax - fx, ay - fy, az - fz
		t = math.sqrt(dx * dx + dy * dy + dz * dz) / shotSpeed
		ax, ay, az = tx + vx * t, ty + vy * t, tz + vz * t
	end
	return ax, ay, az, t
end

-- How fast to slide away from another ship, given where we are relative to it. Zero with room to spare.
function BotBrain.giveWay(dx: number, dy: number, dz: number, room: number): (number, number, number)
	local flat = math.sqrt(dx * dx + dz * dz)
	if flat >= room or math.abs(dy) > 60 then
		return 0, 0, 0
	end
	local push = (1 - flat / room) * 70
	local nx, nz = 1, 0
	if flat > 0.5 then
		nx, nz = dx / flat, dz / flat
	end
	return nx * push, (if dy < 0 then -0.35 else 0.35) * push, nz * push
end

-- Is this ship worth chasing? After the first sale, a well-filled hold draws a hunter;
-- even on voyage 1, a packed hold (>= FirstVoyageHoldShare) draws a pirate chase.
function BotBrain.worthHunting(rules: any, hold: number, cargo: number, banks: number): boolean
	if cargo <= 0 then
		return false
	end
	local share = hold / cargo
	if banks >= 1 then
		return share >= rules.HoldShare
	end
	local firstShare = rules.FirstVoyageHoldShare or 0.75
	return share >= firstShare
end

-- A fuller hold escalates the hunter's pursuit range and firing pace (1.0 at threshold up to 1.4 when packed).
function BotBrain.hunterIntensity(rules: any, hold: number, cargo: number): number
	if cargo <= 0 then
		return 1
	end
	local share = math.clamp(hold / cargo, 0, 1)
	local base = rules.HoldShare or 0.6
	local extra = math.clamp((share - base) / math.max(0.05, 1 - base), 0, 1)
	return 1 + extra * 0.4
end

-- Where the prey will be when the shot lands, if it does nothing. Turning, climbing or braking is the dodge.
function BotBrain.shotHits(rules: any, ax: number, ay: number, az: number, x: number, y: number, z: number): boolean
	local dx, dy, dz = x - ax, y - ay, z - az
	return math.sqrt(dx * dx + dy * dy + dz * dz) <= rules.Miss
end

return BotBrain
