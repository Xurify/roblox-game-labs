--!strict
--[[ Run: trip after trip with the same crew. Makes the plans, carries the lead over, pays, sells and bolts parts, keeps the log
book, ends and begins runs. Everything else goes to Sim/Trip. No Roblox globals: server and simulated crews use the same.

  local run = Run.new({ bus = BusPlan, sample = Sample.plan, seed, now, tune? })
  run:join(user, data, o?)      data = Profile.Data. o = { bot, at }
  run:leave(user), run:hello(user)   hello: tell this one everything
  run:act(user, topic, a, b), run:feel(...), run:place(user, at)
  run:step(dt) -> events        as Trip.step
  run.changed(user, data)       set it: this profile has to be saved ]]
local Caller = require("./Caller")
local Config = require("../Config")
local Hand = require("./Hand")
local Mess = require("./Mess")
local Papers = require("./Papers")
local Keepsakes = require("./Keepsakes")
local Plan = require("./Plan")
local Profile = require("./Profile")
local Record = require("./Record")
local Rng = require("./Rng")
local Small = require("./Small")
local Star = require("./Star")
local Stories = require("./Stories")
local Sunny = require("./Sunny") :: any
local Trip = require("./Trip")
local Town = require("../Town")
local Tune = require("./Tune")
local Twists = require("./Twists")

local Run = {}
Run.__index = Run

Run.BOLT = 5 -- seconds for one, half of it for two
Run.CARRY = 0.4

export type One = { user: number, data: Profile.Data, animal: string, stripe: number, bot: boolean? }
type Bolting = { step: string, by: number?, carrier: number?, done: number, hands: { [number]: boolean }, told: number }
export type Run = {
	env: any,
	bus: any,
	tune: any,
	seed: number,
	now: number,
	list: { One },
	out: { any },
	changed: (number, Profile.Data) -> (),
	stage: number, -- the trip this run began with, always the first one of a stage
	number: number, -- the trip it is at
	calls: number, -- of parents, Sim/Calls
	begun: number, -- how often it began anew
	caught: number, -- so often the storm had the bus
	learns: boolean, -- Sim/Trip
	lead: number,
	road: "easy" | "pay",
	roadAt: number?,
	kids: number, -- brought home in this run
	trip: Trip.Trip,
	bolting: { [string]: Bolting },
	held: string?,
	star: Star.Drawing?, -- whose drawing hangs in the bus and who wears the golden button
	had: { [string]: boolean }, -- the false boss and the real one at the school, once each in a run (Sim/Caller)
	strange: boolean, -- not everybody on board is somebody's friend
	meet: string?, -- the tester wants this danger on the first road
	leaveAt: number?, -- so the break has an end
	seenWater: boolean?, -- somebody of this crew knows the lever already: no cloth lies over it (Sim/Cloth)
	missing: { any }, -- what the kid in the costume took with it, until the run ends
	trainee: string?, -- what this crew decided about him: "driver" or "boss"
	fuel: number?, -- the tank, from trip to trip
	friends: { [string]: boolean }, -- the dangers that got a kind answer in this run
	twist: string?, -- the tester panel wants this one ("" = none)
	dirt: { Mess.Spot }, -- what lies about in the bus. It stays until somebody cleans it
	keeps: { string }, -- what hangs in the bus on this trip, from everybody on board. New things come with the next one
	lou: string?, -- what he says about the floor, once
	told: number?, -- the trip that has had its step of a story: planned again it gets no second one
	gift: number?, -- the trip after which Lou has just bolted something on for nothing

	join: (Run, number, Profile.Data, any?) -> (),
	leave: (Run, number) -> (),
	hello: (Run, number) -> (),
	act: (Run, number, any, any, any) -> (),
	feel: (Run, number, any, any, any) -> (),
	place: (Run, number, any) -> (),
	step: (Run, number) -> { any },
	begin: (Run, number) -> (),
	show: (Run, string, number, number?, string?) -> boolean,
	force: { id: string, n: number, lean: number?, choice: string? }?, -- the tester panel wants this step
	strangers: (Run, boolean) -> (),
	prepare: (Run) -> (),
	testKeeps: (Run, number, string) -> (),
}

function Run.new(env: any): Run
	local self: Run = setmetatable({}, Run) :: any
	self.env, self.bus, self.tune = env, env.bus, env.tune or Tune
	self.seed = env.seed
	self.now = env.now or 0
	self.list = {} :: { One }
	self.changed = function(_: number, _: Profile.Data) end
	self.out = {}
	self.stage, self.number, self.caught = 1, 1, 0
	self.learns = false
	self.calls = 0
	self.begun = 0 -- a trip that begins again has the same number as the lost one: this tells them apart
	self.lead, self.road, self.kids = self.tune.LEAD, "easy", 0
	self.bolting, self.missing, self.friends = {}, {}, {}
	self.strange, self.keeps, self.dirt = false, {}, {}
	self.had = {}
	Run.prepare(self)
	return self
