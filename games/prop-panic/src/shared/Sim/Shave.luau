--!strict
-- The closest shave: how near the Collector came while you stood there being a teapot.
-- Pure: distances in, story out. The server supplies the snapshots.

local Shave = {}

Shave.METRE = 0.28 -- one stud in metres
Shave.NEAR = 10 -- studs: he is walking past you
Shave.FAR = 15 -- studs: he has gone again
Shave.MARKS = { 3, 2, 1.5, 1.2, 1, 0.8, 0.6, 0.4 } -- metres

export type Close = { d: number, kind: string, shot: any }
export type Track = {
	inside: boolean,
	passes: number,
	pending: { [string]: Close }, -- this approach, not safe yet
	by: { [string]: Close }, -- closest per toy shape, he left without a clue
	caught: { why: string, kind: string, shot: any }?,
}

function Shave.new(): Track
	return { inside = false, passes = 0, pending = {}, by = {}, caught = nil }
end

local function commit(t: Track)
	if t.inside then
		t.inside = false
		t.passes += 1
	end
	for kind, c in t.pending do
		local old = t.by[kind]
		if not old or c.d < old.d then
			t.by[kind] = c
		end
	end
	t.pending = {}
end

-- One look. `hidden` means: disguised, holding still and not already spotted.
-- `seen` means nothing solid stands between him and the toy.
function Shave.step(t: Track, kind: string?, d: number, hidden: boolean, seen: () -> boolean, snap: () -> any)
	if d > Shave.FAR then
		commit(t)
		return
	end
	if kind == nil or not hidden or d > Shave.NEAR then
		return
	end
	local c = t.pending[kind]
	if c and d > c.d - 0.12 then
		return
	end
	if not seen() then
		return
	end
	t.inside = true
	t.pending[kind] = { d = d, kind = kind, shot = snap() }
end

-- He found you: this approach is not a close shave after all.
function Shave.hit(t: Track, kind: string, why: string, shot: any)
	t.inside = false
	t.pending = {}
	t.caught = { why = why, kind = kind, shot = shot }
end

-- Somebody opened the toy box: you are back in the game and the old story is over.
function Shave.freed(t: Track)
	t.caught = nil
end

-- The round is over; whoever is still hidden has got away with it.
function Shave.close(t: Track): Close?
	commit(t)
	local best: Close? = nil
	for _, c in t.by do
		if not best or c.d < best.d or (c.d == best.d and c.kind < best.kind) then
			best = c
		end
	end
	return best
end

function Shave.metres(studs: number): number
	return math.floor(studs * Shave.METRE * 10 + 0.5) / 10
end
function Shave.say(metres: number): string
	return string.format("%.1f m", metres)
end

-- The next mark to beat, or nil when he could not come any closer.
function Shave.nextMark(metres: number): number?
	for _, m in Shave.MARKS do
		if m < metres - 0.001 then
			return m
		end
	end
	return nil
end

-- Files a photo in the album. "first": the page was empty. "best": closer than the old one.
function Shave.record(photos: { [string]: any }, kind: string, metres: number, page: any): (string?, number?)
	local old = photos[kind]
	local before = type(old) == "table" and tonumber(old.d) or nil
	if before and metres >= before - 0.001 then
		return nil, before
	end
	page.d = metres
	photos[kind] = page
	return if before then "best" else "first", before
end

-- What to be next: an empty page first (not the shape just played), then the page easiest to beat.
function Shave.suggest(kinds: { string }, photos: { [string]: any }, last: string?, roll: number): (string?, number?)
	local empty: { string } = {}
	local easy: string? = nil
	local far = -1
	for _, k in kinds do
		if k ~= last then
			local page = photos[k]
			local d = type(page) == "table" and tonumber(page.d) or nil
			if not d then
				table.insert(empty, k)
			elseif d > far then
				easy, far = k, d
			end
		end
	end
	if #empty > 0 then
		return empty[1 + math.floor(roll * #empty) % #empty], nil
	end
	if easy then
		return easy, far
	end
	return last, nil
end

local TIMES = { "once", "twice" }
local function times(n: number): string
	return TIMES[n] or string.format("%d times", n)
end
Shave.times = times

-- The handwriting under the photo.
function Shave.caption(passes: number, metres: number?, boos: number?): string
	if metres and boos and boos > 0 then
		return string.format("%s from his nose. Then you said boo.", Shave.say(metres))
	end
	if metres == nil then
		return "He never came near you."
	end
	return string.format("He walked past you %s. Closest: %s", times(math.max(1, passes)), Shave.say(metres))
end

-- For the Collector: the toy he walked past most. Ties go to the closer one.
function Shave.mostPassed(list: { { name: string, kind: string, passes: number, d: number } }): number?
	local pick: number? = nil
	for i, e in list do
		if e.passes > 0 then
			local b = if pick then list[pick] else nil
			if not b or e.passes > b.passes or (e.passes == b.passes and e.d < b.d) then
				pick = i
			end
		end
	end
	return pick
end

-- Why he looked twice. Every reason is something the player can do differently.
export type Clue = {
	sneezed: boolean,
	key: boolean,
	giggled: boolean,
	moved: boolean,
	heartbeat: boolean,
	home: string?, -- the room this toy belongs in, when it stood in another one
	toys: string, -- "teapots"
	human: string?, -- a player's name when the Collector is one
}
function Shave.why(c: Clue): string
	if c.sneezed then
		return "You sneezed."
	elseif c.key then
		return "He heard the key turning."
	elseif c.giggled then
		return "You giggled."
	elseif c.moved then
		return "You moved."
	elseif c.home then
		return string.format("Wrong shelf: %s live in the %s.", c.toys, c.home)
	elseif c.heartbeat then
		return "He heard your heartbeat."
	elseif c.human then
		return string.format("%s has sharp eyes.", c.human)
	end
	return "He knew what stood there yesterday."
end

return Shave
