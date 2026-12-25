--!strict
--!optimize 2
--!native
--[[ One night from the first step to the way out, as a plain state machine. No Roblox in here: positions and times come
in, events come out in the words of Contract ("Tell"). The server and the bots of the tests use the same file.

Run.new(night) -> Run
Run.join(run, id, t)                 a player stands on the porch
Run.quit(run, id, t)                 a player is gone
Run.step(run, id, x, z, yaw, t)      where a player is now (already checked). Doorstep, pickups and the way out happen here
Run.tick(run, t)                     everything else that time does: dolls, crashes, traps, gate, limit. Call it often (20 Hz or more)
Run.use(run, id, what, t)            "trap", "lever" or "dance"
Run.touch(run, id, owner, k, t) -> boolean   the client says it was reached; true when that can be
Run.skip(run, id, t)                 "again" pressed while the caught view runs
Run.choose(run, id, more, t) -> boolean   "One more" or "Stop" on the porch. With friends all have to want it
Run.pause(run, on, t)                only alone. Every time in here moves on by the length of the break
Run.take(run) -> { Event }           what happened since the last call; to = nil means everybody
Run.front(run, t) -> boolean         is the front door open
Run.door(run, t) -> boolean          the same, a moment longer: for the check of a step
Run.gateOpen(run, t) -> boolean
Run.passes(run, door, t) -> boolean  may somebody walk through this doorway (Check)
Run.doll(line, k, t) -> { x, z, yaw }?   where doll k is; nil before it comes in
Run.catchUp(run, id)                 for somebody who comes in late: everything that has happened so far, as events
Run.fresh(run) -> { { owner, list } }  new steps of every line since the last call ("line")
Run.nextDoll(run, t)                 tester: the next doll comes now
Run.give(run, id, what, t)           tester: "person", "treasure", "trap", "gate"
Run.win(run, id, t)                  tester: out with the person at once, as if you had walked
Run.trip(run, id, n, t)              tester: on the porch before trip n, everything before it walked
Run.crashSoon(run, id, t)            tester: two of your dolls meet near you in 7 s
For the client too:
Run.reached(dx, dz, yaw) -> boolean  dx, dz = player minus doll: has it got you
Run.rhythm(began, t) -> boolean      is the front door open because of a line that began then
Run.star(goal, have) -> boolean      is the third star earned

The states of a night: "run" -> somebody is out: "choose" (after Config.Ask seconds the question) -> "One more": "enter" ->
the first step over the doorstep: "run" again, the same lines go on. Before the question the clock runs on by Config.Porch
seconds, then it stands until that step.
"over" = everybody caught, for the length of the caught view. "out" = the night is done and `result` is there.
]]
local Config = require("../Config")
local Contract = require("../Contract")
local Crack = require("./Crack")
local Hole = require("./Hole")
local House = require("./House")
local Trips = require("./Trips")
local Walk = require("./Walk")

local Run = {}
Run.Jump = 40 -- studs between two steps: that was no walking, the house put them there

export type Event = { topic: string, data: any, to: number? }
export type Sample = { number } -- t since began, x, z, yaw
export type Doll = {
	k: number,
	state: string, -- in, gone
	cursor: number,
	pulls: number, -- lever pulls already done again
	x: number,
	z: number,
	yaw: number,
	knocked: number?, -- when it last knocked to come in again
	near: { [number]: { min: number, paid: boolean, done: boolean, on: number } }, -- by player: this meeting
}
export type Line = {
	owner: number,
	began: number,
	samples: { Sample }, -- every step the owner made
	path: { Sample }, -- the same, but round the holes: where the dolls walk (Sim/Hole)
	bent: number, -- so many of them are written for good
	pulls: { number }, -- since began
	dolls: { [number]: Doll },
	entered: number, -- the newest doll that came in
	sent: number, -- samples already told
}
export type Player = {
	id: number,
	where: string, -- porch, in, down
	x: number,
	z: number,
	yaw: number,
	t: number,
	before: { Sample }, -- the last second on the porch, absolute times
	have: number,
	treasures: { number },
	trap: number?,
	row: number,
	back: number, -- when a caught one may come in again
	pulled: number,
	danced: number,
	safe: number?, -- until then no doll can catch them: the house has just put them somewhere
	vote: boolean?, -- on the porch: one more, or stop
}
export type Trap = { id: number, x: number, z: number, yaw: number, by: number, state: string } -- lies, held, set, gone
export type Run = {
	night: Contract.Night,
	state: string, -- run, choose, enter, over (everybody caught), out
	ended: number, -- when the last one was caught
	over: number, -- when the night starts again, or ends if somebody is already saved
	players: { Player },
	lines: { Line },
	old: { Line }, -- lines of people who were caught, for the view from above
	traps: { Trap },
	taken: { [number]: boolean }, -- buttons
	found: { [number]: number }, -- treasure -> who
	person: { x: number, z: number, by: number? },
	gateTill: number,
	leverAt: number?, -- the last pull of the lever, yours or a doll's
	doorTill: number,
	openings: number, -- gate openings by dolls
	leftGate: number?, -- the opening on which the person came out
	catches: number,
	breaks: number, -- on this trip, paid or not: a crash or a trap that snapped
	broke: number, -- dolls: a crash is two
	bestRow: number,
	began: number?, -- first step of this try
	marks: { { t: number, what: string, x: number, z: number, pay: number? } },
	events: { Event },
	pausedAt: number?,
	looked: number,
	result: Contract.Result?,
	sure: { [number]: number },
	trip: number, -- 1 = the first person of the night
	who: Contract.Person, -- the one this trip is about
	next: Contract.Person?, -- while you choose: the one who would come next
	saved: { { name: string, colour: string } },
	used: { number }, -- rooms people sat in
	hold: number, -- buttons that are out of the house, but not in the jar
	stars: { boolean },
	goalHave: number,
	outAt: number, -- choose: when somebody stepped out
	asked: boolean,
	rush: number, -- choose: night time while it runs on to outAt + Config.Porch
	till: number?, -- choose, with friends: so long you have
	cracks: { [string]: Crack.Hit },
	crackAt: number,
	holes: { Hole.Hole }, -- where two dolls broke tonight
	block: boolean, -- night 1: the crate still stands. It stays away for the whole night
}

local function say(run: Run, topic: string, data: any, to: number?)
	table.insert(run.events, { topic = topic, data = data, to = to })
end

-- In the room of nights 2 and 3, which is on no plan.
local function away(run: Run, x: number): boolean
	local l = run.night.loop
	return l ~= nil and x > run.night.rooms[l.room].x * 10 - 100
end

local function mark(run: Run, t: number, what: string, x: number, z: number, pay: number?)
	if away(run, x) then
		return
	end
	table.insert(run.marks, { t = t - (run.began or t), what = what, x = x, z = z, pay = pay })
end

function Run.reached(dx: number, dz: number, yaw: number): boolean
	-- a character looks along (-sin yaw, -cos yaw)
	local ahead = -math.sin(yaw) * dx - math.cos(yaw) * dz
	local r = if ahead >= 0 then Config.Front else Config.Back
	return dx * dx + dz * dz < r * r
end

function Run.rhythm(began: number, t: number): boolean
	local s = t - began
	if s < Config.Delay - Config.DoorBefore then
		return false
	end
	local phase = s % Config.Delay
	return phase <= Config.DoorAfter or phase >= Config.Delay - Config.DoorBefore
end

function Run.star(goal: string, have: number): boolean
	local need = Run.need(goal)
	return if goal == "clean" or goal == "gate2" then have <= need else have >= need
end

function Run.need(goal: string): number
	return if goal == "clean" then 0 elseif goal == "break1" then 1 elseif goal == "gate2" then 2 else 3
end

