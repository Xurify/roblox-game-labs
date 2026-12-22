--!strict
-- Player profile shape and every timer/gate on it: daily Storm Charts, the
-- overnight Keel forge (gates the Abyssal Isles to days 4-6), crew expeditions,
-- weekly charters, login streaks and Tester stage presets. Pure: `now` is passed in.

export type Loadout = { [string]: number } -- Hull, Rig, Engine, Cannons, Winch levels
export type Profile = {
	seen: { [string]: boolean },
	v: number,
	wallet: { [string]: number },
	xp: number,
	renown: number,
	owned: Loadout,
	loadout: Loadout,
	style: { hull: number, sail: number },
	dyes: { [string]: boolean },
	blueprints: { { name: string, loadout: Loadout, hull: number, sail: number } },
	hold: { any },
	charts: number,
	lastChartDay: number,
	keelReadyAt: number, -- 0 = not started
	expeditionReadyAt: number, -- 0 = idle
	pity: number,
	firstJoin: number,
	lastSeen: number,
	lastLoginDay: number,
	streak: number,
	weekly: { week: number, count: number, claimed: boolean },
	stats: { banks: number, crates: number, mutations: number, sinks: number, trades: number, royalties: number },
	purchases: { [string]: boolean },
	slots: number,
	pendingGleam: number,
	tutorial: number, -- 0 fresh, 1 first haul banked, 2 first upgrade bought
	lastDock: string,
	lantern: any, -- see Lantern.luau; empty while it hangs at the stern
	best: number, -- richest haul ever rung in
}
export type Goal = { label: string, progress: number, rank: number, kind: string }

local Progression = {}

local DAY = 86400

function Progression.day(now: number): number
	return math.floor(now / DAY)
end

local function baseLoadout(): Loadout
	return { Hull = 1, Rig = 1, Engine = 1, Cannons = 1, Winch = 1 }
end

function Progression.new(cfg: any, now: number): Profile
	local wallet: { [string]: number } = { gleam = cfg.Economy.StartingGleam }
	for _, m in cfg.Materials :: { string } do
		wallet[m] = 0
	end
	return {
		v = 1,
		wallet = wallet,
		xp = 0,
		renown = 0,
		owned = baseLoadout(),
		loadout = baseLoadout(),
		style = { hull = 1, sail = 1 },
		dyes = {},
		blueprints = {},
		hold = {},
		charts = 0,
		lastChartDay = -1,
		keelReadyAt = 0,
		expeditionReadyAt = 0,
		pity = 0,
		firstJoin = now,
		lastSeen = now,
		lastLoginDay = -1,
		streak = 0,
		weekly = { week = -1, count = 0, claimed = false },
		stats = { banks = 0, crates = 0, mutations = 0, sinks = 0, trades = 0, royalties = 0 },
		purchases = {},
		slots = cfg.Economy.HangarSlotsFree,
		pendingGleam = 0,
		tutorial = 0,
		lastDock = "haven",
		seen = {},
		lantern = {},
		best = 0,
	}
end

-- Fills in fields missing from older saves so loads never error.
function Progression.migrate(cfg: any, raw: any, now: number): Profile
	local fresh = Progression.new(cfg, now) :: any
	if type(raw) ~= "table" then
		return fresh
	end
	for k, v in fresh do
		if raw[k] == nil or type(raw[k]) ~= type(v) then
			raw[k] = v
		end
	end
	for _, kind in cfg.ModuleKinds :: { string } do
		local maxLevel = #cfg.Ship[kind]
		raw.owned[kind] = math.clamp(math.floor(tonumber(raw.owned[kind]) or 1), 1, maxLevel)
		raw.loadout[kind] = math.clamp(math.floor(tonumber(raw.loadout[kind]) or 1), 1, raw.owned[kind])
	end
	raw.best = math.max(0, raw.best)
	for item, qty in raw.wallet do
		if type(qty) ~= "number" or qty < 0 then
			raw.wallet[item] = 0
		end
	end
	return raw :: Profile
end

-- Storm Charts: one per calendar day for banking in Gale Reach, until enough are held.
function Progression.tryAwardChart(cfg: any, p: Profile, zoneId: string, now: number): boolean
	if zoneId ~= "gale" and zoneId ~= "contested" then
		return false
	end
	if p.charts >= cfg.Economy.DailyChartsNeeded or p.keelReadyAt > 0 then
		return false
	end
	local d = Progression.day(now)
	if p.lastChartDay == d then
		return false
	end
	p.charts += 1
	p.lastChartDay = d
	return true
end

-- The chart: every isle and dock a captain has flown past, inked once and kept for good.
function Progression.chartPlace(cfg: any, p: Profile, id: string): boolean
	if p.seen[id] then
		return false
	end
	p.seen[id] = true
	p.wallet.gleam += cfg.Economy.IsleGleam
	return true
end

export type KeelState = "none" | "forging" | "ready"
function Progression.keelState(p: Profile, now: number): KeelState
	if p.keelReadyAt <= 0 then
		return "none"
	elseif now < p.keelReadyAt then
		return "forging"
	end
	return "ready"
