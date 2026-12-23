--!strict
--[[ Profile: what stays when you leave. Coins, how many people you brought home, who they were, what your bus has.
No Roblox globals. Everything a loaded save says is checked, so an old or broken one never stops the game. ]]
local Rng = require("./Rng")

local Profile = {}

export type Guest = { kind: string, seed: number, version: number }
export type Data = {
	v: number,
	coins: number,
	night: number, -- the next one, counts up
	best: number, -- most people home in one night
	home: number, -- all people ever
	kinds: { [string]: { number } }, -- how many of each version came home: { 4, 1, 0 }
	parts: { [string]: boolean },
	paint: string,
	stops: { [string]: number }, -- how often you were there
	waiting: Guest?, -- put off by mistake, stands at the first stop of the next night
}

-- ---------------------------------------------------------------- who rides
Profile.KINDS = { "moth", "hare", "lantern", "matchbox", "paper", "snowman" }
Profile.ODDS = { 1, 12, 60 } -- version 2 is 1 in 12, version 3 is 1 in 60
Profile.REGULAR = 3

-- beside: the others at the same bench. They all look different, on the bus two may be alike
function Profile.guest(rng: any, beside: { Guest }?): Guest
	local version = if rng:chance(1 / Profile.ODDS[3]) then 3 elseif rng:chance(1 / Profile.ODDS[2]) then 2 else 1
	local free = {}
	for _, kind in Profile.KINDS do
		local taken = false
		for _, g in beside or {} do
			taken = taken or g.kind == kind
		end
		if not taken then
			table.insert(free, kind)
		end
	end
	return { kind = rng:pick(free), seed = rng:int(1, 99999), version = version }
end

function Profile.count(data: Data, kind: string): number
	local n = 0
	for _, k in data.kinds[kind] or {} do
		n += k
	end
	return n
end

function Profile.regulars(data: Data): { string }
	local list = {}
	for _, kind in Profile.KINDS do
		if Profile.count(data, kind) >= Profile.REGULAR then
			table.insert(list, kind)
		end
	end
	return list
end

-- ---------------------------------------------------------------- the bus
export type Part = { id: string, price: number, paint: boolean? }
Profile.PARTS = {
	{ id = "stove", price = 60 },
	{ id = "red", price = 110, paint = true },
	{ id = "radio", price = 180 },
	{ id = "lights", price = 300 },
	{ id = "green", price = 420, paint = true },
	{ id = "flags", price = 600 },
	{ id = "plants", price = 850 },
	{ id = "plum", price = 1200, paint = true },
	{ id = "curtains", price = 2000 },
	{ id = "gold", price = 4500, paint = true },
} :: { Part }

function Profile.part(id: any): Part?
	for _, p in Profile.PARTS do
		if p.id == id then
			return p
		end
	end
	return nil
end

-- what is for sale now: the next two you do not have
function Profile.sale(data: Data): { Part }
	local list = {}
	for _, p in Profile.PARTS do
		if not data.parts[p.id] and #list < 2 then
			table.insert(list, p)
		end
	end
	return list
end

function Profile.buy(data: Data, id: any): boolean
	local p = Profile.part(id)
	if not p then
		return false
	end
	if not data.parts[p.id] then
		if data.coins < p.price then
			return false
		end
		data.coins -= p.price
		data.parts[p.id] = true
	end
	if p.paint then
		data.paint = p.id
	end
	return true
end

-- ---------------------------------------------------------------- the line map
-- stop n is open when you have brought so many people home
Profile.OPEN = { 0, 0, 3, 8, 16, 28, 45, 70, 100, 140, 190, 250, 330, 430, 560, 720, 920, 1180, 1500, 1900 }

function Profile.open(data: Data): number
	local n = 0
	for i, need in Profile.OPEN do
		if data.home >= need then
			n = i
		end
	end
	return n
end

export type Known = { id: string, number: number, leg: string }