local function fresh(run: Run)
	local n = run.night
	run.state = "run"
	run.pausedAt = nil
	run.trip = 1
	run.who = {
		name = n.name,
		colour = n.colour,
		pay = Trips.pay(1),
		room = n.person.room,
		x = n.person.x,
		z = n.person.z,
		route = n.route,
		length = n.length,
	}
	run.next = nil
	run.saved = {}
	run.used = { n.person.room }
	run.hold = 0
	run.stars = { false, false, false }
	run.goalHave = 0
	run.till = nil
	run.cracks = {}
	run.crackAt = 0
	run.holes = {}
	run.lines = {}
	run.old = {}
	run.traps = {}
	for _, p in run.night.traps do
		table.insert(run.traps, { id = p.id, x = p.x, z = p.z, yaw = 0, by = 0, state = "lies" })
	end
	run.taken = {}
	run.found = {}
	run.person = { x = run.night.person.x, z = run.night.person.z, by = nil }
	run.gateTill = 0
	run.leverAt = nil
	run.doorTill = 0
	run.openings = 0
	run.leftGate = nil
	run.breaks = 0
	run.broke = 0
	run.bestRow = 0
	run.began = nil
	run.marks = {}
	run.sure = {}
end

local function porch(run: Run, p: Player, t: number)
	p.where = "porch"
	p.x, p.z, p.yaw, p.t = run.night.start.x, run.night.start.z, math.pi, t
	p.before = {}
	p.have = 0
	p.treasures = {}
	p.trap = nil
	p.row = 0
	p.back = 0
	p.pulled = -99
	p.danced = -99
	p.safe = nil
	p.vote = nil
end

function Run.new(night: Contract.Night): Run
	local run: Run = {
		night = night,
		state = "run",
		over = 0,
		ended = 0,
		players = {},
		lines = {},
		old = {},
		traps = {},
		taken = {},
		found = {},
		person = { x = 0, z = 0, by = nil },
		gateTill = 0,
		leverAt = nil,
		doorTill = 0,
		openings = 0,
		leftGate = nil,
		catches = 0,
		breaks = 0,
		broke = 0,
		bestRow = 0,
		began = nil,
		marks = {},
		events = {},
		pausedAt = nil,
		looked = 0,
		result = nil,
		sure = {},
		trip = 1,
		who = nil :: any,
		next = nil,
		saved = {},
		used = {},
		hold = 0,
		stars = {},
		goalHave = 0,
		asked = false,
		rush = 0,
		outAt = 0,
		till = nil,
		cracks = {},
		crackAt = 0,
		holes = {},
		block = night.block ~= nil,
	}
	fresh(run)
	return run
end

function Run.player(run: Run, id: number): Player?
	for _, p in run.players do
		if p.id == id then
			return p
		end
	end
	return nil
end

local function lineOf(run: Run, id: number): Line?
	for _, l in run.lines do
		if l.owner == id then
			return l
		end
	end
	return nil
end
Run.line = lineOf

-- How many dolls one line may have at once.
function Run.most(run: Run): number
	local n = #run.players
	local most =
		math.max(run.night.most, math.min(Config.MostDolls, run.night.most + Config.TripDolls * (run.trip - 1)))
	if n == 2 then
		most = math.min(most, 4)
	elseif n > 2 then
		most = 2
	end
	return math.max(1, most - (if run.catches >= 3 then 1 else 0))
end

local votes: (Run) -> ()
local hurry: (Run, number, number?) -> ()
local move: (Run, number) -> ()

function Run.join(run: Run, id: number, t: number)
	if Run.player(run, id) then
		return
	end
	local p: Player = {
		id = id,
		where = "porch",
		x = 0,
		z = 0,
		yaw = 0,
		t = t,
		before = {},
		have = 0,
		treasures = {},
		trap = nil,
		row = 0,
		back = 0,
		pulled = -99,
		danced = -99,
		vote = nil,
	}
	porch(run, p, t)
	Run.pause(run, false, t) -- only somebody alone can stop the night
	-- whoever comes while the others choose has just pressed Play: that is a yes
	p.vote = if run.state == "choose" then true else nil
	table.insert(run.players, p)
	hurry(run, t, id)
	if #run.lines > 0 and run.state == "run" then
		run.doorTill = t + 6
		say(run, "door", { till = run.doorTill })
	end
end

-- Buttons, treasure and trap go back to where they lay (only told when somebody else is still inside).
local function lose(run: Run, p: Player, tell: boolean)
	p.have = 0
	p.row = 0
	for id, who in run.found do
		if who == p.id then
			run.found[id] = nil
			if tell then
				say(run, "back", { what = "treasure", id = id })
			end
		end
	end
	p.treasures = {}
	for _, tr in run.traps do
		if tr.state == "held" and tr.by == p.id then
			tr.state = "lies"
			if tell then
				say(run, "back", { what = "trap", id = tr.id, x = tr.x, z = tr.z, by = p.id })
			end
		end
	end
	p.trap = nil
end

local function close(run: Run, id: number)
	for i, l in run.lines do
		if l.owner == id then
			for k, doll in l.dolls do
				if doll.state == "in" then
					doll.state = "gone"
					say(run, "leave", { owner = id, k = k })
				end
			end
			table.remove(run.lines, i)
			table.insert(run.old, l)
			return
		end
	end
end

local function putDown(run: Run, p: Player)
	if run.person.by == p.id then
		run.person.by = nil
		run.person.x, run.person.z = p.x, math.max(p.z, 3)
		if away(run, p.x) then
			run.person.x, run.person.z = run.night.start.x, 8 -- nobody could get at them in there
		end
		say(run, "drop", { x = run.person.x, z = run.person.z })
	end
end

function Run.quit(run: Run, id: number, t: number)
	for i, p in run.players do
		if p.id == id then
			putDown(run, p)
			lose(run, p, true)
			close(run, id)
			table.remove(run.players, i)
			votes(run) -- the others may all have said yes
			hurry(run, t)
			return
		end
	end
end

-- The same house once more, everybody on the porch.
function Run.again(run: Run, t: number)
	if run.pausedAt then
		say(run, "pause", { on = false, shift = 0 })
	end
	fresh(run)
	for _, p in run.players do
		porch(run, p, t)
	end
	say(run, "again", { most = Run.most(run) })
end

function Run.front(run: Run, t: number): boolean
	if #run.lines == 0 or t < run.doorTill or run.state == "choose" or run.state == "enter" then
		return true
	end
	for _, l in run.lines do
		if Run.rhythm(l.began, t) then
			return true
		end
	end
	return false
end

-- The same, with a moment of patience for somebody who was in the doorway when it shut.
function Run.door(run: Run, t: number): boolean
	return Run.front(run, t) or Run.front(run, t - 0.6)
end

function Run.gateOpen(run: Run, t: number): boolean
	return t < run.gateTill
end

function Run.passes(run: Run, door: any, t: number): boolean
	local g = run.night.gate
	local b = run.night.block
	if run.block and b and b.door == door.id then
		return false
	end
	return not g or g.door ~= door.id or t < run.gateTill + 0.8
end

local function openGate(run: Run, till: number)
	if till > run.gateTill + 0.05 then
		run.gateTill = till
		say(run, "gate", { till = till })
	end
end

