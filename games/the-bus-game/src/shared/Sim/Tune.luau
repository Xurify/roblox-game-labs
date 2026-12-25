--!strict
--[[ Tune: every number of the rules that is a matter of balance. scripts/fair.py plays hundreds of runs with them and prints the
table of docs/design.md. Changed one? Run it again and write the new value into docs/contract.md. ]]
local Tune = {}

-- ---------------------------------------------------------------- lead: seconds ahead of the storm
Tune.LEAD = 75 -- a run begins with it
Tune.LEAD_MOST = 120
Tune.GAIN = 0.35 -- a second at full speed
-- how fast the storm itself comes, a second, whatever the bus does. A stage begins gently and ends in the big storm; the
-- second one has more to do in it, so its numbers are smaller. From trip 11 on the second list again, a little faster each time
Tune.PACE = { -0.06, -0.1, -0.3, -0.42, -0.38, -0.27, -0.23, -0.24, -0.23, -0.24 }
-- what makes 1, 2, 3 and 4 players equal, a row for each stage of five trips, the last one for all that follow
Tune.PACE_CREW = {
	{ 0.72, 1.05, 1.23, 1.3 },
	{ 0.64, 1.19, 1.5, 1.74 },
	{ 0.48, 1.1, 1.4, 1.6 },
	{ 0.44, 0.83, 1.05, 1.1 },
	{ 0.35, 1, 1.33, 1.5 },
}
Tune.PACE_MORE = 0.01 -- with every stage after the second ...
Tune.PACE_MOST = 0.06 -- ... up to this. Then a careful pair still has a chance
-- From trip 21 on, after every big trip one thing gets harder, so that a crew can tell what it is: less time, two things at once, more
-- to see through. After the last step nothing more comes (docs/decisions-endless.md, measured with scripts/endless)
Tune.LATE = {
	{ from = 26, kind = "time", line = "rad_step_time", set = { PACE_LATE = -0.05, STORM_LATE = 0.3 } },
	{ from = 31, kind = "both", line = "rad_step_both", set = { CLASH = 1 } }, -- and two twists on a trip
	{ from = 36, kind = "time", line = "rad_step_time", set = { PACE_LATE = -0.1, STORM_LATE = 0.55 } },
	{ from = 41, kind = "see", line = "rad_step_see", set = { CLEVER = 0.7, BOLD_EVERY = 9, MISCHIEF = 20 } },
	{ from = 46, kind = "time", line = "rad_step_time", set = { PACE_LATE = -0.13, STORM_LATE = 0.8 } },
	{ from = 51, kind = "both", line = "rad_step_both", set = { FROZEN = 1 } }, -- a kid stiff with cold in every storm
	{ from = 56, kind = "time", line = "rad_step_time", set = { PACE_LATE = -0.15, STORM_LATE = 1 } },
} :: { { from: number, kind: string, line: string, set: { [string]: number } } }
Tune.LATE_CREW = { 0.85, 1.05, 1.2, 1.3 } -- of PACE_LATE, for 1 to 4 players
Tune.STORM_CREW = { 0.45, 0.5, 0.53, 0.56 } -- of STORM_LATE: so much more to do in the storm minute
Tune.CHECK_PACE = -0.1 -- on the trip of the inspection: nothing lies on the road, so the storm is closer behind
Tune.PACE_LAST = -0.15 -- PACE_LATE of the last step
Tune.WAY_LATE = { ["air+dive"] = 0.05 } :: { [string]: number } -- added to it, in full on the last step: by far the hardest pair
Tune.QUIET_PACE = 0.5 -- the storm on a quiet trip after trip 20
Tune.NINE_LEAD, Tune.NINE_PAY = 3, 12 -- for each kid of bus nine, instead of RESCUE and PAY.rescue for the only one
Tune.CARRIED = 0.94 -- so much of it for each one on board who does nothing useful: nobody can ruin a trip for the others
function Tune.pace(trip: number, players: number, carried: number): number
	local late = math.max(0, (trip - 6) // 5)
	local base = Tune.PACE[if trip <= 10 then trip else (trip - 6) % 5 + 6]
	local row = Tune.PACE_CREW[math.min((trip - 1) // 5 + 1, #Tune.PACE_CREW)]
	return base * row[math.clamp(players, 1, 4)] * Tune.CARRIED ^ carried
		- math.min(Tune.PACE_MOST, late * Tune.PACE_MORE)
end
Tune.SLOW = -0.6 -- a second with the pedal held
Tune.SLOW_FREE = 4 -- so many seconds of pedal in one leg cost nothing (stones, kerbs)
Tune.PARKED = -0.15 -- a second while nobody is at the wheel
Tune.STAND = { -0.35, -0.6, -0.6, -0.6 } -- a second at a stop or a trouble, for 1 to 4 players: alone everything takes longer
Tune.BUMP = -1
Tune.KID = 2
Tune.RESCUE = 8
Tune.BOX = 5
Tune.WRONG = -3 -- at most once in WRONG_EVERY seconds
Tune.WRONG_MOST = 2 -- ... and only the first two of each player in a trip. After that it costs only courage
Tune.WRONG_EVERY = 60
Tune.CLEAN = 0.5 -- a puddle mopped up
Tune.DINNER = -6 -- an alien sat down at somebody's table
Tune.FREE = 20 -- after breaking out of the storm
Tune.FREE_LAST = 50 -- on trip 20: the second bus takes its time, and a second storm would make that trip ten minutes long
Tune.FREE_LEARNS = 68 -- the same for a crew that learns, see JOBS_LEARNS

-- ---------------------------------------------------------------- courage, one for each player: 0 to 100 (docs/wear.md)
Tune.SCARE = { 25, 25, 25, 25 } -- a danger answered wrongly, for 1 to 4 players
Tune.SCARE_NEAR = 14 -- studs around it
Tune.SCARE_FAR = 20 -- everybody else inside
Tune.PRANK = 12 -- an alien on board does something, that near to you
Tune.MISSED_COURAGE = 8 -- a kid at the kerb in the storm that nobody caught
Tune.DARK = 2.5 -- a second in a dark row (restored close to wear.md's 2/s)
Tune.WRONG_COURAGE = 10 -- a wrong grab, for the grabber
Tune.SAD = 2 -- so many wishes given up ...
Tune.SAD_COURAGE = 20 -- ... cost everybody inside this much
Tune.CAUGHT_COURAGE = 2.4 -- a second inside the storm
Tune.FEAR = 3 -- a second beside a danger that is here and not answered yet
Tune.STRIKE = 10 -- lightning in the storm wave: everybody inside jumps, and a lamp goes out ...
Tune.STRIKE_FIRST = 8 -- the same on trips 1 and 2: whoever drives alone must not lose all five buttons in the first storm
Tune.STRIKE_EVERY = 20 -- ... every so many seconds
Tune.MUG = 30 -- drinking one yourself ...
Tune.DRINK = 2 -- ... takes so many seconds
Tune.COMFORT = 15 -- sat down beside a scared kid
Tune.CALM = 45 -- so many seconds in which nobody gave up ...
Tune.CALM_COURAGE = 10
Tune.BOX_COURAGE = 5
Tune.SONG = 20 -- everybody inside, once in a leg
Tune.SING = 4 -- seconds
-- curled up
Tune.GET_UP = 3 -- seconds at the hood
Tune.UP_FRIEND = 50
Tune.UP_KID = 40
Tune.KIDS_HELP = false -- only a friend gets you up (the owner, playtest 1)
Tune.ALONE_UP = 1 -- alone you can do it yourself, so often a trip
Tune.KID_AFTER = 8 -- nobody came: a happy kid climbs down
Tune.TOP_LESS = 20 -- each time one button stays dark until the workshop
Tune.TOP_LEAST = 40
Tune.ALL_DOWN = 3 -- everybody is a ball and nobody can help: so long until it is over
Tune.ROLL = 5 -- studs a second

-- ---------------------------------------------------------------- lamps are light
Tune.LAMPS_AT_ONCE = 2 -- never more than two ...
Tune.LAMPS_IN = 10 -- ... in ten seconds
Tune.RELIGHT = 20 -- by hand, once in so many seconds for the whole crew
Tune.LIGHT_BACK = 8 -- switched off: it goes on again by itself

-- ---------------------------------------------------------------- the storm has you
Tune.CAUGHT = 60
-- small jobs until the bus is out again: the first time in a run, the second, the third. From then on two more each time
Tune.JOBS = { { 10, 15, 19 }, { 20, 33, 39 }, { 31, 50, 62 }, { 45, 69, 85 } }
-- A crew that needed longer than LEARNS seconds for its first way out is still learning. On trips 1 to 5 the storm asks it for little
-- more than the first time. Whoever is quick notices nothing of this
Tune.LEARNS = 40
Tune.JOBS_LEARNS = { { 10, 13, 14 }, { 20, 24, 26 }, { 31, 38, 41 }, { 45, 52, 55 } }
function Tune.jobs(players: number, before: number, learns: boolean?): number
	local list = (if learns then Tune.JOBS_LEARNS else Tune.JOBS)[math.clamp(players, 1, 4)]
	return (list[before + 1] or list[3]) + 2 * math.max(0, before - 2)
end

-- ---------------------------------------------------------------- the first and the last road of a trip, without kids
Tune.CHORES = { 0, 2, 4, 6 } -- windows to shut and puddles to mop, for 1 to 4 players

-- ---------------------------------------------------------------- wishes
Tune.WANT = { 22, 4.6, 3.0, 2.2 } -- seconds between two, for 1 to 4 active players (throttled by Job Director)
Tune.WAVE_WANT = { 26, 11, 4, 2.4 } -- and in the storm wave, where one drives and one stands in the door
Tune.WAIT = 30 -- so long a kid waits
Tune.GIVE_UP = -0.3
Tune.CARE = 0.25
Tune.HAPPY = 0.6 -- from this mood on it pays more and is quiet
Tune.ASLEEP = 0.2 -- so many are asleep when their stop comes
Tune.ASLEEP_LAST = 0.14 -- ... and at Lantern House
Tune.ASLEEP_MOST = 2 -- never more at one stop: two sleepers, two helpers
Tune.CARRY_WALK = 12 -- studs a second with a kid by the paw. With a friend at the other paw: Tune.PAWS.WALK
Tune.SHORT = 15 -- a road shorter than this only leads to the next street: no petrol station, nothing breaks there
Tune.CARRY_TIME = 14 -- so many seconds longer the bus waits for each of them: nudge, take its hand, walk to the door
Tune.CARRY_COURAGE = 10 -- it held your ear all the way
Tune.FETCH = 16 -- nobody walked it out: so long after the stop Albert Doyle comes for it himself
Tune.SIT = 0.6 -- hold: sit down beside a scared kid, step between two who fight
Tune.WAKE = 1 -- hold: nudge a sleeper at its own stop
Tune.WOKEN = 0.1 -- it is a little cross about that, until it is at its door
-- a friend at the other paw, two kids at once, the packed bag (Sim/Paws)
Tune.PAWS = {
	WALK = 15, -- studs a second with a friend at the other paw. The crew walks 16
	REACH = 5, -- studs from whoever leads it to whoever wants the other paw
	FAR = 9, -- further apart than this the friend's paw slips out
	GAP = 0.3, -- seconds between two paws one player takes
	BRAVE = 5, -- for both, once for each kid ...
	BRAVE_AFTER = 8, -- ... after so many studs together
	SWING_FIRST = 3, -- studs together on the pavement: it is only 14 from the step to a door ...
	SWING = 14, -- ... and then again
	SWING_LONG = 1.1, -- seconds
	HOME_MOOD = 0.1, -- the one with the bag, walked back to its seat
}
-- each help works alone, both together are fast (Sim/Both)
Tune.BOTH = {
	HOSE = 2.2, -- seconds a friend at the hose would need. With SPRAY together about half
}

-- ---------------------------------------------------------------- the few blankets and the drying rack
Tune.DAMP_FROM = 3 -- trip. Before that the pile is always dry and never empty
Tune.BLANKETS = { 3, 4, 5, 6 } -- for 1 to 4 players at the start of a trip
Tune.DAMP = 25 -- seconds on a wet kid, then it kicks it off
Tune.DRY = 20 -- on the rack ...
Tune.DRY_FAN = 10 -- ... with the heater fan
Tune.RACK = 3 -- so many hang on it
Tune.RACK_BIG = 5
Tune.ASIDE = 10 -- pushed out of the mirror for so long

-- ---------------------------------------------------------------- aliens
Tune.CHANGE = 3 -- seconds from its own shape to the next
Tune.MISCHIEF_FIRST = 12
Tune.MISCHIEF = 25
Tune.QUIET = 15 -- none so long after a stop
Tune.EYE = 12
Tune.EYE_LONG = 2
Tune.STAYS = 8 -- the driver got up: it stays as it is
Tune.HOPS = 3
Tune.HOP = 0.6
Tune.PANT = 1.2
Tune.CORNER = 9 -- somebody on both sides within so many studs
Tune.WRIGGLE = 20 -- in your hands
Tune.STICKY = 3 -- a real kid was grabbed: both paws up for so long, "sorry"
Tune.SPIT = 4.5 -- slowed walking and goo on screen/coat after refusing a fake at the door
Tune.SPIT_WALK = 9 -- studs a second while wiping off fake goo
Tune.BOX_ESCAPE = 4.0 -- seconds the Lost & Found chest stays open before a boxed fake pops back out
Tune.TWINS = 8
Tune.TWINS_FROM = 4 -- trip

-- ---------------------------------------------------------------- harmless accidents between friends
Tune.PRANK_GAP = 10 -- never the same one twice within so many seconds
Tune.FOAM = 6 -- white for so long
Tune.IN_BOX = 2 -- then the lid opens
Tune.SAT = 1.1 -- on the floor

-- a kid who has had enough (docs/wear.md, part 5)
Tune.LEAVER_FROM = 2
Tune.STAY = 2 -- seconds you hold its paw
Tune.WALKER_AT = 0.4 -- of the next leg: there it trudges along the curb

-- the break at Lou's
Tune.PRAISE = 7 -- seconds until the shift report has said its word (and 0.7 for every photograph), then something moves
Tune.READY = 18 -- the kettle whistles: the bus is ready

-- Arthur Cole and Benno (docs/people.md)
Tune.BOSS_FROM = 5
Tune.BOSS_EVERY = 5
Tune.BOSS_TICK = 3 -- coins for a check. A cross costs nothing
Tune.BOSS_COCOA = 10
Tune.CALLER_FROM = 14 -- somebody in his coat at the school (Sim/Caller), only on trips without something new
Tune.CALLER_COST = 6 -- seconds of lead for doing what the false one says
Tune.CALLER_THANKS = 6 -- coins from the real one
Tune.TRAINEE_FROM = 10
Tune.TRAINEE_TIME = 10 -- to decide
Tune.TRAINEE_BACK = 5 -- somebody pointed: so long a cocoa can still stop it
Tune.TRAINEE_HELPS = 45

-- the bus itself breaks (docs/wear.md, part 4)
Tune.TYRE_BUMPS = 3
Tune.LIMP = 0.6 -- of full speed
Tune.PULL_OVER = 1.2 -- seconds on the pedal, and it stands at the roadside
Tune.FIX_TIME = 20 -- 20 s alone, 10 s for two, like every trouble
Tune.BOIL_FROM = 7
Tune.BOIL = 60 -- seconds at full speed
Tune.JAM_FROM = 8
Tune.JAM_KNOCKS = 3 -- kids pulled in at full speed
Tune.JAM_WIND = 9 -- seconds, then the next kid is cold
Tune.LAMPS_FROM = 9
Tune.LAMPS_BREAK = 0.35

-- the needle and the gas stations (docs/wear.md, part 2)
Tune.FUEL_FROM = 4 -- before that Lou keeps the tank full
Tune.FUEL_FIRST = 35 -- on that trip the lamp blinks just before the first station
Tune.FUEL_LATER = 60 -- whoever begins at a later stage
Tune.FUEL_TRIP = 40 -- one trip uses so much, whatever its length
Tune.FUEL_LOW = 25 -- the red lamp
Tune.STATION_AT = 0.72 -- of the leg
Tune.STATION_SIGN = 8 -- seconds before
Tune.FILL = 10
Tune.GAS_STAND = 0.4 -- the storm comes on slower while the bus stands under that roof: it should feel like breathing out
Tune.SPILL_AFTER = 6 -- seconds it stays in the full tank
Tune.ROOF_COURAGE = 5 -- a second under the roof
Tune.TOILET = 0.4 -- one kid needs the little house, so often a station comes
Tune.LOO = 9

Tune.FROZEN_FROM = 16 -- from this trip on one kid may get stiff with cold in the wave
Tune.FROZEN = 0.5 -- ... in so many waves
Tune.ICE_CHILL = 0.008 -- how fast the mood sinks beside a block of ice, per second
Tune.ICE_FINE = 15 -- coins, when the boss sees one
Tune.FROZEN_TIME = 25 -- seconds on the clock over its head
Tune.THAW = 10 -- seconds with one warm thing (its row, or a blanket or cocoa), half of it with both
Tune.THAW_ICE = 2 -- so much longer for a block of ice
Tune.TAP_SONG = 9 -- a Tapper who is a friend taps the song for so long

-- ---------------------------------------------------------------- the control panel (Sim/Panel, Silly, Lock, Loose, Rover)
-- one new thing a trip (docs/decisions-together.md, tests/news.spec). On its first trip the heating never gets too hot
Tune.HEAT_FROM = 4
Tune.MOTOR_FROM = 4
Tune.FUSE_FROM = 18 -- before that a fourth switch only clicks and stays off
Tune.RED_FROM = 15
Tune.LOCK_FROM = 19
Tune.LOOSE_FROM = 14
Tune.ROVER_FROM = 15
Tune.FIDDLE_FROM = 18
Tune.HEAD_FROM = 21 -- headlights: the first of the last four switches (Sim/Cockpit) ...
Tune.WIPERS_FROM = 24
Tune.BOLT_FROM = 27 -- the door
Tune.RADIO_FROM = 28 -- ... and the last one, on a quiet trip
Tune.COCKPIT = {
	DIM_ROAD = 16, -- seconds a road has to be long to get dark
	DIMS = 2, -- so many dark stretches a trip ...
	DIM = 11, -- ... each so many seconds long
	BLIND = 0.85, -- of the speed, without lights in the dark
	SCARED = 5, -- so long without lights, and one kid is scared
	RAIN_LEAD = 40, -- with the storm that close it rains on the windscreen
	RAIN = 50, -- seconds of rain until it is as dirty as rain makes it
	DIRT_RAIN = 0.7,
	SPLASH = 0.45, -- a puddle on the road
	DIRT = 1,
	WIPE = 6, -- seconds the wipers run and take power
	CLEARS = 2.5, -- ... and need for a windscreen that is all dirty
	RUNS = 7, -- seconds a fake runs after the bus before it jumps on
	RUNNER = 0.6, -- so many of the later trips have one
	BOLT_WAIT = 8, -- so long a locked door waits at a stop, then it springs open
	RADIO = 30, -- seconds of music ...
	RADIO_REST = 45, -- ... and of rest
	RADIO_CHEER = 0.006, -- of the mood, a second ...
	RADIO_MOOD = 0.75, -- ... up to here
}
Tune.PRESS_GAP = 0.2 -- seconds between two presses of one player
Tune.POWER, Tune.POWER_MORE = 3, 4 -- lamps, without and with the part "fuse4"
Tune.HEAT_UP, Tune.HEAT_DOWN = 3, 10 -- seconds until a row is warm, and cold again
Tune.HEAT_CARE = 8 -- seconds a cold kid needs in a warm row. A blanket helps at once
Tune.HEAT_NEED = 20 -- so long a warm row that nobody needs is pleasant, then its kids begin to sweat ...
Tune.HEAT_SWEAT = 8 -- ... one every so many seconds
Tune.HEAT_COOL = 7 -- seconds after switching off until a sweating kid is fine again. An open window helps at once
Tune.MOTOR = 4 -- seconds the window motor runs and takes power
Tune.MOTOR_REST = 40 -- then it has to cool down: until then by hand
Tune.FUSE_FIX = 3 -- seconds at the fuse box, half for two
Tune.SILLY = { bounce = 2.6, tune = 3.2, colours = 5, sneeze = 3 } -- what the red button does, and for how long
Tune.SILLY_AFTER_LEVER = 8 -- not so long after the lever
Tune.FIDDLE = 0.6 -- how often a fake goes to the panel instead of doing something else
Tune.LOCK = 10 -- seconds the locked wheel holds the bus straight ...
Tune.LOCK_LEAST = 7 -- ... and it only locks when at least so many are clear ahead
Tune.LOCK_WARN = 3
Tune.LOCK_AGAIN = 15 -- seconds of rest after it
Tune.LOOSE_MOST = 3
Tune.LOOSE_GAP = 16 -- seconds between two things that roll into the aisle
Tune.LOOSE_NEAR = 1.2 -- studs: whoever steps on it stumbles ...
Tune.LOOSE_TRIP = 0.9 -- ... for so long
Tune.LOOSE_MOOD = 0.1
Tune.SWERVE = 0.8 -- lanes across within a moment: that is steering hard
Tune.ROVER = 0.6 -- how often a kid gets up on a road that has time for it
Tune.ROVER_WAIT = 6 -- seconds it looks at the red button before it presses
Tune.ROVER_MOOD = 0.12

-- ---------------------------------------------------------------- the kid in the costume
Tune.THIEF_FROM = 3 -- on trip 3 always ...
Tune.THIEF = 0.34 -- ... later so often
Tune.HONEST_FROM = 8 -- from this trip on some of them take nothing
Tune.HONEST = 0.33
Tune.SNEAK = 7 -- seconds to the door with a full bag

-- ---------------------------------------------------------------- stops
Tune.SOON = 8
Tune.BOWL_ON = 14 -- seconds before a door under water that a kid who is no fish puts on its bowl of air: 3.2 to put it on, the rest to be seen
Tune.UP = 0 -- seconds before the stop that kids get up. 0: belts stay shut until the bus stands
Tune.OFF = 0.75 -- kids file off briskly so stops don't stall the duo
Tune.WALK_IN = false -- kids wait until somebody says yes (the owner, playtest 1)
Tune.CARD_REACH = 11 -- also from the step of the bus
Tune.HURRY = 20 -- so long before that everybody sees it coming
-- what the kids tell at home (Sim/Calls)
Tune.GRIPES_MOST = 2 -- things one kid remembers
Tune.BOTHERS = 14 -- seconds beside a puddle, in the dark or in a draught until it remembers it
Tune.CANDY, Tune.CANDY_BIG = 5, 10 -- in the jar, for one trip
Tune.CANDY_BACK = 90 -- seconds for one candy to refill while below cap (between trips the jar refills to full)
Tune.CANDY_MOOD = 0.12 -- small mood lift for a kid without a matching wish
Tune.CANDY_CALM_MOOD = 0.18 -- mood lift when soothing a complaint
Tune.CANDY_REPEAT_MOOD = 0.05 -- smaller lift if the same kid already had candy this trip
Tune.DARK_BOTHERS = true -- a kid tells at home that it sat in the dark
Tune.CALLS_AFTER = 20 -- seconds from the angry face at the door to the phone
Tune.CALLS_WARN, Tune.CALLS_FINE = 3, 30
Tune.CALLS_FIRED = 5
Tune.SIT_COURAGE = 0.6 -- a second, for whoever sits down
Tune.CLOCKS = 2 -- so many problems with a clock at once for one player alone, never more
Tune.CLOCKS_WAIT = 300 -- studs: so far a danger waits for that, about 6 s
Tune.REST = 25 -- a kid that just got something lets the others ask first
Tune.HOT = 0.2 -- how often a kid in a warm place is too hot
Tune.AIR = 25 -- so long an open window is pleasant, then the row gets cold
Tune.PATIENCE = 45 -- only after so long the bus calls by itself. The storm is what makes you hurry
Tune.CARD = 4 -- it holds up its card so long, then it hurries in
Tune.CARD_GAP = 1.6 -- between two that hurry in
Tune.CHECK_REACH = 7 -- as far as a grab
Tune.CHECK_EVERY = 0.4 -- seconds between two looks of one player
Tune.CHECK_LOOK = 0.7 -- so long the card is up before the same key grabs
Tune.CHECK_AWAY = 1 -- who walks off that long has stopped looking
Tune.PRANK_OPEN = 4 -- seconds after mischief in which whoever sits right there can be grabbed at once
Tune.PRANK_NEAR = 3.2 -- its place and the one beside it
Tune.SHUT = 1.2 -- all inside: the door shuts promptly once everyone is aboard
Tune.HORN = 3
Tune.HORN_AGAIN = 0.8 -- seconds between two blasts
Tune.HORN_REACH = 6 -- studs from the wheel, while nobody drives
-- home: the bus stops so far before its place in the hall. The gate swings out 26 studs, the nose of the bus is 24 before its middle
Tune.GATE = 96
Tune.TOWN_WAIT = 90 -- so long the bus waits in the hall for a slow computer that still builds the town
Tune.GATE_OPENS = 1.7
Tune.GATE_SPEED = 26
Tune.BREAK = 90 -- at Lou's, only when somebody on board is a stranger

-- ---------------------------------------------------------------- driving
Tune.SPEED_UP = 16 -- studs a second, every second
Tune.BRAKE = 24
Tune.STEER = 1.3 -- lanes a second
Tune.BUMP_WIDE = 0.42 -- of the lane
Tune.IDLE = 5 -- who stands on the pedal for so long without a kid at the kerb can be relieved ...
Tune.ASLEEP_AT_WHEEL = 12 -- ... and who has not touched anything for so long
Tune.BARRED = 90 -- after that somebody else drives for a while
Tune.ACTIVE = 20 -- who did nothing for so long does not count ...
Tune.USEFUL = 45 -- ... nor who did nothing that helped for so long. So one who only plays about makes nothing harder for the others
Tune.JOIN = 5.6 -- a friend comes running: on board through the back rope in <= 6 s on land and water
Tune.CLIMB = 3 -- nobody at the door: the bus stands, the kid climbs in
Tune.CATCH_SPEED = 26 -- faster than this nobody catches anybody

-- ---------------------------------------------------------------- trouble and dangers
Tune.WORK = 20 -- seconds for one alone
Tune.WINCH = 1.5
Tune.SIGN = 5 -- seconds from the sign to the thing itself
Tune.TAPPER = 9 -- so long it knocks
Tune.FIRE = 13 -- so long it smokes before it is too late
-- what runs out and fills up again (the owner, playtest 1)
Tune.CUPS = 8 -- in the cocoa machine
Tune.CUPS_BIG = 12 -- with the big one
Tune.CUP_BACK = 16 -- seconds for one more cup
Tune.FOAM_LASTS = 7 -- seconds of foam in a full extinguisher
Tune.FOAM_BACK = 20 -- seconds on its hook until it is full
Tune.SPRAY = 2

-- ---------------------------------------------------------------- boat leaks and duo synergies (Rule 1, 2, 3, 7)
Tune.LEAK_EVERY = { 60, 14, 14, 14 } -- seconds between hull leaks while afloat, for 1 to 4 players: alone the bus stands for each one
Tune.LEAK_FIX = 2.4 -- seconds to cork a leak alone; half when the driver holds the boat steady
Tune.LEAK_SPILL = 18 -- seconds before an uncorked leak puddles the floor
Tune.STEADY_POUR = 1.8 -- mug fills faster when the driver holds steady on the road (3.0 s alone/parked)
Tune.RUSH_WINDOW = 7 -- seconds to clear opposite front/back stations for a Rush Split bonus

-- ---------------------------------------------------------------- under water (trips 11 and on)
Tune.LEVER = 5 -- so long the lever waits before it goes by itself
Tune.DIVE_LEVER = 9 -- the same before a dive: there are windows to shut first
Tune.SEALS = { 2, 3, 3, 4 } -- windows that kids have pulled open for a last look, by who is awake
Tune.GUSH = 5 -- a window that is open under water puts a puddle on the floor every so many seconds
Tune.GUSH_LEAD = -1.5 -- ... and the water makes the bus heavy: seconds of the lead
-- the dangers after the first four (Sim/Strange)
Tune.STRANGE_FAR = 600 -- so many studs ahead are the wrong station and the two lights when their sign begins
Tune.STRANGE_PULL = 0.32 -- the station would like us to come: so fast the bus drifts to it
Tune.SUB_START, Tune.SUB_END = -13, 19 -- the teacher walks from here to there ...
Tune.SUB_WALK = 11 -- ... in so many seconds
Tune.SUB_NEAR = 9 -- whoever is that near to her stands still ...
Tune.SUB_STILL = 1.1 -- ... and has moved when it was more than this
Tune.OTHER = 11 -- so long the other bus drives beside us
Tune.BOOTS = 6 -- so many prints until they have reached a seat
Tune.BOOTS_EVERY = 2.6
Tune.BOOTS_STEP = 3
Tune.EYE_LOOK = 14 -- so long it looks in. Three curtains, alone one needs about nine seconds
Tune.LANTERN_DARK = 3 -- so long it has to stay dark until the Lantern Fish has passed
Tune.LANTERN = 10 -- so long it looks for the light, then it takes a lamp

-- ---------------------------------------------------------------- the air (trips 16 to 20, Sim/Air)
Tune.ALOFT_FIRST = 5 -- seconds on a road through the air until the first kid floats up
Tune.ALOFT_EVERY = { 28, 15, 12, 13 } -- and until the next one, for 1 to 4 active players: alone you have to let go of the wheel
Tune.ALOFT_LONG = 14 -- so long it hangs under the ceiling, then it drops into its seat, frightened
Tune.ALOFT_MOOD = 0.01 -- a second
Tune.TUG = 0.9 -- one short hold and it sits again
-- the balloon (Sim/Blimp). Everything in seconds, lists are for 1 to 4 active players
Tune.BLIMP = {
	BURN = { 200, 90, 80, 75 }, -- from a full fire to none
	FEED = 2.4, -- hold, and it is full again
	FEED_BELOW = 0.8, -- fuller than this it takes nothing
	LOW = 0.35, -- below this the bus is slow ...
	SLOW = 0.85, -- ... of its speed, also while a gust pushes it down
	LOW_LEAD = -0.1, -- a second
	HOLE_BURN = 2.5, -- so much faster it burns down with an open seam
	SEW = 4,
	THROW = 1.4, -- one sack
	HEAVY = { 1, 2, 2, 3 }, -- sacks to throw until it is light enough
	SACKS = 8, -- on the rack at the start of a trip
	GAIN = { 3, 0.6, 0.2, 0.2 }, -- of the lead for each of these jobs, a patch counts twice: it pulls again. Alone the bus stands meanwhile
	GUST = 22, -- then the wind lets go by itself
	FIRST = 12,
	EVERY = { 190, 42, 34, 30 }, -- from one hole or gust to the next
	ROAD_LEFT = 9, -- nothing begins when the stop is nearer than this
	HOLES = 17, -- first trip with a hole; on the first one there is only the fire to learn
	SAND = 18, -- first trip with a gust
}
Tune.MEND = 5 -- seconds for one of the three things on the broken bus
Tune.MEND_SELF = 15 -- the fakes fix one by themselves in this time
Tune.WRECK_BOARDS = 5
Tune.WRECK_FLIES = 9

-- ---------------------------------------------------------------- harder in a fun way (docs/decisions-trouble.md, 2026-12-25)
-- a fake nobody finds gets bolder with every mischief (Sim/Bold)
Tune.BOLD_FROM = 7 -- trip
Tune.BOLD_PRANK = 0.25 -- so often it is one of the old pranks instead, and the next step comes after half the time
Tune.BOLD_EVERY = 12 -- seconds from one step to the next. What it had dared stays dared when it gets away and hides again
Tune.BOLD_SIGN = 5 -- the lamp flickers, or it whispers to its neighbour, so long before it happens
Tune.BOLD_WALK = 4.5 -- seconds at least from its seat to the front
Tune.BOLD_NEAR = 9 -- studs to the lamp and to the kid beside it
Tune.BOLD_LEFT = 9 -- not when the next stop is nearer than this, in seconds
-- what gives it away while it sits there (Sim/Tells): plain at first, then small, then nothing
Tune.TELL_FIRST = 7 -- seconds after it has sat down
Tune.TELLS = {
	{ till = 6, signs = { { id = "feeler", every = 16, seconds = 4 } } },
	{ till = 11, signs = { { id = "patch", every = 20, seconds = 3 }, { id = "tail", every = 20, seconds = 3 } } },
} :: { { till: number, signs: { { id: string, every: number, seconds: number } } } }
-- a fake in the coat of one of the crew (Sim/Copycat)
Tune.COPY = {
	LATE = 10, -- seconds behind whoever it copies
	EVERY = 0.2, -- seconds between two notes of what somebody does ...
	MOST = 75, -- ... and so many are kept: LATE and PATIENCE, no more
	PATIENCE = 4, -- so much later it gets when somebody stands in its way. Then it waits where it is
	ROOM = 2.4, -- studs it leaves around everybody
	WALK = 17, -- studs a second
	LOOK = 12, -- seconds it holds up its card
	FIRST = 5, -- seconds after it got on somebody says something ...
	TALK = 14, -- ... and again after so many
}
-- better fakes: some have found a card without a mistake (Sim/Papers). They still play pranks, look at the driver, make a blanket
-- hover and draw a wrong house
Tune.CLEVER_FROM = 12 -- trip
Tune.CLEVER = 0.4 -- the chance for each. One at most gets on with it, and nobody has it twice in a row
-- cold or sick (Sim/Ail)
Tune.AIL_FROM = 11 -- trip
Tune.SICK = 0.4 -- of the kids that shiver
Tune.WORSE = 5 -- seconds after the wrong thing in which nothing helps
Tune.WORSE_MOOD = 0.12
Tune.WORSE_LEFT = 14 -- ... and at least so long until it gives up
-- two problems that want opposite things (Sim/Clash)
Tune.CLASH_FROM = 10 -- trip. By then everybody has met the Tapper and the fire alone
Tune.CLASH = 0.7 -- of the Tappers and the fires after that
Tune.CLASH_LEAD = 5 -- seconds on the storm for whoever gets both right
Tune.CLASH_FOAM = 10 -- seconds without cocoa after the foam
-- before this trip nobody of these kinds is a copy, so that you learn what is normal for them
Tune.FAKES_FROM = { goldfish = 13, pufferfish = 13, seahorse = 13, shark = 13 } :: { [string]: number }
-- ---------------------------------------------------------------- the kids' own things and the shelves (Sim/Shelf)
Tune.SHELF = {
	-- which trip has what: docs/decisions-together.md
	BIG_FROM = 8, -- one kid with one big thing
	OWN_FROM = 8, -- some hug a teddy or their bag
	FALL_FROM = 14, -- wild driving shakes things down
	PARK_FROM = 8, -- a blanket or the extinguisher goes up, too
	TRICK_FROM = 22, -- a fake says that something is his
	KEPT_FROM = 5, -- what was forgotten lies there again. Trips 1 and 2 stay calm
	BIG = { 0.5, 0.8, 0.8, 0.8 }, -- so many of the later trips have a big thing at all: alone everything takes longer
	BIG_MOST = { 1, 2, 3, 3 }, -- on one trip, for 1 to 4 players
	OWN_MOST = 2,
	KEPT_MOST = 3, -- forgotten things on the shelves at the start of a trip ...
	KEPT_IDLE = 2, -- ... and so many of them when nobody they belong to rides along today
	ASK = 40, -- seconds a kid asks for it to be put up, then it stops ...
	ASK_AGAIN = 30, -- ... and begins again
	ASK_MOOD = -0.1,
	UP_MOOD = 0.12, -- it is up
	OFF_WAIT = 12, -- so long a kid waits for its thing at its stop, twice as long when somebody has it in the paws
	FORGOT = -0.15,
	HUG = 0.5, -- so many frights do nothing to a kid that hugs its favourite thing
	TAKEN = -0.05, -- somebody took it off its lap
	THANKS = 5, -- coins for something forgotten that is back
	THANKS_COURAGE = 10,
	EVERY = 0.25, -- seconds between two of these jobs of one player
	-- The prompt at a shelf: its height over the board, how far it reaches, and its weight against the window right below it.
	-- Whoever looks at the window means the window (tests/shelf.spec.luau)
	PROMPT = { HIGH = 1, RANGE = 8.5, NEAR = -0.02 },
	-- wild driving: the pedal stays down from full speed to SLOW, within BRAKE seconds. Or Tune.SWERVE
	SLOW = 24,
	BRAKE = 0.6,
	WOBBLE = 1.4, -- seconds everybody can see it coming
	SHAKE_GAP = 8, -- between two that fall
	CLAIM_AFTER = 8, -- the fake has sat for so long
	CLAIM = 25,
}
-- ---------------------------------------------------------------- the round hatch at the back (Sim/Hatch)
Tune.HATCH = {
	FROM = 4, -- trip (the owner). It is an event as rare as a danger, so it is not in the table of one new thing a trip
	DEEP = 11, -- from this trip on every trip is under water or in the air for a while, and nobody can run after it
	CHANCE = 0.75, -- of the trips that have a road for it: that makes about one in three or four
	LINE = 4, -- so many wait at the school at least, or nobody would miss one
	ROAD = 14, -- seconds a road has to be long
	AFTER = 1.5, -- seconds after the bus has left one hears it knock
	LEAST = 11, -- with less road than this left it does not begin
	TIME = 22, -- seconds its legs last ...
	SLOW = 0.4, -- ... and how fast they pass while the bus is no faster than EASY
	EASY = 20,
	TURN = 1.2, -- the wheel, for one
	PULL = 6, -- the rope, for one. Two need half
	SAD = 0.45, -- its mood when it had to wait at the next stop. The others get on with 0.7
	GLAD = 0.85,
	AIR = 8, -- seconds the open hatch is only fresh air
	COLD = 12, -- then the last row gets colder, so often
	MOOD = 0.05,
	WET = 10, -- and it rains in: the first puddle, and the next ones
	RAIN = 18,
	FAKE_FROM = 5, -- trip
	FAKE = 0.4, -- so often a fake in the last row opens it instead of another prank
}
-- ---------------------------------------------------------------- loose things on the roof (Sim/Roof)
Tune.ROOF = {
	FROM = 7, -- trip. As rare as a danger, so it is not in the table of one new thing a trip
	CHANCE = 0.75, -- of the trips that have a road for it. Often everybody is busy then, and it stays quiet
	ROAD = 15, -- seconds a road has to be long
	AFTER = 3, -- seconds after the bus has left one hears it knock
	LEAST = 11, -- with less road than this left it does not begin
	TIE = 8, -- seconds for one. Two need half
	TIME = 22, -- seconds of driving until it falls, while nobody holds it
	BACK = 2, -- seconds the bus stands before somebody hands it back
	GAIN = { 5, 8, 4, 4 }, -- of the lead, for 1 to 4 players: nothing rattles any more, the bus pulls again. Of two one drives, so the other is missed most
	SAD = 0.1, -- so much of its mood misses whoever owns it, until it is back
}
Tune.CLOTH_TILL = 3 -- trip 3 brings the water for the first time
-- ---------------------------------------------------------------- the quiet trip, once in a run (Sim/Sunny)
Tune.SUNNY = {
	WANT = { 34, 12, 8, 6 }, -- seconds between two wishes, for 1 to 4 players: about half as many as else
	WIDE = 0.55, -- lanes beside the middle of a puddle, and it still splashes
	FAST = 20, -- studs a second: slower it only gurgles
	CHEER = 0.03, -- of the mood, for each splash
	TALK = 9, -- seconds between two who say something
	HUM_FIRST = 14,
	HUM_PAUSE = 30,
	HUM_MOST = 8,
}
-- ---------------------------------------------------------------- the cosy bus (Sim/Lull, Sim/Hum, Sim/Keepsakes)
Tune.LULL = 20 -- seconds: the quiet stretch, once in a trip
Tune.LULL_LEAST = 12 -- shorter than this it does not begin
Tune.LULL_SHORT = 8 -- ... except on the last road of a trip that has room for it
Tune.LULL_BORROWS = 4 -- so many seconds a road may get from the longest one ...
Tune.LULL_LENDS = 40 -- ... which is longer than this
Tune.LULL_TROUBLE = 0.64 -- of its road: so far back a tree or the mud moves, so that the quiet comes before it
Tune.LULL_LEAD = 10 -- with the storm that close nobody breathes out. While the bus drives it falls back anyway
Tune.LULL_PANES = 3 -- foggy windows
Tune.LULL_WIPE = 1.2
Tune.HUM_FIRST = 25 -- seconds after the trip begins
Tune.HUM_AFTER = 5 -- so long nobody has needed anything
Tune.HUM_LEAST = 2 -- kids. One alone does not hum
Tune.HUM_MOOD = 0.45 -- nobody on board may be sadder than this
Tune.HUM_LEAD = 18
Tune.HUM_SAID = 3.5 -- after somebody has spoken, on the radio too
Tune.HUM_PAUSE = 90 -- until the next time ...
Tune.HUM_LULL = 45 -- ... in the quiet stretch: there it belongs
Tune.HUM_MOST = 3 -- a trip
Tune.KEEP_FIRST = 0.5 -- the first thing comes on trip 1 so often, else on trip 2
Tune.KEEP = 0.88 -- later so many trips bring one
Tune.KEEP_MOOD = 0.5 -- whoever had a bad ride leaves nothing

-- ---------------------------------------------------------------- what is left behind in the bus (Sim/Mess)
Tune.MESS = {
	FROM = 5, -- before this trip there are only puddles, and Lou takes them away
	MOST = 8, -- spots in the whole bus
	PUDDLES = 4, -- wet ones that a trip makes
	APART = 2.3, -- studs between two of them
	TOOL = 1, -- seconds with the right one of mop, broom and cloth ...
	PAWS_ONLY = 2.2, -- ... and with empty paws or another one
	DRIED = 4, -- so many times as long for what is no fresh puddle (scripts/clean measures how long a crew needs)
	MESSY = 2, -- so many spots: kids step round them and say so
	FILTHY = 5,
	CLEAN_MOOD = 0.04, -- a kid gets on a clean bus
	FILTHY_MOOD = -0.08,
	HUM_AFTER = 3, -- instead of HUM_AFTER, on a clean bus
	SAYS = 2, -- so many kids say something about it, on one trip
	COMPLAIN = 0.35, -- so many of the kids who got on a filthy bus tell their parents
	COINS = 0.15, -- the most of the pay of a trip that a filthy bus costs
	RAIN = 45, -- with the storm that close it rains at the stops
	PAWS = 0.9, -- so many of the stops in the rain leave prints
	WRAPPER = 0.8, -- so many candies leave their paper
	STICKY = 0.3, -- ... and so many of the kids that had one leave something on the seat
	LOU = 7, -- seconds after the bus has come in
}
-- ---------------------------------------------------------------- kids want to draw (Sim/Drawing)
Tune.DRAW_FROM = 2 -- trip. The first one has enough that is new
Tune.DRAW_MOST = 2 -- kids a trip ...
Tune.DRAW_SECOND = 0.6 -- ... and so often there is a second one
Tune.DRAW_AFTER = 60 -- seconds after the bus has left the workshop
Tune.DRAW_CALM = 6 -- so long nothing has been wrong
Tune.DRAW_LEAD = 18
Tune.DRAW_WAITS = 45 -- seconds on the road, a stop does not count: whoever is alone brings the case while the bus stands
Tune.DRAW_STEP = 5 -- seconds for one step of the picture
Tune.DRAW_LOOKS = 1.8 -- longer after a jerk: it looks at the line
Tune.DRAW_SHOOK = 2.5 -- between two jerks
Tune.DRAW_SKID = 1.3 -- lanes across within a moment
Tune.DRAW_LOSES = 0.45 -- so often a pencil rolls away without a bump
Tune.DRAW_JOIN = 0.4 -- so often the one beside it wants to draw as well
Tune.DRAW_NEED = 16 -- seconds, then it finds another way
Tune.DRAW_SHARPEN = 1.6
Tune.DRAW_POSE = 3
Tune.DRAW_GAP = 30 -- until somebody else wants to
Tune.DRAW_FAKES = 12 -- trip. From here on a fake shows itself only by what it does
-- ---------------------------------------------------------------- fish kids (trips 11 to 15)
Tune.FISH_FROM = 11 -- one house of fish on this trip, two on the ones after it
Tune.BOWL = { 38, 60 } -- seconds until a bowl has sunk by one step, at random between these. Two steps, then it asks
Tune.BOWL_AGAIN = 20 -- nobody came: so long until it asks again

-- ---------------------------------------------------------------- pay
Tune.PAY = { kid = 10, happy = 2, rescue = 25, box = 8, carried = 4, mend = 5, wreck = 40 }
Tune.PAY_ROAD = 1.4

-- ---------------------------------------------------------------- the yard where groups come together (Sim/Depot)
Tune.DEPOT = {
	BUSES = 3,
	SEATS = 4, -- as many as play together (Config.MAX_PLAYERS)
	HOLD = 4, -- seconds after the last one has sat down: time to change your mind
	GO = 25, -- so long a group may take to leave the server. Then something went wrong, and they can try again
	TRIES = 2, -- so often a refused way out is tried again by itself
}

return Tune
