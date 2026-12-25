--!strict
--!optimize 2
--!native
--[[ The house of one night: one way in, the same way back, dead ends with treasure, narrow pieces where you meet yourself.
Pure (no Roblox). Same night + seed = same house everywhere.

Night.make(night, seed?, rest?, only?) -> Contract.Night, try
    nights 1 to 5 have a fixed seed and are made at once; 6 and later search (about half a second), rest() is
    called between tries so that a server can take a breath: function() task.wait() end
Night.plans[night]                             what is asked of a night (length, treasure, dolls ...)
Night.name(night), Night.colour(night), Night.goal(night) -> string
Night.need(goal) -> number                     how many the third star needs
Night.meets(night, dwell) -> { { s, k, t } }   where the calm walker meets doll k; s = studs from the doorstep

A layout is grown piece by piece from the front door, many times over; the best one is kept (see `score`).
]]
local Contract = require("../Contract")
local House = require("./House")
local Rng = require("./Rng")
local Rooms = require("./Rooms")
local Walk = require("./Walk")
local Config = require("../Config")

local CELL = 10
local AISLE = 1.9 -- half of what the tall furniture leaves free. Two bodies on their right sides still touch.
local Night = {}

type N = Contract.Night
type Plan = {
	length: number,
	treasure: number,
	traps: number,
	buttons: number,
	most: number,
	goal: string,
	dark: boolean,
	narrow: number, -- share of the way
	gate: number?, -- studs from the doorstep to the gate
	mood: string,
	early: number?, -- stop growing this much sooner: the last rooms always add a little
}

Night.plans = {
	{
		length = 200,
		treasure = 0,
		traps = 0,
		buttons = 10,
		most = 2,
		goal = "clean",
		dark = false,
		narrow = 0,
		mood = "moss",
	},
	{
		length = 260,
		treasure = 1,
		traps = 1,
		buttons = 10,
		most = 4,
		goal = "break1",
		dark = false,
		narrow = 0.3,
		mood = "plum",
	},
	{
		length = 225,
		treasure = 2,
		traps = 0,
		buttons = 10,
		most = 6,
		goal = "gate2",
		dark = false,
		narrow = 0.27,
		gate = 185,
		mood = "petrol",
	},
	{
		length = 400,
		treasure = 3,
		traps = 2,
		buttons = 14,
		most = 8,
		goal = "break3",
		dark = true,
		narrow = 0.33,
		mood = "ink",
	},
	{
		length = 520,
		treasure = 3,
		traps = 2,
		buttons = 16,
		most = 8,
		goal = "close3",
		dark = true,
		narrow = 0.33,
		gate = 290,
		mood = "ochre",
	},
} :: { Plan }

-- Which try of which seed. Found with scripts/seeds.luau, held by tests/night.spec.luau.
local seeds: { [number]: { number } } = {
	[1] = { 1, 1 },
	[2] = { 32, 296 },
	[3] = { 399, 292 },
	[4] = { 5, 655 },
	[10] = { 20, 424 },
	-- the houses these nights would get by themselves catch a careful player now and then, or are no trouble at all (25)
	[17] = { 134624, 22 },
	[21] = { 166300, 24 },
	[23] = { 182138, 264 },
	[25] = { 197982, 13 },
}
Night.seeds = seeds
Night.lastScore = 0 -- for scripts/seeds.luau

local names = { "Leah", "Noah", "Maya", "Liam", "Sofia" } :: { [number]: string }
names[Config.Last] = "" -- you
local colours = { "#7FD6C2", "#B79BE8", "#F2EEE2", "#7FB6F2", "#E79AB5" } :: { [number]: string }
colours[Config.Last] = "#E79AB5"
local more = { "Ada", "Ethan", "Zoe", "Lucas", "Chloe", "Owen", "Emma", "Eli" }
-- one each, never red, gold or cream: those mean something in the house
local moreColours = { "#A3CF7C", "#5B74DB", "#D77CC0", "#5DBB7E", "#93A7BC", "#C4CCFF", "#8C62CE", "#3E9CB8" }
-- Everybody who can be lost, with the colour of their yarn. Night 6 and later, and "One more" in every night (Sim/Trips).
local people: { { name: string, colour: string } } = {}
for i, name in more do
	people[i] = { name = name, colour = moreColours[i] }
end
Night.people = people
local moods = { "moss", "plum", "petrol", "ink", "ochre" }
local goals = { "break1", "break3", "close3" }

