--!strict
--[[ Trip: the rules of one trip, from the workshop back to the workshop. A pure state machine: it knows no Roblox globals, the
server and the simulated crews (Sim/Crews) both play it. What is told with which fields: docs/contract.md.

  local trip = Trip.new(plan, secret, crew, env)    crew = { Member }, env = { bus = BusPlan, now, seed, parts, small, paint, lead?,
                                                    caught?, reached?, tune? }
  trip:place(user, at)                              where somebody stands (its feet), every step
  trip:step(dt) -> { { topic, data, user? } }         everything there is to tell. With a user only this one hears it
  trip:act(user, topic, a, b)                       wheel, use, hold, point, doubt
  trip:feel(user, steer, slow, arms)
  trip:join(member), trip:leave(user)
  trip:state(user) -> State
  trip.finished / trip.over                         it stands in the workshop again / the run has ended ]]
local Ail = require("./Ail") :: (any) -> any
local Air = require("./Air") :: (any) -> any
local Config = require("../Config")
local Course = require("./Course") :: any
local Rng = require("./Rng")
local Blimp = require("./Blimp") :: (any) -> any
local Bold = require("./Bold") :: (any) -> any
local Both = require("./Both") :: any
local Boss = require("./Boss") :: (any) -> any
local Breaks = require("./Breaks") :: (any) -> any
local Buttons = require("./Buttons") :: (any, any) -> any
local Calls = require("./Calls") :: (any) -> any
local Check = require("./Check") :: (any) -> any
local Clash = require("./Clash") :: (any) -> any
local Cloth = require("./Cloth") :: (any) -> any
local Drawing = require("./Drawing") :: any
local Frozen = require("./Frozen") :: (any) -> any
local Hatch = require("./Hatch") :: (any) -> any
local Strange = require("./Strange") :: (any) -> any
local Hum = require("./Hum") :: any
local Keepsakes = require("./Keepsakes") :: any
local Kind = require("./Kind") :: (any) -> any
local Kyuti = require("./Kyuti")
local Leaver = require("./Leaver") :: (any) -> any
local Lock = require("./Lock") :: (any) -> any
local Loose = require("./Loose") :: (any) -> any
local Panel = require("./Panel") :: (any) -> any
local Paws = require("./Paws") :: (any) -> any
local Papers = require("./Papers")
local Lull = require("./Lull") :: (any) -> any
local Mess = require("./Mess") :: any
local Petrol = require("./Petrol") :: (any) -> any
local Pranks = require("./Pranks") :: (any) -> any
local Reach = require("./Reach")
local Rest = require("./Rest") :: (any) -> any
local Rover = require("./Rover") :: (any) -> any
local Shelf = require("./Shelf") :: (any) -> any
local Silly = require("./Silly") :: (any) -> any
local Stories = require("./Stories") :: any
local Tells = require("./Tells") :: any
local Thief = require("./Thief") :: (any) -> any
local Town = require("../Town")
local Tune = require("./Tune")
local Turns = require("./Turns") :: (any) -> any
local Twist = require("./Twist") :: any

local Trip = {}
Trip.__index = Trip

-- The pieces of part B, each in a file of its own. H is what they may use from here. A piece that is switched off in
-- Config.PART_B is never asked
local H = {} :: any
local MESS = Mess.piece(H)
local PIECES: { { id: string, piece: any } } = {
	{ id = "thief", piece = Thief(H) },
	{ id = "pranks", piece = Pranks(H) },
	{ id = "kind", piece = Kind(H) },
	{ id = "frozen", piece = Frozen(H) },
	{ id = "petrol", piece = Petrol(H) },
	{ id = "tyre", piece = Breaks(H) },
	{ id = "rest", piece = Rest(H) },
	{ id = "boss", piece = Boss(H) },
	{ id = "turns", piece = Turns(H) },
	{ id = "leaver", piece = Leaver(H) },
	{ id = "calls", piece = Calls(H) },
	{ id = "air", piece = Air(H) },
	{ id = "blimp", piece = Blimp(H) },
	{ id = "twists", piece = Twist.piece(H) },
	{ id = "check", piece = Check(H) },
	{ id = "shelf", piece = Shelf(H) }, -- before loose: "pick" and "own" are asked here first
	{ id = "panel", piece = Panel(H) },
	{ id = "silly", piece = Silly(H) },
	{ id = "lock", piece = Lock(H) },
	{ id = "loose", piece = Loose(H) },
	{ id = "rover", piece = Rover(H) },
	{ id = "bold", piece = Bold(H) },
	{ id = "tells", piece = Tells.piece(H) },
	{ id = "ail", piece = Ail(H) },
	{ id = "clash", piece = Clash(H) },
	{ id = "strange", piece = Strange(H) },
	{ id = "mess", piece = MESS },
	{ id = "draw", piece = Drawing.piece(H) }, -- before keeps: a kid with a picture of its own leaves nothing else
	{ id = "stories", piece = Stories.piece(H) },
	{ id = "keeps", piece = Keepsakes.piece(H) },
	{ id = "lull", piece = Lull(H) }, -- after everybody who plans something on a road
	{ id = "hatch", piece = Hatch(H) }, -- after lull and stories: it takes a road that nobody else wants
	{ id = "cloth", piece = Cloth(H) },
	{ id = "hum", piece = Hum.piece(H) },
	{ id = "paws", piece = Paws(H) }, -- after the others: whoever let go in this step has let go
}
for _, p in PIECES do
	if
		p.id == "panel"
		or p.id == "silly"
		or p.id == "paws"
		or p.id == "loose"
		or p.id == "shelf"
		or p.id == "hatch"
	then
		H[p.id] = p.piece -- the others ask these
	end
end
local function pieces(self: any, name: string, ...: any): any
	for _, p in PIECES do
		local f = p.piece[name]
		if type(f) == "function" and self.on[p.id] then
			local back: any = (f :: any)(self, ...)
			if back ~= nil then
				return back
			end
		end
	end
	return nil
end

export type V = any -- a Vector3; in the tests Luau's own vector, which is the same thing
export type Event = { any } -- topic, data, and who hears it (nil = everybody)
export type Member = {
	user: number,
	animal: string,
	stripe: number,
	item: string?,
	itemId: number?, -- which extinguisher, which alien, whose paw
	second: number?, -- the kid at the other paw (Sim/Paws)
	spraying: boolean?,
	inside: boolean,
	at: V?,
	last: number, -- when it did something
	wrongs: number,
	barred: number?, -- somebody had to take the wheel away: not again before
	did: number, -- when it did something that helped
	steer: number,
	slow: boolean,
	arms: boolean,
	sticky: number, -- until then
	spitTill: number?, -- slowed walking after a refused fake spat goo
	late: number?, -- comes running, on board at this time
	-- courage: 0 to 100. At 0 you are a ball on the floor until somebody opens the hood (docs/wear.md)
	courage: number,
	top: number, -- it cannot get higher than this until the workshop
	curled: boolean,
	downAt: number,
	heldAt: number, -- when a friend last had a paw on the hood
	helper: Helper?,
	kidTold: number?,
	satTill: number?, -- sat down when the bus braked
	burnt: boolean?, -- the cocoa in its paws comes from the burning machine
	hat: boolean?, -- from the Lost and Found box, until the workshop
	seat: number?, -- sits there, until it gets up or a kid needs the place
}
-- a kid on its way to somebody who is curled up
type Helper = { id: number, at: V, from: V, step: string, since: number, pull: number }
export type Alien = {
	id: number,
	rider: any,
	real: string?,
	turns: { string },
	turn: number,
	mode: string, -- "away" "kid" "thing" "own" "hop" "pant" "tired" "held" "twins" "boxed" "gone"
	at: V,
	thing: any?,
	copied: number?, -- the id of the kid it looks like
	mischief: number,
	eye: number,
	next: number, -- when the next step of a change or a chase comes
	hops: number,
	by: number?,
	bold: number?, -- so many steps nobody has stopped it (Sim/Bold)
	known: boolean, -- somebody has seen what it is (the crew may talk about it)
	fault: string?, -- what is wrong with its card (Papers)
	ask: string?, -- the tester panel wants this mistake next
}
export type R = {
	rider: any,
	seat: number,
	mood: number,
	want: string?,
	since: number,
	with: number?,
	blanket: boolean?,
	dampAt: number?, -- then its blanket is wet through and gets kicked off
	copied: boolean?, -- an alien that looks like somebody with a blanket: nothing real lies over it
	busy: number, -- still walking until then
	up: boolean?,
	alien: Alien?,
	card: any?, -- what it shows when somebody asks (Check)
	helps: number?, -- whom it is getting up just now
	helped: boolean?, -- each kid does it once in a trip
	arms: number?, -- holds the hand of this one
	friend: number?, -- ... and this one has the other paw (Sim/Paws)
	woke: boolean?, -- was woken at its own stop: sleepy and cross, somebody has to take its hand
	had: string?, -- what it asked for last
	cared: number?, -- when its last wish was over
	bag: string?, -- the kid in the costume: what is in its bag ...
	bagN: number?,
	leaves: number?, -- ... and when it is out of the door with it
	asked: number?,
	gripes: { string }?, -- what it will tell at home (Sim/Calls)
	bothered: number?, -- seconds beside a puddle, in the dark, in a draught
	sweet: boolean?, -- has had its candy complaint forgiven
	hadCandy: boolean?, -- has been handed a candy this trip
	loo: number?, -- in the little house at the petrol station until then
	frozen: number?, -- stiff with cold: seconds left on its clock
	page: boolean?, -- it draws (Sim/Drawing)
	picture: any?, -- and this is what it made
	water: number?, -- fish: 3 = the bowl is full, 1 = nearly empty. The bowl of a fake never sinks
	sinks: number?, -- ... and when it goes down by one
	bowl: boolean?, -- no fish, but at home under water: wears its bowl of air (Town.airy)
	walkie: string?, -- how it holds the toy walkie-talkie: "carry", "hands", "ear" (Folk/Walkie)
}
type Answer = { at: number, line: string, by: number, after: Answer?, wait: number? }
type Hold = { done: number, by: { [number]: boolean }, told: number }
type Danger = {
	id: string,
	since: number,
	step: string, -- "sign" "here"
	kid: string?,
	dist: number?, -- hitchhiker: where it stands on this leg
	slow: number, -- so long the bus went slowly beside it
	at: V?,
	n: number?, -- the window
	by: number?,
	told: boolean?, -- for simulated crews
	kind: boolean?, -- a friend by now: it does nothing bad
	side: number?, -- -1 left, 1 right (Sim/Strange)
	warn: string?, -- the words on the Hitchhiker's sign, when he is a friend
}
type Spot = { w: any, since: number, stopped: boolean }
-- dry on the pile, how dry each one on the rack is (0 to 1), seats with a damp one, pushed out of the mirror until then
type Rack = { dry: number, hang: { number }, damp: { number }, asideTill: number, told: number, most: number }
type Twins = { a: number, b: number, till: number }
export type Trip = {
	actors: { [string]: boolean }?, -- the kids of today's story until it is told (Sim/Stories)
	beside: { [string]: string }?, -- who sits next to whom because of it
	stories: { [string]: number },
	choice: string?,
	plan: any,
	bus: any,
	tune: any,
	rng: any,
	t: number,
	out: { Event },
	phase: string,
	since: number,
	leg: number,
	dist: number,
	speed: number,
	x: number,
	-- what the crew can lose
	lead: number,
	low: boolean?,
	lamps: { boolean },
	lost: { number },
	relit: number,
	calm: number,
	sad: number,
	litAt: number?, -- the light goes on again by itself
	sung: number, -- the leg in which they sang
	courageAt: number,
	courageTold: { [number]: number },
	past: { [number]: { courage: number, top: number } }, -- who left and comes back is as brave as before
	lostAt: number?,
	caughtBefore: number,
	learns: boolean, -- the first way out of the storm took it long: the next ones are easier, on trips 1 to 5
	need: number,
	done: number,
	till: number,
	stormAt: number,
	strikeAt: number,
	wrongAt: number,
	back: number,
	backDist: number,
	-- the bus
	lit: boolean,
	door: boolean,
	windows: { { open: boolean, curtain: boolean, air: number? } }, -- air: since when a player lets fresh air in
	hurried: number?, -- the stop is told once that its time runs out
	things: { any },
	jug: boolean, -- somebody with a bowl rides today, so the jug stands at the pump
	mugs: { number },
	warm: boolean?, -- the workshop already used a thermos for this trip
	filling: { boolean },
	mugTold: number?,
	noCocoa: number?,
	mess: { any },
	messId: number,
	leaks: { number },
	leakAt: number,
	leakSince: { [number]: number },
	gushAt: number, -- when the open windows let the next water in
	steadyMug: { boolean },
	duoLog: { [string]: boolean },
	eyeAt: number,
	squeakAt: number,
	frontAt: number,
	backAt: number,
	motherAt: number?, -- trip 1: when Nika's mother says her second line
	rushLeg: number,
	stopWaveBy: { [number]: boolean },
	emptyChoreAt: number,
	lowJobAt: number?,
	rack: Rack?, -- the few blankets, from trip 3 on
	rackAt: V, -- the drying rack hangs over the first bench on the left
	parts: { [string]: boolean },
	small: { [string]: number },
	paint: string,
	reached: number,
	water: string,
	mode: string,
	-- who is on board
	riders: { [number]: R },
	aliens: { Alien },
	boxed: number,
	boxOpen: boolean,
	boxEscapeAt: number?,
	cards: { string },
	home: { any },
	missed: { string },
	chores: number, -- puddles and open windows that are still to come
	photos: { any },
	coins: number,
	wantAt: number,
	speech: number,
	chatAt: number, -- not before then does a fish remark on something again
	chatted: { [string]: boolean }, -- what was remarked on this trip already
	answer: Answer?, -- what somebody is about to say to that
	moodAt: number,
	-- the crew
	members: { [number]: Member },
	order: { number },
	driver: number?,
	driverAt: number,
	driverSince: number,
	pedal: number, -- so long the pedal has been held for nothing
	holds: { [string | number]: Hold }, -- shared job name, or drinker's user id
	pointed: { [number]: number },
	doubts: { [number]: number },
	hornTold: number?,
	on: { [string]: boolean }, -- which pieces of part B are played: Config.PART_B
	gone: { [string]: boolean }, -- "lamp7", "mug2": stolen, nobody can use it
	missing: { any }, -- what the kid in the costume has, id = still in its bag
	-- a stop
	extra: number, -- it lasts so much longer, because somebody has to be walked to its door
	queue: { any },
	spots: { [number]: Spot },
	refused: { [number]: boolean },
	offAt: number,
	boardAt: number,
	shutAt: number?,
	hornAt: number?,
	gateAt: number?, -- the gate at home is up from then on
	alones: number,
	charge: { [number]: number },
	cups: number,
	chargeAt: number,
	chargeTold: number?,
	ropeAt: number?,
	lookAt: number?, -- is anybody left on the road?
	greeted: boolean,
	twins: Twins?,
	leaveAt: number?, -- in the workshop: the clock over the gate, only when somebody on board is a stranger
	-- a leg
	slowFree: number,
	squeaked: boolean?,
	halt: boolean?,
	soonDone: boolean,
	upDone: boolean,
	bumpNext: number,
	waveNext: number,
	waving: boolean,
	climb: number?,
	quiet: number,
	hushed: boolean?, -- the quiet stretch: nothing new begins (Sim/Lull) ...
	settles: boolean?, -- ... and before it nobody wishes for anything new
	saidAt: number?, -- when somebody spoke last
	changeStep: number,
	pullTo: string?,
	pullTill: number,
	danger: Danger?,
	dangerDone: boolean,
	answered: { [string]: number },
	roof: boolean?,
	troubleDone: boolean,
	work: { id: string, done: number, flow: boolean?, k: number? }?,
	workTold: number?,
	workHorn: number?,
	-- the end
	finished: boolean?,
	over: string?,
	right: V,
	behind: V,
	stats: { [string]: number },
	helps: { [number]: { [string]: number } }, -- what each one did for the kids: Sim/Star
	jobs: { [number]: { [string]: number } }, -- how often each one has done which job, so that nobody explains it a third time

	join: (Trip, any, boolean?) -> (),
	leave: (Trip, number) -> (),
	reset: (Trip, number) -> (),
	place: (Trip, number, V) -> (),
	act: (Trip, number, any, any, any) -> (),
	feel: (Trip, number, any, any, any) -> (),
	step: (Trip, number) -> { Event },
	state: (Trip) -> any,
	drive: (Trip) -> any,
	length: (Trip, number?) -> number,
	crew: (Trip) -> (),
	lazy: (Trip) -> boolean,
	pace: (Trip, any) -> number,
	active: (Trip) -> number,
	finish: (Trip, string) -> (),
	dampPlace: (Trip, V) -> number,
	openSeats: (Trip) -> { number },
	boxPlace: (Trip, R) -> number?,
	lies: (Trip) -> { [number]: any },
	test: (Trip, string, any) -> boolean,
}

local function flat(a: V, b: V): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

