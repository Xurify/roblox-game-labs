--!strict
-- Tunables shared by server, client and Lune sims. No Roblox globals in here.
local Config = {
	Title = "Don't Touch the Carpet",
	Build = "mockups-1",
	Pacing = {
		FirstActionSeconds = 5,
		FirstRewardSeconds = 40,
	},
	-- The first room: carpet in studs, without the fringe.
	Carpet = { width = 76, depth = 52, border = 5, cell = 0.55 },
	-- The thing on floor 1. A player is about 5 studs tall.
	Beast = { length = 26, width = 5.8, height = 4.8 },
	-- Somebody who was pulled under.
	Person = { length = 5, width = 1.6, height = 1.5 },
}

return Config
