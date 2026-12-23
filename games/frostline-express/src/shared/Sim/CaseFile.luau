--!strict
-- CaseFile: what really happened on a voyage, set beside what one player did about it. Also the notebook of regulars
-- and the line the conductor says when someone comes back. Pure: reads the match state, never changes it.
local CaseFile = {}

export type Row = {
	stop: number,
	name: string,
	reached: boolean,
	truth: string,
	you: string,
	vote: string?,
	verdict: string?, -- Right | Wrong | Skip
	out: string?,
	kind: string, -- Engine | Brakes | Poison | Snap | Quiet
	close: boolean, -- the player stood beside the saboteur
	away: boolean?, -- off the crew since an earlier stop, and already told so
}
export type Liar = {
	id: string,
	name: string,
	cast: string?,
	coat: number,
	role: string,
	you: boolean,
	shown: number,
	caught: number,
	habit: string?,
}
export type File = {
	traitor: boolean,
	rows: { Row },
	last: string?, -- what happened after the final stop
	liars: { Liar },
	truth: string,
	right: number,
	of: number,
	hidden: number, -- stops passed before anyone voted for you
	stops: number,
	ashore: boolean, -- left behind: the habits are counted up to that moment
}

local DOING = {
	Shovel = "shovelling coal",
	Stoke = "stoking the stove",
	Cook = "cooking",
	Repair = "mending the engine",
	FixBrakes = "mending the brakes",
	Patrol = "winding a watch clock",
	Investigate = "looking for prints",
	GatherCoal = "loading coal",
	GatherMeat = "out hunting",
	Search = "searching the station",
	ThrowSwitch = "at the junction lever",
} :: { [string]: string }
local DID = {
	Shovel = "shovelled coal",
	Stoke = "stoked the stoves",
	Cook = "cooked",
	Repair = "mended the engine",
	FixBrakes = "mended the brakes",
	Patrol = "wound the watch clocks",
	Investigate = "examined prints",
	GatherCoal = "loaded coal",
	GatherMeat = "hunted",
	Search = "searched the station",
	ThrowSwitch = "threw the junction",
} :: { [string]: string }
local WEIGHT = { Snap = 4, Brakes = 3, Engine = 3, Poison = 2 } :: { [string]: number }
local CARS = { "Engine Cab", "Mail Car", "Dining Car", "Sleeper", "Observation Car" }

local function deed(kind: string, victim: string?): string
	return if kind == "Engine"
		then "put out the boiler"
		elseif kind == "Brakes" then "cut the brake line"
		elseif kind == "Poison" then "poisoned the supper"
		else `froze {victim or "a passenger"}`
end

local function him(cfg: any, state: any, id: string): (string, string)
	local m = state.byId[id]
	local c = if m and m.cast then cfg.CastById[m.cast] else nil
	if not c then
		return "them", "they"
	end
	return if c.she then "her" else "him", if c.she then "she" else "he"
end

local function times(n: number): string
	return if n == 1 then "once" elseif n == 2 then "twice" else `{n} times`
end

-- What one player was up to at the moment of the crime.
local GONE = "You had been left behind."
local GHOST = "You were a ghost by then."

local function alibi(cfg: any, state: any, e: any, meId: string): (string, boolean)
	local at = e.seen[meId]
	if e.culprit == meId then
		return "Nobody saw you.", false
	end
	if not at then
		return "You were not aboard yet.", false
	end
	if at.status == "Brig" then
		return GONE, false
	elseif at.status ~= "Active" then
		return GHOST, false
	end
	local doing = if at.job then DOING[at.job] else nil
	if at.car == e.car then
		local her = him(cfg, state, e.culprit)
		return if doing then `You were {doing} beside {her}.` else `You were in the same car as {her}.`, true
	end
	if doing then
		return `You were {doing}.`, false
	end
	local car = CARS[at.car]
	return if car then `You were in the {car}.` else "You were out on the platform.", false
end

local function busy(state: any, meId: string, leg: number): string
	local mine = state.deeds[meId]
	local best, n = nil :: string?, 0
	for kind, count in (if mine then mine[leg] or {} else {}) :: { [string]: number } do
		if DID[kind] and (count > n or (count == n and best and kind < best)) then
			best, n = kind, count
		end
	end
	return if best then `You {DID[best]} {times(n)}.` else "You kept your hands in your pockets."
end