function Trip.new(plan: any, secret: any, crew: { any }, env: any): Trip
	local bus = env.bus
	local tune: typeof(Tune) = Course.over(plan.trip, env.tune or Tune)
	local self: Trip = setmetatable({}, Trip) :: any
	self.on, self.extra = env.on or Config.PART_B, 0
	self.plan, self.bus, self.tune = plan, bus, tune
	self.jug = Town.wet(plan)
	self.rng = Rng.new(env.seed or plan.seed)
	self.t = env.now or 0
	self.out = {} :: { Event }
	self.right = (bus.HANDLES[2] - bus.HANDLES[1]) / 12 -- one stud to the right
	self.behind = (bus.CREW_OUT[1] - bus.CREW_OUT[2]) / 12 -- one stud to the back
	self.quiet = self.t
	self.phase, self.since, self.leg, self.dist, self.speed, self.x = "workshop", self.t, 0, 0, 0, 0
	self.lead = env.lead or tune.LEAD
	self.lamps = table.create(10, true)
	self.lit = true
	self.door = true
	self.windows = {}
	for i = 1, 10 do
		self.windows[i] = { open = false, curtain = false }
	end
	self.riders = {} :: { [number]: R }
	self.refused = {} :: { [number]: boolean }
	self.things = {
		{ id = 101, kind = "extinguisher", spot = 1 },
	}
	self.alones = 0 -- so often somebody alone got up without help
	-- what the tools still hold, 0 to 1 each, and the cups in the cocoa machine
	self.charge = { [101] = 1 } :: { [number]: number }
	self.cups = tune.CUPS
	self.chargeAt = 0
	self.mugs = { 0, 0 }
	self.filling = { false, false }
	self.steadyMug = { false, false }
	self.mess = {}
	self.messId = 0
	self.leaks = {}
	self.leakAt = self.t + tune.LEAK_EVERY[math.clamp(#crew, 1, 4)] * 0.7
	self.leakSince = {}
	self.gushAt = 0
	self.duoLog = {}
	self.eyeAt, self.squeakAt = -99, -99
	self.frontAt, self.backAt, self.rushLeg = -99, -99, 0
	self.stopWaveBy = {}
	self.emptyChoreAt = self.t + 3.5
	self.rackAt = if bus.RACK then bus.RACK.Position else (bus.SEATS[1].at.Position + bus.SEATS[2].at.Position) / 2
	if plan.trip >= tune.DAMP_FROM then
		local most = tune.BLANKETS[math.clamp(#crew, 1, 4)]
		self.rack = { dry = most, hang = {}, damp = {}, asideTill = 0, told = 0, most = most }
	end
	self.helps, self.jobs, self.chores = {}, {}, 0
	self.leaveAt = env.leaveAt
	self.boxed = 0
	self.boxOpen = false
	self.boxEscapeAt = nil
	self.cards = {} :: { string }
	self.home = {} :: { any }
	self.missed = {} :: { string }
	self.photos = {} :: { any }
	self.coins = 0
	self.parts = env.parts or {}
	self.small = env.small or {}
	self.paint = env.paint or "sun"
	self.reached = env.reached or 1
	self.water, self.mode = "dry", "wheels"
	self.caughtBefore = env.caught or 0
	self.learns = env.learns == true
	self.members = {} :: { [number]: Member }
	self.order = {} :: { number }
	self.driver = nil :: number?
	self.driverAt, self.driverSince, self.pedal = 0, 0, 0
	self.holds = {} :: { [string | number]: Hold }
	self.aliens = {} :: { Alien }
	for _, a in secret.aliens do
		table.insert(self.aliens, {
			id = a.rider,
			rider = nil,
			real = a.real,
			turns = a.turns,
			turn = 0,
			mode = "away",
			at = bus.IN,
			mischief = 0,
			eye = 0,
			next = 0,
			hops = 0,
			known = false,
			fault = a.fault,
		})
	end
	self.wantAt, self.sad, self.calm, self.lost, self.relit = self.t + 8, 0, self.t, {}, -99
	self.sung, self.courageAt, self.courageTold, self.past = 0, 0, {}, {}
	self.answered, self.pointed, self.doubts = {}, {}, {}
	self.changeStep, self.strikeAt, self.wrongAt = 0, 0, -99
	self.moodAt, self.speech = 0, 0
	self.chatAt, self.chatted = self.t + 12, {}
	self.stats = {
		grabs = 0,
		right = 0,
		boxed = 0,
		wrong = 0,
		wants = 0,
		gave = 0,
		lampsLost = 0,
		hunts = 0,
		doorStops = 0,
		curls = 0, -- so often somebody curled up
		byKid = 0,
		slowUp = 0, -- so often it took longer than 15 s to get up again
		downMost = 0,
		scared = 0, -- courage lost to dangers, all together
		dangers = 0,
		dangersWrong = 0,
		caught = 0,
		freed = 0, -- broken out again
		bumps = 0,
		songs = 0,
		mugs = 0, -- drunk by the crew
		slept = 0, -- kids asleep at their stop
		carried = 0, -- ... walked to their door by the paw
		dropped = 0, -- ... put down in the rain
		spilled = 0,
		broken = 0,
		packed = 0, -- stood at the door with its bag
		walked = 0, -- ... and really went
		frozen = 0,
		warmed = 0, -- thawed
		kind = 0, -- kinder answers to a danger
		pranks = 0, -- foam, box, braking
		taken = 0, -- by the kid in the costume
		gaveBack = 0,
		lost = 0,
		low = 100, -- the least courage anybody had
	}
	if (self.small.thermos or 0) > 0 then
		self.small.thermos -= 1
		self.mugs = { 1, 1 }
	end
	self.gone, self.missing = {}, {}
	pieces(self, "new", secret, env)
	for _, m in crew do
		Trip.join(self, m, true)
	end
	return self
end

-- ---------------------------------------------------------------- helpers
local function tell(self: Trip, topic: string, data: any, to: number?)
	table.insert(self.out, { topic, data, to } :: any)
end
local function duo(self: Trip, tag: string)
	if #self.order < 2 or self.duoLog[tag] then
		return
	end
	self.duoLog[tag] = true
	tell(self, "duo", { tag = tag })
end
local function zoneWork(self: Trip, z: number)
	if #self.order < 2 then
		return
	end
	if z < 2 then
		self.frontAt = self.t
	else
		self.backAt = self.t
	end
	if
		self.rushLeg ~= self.leg
		and math.abs(self.frontAt - self.backAt) <= self.tune.RUSH_WINDOW
		and self.t - math.min(self.frontAt, self.backAt) <= self.tune.RUSH_WINDOW
	then
		self.rushLeg = self.leg
		duo(self, "rush_split")
		self.lead = math.min(self.tune.LEAD_MOST, self.lead + 1.5)
	end
end
-- it helped the kids (what, for the drawing) and it was this job (for the enamel plate that explains a job twice)
local function credit(self: Trip, user: number?, what: string?, n: number, job: string?)
	if not user then
		return
	end
	if what then
		local h = self.helps[user] or {}
		self.helps[user] = h
		h[what] = (h[what] or 0) + n
	end
	if job then
		local j = self.jobs[user] or {}
		self.jobs[user] = j
		j[job] = (j[job] or 0) + 1
	end
end
local function rackState(self: Trip): any
	local k = self.rack
	return k and { dry = k.dry, hang = table.clone(k.hang), damp = table.clone(k.damp), aside = self.t < k.asideTill }
end
local function rackTold(self: Trip)
	if self.rack then
		self.rack.told = self.t + 1
		tell(self, "rack", rackState(self))
	end
end
-- somebody lets go of a blanket: the dry one is back on the pile, the damp one lies on the nearest seat
local function layDown(self: Trip, item: string, at: V?)
	local k = self.rack
	if not k then
		return
	end
	if item == "blanket" then
		k.dry += 1
	else
		table.insert(k.damp, Trip.dampPlace(self, at or self.bus.IN))
	end
	rackTold(self)
end
local function say(self: Trip, line: string, by: any, words: any?)
	self.saidAt = self.t
	by = if by == "radio" and (self :: any).marge then "marge" else by -- today she says it herself
	tell(self, "say", { line = line, by = by, words = words })
end
-- one of the lines k_cold_01 to k_cold_08
local function line(self: Trip, name: string, most: number): string
	return string.format("%s_%02d", name, self.rng:int(1, most))
end
-- The button on the screen decides what is in reach. This is only the outer limit, and it must be the wider one:
-- a button that is shown and then refused is worse than one shown a step too late
local function near(self: Trip, m: Member, at: V, range: number): boolean
	local p = m.at
	if not p then
		return false
	end
	local dy = (p.Y - at.Y) * 0.5
	local d = flat(p, at)
	if math.sqrt(d * d + dy * dy) > range + 5 then
		return false
	end
	return Reach.canReach(self.bus, p, at, self.door == true, self.parts.door == true)
end
local function seatAt(self: Trip, n: number): V
	return self.bus.SEATS[n].at.Position
end
local function setLead(self: Trip, by: number, why: string)
	self.lead = math.clamp(self.lead + by, -20, self.tune.LEAD_MOST)
	tell(self, "lead", { by = by, why = why })
end
function Trip.active(self: Trip): number
	local n = 0
	for _, m in self.members do
		local helps = self.t - m.did < self.tune.USEFUL
		if not m.late and not m.curled and self.t - m.last < self.tune.ACTIVE and helps then
			n += 1
		end
	end
	return math.max(n, 1)
end
local function anyInside(self: Trip): boolean
	for _, m in self.members do
		if m.inside and not m.late then
			return true
		end
	end
	return false
end
local function allInside(self: Trip): boolean
	for _, m in self.members do
		if not m.inside and not m.late then
			return false
		end
	end
	return true
end
local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- everybody on board in the order of their ids: a random pick is the same on every machine
local function list(self: Trip, ok: ((R) -> boolean)?): { R }
	local l = {}
	for _, r in self.riders do
		if not ok or ok(r) then
			table.insert(l, r)
		end
	end
	table.sort(l, function(a: R, b: R)
		return a.rider.id < b.rider.id
	end)
	return l
end

-- Lamps are only light. The one nearest to where it happened goes out; without a place they go from the back
function Trip.loseLamp(self: Trip, why: string, at: V?)
	if self.phase == "workshop" or self.phase == "over" then
		return
	end
	-- never more than two in ten seconds
	while #self.lost > 0 and self.t - self.lost[1] > self.tune.LAMPS_IN do
		table.remove(self.lost, 1)
	end
	if #self.lost >= self.tune.LAMPS_AT_ONCE then
		return
	end
	local best, far = nil :: number?, math.huge
	for n = 10, 1, -1 do
		if self.lamps[n] then
			local d = if at then flat(self.bus.LAMPS[n], at) else 0
			if d < far then
				best, far = n, d
			end
		end
	end
	if best then
		self.lamps[best] = false
		table.insert(self.lost, self.t)
		self.stats.lampsLost += 1
		tell(self, "lamp", { n = best, on = false, why = why })
	end
end
local function light(self: Trip, n: number, why: string)
	self.lamps[n] = true
	tell(self, "lamp", { n = n, on = true, why = why })
end
-- a row is dark when both of its lamps are out, or the switch is off
function Trip.dark(self: Trip, at: V): boolean
	for row, z in self.bus.ROW_Z do
		if math.abs(at.Z - z) <= 3.25 then
			return not self.lit or not (self.lamps[row * 2 - 1] or self.lamps[row * 2])
		end
	end
	return false
end

-- ---------------------------------------------------------------- the crew
function Trip.join(self: Trip, m: any, now: boolean?)
	local old = self.members[m.user]
	if old then
		return
	end
	local stands = self.phase == "workshop" or self.phase == "over"
	local past = self.past[m.user]
	self.members[m.user] = {
		user = m.user,
		animal = m.animal or "bear",
		stripe = m.stripe or 1,
		inside = m.inside ~= false,
		at = m.at,
		last = self.t,
		did = self.t,
		wrongs = 0,
		steer = 0,
		slow = false,
		arms = false,
		sticky = 0,
		late = if now or stands then nil else self.t + self.tune.JOIN,
		courage = if past then past.courage else 100,
		top = if past then past.top else 100,
		curled = false,
		downAt = 0,
		heldAt = -99,
	}
	table.insert(self.order, m.user)
	Trip.crew(self)
end
-- somebody lets go of a kid's paw: inside it goes back to its seat, outside it stands in the rain and is cross
local function setDown(self: Trip, m: Member, id: number)
	local r = self.riders[id]
	if not r then
		return
	end
	r.arms = nil
	if m.inside then
		tell(self, "lay", { id = r.rider.id, by = m.user, how = "seat", seat = r.seat })
		return
	end
	self.stats.dropped += 1
	r.mood = math.min(0.3, math.max(0, r.mood + self.tune.GIVE_UP))
	r.want, r.woke, r.since, r.busy = nil, nil, self.t, self.t + 4
	-- does it live here? Then it walks to the door on its own feet, otherwise back to its seat
	self.offAt = math.max(self.offAt, self.t + 1.4)
	tell(self, "lay", { id = r.rider.id, by = m.user, how = "rain", at = m.at, home = r.up == true })
	say(self, "slp_wake_" .. self.rng:int(1, 5), r.rider.id)
end
local function drop(self: Trip, m: Member)
	local item, id = m.item, m.itemId
	if item == "kid" then
		for _, kid in { id, m.second } :: { number } do
			if not H.paws.pass(self, m, kid) then
				setDown(self, m, kid)
			end
		end
		m.item, m.itemId, m.second = nil, nil, nil
		tell(self, "carry", { user = m.user })
		return
	end
	m.item, m.itemId = nil, nil
	if item == "alien" then
		for _, a in self.aliens do
			if a.id == id then
				a.mode, a.next, a.by, a.known = "own", self.t + self.tune.CHANGE, nil, true
				a.at = m.at or a.at
			end
		end
	end
	if item then
		tell(self, "carry", { user = m.user })
	end
	if item == "blanket" or item == "wet" then
		layDown(self, item, m.at)
	elseif item then
		pieces(self, "dropped", m, item)
	end
end
-- the kid that was on its way to m goes back to its seat
local function freeHelper(self: Trip, m: Member)
	local h = m.helper
	m.helper = nil
	local r = h and self.riders[h.id]
	if h and r then
		r.helps = nil
		r.busy = self.t + 1 + flat(h.at, self.bus.SEATS[r.seat].at.Position) / self.bus.KID_RUN
	end
end
local function release(self: Trip, user: number, except: (string | number)?)
	for key, h in self.holds do
		if key ~= except and h.by[user] then
			h.by[user] = nil
			if not next(h.by) then
				self.holds[key] = nil
				local job = if type(key) == "number" then "drink" else key
				tell(self, "work", { job = job, done = 0, by = { user } })
			end
		end
	end
end
-- somebody of the crew sits down or gets up
local function sit(self: Trip, m: Member, n: number?)
	if m.seat ~= n then
		m.seat = n
		tell(self, "sit", { user = m.user, seat = n })
	end
end
-- Releasing controls is also required when the player stays but their character is replaced.
function Trip.reset(self: Trip, user: number)
	local m = self.members[user]
	if not m then
		return
	end
	drop(self, m)
	freeHelper(self, m)
	m.arms, m.slow, m.steer = false, false, 0
	local box = (self :: any).boxAt
	if box and box[user] then
		box[user] = nil
		tell(self, "outbox", { user = user })
	end
	release(self, user)
	sit(self, m, nil)
	if self.driver == user then
		Trip.wheel(self, nil)
	end
end
function Trip.leave(self: Trip, user: number)
	local m = self.members[user]
	if not m then
		return
	end
	Trip.reset(self, user)
	self.past[user] = { courage = math.max(m.courage, math.min(m.top, self.tune.UP_FRIEND)), top = m.top }
	self.members[user] = nil
	table.remove(self.order, table.find(self.order, user) or 0)
	pieces(self, "left", user)
	Trip.crew(self)
end
function Trip.crewList(self: Trip): { any }
	local l = {}
	for _, u in self.order do
		local m = self.members[u]
		table.insert(l, {
			user = u,
			animal = m.animal,
			stripe = m.stripe,
			item = m.item,
			thing = if m.item == "extinguisher" or string.sub(m.item or "", 1, 4) == "own_" then m.itemId else nil,
			inside = m.inside,
			active = self.t - m.last < self.tune.ACTIVE,
			courage = math.floor(m.courage + 0.5),
			top = m.top,
			curled = m.curled,
			hat = m.hat,
			seat = m.seat,
		})
	end
	return l
end
-- may a friend take the wheel away from whoever sits there?
function Trip.lazy(self: Trip): boolean
	return self.driver ~= nil and (self.pedal > self.tune.IDLE or self.t - self.driverSince > self.tune.ASLEEP_AT_WHEEL)
end
function Trip.crew(self: Trip)
	tell(self, "crew", { list = Trip.crewList(self) })
end
function Trip.wheel(self: Trip, user: number?)
	if self.driver == user then
		return
	end
	self.driver, self.driverAt, self.pedal = user, self.t, 0
	if user then
		release(self, user)
		sit(self, self.members[user], nil)
		self.members[user].arms = false
		self.members[user].last = self.t
		self.driverSince = self.t
	end
	tell(self, "wheel", { user = user })
end
local function carry(self: Trip, m: Member, item: string?, id: number?)
	m.item, m.itemId, m.burnt = item, id, nil
	-- which extinguisher, or whose lunch box
	local named = item == "extinguisher" or string.sub(item or "", 1, 4) == "own_"
	tell(self, "carry", { user = m.user, item = item, thing = if named then id else nil })
end

-- ---------------------------------------------------------------- courage
local function counts(self: Trip): boolean
	return self.phase ~= "workshop" and self.phase ~= "over"
end
local function braver(self: Trip, m: Member, by: number, why: string)
	if m.curled or m.late then
		return
	end
	local was = m.courage
	m.courage = math.min(m.top, m.courage + by)
	if m.courage - was >= 1 then
		tell(self, "brave", { user = m.user, by = math.floor(m.courage - was + 0.5), why = why })
	end
end
local function curl(self: Trip, m: Member)
	m.courage, m.curled, m.downAt, m.arms = 0, true, self.t, false
	m.top = math.max(self.tune.TOP_LEAST, m.top - self.tune.TOP_LESS)
	self.stats.curls += 1
	drop(self, m)
	release(self, m.user)
	sit(self, m, nil)
	if self.driver == m.user then
		Trip.wheel(self, nil)
	end
	tell(self, "curl", { user = m.user, on = true })
	Trip.crew(self)
end
-- slowly, without a word
local function sink(self: Trip, m: Member, by: number, why: string)
	-- who only stands there is not afraid either: a friend who went to eat something is no extra work
	if not m.curled and not m.late and self.t - m.last < self.tune.ACTIVE * 2 then
		m.courage -= by
		local k = "lost_" .. why
		self.stats[k] = (self.stats[k] or 0) + by
		self.stats.low = math.min(self.stats.low, m.courage)
		if m.courage <= 0 then
			curl(self, m)
		end
	end
end
local function scare(self: Trip, m: Member, by: number, why: string)
	if m.curled or m.late or not counts(self) then
		return
	end
	tell(self, "scare", { user = m.user, by = -by, why = why })
	sink(self, m, by, why)
end
local function getUp(self: Trip, m: Member, by: number?, kid: number?)
	local long = self.t - m.downAt
	self.stats.downMost = math.max(self.stats.downMost, long)
	self.stats.slowUp += if long > 15 then 1 else 0
	self.stats.byKid += if kid then 1 else 0
	m.curled = false
	m.courage = math.min(m.top, if kid then self.tune.UP_KID else self.tune.UP_FRIEND)
	m.last = self.t
	freeHelper(self, m)
	tell(self, "curl", { user = m.user, on = false, by = by, kid = kid })
	Trip.crew(self)
end
-- may this kid open somebody's hood? soon = also one that is only just walking to its seat
local function helpful(self: Trip, r: R, soon: boolean?): boolean
	return not r.alien
		and not r.up
		and not r.helped
		and not r.helps
		and not r.arms
		and r.want ~= "asleep"
		and r.want ~= "fight"
		and r.mood >= self.tune.HAPPY
		and (soon == true or self.t > r.busy)
end
-- the next corner on the way from one place to another, through the door when one of them is outside
local function corner(self: Trip, from: V, to: V): V
	local bus = self.bus
	local out, goes = math.abs(from.X) > bus.INNER_X, math.abs(to.X) > bus.INNER_X
	if out == goes then
		return to
	end
	local here, there = bus.IN, bus.STEP_OUT.Position
	if out then
		here, there = there, here
	end
	return if flat(from, here) > 1 and math.abs(from.Z - bus.IN.Z) > 1.2 then here else there
end
-- how fast somebody may walk who has a kid by the paw
function Trip.pace(self: Trip, m: any): number
	return H.paws.pace(self, m)
end
function Trip.alone(self: Trip): boolean
	return #self.order == 1
end
local function curled(self: Trip, dt: number)
	local standing, down = false, 0
	for _, u in self.order do
		local m = self.members[u]
		if m.late or (not m.curled and self.t - m.last < self.tune.ACTIVE) then
			standing = true
		end
		if not m.curled then
			continue
		end
		down += 1
		local at = m.at
		if not at or self.t - m.heldAt < 0.5 then
			continue -- a friend is at it
		end
		local h = m.helper
		if self.tune.KIDS_HELP and not h and self.t - m.downAt > self.tune.KID_AFTER and self.phase ~= "over" then
			-- the nearest happy kid climbs down
			local best: R?, far = nil, math.huge
			for _, r in self.riders do
				local d = flat(self.bus.SEATS[r.seat].at.Position, at)
				if helpful(self, r) and d < far then
					best, far = r, d
				end
			end
			local r = best
			if r then
				local way = self.bus.way(r.seat)
				h = { id = r.rider.id, at = way[#way], from = way[#way], step = "walk", since = self.t, pull = 0 }
				m.helper = h
				r.helps = u
				if r.want then
					r.want = nil
					tell(self, "want", { id = r.rider.id })
				end
				tell(self, "help", { id = r.rider.id, user = u })
			end
		end
		if h then
			local r = self.riders[h.id]
			if not r then
				m.helper = nil
			elseif h.step == "walk" then
				local to = corner(self, h.at, at)
				local far, go = flat(h.at, to), self.bus.KID_RUN * dt
				if flat(h.at, at) < 2.4 then
					h.step = "pull"
				elseif far > 0 then
					h.at += (to - h.at) * math.min(1, go / far)
				end
			else
				h.pull += dt
				if self.t > (m.kidTold or 0) then
					m.kidTold = self.t + 0.2
					tell(self, "work", { job = "up:" .. u, done = math.min(1, h.pull / self.tune.GET_UP), by = {} })
				end
				if flat(h.at, at) > 5 then
					h.step = "walk"
				elseif h.pull >= self.tune.GET_UP then
					r.helped = true
					getUp(self, m, nil, h.id)
				end
			end
		end
	end
	-- everybody is a ball, and nobody is left who could help
	if down == 0 or standing or self.phase == "over" then
		self.lostAt = nil
		return
	end
	local help: any = self.tune.KIDS_HELP and self.phase == "stop" and (#self.queue > 0 or next(self.spots) ~= nil)
	for _, m in self.members do
		help = help or m.helper ~= nil or (m.curled and self.t - m.heldAt < 0.5)
	end
	for _, r in self.riders do
		help = help or (self.tune.KIDS_HELP and helpful(self, r, true))
	end
	-- alone you may pull yourself together, once a trip
	help = help or Trip.alone(self) and self.alones < self.tune.ALONE_UP
	if help then
		self.lostAt = nil
	elseif not self.lostAt then
		self.lostAt = self.t + self.tune.ALL_DOWN
	elseif self.t > self.lostAt then
		Trip.finish(self, "courage")
	end
end
local function courage(self: Trip, dt: number)
	for _, m in self.members do
		if m.at and m.inside and not m.late and not m.curled then
			if self.phase == "caught" then
				sink(self, m, self.tune.CAUGHT_COURAGE * dt, "storm")
			end
			local d = self.danger
			if d and d.step == "here" and d.at and flat(m.at, d.at) <= self.tune.SCARE_NEAR then
				sink(self, m, self.tune.FEAR * dt, "near")
			end
			if m.seat and self.phase ~= "caught" and not self.waving and not (d and d.step == "here") then
				-- a moment off your feet
				m.courage = math.min(m.top, m.courage + self.tune.SIT_COURAGE * dt)
			end
			if Trip.dark(self, m.at) then
				sink(self, m, self.tune.DARK * dt * (if self.parts.lamps then 0.5 else 1), "dark")
			end
		end
	end
	curled(self, dt)
	if self.motherAt and self.t > self.motherAt then
		self.motherAt = nil
		if self.phase == "stop" then
			say(self, "fam_shk_04", "family")
		end
	end
	-- the light goes on again by itself, so nobody can leave the others in the dark
	if self.litAt and self.t > self.litAt and not (self.danger and self.danger.id == "lanternfish") then
		self.litAt, self.lit = nil, true
		tell(self, "light", { on = true })
	end
	if self.t > self.courageAt then
		self.courageAt = self.t + 0.5
		local new, map = false, {}
		for u, m in self.members do
			local k = math.floor(m.courage + 0.5)
			new = new or self.courageTold[u] ~= k
			self.courageTold[u] = k
			map[tostring(u)] = k
		end
		if new then
			tell(self, "courage", map)
		end
	end
end

-- the bus pulls away: whoever is still outside runs after it, jumps onto the back step and comes in at the back
local function rope(self: Trip)
	for _, u in self.order do
		local m = self.members[u]
		if not m.inside and not m.late then
			local from = m.at
			m.at, m.inside = self.bus.BACK_LOCK.Position - self.behind * 3, true
			tell(self, "rope", { user = u, from = from, how = "back" })
		end
	end
end

function Trip.place(self: Trip, user: number, at: V)
	local m = self.members[user]
	if not m or m.late then
		return
	end
	if m.at and flat(m.at, at) > 0.5 then
		m.last = self.t
	end
	m.at = at
	if m.seat and flat(at, self.bus.SEATS[m.seat].at.Position) > 5 then
		sit(self, m, nil)
	end
	-- between the walls and on the floor. The strip in front of the nose is outside: whoever walks back from a tree there
	-- was once taken for inside and left standing on the road
	local was = m.inside
	-- A body on a seat hangs lower than one that stands, a tall one with its feet under the floor: once it was taken for outside
	-- and pulled in through the round door at the back
	m.inside = m.seat ~= nil
		or math.abs(at.X) < self.bus.WIDTH / 2 + 0.2
			and at.Z > 1.2 - self.bus.LENGTH / 2
			and at.Z < self.bus.LENGTH / 2 + 0.4
			and at.Y > -0.7
	if m.inside ~= was then
		Trip.crew(self) -- the sign with the next step asks where you are
	end
end

function Trip.feel(self: Trip, user: number, steer: any, slow: any, arms: any)
	local m = self.members[user]
	if not m or m.late or m.curled or type(steer) ~= "number" or steer ~= steer then
		return
	end
	steer = math.clamp(steer, -1, 1)
	if math.abs(steer - m.steer) > 0.1 or (slow == true) ~= m.slow then
		m.last = self.t
	end
	if self.driver == user and (math.abs(steer) > 0.1 or slow == true) then
		self.driverSince = self.t
	end
	m.steer, m.slow = steer, slow == true
	m.arms = arms == true and not m.item and self.driver ~= user
end

-- ---------------------------------------------------------------- who sits where
-- What lies on which seat. One rule for everything, now and later: a place counts as taken as long as something lies there, for
-- kids, for the crew and for the next thing. A piece that puts something on a seat says so in `blocks(self, taken)`
local function lies(self: Trip): { [number]: any }
	local taken = {}
	for _, n in if self.rack then self.rack.damp else {} do
		taken[n] = "damp"
	end
	pieces(self, "blocks", taken)
	return taken
end
Trip.lies = lies
local function openSeats(self: Trip): { number }
	local taken: { [number]: any }, mine: { [number]: boolean } = lies(self), {}
	for _, r in self.riders do
		taken[r.seat] = true
	end
	for _, m in self.members do
		if m.seat then
			mine[m.seat] = true
		end
	end
	local l = {}
	for _, n in self.bus.open(self.parts) do
		if not taken[n] and not mine[n] then
			table.insert(l, n)
		end
	end
	if #l == 0 then
		-- kids come first: whoever of the crew sits gets up for them (see board)
		for n in mine do
			table.insert(l, n)
		end
		table.sort(l)
	end
	return l
end
Trip.openSeats = openSeats
local function neighbour(n: number): number
	return if n % 2 == 1 then n + 1 else n - 1
end
local function seatOf(self: Trip, n: number): R?
	for _, r in self.riders do
		if r.seat == n then
			return r
		end
	end
	return nil
end
-- Sisters sit side by side whenever both ride, and are calmer that way: Nika and Lana Kyuti, Elfi and Josie Buckley. Whoever
-- copies one of them does the same
local ELFI, JOSIE = "kid_57", "kid_59"
local SISTER: { [string]: string } = {
	kid_53 = "kid_56",
	kid_56 = "kid_53",
	[ELFI] = JOSIE,
	[JOSIE] = ELFI,
}
-- On a trip with a story somebody else may sit there (Sim/Stories): "crew" = the place stays free for one of the crew
local function sisterOf(self: Trip, kid: string): string?
	local today = self.beside and self.beside[kid]
	return if today == "" then nil else today or SISTER[kid]
end
-- a kid of today's story, until that is told: nothing else begins with it
local function actor(self: Trip, r: R): boolean
	return self.actors ~= nil and self.actors[r.rider.kid] == true
end
-- a seat that is kept free for one of the crew because of the story: nothing is put down there
local function promised(self: Trip, n: number): boolean
	local r = if self.actors then seatOf(self, neighbour(n)) else nil
	return r ~= nil and sisterOf(self, r.rider.kid) == "crew"
end
local function together(self: Trip, r: R): R?
	local sister = sisterOf(self, r.rider.kid)
	local o = if sister then seatOf(self, neighbour(r.seat)) else nil
	return if o and o.rider.kid == sister then o else nil
end
-- is this kid still to come?
local function expected(self: Trip, kid: string): boolean
	if kid == "crew" then
		return self.actors ~= nil
	end
	for _, r in self.riders do
		if r.rider.kid == kid then
			return false
		end
	end
	if table.find(self.missed, kid) then
		return false
	end
	for i = math.max(self.leg, 1), #self.plan.legs do
		local l = self.plan.legs[i]
		for _, w in l.stop.waiting do
			if w.rider.kid == kid and not self.refused[w.rider.id] then
				return true
			end
		end
		for _, k in l.wave and l.wave.kids or {} do
			if k.wait.rider.kid == kid then
				return true
			end
		end
	end
	return false
end
-- with one of these it does not move over
local STAYS: { [string]: boolean } = { asleep = true, fight = true, aloft = true }
local function sisterSeat(self: Trip, kid: string, free: { number }, n: number): number
	local sister = sisterOf(self, kid)
	if sister then
		local empty = nil
		for _, s in free do
			local o = seatOf(self, neighbour(s))
			if o and o.rider.kid == sister then
				return s
			end
			empty = empty or (table.find(free, neighbour(s)) and s)
		end
		for _, o in list(self) do
			if o.rider.kid == sister then
				-- the bus is nearly full. Somebody of the crew gets up (board), a kid moves over to the seat that is free
				local s = neighbour(o.seat)
				local x = seatOf(self, s)
				if lies(self)[s] then
					-- something lies there and nobody sits on it: both to an empty bench, when there is one
					if not empty or o.up or o.arms or o.frozen or (o :: any).iced or o.page or STAYS[o.want or ""] then
						return n
					end
					o.seat, o.busy = empty, math.max(o.busy, self.t + 4)
					if o.alien then
						o.alien.at = seatAt(self, empty)
					end
					tell(self, "seat", { id = o.rider.id, seat = empty, over = true })
					return neighbour(empty)
				elseif not x then
					return s
				elseif
					-- not somebody who cannot get up now, who draws, or who has something of its own on the seat
					not (
						x.up
						or x.arms
						or x.frozen
						or (x :: any).iced
						or x.page
						or (x :: any).stands
						or sisterOf(self, x.rider.kid)
					) and not STAYS[x.want or ""]
				then
					x.seat, x.busy = n, math.max(x.busy, self.t + 4)
					if x.alien then
						x.alien.at = seatAt(self, n)
					end
					tell(self, "seat", { id = x.rider.id, seat = n, over = true })
					return s
				end
			end
		end
		if empty and expected(self, sister) then
			return empty
		end
	end
	-- nobody else takes the place that one of them keeps for the other, as long as there is another
	local function kept(s: number): boolean
		local o = seatOf(self, neighbour(s))
		local waits = if o then sisterOf(self, o.rider.kid) else nil
		return waits ~= nil and expected(self, waits)
	end
	if kept(n) then
		for _, s in free do
			if not kept(s) then
				return s
			end
		end
	end
	return n
end
local function fillBowl(self: Trip, r: R)
	-- under a sheet nobody sees a bowl
	if Town.FISH[r.rider.kind] and Town.wet(self.plan) and not r.rider.costume then
		local b = self.tune.BOWL
		r.water, r.sinks = 3, math.max(self.t, r.busy) + b[1] + self.rng:next() * (b[2] - b[1])
	end
end
local function board(self: Trip, w: any, how: string, seat: number?): R?
	if self.refused[w.rider.id] then
		return nil
	end
	local free = openSeats(self)
	if #free == 0 then
		free = pieces(self, "behind") or free
	end
	if #free == 0 then
		return nil
	end
	-- a sister sits down beside her sister, also with something big: that finds another place
	seat = seat or not sisterOf(self, w.rider.kid) and pieces(self, "seatFor", w.rider, free) or nil
	local n = seat or self.rng:pick(free)
	-- half of them like company
	if not seat and self.rng:chance(0.5) then
		for _, s in free do
			if seatOf(self, neighbour(s)) then
				n = s
				break
			end
		end
	end
	if not seat then
		n = sisterSeat(self, w.rider.kid, free, n)
	end
	-- an empty bench fills up from the window: nobody has to climb over somebody's knees
	if not seat and n % 2 == 0 and not seatOf(self, n) and not seatOf(self, n - 1) and table.find(free, n - 1) then
		n -= 1
	end
	local r: R = {
		rider = w.rider,
		card = w.card,
		seat = n,
		mood = w.candyMood or 0.7,
		hadCandy = w.hadCandy,
		since = 0,
		busy = self.t + (if how == "walk" then 6 else 3.5),
	}
	self.riders[w.rider.id] = r
	fillBowl(self, r)
	for _, m in self.members do
		if m.seat == n then
			sit(self, m, nil)
		end
	end
	tell(self, "board", { rider = w.rider, seat = n, how = how })
	for _, a in self.aliens do
		if a.id == w.rider.id then
			r.alien, a.rider, a.mode = a, w.rider, "kid"
			a.at = seatAt(self, n)
			a.mischief = self.t + self.tune.MISCHIEF_FIRST + r.busy - self.t
			a.eye = r.busy + 4
			for _, o in self.riders do
				if o ~= r and o.rider.kid == w.rider.kid then
					a.copied = o.rider.id
				end
			end
		end
	end
	pieces(self, "boarded", r)
	return r
end
-- Where a damp blanket lies: the nearest seat within a bench that is free, else in the aisle beside it (BusPlan.damp). Never on
-- anybody, and never two in one place
function Trip.dampPlace(self: Trip, at: V): number
	local k = self.rack :: Rack
	local taken = lies(self)
	for _, r in self.riders do
		taken[r.seat] = true
	end
	for _, m in self.members do
		taken[m.seat or 0] = true
	end
	local seats, floor, far, off = nil :: number?, 101, 3, math.huge
	for n = 1, 12 do
		local d = flat(seatAt(self, n), at)
		if not taken[n] and d < far then
			seats, far = n, d
		end
		if d < off and not table.find(k.damp, 100 + n) then
			floor, off = 100 + n, d
		end
	end
	return seats or floor
end
Trip.board = board
-- For the drawing box (feat/bus-drawing-time) and whatever else a kid keeps beside itself: the seat beside it, or nil = on its
-- lap. Ask anew every time it is shown: nothing is reserved, so whoever needs the place gets it, and the box is on the lap then
function Trip.boxPlace(self: Trip, r: R): number?
	local n = neighbour(r.seat)
	if table.find(self.bus.open(self.parts), n) == nil or lies(self)[n] or seatOf(self, n) then
		return nil
	end
	for _, m in self.members do
		if m.seat == n then
			return nil
		end
	end
	return n
end
-- it goes, and nobody fights with it any more
local function kickOff(self: Trip, r: R)
	local real = r.blanket and not r.copied
	r.blanket, r.dampAt, r.copied = nil, nil, nil
	if real and self.rack then
		tell(self, "kicked", { id = r.rider.id })
		table.insert(self.rack.damp, Trip.dampPlace(self, seatAt(self, r.seat)))
		rackTold(self)
	end
end
local function out(self: Trip, r: R)
	self.riders[r.rider.id] = nil
	pieces(self, "out", r)
	kickOff(self, r)
	for _, o in self.riders do
		if o.with == r.rider.id then
			o.with, o.want = nil, nil
			tell(self, "want", { id = o.rider.id })
		end
	end
end

Trip.out, Trip.board, Trip.openSeats = out, board, openSeats

-- ---------------------------------------------------------------- wishes
-- What nobody gives up waiting for: they sleep, they float, or they wait for their own thing (Shelf)
local PATIENT: { [string]: boolean } = { asleep = true, shelf = true, mine = true }
-- One player alone never has more than Tune.CLOCKS problems with a clock: then the next one waits its turn
local function clocksFull(self: Trip, new: number?): boolean
	if Trip.active(self) > 1 then
		return false
	end
	local n = (new or 1) + (if self.danger then 1 else 0) + (if (self :: any).plot then 1 else 0)
	for _, r in self.riders do
		if r.frozen or r.want and not PATIENT[r.want] and not r.up then
			-- two who fight are one problem
			n += if r.want == "fight" and r.rider.id > (r.with or 1e9) then 0 else 1
		end
	end
	return n > self.tune.CLOCKS
end
local function want(self: Trip, r: R, what: string?, with: R?, gave: boolean?)
	if what and r.page and pieces(self, "spares", r, what) then
		return -- it draws and hears nothing
	end
	if what and not r.want and not PATIENT[what] and what ~= "frozen" and what ~= "fight" and clocksFull(self) then
		return
	end
	if r.want and not what then
		r.cared = self.t
	end
	r.want, r.since = what, self.t
	r.with = with and with.rider.id
	tell(self, "want", { id = r.rider.id, want = what, with = r.with, gave = gave })
end
local function calmDown(self: Trip, r: R)
	local o = r.with and self.riders[r.with]
	want(self, r, nil)
	if o and o.want == "fight" then
		want(self, o, nil)
	end
end
local function fight(self: Trip, a: R, b: R)
	if clocksFull(self) then
		return
	end
	want(self, a, "fight", b)
	want(self, b, "fight", a)
	if self.t > self.speech then
		self.speech = self.t + 5
		local n = self.rng:int(1, 8)
		say(self, string.format("k_fgt_%02da", n), a.rider.id)
	end
end
local function bigJob(self: Trip): boolean
	if self.phase ~= "road" or self.danger then
		return true
	end
	for _, r in self.riders do
		if r.want == "fight" then
			return true
		end
	end
	for _, a in self.aliens do
		if a.mode == "hop" or a.mode == "pant" or a.mode == "tired" or a.mode == "held" then
			return true
		end
	end
	return false
end
local function chase(self: Trip): boolean
	for _, a in self.aliens do
		if a.mode == "hop" or a.mode == "pant" or a.mode == "tired" or a.mode == "held" then
			return true
		end
	end
	return false
end
local LINES = { cold = "k_cold", thirsty = "k_thirst", scared = "k_scare", hot = "k_hot" }
-- the bowls of the fish go down slowly, and who sits in the last inch asks for more
local function bowls(self: Trip, dt: number)
	local b = self.tune.BOWL
	for _, r in list(self) do
		local at = r.sinks
		if not at or r.alien then
			continue
		end
		-- in the storm, half out of the door or in somebody's arms it is not the moment
		if self.waving or r.up or r.want or r.frozen or r.arms or self.hushed or r.water == 2 and clocksFull(self) then
			r.sinks = at + dt
		elseif self.t > at then
			if r.water == 3 then
				r.water, r.sinks = 2, self.t + b[1] + self.rng:next() * (b[2] - b[1])
				tell(self, "water", { id = r.rider.id, level = 2 })
			else
				r.water, r.sinks = 1, self.t + self.tune.BOWL_AGAIN
				tell(self, "water", { id = r.rider.id, level = 1 })
				self.stats.wants += 1
				want(self, r, "dry")
				if self.t > self.speech then
					self.speech = self.t + 7
					say(self, line(self, "f_dry", 5), r.rider.id)
				end
			end
		end
	end
end
-- What a fish says when there is nothing else to say. Honest ones and fakes pick from the same lines, and none of these has a
-- contraction, which a fake never uses: so nobody is given away by talking or by keeping quiet
local LAND = { "f_land_02", "f_land_03", "f_land_04", "f_land_05" }
-- The Kyutis. A fake that copies one of them does and says all this as well, so it gives nobody away
local NIKA, TAVI, BO, LANA = "kid_53", "kid_54", "kid_55", "kid_56"
local function chat(self: Trip)
	if self.phase ~= "road" or self.waving or self.danger or self.t < self.chatAt or self.t < self.speech then
		return
	end
	self.chatAt = self.t + 3
	local ready = list(self, function(r: R)
		return (r.water ~= nil or r.rider.kid == LANA or r.rider.kid == NIKA)
			and not r.want
			and not r.up
			and not r.arms
			and not r.frozen
			and self.t > r.busy
	end)
	if #ready == 0 then
		return
	end
	local r = self.rng:pick(ready)
	local can = {}
	local beside = seatOf(self, neighbour(r.seat))
	local who = r.rider.kid
	if who ~= LANA and beside and beside.rider.kind == "hedgehog" and not beside.rider.costume then
		table.insert(can, "f_ride_02")
	end
	if who == LANA then
		table.insert(can, "k_lana_01")
		if together(self, r) then
			table.insert(can, "k_lana_02")
			table.insert(can, "k_lana_03")
		end
	elseif self.water == "dive" then
		table.insert(can, "f_ride_04")
	elseif self.water == "dry" and self.mode == "wheels" then
		table.move(LAND, 1, #LAND, #can + 1, can)
	end
	if who == NIKA then
		table.insert(can, "f_nika_01")
		if together(self, r) then
			table.insert(can, "f_nika_03")
		end
	elseif who == TAVI then
		table.insert(can, "f_tavi_02")
		if self.water ~= "dive" then
			table.insert(can, "f_tavi_01")
		end
	elseif who == BO then
		table.insert(can, "f_bo_01")
	end
	for i = #can, 1, -1 do
		if self.chatted[can[i]] then
			table.remove(can, i)
		end
	end
	if #can > 0 then
		local what = self.rng:pick(can)
		self.chatted[what] = true
		self.speech, self.chatAt = self.t + 5, self.t + 16 + self.rng:next() * 14
		say(self, what, r.rider.id)
	end
end
-- What the Buckley sisters say in passing, each line once a trip. Josie believes every word of Elfi's and says so at once;
-- Elfi's "Right." comes a little late (docs/kyuti-story.md). A fake that copies one of them says it all as well
local BUCKLEYS: { [string]: { string } } = {
	[ELFI] = { "k_elfi_02", "k_elfi_03", "k_elfi_04", "k_elfi_05" },
	[JOSIE] = { "k_josie_03", "k_josie_04" },
}
local function buckleys(self: Trip)
	local function free(r: R?): boolean
		return r ~= nil
			and not r.want
			and not r.up
			and not r.arms
			and not r.frozen
			and not r.rider.costume
			and self.t > r.busy
	end
	local quiet = self.phase == "road" and not self.waving and not self.danger
	if quiet then
		-- a fake had the place beside one of them and is gone now: the other one comes over
		for _, r in list(self) do
			if sisterOf(self, r.rider.kid) and not together(self, r) and free(r) then
				for _, o in list(self) do
					local s = neighbour(o.seat)
					if
						o.rider.kid == sisterOf(self, r.rider.kid)
						and not together(self, o)
						and table.find(openSeats(self), s)
					then
						r.seat, r.busy = s, self.t + 4
						if r.alien then
							r.alien.at = seatAt(self, s)
						end
						tell(self, "seat", { id = r.rider.id, seat = s, over = true })
						return
					end
				end
			end
		end
	end
	local answer = self.answer
	if answer then
		if not quiet or not free(self.riders[answer.by]) then
			self.answer = nil
		elseif self.t > answer.at then
			self.answer = answer.after
			if answer.after then
				answer.after.at = self.t + (answer.after.wait or 4)
			end
			self.speech = self.t + 5
			say(self, answer.line, answer.by)
		end
		return
	end
	if not quiet or self.t < self.chatAt or self.t < self.speech then
		return
	end
	local ready = list(self, function(r: R)
		return BUCKLEYS[r.rider.kid] ~= nil and r.rider.kind == "cow" and free(r)
	end)
	if #ready == 0 then
		return
	end
	self.chatAt = self.t + 3
	local r = self.rng:pick(ready)
	local sister = together(self, r)
	local can = {}
	-- what she tells everybody, what Josie makes of it, and how long Elfi waits before she says "Right."
	local claim, answer_, slow = Kyuti.claim(self.stories.nika or 0, self.choice)
	if r.rider.kid == ELFI then
		if claim and (self.plan.seed + self.plan.trip) % 3 == 0 then
			table.insert(can, claim)
		end
	end
	if r.rider.kid == ELFI or sister then
		table.move(BUCKLEYS[r.rider.kid], 1, #BUCKLEYS[r.rider.kid], #can + 1, can)
	elseif expected(self, ELFI) then
		table.insert(can, "k_josie_05")
	end
	for i = #can, 1, -1 do
		if self.chatted[can[i]] then
			table.remove(can, i)
		end
	end
	if #can == 0 then
		return
	end
	local what = if can[1] == claim then can[1] else self.rng:pick(can)
	self.chatted[what] = true
	self.speech, self.chatAt = self.t + 5, self.t + 18 + self.rng:next() * 16
	say(self, what, r.rider.id)
	if what == claim and sister and free(sister) then
		self.answer = {
			at = self.t + 3,
			line = answer_ or self.rng:pick({ "k_josie_01", "k_josie_02" }),
			by = sister.rider.id,
			after = { at = 0, line = "k_elfi_06", by = r.rider.id, wait = slow },
		}
	end
end
local function newWish(self: Trip)
	local storm = self.waving or self.phase == "caught"
	local ready = list(self, function(r: R)
		-- fish are neither cold nor hot nor thirsty: they ask for water (bowls). But a storm frightens them like everybody
		return not r.want
			and not r.page
			and not r.up
			and not r.helps
			and not r.rider.costume
			and self.t > r.busy + 1
			and (storm or not r.water)
			and not (self.actors and self.actors[r.rider.kid])
	end)
	if #ready == 0 then
		return
	end
	-- whoever was just looked after has a rest: first the others
	local rested = {}
	for _, o in ready do
		if not o.cared or self.t > o.cared + self.tune.REST then
			table.insert(rested, o)
		end
	end
	local pool = if #rested > 0 then rested else ready
	local r = self.rng:pick(pool)
	if together(self, r) then
		r = self.rng:pick(pool) -- calmer beside each other: they want something half as often, and somebody else does instead
	end
	if self.waving and pieces(self, "hugs", r) then
		return
	end
	if self.plan.trip >= 2 and not self.waving and not bigJob(self) and self.rng:chance(0.2) then
		local o = seatOf(self, neighbour(r.seat))
		local free = o and not o.want and not o.page and not o.up and not o.rider.costume and self.t > o.busy + 1
		if o and free and not together(self, r) then
			fight(self, r, o)
			return
		end
	end
	local w = self.bus.WINDOWS
	local row = self.bus.SEATS[r.seat].row
	local open = false
	for n, win in w do
		-- fresh air is good for a while, then it is a draught
		local own = self.windows[n]
		open = open or (win.row == row and own.open and self.t - (own.air or -math.huge) > self.tune.AIR)
	end
	-- too hot: wrapped in a blanket, or in the last row beside the stove. The heater in front only dries blankets
	-- ... but not under water, where no window can help
	local shut = not self.windows[row].open and not self.windows[row + 5].open and not Trip.under(self)
	local warm = shut and not storm and (r.blanket or row == self.bus.ROWS)
	local what = if self.waving or storm and (r.water or self.rng:chance(0.5))
		then "scared"
		elseif warm and self.rng:chance(self.tune.HOT) then "hot"
		elseif open or self.rng:chance(0.5) then "cold"
		else "thirsty"
	-- nobody asks for the same thing twice running, as long as the other one makes sense
	if what == r.had and what == "thirsty" and not r.blanket then
		what = "cold"
	elseif what == r.had and what == "cold" and not open then
		what = "thirsty"
	end
	if what == "cold" and (r.blanket and not open or self.rack and self.rack.dry < 1) then
		what = "thirsty"
	end
	what = pieces(self, "wish", r, what) or what
	-- two mugs, so never more than two who want one: the others are cold, and that is at the other end of the bus
	if what == "thirsty" then
		local n = 0
		for _, o in self.riders do
			n += if o.want == "thirsty" then 1 else 0
		end
		if n >= #self.mugs then
			if r.blanket then
				return
			end
			what = "cold"
		end
	end
	if what == "scared" and (r.rider.kid == NIKA or together(self, r)) then
		-- she is the brave one, and beside her Lana is too: as long as there is somebody else, it is somebody else
		local lana: R? = nil
		local other: R? = nil
		for _, o in ready do
			if o.rider.kid ~= NIKA then
				if together(self, o) then
					lana = o
				else
					other = other or o
				end
			end
		end
		r = other or lana or r
	end
	what = pieces(self, "ails", what, open) or what
	self.stats.wants += 1
	r.had = what
	want(self, r, what)
	if self.t > self.speech then
		self.speech = self.t + 7
		local id, by = pieces(self, "words", what) or line(self, LINES[what], 8), r.rider.id
		if what == "scared" then
			local beside = seatOf(self, neighbour(r.seat))
			if r.rider.kid == TAVI then
				id = "f_tavi_01"
			elseif beside and beside.rider.kid == NIKA and not beside.want and not beside.up and not beside.frozen then
				id, by = "f_nika_02", beside.rider.id
			end
		end
		say(self, id, by)
	end
end
function Trip.openJobs(self: Trip): number
	local p = self.phase
	if p == "workshop" or p == "over" then
		return 0
	end
	local n = 0
	local l = self.plan.legs[self.leg]
	if p == "road" or (p == "trouble" and self.work and self.work.done >= 1) then
		n += 1
	end
	if p == "stop" then
		local spots = count(self.spots)
		n += math.min(spots, 2)
		local anyOff = false
		for _, r in self.riders do
			if r.up and (r.want == "asleep" or r.woke) and not r.arms then
				n += 1
			elseif r.up then
				anyOff = true
			end
		end
		if spots == 0 and not anyOff then
			n += 1
		end
	end
	if p == "trouble" and self.work and self.work.done < 1 then
		if self.work.id == "petrol" then
			n += 1
			for _, r in self.riders do
				if r.loo then
					n += 1
				end
			end
		else
			n += 2
		end
	end
	if self.waving and l and l.wave and l.wave.kids[self.waveNext] then
		n += 1
	end
	for _, r in self.riders do
		if r.frozen and not r.arms then
			n += 1
		elseif r.want and not r.up and r.want ~= "asleep" then
			if r.want ~= "fight" or r.rider.id < (r.with or 1e9) then
				n += 1
			end
		end
		if r.bag then
			n += 1
		end
		if r.gripes and #r.gripes > 0 and not r.sweet and (self :: any).candy and (self :: any).candy > 0 then
			n += 1
		end
	end
	for _, a in self.aliens do
		if (a.mode == "own" and a.known) or a.mode == "pant" or a.mode == "hop" or a.mode == "tired" then
			n += 2
		elseif a.mode == "held" then
			n += 1
		end
	end
	if self.danger and self.danger.step == "here" and not self.danger.kind then
		n += 1
	end
	if self.rack and #self.rack.damp > 0 and self.rack.dry <= 1 then
		n += 1
	end
	if self.pullTo then
		n += 1
	end
	n += #self.leaks
	n += pieces(self, "jobs") or 0
	for _, w in self.windows do
		if w.open and (not w.air or self.t - w.air > self.tune.AIR * 0.8) then
			n += 1
			break
		end
	end
	if Mess.puddles(self.mess) > 0 then
		n += 1
	end
	n += pieces(self, "jobs") or 0
	n += pieces(self, "atDoor") or 0
	if p == "caught" or self.t > self.relit + self.tune.RELIGHT then
		for i = 1, 10 do
			if not self.lamps[i] and not self.gone["lamp" .. i] then
				n += 1
				break
			end
		end
	end
	if (self :: any).packer then
		n += 1
	end
	for _, m in self.members do
		if m.curled then
			n += 1
		end
	end
	return n
end

local function wishes(self: Trip, dt: number)
	if not anyInside(self) or chase(self) or self.hushed then
		-- the old ones wait, no new ones
		for _, r in self.riders do
			r.since += dt
			r.sinks = if r.sinks then r.sinks + dt else nil
		end
		self.wantAt += dt
		return
	end
	if self.waving then
		-- in the storm wave they all hold on tight: what they wanted before waits, and new is only that somebody is afraid
		for _, r in self.riders do
			if r.want ~= "scared" then
				r.since += dt
			end
		end
	end
	bowls(self, dt)
	if self.jug then
		chat(self)
	end
	buckleys(self)
	-- Total-Crew Job Director (Rule 2: nobody waits; target 1 to 2 open jobs per player).
	-- Keep routine jobs at <= N+1 (<=3 for duo) and <= N during waves so bursts land cleanly at <= 2*N.
	local open, people = Trip.openJobs(self), Trip.active(self)
	local ceiling = if self.waving then people else people + 1
	local parked = self.phase == "road" and not self.driver and not self.waving and not (self :: any).lock
	if open >= ceiling or parked or self.settles then
		self.wantAt += dt
	elseif open < people then
		self.wantAt = math.min(self.wantAt - dt * 3, self.t + 1.1)
	end
	if self.t > self.wantAt and open < ceiling and not parked and not self.settles then
		local list_ = if self.waving then self.tune.WAVE_WANT else self.tune.WANT
		self.wantAt = self.t + list_[math.min(people, 4)] * (0.75 + self.rng:next() * 0.5)
		newWish(self)
	end
	for _, r in list(self) do
		if r.want and not PATIENT[r.want] and not r.frozen and not r.up and self.t - r.since > self.tune.WAIT then
			self.stats.gave += 1
			r.mood = math.max(0, r.mood + self.tune.GIVE_UP)
			local o = r.with and self.riders[r.with]
			local what = r.want
			want(self, r, nil, nil, true)
			pieces(self, "gaveUp", r, what)
			if o then
				want(self, o, nil, nil, true)
			end
			self.calm = self.t
			self.sad += 1
			if self.sad >= self.tune.SAD then
				self.sad = 0
				for _, m in self.members do
					if m.inside then
						scare(self, m, self.tune.SAD_COURAGE, "sad")
					end
				end
			end
		end
	end
end

-- blankets get wet on wet kids and dry over the heater, all by themselves
local function drying(self: Trip, dt: number)
	local k = self.rack
	if not k then
		return
	end
	for _, r in self.riders do
		if r.dampAt and self.hushed then
			r.dampAt += dt
		elseif r.dampAt and self.t > r.dampAt then
			kickOff(self, r)
		end
	end
	local by = dt / (if self.parts.rackfan then self.tune.DRY_FAN else self.tune.DRY)
	for i = #k.hang, 1, -1 do
		k.hang[i] += by
		if k.hang[i] >= 1 then
			table.remove(k.hang, i)
			k.dry += 1
			k.told = 0
		end
	end
	if self.t > k.told and (#k.hang > 0 or k.told == 0) or k.asideTill > 0 and self.t > k.asideTill then
		k.asideTill = if self.t > k.asideTill then 0 else k.asideTill
		rackTold(self)
	end
end

local function stormJob(self: Trip)
	if self.phase == "caught" then
		self.done += 1
		tell(self, "caught", { on = true, need = self.need, done = self.done, left = math.max(0, self.till - self.t) })
	end
end

-- ---------------------------------------------------------------- windows, mess
local function window(self: Trip, n: number, open: boolean?, curtain: boolean?, by: number?)
	local w = self.windows[n]
	if open ~= nil then
		w.open, w.air = open, nil
	end
	if curtain ~= nil then
		w.curtain = curtain
	end
	tell(self, "window", { n = n, open = w.open, curtain = w.curtain, by = by })
end
local function spill(self: Trip, at: V, what: string?)
	MESS.lay(self, what or "water", at) -- nobody can wipe under a bench: it runs into the aisle
end

-- ---------------------------------------------------------------- aliens
local function byId(self: Trip, id: number): Alien?
	for _, a in self.aliens do
		if a.id == id then
			return a
		end
	end
	return nil
end
-- out of whatever it is now
local function strip(self: Trip, a: Alien)
	if a.thing then
		local i = table.find(self.things, a.thing)
		if i then
			table.remove(self.things, i)
		end
		for _, m in self.members do
			if m.item == "extinguisher" and m.itemId == a.thing.id then
				carry(self, m, nil)
			end
		end
		a.thing = nil
	end
	local r = self.riders[a.id]
	if r then
		out(self, r)
	end
	a.copied = nil
end
local function become(self: Trip, a: Alien)
	a.turn += 1
	local what = a.turns[(a.turn - 1) % #a.turns + 1]
	strip(self, a)
	a.by, a.hops = nil, 0
	a.mischief = self.t + self.tune.MISCHIEF_FIRST
	a.eye = self.t + 5
	if what == "copy" then
		local free = openSeats(self)
		local kids = list(self, function(r: R)
			-- (nobody looks like the kids of a story before it is told)
			return not r.alien
				and not r.up
				and not r.rider.costume
				and not r.arms
				and self.t > r.busy
				and Tells.mayBeFake(r.rider.kind, self.plan.trip, r.rider.home)
				and not (self.actors and self.actors[r.rider.kid])
		end)
		-- the kid next to it, else anybody
		table.sort(kids, function(x: R, y: R)
			return flat(seatAt(self, x.seat), a.at) < flat(seatAt(self, y.seat), a.at)
		end)
		if #free > 0 and #kids > 0 then
			local k = kids[1]
			table.sort(free, function(x: number, y: number)
				return flat(seatAt(self, x), seatAt(self, k.seat)) < flat(seatAt(self, y), seatAt(self, k.seat))
			end)
			local rider = table.clone(k.rider)
			rider.id = a.id
			a.rider, a.mode, a.copied = rider, "kid", k.rider.id
			a.at = seatAt(self, free[1])
			local card, fault = Papers.copy(self.plan, a.id, a.turn, rider, a.fault)
			if a.ask then
				card, fault = Papers.forge(self.plan, self.rng, rider, a.ask)
			end
			a.fault, a.ask = fault, nil
			self.riders[a.id] = {
				rider = rider,
				card = card,
				seat = free[1],
				mood = k.mood,
				since = 0,
				busy = self.t + 0.6,
				alien = a,
				blanket = k.blanket,
				copied = k.blanket,
				dampAt = k.dampAt,
				water = if Town.FISH[rider.kind] and Town.wet(self.plan) then 3 else nil,
			}
			tell(self, "change", { id = a.id, seat = free[1], rider = rider })
			if self.phase == "stop" then
				Trip.airBowls(self, self.plan.legs[self.leg].stop)
			end
			return
		end
	end
	-- a thing: one extinguisher too many
	local spots = {}
	for n = 2, #self.bus.THINGS do
		local used = false
		for _, th in self.things do
			used = used or th.spot == n
		end
		if not used then
			table.insert(spots, n)
		end
	end
	table.sort(spots, function(x: number, y: number)
		return flat(self.bus.THINGS[x], a.at) < flat(self.bus.THINGS[y], a.at)
	end)
	local spot = spots[self.rng:int(1, math.min(3, #spots))]
	a.thing = { id = 100 + a.id * 10 + a.turn, kind = "extinguisher", spot = spot }
	table.insert(self.things, a.thing)
	a.at, a.mode = self.bus.THINGS[spot], "thing"
	tell(self, "change", { id = a.id, thing = a.thing })
end
Trip.become = become
-- the next change makes a kid of it, whatever its turn is
function Trip.copyNow(self: Trip, a: Alien)
	for _ = 1, #a.turns do
		if a.turns[a.turn % #a.turns + 1] == "copy" then
			break
		end
		a.turn += 1
	end
	become(self, a)
end

local function hop(self: Trip, a: Alien)
	-- somebody on both sides within nine studs: nowhere to go
	local before, behind = false, false
	local close: V? = nil
	local best = math.huge
	for _, m in self.members do
		local p = m.at
		if p and m.inside then
			local d = flat(p, a.at)
			if d < best then
				best, close = d, p
			end
			if d < self.tune.CORNER then
				if p.Z < a.at.Z - 1 then
					before = true
				elseif p.Z > a.at.Z + 1 then
					behind = true
				end
			end
		end
	end
	if a.hops >= self.tune.HOPS or (before and behind) then
		if before and behind then
			duo(self, "alien_corner")
		end
		a.mode, a.next = "tired", self.t + 14
		return
	end
	a.hops += 1
	local from = a.at
	local options = {}
	for n = 1, 12 do
		local at = seatAt(self, n)
		local d = flat(at, from)
		if d > 7 and d < 19 then
			-- away from the nearest one, and not always the same way
			local away = if close then flat(at, close) else 0
			table.insert(options, { at = at, k = away + self.rng:next() * 5 })
		end
	end
	table.sort(options, function(x: any, y: any)
		return x.k > y.k
	end)
	a.at = options[1].at
	a.mode, a.next = "hop", self.t + self.tune.HOP
	tell(self, "hop", { id = a.id, from = from, to = a.at, pant = self.tune.PANT })
end
local function plop(self: Trip, a: Alien, by: number, held: boolean?)
	strip(self, a)
	a.known = true
	a.hops = 0
	self.stats.right += 1
	self.stats.hunts += 1
	if self.driver and self.driver ~= by then
		if self.t - self.eyeAt < 18 then
			duo(self, "mirror_callout")
		end
		if self.t - self.squeakAt < 14 then
			duo(self, "brake_squeak_test")
		end
	end
	tell(self, "plop", { id = a.id, at = a.at, by = by, card = a.real })
	if a.real and not table.find(self.cards, a.real) then
		table.insert(self.cards, a.real)
		say(self, line(self, "rad_kid", 5), "radio")
	end
	if held then
		return
	end
	a.mode, a.next = "pant", self.t + 0.5
end
local function got(self: Trip, a: Alien, m: Member)
	drop(self, m)
	a.mode, a.by, a.next = "held", m.user, self.t + self.tune.WRIGGLE
	carry(self, m, "alien", a.id)
	tell(self, "got", { id = a.id, by = m.user })
	say(self, line(self, "a_cat", 10), a.id)
end

local MISCHIEF = { "window", "spill", "bags", "honk", "fight" }
local function mischief(self: Trip, a: Alien)
	if pieces(self, "fiddle", a) then
		return
	end
	local what = self.rng:pick(MISCHIEF)
	local at = a.at
	local with: number? = nil
	if what == "fight" then
		-- the two nearest neighbours that sit together
		local best: R? = nil
		for _, r in list(self) do
			local o = seatOf(self, neighbour(r.seat))
			if
				o
				and not r.want
				and not o.want
				and not r.page
				and not o.page
				and not r.up
				and not o.up
				and not r.alien
				and not o.alien
				and self.t > math.max(r.busy, o.busy)
				and not together(self, r)
				and (not best or flat(seatAt(self, r.seat), at) < flat(seatAt(self, best.seat), at))
			then
				best = r
			end
		end
		if best and self.plan.trip >= 2 then
			fight(self, best, seatOf(self, neighbour(best.seat)) :: R)
			with = best.rider.id
		else
			what = "window"
		end
	end
	if what == "window" then
		local best, d = 1, math.huge
		for n, w in self.bus.WINDOWS do
			local k = flat(w.at.Position, at)
			if k < d and not self.windows[n].open then
				best, d = n, k
			end
		end
		window(self, best, true)
	elseif what == "spill" then
		local side = if at.X < 0 then 3 else -3
		spill(self, at + self.right * side, "cocoa")
	end
	Trip.sly(self, a, what, with)
end
-- something happened behind somebody's back
function Trip.sly(self: Trip, a: Alien, what: string, with: number?)
	local at = a.at
	tell(self, "mischief", { what = what, at = at, with = with })
	pieces(self, "prank", at)
	a.eye = self.t
	-- something you did not see did something behind your back
	for _, u in self.order do
		local m = self.members[u]
		if m.at and m.inside and flat(m.at, at) <= self.tune.SCARE_NEAR then
			scare(self, m, self.tune.PRANK, "danger")
		end
	end
end
local function aliens(self: Trip)
	if self.boxOpen and self.boxEscapeAt and self.t > self.boxEscapeAt and self.boxed > 0 then
		self.boxOpen = false
		self.boxEscapeAt = nil
		for _, a in self.aliens do
			if a.mode == "boxed" then
				a.mode, a.next, a.hops, a.by, a.known = "pant", self.t + 1.2, 0, nil, true
				a.at = self.bus.LOST_BOX.Position - self.right * 3
				self.boxed = math.max(0, self.boxed - 1)
				tell(self, "lid", { open = false, boxed = self.boxed, escaped = a.id })
				tell(self, "plop", { id = a.id, at = a.at })
				say(self, line(self, "a_cat", 10), a.id)
				break
			end
		end
	end
	local calm = self.phase == "road" and not chase(self) and self.t > self.quiet and not (self.hushed or self.settles)
	for _, a in self.aliens do
		if a.mode == "own" or a.mode == "tired" then
			-- tired and nobody took it: it gets its breath back and hides again
			if self.t > a.next then
				become(self, a)
			end
		elseif a.mode == "pant" then
			if self.t > a.next then
				hop(self, a)
			end
		elseif a.mode == "hop" then
			if self.t > a.next then
				a.mode, a.next = "pant", self.t + self.tune.PANT
			end
		elseif a.mode == "held" then
			if self.t > a.next then
				local m = a.by and self.members[a.by]
				if m then
					drop(self, m)
				end
			end
		elseif a.mode == "kid" or a.mode == "thing" then
			local r = self.riders[a.id]
			if r and (self.t < r.busy or r.up) then
				continue
			end
			if
				calm
				and self.t > a.mischief
				and self.t > self.driverAt + (if self.driver then 0 else self.tune.STAYS)
				and Trip.openJobs(self) < Trip.active(self) * 2 + (pieces(self, "eager") or 0)
			then
				a.mischief = self.t + self.tune.MISCHIEF
				if not pieces(self, "bolder", a) then
					mischief(self, a)
				end
			end
			if self.t > a.eye then
				a.eye = self.t + self.tune.EYE
				if self.driver and self.phase == "road" and not pieces(self, "blind") then
					self.eyeAt = self.t
					tell(self, "eye", { at = a.at, seconds = self.tune.EYE_LONG }, self.driver)
				end
			end
		end
	end
end
local function grab(self: Trip, m: Member, id: number?, thing: number?)
	self.stats.grabs += 1
	for _, a in self.aliens do
		if (id and a.id == id) or (thing and a.thing and a.thing.id == thing) then
			if not near(self, m, a.at, 7) then
				return
			end
			if a.mode == "twins" then
				credit(self, m.user, "catcher", 1, "grab")
				plop(self, a, m.user, true)
				self.twins = nil
				got(self, a, m)
			elseif a.mode == "kid" or a.mode == "thing" then
				if m.item then
					drop(self, m)
				end
				credit(self, m.user, "catcher", 1, "grab")
				plop(self, a, m.user)
			elseif a.mode == "pant" or a.mode == "tired" then
				got(self, a, m)
			end
			return
		end
	end
	local r = id and self.riders[id]
	local roves = r and (self :: any).rover ~= nil and (self :: any).rover.r == r -- on its way to the red button
	if r and near(self, m, H.whereIs(self, r), 7) and (roves or self.t > r.busy) then
		r.mood = math.max(0, r.mood - 0.3)
		m.sticky = self.t + self.tune.STICKY
		self.stats.wrong += 1
		drop(self, m)
		tell(self, "wrong", { id = r.rider.id, by = m.user, sticky = self.tune.STICKY })
		say(self, line(self, "k_acc", 8), r.rider.id)
		m.wrongs += 1
		if self.t - self.wrongAt > self.tune.WRONG_EVERY and m.wrongs <= self.tune.WRONG_MOST then
			self.wrongAt = self.t
			setLead(self, self.tune.WRONG, "wrong")
		end
		self.calm = self.t
		scare(self, m, self.tune.WRONG_COURAGE, "wrong")
	elseif thing then
		tell(self, "no", { job = "grab:t" .. thing }, m.user)
	end
end

-- ---------------------------------------------------------------- phases
local function phase(self: Trip, name: string)
	self.phase, self.since = name, self.t
	self.holds = {}
	tell(self, "phase", { phase = name, leg = self.leg, since = self.t })
end
local function setDoor(self: Trip, open: boolean)
	(self :: any).doorDue = open and pieces(self, "locked") == true
	if (self :: any).doorDue then
		return
	end
	if self.door ~= open then
		self.door = open
		tell(self, "door", { open = open })
	end
end
function Trip.length(self: Trip, i: number?): number
	local l = self.plan.legs[i or self.leg]
	return if l then l.seconds * self.bus.DRIVE else 1
end
-- one puddle or one open window
local function chore(self: Trip, row: number, left: boolean)
	self.chores -= 1
	if self.chores % 2 == 0 then
		local n = if left then row else row + 5
		for _ = 1, 10 do
			if not self.windows[n].open then
				break
			end
			n = n % 10 + 1
		end
		window(self, n, true)
	else
		local x = (if left then -1 else 1) * (0.4 + self.rng:next() * 1.8)
		spill(self, self.right * x + self.behind * self.bus.ROW_Z[row])
	end
end
local function legStart(self: Trip, i: number)
	self.leg, self.dist, self.slowFree = i, 0, self.tune.SLOW_FREE
	local l = self.plan.legs[i]
	self.soonDone, self.upDone, self.changeStep = false, false, 0
	self.bumpNext, self.troubleDone, self.dangerDone = 1, l.trouble == nil, l.danger == nil
	self.waveNext, self.waving, self.climb, self.gateAt = 1, false, nil, nil
	self.hornAt, self.ropeAt, self.workHorn = nil, nil, nil
	self.quiet = self.t + self.tune.QUIET
	for _, r in list(self) do
		if r.bowl then
			-- it did not get off: on the bus it has no bowl
			r.bowl = nil
			tell(self, "bowl", { id = r.rider.id, on = false })
		end
	end
	pieces(self, "leg", l)
	setDoor(self, false)
	rope(self) -- whoever ran out again before the door was shut
	phase(self, "road")
	-- no kids on board, but something to do for everybody who does not drive: Lou has aired the bus and mopped it badly
	if i == 1 or l.stop.kind == "workshop" then
		self.chores = math.max(self.chores, self.tune.CHORES[math.min(#self.order, 4)])
		while self.chores > 0 do
			chore(self, self.rng:int(1, 5), self.chores % 4 < 2)
		end
	end
end
local function photo(self: Trip, what: string, home: string?, by: number?)
	table.insert(self.photos, { what = what, home = home, by = by })
end
-- somebody had an alien at the table and never noticed
local function dinner(self: Trip, a: Alien, home: string)
	strip(self, a)
	a.mode = "gone"
	photo(self, "dinner", home)
	setLead(self, self.tune.DINNER, "dinner")
end
local function goHome(self: Trip, r: R, home: string, walks: boolean?)
	local id = r.rider.id
	-- walks: it gets off by itself. Whoever lives among fish swims out at the back then, and so does a copy of it
	local how = if walks and self.on.hatch and H.hatch.lock(self, r.rider, home) then "lock" else nil
	pieces(self, "leaves", r)
	if r.alien then
		tell(self, "off", { id = id, home = home, pay = self.tune.PAY.kid, how = how })
		say(self, line(self, "fam_aln", 6), "family")
		dinner(self, r.alien, home)
		return
	end
	local happy = r.mood >= self.tune.HAPPY
	local pay = self.tune.PAY.kid + (if happy then self.tune.PAY.happy else 0)
	if self.plan.road == "pay" then
		pay = math.floor(pay * self.tune.PAY_ROAD + 0.5)
	end
	self.coins += pay
	local seat = self.bus.SEATS[r.seat]
	if home == "lantern" and self.chores > 0 then
		chore(self, seat.row, seat.side == "L")
	end
	pieces(self, "homeward", r, home)
	out(self, r)
	table.insert(self.home, { id = id, kid = r.rider.kid, happy = happy })
	tell(self, "off", { id = id, home = home, pay = pay, how = how })
	setLead(self, self.tune.KID, "home")
end
-- it does not get off here after all. Woken and left alone it falls asleep again
local function dozeOff(self: Trip, r: R)
	r.up = nil
	if r.woke then
		r.woke = nil
		want(self, r, "asleep")
	end
end
local function standUp(self: Trip, r: R)
	if r.with then
		calmDown(self, r)
	end
	if r.want and r.want ~= "asleep" then
		want(self, r, nil)
	end
	r.up = true
	tell(self, "up", { id = r.rider.id, asleep = r.want == "asleep" })
	if r.water and self.water == "dive" and r.want ~= "asleep" and not self.chatted.f_ride_05 then
		self.chatted.f_ride_05 = true
		say(self, "f_ride_05", r.rider.id)
	end
end
local getsOff: (r: R, stop: any) -> boolean
-- The last stretch before a door under water: a kid that lives down there and is no fish puts on its bowl of air. A copy of it
-- does the same, or this would tell them apart. The sister beside it helps
local function airBowls(self: Trip, stop: any)
	local home = if stop.kind == "home" then Town.HOMES[stop.home] else nil
	if not home or not home.wet or stop.level ~= "dive" and self.plan.trip >= self.tune.FISH_FROM then
		return
	end
	for _, r in list(self) do
		if not r.bowl and Town.airy(r.rider) and getsOff(r, stop) then
			r.bowl = true
			local o = together(self, r)
			if o and (o.want or o.up or o.arms or o.frozen or o.rider.costume or r.want or r.up or r.arms) then
				o = nil
			end
			tell(self, "bowl", { id = r.rider.id, on = true, by = if o then o.rider.id else nil })
			if self.t > self.speech and r.want ~= "asleep" then
				self.speech = self.t + 5
				say(self, if o then "f_nika_04" else "k_lana_04", if o then o.rider.id else r.rider.id)
			end
		end
	end
end
function getsOff(r: R, stop: any): boolean
	if (r :: any).iced then
		return false -- a block of ice walks nowhere
	end
	return stop.kind == "lantern" or (stop.kind == "home" and r.rider.home == stop.home)
end
Trip.getsOff = getsOff
Trip.airBowls = airBowls
Trip.legStart = legStart
-- Who is asleep at its own stop. The first trip ends with one, the second begins with one, so that everybody walks somebody
-- home early; later the longer the trip was, the more. Never one that has a double on board
local function doze(self: Trip, stop: any)
	local tune, trip = self.tune, self.plan.trip
	if stop.kind ~= "home" and (stop.kind ~= "lantern" or not self.on.carry) then
		return
	end
	local copied: { [number]: boolean } = {}
	for _, a in self.aliens do
		if a.copied then
			copied[a.copied] = true
		end
	end
	-- everybody is to meet one on trip 1 and one on trip 2, also when all of them want something just then
	local sure = if trip == 1 then stop.kind == "lantern" else trip == 2 and self.stats.slept == 0
	local tired = list(self, function(r: R)
		return getsOff(r, stop)
			and not r.alien
			and (not r.want or sure and not r.with)
			and not r.page
			and not r.helps
			and not copied[r.rider.id]
			and not r.rider.costume
			and (self :: any).keepSure ~= r.rider.id -- the tester panel wants to see its goodbye
			and not (self.actors and self.actors[(r.rider :: any).kid])
	end)
	if not self.on.carry then
		for _, r in tired do
			if self.rng:chance(tune.ASLEEP) then
				want(self, r, "asleep")
			end
		end
		return
	end
	local p = if stop.kind == "lantern" then tune.ASLEEP_LAST else tune.ASLEEP
	if trip > 1 then
		self.rng:shuffle(tired)
	else
		-- on the first trip it is the smallest one: Tessa
		for i, r in tired do
			if r.rider.kind == "fox" then
				table.insert(tired, 1, table.remove(tired, i) :: R)
				break
			end
		end
	end
	-- whoever wants nothing first
	local calm, busy = {}, {}
	for _, r in tired do
		table.insert(if r.want then busy else calm, r)
	end
	table.move(busy, 1, #busy, #calm + 1, calm)
	local nap: { R } = {}
	for _, r in calm do
		if
			#nap < (if trip <= 2 then 1 else tune.ASLEEP_MOST)
			and (sure and #nap == 0 or trip > 1 and self.rng:chance(p))
		then
			table.insert(nap, r)
		end
	end
	-- the smallest of the Kyutis sleeps at once: when anybody does, he does
	for _, r in calm do
		if r.rider.kid == BO and #nap > 0 and not table.find(nap, r) then
			nap[1] = r
		end
	end
	for _, r in nap do
		self.stats.slept += 1
		want(self, r, "asleep")
	end
end
local function stopStart(self: Trip)
	local stop = self.plan.legs[self.leg].stop
	self.speed, self.x = 0, 0
	self.roof = nil
	if self.danger then
		-- it does not come along to a stop
		tell(self, "danger", { id = self.danger.id, step = "gone" })
		self.danger, self.dangerDone = nil, true
	end
	Trip.wheel(self, nil)
	setDoor(self, true)
	if stop.kind == "workshop" then
		Trip.arrive(self)
		return
	end
	if stop.kind == "lantern" then
		-- this is what a bus full of kids leaves behind: a puddle here, an open window there, for this stop and the way back
		self.chores = self.tune.CHORES[math.min(#self.order, 4)] + 2
	end
	self.queue, self.spots = table.clone(stop.waiting), {}
	self.refused = {}
	self.stopWaveBy = {}
	self.offAt, self.shutAt, self.hornAt, self.greeted = self.t + 1.2, nil, nil, false
	self.hurried = nil
	self.boardAt, self.twins, self.extra = 0, nil, 0
	-- a thing does not stay behind at Lantern House: it gets off with the others
	if stop.kind == "lantern" then
		for _, a in self.aliens do
			if a.mode == "thing" or a.mode == "own" then
				a.turns, a.turn = { "copy" }, 0
				become(self, a)
			end
		end
	end
	airBowls(self, stop) -- if the last stretch was too short
	for _, r in list(self) do
		if getsOff(r, stop) and not r.up then
			standUp(self, r)
		end
		if r.up and r.want == "asleep" and self.on.carry then
			self.extra += self.tune.CARRY_TIME
			if self.t > self.speech then
				self.speech = self.t + 4
				say(self, "slp_talk_" .. self.rng:int(1, 10), r.rider.id)
			end
		end
	end
	phase(self, "stop")
end
Trip.goHome = goHome

local function cardSpots(self: Trip): { any }
	local l = {}
	for spot = 1, 3 do
		local c = self.spots[spot]
		if c then
			table.insert(l, { id = c.w.rider.id, spot = spot })
		end
	end
	return l
end
-- in a line nobody leaves a gap: whoever stands behind it moves up
local function moveUp(self: Trip)
	if not self.bus.inLine(self.plan.legs[self.leg].stop) then
		return
	end
	local n = 0
	for spot = 1, 3 do
		local c = self.spots[spot]
		if c then
			n += 1
			self.spots[spot] = nil
			self.spots[n] = c
		end
	end
end
local function cards(self: Trip)
	moveUp(self)
	tell(self, "cards", { spots = cardSpots(self), waiting = table.clone(self.queue or {}) })
end
local function comeIn(self: Trip, spot: number, how: string)
	local c = self.spots[spot]
	self.spots[spot] = nil
	self.boardAt = self.t
	local r = board(self, c.w, how)
	if r and self.plan.legs[self.leg].stop.kind == "rescue" then
		setLead(self, self.tune.RESCUE, "rescue")
		self.coins += self.tune.PAY.rescue
		photo(self, "rescue", c.w.rider.home)
	end
	if r and self.t > self.speech then
		self.speech = self.t + 5
		say(
			self,
			if r.alien
				then line(self, "a_door", 15)
				elseif r.rider.costume then line(self, "k_cos", 2)
				elseif r.water and self.rng:chance(0.6) then (if self.water == "dry" and self.rng:chance(0.5)
					then "f_land_01"
					else "f_ride_01")
				else line(self, "k_on", 8),
			r.rider.id
		)
	end
	cards(self)
end

-- driving away leaves everybody still outside behind: nobody boards and nobody spits
local function leaveBehind(self: Trip)
	local any = false
	for spot = 1, 3 do
		local c = self.spots[spot]
		if c then
			any = true
			self.spots[spot] = nil
			local a = byId(self, c.w.rider.id)
			if a then
				a.mode = "gone"
			else
				table.insert(self.missed, c.w.rider.kid)
				tell(self, "miss", { id = c.w.rider.id })
			end
		end
	end
	for _, w in self.queue do
		any = true
		local a = byId(self, w.rider.id)
		if a then
			a.mode = "gone"
		else
			table.insert(self.missed, w.rider.kid)
			tell(self, "miss", { id = w.rider.id })
		end
	end
	self.queue = {}
	if any then
		cards(self)
	end
end

-- The bus goes. Whoever is awake and lives here jumps off quickly, a kid at your hand outside is home. A sleeper nobody walked
-- out rides on and sleeps in the free bed at Lantern House
local function lastOff(self: Trip, stop: any)
	for _, r in list(self) do
		if not r.up then
			continue
		end
		local m = if r.arms then self.members[r.arms] else nil
		local outside = m ~= nil and not m.inside
		if m then
			H.paws.letGo(self, r)
			tell(self, "lay", {
				id = r.rider.id,
				by = m.user,
				how = if outside then "door" else "seat",
				seat = if outside then nil else r.seat,
			})
		end
		if r.frozen or not outside and (r.want == "asleep" or r.woke) then
			dozeOff(self, r)
			tell(self, "stays", { id = r.rider.id })
		else
			r.woke = nil
			goHome(self, r, stop.home or "lantern")
		end
	end
end

-- whoever lives here gets off, one a second; the others get on
local function stopStep(self: Trip)
	if pieces(self, "locked") then
		return -- a fake holds the door shut
	end
	local stop = self.plan.legs[self.leg].stop
	local t = self.t
	if self.ropeAt then
		if t > self.ropeAt then
			self.ropeAt = nil
			legStart(self, self.leg + 1)
		end
		return
	end
	-- off
	local waitsOff = 0
	if t > self.offAt then
		for _, r in
			list(self, function(o: R)
				return o.up == true
			end)
		do
			waitsOff += 1
			if self.twins and (self.twins.a == r.rider.id or self.twins.b == r.rider.id) then
				continue
			end
			if r.want == "asleep" or r.woke or r.helps or r.arms or pieces(self, "letOff", r) then
				continue
			end
			-- two of the same at the door
			local a = r.alien
			local other = a and a.copied and self.riders[a.copied]
			if a and other and other.up and self.plan.trip >= self.tune.TWINS_FROM and not a.by and not self.twins then
				a.mode = "twins"
				self.twins = { a = a.id, b = other.rider.id, till = t + self.tune.TWINS }
				tell(self, "twins", {
					a = math.min(a.id, other.rider.id),
					b = math.max(a.id, other.rider.id),
					seconds = self.tune.TWINS,
				})
				a.at = self.bus.IN
				continue
			end
			local home = stop.home or "lantern"
			goHome(self, r, home, true)
			self.offAt = t + self.tune.OFF
			if self.plan.trip == 1 and home == "fam_16" and not self.greeted and not r.alien then
				-- the first evening: here one meets the family of the story. Their mother calls both by name, and then she says
				-- something to you
				self.greeted = true
				self.motherAt = t + 4.2
				say(self, "fam_shk_03", "family")
			elseif not self.greeted and not r.alien then
				self.greeted = true
				local late = self.lead < 25
				local fish = not late and not self.plan.all and Town.HOMES[home] ~= nil and Town.HOMES[home].wet == true
				say(
					self,
					if fish
						then (if Town.HOMES[home].kind == "shark"
							then line(self, "fam_shk", 2)
							else line(self, "fam_fsh", 6))
						else line(self, if late then "fam_late" else "fam_ok", if late then 6 else 12),
					"family"
				)
			end
			break
		end
	else
		for _, r in self.riders do
			waitsOff += if r.up then 1 else 0
		end
	end
	local tw = self.twins
	if tw and t > tw.till then
		self.twins = nil
		photo(self, "twins", stop.home or "lantern")
		for _, id in { tw.a, tw.b } do
			local r = self.riders[id]
			if r then
				goHome(self, r, stop.home or "lantern", true)
			end
		end
	end
	if stop.kind == "lantern" and t - self.since > (if self.on.carry then self.tune.FETCH else 7) then
		-- Albert Doyle comes in and wakes whoever still sleeps and is by nobody's paw
		for _, r in list(self) do
			if (r.want == "asleep" or r.woke) and not r.arms then
				r.woke = nil
				want(self, r, nil)
			end
		end
	end
	-- on
	local changed = false
	for spot = 1, 3 do
		if not self.spots[spot] and #self.queue > 0 and t > self.boardAt + 0.8 then
			self.spots[spot] = { w = table.remove(self.queue, 1), since = t, stopped = false }
			changed = true
		end
	end
	if changed then
		cards(self)
	end
	if t > self.boardAt + self.tune.CARD_GAP then
		local old = 0
		for spot = 1, 3 do
			local c = self.spots[spot]
			if
				c
				and self.tune.WALK_IN
				and t - c.since > self.tune.CARD
				and (old == 0 or c.since < self.spots[old].since)
			then
				old = spot
			end
		end
		if old > 0 then
			comeIn(self, old, "walk")
		end
	end
	local busy = waitsOff > 0 or self.twins ~= nil or t < self.boardAt + 1.2 or pieces(self, "stays") == true
	-- the horn
	local since = t - self.since
	local most = stop.seconds + self.extra + self.tune.PATIENCE
	if not self.hornAt and self.hurried ~= most and since > most - self.tune.HURRY then
		-- nobody should be surprised by it: the last seconds are on the screen
		self.hurried = most
		tell(self, "hurry", { seconds = most - since })
	end
	if not self.hornAt and since > most then
		self.hornAt = t + self.tune.HORN
		tell(self, "horn", { seconds = self.tune.HORN })
	end
	if self.hornAt then
		if t > self.hornAt and not self.twins then
			leaveBehind(self)
			lastOff(self, stop)
			-- the door shuts in front of whoever is late. legStart lets them run after the bus
			setDoor(self, false)
			self.ropeAt = t + 0.4
		end
		return
	end
	local waitingOutside = #self.queue + count(self.spots) > 0
	if busy or not allInside(self) or not self.driver or (not waitingOutside and t < self.boardAt + 2.5) then
		self.shutAt = nil
	elseif not self.shutAt then
		self.shutAt = t + self.tune.SHUT
	elseif t > self.shutAt then
		self.shutAt = nil
		leaveBehind(self)
		setDoor(self, false)
		self.ropeAt = t + 0.4
	end
end

-- ---------------------------------------------------------------- dangers
local function dangerStep(self: Trip, d: Danger, step: string, by: number?)
	tell(self, "danger", {
		id = d.id,
		step = step,
		at = d.at,
		by = by,
		dist = d.dist,
		n = d.n,
		side = d.side,
		kid = d.kid,
		kind = d.kind,
		warn = d.warn,
	})
end
local function dangerEnd(self: Trip, d: Danger, right: boolean, by: number?)
	dangerStep(self, d, if right then "right" else "wrong", by)
	self.danger, self.dangerDone = nil, true
	tell(self, "danger", { id = d.id, step = "gone" })
	self.stats.dangers += 1
	if right then
		self.answered[d.id] = by or self.order[1]
		return
	end
	self.stats.dangersWrong += 1
	-- two frightened kids, a lamp, and whoever is near it
	local kids = list(self, function(r: R)
		return not r.want and not r.page and not r.up and not r.helps
	end)
	self.rng:shuffle(kids)
	for i = 1, math.min(2, #kids) do
		H.want(self, kids[i], "scared")
	end
	local at = d.at or self.bus.IN
	Trip.loseLamp(self, "danger", at)
	self.calm = self.t
	for _, u in self.order do
		local m = self.members[u]
		if m.at and m.inside then
			-- beside it: the whole fright. Everybody else heard it
			local near_ = flat(m.at, at) <= self.tune.SCARE_NEAR
			local by2 = if near_ then self.tune.SCARE[math.min(#self.order, 4)] else self.tune.SCARE_FAR
			self.stats.scared += by2
			scare(self, m, by2, "danger")
		end
	end
end
local function dangerStart(self: Trip, d: any)
	local now: Danger = { id = d.id, since = self.t, step = "sign", kid = d.kid, slow = 0 }
	self.danger = now
	pieces(self, "friend", now)
	if d.id == "hitchhiker" then
		now.dist = self.dist + 330
		if not now.kind then
			say(self, "dng_hit_r1", "radio")
		end
	elseif d.id == "tapper" then
		-- a window with somebody behind it, whose curtain is open
		local windows: { { n: number, k: number } } = {}
		for n, w in self.bus.WINDOWS do
			local score = 0
			for _, r in self.riders do
				local s = self.bus.SEATS[r.seat]
				if s.row == w.row and s.side == w.side then
					score = 1
				end
			end
			if not self.windows[n].curtain and not self.windows[n].open then
				table.insert(windows, { n = n, k = score + self.rng:next() * 0.5 })
			end
		end
		if #windows == 0 then
			window(self, 3, nil, false)
			windows = { { n = 3, k = 0 } }
		end
		table.sort(windows, function(a: any, b: any)
			return a.k > b.k
		end)
		local n: number = windows[1].n
		now.n, now.at = n, self.bus.WINDOWS[n].at.Position
	elseif d.id == "fire" then
		now.at = self.bus.TEA.Position
	elseif d.id == "lanternfish" then
		now.at = self.bus.DRIVER.Position
		say(self, "dng_lan_r1", "radio")
	else
		pieces(self, "strange", now)
	end
	dangerStep(self, now, "sign")
	pieces(self, "clash", now)
end
local function dangers(self: Trip, dt: number)
	local d = self.danger
	if not d then
		return
	end
	if d.step == "sign" then
		local here = if d.dist then self.dist > d.dist - 110 else self.t - d.since > self.tune.SIGN
		if here then
			d.step, d.since = "here", self.t
			dangerStep(self, d, "here")
			if d.kind then
				return
			elseif d.id == "tapper" then
				say(self, "dng_tap_t" .. self.rng:int(1, 6), "sign")
			elseif d.id == "fire" then
				self.mugs, self.filling, self.steadyMug = { 0, 0 }, { false, false }, { false, false }
				tell(self, "mug", { n = 1, full = 0 })
				tell(self, "mug", { n = 2, full = 0 })
				-- a kid that is awake smells it first
				local who: any = nil
				for id, r in self.riders do
					if r.want ~= "asleep" and not r.alien and (who == nil or id < who) then
						who = id
					end
				end
				if who then
					say(self, "dng_fir_k" .. self.rng:int(1, 3), who)
				end
			end
		end
	elseif pieces(self, "danger", d, dt) then
		return
	elseif d.id == "hitchhiker" then
		if self.speed < 23 then
			d.slow += dt
		end
		if d.slow > 1.2 then
			self.roof = true -- it sits on the roof until the next stop
			dangerEnd(self, d, false, self.driver)
		elseif d.dist and self.dist > d.dist + 12 then
			dangerEnd(self, d, true, self.driver)
		end
	elseif d.n then
		if self.windows[d.n].curtain then
			dangerEnd(self, d, true, d.by)
		elseif self.windows[d.n].open or self.t - d.since > self.tune.TAPPER then
			window(self, d.n, true)
			dangerEnd(self, d, false)
		end
	elseif d.id == "lanternfish" then
		-- every light off, until it has gone by
		d.slow = if self.lit then 0 else d.slow + dt
		if d.slow >= self.tune.LANTERN_DARK then
			dangerEnd(self, d, true, d.by)
			self.litAt = self.t + 1.5
		elseif self.t - d.since > self.tune.LANTERN and self.lit then
			dangerEnd(self, d, false)
		end
	elseif d.id == "fire" then
		if self.t - d.since > self.tune.FIRE then
			self.noCocoa = self.t + 30
			dangerEnd(self, d, false)
		end
	end
end

-- ---------------------------------------------------------------- the storm has the bus
local function catch(self: Trip)
	-- where it goes on afterwards. The horn and the rope of this stop are forgotten, or the next one would begin with them
	self.hornAt, self.ropeAt, self.workHorn = nil, nil, nil
	self.back = if self.phase == "stop" then self.leg + 1 else self.leg
	self.backDist = if self.phase == "stop" then 0 else self.dist
	if self.phase == "stop" then
		-- driving off into the storm leaves waiting kids/fakes behind: nobody boards, nobody spits
		leaveBehind(self)
		self.twins = nil
		for _, a in self.aliens do
			if a.mode == "twins" then
				a.mode = "kid"
			end
		end
		for _, r in list(self) do
			dozeOff(self, r)
		end
	elseif self.phase == "trouble" then
		self.troubleDone = true
		if self.work then
			tell(self, "trouble", { id = self.work.id, on = false })
		end
		self.work = nil
	end
	if self.danger then
		tell(self, "danger", { id = self.danger.id, step = "gone" })
		self.danger, self.dangerDone = nil, true
	end
	rope(self)
	H.paws.allGo(self)
	setDoor(self, false)
	self.done, self.till = 0, self.t + self.tune.CAUGHT
	self.stats.caught += 1
	self.need = self.tune.jobs(Trip.active(self), self.caughtBefore, self.learns and self.plan.trip <= 5)
	self.caughtBefore += 1
	self.stormAt = self.t + 0.5
	phase(self, "caught")
	tell(self, "caught", { on = true, need = self.need, done = 0, left = self.tune.CAUGHT })
	say(self, line(self, "rad_cgt", if self.caughtBefore > 1 then 5 else 4), "radio")
end
local function stormOpen(self: Trip): number
	local n = 0
	for i = 1, 10 do
		n += if self.windows[i].open then 1 else 0
		n += if self.lamps[i] then 0 else 1
	end
	for _, r in self.riders do
		n += if r.want == "scared" then 1 else 0
	end
	return n
end
local function stormStep(self: Trip)
	if self.done >= self.need then
		for i = 1, 10 do
			if self.windows[i].open then
				window(self, i, false)
			end
		end
		self.lead = 0
		self.stats.freed += 1
		if self.caughtBefore == 1 then
			self.learns = self.tune.CAUGHT - (self.till - self.t) > self.tune.LEARNS
		end
		local trip = self.plan.trip
		local free = if self.learns and trip <= 5
			then self.tune.FREE_LEARNS
			elseif trip == Stories.LAST then self.tune.FREE_LAST
			else self.tune.FREE
		setLead(self, free, "free")
		tell(self, "caught", { on = false, need = self.need, done = self.done, left = 0 })
		say(self, line(self, "rad_brk", 4), "radio")
		if self.back ~= self.leg then
			legStart(self, self.back)
		else
			self.dist = self.backDist
			phase(self, "road")
		end
		return
	end
	if self.t > self.till then
		Trip.finish(self, "storm")
		return
	end
	if self.t > self.stormAt then
		self.stormAt = self.t + 60 / self.need * 0.55
		if stormOpen(self) < #self.order * 2 + 1 then
			local kids = list(self, function(r: R)
				return r.want ~= "scared" and not r.page and self.t > r.busy
			end)
			local what = self.rng:next()
			if #kids > 0 and what < 0.4 then
				local r = self.rng:pick(kids)
				if r.with then
					calmDown(self, r)
				end
				want(self, r, "scared")
			elseif what > 0.8 then
				Trip.loseLamp(self, "danger", self.bus.LAMPS[self.rng:int(1, 10)])
			else
				local n = self.rng:int(1, 10)
				for i = 0, 9 do
					local w = (n + i - 1) % 10 + 1
					if not self.windows[w].open then
						window(self, w, true)
						break
					end
				end
			end
		end
	end
end

function Trip.finish(self: Trip, why: string)
	if self.over then
		return
	end
	self.over = why
	self.speed = 0
	pieces(self, "ends")
	rope(self)
	H.paws.allGo(self)
	phase(self, "over")
	if #self.photos == 0 then
		photo(self, "crew")
	end
	if why ~= "fired" then -- Marge has said that already
		say(
			self,
			if why == "storm"
				then (if self.rng:int(1, 2) == 1 then "rad_end_01" else "rad_end_03")
				else "rad_end_0" .. self.rng:int(4, 5),
			"radio"
		)
	end
	tell(self, "over", { why = why, trip = self.plan.trip, kids = #self.home, photos = self.photos })
end
function Trip.arrive(self: Trip)
	if self.over or pieces(self, "arrive") then
		return
	end
	self.finished = true
	H.paws.allGo(self)
	pieces(self, "ends")
	self.leg = #self.plan.legs
	if #self.photos == 0 then
		photo(self, "home", "lantern")
	end
	-- a warm hall, all lamps on: everybody is brave again
	for _, n in table.clone(self.leaks) do
		tell(self, "leak", { n = n, open = false })
	end
	self.leaks, self.leakSince = {}, {}
	for _, m in self.members do
		-- Run.prepare replaces this trip, so an outstanding rope timer would never fire.
		if m.late then
			m.late = nil
			m.at, m.inside = self.bus.IN, true
			tell(self, "rope", { user = m.user, how = "back" })
		end
		if m.curled then
			getUp(self, m, nil, nil)
		end
		m.courage, m.top = 100, 100
	end
	phase(self, "workshop")
end

-- ---------------------------------------------------------------- the road
local function hardStop(self: Trip): (number, string)
	local l = self.plan.legs[self.leg]
	local length = Trip.length(self)
	if not self.troubleDone then
		return l.trouble.at * length, "trouble"
	end
	-- home: the gate is shut. The bus stands before it until it is up
	if l.stop.kind == "workshop" and not (self.gateAt and self.t > self.gateAt) then
		return length - self.tune.GATE, "gate"
	end
	return length, "stop"
end
local function drives(self: Trip): boolean
	-- no card, no stop: the kid under the tree only waves
	local s = self.plan.legs[self.leg].stop
	for _, w in s.waiting do
		-- a twist lets three of them wait under one tree: any of their cards will do
		if table.find(self.cards, w.card.kid) then
			return false
		end
	end
	return s.kind == "rescue" and not table.find(self.cards, s.card)
end
function Trip.passes(self: Trip): boolean
	return drives(self)
end

-- lightning: a lamp goes out, and everybody inside jumps
local function strike(self: Trip)
	self.strikeAt = self.t + self.tune.STRIKE_EVERY * (0.8 + self.rng:next() * 0.4)
	if Trip.openJobs(self) < Trip.active(self) * 2 then
		Trip.loseLamp(self, "danger", self.bus.LAMPS[self.rng:int(1, 10)])
	end
	for _, u in self.order do
		local m = self.members[u]
		if m.inside then
			scare(self, m, if self.plan.trip <= 2 then self.tune.STRIKE_FIRST else self.tune.STRIKE, "storm")
		end
	end
end
local function waveStep(self: Trip, l: any, length: number, dt: number)
	local w = l.wave
	local on = self.dist > w.from * length and self.dist < w.to * length
	if on ~= self.waving then
		self.waving = on
		self.strikeAt = if self.plan.quiet and self.plan.trip > 20 then math.huge else self.t + 6
		tell(self, "wave", { on = on })
	end
	if on and self.t > self.strikeAt then
		strike(self)
	end
	local k = w.kids[self.waveNext]
	if not k then
		return
	end
	local ahead = k.at * length - self.dist -- studs until it is at the door
	local reach = self.bus.CATCH_Z
	if ahead > reach then
		return
	end
	-- somebody in the open door with open arms
	local locked = pieces(self, "locked") == true
	local catcher: Member? = nil
	for _, u in self.order do
		local m = self.members[u]
		if m.arms and m.inside and near(self, m, self.bus.IN, 1) and not locked then
			catcher = m
		end
	end
	local x = self.bus.KERB_X - self.x * self.bus.LANE
	local wide = if self.parts.door then 1.2 else 0
	local close = x <= self.bus.CATCH_X + wide
	local function lands(how: string)
		self.waveNext += 1
		local r = board(self, k.wait, how)
		if r then
			if r.alien then
				r.alien.known = false
			end
			say(self, line(self, "k_stm", 8), r.rider.id)
		end
		if how == "jump" then
			pieces(self, "landed")
		end
		if how == "jump" and catcher then
			catcher.did = self.t
			credit(self, catcher.user, "rescuer", 1, "arms")
			photo(self, "caught", nil, catcher.user)
			if self.driver and self.driver ~= catcher.user then
				duo(self, "storm_wave_catch")
			end
		end
	end
	if ahead > -reach then
		if close and catcher and self.speed <= self.tune.CATCH_SPEED + (if self.parts.door then 6 else 0) then
			lands("jump")
			self.climb = nil
		elseif
			close
			and not locked
			and not catcher
			and (self.climb or self.speed < 21)
			and (self.driver or self.climb)
		then
			-- the bus stands and the kid climbs in by itself
			self.climb = (self.climb or 0) + dt
			self.halt = true
			if self.climb > self.tune.CLIMB then
				lands("climb")
				self.climb = nil
			end
		end
	else
		self.waveNext += 1
		self.climb = nil
		tell(self, "miss", { id = k.wait.rider.id })
		local a = byId(self, k.wait.rider.id)
		if a then
			-- it gets on anyway: nobody saw it
			a.at, a.mode, a.next = self.bus.THINGS[5], "own", self.t + 4
			a.turns = { "thing", "copy" }
		else
			table.insert(self.missed, k.wait.rider.kid)
			-- it runs home to its own porch and waves, but you did see its face
			for _, u in self.order do
				local m = self.members[u]
				if m.inside then
					scare(self, m, self.tune.MISSED_COURAGE, "sad")
				end
			end
		end
	end
end

local FLOATS = { boat = true, roofs = true }
function Trip.under(self: Trip): boolean
	return self.mode == "dive" or self.pullTo == "dive"
end
-- the dive is near: everybody wants to look out once more, and now those windows have to be shut
local function lastLook(self: Trip)
	local shut = {}
	for n, w in self.windows do
		w.air = nil
		if not w.open then
			table.insert(shut, n)
		end
	end
	self.rng:shuffle(shut)
	local want_ = self.tune.SEALS[math.clamp(Trip.active(self), 1, 4)] - (10 - #shut)
	for i = 1, math.min(want_, #shut) do
		window(self, shut[i], true)
	end
	for _, r in list(self) do
		if r.want == "hot" then
			want(self, r, nil) -- no fresh air down there, but it is cool
		end
	end
	say(self, "rad_sub_01", "radio")
end
-- a window that is still open lets the lake in
local function gush(self: Trip)
	if self.mode ~= "dive" or self.t < self.gushAt then
		return
	end
	for n, w in self.windows do
		if w.open then
			self.gushAt = self.t + self.tune.GUSH
			local at = self.bus.WINDOWS[n].at.Position
			spill(self, self.right * (if at.X < 0 then -5 else 5) + self.behind * at.Z)
			setLead(self, self.tune.GUSH_LEAD, "window")
			return
		end
	end
end
local function water(self: Trip, l: any, length: number)
	local c = l.change
	local at = self.dist / length
	-- 1 = pull to the boat, 2 = it changes, 3 = back: pull, 4 = done
	local function begin(to: string, step: number)
		self.changeStep = step
		self.pullTill = self.t + (if to == "dive" then self.tune.DIVE_LEVER else self.tune.LEVER)
		self.pullTo = to
		if FLOATS[to] and FLOATS[self.water] then
			-- the boat only floats higher or lower: nothing to do for anybody
			Trip.pull(self)
			return
		end
		if to == "dive" then
			lastLook(self)
		end
		tell(self, "mode", { to = to, pull = "now" })
	end
	local turn = l.turn
	if self.changeStep == 0 and c and at > c.at then
		begin(c.to, 1)
	elseif self.changeStep == (if c then 2 else 0) and turn and at > turn.at and turn.to ~= self.water then
		begin(turn.to, 3)
	elseif self.changeStep == 2 and not turn and l.stop.level ~= self.water and at > 0.88 then
		begin(l.stop.level, 3)
	end
	gush(self)
	if self.pullTo and self.t > self.pullTill then
		Trip.pull(self)
	end
end
function Trip.pull(self: Trip)
	local to = self.pullTo
	if not to then
		return
	end
	self.water, self.pullTo = to, nil
	self.mode = if self.water == "dry"
		then "wheels"
		elseif self.water == "dive" or self.water == "air" then self.water
		else "boat"
	if self.mode == "dive" then
		self.gushAt = self.t + 2
		local loud = nil
		for id, r in self.riders do
			if r.want ~= "asleep" and not r.alien and (loud == nil or id < loud) then
				loud = id
			end
		end
		if loud then
			local wet = false
			for _, w in self.windows do
				wet = wet or w.open
			end
			local fish = self.riders[loud].water ~= nil and not wet
			say(self, if fish then "f_ride_03" else "k_sub_0" .. (if wet then 1 else self.rng:int(3, 7)), loud)
		end
	end
	if self.mode == "wheels" then
		for _, n in table.clone(self.leaks) do
			tell(self, "leak", { n = n, open = false })
		end
		self.leaks, self.leakSince = {}, {}
	else
		self.leakAt = self.t + self.tune.LEAK_EVERY[math.min(Trip.active(self), 4)] * 0.45
	end
	self.changeStep += 1
	tell(self, "mode", { to = self.water, pull = "done" })
	if self.mode == "boat" then
		say(self, "rad_boat_01", "radio")
	end
end

-- the bus stands on the road, the door is open
local function stand(self: Trip, id: string)
	self.speed = 0
	self.hornAt, self.ropeAt, self.workHorn = nil, nil, nil
	self.work = { id = id, done = 0 }
	Trip.wheel(self, nil)
	setDoor(self, true)
	phase(self, "trouble")
	tell(self, "trouble", { id = id, on = true })
end
local function roadStep(self: Trip, dt: number)
	local bus, tune = self.bus, self.tune
	local l = self.plan.legs[self.leg]
	local length = Trip.length(self)
	local m = self.driver and self.members[self.driver]
	local slow = m ~= nil and m.slow
	local kid = l.wave and l.wave.kids[self.waveNext]
	local kerb = kid and kid.at * length - self.dist < 70
	self.pedal = if slow and not kerb and not self.climb then self.pedal + dt else 0
	local top = if m then (if slow then bus.SLOW else bus.DRIVE) else bus.AUTO
	top = pieces(self, "top") or top
	local target, what = hardStop(self)
	local pass = what == "stop" and drives(self)
	local left = target - self.dist
	if not pass then
		top = math.min(top, math.sqrt(math.max(0, 2 * tune.BRAKE * left)) + 1.5)
	end
	if self.halt then
		top = 0
		self.halt = false
	end
	local gate = self.gateAt ~= nil
	if gate then
		-- up it goes, and the bus rolls in by itself, straight through the middle
		top = if self.t > self.gateAt :: number
			then math.min(tune.GATE_SPEED, math.sqrt(2 * tune.BRAKE * left) + 1.5)
			else 0
	end
	local was = self.speed
	if self.speed < top then
		self.speed = math.min(top, self.speed + tune.SPEED_UP * dt)
	else
		self.speed = math.max(top, self.speed - (if pass or left > 60 then 40 else 60) * dt)
	end
	-- full speed to the pedal at once: whatever is not real holds on and squeaks
	if slow and was > 40 and not self.squeaked then
		self.squeaked = true
		Trip.squeak(self)
		pieces(self, "brake")
	elseif self.speed > 42 then
		self.squeaked = false
	end
	if m then
		if not slow then
			m.did = self.t
			m.last = self.t
		end
		if not slow or kerb then
			credit(self, m.user, "driver", dt)
		end
		self.x = math.clamp(self.x + m.steer * tune.STEER * dt, -1, 1)
		if l.stop.kind == "workshop" and length - self.dist < tune.GATE * 1.6 then
			self.x += (0 - self.x) * math.min(1, dt * 5)
		end
	elseif not (self :: any).lock then
		self.x += (0 - self.x) * math.min(1, dt)
	end
	self.dist = math.min(self.dist + self.speed * dt, target)

	-- lead
	if slow and not self.climb then
		if self.slowFree > 0 then
			self.slowFree -= dt
		else
			self.lead += tune.SLOW * dt
		end
	elseif self.climb then
		self.lead += tune.STAND[math.min(Trip.active(self), 4)] * dt * 0.5
	elseif (m or (self :: any).lock) and self.speed > 30 then
		self.lead += tune.GAIN * dt
	elseif not m and self.speed < 6 and not self.climb and not gate then
		-- nobody drives: the bus stands and the storm does not wait
		self.lead += tune.PARKED * dt
	end
	self.lead = math.min(self.lead, tune.LEAD_MOST)

	-- what lies on the road
	local b = l.bumps[self.bumpNext]
	if b and self.dist > b.at * length then
		self.bumpNext += 1
		if math.abs(self.x - b.x) < tune.BUMP_WIDE and self.water == "dry" then
			tell(self, "bump", { k = 1 })
			self.stats.bumps += 1
			pieces(self, "bump")
			setLead(self, tune.BUMP, "bump")
			Trip.squeak(self)
			for i, full in self.mugs do
				if full >= 1 then
					self.mugs[i], self.filling[i] = 0, false
					tell(self, "mug", { n = i, full = 0 })
					spill(self, bus.MUGS[i] + self.right * 3, "cocoa")
				end
			end
		end
	end
	local due = if l.danger then self.dist - l.danger.at * length else 0
	if
		not self.dangerDone
		and not self.danger
		and due > 0
		and (due > self.tune.CLOCKS_WAIT or not clocksFull(self))
	then
		dangerStart(self, l.danger)
	end
	dangers(self, dt)
	if self.phase ~= "road" then
		return
	end
	if l.wave then
		waveStep(self, l, length, dt)
	end
	water(self, l, length)

	-- where it leads
	local seconds = (length - self.dist) / math.max(self.speed, 25)
	if self.troubleDone then
		if seconds < tune.BOWL_ON then
			airBowls(self, l.stop)
		end
		if not self.soonDone and seconds < tune.SOON then
			self.soonDone = true
			tell(self, "soon", { leg = self.leg })
			doze(self, l.stop)
		end
		if not self.upDone and seconds < tune.UP then
			self.upDone = true
			for _, r in list(self) do
				if getsOff(r, l.stop) then
					standUp(self, r)
				end
			end
		end
	end
	if self.dist >= target - 0.3 then
		if what == "gate" then
			if not self.gateAt then
				self.gateAt = self.t + tune.GATE_OPENS
				tell(self, "gate", { seconds = tune.GATE_OPENS })
			end
		elseif what == "trouble" then
			stand(self, l.trouble.id)
		elseif pass then
			table.insert(self.missed, l.stop.card)
			for _, w in l.stop.waiting do
				tell(self, "miss", { id = w.rider.id })
			end
			local v = self.speed
			legStart(self, self.leg + 1)
			self.speed = v
		else
			stopStart(self)
		end
	end
end
function Trip.squeak(self: Trip)
	local any = false
	for _, a in self.aliens do
		if a.mode == "kid" or a.mode == "thing" then
			any = true
			tell(self, "squeak", { at = a.at })
		end
	end
	if any and self.driver and #self.order >= 2 then
		self.squeakAt = self.t
	end
end

local function troubleStep(self: Trip)
	local job = self.work
	if not job then
		return
	end
	if self.ropeAt then
		if self.t > self.ropeAt then
			self.ropeAt = nil
			local own = self.plan.legs[self.leg].trouble
			self.troubleDone = self.troubleDone or own == nil or own.id == job.id
			tell(self, "trouble", { id = job.id, on = false })
			self.work = nil
			setDoor(self, false)
			rope(self)
			if job.id == "mud" then
				pieces(self, "muddied")
			end
			phase(self, "road")
		end
		return
	end
	if self.hornAt and self.t > self.hornAt then
		self.hornAt = nil
		if job.done >= 1 then
			self.workHorn = self.t - 1
		else
			rope(self)
		end
	end
	if job.done >= 1 then
		-- it is done. The bus waits until everybody is on and somebody drives
		if pieces(self, "waits") then
			return
		end
		local till = self.workHorn or self.t + self.tune.PATIENCE
		self.workHorn = till
		if allInside(self) and self.driver or self.t > till then
			setDoor(self, false)
			self.ropeAt = self.t + 0.5
			self.workHorn = nil
		end
	end
end

local function workshopStep(self: Trip)
	if self.finished then
		return
	end
	pieces(self, "rest")
	if self.ropeAt then
		-- the gate stays down until everybody has a town to drive into, but nobody waits for ever (`unbuilt`: server/Trip)
		local wait = if (self :: any).unbuilt then self.tune.TOWN_WAIT else 0
		if self.t > self.ropeAt + wait then
			self.ropeAt = nil
			legStart(self, 1)
		end
		return
	end
	-- all inside and somebody at the wheel. Among friends the break is as long as they want: the horn calls whoever dawdles.
	-- With a stranger there is a clock, and when it is over the bus leaves, also with nobody at the wheel
	local all = allInside(self)
	local late = self.leaveAt ~= nil and self.t > self.leaveAt
	if
		self.driver and all and not next(self.holds) and self.t - self.driverAt > 1.2
		or self.hornAt and self.t > self.hornAt
		or late
	then
		self.hornAt = nil
		setDoor(self, false)
		self.ropeAt = self.t + (if all then 0.3 else 0.5)
	end
end

-- ---------------------------------------------------------------- things that take time
local function split(job: string): (string, string)
	local a, b = string.match(job, "^(%a+):?(.*)$")
	return a or "", b or ""
end
-- how long, where, and may it be done now?
local function holdOf(self: Trip, m: Member?, job: string): (number, V?, number)
	local kind, rest = split(job)
	local n = tonumber(rest)
	local own = pieces(self, "hold", m, kind, n)
	if own then
		return own[1], own[2], own[3]
	end
	if kind == "kid" and n then
		local r = self.riders[n]
		if r and (r.want == "scared" or r.want == "fight") then
			return self.tune.SIT, seatAt(self, r.seat), 5
		elseif r and r.want == "asleep" and (not self.on.carry or r.up and self.phase == "stop") then
			return self.tune.WAKE, seatAt(self, r.seat), 5
		end
	elseif kind == "fire" then
		local d = self.danger
		if not d or d.id ~= "fire" then
			return 0, nil, 0
		elseif not m or m.item == "extinguisher" and (self.charge[m.itemId or 0] or 1) > 0.05 then
			return self.tune.SPRAY, self.bus.TEA.Position, 7
		end
		local hose = Both.hose(self, m)
		if hose then
			return hose, self.bus.TEA.Position, 7
		end
	elseif kind == "lamp" and n and self.lamps[n] == false and not self.gone["lamp" .. n] then
		if self.phase == "caught" or self.t > self.relit + self.tune.RELIGHT then
			return if self.parts.lamps then 2 else 3, self.bus.LAMPS[n], 5
		end
	elseif kind == "mess" and n and (not m or not m.item or Mess.TOOLS[m.item]) then
		for _, x in self.mess do
			if x.id == n then
				return Mess.seconds(x, m and m.item, self.tune), x.at, 5
			end
		end
	elseif kind == "lever" and self.pullTo then
		return 1, self.bus.LEVER.Position, 5
	elseif kind == "leak" and n and table.find(self.leaks, n) and self.bus.LEAKS[n] then
		-- Steady wheel makes corking twice as fast (Rule 1 & 7: doable alone in 2.4s, 1.2s with steady driver)
		local driver = self.driver and self.members[self.driver]
		local steady = driver ~= nil and m ~= nil and driver ~= m and math.abs(driver.steer) < 0.35
		return self.tune.LEAK_FIX * (if steady then 0.5 else 1), self.bus.LEAKS[n], 6
	elseif
		kind == "work"
		and self.phase == "trouble"
		and (n == 1 or n == 2)
		and self.work
		and self.work.done < 1
		and self.work.id ~= "petrol"
	then
		return self.tune.WORK / (if self.parts.winch then self.tune.WINCH else 1), self.bus.HANDLES[n], 5
	elseif kind == "up" and n then
		local o = self.members[n]
		if o and o.curled and o == m and Trip.alone(self) and self.alones < self.tune.ALONE_UP then
			return self.tune.GET_UP * 1.5, o.at, 5
		elseif o and o.curled and o ~= m then
			return self.tune.GET_UP, o.at, 5
		end
	elseif kind == "drink" and counts(self) and (not m or m.item == "cocoa") then
		return self.tune.DRINK, if m then m.at else self.bus.IN, 5
	elseif kind == "sing" and counts(self) and self.leg > 0 and self.sung ~= self.leg and (not m or m.inside) then
		return self.tune.SING, if m then m.at else self.bus.IN, 5
	end
	return 0, nil, 0
end
local function finished(self: Trip, job: string, by: number)
	local kind, rest = split(job)
	local n = tonumber(rest) :: number
	if pieces(self, "done", kind, n, by) then
		return
	end
	if kind == "kid" then
		local r = self.riders[n]
		local what = r.want
		if what == "fight" then
			calmDown(self, r)
		else
			want(self, r, nil)
		end
		if what == "asleep" and self.on.carry then
			-- a nudge: up it gets, sleepy and cross. Now it needs a hand
			r.woke, r.mood = true, math.max(0, r.mood - self.tune.WOKEN)
			tell(self, "woke", { id = n, by = by })
			self.speech = self.t + 4
			say(self, "slp_up_" .. self.rng:int(1, 6), n)
		end
		if what ~= "asleep" then
			r.mood = math.min(1, r.mood + self.tune.CARE)
			pieces(self, "cared", r)
			tell(self, "care", { id = n, item = what, by = by })
		end
		credit(self, by, if what == "asleep" then nil else "comfort", 1, what)
		if what == "scared" then
			braver(self, self.members[by], self.tune.COMFORT, "kid")
			stormJob(self)
		end
	elseif kind == "up" then
		if by == n then
			self.alones += 1
		else
			credit(self, by, "friend", 1, "up")
		end
		getUp(self, self.members[n], by, nil)
	elseif kind == "drink" then
		local m = self.members[by]
		carry(self, m, nil)
		self.stats.mugs += 1
		credit(self, by, nil, 0, "drink")
		braver(self, m, self.tune.MUG, "mug")
	elseif kind == "sing" then
		self.sung = self.leg
		self.stats.songs += 1
		credit(self, by, "song", 1, "sing")
		for _, m in self.members do
			if m.inside then
				braver(self, m, self.tune.SONG, "song")
			end
		end
	elseif kind == "fire" then
		if self.danger then
			credit(self, by, "fixer", 2, "fire")
			dangerEnd(self, self.danger, true, by)
			pieces(self, "sprayed", by)
		end
	elseif kind == "lamp" then
		if self.phase ~= "caught" then
			self.relit = self.t
		end
		light(self, n, "hand")
		credit(self, by, "lamps", 1, "lamp")
		stormJob(self)
	elseif kind == "mess" then
		for i, x in self.mess do
			if x.id == n then
				table.remove(self.mess, i)
				credit(self, by, if counts(self) then "fixer" else nil, 0.5, "mess")
				if counts(self) then
					setLead(self, self.tune.CLEAN, "clean")
				end
				MESS.wiped(self, x, by)
				pieces(self, "scrubbed", x, by)
				break
			end
		end
	elseif kind == "lever" then
		credit(self, by, "fixer", 0.5, "lever")
		if self.driver and self.driver ~= by then
			duo(self, "lever_while_driving")
		end
		Trip.pull(self)
	elseif kind == "leak" then
		local idx = table.find(self.leaks, n)
		if idx then
			table.remove(self.leaks, idx)
			self.leakSince[n] = nil
			tell(self, "leak", { n = n, open = false })
			credit(self, by, "fixer", 1, "leak")
			setLead(self, 1, "clean")
			stormJob(self)
			zoneWork(self, self.bus.LEAKS[n].Z)
			local driver = self.driver and self.members[self.driver]
			if driver and driver.user ~= by and math.abs(driver.steer) < 0.35 then
				duo(self, "boat_steady_cork")
			end
		end
	end
end
local function holds(self: Trip, dt: number)
	local work = 0
	local workers = {}
	for key, h in self.holds do
		if self.holds[key] ~= h then
			continue
		end
		local job = if type(key) == "number" then "drink" else key
		local who: { { user: number, seconds: number } } = {}
		for user in h.by do
			local m = self.members[user]
			local seconds, at, range = holdOf(self, m, job)
			if m and at and seconds > 0 and self.t > m.sticky and near(self, m, at, range) then
				table.insert(who, { user = user, seconds = seconds })
			end
		end
		local by, rate = Both.rate(who)
		for _, user in by do
			self.members[user].last, self.members[user].did = self.t, self.t
			if string.sub(job, 1, 3) == "up:" then
				local o = self.members[tonumber(string.sub(job, 4)) :: number]
				if o then
					o.heldAt = self.t
				end
			end
		end
		if #by > 0 then
			if string.sub(job, 1, 4) == "work" then
				work += rate
				credit(self, by[1], "fixer", dt * 3 / who[1].seconds, nil)
				for _, u in by do
					table.insert(workers, u)
				end
			else
				h.done += rate * dt
				if self.t > h.told or h.done >= 1 then
					h.told = self.t + 0.2
					tell(self, "work", { job = job, done = math.min(h.done, 1), by = by })
				end
				if h.done >= 1 then
					self.holds[key] = nil
					finished(self, job, by[1])
				end
			end
		elseif type(key) == "number" then
			self.holds[key] = nil
			tell(self, "work", { job = job, done = 0, by = { key } })
		end
	end
	if work > 0 and self.work then
		if #workers >= 2 then
			duo(self, "two_paws_fix")
		end
		-- a third one is never needed
		local most = 2 * (if self.parts.winch then self.tune.WINCH else 1) / self.tune.WORK
		self.work.done = math.min(1, self.work.done + math.min(work, most) * dt)
		if self.t > (self.workTold or 0) or self.work.done >= 1 then
			self.workTold = self.t + 0.2
			tell(self, "work", { job = "work", done = self.work.done, by = workers })
		end
	end
end

-- ---------------------------------------------------------------- taking a kid by the hand (off the bus, to parents, to a seat)
local FULL_ARMS: { [string]: boolean } =
	{ give = true, down = true, wave = true, stop = true, seat = true, take = true, pick = true }
local function take(self: Trip, m: Member, id: number)
	if pieces(self, "take", m, id) then
		return
	end
	local r = self.riders[id]
	local canLeadAwake = r ~= nil and not r.alien and not r.want and not r.helps and self.t > r.busy
	if
		not r
		or not self.on.carry
		or not canLeadAwake
		or r.arms
		or m.item == "alien"
		or m.item == "kid"
		or not near(self, m, seatAt(self, r.seat), 5)
	then
		tell(self, "no", { job = "take:" .. id }, m.user)
		return
	end
	drop(self, m)
	m.did = self.t
	r.arms, r.helps = m.user, nil
	carry(self, m, "kid", id)
	tell(self, "lift", { id = id, by = m.user })
end
-- to whoever waits in the door for it
local function handOver(self: Trip, m: Member, r: R)
	local who = H.paws.letGo(self, r)
	r.want, r.woke = nil, nil
	r.mood = 1
	self.stats.carried += 1
	self.coins += self.tune.PAY.carried
	for _, o in who do
		o.did = self.t
		credit(self, o.user, "sleep", 1, "give")
	end
	if #self.order >= 2 then
		duo(self, "sleeper_relay")
	end
	tell(self, "lay", { id = r.rider.id, by = m.user, how = "door" })
	goHome(self, r, self.plan.legs[self.leg].stop.home or "lantern")
	for _, o in who do
		braver(self, o, self.tune.CARRY_COURAGE, "kid")
	end
	self.greeted = true
	say(self, "slp_home_" .. self.rng:int(1, 8), "family")
end
local function give(self: Trip, m: Member)
	local here = m.item == "kid" and self.phase == "stop" and near(self, m, self.bus.FRONT_DOOR.Position, 6)
	local any = false
	for _, id in if here then { m.itemId, m.second } :: { number } else {} do
		local r = self.riders[id]
		if r and r.up then
			any = true
			handOver(self, m, r)
		end
	end
	if not any then
		tell(self, "no", { job = "give" }, m.user)
	end
end

-- fresh air for a hot kid
function Trip.cooled(self: Trip, r: R)
	r.mood = math.min(1, r.mood + self.tune.CARE)
	pieces(self, "cared", r)
	want(self, r, nil)
end
-- ---------------------------------------------------------------- short things
-- how full the tools and the cocoa machine are
local function charges(self: Trip)
	local ext = {}
	for id, k in self.charge do
		ext[tostring(id)] = math.floor(k * 100 + 0.5)
	end
	tell(self, "charge", { cups = math.floor(self.cups), most = Trip.cupsMost(self), ext = ext })
end
function Trip.cupsMost(self: Trip): number
	return if self.parts.cocoa2 then self.tune.CUPS_BIG else self.tune.CUPS
end
-- foam comes out as long as the button is down and something is left; on its hook it fills up again
local function tools(self: Trip, dt: number)
	local held = {}
	for u, m in self.members do
		if m.item == "extinguisher" and m.itemId then
			local id = m.itemId :: number
			held[id] = true
			local fire = self.holds["fire"]
			if m.spraying or fire and fire.by[u] then
				self.charge[id] = math.max(0, (self.charge[id] or 1) - dt / self.tune.FOAM_LASTS)
				if self.charge[id] <= 0 and m.spraying then
					m.spraying = false
					tell(self, "spray", { user = u, on = false })
				end
			end
		elseif m.spraying then
			m.spraying = false
			tell(self, "spray", { user = u, on = false })
		end
	end
	for id, k in self.charge do
		if not held[id] and k < 1 then
			self.charge[id] = math.min(1, k + dt / self.tune.FOAM_BACK)
		end
	end
	self.cups = math.min(Trip.cupsMost(self), self.cups + dt / self.tune.CUP_BACK)
	local sum = math.floor(self.cups)
	for _, k in self.charge do
		sum += math.floor(k * 20) * 0.01
	end
	if sum ~= self.chargeTold and self.t > self.chargeAt then
		self.chargeTold, self.chargeAt = sum, self.t + 0.25
		charges(self)
	end
end
local function use(self: Trip, m: Member, job: string)
	local kind, rest = split(job)
	local n = tonumber(rest)
	local bus = self.bus
	local function no()
		tell(self, "no", { job = job }, m.user)
	end
	if self.t < m.sticky and kind ~= "horn" or m.item == "kid" and not FULL_ARMS[kind] then
		no() -- sticky paws, or both arms full
	elseif pieces(self, "use", m, kind, n, rest) then
		return
	elseif kind == "seat" and n and bus.SEATS[n] then
		local free = table.find(openSeats(self), n) ~= nil
		for _, o in self.members do
			free = free and o.seat ~= n
		end
		if m.item == "kid" and m.itemId then
			local r = self.riders[m.itemId]
			if not r or not free or not near(self, m, bus.SEATS[n].at.Position, 5) then
				return no()
			end
			m.did = self.t
			r.seat = n
			H.paws.letGo(self, r)
			tell(self, "lay", { id = r.rider.id, by = m.user, how = "seat", seat = n })
			tell(self, "seat", { id = r.rider.id, seat = n })
			return
		end
		if not free or m.item == "alien" or not near(self, m, bus.SEATS[n].at.Position, 3) then
			return no()
		end
		sit(self, m, n)
	elseif kind == "stand" then
		sit(self, m, nil)
	elseif kind == "take" and n then
		take(self, m, n)
	elseif kind == "give" then
		give(self, m)
	elseif kind == "down" then
		if m.item == "kid" then
			drop(self, m)
		end
	elseif kind == "wave" or kind == "stop" then
		if self.phase ~= "stop" or not n then
			return
		end
		for spot = 1, 3 do
			local c = self.spots[spot]
			local rescue = self.plan.legs[self.leg].stop.kind == "rescue"
			local at = bus.cardSpot(self.plan.legs[self.leg].stop, spot)
			if c and c.w.rider.id == n and near(self, m, at, self.tune.CARD_REACH) then
				m.did = self.t
				self.stopWaveBy[m.user] = true
				if count(self.stopWaveBy) >= 2 then
					duo(self, "card_split")
				end
				credit(self, m.user, if rescue then "rescuer" else nil, 2, kind)
				if kind == "wave" then
					comeIn(self, spot, "wave")
					return
				end
				local a = byId(self, n)
				self.spots[spot] = nil
				self.refused[n] = true
				self.boardAt = self.t
				if a then
					-- Stop means stop: a refused fake spits goo at whoever stopped it, drops its card, and leaves. Never boards.
					a.mode, a.rider, a.known = "gone", c.w.rider, true
					self.stats.doorStops += 1
					m.spitTill = self.t + self.tune.SPIT
					tell(self, "refuse", {
						id = n,
						by = m.user,
						fake = true,
						spot = spot,
						seconds = self.tune.SPIT,
						card = a.real,
					})
					if a.real and not table.find(self.cards, a.real) then
						table.insert(self.cards, a.real)
						say(self, line(self, "rad_kid", 5), "radio")
					end
					cards(self)
				else
					-- Stop means stop: a refused real kid gets upset and walks away, never boarding.
					self.stats.wrong += 1
					table.insert(self.missed, c.w.rider.kid)
					pieces(self, "refused", c.w.rider)
					tell(self, "refuse", { id = n, by = m.user, fake = false, spot = spot })
					say(self, line(self, "k_acc", 8), n)
					cards(self)
				end
				return
			end
		end
	elseif kind == "kid" and n then
		local r = self.riders[n]
		if
			not r
			or not near(self, m, seatAt(self, r.seat), 5)
			or (m.item ~= "blanket" and m.item ~= "cocoa" and m.item ~= "water")
		then
			return no()
		end
		local item = m.item :: string
		if item == "water" and not r.water then
			return no() -- no bowl. A full one takes it and runs over: a no would tell the honest ones from the fakes for nothing
		end
		if item == "blanket" and r.blanket and not r.copied and self.rack then
			return no() -- it has one, and there are only a few
		end
		m.did = self.t
		pieces(self, "gave", m, r)
		carry(self, m, nil)
		if r.alien then
			r.alien.known = true
			tell(self, "odd", { id = n, item = item, by = m.user })
		else
			tell(self, "care", { id = n, item = item, by = m.user })
		end
		if item == "water" and not r.alien then
			if r.water == 3 then
				-- it runs over: to find out for sure costs a puddle, as the other test costs a cup of cocoa
				local at = seatAt(self, r.seat)
				spill(self, at + self.right * (if at.X < 0 then 3 else -3))
			end
			fillBowl(self, r)
			tell(self, "water", { id = n, level = 3 })
		end
		if item == "blanket" then
			r.blanket, r.copied = true, nil
			r.dampAt = if self.rack then self.t + self.tune.DAMP else nil
		end
		if
			(r.want == "cold" and item == "blanket")
			or (r.want == "thirsty" and item == "cocoa")
			or (r.want == "dry" and item == "water")
		then
			local thanks = if item == "blanket" then "blankets" elseif item == "water" then "comfort" else "cocoa"
			credit(self, m.user, thanks, 1, item)
			zoneWork(self, if item == "blanket" then -13 else 21)
			r.mood = math.min(1, r.mood + self.tune.CARE)
			want(self, r, nil)
		else
			r.mood = math.min(1, r.mood + 0.05)
		end
		if item == "blanket" or item == "cocoa" or item == "water" then
			pieces(self, "cared", r)
		end
	elseif kind == "grab" then
		if string.sub(rest, 1, 1) == "t" then
			grab(self, m, nil, tonumber(string.sub(rest, 2)))
		elseif n then
			grab(self, m, n)
		end
	elseif kind == "box" then
		if m.item ~= "alien" or not near(self, m, bus.LOST_BOX.Position, 5) then
			return no()
		end
		local a = byId(self, m.itemId :: number) :: Alien
		a.mode, m.did = "boxed", self.t
		credit(self, m.user, "catcher", 1, "box")
		self.boxed += 1
		self.boxOpen = false
		self.boxEscapeAt = nil
		self.stats.boxed += 1
		self.coins += self.tune.PAY.box
		carry(self, m, nil)
		photo(self, "boxed", nil, m.user)
		tell(self, "boxed", { n = self.boxed, id = a.id })
		setLead(self, self.tune.BOX, "box")
		braver(self, m, self.tune.BOX_COURAGE, "box")
		say(self, line(self, "a_box", 8), "box")
	elseif kind == "lid" then
		if m.item == "alien" or not near(self, m, bus.LOST_BOX.Position, 6) then
			return no()
		end
		m.did = self.t
		self.boxOpen = not self.boxOpen
		if self.boxOpen and self.boxed > 0 then
			self.boxEscapeAt = self.t + self.tune.BOX_ESCAPE
			say(self, line(self, "a_box", 8), "box")
		else
			self.boxEscapeAt = nil
		end
		tell(self, "lid", { open = self.boxOpen, by = m.user, boxed = self.boxed })
	elseif kind == "blanket" or Mess.TOOLS[kind] then
		local at = if kind == "blanket" then bus.BLANKETS.Position else bus.BROOM.Position
		if not near(self, m, at, 5) then
			return no()
		end
		if m.item == kind then
			drop(self, m)
		elseif m.item == "alien" then
			no()
		elseif kind == "blanket" and self.rack then
			if self.rack.dry < 1 then
				return no()
			end
			drop(self, m)
			self.rack.dry -= 1
			carry(self, m, kind)
			rackTold(self)
		else
			drop(self, m)
			carry(self, m, kind)
		end
	elseif kind == "jug" then
		-- the jug hangs at the pump, always full: there is enough water outside
		if not self.jug or not near(self, m, bus.PUMP.Position, 5) or m.item == "alien" then
			return no()
		end
		local had = m.item
		drop(self, m)
		if had ~= "water" then
			carry(self, m, "water")
		end
	elseif kind == "damp" and n and self.rack then
		local k = self.rack :: Rack
		local i = table.find(k.damp, n)
		if not i or m.item == "alien" or not near(self, m, bus.damp(n), 5) then
			return no()
		end
		drop(self, m)
		table.remove(k.damp, table.find(k.damp, n) or i)
		m.did = self.t
		credit(self, m.user, nil, 0, "damp")
		carry(self, m, "wet")
		rackTold(self)
	elseif kind == "rack" and self.rack then
		local k = self.rack :: Rack
		if not near(self, m, self.rackAt, 5) then
			return no()
		end
		if m.item == "wet" then
			if #k.hang >= (if self.parts.rack5 then self.tune.RACK_BIG else self.tune.RACK) then
				return no()
			end
			table.insert(k.hang, 0)
			m.did = self.t
			credit(self, m.user, "blankets", 0.5, "rack")
			carry(self, m, nil)
		elseif not m.item then
			k.asideTill = self.t + self.tune.ASIDE
			if self.driver and self.driver ~= m.user and not pieces(self, "blind") then
				duo(self, "rack_mirror_clear")
				-- Clearing the rack reveals a hiding alien in the driver's mirror immediately!
				for _, a in self.aliens do
					if a.mode == "kid" or a.mode == "thing" then
						self.eyeAt = self.t
						tell(self, "eye", { at = a.at, seconds = self.tune.EYE_LONG }, self.driver)
						break
					end
				end
			end
		else
			return no()
		end
		rackTold(self)
	elseif kind == "ext" and n then
		if m.item == "extinguisher" then
			carry(self, m, nil)
			return
		end
		for _, th in self.things do
			if th.id == n then
				if not near(self, m, bus.THINGS[th.spot], 5) or m.item == "alien" then
					return no()
				end
				for _, a in self.aliens do
					if a.thing == th then
						-- it wriggles
						grab(self, m, nil, n)
						return
					end
				end
				for _, other in self.members do
					if other.item == "extinguisher" and other.itemId == n then
						return no()
					end
				end
				drop(self, m)
				carry(self, m, "extinguisher", n)
				return
			end
		end
	elseif kind == "spray" then
		local on = n == 1 and m.item == "extinguisher" and (self.charge[m.itemId or 0] or 1) > 0.05
		if n == 1 and not on then
			return no()
		end
		if on ~= (m.spraying == true) then
			m.spraying = on
			m.did = self.t
			tell(self, "spray", { user = m.user, on = on })
		end
	elseif kind == "mug" and n and self.mugs[n] then
		if not near(self, m, bus.MUGS[n], 5) or self.t < (self.noCocoa or 0) or self.gone["mug" .. n] then
			return no()
		end
		if self.mugs[n] >= 1 then
			if m.item == "alien" then
				return no()
			end
			drop(self, m)
			self.mugs[n] = 0
			if self.steadyMug[n] and self.driver and self.driver ~= m.user then
				duo(self, "steady_pour")
				self.lead = math.min(self.tune.LEAD_MOST, self.lead + 1)
			end
			self.steadyMug[n] = false
			tell(self, "mug", { n = n, full = 0 })
			carry(self, m, "cocoa")
		elseif not self.filling[n] then
			if self.cups < 1 then
				return no()
			end
			self.cups -= 1
			self.filling[n] = true
			self.steadyMug[n] = false
			tell(self, "mug", { n = n, full = 0.02, by = m.user })
			charges(self)
		end
	elseif kind == "window" and n and self.windows[n] then
		if not near(self, m, bus.WINDOWS[n].at.Position, 4) then
			return no()
		end
		local d = self.danger
		if not self.windows[n].open and Trip.under(self) then
			return no() -- nobody opens a window under water
		end
		if self.windows[n].open then
			m.did = self.t
			if not self.windows[n].air then
				credit(self, m.user, "fixer", 0.5, "window") -- not for one that a player has opened
			end
			window(self, n, false, nil, m.user)
			stormJob(self)
		elseif d and d.id == "tapper" and d.n == n then
			window(self, n, true, nil, m.user)
		elseif self.phase ~= "caught" and not self.waving then
			m.did = self.t
			window(self, n, true, nil, m.user)
			self.windows[n].air = self.t
			for _, r in list(self) do
				-- behind a shut curtain comes no air
				if r.want == "hot" and bus.SEATS[r.seat].row == bus.WINDOWS[n].row and not self.windows[n].curtain then
					credit(self, m.user, "fixer", 1, "window")
					Trip.cooled(self, r)
				end
			end
		end
	elseif kind == "curtain" and n and self.windows[n] then
		if not near(self, m, bus.WINDOWS[n].at.Position, 4) then
			return no()
		end
		if self.danger and self.danger.n == n then
			self.danger.by = m.user
			credit(self, m.user, "fixer", 1, "curtain")
		end
		local to = not self.windows[n].curtain
		window(self, n, nil, to, m.user)
		pieces(self, "curtained", m)
		if self.parts.curtains then
			-- the good ones run along the whole side
			for i, w in bus.WINDOWS do
				if i ~= n and w.side == bus.WINDOWS[n].side then
					window(self, i, nil, to)
				end
			end
		end
	elseif kind == "switch" then
		if near(self, m, bus.LIGHT_SWITCH.Position, 5) then
			self.lit = not self.lit
			self.litAt = if self.lit then nil else self.t + self.tune.LIGHT_BACK
			tell(self, "light", { on = self.lit })
			local fish = self.danger
			if fish and fish.id == "lanternfish" and not self.lit then
				fish.by, m.did = m.user, self.t
				credit(self, m.user, "fixer", 1, "lights")
			end
		end
	elseif kind == "bell" then
		if (self.small.bell or 0) > 0 and near(self, m, bus.DRIVER.Position, 7) then
			self.small.bell -= 1
			for _, r in self.riders do
				if r.want == "asleep" then
					want(self, r, nil)
				end
			end
		end
	elseif kind == "horn" then
		-- whoever is at the wheel, or beside it while nobody drives. It is only a horn: it hurries nobody but a friend outside
		local mayHonk = self.driver == m.user
			or self.driver == nil and m.inside and near(self, m, bus.DRIVER.Position, self.tune.HORN_REACH)
		if not mayHonk or (self.hornTold or -9) > self.t - self.tune.HORN_AGAIN then
			return
		end
		self.hornTold = self.t
		pieces(self, "honked", m)
		local seconds = if self.parts.horns then 1.5 else self.tune.HORN
		if
			(self.phase == "stop" or self.phase == "trouble" or self.phase == "workshop" and not self.finished)
			and self.driver == m.user
			and not allInside(self)
			and not self.hornAt
			and not self.ropeAt
		then
			self.hornAt = self.t + seconds
			tell(self, "horn", { seconds = seconds, by = m.user })
		else
			tell(self, "horn", { seconds = 0, by = m.user })
		end
	elseif kind == "free" then
		local o = n and self.members[n]
		if o and o.at and near(self, m, o.at, 6) and o.sticky > self.t then
			o.sticky = 0
			tell(self, "wrong", { by = o.user, sticky = 0 })
		end
	end
end

-- a place on the way from corner a to corner b, k = 0 to 1
local function along(way: { V }, a: number, b: number, k: number): V
	local by = if b >= a then 1 else -1
	local all = 0
	for i = a, b - by, by do
		all += flat(way[i], way[i + by])
	end
	local left = all * math.clamp(k, 0, 1)
	for i = a, b - by, by do
		local far = flat(way[i], way[i + by])
		if left <= far then
			return way[i] + (way[i + by] - way[i]) * (left / math.max(far, 1e-3))
		end
		left -= far
	end
	return way[b]
end
for name, f in
	{
		tell = tell,
		duo = duo,
		say = say,
		line = line,
		near = near,
		flat = flat,
		along = along,
		list = list,
		credit = credit,
		braver = braver,
		scare = scare,
		want = function(self: Trip, r: R, what: string?, with: R?, gave: boolean?)
			if what ~= "scared" or not pieces(self, "hugs", r) then
				want(self, r, what, with, gave)
			end
		end,
		stormJob = stormJob,
		carry = carry,
		drop = drop,
		release = release,
		out = out,
		board = board,
		light = light,
		window = window,
		spill = spill,
		rackTold = rackTold,
		seatAt = seatAt,
		setLead = setLead,
		setDoor = setDoor,
		phase = phase,
		rope = rope,
		photo = photo,
		counts = counts,
		chase = chase,
		cared = function(self: Trip, r: R)
			pieces(self, "cared", r)
		end,
		getsOff = getsOff,
		legStart = legStart,
		allInside = allInside,
		openSeats = openSeats,
		actor = actor,
		promised = promised,
		clocksFull = clocksFull,
		lies = lies,
		byId = byId,
		dangerEnd = dangerEnd,
		length = Trip.length,
		pull = Trip.pull,
		openJobs = Trip.openJobs,
		active = Trip.active,
		stand = stand,
		-- a place inside the bus: x to the right, z to the back
		vec = function(self: Trip, x: number, z: number): V
			return self.right * x + self.behind * z
		end,
		sly = Trip.sly,
		sister = sisterOf,
		cooled = Trip.cooled,
		copyNow = Trip.copyNow,
		wheel = Trip.wheel,
		pieces = pieces,
	} :: { [string]: any }
do
	H[name] = f
end

-- what the driver reaches without getting up
local AT_WHEEL: { [string]: boolean } =
	{ horn = true, bell = true, row = true, shut = true, red = true, lock = true, lean = true }
local function obey(self: Trip, user: number, topic: any, a: any, b: any)
	local m = self.members[user]
	if not m or m.late or type(topic) ~= "string" then
		return
	end
	m.last = self.t
	local myself = m.curled and topic == "hold" and a == "up:" .. user
	if (m.curled or ((self :: any).boxAt and (self :: any).boxAt[user])) and topic ~= "point" and not myself then
		return -- a ball can only roll and point
	end
	if topic == "wheel" then
		if a == true then
			local d = self.driver
			if d == user or m.item == "alien" or m.item == "kid" then
				return
			end
			if not near(self, m, self.bus.DRIVER.Position, 7) then
				tell(self, "no", { job = "wheel" }, user)
				return
			end
			if
				pieces(self, "wheeled")
				or (d and not Trip.lazy(self))
				or (self.t < (m.barred or 0) and #self.order > 1 and counts(self))
			then
				tell(self, "no", { job = "wheel" }, user)
				return
			end
			if d then
				self.members[d].barred = self.t + self.tune.BARRED
			end
			if self.phase == "over" or (self.phase == "stop" and self.ropeAt) then
				return
			end
			drop(self, m)
			Trip.wheel(self, user)
		elseif self.driver == user then
			Trip.wheel(self, nil)
		end
	elseif topic == "use" and type(a) == "string" and #a < 32 then
		local mine = AT_WHEEL[(split(a))] or split(a) == "story"
		if self.phase ~= "over" and (self.driver ~= user or mine) then
			use(self, m, a)
		end
	elseif topic == "hold" and type(a) == "string" and #a < 32 then
		-- Two friends can each hold a mug. Drinking one never advances the other.
		if split(a) == "drink" and a ~= "drink" then
			return
		end
		local key = if a == "drink" then user else a
		local h = self.holds[key]
		if b == true then
			local seconds, at, range = holdOf(self, m, a)
			if
				m.item == "kid" and not pieces(self, "nudges", m, a)
				or self.driver == user and a ~= "lever" and a ~= "sing" and split(a) ~= "fakes"
				or not at
				or seconds <= 0
				or not near(self, m, at, range)
				or self.t < m.sticky
			then
				tell(self, "no", { job = a }, user)
				return
			end
			release(self, user, key)
			if not h then
				h = { done = 0, by = {}, told = 0 }
				self.holds[key] = h
			end
			h.by[user] = true
		elseif h then
			h.by[user] = nil
			if next(h.by) == nil and a ~= "work:1" and a ~= "work:2" then
				self.holds[key] = nil
				tell(self, "work", { job = a, done = 0, by = if a == "drink" then { user } else {} })
			end
		end
	elseif topic == "point" and typeof(a) == typeof(self.bus.IN) then
		if self.t - (self.pointed[user] or -9) > 0.5 then
			self.pointed[user] = self.t
			if self.driver == user then
				self.eyeAt = self.t
			end
			tell(self, "point", { user = user, at = a })
		end
	elseif topic == "doubt" and type(a) == "number" and self.riders[a] then
		self.doubts[a] = if self.doubts[a] then nil :: any else user
		tell(self, "doubt", { id = a, by = user, on = self.doubts[a] ~= nil })
	end
end
-- Whoever asks for something always gets an answer. What was dropped without a word comes back as a quiet no: the player
-- hears nothing, but it stands in the log of every test, with the place where the server saw the feet
function Trip.act(self: Trip, user: number, topic: any, a: any, b: any)
	local said = #self.out
	obey(self, user, topic, a, b)
	local m = self.members[user]
	if not m or #self.out > said then
		return
	end
	local job: string
	if topic == "wheel" and a == true then
		job = "wheel"
	elseif (topic == "use" or topic == "hold" and b == true) and type(a) == "string" and #a < 32 then
		local h = self.holds[if a == "drink" then user else a]
		if topic == "hold" and h and h.by[user] then
			return -- it has begun
		end
		job = a
	else
		return
	end
	tell(self, "no", { job = job, quiet = true, feet = tostring(m.at) }, user)
end

-- ---------------------------------------------------------------- the clock
function Trip.step(self: Trip, dt: number): { Event }
	self.t += dt
	for _, u in self.order do
		local m = self.members[u]
		if m.late and self.t > m.late then
			m.late = nil
			m.inside, m.at = true, self.bus.BACK_LOCK.Position
			tell(self, "rope", { user = u, how = "back" })
		end
	end
	local p = self.phase
	if p == "workshop" then
		if not self.finished then
			holds(self, dt) -- the bus is cleaned here
		end
		workshopStep(self)
	elseif p ~= "over" and #self.order > 0 then
		holds(self, dt)
		if self.phase == "road" then
			roadStep(self, dt)
		elseif self.phase == "stop" then
			stopStep(self)
		elseif self.phase == "trouble" then
			troubleStep(self)
		elseif self.phase == "caught" then
			self.speed += (34 - self.speed) * math.min(1, dt)
			stormStep(self)
		end
		-- nobody is left on the road, however they got there
		if (self.phase == "road" or self.phase == "caught") and self.t > (self.lookAt or 0) then
			self.lookAt = self.t + 1
			rope(self)
		end
		if self.phase == "stop" or self.phase == "trouble" then
			local gas = self.work ~= nil and self.work.id == "petrol"
			self.lead += self.tune.STAND[math.min(Trip.active(self), 4)] * dt * (if gas then self.tune.GAS_STAND else 1)
		end
		if counts(self) then
			pieces(self, "step", dt)
			pieces(self, "late", dt)
			aliens(self)
			wishes(self, dt)
			drying(self, dt)
			courage(self, dt)
			-- Hull leaks (Trip 3 river, Trip 6+ boat, Trip 11+ under water), throttled by Job Director
			if
				(self.mode == "boat" or self.mode == "dive")
				and self.phase == "road"
				and not self.danger
				and not self.waving
				and not self.hushed
				and not self.settles
			then
				local openNow, peopleNow = Trip.openJobs(self), Trip.active(self)
				local maxLeaks = if peopleNow >= 3 then 2 else 1
				local leakCeil = peopleNow + 1
				if openNow < peopleNow then
					self.leakAt = math.min(self.leakAt - dt, self.t + 1.8)
				end
				if self.t > self.leakAt and #self.leaks < maxLeaks and openNow < leakCeil then
					self.leakAt = self.t + self.tune.LEAK_EVERY[math.min(peopleNow, 4)] * (0.8 + self.rng:next() * 0.4)
					local pool = {}
					for i = 1, #self.bus.LEAKS do
						if not table.find(self.leaks, i) then
							table.insert(pool, i)
						end
					end
					if #pool > 0 then
						local n = self.rng:pick(pool)
						table.insert(self.leaks, n)
						self.leakSince[n] = self.t
						tell(self, "leak", { n = n, open = true })
					end
				end
				for _, n in self.leaks do
					if self.leakSince[n] and self.t - self.leakSince[n] > self.tune.LEAK_SPILL then
						self.leakSince[n] = self.t + 10
						local at = self.bus.LEAKS[n]
						spill(self, at + self.right * (if at.X < 0 then 3 else -3))
					end
				end
			end
			-- Storm gusts / cabin chores so non-driver never waits >8s on any road leg (Rule 2)
			local openRoad, peopleRoad = Trip.openJobs(self), Trip.active(self)
			if
				self.phase == "road"
				and peopleRoad >= 2
				and openRoad < peopleRoad
				and not (self.hushed or self.settles)
			then
				local lowSince = self.lowJobAt or self.t
				self.lowJobAt = lowSince
				local grace = if next(self.riders) == nil then 0.5 else 2.2
				if
					not self.waving
					and self.t - lowSince >= grace
					and self.t > self.emptyChoreAt
					and (Trip.length(self) - self.dist) / math.max(self.speed, 25) > 1.8
				then
					self.emptyChoreAt = self.t + 2.4
					self.lowJobAt = nil
					self.chores = self.rng:int(1, 2)
					chore(self, self.rng:int(1, 5), self.rng:chance(0.5))
				end
			else
				self.lowJobAt = nil
			end
			-- the machine: pours faster when driver holds the wheel steady on the road (Steady Wheel, Hot Pour)
			local dMem = self.driver and self.members[self.driver]
			local steadyDrive = self.phase == "road" and self.speed > 20 and dMem ~= nil and math.abs(dMem.steer) < 0.35
			local fillTime = if self.parts.cocoa2
				then (if steadyDrive then 1.1 else 1.5)
				else (if steadyDrive then self.tune.STEADY_POUR else 3)
			for i = 1, 2 do
				if self.filling[i] and self.mugs[i] < 1 then
					if steadyDrive then
						self.steadyMug[i] = true
					end
					self.mugs[i] = math.min(1, self.mugs[i] + dt / fillTime)
					if self.mugs[i] >= 1 then
						self.filling[i] = false
					end
					if self.t > (self.mugTold or 0) or self.mugs[i] >= 1 then
						self.mugTold = self.t + 0.25
						tell(self, "mug", { n = i, full = self.mugs[i] })
					end
				end
			end
		end
		tools(self, dt)
		if self.phase == "road" or self.phase == "stop" or self.phase == "trouble" then
			-- the storm comes on by itself, for as many as really play
			local people = Trip.active(self)
			self.lead += self.tune.pace(self.plan.trip, people, math.max(0, #self.order - people)) * dt
			-- a calm while: nobody gave up, nothing went wrong
			if self.t - self.calm > self.tune.CALM then
				self.calm = self.t
				for _, m in self.members do
					if m.inside then
						braver(self, m, self.tune.CALM_COURAGE, "calm")
					end
				end
			end
			if self.lead < 15 and not self.low and not self.hushed then
				self.low = true
				say(self, line(self, "rad_low", 4), "radio")
			elseif self.lead > 25 then
				self.low = false
			end
			if self.lead <= 0 then
				catch(self)
			end
		end
		if self.t > self.moodAt then
			self.moodAt = self.t + 2
			local moods = {}
			for id, r in self.riders do
				local row = self.bus.SEATS[r.seat].row
				local cold = false
				for _, w in { self.windows[row], self.windows[row + 5] } do
					cold = cold or (w.open and self.t - (w.air or -math.huge) > self.tune.AIR)
				end
				if cold then
					r.mood = math.max(0, r.mood - 0.02)
				end
				moods[tostring(id)] = math.floor(r.mood * 100) / 100
			end
			tell(self, "moods", moods)
		end
	end
	local events = self.out
	self.out = {}
	return events
end

function Trip.drive(self: Trip): any
	return {
		leg = self.leg,
		dist = self.dist,
		speed = self.speed,
		x = self.x,
		lead = self.lead,
		relieve = if Trip.lazy(self) then self.driver else nil,
	}
end

function Trip.state(self: Trip): any
	local riders, home = {}, {}
	for _, r in list(self) do
		table.insert(riders, {
			rider = r.rider,
			seat = r.seat,
			mood = r.mood,
			want = r.want,
			with = r.with,
			blanket = r.blanket,
			helped = r.helped,
			helps = r.helps,
			up = r.up,
			arms = r.arms,
			woke = r.woke,
			bag = r.bag,
			water = r.water,
			bowl = r.bowl,
			walkie = r.walkie,
		})
	end
	for _, h in self.home do
		table.insert(home, h.id)
	end
	local d = self.danger
	local exposed = {}
	for _, a in self.aliens do
		if
			(a.mode == "own" and a.known)
			or a.mode == "pant"
			or a.mode == "hop"
			or a.mode == "tired"
			or a.mode == "held"
		then
			table.insert(exposed, { id = a.id, at = a.at, by = a.by })
		end
	end
	local extCharge: { [string]: number } = {}
	for id, k in self.charge do
		extCharge[tostring(id)] = math.floor(k * 100 + 0.5)
	end
	local state = {
		phase = self.phase,
		since = self.since,
		leg = if self.finished then 0 else self.leg,
		dist = self.dist,
		mode = self.mode,
		water = self.water,
		lead = self.lead,
		lamps = table.clone(self.lamps),
		fuel = 100,
		lit = self.lit,
		door = self.door,
		windows = self.windows,
		riders = riders,
		things = self.things,
		mugs = self.mugs,
		charge = { cups = math.floor(self.cups), most = Trip.cupsMost(self), ext = extCharge },
		mess = self.mess,
		rack = rackState(self),
		leaveAt = if self.phase == "workshop" and not self.finished then self.leaveAt else nil,
		leaks = table.clone(self.leaks),
		boxed = self.boxed,
		boxOpen = self.boxOpen,
		exposed = exposed,
		spots = if self.phase == "stop" then cardSpots(self) else {},
		waiting = if self.phase == "stop" then self.queue else {},
		waving = self.waving == true,
		caught = if self.phase == "caught"
			then { on = true, left = self.till - self.t, need = self.need, done = self.done }
			else nil,
		cards = self.cards,
		home = home,
		crew = Trip.crewList(self),
		driver = self.driver,
		relieve = if Trip.lazy(self) then self.driver else nil,
		parts = self.parts,
		missing = self.missing,
		paint = self.paint,
		small = self.small,
		work = self.work,
		danger = d and {
			id = d.id,
			step = d.step,
			at = d.since,
			position = d.at,
			n = d.n,
			dist = d.dist,
			kind = d.kind,
			kid = d.kid,
			warn = d.warn,
		},
		coins = 0,
		reached = self.reached,
	}
	pieces(self, "state", state)
	return state
end

-- only for the tester panel
-- the tester panel, in a file of its own: this one is as long as the type checker can take
for name, f in
	{
		neighbour = neighbour,
		seatOf = seatOf,
		together = together,
		dangerStart = dangerStart,
		hardStop = hardStop,
		SISTER = SISTER,
	} :: { [string]: any }
do
	H[name] = f
end
Trip.test = Buttons(Trip, H)

-- for the tests: each piece by its name
Trip.PIECES = {} :: { [string]: any }
for _, p in PIECES do
	Trip.PIECES[p.id] = p.piece
end

return Trip
