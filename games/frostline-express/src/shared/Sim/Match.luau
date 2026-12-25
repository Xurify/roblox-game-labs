--!strict
-- Match: the pure voyage simulation. The server runs it in real time with humans
-- and bots; Lune specs run it thousands of times with bots only. No Roblox globals.
-- Dependencies (config, rng, bot brain, witness hook) are injected.

export type Rng = {
	float: () -> number,
	int: (lo: number, hi: number) -> number,
	chance: (p: number) -> boolean,
	seed: number,
}

export type Member = {
	id: string,
	name: string,
	isBot: boolean,
	role: string,
	traitor: boolean,
	status: string, -- "Active" | "Spirit" | "Brig"
	tread: number,
	coat: number,
	car: number,
	task: string?,
	taskArg: string?,
	taskEnds: number,
	arriveAt: number,
	nextThink: number,
	abilityReadyAt: number,
	sabotageReadyAt: number,
	snapReadyAt: number,
	hits: number,
	voteAt: number,
	lastHitAt: number,
	koUntil: number,
	mutineer: boolean,
	disarmedUntil: number,
	lastSabotageAt: number,
	soft: { [string]: number },
	pinged: { [string]: boolean },
	jobs: number,
	cluesFound: number,
	correctVotes: number,
	bounties: number,
	rookie: boolean,
	cast: string?, -- which of the twelve regulars this is
	tellAt: number,
}

export type Clue = {
	id: number,
	sabotage: number,
	kind: string, -- "Tread" | "Fibre" | "Residue"
	culprit: string,
	value: number,
	car: number,
	t: number,
	expiresAt: number,
	known: boolean,
	discovered: boolean,
	discoveredBy: string?,
	discoverable: boolean,
	bonus: boolean,
	torn: boolean?, -- snatched off the saboteur's back in the dark
}

export type Sabotage = { id: number, kind: string, culprit: string, t: number, car: number, clueIds: { number } }

-- The journey as it really happened, kept for the case file.
export type Truth = {
	t: number,
	leg: number,
	kind: string, -- Engine | Brakes | Poison | Snap
	culprit: string,
	name: string,
	car: number,
	victim: string?,
	seen: { [string]: { car: number, job: string?, status: string } }, -- where each human was at that moment
}
export type Ballot = { leg: number, votes: { [string]: string }, out: string? }
-- When a player stopped being crew, and how often each habit had shown by then.
export type Left = { leg: number, status: string, voted: boolean, tells: { [string]: number } }

-- The saboteur running back through the train in the dark.
export type Chase = { culprit: string, from: number, till: number, clue: number?, tried: { [string]: boolean } }

export type Event = { t: number, kind: string, a: string?, b: string?, n: number?, text: string }

export type HumanSpec = { id: string, name: string, canBeTraitor: boolean?, role: string?, rookie: boolean? }

export type Options = {
	humans: { HumanSpec }?,
	rookie: boolean?,
	aurora: boolean?,
	route: string?, -- "Classic" | "Junction"
	forceTraitors: { string }?,
	cast: { string }?, -- regulars who ride again ("Same crew, next train")
}

export type Brain = {
	think: (state: State, m: Member, rng: Rng, api: any) -> (string?, string?),
	vote: (state: State, m: Member, rng: Rng, api: any) -> string,
	onClue: ((state: State, clue: Clue, rng: Rng, api: any) -> ())?,
}

export type State = {
	cfg: any,
	t: number,
	phase: string, -- Depot | Travel | Stop | Hearing | Ended
	phaseEnds: number,
	leg: number,
	legProgress: number,
	legLength: number,
	firebox: number,
	coalStock: number,
	food: number,
	meat: number,
	warmth: number,
	freeze: number,
	engineBroken: boolean,
	brakesCut: boolean,
	poisonAt: number?,
	poisonClue: number?,
	overdriveUntil: number,
	sabotageLockUntil: number,
	members: { Member },
	byId: { [string]: Member },
	clues: { Clue },
	sabotages: { Sabotage },
	events: { Event },
	votes: { [string]: string },
	accusations: { [string]: { [string]: boolean } },
	lamps: { [string]: { leg: number, target: string } }, -- who the left-behind are pointing at
	winner: string?,
	endReason: string?,
	aurora: boolean,
	rookie: boolean,
	route: string,
	branch: string,
	switchThrown: boolean,
	blizzard: boolean,
	coldTimer: number,
	tunnelAt: number?, -- the line runs under the mountain: when it is announced
	darkAt: number?, -- and when the lamps die
	darkUntil: number,
	chase: Chase?,
	nextClueId: number,
	watchHook: ((state: State, car: number, culpritId: string) -> boolean)?,
	truth: { Truth },
	ballots: { Ballot },
	left: { [string]: Left },
	deeds: { [string]: { [number]: { [string]: number } } }, -- human -> leg -> job -> times
	lastJob: { [string]: { kind: string, t: number, car: number } },
	tells: { [string]: number }, -- member -> times their habit showed
	caught: { [string]: { [string]: number } }, -- human -> member -> times they saw it
	stats: {
		sabotageAttempts: number,
		sabotageBlocked: number,
		snaps: number,
		ejections: number,
		wrongEjections: number,
	},
}

local Match = {}

local function clamp(x: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, x))
end

local function emit(state: State, kind: string, text: string, a: string?, b: string?, n: number?)
	table.insert(state.events, { t = state.t, kind = kind, a = a, b = b, n = n, text = text })
end
Match.emit = emit

-- Off the crew for good: left behind at a hearing (`voted`), put in the brig, or a ghost.
function Match.remove(state: State, m: Member, status: string, voted: boolean?)
	m.status = status
	m.task = nil
	if not m.isBot and not state.left[m.id] then
		state.left[m.id] = { leg = state.leg, status = status, voted = voted == true, tells = table.clone(state.tells) }
	end
end

local function newMember(id: string, name: string, isBot: boolean): Member
	return {
		id = id,
		name = name,
		isBot = isBot,
		role = "Engineer",
		traitor = false,
		status = "Active",
		tread = 1,
		coat = 1,
		car = 2,
		task = nil,
		taskArg = nil,
		taskEnds = 0,
		arriveAt = 0,
		nextThink = 0,
		abilityReadyAt = 0,
		sabotageReadyAt = 0,
		snapReadyAt = 0,
		hits = 0,
		lastHitAt = -100,
		koUntil = 0,
		voteAt = 0,
		mutineer = false,
		disarmedUntil = 0,
		lastSabotageAt = -1000,
		soft = {},
		pinged = {},
		jobs = 0,
		cluesFound = 0,
		correctVotes = 0,
		bounties = 0,
		rookie = false,
		cast = nil,
		tellAt = 0,
	}
end

