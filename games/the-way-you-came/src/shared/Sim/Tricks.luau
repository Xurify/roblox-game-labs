--!strict
--[[ The puzzles of nights 4 to 10, as plain rules. No Roblox in here: positions and times come in. The server keeps one state
for everybody who is in the room and sends it whenever `version` grows; the client draws it with the same functions.

Tricks.new(loop, level, random, t) -> State        level = the trip, for the "One more" twist. random() = 0 to 1
Tricks.step(s, loop, t, people, dolls) -> { Event }     often. people = { { id, x, z, dancing } }, dolls = { { x, z } }
    event.what: "back" (id was seen: to the start), "yes", "no" (for the ears)
Tricks.right(s) -> number?      the way out, if it is the same for everybody
Tricks.open(s) -> boolean       may the ways out be used yet
Tricks.wrong(s, loop, random, t)      somebody took a wrong one
Tricks.train(s, t) -> number, boolean          how far the train is, 0 to 1; is it standing at the station
Tricks.guide(s, t) -> x, z, yaw, go, looking         the doll that knows the way (looking: 0 no, 1 turning, 2 it sees you)
Tricks.puppet(s, t) -> x, z, yaw, go, dancing, step         the you in front of you
]]
local Contract = require("../Contract")

local Tricks = {}
Tricks.Ride, Tricks.Stay, Tricks.Return = 4.5, 3.5, 3
Tricks.Pace = 9 -- of the guide
Tricks.Reach = 3

type Spot = { x: number, z: number }
export type State = {
	kind: string,
	version: number,
	level: number,
	right: number?,
	open: boolean,
	began: number,
	-- train
	pedals: { Spot }?,
	pressed: { number }?,
	leaves: number?,
	riders: { number }?,
	station: Spot?,
	far: number?, -- z of the other station
	-- kids
	stools: { Spot }?,
	kid: number?,
	odd: number?, -- changes with every wrong one: what is different about the others
	wait: number?,
	-- walls
	plate: Spot?,
	-- follow
	path: { Spot }?,
	-- swap
	marks: { Spot }?,
	order: { number }?,
	dances: { boolean }?,
	steps: { [string]: number }?,
	openAt: number?,
}
export type Event = { what: string, id: number? }
export type Body = { id: number, x: number, z: number, dancing: boolean }
type Loop = Contract.Loop

