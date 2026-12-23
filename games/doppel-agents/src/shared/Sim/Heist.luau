--!strict
-- One heist round as a pure state machine: phases, channels (hack/crack/extract),
-- intel at risk, the package, the extraction countdown, downs and payout.
-- The server owns space (distance, line of sight); this owns rules and numbers.

export type Phase = "intro" | "infiltrate" | "vault" | "extract" | "results" | "done"
export type ChannelKind = "hack" | "crack" | "extract"

export type Tuning = {
	DurationSeconds: number,
	ResultsSeconds: number,
	VaultIntelThreshold: number,
	VaultDeadlineSeconds: number,
	CrackSeconds: number,
	CrackIntelRequired: number,
	ExtractCountdownSeconds: number,
	ExtractChannelSeconds: number,
	HackSeconds: number,
	TerminalCooldownSeconds: number,
	RespawnSeconds: number,
	BlackoutChance: number,
	BlackoutAt: number,
	BlackoutSeconds: number,
	ToastStart: number,
	ToastEnd: number,
}
export type Rewards = {
	IntelCred: number,
	IntelXp: number,
	CopyXp: number,
	TakedownCred: number,
	TakedownXp: number,
	CrackCred: number,
	CrackXp: number,
	ExtractCred: number,
	ExtractXp: number,
	ParticipationCred: number,
	ParticipationXp: number,
	ParticipationXpPerMinute: number,
	FirstIntelBonusXp: number,
	FirstIntelBonusCred: number,
	CrewBonus: number,
	GalaBonus: number,
}

export type Score =
	{ copies: number, intel: number, takedowns: number, cracks: number, extracts: number, downs: number }
export type Spy = {
	id: string,
	name: string,
	bot: boolean,
	crew: number,
	rookie: boolean,
	firstIntel: boolean, -- still owed the first-intel bonus
	intel: number, -- held, unbanked: lose half when downed
	package: boolean,
	downed: boolean,
	respawn: number,
	channel: ChannelKind?,
	channelLeft: number,
	channelTarget: number,
	pendingCred: number,
	xp: number,
	score: Score,
}
export type Event = { kind: string, spy: string?, other: string?, value: number?, text: string? }
export type Heist = {
	phase: Phase,
	phaseLeft: number,
	clock: number, -- seconds since infiltration began
	mapId: string,
	gala: boolean,
	spies: { [string]: Spy },
	order: { string },
	banked: number,
	vaultOpen: boolean,
	packageState: string, -- "vault" | "carried" | "dropped"
	carrier: string?,
	extractLeft: number,
	terminals: { [number]: number }, -- cooldown left per terminal index
	winnerCrew: number?,
	winner: string?,
	blackoutAt: number, -- -1 if none this round
	blackoutLeft: number,
	toast: boolean,
}
export type Payout = { id: string, cred: number, xp: number, won: boolean, lines: { string } }

local Heist = {}

function Heist.new(mapId: string, gala: boolean, introSeconds: number, rand: () -> number, t: Tuning): Heist
	return {
		phase = "intro",
		phaseLeft = introSeconds,
		clock = 0,
		mapId = mapId,
		gala = gala,
		spies = {},
		order = {},
		banked = 0,
		vaultOpen = false,
		packageState = "vault",
		carrier = nil,
		extractLeft = 0,
		terminals = {},
		winnerCrew = nil,
		winner = nil,
		blackoutAt = if rand() < t.BlackoutChance then t.BlackoutAt else -1,
		blackoutLeft = 0,
		toast = false,
	}
end

export type JoinOptions = { bot: boolean, crew: number, rookie: boolean, firstIntel: boolean }

function Heist.join(h: Heist, id: string, name: string, o: JoinOptions): Spy
	local s: Spy = {
		id = id,
		name = name,
		bot = o.bot,
		crew = o.crew,
		rookie = o.rookie,
		firstIntel = o.firstIntel,
		intel = 0,
		package = false,
		downed = false,
		respawn = 0,
		channel = nil,
		channelLeft = 0,
		channelTarget = 0,
		pendingCred = 0,
		xp = 0,
		score = { copies = 0, intel = 0, takedowns = 0, cracks = 0, extracts = 0, downs = 0 },
	}
	h.spies[id] = s
	table.insert(h.order, id)
	return s