function CaseFile.build(cfg: any, state: any, meId: string): File
	local me = state.byId[meId]
	local traitor = me ~= nil and me.traitor == true
	local stops = cfg.Match.Legs - 1
	local file: File = {
		traitor = traitor,
		rows = {},
		last = nil,
		liars = {},
		truth = "",
		right = 0,
		of = 0,
		hidden = 0,
		stops = 0,
		ashore = false,
	}
	local ballots = {}
	for _, b in state.ballots do
		ballots[b.leg] = b
	end
	-- the worst deed of each leg, or the one that happened right beside you
	local worst: { [number]: any } = {}
	local worstScore: { [number]: number } = {}
	for _, e in state.truth do
		local _, close = alibi(cfg, state, e, meId)
		local score = (WEIGHT[e.kind] or 1) + (if close then 5 else 0) + (if e.culprit == meId then 5 else 0)
		if score > (worstScore[e.leg] or 0) then
			worst[e.leg], worstScore[e.leg] = e, score
		end
	end
	local function said(e: any): string
		return if e.culprit == meId then `You {deed(e.kind, e.victim)}.` else `{e.name} {deed(e.kind, e.victim)}.`
	end

	local headline: string? = nil
	local suspected = false
	local left = state.left[meId]
	local ghost = left ~= nil and left.status == "Spirit"
	for leg = 1, stops do
		-- off the crew: already gone at this hearing, and gone long enough to have been told
		local gone = left ~= nil and (leg > left.leg or leg == left.leg and not left.voted)
		local away = left ~= nil and leg > left.leg + 1
		local ballot = ballots[leg]
		local reached = leg <= state.leg
		local row: Row = {
			stop = leg,
			name = cfg.StopNames[leg] or "Siding",
			reached = reached,
			truth = "The train never got this far.",
			you = "",
			vote = nil,
			verdict = nil,
			out = nil,
			kind = "Quiet",
			close = false,
		}
		if reached then
			local e = worst[leg]
			if e then
				row.truth = said(e)
				row.kind = e.kind
				row.you, row.close = alibi(cfg, state, e, meId)
				if row.close and not traitor and not headline then
					local at = e.seen[meId]
					local doing = if at.job then DOING[at.job] else nil
					local _, she = him(cfg, state, e.culprit)
					headline = if doing
						then `You were {doing} beside {e.name} when {she} {deed(e.kind, e.victim)}.`
						else `You were in the same car when {e.name} {deed(e.kind, e.victim)}.`
				end
			else
				row.truth = "The saboteurs lay low."
				local worked = state.deeds[meId] ~= nil and state.deeds[meId][leg] ~= nil
				row.you = if not gone or worked then busy(state, meId, leg) elseif ghost then GHOST else GONE
			end
		end
		if ballot then
			file.stops += 1
			local choice = ballot.votes[meId]
			local target = if choice then state.byId[choice] else nil
			if target then
				local right = target.traitor == true
				row.vote = `You voted for {target.name}.`
				row.verdict = if right then "Right" else "Wrong"
				if not traitor then
					file.of += 1
					file.right += if right then 1 else 0
				end
			elseif choice then
				row.vote = "You sealed no name."
				row.verdict = "Skip"
			end
			local out = if ballot.out then state.byId[ballot.out] else nil
			if out then
				row.out = `{out.name} was left behind, {if out.traitor then "guilty" else "innocent"}.`
			end
			for voter, who in ballot.votes do
				if who == meId and traitor and not suspected then
					suspected = true
					local v = state.byId[voter]
					headline = `{if v then v.name else "Someone"} was the first to vote for you, at stop {leg}.`
				end
			end
			if not suspected then
				file.hidden += 1
			end
		end
		if reached and not row.vote then
			row.vote = if not ballot
				then "No hearing at this stop."
				elseif gone then "You had no vote left."
				else "You did not vote."
		end
		if reached and away then
			row.away = true
			row.you = if ghost then "You drifted along as a ghost." else "The crew rode on without you."
		end
		table.insert(file.rows, row)
	end
	local after = worst[stops + 1]
	if after then
		file.last = said(after)
	end

	local mine = state.caught[meId] or {}
	-- only what the reader was aboard for: a ghost still rides along, someone left behind does not
	file.ashore = left ~= nil and not ghost
	local tells = if left and not ghost then left.tells else state.tells
	for _, m in state.members do
		if m.traitor then
			local c = if m.cast then cfg.CastById[m.cast] else nil
			table.insert(file.liars, {
				id = m.id,
				name = m.name,
				cast = m.cast,
				coat = m.coat,
				role = m.role,
				you = m.id == meId,
				shown = tells[m.id] or 0,
				caught = math.min(mine[m.id] or 0, tells[m.id] or 0),
				habit = if c then c.does else nil,
			})
		end
	end
	if not headline and traitor then
		headline = if file.stops > 0 then "Nobody ever voted for you." else "The crew never got to vote."
	end
	if not headline then
		local loud: Liar? = nil
		for _, l in file.liars do
			if l.shown > 0 and (not loud or l.shown > (loud :: Liar).shown) then
				loud = l
			end
		end
		if loud then
			headline = `{loud.name} let a habit slip {times(loud.shown)}. {if loud.caught == 0
				then "You never saw it."
				else "You caught it " .. times(loud.caught) .. "."}`
		end
		if left and not ghost and (not loud or loud.caught == 0) then
			headline = `{(loud or file.liars[1]).name} was lying. The crew left you behind instead.`
		end
	end
	file.truth = headline or "Nobody gave themselves away tonight."
	return file
