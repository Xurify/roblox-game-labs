--!strict
--[[ Stories: the stories of the game, told in steps, at most one step a trip (docs/kyuti-story.md, and docs/story.md, "Small stories"). A step takes less than 15 s
and never stops the bus. What is asked is something you do; whoever does nothing gets the same step again on a later trip.
A piece of Sim/Trip: H is what Trip lends it. Benno in disguise ("trainee"), Ira, Tessa and Mrs. Park are no passengers: no seat, no card, never fakes.
Which story comes when, one thread at a time, and the three after trip 20: Sim/Small. In the story of Nika's family (Sim/Kyuti) the kids do ride; Sim/Cast gives today's passengers their names, and no fake looks like them.
Nothing here uses the dice of the trip.

  Stories.piece(H)            jobs: use "story:ride" "story:grab" "story:battery" "story:buttons"
  Stories.crew(list)          what a crew remembers together: { steps, trainee, fakes, lean, choice }, the most of everybody on board
  Stories.keep(list, event, changed)   writes what has just happened into the profiles of everybody on board
  Stories.things(steps, trainee)        what is kept in the bus
  Stories.photos(steps, trainee, fakes) which photographs hang at Lou's
  Stories.spots(bus)          where the people of the stories stand ]]
local Cast = require("./Cast")
local Kyuti = require("./Kyuti")
local Rng = require("./Rng")
local Small = require("./Small")
local Town = require("../Town")
local Tune = require("./Tune")

local Stories = {}

type Line = { any } -- seconds, line, who
export type Step = {
	at: string, -- "school" "lantern" "shelter": while the bus stands there. "road" "boat": on a short road. "hall": in the workshop
	says: { Line },
	keep: number, -- from this second on it has been told
	long: number, -- and then it is over
	ask: { any }?, -- from, till, what
	needs: boolean?, -- without an answer it was not told
	after: { [string]: Line }?, -- how it was answered -> what is said then, counted from the answer
	-- the rest only in Sim/Kyuti, explained there
	from: number?,
	after_: number?,
	cast: { Cast.Part }?,
	off: { string }?,
	aboard: boolean?,
	alone: string?,
	beside: { string }?,
	order: boolean?,
	reasons: { [string]: string }?,
	sight: string?,
	back: Step?,
	farm: Step?,
	on: Step?,
}
export type Kept = { steps: { [string]: number }, trainee: string?, fakes: string?, lean: number, choice: string? }

Stories.TAIL = 4.4 -- so long a step still goes on after the answer
Stories.VISITS = 1 -- so often Benno comes in disguise before the boss may ask about him
-- How trip 20 can end. "home" and "stay" are the names of the first version, in old saves: they flew home in their little bus, or
-- they stayed with real cards and rode along. Whoever decided that keeps it
Stories.BACK, Stories.SHIP = "back", "ship"
Stories.ENDS = { back = true, ship = true, home = true, stay = true } :: { [string]: boolean }
function Stories.rideAlong(fakes: string?): boolean
	return fakes == Stories.BACK or fakes == "stay"
end
Stories.HALL, Stories.HALL_AFTER = 3, 8 -- seconds in the hall before a step begins: after a trip there is the shift report first
Stories.HURRY = 4 -- trip
Stories.LAST = 20 -- the trip of the second bus: it has a decision of its own
Stories.ASKS = 15 -- the trip on which the boss asks about Benno, whatever came before
local function visit(hello: string, ride: string, grab: string): Step
	return {
		at = "school",
		says = { { 1, hello, "trainee" } },
		ask = { 0.6, 10, "visit" },
		needs = true,
		after = { ride = { 1.6, ride, "trainee" }, grab = { 0.2, grab, "trainee" } },
		keep = 0,
		long = 10,
	}
end
-- the decision with the boss is told by Sim/Boss, so Benno has three steps here
Stories.LIST = {
	trainee = {
		visit("st1_01", "st1_02", "st1_03"),
		visit("st1_04", "st1_05", "st1_06"),
		visit("st1_07", "st1_08", "st1_09"),
	},
	ira = {
		{
			at = "shelter",
			says = { { 0.4, "st2_01", "ira" }, { 3, "st2_02", "tessa" }, { 5.8, "st2_03", "ira" } },
			keep = 6.6,
			long = 9,
		},
		{
			at = "road",
			says = { { 0.4, "st2_04", "ira" }, { 3.2, "st2_05", "tessa" } },
			ask = { 1.5, 9, "battery" },
			needs = true,
			after = { battery = { 0.5, "st2_06", "ira" } },
			keep = 0,
			long = 9,
		},
		{
			at = "boat",
			says = { { 0.3, "st2_07", "ira" }, { 2.9, "st2_08", "tessa" }, { 5.4, "st2_09", "tessa" } },
			ask = { 5.4, 10, "left" },
			needs = true,
			keep = 0,
			long = 10,
		},
		{
			at = "lantern",
			says = { { 0.6, "st2_10", "albert" }, { 3.4, "st2_11", "ira" }, { 6, "st2_12", "tessa" } },
			keep = 6,
			long = 9,
		},
		{ at = "road", says = {}, keep = 5, long = 8 },
	},
	park = {
		{ at = "school", says = { { 1.6, "st3_01", "park" } }, keep = 3.5, long = 6 },
		{
			at = "school",
			says = { { 1.6, "st3_02", "park" } },
			ask = { 3.4, 9.5, "buttons" },
			after = { buttons = { 0.3, "st3_03", "park" } },
			keep = 3.4,
			long = 9.5,
		},
		{ at = "school", says = { { 1.6, "st3_04", "park" } }, keep = 3.5, long = 6 },
		{
			at = "school",
			says = { { 1.6, "st3_05", "park" }, { 4.4, "st3_06", "park" }, { 7.4, "st3_07", "line" } },
			keep = 4.4,
			long = 10,
		},
		{ at = "school", says = { { 1.8, "st3_08", "park" } }, keep = 3, long = 6 },
	},
} :: { [string]: { Step } }
for id, list in Kyuti.LIST do
	Stories.LIST[id] = list :: { any }
end
for id, list in Small.LIST do
	Stories.LIST[id] = list
