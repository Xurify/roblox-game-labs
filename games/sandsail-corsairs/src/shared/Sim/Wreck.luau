--!strict
-- The wreck of your last voyage: what stays out on the sand, who is standing on it, and the one
-- true line, number and next step every ending shows. Pure rules, no engine calls.
local Wreck = {}

export type Drop = {
	scrap: number,
	cores: number,
	rawGlass: number,
	relics: { any },
	xp: number,
}

export type Record = {
	cargo: Drop,
	value: number,
	sector: string,
	x: number, -- sector-local, like the Director's plan
	z: number,
	from: { x: number, z: number }, -- where that voyage began
	seconds: number,
	cause: string, -- "guns" | "storm"
	captain: string?,
	side: string, -- "left" | "right"
	sail: string,
}

export type Loop = { wreck: Record?, captains: { [string]: { them: number, you: number } } }

export type Next = { kind: string, value: number, away: number?, bearing: string?, sector: string }

-- The six captains of the harbour board. Every raider sails under one of them.
Wreck.CAPTAINS = { "Capt. Mire", "Saffron Jack", "Kesk the Tall", "Veyla", "Red Orrin", "Dune Sparrow" }
Wreck.CORE_VALUE = 60
Wreck.GLASS_VALUE = 25
Wreck.NEAR = 420 -- a return voyage starts this far to MaxAway from the wreck
Wreck.FAR = 900
Wreck.REACH = 95

