--!strict
-- Plays the real loop on paper: fly legs with the ship's actual handling, grapple
-- crates, bank, shop in the hangar, chase charts and the keel. Used by the pacing
-- and 28-day economy specs. Every number comes from Config through `deps`.

export type Beat = { at: number, kind: "action" | "reward" | "unlock" }
export type Deps = { cfg: any, Economy: any, Progression: any, ShipStats: any, Rng: any, WorldGen: any }
export type Run = {
	deps: Deps,
	profile: any,
	now: number, -- unix time at session start
	t: number, -- seconds into the session
	beats: { Beat },
	rng: any,
	earned: number,
	spent: number,
	log: { string },
}

local SessionSim = {}

-- Time to fly `d` studs from rest to rest with the ship's accel and top speed.
function SessionSim.legTime(stats: any, d: number): number
	if d <= 0 then
		return 0
	end
	local v, a = stats.maxSpeed, stats.accel
	local dAcc = v * v / a
	if d >= dAcc then
		return 2 * v / a + (d - dAcc) / v
	end
	return 2 * math.sqrt(d / a)
end

function SessionSim.new(deps: Deps, profile: any, now: number, seed: number): Run
	return {
		deps = deps,
		profile = profile,
		now = now,
		t = 0,
		beats = {},
		rng = deps.Rng.new(seed),
		earned = 0,
		spent = 0,
		log = {},
	}
end

local function beat(run: Run, kind: "action" | "reward" | "unlock")
	table.insert(run.beats, { at = run.t, kind = kind })
end

local function rank(run: Run): number
	local r = run.deps.Economy.rankFromXp(run.deps.cfg.Economy, run.profile.xp)
	return r
end

local function zoneById(cfg: any, id: string): any
	for _, z in cfg.World.Zones :: { any } do
		if z.id == id then
			return z
		end
	end
	return cfg.World.Zones[1]
end

local function dockFor(cfg: any, zoneId: string): any
	for _, d in cfg.World.Docks :: { any } do
		if d.zone == zoneId then
			return d
		end
	end
	return cfg.World.Docks[1]
end

-- Best zone the profile can enter (the policy a salvager follows).
function SessionSim.bestZone(run: Run): any
	local cfg, P = run.deps.cfg, run.deps.Progression
	local now = run.now + run.t
	local best = zoneById(cfg, "calm")
	for _, id in { "gale", "abyss" } do
		local z = zoneById(cfg, id)
		if P.zoneAccess(cfg, run.profile, z, now) then
			best = z
		end
	end
	return best
end

-- Where a salvager goes next: the best open zone, unless the next upgrade is
-- short a material that only a lower zone drops (brass lives in the calm and gale).
function SessionSim.pickZone(run: Run): any
	local cfg = run.deps.cfg
	local p = run.profile
	local best = SessionSim.bestZone(run)
	local kind = run.deps.Progression.nextUpgrade(cfg, p, rank(run))
	if not kind then
		return best
	end
	local lvl = cfg.Ship[kind][p.owned[kind] + 1]
	for item, qty in lvl.cost :: { [string]: number } do
		if item ~= "gleam" and (p.wallet[item] or 0) < qty and not table.find(best.materials, item) then
			local pick = nil
			for _, z in cfg.World.Zones :: { any } do
				if
					not z.pvp
					and table.find(z.materials, item)
					and run.deps.Progression.zoneAccess(cfg, p, z, run.now + run.t)
				then
					pick = z
				end
			end
			if pick then
				return pick
			end
		end
	end
	return best
end

-- Hangar visit: buy every affordable upgrade (cheapest first), start the keel,
-- then pour leftovers into Renown once everything is maxed.
function SessionSim.shop(run: Run)
	local cfg, P, E = run.deps.cfg, run.deps.Progression, run.deps.Economy
	local p = run.profile
	local bought = false
	local now = run.now + run.t
	if P.canStartKeel(cfg, p) then
		local g = p.wallet.gleam
		P.startKeel(cfg, p, now)
		run.spent += g - p.wallet.gleam
		bought = true
		table.insert(run.log, "keel")
	end
	while true do
		local kind = P.nextUpgrade(cfg, p, rank(run))
		if not kind then
			break
		end
		local g = p.wallet.gleam
		local ok = P.buyModule(cfg, p, kind, rank(run))
		if not ok then
			break
		end
		run.spent += g - p.wallet.gleam
		bought = true
		table.insert(run.log, kind .. p.owned[kind])
	end
	-- Surplus above what the next rank-locked module will cost goes into Renown.
	local reserve = 0
	for _, kind in cfg.ModuleKinds :: { string } do
		local lvl = cfg.Ship[kind][p.owned[kind] + 1]
		if lvl then
			reserve = math.max(reserve, lvl.cost.gleam or 0)
		end
	end
	while p.wallet.gleam - reserve >= E.renownCost(cfg.Economy, p.renown) do
		local g = p.wallet.gleam
		if not P.buyRenown(cfg, E, p, now) then
			break
		end
		run.spent += g - p.wallet.gleam
		bought = true
	end
	if bought then
		beat(run, "unlock")
		run.t += cfg.Pacing.HangarSeconds
		if p.tutorial < 2 then
			p.tutorial = 2
		end
	end
end

