--!strict
--[[ SkyWay: the way through the air (trips 16 to 20, and two of three from 21 on). Which trips fly, where a piece of street hangs under the bus, how high it
flies in between and where its balloon has room. No Roblox globals. The plan, the landscape and the bus all ask here, so the bus is
never in the air where somebody gets off.
  SkyWay.covers(trip) -> boolean            the whole trip is in the air
  SkyWay.ways(trip) -> { Water }?           from trip 21 on: the vehicles after the wheels, in their order
  SkyWay.lift(plan)                          turns a finished plan into one that flies
  SkyWay.streets(leg, stations?) -> { Street }  in studs of the leg, sorted. solid = whole cobbles, else loose stones
  SkyWay.raise(streets, s) -> { Street }?, Street?   with one more under a bus that breaks down at s, unless it stands on one
  SkyWay.height(streets, s, fire?) -> studs the bus flies above the street there. 0 = it stands on it. fire = Sim/Blimp, 0 to 1
  SkyWay.spread(streets, s) -> 0 the balloon ducks, soft on the roof, 1 it stands upright ]]
local SkyWay = {}

SkyWay.FROM, SkyWay.TO = 16, 20
SkyWay.SPEED = 46 -- BusPlan.DRIVE
SkyWay.HIGH = 17 -- so far above the street in between
SkyWay.LOW = 0.6 -- of that with no fire at all: it sinks, and never down to anything
SkyWay.CLIMB = 210 -- studs from the edge of a street until it is that high
SkyWay.STAND = 78 -- whole street before and behind a standing bus: people walk there
SkyWay.PULL = 5 * SkyWay.SPEED -- the lever may come so much later (Sim/Trip)

-- shut: only in this part of it the balloon has to duck. Without it: in the whole street
export type Street = { from: number, to: number, solid: boolean, shut: { number }? }

function SkyWay.covers(trip: number): boolean
	return trip >= SkyWay.FROM and trip <= SkyWay.TO
end

