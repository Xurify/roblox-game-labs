--!strict
-- One Spark: a row of courtyards. Every court has twelve urns, a goal and one throw. Reach the goal and
-- the next court rises; miss it and the run is over.
-- One throw starts a chain. An urn hit by element E breaks with the real pair reaction (E + its paint),
-- reaches as far as that reaction's real radius, and passes its own paint on (or the element that
-- reaction emits). The board is small enough to play out all 24 throws, so a goal is never impossible.

export type Reaction = {
	id: string,
	name: string,
	family: string,
	incoming: string,
	on: string,
	radius: number,
	emit: string?,
	color: { number },
	kind: string,
	tier: number,
}
export type Urn = { x: number, z: number, element: string } -- studs from the middle of the court
export type Break = {
	urn: number,
	from: number, -- urn that reached it; 0 for the throw
	depth: number,
	incoming: string,
	reaction: string,
	name: string,
	reach: number,
	pass: string,
}
export type Chain = { breaks: { Break }, count: number }
export type Opening = { urn: number, element: string, count: number }
export type Court = {
	seed: number,
	n: number, -- its place in the row, from 1
	goal: number, -- urns to break
	ways: number, -- how many of the 24 throws reach the goal
	urns: { Urn },
	best: Opening,
}
export type Row = { id: number, seed: number }
export type Run = { row: number, seed: number, court: number, over: boolean, topBefore: number }
export type Save = {
	top: number, -- the farthest court ever reached
	runs: number, -- finished runs
	paid: number, -- shards paid out since `since`
	since: number,
}

local Spark = {}
Spark.Tile = 4
Spark.Origin = { x = -78, z = -128 } -- middle of the courtyard in the world
Spark.Half = { x = 33, z = 21 }
Spark.Cols = 11
Spark.Rows = 7
Spark.Urns = 12
Spark.Openers = { "Fire", "Frost" } -- the two flasks everybody owns
Spark.MinGap = 5.6 -- studs between two urns: diagonal neighbours at the closest

local ALL = { "Fire", "Frost", "Storm", "Toxic", "Wind", "Stone" }
-- Paints that both flasks set off with a long reach, so the first two courts nearly always go up.
local EASY = { "Storm", "Toxic", "Wind" }

type Stage = { goal: number, least: number, most: number, paints: { string }, cols: number, rows: number }
local function stage(goal: number, least: number, most: number): Stage
	return { goal = goal, least = least, most = most, paints = ALL, cols = Spark.Cols, rows = Spark.Rows }
end
-- Difficulty is how many of the 24 throws reach the goal (least to most), tuned with tests/spark.spec.luau.
-- After the last line every court is like the last line.
Spark.Stages = {
	{ goal = 3, least = 24, most = 24, paints = EASY, cols = 7, rows = 5 },
	{ goal = 4, least = 23, most = 24, paints = EASY, cols = 9, rows = 5 },
	stage(4, 9, 12),
	stage(5, 7, 10),
	stage(5, 6, 9),
	stage(6, 5, 8),
	stage(6, 5, 7),
	stage(7, 4, 6),
	stage(7, 4, 5),
	stage(8, 3, 5),
	stage(8, 3, 4),
	stage(9, 2, 4),
	stage(9, 2, 3),
	stage(10, 2, 3),
	stage(10, 1, 3),
	stage(11, 1, 3),
	stage(11, 1, 2),
	stage(12, 1, 2),
} :: { Stage }

-- Is a spot (world studs) on the courtyard floor? `edge` pulls the border in or pushes it out.
function Spark.inside(x: number, z: number, edge: number): boolean
	return math.abs(x - Spark.Origin.x) < Spark.Half.x + edge and math.abs(z - Spark.Origin.z) < Spark.Half.z + edge
end

-- Reactions between two elements, both ways: Pairs[incoming][paint].
type Pairs = { [string]: { [string]: Reaction } }
local known: { [{ Reaction }]: Pairs } = {}
local function pairsOf(reactions: { Reaction }): Pairs
	local index = known[reactions]
	if not index then
		index = {}
		for _, r in reactions do
			if r.family == "pair" then
				index[r.incoming] = index[r.incoming] or {}
				index[r.on] = index[r.on] or {}
				index[r.incoming][r.on] = r
				index[r.on][r.incoming] = r
			end
		end
		known[reactions] = index
	end
	return index
