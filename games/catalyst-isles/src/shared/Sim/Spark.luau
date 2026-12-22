--!strict
-- One Spark: a courtyard of urns that is the same for everyone on a given UTC day.
-- One throw starts a chain. An urn hit by element E breaks with the real pair reaction (E + its paint),
-- reaches as far as that reaction's real radius, and passes its own paint on (or the element that
-- reaction emits). Because the board is small, every opening can be played, so every number is true.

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
export type Near = { urn: number, from: number, short: number } -- studs
export type Run = { breaks: { Break }, count: number, near: Near? }
export type Opening = { urn: number, element: string, count: number }
export type Court = {
	day: number,
	urns: { Urn },
	openings: { Opening }, -- every opening, weakest first
	best: Opening,
	median: number,
}
export type Yesterday = { day: number, best: number }
export type Save = {
	day: number,
	tries: number,
	best: number,
	lastDay: number,
	lastBest: number,
	courts: number,
	solved: number,
}

local Spark = {}
Spark.Tile = 4
Spark.Origin = { x = -78, z = -128 } -- middle of the courtyard in the world
Spark.Half = { x = 33, z = 21 }
Spark.Cols = 11
Spark.Rows = 7
Spark.Urns = 12
Spark.Tries = 3
Spark.Openers = { "Fire", "Frost" } -- the two flasks everybody owns
Spark.MinGap = 5.6 -- studs between two urns: diagonal neighbours at the closest

-- Is a spot (world studs) on the courtyard floor? `edge` pulls the border in or pushes it out.
function Spark.inside(x: number, z: number, edge: number): boolean
	return math.abs(x - Spark.Origin.x) < Spark.Half.x + edge and math.abs(z - Spark.Origin.z) < Spark.Half.z + edge
end

function Spark.day(unix: number): number
	return math.floor(unix / 86400)
end

-- Reactions between two elements, keyed both ways.
local function pairIndex(reactions: { Reaction }): { [string]: Reaction }
	local index = {}
	for _, r in reactions do
		if r.family == "pair" then
			index[r.incoming .. "|" .. r.on] = r
			index[r.on .. "|" .. r.incoming] = r
		end
	end
	return index
end

local function gap(a: Urn, b: Urn): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