function Night.name(night: number): string
	return names[night] or more[(night - 6) % #more + 1]
end

function Night.colour(night: number): string
	return colours[night] or moreColours[(night - 6) % #more + 1]
end

function Night.plan(night: number): Plan
	if night <= 4 then
		return Night.plans[night]
	elseif night == Config.Last then
		return Night.plans[5] -- the house of the ending
	end
	-- endless: slowly longer, the gate every second night, dark every third.
	-- The wallpaper is two further on, so that night 6 is not night 1 again.
	local n = night - 6
	local length = math.min(570, 300 + n * 15)
	local gate = if n % 2 == 1 then length * (if n % 4 == 1 then 0.8 else 0.6) else nil :: number?
	return {
		length = length,
		treasure = 3,
		traps = 1 + n % 2,
		buttons = 14,
		most = 8,
		goal = if gate and n % 4 == 1 then "gate2" else goals[n % #goals + 1],
		dark = n % 3 == 0 and n > 0, -- not night 6: there your dolls carry the only lamps
		narrow = 0.32,
		gate = gate,
		mood = moods[(n + 2) % #moods + 1],
		early = 18,
	}
end

function Night.goal(night: number): string
	return Night.plan(night).goal
end

function Night.need(goal: string): number
	return if goal == "clean" then 0 elseif goal == "break1" then 1 elseif goal == "gate2" then 2 else 3
end

type Draft = {
	rng: Rng.Rng,
	rooms: { Contract.Room },
	doors: { Contract.Door },
	grid: { [number]: number },
	floor: number,
	chain: { number }, -- rooms from the entrance to the person
}

local SIDES = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }

local function join(d: Draft, a: Contract.Room, b: Contract.Room, x: number, z: number, side: number, style: string)
	local id = #d.doors + 1
	d.doors[id] = {
		id = id,
		a = a.id,
		b = b.id,
		x = x,
		z = z,
		nx = SIDES[side][1],
		nz = SIDES[side][2],
		style = style,
		wing = false,
	}
	table.insert(a.doors, id)
	table.insert(b.doors, id)
	return d.doors[id]
end

-- The middle of the wall of cell (cx, cz) on that side.
local function edge(cx: number, cz: number, side: number): (number, number)
	local s = SIDES[side]
	return (cx + 0.5 + s[1] / 2) * CELL, (cz + 0.5 + s[2] / 2) * CELL
end

local WIDE = { { 2, 2 }, { 3, 2 }, { 2, 3 }, { 3, 3 }, { 3, 3 }, { 4, 3 }, { 3, 4 }, { 3, 2 }, { 2, 3 } }

-- Grows the way in. Every piece hangs on the one before it, so there is only one way.
local function grow(rng: Rng.Rng, plan: Plan, targets: { number }): Draft?
	local d: Draft = { rng = rng, rooms = {}, doors = {}, grid = {}, floor = 2, chain = {} }
	local cur = House.put(d :: any, "entry", 0, 0, 3, 2)
	d.chain[1] = cur.id
	local kind = "wide" -- what cur is: wide, hall, narrow
	local came = 1 -- side we moved through to get here
	local ax, az = 15, 0
	local s = 0
	local gate = plan.gate
	local gated = gate == nil
	local x0, x1, z1 = 0, 3, 2
	local stop = plan.length - 34 - (plan.early or 0)
	for _ = 1, 60 do
		if s > stop and kind == "wide" and gated and #d.chain > 2 then
			break
		end
		local ok = false
		for try = 1, 14 do
			-- where out of this room?
			local side: number, cx: number, cz: number
			if kind == "wide" then
				side = rng:int(1, 4)
				if side == (came + 1) % 4 + 1 and (cur.w < 3 or cur.d < 3) then
					continue
				end
				local sd = SIDES[side]
				cx = if sd[1] == 1
					then cur.x + cur.w - 1
					elseif sd[1] == -1 then cur.x
					else cur.x + rng:int(0, cur.w - 1)
				cz = if sd[2] == 1
					then cur.z + cur.d - 1
					elseif sd[2] == -1 then cur.z
					else cur.z + rng:int(0, cur.d - 1)
			else
				side = came
				local sd = SIDES[side]
				cx = if sd[1] == 1 then cur.x + cur.w - 1 else cur.x
				cz = if sd[2] == 1 then cur.z + cur.d - 1 else cur.z
				if kind == "hall" and rng:chance(0.6) then
					side = (came + (if rng:chance(0.5) then 0 else 2)) % 4 + 1
				end
			end
			local sd = SIDES[side]
			local dx, dz = edge(cx, cz, side)
			local step = math.sqrt((dx - ax) ^ 2 + (dz - az) ^ 2)
			if kind == "wide" and step < 11 then
				continue
			end
			local at = s + step
			-- what comes next?
			local want = "wide"
			local style = "arch"
			local isGate = false
			if kind == "wide" then
				local first = targets[1]
				local near = false
				for i = 2, #targets do
					if math.abs(targets[i] - (at + 10)) < 9 then
						near = true
					end
				end
				if not gated and gate and at > (gate :: number) - 14 then
					if at > gate + 14 or cur.w * cur.d < 6 then
						if try < 14 then
							continue
						end
						return nil
					end
					isGate = true
				elseif plan.narrow > 0 and near then
					want = "narrow"
				elseif first and math.abs(first - at) < 24 then
					want = "wide"
				else
					local r = rng:next()
					want = if r < plan.narrow * 1.5 and plan.length - at > 45
						then "narrow"
						elseif r < 0.78 then "hall"
						else "wide"
				end
			end
			local w: number, h: number
			if want == "wide" then
				local size = rng:pick(WIDE)
				w, h = size[1], size[2]
				if isGate then
					style = "open"
				end
			else
				local len = if want == "narrow" then 2 else rng:int(2, 3)
				w = if sd[1] == 0 then 1 else len
				h = if sd[1] == 0 then len else 1
			end
			local nx = if sd[1] == 1 then cx + 1 elseif sd[1] == -1 then cx - w else cx - rng:int(0, w - 1)
			local nz = if sd[2] == 1 then cz + 1 elseif sd[2] == -1 then cz - h else cz - rng:int(0, h - 1)
			-- the front of the house stays the front: beside the entrance nothing stands at z = 0
			if nz < 0 or not House.free(d :: any, nx, nz, w, h) then
				continue
			end
			local long = math.max(x1, nx + w) - math.min(x0, nx)
			if long > 15 and try < 12 or nz + h > 16 and try < 12 then
				continue
			end
			local new = House.put(d :: any, if want == "wide" then "?" else "hall", nx, nz, w, h) :: Contract.Room
			new.narrow = if want == "narrow" then true else nil
			join(d, cur, new, dx, dz, side, style)
			if isGate then
				gated = true
			end
			table.insert(d.chain, new.id)
			x0, x1, z1 = math.min(x0, nx), math.max(x1, nx + w), math.max(z1, nz + h)
			cur, kind, came = new, want, side
			s, ax, az = at, dx, dz
			ok = true
			break
		end
		if not ok then
			return nil
		end
	end
	return if s > stop and kind == "wide" and gated then d else nil
end

-- Night 1 is drawn by hand: round a courtyard into a glass room, from which you see the way you came.
local function first(rng: Rng.Rng): Draft
	local d: Draft = { rng = rng, rooms = {}, doors = {}, grid = {}, floor = 2, chain = {} }
	local function put(kind: string, x: number, z: number, w: number, h: number): Contract.Room
		return House.put(d :: any, kind, x, z, w, h) :: Contract.Room
	end
	local e = put("entry", 3, 0, 3, 2)
	local south = put("hall", 0, 2, 9, 1)
	local west = put("hall", 0, 3, 1, 4)
	local lib = put("library", -2, 7, 3, 4)
	local north = put("hall", 1, 10, 6, 1)
	local bay = put("bay", 3, 7, 3, 3)
	put("court", 1, 3, 8, 4).closed = true
	put("court", 1, 7, 2, 3).closed = true
	put("court", 6, 7, 3, 3).closed = true
	join(d, e, south, 45, 20, 1, "open")
	join(d, south, west, 5, 30, 1, "open")
	join(d, west, lib, 5, 70, 1, "arch")
	join(d, lib, north, 10, 105, 2, "arch")
	join(d, north, bay, 45, 100, 3, "arch")
	d.chain = { e.id, south.id, west.id, lib.id, north.id, bay.id }
	return d
end

local function doorBetween(d: Draft, a: number, b: number): Contract.Door
	for _, id in d.rooms[a].doors do
		local o = d.doors[id]
		if o.a == b or o.b == b then
			return o
		end
	end
	error("no door")
end

type Way = {
	pts: { Walk.Pt }, -- from the doorstep
	at: { number }, -- studs walked at each point
	length: number,
	narrow: { { number } }, -- from, to
	doorAt: { [number]: number }, -- studs at each door
	gate: number?,
	lever: number?,
}

-- The yarn, and where along it things lie.
local function measure(d: Draft, start: Contract.Spot, person: Contract.Spot, gateDoor: number?): Way
	local from = { x = start.x, z = 0 }
	local r = Walk.route(d, start.room, from, person.room, person) :: Walk.Route
	local pts: { Walk.Pt }, at = { from }, { 0 }
	local s = 0
	for _, w in r.ways do
		local p = pts[#pts]
		local l = math.sqrt((w.x - p.x) ^ 2 + (w.z - p.z) ^ 2)
		if l > 0.01 then
			s += l
			table.insert(pts, { x = w.x, z = w.z })
			table.insert(at, s)
		end
	end
	local doorAt: { [number]: number } = {}
	for _, id in r.doors do
		for i, p in pts do
			if math.abs(p.x - d.doors[id].x) + math.abs(p.z - d.doors[id].z) < 0.1 then
				doorAt[id] = at[i]
			end
		end
	end
	local narrow = {}
	for i, id in d.chain do
		if d.rooms[id].narrow then
			local a = doorAt[doorBetween(d, d.chain[i - 1], id).id]
			local b = doorAt[doorBetween(d, id, d.chain[i + 1]).id]
			table.insert(narrow, { a, b })
		end
	end
	return {
		pts = pts,
		at = at,
		length = s,
		narrow = narrow,
		doorAt = doorAt,
		gate = if gateDoor then doorAt[gateDoor] else nil,
		lever = nil,
	}
end

-- A spot on the yarn, s studs from the doorstep, and the direction in.
local function along(way: Way, s: number): (number, number, number, number)
	local n = #way.pts
	for i = 2, n do
		if s <= way.at[i] or i == n then
			local a, b = way.pts[i - 1], way.pts[i]
			local l = math.max(way.at[i] - way.at[i - 1], 1e-6)
			local k = math.clamp((s - way.at[i - 1]) / l, 0, 1)
			return a.x + (b.x - a.x) * k, a.z + (b.z - a.z) * k, (b.x - a.x) / l, (b.z - a.z) / l
		end
	end
	return way.pts[1].x, way.pts[1].z, 0, 1
end

export type Meet = { s: number, k: number, t: number }

-- Somebody who never stops except at the person (dwell) and at the shut gate: where do they meet their dolls?
-- hold: how long a pull holds the gate. The houses are planned with PLANNED, so that a new Config.GateOpen moves no wall.
local PLANNED = 5
local function meets(length: number, gate: number?, lever: number?, dwell: number, hold: number): { Meet }
	local DT = 0.1
	local me: { number } = {}
	local t, s = 0, 0
	local pulled = math.huge
	local function open(at: number): boolean
		return at >= pulled and (at - pulled) % Config.Delay < hold
	end
	while s < length do
		local n = s + Config.Walk * DT
		if gate and s < gate and n >= gate and not open(t) then
			n = s
		end
		if lever and s < lever and n >= lever then
			pulled = t
		end
		s = n
		t += DT
		table.insert(me, math.min(s, length))
		if #me > 6000 then
			return {}
		end
	end
	for _ = 1, dwell // DT do
		table.insert(me, length)
	end
	local out = {}
	local gap = math.floor(Config.Delay / DT + 0.5)
	local met: { [number]: boolean } = {}
	s = length
	while s > 0 and #me < 9000 do
		local n = s - Config.Carry * DT
		if gate and s > gate and n <= gate and not open(#me * DT) then
			n = s
		end
		s = n
		table.insert(me, s)
		for k = 1, 12 do
			local j = #me - k * gap
			if j < 1 then
				break
			end
			if not met[k] and me[j] >= s then
				met[k] = true
				table.insert(out, { s = s, k = k, t = #me * DT })
			end
		end
	end
	return out
end

type Hook = { x: number, z: number, face: number, room: number }

-- Can you see from one spot to the other, through doorways and over courtyards (their walls are glass, except where
-- the lever hangs)?
local function sees(d: Draft, ax: number, az: number, bx: number, bz: number, hook: Hook): boolean
	local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local n = math.max(1, math.ceil(len))
	local last: number? = d.grid[(ax // CELL) * 1000 + az // CELL]
	for i = 1, n do
		local x, z = ax + (bx - ax) * i / n, az + (bz - az) * i / n
		local id: number? = d.grid[(x // CELL) * 1000 + z // CELL]
		if not id or not last then
			return false
		end
		if id ~= last then
			local a, b = d.rooms[last], d.rooms[id]
			local ok = (a.kind == "court" or b.kind == "court") and not a.narrow and not b.narrow
			ok = ok and math.abs(x - hook.x) + math.abs(z - hook.z) > 6.5
			for _, did in a.doors do
				local o = d.doors[did]
				if (o.a == id or o.b == id) and math.abs((x - o.x) * o.nz) + math.abs((z - o.z) * o.nx) < 3 then
					ok = true
				end
			end
			if not ok then
				return false
			end
			last = id
		end
	end
	return true
end

local DWELLS = { 0.5, 1, 1.5, 2, 2.5, 3.5 }

-- Lower is better. A good house: the right length, a third of it narrow, the first meeting in a wide room, a later one in
-- a narrow piece, and a courtyard over which you see where you were.
local function score(d: Draft, plan: Plan, way: Way): number
	local bad = math.max(0, math.abs(way.length - plan.length) - 6) / 3
	if plan.narrow > 0 then
		local sum = 0
		for _, n in way.narrow do
			sum += n[2] - n[1]
		end
		bad += math.max(0, math.abs(sum / way.length - plan.narrow) - 0.05) * 70
		local hit, wait, firstWide = 0, 0, 0
		for _, dwell in DWELLS do
			local list = meets(way.length, way.gate, way.lever, dwell, PLANNED)
			local caught = false
			local lost = 0
			for i, m in list do
				for _, n in way.narrow do
					if m.s > n[1] - 1 and m.s < n[2] + 1 then
						caught = true
						-- how long you stand at the far mouth until it is through
						lost += math.max(0, (n[2] - m.s) * (1 / Config.Walk + 1 / Config.Carry))
						if i == 1 then
							firstWide += 1
						end
					end
				end
			end
			hit += if caught then 1 else 0
			wait += lost
		end
		bad += math.max(0, 0.84 - hit / #DWELLS) * 30
		bad += math.max(0, wait / #DWELLS - 2.6) * 6
		bad += firstWide * (if plan.gate then 0.5 else 2)
	end
	local courts = 0
	for _, r in d.rooms do
		if r.kind == "court" then
			courts += r.w * r.d
		end
	end
	bad += if courts == 0 then 12 elseif courts < 9 then 3 else 0
	return bad
end

-- Free ground between two parts of the way becomes a courtyard: glass on both sides, you see where you walked.
local function courts(d: Draft, way: Way)
	local when: { [number]: number } = {}
	for i, id in d.chain do
		when[id] = if i == 1 then 0 else way.doorAt[doorBetween(d, d.chain[i - 1], id).id]
	end
	local x0: number = 99
	local x1: number = -99
	local z1: number = 0
	for _, r in d.rooms do
		x0 = math.min(x0, r.x)
		x1 = math.max(x1, r.x + r.w)
		z1 = math.max(z1, r.z + r.d)
	end
	local function at(x: number, z: number): number?
		return d.grid[x * 1000 + z]
	end
	local top: number = z1
	for _ = 1, 3 do
		local best, bx, bz, bw, bh = 0, 0, 0, 0, 0
		for x = x0, x1 - 2 do
			for z = 1, top - 2 do
				if at(x, z) then
					continue
				end
				for w = 2, 6 do
					for h = 2, 6 do
						if x + w > x1 or z + h > top or not House.free(d :: any, x, z, w, h) then
							break
						end
						local low, high, walls = math.huge, -1, 0
						local function look(id: number?)
							local r = id and d.rooms[id]
							if r then
								walls += 1
								local s = when[r.id]
								if s and not r.narrow then
									low, high = math.min(low, s), math.max(high, s)
								end
							end
						end
						for i = x, x + w - 1 do
							look(at(i, z - 1))
							look(at(i, z + h))
						end
						for i = z, z + h - 1 do
							look(at(x - 1, i))
							look(at(x + w, i))
						end
						local share = walls / (2 * (w + h))
						if share >= 0.55 and high - low >= 50 then
							local v = share * 2 + math.min(high - low, 160) / 80 + w * h / 12
							if v > best then
								best, bx, bz, bw, bh = v, x, z, w, h
							end
						end
					end
				end
			end
		end
		if best == 0 then
			return
		end
		House.put(d :: any, "court", bx, bz, bw, bh).closed = true
	end
end

local TREASURE = { "ring", "thimble", "locket" }

local function centre(r: Contract.Room): Walk.Pt
	return { x = (r.x + r.w / 2) * CELL, z = (r.z + r.d / 2) * CELL }
end

-- Dead ends with something in them, spread over the way.
local function sides(d: Draft, count: number, skip: number?): { number }
	local out: { number } = {}
	local n = #d.chain
	for i = 1, count do
		local list: { { number } } = {}
		for j = 2, n do
			local r = d.rooms[d.chain[j]]
			if not r.narrow and r.id ~= skip then
				table.insert(list, { r.id, math.abs(j / n - (i - 0.4) / count) + d.rng:next() * 0.2 })
			end
		end
		table.sort(list, function(a: { number }, b: { number })
			return a[2] < b[2]
		end)
		for _, l in list do
			local r = d.rooms[l[1]]
			local w, h = d.rng:int(2, 3), 2
			if d.rng:chance(0.5) then
				w, h = h, w
			end
			local new, side = House.attach(d :: any, r :: any, w, h, false, d.rng:shuffle({ 1, 2, 4, 3 }))
			if new then
				-- a doorway where the two walls meet
				local spots = House.shared(r :: any, new)
				local s = d.rng:pick(spots)
				join(d, r, new :: any, s[1], s[2], side, "arch")
				table.insert(out, new.id)
				break
			end
		end
	end
	return out
end

-- Tall furniture on both sides, a different one every few studs.
local function squeeze(rng: Rng.Rng, r: Contract.Room, out: { Contract.Block })
	local alongX = r.w > r.d
	local len = math.max(r.w, r.d) * CELL
	local depth = CELL / 2 - 0.5 - AISLE
	for _, side in { -1, 1 } do
		local at = 0.5
		while at < len - 0.6 do
			local left = len - 0.5 - at
			local w = math.min(left, 4.5 + rng:int(0, 3) * 0.5)
			if left - w < 3.5 then
				w = left
			end
			local across = CELL / 2 + side * (AISLE + depth / 2)
			local mid = at + w / 2
			table.insert(out, {
				x = r.x * CELL + (if alongX then mid else across),
				z = r.z * CELL + (if alongX then across else mid),
				w = if alongX then w else depth,
				d = if alongX then depth else w,
				h = 6.8 + rng:int(0, 5) * 0.5,
				what = rng:pick({ "bookcase", "wardrobe", "dresser", "crates" }),
				room = r.id,
			})
			at += w
		end
	end
end

-- The lever: on a wall you pass within reach, about 85 studs before the gate, best where you can see it from there.
local function hangLever(d: Draft, way: Way, g: number): (Hook?, number)
	local best: number = 9
	local lever: Hook? = nil
	local gx, gz = along(way, g - 5)
	for s = g - 100, g - 74, 2 do
		local x, z = along(way, s)
		local r: Contract.Room? = House.roomAt(d, x, z)
		if not r or r.narrow then
			continue
		end
		for i = 0, r.w + r.d - 1 do
			for _, far in { false, true } do
				local lx, lz, face
				if i < r.w then
					lx, lz = (r.x + i + 0.5) * CELL, (if far then r.z + r.d else r.z) * CELL
					face = if far then 2 else 0
				else
					lx, lz = (if far then r.x + r.w else r.x) * CELL, (r.z + i - r.w + 0.5) * CELL
					face = if far then 3 else 1
				end
				local ok = true
				for _, id in r.doors do
					if math.abs(d.doors[id].x - lx) + math.abs(d.doors[id].z - lz) < 9 then
						ok = false
					end
				end
				local gap = math.sqrt((lx - x) ^ 2 + (lz - z) ^ 2)
				local f = House.face[face]
				if ok and gap < 8.5 then
					-- facing the courtyard you look at from the gate
					if f[1] * (gx - lx) + f[2] * (gz - lz) > 20 then
						gap -= 3
					end
					gap += math.abs(s - (g - 85)) / 4
					if gap < best then
						best = gap
						lever = { x = lx + f[1] * 0.6, z = lz + f[2] * 0.6, face = face, room = r.id }
					end
				end
			end
		end
	end
	return lever, best
end

function Night.make(night: number, seed: number?, rest: (() -> ())?, only: number?): (N, number)
	night = math.max(1, math.floor(night))
	local plan = Night.plan(night)
	local fixed = if seed == nil then seeds[night] else nil
	local use: number = seed or (if fixed then fixed[1] else night * 7919)
	local pick: number = only or (if fixed then fixed[2] else 0) -- 0: look for the best one
	local rng = Rng.new(use * 7 + 3)
	local bestTry = 1
	local best: Draft?, bestWay: Way?, bestScore = nil, nil, math.huge
	local bestGate: Contract.Door? = nil
	local bestHook: Hook? = nil
	local function personIn(d: Draft): Contract.Spot
		local r = d.rooms[d.chain[#d.chain]]
		local door = doorBetween(d, d.chain[#d.chain - 1], r.id)
		local into = if door.a == r.id then -1 else 1
		local c = centre(r)
		-- at the far wall, a little to the middle
		local deep = (if door.nx ~= 0 then r.w else r.d) * CELL / 2 - 5
		return { room = r.id, x = c.x + door.nx * into * deep, z = c.z + door.nz * into * deep }
	end
	local function gateOf(d: Draft): Contract.Door?
		for i = 2, #d.chain do
			local o = doorBetween(d, d.chain[i - 1], d.chain[i])
			if o.style == "open" then
				return o
			end
		end
		return nil
	end
	if night == 1 then
		local d = first(rng)
		best = d
		bestWay = measure(d, { room = 1, x = 45, z = 0 }, personIn(d), nil)
	else
		-- where the calm walker will meet themself, in studs from the doorstep
		local lever = if plan.gate then plan.gate - 85 else nil :: number?
		local targets: { number } = {}
		for _, m in meets(plan.length, plan.gate, lever, 1.5, PLANNED) do
			table.insert(targets, m.s)
		end
		if plan.gate and plan.gate > plan.length * 0.7 then
			table.insert(targets, 1, -999) -- the first meeting is at the gate itself
		end
		local tries = 1500
		for try = if pick > 0 then pick else 1, if pick > 0 then pick else tries do
			if rest and try % 12 == 0 then
				rest()
			end
			if night > 5 and try > 300 and best then
				break
			end
			local d = grow(Rng.new(use * 100003 + try * 7919), plan, targets)
			if not d then
				continue
			end
			local gd = if plan.gate then gateOf(d) else nil
			local way = measure(d, { room = 1, x = 15, z = 0 }, personIn(d), if gd then gd.id else nil)
			local g = way.gate
			if g then
				way.lever = g - 85
			end
			local lever0: Hook? = if g then (hangLever(d, way, g)) else nil
			if g and not lever0 then
				continue
			end
			if night > 5 then
				-- too long, too short or too easy: not at any price
				local sum = 0
				for _, q in way.narrow do
					sum += q[2] - q[1]
				end
				if math.abs(way.length - plan.length) > 24 or sum / way.length < 0.2 then
					continue
				end
			end
			courts(d, way)
			local v = score(d, plan, way)
			if gd and lever0 then
				-- waiting at the gate you watch yourself pull the lever
				local f = House.face[lever0.face]
				local room = d.rooms[gd.a]
				local seen = false
				for ix = 0, room.w * 2 - 1 do
					for iz = 0, room.d * 2 - 1 do
						local x, z = (room.x + ix / 2 + 0.25) * CELL, (room.z + iz / 2 + 0.25) * CELL
						if (x - gd.x) ^ 2 + (z - gd.z) ^ 2 < 18 ^ 2 then
							seen = seen or sees(d, x, z, lever0.x + f[1] * 3, lever0.z + f[2] * 3, lever0)
						end
					end
				end
				v += if seen then 0 else 5
			end
			if v < bestScore then
				best, bestWay, bestScore, bestGate, bestTry = d, way, v, gd, try
				bestHook = lever0
				if v <= 0 then
					break
				end
			end
		end
	end
	local d = assert(best, "no house for night " .. night .. " seed " .. use)
	local way = bestWay :: Way
	d.rng = rng
	local start = { room = 1, x = if night == 1 then 45 else 15, z = 4 }
	local person = personIn(d)
	local dead = sides(d, plan.treasure, nil)
	House.kindsOf(d :: any)
	local gateRoom = if bestGate then bestGate.a else 0
	for _, r in d.rooms do
		if
			r.kind ~= "hall"
			and not r.closed
			and r.id ~= person.room
			and r.id ~= gateRoom
			and (night == 1 or rng:chance(0.5))
		then
			House.seat(r)
		end
	end
	way = measure(d, start, person, if bestGate then bestGate.id else nil)
	for _, r in d.rooms do
		-- walking round things must not make the way longer than planned
		if r.island and way.length > plan.length + 16 and night > 1 then
			r.island, r.islandWhat, r.items = nil, nil, {}
			way = measure(d, start, person, if bestGate then bestGate.id else nil)
		end
	end
	local gateAt = way.gate
	local extra: House.Extra = { points = {}, keep = {}, route = way.pts }
	local function point(room: number, x: number, z: number)
		extra.points[room] = extra.points[room] or {}
		table.insert(extra.points[room], { x = x, z = z })
	end
	point(person.room, person.x, person.z)
	local treasures: { Contract.Treasure } = {}
	for i, id in dead do
		local r = d.rooms[id]
		local c = centre(r)
		if r.island then
			c = { x = r.island.x0 - 2, z = r.island.z0 - 2 }
		end
		table.insert(treasures, { id = i, room = id, x = c.x, z = c.z, what = TREASURE[(i - 1) % 3 + 1] })
		point(id, c.x, c.z)
	end
	local blocks: { Contract.Block } = {}
	for _, r in d.rooms do
		if r.narrow then
			squeeze(rng, r, blocks)
		end
	end
	local function roomAt(x: number, z: number): number
		local r = House.roomAt(d, x, z)
		return if r then r.id else 0
	end
	local lever: Hook? = if gateAt then (hangLever(d, way, gateAt)) or bestHook else nil
	if lever then
		local f = House.face[lever.face]
		table.insert(extra.keep, { x = lever.x, z = lever.z })
		point(lever.room, lever.x + f[1] * 3.4, lever.z + f[2] * 3.4)
	end
	-- traps: the first lies where you will meet yourself for the first time
	local traps = {}
	if plan.traps > 0 then
		local list = meets(way.length, gateAt, if gateAt then gateAt - 85 else nil, 1.5, PLANNED)
		for i = 1, plan.traps do
			local m = list[if i == 1 then 1 else math.min(#list, 3)]
			if m then
				local x, z = along(way, m.s)
				table.insert(traps, { id = i, x = x, z = z })
				point(roomAt(x, z), x, z)
			end
		end
	end
	local buttons = {}
	for i = 1, plan.buttons do
		local s = 26 + (way.length - 40) * (i - 0.5) / plan.buttons
		local x, z, dx, dz = along(way, s)
		local r = d.rooms[roomAt(x, z)]
		local off = if r and r.narrow then 0 elseif r and r.kind == "hall" then 1.8 else 2.6
		local sg = if i % 2 == 0 then 1 else -1
		table.insert(buttons, { id = i, x = x - dz * off * sg, z = z + dx * off * sg })
	end
	local house: any = {
		night = night,
		seed = use,
		floor = 2,
		name = Night.name(night),
		colour = Night.colour(night),
		mood = plan.mood,
		papers = rng:shuffle({ "damask", "stripe", "sprig", "trellis", "birds", "scallop" }),
		rooms = d.rooms,
		doors = d.doors,
		lamps = {},
		windows = {},
		pictures = {},
		start = start,
		person = person,
		route = way.pts,
		length = way.length,
		blocks = blocks,
		buttons = buttons,
		treasures = treasures,
		traps = traps,
		lever = lever,
		gate = if bestGate
			then {
				x = bestGate.x,
				z = bestGate.z,
				nx = bestGate.nx,
				nz = bestGate.nz,
				width = 8,
				room = bestGate.b,
				door = bestGate.id,
			}
			else nil,
		dark = plan.dark,
		most = plan.most,
		goal = plan.goal,
	}
	House.dress(d :: any, house, extra)
	for _, b in buttons do
		-- not inside the furniture: rather on the yarn
		for _, r in d.rooms do
			for _, it in r.items do
				local size = Rooms.items[it.what]
				local w, h = size.w / 2 + 0.6, size.d / 2 + 0.6
				if it.face % 2 == 1 then
					w, h = h, w
				end
				if math.abs(b.x - it.x) < w and math.abs(b.z - it.z) < h then
					b.x, b.z = along(way, 26 + (way.length - 40) * (b.id - 0.5) / plan.buttons)
				end
			end
		end
	end
	house.floor = nil
	start.z = -8
	Night.lastScore = bestScore
	return house, bestTry
end

-- The way, measured again: narrow pieces, gate and lever in studs from the doorstep. For bots, maps and tests.
function Night.way(n: N): Way
	local chain: { number } = { 1 }
	local r = Walk.route(n, 1, { x = n.start.x, z = 0 }, n.person.room, n.person) :: Walk.Route
	for _, id in r.doors do
		local o = n.doors[id]
		table.insert(chain, if o.a == chain[#chain] then o.b else o.a)
	end
	local d: any = { rooms = n.rooms, doors = n.doors, chain = chain }
	local way = measure(d, { room = 1, x = n.start.x, z = 0 }, n.person, if n.gate then n.gate.door else nil)
	local lever = n.lever
	if lever then
		local near = math.huge
		for s = 0, way.length, 1 do
			local x, z = along(way, s)
			local g = (x - lever.x) ^ 2 + (z - lever.z) ^ 2
			if g < near then
				near = g
				way.lever = s
			end
		end
	end
	return way
end

function Night.meets(n: N, dwell: number): { Meet }
	local way = Night.way(n)
	return meets(way.length, way.gate, way.lever, dwell, Config.GateOpen)
end

Night.along = along
return Night