end

local function dropPackage(h: Heist, s: Spy, events: { Event })
	if s.package then
		s.package = false
		h.packageState = "dropped"
		h.carrier = nil
		table.insert(events, { kind = "packageDropped", spy = s.id })
	end
end

function Heist.leave(h: Heist, id: string): { Event }
	local events: { Event } = {}
	local s = h.spies[id]
	if s then
		dropPackage(h, s, events)
		h.spies[id] = nil
		local i = table.find(h.order, id)
		if i then
			table.remove(h.order, i)
		end
	end
	return events
end

-- Crew bonus (2+ humans in one crew) and Gala bonus stack additively.
function Heist.multiplier(h: Heist, s: Spy, r: Rewards): number
	local humans = 0
	for _, id in h.order do
		local o = h.spies[id]
		if o and not o.bot and o.crew == s.crew then
			humans += 1
		end
	end
	return 1 + (if humans >= 2 then r.CrewBonus else 0) + (if h.gala then r.GalaBonus else 0)
end

local function award(h: Heist, s: Spy, xp: number, cred: number, reason: string, r: Rewards, events: { Event })
	local m = Heist.multiplier(h, s, r)
	local gx = math.floor(xp * m + 0.5)
	s.xp += gx
	s.pendingCred += cred
	table.insert(events, { kind = "xp", spy = s.id, value = gx, text = reason })
end

function Heist.active(h: Heist): boolean
	return h.phase == "infiltrate" or h.phase == "vault" or h.phase == "extract"
end

function Heist.copy(h: Heist, id: string, r: Rewards): { Event }
	local events: { Event } = {}
	local s = h.spies[id]
	if s and (Heist.active(h) or h.phase == "intro") and not s.downed then
		s.score.copies += 1
		award(h, s, r.CopyXp, 0, "Look copied", r, events)
	end
	return events
end

-- Validate and start a channel. Returns ok, reason.
function Heist.begin(
	h: Heist,
	id: string,
	kind: ChannelKind,
	target: number,
	t: Tuning,
	rookieMul: number
): (boolean, string?)
	local s = h.spies[id]
	if not s or s.downed then
		return false, "down"
	end
	if not Heist.active(h) then
		return false, "phase"
	end
	if s.channel then
		return false, "busy"
	end
	local seconds
	if kind == "hack" then
		if (h.terminals[target] or 0) > 0 then
			return false, "cooldown"
		end
		seconds = t.HackSeconds
	elseif kind == "crack" then
		if not h.vaultOpen or h.packageState ~= "vault" then
			return false, "vault"
		end
		if s.intel < t.CrackIntelRequired then
			return false, "intel"
		end
		seconds = t.CrackSeconds * (if s.bot and rookieMul > 1 then rookieMul else 1)
	else
		if not s.package then
			return false, "package"
		end
		seconds = t.ExtractChannelSeconds
	end
	s.channel = kind
	s.channelLeft = seconds
	s.channelTarget = target
	return true, nil
end

function Heist.cancel(h: Heist, id: string)
	local s = h.spies[id]
	if s then
		s.channel = nil
		s.channelLeft = 0
	end
end

-- Someone else already finished the same crack/terminal: cancel competing channels.
local function cancelOthers(h: Heist, kind: ChannelKind, target: number)
	for _, id in h.order do
		local o = h.spies[id]
		if o and o.channel == kind and (kind == "crack" or o.channelTarget == target) then
			o.channel = nil
		end
	end
end