end

-- Everyone's neighbours, nearest first. Each is one number, distance squared times 16 plus the urn, so a
-- plain sort is enough and a tie goes to the lower urn. Thousands of boards are weighed, so this has to be quick.
local function neighbours(urns: { Urn }): { { number } }
	local out: { { number } } = {}
	for i, u in urns do
		local list: { number } = {}
		for j, o in urns do
			if j ~= i then
				table.insert(list, ((u.x - o.x) ^ 2 + (u.z - o.z) ^ 2) * 16 + j)
			end
		end
		table.sort(list)
		out[i] = list
	end
	return out
end
-- The first number that is out of reach for a blast this wide.
local function beyond(reach: number): number
	return math.floor(reach * reach) * 16 + 16
end

local function play(index: Pairs, urns: { Urn }, near: { { number } }, first: number, element: string): { Break }
	local broken: { [number]: boolean } = {}
	local breaks: { Break } = {}
	local queue = { { urn = first, from = 0, depth = 0, element = element } }
	local head = 1
	while head <= #queue do
		local q = queue[head]
		head += 1
		local u = urns[q.urn]
		if not u or broken[q.urn] then
			continue
		end
		local r = index[q.element][u.element]
		broken[q.urn] = true
		local pass = r.emit or u.element
		table.insert(breaks, {
			urn = q.urn,
			from = q.from,
			depth = q.depth,
			incoming = q.element,
			reaction = r.id,
			name = r.name,
			reach = r.radius,
			pass = pass,
		})
		local stop = beyond(r.radius)
		for _, o in near[q.urn] do
			if o >= stop then
				break
			elseif not broken[o % 16] then
				table.insert(queue, { urn = o % 16, from = q.urn, depth = q.depth + 1, element = pass })
			end
		end
	end
	return breaks
end

