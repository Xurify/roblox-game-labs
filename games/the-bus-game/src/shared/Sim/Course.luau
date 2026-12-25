--!strict
--[[ Course: how the trips go up and down, for ever (docs/decisions-endless.md). Every fifth trip is a big one, the third after it is a
quiet one. After trip 20 the big ones take turns. From trip 26 on one thing gets harder after every big trip, until nothing more comes.
Only says which trip is what; Plan, Trip and the depot ask here. Whoever calls gives Tune and Twists.

  Course.big(trip) -> "storm" | "wreck" | "ways" | "marge" | "nine" | "boss" | nil
  Course.quiet(trip) -> boolean
  Course.copycat(trip) -> boolean                a fake comes as one of the crew (Sim/Copycat)
  Course.boss(trip, tune) -> boolean             Arthur Cole rides along
  Course.steps(trip, tune) -> { Step }           what is harder by now, the newest last
  Course.over(trip, tune) -> tune                the numbers of this trip
  Course.sign(trip, ids) -> { trip, big, signs } one sign on the board at the depot. ids = the twists of that trip
  Course.stage(trip, tune) -> trip               the sticker on the bus: 0, 10, 20 ... ]]
local SkyWay = require("./SkyWay")
local Course = {}

Course.EVERY = 5
Course.TURNS = { "ways", "marge", "nine", "boss" } -- 25, 30, 35, 40, and again
Course.QUIET_FROM = 6

function Course.big(trip: number): string?
	if trip < 1 or trip % Course.EVERY ~= 0 then
		return nil
	elseif trip < 20 then
		return "storm"
	elseif trip == 20 then
		return "wreck"
	end
	return Course.TURNS[(trip // Course.EVERY - 5) % #Course.TURNS + 1]
end
function Course.quiet(trip: number): boolean
	return trip >= Course.QUIET_FROM and trip % Course.EVERY == 3
end
-- From trip 11 on, but the first ones after that all have something new (tests/news.spec): it is met on 17. Later every fifth trip, the
-- one after the quiet one, where nothing is ever new
Course.COPY_FIRST = 17
function Course.copycat(trip: number): boolean
	return trip == Course.COPY_FIRST or trip > 20 and trip % Course.EVERY == 4
end
function Course.boss(trip: number, tune: any): boolean
	if trip < tune.BOSS_FROM or (trip - tune.BOSS_FROM) % tune.BOSS_EVERY ~= 0 then
		return false
	end
	return trip <= 20 or Course.big(trip) == "boss"
end

export type Step = { from: number, kind: string, line: string, set: { [string]: number } }
function Course.steps(trip: number, tune: any): { Step }
	local list = {}
	for _, step in tune.LATE do
		if trip >= step.from then
			table.insert(list, step)
		end
	end
	return list
end
-- Numbers of this trip lie over those of every trip. PACE_LATE is added to the pace of the storm
function Course.over(trip: number, tune: any): any
	local steps, quiet = Course.steps(trip, tune), Course.quiet(trip)
	if #steps == 0 and not quiet then
		return tune
	end
	local over: { [string]: any } = {}
	for _, step in steps do
		for key, value in step.set do
			over[key] = value
		end
	end
	local late = over.PACE_LATE or 0
	local calm = if quiet and trip > 20 then tune.QUIET_PACE else 1
	local check = if trip > 20 and Course.big(trip) == "boss" then tune.CHECK_PACE else 0
	local ways = SkyWay.ways(trip)
	-- the vehicles are not equally hard, and the later the trip the more it shows
	local way = if ways then (tune.WAY_LATE[table.concat(ways, "+")] or 0) * late / tune.PACE_LAST else 0
	over.pace = function(at: number, players: number, carried: number): number
		return (tune.pace(at, players, carried) + (late + check + way) * tune.LATE_CREW[math.clamp(players, 1, 4)])
			* calm
	end
	-- the minute in the storm: so much more to do until the bus is out again
	local more = over.STORM_LATE or 0
	over.jobs = function(players: number, before: number, learns: boolean?): number
		return math.ceil(tune.jobs(players, before, learns) * (1 + more * tune.STORM_CREW[math.clamp(players, 1, 4)]))
	end
	return setmetatable(over, { __index = tune })
end

export type Sign = { trip: number, big: string?, signs: { string } }
-- which picture stands for the way of a trip
function Course.way(trip: number): string
	return if trip <= 5
		then "wheels"
		elseif trip <= 10 then "boat"
		elseif trip <= 15 then "dive"
		elseif trip <= 20 then "sky"
		else "all"
end
function Course.sign(trip: number, ids: { string }): Sign
	local big = Course.big(trip)
	local signs: { string } = if big then { big } elseif Course.quiet(trip) then { "quiet" } else table.clone(ids)
	if #signs == 0 then
		signs = { Course.way(trip) }
	end
	return { trip = trip, big = big, signs = signs }
end

return Course