local function complete(h: Heist, s: Spy, t: Tuning, r: Rewards, events: { Event })
	local kind = s.channel
	s.channel = nil
	if kind == "hack" then
		if (h.terminals[s.channelTarget] or 0) > 0 then
			return
		end
		h.terminals[s.channelTarget] = t.TerminalCooldownSeconds
		cancelOthers(h, "hack", s.channelTarget)
		s.intel += 1
		s.score.intel += 1
		h.banked += 1
		award(h, s, r.IntelXp, 0, "Intel", r, events)
		table.insert(events, { kind = "intel", spy = s.id, value = s.channelTarget })
		if s.firstIntel then
			s.firstIntel = false
			s.xp += r.FirstIntelBonusXp
			s.pendingCred += r.FirstIntelBonusCred
			table.insert(events, { kind = "xp", spy = s.id, value = r.FirstIntelBonusXp, text = "First intel bonus" })
			table.insert(events, { kind = "firstWin", spy = s.id })
		end
	elseif kind == "crack" then
		if h.packageState ~= "vault" then
			return
		end
		cancelOthers(h, "crack", 0)
		s.intel -= t.CrackIntelRequired -- intel is spent opening the inner door
		s.package = true
		s.score.cracks += 1
		h.packageState = "carried"
		h.carrier = s.id
		h.phase = "extract"
		h.extractLeft = t.ExtractCountdownSeconds
		award(h, s, r.CrackXp, r.CrackCred, "Vault cracked", r, events)
		table.insert(events, { kind = "cracked", spy = s.id })
	elseif kind == "extract" then
		if not s.package then
			return
		end
		s.package = false
		s.score.extracts += 1
		h.packageState = "extracted"
		h.carrier = nil
		h.winner = s.id
		h.winnerCrew = s.crew
		award(h, s, r.ExtractXp, r.ExtractCred, "Extracted", r, events)
		table.insert(events, { kind = "extracted", spy = s.id })
		h.phase = "results"
		h.phaseLeft = t.ResultsSeconds
	end
end

function Heist.pickup(h: Heist, id: string, t: Tuning): { Event }
	local events: { Event } = {}
	local s = h.spies[id]
	if s and not s.downed and h.packageState == "dropped" and Heist.active(h) then
		s.package = true
		h.packageState = "carried"
		h.carrier = s.id
		if h.extractLeft <= 0 then
			h.extractLeft = t.ExtractCountdownSeconds
		end
		table.insert(events, { kind = "pickup", spy = s.id })
	end
	return events
end

-- May `byId` take the mask off `victimId`? Only a rival who has been caught out can lose it that way.
function Heist.canUnmask(h: Heist, victimId: string, byId: string, caught: boolean, safe: boolean): boolean
	local v, by = h.spies[victimId], h.spies[byId]
	return caught
		and not safe
		and victimId ~= byId
		and v ~= nil
		and by ~= nil
		and not v.downed
		and not by.downed
		and Heist.active(h)
end

-- A spy goes down (tranq, gunfire, turret). Half their held intel goes to the attacker.
function Heist.down(h: Heist, victimId: string, byId: string?, t: Tuning, r: Rewards): { Event }
	local events: { Event } = {}
	local v = h.spies[victimId]
	if not v or v.downed or not Heist.active(h) then
		return events
	end
	v.downed = true
	v.respawn = t.RespawnSeconds
	v.channel = nil
	v.score.downs += 1
	local lost = math.ceil(v.intel / 2)
	v.intel -= lost
	dropPackage(h, v, events)
	local by = if byId then h.spies[byId] else nil
	if by and by ~= v then
		by.intel += lost
		by.score.takedowns += 1
		award(h, by, r.TakedownXp, r.TakedownCred, "Takedown", r, events)
	end
	table.insert(events, { kind = "down", spy = v.id, other = byId, value = lost })
	return events
end

local function finishRound(h: Heist, t: Tuning, events: { Event })
	h.phase = "results"
	h.phaseLeft = t.ResultsSeconds
	for _, id in h.order do
		local s = h.spies[id]
		if s then
			s.channel = nil
		end
	end
	table.insert(events, { kind = "timeout" })
end