end

function Progression.canStartKeel(cfg: any, p: Profile): (boolean, string)
	if p.keelReadyAt > 0 then
		return false, "Keel already forged"
	end
	if p.charts < cfg.Economy.DailyChartsNeeded then
		return false,
			string.format(
				"Need %d Storm Charts (%d/%d)",
				cfg.Economy.DailyChartsNeeded,
				p.charts,
				cfg.Economy.DailyChartsNeeded
			)
	end
	for item, qty in cfg.Economy.KeelCost :: { [string]: number } do
		if (p.wallet[item] or 0) < qty then
			return false, "Not enough " .. (cfg.MaterialNames[item] or item)
		end
	end
	return true, "ok"
end

function Progression.startKeel(cfg: any, p: Profile, now: number): (boolean, string)
	local ok, why = Progression.canStartKeel(cfg, p)
	if not ok then
		return false, why
	end
	for item, qty in cfg.Economy.KeelCost :: { [string]: number } do
		p.wallet[item] = (p.wallet[item] or 0) - qty
	end
	p.keelReadyAt = now + cfg.Economy.KeelForgeHours * 3600
	return true, "ok"
end

function Progression.zoneAccess(cfg: any, p: Profile, zone: any, now: number): (boolean, string)
	if p.owned.Hull < zone.needsHull or p.loadout.Hull < zone.needsHull then
		return false, string.format("%s needs a %s hull", zone.name, cfg.Ship.Hull[zone.needsHull].name)
	end
	if zone.needsKeel and Progression.keelState(p, now) ~= "ready" then
		return false, "The Storm Wall needs a Storm Keel"
	end
	return true, "ok"
end

-- Crew expedition: an overnight timer that returns materials.
function Progression.expeditionState(p: Profile, now: number): "idle" | "away" | "back"
	if p.expeditionReadyAt <= 0 then
		return "idle"
	elseif now < p.expeditionReadyAt then
		return "away"
	end
	return "back"
end

function Progression.startExpedition(p: Profile, now: number, hours: number): boolean
	if p.expeditionReadyAt > 0 then
		return false
	end
	p.expeditionReadyAt = now + hours * 3600
	return true
end