local function near(a: Spot, b: Spot, r: number): boolean
	return (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 < r * r
end
local function pick(n: number, random: () -> number, not_: number?): number
	if not_ and n > 1 then
		return (not_ - 1 + 1 + math.floor(random() * (n - 1)) % (n - 1)) % n + 1
	end
	return 1 + math.floor(random() * n) % n
end

-- ------------------------------------------------------------------ the sheets of night 8: rows with two gaps each
Tricks.Gap = 4 -- half a gap
function Tricks.rows(loop: Loop): { { z: number, gaps: { number } } }
	local mid = (loop.x0 + loop.x1) / 2
	return {
		{ z = loop.z1 - 16, gaps = { mid - 20, mid + 9 } },
		{ z = loop.z1 - 29, gaps = { mid - 7, mid + 25 } },
		{ z = loop.z1 - 42, gaps = { mid - 24, mid + 6 } },
	}
end
function Tricks.sees(loop: Loop, a: Spot, b: Spot): boolean
	for _, r in Tricks.rows(loop) do
		if (a.z - r.z) * (b.z - r.z) < 0 then
			local x = a.x + (b.x - a.x) * (r.z - a.z) / (b.z - a.z)
			local through = false
			for _, g in r.gaps do
				through = through or math.abs(x - g) < Tricks.Gap
			end
			if not through then
				return false
			end
		end
	end
	return true
end
local function lay(s: State, loop: Loop, random: () -> number)
	local list: { Spot } = { { x = loop.x, z = loop.z1 - 12 } }
	for _, r in Tricks.rows(loop) do
		local g = r.gaps[pick(#r.gaps, random)]
		table.insert(list, { x = g, z = r.z + 4 })
		table.insert(list, { x = g, z = r.z - 4 })
	end
	local e = loop.exits[s.right :: number]
	table.insert(list, { x = e.x, z = e.z + 6 })
	table.insert(list, { x = e.x, z = e.z - 5 })
	s.path = list
end

function Tricks.new(loop: Loop, level: number, random: () -> number, t: number): State
	local s: State = { kind = loop.kind, version = 1, level = level, open = true, began = t }
	local mid = (loop.x0 + loop.x1) / 2
	if s.kind == "train" then
		s.station = { x = loop.exits[1].x, z = loop.z0 + 37 }
		s.far = loop.z0 + 15 -- the engine is 11 long
		s.pedals = { { x = loop.x1 - 9, z = loop.z0 + 38 } }
		if level > 1 then
			table.insert(s.pedals :: any, { x = loop.x1 - 9, z = loop.z1 - 8 })
		end
		s.pressed = {}
		for i = 1, #(s.pedals :: any) do
			(s.pressed :: any)[i] = -99
		end
		s.right = 1
	elseif s.kind == "kids" then
		local n = math.min(4, 1 + level)
		s.stools = {}
		for i = 1, n do
			(s.stools :: any)[i] = { x = mid + (i - (n + 1) / 2) * (if n < 4 then 13 else 11), z = loop.z0 + 9 }
		end
		s.kid = pick(n, random)
		s.odd, s.wait = 0, t + 1
		s.right, s.open = 1, false
	elseif s.kind == "walls" then
		s.plate = { x = loop.x0 + 5, z = loop.z0 + 7 }
		s.right, s.open = 1, false
	elseif s.kind == "dark" then
		s.right = pick(#loop.exits, random)
	elseif s.kind == "follow" then
		s.right = pick(#loop.exits, random)
		s.began = t + 3
		lay(s, loop, random)
	elseif s.kind == "swap" then
		s.right = pick(2, random)
		s.open = false
		s.marks, s.order, s.dances, s.steps = {}, {}, {}, {}
		for i = 0, 5 do
			(s.marks :: any)[i + 1] = { x = mid + (i % 3 - 1) * 13, z = loop.z0 + 12 + (i // 3) * 13 }
		end
		local last: number? = nil
		for i = 1, math.min(7, 3 + level) do
			last = pick(6, random, last);
			(s.order :: any)[i] = last;
			(s.dances :: any)[i] = i % 2 == 0
		end
		s.began = t + 3
	end
	return s
end

function Tricks.right(s: State): number?
	return s.right
end
function Tricks.open(s: State): boolean
	return s.open or s.kind == "walls" -- its bars stand on the way, not in the door
end
function Tricks.wrong(s: State, loop: Loop, random: () -> number, t: number)
	if s.kind == "dark" or s.kind == "follow" then
		s.right = pick(#loop.exits, random, s.right)
		if s.kind == "follow" then
			s.began = t + 3
			lay(s, loop, random)
		end
	elseif s.kind == "swap" then
		s.right = pick(2, random)
		s.open, s.openAt, s.steps, s.began = false, nil, {}, t + 3
	end
	s.version += 1
end

function Tricks.train(s: State, t: number): (number, boolean)
	local a = if s.leaves then t - s.leaves else 99
	if a < 0 then
		return 0, true
	elseif a < Tricks.Ride then
		local k = a / Tricks.Ride
		return k, false
	elseif a < Tricks.Ride + Tricks.Stay then
		return 1, false
	elseif a < Tricks.Ride + Tricks.Stay + Tricks.Return then
		return 1 - (a - Tricks.Ride - Tricks.Stay) / Tricks.Return, false
	end
	return 0, true
end

-- It walks for 3.2 s, then looks round for 2: the first 0.8 of that it is only turning. All the way in less than 15 s: your
-- own doll comes after you
local WALK, LOOK = 3.2, 2
function Tricks.guide(s: State, t: number): (number, number, number, number, number)
	local path = s.path :: { Spot }
	local long = 0
	for i = 2, #path do
		long += math.sqrt((path[i].x - path[i - 1].x) ^ 2 + (path[i].z - path[i - 1].z) ^ 2)
	end
	local walk = long / Tricks.Pace
	local look = math.max(1.6, LOOK)
	local pause = math.max(2.2, WALK - (s.level - 1) * 0.6)
	local whole = walk + math.floor(walk / pause) * look + 4 -- 4 s behind the door, then it comes in again
	local a = math.max(0, t - s.began) % whole
	local turns = math.floor(a / (pause + look))
	local rest = a - turns * (pause + look)
	local looking = 0
	if turns >= math.floor(walk / pause) then
		rest = a - math.floor(walk / pause) * (pause + look)
		turns = math.floor(walk / pause)
	elseif rest > pause then
		looking = if rest - pause < 0.8 then 1 else 2
		rest = pause
	end
	local far = math.min(long, (turns * pause + rest) * Tricks.Pace)
	local x, z, yaw = path[1].x, path[1].z, 0
	for i = 2, #path do
		local p, q = path[i - 1], path[i]
		local d = math.sqrt((q.x - p.x) ^ 2 + (q.z - p.z) ^ 2)
		yaw = math.atan2(-(q.x - p.x), -(q.z - p.z))
		if far <= d or i == #path then
			local k = math.min(1, far / d)
			x, z = p.x + (q.x - p.x) * k, p.z + (q.z - p.z) * k
			break
		end
		far -= d
	end
	return x, z, if looking > 0 then math.pi else yaw, if looking > 0 or t < s.began then 0 else 1, looking
end

local MOVE, HOLD, DANCE = 1.7, 0.9, 2.4
function Tricks.puppet(s: State, t: number): (number, number, number, number, boolean, number)
	local marks, order, dances = s.marks :: { Spot }, s.order :: { number }, s.dances :: { boolean }
	local a = math.max(0, t - s.began)
	local whole = 0
	for i = 1, #order do
		whole += MOVE + (if dances[i] then DANCE else HOLD)
	end
	a %= whole + 1.5
	local from = marks[order[#order]]
	for i, m in order do
		local to = marks[m]
		local stay = if dances[i] then DANCE else HOLD
		local yaw = math.atan2(-(to.x - from.x), -(to.z - from.z))
		if a < MOVE then
			local k = a / MOVE
			return from.x + (to.x - from.x) * k, from.z + (to.z - from.z) * k, yaw, 1, false, i
		elseif a < MOVE + stay then
			return to.x, to.z, yaw, 0, dances[i], i
		end
		a -= MOVE + stay
		from = to
	end
	return from.x, from.z, 0, 0, false, #order
end

local seen: { [State]: { [number]: Spot } } = setmetatable({}, { __mode = "k" }) :: any

function Tricks.step(s: State, loop: Loop, t: number, people: { Body }, dolls: { Spot }): { Event }
	local out: { Event } = {}
	local function stands(at: Spot, r: number): boolean
		for _, p in people do
			if near(p, at, r) then
				return true
			end
		end
		for _, d in dolls do
			if near(d, at, r) then
				return true
			end
		end
		return false
	end
	if s.kind == "train" then
		local pressed = s.pressed :: { number }
		local _, home = Tricks.train(s, t)
		local all = true
		for i, p in s.pedals :: { Spot } do
			if stands(p, Tricks.Reach) then
				if t - pressed[i] > 1 then
					s.version += 1
				end
				pressed[i] = t
			end
			all = all and t - pressed[i] < (if #pressed > 1 then 9 else 0.5)
		end
		if all and home and (not s.leaves or t > s.leaves) then
			s.leaves, s.riders = t + 1, nil
			for i in pressed do
				pressed[i] = t - 20 -- once
			end
			s.version += 1
		end
		if s.leaves and t >= s.leaves and not s.riders then
			s.riders = {}
			for _, p in people do
				if near(p, s.station :: Spot, 5) then
					table.insert(s.riders :: any, p.id)
				end
			end
			s.version += 1
		end
	elseif s.kind == "kids" and not s.open and t > (s.wait :: number) then
		for i, at in s.stools :: { Spot } do
			for _, p in people do
				if near(p, at, 3.6) and not s.open and t > (s.wait :: number) then
					if i == s.kid then
						s.open = true
						table.insert(out, { what = "yes" })
					else
						-- that was not the one: they change places
						s.kid = (s.kid :: number + (s.odd :: number) % (#(s.stools :: any) - 1)) % #(s.stools :: any)
							+ 1
						s.odd = s.odd :: number + 1
						s.wait = t + 3
						table.insert(out, { what = "no", id = p.id })
					end
					s.version += 1
				end
			end
		end
	elseif s.kind == "walls" then
		local on = stands(s.plate :: Spot, 3.4)
		if on ~= s.open then
			s.open = on
			s.version += 1
		end
	elseif s.kind == "follow" then
		local x, z, _, _, looking = Tricks.guide(s, t)
		local was = seen[s] or {}
		seen[s] = was
		for _, p in people do
			if looking < 2 then
				was[p.id] = { x = p.x, z = p.z }
			elseif was[p.id] then
				-- it looks back the way it came, and only sees what moves
				local moved = not near(p, was[p.id], 1.4)
				if moved and p.z > z and p.z < loop.z1 and Tricks.sees(loop, { x = x, z = z }, p) then
					was[p.id] = nil :: any
					table.insert(out, { what = "back", id = p.id })
				end
			end
		end
	elseif s.kind == "swap" and not s.open then
		local steps, order = s.steps :: { [string]: number }, s.order :: { number }
		local all = #people > 0
		for _, p in people do
			local key = tostring(p.id)
			local n = steps[key] or 0
			for i, at in s.marks :: { Spot } do
				if near(p, at, 2.8) and n < #order then
					if i == order[n + 1] then
						if not (s.dances :: any)[n + 1] or p.dancing then
							n += 1
							table.insert(out, { what = "yes", id = p.id })
						end
					elseif i ~= order[math.max(1, n)] and n > 0 then
						n = if i == order[1] then 1 else 0
						table.insert(out, { what = "no", id = p.id })
					end
				end
			end
			if n ~= (steps[key] or 0) then
				steps[key] = n
				s.version += 1
			end
			all = all and n >= #order
		end
		if all then
			s.open, s.openAt = true, t
			s.version += 1
		end
	end
	return out
end

return Tricks