-- From trip 21 on every trip has three vehicles, and which two come after the wheels goes round: whoever plays three trips has had
-- all four. The first of them is the one the lever at the start of the trip is for
SkyWay.MIXED = 21
local ROUND = { { "boat", "dive" }, { "air", "boat" }, { "air", "dive" } }
-- the big trip "ways" of Sim/Course: 25, 45, 65 ... tests/endless.spec holds the two together
SkyWay.ALL_FROM, SkyWay.ALL_EVERY = 25, 20
function SkyWay.ways(trip: number): { string }?
	if trip >= SkyWay.ALL_FROM and (trip - SkyWay.ALL_FROM) % SkyWay.ALL_EVERY == 0 then
		return { "air", "boat", "dive" }
	end
	return if trip >= SkyWay.MIXED then ROUND[(trip - SkyWay.MIXED) % #ROUND + 1] else nil
end
-- does this trip fly at all? For whoever has to build the balloon and the town in the sky before it starts
function SkyWay.visits(trip: number): boolean
	local ways = SkyWay.ways(trip)
	return SkyWay.covers(trip) or ways ~= nil and ways[1] == "air"
end
-- one road of such a trip that begins or ends in the air. The bus takes off at Lou's and lands before a stop, as on trips 16 to 20
function SkyWay.road(l: any, now: string, to: string)
	l.land, l.bumps = "SKY", {}
	if l.trouble and l.trouble.id == "mud" then
		l.trouble.id = "tree"
	end
	if now ~= to then
		-- down it takes longer: the lever may come 5 s late, and the balloon has to be rolled up before somebody gets off
		l.seconds = if to == "air" then 17 else 24
		l.change = { at = if to == "air" then 0.16 else 0.5, to = to }
	end
end

-- everything that belongs to the air is done to a plan that is finished, so the plans of all other trips stay what they were
function SkyWay.lift(plan: any)
	local legs = plan.legs
	for i, l in legs do
		l.land = "SKY"
		l.water = "air"
		l.bumps = {} -- no holes in the clouds
		l.stop.level = "air"
		if l.trouble and l.trouble.id == "mud" then
			l.trouble.id = "tree" -- the storm brought trees up here, but no mud
		end
		if i == 1 then
			-- the street ends in the air a little behind the workshop: that is where the lever is
			l.seconds = 17
			l.change = { at = 0.16, to = "air" }
			l.water = "dry"
		end
	end
	if plan.trip == SkyWay.TO then
		local last = table.remove(legs)
		table.insert(legs, {
			land = "SKY",
			seed = last.seed % 9973 + 11,
			seconds = 14, -- shorter than Tune.SHORT: no gas station there and nothing breaks, it is only the way to the little bus
			water = "air",
			bumps = {},
			stop = {
				kind = "wreck",
				place = "plc_16",
				seed = last.stop.seed % 9973 + 5,
				level = "air",
				seconds = 40,
				waiting = {},
			},
		})
		table.insert(legs, last)
	end
	-- home at Lou's it stands on its wheels again
	local last = legs[#legs]
	SkyWay.road(last, "air", "dry")
	last.stop.level = "dry"
end

function SkyWay.streets(leg: any, station: number?): { Street }
	local long = leg.seconds * SkyWay.SPEED
	local list: { Street } = {}
	local function stand(at: number)
		table.insert(list, { from = at - SkyWay.STAND, to = at + SkyWay.STAND, solid = true })
	end
	-- on the first leg the street goes on until the lever has been pulled, however late
	local start = if leg.change and leg.change.to == "air" then leg.change.at * long + SkyWay.PULL else SkyWay.STAND
	-- the balloon fills and folds on the street at Lou's, when the lever is pulled: there is room for them there
	local open = if start > SkyWay.STAND then { -math.huge, leg.change.at * long } else nil
	table.insert(list, { from = -math.huge, to = start, solid = true, shut = open })
	local stop = if leg.change and leg.change.to == "dry" then leg.change.at * long else long - SkyWay.STAND
	table.insert(list, {
		from = stop,
		to = math.huge,
		solid = true,
		shut = if stop < long - SkyWay.STAND then { stop + SkyWay.PULL, math.huge } else nil,
	})
	if leg.trouble then
		stand(leg.trouble.at * long)
	end
	if station then
		stand(station * long)
	end
	if leg.danger and leg.danger.id == "hitchhiker" then
		-- it stands at the curb, and the bus has to pass it
		table.insert(list, { from = leg.danger.at * long + 180, to = leg.danger.at * long + 560, solid = true })
	end
	if leg.wave then
		-- the kids wait at the curb of a street that has come apart
		table.insert(list, { from = leg.wave.from * long, to = leg.wave.to * long, solid = false })
		if leg.bridge then
			-- the covered bridge at the end of the storm (client/Storm, 112 long) hangs there with a bit of street at both ends
			table.insert(list, { from = leg.wave.to * long + 12, to = leg.wave.to * long + 172, solid = true })
		end
	end
	table.sort(list, function(a: Street, b: Street)
		return a.from < b.from
	end)
	-- what overlaps is one street; loose stones never lie inside a whole one
	local out: { Street } = {}
	for _, s in list do
		local last = out[#out]
		if last and s.solid == last.solid and s.from <= last.to then
			last.to = math.max(last.to, s.to)
			last.shut = last.shut or s.shut
		else
			table.insert(out, s)
		end
	end
	return out
end

-- the bus itself is broken and stands at s, maybe above nothing: then a street comes up from the clouds to meet it.
-- nil = there is street enough already
function SkyWay.raise(streets: { Street }, s: number): ({ Street }?, Street?)
	for _, q in streets do
		if q.solid and s - 40 >= q.from and s + 40 <= q.to then
			return nil, nil
		end
	end
	local new: Street = { from = s - SkyWay.STAND, to = s + SkyWay.STAND, solid = true }
	for _, q in streets do
		-- it ends where another whole one begins
		if q.solid and q.to < s + 40 and q.to > new.from then
			new.from = q.to
		elseif q.solid and q.from > s - 40 and q.from < new.to then
			new.to = q.from
		end
	end
	local out = table.clone(streets)
	table.insert(out, new)
	table.sort(out, function(a: Street, b: Street)
		return a.from < b.from
	end)
	return out, new
end

local function gap(streets: { Street }, s: number): number
	local near = math.huge
	for _, q in streets do
		near = math.min(near, math.max(q.from - s, s - q.to, 0))
	end
	return near
end
SkyWay.gap = gap

function SkyWay.height(streets: { Street }, s: number, fire: number?): number
	-- between two streets close together it does not climb all the way
	local k = math.clamp(gap(streets, s) / SkyWay.CLIMB, 0, 1)
	return SkyWay.HIGH * (SkyWay.LOW + (1 - SkyWay.LOW) * (fire or 1)) * k * k * (3 - 2 * k)
end

-- a balloon needs room: at a stop there are houses and roofs, at the end of the wave there is a bridge
function SkyWay.spread(streets: { Street }, s: number): number
	local near = math.huge
	for _, q in streets do
		if q.solid then
			local shut = q.shut or { q.from, q.to }
			near = math.min(near, math.max(shut[1] - s, s - shut[2], 0))
		end
	end
	local k = math.clamp((near - 4) / 60, 0, 1)
	return k * k * (3 - 2 * k)
end

return SkyWay