-- The stops of one night, in order. ready = the stops that are built. A new one always comes early.
function Profile.line(data: Data, ready: { Known }, seed: number, length: number): { Known }
	local rng = Rng.new(seed + 77)
	local all = table.clone(ready)
	table.sort(all, function(a: Known, b: Known)
		return a.number < b.number
	end)
	local list: { Known } = {}
	if #all == 0 then
		return list
	end
	if data.night == 1 then
		list[1] = all[1]
		list[2] = all[math.min(2, #all)]
	end
	local open = Profile.open(data)
	local pool = {}
	for _, s in all do
		if s.number <= math.max(open, 2) then
			table.insert(pool, s)
		end
	end
	if #pool == 0 then
		pool = { all[1] }
	end
	for _, s in pool do
		if data.night > 1 and not data.stops[s.id] and #list < 2 then
			table.insert(list, s)
		end
	end
	local bag: { Known } = {}
	while #list < length do
		if #bag == 0 then
			bag = rng:shuffle(table.clone(pool))
		end
		local s = table.remove(bag) :: Known
		if #pool > 1 and list[#list] == s then
			table.insert(bag, 1, s)
			if #bag == 1 then
				table.clear(bag)
			end
		else
			table.insert(list, s)
		end
	end
	return list
end

-- how hard a stop is: nothing the first time, more with every visit and later in the night
function Profile.hard(data: Data, id: string, index: number): number
	local been = data.stops[id] or 0
	return if been == 0 then 0 else math.clamp(0.1 + been * 0.05 + (index - 1) * 0.12, 0, 1)
end

-- ---------------------------------------------------------------- a night is over
export type Home = { kind: string, version: number, pay: number }
export type End = {
	won: boolean,
	people: number,
	coins: number,
	best: number, -- the best before this night
	isBest: boolean,
	mark: number, -- the next one to reach
	regular: { string }, -- new ones
	opened: number, -- new stops on the map
}

function Profile.finish(data: Data, won: boolean, riders: { Home }, waiting: Guest?): End
	local before = Profile.regulars(data)
	local open = Profile.open(data)
	local best = data.best
	local out: End = {
		won = won,
		people = 0,
		coins = 0,
		best = best,
		isBest = false,
		mark = 0,
		regular = {},
		opened = 0,
	}
	if won then
		for _, r in riders do
			out.people += 1
			out.coins += r.pay
			local k = data.kinds[r.kind] or { 0, 0, 0 }
			k[r.version] = (k[r.version] or 0) + 1
			data.kinds[r.kind] = k
		end
		data.coins += out.coins
		data.home += out.people
		data.night += 1
		out.isBest = out.people > best
		data.best = math.max(best, out.people)
		data.waiting = waiting
	end
	out.mark = data.best + 1
	for _, kind in Profile.regulars(data) do
		if not table.find(before, kind) then
			table.insert(out.regular, kind)
		end
	end
	out.opened = Profile.open(data) - open
	return out
end

-- ---------------------------------------------------------------- saves
function Profile.new(): Data
	return {
		v = 1,
		coins = 0,
		night = 1,
		best = 0,
		home = 0,
		kinds = {},
		parts = {},
		paint = "",
		stops = {},
		waiting = nil,
	}
end

local function whole(v: any, least: number): number
	return if type(v) == "number" and v == v and v >= least and v < 1e9 then math.floor(v) else least
end

function Profile.read(raw: any): Data
	local d = Profile.new()
	if type(raw) ~= "table" then
		return d
	end
	d.coins = whole(raw.coins, 0)
	d.night = whole(raw.night, 1)
	d.best = whole(raw.best, 0)
	d.home = whole(raw.home, 0)
	if type(raw.kinds) == "table" then
		for _, kind in Profile.KINDS do
			local k = raw.kinds[kind]
			if type(k) == "table" then
				d.kinds[kind] = { whole(k[1], 0), whole(k[2], 0), whole(k[3], 0) }
			end
		end
	end
	if type(raw.parts) == "table" then
		for _, p in Profile.PARTS do
			if raw.parts[p.id] == true then
				d.parts[p.id] = true
			end
		end
	end
	if type(raw.paint) == "string" and d.parts[raw.paint] then
		d.paint = raw.paint
	end
	if type(raw.stops) == "table" then
		for id, n in raw.stops do
			if type(id) == "string" and #id < 24 then
				d.stops[id] = whole(n, 0)
			end
		end
	end
	local w = raw.waiting
	if type(w) == "table" and table.find(Profile.KINDS, w.kind) then
		d.waiting = { kind = w.kind, seed = whole(w.seed, 1), version = math.clamp(whole(w.version, 1), 1, 3) }
	end
	return d
end

return Profile