end

local function tell(self: Run, topic: string, data: any, to: number?)
	table.insert(self.out, { topic, data, to } :: any)
end
function Run.one(self: Run, user: number): One?
	for _, o in self.list do
		if o.user == user then
			return o
		end
	end
	return nil
end

-- the best parts of everybody on board
local function parts(self: Run): ({ [string]: boolean }, { [string]: number }, string, number)
	local all, small, paint, reached = {}, {}, "sun", 1
	for i, o in self.list do
		for id in o.data.parts do
			all[id] = true
		end
		for id, n in o.data.small do
			small[id] = math.max(small[id] or 0, n)
		end
		if paint == "sun" or i == 1 then
			paint = o.data.paint
		end
		reached = math.max(reached, o.data.reached)
	end
	return all, small, paint, reached
end

-- what kids have forgotten on this bus, everybody's together: one thing for each kid
local function kept(self: Run): { any }
	local list, seen = {}, {} :: { [string]: boolean }
	for _, o in self.list do
		for kid, what in o.data.kept do
			if not seen[kid] then
				seen[kid] = true
				table.insert(list, { kid = kid, what = what, user = o.user })
			end
		end
	end
	return list
end

-- ---------------------------------------------------------------- what lies about
-- Trips 1 and 2 are cleaned by Lou, so there is nothing to keep
local function dirtStays(self: Run): boolean
	return self.number >= self.tune.MESS.FROM and self.trip.on.mess == true
end
local function saveDirt(self: Run)
	local list = {}
	for _, m in self.dirt do
		table.insert(list, Mess.pack(m))
	end
	for _, o in self.list do
		o.data.dirt = table.clone(list)
		self.changed(o.user, o.data)
	end
end
local function sweep(self: Run)
	self.dirt = {}
	saveDirt(self)
end
-- the bus as this one has left it
local function oldDirt(self: Run, data: Profile.Data)
	self.dirt = {}
	local one: any = (self.bus.HANDLES[2] - self.bus.HANDLES[1]) / 12
	local back: any = (self.bus.CREW_OUT[1] - self.bus.CREW_OUT[2]) / 12
	for i, raw in data.dirt do
		local m = Mess.unpack(raw, self.bus, function(x: number, z: number)
			return one * x + back * z
		end)
		if m and #self.dirt < self.tune.MESS.MOST then
			m.id = i
			table.insert(self.dirt, m)
		end
	end
end
-- what can be reached with these parts: no seat that is folded up
local function dirtHere(self: Run, parts_: { [string]: boolean }): { Mess.Spot }
	local open, list = self.bus.open(parts_), {}
	for _, m in self.dirt do
		if not m.seat or table.find(open, m.seat) then
			table.insert(list, m)
		end
	end
	return list
end

-- what kids have left behind: whose things are seen is decided as for the parts, everybody's count
local function keeps(self: Run): any
	local lists, have, trips = {}, math.huge, 0
	for _, o in self.list do
		table.insert(lists, o.data.keeps)
		if not o.bot then
			-- whoever has the least decides whether it is time for something
			if #o.data.keeps < have then
				have, trips = #o.data.keeps, o.data.trips
			end
		end
	end
	self.keeps = Keepsakes.shown(lists)
	local rng = Rng.new(self.seed * 29 + self.number * 613 + self.begun * 97)
	return {
		due = have < math.huge and Keepsakes.due(have, trips, self.tune, rng),
		have = self.keeps,
	}
end
-- somebody has just given something: it is saved at once, for everybody who brought it home
local function give(self: Run, kid: string, gift: any)
	for _, o in self.list do
		if Keepsakes.add(o.data.keeps, gift.what, kid, gift.look) then
			self.changed(o.user, o.data)
		end
	end
end
-- somebody has hung up a picture with their own paws: it stays there from now on, for everybody who was on board
local function hung(self: Run, d: any)
	Keepsakes.hang(self.keeps, d.place, d.kid, d.look, d.art)
	for _, o in self.list do
		-- in a bus of one's own something else may hang in this place
		local walls = Keepsakes.walls(o.data.keeps)
		local place = if table.find(walls, d.place) then d.place else walls[1]
		if place and Keepsakes.hang(o.data.keeps, place, d.kid, d.look, d.art) then
			self.changed(o.user, o.data)
		end
	end
	tell(self, "keeps", { list = self.keeps })