-- Reward scales with the best zone you can reach. `roll` is uniform [0,1).
function Progression.collectExpedition(cfg: any, p: Profile, now: number, roll: () -> number): { [string]: number }?
	if Progression.expeditionState(p, now) ~= "back" then
		return nil
	end
	p.expeditionReadyAt = 0
	local tier = 1
	if p.owned.Hull >= 2 then
		tier = 2
	end
	if Progression.keelState(p, now) == "ready" then
		tier = 3
	end
	local zone = cfg.World.Zones[1]
	for _, z in cfg.World.Zones :: { any } do
		if z.tier == tier and not z.pvp then
			zone = z
		end
	end
	local out: { [string]: number } = { gleam = zone.crateValue * 8 }
	for _ = 1, 6 do
		local m = zone.materials[1 + math.floor(roll() * #zone.materials)]
		out[m] = (out[m] or 0) + 1
	end
	for item, qty in out do
		p.wallet[item] = (p.wallet[item] or 0) + qty
	end
	return out
end

-- Days at sea only ever count up: a day ashore costs nothing. Returns the gleam for the first login of a day.
function Progression.login(p: Profile, now: number): number
	local d = Progression.day(now)
	if p.lastLoginDay == d then
		return 0
	end
	p.streak += 1
	p.lastLoginDay = d
	local bonus = 25 * math.min(p.streak, 7)
	p.wallet.gleam = (p.wallet.gleam or 0) + bonus
	return bonus
end

-- Weekly charter progress: crates from the featured zone. Returns true when the goal completes.
function Progression.weeklyTick(p: Profile, charter: any, crates: { any }): boolean
	if p.weekly.week ~= charter.week then
		p.weekly = { week = charter.week, count = 0, claimed = false }
	end
	if p.weekly.claimed then
		return false
	end
	for _, c in crates do
		if c.zone == charter.zone or (charter.zone == "gale" and c.zone == "contested") then
			p.weekly.count += 1
		end
	end
	if p.weekly.count >= charter.goal then
		p.weekly.claimed = true
		p.wallet.gleam = (p.wallet.gleam or 0) + charter.rewardGleam
		p.dyes[charter.rewardDye] = true
		return true
	end
	return false
end

-- Cheapest module upgrade available at the player's rank (bot crews and sims use this).
function Progression.nextUpgrade(cfg: any, p: Profile, rank: number): (string?, any)
	local bestKind, bestLvl, bestCost = nil, nil, math.huge
	for _, kind in cfg.ModuleKinds :: { string } do
		local nextLvl = cfg.Ship[kind][p.owned[kind] + 1]
		if nextLvl and nextLvl.rank <= rank then
			local g = nextLvl.cost.gleam or 0
			if g < bestCost then
				bestKind, bestLvl, bestCost = kind, nextLvl, g
			end
		end
	end
	return bestKind, bestLvl
end

-- Buys the next level of a module. Checks rank and cost; never overdraws.
function Progression.buyModule(cfg: any, p: Profile, kind: string, rank: number): (boolean, string)
	local list = cfg.Ship[kind]
	if not list then
		return false, "Unknown module"
	end
	local nextLvl = list[p.owned[kind] + 1]
	if not nextLvl then
		return false, "Already maxed"
	end
	if nextLvl.rank > rank then
		return false, string.format("Needs rank %d", nextLvl.rank)
	end
	for item, qty in nextLvl.cost :: { [string]: number } do
		if (p.wallet[item] or 0) < qty then
			return false, "Not enough " .. (cfg.MaterialNames[item] or item)
		end
	end
	for item, qty in nextLvl.cost :: { [string]: number } do
		p.wallet[item] -= qty
	end
	p.owned[kind] += 1
	p.loadout[kind] = p.owned[kind]
	return true, nextLvl.name
end

function Progression.allMaxed(cfg: any, p: Profile): boolean
	for _, kind in cfg.ModuleKinds :: { string } do
		if p.owned[kind] < #cfg.Ship[kind] then
			return false
		end
	end
	return true
end

-- Renown: an endless prestige sink (titles, trail tiers, a hangar slot every 5).
-- Opens once the keel is forged, or once every module is maxed.
function Progression.renownOpen(cfg: any, p: Profile, now: number): boolean
	return Progression.keelState(p, now) == "ready" or Progression.allMaxed(cfg, p)
end

function Progression.buyRenown(cfg: any, economy: any, p: Profile, now: number): (boolean, string)
	if not Progression.renownOpen(cfg, p, now) then
		return false, "Forge the storm keel first"
	end
	local cost = economy.renownCost(cfg.Economy, p.renown)
	if (p.wallet.gleam or 0) < cost then
		return false, "Not enough Gleam"
	end
	p.wallet.gleam -= cost
	p.renown += 1
	if p.renown % 5 == 0 then
		p.slots = math.min(cfg.Economy.HangarSlotsMax, p.slots + 1)
	end
	return true, "Renown " .. p.renown
end

-- The next visible unlock: the next rank, labelled with what it opens.
-- Past the module ladder the goal becomes Renown (an endless prestige sink).
function Progression.nextGoal(cfg: any, p: Profile, economy: any): Goal
	local rank, into, need = economy.rankFromXp(cfg.Economy, p.xp)
	local unlocks = economy.unlocksAtRank(cfg, rank + 1)
	local label
	if #unlocks > 0 then
		label = string.format("Rank %d: %s", rank + 1, table.concat(unlocks, ", "))
	elseif rank < cfg.Economy.MaxRank then
		label = string.format("Rank %d: new hull dye", rank + 1)
	else
		label = "Renown " .. (p.renown + 1)
	end
	return { label = label, progress = math.clamp(into / need, 0, 1), rank = rank, kind = "rank" }
end

-- The first haul ashore earns enough, whatever it was worth, to fit a first part straight away.
function Progression.firstHaul(cfg: any, p: Profile): string?
	if p.tutorial > 0 then
		return nil
	end
	p.tutorial = 1
	local gift = cfg.Economy.FirstHaul
	local gave = false
	for k, v in gift.topUp do
		if (p.wallet[k] or 0) < v then
			p.wallet[k] = v
			gave = true
		end
	end
	return if gave then gift.line else nil
end

-- Tester stage presets: jump straight to any progression stage.
Progression.Stages = { "fresh", "rookie", "gale", "abyss", "veteran" }

function Progression.applyStage(cfg: any, economy: any, stage: string, now: number): Profile
	local p = Progression.new(cfg, now)
	local function set(rank: number, levels: { number }, wallet: { [string]: number })
		p.xp = economy.totalXpForRank(cfg.Economy, rank) + 1
		for i, kind in cfg.ModuleKinds :: { string } do
			p.owned[kind] = levels[i]
			p.loadout[kind] = levels[i]
		end
		for k, v in wallet do
			p.wallet[k] = v
		end
		p.tutorial = 2
	end
	if stage == "rookie" then
		set(4, { 1, 2, 2, 2, 2 }, { gleam = 320, timber = 24, brass = 12 })
	elseif stage == "gale" then
		set(7, { 2, 2, 3, 2, 3 }, { gleam = 2600, timber = 70, brass = 40, silk = 12 })
		p.charts = 3
		p.lastChartDay = Progression.day(now) - 1
	elseif stage == "abyss" then
		set(10, { 3, 3, 3, 3, 3 }, { gleam = 9000, timber = 120, brass = 90, silk = 40, stormglass = 20 })
		p.charts = cfg.Economy.DailyChartsNeeded
		p.keelReadyAt = now - 1
	elseif stage == "veteran" then
		set(18, { 4, 4, 4, 4, 4 }, {
			gleam = 80000,
			timber = 200,
			brass = 200,
			silk = 200,
			stormglass = 150,
			voidsteel = 80,
			skyglow = 40,
		})
		p.charts = cfg.Economy.DailyChartsNeeded
		p.keelReadyAt = now - 1
	end
	return p
end

return Progression