function Wreck.captain(n: number): string
	return Wreck.CAPTAINS[(n - 1) % #Wreck.CAPTAINS + 1]
end

function Wreck.value(cargo: Drop): number
	local v = cargo.scrap + cargo.cores * Wreck.CORE_VALUE + cargo.rawGlass * Wreck.GLASS_VALUE
	for _, r in cargo.relics do
		v += r.value
	end
	return math.floor(v + 0.5)
end

local function copyCargo(cargo: Drop): Drop
	local relics = {}
	for _, r in cargo.relics do
		table.insert(relics, r)
	end
	return { scrap = cargo.scrap, cores = cargo.cores, rawGlass = cargo.rawGlass, relics = relics, xp = 0 }
end

-- What a lost voyage leaves behind; nil when the hold was empty.
function Wreck.record(cargo: Drop, fate: any): Record?
	local value = Wreck.value(cargo)
	if value <= 0 then
		return nil
	end
	return {
		cargo = copyCargo(cargo),
		value = value,
		sector = fate.sector,
		x = math.floor(fate.x),
		z = math.floor(fate.z),
		from = { x = math.floor(fate.from.x), z = math.floor(fate.from.z) },
		seconds = math.floor(fate.seconds),
		cause = fate.cause,
		captain = if fate.cause == "guns" then fate.captain else nil,
		side = if (fate.side or 1) < 0 then "left" else "right",
		sail = fate.sail or "sail_canvas",
	}
end

-- Turning back keeps half: (what comes home, what is left behind). Odd relics favour the player.
function Wreck.half(cargo: Drop): (Drop, Drop)
	local relics = table.clone(cargo.relics)
	table.sort(relics, function(a: any, b: any)
		return a.value > b.value
	end)
	local kept: Drop = {
		scrap = math.ceil(cargo.scrap / 2),
		cores = math.ceil(cargo.cores / 2),
		rawGlass = math.ceil(cargo.rawGlass / 2),
		relics = {},
		xp = 0,
	}
	local left: Drop = {
		scrap = cargo.scrap - kept.scrap,
		cores = cargo.cores - kept.cores,
		rawGlass = cargo.rawGlass - kept.rawGlass,
		relics = {},
		xp = 0,
	}
	local n = math.ceil(#relics / 2)
	for i, r in relics do
		table.insert(if i <= n then kept.relics else left.relics, r)
	end
	return kept, left
end

local function score(loop: Loop, name: string): { them: number, you: number }
	local s = loop.captains[name]
	if not s then
		s = { them = 0, you = 0 }
		loop.captains[name] = s
	end
	return s
end

-- One voyage is over: the old wreck has had its one chance, a new loss takes its place.
function Wreck.after(loop: Loop, new: Record?)
	loop.wreck = new
	if new and new.captain then
		score(loop, new.captain).them += 1
	end
end

function Wreck.beat(loop: Loop, name: string): (number, number)
	local s = score(loop, name)
	s.you += 1
	return s.them, s.you
end

function Wreck.tally(loop: Loop, name: string): (number, number)
	local s = loop.captains[name]
	if s then
		return s.them, s.you
	end
	return 0, 0
end

-- Compact duel banner text and hold duration so the running score stays crisp and never blocks sailing.
function Wreck.duelBanner(name: string, them: number, you: number): { line: string, duration: number }
	local clean = string.gsub(name, "^Capt%.%s*", "")
	local first = string.match(clean, "^(%S+)") or clean
	if #first > 9 then
		first = string.sub(first, 1, 9)
	end
	return {
		line = string.format("%s %d - %d YOU", string.upper(first), them, you),
		duration = 2.2,
	}
end

local COMPASS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }

-- Distance and compass words. North is the way every voyage sets out (+Z), east is on its right.
function Wreck.where(fx: number, fz: number, tx: number, tz: number): (number, string)
	local dx, dz = tx - fx, tz - fz
	local a = math.deg(math.atan2(-dx, dz)) % 360
	return math.sqrt(dx * dx + dz * dz), COMPASS[math.floor(a / 45 + 0.5) % 8 + 1]
end

-- Where the voyage back begins: on the line to the old start, never further out than FAR.
function Wreck.start(r: Record): (number, number, number)
	local dx, dz = r.from.x - r.x, r.from.z - r.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 1 then
		dx, dz, d = 0, -1, 1
	end
	local away = math.clamp(d, Wreck.NEAR, Wreck.FAR)
	local x, z = r.x + dx / d * away, r.z + dz / d * away
	return x, z, math.atan2(r.x - x, r.z - z)
end

function Wreck.minute(seconds: number): number
	return math.max(1, math.ceil(seconds / 60))
end

-- One true sentence about how it ended.
function Wreck.truth(r: Record): string
	local m = Wreck.minute(r.seconds)
	if r.cause == "guns" and r.captain then
		return string.format("Minute %d. The guns of %s took the %s legs.", m, r.captain, r.side)
	elseif r.cause == "storm" then
		return string.format("Minute %d. The sandstorm ground the legs away.", m)
	end
	return string.format("Minute %d. She folded in the sand.", m)
end

-- 100, 250, 500, 1000, 2500 ... there is always a mark above.
function Wreck.nextMark(value: number): number
	local base = 100
	while true do
		for _, k in { 1, 2.5, 5 } do
			if base * k > value then
				return base * k
			end
		end
		base *= 10
	end
end

-- The number on the last page. `finished` is how many voyages were over before this one.
function Wreck.result(prevBest: number, value: number, finished: number): any
	local best = math.max(prevBest, value)
	return {
		value = value,
		best = best,
		isBest = finished > 0 and value > prevBest,
		first = finished == 0,
		mark = Wreck.nextMark(best),
	}
end

-- The one specific next round.
function Wreck.next(loop: Loop, best: number, sector: string): Next
	local r = loop.wreck
	if r then
		local x, z = Wreck.start(r)
		local away, bearing = Wreck.where(x, z, r.x, r.z)
		return {
			kind = "wreck",
			value = r.value,
			away = math.floor(away / 10 + 0.5) * 10,
			bearing = bearing,
			sector = r.sector,
			x = x,
			z = z,
		}
	end
	return { kind = "mark", value = Wreck.nextMark(best), sector = sector }
end

-- One line for someone coming back, or nil when nothing happened. Shown once per visit.
function Wreck.returning(loop: Loop, finished: number, best: number, awaySeconds: number, days: number): string?
	if finished < 1 or awaySeconds < 3600 then
		return nil
	end
	local r = loop.wreck
	if r and r.captain then
		return string.format("%s is camped on your wreck. %d of cargo still in it.", r.captain, r.value)
	elseif r then
		return string.format("Your wreck is still out there with %d of cargo in it.", r.value)
	end
	return string.format("Day %d ashore. Your best haul stands at %d.", days, best)
end

return Wreck