local function play(index: { [string]: Reaction }, urns: { Urn }, first: number, element: string): Run
	local broken: { [number]: boolean } = {}
	local breaks: { Break } = {}
	local queue = { { urn = first, from = 0, depth = 0, element = element } }
	local head = 1
	while head <= #queue do
		local q = queue[head]
		head += 1
		local u = urns[q.urn]
		local r = if u then index[q.element .. "|" .. u.element] else nil
		if not u or not r or broken[q.urn] then
			continue
		end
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
		local reached = {}
		for i, other in urns do
			if not broken[i] and gap(u, other) <= r.radius then
				table.insert(reached, i)
			end
		end
		table.sort(reached, function(a, b)
			local da, db = gap(u, urns[a]), gap(u, urns[b])
			return if da == db then a < b else da < db
		end)
		for _, i in reached do
			table.insert(queue, { urn = i, from = q.urn, depth = q.depth + 1, element = pass })
		end
	end
	-- The closest call: the standing urn that a blast came nearest to.
	local near: Near? = nil
	for i, u in urns do
		if not broken[i] then
			for _, b in breaks do
				local short = gap(u, urns[b.urn]) - b.reach
				if short > 0 and (not near or short < near.short) then
					near = { urn = i, from = b.urn, short = short }
				end
			end
		end
	end
	return { breaks = breaks, count = #breaks, near = near }
end

function Spark.play(reactions: { Reaction }, urns: { Urn }, first: number, element: string): Run
	return play(pairIndex(reactions), urns, first, element)
end

local function solve(index: { [string]: Reaction }, urns: { Urn }): { Opening }
	local out: { Opening } = {}
	for i in urns do
		for _, e in Spark.Openers do
			table.insert(out, { urn = i, element = e, count = play(index, urns, i, e).count })
		end
	end
	table.sort(out, function(a: Opening, b: Opening)
		if a.count ~= b.count then
			return a.count < b.count
		elseif a.urn ~= b.urn then
			return a.urn < b.urn
		end
		return a.element < b.element
	end)
	return out
end

-- Small seeded generator (Park-Miller), so a day number is all a layout needs.
local function rng(seed: number): () -> number
	local s = (seed * 48271 + 11) % 2147483647
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local ELEMENTS = { "Fire", "Frost", "Storm", "Toxic", "Wind", "Stone" }

local function scatter(next: () -> number): { Urn }
	local urns: { Urn } = {}
	local guard = 0
	while #urns < Spark.Urns and guard < 600 do
		guard += 1
		local u = {
			x = (math.floor(next() * Spark.Cols) - (Spark.Cols - 1) / 2) * Spark.Tile,
			z = (math.floor(next() * Spark.Rows) - (Spark.Rows - 1) / 2) * Spark.Tile,
			element = ELEMENTS[#urns % 6 + 1],
		}
		local free = true
		for _, o in urns do
			if gap(u, o) < Spark.MinGap then
				free = false
				break
			end
		end
		if free then
			table.insert(urns, u)
		end
	end
	return urns
end

-- Worth playing: a clear best opening, few that match it, and never the whole court for free.
local function lively(openings: { Opening }): boolean
	local n = #openings
	local best, median = openings[n].count, openings[math.ceil(n / 2)].count
	return best >= 9 and median >= 2 and best >= median * 2 and openings[n - 3].count < best
end

local courts: { [number]: Court } = {}
function Spark.court(reactions: { Reaction }, day: number): Court
	local known = courts[day]
	if known then
		return known
	end
	local index = pairIndex(reactions)
	local next = rng(day % 1000003 + 1)
	local urns, openings = {} :: { Urn }, {} :: { Opening }
	for _ = 1, 600 do
		urns = scatter(next)
		openings = solve(index, urns)
		if #urns == Spark.Urns and lively(openings) then
			break
		end
	end
	local n = #openings
	local court: Court = {
		day = day,
		urns = urns,
		openings = openings,
		best = openings[n],
		median = openings[math.ceil(n / 2)].count,
	}
	courts[day] = court
	return court
end

-- How many of all possible openings broke fewer urns than this one.
function Spark.beaten(court: Court, count: number): number
	local n = 0
	for _, o in court.openings do
		if o.count < count then
			n += 1
		end
	end
	return n
end

-- The reaction that did most of the breaking, two elements first.
function Spark.workhorse(run: Run): string?
	local seen: { [string]: number } = {}
	local top: string?, most = nil, 0
	for _, b in run.breaks do
		local n = (seen[b.reaction] or 0) + b.reach
		seen[b.reaction] = n
		if n > most then
			top, most = b.reaction, n
		end
	end
	return top
end

local WORDS = { "One tile", "Two tiles", "Three tiles", "Four tiles" }
-- True distance in tiles, rounded up to the next half, or nil when it was not close.
function Spark.shortText(short: number): string?
	local halves = math.ceil(short / Spark.Tile * 2 - 1e-6)
	if halves <= 1 then
		return "Half a tile short"
	elseif halves > 5 then
		return nil
	elseif halves % 2 == 0 then
		return `{WORDS[halves / 2]} short`
	end
	return if halves == 3 then "A tile and a half short" else "Two and a half tiles short"
end

-- Save data ----------------------------------------------------------------------------------------------

function Spark.fresh(): Save
	return { day = -1, tries = 0, best = 0, lastDay = -1, lastBest = 0, courts = 0, solved = 0 }
end

-- Rolls the save on to today. Older days are kept only if they are the last one played; nothing is lost
-- and nothing is counted against a day away.
function Spark.today(saved: any, day: number): Save
	local s = Spark.fresh() :: any
	if type(saved) == "table" then
		for k in s do
			if type(saved[k]) == "number" then
				s[k] = saved[k]
			end
		end
	end
	if s.day ~= day then
		if s.tries > 0 then
			s.lastDay, s.lastBest = s.day, s.best
		end
		s.day, s.tries, s.best = day, 0, 0
	end
	return s :: Save
end

-- What the player did in yesterday's court, or nil if they were not there.
function Spark.yesterday(s: Save): Yesterday?
	return if s.lastDay == s.day - 1 then { day = s.lastDay, best = s.lastBest } else nil
end

export type Verdict = { counted: boolean, triesLeft: number, newBest: boolean, solved: boolean }
-- Counts a throw. After the third the court stays open, but only for practice.
function Spark.record(s: Save, court: Court, count: number): Verdict
	if s.tries >= Spark.Tries then
		return { counted = false, triesLeft = 0, newBest = false, solved = false }
	end
	if s.tries == 0 then
		s.courts += 1
	end
	s.tries += 1
	local newBest = count > s.best
	local solved = newBest and count >= court.best.count
	if solved then
		s.solved += 1
	end
	s.best = math.max(s.best, count)
	return { counted = true, triesLeft = Spark.Tries - s.tries, newBest = newBest and s.tries > 1, solved = solved }
end

return Spark