end
Stories.ORDER = { "boat", "pigeon", "ticket", "benno", "nika", "lana", "sky", "greta", "trainee", "ira", "park" }
-- what stands for an answer: the last part of the job
local ANSWERS: { [string]: { [string]: boolean } } = {
	visit = { ride = true, grab = true },
	battery = { battery = true },
	buttons = { buttons = true },
	left = {}, -- the wheel says it
	slow = {},
	fork = {},
	dark = {}, -- the light switch says it
	talk = { give = true, keep = true },
	clasp = { clasp = true },
	tape = { tape = true },
	hang = { hang = true },
	lamp = { lamp = true },
	proof = { proof = true },
	drawing = { drawing = true },
	plank = { plank = true },
	board = { board = true },
	crumbs = { crumbs = true },
	punch = { punch = true },
}
-- this step for a crew that has decided like this
function Stories.step(id: string, n: number, choice: string?): Step?
	local step = Stories.LIST[id] and Stories.LIST[id][n]
	return if step and step.back and choice == "back" then step.back else step
end

-- ---------------------------------------------------------------- where they stand, everything from BusPlan
function Stories.spots(bus: any): { [string]: any }
	local right = (bus.HANDLES[2] - bus.HANDLES[1]) / 12
	local behind = (bus.CREW_OUT[1] - bus.CREW_OUT[2]) / 12
	local jar, route = bus.CANDY_JAR.Position, bus.ROUTE.Position
	local function floor(p: any): any
		return right * p.X + behind * p.Z
	end
	return {
		door = bus.CARD_SPOTS[3] + right * -1.5 + behind * 4.5, -- beside the line of the kids, on the side away from the wheel
		aboard = floor(bus.IN) + right * -3 + behind * 17, -- where Benno stands in the bus
		ira = floor(jar) + right * 1.2 + behind * 3,
		tessa = floor(route) + behind * 2.4, -- clear of the panel, the lever and whoever stands there
		tray = jar + right * 2.5 + behind * 0.1,
		-- a quarter lower than the strip over the windscreen, so that a paw reaches them
		levers = {
			route + (floor(route) - route) * 0.25 + right * -2.4 + behind * 1.4,
			route + (floor(route) - route) * 0.25 + right * 2.4 + behind * 1.4,
		},
		-- the dock: Lana stands beside the way to the water
		dock = bus.FRONT_DOOR.Position + right * -3.4 + behind * 4,
		-- the house where nobody opened, beside the stop of the kid in the rain: in front of its door
		dark = bus.FRONT_DOOR.Position + right * -3.6 + behind * -19,
		-- in front of a door, on the side away from the wheel: Albert Doyle
		porch = bus.FRONT_DOOR.Position + right * -3 + behind * 5,
		pigeon = jar + right * 1.2 + behind * 0.2, -- on the board under the windscreen
		-- in the hall, on the floor in front of Marge's corner window
		marge = bus.MARGE,
		june = bus.PETROL,
	}
end

-- Trip 20: somebody calls Benno on the walkie-talkie. Who has given it back hears Elfi, else the two of them call together
function Stories.calls(self: any): { Line }
	local both = self.choice == "keep"
	local list = {}
	if both then
		table.insert(list, { 2, "t20_call_01", "walkie" })
	end
	table.insert(list, { if both then 4.4 else 2.4, "t20_call_02", "walkie" })
	table.insert(list, { if both then 7 else 5, "t20_call_03", "benno" })
	return list
end

-- ---------------------------------------------------------------- what a crew remembers
function Stories.crew(list: { any }): Kept
	local kept: Kept = { steps = {}, trainee = nil, fakes = nil, lean = 0, choice = nil }
	local far = -1
	for _, o in list do
		for id, n in o.data.stories or {} do
			kept.steps[id] = math.max(kept.steps[id] or 0, n)
		end
		-- what Nika leans to belongs to the talks: both from the one who has heard the most of them
		local talks = (o.data.stories or {}).nika or 0
		if talks > far then
			far, kept.lean, kept.choice = talks, o.data.lean or 0, o.data.choice
		end
		kept.trainee = kept.trainee or o.data.trainee
		kept.fakes = kept.fakes or o.data.fakes
	end
	return kept
end
function Stories.keep(list: { any }, e: any, changed: (number, any) -> ())
	local topic, d = e[1], e[2]
	for _, o in list do
		local data, new = o.data, false
		if topic == "story" and d.step == "done" then
			new = (data.stories[d.id] or 0) < d.n
			if new and d.id == "nika" then
				data.lean, data.choice = d.lean or 0, d.choice
			end
			data.stories[d.id] = math.max(data.stories[d.id] or 0, d.n)
		elseif topic == "trainee" and (d.step == "driver" or d.step == "boss") then
			-- whoever has decided with another crew keeps that
			new = data.trainee == nil
			data.trainee = data.trainee or d.step
		elseif topic == "wreck" and d.step == "chosen" then
			new = data.fakes ~= d.how
			data.fakes = d.how
		end
		if new then
			changed(o.user, data)
		end
	end
end
-- A crew that has heard all of it and begins again at trip 1 can help her decide once more, and differently
function Stories.again(list: { any }, changed: (number, any) -> ())
	for _, o in list do
		local steps = o.data.stories
		if (steps.nika or 0) >= #Stories.LIST.nika then
			steps.nika, steps.benno = 0, 0
			o.data.lean, o.data.choice = 0, nil
			changed(o.user, o.data)
		end
	end
end
function Stories.things(steps: { [string]: number }, trainee: string?): { string }
	local list = {}
	local park = steps.park or 0
	if park >= 4 then
		table.insert(list, "scarf")
		table.insert(list, "umbrella")
	else
		for i, name in { "tape", "buttons", "knitting" } do
			if park >= i then
				table.insert(list, name)
			end
		end
	end
	if (steps.ira or 0) >= 4 then
		table.insert(list, "lantern")
	end
	if trainee then
		table.insert(list, if trainee == "driver" then "cap" else "pencil")
	end
	if (steps.lana or 0) >= 4 then
		table.insert(list, "family")
	end
	if (steps.greta or 0) >= 3 then
		table.insert(list, "ship")
	end
	if (steps.ticket or 0) >= 4 then
		table.insert(list, "ticket")
	end
	return list
