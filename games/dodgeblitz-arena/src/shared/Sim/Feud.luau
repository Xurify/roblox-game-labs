--!strict
-- Call them out: who got you, the running score with one rival, your winning run and an honest headline.
-- Pure: the server feeds it knockouts and round results; nothing here knows about Roblox.

local Feud = {}

Feud.GOAL = 3
Feud.MARKS = { 2, 3, 5, 7, 10, 15, 20, 30, 50, 75, 100 }
Feud.RALLY_WINDOW = 2

export type Entry = {
	key: string,
	name: string,
	got: number, -- times they knocked you out
	gave: number, -- times you knocked them out
	left: number,
	right: number,
	behind: number,
	empty: number, -- of those, while you had no ball
	order: number, -- who struck first, to settle ties
}
export type Tally = { [string]: Entry }
export type Truth = { kind: string, key: string, name: string, n: number, back: number, note: string }
export type State = { key: string, name: string, me: number, them: number }
export type Run = { now: number, best: number, isBest: boolean, ended: number, next: number }

local function entry(t: Tally, key: string, name: string): Entry
	local e = t[key]
	if not e then
		local n = 0
		for _ in t do
			n += 1
		end
		e = { key = key, name = name, got = 0, gave = 0, left = 0, right = 0, behind = 0, empty = 0, order = n }
		t[key] = e
	end
	return e
end

-- Which side something at (dx, dz) is on for somebody looking along (lx, lz). Ahead means within 25 degrees.
function Feud.side(lx: number, lz: number, dx: number, dz: number): string
	local size = math.sqrt((lx * lx + lz * lz) * (dx * dx + dz * dz))
	if size < 1e-6 then
		return "ahead"
	end
	local ahead = (lx * dx + lz * dz) / size
	local right = (lx * dz - lz * dx) / size
	if ahead > math.cos(math.rad(25)) then
		return "ahead"
	elseif ahead < -0.5 then
		return "behind"
	end
	return if right > 0 then "right" else "left"
end

function Feud.gotMe(t: Tally, key: string, name: string, side: string, empty: boolean)
	local e = entry(t, key, name)
	e.got += 1
	if side == "left" then
		e.left += 1
	elseif side == "right" then
		e.right += 1
	elseif side == "behind" then
		e.behind += 1
	end
	if empty then
		e.empty += 1
	end
end

function Feud.gotThem(t: Tally, key: string, name: string)
	entry(t, key, name).gave += 1
end

local function times(n: number): string
	return if n == 1 then "ONCE" elseif n == 2 then "TWICE" else `{n} TIMES`
end
Feud.times = times

-- The part of the story you could not count while playing.
local function note(e: Entry): string
	local where, n = "", 0
	for _, s in { { "FROM BEHIND", e.behind }, { "FROM YOUR LEFT", e.left }, { "FROM YOUR RIGHT", e.right } } do
		if (s[2] :: number) > n then
			where, n = s[1] :: string, s[2] :: number
		end
	end
	if e.empty > n then
		where, n = "WITH YOUR HANDS EMPTY", e.empty
	end
	if n == 0 or n * 2 < e.got then
		return if e.gave > 0 then `YOU GOT THEM BACK {times(e.gave)}` else "ALL FROM RIGHT IN FRONT"
	elseif e.got == 1 then
		return where
	elseif n == e.got then
		return `{if n == 2 then "BOTH" else "ALL"} {where}`
	end
	return `{n} {where}`
end

-- Who got you most. Ties go to the one you paid back least, then to whoever struck first.
-- Nobody got you: the one you got most. Nothing happened: kind "none".
function Feud.truth(t: Tally, skip: string?): Truth
	local worst: Entry?, prey: Entry? = nil, nil
	for key, e in t do
		if key == skip then
			continue
		end
		if e.got > 0 then
			local w = worst
			if
				not w
				or e.got > w.got
				or (e.got == w.got and (e.gave < w.gave or (e.gave == w.gave and e.order < w.order)))
			then
				worst = e
			end
		end
		if e.gave > 0 then
			local p = prey
			if not p or e.gave > p.gave or (e.gave == p.gave and e.order < p.order) then
				prey = e
			end
		end
	end
	if worst then
		return {
			kind = "got",
			key = worst.key,
			name = worst.name,
			n = worst.got,
			back = worst.gave,
			note = note(worst),
		}
	elseif prey then
		return {
			kind = "gave",
			key = prey.key,
			name = prey.name,
			n = prey.gave,
			back = 0,
			note = "NOBODY GOT YOU",
		}
	end
	return { kind = "none", key = "", name = "", n = 0, back = 0, note = "" }
end

-- A round's point goes to whoever got the other more often; level means the match decides.
function Feud.point(e: Entry?, won: boolean): string
	local got, gave = if e then e.got else 0, if e then e.gave else 0
	if gave ~= got then
		return if gave > got then "me" else "them"
	end
	return if won then "me" else "them"
end

function Feud.new(key: string, name: string): State
	return { key = key, name = name, me = 0, them = 0 }
end

-- Adds a point and returns who has won the feud, if anybody has.
function Feud.score(s: State, who: string): string?
	if who == "me" then
		s.me += 1
	else
		s.them += 1
	end
	if s.me >= Feud.GOAL then
		return "me"
	elseif s.them >= Feud.GOAL then
		return "them"
	end
	return nil
end

function Feud.sanitize(raw: any): State?
	if type(raw) ~= "table" or type(raw.key) ~= "string" or type(raw.name) ~= "string" then
		return nil
	end
	if #raw.key == 0 or #raw.key > 40 or #raw.name == 0 or #raw.name > 40 then
		return nil
	end
	local function n(v: any): number
		return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, Feud.GOAL - 1) else 0
	end
	return { key = raw.key, name = raw.name, me = n(raw.me), them = n(raw.them) }
end

-- Rounds won in a row. `next` is always a mark that is still ahead.
function Feud.run(now: number, best: number, won: boolean): Run
	if not won then
		return { now = 0, best = best, isBest = false, ended = now, next = math.max(best + 1, 2) }
	end
	local n = now + 1
	local isBest = n > best
	local top = math.max(best, n)
	local nextMark = top + 1
	if isBest then
		for _, m in Feud.MARKS do
			if m > n then
				nextMark = m
				break
			end
		end
	end
	return { now = n, best = top, isBest = isBest and n > 1, ended = 0, next = nextMark }
end

-- Says what happened. "So close" is only for a margin of two or less.
function Feud.headline(mine: number, theirs: number, won: boolean, drawn: boolean): string
	local gap = math.abs(mine - theirs)
	if drawn then
		return "DEAD EVEN!"
	elseif won then
		if theirs == 0 then
			return "SHUTOUT!"
		elseif gap <= 2 then
			return "BY A WHISKER!"
		elseif gap >= 8 then
			return "TOTAL BLITZ!"
		end
		return "COURT'S YOURS!"
	end
	if gap <= 2 then
		return "SO CLOSE!"
	elseif gap >= 8 then
		return "FLATTENED!"
	end
	return "THEIR COURT!"
end

-- A catch thrown straight back keeps the rally alive.
function Feud.rally(count: number, caughtAt: number?, now: number): number
	if caughtAt and now - caughtAt <= Feud.RALLY_WINDOW then
		return math.max(count, 1) + 1
	end
	return 1
end

return Feud