end
-- only for the tester panel: "one" more, "all" places, "none". Seen at once
function Run.testKeeps(self: Run, user: number, how: string)
	local o = Run.one(self, user)
	if not o then
		return
	end
	local kids = {}
	for id, k in Town.KIDS do
		if Keepsakes.LIKES[k.kind] and k.kind ~= "mouse" then
			table.insert(kids, id)
		end
	end
	table.sort(kids)
	local rng = Rng.new(math.floor(self.now * 10))
	if how == "none" then
		table.clear(o.data.keeps)
	else
		for _ = 1, if how == "all" then 200 else 1 do
			if how == "all" and #o.data.keeps >= Keepsakes.MOST then
				break
			end
			local kid = rng:pick(kids)
			local what, look = Keepsakes.choose(kid, o.data.keeps, rng)
			Keepsakes.add(o.data.keeps, what, kid, look)
		end
	end
	keeps(self)
	self.changed(o.user, o.data)
	tell(self, "keeps", { list = self.keeps })
end

-- the bus stands in the workshop, the next trip is written on the door. dice: another trip of the same number, just as hard
local function plan_(self: Run, dice: number)
	local all, small, paint, reached = parts(self)
	local people = 0
	local new = #self.list == 0
	for _, o in self.list do
		people += 1
		new = new or (o.data.trips == 0 and not o.bot)
	end
	local old = self.trip
	local plan, secret
	if self.number == 1 and new then
		plan, secret = self.env.sample()
		plan.players = math.max(people, 1)
	elseif (self.env.on or Config.PART_B).sunny and self.number == Sunny.trip(self.stage) then
		plan, secret = Sunny.plan({
			seed = self.seed + self.stage * 13,
			trip = self.number,
			players = math.max(people, 1),
			parts = all,
		})
	else
		plan, secret = Plan.make({
			seed = self.seed + self.stage * 13 + dice * 7907,
			trip = self.number,
			players = math.max(people, 1),
			parts = all,
			road = self.road,
			twist = self.twist,
			on = self.env.on,
		})
	end
	if self.meet then
		-- the tester would like to meet somebody right away: the first road is long enough for it
		local l = plan.legs[1]
		local k = l.seconds / 64
		l.seconds, l.trouble, l.bumps = 64, nil, {}
		if l.change then
			l.change.at *= k
		end
		if l.turn then
			l.turn.at *= k
		end
		l.danger = { id = self.meet, at = 0.5, seed = 7 }
		self.meet = nil
	end
	plan.ahead = Twists.ahead(Rng, self.seed + self.stage * 13, self.number)
	local told = Stories.crew(self.list)
	self.trainee = told.trainee
	self.seenWater = self.seenWater or old ~= nil and (old :: any).cloth == false
	for _, o in self.list do
		self.seenWater = self.seenWater or o.data.best >= (self.env.tune or Tune).CLOTH_TILL
	end
	local crew = {}
	for _, o in self.list do
		local m = old and old.members[o.user]
		table.insert(crew, {
			user = o.user,
			animal = o.animal,
			stripe = o.stripe,
			at = m and m.at,
			inside = m == nil or m.inside,
		})
	end
	local warm = (small.thermos or 0) > 0
	local trip = Trip.new(plan, secret, crew, {
		bus = self.bus,
		now = self.now,
		seed = self.seed + self.number * 101,
		parts = all,
		small = small,
		paint = paint,
		lead = self.lead,
		caught = self.caught,
		learns = self.learns,
		reached = reached,
		tune = self.env.tune,
		leaveAt = self.leaveAt,
		missing = self.missing,
		kept = kept(self),
		friends = self.friends,
		calls = self.calls,
		fuel = self.fuel,
		trainee = told.trainee,
		stories = told.steps,
		fakes = told.fakes,
		force = self.force,
		lean = told.lean,
		choice = told.choice,
		-- a sighting of the last trip can still be told to Marge
		saw = if old and old.finished then (old :: any).saw else nil,
		lastly = if old and old.finished then (old :: any).lastly else nil,
		told = self.told == self.number or plan.sunny == true, -- on that day nothing is told, it comes on the next one
		-- and nobody false calls on that day either
		caller = if plan.sunny == true then nil else Caller.who(self.seed, self.number, self.had, self.tune),
		gift = self.gift,
		keep = keeps(self),
		dirt = dirtHere(self, all),
		lou = self.lou,
		after = old and old.finished and old.plan.trip or nil,
		homes = if old and old.finished then #old.home else 0,
		on = self.env.on,
		seenWater = self.seenWater,
	})
	self.trip = trip
	trip.warm = warm
	-- whoever sits at the wheel stays there
	if old and old.driver and trip.members[old.driver] then
		trip.driver, trip.driverAt, trip.driverSince = old.driver, self.now, self.now
	end
	if old and old.phase == "workshop" and not old.finished then
		trip.since = old.since
		if next(old.members) and old.plan.trip == trip.plan.trip then
			-- Replanning for a friend does not restock a mug or empty anybody's paws.
			for user, m in trip.members do
				local prev = old.members[user]
				if prev then
					m.item, m.itemId = prev.item, prev.itemId
				end
			end
			if old.warm or not warm then
				trip.mugs, trip.filling = old.mugs, old.filling
			end
			trip.warm = old.warm or warm
			trip.rack = old.rack or trip.rack
		end
	end