end
function Stories.photos(steps: { [string]: number }, trainee: string?, fakes: string?): { string }
	local list = {}
	if trainee then
		table.insert(list, "cap_run_07")
	end
	if (steps.ira or 0) >= 5 then
		table.insert(list, "cap_run_08")
	end
	if (steps.park or 0) >= 5 then
		table.insert(list, "cap_run_09")
	end
	if fakes then
		local PHOTO: { [string]: string } =
			{ home = "cap_run_11", stay = "cap_run_12", ship = "cap_run_31", back = "cap_run_32" }
		table.insert(list, PHOTO[fakes] or "cap_run_32")
	end
	return list
end

-- ---------------------------------------------------------------- which step comes on this trip
local IRA, TESSA = "kid_01", "kid_02"
-- nothing else happens there. soft: a danger, a repair or a petrol station on the road to a stop is over when the bus stands
local function free(self: any, i: number, soft: boolean?): boolean
	local l = self.plan.legs[i]
	-- (`lull` is the quiet stretch of feat/bus-cosy: nothing at all happens there)
	if not l or l.wave or self.bossLeg == i or self.lull and self.lull.leg == i then
		return false
	end
	local station, nail = self.stations and self.stations[i], self.nail and self.nail.leg == i
	return soft == true or not (l.danger or l.trouble or station or nail)
end
local function met(stop: any): boolean
	local ira, tessa = false, false
	for _, w in stop.waiting do
		ira = ira or w.rider.kid == IRA
		tessa = tessa or w.rider.kid == TESSA
	end
	return ira and tessa
end
local DOOR: { [string]: string } = { dock = Kyuti.LAKE, farm = Kyuti.FARM }
-- till: on a road before this stop. only: exactly this road.
-- From trip 21 on nearly every quiet road has a lever on it. What is left of it after that is quiet as well
Stories.REST = 12.4 -- seconds before the stop
local function rest(self: any, l: any): boolean
	return self.plan.trip > Stories.LAST and l.seconds >= 24 and (l.change ~= nil or l.turn ~= nil)
end
local function place(self: any, at: string, forced: boolean?, till: number?, only: number?): number?
	local legs = self.plan.legs
	local function length(i: number): number
		return if rest(self, legs[i]) then 10 else legs[i].seconds
	end
	if at == "shelter" then
		-- the first trip of somebody new. Whoever has played before the stories were there meets the two on a road
		if self.plan.trip == 1 and legs[1].stop.kind == "shelter" and met(legs[1].stop) then
			return 1
		end
		at = "road"
	end
	if at == "hall" then
		return 0
	end
	local best: number? = nil
	for i, l in legs do
		if at == "road" or at == "boat" then
			local fits = i > 1 and i < #legs and l.seconds >= 10 and (not l.change and not l.turn or rest(self, l))
			if till and i > till or only and i ~= only then
				continue
			end
			if fits and (forced or at == "road" or l.water == "boat") and free(self, i) then
				-- the longest quiet road, so that nobody is hurried
				if not best or length(i) > length(best) then
					best = i
				end
			end
		elseif l.stop.kind == at and (forced or free(self, i, at ~= "school")) then
			return i
		elseif DOOR[at] and l.stop.home == DOOR[at] and (forced or free(self, i, true)) then
			return i
		end
	end
	return best
end
Stories.free, Stories.place = free, place