-- One salvage run: leave the dock, fill the hold across wrecks, bank.
function SessionSim.cycle(run: Run, zone: any)
	local d = run.deps
	local cfg, E, P = d.cfg, d.Economy, d.Progression
	local p = run.profile
	local stats = d.ShipStats.compute(cfg.Ship, p.loadout)
	local pace = cfg.Pacing
	local dock = dockFor(cfg, zone.id)

	-- Transit to this zone's dock if we're elsewhere.
	if p.lastDock ~= dock.id then
		local from = dockFor(cfg, "calm")
		for _, dd in cfg.World.Docks :: { any } do
			if dd.id == p.lastDock then
				from = dd
			end
		end
		local dx, dz = dock.pos[1] - from.pos[1], dock.pos[3] - from.pos[3]
		local dist = math.sqrt(dx * dx + dz * dz)
		-- Long hauls get broken by wreck stops on the way, so count them as flown legs.
		local legs = math.max(1, math.ceil(dist / (zone.hopDistance * 1.5)))
		for _ = 1, legs do
			run.t += SessionSim.legTime(stats, dist / legs)
			beat(run, "action")
		end
		p.lastDock = dock.id
	end

	local tutorial = p.tutorial == 0
	local toHaul = if tutorial then pace.CratesPerVisit else stats.cargo
	local firstLeg, hop = zone.hopDistance, zone.hopDistance
	if tutorial then
		local s, w = d.WorldGen.Spawn, d.WorldGen.TutorialWreck
		firstLeg = math.sqrt((s.x - w.x) ^ 2 + (s.z - w.z) ^ 2)
		hop = firstLeg
	end
	local hauled = 0
	local leg = 0
	while hauled < toHaul do
		local dist = (if leg == 0 then firstLeg else hop) - stats.winchRange * 0.8
		run.t += SessionSim.legTime(stats, dist)
		beat(run, "action")
		leg += 1
		for step = 1, math.min(pace.CratesPerVisit, toHaul - hauled) do
			run.t += pace.SalvageAimSeconds + stats.winchReel
			local now = run.now + run.t
			local surge = (now % (cfg.Events.SurgeEveryMinutes * 60)) < cfg.Events.SurgeDurationMinutes * 60
			local roll = function()
				return d.Rng.next(run.rng)
			end
			local m
			m, p.pity = E.rollMutation(cfg.Mutations, roll, zone.id, surge, p.pity, nil)
			local crate = E.makeCrate(cfg, zone, roll, m, surge)
			-- One stop per wreck is the rope swing to its strongbox; half the landings are clean.
			if step == 1 then
				run.t += cfg.Swing.Out + cfg.Swing.Grab + cfg.Swing.Back
				crate.value = math.floor(zone.crateValue * cfg.Swing.Value * (1 + cfg.Swing.Clean) / 2)
				crate.mutation = nil
			end
			table.insert(p.hold, crate)
			hauled += 1
			beat(run, "action")
		end
	end
	-- Fly home and bank.
	run.t += SessionSim.legTime(stats, hop - cfg.Ship.DockRadius * 0.5)
	run.t += pace.BankSeconds
	local before = rank(run)
	local pay = E.bankPayout(cfg.Economy, p.hold, 0)
	p.wallet.gleam += pay.gleam
	for m, q in pay.materials do
		p.wallet[m] = (p.wallet[m] or 0) + q
	end
	p.xp += pay.xp
	p.stats.banks += 1
	p.stats.crates += #p.hold
	p.hold = {}
	run.earned += pay.gleam
	beat(run, "reward")
	if p.tutorial == 0 then
		p.tutorial = 1
	end
	if P.tryAwardChart(cfg, p, zone.id, run.now + run.t) then
		table.insert(run.log, "chart")
	end
	if rank(run) > before then
		beat(run, "unlock")
	end
	SessionSim.shop(run)
end

-- Plays one session of `minutes`, opening with the first action at FirstActionSeconds.
function SessionSim.session(run: Run, minutes: number)
	local cfg, P = run.deps.cfg, run.deps.Progression
	local p = run.profile
	P.login(p, run.now)
	local exp = P.collectExpedition(cfg, p, run.now, function()
		return run.deps.Rng.next(run.rng)
	end)
	if exp then
		beat(run, "reward")
	end
	P.startExpedition(p, run.now, cfg.Economy.KeelForgeHours)
	run.t = cfg.Pacing.FirstActionSeconds
	beat(run, "action")
	-- A short session may stop mid-run; only whole runs bank, matching the real
	-- game where unbanked cargo stays in the hold for next time.
	while run.t < minutes * 60 do
		SessionSim.cycle(run, SessionSim.pickZone(run))
	end
end

export type DayRecord = {
	day: number,
	rank: number,
	earned: number,
	spent: number,
	gleam: number,
	zone: string,
	charts: number,
	abyss: boolean,
	allMaxed: boolean,
	goal: string,
	negative: boolean,
}

-- Simulates `days` days of play at `minutesPerDay`, one session a day at 18:00.
function SessionSim.days(deps: Deps, minutesPerDay: number, days: number, seed: number): ({ DayRecord }, any)
	local start = 1_800_000_000 - (1_800_000_000 % 86400) + 18 * 3600
	local p = deps.Progression.new(deps.cfg, start)
	local out: { DayRecord } = {}
	for dayN = 1, days do
		local run = SessionSim.new(deps, p, start + (dayN - 1) * 86400, seed + dayN)
		SessionSim.session(run, minutesPerDay)
		local now = run.now + run.t
		local negative = false
		for _, v in p.wallet do
			if v < 0 then
				negative = true
			end
		end
		table.insert(out, {
			day = dayN,
			rank = rank(run),
			earned = run.earned,
			spent = run.spent,
			gleam = p.wallet.gleam,
			zone = SessionSim.bestZone(run).id,
			charts = p.charts,
			abyss = deps.Progression.keelState(p, now) == "ready",
			allMaxed = deps.Progression.allMaxed(deps.cfg, p),
			goal = deps.Progression.nextGoal(deps.cfg, p, deps.Economy).label,
			negative = negative,
		})
	end
	return out, p
end

return SessionSim
