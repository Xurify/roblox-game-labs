--!strict
-- Name and build, shared by server and client. MAX_PLAYERS is the one place for the size of the crew.
return {
	Title = "The Bus Game",
	Build = "2026-12-24 h",
	MAX_PLAYERS = 4,
	-- One switch for each piece that came after the first round (docs/contract.md, "Part B, as built"). false = the game is as it
	-- was before that piece, and nothing else changes
	PART_B = {
		carry = true, -- a kid asleep at its stop is carried to its door
		thief = true, -- the kid in the costume
		pranks = true, -- foam, the Lost and Found box, braking
		kind = true, -- the kinder answers to the dangers
		frozen = true, -- a kid stiff with cold in the storm wave
		petrol = true, -- needle and gas stations
		tyre = true, -- the bus itself breaks
		rest = true, -- the break at Lou's
		boss = true, -- Arthur Cole and Nikita
		calls = true, -- what the kids tell at home
		leaver = true, -- a kid who has had enough
		air = true, -- kids who float up, and the broken bus of the fakes (trips 16 to 20)
		twists = true, -- from trip 21 on something is different on every trip
		shelf = true, -- the kids' own things, and the shelves over the windows
		check = true, -- look at the card of a kid in its seat before you grab it
		mess = true, -- what is left behind stays until somebody cleans it
		keeps = true, -- what kids leave behind in the bus, and their goodbye at the door
		lull = true, -- one quiet stretch in every trip
		hum = true, -- a happy bus hums
	} :: { [string]: boolean },
}