end
-- Elfi's thread has nine trips to end before trip 20. When her next step has no room on this trip, others are drawn
Run.DRAWS = 5
function Run.prepare(self: Run)
	local old = self.trip
	for dice = 0, Run.DRAWS do
		self.trip = old
		plan_(self, dice)
		if self.force or not Stories.waits(self.trip) then
			break
		end
	end
	self.lou = nil
end

local function waits(self: Run): boolean
	return self.trip.phase == "workshop" and not self.trip.ropeAt
end
local function people(self: Run): { number }
	local users = {}
	for _, x in self.list do
		if not x.bot then
			table.insert(users, x.user)
		end
	end
	return users
end
-- the best trip of the furthest one on board is painted on the bus; the two others are for the slip and the stage screen
local function record(self: Run, o: One): any
	local far = 0
	for _, x in self.list do
		far = math.max(far, x.data.best)
	end
	return { best = o.data.best, crew = Record.best(o.data.crews, Record.key(people(self))), bus = far }
end
-- somebody stands at the door and holds something out, to this player only
local function handed(self: Run, o: One): string?
	local g = if waits(self) and not o.bot then Hand.next(self.number, o.data.given, o.data.best) else nil
	return g and g.id
end
-- the badges on everybody's sleeve belong to the player, not to the trip: they are written into every list of the crew
local function wears(self: Run, list: { any })
	for _, m in list do
		local o = Run.one(self, m.user)
		m.badge = if o then Hand.badges(o.data.given) else 0
	end
end
function Run.hello(self: Run, user: number)
	local o = Run.one(self, user)
	if not o then
		return
	end
	local state = self.trip:state()
	state.coins = o.data.coins
	wears(self, state.crew)
	state.star = self.star
	state.keeps = self.keeps
	state.begun = self.begun
	state.best = 0 -- of this crew, for the choice of a stage
	for _, one in self.list do
		state.best = math.max(state.best, one.data.best)
	end
	state.bolting = {}
	for id, b in self.bolting do
		state.bolting[id] = { step = b.step, carrier = b.carrier, done = b.done }
	end
	local log = {}
	for id in o.data.log do
		table.insert(log, id)
	end
	tell(self, "state", {
		plan = Papers.public(self.trip.plan),
		state = state,
		you = {
			coins = o.data.coins,
			parts = o.data.parts,
			small = o.data.small,
			animal = o.animal,
			stripe = o.stripe,
			home = o.data.home,
			log = log,
			kinds = o.data.kinds,
			best = o.data.best,
			record = record(self, o),
			hand = handed(self, o),
			trips = o.data.trips,
			done = o.data.done,
			album = o.data.album,
			set = o.data.set,
		},
	}, user)
	if self.trip.phase == "workshop" then
		tell(self, "shop", { list = Profile.shop(o.data, Plan.ROUND), sheet = Profile.sheet(Plan.ROUND) }, user)
	end
end
local function all(self: Run)
	for _, o in self.list do
		Run.hello(self, o.user)
	end
end

-- Among friends the break at Lou's is as long as they like. With a stranger on board the bus leaves after 90 s
function Run.strangers(self: Run, on: boolean)
	if on == self.strange then
		return
	end
	self.strange = on
	self.leaveAt = if on and waits(self) then self.now + self.tune.BREAK else nil
	self.trip.leaveAt = self.leaveAt
	if waits(self) then
		all(self)
	end
end

