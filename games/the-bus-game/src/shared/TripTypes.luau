--!strict
--[[ TripTypes: the shape of everything the seven parts hand to each other. docs/contract.md says what it means and when it is
sent. Types only: this file does nothing. Whoever needs another field asks for it in the report, nobody adds one alone. ]]
local BusPlan = require(script.Parent.BusPlan)

export type Water = BusPlan.Water
-- ids: kid "kid_09", home "fam_01" or "lantern", place "plc_05" (Town.luau). Lines "k_cld_03" (docs/copy.md)
-- Animal "bear" "goose" "toad" "badger" "goat"; stripe 1 to 6
export type Mode = "wheels" | "boat" | "dive" | "air"
export type TroubleId = "tree" | "mud" | "tyre" | "geese" | "hole" | "steam" | "door" | "headlamps"
export type DangerId =
	"hitchhiker"
	| "tapper"
	| "fire"
	| "substitute"
	| "otherbus"
	| "falsestation"
	| "boots"
	| "lanternfish"
	| "arms"
	| "eye"
	| "light"
export type Want =
	"cold"
	| "hot"
	| "thirsty"
	| "scared"
	| "fight"
	| "asleep"
	| "frozen"
	| "sick"
	| "dry"
	| "toilet"
	| "aloft"
	| "shelf" -- put my big thing up, please (Sim/Shelf)
	| "mine" -- that thing is mine
export type Item =
	"blanket"
	| "wet" -- a damp blanket on its way to the rack
	| "cocoa"
	| "water" -- the jug for the bowls of the fish
	| "candy"
	| "medicine" -- a bottle and a spoon, for a kid that is sick
	| "mop"
	| "extinguisher"
	| "broom"
	| "rag" -- the cloth for sticky seats
	| "bread"
	| "plank"
	| "cork"
	| "alien"
	| "kid" -- by the paw
	| "part"
	| "nozzle"
	| "can"
	| "bag" -- a school bag from the wrong lap (Sim/Twist)
	| "own_kite" -- something that belongs to a kid (Sim/Shelf)
	| "own_ring"
	| "own_pack"
	| "own_teddy"
	| "own_satchel"
export type ThingKind = "extinguisher" | "bag" | "lunchbox" | "umbrella" | "bell"
-- what the kid in the costume may put into its bag. Never the last thing a rule needs
export type Loot = "lamp" | "extinguisher" | "mug" | "blankets" | "can" | "thermos" | "bread" | "bell" | "spare"
export type Costume = "ghost" | "pumpkin" | "robot" | "bus"

-- ---------------------------------------------------------------- the plan of one trip. Made by Sim/Plan from a seed
-- A kid as everybody sees it. An alien in disguise is exactly the same record, and nothing in it says so
export type Rider = {
	id: number, -- unique in this trip, also for aliens
	kid: string, -- whose name it has. A copy has the name of the kid it copies
	kind: string,
	look: number, -- seed of its clothes and patches. The same number gives the same figure
	home: string,
	costume: Costume?, -- a real kid in a costume. Whether it takes something is only in Secret
}
export type Card = {
	id: number, -- the rider who shows it
	kid: string, -- the kid on the photo. Name, kind, home, colour and number follow from Town
	line: string?, -- a_crd_02: this field of the card is nonsense. Only on fake ones
	home: string?, -- it lives with friends: their house, not the one of its own family
	alive: number?, -- the photo waves once every so many seconds. nil on honest cards
	number: number?, -- this number stands on it instead of the one of the house. Only on fake ones (Sim/Papers)
}
-- card: for the kids of a storm wave the clients get none before somebody looks at it (Papers.public)
export type Waiting = { rider: Rider, card: Card }
export type Stop = {
	kind: "shelter" | "school" | "home" | "rescue" | "lantern" | "workshop" | "petrol" | "wreck",
	place: string, -- "plc_05"
	home: string?, -- "fam_01", for kind "home"
	seed: number,
	level: Water, -- how deep the town is here: BusPlan.SINK, BusPlan.WATER_Y
	seconds: number, -- the bus leaves by itself after this long
	waiting: { Waiting }, -- who wants to get on, in this order
	card: string?, -- kind "rescue": the bus only stops if this kid's card is on board. Otherwise it waves and is gone
}
export type Bump = { at: number, x: number } -- at 0 to 1 of the leg, x -1 to 1 in the lane, 1.6 studs wide each way
export type Wave = { from: number, to: number, kids: { { at: number, wait: Waiting } } } -- all three as 0 to 1 of the leg
export type Leg = {
	land: string, -- a landscape of Road, see docs/worlds.md: "HILL" "LOW" "RIVER", "SKY", later "LAKE" "WOOD" "DEEP"
	seed: number,
	seconds: number, -- at full speed. Its length is seconds * BusPlan.DRIVE
	water: Water,
	change: { at: number, to: Water }?, -- at 0 to 1 of the leg the lever has to be pulled. Too late: it happens by itself, 5 s later
	turn: { at: number, to: Water }?, -- a second change on the same leg, only from trip 11 on
	bumps: { Bump },
	trouble: { id: TroubleId, at: number, seed: number }?,
	danger: { id: DangerId, at: number, seed: number, kid: string? }?,
	wave: Wave?,
	bridge: boolean?, -- ends in the covered bridge
	exit: { at: number, stop: Stop }?, -- a petrol station at 0 to 1 of the leg. Only who steers right gets there; the leg goes on after it
	stop: Stop, -- where it leads
}
export type Plan = {
	town: { sill: number, lamp: boolean?, away: string? }?, -- what the stories have changed in it (Sim/Stories)
	seed: number,
	trip: number, -- 1, 2, 3 ...
	players: number,
	flood: number, -- 0 to 1: how far the water has come within this stage. For puddles, lines on walls, what still sticks out
	twists: { string }?, -- what is different today, one or two of Sim/Twists. nil before trip 21
	all: string?, -- every kid is of this kind today
	road: "easy" | "pay",
	legs: { Leg }, -- legs[1] leaves the workshop, the last one comes back to it
}
-- Only on the server and in tests. Never sent
export type Alien = {
	rider: number, -- its id
	leg: number, -- gets on at the stop of this leg, or in its wave
	real: string?, -- the kid whose card it has: that one waits at the stop of kind "rescue"
	turns: { "copy" | "thing" }, -- what it becomes, in this order, each time it is startled
	fault: ("photo" | "colour" | "number")?, -- what is wrong with its card beside what the first stages have (Sim/Papers)
}
export type Thief = { rider: number, leg: number, what: Loot?, n: number? } -- on this leg it takes it. what = nil: an honest one, only sweets
export type Secret = { aliens: { Alien }, thief: Thief? }

