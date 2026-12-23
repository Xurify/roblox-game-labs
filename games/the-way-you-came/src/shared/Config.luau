--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.
local Config = {
	Title = "The Way You Came",
	Build = "step1",
	-- The one rule. Never vary this by floor, setting or player: people learn it by feel.
	Delay = 60,
	Walk = 8.5,
	Run = 14,
	-- Centre to centre, in studs. Two bodies this close are brushing sleeves.
	Touch = 2.6,
	StudsPerMetre = 1 / 0.28,
	Cell = 10,
	Height = 11,
	Rise = 12,
	UseRange = 8.5,
	SampleRate = 20,
	-- Seconds of play we accept without any sign of it before its sounds carry further.
	CarryAfter = 18,
	-- Floor 1: the little lift brings the key this long after it came in, so you are at the window when it walks.
	LiftAfter = 9,
	LiftMin = 5,
	Pacing = {
		FirstActionSeconds = 4,
	},
}

return Config
