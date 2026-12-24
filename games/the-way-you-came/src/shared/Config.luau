--!strict
-- Every number of the rules. Shared by server, client and Lune sims. No Roblox globals in here.
local Config = {
	Title = "The Way You Came",
	Build = "playtest1",
	-- The one rule. Never vary these by night, setting or player: people learn them by feel.
	Delay = 15, -- doll k is k x 15 s behind you
	Walk = 12,
	Carry = 10.5, -- with somebody on your back
	Front = 2.2, -- caught: this close in front of a doll
	Back = 1.5, -- or this close behind it
	Close = 4.5, -- a close pass, and the distance at which two dolls of one owner break
	DoorKnock = 2.5, -- front door: the knock and the red lantern, this long before a doll crosses the step
	DoorBefore = 1, -- it opens this long before: the doll stands on the porch and comes at you
	DoorAfter = 4, -- and shuts this long after: time for everybody who let the doll in first
	TwinHold = 4, -- two locks: both have to be turned within this many seconds
	HideIn = 0.7, -- from the spot in front of a wardrobe until you stand in it
	HideRange = 5.5, -- to the spot in front of its doors
	GateOpen = 6,
	GateAlone = 17, -- nobody pulled the lever for this long: no doll will come, so the gate lifts for whoever stands there
	Pick = 3.2, -- person, treasure, trap
	PickButton = 2.8,
	UseRange = 7, -- lever, and how far the nearest footprint may be
	Ahead = 4, -- a trap goes on the footprint nearest to this far in front of you
	SnapRange = 1.6, -- a doll this close to a set trap steps on it
	ClosePay = { 3, 5, 8 }, -- in a row
	BreakPay = 5, -- a crash of two dolls, or one doll in your trap
	BreakPaid = 3, -- a trip, both kinds together
	TreasurePay = 5,
	-- one more
	Last = 5, -- the night that ends the story has no "One more"
	TripPay = { 0, 10, 20, 40 }, -- for person 1, 2, 3, 4 of a night; every later one like the last
	TripDolls = 2, -- so many more at once on every trip
	MostDolls = 8,
	Ask = 1.2, -- you are out: so long you see it before you are asked
	-- While you turn round the night runs on by this much, then it stands still until your first step inside. Your dolls wait
	-- that long beside the door. Half the rhythm of the door, so they come in again when nobody is going out
	Porch = 7.5,
	ChooseFriends = 10, -- seconds in which everybody has to say "One more"
	CrackAhead = 6, -- the floor opens this long before two dolls break each other
	Jar = { 60, 160, 320, 560 }, -- buttons in the jar for each paint after the first
	CaughtSolo = 2.3, -- seconds until you are on the porch again; with the way over the net at most 2.4
	CaughtFriends = 15,
	SampleRate = 20,
	Cell = 10,
	Height = 11,
	StudsPerMetre = 1 / 0.28,
}

return Config