function Match.new(cfg: any, rng: Rng, opts: Options?): State
	local o: Options = opts or {}
	local M = cfg.Match
	local state: State = {
		cfg = cfg,
		t = 0,
		phase = "Depot",
		phaseEnds = M.DepotSeconds,
		leg = 1,
		legProgress = 0,
		legLength = M.LegSeconds,
		firebox = M.StartFirebox,
		coalStock = M.StartCoalStock,
		food = M.StartFood,
		meat = M.StartMeat,
		warmth = M.StartWarmth,
		freeze = 0,
		engineBroken = false,
		brakesCut = false,
		poisonAt = nil,
		poisonClue = nil,
		overdriveUntil = 0,
		sabotageLockUntil = 0,
		members = {},
		byId = {},
		clues = {},
		sabotages = {},
		events = {},
		votes = {},
		accusations = {},
		lamps = {},
		winner = nil,
		endReason = nil,
		aurora = o.aurora == true,
		rookie = o.rookie == true,
		route = o.route or "Classic",
		branch = "Valley",
		switchThrown = false,
		blizzard = false,
		coldTimer = 0,
		tunnelAt = nil,
		darkAt = nil,
		darkUntil = 0,
		nextClueId = 1,
		watchHook = nil,
		truth = {},
		ballots = {},
		left = {},
		deeds = {},
		lastJob = {},
		tells = {},
		caught = {},
		stats = { sabotageAttempts = 0, sabotageBlocked = 0, snaps = 0, ejections = 0, wrongEjections = 0 },
	}

	-- roster: humans first, then regulars from the cast. Nobody wears a coat that two others already wear.
	local humans = o.humans or {}
	local deck = table.clone(cfg.Cast)
	for i = #deck, 2, -1 do
		local j = rng.int(1, i)
		deck[i], deck[j] = deck[j], deck[i]
	end
	if o.cast then
		local again, rest = {}, {}
		for _, c in deck do
			table.insert(if table.find(o.cast, c.id) then again else rest, c)
		end
		table.move(rest, 1, #rest, #again + 1, again)
		deck = again
	end
	local worn = { 0, 0, 0, 0 }
	local passengers = {}
	for _, c in deck do
		if #passengers < M.CrewSize - math.min(#humans, M.CrewSize) and worn[c.coat] < 2 then
			worn[c.coat] += 1
			table.insert(passengers, c)
		end
	end
	for i = 1, M.CrewSize do
		local h = humans[i]
		local m: Member
		if h then
			m = newMember(h.id, h.name, false)
			m.rookie = h.rookie == true
			m.coat = 0
		else
			local c = passengers[i - #humans]
			m = newMember("bot" .. i, c.id, true)
			m.cast = c.id
			m.coat = c.coat
		end
		table.insert(state.members, m)
		state.byId[m.id] = m
	end

	-- humans take the coats that are left; every coat and every tread is worn by exactly two, never the same two
	local spare = {}
	for coat, n in worn do
		for _ = n + 1, 2 do
			table.insert(spare, coat)
		end
	end
	local order = {}
	for i, m in state.members do
		order[i] = i
		if m.coat == 0 then
			m.coat = table.remove(spare, rng.int(1, #spare)) :: number
		end
	end
	for i = #order, 2, -1 do
		local j = rng.int(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local shift = rng.int(1, 3)
	local treadPerm = { 1, 2, 3, 4 }
	for i = 4, 2, -1 do
		local j = rng.int(1, i)
		treadPerm[i], treadPerm[j] = treadPerm[j], treadPerm[i]
	end
	local first = {}
	for _, idx in order do
		local m = state.members[idx]
		local base = m.coat - 1 + (if first[m.coat] then shift else 0)
		first[m.coat] = true
		m.tread = treadPerm[base % 4 + 1]
	end

	-- roles
	local roleOrder = table.clone(cfg.RoleOrder)
	for i = #roleOrder, 2, -1 do
		local j = rng.int(1, i)
		roleOrder[i], roleOrder[j] = roleOrder[j], roleOrder[i]
	end
	for i, m in state.members do
		m.role = roleOrder[((i - 1) % #roleOrder) + 1]
	end
	for _, h in humans do
		local hm = state.byId[h.id]
		if hm and h.role and hm.role ~= h.role then
			for _, other in state.members do
				if other.isBot and other.role == h.role then
					other.role, hm.role = hm.role, other.role
					break
				end
			end
		end
	end

	-- traitors
	local forced = o.forceTraitors
	if forced then
		for _, id in forced do
			local m = state.byId[id]
			if m then
				m.traitor = true
			end
		end
	else
		local pool = {}
		for _, m in state.members do
			local eligible = m.isBot
			if not m.isBot then
				for _, h in humans do
					if h.id == m.id and h.canBeTraitor then
						eligible = true
					end
				end
			end
			if eligible then
				table.insert(pool, m)
			end
		end
		for _ = 1, M.Traitors do
			if #pool == 0 then
				break
			end
			local pick = table.remove(pool, rng.int(1, #pool)) :: Member
			pick.traitor = true
		end
	end

	local mult = if state.rookie then M.RookieCooldownMult else 1
	for _, m in state.members do
		m.car = rng.int(1, 5)
		m.nextThink = rng.float() * 2
		m.tellAt = rng.float() * M.TellEvery
		m.sabotageReadyAt = M.SabotageFirstDelay * mult + rng.float() * 15
		m.snapReadyAt = M.SnapFirstDelay * mult + rng.float() * 20
	end
	emit(state, "Phase", "All aboard! The Frostline departs soon.")
	return state
end

-- ---------------------------------------------------------------- queries

function Match.isActive(state: State, m: Member): boolean
	return m.status == "Active" and state.t >= m.koUntil
end

function Match.engineRunning(state: State): boolean
	return not state.engineBroken and state.firebox > 0
end

function Match.speed(state: State): number
	if state.phase ~= "Travel" or not Match.engineRunning(state) then
		return 0
	end
	local M = state.cfg.Match
	local s = 1
	if state.brakesCut then
		s *= M.BrakeSpeed
	end
	if state.t < state.overdriveUntil then
		s *= 1.4
	end
	if state.blizzard then
		s *= M.BlizzardSpeed
	end
	if Match.activeTraitors(state) == 0 then
		s *= M.ClearLineSpeed
	end
	return s
end

function Match.activeTraitors(state: State): number
	local n = 0
	for _, m in state.members do
		if m.traitor and m.status == "Active" then
			n += 1
		end
	end
	return n
end

function Match.activeCrew(state: State): number
	local n = 0
	for _, m in state.members do
		if not m.traitor and m.status == "Active" then
			n += 1
		end
	end
	return n
end

function Match.countTask(state: State, kind: string, arg: string?): number
	local n = 0
	for _, m in state.members do
		if m.task == kind and (arg == nil or m.taskArg == arg) and m.status == "Active" and not m.traitor then
			n += 1
		end
	end
	return n
end

-- Evidence score: hard clues that match this member's public traits.
function Match.evidence(state: State, target: Member): number
	local score = 0
	for _, c in state.clues do
		if c.discovered then
			if (c.kind == "Tread" and target.tread == c.value) or (c.kind == "Fibre" and target.coat == c.value) then
				-- on a rookie voyage the bots leave most of the reasoning about the scrap to whoever tore it off
				score += if c.torn and state.rookie then state.cfg.Match.RookieTornEvidence else 3
			elseif c.kind == "Residue" and c.culprit == target.id then
				score += 6
			end
		end
	end
	return score
end

function Match.isWatched(state: State, car: number, culpritId: string, rng: Rng): boolean
	local hook = state.watchHook
	if hook then
		return hook(state, car, culpritId)
	end
	for _, m in state.members do
		if m.id ~= culpritId and not m.traitor and Match.isActive(state, m) and m.car == car then
			if state.t >= m.arriveAt and rng.chance(0.55) then
				return true
			end
		end
	end
	return false
end

function Match.carOccupants(state: State, car: number, exceptId: string?): number
	local n = 0
	for _, m in state.members do
		if m.id ~= exceptId and not m.traitor and Match.isActive(state, m) and m.car == car then
			n += 1
		end
	end
	return n
end

-- ---------------------------------------------------------------- clues

local function clueLife(state: State, kind: string): number
	local M = state.cfg.Match
	local life = M.ClueLife[kind] or 100
	if state.blizzard then
		life *= M.BlizzardClueMult
	end
	if state.aurora then
		life *= M.AuroraClueMult
	end
	return life
end

local function addClue(state: State, sab: Sabotage, kind: string, value: number, car: number, bonus: boolean): Clue
	local M = state.cfg.Match
	local life = clueLife(state, kind)
	local clue: Clue = {
		id = state.nextClueId,
		sabotage = sab.id,
		kind = kind,
		culprit = sab.culprit,
		value = value,
		car = car,
		t = state.t,
		expiresAt = state.t + life,
		known = false,
		discovered = false,
		discoveredBy = nil,
		discoverable = life >= M.MinDiscoverableLife and car >= 1 and car <= 5,
		bonus = bonus,
	}
	state.nextClueId += 1
	table.insert(state.clues, clue)
	table.insert(sab.clueIds, clue.id)
	emit(state, "ClueSpawned", "A clue was left behind.", sab.culprit, nil, clue.id)
	return clue
end

function Match.clueById(state: State, id: number): Clue?
	for _, c in state.clues do
		if c.id == id then
			return c
		end
	end
	return nil
end

function Match.describeClue(state: State, c: Clue): string
	local cfg = state.cfg
	if c.kind == "Tread" then
		return `{cfg.Treads[c.value]} boot prints`
	elseif c.kind == "Fibre" then
		return `{cfg.Coats[c.value]} coat fibre`
	end
	local m = state.byId[c.culprit]
	return `sabotage residue on {if m then m.name else "?"}`
end

function Match.alarm(state: State, car: number, text: string)
	for _, c in state.clues do
		if c.car == car and not c.discovered and state.t < c.expiresAt then
			c.known = true
		end
	end
	emit(state, "Alarm", text, nil, nil, car)
end

function Match.discover(state: State, clueId: number, byId: string, rng: Rng, brain: Brain?): boolean
	local c = Match.clueById(state, clueId)
	if not c or c.discovered or state.t >= c.expiresAt then
		return false
	end
	c.discovered = true
	c.known = true
	c.discoveredBy = byId
	local by = state.byId[byId]
	if by then
		by.cluesFound += 1
	end
	local who = if by then by.name else "Someone"
	emit(
		state,
		"ClueFound",
		if c.torn
			then `{who} tore a scrap off a {string.lower(state.cfg.Coats[c.value])} coat.`
			else `{who} found {Match.describeClue(state, c)}.`,
		byId,
		nil,
		c.id
	)
	if brain and brain.onClue then
		brain.onClue(state, c, rng, Match)
	end
	return true
end

-- ---------------------------------------------------------------- pings

function Match.ping(state: State, fromId: string, kind: string, targetId: string?)
	local from = state.byId[fromId]
	if not from then
		return
	end
	local target = if targetId then state.byId[targetId] else nil
	local text = kind
	if kind == "Suspect" and target then
		text = `{from.name} suspects {target.name}!`
		state.accusations[target.id] = state.accusations[target.id] or {}
		state.accusations[target.id][from.id] = true
		for _, m in state.members do
			if m.isBot and not m.traitor and m.id ~= target.id and m.id ~= from.id then
				m.soft[target.id] = math.min(2, (m.soft[target.id] or 0) + 0.7)
			end
		end
	elseif kind == "Engine" then
		text = `{from.name} calls sabotage at the engine!`
	elseif kind == "Coal" then
		text = `{from.name} calls for coal!`
	elseif kind == "Clue" then
		text = `{from.name} found something here!`
	elseif kind == "Follow" then
		text = `{from.name} waves you over!`
	elseif kind == "Skip" then
		text = `{from.name} wants to skip the vote.`
	elseif kind == "Trust" and target then
		text = `{from.name} vouches for {target.name}.`
		for _, m in state.members do
			if m.isBot and not m.traitor and m.id ~= target.id then
				m.soft[target.id] = math.max(-1, (m.soft[target.id] or 0) - 0.5)
			end
		end
	end
	emit(state, "Ping", text, fromId, targetId)
end

-- Left behind, but not done: a voted-off or frozen human hangs one red lamp per leg on a passenger. The whole
-- train sees it, and the crew leans that way.
function Match.hangLamp(state: State, fromId: string, targetId: string): (boolean, string)
	local from, target = state.byId[fromId], state.byId[targetId]
	if not from or from.status == "Active" or state.phase == "Ended" or state.phase == "Depot" then
		return false, "Only the left-behind may hang the red lamp."
	end
	if not target or target.id == from.id or target.status ~= "Active" then
		return false, "Pick someone who is still aboard."
	end
	local old = state.lamps[fromId]
	if old and old.leg == state.leg then
		return false, "Your lamp is lit. You may move it after the next hearing."
	end
	state.lamps[fromId] = { leg = state.leg, target = targetId }
	for _, m in state.members do
		if m.isBot and not m.traitor and m.id ~= targetId then
			m.soft[targetId] = math.min(2, (m.soft[targetId] or 0) + state.cfg.Match.LampNudge)
		end
	end
	emit(state, "Ping", `{from.name} hangs a red lamp on {target.name}!`, fromId, targetId)
	return true, `Your red lamp burns for {target.name}.`
end

-- Did the last lamp point at a traitor? nil when no lamp was hung, or when a traitor hung it.
function Match.lampTrue(state: State, fromId: string): boolean?
	local lamp, from = state.lamps[fromId], state.byId[fromId]
	if not lamp or not from or from.traitor then
		return nil
	end
	local target = state.byId[lamp.target]
	return target ~= nil and target.traitor
end

-- ---------------------------------------------------------------- traitor actions

-- The further north, the harder the cold bites: frost gains scale up each leg.
function Match.frostMult(state: State): number
	local M = state.cfg.Match
	return (1 + M.FrostPerLeg * (math.max(state.leg, 1) - 1)) * (if state.rookie then M.RookieFrostMult else 1)
end

local function sabotageCooldown(state: State): number
	local M = state.cfg.Match
	return M.SabotageCooldown * (if state.rookie then M.RookieCooldownMult else 1)
end

-- What really happened, and where every human was when it did.
local function remember(state: State, kind: string, culprit: Member, car: number, victim: string?)
	local seen = {}
	for _, m in state.members do
		if not m.isBot then
			local last = state.lastJob[m.id]
			local job = if last and state.t - last.t < 14 and last.car == m.car then last.kind else nil
			seen[m.id] = { car = m.car, job = job, status = m.status }
		end
	end
	table.insert(state.truth, {
		t = state.t,
		leg = state.leg,
		kind = kind,
		culprit = culprit.id,
		name = culprit.name,
		car = car,
		victim = victim,
		seen = seen,
	})
end

-- A human watched a passenger's habit from close by.
function Match.witness(state: State, humanId: string, memberId: string)
	local mine = state.caught[humanId] or {}
	mine[memberId] = (mine[memberId] or 0) + 1
	state.caught[humanId] = mine
end

-- Every regular has one habit. It shows in both, but far more often in the guilty.
local function showTells(state: State, rng: Rng)
	local M = state.cfg.Match
	if (state.phase ~= "Travel" and state.phase ~= "Stop") or state.t < state.darkUntil then
		return
	end
	for _, m in state.members do
		if m.cast and state.t >= m.tellAt and Match.isActive(state, m) then
			m.tellAt = state.t + M.TellEvery * (0.7 + rng.float() * 0.6)
			if rng.chance(if m.traitor then M.TellGuilty else M.TellInnocent) then
				state.tells[m.id] = (state.tells[m.id] or 0) + 1
				emit(state, "Tell", m.cast, m.id)
			end
		end
	end
end

-- Apply a sabotage. Caller validated witnesses. Returns the sabotage record.
function Match.sabotage(state: State, culpritId: string, kind: string, rng: Rng): (boolean, string)
	local m = state.byId[culpritId]
	local M = state.cfg.Match
	if not m or not m.traitor or not Match.isActive(state, m) then
		return false, "Not a saboteur"
	end
	if state.phase == "Ended" then
		return false, "Voyage over"
	end
	if state.t < m.sabotageReadyAt then
		return false, "Sabotage on cooldown"
	end
	if state.t < state.sabotageLockUntil then
		return false, "Too soon after the last sabotage"
	end
	if state.phase ~= "Travel" and state.phase ~= "Stop" then
		return false, "Everyone is watching"
	end
	local car = if kind == "Engine" then 1 elseif kind == "Brakes" then 5 else 3
	if kind == "Engine" and state.engineBroken then
		return false, "Engine already down"
	elseif kind == "Brakes" and state.brakesCut then
		return false, "Brakes already cut"
	elseif kind == "Poison" and state.poisonAt ~= nil then
		return false, "Food already poisoned"
	end
	local sab: Sabotage =
		{ id = #state.sabotages + 1, kind = kind, culprit = m.id, t = state.t, car = car, clueIds = {} }
	table.insert(state.sabotages, sab)
	remember(state, kind, m, car)
	m.sabotageReadyAt = state.t + sabotageCooldown(state)
	m.lastSabotageAt = state.t
	state.sabotageLockUntil = state.t + M.SabotageGap
	state.freeze = clamp(state.freeze + (M.FrostOnSabotage[kind] or 0) * Match.frostMult(state), 0, 100)
	if kind == "Engine" then
		state.engineBroken = true
		state.firebox = 0 -- the saboteur dumps the fire
		addClue(state, sab, "Tread", m.tread, 1, false)
		local glow = state.aurora and rng.chance(M.AuroraBonusChance)
		if glow or rng.chance(M.FibreOnEngineChance) then
			addClue(state, sab, "Fibre", m.coat, 1, glow)
		end
		Match.alarm(state, 1, "The engine is sabotaged! Get to the Locomotive and repair it.")
	elseif kind == "Brakes" then
		state.brakesCut = true
		addClue(state, sab, "Tread", m.tread, 5, false)
		if state.aurora and rng.chance(M.AuroraBonusChance) then
			addClue(state, sab, "Fibre", m.coat, 5, true)
		end
		Match.alarm(state, 5, "The brakes are cut! Run to the Observation Car.")
	else
		state.poisonAt = state.t + M.PoisonDelay
		local c = addClue(state, sab, "Fibre", m.coat, 3, false)
		state.poisonClue = c.id
		if state.aurora and rng.chance(M.AuroraBonusChance) then
			addClue(state, sab, "Tread", m.tread, 3, true)
		end
	end
	return true, "Sabotaged " .. kind
end

function Match.coldSnap(state: State, traitorId: string, victimId: string, rng: Rng): (boolean, string)
	local m = state.byId[traitorId]
	local v = state.byId[victimId]
	local M = state.cfg.Match
	if not m or not v or not m.traitor or v.traitor then
		return false, "Invalid target"
	end
	if not Match.isActive(state, m) or not Match.isActive(state, v) then
		return false, "Target unavailable"
	end
	if state.t < m.snapReadyAt then
		return false, "Cold Snap on cooldown"
	end
	if v.rookie then
		return false, "Rookies are sheltered on their first voyages"
	end
	m.snapReadyAt = state.t + M.SnapCooldown * (if state.rookie then M.RookieCooldownMult else 1)
	m.lastSabotageAt = state.t
	Match.remove(state, v, "Spirit")
	state.stats.snaps += 1
	state.freeze = clamp(state.freeze + (M.FrostOnSabotage.Snap or 0) * Match.frostMult(state), 0, 100)
	local sab: Sabotage =
		{ id = #state.sabotages + 1, kind = "Snap", culprit = m.id, t = state.t, car = 4, clueIds = {} }
	table.insert(state.sabotages, sab)
	remember(state, "Snap", m, 4, v.name)
	addClue(state, sab, "Fibre", m.coat, 4, false)
	if state.aurora and rng.chance(M.AuroraBonusChance) then
		addClue(state, sab, "Tread", m.tread, 4, true)
	end
	Match.alarm(state, 4, `{v.name} is frozen solid! They were found in the Sleeper.`)
	emit(state, "Frozen", `{v.name} became a Frost Spirit.`, v.id)
	return true, "Cold Snap"
end

-- ---------------------------------------------------------------- crew jobs

local function jobMult(m: Member, state: State): number
	return if m.traitor then state.cfg.TaskEffects.TraitorJobMult else 1
end

export type JobSpec = {
	mode: "tap" | "burst" | "hold" | "coop",
	hold: number,
	taps: number,
}

local JOB_SPECS: { [string]: JobSpec } = {
	ThrowSwitch = { mode = "tap", hold = 0, taps = 1 },
	GatherCoal = { mode = "tap", hold = 0, taps = 1 },
	GatherMeat = { mode = "tap", hold = 0, taps = 1 },
	Shovel = { mode = "burst", hold = 0, taps = 2 },
	Stoke = { mode = "burst", hold = 0, taps = 3 },
	Cook = { mode = "hold", hold = 1.6, taps = 1 },
	Search = { mode = "hold", hold = 1.6, taps = 1 },
	Repair = { mode = "coop", hold = 3.2, taps = 1 },
	FixBrakes = { mode = "coop", hold = 2.4, taps = 1 },
}

-- Job input variety: instant taps, multi-tap bursts, steady holds, and two-person coop jobs.
function Match.jobSpec(kind: string): JobSpec
	return JOB_SPECS[kind] or { mode = "hold", hold = 1.6, taps = 1 }
end

-- Two-person heavy jobs run twice as fast and award +50% XP when a crewmate helps nearby.
function Match.coopHold(baseHold: number, helpers: number): number
	if helpers >= 1 then
		return baseHold * 0.5
	end
	return baseHold
end

function Match.coopBonusXp(baseXp: number, helpers: number): number
	if helpers >= 1 then
		return math.floor(baseXp * 1.5 + 0.5)
	end
	return baseXp
end

-- Apply a completed job (humans call this after a ProximityPrompt hold).
function Match.doTask(state: State, id: string, kind: string, arg: string?, rng: Rng, brain: Brain?): (boolean, string)
	local m = state.byId[id]
	local E = state.cfg.TaskEffects
	local M = state.cfg.Match
	if not m or not Match.isActive(state, m) then
		return false, "You can't work right now"
	end
	if state.phase == "Ended" then
		return false, "Voyage over"
	end
	local mult = jobMult(m, state)
	if kind == "Shovel" then
		if state.coalStock < 1 then
			return false, "The bunker is empty. Load coal at the next stop"
		end
		local move = math.min(E.ShovelMove, state.coalStock)
		state.coalStock -= move
		state.firebox = clamp(state.firebox + E.ShovelGain * (move / E.ShovelMove) * mult, 0, 100)
	elseif kind == "Stoke" then
		if state.coalStock < E.StokeCost then
			return false, "Not enough coal to stoke"
		end
		state.coalStock -= E.StokeCost
		state.warmth = clamp(state.warmth + E.StokeGain * mult, 0, 100)
	elseif kind == "Cook" then
		if state.meat < E.CookMeat then
			return false, "No meat. Hunt or search at a stop."
		end
		state.meat -= E.CookMeat
		local gain = E.CookGain * (if m.role == "Cook" then 1.5 else 1) * mult
		state.food = clamp(state.food + gain, 0, 100)
	elseif kind == "Repair" then
		if not state.engineBroken then
			return false, "Engine is fine"
		end
		state.engineBroken = false
		state.firebox = math.max(state.firebox, 20) -- repair includes relighting the boiler
		emit(state, "Repaired", `{m.name} repaired the engine and relit the boiler.`, m.id)
	elseif kind == "FixBrakes" then
		if not state.brakesCut then
			return false, "Brakes are fine"
		end
		state.brakesCut = false
		emit(state, "Repaired", `{m.name} fixed the brakes.`, m.id)
	elseif kind == "GatherCoal" then
		if state.phase ~= "Stop" then
			return false, "Only at stops"
		end
		state.coalStock = clamp(state.coalStock + E.GatherCoal * mult, 0, 120)
	elseif kind == "GatherMeat" then
		if state.phase ~= "Stop" then
			return false, "Only at stops"
		end
		state.meat = math.min(12, state.meat + (if m.role == "Hunter" then 2 else 1))
	elseif kind == "Search" then
		if state.phase ~= "Stop" then
			return false, "Only at stops"
		end
		if rng.chance(0.5) then
			state.coalStock = clamp(state.coalStock + 6, 0, 120)
		else
			state.meat = math.min(12, state.meat + 1)
		end
	elseif kind == "ThrowSwitch" then
		if state.route ~= "Junction" or state.phase ~= "Stop" or state.leg ~= M.JunctionLeg - 1 then
			return false, "No junction here"
		end
		state.branch = if state.branch == "Valley" then "Ridge" else "Valley"
		state.switchThrown = true
		emit(
			state,
			"Switch",
			if state.branch == "Ridge"
				then `{m.name} set the junction to Ridge Cut: shorter, into the blizzard.`
				else `{m.name} set the junction to Valley Loop: longer, sheltered.`,
			m.id
		)
	elseif kind == "Investigate" then
		local cid = tonumber(arg or "")
		local c = if cid then Match.clueById(state, cid) else nil
		if not c then
			return false, "Nothing to examine"
		end
		local p = if m.role == "Hunter"
				or m.role == "Conductor"
				or not m.isBot
			then M.SkilledDiscoverChance
			else M.DiscoverChance
		if rng.chance(p) then
			Match.discover(state, c.id, m.id, rng, brain)
		end
	elseif kind == "Patrol" then
		-- Sweep: walk the car, scrape rime off the gauges, look for tracks. Always available.
		if state.phase == "Hearing" then
			return false, "Everyone is at the hearing"
		end
	else
		return false, "Unknown job"
	end
	m.jobs += 1
	if not m.isBot then
		local mine: { [number]: { [string]: number } } = state.deeds[m.id] or {}
		local leg: { [string]: number } = mine[state.leg] or {}
		leg[kind] = (leg[kind] or 0) + 1
		mine[state.leg] = leg
		state.deeds[m.id] = mine
		state.lastJob[m.id] = { kind = kind, t = state.t, car = m.car }
	end
	-- working in a car can turn up a clue by chance
	for _, c in state.clues do
		if not c.discovered and c.car == m.car and state.t < c.expiresAt and rng.chance(0.2) then
			c.known = true
		end
	end
	return true, kind
end

-- Role abilities. targetId is used by Doctor.
function Match.useAbility(state: State, id: string, targetId: string?, rng: Rng, brain: Brain?): (boolean, string)
	local m = state.byId[id]
	if not m or not Match.isActive(state, m) then
		return false, "Can't act now"
	end
	if state.t < m.abilityReadyAt then
		return false, "Ability recharging"
	end
	local role = state.cfg.Roles[m.role]
	if m.role == "Engineer" then
		if state.coalStock < 6 then
			return false, "Need 6 coal for Overdrive"
		end
		state.coalStock -= 6
		state.overdriveUntil = state.t + 15
		emit(state, "Ability", `{m.name} opened the Overdrive valve!`, m.id)
	elseif m.role == "Cook" then
		state.food = clamp(state.food + 25 * jobMult(m, state), 0, 100)
		state.warmth = clamp(state.warmth + 10, 0, 100)
		if state.poisonAt then
			state.poisonAt = nil
			local cid = state.poisonClue
			emit(state, "Purged", `{m.name} found poison in the stew pot and purged it!`, m.id)
			Match.alarm(state, 3, "Poison in the pot! It was found in the Dining Car.")
			if cid and not m.traitor then
				Match.discover(state, cid, m.id, rng, brain)
			end
		else
			emit(state, "Ability", `{m.name} served a Hearty Stew.`, m.id)
		end
	elseif m.role == "Hunter" then
		local found = 0
		for _, c in state.clues do
			if not c.discovered and state.t < c.expiresAt and c.car == m.car then
				c.known = true
				if not m.traitor then
					Match.discover(state, c.id, m.id, rng, brain)
					found += 1
				end
			end
		end
		emit(
			state,
			"Ability",
			if found == 0
				then `{m.name} read the snow and found nothing new.`
				elseif found == 1 then `{m.name} read the snow and found a trail.`
				else `{m.name} read the snow and found {found} trails.`,
			m.id
		)
	elseif m.role == "Doctor" then
		local target = if targetId then state.byId[targetId] else nil
		if not target or target.id == m.id then
			return false, "Pick someone to diagnose"
		end
		if target.koUntil > state.t and target.status == "Active" then
			target.koUntil = state.t
			emit(state, "Ability", `{m.name} revived {target.name}.`, m.id, target.id)
		elseif state.t - target.lastSabotageAt <= state.cfg.Match.ResidueWindow and not m.traitor then
			local sab: Sabotage = {
				id = #state.sabotages + 1,
				kind = "Diagnosis",
				culprit = target.id,
				t = state.t,
				car = m.car,
				clueIds = {},
			}
			table.insert(state.sabotages, sab)
			local c = addClue(state, sab, "Residue", 0, m.car, false)
			Match.discover(state, c.id, m.id, rng, brain)
		else
			emit(state, "Ability", `{m.name} examined {target.name} and found no residue.`, m.id, target.id)
		end
	elseif m.role == "Conductor" then
		local latest: Clue? = nil
		for _, c in state.clues do
			if c.kind == "Tread" and not c.discovered and state.t < c.expiresAt then
				latest = c
			end
		end
		if latest and not m.traitor then
			Match.discover(state, latest.id, m.id, rng, brain)
		else
			emit(state, "Ability", `{m.name} read the alarm log: nothing new.`, m.id)
		end
	end
	m.abilityReadyAt = state.t + (if role then role.cooldown else 45)
	return true, if role then role.ability else "Ability"
end

-- ---------------------------------------------------------------- strikes (anti random kill)

export type StrikeResult = { ok: boolean, msg: string, ko: boolean?, outcome: string? }

function Match.strike(state: State, attackerId: string, targetId: string): StrikeResult
	local a = state.byId[attackerId]
	local b = state.byId[targetId]
	local M = state.cfg.Match
	if not a or not b or a.id == b.id then
		return { ok = false, msg = "No target" }
	end
	if not Match.isActive(state, a) or not Match.isActive(state, b) then
		return { ok = false, msg = "Target unavailable" }
	end
	if state.t < a.disarmedUntil then
		return { ok = false, msg = "You are disarmed" }
	end
	if state.t - b.lastHitAt > 6 then
		b.hits = 0
	end
	b.hits += 1
	b.lastHitAt = state.t
	if b.hits < M.StrikeHitsToKO then
		emit(state, "Hit", `{a.name} struck {b.name}!`, a.id, b.id, b.hits)
		return { ok = true, msg = "Hit", ko = false }
	end
	b.hits = 0
	if b.traitor then
		Match.remove(state, b, "Brig")
		a.bounties += 1
		emit(state, "Caught", `{a.name} subdued {b.name}: a TRAITOR! Off to the brig.`, a.id, b.id)
		return { ok = true, msg = "Traitor caught", ko = true, outcome = "Traitor" }
	elseif b.mutineer then
		b.mutineer = false
		b.koUntil = state.t + M.KOReviveSeconds
		a.bounties += 1
		emit(state, "Bounty", `{a.name} stopped the Mutineer {b.name} and claims the bounty.`, a.id, b.id)
		return { ok = true, msg = "Bounty claimed", ko = true, outcome = "Bounty" }
	end
	b.koUntil = state.t + M.KOReviveSeconds
	b.task = nil
	a.mutineer = true
	a.disarmedUntil = state.t + M.MutineerDisarmSeconds
	emit(
		state,
		"Mutineer",
		`{a.name} knocked out an innocent crewmate and is now a MUTINEER (disarmed, bounty {M.MutineerBounty}).`,
		a.id,
		b.id
	)
	return { ok = true, msg = "They were innocent. You are a Mutineer now.", ko = true, outcome = "Mutineer" }
end

-- ---------------------------------------------------------------- votes

function Match.castVote(state: State, voterId: string, targetId: string): boolean
	local v = state.byId[voterId]
	if state.phase ~= "Hearing" or not v or v.status ~= "Active" then
		return false
	end
	if targetId ~= "skip" then
		local t = state.byId[targetId]
		if not t or t.status ~= "Active" then
			return false
		end
	end
	state.votes[voterId] = targetId
	return true
end

local function resolveHearing(state: State)
	local M = state.cfg.Match
	local tally: { [string]: number } = {}
	for voter, target in state.votes do
		local v = state.byId[voter]
		if v and v.status == "Active" then
			local w = if v.role == "Conductor" then M.ConductorVoteWeight else 1
			tally[target] = (tally[target] or 0) + w
		end
	end
	local best, bestN, tie = nil :: string?, 0, false
	for target, n in tally do
		if target ~= "skip" then
			if n > bestN then
				best, bestN, tie = target, n, false
			elseif n == bestN then
				tie = true
			end
		end
	end
	local skipN = tally.skip or 0
	local ballot: Ballot = { leg = state.leg, votes = table.clone(state.votes), out = nil }
	table.insert(state.ballots, ballot)
	if best and not tie and bestN >= M.EjectMinVotes and bestN > skipN then
		local m = state.byId[best]
		if m then
			Match.remove(state, m, "Brig", true)
			ballot.out = best
			state.stats.ejections += 1
			if not m.traitor then
				state.stats.wrongEjections += 1
				-- accusers of an innocent lose trust
				local accusers = state.accusations[m.id] or {}
				for _, bot in state.members do
					if bot.isBot and not bot.traitor then
						for acc in accusers do
							bot.soft[acc] = math.min(2, (bot.soft[acc] or 0) + 1)
						end
					end
				end
			end
			for voter, target in state.votes do
				local v = state.byId[voter]
				if v and target == best and m.traitor then
					v.correctVotes += 1
				end
			end
			emit(
				state,
				"Ejected",
				if m.traitor
					then `The crew left {m.name} at the station. {m.name} WAS a traitor!`
					else `The crew left {m.name} at the station. {m.name} was innocent.`,
				m.id,
				nil,
				bestN
			)
		end
	else
		emit(state, "Hearing", "The hearing ends with no one left behind.")
	end
	state.votes = {}
end

-- ---------------------------------------------------------------- phases

local function legLength(state: State, leg: number): number
	local M = state.cfg.Match
	local len = M.LegSeconds
	if state.route == "Junction" and leg == M.JunctionLeg then
		len *= if state.branch == "Ridge" then M.RidgeLengthMult else M.ValleyLengthMult
	end
	return len
end

local function updateBlizzard(state: State)
	local M = state.cfg.Match
	state.blizzard = state.route == "Junction"
		and ((state.leg == M.JunctionLeg and state.branch == "Ridge") or state.leg == M.Legs)
end

local function finish(state: State, winner: string, reason: string)
	if state.winner then
		return
	end
	state.winner = winner
	state.endReason = reason
	state.phase = "Ended"
	emit(state, "End", reason, winner)
end
Match.finish = finish

local function enterTravel(state: State)
	state.phase = "Travel"
	state.legProgress = 0
	state.legLength = legLength(state, state.leg)
	updateBlizzard(state)
	state.phaseEnds = math.huge
	state.tunnelAt = if table.find(state.cfg.Match.TunnelLegs, state.leg)
		then state.t + state.cfg.Match.TunnelDelay
		else nil
	state.darkAt = nil
	emit(
		state,
		"Phase",
		if state.blizzard then "Departing into a BLIZZARD! Keep the stoves hot." else "The Frostline is moving.",
		nil,
		nil,
		state.leg
	)
end

Match.enterTravel = enterTravel

-- Cast the votes of bots whose thinking time is up (all of them when `all`).
function Match.botVotes(state: State, brain: Brain?, rng: Rng, all: boolean?)
	if not brain then
		return
	end
	for _, m in state.members do
		if m.isBot and m.status == "Active" and not state.votes[m.id] and (all or state.t >= m.voteAt) then
			state.votes[m.id] = brain.vote(state, m, rng, Match)
		end
	end
end

local function advancePhase(state: State, brain: Brain?, rng: Rng)
	local M = state.cfg.Match
	if state.phase == "Depot" then
		enterTravel(state)
	elseif state.phase == "Stop" then
		state.phase = "Hearing"
		state.phaseEnds = state.t + M.HearingSeconds
		state.votes = {}
		emit(state, "Phase", "Station hearing! Vote to leave a suspect behind, or skip.", nil, nil, state.leg)
		if brain then
			for _, m in state.members do
				if m.isBot and m.status == "Active" then
					-- bots make up their minds one at a time, so the board fills with suspense
					m.voteAt = state.t + M.HearingSeconds * (0.12 + rng.float() * 0.6)
				end
			end
		end
	elseif state.phase == "Hearing" then
		Match.botVotes(state, brain, rng, true)
		resolveHearing(state)
		state.leg += 1
		enterTravel(state)
	end
end

-- The lamps die in the tunnel. On the first leg a bot traitor always strikes the brakes, and everyone gets a glimpse
-- of the hat they wore. Later tunnels (and human traitors) only get the cover of darkness.
function Match.dark(state: State, rng: Rng)
	local M = state.cfg.Match
	state.darkUntil = state.t + M.TunnelDark
	local striker: Member? = nil
	for _, m in state.members do
		if m.traitor and Match.isActive(state, m) then
			if m.isBot then
				striker = striker or m
			else
				m.sabotageReadyAt = math.min(m.sabotageReadyAt, state.t)
				state.sabotageLockUntil = math.min(state.sabotageLockUntil, state.t)
			end
		end
	end
	if state.leg == 1 and striker and not state.brakesCut then
		-- a hat only one person aboard wears would end the hunt, so outside rookie voyages it stays a shape in the dark
		local wearers = 0
		for _, m in state.members do
			if m.role == striker.role and m.status == "Active" then
				wearers += 1
			end
		end
		local told = state.rookie or wearers > 1
		emit(
			state,
			"Dark",
			if told
				then `The brakes were cut. You glimpsed the hat of {if string.match(striker.role, "^[AEIOU]")
					then "an"
					else "a"} {striker.role}.`
				else "The brakes were cut in the dark.",
			striker.id,
			if told then striker.role else nil,
			5
		)
		striker.task = nil
		striker.car = 5
		if state.rookie then
			-- the dark is a free strike: it does not spend the saboteur's own next move
			local ready, lock = striker.sabotageReadyAt, state.sabotageLockUntil
			striker.sabotageReadyAt, state.sabotageLockUntil = state.t, state.t
			Match.sabotage(state, striker.id, "Brakes", rng)
			striker.sabotageReadyAt, state.sabotageLockUntil = ready, lock
		else
			-- outside rookie voyages nobody finds prints they could not see being made: the glimpse is the only clue
			state.brakesCut = true
			remember(state, "Brakes", striker, 5)
			state.freeze = clamp(state.freeze + M.FrostOnSabotage.Brakes, 0, 100)
			Match.alarm(state, 5, "The brakes are cut! Run to the Observation Car.")
		end
		striker.car = 4 -- gone before the lamps come back
		state.darkUntil = state.t + M.ChaseDark
		striker.nextThink = state.darkUntil
		state.chase = {
			culprit = striker.id,
			from = state.t + M.ChaseFrom,
			till = state.t + M.ChaseUntil,
			tried = {},
		}
	else
		emit(state, "Dark", "The lamps are out. Watch your neighbours.")
	end
end

-- One snatch each as the saboteur runs past. The first to connect tears off a scrap of the coat, which the whole
-- crew can read; the same coat is on two backs, so it narrows the list and does not end the hunt.
function Match.snatch(state: State, byId: string, rng: Rng, brain: Brain?): (boolean, number?)
	local chase, m = state.chase, state.byId[byId]
	if not chase or not m or m.traitor or not Match.isActive(state, m) then
		return false, nil
	end
	if state.phase ~= "Travel" or state.t < chase.from or state.t > chase.till or chase.tried[byId] then
		return false, nil
	end
	chase.tried[byId] = true
	local culprit = state.byId[chase.culprit]
	if not culprit then
		return false, nil
	end
	if not chase.clue then
		local sab: Sabotage = { id = 0, kind = "Brakes", culprit = culprit.id, t = state.t, car = m.car, clueIds = {} }
		local c = addClue(state, sab, "Fibre", culprit.coat, math.clamp(m.car, 1, 5), false)
		c.torn = true
		chase.clue = c.id
		-- the scuffle smears the prints made in the same dark: one trail from the tunnel, not two that end the hunt
		for _, other in state.clues do
			if
				other ~= c
				and other.culprit == culprit.id
				and not other.discovered
				and other.t >= chase.from - state.cfg.Match.ChaseFrom
			then
				other.expiresAt = state.t
			end
		end
		Match.discover(state, c.id, byId, rng, brain)
	end
	return true, culprit.coat
end

function Match.tick(state: State, dt: number, rng: Rng, brain: Brain?)
	if state.phase == "Ended" then
		return
	end
	local M = state.cfg.Match
	state.t += dt
	local t = state.t

	if state.phase == "Travel" then
		if state.tunnelAt and t >= state.tunnelAt then
			state.tunnelAt = nil
			state.darkAt = t + M.TunnelWarn
			emit(state, "Tunnel", "Tunnel ahead. Hold on to your lantern.")
		elseif state.darkAt and t >= state.darkAt then
			state.darkAt = nil
			Match.dark(state, rng)
		end
	end

	-- meters
	local running = Match.engineRunning(state)
	if state.phase == "Travel" then
		if running then
			state.firebox = clamp(state.firebox - M.FireboxBurn * dt, 0, 100)
		end
		local drain = M.WarmthDrain * (if state.blizzard then M.BlizzardWarmthMult else 1)
		if state.food <= 0 then
			drain *= M.HungerWarmthMult
		end
		state.warmth = clamp(state.warmth - drain * dt, 0, 100)
		if not Match.engineRunning(state) then
			state.freeze = clamp(state.freeze + M.FreezeRise * Match.frostMult(state) * dt, 0, 100)
		else
			state.freeze = clamp(state.freeze - M.FreezeFall * dt, 0, 100)
		end
		local spd = Match.speed(state)
		state.legProgress += spd * dt / state.legLength
	else
		local drain = M.WarmthDrainStop * (if state.food <= 0 then M.HungerWarmthMult else 1)
		state.warmth = clamp(state.warmth - drain * dt, 0, 100)
		-- the boiler idles at stops: it still needs a fire and a working engine
		if state.phase == "Stop" then
			if running then
				state.firebox = clamp(state.firebox - M.FireboxIdle * dt, 0, 100)
			end
			if Match.engineRunning(state) then
				state.freeze = clamp(state.freeze - M.FreezeFall * dt, 0, 100)
			else
				state.freeze = clamp(state.freeze + M.FreezeRiseStop * Match.frostMult(state) * dt, 0, 100)
			end
		else
			state.freeze = clamp(state.freeze - M.FreezeFall * dt, 0, 100)
		end
	end
	state.food = clamp(state.food - M.FoodDrain * dt, 0, 100)

	-- poisoned meal
	if state.poisonAt and t >= state.poisonAt then
		state.poisonAt = nil
		state.warmth = clamp(state.warmth - M.PoisonWarmthHit, 0, 100)
		state.food = clamp(state.food - M.PoisonFoodHit, 0, 100)
		Match.alarm(state, 3, "Supper was poisoned! The whole crew is cold and sick.")
	end

	-- cold victims
	if state.warmth <= 0 then
		state.coldTimer += dt
		if state.coldTimer >= M.ColdVictimEvery then
			state.coldTimer = 0
			local pool: { Member } = {}
			for _, m in state.members do
				-- a newcomer never spends their first voyages as a ghost because the crew let the stoves go out
				local spared = m.rookie and not m.isBot
				if Match.isActive(state, m) and not m.traitor and not spared then
					table.insert(pool, m)
				end
			end
			if #pool > 0 then
				local v = pool[rng.int(1, #pool)]
				Match.remove(state, v, "Spirit")
				emit(state, "Frozen", `{v.name} froze in the cold. Stoke the stoves!`, v.id)
			end
		end
	else
		state.coldTimer = 0
	end

	showTells(state, rng)

	-- bots
	if brain then
		for _, m in state.members do
			if m.isBot and m.status == "Active" then
				if t < m.koUntil then
					m.task = nil
				elseif m.task and t >= m.taskEnds then
					local kind = m.task :: string
					local arg = m.taskArg
					m.task = nil
					Match.completeBotTask(state, m, kind, arg, rng, brain)
				end
				if not m.task and t >= m.nextThink and t >= m.koUntil and (state.phase :: string) ~= "Ended" then
					local kind, arg = brain.think(state, m, rng, Match)
					if kind then
						Match.assign(state, m, kind, arg, rng)
					else
						m.nextThink = t + 1
					end
				end
			end
		end
	end

	-- win checks
	if (state.phase :: string) == "Ended" then
		return
	end
	if state.freeze >= M.FreezeLimit then
		finish(state, "Traitors", "The boiler froze solid. The traitors stopped the Frostline!")
		return
	end
	local traitors = Match.activeTraitors(state)
	if traitors > 0 and Match.activeCrew(state) <= traitors then
		finish(state, "Traitors", "Too few loyal crew remain. The traitors seized the train!")
		return
	end
	if t > 20 * 60 then
		finish(state, "Traitors", "The line closed for the season. The voyage failed.")
		return
	end

	-- phase transitions
	if state.phase == "Travel" and state.legProgress >= 1 then
		if state.leg >= M.Legs then
			finish(state, "Crew", `The Frostline reached {state.cfg.TerminusName} with the engine roaring. Crew wins!`)
			return
		end
		state.phase = "Stop"
		state.phaseEnds = t + M.StopSeconds
		state.blizzard = false
		emit(
			state,
			"Phase",
			`Arrived at {state.cfg.StopNames[state.leg] or "a siding"}. Scavenge for 90 seconds!`,
			nil,
			nil,
			state.leg
		)
	elseif state.phase == "Hearing" and t < state.phaseEnds then
		Match.botVotes(state, brain, rng)
	elseif t >= state.phaseEnds then
		advancePhase(state, brain, rng)
	end
end

-- Bots: commit to a task, with walk time derived from car distance.
function Match.assign(state: State, m: Member, kind: string, arg: string?, rng: Rng)
	local def = state.cfg.Tasks[kind]
	if not def then
		m.nextThink = state.t + 1
		return
	end
	local car = def.car
	if car == 0 then
		if kind == "Investigate" then
			local c = Match.clueById(state, tonumber(arg or "") or -1)
			car = if c then c.car else m.car
		elseif (kind == "ColdSnap" or kind == "Apprehend") and arg then
			local v = state.byId[arg]
			car = if v then v.car else m.car
		elseif kind == "Ability" then
			car = m.car
		else
			car = if state.phase == "Stop" and rng.chance(0.5) then 6 else rng.int(1, 5)
		end
	end
	local from = if m.car == 6 then 3 else m.car
	local to = if car == 6 then 3 else car
	local walk = 1.5 + math.abs(from - to) * 2.2 + (if (car == 6) ~= (m.car == 6) then 3 else 0)
	local dur = def.dur
	if (kind == "Repair" or kind == "FixBrakes") and m.role == "Engineer" then
		dur *= state.cfg.TaskEffects.EngineerRepairMult
	end
	if kind == "Repair" or kind == "FixBrakes" then
		-- bots never finish before a player has read the alarm and could have run there first
		local last = state.sabotages[#state.sabotages]
		if last then
			walk = math.max(walk, last.t + state.cfg.Match.BotRepairHeadStart - state.t - dur)
		end
	end
	m.task = kind
	m.taskArg = arg
	m.car = car
	m.arriveAt = state.t + walk
	m.taskEnds = state.t + walk + dur
	m.nextThink = m.taskEnds + rng.float() * 1.2
end

function Match.completeBotTask(state: State, m: Member, kind: string, arg: string?, rng: Rng, brain: Brain)
	local def = state.cfg.Tasks[kind]
	if def and def.traitorOnly then
		state.stats.sabotageAttempts += 1
		if Match.isWatched(state, m.car, m.id, rng) then
			state.stats.sabotageBlocked += 1
			m.sabotageReadyAt = math.max(m.sabotageReadyAt, state.t + 8)
			return
		end
		if kind == "SabEngine" then
			Match.sabotage(state, m.id, "Engine", rng)
		elseif kind == "SabBrakes" then
			Match.sabotage(state, m.id, "Brakes", rng)
		elseif kind == "Poison" then
			Match.sabotage(state, m.id, "Poison", rng)
		elseif kind == "ColdSnap" and arg then
			local v = state.byId[arg]
			if v and v.car == m.car and Match.carOccupants(state, m.car, v.id) == 0 then
				Match.coldSnap(state, m.id, v.id, rng)
			else
				m.snapReadyAt = math.max(m.snapReadyAt, state.t + 10)
			end
		end
		return
	end
	if kind == "Ability" then
		Match.useAbility(state, m.id, arg, rng, brain)
	elseif kind == "Apprehend" and arg then
		local target = state.byId[arg]
		if target and Match.isActive(state, target) then
			for _ = 1, state.cfg.Match.StrikeHitsToKO do
				Match.strike(state, m.id, target.id)
			end
		end
	else
		local ok = Match.doTask(state, m.id, kind, arg, rng, brain)
		if not ok then
			m.nextThink = state.t + 0.5
		end
	end
end

-- Human joins mid-voyage: take over an active loyal bot (never a traitor).
function Match.addHuman(state: State, id: string, name: string, rookie: boolean?): Member?
	if state.byId[id] then
		return state.byId[id]
	end
	local pick: Member? = nil
	for _, m in state.members do
		if m.isBot and not m.traitor and m.status == "Active" then
			pick = m
			break
		end
	end
	if not pick then
		return nil
	end
	local m = pick :: Member
	state.byId[m.id] = nil
	m.id = id
	m.name = name
	m.cast = nil
	m.isBot = false
	m.task = nil
	m.rookie = true -- whoever climbs aboard mid-voyage is sheltered until the next one
	if rookie then
		state.rookie = true
	end
	state.byId[id] = m
	emit(state, "Join", `{name} climbed aboard as the {m.role}.`, id)
	return m
end

function Match.removeHuman(state: State, id: string)
	local m = state.byId[id]
	if not m then
		return
	end
	state.byId[id] = nil
	m.id = "bot_" .. id
	m.isBot = true
	m.name ..= " (bot)"
	state.byId[m.id] = m
end

return Match