function Spark.play(reactions: { Reaction }, urns: { Urn }, first: number, element: string): Chain
	local breaks = play(pairsOf(reactions), urns, neighbours(urns), first, element)
	return { breaks = breaks, count = #breaks }
end

-- Every throw there is: twelve urns, two flasks.
function Spark.openings(reactions: { Reaction }, urns: { Urn }): { Opening }
	local index, near = pairsOf(reactions), neighbours(urns)
	local out: { Opening } = {}
	for i in urns do
		for _, e in Spark.Openers do
			table.insert(out, { urn = i, element = e, count = #play(index, urns, near, i, e) })
		end
	end
	return out
end

-- Small seeded generator (Park-Miller), so a seed and a number are all a court needs.
local function rng(seed: number): () -> number
	local s = (seed * 48271 + 11) % 2147483647
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local function scatter(next: () -> number, st: Stage): { Urn }
	local urns: { Urn } = {}
	for _ = 1, 400 do
		local x = (math.floor(next() * st.cols) - (st.cols - 1) / 2) * Spark.Tile
		local z = (math.floor(next() * st.rows) - (st.rows - 1) / 2) * Spark.Tile
		local free = true
		for _, o in urns do
			if (x - o.x) ^ 2 + (z - o.z) ^ 2 < Spark.MinGap ^ 2 then
				free = false
				break
			end
		end
		if free then
			table.insert(urns, { x = x, z = z, element = st.paints[#urns % #st.paints + 1] })
			if #urns == Spark.Urns then
				break
			end
		end
	end
	return urns
end

-- The same chain without the story: only how many break. A court is picked from many boards, so this one
-- keeps no tables but a queue it uses again and again.
local QUEUE: { number }, BY: { string } = table.create(128, 0), table.create(128, "")
local function count(index: Pairs, urns: { Urn }, near: { { number } }, first: number, element: string): number
	local broken, n = 0, 0
	local head, tail = 1, 1
	QUEUE[1], BY[1] = first, element
	while head <= tail do
		local i, e = QUEUE[head], BY[head]
		head += 1
		local bit = 2 ^ i
		if bit32.band(broken, bit) == 0 then
			broken += bit
			n += 1
			local paint = urns[i].element
			local r = index[e][paint]
			local stop, pass = beyond(r.radius), r.emit or paint
			for _, o in near[i] do
				if o >= stop then
					break
				end
				tail += 1
				QUEUE[tail], BY[tail] = o % 16, pass
			end
		end
	end
	return n
end

-- Plays all 24 throws and says how many reach the goal, and which is best. Stops early, with nil, once the
-- number can no longer land between `least` and `most`.
local function judge(index: Pairs, urns: { Urn }, goal: number, least: number, most: number): (number?, Opening?)
	local near = neighbours(urns)
	local best: Opening? = nil
	local ways, left = 0, #urns * #Spark.Openers
	for i in urns do
		for _, e in Spark.Openers do
			local n = count(index, urns, near, i, e)
			left -= 1
			if n >= goal then
				ways += 1
			end
			if ways > most or ways + left < least then
				return nil, nil
			end
			if not best or n > best.count then
				best = { urn = i, element = e, count = n }
			end
		end
	end
	return ways, best
end

local courts: { [string]: Court } = {}
local kept = 0
-- Court n of the row that grows from this seed. Everyone with the same seed gets the same urns.
function Spark.court(reactions: { Reaction }, seed: number, n: number): Court
	local key = `{seed}:{n}`
	local old = courts[key]
	if old then
		return old
	end
	local index = pairsOf(reactions)
	local st = Spark.Stages[math.min(n, #Spark.Stages)]
	local next = rng((seed + n * 7919) % 2147483647)
	local court: Court? = nil
	for try = 1, 1500 do
		local urns = scatter(next, st)
		if #urns == Spark.Urns then
			-- The very last try is taken as it is, with a goal it can really give.
			local last = try == 1500
			local ways, best = judge(index, urns, st.goal, if last then 0 else st.least, if last then 24 else st.most)
			if ways and best then
				local goal = math.min(st.goal, best.count)
				court = { seed = seed, n = n, goal = goal, ways = ways, urns = urns, best = best }
				break
			end
		end
	end
	if kept >= 60 then
		table.clear(courts)
		kept = 0
	end
	courts[key] = court :: Court
	kept += 1
	return court :: Court
end

-- Runs ---------------------------------------------------------------------------------------------------

-- Everyone who starts gets the newest row, so people in the courtyard play the same courts. Only somebody
-- who has already played that row opens a new one. `played` is the last row they started.
function Spark.nextRow(newest: Row?, played: number?, seed: () -> number): Row
	if newest and newest.id ~= played then
		return newest
	end
	return { id = if newest then newest.id + 1 else 1, seed = seed() }
end

function Spark.start(row: Row, save: Save): Run
	return { row = row.id, seed = row.seed, court = 1, over = false, topBefore = save.top }
end

export type Verdict = { reached: boolean, newBest: boolean }
-- Counts a throw. The farthest court is kept as it is reached, so walking away never costs it.
function Spark.record(save: Save, run: Run, court: Court, broke: number): Verdict
	if broke >= court.goal then
		run.court += 1
		save.top = math.max(save.top, run.court)
		return { reached = true, newBest = false }
	end
	run.over = true
	save.runs += 1
	save.top = math.max(save.top, run.court)
	return { reached = false, newBest = run.court > run.topBefore }
end

-- Shards for the court just reached, or 0 when this hour has paid out its share.
function Spark.pay(save: Save, now: number, each: number, perHour: number): number
	if save.paid == 0 or now - save.since >= 3600 or now < save.since then
		save.since, save.paid = now, 0
	end
	local add = math.clamp(perHour - save.paid, 0, each)
	save.paid += add
	return add
end

-- Save data ----------------------------------------------------------------------------------------------

function Spark.fresh(): Save
	return { top = 0, runs = 0, paid = 0, since = 0 }
end

-- Saves from the time of one court a day hold other numbers under other names. None of them is a court
-- in a row, so they are left behind and the player starts without a best.
function Spark.load(saved: any): Save
	local s = Spark.fresh() :: any
	if type(saved) == "table" then
		for k in s do
			local v = saved[k]
			if type(v) == "number" and v == v and v >= 0 then
				s[k] = v
			end
		end
	end
	return s :: Save
end

return Spark
