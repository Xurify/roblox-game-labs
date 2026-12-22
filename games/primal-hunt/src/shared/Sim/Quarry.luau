--!strict
-- The one that got away. A beast that beats you earns a name from the wounds you gave it, keeps them, and
-- waits in the forest until you bring it down. Pure rules: MatchHost feeds in what really happened.

export type Open = {
	Name: string,
	Species: string,
	Mutation: string?,
	Stage: number,
	Scars: { [string]: number }, -- zone -> share of your damage, 0..1
	Worst: string?, -- the zone that stays open: hits there hurt more
	Spot: number, -- which spawn it was last seen at
	Hunts: number,
	Beast: number, -- times it beat the lodge
	Lodge: number,
	Closest: number, -- least health it ever walked away with, 0..1
	LastAt: number,
}

export type Closed = {
	Name: string,
	Species: string,
	Mutation: string?,
	Stage: number,
	Scars: { [string]: number },
	Hunts: number,
	KillSeconds: number,
	At: number,
}

export type File = {
	Open: { Open },
	Closed: { Closed },
	Taken: { [string]: boolean }, -- names already used, so none ever comes back
	BestKill: { [string]: number }, -- species -> fastest kill in seconds
	Self: { Name: string, Escapes: number, Best: number, Species: string }?,
	SelfBest: number,
	SeenAt: number,
}

-- What happened, as the server measured it.
export type Info = {
	side: string,
	won: boolean, -- for this player's side
	species: string,
	mutation: string?,
	stage: number,
	hpLeft: number, -- 0..1
	hits: { [string]: number }, -- this player's damage by zone
	packHits: { [string]: number }, -- everybody's
	plate: number, -- this player's damage that went into armour
	flesh: number,
	pack: number, -- all damage dealt by the pack
	duration: number,
	now: number,
	spot: number,
	name: string?, -- the named beast this hunt was for
	called: string?, -- a name another hunter in this hunt already gave it
	seed: number,
}

export type Report = {
	side: string,
	won: boolean,
	name: string,
	isNew: boolean,
	truth: string,
	detail: string,
	scars: { [string]: number },
	worst: string?,
	number: string, -- the big figure, ready to read
	label: string,
	best: boolean, -- stamp it
	next: string, -- the next mark, one line
	hunts: number,
	beast: number,
	lodge: number,
	species: string,
	mutation: string?,
	stage: number,
}

local Quarry = {}

Quarry.Zones = { "snout", "leftShoulder", "rightShoulder", "leftFlank", "rightFlank", "tail" }
Quarry.Words = {
	snout = "snout",
	leftShoulder = "left shoulder",
	rightShoulder = "right shoulder",
	leftFlank = "left flank",
	rightFlank = "right flank",
	tail = "tail",
}
Quarry.MaxOpen = 4
Quarry.MaxClosed = 6
Quarry.ScarBonus = 1.35 -- damage into the open wound of a named beast

local NAMES: { [string]: { string } } = {
	snout = { "Split-Ear", "One-Eye", "Broken-Fang", "Scar-Snout", "Half-Jaw" },
	shoulder = { "Red-Shoulder", "Lame-Shoulder", "Iron-Collar", "Burnt-Mane", "Old Crook-Back" },
	flank = { "Ripped-Side", "Bare-Rib", "Open-Flank", "Old Rib-Shower", "Patch-Hide" },
	tail = { "Half-Tail", "Drag-Foot", "Stub-Tail", "Old Limper", "Crooked-Tail" },
	none = { "Clean-Hide", "Not-A-Scratch", "Quiet-Foot", "Old Laughing-Jaw" },
}
local HEAT: { [string]: string } =
	{ Volcanic = "Ember", Glacial = "Frost", Stormborn = "Storm", VoidTouched = "Hollow", Prismatic = "Glass" }
local PART: { [string]: string } = { snout = "Jaw", shoulder = "Back", flank = "Side", tail = "Tail", none = "Eye" }
local FRONT = { "Old ", "Grey ", "Long ", "Black ", "Mad " }

local function family(zone: string?): string
	if zone == nil then
		return "none"
	elseif zone == "leftShoulder" or zone == "rightShoulder" then
		return "shoulder"
	elseif zone == "leftFlank" or zone == "rightFlank" then
		return "flank"
	end
	return zone
end

function Quarry.new(): File
	return {
		Open = {},
		Closed = {},
		Taken = {},
		BestKill = {},
		Self = nil,
		SelfBest = 0,
		SeenAt = 0,
	}
end

-- Older saves have no file, or half of one.
function Quarry.mend(q: any): File
	local fresh = Quarry.new()
	if type(q) ~= "table" then
		return fresh
	end
	for k, v in fresh :: any do
		if type(q[k]) ~= type(v) then
			q[k] = v
		end
	end
	return q
end

