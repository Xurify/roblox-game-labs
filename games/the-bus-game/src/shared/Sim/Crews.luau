--!strict
--[[ Crews: simulated players. They only use what a real one can see and hear (wishes, cards, lamps, two of the same kid, what the
mirror tells the driver), walk as fast as a player, take time to notice, and make mistakes. They talk: what one knows, all know a
moment later. Used by the tests, by scripts/fair and, as friends, by the tester panel.
  Crews.bot(run, user, style, seed) -> bot      styles: sharp, careful, careless, random (grabs anybody), idle, spoiler
  bot:hear(topic, data), bot:step(dt); bot.at, bot.face
  Crews.play(o) -> result                       a whole run, see there ]]
local CrewLater = require("./CrewLater")
local CrewShelf = require("./CrewShelf")
local Keepsakes = require("./Keepsakes")
local Mess = require("./Mess")
local Papers = require("./Papers")
local Profile = require("./Profile")
local Rng = require("./Rng")
local Kyuti = require("./Kyuti")
local Run = require("./Run")
local Tune = require("./Tune")
local Stories = require("./Stories") :: any

local Crews = {}

type Style = {
	see: number, -- seconds until it notices something
	card: number, -- how likely it sees that a card is fake
	hit: number, -- how well it steers
	watch: number, -- sees into what an alien changes
	sure: number, -- grabs with so much evidence
	know: number, -- knows the rule of a danger
	glance: number, -- looks at the card of a kid without a reason, each time it thinks about what to do
	trick: number?, -- knows the mug under the fire. Not said: half as often as the rules
	tidy: number, -- how often it cleans the bus before it drives off again
	brave: number, -- drinks a mug itself or sings when its courage is below this
}
Crews.STYLES = {
	careful = {
		see = 0.9,
		card = 0.8,
		hit = 0.9,
		watch = 0.35,
		sure = 1,
		know = 0.92,
		glance = 0.006,
		tidy = 1,
		brave = 55,
	},
	careless = {
		see = 2.6,
		card = 0.35,
		hit = 0.55,
		watch = 0.15,
		sure = 0.7,
		know = 0.5,
		glance = 0,
		tidy = 0.35,
		brave = 25,
	},
	-- plays every evening: notices at once, reads every card, knows every rule
	sharp = {
		see = 0.45,
		card = 0.95,
		hit = 0.98,
		watch = 0.6,
		sure = 1,
		know = 1,
		glance = 0.012,
		tidy = 1,
		brave = 60,
	},
	random = { see = 0.9, card = 0, hit = 0.9, watch = 0, sure = 0, know = 0.92, glance = 0, tidy = 0.35, brave = 55 },
	idle = { see = 1e9, card = 0, hit = 0, watch = 0, sure = 1, know = 0, glance = 0, tidy = 0, brave = 0 },
	spoiler = { see = 1, card = 0, hit = 0, watch = 0, sure = 0, know = 0, glance = 0, tidy = 0, brave = 0 },
} :: { [string]: Style }

-- what the crew knows together. One for every run
type Crew = {
	claims: { [string]: { [number]: boolean } },
	chase: { id: number, at: any, t: number }?,
	hint: { [string]: number }, -- evidence: "12" a passenger, "t140" a thing
	right: { [string]: boolean }, -- its card was right, which says little from trip 11 on: only what it does counts now
	honest: { [string]: boolean },
	alert: number, -- somebody is on board who does not belong
	seen: { [number]: boolean },
	knows: { [string]: boolean },
	twins: any,
	looks: { [number]: { sick: boolean } }, -- a shivering kid: what they take it for
	thief: number?, -- somebody saw it take something
}
local crews: { [any]: Crew } = setmetatable({}, { __mode = "k" }) :: any
local function crewOf(run: any): Crew
	local old = crews[run]
	if old then
		return old
	end
	local c: Crew =
		{ claims = {}, hint = {}, right = {}, honest = {}, alert = 0, seen = {}, knows = {}, twins = nil, looks = {} }
	crews[run] = c
	return c
end

local RIGHT = 2 -- so much has a kid with a right card to have done before a bot takes it for a fake
local function flat(a: any, b: any): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

type Task = { key: string, at: any, value: number, most: number?, pair: boolean?, run: (Bot) -> () }
local Bot = {}
Bot.__index = Bot
export type Bot = {
	tales: boolean?,
	run: Run.Run,
	user: number,
	style: Style,
	name: string,
	rng: Rng.Rng,
	crew: Crew,
	bus: any,
	unit: any, -- one stud to the right
	at: any,
	face: any,
	path: { any },
	task: string?,
	value: number?,
	co: thread?,
	think: number,
	idle: number, -- so long it has had nothing to do
	away: number?, -- alone: it does not go back to the wheel before
	arms: boolean,
	-- at the wheel
	dodged: any,
	dodge: boolean?,
	shave: any,
	good: boolean?,
	station: any,
	walker: any,
	stopsFor: boolean?,
	tidies: { [any]: boolean }, -- does it clean before this trip?
	plain: boolean?, -- leaves every kid that wants to draw alone
	broken: string?,
	fixes: boolean?,
	turns: boolean?, -- it wants to go in there
	stops: boolean?,
	press: { job: string, at: number }?, -- its paw is on the way to a switch of the panel
	vote: number?, -- at the wheel on trip 20: when it reaches for a lever
	look: number, -- when it looks at the panel again
	counts: number, -- until then it is sure that it has counted the lamps
	idles: boolean?, -- at the wheel with nothing to steer round and nothing to press

	switch: (Bot) -> (string?, boolean?),
	hear: (Bot, string, any) -> (),
	step: (Bot, number) -> (),
	stop: (Bot) -> (),
	tasks: (Bot) -> { Task },
}

function Crews.bot(run: any, user: number, style: string, seed: number): Bot
	local self: Bot = setmetatable({}, Bot) :: any
	self.run, self.user, self.style, self.name = run, user, Crews.STYLES[style], style
	self.rng = Rng.new(seed)
	self.crew = crewOf(run)
	self.bus = run.bus
	self.unit = (self.bus.HANDLES[2] - self.bus.HANDLES[1]) / 12
	self.at = self.bus.IN
	self.face = self.unit * -1
	self.path = {}
	self.think, self.idle, self.arms = 0, 0, false
	self.look, self.counts = 0, 0
	self.tidies = setmetatable({}, { __mode = "k" }) :: any
	return self
end

function Bot.near(self: Bot, at: any, range: number): boolean
	return flat(self.at, at) < range
end
-- a place where a person can stand to reach something there
local function floor(self: Bot, at: any): any
	local bus = self.bus
	if math.abs(at.X) > bus.WIDTH / 2 then
		return at
	end
	return at + self.unit * (bus.stand(at).X - at.X)
end

