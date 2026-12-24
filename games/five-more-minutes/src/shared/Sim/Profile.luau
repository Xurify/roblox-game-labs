--!strict
-- What stays between the rounds: the things at home, the best mark, and who lives under the bed.
local Profile = {}

export type Data = {
	v: number,
	things: { [string]: number }, -- how many of each
	best: number, -- longest alarm you woke from with something in your hands, in seconds
	nights: number,
	guest: boolean, -- one of them lives under your bed
	set: number, -- where the hand of the clock was
}
export type Result = {
	alarm: number,
	kind: string?, -- what came home
	count: number, -- 1, or 2 while one of them lives under your bed
	have: number, -- how many of it now
	fresh: boolean, -- the first of its kind
	best: number,
	record: boolean,
	guest: string?, -- "came" or "left"
	left: number?, -- seconds the alarm still had when you were tucked in
}

function Profile.new(): Data
	return { v = 1, things = {}, best = 0, nights = 0, guest = false, set = 30 }
end

-- anything a store may give back becomes a whole profile
function Profile.read(raw: any, Config: any, Things: any): Data
	local p = Profile.new()
	if type(raw) ~= "table" then
		return p
	end
	if type(raw.things) == "table" then
		for id, n in raw.things do
			if Things.by[id] and type(n) == "number" and n >= 1 then
				p.things[id] = math.min(math.floor(n), 999)
			end
		end
	end
	if type(raw.best) == "number" and raw.best > 0 then
		p.best = Config.alarm(raw.best) or 0
	end
	p.nights = if type(raw.nights) == "number" and raw.nights > 0 then math.floor(raw.nights) else 0
	p.guest = raw.guest == true
	p.set = Config.alarm(raw.set) or 30
	return p
end

-- two servers wrote at once: nothing at home is lost
function Profile.merge(into: Data, other: Data)
	for id, n in other.things do
		into.things[id] = math.max(into.things[id] or 0, n)
	end
	into.best = math.max(into.best, other.best)
	into.nights = math.max(into.nights, other.nights)
end

-- One dream is over for you. Changes the profile and says what is new.
function Profile.wake(p: Data, alarm: number, kind: string?, guest: boolean, light: string, left: number?): Result
	p.nights += 1
	p.set = alarm
	local r: Result = {
		alarm = alarm,
		kind = kind,
		count = 0,
		have = 0,
		fresh = false,
		best = p.best,
		record = false,
		guest = nil,
		left = left,
	}
	if kind then
		r.count = if p.guest then 2 else 1
		r.fresh = not p.things[kind]
		p.things[kind] = (p.things[kind] or 0) + r.count
		r.have = p.things[kind]
		if alarm > p.best then
			p.best = alarm
			r.record = true
		end
		r.best = p.best
		if kind == light and p.guest then
			p.guest = false
			r.guest = "left"
		end
	end
	if guest and not p.guest then
		p.guest = true
		r.guest = "came"
	end
	return r
end

function Profile.kinds(p: Data): number
	local n = 0
	for _ in p.things do
		n += 1
	end
	return n
end

return Profile