function Heist.step(h: Heist, dt: number, t: Tuning, r: Rewards): { Event }
	local events: { Event } = {}
	if h.phase == "intro" then
		h.phaseLeft -= dt
		if h.phaseLeft <= 0 then
			h.phase = "infiltrate"
			table.insert(events, { kind = "phase", text = "infiltrate" })
		end
		return events
	elseif h.phase == "results" then
		h.phaseLeft -= dt
		if h.phaseLeft <= 0 then
			h.phase = "done"
			table.insert(events, { kind = "phase", text = "done" })
		end
		return events
	elseif h.phase == "done" then
		return events
	end

	h.clock += dt
	for idx, left in h.terminals do
		h.terminals[idx] = if left - dt > 0 then left - dt else nil
	end
	if not h.vaultOpen and (h.banked >= t.VaultIntelThreshold or h.clock >= t.VaultDeadlineSeconds) then
		h.vaultOpen = true
		if h.phase == "infiltrate" then
			h.phase = "vault"
		end
		table.insert(events, { kind = "vaultOpen" })
	end
	if h.blackoutAt >= 0 and h.clock >= h.blackoutAt and h.blackoutLeft <= 0 then
		h.blackoutAt = -1
		h.blackoutLeft = t.BlackoutSeconds
		table.insert(events, { kind = "blackout", value = t.BlackoutSeconds })
	elseif h.blackoutLeft > 0 then
		h.blackoutLeft -= dt
		if h.blackoutLeft <= 0 then
			table.insert(events, { kind = "lightsOn" })
		end
	end
	local toast = h.clock >= t.ToastStart and h.clock < t.ToastEnd
	if toast ~= h.toast then
		h.toast = toast
		table.insert(events, { kind = if toast then "toast" else "toastEnd" })
	end

	for _, id in h.order do
		local s = h.spies[id]
		if s then
			if s.downed then
				s.respawn -= dt
				if s.respawn <= 0 then
					s.downed = false
					table.insert(events, { kind = "respawn", spy = s.id })
				end
			elseif s.channel then
				s.channelLeft -= dt
				if s.channelLeft <= 0 then
					complete(h, s, t, r, events)
					if h.phase == "results" then
						return events
					end
				end
			end
		end
	end

	if h.phase == "extract" and h.extractLeft > 0 then
		h.extractLeft -= dt
		if h.extractLeft <= 0 then
			-- countdown blown: the package auto-returns to the vault, carrier is revealed
			local carrier = if h.carrier then h.spies[h.carrier] else nil
			if carrier then
				carrier.package = false
				carrier.channel = nil
			end
			h.carrier = nil
			h.packageState = "vault"
			h.phase = "vault"
			table.insert(events, { kind = "packageReset", spy = if carrier then carrier.id else nil })
		end
	end

	if h.clock >= t.DurationSeconds then
		finishRound(h, t, events)
	end
	return events
end

-- Final payout. Held intel converts to Cred now (it was at risk until this moment).
function Heist.payout(h: Heist, r: Rewards): { Payout }
	local out: { Payout } = {}
	for _, id in h.order do
		local s = h.spies[id]
		if s then
			local m = Heist.multiplier(h, s, r)
			local won = h.winnerCrew ~= nil and h.winnerCrew == s.crew
			local lines: { string } = {}
			local cred = s.pendingCred + s.intel * r.IntelCred + r.ParticipationCred
			-- time-on-mission XP keeps session progress steady however fast rounds end
			local xp = r.ParticipationXp + math.floor(r.ParticipationXpPerMinute * h.clock / 60)
			table.insert(lines, `Intel banked x{s.intel}`)
			if won and h.winner ~= s.id then
				cred += math.floor(r.ExtractCred * 0.5)
				xp += math.floor(r.ExtractXp * 0.5)
				table.insert(lines, "Crew extraction share")
			end
			if m > 1 then
				table.insert(lines, `Bonus x{m}`)
			end
			table.insert(out, {
				id = s.id,
				cred = math.floor(cred * m + 0.5),
				xp = math.floor(xp * m + 0.5),
				won = won,
				lines = lines,
			})
		end
	end
	return out
end

return Heist