-- Which part of the beast a shot lands on, from where the shooter stands. face is a flat direction.
function Quarry.zone(
	face: { x: number, z: number },
	beast: { x: number, z: number },
	from: { x: number, z: number }
): string
	local dx, dz = from.x - beast.x, from.z - beast.z
	local ahead = dx * face.x + dz * face.z
	local right = dz * face.x - dx * face.z
	local a = math.deg(math.atan2(right, ahead))
	local off = math.abs(a)
	if off < 35 then
		return "snout"
	elseif off < 80 then
		return if a > 0 then "rightShoulder" else "leftShoulder"
	elseif off < 140 then
		return if a > 0 then "rightFlank" else "leftFlank"
	end
	return "tail"
end

-- Damage by zone -> shares that add up to 1.
function Quarry.shares(hits: { [string]: number }): { [string]: number }
	local total = 0
	for _, z in Quarry.Zones do
		total += math.max(0, hits[z] or 0)
	end
	local out: { [string]: number } = {}
	if total > 0 then
		for _, z in Quarry.Zones do
			local s = math.max(0, hits[z] or 0) / total
			if s >= 0.02 then
				out[z] = math.floor(s * 100 + 0.5) / 100
			end
		end
	end
	return out
end

function Quarry.worst(hits: { [string]: number }): string?
	local best: string?, most = nil, 0
	for _, z in Quarry.Zones do
		if (hits[z] or 0) > most then
			best, most = z, hits[z]
		end
	end
	return best
end