end

-- ---------------------------------------------------------------- the notebook and the nose

function CaseFile.page(p: any, cast: string): any
	local page = p.notebook[cast]
	if not page then
		page = { trains = 0, guilty = 0, tells = 0 }
		p.notebook[cast] = page
	end
	return page
end

function CaseFile.sighting(p: any, cast: string)
	CaseFile.page(p, cast).tells += 1
end

-- The habit is only written down once it has been seen often enough.
function CaseFile.known(cfg: any, page: any): boolean
	return page ~= nil and page.tells >= cfg.CaseFile.TellKnown
end

export type Mark = { best: number, stamp: string?, next: string }

-- Close the file: one more train on every page, and the nose against its best. `first` voyages get no best stamp.
function CaseFile.record(cfg: any, p: any, state: any, file: File, first: boolean): Mark
	for _, m in state.members do
		if m.cast then
			local page = CaseFile.page(p, m.cast)
			page.trains += 1
			page.guilty += if m.traitor then 1 else 0
		end
	end
	local C = cfg.CaseFile
	local nose = p.nose
	if file.traitor then
		local new = file.hidden > nose.hidden
		nose.hidden = math.max(nose.hidden, file.hidden)
		return {
			best = nose.hidden,
			stamp = if new and not first then "New best" else nil,
			next = if nose.hidden < C.NoseTop
				then `Next mark, hidden for {nose.hidden + 1} {if nose.hidden == 0 then "stop" else "stops"}`
				else "Next mark, hidden to the terminus again",
		}
	end
	local new = file.right > nose.best
	nose.best = math.max(nose.best, file.right)
	nose.named += file.right
	nose.votes += file.of
	local step = (math.floor(nose.named / C.NamedStep) + 1) * C.NamedStep
	return {
		best = nose.best,
		stamp = if new and not first then "New best" else nil,
		next = if nose.best < C.NoseTop
			then `Next mark, {nose.best + 1} right in one voyage`
			else `Next mark, {step} saboteurs named, {nose.named} so far`,
	}
end

-- ---------------------------------------------------------------- coming back

-- The conductor's one line. Nil when there is nothing true worth saying: a first visit, a short break, all strangers.
function CaseFile.back(cfg: any, p: any, away: number, aboard: { string }): string?
	if p.voyages < 1 or away < cfg.CaseFile.AwayMinutes * 60 then
		return nil
	end
	local known: { { id: string, trains: number } } = {}
	for _, id in aboard do
		local page = p.notebook[id]
		if page and page.trains > 0 then
			table.insert(known, { id = id, trains = page.trains })
		end
	end
	table.sort(known, function(a: { id: string, trains: number }, b: { id: string, trains: number })
		return if a.trains == b.trains then a.id < b.id else a.trains > b.trains
	end)
	local a, b = known[1], known[2]
	if not a then
		return nil
	end
	local shared = `{a.trains} {if a.trains == 1 then "train" else "trains"}`
	if not b then
		return `{a.id} is aboard. You have shared {shared}.`
	end
	return `{a.id} and {b.id} are aboard. You have shared {shared} with {a.id}.`
end

return CaseFile
