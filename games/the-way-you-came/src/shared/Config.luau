--!strict
-- Every number of the rules. Shared by server, client and Lune sims. No Roblox globals in here.
local Config = {
	Title = "The Way You Came",
	Build = "nights1",
	-- The one rule. Never vary these by night, setting or player: people learn them by feel.
	Delay = 15, -- doll k is k x 15 s behind you
	Walk = 12,
	Carry = 10.5, -- with somebody on your back
	Front = 2.2, -- caught: this close in front of a doll
	Back = 1.5, -- or this close behind it
	Close = 4.5, -- a close pass, and the distance at which two dolls of one owner break
	DoorBefore = 2.5, -- front door: open from this long before a doll crosses the step
	DoorAfter = 2.5,
	GateOpen = 5,
	Pick = 3.2, -- person, treasure, trap
	PickButton = 2.8,
	UseRange = 7, -- lever, and how far the nearest footprint may be
	SnapRange = 1.6, -- a doll this close to a set trap steps on it
	ClosePay = { 3, 5, 8 }, -- in a row
	CrashPay = 5,
	CrashPaid = 3, -- a night
	TreasurePay = 5,
	JarStep = 60, -- buttons for the next paint
	CaughtSolo = 2.3, -- seconds until you are on the porch again; with the way over the net at most 2.4
	CaughtFriends = 15,
	SampleRate = 20,
	Cell = 10,
	Height = 11,
	StudsPerMetre = 1 / 0.28,
	-- used by the old client only, until its files are replaced
	Run = 12,
	Touch = 2.2,
	Rise = 12,
	CarryAfter = 18,
	LiftAfter = 9,
	LiftMin = 5,
}

return Config
