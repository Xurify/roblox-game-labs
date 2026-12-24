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
Run.use(run, id, what, t)            "trap" or "lever"
Run.touch(run, id, owner, k, t) -> boolean   the client says it was reached; true when that can be
Run.skip(run, id, t)                 "again" pressed while the caught view runs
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
Run.win(run, id, t)                  tester: out with the person at once
For the client too:
Run.reached(dx, dz, yaw) -> boolean  dx, dz = player minus doll: has it got you
Run.rhythm(began, t) -> boolean      is the front door open because of a line that began then
Run.star(goal, have) -> boolean      is the third star earned
]]
local Config = require("../Config")
local Contract = require("../Contract")
local House = require("./House")

local Run = {}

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
	near: { [number]: { min: number, paid: boolean, done: boolean, on: number } }, -- by player: this meeting
}
export type Line = {
	owner: number,
	began: number,
	samples: { Sample },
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
}
export type Trap = { id: number, x: number, z: number, yaw: number, by: number, state: string } -- lies, held, set, gone
export type Run = {
	night: Contract.Night,
	state: string, -- run, over (everybody caught), out
	over: number, -- when the night starts again
	players: { Player },
	lines: { Line },
	old: { Line }, -- lines of people who were caught, for the view from above
	traps: { Trap },
	taken: { [number]: boolean }, -- buttons
	found: { [number]: number }, -- treasure -> who
	person: { x: number, z: number, by: number? },
	gateTill: number,
	doorTill: number,
	openings: number, -- gate openings by dolls
	leftGate: number?, -- the opening on which the person came out
	catches: number,
	breaks: number, -- paid or not: a crash or a trap that snapped
	broke: number, -- dolls: a crash is two
	bestRow: number,
	began: number?, -- first step of this try
	marks: { { t: number, what: string, x: number, z: number, pay: number? } },
	events: { Event },
	pausedAt: number?,
	looked: number,
	result: Contract.Result?,
	sure: { [number]: number },
}

local function say(run: Run, topic: string, data: any, to: number?)
	table.insert(run.events, { topic = topic, data = data, to = to })
end

local function mark(run: Run, t: number, what: string, x: number, z: number, pay: number?)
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
	run.state = "run"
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
end

function Run.new(night: Contract.Night): Run
	local run: Run = {
		night = night,
		state = "run",
		over = 0,
		players = {},
		lines = {},
		old = {},
		traps = {},
		taken = {},
		found = {},
		person = { x = 0, z = 0, by = nil },
		gateTill = 0,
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
	local most = run.night.most
	if n == 2 then
		most = math.min(most, 4)
	elseif n > 2 then
		most = 2
	end
	return math.max(1, most - (if run.catches >= 3 then 1 else 0))
end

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
	}
	porch(run, p, t)
	table.insert(run.players, p)
	if #run.lines > 0 then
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
				say(run, "back", { what = "trap", id = tr.id })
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
		say(run, "drop", { x = run.person.x, z = run.person.z })
	end
end

function Run.quit(run: Run, id: number, _t: number)
	for i, p in run.players do
		if p.id == id then
			putDown(run, p)
			lose(run, p, true)
			close(run, id)
			table.remove(run.players, i)
			return
		end
	end
end

-- The same house once more, everybody on the porch.
function Run.again(run: Run, t: number)
	fresh(run)
	for _, p in run.players do
		porch(run, p, t)
	end
	say(run, "again", { most = Run.most(run) })
end

function Run.front(run: Run, t: number): boolean
	if #run.lines == 0 or t < run.doorTill then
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
	local k = (rel - a[1]) / math.max(b[1] - a[1], 1e-6)
	return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, turn(a[4], b[4], k), i
end
Run.at = at

function Run.doll(line: Line, k: number, t: number): { x: number, z: number, yaw: number }?
	local doll = line.dolls[k]
	if not doll or doll.state ~= "in" then
		return nil
	end
	local x, z, yaw, i = at(line.samples, t - line.began - k * Config.Delay, doll.cursor)
	doll.cursor = i
	return { x = x, z = z, yaw = yaw }
end

local function pay(run: Run, id: number, n: number)
	local p = Run.player(run, id)
	if p and n > 0 then
		p.have += n
		say(run, "buttons", { have = p.have }, id)
	end
end

-- who: whose trap or whose dolls. The first few of a night pay, whichever way they broke.
local function broken(run: Run, line: Line, doll: Doll, by: string, other: Doll?, who: number, t: number)
	run.breaks += 1
	run.broke += if other then 2 else 1
	local n = if run.breaks <= Config.BreakPaid then Config.BreakPay else 0
	doll.state = "gone"
	local x, z = doll.x, doll.z
	if other then
		other.state = "gone"
		x, z = (x + other.x) / 2, (z + other.z) / 2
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
	})
	mark(run, t, if by == "trap" then "snap" else "crash", x, z)
	pay(run, who, n)