-- ---------------------------------------------------------------- what it sees and hears
local function evidence(self: Bot, at: any, most: number)
	if self.name == "random" then
		return -- looks at nothing, grabs anybody
	end
	-- the ones that sit or stand nearest to where it happened
	local trip, crew = self.run.trip, self.crew
	local near = {}
	for id, r in trip.riders do
		table.insert(near, { key = tostring(id), d = flat(self.bus.SEATS[r.seat].at.Position, at) })
	end
	for _, th in trip.things do
		table.insert(
			near,
			{ key = "t" .. th.id, d = flat(self.bus.THINGS[th.spot], at) + (if th.spot == 1 then 3 else 0) }
		)
	end
	table.sort(near, function(a: any, b: any)
		return a.d < b.d
	end)
	for i = 1, math.min(2, #near) do
		if near[i].d < 5 then
			local k = if i == 1 then most else most * 0.4
			if not crew.honest[near[i].key] then
				crew.hint[near[i].key] = (crew.hint[near[i].key] or 0) + k
			end
		end
	end
end
function Bot.hear(self: Bot, topic: string, d: any)
	local crew, trip = self.crew, self.run.trip
	local style = self.style
	local sharp = style.see < 100
	CrewLater.hear(crew, topic, d, trip.t)
	if topic == "take" or topic == "sneak" then
		-- the bag rustles, and there is a clean patch where the thing was
		-- whoever drives sees it in the mirror at best, and nobody sees the other end of the bus
		local mine = Bot.me(self)
		local at = d.at or self.run.trip.bus.IN
		local sees = mine
			and mine.at
			and (if self.run.trip.driver == self.user then 0.4 elseif flat(mine.at, at) < 20 then 1 else 0.3)
		if not crew.thief and self.rng:chance(style.card * (sees or 0) * (if topic == "take" then 0.8 else 0.6)) then
			crew.thief = d.id
		end
	elseif topic == "back" or topic == "lost" then
		crew.thief = nil
	elseif topic == "state" then
		if d.state.phase == "workshop" and d.state.boxed == 0 and #d.state.riders == 0 then
			crew.hint, crew.honest, crew.alert, crew.chase, crew.seen, crew.twins = {}, {}, 0, nil, {}, nil
			crew.looks, crew.right = {}, {}
		end
		Bot.stop(self)
	elseif topic == "phase" then
		Bot.stop(self)
		if d.phase ~= "road" then
			crew.twins = nil
		end
	elseif topic == "curl" and d.user == self.user then
		Bot.stop(self)
	elseif topic == "wheel" then
		if d.user ~= self.user and (self.task == "drive" or self.task == "relieve") then
			Bot.stop(self)
		end
	elseif topic == "rope" and d.user == self.user then
		self.at = if d.how == "back" then self.bus.BACK_LOCK.Position else self.bus.IN
		Bot.stop(self)
	elseif topic == "pop" then
		crew.alert = trip.t
	elseif topic == "change" and sharp then
		crew.alert = trip.t
		local key = if d.thing then "t" .. d.thing.id else tostring(d.id)
		crew.hint[key], crew.honest[key], crew.right[key] = 0, nil, nil
		if self.at.X < 9 and self.rng:chance(style.watch) then
			crew.hint[key] = 1.5
		end
	elseif topic == "eye" then
		if self.rng:chance(style.card) then
			evidence(self, d.at, 0.6)
			crew.alert = trip.t
		end
	elseif topic == "fiddle" and d.step == "go" and sharp then
		-- somebody runs to the panel, bent over: whoever looks that way knows enough. The driver sees it in the mirror
		if self.rng:chance(style.card * (if trip.driver == self.user then 0.6 else 0.45)) then
			crew.hint[tostring(d.id)] = (crew.hint[tostring(d.id)] or 0) + 1.2
			crew.alert = trip.t
		end
	elseif topic == "mischief" and sharp and self.at.X < 9 and self.rng:chance(0.5) then
		evidence(self, d.at, 0.25)
		crew.alert = trip.t
	elseif topic == "slip" and sharp and self.at.X < 9 and self.name ~= "random" then
		-- a feeler over a cap is hard to miss, a flap of paper is not. Whoever drives sees little of either
		local sees = style.card
			* (if d.sign == "feeler" then 0.5 else 0.25)
			* (if trip.driver == self.user then 0.4 else 1)
		if self.rng:chance(sees) then
			crew.hint[tostring(d.id)] = 2 -- no kid has that: nobody has to try it out with a blanket first
			crew.alert = trip.t
		end
	elseif topic == "bold" and not d.off and sharp and self.at.X < 9 and self.name ~= "random" then
		if d.step == "lamp" and self.rng:chance(style.card * 0.5) then
			evidence(self, self.bus.LAMPS[d.n], 0.4)
		elseif d.step == "scare" and d.id and self.rng:chance(style.card * 0.5) then
			crew.hint[tostring(d.id)] = (crew.hint[tostring(d.id)] or 0) + 0.7
		elseif d.step == "front" then
			-- a kid that walks to the wheel by itself: nobody who looks up has to think about that
			crew.hint[tostring(d.id)] = 5
		end
	elseif topic == "squeak" and sharp and self.rng:chance(0.4) then
		evidence(self, d.at, 0.3)
	elseif topic == "odd" then
		crew.hint[tostring(d.id)] = 5
		crew.alert = trip.t
	elseif topic == "want" and not d.want then
		crew.looks[d.id] = nil
	elseif topic == "ail" then
		-- it was the other one
		local look = crew.looks[d.id]
		if look then
			look.sick = d.item == "blanket"
		end
	elseif
		topic == "care" and (d.item == "cocoa" or d.item == "blanket" or d.item == "medicine" or d.item == "water")
		or topic == "wrong" and d.id
	then
		crew.honest[tostring(d.id)] = true
		crew.hint[tostring(d.id)] = nil
	elseif topic == "plop" then
		crew.chase = { id = d.id, at = d.at, t = trip.t }
		crew.hint[tostring(d.id)] = nil
	elseif topic == "hop" then
		crew.chase = { id = d.id, at = d.to, t = trip.t }
	elseif topic == "got" or topic == "boxed" then
		crew.chase = nil
	elseif topic == "twins" then
		crew.twins = d
	elseif topic == "danger" and d.step == "wrong" then
		-- the next time somebody remembers
		if self.rng:chance(0.45) then
			crew.knows[d.id] = true
		end
	end
end

-- ---------------------------------------------------------------- moving
function Bot.go(self: Bot, to: any, close: number?)
	local bus = self.bus
	to = floor(self, to)
	self.path = {}
	local outside = math.abs(self.at.X) > 8
	local goes = math.abs(to.X) > 8 or math.abs(to.Z) > 24
	if math.abs(self.at.Z) > 24 then
		outside = true
	end
	if outside ~= goes then
		if outside then
			table.insert(self.path, bus.STEP_OUT.Position)
			table.insert(self.path, bus.IN)
		else
			table.insert(self.path, bus.IN)
			table.insert(self.path, bus.STEP_OUT.Position)
		end
	end
	table.insert(self.path, to)
	while #self.path > 0 do
		if close and #self.path == 1 and flat(self.at, to) < close then
			self.path = {}
			break
		end
		coroutine.yield()
	end
end
local function sleep(self: Bot, seconds: number)
	local till = self.run.now + seconds
	while self.run.now < till do
		coroutine.yield()
	end
end
function Bot.act(self: Bot, topic: string, a: any?, b: any?)
	self.run:act(self.user, topic, a, b)
end
function Bot.me(self: Bot): any
	return self.run.trip.members[self.user]
end
function Bot.hold(self: Bot, job: string, most: number, on: () -> boolean)
	Bot.act(self, "hold", job, true)
	local till = self.run.now + most
	while on() and self.run.now < till do
		coroutine.yield()
	end
	Bot.act(self, "hold", job, false)
end
function Bot.stop(self: Bot)
	if self.task then
		local c = self.crew.claims[self.task]
		if c then
			c[self.user] = nil
		end
	end
	self.task, self.co, self.path = nil, nil, {}
	self.think = 0
end

-- ---------------------------------------------------------------- what there is to do
local MOVES = { go = Bot.go, act = Bot.act, sleep = sleep, me = Bot.me }

local function home(bus: any, item: string): any
	return if item == "blanket"
		then bus.BLANKETS.Position
		elseif item == "rag" then bus.CLOTH.Position
		elseif item == "medicine" then bus.MEDICINE.Position
		else bus.BROOM.Position
end
local function fetch(self: Bot, item: string)
	local bus, trip = self.bus, self.run.trip :: any
	if Bot.me(self).item == item then
		return
	end
	if item == "cocoa" then
		local n = if trip.gone.mug2 or trip.mugs[1] >= trip.mugs[2] and not trip.gone.mug1 then 1 else 2
		Bot.go(self, bus.TEA.Position)
		if trip.mugs[n] < 1 then
			Bot.act(self, "use", "mug:" .. n)
			local till = trip.t + 4
			while trip.mugs[n] < 1 and trip.t < till do
				coroutine.yield()
			end
		end
		sleep(self, 0.2)
		Bot.act(self, "use", "mug:" .. n)
	elseif item == "blanket" and trip.rack and trip.rack.dry < 1 and CrewShelf.parked(trip, item) then
		local th = CrewShelf.parked(trip, item)
		Bot.go(self, bus.SHELVES[th.n] or th.at)
		sleep(self, 0.3)
		Bot.act(self, "use", "pick:" .. th.id)
	elseif item == "water" then
		Bot.go(self, bus.PUMP.Position)
		sleep(self, 0.2)
		Bot.act(self, "use", "jug")
	else
		Bot.go(self, home(bus, item))
		sleep(self, 0.2)
		Bot.act(self, "use", item)
	end
end

-- which switch it would press now, as somebody who looks at the kids and at the lamps of the panel
function Bot.switch(self: Bot): (string?, boolean?)
	local trip = self.run.trip :: any
	local tune, style, now = trip.tune, self.style, trip.plan.trip
	local phase = trip.phase
	if
		not trip.on.panel
		or trip.fuse
		or now < tune.HEAT_FROM
		or phase ~= "road" and phase ~= "stop" and phase ~= "caught" and phase ~= "trouble"
	then
		return nil, nil
	end
	local last = CrewLater.switch(self, trip)
	if last then
		return last, last == "bolt" or last == "head"
	end
	local rows: { { cold: boolean, ice: boolean, sweat: boolean } } = {}
	local looks = self.crew.looks
	local used = if trip.motor then 1 else 0
	for n, h in trip.seatHeat do
		rows[n] = { cold = false, ice = false, sweat = false }
		used += if h.on then 1 else 0
	end
	used += if trip.on.cockpit then trip.PIECES.cockpit.draws(trip) else 0
	for _, r in trip.riders do
		local s = self.bus.SEATS[r.seat]
		if s.upper then
			continue
		end
		local x = rows[s.row]
		x.ice = x.ice or r.frozen ~= nil and trip.t - (r.froze or 0) > 1
		if (r.want == "cold" or r.want == "sick") and trip.t - r.since > 2.5 then
			-- from the front both look the same: whoever nobody has looked at yet gets its seat warmed, and one
			-- that still shivers in a warm seat is sick
			local look = looks[r.rider.id]
			local h = trip.seatHeat[s.row]
			if h.on and h.k >= 1 and trip.t - r.since > tune.HEAT_CARE + tune.HEAT_UP + 3 then
				look = { sick = true }
				looks[r.rider.id] = look
			end
			x.cold = x.cold or not (look and look.sick)
		end
		x.sweat = x.sweat or r.sweats == true
	end
	local waste: number? = nil -- a row that is on and does nobody any good
	for n, h in trip.seatHeat do
		if h.on and not rows[n].cold and not rows[n].ice then
			if rows[n].sweat or h.idle > 13 / math.max(style.know, 0.1) then
				return "row:" .. n, nil
			end
			waste = waste or n
		end
	end
	local full = used >= (if trip.parts.fuse4 then tune.POWER_MORE else tune.POWER)
	if full and trip.t > self.counts then
		-- nobody counts lamps every time
		self.counts = trip.t + 12
		if self.rng:chance((1 - style.know) * 0.5) then
			full = false
		end
	end
	local function more(job: string, hurry: boolean?): (string?, boolean?)
		if not full then
			return job, hurry
		elseif waste then
			return "row:" .. waste, hurry
		end
		return nil, nil
	end
	for n, x in rows do
		if x.ice and not trip.seatHeat[n].on then
			return more("row:" .. n, true)
		end
	end
	local open = 0
	for _, w in trip.windows do
		open += if w.open and trip.t - (w.air or -1e9) > tune.AIR * 0.8 then 1 else 0
	end
	local wet = phase == "caught" or trip.waving or trip:under()
	if now >= tune.MOTOR_FROM and open >= (if wet then 1 else 2) and not trip.motor and trip.t >= trip.motorAt then
		return more("shut", wet)
	end
	for n, x in rows do
		if x.cold and not trip.seatHeat[n].on then
			return more("row:" .. n)
		end
	end
	if
		phase == "road"
		and now >= tune.RED_FROM
		and not trip.silly
		and not trip.danger
		and not trip.pullTo
		and self.rng:chance(0.008)
	then
		return "red", nil
	end
	return nil, nil
end
-- the wheel holds by itself for so many seconds more
local function held(self: Bot): number
	local x = (self.run.trip :: any).lock
	return if x then x.till - self.run.trip.t else 0
end
local function mayLock(self: Bot): boolean
	local trip = self.run.trip :: any
	return trip.on.lock and trip.PIECES.lock.may(trip)
end

-- a second pair of paws on these is worth it, for whoever has nothing better to do (Sim/Both). A puddle is wiped up before the
-- second one has walked there
local PAIR: { [string]: boolean } = {
	strap = true,
	up = true,
	lamp = true,
	fuse = true,
	mend = true,
	leak = true,
	sew = true,
	sack = true,
	stay = true,
	cake = true,
	wipe = true,
	pull = true,
}
local LEND = 2.4 -- worth so much to the second one: less than anything that nobody does yet

-- with a friend's kid at the other paw, wherever the friend goes
local function besides(self: Bot, id: number)
	local trip = self.run.trip
	while Bot.me(self).item == "kid" do
		local r = trip.riders[id]
		local lead = r and r.friend == self.user and trip.members[r.arms or 0]
		if not lead or not lead.at then
			return
		end
		if flat(self.at, lead.at) > 3 then
			self.path = { lead.at }
		else
			self.path = {}
		end
		coroutine.yield()
	end
end
-- a card is looked at with empty paws: what it holds goes back to its place
local function empty(self: Bot): boolean
	local bus, item = self.bus, Bot.me(self).item
	if item == "case" or item == "pencil" or item == "picture" then
		Bot.act(self, "use", "letgo")
	elseif item == "water" then
		Bot.go(self, bus.PUMP.Position)
		Bot.act(self, "use", "jug")
	elseif item and (item == "blanket" or item == "medicine" or Mess.TOOLS[item :: string]) then
		Bot.go(self, home(bus, item))
		Bot.act(self, "use", item)
	elseif item == "cocoa" then
		Bot.hold(self, "drink", 3, function()
			return Bot.me(self).item == "cocoa"
		end)
	elseif item == "extinguisher" then
		Bot.act(self, "use", "ext:0")
	elseif item == "candy" then
		Bot.go(self, bus.CANDY_JAR.Position)
		Bot.act(self, "use", "jar")
	end
	return Bot.me(self).item == nil
end
local LATER = { go = Bot.go, act = Bot.act, sleep = sleep, me = Bot.me, empty = empty, hold = Bot.hold }
-- Goes to a kid, looks at its card as long as a person needs, compares it with what sits there, and decides
local function look(self: Bot, id: number)
	local trip, crew, style, key = self.run.trip :: any, self.crew, self.style, tostring(id)
	local free = empty(self)
	local r = trip.riders[id]
	if not free or not r then
		crew.hint[key] = nil
		return
	end
	Bot.go(self, self.bus.SEATS[r.seat].at.Position, 4)
	sleep(self, 0.25)
	if crew.chase then
		return
	end
	Bot.act(self, "use", "check:" .. key)
	local c = trip.checks[self.user]
	if not c or c.id ~= id then
		crew.hint[key] = nil -- it sleeps, or somebody has it by the hand
		return
	end
	sleep(self, 0.7 + style.see * 0.35) -- as long as at the door, and a moment until the card is up
	if trip.checks[self.user] ~= c then
		return
	end
	local grab
	if self.name == "random" or self.name == "spoiler" then
		grab = true
	elseif next(Papers.wrong(r.rider, r.card, Papers.route(trip.plan))) then
		-- side by side it is easier than at the door, and who has seen it change does not need the card
		grab = self.rng:chance((1 + style.card) / 2) or (crew.hint[key] or 0) >= 2
	else
		local seen = crew.hint[key] or 0
		grab = self.rng:chance((1 - style.card) * 0.15)
		if trip.plan.trip >= Tune.CLEVER_FROM then
			-- a right card does not clear it: what it has done stays in mind
			grab = grab or seen >= RIGHT
			crew.right[key] = true
			crew.hint[key] = if grab then nil else seen
		else
			crew.honest[key] = not grab or nil
		end
	end
	if not crew.right[key] then
		crew.hint[key] = nil
	end
	Bot.act(self, "use", (if grab then "grab:" else "leave:") .. key)
	sleep(self, 0.3)
end

local function grabbing(self: Bot, key: string)
	local trip, bus, crew = self.run.trip, self.bus, self.crew
	local function where(): any
		if string.sub(key, 1, 1) == "t" then
			for _, th in trip.things do
				if "t" .. th.id == key then
					return bus.THINGS[th.spot]
				end
			end
			return nil
		end
		local r = trip.riders[tonumber(key) :: number]
		local act = (trip :: any).plot
		if r and act and act.step == "front" and tostring(act.id) == key then
			return (r.alien :: any).at -- on its way to the front, or there
		end
		return r and bus.SEATS[r.seat].at.Position
	end
	local at = where()
	if not at then
		crew.hint[key] = nil
		return
	end
	local id = tonumber(key)
	local r = id and trip.riders[id]
	local act, fiddler = (trip :: any).plot, (trip :: any).fiddler
	local walks = act and act.step == "front" and act.id == id or fiddler and fiddler.id == id
	if id and r and not r.up and not walks then
		look(self, id)
		return
	end
	Bot.go(self, at, 5)
	sleep(self, 0.25)
	if crew.chase then
		return
	end
	Bot.act(self, "use", "grab:" .. key)
	crew.hint[key] = nil
	sleep(self, 0.3)
end

-- the other paw is free, and somebody else sleeps here, too: wake it and take it along
local function second(self: Bot, trip: any)
	for id, r in trip.riders do
		local claims = self.crew.claims["sleep" .. id]
		local theirs = claims ~= nil and next(claims) ~= nil
		if r.up and (r.want == "asleep" or r.woke) and not r.arms and not r.alien and not theirs then
			Bot.go(self, self.bus.SEATS[r.seat].at.Position)
			sleep(self, 0.3)
			if r.want == "asleep" then
				Bot.hold(self, "kid:" .. id, 4, function()
					return r.want == "asleep"
				end)
			end
			sleep(self, 0.2)
			Bot.act(self, "use", "take:" .. id)
			return
		end
	end
end
-- A kid wants to draw, or is at it. Nothing here is urgent: it is what one does when nobody needs anything
local function drawing(self: Bot, add: (string, any, number, (Bot) -> (), number?) -> ())
	local trip, bus = self.run.trip :: any, self.bus
	local s, me = trip.sketch, Bot.me(self)
	if self.plain or not s or not trip.on.draw or trip.phase ~= "road" and trip.phase ~= "stop" then
		return
	end
	if trip.waving or trip.danger or trip.lead < 14 then
		return
	end
	local function seat(id: number): any
		local r = trip.riders[id]
		return r and bus.SEATS[r.seat].at.Position
	end
	local idle = true
	for _, p in s.pages do
		local id, at, key = p.id, seat(p.id), "draw" .. p.id
		idle = idle and p.step ~= "asks" and p.step ~= "draws"
		if p.step == "taken" and p.by == self.user or p.step == "shows" and at and (p.id + trip.plan.seed) % 3 > 0 then
			-- two of three are hung up, the third one is for the family
			add(key, at or self.at, 3.4, function()
				if p.step == "shows" then
					Bot.go(self, seat(id) or self.at)
					sleep(self, 0.8)
					Bot.act(self, "use", "draw:" .. id)
				end
				local walls = Keepsakes.walls(trip.keepHave)
				local place = walls[1 + id % #walls]
				if Bot.me(self).item == "picture" then
					Bot.go(self, bus.KEEPS[place].at.Position)
					sleep(self, 0.4)
					Bot.act(self, "use", "hang:" .. place)
				end
			end)
		elseif not at or p.hush then
			continue
		elseif p.step == "asks" and p.join then
			add(key, at, 4, function()
				Bot.go(self, seat(id) or self.at)
				sleep(self, 0.4)
				Bot.act(self, "use", "draw:" .. id)
			end)
		elseif p.step == "asks" and (s.case.at ~= "hand" or s.case.user == self.user) then
			add(key, at, 5.2, function()
				if Bot.me(self).item ~= "case" then
					local from = if s.case.at == "seat" then bus.SEATS[s.case.seat].at.Position else bus.CASE.Position
					Bot.go(self, from)
					sleep(self, 0.3)
					Bot.act(self, "use", "case")
				end
				Bot.go(self, seat(id) or self.at)
				sleep(self, 0.3)
				Bot.act(self, "use", "draw:" .. id)
			end)
		elseif p.need == "color" and (s.pencil or me.item == "pencil") then
			add(key, at, 3.8, function()
				if Bot.me(self).item ~= "pencil" and s.pencil then
					Bot.go(self, s.pencil.at)
					sleep(self, 0.5)
					Bot.act(self, "use", "pencil")
				end
				Bot.go(self, seat(id) or self.at)
				sleep(self, 0.3)
				Bot.act(self, "use", "draw:" .. id)
			end)
		elseif p.need == "sharp" then
			add(key, at, 3.8, function()
				Bot.go(self, seat(id) or self.at)
				Bot.hold(self, "sharpen:" .. id, 3, function()
					return p.need == "sharp"
				end)
			end)
		elseif p.need == "light" then
			add(key, at, 3.8, function()
				Bot.go(self, seat(id) or self.at)
				sleep(self, 0.3)
				Bot.act(self, "use", "reading:" .. id)
			end)
		elseif p.need == "pose" then
			add(key, at, 3.6, function()
				Bot.go(self, seat(id) or self.at, 4)
				sleep(self, trip.tune.DRAW_POSE + 0.4)
			end)
		end
	end
	if idle and (me.item == "case" or s.case.at == "seat") then
		-- somebody stands because the case lies on the last free place
		local stands = false
		for _, r in trip.riders do
			stands = stands or r.stands == true and r.seat == s.case.seat
		end
		add("drawcase", bus.CASE.Position, if stands then 9 else 2, function()
			if s.case.at == "seat" then
				Bot.go(self, bus.SEATS[s.case.seat].at.Position)
				Bot.act(self, "use", "case")
			end
			Bot.go(self, bus.CASE.Position)
			if Bot.me(self).item == "case" then
				Bot.act(self, "use", "case")
			end
		end)
	end
end

-- with a sleepy kid by the hand to its front door
local function toDoor(self: Bot, trip: any)
	for _ = 1, 9 do
		if Bot.me(self).item ~= "kid" or trip.phase ~= "stop" then
			return
		end
		Bot.go(self, self.bus.FRONT_DOOR.Position, 3)
		Bot.act(self, "use", "give")
		sleep(self, 0.3)
	end
end
-- nothing comes out of the cocoa machine now, and no mug is ready
local function nothingToDrink(trip: any): boolean
	local fire = trip.danger ~= nil and trip.danger.id == "fire" and trip.danger.step == "here"
	return (fire or trip.t < (trip.noCocoa or 0)) and trip.mugs[1] < 1 and trip.mugs[2] < 1
end
function Bot.tasks(self: Bot): { Task }
	local trip, bus, crew, style = self.run.trip, self.bus, self.crew, self.style
	local list: { Task } = {}
	local people = #trip.order
	local me = Bot.me(self)
	local phase = trip.phase
	local function add(key: string, at: any, value: number, run: (Bot) -> (), most: number?)
		table.insert(list, { key = key, at = at, value = value, run = run, most = most })
	end
	local function drive(value: number)
		if (self.away or 0) > self.run.now then
			value = 0.5 -- it has only just got up, because somebody needs it
		end
		if held(self) > 3.2 then
			value = 0.5 -- the wheel is locked: no hurry before the sign
		end
		-- a friend who only stands on the pedal is relieved
		local lazy = trip.driver ~= self.user and trip:lazy() and trip.pedal > 0
		if (trip.t < (me.barred or 0)) and people > 1 then
			return
		end
		if not trip.driver or lazy then
			add(if lazy then "relieve" else "drive", bus.DRIVER.Position, value, function()
				Bot.go(self, bus.DRIVER.Position)
				Bot.act(self, "wheel", true)
				coroutine.yield()
				while trip.driver == self.user do
					coroutine.yield()
				end
			end)
		end
	end
	if me and me.item == "kid" then
		local id = me.itemId
		local r = trip.riders[id]
		if r and r.friend == self.user then
			add("along" .. id, self.at, 100, function()
				besides(self, id)
			end)
		elseif phase == "stop" and r and r.up then
			add("sleep" .. id, bus.FRONT_DOOR.Position, 100, function()
				if me.inside then
					CrewShelf.fetch(self, trip, id, MOVES)
				end
				toDoor(self, trip)
			end)
		elseif r and ((r :: any).rove or (r :: any).homeward and people > 1) then
			-- back to its seat, paw in paw
			add("home" .. id, bus.SEATS[r.seat].at.Position, 100, function()
				Bot.go(self, bus.SEATS[r.seat].at.Position)
				sleep(self, 0.5)
				Bot.act(self, "use", "down")
			end)
		elseif phase ~= "stop" then
			-- still by the paw, but the bus has left: back on its seat
			add("lay", self.at, 100, function()
				sleep(self, 0.3)
				Bot.act(self, "use", "down")
			end)
		end
		return list
	end
	if me and me.item == "alien" then
		add("box", bus.LOST_BOX.Position, 100, function()
			Bot.go(self, bus.LOST_BOX.Position)
			sleep(self, 0.2)
			Bot.act(self, "use", "box")
		end)
		return list
	end
	-- one spot after the other, always those for which the tool is in the paws already first
	local function wipe(x: any, value: number)
		local tool = Mess.TOOL[x.what or "water"]
		add("mess" .. x.id, x.at, value + (if me and me.item == tool then 1 else 0), function()
			fetch(self, tool)
			Bot.go(self, x.at)
			Bot.hold(self, "mess:" .. x.id, Mess.seconds(x, nil, trip.tune) + 0.4, function()
				return table.find(trip.mess, x) ~= nil
			end)
			for _, o in trip.mess do
				if Mess.TOOL[o.what or "water"] == tool then
					return
				end
			end
			-- no more of these: it goes back
			Bot.go(self, home(bus, tool))
			Bot.act(self, "use", tool)
		end)
	end
	if phase == "workshop" then
		if self.tidies[trip] == nil then
			self.tidies[trip] = self.rng:chance(style.tidy)
		end
		if self.tidies[trip] and #trip.mess > 0 and not trip.driver then
			for _, x in trip.mess do
				wipe(x, 9)
			end
		else
			drive(5)
		end
		return list
	elseif phase == "over" then
		return list
	end
	-- somebody has lost all courage: open the hood
	for _, u in trip.order do
		local m = trip.members[u]
		if m.curled and u ~= self.user and m.at then
			add("up" .. u, m.at, 32, function()
				Bot.go(self, m.at, 3)
				Bot.hold(self, "up:" .. u, 5, function()
					return m.curled
				end)
			end)
		end
	end
	-- somebody has one of our things in its bag
	local who = crew.thief
	local bag = who and trip.riders[who]
	if who and bag and bag.bag then
		add("bag", bus.SEATS[bag.seat].at.Position, 14, function()
			Bot.go(self, if bag.leaves then bus.IN else bus.SEATS[bag.seat].at.Position, 2)
			sleep(self, 0.3)
			Bot.act(self, "use", "bag:" .. who)
		end)
	end
	-- two people at the cocoa machine are enough, a third one sees that and does something else first
	local queue = 0
	for u, m in trip.members do
		queue += if u ~= self.user and m.at and flat(m.at, bus.TEA.Position) < 4 then 1 else 0
	end
	local full = queue > 1 and me.item ~= "cocoa"
	-- and one's own: a mug, or a song
	if me.courage < style.brave and me.top > me.courage + 5 then
		add("drink" .. self.user, bus.TEA.Position, if full then 1 elseif me.courage < 30 then 15 else 8, function()
			fetch(self, "cocoa")
			Bot.hold(self, "drink", 3, function()
				return me.item == "cocoa"
			end)
		end)
		if trip.sung ~= trip.leg and me.inside then
			add("sing", self.at, if me.courage < 30 then 14 else 7.5, function()
				Bot.hold(self, "sing", 5, function()
					return trip.sung ~= trip.leg
				end)
			end)
		end
	end
	-- the hunt
	local chase = crew.chase
	if chase and trip.t - chase.t < 18 then
		add("chase", chase.at, 30, function()
			while true do
				local c = crew.chase
				if not c or c.id ~= chase.id then
					break
				end
				-- two of them take it from two sides
				local side = 0
				for user in crew.claims.chase or {} do
					if user < self.user then
						side = 5
					end
				end
				local at = floor(self, c.at)
				if side > 0 then
					at += (bus.LOST_BOX.Position - bus.DRIVER.Position) * (side / 40)
				end
				Bot.go(self, at, 2)
				Bot.act(self, "use", "grab:" .. c.id)
				sleep(self, 0.15 + self.rng:next() * 0.3)
			end
		end, 2)
	end
	-- two of the same: anybody who looks can see it
	local first: { [string]: number } = {}
	for id, r in trip.riders do
		if trip.t > r.busy + 5 and not crew.seen[id] then
			local o = first[r.rider.kid]
			if o then
				if self.rng:chance(style.card * 0.04) then
					crew.seen[id], crew.seen[o] = true, true
					for _, x in { id, o } do
						local key = tostring(x)
						if not crew.honest[key] then
							crew.hint[key] = (crew.hint[key] or 0) + 0.55
						end
					end
				end
			else
				first[r.rider.kid] = id
			end
		end
	end
	-- one extinguisher too many
	if #trip.things > 2 and self.rng:chance(style.card * 0.012) then
		for _, th in trip.things do
			if th.spot > 2 then
				crew.hint["t" .. th.id] = 1.2
			end
		end
	end
	local tw = crew.twins
	if tw and trip.twins then
		add("twins", bus.IN, 40, function()
			local pick = if (crew.hint[tostring(tw.a)] or 0) > (crew.hint[tostring(tw.b)] or 0)
					or crew.honest[tostring(tw.b)]
				then tw.a
				else tw.b
			if not crew.hint[tostring(tw.a)] and not crew.hint[tostring(tw.b)] and self.rng:chance(0.5) then
				pick = tw.a
			end
			Bot.go(self, bus.IN, 5)
			sleep(self, 1.5)
			crew.twins = nil
			Bot.act(self, "use", "grab:" .. pick)
		end)
	end
	if not chase then
		local best, top = nil :: string?, style.sure
		for key, k in crew.hint do
			if k >= (if crew.right[key] then math.max(top, RIGHT) else top) and k > 0 then
				best, top = key, k
			end
		end
		if self.name == "random" and self.rng:chance(0.02) then
			for _, r in trip.riders do
				if self.rng:chance(0.3) then
					best = tostring(r.rider.id)
				end
			end
		end
		if self.name == "spoiler" and self.rng:chance(0.01) then
			for _, r in trip.riders do
				best = tostring(r.rider.id)
			end
		end
		if best then
			local key = best
			-- one that sits at the wheel or holds the door stops everything else
			local act = (trip :: any).plot
			local urgent = act and act.on and tostring(act.id) == key
			add("hunt", if string.sub(key, 1, 1) == "t" then bus.IN else bus.IN, if urgent then 28 else 9, function()
				grabbing(self, key)
			end)
		elseif phase == "road" and not me.item and self.rng:chance(style.glance) then
			for id, r in trip.riders do
				if
					not crew.honest[tostring(id)]
					and not crew.right[tostring(id)]
					and not r.want
					and trip.t > r.busy
				then
					add("glance", bus.SEATS[r.seat].at.Position, 2.2, function()
						look(self, id)
					end)
					break
				end
			end
		end
	end

	CrewLater.tasks(self, trip, add, LATER)
	if phase == "stop" then
		if #trip.queue > 0 or trip.spots[1] or trip.spots[2] or trip.spots[3] then
			add("cards", bus.CARD_SPOTS[2], 12, function()
				local looked = {}
				-- each in front of another card
				Bot.go(self, bus.CARD_SPOTS[(self.user + trip.leg) % 3 + 1] - self.unit * 3)
				while trip.phase == "stop" do
					local any = false
					for spot = 1, 3 do
						local c = trip.spots[spot]
						if c then
							any = true
							if not looked[c.w.rider.id] and trip.t - c.since > 0.8 then
								looked[c.w.rider.id] = true
								sleep(self, 0.5 + self.style.see * 0.35)
								local card = c.w.card
								local p = if card.line then self.style.card else self.style.card * 0.8
								if card.alive and self.rng:chance(p) then
									Bot.act(self, "use", "stop:" .. card.id)
								else
									Bot.act(self, "use", "wave:" .. card.id)
								end
							end
						end
					end
					if not any and #trip.queue == 0 then
						break
					end
					coroutine.yield()
				end
			end, 3)
		end
		if self.at.X > 8 then
			add("in", bus.IN, 3, function()
				Bot.go(self, bus.IN - self.unit * 3)
			end, 9)
		end
		local ready = #trip.queue == 0 and next(trip.spots) == nil and trip.t > trip.offAt + 1
		for _, r in trip.riders do
			ready = ready and not r.up
		end
		if ready then
			drive(13)
		end
	elseif phase == "trouble" then
		local job = trip.work
		if job and job.id == "petrol" and job.done < 1 then
			if not job.flow or (job.k or 0) > 0.9 then
				add("nozzle", bus.PETROL, 14, function()
					Bot.go(self, bus.PETROL, 3)
					Bot.act(self, "use", "nozzle")
				end)
			end
		elseif trip.work and trip.work.done < 1 then
			local handles = bus.FIX[trip.work.id] or bus.HANDLES
			for n = 1, 2 do
				add("work" .. n, handles[n], 14, function()
					Bot.go(self, handles[n])
					Bot.act(self, "hold", "work:" .. n, true)
					while trip.phase == "trouble" and trip.work and trip.work.done < 1 do
						coroutine.yield()
					end
				end)
			end
		elseif self.at.X > 8 or self.at.Z < -24 then
			add("in", bus.IN, 20, function()
				Bot.go(self, bus.IN - self.unit * 3)
			end, 9)
		end
		if trip.work and trip.work.done >= 1 then
			drive(30) -- it is done, and the bus only goes when somebody drives
		elseif people > 1 then
			drive(2)
		end
	elseif phase == "road" then
		drive(if people == 1 then (if trip.lead < 40 or trip.waving then 11 else 6.5) else 16)
		if (trip.waving or (trip.plan.legs[trip.leg].wave and trip.waveNext == 1)) and people > 1 then
			add("arms", bus.IN, 13, function()
				local paws = Bot.me(self).item
				if paws == "case" or paws == "pencil" or paws == "picture" then
					Bot.act(self, "use", "letgo") -- open arms need empty paws
				end
				Bot.go(self, bus.IN - self.unit * 0.5)
				while
					trip.phase == "road"
					and trip.plan.legs[trip.leg].wave
					and trip.plan.legs[trip.leg].wave.kids[trip.waveNext]
				do
					self.arms = true
					coroutine.yield()
				end
				self.arms = false
			end)
		end
	end
	-- the blankets: what lies about damp goes on the rack, the sooner the fewer are left
	local rack = trip.rack
	local dry = if rack then rack.dry + (if CrewShelf.parked(trip, "blanket") then 1 else 0) else 9
	if rack and #rack.damp > 0 and #rack.hang < (if trip.parts.rack5 then 5 else 3) then
		local n = rack.damp[1]
		add("rack", bus.damp(n), if dry < 1 then 7 elseif dry < 2 then 4.5 else 2.5, function()
			Bot.go(self, bus.damp(n))
			sleep(self, 0.2)
			Bot.act(self, "use", "damp:" .. n)
			local mine = Bot.me(self)
			if mine and mine.item == "wet" then
				Bot.go(self, trip.rackAt)
				sleep(self, 0.3)
				Bot.act(self, "use", "rack")
			end
		end)
	end
	local packer = (trip :: any).packer
	if packer and phase ~= "caught" then
		add("stay", bus.IN, 9, function()
			Bot.go(self, bus.IN, 3)
			Bot.act(self, "use", "ext:0")
			Bot.hold(self, "stay:" .. packer, 4, function()
				return (trip :: any).packer == packer
			end)
		end)
	end
	-- a friend has a kid by the paw: take the other one
	if trip.on.paws and not me.item then
		for id, r in trip.riders do
			local lead = r.arms and trip.members[r.arms]
			if lead and lead.item == "kid" and lead.at and not r.friend and lead.user ~= self.user then
				local called = trip.t < ((trip :: any).pawCall or 0)
				add("paw" .. id, lead.at, if called then 60 else 5, function() -- more fun than waiting at the step
					while not r.friend and r.arms == lead.user do
						if flat(self.at, lead.at) < 4 then
							sleep(self, 0.3)
							Bot.act(self, "use", "take:" .. id)
							return
						end
						self.path = { lead.at }
						coroutine.yield()
					end
				end)
			end
		end
	end
	drawing(self, add)
	-- the kids
	for id, r in trip.riders do
		local w = r.want
		if r.frozen then
			-- something warm for it, whatever is nearer. The heating of its row is a switch (Bot.switch)
			if not (r :: any).wrapped and phase ~= "caught" and trip.t - (r :: any).froze > 1 then
				local at = bus.SEATS[r.seat].at.Position
				local what = if me.item == "cocoa" or me.item == "blanket"
					then me.item
					elseif dry < 1 or self.at.Z > 10 and (trip.mugs[1] >= 1 or trip.mugs[2] >= 1) then "cocoa"
					else "blanket"
				add("frozen" .. id, at, 13, function()
					fetch(self, what)
					Bot.go(self, at)
					sleep(self, 0.2)
					Bot.act(self, "use", "kid:" .. id)
				end)
			end
			continue
		end
		if w == "aloft" then
			local at = bus.SEATS[r.seat].at.Position
			add("aloft" .. id, at, 12, function()
				Bot.go(self, at)
				Bot.hold(self, "tug:" .. id, 2, function()
					return r.want == "aloft"
				end)
			end)
			continue
		end
		if (w == "asleep" or r.woke) and trip.on.carry then
			if r.up and not r.arms and phase == "stop" then
				local at = bus.SEATS[r.seat].at.Position
				-- a nudge, then by the hand through the rain to the door
				add("sleep" .. id, at, 13, function()
					Bot.go(self, at)
					sleep(self, 0.3)
					Bot.hold(self, "kid:" .. id, 4, function()
						return r.want == "asleep"
					end)
					Bot.act(self, "use", "take:" .. id)
					if Bot.me(self).item == "kid" then
						-- its own thing goes into the free paw, or another kid does
						if not CrewShelf.fetch(self, trip, id, MOVES) and trip.on.paws then
							second(self, trip)
						end
					end
					toDoor(self, trip)
				end)
			end
			continue
		end
		if w and trip.t - r.since > 0.3 and (not r.up or w == "asleep") then
			local at = bus.SEATS[r.seat].at.Position
			local ill = false
			if (w == "cold" or w == "sick") and trip.plan.trip >= trip.tune.AIL_FROM and trip.on.ail then
				-- the same sign over both: whoever comes near looks at the nose and the cheeks, and may be wrong
				if trip.t < ((r :: any).worse or 0) then
					continue
				end
				local sign = crew.looks[id]
				if not sign then
					sign = { sick = (w == "sick") == self.rng:chance(style.know) }
					crew.looks[id] = sign
				end
				ill = sign.sick
				w = if ill then "sick" else "cold"
			end
			if w == "cold" and dry < 1 and me.item ~= "blanket" then
				continue -- nothing to give yet: hang the damp ones up
			end
			if w == "hot" and (r :: any).sweats and (trip.driver or (trip :: any):under()) then
				continue -- its row is too warm: the switch is nearer, and under water no window helps
			end
			if w == "hot" and phase ~= "caught" then
				local seat = bus.SEATS[r.seat]
				local n = seat.row + (if seat.side == "L" then 0 else 5)
				local tap = trip.danger
				local across = if n > 5 then n - 5 else n + 5
				if
					tap and tap.id == "tapper" and tap.n == n and not tap.kind
					or trip.windows[n].curtain and not trip.windows[across].curtain
				then
					n = across
				end
				-- a kid in the middle of a danger comes before one that is only warm
				local pair = (trip :: any).pair
				local tangled = if pair and pair.kid == id then 3 else 0
				add("want" .. id, at, 6 + tangled + (trip.t - r.since) * 0.12, function()
					Bot.go(self, bus.WINDOWS[n].at.Position)
					sleep(self, 0.2)
					if trip.windows[n].curtain then
						Bot.act(self, "use", "curtain:" .. n)
						sleep(self, 0.3)
					end
					if not trip.windows[n].open then
						Bot.act(self, "use", "window:" .. n)
					end
				end)
			elseif
				w == "thirsty"
				and trip.on.clash
				and trip.plan.trip >= trip.tune.CLASH_FROM
				and nothingToDrink(trip)
			then
				-- it burns, or there is foam in it. A mug held into the flames is a trick that not everybody has found out
				local fire = trip.danger :: any
				if fire and fire.id == "fire" and fire.step == "here" and not fire.burnt and trip.on.kind then
					if fire.trick == nil then
						fire.trick = self.rng:chance(style.trick or style.know * 0.5)
					end
					if fire.trick then
						add("burnt" .. id, bus.TEA.Position, 17, function()
							Bot.go(self, bus.TEA.Position)
							local mine = Bot.me(self)
							if mine.item then
								Bot.act(self, "use", if mine.item == "extinguisher" then "ext:0" else mine.item)
							end
							Bot.act(self, "use", "kind:fire")
							Bot.go(self, at)
							sleep(self, 0.2)
							Bot.act(self, "use", "kid:" .. id)
						end)
					end
				end
			elseif w == "cold" or w == "thirsty" or w == "sick" or w == "dry" then
				add("want" .. id, at, if full and w == "thirsty" then 1 else 6 + (trip.t - r.since) * 0.12, function()
					if trip.plan.trip >= trip.tune.AIL_FROM and w ~= "thirsty" and w ~= "dry" then
						sleep(self, 0.6) -- one look more than for a kid that says what it wants
					end
					fetch(
						self,
						if w == "cold"
							then "blanket"
							elseif w == "dry" then "water"
							elseif ill then "medicine"
							else "cocoa"
					)
					Bot.go(self, at)
					sleep(self, 0.2)
					Bot.act(self, "use", "kid:" .. id)
				end)
			elseif w == "scared" or w == "asleep" or (w == "fight" and id < (r.with or 1e9)) then
				add("want" .. id, at, if phase == "caught" then 12 elseif w == "asleep" then 8 else 7, function()
					Bot.go(self, at)
					Bot.hold(self, "kid:" .. id, 4, function()
						return r.want == w
					end)
				end)
			end
		end
	end
	-- who gets off next and has something to tell at home
	local leg = trip.plan.legs[trip.leg]
	local more = trip :: any
	local meMember = Bot.me(self)
	if
		leg
		and ((more.candy or 0) > 0 or (meMember and meMember.item == "candy"))
		and (phase == "stop" or trip:length() - trip.dist < 700)
	then
		for id, r in trip.riders do
			if r.gripes and #r.gripes > 0 and not r.sweet and more.getsOff(r, leg.stop) then
				local to = if r.up then self.at else bus.SEATS[r.seat].at.Position
				add("candy" .. id, to, 8, function()
					local current = Bot.me(self)
					if not current or current.item ~= "candy" then
						Bot.go(self, bus.CANDY_JAR.Position)
						sleep(self, 0.2)
						Bot.act(self, "use", "jar")
					end
					if not r.up then
						Bot.go(self, to)
					end
					sleep(self, 0.2)
					Bot.act(self, "use", "candy:" .. id)
				end)
			end
		end
	end
	if phase ~= "stop" or trip.lead > 20 then
		for n, win in trip.windows do
			if win.open and trip.t - (win.air or -1e9) > trip.tune.AIR * 0.8 then
				add(
					"window" .. n,
					bus.WINDOWS[n].at.Position,
					if phase == "caught" or (trip :: any):under() then 14 else 5,
					function()
						Bot.go(self, bus.WINDOWS[n].at.Position)
						sleep(self, 0.2)
						Bot.act(self, "use", "window:" .. n)
					end
				)
			end
		end
		if phase == "caught" or trip.t > trip.relit + trip.tune.RELIGHT then
			for n = 1, 10 do
				if not trip.lamps[n] and not trip.gone["lamp" .. n] then
					local both = not trip.lamps[if n % 2 == 1 then n + 1 else n - 1] -- a dark row costs courage
					add("lamp" .. n, bus.LAMPS[n], if phase == "caught" then 10 elseif both then 9 else 5.5, function()
						Bot.go(self, bus.LAMPS[n])
						Bot.hold(self, "lamp:" .. n, 4, function()
							return not trip.lamps[n]
						end)
					end)
					if phase ~= "caught" then
						break
					end
				end
			end
		end
	end
	-- a mug that is ready before somebody asks for it
	if phase == "road" and not trip.danger and queue < 1 then
		for n, mug in trip.mugs do
			if mug == 0 and not trip.filling[n] and not trip.gone["mug" .. n] then
				add("pour" .. n, bus.MUGS[n], if next(trip.riders) then 2.5 else 5, function()
					Bot.go(self, bus.MUGS[n])
					sleep(self, 0.2)
					if trip.mugs[n] == 0 and not trip.filling[n] then
						Bot.act(self, "use", "mug:" .. n)
					end
				end)
			end
		end
	end
	if phase ~= "caught" then
		CrewShelf.tasks(self, trip, me, add, MOVES)
	end
	-- what today's twist asks for
	local today = trip :: any
	-- the panel, when nobody sits beside it
	if not trip.driver and self.run.now > self.look then
		self.look = self.run.now + 0.5
		local job, hurry = Bot.switch(self)
		if job then
			add("panel", bus.PANEL_STAND, if hurry then 14 else 7, function()
				Bot.go(self, bus.PANEL_STAND)
				sleep(self, 0.6) -- it leans in and looks for the switch
				Bot.act(self, "use", job)
				self.look = 0
			end)
		end
	end
	if today.fuse then
		local ice = false
		for _, r in trip.riders do
			ice = ice or r.frozen ~= nil
		end
		add("fuse", bus.FUSE.Position, if ice then 14 else 8, function()
			Bot.go(self, bus.FUSE.Position)
			Bot.hold(self, "fuse", 4, function()
				return today.fuse ~= nil
			end)
		end, if ice then 2 else 1)
	end
	local own = today.owns and today.owns[self.user]
	if own and trip.riders[own.owner] then
		local at = bus.SEATS[trip.riders[own.owner].seat].at.Position
		add("own" .. own.owner, at, 10, function()
			Bot.go(self, at)
			sleep(self, 0.2)
			Bot.act(self, "use", "own:" .. own.owner)
		end)
	elseif today.loose and (not me.item or me.item == "mop") and phase ~= "caught" then
		for _, x in today.loose do
			add("pick" .. x.id, x.at, 4, function()
				Bot.go(self, x.at, 2)
				sleep(self, 0.3)
				Bot.act(self, "use", "pick:" .. x.id)
			end)
		end
	end
	local rover = today.rover
	if rover and (rover.step == "go" or rover.step == "reach") and phase == "road" then
		add("paw", rover.at, 5.5, function()
			while today.rover == rover and rover.step ~= "led" and rover.step ~= "back" do
				if flat(self.at, rover.at) < 4 then
					sleep(self, 0.3)
					Bot.act(self, "use", "paw:" .. rover.id)
					return
				end
				self.path = { floor(self, rover.at) }
				coroutine.yield()
			end
		end)
	end
	local cake = today.cake
	if cake and not cake.done and cake.left > 0 and cake.tilt > 0.4 and phase == "road" then
		add("cake", bus.CAKE, 5 + cake.tilt * 6, function()
			Bot.go(self, bus.CAKE)
			Bot.hold(self, "cake", 3, function()
				return cake.tilt > 0.05
			end)
		end)
	end
	if today.misty and phase == "road" then
		add("wipe", bus.LEVER.Position, 5, function()
			Bot.go(self, bus.LEVER.Position)
			Bot.hold(self, "wipe", 3, function()
				return today.misty
			end)
		end)
	end
	local laps = today.laps
	if laps and phase ~= "caught" and (not me.item or me.item == "bag") then
		local mine = me.item == "bag" and today.bagIn[self.user]
		local to: number? = nil
		local function fits(id: number, owner: number): boolean
			return trip.riders[owner].rider.home == trip.riders[id].rider.home
		end
		if mine and trip.riders[mine] then
			-- brothers and sisters have the same number on their bags: whoever still has a wrong one
			for id, r in trip.riders do
				local has = laps[id]
				if
					not r.alien
					and not r.rider.costume
					and fits(id, mine)
					and not (has and trip.riders[has] and fits(id, has))
					and (not to or id < to)
				then
					to = id
				end
			end
		elseif not mine then
			for id, owner in laps do
				if trip.riders[owner] and trip.riders[id] and not fits(id, owner) and (not to or id < to) then
					to = id
				end
			end
		end
		local r = to and trip.riders[to]
		if to and r and not r.arms and not r.up then
			local at = bus.SEATS[r.seat].at.Position
			add(if mine then "bag" .. to else "bags", at, if mine then 12 else 6, function()
				Bot.go(self, at)
				sleep(self, 0.3)
				Bot.act(self, "use", "lap:" .. to)
			end)
		end
	end
	for _, x in trip.mess do
		-- what does not hurt anybody waits for the workshop. A seat that somebody could need does not
		if Mess.puddle(x) or x.seat and #trip:openSeats() < 3 then
			wipe(x, 3.5)
		end
	end
	-- dangers
	local d = trip.danger
	if d and d.step == "here" and (crew.knows[d.id] or trip.t - d.since > 3) then
		if d.told == nil then
			d.told = self.rng:chance(self.style.know)
		end
		local n = d.n
		if (d.told or crew.knows[d.id]) and n then
			add("curtain", bus.WINDOWS[n].at.Position, 15, function()
				Bot.go(self, bus.WINDOWS[n].at.Position)
				local mine = Bot.me(self)
				if mine and mine.item == "blanket" and trip.danger == d then
					Bot.act(self, "use", "kind:tapper") -- there is one in its paws, so it hands it out
				elseif not trip.windows[n].curtain then
					Bot.act(self, "use", "curtain:" .. n)
				end
			end)
		elseif d.id == "eye" and d.side then
			for i, w in bus.WINDOWS do
				if (w.side == "L") == (d.side < 0) and w.row <= 3 and not trip.windows[i].curtain then
					add("curtain" .. i, w.at.Position, 15, function()
						Bot.go(self, w.at.Position)
						if trip.danger == d and not trip.windows[i].curtain then
							Bot.act(self, "use", "curtain:" .. i)
						end
					end)
				end
			end
		elseif d.id == "substitute" and d.at and flat(me.at, d.at) < 14 and trip.driver ~= self.user then
			-- stands still until she has gone by
			add("still", me.at, 60, function()
				while trip.danger == d do
					coroutine.yield()
				end
			end)
		elseif d.id == "lanternfish" and trip.lit then
			add("lights", bus.LIGHT_SWITCH.Position, 16, function()
				Bot.go(self, bus.LIGHT_SWITCH.Position)
				sleep(self, 0.2)
				if trip.lit and trip.danger == d then
					Bot.act(self, "use", "switch")
				end
			end)
		elseif d.id == "fire" then
			-- somebody runs for the extinguisher: a friend with free paws is there for the hose
			local brings = false
			for u, m in trip.members do
				brings = brings or u ~= self.user and m.item == "extinguisher"
			end
			if brings and trip.on.paws and me.item ~= "extinguisher" then
				add("hose", bus.TEA.Position, LEND, function()
					Bot.go(self, bus.TEA.Position, 5)
					while trip.danger == d and not trip.holds.fire do
						coroutine.yield()
					end
					sleep(self, 0.3)
					Bot.hold(self, "fire", 3, function()
						return trip.danger == d
					end)
				end)
			end
			add("fire", bus.TEA.Position, 16, function()
				-- the nearest one that is not suspect
				local best, far = nil, math.huge
				for _, th in trip.things do
					local k = flat(th.at or bus.THINGS[th.spot], bus.TEA.Position) + self.rng:next() * 6
					if k < far then
						best, far = th, k
					end
				end
				if best then
					Bot.go(self, best.at or bus.THINGS[best.spot], 4)
					Bot.act(self, "use", "ext:" .. best.id)
					sleep(self, 0.2)
					local mine = Bot.me(self)
					if mine and mine.item == "extinguisher" then
						Bot.go(self, bus.TEA.Position, 5)
						Bot.hold(self, "fire", 4, function()
							return trip.danger ~= nil and trip.danger.id == "fire"
						end)
						Bot.act(self, "use", "ext:0")
					end
				end
			end)
		end
	end
	local wide = false
	for _, w in trip.windows do
		wide = wide or w.open
	end
	if trip.pullTo and not (trip.pullTo == "dive" and wide and trip.t < trip.pullTill - 2) then
		add("lever", bus.LEVER.Position, 15, function()
			Bot.go(self, bus.LEVER.Position)
			Bot.hold(self, "lever", 2, function()
				return trip.pullTo ~= nil
			end)
		end)
	end
	-- the stories: they do what is asked, and sit down beside Nika
	local story = (trip :: any).story
	if story and story.ask and (people > 1 or self.tales) then
		local ask = story.ask
		local job = if ask == "talk"
			then nil
			elseif ask == "visit" then "ride"
			elseif ask == "slow" or ask == "fork" or ask == "left" or ask == "dark" then nil
			else ask
		if ask == "talk" and not story.said[self.user] then
			for _, r in trip.riders do
				if r.rider.kid == "kid_53" then
					local beside = if r.seat % 2 == 1 then r.seat + 1 else r.seat - 1
					local at = bus.SEATS[beside].at.Position
					add("story", at, 8.5, function()
						Bot.go(self, at, 2)
						Bot.act(self, "use", "seat:" .. beside)
						sleep(self, 0.8)
						-- friends disagree now and then
						Bot.act(self, "use", if self.rng:chance(0.5) then "story:give" else "story:keep")
						sleep(self, 1.6)
						Bot.act(self, "use", "stand")
					end, 1)
				end
			end
		elseif ask == "dark" and trip.lit then
			add("story", bus.LIGHT_SWITCH.Position, 8.5, function()
				Bot.go(self, bus.LIGHT_SWITCH.Position)
				Bot.act(self, "use", "switch")
			end, 1)
		elseif job then
			local at = Stories.where(trip, ask)
			add("story", at, 8.5, function()
				Bot.go(self, at, 5)
				Bot.act(self, "use", "story:" .. tostring(job))
				sleep(self, 0.4)
			end, 1)
		end
	end
	-- somebody in the coat of the boss: who looks closely sees what is wrong with it, the others do as they are told
	local caller = (trip :: any).caller
	if caller and caller.open and phase == "stop" then
		local at = Stories.spots(bus).door
		add("caller", at, 12.5, function() -- he stands beside the line: before the next card
			Bot.go(self, at, 5)
			local fake = caller.look > 1 and self.rng:chance(self.style.know)
			Bot.act(self, "use", if fake then "caller:no" else "caller:yes")
			sleep(self, 0.4)
		end, 1)
	end
	-- trip 20: the second bus
	local wreck = (trip :: any).wreck
	if wreck and wreck.step == "choose" and phase == "stop" then
		-- they pull along with whoever has a paw on a lever already
		local n = if wreck.hands[2] > 0 and wreck.hands[1] == 0 then 2 else 1
		add("fakes" .. n, bus.ROUTE.Position, 40, function()
			Bot.go(self, floor(self, bus.LEVER.Position))
			Bot.hold(self, "fakes:" .. n, 14, function()
				return wreck.step == "choose"
			end)
		end, 4)
	end
	if wreck and wreck.step == "broken" and phase == "stop" then
		for n, k in wreck.done do
			if k < 1 then
				add("mend" .. n, bus.MEND[n], 14, function()
					Bot.go(self, bus.MEND[n])
					Bot.hold(self, "mend:" .. n, trip.tune.MEND + 2, function()
						return wreck.done[n] < 1
					end)
				end)
			end
		end
	end
	-- somebody has missed the bus: turn, throw, pull. Whoever comes second takes the rope as well
	local late = if trip.on.hatch then (trip :: any).late else nil
	if late and (late.step == "runs" or late.step == "rope") then
		add("pull", bus.BACK_LOCK.Position, 14, function()
			empty(self)
			Bot.go(self, bus.BACK_LOCK.Position, 2)
			if not (trip :: any).hatch then
				Bot.hold(self, "hatch", 3, function()
					return not (trip :: any).hatch
				end)
			end
			if late.step == "runs" then
				sleep(self, 0.3)
				Bot.act(self, "use", "rope")
				sleep(self, 0.4)
			end
			Bot.hold(self, "pull", 9, function()
				return late.step == "rope"
			end)
		end)
	elseif trip.on.hatch and (trip :: any).hatch and (phase == "road" or phase == "caught") then
		add("shut", bus.BACK_LOCK.Position, 6.5, function()
			Bot.go(self, bus.BACK_LOCK.Position, 3)
			Bot.hold(self, "hatch", 3, function()
				return (trip :: any).hatch
			end)
		end)
	end
	for _, n in trip.leaks or {} do
		if bus.LEAKS[n] then
			add("leak" .. n, bus.LEAKS[n], 12, function()
				Bot.go(self, bus.LEAKS[n])
				Bot.hold(self, "leak:" .. n, 3.2, function()
					return table.find(trip.leaks, n) ~= nil
				end)
			end)
		end
	end
	-- the balloon: one looks at the fire now and then, everybody sees that it gets low
	local blimp = (trip :: any).blimp
	if blimp and (phase == "road" or phase == "stop" or phase == "trouble") then
		local fire = trip.tune.BLIMP
		if blimp.heat < fire.LOW + 0.05 or blimp.heat < 0.55 and people > 1 then
			add("burner", bus.BURNER, if blimp.heat < fire.LOW then 11.5 else 5, function()
				Bot.go(self, bus.BURNER)
				Bot.hold(self, "burner", fire.FEED + 1, function()
					return blimp.heat < fire.FEED_BELOW
				end)
			end)
		end
		if blimp.hole then
			add("sew", bus.HATCH, 12, function()
				Bot.go(self, bus.HATCH)
				Bot.hold(self, "sew", fire.SEW + 1, function()
					return blimp.hole
				end)
			end)
		end
		if blimp.heavy > 0 then
			add("sack", bus.HATCH, 12, function()
				Bot.go(self, bus.HATCH)
				while blimp.heavy > 0 and (trip :: any).blimp == blimp do
					local n = blimp.heavy
					Bot.hold(self, "sack", fire.THROW + 1, function()
						return blimp.heavy == n
					end)
					sleep(self, 0.4)
				end
			end)
		end
	end
	if
		rack
		and #rack.hang > 0
		and trip.t >= rack.asideTill
		and not trip.parts.rackup
		and trip.driver
		and trip.driver ~= self.user
	then
		add("rack_aside", trip.rackAt, 5.5, function()
			Bot.go(self, trip.rackAt)
			sleep(self, 0.2)
			Bot.act(self, "use", "rack")
		end)
	end
	for _, t in list do
		t.pair = trip.on.paws and not t.most and PAIR[string.match(t.key, "^%a+") or ""]
	end
	return list
end

-- ---------------------------------------------------------------- at the wheel
local function driving(self: Bot): (number, boolean)
	local trip = self.run.trip
	local l = trip.plan.legs[trip.leg]
	if trip.phase ~= "road" or not l then
		return 0, false
	end
	if self.name == "spoiler" then
		return -1, true
	end
	local length = trip:length()
	local to = 0
	local slow = false
	local b = l.bumps[trip.bumpNext]
	if b and b.at * length - trip.dist < 60 and trip.dist < b.at * length then
		if self.dodged ~= b then
			self.dodged = b
			self.dodge = self.rng:chance(self.style.hit * CrewLater.hits(self, trip))
		end
		if self.dodge then
			to = if b.x > 0 then b.x - 0.75 else b.x + 0.75
		else
			to = trip.x
		end
	end
	to = CrewLater.steers(self, trip, to)
	if l.wave then
		local k = l.wave.kids[trip.waveNext]
		if k then
			local ahead = k.at * length - trip.dist
			if ahead < 130 then
				to = 0.75
			end
			if self.shave ~= k then
				self.shave = k
				self.good = self.rng:chance(self.style.hit)
			end
			slow = ahead < 34 and self.good == true
			if not self.good then
				to = 0.1
			end
		end
	end
	local d = trip.danger
	if d and d.id == "hitchhiker" and d.step == "here" and not d.told then
		d.told = true
		self.stops = not self.rng:chance(math.max(self.style.know, if self.crew.knows.hitchhiker then 0.97 else 0))
	end
	if d and d.id == "hitchhiker" and self.stops == true then
		slow = true
	elseif d and d.id == "hitchhiker" then
		slow = false
	end
	-- the station that is none, and the two lights: a side to steer to
	if
		d
		and (d.id == "falsestation" or d.id == "light")
		and d.dist
		and d.dist - trip.dist < 170
		and d.dist > trip.dist
	then
		if d.told == nil then
			d.told = self.rng:chance(math.max(self.style.know, if self.crew.knows[d.id] then 0.97 else 0))
		end
		to = if not d.told then to elseif d.id == "light" then 0.6 * (d.side or 1) else -0.6
	end
	-- a careful one stops right away when the bus is broken, a careless one limps on more often; and lets go when the kettle sings
	local broken = (trip :: any).broken
	if broken ~= self.broken then
		self.broken = broken
		self.fixes = broken ~= nil and self.rng:chance(self.style.know)
	end
	-- limping on is slower than the storm. Two repair it in ten seconds, one alone needs twice as long
	local spare = if #trip.order > 1 then 14 else 25
	local stops = broken and self.fixes and trip.lead > spare and not trip.danger and length - trip.dist > 130
	if not l.wave and (stops or ((trip :: any).heat or 0) > 0.8 and self.style.know > 0.7) then
		slow = true
	end
	local walker = (trip :: any).walker
	if walker and not walker.missed and walker.at - trip.dist < 110 then
		if self.walker ~= walker then
			self.walker = walker
			self.stopsFor = self.rng:chance(self.style.know)
		end
		if self.stopsFor then
			to = 0.8
			slow = slow or walker.at - trip.dist < 40
		end
	end
	local st = (trip :: any).station
	if st and st.step == "sign" then
		if self.station ~= st then
			self.station = st
			local toilet = false
			for _, r in trip.riders do
				toilet = toilet or r.want == "toilet"
			end
			-- everybody on board sees the sign and the needle: with friends it is not only up to the driver
			local sees = 1 - (1 - math.max(0.5, self.style.know)) ^ #trip.order
			self.turns = (trip :: any).fuel < 45 and self.rng:chance(sees)
				or toilet and trip.lead > 45 and self.rng:chance(self.style.know)
		end
		if self.turns and st.at - trip.dist < 170 then
			to = 0.9
		end
	end
	slow = CrewShelf.ease(self, trip, slow)
	local story = (trip :: any).story
	local ask = story and story.ask
	if ask == "slow" then
		slow = true
	elseif ask == "left" or ask == "fork" and Kyuti.wish((trip :: any).lean) ~= "keep" then
		return -0.6, slow
	end
	local s = math.clamp((to - trip.x) * 4, -1, 1)
	return if math.abs(s) < 0.15 then 0 else s, slow
end

function Bot.step(self: Bot, dt: number)
	local run = self.run
	local trip = run.trip
	local me = trip.members[self.user]
	if not me or me.late then
		return
	end
	if me.curled then
		run:feel(self.user, 0, false, false)
		return -- a ball. It waits for a paw
	end
	if (me.satTill or 0) > trip.t then
		return -- on the floor for a second
	end
	-- walk
	local go = (if me.item == "kid" then trip:pace(me) else self.bus.WALK) * 0.92 * dt
	while go > 0 and #self.path > 0 do
		local to = self.path[1]
		local d = to - self.at
		local far = flat(to, self.at)
		if far <= go then
			self.at = to
			go -= far
			table.remove(self.path, 1)
		else
			self.at += d * (go / math.max(far, 1e-3))
			self.face = d
			go = 0
		end
	end
	if self.name == "idle" then
		return
	end
	local steer, slow = 0, false
	if trip.driver == self.user then
		self.at = self.bus.DRIVER.Position
		steer, slow = driving(self)
		if trip.phase == "caught" then
			-- inside the storm the bus finds its way alone, and every paw is needed
			Bot.act(self, "wheel", false)
		end
		-- the switches beside the wheel: it notices, leans in, finds the right one. The bus goes on meanwhile
		self.idles = steer == 0 and not slow and not self.press and not trip.waving
		local press = self.press
		if press then
			if run.now > press.at then
				self.press, self.look = nil, run.now + 0.6
				Bot.act(self, "use", press.job)
			end
		elseif run.now > self.look and self.style.see < 100 then
			self.look = run.now + 0.5
			local d = trip.danger
			if d and d.id == "otherbus" and d.told == nil then
				d.told = self.rng:chance(math.max(self.style.know, if self.crew.knows[d.id] then 0.97 else 0))
			end
			local honk = d and d.id == "otherbus" and d.told and d.step == "here"
			local job = if honk then "horn" else Bot.switch(self)
			if job then
				self.press = { job = job, at = run.now + self.style.see * (0.4 + self.rng:next() * 0.8) + 0.8 }
			end
		end
		-- trip 20: the levers hang in reach of the seat, and the others wait until everybody has a paw on one
		local wreck = (trip :: any).wreck
		if not wreck or wreck.step ~= "choose" then
			self.vote = nil
		elseif self.style.see < 100 then
			local vote = self.vote or run.now + self.style.see * (0.4 + self.rng:next() * 0.8) + 0.8
			self.vote = vote
			local n = if wreck.hands[2] > 0 and wreck.hands[1] == 0 then 2 else 1
			local h = trip.holds["fakes:" .. n]
			if run.now > vote and not (h and h.by[self.user]) then
				Bot.act(self, "hold", "fakes:" .. n, true)
			end
		end
		-- with friends: when there is more to do than they can manage, lock the wheel and lend a paw
		if #trip.order > 1 and trip.phase == "road" and self.style.know > 0.7 then
			self.think -= dt
			if self.think < 0 then
				self.think = 0.8
				if mayLock(self) then
					local open = 0
					for _, t in Bot.tasks(self) do
						local c = self.crew.claims[t.key]
						if t.value >= 6 and not (c and next(c)) and t.key ~= "arms" and t.key ~= "stay" then
							open += 1
						end
					end
					if open >= 2 then
						Bot.act(self, "use", "lock")
						if held(self) > 0 then
							Bot.act(self, "wheel", false)
							self.away = run.now + held(self) - 2.6
						end
					end
				end
			end
		end
		-- alone: get up when a job needs you
		if #trip.order == 1 and trip.phase == "road" then
			self.think -= dt
			if self.think < 0 then
				self.think = 0.4
				local need = false
				for _, t in Bot.tasks(self) do
					if
						t.key ~= "drive"
						and t.key ~= "relieve"
						and t.value > (if trip.waving then 14 elseif trip.lead < 30 then 8 else 7.2)
					then
						need = true
					end
				end
				if need and not (trip.danger and trip.danger.id == "hitchhiker") then
					if mayLock(self) then
						Bot.act(self, "use", "lock")
					end
					Bot.act(self, "wheel", false)
					self.away = self.run.now + (if held(self) > 0 then held(self) - 1.5 else 7)
				end
			end
		end
	end
	run:feel(self.user, steer, slow, self.arms == true)
	if trip.driver == self.user then
		self.idle = 0
		return
	end
	self.press, self.idles = nil, false
	if self.co then
		local ok, why = coroutine.resume(self.co)
		if not ok then
			error(why)
		end
		if self.co and coroutine.status(self.co) == "dead" then
			Bot.stop(self)
			self.think = 0.15 + self.rng:next() * 0.3
		end
		self.idle = 0
	end
	self.think -= dt
	if self.think > 0 then
		if not self.co then
			self.idle += dt
		end
		return
	end
	self.think = 0.3
	if not self.co then
		self.arms = false
	end
	-- something better to do?
	local best: Task? = nil
	local lent = false
	local top = if self.task then (self.value or 0) + 5 else 0
	local crew = self.crew
	for _, t in Bot.tasks(self) do
		local c = crew.claims[t.key]
		local n = 0
		if c then
			for user in c do
				if user ~= self.user and trip.members[user] then
					n += 1
				end
			end
		end
		if n < (if t.pair then 2 else t.most or 1) and t.key ~= self.task then
			local v = (if t.pair and n == 1 then LEND else t.value) - flat(self.at, t.at) / 14
			if v > top then
				best, top, lent = t, v, t.key == "hose" or t.pair == true and n == 1
			end
		end
	end
	if best then
		local t = best :: Task
		Bot.stop(self)
		-- whoever only lends a paw drops it for the first real job
		self.task, self.value = t.key, if lent then LEND - 4 else t.value
		crew.claims[t.key] = crew.claims[t.key] or {}
		crew.claims[t.key][self.user] = true
		self.arms = false
		self.co = coroutine.create(function()
			local see = self.style.see
			sleep(self, see * (0.4 + self.rng:next() * 0.8))
			t.run(self)
		end)
		self.idle = 0
		self.think = 0.6
	elseif not self.co then
		self.idle += dt
		-- nothing to do: out of the others' way, to a row of one's own from where the kids can be seen
		if self.idle > 0.8 and #self.path == 0 and math.abs(self.at.X) < 9 and trip.phase == "road" then
			local row = 1 + (self.user * 2) % 5
			local to = self.bus.SEATS[row * 4 - 3].at.Position
			to += self.unit * ((if self.user % 2 == 0 then 1.5 else -1.5) - to.X)
			if flat(self.at, to) > 3 then
				self.path = { to }
			end
		end
	end
end

-- ---------------------------------------------------------------- a whole run
export type Order = {
	bus: any,
	sample: any,
	seed: number,
	styles: { string },
	tales: boolean?, -- somebody who is alone gets up from the wheel for a story, too. Else only friends do
	trips: number, -- so many at most
	from: number?, -- starts at this trip
	new: boolean?, -- nobody has played before
	parts: { [string]: boolean }?,
	tune: any?,
	each: ((run: any, dt: number, bots: any) -> ())?, -- for tests: called every step
	coins: number?,
	plain: boolean?, -- nobody ever touches the case with the pencils
	hear: ((event: any, run: any) -> ())?,
	on: { [string]: boolean }?, -- instead of Config.PART_B
	gaps: ((run: any, user: number, seconds: number) -> ())?, -- somebody had nothing to do for so long
}
function Crews.play(o: Order): any
	local run = Run.new({ bus = o.bus, sample = o.sample, seed = o.seed, now = 0, tune = o.tune, on = o.on })
	local bots: { Bot } = {}
	for i, style in o.styles do
		local data = Profile.new()
		data.trips = if o.new then 0 else 1
		data.parts = table.clone(o.parts or {})
		data.reached = o.from or 1
		run:join(i, data)
		bots[i] = Crews.bot(run, i, style, o.seed * 13 + i * 977)
		bots[i].plain = o.plain
		bots[i].tales = o.tales
	end
	if o.from and o.from > 1 then
		run:begin(o.from)
	end
	local r = {
		trips = 0,
		over = nil :: string?,
		seconds = {},
		leads = {},
		lamps = {},
		aliens = 0,
		boxed = 0,
		hunted = {},
		wrong = 0,
		kids = 0,
		gave = 0,
		wants = 0,
		caught = 0,
		floated = false,
		bands = { 0, 0, 0 }, -- too few open jobs, good, too many
		gap = 0,
		gaps = 0,
		crowd = 0,
		coins = 0,
		firstBoard = nil :: number?,
		firstBox = nil :: number?,
		firstStop = nil :: number?,
		dead = 0,
		stops = 0,
		curls = 0,
		slowUp = 0,
		byKid = 0,
		dangers = 0,
		dangersWrong = 0,
		bumps = 0,
		songs = 0,
		mugs = 0,
		lows = {}, -- the least courage in each trip
		tries = {}, -- caught for the first, second ... time in this run
		freed = {}, -- ... and broken out again
	}
	local DT = 0.1
	local start = nil :: number?
	local sampled, gapOf, lastJoy = 0, {}, 0
	local function count(trip: any)
		r.aliens += #trip.aliens
		r.boxed += trip.stats.boxed
		r.wrong += trip.stats.wrong
		r.gave += trip.stats.gave
		r.wants += trip.stats.wants
		r.kids += #trip.home
		r.coins += trip.coins
		r.stops += trip.stats.doorStops
		for _, k in { "curls", "slowUp", "byKid", "dangers", "dangersWrong", "songs", "mugs" } do
			r[k] += trip.stats[k]
		end
		table.insert(r.lows, trip.stats.low)
		for i = 1, trip.stats.caught do
			local n = trip.caughtBefore - trip.stats.caught + i
			r.tries[n] = 1
			r.freed[n] = if i <= trip.stats.freed then 1 else 0
		end
		table.insert(r.hunted, trip.stats.hunts > 0)
	end
	-- one alone needs over 11 minutes for some trips: a shorter evening would count a crew that is fine as lost
	local evening = o.trips * 1200
	while run.now < evening do
		local trip = run.trip
		for i, b in bots do
			b:step(DT)
			run:place(i, b.at)
		end
		if o.each then
			o.each(run, DT, bots)
		end
		for _, e in run:step(DT) do
			if o.hear then
				o.hear(e, run)
			end
			local to = e[3]
			for i, b in bots do
				if not to or to == i then
					b:hear(e[1], e[2])
				end
			end
			if e[1] == "board" and start then
				r.firstBoard = r.firstBoard or run.now - start
			elseif e[1] == "boxed" and start then
				r.firstBox = r.firstBox or run.now - start
			elseif e[1] == "refuse" and e[2].fake and start then
				r.firstStop = r.firstStop or run.now - start
			elseif e[1] == "caught" and e[2].on and e[2].done == 0 then
				r.caught += 1
			elseif e[1] == "bump" then
				r.bumps += 1
			elseif e[1] == "mode" and e[2].pull == "done" then
				r.floated = true
			end
			if e[1] ~= "moods" and e[1] ~= "state" and e[1] ~= "work" and e[1] ~= "crew" then
				lastJoy = run.now
			end
		end
		r.dead = math.max(r.dead, run.now - lastJoy)
		if not start and trip.phase == "road" then
			start = run.now
		end
		-- is there enough to do, and is somebody left over?
		if trip.phase == "road" or trip.phase == "stop" or trip.phase == "trouble" or trip.phase == "caught" then
			sampled += DT
			for i, b in bots do
				local m = trip.members[i]
				if m and m.curled then
					gapOf[i] = 0
				elseif b.idle > 0 then
					gapOf[i] = (gapOf[i] or 0) + DT
					r.gap = math.max(r.gap, gapOf[i])
					if gapOf[i] > 8 and gapOf[i] - DT <= 8 then
						r.gaps += 1
					end
				else
					if o.gaps and (gapOf[i] or 0) > 8 then
						o.gaps(run, i, gapOf[i])
					end
					gapOf[i] = 0
				end
			end
			if sampled > 0.5 then
				local open = 0
				local seen = {}
				local mine = trip.members[1]
				for _, t in bots[1]:tasks() do
					-- what can wait does not press: a full pile of mugs, one's own cocoa above 40. All puddles are one job for one mop
					local key = if string.sub(t.key, 1, 4) == "mess" then "mess" else t.key
					local later = string.sub(key, 1, 4) == "pour"
						or string.sub(key, 1, 4) == "draw"
						or key == "rack" and trip.rack ~= nil and trip.rack.dry > 1
						or string.sub(key, 1, 4) == "lamp" and t.value < 6
						or (key == "sing" or string.sub(key, 1, 5) == "drink") and mine ~= nil and mine.courage > 40
					if not seen[key] and not later then
						seen[key] = true
						open += t.most and math.min(t.most, 2) or 1
					end
				end
				if trip.driver then
					open += 1
				end
				if trip.phase == "road" or trip.phase == "caught" then
					local per = open / #bots
					r.bands[if per < 0.7 then 1 elseif per <= 2 then 2 else 3] += 1
				end
				sampled = 0
				for _, b in bots do
					local n = 0
					for _, c in bots do
						if flat(b.at, c.at) < 2.5 then
							n += 1
						end
					end
					if n > 2 then
						r.crowd += 0.5
					end
				end
			end
		end
		if run.trip ~= trip then
			-- a new trip stands in the workshop
			if trip.finished then
				count(trip)
				r.trips += 1
				table.insert(r.seconds, run.now - (start or run.now))
				table.insert(r.leads, trip.lead)
				local lost = trip.stats.lampsLost
				table.insert(r.lamps, lost)
				start = nil
				if r.trips >= o.trips then
					break
				end
				for i, b in bots do
					b:stop()
					run:place(i, b.at)
				end
			end
		elseif trip.over then
			count(trip)
			r.over = trip.over
			break
		end
	end
	r.over = r.over or if r.trips < o.trips then "time" else nil
	r.at = run.now
	return r
end

return Crews
