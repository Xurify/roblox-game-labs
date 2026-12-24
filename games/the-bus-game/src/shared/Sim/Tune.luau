--!strict
--[[ Tune: every number of the rules that is a matter of balance. scripts/fair.py plays hundreds of runs with them and prints the
table of docs/design.md. Changed one? Run it again and write the new value into docs/contract.md. ]]
local Tune = {}

-- ---------------------------------------------------------------- lead: seconds ahead of the storm
Tune.LEAD = 75 -- a run begins with it
Tune.LEAD_MOST = 120
Tune.GAIN = 0.35 -- a second at full speed
-- how fast the storm itself comes, a second, whatever the bus does. The one number that makes 1, 2, 3 and 4 players equal
Tune.PACE = { 0, 0, 0, 0 }
Tune.PACE_MORE = 0.004 -- faster with every trip after the fifth ...
Tune.PACE_MOST = 0.06 -- ... up to this
function Tune.pace(trip: number, players: number): number
	return Tune.PACE[math.clamp(players, 1, 4)] - math.min(Tune.PACE_MOST, math.max(0, trip - 5) * Tune.PACE_MORE)
end
Tune.SLOW = -0.6 -- a second with the pedal held
Tune.SLOW_FREE = 4 -- so many seconds of pedal in one leg cost nothing (stones, kerbs)
Tune.STAND = -1 -- a second at a stop
Tune.BUMP = -1
Tune.KID = 2
Tune.RESCUE = 8
Tune.BOX = 5
Tune.WRONG = -3
Tune.CLEAN = 1 -- a puddle mopped up
Tune.DINNER = -6 -- an alien sat down at somebody's table
Tune.FREE = 20 -- after breaking out of the storm

-- ---------------------------------------------------------------- courage, one for each player: 0 to 100 (docs/wear.md)
Tune.SCARE = { 25, 25, 25, 25 } -- a danger answered wrongly, for 1 to 4 players
Tune.SCARE_NEAR = 14 -- studs around it
Tune.DARK = 2 -- a second in a dark row
Tune.WRONG_COURAGE = 10 -- a wrong grab, for the grabber
Tune.SAD = 3 -- so many wishes given up ...
Tune.SAD_COURAGE = 10 -- ... cost everybody inside this much
Tune.CAUGHT_COURAGE = 0.5 -- a second inside the storm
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
Tune.JOBS = { { 11, 14, 17 }, { 14, 19, 21 }, { 28, 35, 38 }, { 47, 57, 62 } }
function Tune.jobs(players: number, before: number): number
	local list = Tune.JOBS[math.clamp(players, 1, 4)]
	return (list[before + 1] or list[3]) + 2 * math.max(0, before - 2)
end

-- ---------------------------------------------------------------- wishes
Tune.WANT = { 10, 5.5, 3, 2.3 } -- seconds between two, for 1 to 4 active players
Tune.WAIT = 30 -- so long a kid waits
Tune.GIVE_UP = -0.3
Tune.CARE = 0.25
Tune.HAPPY = 0.6 -- from this mood on it pays more and is quiet
Tune.ASLEEP = 0.2 -- so many are asleep when their stop comes
Tune.SIT = 2 -- hold: scared, fight
Tune.WAKE = 1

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
Tune.STICKY = 8
Tune.TWINS = 8
Tune.TWINS_FROM = 4 -- trip

-- ---------------------------------------------------------------- stops
Tune.SOON = 8
Tune.UP = 5
Tune.OFF = 1 -- one kid a second
Tune.CARD = 4 -- it holds up its card so long, then it hurries in
Tune.CARD_GAP = 1.6 -- between two that hurry in
Tune.SHUT = 2 -- all inside: the door shuts
Tune.HORN = 3

-- ---------------------------------------------------------------- driving
Tune.SPEED_UP = 16 -- studs a second, every second
Tune.BRAKE = 24
Tune.STEER = 1.3 -- lanes a second
Tune.BUMP_WIDE = 0.42 -- of the lane
Tune.IDLE = 5 -- who sits at the wheel and does nothing can be relieved after this
Tune.ACTIVE = 20 -- who did nothing for so long does not count
Tune.JOIN = 6 -- a friend comes running
Tune.CLIMB = 3 -- nobody at the door: the bus stands, the kid climbs in
Tune.CATCH_SPEED = 26 -- faster than this nobody catches anybody

-- ---------------------------------------------------------------- trouble and dangers
Tune.WORK = 20 -- seconds for one alone
Tune.WINCH = 1.5
Tune.SIGN = 5 -- seconds from the sign to the thing itself
Tune.TAPPER = 9 -- so long it knocks
Tune.FIRE = 13 -- so long it smokes before it is too late
Tune.SPRAY = 2

-- ---------------------------------------------------------------- pay
Tune.PAY = { kid = 10, happy = 2, rescue = 25, box = 8 }
Tune.PAY_ROAD = 1.4

return Tune
