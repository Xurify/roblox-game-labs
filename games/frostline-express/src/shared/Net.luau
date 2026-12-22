--!strict
-- Remote names (instances live in ReplicatedStorage.Remotes, declared in default.project.json).
-- Action      C->S  match intents: ping, vote, strike, ability, sabotage, snap
-- MetaAction  C->S  depot intents: equip, buy, loom, reforge, swap, trade, pass, product
-- Tester      C->S  Studio-only tester commands (server re-checks RunService:IsStudio())
-- Snapshot    S->C  match state, ~4 Hz, per player (traitors see their team)
-- Notice      S->C  toasts, announcements, rewards
-- ProfileSync S->C  the player's saved profile plus server clock
local Net = {
	Remotes = { "Action", "MetaAction", "Tester", "Snapshot", "Notice", "ProfileSync" },
	PingKinds = { "Engine", "Coal", "Clue", "Follow", "Skip" },
	-- prompt kinds a crew member can work; HoldDuration comes from Config.Tasks
	JobKinds = {
		"Shovel",
		"Stoke",
		"Cook",
		"Repair",
		"FixBrakes",
		"GatherCoal",
		"GatherMeat",
		"Search",
		"ThrowSwitch",
		"Patrol",
	},
	JobLabels = {
		Shovel = "Shovel coal",
		Stoke = "Stoke the stove",
		Cook = "Cook a meal",
		Repair = "Repair engine",
		FixBrakes = "Fix the brakes",
		GatherCoal = "Gather coal",
		GatherMeat = "Check snares",
		Search = "Search crates",
		ThrowSwitch = "Throw junction switch",
		Patrol = "Wind the watch clock",
	} :: { [string]: string },
	CarNames = { "Engine Cab", "Mail Car", "Dining Car", "Sleeper", "Observation Car", "Platform" },
}
return Net