function Run.join(self: Run, user: number, data: Profile.Data, o: any?)
	if Run.one(self, user) then
		return
	end
	-- nobody looks like a friend who is here already
	local animal: string = if table.find(Profile.ANIMALS, data.animal) then data.animal else "bear"
	local used: { [string]: boolean } = {}
	for _, x in self.list do
		used[x.animal] = true
	end
	if used[animal] then
		for _, a in Profile.ANIMALS do
			if not used[a] then
				animal = a
				break
			end
		end
	end
	local one: One = {
		user = user,
		data = data,
		animal = animal,
		stripe = if data.animal == "" then (#self.list % 6) + 1 else data.stripe,
		bot = o and o.bot,
	}
	if #self.list == 0 and waits(self) then
		oldDirt(self, data)
	end
	table.insert(self.list, one)
	if waits(self) then
		-- the plan is for as many as sit in the bus when the gate opens
		Run.prepare(self)
		all(self)
	else
		self.trip:join({
			user = user,
			animal = one.animal,
			stripe = one.stripe,
			inside = true,
			at = self.bus.BACK_LOCK.Position,
		})
	end
end

-- The save of this one could be read at last. In the workshop the bus gets its parts at once, on the road at the next stop there
function Run.found(self: Run, user: number, saved: any)
	local o = Run.one(self, user)
	if not o then
		return
	end
	local all_ = Profile.merge(saved, o.data)
	table.clear(o.data :: any)
	for k, v in all_ :: any do
		(o.data :: any)[k] = v
	end
	if waits(self) then
		if #self.list == 1 and #self.dirt == 0 then
			oldDirt(self, o.data)
		end
		Run.prepare(self)
		all(self)
	end
	tell(self, "set", o.data.set, user)
end

function Run.leave(self: Run, user: number)
	for i, o in self.list do
		if o.user == user then
			table.remove(self.list, i)
			break
		end
	end
	self.trip:leave(user)
	for id, b in self.bolting do
		b.hands[user] = nil
		if b.by == user then
			-- what somebody paid for hangs on the bus of its owner; nothing lies about
			self.bolting[id] = nil
			if self.held == id then
				self.held = nil
			end
		elseif b.carrier == user then
			-- The buyer is still here. Put the part back within reach.
			b.carrier, b.step, b.done, b.hands = nil, "bought", 0, {}
			if self.held == id then
				self.held = nil
			end
		end
	end
	if #self.list == 0 then
		-- the last one is gone: the next one finds a new bus
		self.star, self.strange, self.leaveAt = nil, false, nil
		self.stage, self.number, self.caught, self.kids = 1, 1, 0, 0
		self.learns = false
		self.missing, self.friends, self.fuel, self.dirt = {}, {}, nil, {}
		self.lead, self.road = self.tune.LEAD, "easy"
		Run.prepare(self)
	elseif waits(self) then
		Run.prepare(self)
		all(self)
	end
end

function Run.begin(self: Run, stage: number)
	self.begun += 1
	self.had = {}
	self.stage, self.number, self.caught, self.kids = stage, stage, 0, 0
	self.learns = false
	self.lead, self.road = self.tune.LEAD, "easy"
	self.seed += 977
	self.calls = 0
	self.missing, self.friends, self.fuel = {}, {}, nil
	self.told = nil
	self.trip.driver = nil
	self.leaveAt = if self.strange then self.now + self.tune.BREAK else nil
	if stage == 1 and not self.force then
		Stories.again(self.list, self.changed)
	end
	Run.prepare(self)
	tell(self, "phase", { phase = "workshop", leg = 0, since = self.now })
	all(self)
end

-- The tester panel: a trip on which this step of a story comes, and the bus is where it begins. Nobody's save changes until it is told
function Run.show(self: Run, id: string, n: number, lean: number?, choice: string?): boolean
	local step = Stories.step(id, n, choice)
	if not step then
		return false
	end
	local from = step.from or (Small.LIST[id] and 22 or 2)
	self.force = { id = id, n = n, lean = lean, choice = choice }
	for number = from, from + 26 do
		-- the dock is there up to trip 10; trip 20 has its own decision
		for _ = 1, if number == Stories.LAST then 0 else 14 do
			Run.begin(self, (number - 1) // 5 * 5 + 1)
			self.number = number
			Run.prepare(self)
			local tale = (self.trip :: any).tale
			if tale and tale.id == id and tale.n == n then
				self.force = nil
				all(self)
				self.trip:test("tale", nil)
				return true
			end
		end
	end
	self.force = nil
	return false
end

local function bolted(self: Run, id: string, by: number?)
	self.bolting[id] = nil
	if self.held == id then
		self.held = nil
	end
	self.trip.parts[id] = if id == "paint" then nil else true
	tell(self, "part", { id = id, step = "on", by = by })
end

-- One handwritten line under the report, about something that really happened: the rarest thing first. rep_marge_* in copy.md
local function remark(trip: any): any
	local s = trip.stats
	if trip.plan.sunny then
		return { by = "marge", id = "rep_quiet_" .. trip.rng:int(1, 4) }
	end
	local dinner = false
	for _, p in trip.photos do
		dinner = dinner or p.what == "dinner"
	end
	local dark = 0
	for _, on in trip.lamps do
		dark += if on then 0 else 1
	end
	local what = if dinner
		then "missed_alien"
		elseif s.caught > 0 or trip.lead < 15 then "storm"
		elseif s.curls > 0 then "curled"
		elseif trip.did_box then "acc:2"
		elseif trip.did_foam then "acc:1"
		elseif s.boxed > 1 then "aliens"
		elseif s.bumps > 3 then "bumpy"
		elseif Mess.puddles(trip.mess) > 1 then "cocoa"
		elseif dark > 2 then "lamp"
		elseif trip.rack and #trip.rack.damp > 1 then "damp"
		elseif s.gave == 0 and s.wrong == 0 and s.dangersWrong == 0 and #trip.missed == 0 then "clean"
		elseif #trip.missed == 0 then "all_home"
		else "late"
	if string.sub(what, 1, 4) == "acc:" then
		return { by = "marge", id = "rep_acc_" .. string.sub(what, 5) }
	end
	if trip.bossSaid then
		-- he rode along: his line, and Benno's in crayon under it when he is the assistant
		return {
			by = "boss",
			id = string.format("rep_boss_%s_%d", trip.bossSaid, trip.rng:int(1, 3)),
			crayon = if trip.trainee == "boss" and trip.helper then "rep_trainee_" .. trip.rng:int(1, 4) else nil,
		}
	end
	return { by = "marge", id = string.format("rep_marge_%s_%d", what, trip.rng:int(1, 3)) }
end

local function credit(self: Run, over: boolean)
	local trip = self.trip
	-- who gets the kids' drawing: among those who are still here
	local here = {}
	for _, o in self.list do
		table.insert(here, o.user)
	end
	local star, thanks = Star.pick(trip.helps, here, self.star)
	if not over then
		self.star = star
	end
	local kids = {}
	for _, h in trip.home do
		table.insert(kids, h.kid)
	end
	self.kids += #kids
	-- One handwritten line for the whole crew. Personal records still vary.
	local note = if over then nil else remark(trip)
	local key = Record.key(people(self))
	for _, o in self.list do
		local home = {}
		for _, h in trip.home do
			table.insert(home, { id = h.id, kid = h.kid, happy = h.happy, new = (o.data.home[h.kid] or 0) == 0 or nil })
		end
		Profile.earn(o.data, trip.coins, kids)
		Profile.learned(o.data, trip.jobs[o.user])
		if not over and star and star.user == o.user then
			Profile.drawn(o.data, o.animal, o.stripe, star.what, trip.plan.trip)
		end
		-- what was used up from the small shelf
		for id in o.data.small do
			o.data.small[id] = math.min(o.data.small[id], trip.small[id] or 0)
		end
		if not over then
			Profile.finished(o.data, trip.plan.trip)
			Record.keep(o.data.crews, key, trip.plan.trip)
			local gift = Profile.gift(o.data, trip.plan.trip)
			if gift then
				self.gift = trip.plan.trip
			end
			tell(self, "ticket", {
				trip = trip.plan.trip,
				home = home,
				missed = trip.missed,
				lead = math.floor(trip.lead),
				coins = trip.coins,
				photos = trip.photos,
				best = o.data.best,
				star = star,
				thanks = thanks,
				remark = note,
			}, o.user)
		end
		self.changed(o.user, o.data)
	end
end

function Run.act(self: Run, user: number, topic: any, a: any, b: any)
	local o = Run.one(self, user)
	if not o or type(topic) ~= "string" then
		return
	end
	local trip = self.trip
	if topic == "crew" then
		if waits(self) and table.find(Profile.ANIMALS, a) then
			o.animal, o.data.animal = a, a
			if type(b) == "number" and b == b then
				o.stripe = math.clamp(math.floor(b), 1, 6)
				o.data.stripe = o.stripe
			end
			local m = trip.members[user]
			if m then
				m.animal, m.stripe = o.animal, o.stripe
			end
			trip:crew()
			self.changed(user, o.data)
		end
	elseif topic == "use" and a == "hand:take" then
		local g = Hand.find(handed(self, o))
		local m = trip.members[user]
		local dx = if m and m.at then m.at.X - self.bus.HAND.X else math.huge
		local dz = if m and m.at then m.at.Z - self.bus.HAND.Z else math.huge
		if g and dx * dx + dz * dz <= Hand.NEAR * Hand.NEAR then
			o.data.given[g.id] = true
			self.changed(user, o.data)
			tell(self, "hand", { id = handed(self, o), took = g.id }, user)
			trip:crew() -- a badge is seen at once
		else
			tell(self, "no", { job = a }, user)
		end
	elseif topic == "set" then
		if Profile.choose(o.data, a) then
			self.changed(user, o.data)
		end
	elseif topic == "begin" then
		local _, _, _, reached = parts(self)
		if waits(self) and type(a) == "number" and a >= 1 and a <= reached and a % 5 == 1 then
			Run.begin(self, a)
		end
	elseif topic == "again" then
		if trip.phase == "over" and self.now - trip.since > 1 then
			-- where the stage of this trip begins, not where the run did: nobody plays again what was finished long ago
			Run.begin(self, Plan.first(self.number))
		end
	elseif topic == "buy" then
		if waits(self) and not self.bolting[a] and Profile.buy(o.data, a, Plan.ROUND) then
			local p = Profile.part(a) :: Profile.Part
			tell(self, "part", { id = a, step = "bought", by = user, small = p.small })
			if p.small then
				trip.small[p.id] = math.max(trip.small[p.id] or 0, o.data.small[p.id])
			elseif p.id == "paint" then
				trip.paint = o.data.paint
				self.bolting[p.id] = { step = "bought", by = user, done = 0, hands = {}, told = 0 }
			else
				self.bolting[p.id] = { step = "bought", by = user, done = 0, hands = {}, told = 0 }
			end
			self.changed(user, o.data)
			Run.hello(self, user)
		else
			tell(self, "no", { job = "buy:" .. tostring(a) }, user)
			if waits(self) then
				local n = self.now // 1 % 4 + 1
				tell(self, "say", { line = string.format("mch_can_%02d", n), by = "lou" }, user)
			end
		end
	elseif topic == "hold" and type(a) == "string" and string.sub(a, 1, 5) == "part:" then
		local job = self.bolting[string.sub(a, 6)]
		if job then
			job.hands[user] = if b == true then true else nil
		end
	else
		trip:act(user, topic, a, b)
	end
end
function Run.feel(self: Run, user: number, steer: any, slow: any, arms: any)
	self.trip:feel(user, steer, slow, arms)
end
function Run.place(self: Run, user: number, at: any)
	self.trip:place(user, at)
end

-- carry it to the bus, hold it, bolt it. Two are twice as fast; alone the crane holds the big ones
local function bolts(self: Run, dt: number)
	for id, b in self.bolting do
		local hands = 0
		local who
		for user in b.hands do
			if self.trip.members[user] then
				hands += 1
				who = user
			end
		end
		if hands > 0 then
			b.done += dt * math.min(hands, 2) / (if b.step == "bought" then Run.CARRY else Run.BOLT)
			if self.now > b.told then
				b.told = self.now + 0.2
				local by = {}
				for user in b.hands do
					table.insert(by, user)
				end
				tell(self, "work", { job = "part:" .. id, done = math.min(1, b.done), by = by })
			end
			if b.done >= 1 then
				b.done = 0
				if b.step == "bought" then
					b.step, b.carrier = "carried", who
					b.hands = {}
					tell(self, "part", { id = id, step = "carried", by = who })
				else
					bolted(self, id, who)
				end
			elseif b.step == "carried" and not self.held then
				self.held = id
				tell(self, "part", { id = id, step = "held", by = who })
			end
		elseif self.held == id then
			self.held = nil
		end
	end
end

function Run.step(self: Run, dt: number): { any }
	self.now += dt
	local trip = self.trip
	if trip.phase == "workshop" then
		bolts(self, dt)
		-- the driver steers into one of the two ways out
		local m = trip.driver and trip.members[trip.driver]
		if m and self.number > 1 and not trip.ropeAt and math.abs(m.steer) > 0.5 then
			local road = if m.steer > 0 then "pay" else "easy"
			if road ~= self.road and self.now - (self.roadAt or 0) > 0.6 then
				self.road, self.roadAt = road, self.now
				Run.prepare(self)
				self.trip.driverAt = self.now + 1 -- time to change one's mind
				self.trip.since = trip.since
				all(self)
				trip = self.trip
			end
		end
		if trip.ropeAt and next(self.bolting) then
			-- the gate opens: what is not bolted on yet, Lou does while you sit down
			for id, b in table.clone(self.bolting) do
				bolted(self, id, b.by)
			end
		end
	end
	local before = trip.phase
	local events = trip:step(dt)
	for _, e in events do
		Stories.keep(self.list, e, self.changed)
		if e[1] == "story" and e[2].step == "done" then
			self.told = self.number
		end
		if e[1] == "crew" then
			wears(self, e[2].list)
		end
		if e[1] == "caller" and e[2].step == "on" then
			self.had[if e[2].look == 1 then "real" else "false"] = true
		end
		if e[1] == "kind" and e[2].id ~= "burnt" then
			-- the empty half of its page in the log book
			for _, o in self.list do
				if not o.data.kinds[e[2].id] then
					o.data.kinds[e[2].id] = true
					self.changed(o.user, o.data)
				end
			end
		end
		if e[1] == "forgot" or e[1] == "thanks" then
			-- one of us keeps it, so that it never exists twice. Back is back for everybody who is here
			for _, o in self.list do
				local mine = if e[1] == "forgot" and o.user == e[2].keeper then e[2].what else nil
				if mine or e[1] == "thanks" and o.data.kept[e[2].kid] then
					o.data.kept[e[2].kid] = mine :: any
					self.changed(o.user, o.data)
				end
			end
		end
		if (e[1] == "mess" or e[1] == "clean") and dirtStays(self) then
			self.dirt = table.clone(trip.mess)
			saveDirt(self)
		end
		if e[1] == "bye" and e[2].gift then
			give(self, e[2].kid, e[2].gift)
		elseif e[1] == "draw" and e[2].step == "hung" then
			hung(self, e[2])
		end
		if e[1] == "danger" and e[2].step == "right" then
			local new = false
			for _, o in self.list do
				if not o.data.log[e[2].id] then
					o.data.log[e[2].id] = true
					new = true
					self.changed(o.user, o.data)
				end
			end
			tell(self, "danger", e[2])
			if new then
				tell(self, "log", { id = e[2].id, by = e[2].by })
			end
		elseif e[1] == "over" then
			sweep(self) -- Lou has fetched the bus and gone over it: whoever has lost a trip begins with a clean one
			credit(self, true)
			local base = e[2]
			for _, o in self.list do
				local reached = math.max(0, trip.plan.trip - 1)
				local copy = table.clone(base)
				copy.kids, copy.best = self.kids, math.max(o.data.best, reached)
				copy.isBest = reached > 0 and reached >= o.data.best
				copy.crew = record(self, o).crew -- 0: alone, or never before with these friends
				copy.coins = trip.coins
				tell(self, "over", copy, o.user)
			end
		else
			table.insert(self.out, e)
		end
	end
	if before == "workshop" and trip.phase == "road" then
		for _, o in self.list do
			-- whoever stood there has put it on the bus
			if not o.bot and Hand.all(self.number, o.data.given, o.data.best) then
				self.changed(o.user, o.data)
			end
			tell(self, "hand", {}, o.user)
		end
		if not dirtStays(self) and #self.dirt > 0 then
			sweep(self) -- an old one, and a crew that begins with trip 1 again
		end
		tell(self, "say", { line = Run.opening(self), by = if self.trip.plan.big == "marge" then "marge" else "radio" })
	end
	if trip.finished then
		credit(self, false)
		self.lead = math.clamp(trip.lead, 20, self.tune.LEAD_MOST)
		self.caught = trip.caughtBefore
		self.learns = trip.learns
		self.fuel = if trip.plan.trip >= self.tune.FUEL_FROM then (trip :: any).fuel else nil
		self.friends = (trip :: any).friends or {}
		self.calls = (trip :: any).calls or 0
		self.missing = {}
		for _, x in trip.missing do
			table.insert(self.missing, { what = x.what, n = x.n })
		end
		if not dirtStays(self) then
			self.lou = "mch_mop_" .. math.min(trip.plan.trip, 2)
		end
		self.number += 1
		self.road = "easy"
		self.leaveAt = if self.strange then self.now + self.tune.BREAK else nil
		Run.prepare(self)
		local gift = self.gift
		self.gift = nil
		if gift then
			-- it is on the bus already: Lou says what it is, nobody has to do anything
			tell(self, "part", { id = Profile.GIFTS[gift], step = "on", gift = true })
			tell(self, "say", { line = "mch_gift_" .. gift, by = "lou" })
		else
			tell(self, "say", { line = string.format("mch_hi_%02d", (self.seed + self.number) % 10 + 1), by = "lou" })
		end
		if (self.number - 1) % 5 == 0 and self.number > 1 and self.number <= 21 then
			tell(self, "say", { line = string.format("rad_stg_%02d", (self.number - 1) // 5), by = "radio" })
		end
		all(self)
	end
	local out = self.out
	self.out = {}
	return out
end

-- what Marge says when the gate opens. In round 1 the later trips are dry too, so only lines that are true
Run.TRUE_LATER = { 1, 3, 5, 10, 11, 12 }
Run.FIRST = { 2, 1, 3 } -- how many lines the first trips have
function Run.opening(self: Run): string
	local n = self.number
	local big = self.trip.plan.big
	if self.trip.plan.sunny then
		return "qui_radio_" .. self.seed % 4 + 1
	elseif big and n > 20 then
		return "rad_big_" .. big
	elseif self.trip.plan.quiet and n > 20 then
		return "rad_quiet_" .. (n // 5) % 3 + 1
	end
	for _, step in self.tune.LATE do
		if step.from == n then
			return step.line -- it says what is harder from now on
		end
	end
	local twist = Twists.find(self.trip.plan.twists and self.trip.plan.twists[1])
	if twist then
		return twist.line
	end
	if n <= 3 then
		return string.format("rad_t%d_%02d", n, (self.seed + n) % Run.FIRST[n] + 1)
	end
	return string.format("rad_lat_%02d", Run.TRUE_LATER[(self.seed + n) % #Run.TRUE_LATER + 1])
end

return Run