end

local function finish(run: Run, t: number, p: Player)
	run.state = "out"
	mark(run, t, "out", p.x, p.z)
	local n = run.night
	local sum = 0
	for _, o in run.players do
		sum += o.have
	end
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
	local routes = {}
	local first = run.began or t
	for _, list in { run.old, run.lines } do
		for _, l in list do
			local path = {}
			local last = -9
			for i, s in l.samples do
				if s[1] >= 0 and (s[1] - last >= 0.24 or i == #l.samples) then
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
	run.result = {
		night = n.night,
		name = n.name,
		stars = { true, treasure, Run.star(goal, have) },
		goal = goal,
		goalHave = have,
		goalNeed = Run.need(goal),
		buttons = sum,
		seconds = t - first,
		best = false,
		gift = nil,
		routes = routes,
		events = run.marks,
	}
	say(run, "out", run.result)
end

-- Tester: out of the door with the person, from wherever you are.
function Run.win(run: Run, id: number, t: number)
	local p = Run.player(run, id)
	if p and p.where == "in" and run.state == "run" then
		run.person.by = id
		finish(run, t, p)
	end
end

local function begin(run: Run, p: Player, t: number)
	local samples: { Sample } = {}
	for _, s in p.before do
		if s[1] >= t - 1.2 and s[1] < t then
			table.insert(samples, { s[1] - t, s[2], s[3], s[4] })
		end
	end
	p.before = {}
	p.where = "in"
	p.row = 0
	local line: Line = { owner = p.id, began = t, samples = samples, pulls = {}, dolls = {}, entered = 0, sent = 0 }
	table.insert(run.lines, line)
	if not run.began then
		run.began = t
	end
	say(run, "go", { owner = p.id, began = t })
	for _, o in run.players do
		if o.where == "porch" and run.doorTill < t + 5 then
			-- friends are still outside: it waits for them
			run.doorTill = t + 5
			say(run, "door", { till = run.doorTill })
			break
		end
	end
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
	if not p or run.state ~= "run" or run.pausedAt or t <= p.t then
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
		if z < 0 or not Run.door(run, t) then
			return
		end
		-- the moment itself, between two looks
		begin(run, p, if lz < 0 then t - dt * z / math.max(z - lz, 1e-6) else t)
	end
	local line = lineOf(run, id)
	if not line then
		return
	end
	local s = line.samples
	if #s == 0 or t - line.began > s[#s][1] then
		table.insert(s, { t - line.began, x, z, yaw })
	end
	local g = run.night.gate
	if g and run.person.by == id and not run.leftGate then
		local before = (lx - g.x) * g.nx + (lz - g.z) * g.nz
		local after = (x - g.x) * g.nx + (z - g.z) * g.nz
		if before > 0 and after <= 0 and dist(x, z, g.x, g.z) < 7 then
			run.leftGate = math.max(1, run.openings)
			mark(run, t, "gate", x, z)
		end
	end
	if z < 0 then
		if run.person.by == id then
			finish(run, t, p)
		elseif z < -1.5 then
			-- out again without anybody: that was no try
			local alone = true
			for _, o in run.players do
				if o ~= p and o.where == "in" then
					alone = false
				end
			end
			if alone then
				Run.again(run, t)
			else
				lose(run, p, true)
				close(run, id)
				p.where = "porch"
				p.before = {}
				say(run, "buttons", { have = 0 }, id)
			end
		end
		return
	end
	pickUp(run, p, t)
end

function Run.use(run: Run, id: number, what: string, t: number): boolean
	local p = Run.player(run, id)
	local line = lineOf(run, id)
	if not p or not line or p.where ~= "in" or run.state ~= "run" or run.pausedAt then
		return false
	end
	if what == "lever" then
		local l = run.night.lever
		if not l or t - p.pulled < 1 or dist(p.x, p.z, l.x, l.z) > Config.UseRange + 2.5 then -- you are ahead of what the server sees
			return false
		end
		p.pulled = t
		table.insert(line.pulls, t - line.began)
		say(run, "lever", { by = id, k = 0 })
		openGate(run, t + Config.GateOpen)
		return true
	elseif what == "trap" and p.trap then
		-- on the footprint of your own nearest to the floor in front of you, where you can see it lie
		local best: Sample? = nil
		local near = Config.UseRange
		local fx, fz = p.x - math.sin(p.yaw) * Config.Ahead, p.z - math.cos(p.yaw) * Config.Ahead
		for _, s in line.samples do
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
			if d and Run.reached(p.x - d.x, p.z - d.z, d.yaw) and clear(run, p.x, p.z, d.x, d.z) then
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
		p.back = run.over
	end
	say(run, "caught", { who = id, owner = owner, k = k, x = x, z = z, back = p.back })
	if anybody then
		putDown(run, p)
		lose(run, p, true)
		close(run, id)
		say(run, "buttons", { have = 0 }, id)
	end
end

function Run.touch(run: Run, id: number, owner: number, k: number, t: number): boolean
	local p = Run.player(run, id)
	local line = lineOf(run, owner)
	local doll = line and line.dolls[k]
	if not p or not line or not doll or doll.state ~= "in" or p.where ~= "in" or run.pausedAt then
		return false
	end
	-- the client saw both a moment ago: any nearness within the last half second will do
	local best = math.huge
	for i = -5, 1 do
		local x, z = at(line.samples, t + i * 0.1 - line.began - k * Config.Delay, doll.cursor)
		best = math.min(best, dist(x, z, p.x, p.z))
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
		say(run, "pause", { on = true })
	elseif not on and run.pausedAt then
		local shift = t - run.pausedAt
		run.pausedAt = nil
		run.gateTill += shift
		run.doorTill += shift
		if run.began then
			run.began += shift
		end
		for _, l in run.lines do
			l.began += shift
		end
		for _, p in run.players do
			p.t = t
			p.pulled += shift
			for _, s in p.before do
				s[1] += shift
			end
		end
		for id, s in run.sure do
			run.sure[id] = s + shift
		end
		say(run, "pause", { on = false, shift = shift })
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
		-- one that still has to pull the lever is worth keeping
		if d.pulls < #line.pulls and #alive <= most + 2 then
			near *= 0.3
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
	local x, z, yaw, i = at(line.samples, t - line.began - k * Config.Delay, 1)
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
	if d < 1 and clear(run, p.x, p.z, doll.x, doll.z) then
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

function Run.nextDoll(run: Run, t: number)
	local line = run.lines[1]
	if line then
		-- the whole line moves up: the walk so far counts as if it were longer ago
		local due = line.began + (line.entered + 1) * Config.Delay
		line.began -= math.max(0, due - t - Config.DoorKnock)
		say(run, "go", { owner = line.owner, began = line.began })
	end
end

function Run.tick(run: Run, t: number)
	if run.pausedAt then
		return
	end
	if run.state == "over" then
		if t >= run.over then
			Run.again(run, t)
		end
		return
	elseif run.state ~= "run" then
		return
	end
	for _, p in run.players do
		if p.where == "down" and t >= p.back then
			porch(run, p, t)
			run.doorTill = t + 6
			say(run, "door", { till = run.doorTill })
			say(run, "porch", { who = p.id })
		end
	end
	local g = run.night.gate
	local look = t - run.looked > 0.25
	if look then
		run.looked = t
	end
	for _, l in run.lines do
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
			local x, z, yaw, i = at(l.samples, rel, doll.cursor)
			doll.x, doll.z, doll.yaw, doll.cursor = x, z, yaw, i
			table.insert(list, doll)
			while l.pulls[doll.pulls + 1] and l.pulls[doll.pulls + 1] <= rel do
				doll.pulls += 1
				run.openings += 1
				say(run, "lever", { by = l.owner, k = k })
				openGate(run, t + Config.GateOpen)
			end
			if g and dist(x, z, g.x, g.z) < 9 then
				-- the gate lets everybody through who walked through it
				local fx, fz = at(l.samples, rel + 0.6, i)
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
					and dist(a.x, a.z, b.x, b.z) < Config.Close
					and clear(run, a.x, a.z, b.x, b.z)
				then
					broken(run, l, a, "crash", b, l.owner, t)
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
		if run.state ~= "run" then
			return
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

local function whole(list: { Sample }, from: number, to: number): { Sample }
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
	for _, l in run.lines do
		say(run, "go", { owner = l.owner, began = l.began }, id)
		say(run, "line", { owner = l.owner, list = whole(l.samples, 1, l.sent) }, id)
		for k, doll in l.dolls do
			if doll.state ~= "in" then
				say(run, "leave", { owner = l.owner, k = k }, id)
			end
		end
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
	elseif run.person.x ~= run.night.person.x or run.person.z ~= run.night.person.z then
		say(run, "drop", { x = run.person.x, z = run.person.z }, id)
	end
	if run.gateTill > 0 then
		say(run, "gate", { till = run.gateTill }, id)
	end
	if run.doorTill > 0 then
		say(run, "door", { till = run.doorTill }, id)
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