-- Ira and Tessa ride along as themselves. A passenger who is one of them today is another kid of the same kind on this trip:
-- nobody shall see two of them and think that one is a fake. False when there is no other kid left
local function rename(self: any): boolean
	local used: { [string]: boolean } = {}
	local waiting = {}
	for _, l in self.plan.legs do
		for _, w in l.stop.waiting do
			table.insert(waiting, w)
		end
		for _, k in if l.wave then l.wave.kids else {} do
			table.insert(waiting, k.wait)
		end
	end
	for _, w in waiting do
		used[w.rider.kid], used[w.card.kid] = true, true
	end
	local to: { [string]: string } = {}
	for _, old in { IRA, TESSA } do
		if used[old] then
			local list = {}
			for kid, k in Town.KIDS do
				if k.kind == Town.KIDS[old].kind and not used[kid] and kid ~= IRA and kid ~= TESSA then
					table.insert(list, kid)
				end
			end
			if #list == 0 then
				return false
			end
			table.sort(list)
			to[old] = list[self.plan.seed % #list + 1]
		end
	end
	for _, w in waiting do
		local r, card = w.rider, w.card
		if to[r.kid] then
			r.kid = to[r.kid]
			r.look = tonumber(string.sub(r.kid, 5)) :: number * 7 + 3 -- as Plan does it
		end
		if to[card.kid] then
			card.home = card.home or Town.KIDS[card.kid].home
			card.kid = to[card.kid]
		end
	end
	for _, l in self.plan.legs do
		l.stop.card = if l.stop.card then to[l.stop.card] or l.stop.card else nil
		if l.danger and l.danger.kid then
			l.danger.kid = to[l.danger.kid] or l.danger.kid
		end
	end
	for _, a in self.aliens do
		a.real = if a.real then to[a.real] or a.real else nil
	end
	return true
end

-- Which names today's kids need so that this step can be told, and on which road or at which stop. nil: not on this trip
-- split: every kid by itself, when no house has room for all of them. The sisters still sit side by side
local function names(self: any, step: Step, forced: boolean?, split: boolean?): (any, number?)
	local parts = step.cast
	if not parts then
		return nil, place(self, step.at, forced)
	end
	local legs = self.plan.legs
	local function where(at: { number }): number?
		if step.at == "road" then
			local first = math.min(unpack(at))
			if step.order then
				return if at[2] < at[1] then place(self, "road", forced, nil, at[2]) else nil
			end
			-- they get on at school: the road after it is the first one with everybody on board
			return place(self, "road", forced, first)
		elseif step.aboard then
			local i = place(self, step.at, forced)
			return if i and i < math.min(unpack(at)) then i else nil
		end
		-- at their own door
		local l = legs[at[1]]
		return if l.stop.kind == "home" and (forced or free(self, at[1], true)) then at[1] else nil
	end
	local school = 0
	for i, l in legs do
		school = if l.stop.kind == "school" then i else school
	end
	-- on a road it does not matter where they sleep tonight; for the fork it does for the sisters
	local wanted: { Cast.Part } = {}
	for i, part in parts do
		local sleeps = step.at == "road" and part.home ~= "lantern" and not (step.order and part.home == Kyuti.FARM)
		if split then
			for _, kid in part.kids do
				table.insert(wanted, { home = part.home, kids = { kid }, visit = true })
			end
		else
			wanted[i] = { home = part.home, kids = part.kids, visit = sleeps or step.aboard }
		end
	end
	local cast = Cast.find(self.plan, self.aliens, wanted, function(at, takes)
		local leg = where(at)
		if not leg or leg < school or leg == school and step.at ~= "school" then
			return nil
		end
		local k = legs[leg].seconds
		for _, take in takes do
			k -= if take.visits then 100 else 0 -- rather at their own door
		end
		return k
	end)
	if not cast then
		return nil, nil
	end
	local at = {}
	for i, take in cast do
		at[i] = take.leg
	end
	return cast, where(at)
end
-- Two houses change places. Only where the water stands equally high and nobody for them gets on in between, so the trip is the same
local function swap(self: any, i: number, j: number)
	local a, b = self.plan.legs[i].stop, self.plan.legs[j].stop
	a.home, b.home, a.place, b.place, a.seed, b.seed = b.home, a.home, b.place, a.place, b.seed, a.seed
end
local function swaps(self: any, i: number, j: number): boolean
	local legs = self.plan.legs
	local a, b = legs[i].stop, legs[j].stop
	local fine = a.kind == "home" and b.kind == "home" and a.level == b.level and not legs[i].wave and not legs[j].wave
	Cast.each(self.plan, function(w, leg)
		local r = w.rider
		fine = fine and (r.home ~= a.home and r.home ~= b.home or leg < math.min(i, j))
	end)
	return fine
end
-- the third answer: these two stops have to change places for it
local function casting(self: any, step: Step, forced: boolean?): (any, number?, { number }?)
	local cast, leg = names(self, step, forced)
	if not leg and step.at == "road" and step.cast and not step.order then
		cast, leg = names(self, step, forced, true)
	end
	if leg or not step.order then
		return cast, leg, nil
	end
	for i = 1, #self.plan.legs do
		for j = i + 1, #self.plan.legs do
			if swaps(self, i, j) then
				swap(self, i, j)
				cast, leg = names(self, step, forced)
				swap(self, i, j)
				if leg then
					return cast, leg, { i, j }
				end
			end
		end
	end
	return nil, nil, nil
end
Stories.casting = casting

-- The dock is on the way of the first ten trips, not every time: nobody is to see the same door every evening
Stories.DOCK = 0.62
local function dock(self: any)
	local plan = self.plan
	if plan.trip >= Tune.FISH_FROM or plan.all then
		return
	end
	local dice = Rng.new(plan.seed * 83 + plan.trip * 29)
	if plan.trip > 1 and not dice:chance(Stories.DOCK) then
		return
	end
	local two = { "kid_53", "kid_56" } -- never Lana without Nika
	local lists = { two, { "kid_53", "kid_54" }, { "kid_53" }, { "kid_55" } }
	if plan.trip > 1 and dice:chance(0.4) then
		table.remove(lists, 1)
	end
	for _, kids in lists do
		local luck = dice:int(1, 97)
		local cast = Cast.find(plan, self.aliens, { { home = Kyuti.LAKE, kids = kids } }, function(at)
			return (at[1] * luck) % 7
		end)
		if cast then
			Cast.put(plan, self.aliens, cast)
			return
		end
	end
end

-- will the boss ask about Benno on this trip? Sim/Boss asks here too
function Stories.asks(self: any): boolean
	local trip = self.plan.trip
	local ready = not self.stories or (self.stories.trainee or 0) >= Stories.VISITS or trip >= Stories.ASKS
	return self.trainee == nil and trip >= self.tune.TRAINEE_FROM and trip < Stories.LAST and ready
end
-- the day in the sun (Sim/Sunny): no visitor in a raincoat and nothing in the sky, only the calm ones
local SUNNY: { [string]: boolean } = { ira = true, park = true, rory = true }
-- May this step come now? What the picture before it needs, beside its trip
local function ready(self: any, id: string, n: number, step: Step): boolean
	local trip = self.plan.trip
	if trip < (step.from or 1) or self.plan.sunny and not SUNNY[id] then
		return false
	elseif id == "benno" then
		return trip > Stories.LAST
	elseif id == "greta" then
		return (self.stories.sky or 0) >= n -- she asks somebody who has seen it, too
	elseif id == "nika" and n == 5 then
		-- the storm is not on the same evening as the farm
		return self.lastly ~= "nika"
	end
	return true
end
local BENNO, ELFI, JOSIE = Kyuti.WHO.benno, Kyuti.WHO.elfi, Kyuti.WHO.josie
local function names_(plan: any): { [string]: boolean }
	local here: { [string]: boolean } = {}
	Cast.each(plan, function(w)
		here[w.rider.kid], here[w.card.kid] = true, true
	end)
	return here
end
-- He keeps out of his sisters' sight, and of the farm's. Nobody says so: a player may notice
local function farm(plan: any): boolean
	for _, l in plan.legs do
		if l.stop.home == Kyuti.FARM then
			return true
		end
	end
	return false
end
local function near(plan: any): boolean
	local here = names_(plan)
	return here[ELFI] or here[JOSIE] or farm(plan)
end
-- somebody else rides with this name today
local function without(self: any, name: string, sisters: boolean)
	local plan = self.plan
	local here = names_(plan)
	if not here[name] then
		return
	end
	local other = if sisters then { ELFI, JOSIE } else {}
	for kid, k in Town.KIDS do
		if not Town.HOMES[k.home].wet and k.kind ~= "cow" then
			table.insert(other, kid)
		end
	end
	table.sort(other, function(a, b)
		return (if Town.KIDS[a].kind == "cow" then "" else "x") .. a
			< (if Town.KIDS[b].kind == "cow" then "" else "x") .. b
	end)
	for _, kid in other do
		if not here[kid] then
			Cast.put(
				plan,
				self.aliens,
				{ { house = Kyuti.FARM, home = Kyuti.FARM, leg = 0, names = { [name] = kid } } }
			)
			return
		end
	end
end
-- He is not at home yet: until the crew has brought him there nobody rides who has his name
local function noBenno(self: any)
	if self.plan.trip > Stories.LAST and (self.stories.benno or 0) == 0 then
		without(self, BENNO, true)
	end
end
-- What the crew decided with the boss: does he come along today? On trip 20 he is with the others, and from then on he is brought home
-- first. After that he helps now and then, when he has no seat of his own
local function helps(self: any): boolean
	local trip = self.plan.trip
	if self.trainee == nil or trip == Stories.LAST then
		return false
	elseif trip > Stories.LAST then
		return (self.stories.benno or 0) > 0 and not names_(self.plan)[BENNO]
	end
	return not near(self.plan)
end
local WEIGHT: { [string]: number } = { nika = 3.4, sky = 2.4, lana = 3.4, greta = 3 }
local function many(id: string): number
	return #(Stories.LIST[id] or {})
end
Stories.many = many
local function late(id: string, trip: number): number
	local w = Small.when(id)
	return if w and trip > w.till then 3 else 0
end
local function pick(self: any): any
	local plan: any, boss: any, trainee: any = self.plan, self.bossLeg, self.trainee
	local trip: number, kept: any = plan.trip, self.stories
	if trip == Stories.LAST or boss and Stories.asks(self) or plan.big == "marge" or self.told then
		return nil -- these trips have their own decision, or somebody on board already. told: this trip has had its step
	end
	local thread = Small.thread(trip, kept, many)
	-- both threads shall end in time, so they know no pauses once they have begun
	local hurry = thread == "nika" or thread == "lana" and (trip >= Stories.HURRY or trip > Stories.LAST)
	if trip > 1 and (trip + plan.seed) % 5 == 0 and not self.force and not hurry then
		return nil -- now and then nobody has anything to tell
	end
	local dice = Rng.new(plan.seed * 193 + trip * 71)
	local best, most = nil :: any, 0
	for _, id in Stories.ORDER do
		local n = (kept[id] or 0) + 1
		local step = Stories.step(id, n, self.choice)
		local luck = dice:next()
		if self.force and self.force.id ~= id then
			continue
		elseif not step or trip == 1 and id ~= "ira" or not self.force and not ready(self, id, n, step) then
			continue
		elseif not self.force and not Small.BESIDE[id] and id ~= thread and trip > 1 then
			continue
		elseif
			id == "trainee" and (trainee or boss or trip >= Stories.LAST or farm(plan)) or id == "ira" and plan.all
		then
			continue
		end
		-- the thread goes first; what happens in the sky belongs to its trip
		local soon = if id == "benno"
			then 9
			elseif Kyuti.LIST[id] then WEIGHT[id] + math.min(1, (trip - (step.from or 1)) * 0.12) + late(id, trip)
			elseif id == "trainee" then (if n == 1 then 2.6 else 1.6)
			else 3
		if luck + soon > most then
			local cast, leg, turned = casting(self, step)
			if leg then
				best, most = { id = id, n = n, leg = leg, cast = cast, step = step, swap = turned }, luck + soon
			end
		end
	end
	if
		best
		and best.id == "ira"
		and best.leg > 0
		and plan.legs[best.leg].stop.kind ~= "shelter"
		and not rename(self)
	then
		return nil
	end
	return best
end
-- Nika's next step could be told by now, but there is no room for it on this trip
function Stories.waits(self: any): boolean
	local trip, n = self.plan.trip, (self.stories.nika or 0) + 1
	local step = Stories.step("nika", n, self.choice)
	if step == nil or trip >= Stories.LAST or self.told or self.bossLeg and Stories.asks(self) then
		return false
	end
	local due = Small.thread(trip, self.stories, many) == "nika" and ready(self, "nika", n, step)
	return due and (self.tale == nil or self.tale.id ~= "nika")
end
-- the kids of this step get their names. `actors`: nobody falls asleep, wants something or is copied before it is told
local function stage(self: any, tale: any)
	local step: Step = tale.step
	if tale.swap then
		swap(self, tale.swap[1], tale.swap[2])
	end
	if tale.cast then
		Cast.put(self.plan, self.aliens, tale.cast)
	end
	self.actors, self.beside = nil, nil
	if step.cast then
		self.actors = {}
		for _, part in step.cast do
			for _, kid in part.kids do
				self.actors[kid] = true
			end
		end
	end
	if step.alone then
		self.beside = { [step.alone] = "crew" }
	elseif step.beside then
		local a, b = step.beside[1], step.beside[2]
		self.beside = { [a] = b, [b] = a, kid_59 = "" } -- today Josie sits by herself
	end
end

-- The tester panel: everybody of this step gets on, and the bus is where it begins
function Stories.jump(self: any, H: any, tale: any)
	local step, l = tale.step, self.plan.legs[tale.leg]
	if not l then
		self.hallAt = self.t + 0.5 -- in the hall: it only has to begin
		return
	end
	if tale.cast or step.cast then
		for i = 1, tale.leg do
			local stop = self.plan.legs[i].stop
			for _, w in stop.waiting do
				local missed = i < tale.leg and self.actors and self.actors[w.rider.kid]
				if missed and not self.riders[w.rider.id] and not w.card.alive then
					H.board(self, w, "walk")
				end
			end
		end
	end
	H.legStart(self, tale.leg)
	if l.stop.card and not table.find(self.cards, l.stop.card) then
		table.insert(self.cards, l.stop.card) -- else the bus would not know that somebody waits there
	end
	for _, r in self.riders do
		r.busy = self.t
	end
	if step.at == "road" and rest(self, l) then
		-- a road with a lever: it is pulled, and what is left of the road is quiet
		self.pullTo = (l.turn or l.change).to
		H.pull(self)
		self.changeStep = 99
		self.dist = H.length(self) - (Stories.REST - 0.2) * self.bus.DRIVE
	end
	if step.at ~= "road" and step.at ~= "boat" and not (step.at == "shelter" and l.stop.kind ~= "shelter") then
		self.troubleDone, self.dangerDone = true, true
		self.dist = H.length(self)
	end
end

-- ---------------------------------------------------------------- the piece
function Stories.piece(H: any): any
	local Piece = {}

	local function told(self: any, step: string, more: any?)
		local d = more or {}
		d.step, d.id, d.n = step, d.id or self.story.id, d.n or self.story.n
		H.tell(self, "story", d)
	end
	function Piece.new(self: any, _: any, env: any)
		self.stories = table.clone(env.stories or {})
		self.fakes = env.fakes
		self.lean, self.choice = env.lean or 0, env.choice
		self.force = env.force
		if self.force then
			local f = self.force
			self.stories[f.id] = f.n - 1
			self.lean, self.choice = f.lean or 0, f.choice
		end
		self.told = env.told == true and not env.force
		self.hallAt = self.t + (if env.after then Stories.HALL_AFTER else Stories.HALL)
		self.lastly = env.lastly -- the story of the trip before
		self.saw = env.saw -- a sighting nobody has been told about yet, from this trip or the one before
		self.story, self.aboard, self.guests = nil, nil, 0
		self.tale = pick(self)
		if self.tale then
			stage(self, self.tale)
		end
		if not (self.tale and self.tale.cast) then
			dock(self)
		end
		noBenno(self)
		-- today he is on this bus: then his sisters are not
		local comes = self.tale ~= nil and self.tale.id == "trainee"
			or self.bossLeg ~= nil and (self.trainee == "boss" or Stories.asks(self))
		if comes and self.plan.trip < Stories.LAST then
			without(self, ELFI, false)
			without(self, JOSIE, false)
		end
		self.helper = helps(self)
		self.jug = Town.wet(self.plan)
		-- what hangs in the town and is built with it: how many walkie-talkies stand on Elfi's sill, and is the dark house lit
		local nika = self.stories.nika or 0
		self.plan.town = {
			sill = if self.choice == "back" and nika < 6 then 2 else 1,
			lamp = (self.stories.lana or 0) >= 5 or nil,
			away = if (self.stories.benno or 0) == 0 then "kid_58" else nil,
		}
		self.gossip = nil
		-- those who stayed ride along on every second trip. With a cake or stairs there is no room for them
		local cake = self.plan.twists and table.find(self.plan.twists, "cake")
		self.friendly = if not Stories.rideAlong(self.fakes)
				or cake
				or self.parts.stairs
				or (self.plan.trip + self.plan.seed) % 2 == 1
			then 0
			else 1 + self.plan.seed % 2
		self.benno = self.tale ~= nil and self.tale.id == "benno"
		if self.benno then
			self.friendly = 1 -- today he rides alone, to his own door
		end
	end

	local function done(self: any)
		local s = self.story
		if not s.done then
			s.done = true
			self.stories[s.id] = math.max(self.stories[s.id] or 0, s.n)
			self.actors = nil
			self.lastly = s.id
			if s.id == "sky" then
				self.saw = s.n
			end
			told(self, "done", if s.id == "nika" then { lean = self.lean, choice = self.choice } else nil)
		end
	end
	local function over(self: any)
		local s = self.story
		-- the bus left while the last words were spoken
		if not s.done and not s.def.needs and s.line > #s.def.says then
			done(self)
		end
		if not s.done and s.id == "nika" and s.n == 4 then
			self.choice = nil -- the fork comes again, so nothing is decided
		elseif not s.done and s.id == "nika" then
			self.lean = s.lean
		end
		if s.def.sight == nil and s.what == "dark" and not self.lit then
			self.lit, self.litAt = true, nil
			H.tell(self, "light", { on = true })
		end
		told(self, "off", { done = s.done == true })
		self.story = nil
	end
	-- a kid of the story on its seat
	local function sits(self: any, name: string): any
		for _, r in self.riders do
			if r.rider.kid == Kyuti.WHO[name] and not r.alien then
				return r
			end
		end
		return nil
	end
	-- where one has to be for this answer
	local function where(self: any, what: string): any
		local spots = Stories.spots(self.bus)
		local name = if what == "tape" or what == "hang"
			then "lana"
			elseif what == "proof" or what == "drawing" then "greta"
			else nil
		local r = name and sits(self, name)
		return if r
			then H.seatAt(self, r.seat)
			elseif what == "visit" then spots.door
			elseif what == "battery" then spots.ira
			elseif what == "plank" then spots.door
			elseif what == "board" then spots.porch
			elseif what == "crumbs" then spots.pigeon
			elseif what == "punch" then spots.aboard
			elseif what == "clasp" then spots.dock
			elseif what == "lamp" then spots.dark
			else spots.tray
	end
	Stories.where = where
	local function answered(self: any, how: string, by: number?)
		local s = self.story
		s.how, s.answered, s.ask = how, self.t, nil
		s.long = self.t - s.since + Stories.TAIL
		if s.id == "trainee" and how == "ride" then
			self.aboard = s.n
		end
		told(self, "did", { how = how, by = by })
		done(self)
	end
	-- She says what she thinks about it, and leans. Everybody may say something, each once
	local function advice(self: any, m: any, how: string): boolean
		local s = self.story
		local nika = sits(self, "nika")
		if not nika or not m.seat or (m.seat - 1) // 2 ~= (nika.seat - 1) // 2 or s.said[m.user] then
			return false
		end
		s.said[m.user], m.did = how, self.t
		self.lean = math.clamp(self.lean + (if how == "give" then 1 else -1), -12, 12)
		H.say(self, s.def.reasons[how], "nika")
		told(self, "lean", { lean = self.lean, by = m.user, how = how })
		s.heard = self.t
		return true
	end
	-- the talk is over when everybody who is awake has said something, or when her time is up
	local function talks(self: any, t: number)
		local s = self.story
		if not s.heard then
			return
		end
		local open = false
		for user, m in self.members do
			open = open or not (s.said[user] or m.late or m.curled) and self.t - m.last < 25
		end
		if self.t - s.heard > (if open then 5 else 2.6) or t >= s.def.ask[2] - 0.2 then
			answered(self, "heard")
		end
	end
	-- the driver has taken the turn to the farm, or not
	local function forked(self: any, road: string)
		local s = self.story
		local wish = Kyuti.wish(self.lean)
		local against = wish ~= nil and (wish == "give") ~= (road == "farm")
		self.choice = Kyuti.decide(road, self.lean)
		s.ask = nil
		told(self, "fork", { road = road, wish = wish, choice = self.choice })
		if against then
			H.say(self, Kyuti.AGAINST[road], "nika")
		end
		if self.choice == "back" then
			-- the rest is told at the farm
			self.tale = { id = s.id, n = s.n, leg = self.leg, step = s.def.farm, more = true }
			told(self, "off", { done = false, more = true })
			self.story = nil
		else
			s.def, s.since, s.line, s.how = s.def.on, self.t + (if against then 1.4 else 0), 1, nil
			s.long, s.part = s.def.long, "on"
			told(self, "part", { part = "on" })
		end
	end
	local function begin(self: any)
		local tale = self.tale
		local def: any = tale.step
		self.story = {
			id = tale.id,
			n = tale.n,
			def = def,
			since = self.t,
			phase = self.phase,
			leg = self.leg,
			line = 1,
			long = def.long,
			left = 0,
			lean = self.lean,
			said = {},
			part = if tale.more then "farm" else nil,
		}
		self.tale = nil
		if self.actors then
			for _, r in self.riders do
				if self.actors[r.rider.kid] then
					r.busy = math.max(r.busy, self.t + def.long + Stories.TAIL)
				end
			end
		end
		told(self, "on", { part = self.story.part, back = def == Stories.LIST[tale.id][tale.n].back or nil })
		if def.order then
			H.say(self, Kyuti.WISH[Kyuti.wish(self.lean) or "none"], "nika")
		end
	end
	-- everybody of the step is where the step needs them
	local function present(self: any): boolean
		local step: Step = self.tale.step
		if step.off then
			for _, kid in step.off do
				local home = false
				for _, h in self.home do
					home = home or h.kid == kid
				end
				if not home then
					return false
				end
			end
			return true
		end
		for _, part in step.cast or {} do
			for _, kid in part.kids do
				local there = false
				for _, r in self.riders do
					if r.rider.kid == kid and not r.alien and not (r.want or r.up or r.arms or r.frozen or r.loo) then
						there = self.t > r.busy
					end
					-- (at the dock they have just got off)
				end
				for _, h in self.home do
					there = there or step.at == "dock" and h.kid == kid
				end
				if not there then
					return false
				end
			end
		end
		return true
	end
	local function busy(self: any): boolean
		return self.danger ~= nil or self.waving == true or self.boss ~= nil
	end
	local function run(self: any, dt: number)
		local s = self.story
		local def: Step, t = s.def, self.t - s.since
		if self.phase ~= s.phase or self.leg ~= s.leg or busy(self) or t > s.long then
			over(self)
			return
		end
		local line = def.says[s.line]
		if line and t >= line[1] and not s.how then
			s.line += 1
			H.say(self, line[2], line[3])
		end
		local ask = def.ask
		if ask and not s.how then
			local open = t >= ask[1] and t < ask[2]
			if open ~= (s.ask ~= nil) then
				s.ask = if open then ask[3] else nil
				s.what = ask[3]
				told(self, "ask", { what = s.ask })
			end
			if s.ask == "left" then
				local m = self.driver and self.members[self.driver]
				s.left = if m and m.steer < -0.3 then s.left + dt else 0
				if s.left > 0.35 then
					answered(self, "left", self.driver)
				end
			elseif s.ask == "slow" then
				local m = self.driver and self.members[self.driver]
				s.left = if m and m.slow then s.left + dt else 0
				if s.left > 0.7 then
					answered(self, "slow", self.driver)
				end
			elseif s.ask == "dark" then
				s.left = if self.lit then 0 else s.left + dt
				if s.left > 4.2 then
					answered(self, "dark", nil)
				end
			elseif s.ask == "talk" then
				talks(self, t)
			end
			if s.ask == "fork" then
				local m = self.driver and self.members[self.driver]
				local steer = if m then m.steer else 0
				-- not before she has said it
				s.left = if t > 1.4 and steer < -0.3 then s.left + dt else 0
				if s.left > 0.35 then
					forked(self, "farm")
					return
				elseif t > ask[2] - 0.3 then
					forked(self, "on")
					return
				end
			end
		end
		local reply = if s.how and def.after then def.after[s.how] else nil
		if reply and not s.replied and self.t - s.answered >= reply[1] then
			s.replied = true
			H.say(self, reply[2], reply[3])
		end
		if not def.needs and t >= def.keep then
			done(self)
		end
	end
	-- what the town says about it: once on some trips, on a road where nothing else is
	local function gossips(self: any)
		local trip, seed = self.plan.trip, self.plan.seed
		if self.gossip or trip < 4 or self.hushed or self.t < self.speech then
			return
		elseif trip == Stories.LAST + 1 and self.phase == "road" and self.t - self.since > 2 then
			self.gossip = true -- the morning after: a round burned ring in the grass
			H.say(self, "t20_boss", "boss")
			return
		end
		if trip > Stories.LAST and Small.thread(trip, self.stories, many) == nil then
			if (trip + seed) % 2 ~= 0 then
				return
			end
			-- everything is told: how are they?
			if self.phase == "road" and self.leg > 2 and free(self, self.leg) and self.t - self.since > 6 then
				self.gossip = true
				H.say(self, Small.AFTER[(trip + seed) // 2 % #Small.AFTER + 1], "radio")
			end
			return
		end
		if (trip + seed) % 3 ~= 0 then
			return
		end
		local station = self.phase == "trouble" and self.work and self.work.id == "petrol"
		local quiet = self.phase == "road" and self.leg > 2 and free(self, self.leg) and self.t - self.since > 6
		if
			station and self.t - self.since > 5
			or quiet and not self.story and not (self.tale and self.tale.leg == self.leg)
		then
			self.gossip = true
			local list = if station then Kyuti.TOWN.june else Kyuti.TOWN.radio
			H.say(self, list[(trip + seed) // 3 % #list + 1], if station then "june" else "radio")
		end
	end
	-- One of the crew tells somebody what they all saw. Nobody believes it
	local function tells(self: any, m: any): boolean
		local n = self.saw
		local spots = Stories.spots(self.bus)
		local to: string? = nil
		if not n or self.sworn then
			return false
		elseif self.phase == "workshop" and H.near(self, m, spots.marge, 9) then
			to = "marge"
		elseif self.boss and H.near(self, m, self.boss.at, 7) then
			to = "boss"
		elseif
			self.phase == "trouble"
			and self.work
			and self.work.id == "petrol"
			and H.near(self, m, spots.june, 10)
		then
			to = "june"
		end
		if not to then
			return false
		end
		m.did = self.t
		self.saw = nil
		local list = Kyuti.TELL[to]
		local cocoa = to == "marge" and self.fakes ~= nil
		told(self, "tell", { id = "sky", n = n, by = m.user, to = to, cocoa = cocoa or nil })
		if cocoa then
			if not m.item then
				H.carry(self, m, "cocoa")
			end
		else
			self.sworn = {
				at = self.t + (if to == "marge" then Kyuti.SLOW[n] else 0.7),
				line = list[(n - 1) % #list + 1],
				by = to,
			}
		end
		return true
	end
	local function answers(self: any)
		if self.sworn and self.t >= self.sworn.at then
			H.say(self, self.sworn.line, self.sworn.by)
			self.sworn = nil
		end
	end
	-- in the hall
	function Piece.rest(self: any)
		answers(self)
		if self.story then
			run(self, 0)
		elseif self.tale and self.tale.leg == 0 and self.t > self.hallAt and not self.ropeAt then
			begin(self)
		end
	end
	function Piece.step(self: any, dt: number)
		answers(self)
		local kind = self.leg > 0 and self.plan.legs[self.leg].stop.kind
		if self.story then
			run(self, dt)
		elseif self.tale and self.tale.leg == self.leg and not busy(self) and not self.hushed then
			local cast = self.tale.step.cast ~= nil
			local at = self.tale.step.at
			local road = at == "road" or at == "boat" or at == "shelter" and kind ~= "shelter"
			-- a kid who sits there already needs no time to come in
			local soon = if cast and road then 0.3 else 1
			local l = self.plan.legs[self.leg]
			-- first the lever
			local lever = road
				and rest(self, l)
				and (self.pullTo or H.length(self) - self.dist > Stories.REST * self.bus.DRIVE)
			if
				not lever
				and self.phase == (if road then "road" else "stop")
				and self.t - self.since > soon
				and present(self)
			then
				begin(self)
			end
		end
		gossips(self)
		if self.phase ~= "stop" then
			return
		end
		local since = self.t - self.since
		if self.aboard and not self.story and kind ~= "school" and since > 1 then
			self.aboard = nil
			told(self, "leaves", { id = "trainee", n = 0 })
		end
		local n = if kind == "school" and since > 2.5
			then self.friendly
			elseif self.benno and kind == "home" and self.plan.legs[self.leg].stop.home == Kyuti.FARM then self.guests
			elseif kind == "lantern" and since > 1.5 then 0
			else self.guests
		if n ~= self.guests then
			self.guests = n
			told(self, "guests", { id = "fakes", n = n, benno = self.benno or nil })
			if n > 0 and not self.story and not self.tale then
				H.say(self, "t20_end_b2", "guest")
			end
		end
	end
	function Piece.use(self: any, m: any, kind: string, _: number?, answer: string): boolean?
		if kind ~= "story" then
			return nil
		end
		local s = self.story
		local what = s and s.ask
		local ok = false
		if answer == "tell" then
			ok = tells(self, m)
		elseif what == "talk" then
			ok = ANSWERS.talk[answer] == true and advice(self, m, answer)
		elseif what and ANSWERS[what][answer] and H.near(self, m, where(self, what), 8) then
			m.did, ok = self.t, true
			answered(self, answer, m.user)
		end
		if ok then
			return true
		else
			H.tell(self, "no", { job = "story:" .. answer }, m.user)
		end
		return true
	end
	function Piece.state(self: any, state: any)
		local s = self.story
		state.stories, state.fakes = table.clone(self.stories), self.fakes
		state.lean, state.choice, state.saw = self.lean, self.choice, self.saw
		state.story = s
				and {
					id = s.id,
					n = s.n,
					ask = s.ask,
					how = s.how,
					part = s.part,
					back = s.def == Stories.LIST[s.id][s.n].back or nil,
				}
			or nil
		state.benno, state.helper = self.benno or nil, self.helper or nil
		state.aboard, state.guests = self.aboard, self.guests
		state.tale = self.tale and { id = self.tale.id, n = self.tale.n, leg = self.tale.leg } or nil -- so that it can be carved beforehand
	end
	-- the tester panel: the next step of this story, now
	function Piece.test(self: any, what: string, value: any): boolean?
		if what == "tale" and self.tale then
			Stories.jump(self, H, self.tale)
			return true
		end
		local list = what == "story" and Stories.LIST[value]
		if not list then
			return nil
		end
		local n = math.min((self.stories[value] or 0) + 1, #list)
		local def = Stories.step(value, n, self.choice)
		if not def or self.phase == "over" then
			return true
		end
		local cast, leg = nil, nil
		if def.cast then
			-- Nobody can get another name in the middle of a trip: the server has looked for one that has them all
			leg = if self.tale and self.tale.id == value then self.tale.leg else nil
		else
			cast, leg = casting(self, def, true)
		end
		if not leg then
			return true
		end
		if self.story then
			over(self)
		end
		local tale = { id = value, n = n, leg = leg, cast = cast, step = def }
		stage(self, tale)
		Stories.jump(self, H, tale)
		self.tale = tale
		return true
	end
	return Piece
end

return Stories