-- Same wounds and seed, same name. Never one this player has met before.
function Quarry.nameFor(seed: number, worst: string?, mutation: string?, taken: { [string]: boolean }): string
	local fam = family(worst)
	local pool: { string } = {}
	local heat: string? = mutation and HEAT[(string.gsub(mutation, "%W", ""))]
	if heat then
		table.insert(pool, "Old " .. heat .. "-" .. PART[fam])
		table.insert(pool, heat .. "-" .. PART[fam])
	end
	local names = NAMES[fam]
	local start = math.floor(math.abs(seed)) % #names
	for i = 0, #names - 1 do
		table.insert(pool, names[(start + i) % #names + 1])
	end
	for _, n in pool do
		if not taken[n] then
			return n
		end
	end
	for _, f in FRONT do
		for _, n in pool do
			local long = f .. string.gsub(n, "^Old ", "")
			if not taken[long] then
				return long
			end
		end
	end
	local k = 2
	local first: string = pool[1]
	while taken[first .. " the " .. k .. "th"] do
		k += 1
	end
	return first .. " the " .. k .. "th"
end

function Quarry.find(q: File, name: string?): Open?
	for _, o in q.Open do
		if o.Name == name then
			return o
		end
	end
	return nil
end

-- The beast the lodge talks about: the last one that beat you.
function Quarry.newest(q: File): Open?
	return q.Open[#q.Open]
end

local function clock(s: number): string
	s = math.floor(s + 0.5)
	return string.format("%d:%02d", s // 60, s % 60)
end
Quarry.clock = clock

local function percent(x: number): number
	return math.max(1, math.floor(x * 100 + 0.5))
end

local MARKS = { 75, 50, 40, 30, 20, 10, 5 }
-- The next health mark below what you managed.
function Quarry.nextMark(left: number): number?
	for _, m in MARKS do
		if m < left then
			return m
		end
	end
	return nil
end

local function sum(t: { [string]: number }): number
	local n = 0
	for _, v in t do
		n += v
	end
	return n
end

local function detail(info: Info): string
	local mine = sum(info.hits)
	if mine <= 0 then
		return if info.pack > 0 and info.hpLeft < 0.995
			then "You never hit it. The pack did the rest."
			else "Nobody laid a mark on it."
	end
	local all = info.plate + info.flesh
	if all > 0 and info.plate / all >= 0.55 then
		return string.format("%d%% of your damage went into its armour plates.", percent(info.plate / all))
	end
	local worst = Quarry.worst(info.hits)
	if worst and info.hits[worst] / mine >= 0.35 then
		return string.format("%d%% of your damage hit its %s.", percent(info.hits[worst] / mine), Quarry.Words[worst])
	end
	return string.format(
		"You dealt %d%% of the pack's damage.",
		math.min(100, percent(mine / math.max(info.pack, mine)))
	)
end

-- Turns one finished hunt into the three beats of the end screen, and writes the file.
function Quarry.report(q: File, info: Info): Report
	local mine = sum(info.hits) > 0
	local hits = if mine then info.hits else info.packHits
	local scars = Quarry.shares(hits)
	local worst = Quarry.worst(hits)
	local out: Report = {
		side = info.side,
		won = info.won,
		name = "",
		isNew = false,
		truth = "",
		detail = "",
		scars = scars,
		worst = worst,
		number = "",
		label = "",
		best = false,
		next = "",
		hunts = 1,
		beast = 0,
		lodge = 0,
		species = info.species,
		mutation = info.mutation,
		stage = info.stage,
	}

	if info.side == "monster" then
		local me = q.Self
		if me == nil then
			local name = info.called or Quarry.nameFor(info.seed, worst, info.mutation, q.Taken)
			me = { Name = name, Escapes = 0, Best = 0, Species = info.species }
			q.Taken[name] = true
			q.Self = me
			out.isNew = true
		end
		local self = me :: any
		out.name = self.Name
		if info.won then
			self.Escapes += 1
			out.truth = string.format("You walked away with %d%% left.", percent(info.hpLeft))
			out.number, out.label = tostring(self.Escapes), if self.Escapes == 1 then "escape" else "escapes in a row"
			out.best = q.SelfBest > 0 and self.Escapes > q.SelfBest
			q.SelfBest = math.max(q.SelfBest, self.Escapes)
			out.next = string.format("Next mark: %d in a row", self.Escapes + 1)
		else
			out.truth = string.format("Your head goes on their wall after %s.", clock(info.duration))
			out.number, out.label = tostring(self.Escapes), if self.Escapes == 1 then "escape" else "escapes"
			out.next = "Next mark: get away once"
			q.Self = nil
		end
		out.beast = self.Escapes
		local worstShare = worst and scars[worst]
		out.detail = if worst
				and worstShare
				and worstShare > 0
			then string.format("%d%% of their damage hit your %s.", percent(worstShare), Quarry.Words[worst])
			else "Nobody laid a mark on you."
		return out
	end

	local rec = Quarry.find(q, info.name)
	out.detail = detail(info)
	if info.won then
		local hunts = if rec then rec.Hunts + 1 else 1
		out.hunts = hunts
		out.truth = if hunts > 1
			then string.format("It took %d hunts. It is over.", hunts)
			else "Down on the first try."
		local before = q.BestKill[info.species]
		out.number, out.label = clock(info.duration), "to bring it down"
		out.best = before ~= nil and info.duration < before
		local best = math.min(before or math.huge, info.duration)
		q.BestKill[info.species] = best
		out.next = string.format("Next mark: under %s", clock(math.max(15, math.ceil(best / 15 - 1) * 15)))
		if rec then
			out.name = rec.Name
			out.beast, out.lodge = rec.Beast, rec.Lodge + 1
			for _, z in Quarry.Zones do
				local s = math.max(scars[z] or 0, rec.Scars[z] or 0)
				if s > 0 then
					out.scars[z] = s
				end
			end
			table.remove(q.Open, table.find(q.Open, rec) :: number)
			table.insert(q.Closed, {
				Name = rec.Name,
				Species = rec.Species,
				Mutation = rec.Mutation,
				Stage = info.stage,
				Scars = out.scars,
				Hunts = hunts,
				KillSeconds = info.duration,
				At = info.now,
			})
			while #q.Closed > Quarry.MaxClosed do
				table.remove(q.Closed, 1)
			end
		end
		return out
	end

	-- It got away.
	local left = percent(info.hpLeft)
	out.truth = if left <= 15
		then "It could barely stand."
		elseif left <= 40 then "It limped away bleeding."
		elseif left <= 75 then "You hurt it. It will remember."
		else "It hardly felt you."
	out.number, out.label = left .. "%", "left when it walked"
	if rec == nil then
		local called = info.called
		local name = if called and not q.Taken[called]
			then called
			else Quarry.nameFor(info.seed, worst, info.mutation, q.Taken)
		q.Taken[name] = true
		rec = {
			Name = name,
			Species = info.species,
			Mutation = info.mutation,
			Stage = info.stage,
			Scars = scars,
			Worst = worst,
			Spot = info.spot,
			Hunts = 0,
			Beast = 0,
			Lodge = 0,
			Closest = 1,
			LastAt = info.now,
		}
		out.isNew = true
		table.insert(q.Open, rec :: Open)
		while #q.Open > Quarry.MaxOpen do
			table.remove(q.Open, 1)
		end
	end
	local r = rec :: Open
	r.Hunts += 1
	r.Beast += 1
	r.LastAt = info.now
	r.Stage = info.stage
	out.best = r.Hunts > 1 and info.hpLeft < r.Closest
	r.Closest = math.min(r.Closest, info.hpLeft)
	if not out.isNew then
		-- old wounds stay, new ones join them; the weak point is wherever it is cut deepest
		for _, z in Quarry.Zones do
			local s = math.max(scars[z] or 0, (r.Scars[z] or 0) * 0.9)
			r.Scars[z] = if s >= 0.02 then math.floor(s * 100 + 0.5) / 100 else nil :: any
		end
		r.Worst = Quarry.worst(r.Scars)
	end
	local mark = Quarry.nextMark(percent(r.Closest))
	out.next = if mark then string.format("Next mark: leave it with %d%%", mark) else "Next mark: bring it down"
	out.name, out.hunts, out.beast, out.lodge = r.Name, r.Hunts, r.Beast, r.Lodge
	out.scars, out.worst = table.clone(r.Scars), r.Worst
	return out
end

-- Coming back: the newest open beast, once per visit, only if there is one.
function Quarry.comeback(q: File, now: number, away: number): Open?
	local o = Quarry.newest(q)
	if o == nil or now - q.SeenAt < away then
		return nil
	end
	q.SeenAt = now
	return o
end

return Quarry