local function dist(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

local function clear(run: Run, ax: number, az: number, bx: number, bz: number): boolean
	return House.between(run.night, ax, az, bx, bz) == 0
end

local function turn(a: number, b: number, k: number): number
	return a + ((b - a + math.pi) % (math.pi * 2) - math.pi) * k
end

-- The walk at `rel` seconds after its first step; also the index, to go on from there next time.
local function at(list: { Sample }, rel: number, from: number): (number, number, number, number)
	local n = #list
	local i = math.clamp(from, 1, n)
	while i > 1 and list[i][1] > rel do
		i -= 1
	end
	while i < n and list[i + 1][1] <= rel do
		i += 1
	end
	local a = list[i]
	local b = list[i + 1]
	if not b or rel <= a[1] then
		return a[2], a[3], a[4], i
	end
	if (b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2 > Run.Jump ^ 2 and b[1] - a[1] < 1 then
		return a[2], a[3], a[4], i -- they stood somewhere else a moment later, and so does the doll
	end
	local k = (rel - a[1]) / math.max(b[1] - a[1], 1e-6)
	return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, turn(a[4], b[4], k), i
end
Run.at = at

function Run.doll(line: Line, k: number, t: number): { x: number, z: number, yaw: number }?
	local doll = line.dolls[k]
	if not doll or doll.state ~= "in" then
		return nil
	end
	local x, z, yaw, i = at(line.path, t - line.began - k * Config.Delay, doll.cursor)
	doll.cursor = i
	return { x = x, z = z, yaw = yaw }
end

local function pay(run: Run, id: number, n: number)
	local p = Run.player(run, id)
	if p and n > 0 then
		p.have += n
		say(run, "buttons", { have = run.hold + p.have }, id)
	end
end

local FAR = 1e6 -- the front door stays open: nobody knows how long

local function openDoor(run: Run, till: number)
	run.doorTill = till
	say(run, "door", { till = till })
end

local function people(run: Run): { any }
	return table.clone(run.saved)
end

-- The way round the holes for what this line has walked since the last look. A few steps late: no doll is that near.
local function bend(run: Run, line: Line, all: boolean?)
	if all or #line.samples - line.bent > Hole.Late + Hole.Every or #line.path == 0 then
		line.bent = Hole.bend(run.night, run.holes, line.samples, line.path, line.bent)
	end
end

-- Two dolls broke here: from now on the others go round it. nil when there is a hole already.
local function dig(run: Run, line: Line, a: Doll, b: Doll): Hole.Hole?
	local x, z = (a.x + b.x) / 2, (a.z + b.z) / 2
	if Hole.at(run.holes, x, z, 2.5) then
		return nil
	end
	local function on(d: Doll): Hole.Mark
		local dx, dz = Hole.heading(line.samples, math.min(d.cursor, #line.samples))
		return { x = d.x, z = d.z, dx = dx, dz = dz }
	end
	local h = Hole.make(run.night, on(a), on(b))
	table.insert(run.holes, h)
	for _, tr in run.traps do
		if tr.state == "lies" and dist(tr.x, tr.z, h.x, h.z) < 3 then
			tr.x, tr.z = Hole.clear(run.night, h)
			say(run, "back", { what = "trap", id = tr.id, x = tr.x, z = tr.z, by = 0 })
		end
	end
	for _, l in run.lines do
		l.bent = 0
		table.clear(l.path)
		bend(run, l)
	end
	return h
end

-- who: whose trap or whose dolls. The first few of a night pay, whichever way they broke.
local function broken(run: Run, line: Line, doll: Doll, by: string, other: Doll?, who: number, t: number)
	run.breaks += 1
	run.broke += if other then 2 else 1
	local n = if run.breaks <= Config.BreakPaid then Config.BreakPay else 0
	doll.state = "gone"
	local x, z = doll.x, doll.z
	local hole: Hole.Hole? = nil
	if other then
		run.cracks[`{line.owner}:{doll.k}:{other.k}`] = nil -- it bursts with them
		other.state = "gone"
		x, z = (x + other.x) / 2, (z + other.z) / 2
		hole = dig(run, line, doll, other)
	end
	say(run, "broken", {
		owner = line.owner,
		k = doll.k,
		x = x,
		z = z,
		by = by,
		other = if other then other.k else nil,
		pay = n,
		who = who,
		hole = hole,
	})
	mark(run, t, if by == "trap" then "snap" else "crash", x, z)
	pay(run, who, n)
end

-- The stars of a night, as they stand now. What was earned stays earned.
local function count(run: Run)
	local n = run.night
	local treasure = true
	for _, tr in n.treasures do
		treasure = treasure and run.found[tr.id] ~= nil
	end
	if #n.treasures == 0 then
		for _, b in n.buttons do
			treasure = treasure and run.taken[b.id] == true
		end
	end
	local goal = n.goal
	local have = if goal == "clean"
		then run.catches
		elseif goal == "gate2" then run.leftGate or 9
		elseif goal == "close3" then run.bestRow
		else run.broke
	run.goalHave = have
	run.stars = { true, run.stars[2] or treasure, run.stars[3] or Run.star(goal, have) }
end

-- The night is done. how: "stop" (you had enough), "caught" (on a later trip), "home" (the last night: it was you).
local function done(run: Run, t: number, how: string)
	local n = run.night
	local clock = if run.state == "choose" then run.outAt else run.pausedAt or t
	local held = run.hold
	for _, o in run.players do
		held += o.have
	end
	local routes = {}
	local first = run.began or clock
	local gap = math.max(0.24, (clock - first) / 1000) -- a long night is drawn a little coarser
	for _, list in { run.old, run.lines } do
		for _, l in list do
			local path = {}
			local last = -9
			for i, s in l.samples do
				if s[1] >= 0 and not away(run, s[2]) and (s[1] - last >= gap or i == #l.samples) then
					last = s[1]
					table.insert(
						path,
						{ math.floor(s[1] * 100) / 100, math.floor(s[2] * 10) / 10, math.floor(s[3] * 10) / 10 }
					)
				end
			end
			table.insert(routes, { owner = l.owner, began = l.began, path = path })
		end
	end
	run.state = "out"
	run.pausedAt = nil
	run.till = nil
	run.result = {
		night = n.night,
		name = n.name,
		stars = table.clone(run.stars),
		goal = n.goal,
		goalHave = run.goalHave,
		goalNeed = Run.need(n.goal),
		buttons = if how == "caught" then 0 else held,
		lost = if how == "caught" then held else 0,
		seconds = clock - first,
		best = false,
		gift = nil,
		how = how,
		out = #run.saved,
		people = people(run),
		top = 0,
		newTop = false,
		showTop = false,
		mark = 0,
		routes = routes,
		events = run.marks,
	}
	say(run, "out", run.result)
end

-- Where your dolls stand while you are outside: beside the door, another place for every trip. From the doorstep.
local BESIDE = { { -4.2, -3 }, { 4.4, -5.8 }, { -6.9, -4.6 }, { 6.9, -7.2 } }
local ASIDE = 0.45 -- seconds from the doorstep to there

-- Everybody stands on the porch in front of the open door and says whether it goes on.
local function halt(run: Run, t: number)
	run.state = "choose"
	run.outAt = t
	run.asked = false
	run.rush = t
	run.pausedAt = nil
	run.till = nil
	for _, p in run.players do
		local line = lineOf(run, p.id)
		-- whoever walked out has a walk that goes on. A friend who was still inside gets a new one at the doorstep:
		-- dolls only ever do steps somebody really did
		if line and p.where == "in" and p.z >= 0 then
			close(run, p.id)
		elseif line and p.where == "in" then
			local at_ = BESIDE[(run.trip - 1) % #BESIDE + 1]
			table.insert(
				line.samples,
				{ line.samples[#line.samples][1] + ASIDE, run.night.start.x + at_[1], at_[2], math.pi }
			)
			bend(run, line, true) -- the clock is about to jump
		end
		p.where = "porch"
		p.x, p.z, p.yaw = run.night.start.x, run.night.start.z, math.pi
		p.before = {}
		p.back = 0
		p.vote = nil
	end
	run.sure = {}
	openDoor(run, t + FAR)
	say(run, "wait", { ask = t + Config.Ask })
	say(run, "pause", { on = true, at = t + Config.Porch, over = Config.Ask, porch = true })
end

-- The night runs on while you turn round: Config.Porch seconds of it in Config.Ask. Then every clock stands.
local function rush(run: Run, share: number)
	local till = run.outAt + Config.Porch * math.min(share, 1)
	while run.rush < till do
		run.rush = math.min(till, run.rush + 0.05)
		move(run, run.rush)
	end
	if share >= 1 then
		run.pausedAt = till
	end
end

-- What everybody carries is out of the house: only being caught on a later trip can take it now.
local function bank(run: Run)
	for _, o in run.players do
		run.hold += o.have
		o.have = 0
		o.treasures = {}
	end
	for id in run.found do
		run.found[id] = 0
	end
end

-- Somebody stepped out with the person: saved for good.
local function saved(run: Run, t: number, p: Player)
	mark(run, t, "out", p.x, p.z)
	local who = run.who
	table.insert(run.saved, { name = who.name, colour = who.colour })
	run.hold += who.pay
	bank(run)
	count(run)
	say(run, "saved", {
		by = p.id,
		night = run.night.night,
		name = who.name,
		colour = who.colour,
		out = #run.saved,
		pay = who.pay,
		have = run.hold,
		stars = table.clone(run.stars),
		seconds = t - (run.began or t),
	})
	if run.night.night == Config.Last then
		done(run, t, "home")
		return
	end
	say(run, "buttons", { have = run.hold })
	run.next = Trips.next(run.night, run.trip + 1, run.used)
	halt(run, t)
end

local function ask(run: Run, to: number?)
	local who = run.next or run.who
	say(run, "choose", {
		out = #run.saved,
		have = run.hold,
		lose = run.hold,
		next = { name = who.name, colour = who.colour, pay = who.pay },
		same = run.next == nil,
		till = run.till,
	}, to)
end

-- What will it be?
local function question(run: Run, t: number)
	-- dolls that broke while you turned round: they paid, and may have earned a star
	bank(run)
	count(run)
	run.asked = true
	run.till = if #run.players > 1 then t + Config.ChooseFriends else nil
	ask(run)
end

-- Somebody came or left while the others are asked. Alone there is no hurry, but nobody waits for ever for a friend.
function hurry(run: Run, t: number, new: number?)
	local friends = #run.players > 1
	if run.state == "choose" and run.asked and friends ~= (run.till ~= nil) then
		run.till = if friends then t + Config.ChooseFriends else nil
		for _, p in run.players do
			if p.id ~= new then
				ask(run, p.id)
				if new then
					say(run, "vote", { who = new, more = true }, p.id)
				end
			end
		end
	end
end

-- What a client needs to build a trip. new = traps that were not there before.
local function tripOf(run: Run, new: { Trap }): any
	local traps = {}
	for _, tr in new do
		table.insert(traps, { id = tr.id, x = tr.x, z = tr.z })
	end
	return {
		trip = run.trip,
		out = #run.saved,
		have = run.hold,
		person = run.who,
		traps = traps,
		most = Run.most(run),
	}
end

-- "One more": who sits where now.
local function goIn(run: Run)
	local who = run.next
	local new: { Trap } = {}
	if who then
		run.trip += 1
		run.who = who
		run.next = nil
		run.person = { x = who.x, z = who.z, by = nil }
		table.insert(run.used, who.room)
		run.breaks = 0
		local spot = if run.night.night > 1 then Trips.trap(run.night, who, run.traps) else nil
		if spot then
			new[1] = { id = #run.traps + 1, x = spot.x, z = spot.z, yaw = 0, by = 0, state = "lies" }
			table.insert(run.traps, new[1])
		end
	else
		-- a friend may have dropped them somewhere: "trip" puts them back on their chair
		run.person = { x = run.who.x, z = run.who.z, by = nil }
	end
	run.state = "enter"
	run.till = nil
	say(run, "trip", tripOf(run, new))
end

function votes(run: Run)
	if run.state == "choose" and run.asked and #run.players > 0 then
		for _, p in run.players do
			if not p.vote then
				return
			end
		end
		goIn(run)
	end
end

function Run.choose(run: Run, id: number, more: boolean, t: number): boolean
	local p = Run.player(run, id)
	if not p or run.state ~= "choose" or not run.asked or p.vote ~= nil then
		return false
	end
	p.vote = more
	say(run, "vote", { who = id, more = more })
	if more then
		votes(run)
	else
		done(run, t, "stop")
	end
	return true
end

local function begin(run: Run, p: Player, t: number, walk: { Sample }?)
	local samples: { Sample } = walk or {}
	for _, s in p.before do
		if s[1] >= t - 1.2 and s[1] < t then
			table.insert(samples, { s[1] - t, s[2], s[3], s[4] })
		end
	end
	p.before = {}
	p.where = "in"
	p.row = 0
	local line: Line = {
		owner = p.id,
		began = t,
		samples = samples,
		path = {},
		bent = 0,
		pulls = {},
		dolls = {},
		entered = 0,
		sent = 0,
	}
	table.insert(run.lines, line)
	if not run.began then
		run.began = t
	end
	say(run, "go", { owner = p.id, began = t, walk = walk })
	for _, o in run.players do
		if o.where == "porch" and run.doorTill < t + 5 then
			-- friends are still outside: it waits for them
			openDoor(run, t + 5)
			break
		end
	end
end

-- The clock goes on where it stood: every time in here moves by the length of the break.
local function resume(run: Run, t: number)
	local shift = t - (run.pausedAt or t)
	run.pausedAt = nil
	run.gateTill += shift
	run.leverAt = if run.leverAt then run.leverAt + shift else nil
	if run.doorTill < t + FAR / 2 then
		run.doorTill += shift
	end
	if run.began then
		run.began += shift
	end
	for _, l in run.lines do
		l.began += shift
		for _, doll in l.dolls do
			doll.knocked = if doll.knocked then doll.knocked + shift else nil
		end
	end
	for _, p in run.players do
		p.pulled += shift
		p.danced += shift
		p.safe = if p.safe then p.safe + shift else nil
	end
	for id, s in run.sure do
		run.sure[id] = s + shift
	end
	for _, c in run.cracks do
		c.at += shift
	end
	run.looked += shift
	run.crackAt += shift
	say(run, "pause", { on = false, shift = shift })
end

-- Back over the doorstep: the same walk goes on. Your doll stood beside the door; now it comes in where you do.
local function goOn(p: Player, line: Line, t: number)
	local list = line.samples
	local last = list[#list]
	local rel = t - line.began
	if rel - last[1] > ASIDE * 1.5 then
		table.insert(list, { rel - ASIDE, last[2], last[3], math.atan2(last[2] - p.x, last[3]) })
	end
	p.before = {}
	p.where = "in"
	p.row = 0
end

local function pickUp(run: Run, p: Player, t: number)
	local x, z = p.x, p.z
	local n = run.night
	local function by(ax: number, az: number, r: number): boolean
		return (ax - x) ^ 2 + (az - z) ^ 2 < r * r and clear(run, x, z, ax, az)
	end
	if not run.person.by and by(run.person.x, run.person.z, Config.Pick) then
		run.person.by = p.id
		say(run, "pick", { by = p.id, what = "person", id = 0 })
		mark(run, t, "pickup", x, z)
	end
	for _, b in n.buttons do
		if not run.taken[b.id] and by(b.x, b.z, Config.PickButton) then
			run.taken[b.id] = true
			say(run, "pick", { by = p.id, what = "button", id = b.id })
			pay(run, p.id, 1)
		end
	end
	for _, tr in n.treasures do
		if not run.found[tr.id] and by(tr.x, tr.z, Config.Pick) then
			run.found[tr.id] = p.id
			table.insert(p.treasures, tr.id)
			say(run, "pick", { by = p.id, what = "treasure", id = tr.id })
			pay(run, p.id, Config.TreasurePay)
		end
	end
	if not p.trap then
		for _, tr in run.traps do
			if tr.state == "lies" and not p.trap and by(tr.x, tr.z, Config.Pick) then
				tr.state = "held"
				tr.by = p.id
				p.trap = tr.id
				say(run, "pick", { by = p.id, what = "trap", id = tr.id })
			end
		end
	end
end

function Run.step(run: Run, id: number, x: number, z: number, yaw: number, t: number)
	local p = Run.player(run, id)
	if not p or t <= p.t or not (run.state == "enter" or (run.state == "run" and not run.pausedAt)) then
		return
	end
	if p.where == "down" then
		return
	end
	local lx, lz = p.x, p.z
	p.x, p.z, p.yaw = x, z, yaw
	local dt = t - p.t
	p.t = t
	if p.where == "porch" then
		table.insert(p.before, { t, x, z, yaw })
		if #p.before > 60 then
			table.remove(p.before, 1)
		end
		local own = lineOf(run, id)
		if z < 0 or not Run.door(run, t) then
			return
		end
		-- the moment itself, between two looks
		local step = if lz < 0 then t - dt * z / math.max(z - lz, 1e-6) else t
		if run.state == "enter" then
			run.state = "run"
			if run.pausedAt then
				resume(run, step)
			end
			openDoor(run, step + 1)
		end
		if run.block then
			p.where = "in" -- no doll comes before the crate is gone
			p.before = {}
			return
		elseif own then
			goOn(p, own, step)
			for _, o in run.players do
				if o.where == "porch" and run.doorTill < t + 5 then
					openDoor(run, t + 5)
					break
				end
			end
		else
			begin(run, p, step)
		end
	end
	local line = lineOf(run, id)
	if not line then
		if z < 0 then
			p.where = "porch"
		end
		return
	end
	local s = line.samples
	if #s == 0 or t - line.began > s[#s][1] then
		table.insert(s, { t - line.began, x, z, yaw })
	end
	local g = run.night.gate
	if g and run.person.by == id and not run.leftGate and run.trip == 1 then
		local before = (lx - g.x) * g.nx + (lz - g.z) * g.nz
		local after = (x - g.x) * g.nx + (z - g.z) * g.nz
		if before > 0 and after <= 0 and dist(x, z, g.x, g.z) < 7 then
			run.leftGate = math.max(1, run.openings)
			mark(run, t, "gate", x, z)
		end
	end
	if z < 0 then
		if run.person.by == id then
			saved(run, t, p)
		elseif z < -1.5 then
			-- out again without anybody: that was no try
			local alone = true
			for _, o in run.players do
				if o ~= p and o.where == "in" then
					alone = false
				end
			end
			if alone and run.trip > 1 then
				-- on a later trip you may give up like this: what you brought out waits on the porch
				bank(run)
				halt(run, t)
			elseif alone then
				Run.again(run, t)
			else
				lose(run, p, true)
				close(run, id)
				p.where = "porch"
				p.before = {}
				say(run, "buttons", { have = run.hold }, id)
			end
		end
		return
	end
	pickUp(run, p, t)
end

-- The little crate goes up, and with it the big one. Now the night begins for everybody who is inside, as if they had
-- walked straight from the doorstep to where they stand.
local function lift(run: Run, p: Player, t: number): boolean
	local b = run.night.block
	if not run.block or not b or p.where ~= "in" or run.state ~= "run" or run.pausedAt then
		return false
	end
	if dist(p.x, p.z, b.little.x, b.little.z) > 11 then
		return false
	end
	run.block = false
	say(run, "lift", { by = p.id })
	local half = 3.2
	local box = { x0 = b.little.x - half, z0 = b.little.z - half, x1 = b.little.x + half, z1 = b.little.z + half }
	for _, o in run.players do
		if o.where == "in" and not lineOf(run, o.id) then
			local from = { x = run.night.start.x, z = 0.5 }
			local way = Walk.cross(box, from, { x = o.x, z = o.z })
			local walk: { Sample } = {}
			local rel, ax, az = 0, from.x, from.z
			table.insert(walk, { 0, ax, az, math.pi })
			for _, q in way do
				local d = dist(ax, az, q.x, q.z)
				local n = math.max(1, math.ceil(d / 1.5))
				local yaw = math.atan2(ax - q.x, az - q.z)
				for i = 1, n do
					local k = i / n
					table.insert(walk, { rel + d * k / Config.Walk, ax + (q.x - ax) * k, az + (q.z - az) * k, yaw })
				end
				rel += d / Config.Walk
				ax, az = q.x, q.z
			end
			begin(run, o, t - rel, walk)
			o.t = t
		end
	end
	return true
end

function Run.use(run: Run, id: number, what: string, t: number): boolean
	local p = Run.player(run, id)
	if what == "lift" then
		return p ~= nil and lift(run, p, t)
	end
	local line = lineOf(run, id)
	if not p or not line or p.where ~= "in" or run.state ~= "run" or run.pausedAt then
		return false
	end
	if what == "dance" then
		-- your dolls do it again on the same spot, 15 s later and every 15 s after that
		if t - p.danced < Config.Dance then
			return false
		end
		p.danced = t
		say(run, "dance", { owner = id, t = t - line.began })
		return true
	elseif what == "lever" then
		local l = run.night.lever
		if not l or t - p.pulled < 1 or dist(p.x, p.z, l.x, l.z) > Config.UseRange + 2.5 then -- you are ahead of what the server sees
			return false
		end
		p.pulled = t
		run.leverAt = t
		table.insert(line.pulls, t - line.began)
		say(run, "lever", { by = id, k = 0 })
		openGate(run, t + Config.GateOpen)
		return true
	elseif what == "trap" and p.trap then
		-- on the footprint of your own nearest to the floor in front of you, where you can see it lie. Beside a hole the
		-- footprints lie where the dolls will walk
		local best: Sample? = nil
		local near = Config.UseRange
		local fx, fz = p.x - math.sin(p.yaw) * Config.Ahead, p.z - math.cos(p.yaw) * Config.Ahead
		for i, o in line.samples do
			local s: Sample = if line.path[i] then line.path[i] else o
			if s[1] >= 0 and s[3] > 1 then
				local d = dist(s[2], s[3], fx, fz)
				if d < near then
					near, best = d, s
				end
			end
		end
		if not best then
			return false
		end
		for _, tr in run.traps do
			if tr.id == p.trap then
				tr.state, tr.x, tr.z, tr.yaw = "set", best[2], best[3], best[4]
				say(run, "trap", { id = tr.id, x = tr.x, z = tr.z, yaw = tr.yaw, by = id, snapped = false })
			end
		end
		p.trap = nil
		return true
	end
	return false
end

-- Which doll has got this player, by the rule the client uses.
function Run.touching(run: Run, id: number, t: number): (number?, number?)
	local p = Run.player(run, id)
	if not p or p.where ~= "in" then
		return nil, nil
	end
	for _, l in run.lines do
		for k in l.dolls do
			local d = Run.doll(l, k, t)
			-- outside on the porch they do nothing
			if d and d.z > 0 and Run.reached(p.x - d.x, p.z - d.z, d.yaw) and clear(run, p.x, p.z, d.x, d.z) then
				return l.owner, k
			end
		end
	end
	return nil, nil
end

function Run.caught(run: Run, id: number, owner: number, k: number, x: number, z: number, t: number)
	local p = Run.player(run, id)
	if not p or run.state ~= "run" then
		return
	end
	run.catches += 1
	mark(run, t, "caught", p.x, p.z)
	p.where = "down"
	local anybody = false
	for _, o in run.players do
		if o.where ~= "down" then
			anybody = true
		end
	end
	if anybody then
		p.back = t + Config.CaughtFriends
	else
		run.state = "over"
		run.over = t + Config.CaughtSolo
		run.ended = t
		p.back = run.over
	end
	say(run, "caught", {
		who = id,
		owner = owner,
		k = k,
		x = x,
		z = z,
		back = p.back,
		last = not anybody and run.trip > 1, -- the night is over after this
	})
	if anybody then
		putDown(run, p)
		lose(run, p, true)
		close(run, id)
		say(run, "buttons", { have = run.hold }, id)
	end
end

-- The house has put them somewhere they did not choose: no doll there may catch them before they have looked round.
function Run.spare(run: Run, id: number, t: number)
	local p = Run.player(run, id)
	if p then
		p.safe = t + Config.Spare
	end
end

function Run.touch(run: Run, id: number, owner: number, k: number, t: number): boolean
	local who = Run.player(run, id)
	if who and t < (who.safe or 0) then
		return false
	end
	local p = Run.player(run, id)
	local line = lineOf(run, owner)
	local doll = line and line.dolls[k]
	if not p or not line or not doll or doll.state ~= "in" or p.where ~= "in" or run.pausedAt then
		return false
	end
	-- the client saw both a moment ago: any nearness within the last half second will do
	local best = math.huge
	for i = -5, 1 do
		local x, z = at(line.path, t + i * 0.1 - line.began - k * Config.Delay, doll.cursor)
		if z > -1 then
			best = math.min(best, dist(x, z, p.x, p.z))
		end
	end
	if best > Config.Front + 2.2 then
		return false
	end
	Run.caught(run, id, owner, k, doll.x, doll.z, t)
	return true
end

function Run.skip(run: Run, id: number, t: number)
	if run.state == "over" and Run.player(run, id) then
		run.over = math.min(run.over, t)
	end
end

function Run.pause(run: Run, on: boolean, t: number)
	if on and not run.pausedAt and #run.players == 1 and run.state == "run" then
		run.pausedAt = t
		say(run, "pause", { on = true, at = t })
	elseif not on and run.pausedAt and run.state == "run" then
		local shift = t - run.pausedAt
		resume(run, t)
		for _, p in run.players do
			p.t = t
			for _, s in p.before do
				s[1] += shift
			end
		end
	end
end

-- One too many: the unseen one farthest from everybody goes, never the first or the one that just came.
local function thin(run: Run, line: Line)
	local most = Run.most(run)
	local alive: { Doll } = {}
	for _, d in line.dolls do
		if d.state == "in" then
			table.insert(alive, d)
		end
	end
	if #alive <= most then
		return
	end
	table.sort(alive, function(a: Doll, b: Doll): boolean
		return a.k < b.k
	end)
	local best: Doll? = nil
	local far = 0
	for i, d in alive do
		if d.k == line.entered or (i == 1 and most > 1) then
			continue
		end
		local near, seen = math.huge, false
		for _, p in run.players do
			if p.where == "in" then
				local s = dist(p.x, p.z, d.x, d.z)
				near = math.min(near, s)
				if s < 9 or (s < 90 and clear(run, p.x, p.z, d.x, d.z)) then
					seen = true
				end
			end
		end
		-- one that still has to pull the lever is worth keeping, and one the floor already waits for
		if d.pulls < #line.pulls and #alive <= most + 2 then
			near *= 0.3
		end
		for _, c in run.cracks do
			if c.a == d.k or c.b == d.k then
				near *= 0.3
			end
		end
		if not seen and near > far then
			best, far = d, near
		end
	end
	if best then
		best.state = "gone"
		say(run, "leave", { owner = line.owner, k = best.k })
	end
end

local function enter(run: Run, line: Line, t: number)
	line.entered += 1
	local k = line.entered
	local x, z, yaw, i = at(line.path, t - line.began - k * Config.Delay, 1)
	line.dolls[k] = { k = k, state = "in", cursor = i, pulls = 0, x = x, z = z, yaw = yaw, near = {} }
	thin(run, line)
end

local function meet(run: Run, p: Player, doll: Doll, owner: number, t: number)
	local d = dist(p.x, p.z, doll.x, doll.z)
	local m = doll.near[p.id]
	if d > 12 then
		if m then
			doll.near[p.id] = nil
			if not m.paid and m.done then
				p.row = 0 -- it went past out of reach: the row is over
			end
		end
		return
	end
	if not m then
		m = { min = math.huge, paid = false, done = false, on = t }
		doll.near[p.id] = m
	end
	if d < m.min then
		m.min = d
	elseif d > m.min + 0.5 and not m.paid and not m.done and clear(run, p.x, p.z, doll.x, doll.z) then
		m.done = true
		if m.min < Config.Close then
			m.paid = true
			p.row += 1
			run.bestRow = math.max(run.bestRow, p.row)
			local n = Config.ClosePay[math.min(p.row, #Config.ClosePay)]
			say(run, "close", { owner = owner, k = doll.k, pay = n, row = p.row }, p.id)
			mark(run, t, "close", p.x, p.z, n)
			pay(run, p.id, n)
		end
	end
	-- a client that never says it was touched
	if d < 1 and t >= (p.safe or 0) and clear(run, p.x, p.z, doll.x, doll.z) then
		local since = run.sure[p.id]
		if not since then
			run.sure[p.id] = t
		elseif t - since > 0.7 then
			run.sure[p.id] = nil
			Run.caught(run, p.id, owner, doll.k, doll.x, doll.z, t)
		end
	elseif run.sure[p.id] and d < 3 then
		run.sure[p.id] = nil
	end
end

local function crackOf(l: Line, h: Crack.Hit): any
	local _, _, _, i = at(l.path, h.at - l.began - h.a * Config.Delay, 1)
	local dx, dz = Hole.heading(l.path, i)
	return { owner = l.owner, k = h.a, other = h.b, x = h.x, z = h.z, at = h.at, dx = dx, dz = dz }
end

-- Cracks in the floor: opened Config.CrackAhead before two dolls break each other, shut again when that will not happen.
local function cracks(run: Run, t: number)
	if t - run.crackAt < 0.2 then
		return
	end
	run.crackAt = t
	local still: { [string]: boolean } = {}
	for _, l in run.lines do
		local function free(ax: number, az: number, bx: number, bz: number): boolean
			return clear(run, ax, az, bx, bz)
		end
		for _, h in Crack.ahead(l, run.traps, t, free, at, run.holes) do
			local key = `{l.owner}:{h.a}:{h.b}`
			still[key] = true
			local was = run.cracks[key]
			if not was or math.abs(was.at - h.at) > 0.3 then
				run.cracks[key] = h
				say(run, "crack", crackOf(l, h))
			end
		end
	end
	for key, h in run.cracks do
		if not still[key] then
			run.cracks[key] = nil
			say(run, "heal", { owner = tonumber(key:match("^(%-?%d+):")), k = h.a, other = h.b })
		end
	end
end

local whole: ({ Sample }, number, number) -> { Sample }

-- A line from the start: its clock, its walk, and which of its dolls are no longer there. to = nil: everybody.
local function tellLine(run: Run, l: Line, to: number?)
	say(run, "go", { owner = l.owner, began = l.began }, to)
	say(run, "line", { owner = l.owner, list = whole(l.samples, 1, if to then l.sent else #l.samples) }, to)
	if not to then
		l.sent = #l.samples
	end
	for k, doll in l.dolls do
		if doll.state ~= "in" then
			say(run, "leave", { owner = l.owner, k = k }, to)
		end
	end
end

function Run.nextDoll(run: Run, t: number)
	local line = run.lines[1]
	if line and run.state == "run" then
		-- the whole line moves up: the walk so far counts as if it were longer ago
		local due = line.began + (line.entered + 1) * Config.Delay
		line.began -= math.max(0, due - t - Config.DoorKnock)
		tellLine(run, line)
	end
end

-- Tester: as if you had also walked this way, just now. The clock of your line moves on by the time it would have taken.
local function imagine(run: Run, line: Line, t: number, pts: { Walk.Pt }, speed: number, wait: number)
	local list = line.samples
	local last = list[#list]
	local rel, x, z, yaw = math.max(last[1], t - line.began), last[2], last[3], last[4]
	local from = rel
	for _, p in pts do
		local dx, dz = p.x - x, p.z - z
		local far = math.sqrt(dx * dx + dz * dz)
		if far > 0.05 then
			yaw = math.atan2(-dx, -dz)
			local n = math.ceil(far / speed / 0.1)
			for i = 1, n do
				rel += far / speed / n
				table.insert(list, { rel, x + dx * i / n, z + dz * i / n, yaw })
			end
			x, z = p.x, p.z
		end
	end
	if wait > 0 then
		rel += wait
		table.insert(list, { rel, x, z, yaw })
	end
	line.began = t - rel
	line.bent = 0
	table.clear(line.path)
	bend(run, line)
	if run.began then
		run.began -= rel - from
	end
end

-- Tester: out of the door with the person, as if you had walked there.
function Run.win(run: Run, id: number, t: number)
	local p = Run.player(run, id)
	local line = lineOf(run, id)
	if not p or not line or p.where ~= "in" or run.state ~= "run" or run.pausedAt then
		return
	end
	local way: { Walk.Pt } = {}
	if run.person.by ~= id then
		local here = House.roomAt(run.night, p.x, math.max(p.z, 0.1))
		local r = Walk.route(run.night, if here then here.id else 1, p, run.who.room, run.who)
		if r then
			for _, w in r.ways do
				table.insert(way, w)
			end
		end
		p.x, p.z = run.who.x, run.who.z
	end
	local step = { x = run.night.start.x, z = 0 }
	local here = House.roomAt(run.night, p.x, math.max(p.z, 0.1))
	local back = Walk.route(run.night, if here then here.id else 1, p, 1, step)
	if back then
		for _, w in back.ways do
			table.insert(way, w)
		end
	end
	table.insert(way, { x = step.x, z = -0.5 })
	imagine(run, line, t, way, Config.Carry, 0)
	tellLine(run, line)
	run.person.by = id
	p.x, p.z = step.x, -0.5
	saved(run, t, p)
end

-- Tester: the dolls of a walk nobody saw have met, too. Without their holes they would all break in the first seconds.
local function past(run: Run, line: Line, t: number)
	local most = math.floor((t - line.began) / Config.Delay)
	local cursor = table.create(most, 1)
	for rel = Config.Delay * 2, t - line.began, 0.05 do
		local seen: { any } = {}
		for k = 1, math.min(most, math.floor(rel / Config.Delay)) do
			local x, z, _, i = at(line.path, rel - k * Config.Delay, cursor[k])
			cursor[k] = i
			for _, o in seen do
				if z > 0 and o.z > 0 and Hole.breaks(run.holes, x, z, o.x, o.z) and clear(run, x, z, o.x, o.z) then
					local h = dig(run, line, { x = x, z = z, cursor = i } :: any, o)
					if h then
						say(run, "hole", h)
					end
					break
				end
			end
			table.insert(seen, { x = x, z = z, cursor = i })
		end
	end
end

function Run.trip(run: Run, id: number, n: number, t: number)
	local p = Run.player(run, id)
	if not p or run.pausedAt and run.state == "run" or run.night.night == Config.Last then
		return
	end
	for _ = 1, 60 do
		if run.state == "run" then
			if p.where == "porch" then
				p.z = 0.1
				begin(run, p, t)
				local l = lineOf(run, id) :: Line
				table.insert(l.samples, { 0, run.night.start.x, 0.1, math.pi })
			end
			Run.win(run, id, t)
		elseif run.state == "choose" and run.trip >= n - 1 and not run.next then
			local l = lineOf(run, id)
			if l then
				past(run, l, t)
			end
			return
		elseif run.state == "choose" then
			if not run.asked then
				rush(run, 1)
				question(run, t)
			end
			goIn(run)
		elseif run.state == "enter" and run.trip < n then
			run.state = "run"
			if run.pausedAt then
				resume(run, t)
			end
			p.where = "in"
			p.x, p.z = run.night.start.x, 0.1
			local l = lineOf(run, id)
			if l then
				imagine(run, l, t, { p }, Config.Walk, 0)
			end
		else
			return
		end
		if run.trip >= n and run.state ~= "choose" then
			local l = lineOf(run, id)
			if l then
				past(run, l, t)
			end
			return
		end
	end
end

-- Tester: your last half minute was a walk to and fro along the yarn, so that dolls one and two meet there in 7 s.
function Run.crashSoon(run: Run, id: number, t: number)
	local p = Run.player(run, id)
	local line = lineOf(run, id)
	if not p or not line or p.where ~= "in" or run.state ~= "run" or run.pausedAt then
		return
	end
	-- the way of the yarn, and where on it you are
	local pts = run.who.route
	local at0, best, sum = 0, math.huge, 0
	local marks = { 0 }
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local l = math.max(dist(a.x, a.z, b.x, b.z), 1e-6)
		local k = math.clamp(((p.x - a.x) * (b.x - a.x) + (p.z - a.z) * (b.z - a.z)) / (l * l), 0, 1)
		local d = dist(a.x + (b.x - a.x) * k, a.z + (b.z - a.z) * k, p.x, p.z)
		if d < best then
			best, at0 = d, sum + l * k
		end
		sum += l
		marks[i] = sum
	end
	local function on(s: number): Walk.Pt
		s = math.clamp(s, 2, sum)
		for i = 2, #pts do
			if s <= marks[i] or i == #pts then
				local k = math.clamp((s - marks[i - 1]) / math.max(marks[i] - marks[i - 1], 1e-6), 0, 1)
				return {
					x = pts[i - 1].x + (pts[i].x - pts[i - 1].x) * k,
					z = pts[i - 1].z + (pts[i].z - pts[i - 1].z) * k,
				}
			end
		end
		return pts[1]
	end
	-- they break 24 studs from you, on the side where there is more house
	local side = if sum - at0 > at0 then 1 else -1
	local spot = at0 + 24 * side
	local rel = t - line.began
	local list = line.samples
	-- the walk, u seconds after half a minute ago. Now doll 2 is at u = 0 and doll 1 at u = 15; at u = 7 and 22 they meet
	local function s(u: number): number
		if u < 7 then
			return spot + (u - 7) * 2 * side -- slowly away from you
		elseif u < 12 then
			return spot + (u - 7) * 4 * side
		elseif u < 22 then
			return spot + math.max(0, 22 - math.max(u, 17)) * 4 * side -- and back
		end
		return spot - (u - 22) * 2 * side
	end
	for u = 0.1, 29.8, 0.1 do
		local a, b = on(s(u)), on(s(u + 0.1))
		local yaw = if dist(a.x, a.z, b.x, b.z) > 0.01 then math.atan2(a.x - b.x, a.z - b.z) else list[#list][4]
		table.insert(list, { rel + u, a.x, a.z, yaw })
	end
	table.insert(list, { rel + 30, p.x, p.z, p.yaw })
	line.bent = 0
	table.clear(line.path)
	bend(run, line)
	line.began -= 30
	if run.began then
		run.began -= 30
	end
	-- only these two: nobody else gets in their way
	while line.entered < math.floor((t - line.began) / Config.Delay) do
		line.entered += 1
		line.dolls[line.entered] =
			{ k = line.entered, state = "in", cursor = 1, pulls = 99, x = 0, z = 0, yaw = 0, near = {} }
	end
	for k, d in line.dolls do
		if k > 2 then
			d.state = "gone"
		else
			d.state, d.cursor, d.near = "in", 1, {}
		end
	end
	tellLine(run, line)
end

function Run.tick(run: Run, t: number)
	if run.state == "choose" then
		if not run.asked then
			rush(run, (t - run.outAt) / Config.Ask)
			if run.pausedAt then
				question(run, t)
			end
		elseif run.till and t >= run.till then
			done(run, t, "stop") -- somebody did not want to, or was not there
			return
		end
	end
	if run.pausedAt then
		return
	end
	if run.state == "over" then
		if t < run.over then
			return
		elseif run.trip > 1 then
			done(run, run.ended, "caught")
		else
			Run.again(run, t)
		end
		return
	elseif run.state ~= "run" then
		return
	end
	for _, p in run.players do
		if p.where == "down" and t >= p.back then
			porch(run, p, t)
			openDoor(run, t + 6)
			say(run, "porch", { who = p.id })
		end
	end
	move(run, t)
end

-- Everything that walks by itself.
function move(run: Run, t: number)
	local g = run.night.gate
	local look = t - run.looked > 0.25
	if look then
		run.looked = t
	end
	for _, l in run.lines do
		bend(run, l)
		while t >= l.began + (l.entered + 1) * Config.Delay do
			enter(run, l, t)
		end
		if look then
			thin(run, l)
		end
		local list: { Doll } = {}
		for k, doll in l.dolls do
			if doll.state ~= "in" then
				continue
			end
			local rel = t - l.began - k * Config.Delay
			local x, z, yaw, i = at(l.path, rel, doll.cursor)
			doll.x, doll.z, doll.yaw, doll.cursor = x, z, yaw, i
			table.insert(list, doll)
			while l.pulls[doll.pulls + 1] and l.pulls[doll.pulls + 1] <= rel do
				doll.pulls += 1
				run.openings += 1
				run.leverAt = t
				say(run, "lever", { by = l.owner, k = k })
				openGate(run, t + Config.GateOpen)
			end
			if z < 14 then
				-- a doll that goes out, or comes in once more, opens the front door like you did
				local _, fz = at(l.path, rel + Config.DoorBefore, i)
				if ((z < 0) ~= (fz < 0) or (z < 0 and z > -1.5 and rel > 2)) and not Run.front(run, t + 0.3) then
					openDoor(run, t + 1.4)
				end
				if z < 0 and rel > 2 and t - (doll.knocked or -99) > 5 then
					-- and like every doll that comes in it is heard before
					local _, kz = at(l.path, rel + Config.DoorKnock, i)
					if kz >= 0 then
						doll.knocked = t
						say(run, "knock", { owner = l.owner, k = k, at = t + Config.DoorKnock })
					end
				end
			end
			if g and dist(x, z, g.x, g.z) < 9 then
				-- the gate lets everybody through who walked through it
				local fx, fz = at(l.path, rel + 0.6, i)
				local a = (x - g.x) * g.nx + (z - g.z) * g.nz
				local b = (fx - g.x) * g.nx + (fz - g.z) * g.nz
				if (math.abs(a) < 1.5 or a * b <= 0) and run.gateTill < t + 0.3 then
					openGate(run, t + 1.2)
				end
			end
			for _, tr in run.traps do
				if tr.state == "set" and doll.state == "in" and dist(x, z, tr.x, tr.z) < Config.SnapRange then
					tr.state = "gone"
					say(run, "trap", { id = tr.id, x = tr.x, z = tr.z, yaw = tr.yaw, by = tr.by, snapped = true })
					broken(run, l, doll, "trap", nil, tr.by, t)
				end
			end
		end
		table.sort(list, function(a: Doll, b: Doll): boolean
			return a.k < b.k
		end)
		for i, a in list do
			for j = i + 1, #list do
				local b = list[j]
				if
					a.state == "in"
					and b.state == "in"
					and a.z > 0
					and b.z > 0
					and Hole.breaks(run.holes, a.x, a.z, b.x, b.z)
					and clear(run, a.x, a.z, b.x, b.z)
				then
					broken(run, l, a, "crash", b, l.owner, t)
					break
				end
			end
		end
		for _, doll in list do
			for _, p in run.players do
				if doll.state == "in" and p.where == "in" and run.state == "run" then
					meet(run, p, doll, l.owner, t)
				end
			end
		end
		if run.state == "over" then
			return
		end
	end
	cracks(run, t)
	if g and run.leverAt and t - run.leverAt > Config.GateAlone and run.gateTill < t + 0.3 then
		-- whoever stands about in front of the lever makes every doll break before it gets there: then nobody would ever
		-- open the gate again. It lifts by itself for somebody who waits at it, on either side. Most of them do not stand
		-- right in front of it: they wait beside their footprints, as they have learned to
		for _, p in run.players do
			if p.where == "in" and dist(p.x, p.z, g.x, g.z) < Config.GateNear then
				run.openings += if t >= run.gateTill then 1 else 0
				openGate(run, t + 2)
			end
		end
	end
	if g and t < run.gateTill and run.gateTill - t < 0.4 then
		-- never on somebody
		for _, p in run.players do
			if p.where == "in" and dist(p.x, p.z, g.x, g.z) < 5.5 then
				if math.abs((p.x - g.x) * g.nx + (p.z - g.z) * g.nz) < 2.4 then
					openGate(run, t + 1.6)
				end
			end
		end
	end
end

function whole(list: { Sample }, from: number, to: number): { Sample }
	local out = {}
	for i = from, to do
		local s = list[i]
		table.insert(out, {
			math.floor(s[1] * 1000) / 1000,
			math.floor(s[2] * 100) / 100,
			math.floor(s[3] * 100) / 100,
			math.floor(s[4] * 1000) / 1000,
		})
	end
	return out
end

-- The own walks since the last call, ready to send: { owner, list = { { t, x, z, yaw } } }, t since began.
function Run.fresh(run: Run): { any }
	local out = {}
	for _, l in run.lines do
		if #l.samples > l.sent then
			local list = whole(l.samples, l.sent + 1, #l.samples)
			l.sent = #l.samples
			table.insert(out, { owner = l.owner, list = list })
		end
	end
	return out
end

function Run.catchUp(run: Run, id: number)
	for _, h in run.holes do
		say(run, "hole", h, id)
	end
	for _, l in run.lines do
		tellLine(run, l, id)
	end
	if run.trip > 1 then
		local new = {}
		for _, tr in run.traps do
			if tr.id > #run.night.traps then
				table.insert(new, tr)
			end
		end
		say(run, "trip", tripOf(run, new), id)
	end
	for b in run.taken do
		say(run, "pick", { by = 0, what = "button", id = b }, id)
	end
	for tr, who in run.found do
		say(run, "pick", { by = who, what = "treasure", id = tr }, id)
	end
	for _, tr in run.traps do
		if tr.state ~= "lies" then
			say(run, "pick", { by = tr.by, what = "trap", id = tr.id }, id)
		end
		if tr.state == "set" then
			say(run, "trap", { id = tr.id, x = tr.x, z = tr.z, yaw = tr.yaw, by = tr.by, snapped = false }, id)
		end
	end
	if run.person.by then
		say(run, "pick", { by = run.person.by, what = "person", id = 0 }, id)
	elseif run.person.x ~= run.who.x or run.person.z ~= run.who.z then
		say(run, "drop", { x = run.person.x, z = run.person.z }, id)
	end
	if run.gateTill > 0 then
		say(run, "gate", { till = run.gateTill }, id)
	end
	if run.doorTill > 0 then
		say(run, "door", { till = run.doorTill }, id)
	end
	for key, h in run.cracks do
		local l = lineOf(run, tonumber(key:match("^(%-?%d+):")) or 0)
		if l then
			say(run, "crack", crackOf(l, h), id)
		end
	end
	if run.state == "choose" or run.state == "enter" then
		say(run, "pause", { on = true, at = run.outAt + Config.Porch, over = 0, porch = true }, id)
	elseif run.pausedAt then
		say(run, "pause", { on = true, at = run.pausedAt }, id)
	end
end

function Run.give(run: Run, id: number, what: string, t: number)
	local p = Run.player(run, id)
	if not p or p.where ~= "in" or run.state ~= "run" then
		return
	end
	if what == "person" and not run.person.by then
		run.person.by = id
		say(run, "pick", { by = id, what = "person", id = 0 })
	elseif what == "treasure" then
		for _, tr in run.night.treasures do
			if not run.found[tr.id] then
				run.found[tr.id] = id
				say(run, "pick", { by = id, what = "treasure", id = tr.id })
				pay(run, id, Config.TreasurePay)
			end
		end
	elseif what == "trap" and not p.trap then
		local n = #run.traps + 1
		table.insert(run.traps, { id = n, x = p.x, z = p.z, yaw = 0, by = id, state = "held" })
		p.trap = n
		say(run, "pick", { by = id, what = "trap", id = n })
	elseif what == "gate" then
		openGate(run, t + Config.GateOpen)
	end
end

function Run.take(run: Run): { Event }
	local list = run.events
	run.events = {}
	return list
end

return Run