-- ---------------------------------------------------------------- how things stand. Sent whole to whoever comes in
export type Seated = {
	rider: Rider,
	seat: number, -- BusPlan.SEATS
	mood: number, -- 0 to 1
	want: Want?,
	with: number?, -- the other one in a fight
	blanket: boolean?,
	cap: boolean?, -- wears the cap it got (later)
	bag: Loot?, -- what bulges in the bag of the kid in the costume. Everybody may see it
	helped: boolean?, -- has got somebody up in this trip
	up: boolean?, -- this is its stop: it gets off here. With want "asleep" somebody has to wake it
	woke: boolean?, -- was woken at its stop: sleepy, cross, gets off only on somebody's hand
	arms: number?, -- holds the hand of this user
	friend: number?, -- and this user has its other paw
	side: string?, -- "left": the second kid of whoever leads it, on the left
	frozen: number?, -- stiff with cold: seconds left on its clock
	thaw: number?, -- 0 to 1: how far it is warm again
	iced: boolean?, -- too late: a block of ice
	water: number?, -- fish: 3 = the bowl is full, 2 = half, 1 = the last inch
	bowl: boolean?, -- no fish, but at home under water: wears its bowl of air (Town.airy)
	walkie: ("carry" | "hands" | "ear")?, -- how it holds the toy walkie-talkie (Folk/Walkie)
	sneezes: boolean?, -- too late: it sneezes until it gets off
}
-- What belongs to a kid, or a tool that is parked on a shelf. where: "seat" (n = seat), "lap" (n = rider), "shelf" (n = shelf),
-- "floor" (at) or "paw" (by = user). kept = it was forgotten; shaky = it falls down in a moment
export type Own = {
	id: number,
	what: string, -- "kite" "ring" "pack" "teddy" "satchel" "blanket" "extinguisher"
	home: string?,
	kid: string?,
	big: boolean?,
	where: string,
	n: number?,
	at: Vector3?,
	by: number?,
	owner: number?, -- the rider who misses it or has it
	kept: boolean?,
	tool: boolean?,
	ext: number?, -- which extinguisher
	shaky: boolean?,
}
export type Thing = { id: number, kind: ThingKind, spot: number, at: Vector3? } -- BusPlan.THINGS. Honest and false ones look the same here
export type Member = {
	user: number,
	animal: string,
	stripe: number,
	item: Item?,
	inside: boolean,
	active: boolean,
	courage: number, -- 0 to 100. Five buttons on the coat, 20 each
	top: number, -- it cannot get higher than this until the workshop: 100, 80, 60, 40
	badge: number?, -- so many badges are sewn on its sleeves (Sim/Hand), 0 to 4
	hat: boolean?, -- was in the Lost and Found box: wears a hat from there until the workshop
	curled: boolean, -- at 0: a ball on the floor, until a friend or a kid opens the hood
}
export type Phase = "workshop" | "road" | "trouble" | "stop" | "caught" | "over"
export type State = {
	phase: Phase,
	since: number, -- server time (workspace:GetServerTimeNow()) when this phase began
	leg: number, -- which leg is driven, or whose stop we stand at. 0 in the workshop before leaving
	dist: number, -- studs driven in this leg
	mode: Mode,
	water: Water, -- how deep the town stands now
	lead: number, -- seconds ahead of the storm
	lamps: { boolean }, -- ten. Light, not lives
	fuel: number, -- 0 to 100
	lit: boolean, -- the light switch
	door: boolean,
	windows: { { open: boolean, curtain: boolean } }, -- ten
	riders: { Seated },
	things: { Thing },
	mugs: { number }, -- 0 empty to 1 full, two (four with "cocoa2")
	-- what lies about until somebody cleans it (Sim/Mess). seat = on this seat, old = from an earlier trip
	mess: { { id: number, at: Vector3, what: string, seat: number?, old: boolean? } },
	leaks: { number }, -- open ones, places in BusPlan.LEAKS
	boxed: number, -- aliens in the Lost and Found box
	cards: { string }, -- kids whose card the crew holds
	home: { number }, -- ids of kids who are home already
	crew: { Member },
	driver: number?,
	shelf: { list: { Own }, stands: { number } }?, -- stands = kids who wait beside a place that is blocked
	checks: { { id: number, by: number, card: Card } }?, -- who looks at whose card just now
	missing: { { what: Loot, n: number?, id: number? } }, -- not in its place. id = still in the bag of this kid, nil = gone until the run ends
	-- the blankets: how many are dry on the pile, how dry each one on the rack is (0 to 1), where the damp ones lie (BusPlan.damp),
	-- pushed out of the mirror. nil = as many as you like
	rack: { dry: number, hang: { number }, damp: { number }, aside: boolean }?,
	parts: { [string]: boolean }, -- what the bus has now, from everybody on board
	paint: string,
	small: { [string]: number }, -- what is left of the small shelf
	work: { id: TroubleId, done: number }?,
	wreck: { step: string, done: { number }, box: number }?, -- trip 20: the broken bus of the fakes
	blimp: { heat: number, hole: boolean, heavy: number }?, -- in the air: its fire 0 to 1, an open seam, sacks still to throw
	sacks: number?, -- of sand, on the roof rack
	danger: { id: DangerId, at: number }?, -- at = server time when its sign began
	-- the control panel (Sim/Panel): which rows are heated, does the motor run or rest, is the fuse out, lamps there are and
	-- lamps in use, and which switches exist on this trip
	panel: {
		rows: { boolean },
		motor: boolean,
		rest: boolean,
		out: boolean,
		power: number,
		used: number,
		heat: boolean,
		windows: boolean,
		red: boolean,
		lock: boolean,
	}?,
	silly: { what: string, seconds: number }?, -- what the red button is doing
	lock: { seconds: number, by: number }?, -- the wheel is locked for so long
	loose: { { id: number, what: string, owner: number, at: Vector3 } }?, -- rolled into the aisle
	rover: { id: number, step: string, at: Vector3 }?, -- the kid that wants to press the red button
	coins: number, -- mine
	reached: number, -- the furthest stage somebody on board may start at: 1, 6, 11 ...
}

-- ---------------------------------------------------------------- what the plain client glue gives every part
export type Usable = { on: (boolean) -> (), move: (Vector3) -> (), remove: () -> () }
export type Kit = {
	parent: Instance, -- put your things in here. Anchored, no collision, no touch, no query
	me: Player,
	now: () -> number, -- server time
	state: () -> State, -- the newest one. Read only
	plan: () -> Plan?,
	ask: (topic: string, a: any?, b: any?) -> (),
	-- something you can do with E, X or a tap. job = its name in the list of jobs in contract.md
	use: (job: string, at: Vector3 | () -> Vector3?, o: { range: number?, icon: string?, rim: Instance? }?) -> Usable,
	sound: (name: string, at: Vector3?, volume: number?) -> (), -- does nothing while nobody has recorded it
	moment: (name: string, data: any?) -> number, -- a big change. Gives back how many seconds the camera is busy; 0 = no scene yet
	say: (line: string, by: any?, words: { [string]: string }?) -> (), -- by = a figure, a CFrame, or "radio"
	folk: any, -- Folk, the real one or the stand-in
	things: (what: string) -> Model, -- something you can hold or that stands around, its foot at the pivot
}

return {}
