--!strict
-- Every number of the rules. Shared by server, client and Lune sims. No Roblox globals in here.
local Config = {
	Title = "The Other Family",
	Build = "round1",

	Seconds = 270, -- one round
	Family = 4, -- people on each side, bots fill up
	Walk = 11, -- studs per second, for everybody
	Eye = 4.6, -- height of the eyes over the floor
	Body = 1.1, -- radius of a person
	Reach = 7.5, -- how far away a thing can be used
	UseEvery = 0.45, -- seconds between two uses of one person

	-- How strong a fright is, 1 to 100: power x near x middle x dark x quiet x rested. See Sim/Fright.
	Quiet = 16, -- seconds of quiet in a room until a fright is at full strength
	Bell = 25, -- seconds until the bell at the door rings again for the same family
	QuietLeast = 0.15,
	Near = 12, -- full strength up to here
	Far = 38, -- a quarter at this distance and beyond
	FarLeast = 0.25,
	Middle = 14, -- degrees from the middle of the view that still count as straight ahead
	Edge = 52, -- not seen beyond
	EdgeLeast = 0.35,
	Dark = 1.35, -- without a light of your own in a room without lamps
	Rest = 14, -- seconds after a strong fright until the same person can be frightened at full strength again
	RestNone = 4, -- the first of those: nothing gets through
	Again = 40, -- the same thing is weaker for this long
	AgainLeast = 0.6,

	Strong = 55, -- counts for the score
	Settle = 0.3, -- seconds after the first glimpse until a strong fright counts
	SettleWeak = 0.8, -- and a weak one: time to turn round to it
	Nerve = 3, -- strong frights until somebody runs out of the house
	Out = 10, -- seconds outside
	Shaken = 3.5, -- seconds until a dropped lantern can be lit again

	Moments = { -- kind of thing -> { verb, power, seconds it can be noticed, verb when it is on, power when it is on, loud }
		door = { "Open", 40, 0.5, "Slam", 76, true }, -- on = open
		lamp = { "Light", 34, 0.5, "Blow out", 56, false }, -- on = burning
		fire = { "Light", 36, 0.5, "Put out", 62, false },
		rocker = { "Rock", 74, 3.5, "Rock", 74, false },
		cupboard = { "Open", 86, 0.7, "Shut", 74, true },
		trunk = { "Open", 78, 0.6, "Shut", 74, true },
		blanket = { "Pull off", 88, 0.8, "Put back", 46, false },
		picture = { "Turn round", 66, 0.6, "Turn round", 66, false },
		piano = { "Play", 86, 1.2, "Play", 86, true },
		clock = { "Strike", 78, 1.4, "Strike", 78, true },
		books = { "Push", 82, 0.7, "Put back", 40, true },
		flour = { "Spill", 60, 0.7, "", 0, false },
		bell = { "Hang up", 24, 0.5, "Take down", 24, false },
		music = { "Wind up", 84, 5, "Wind up", 84, true }, -- after three rounds
		jack = { "Open", 92, 0.7, "Shut", 40, true }, -- after six rounds
		carry = { "Carry", 30, 0.4, "Throw", 88, true },
	} :: { [string]: { any } },
	Float = { chair = 80, doll = 86, vase = 68, ball = 64 } :: { [string]: number }, -- carried past somebody

	Extras = { music = 3, jack = 6 } :: { [string]: number }, -- rounds played until it stands in the house
	Levels = 8, -- how good the other family is: one up after a round won, one down after a round lost
	Marks = { 60, 70, 80, 88, 94, 98, 100 }, -- the next mark for the strongest fright
}

return Config
