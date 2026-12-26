--!strict
-- Name and build, shared by server and client. MAX_PLAYERS is the one place for the size of the crew.
return {
	Title = "The Bus Game",
	Build = "2026-12-24 h",
	MAX_PLAYERS = 4,
	-- One switch for each piece that came after the first round (docs/contract.md, "Part B, as built"). false = the game is as it
	-- was before that piece, and nothing else changes
	PART_B = {
		carry = true, -- a kid asleep at its stop is walked to its door by the paw
		thief = true, -- the kid in the costume
		pranks = true, -- foam, the Lost and Found box, braking
		kind = true, -- the kinder answers to the dangers
		frozen = true, -- a kid stiff with cold in the storm wave
		petrol = true, -- needle and gas stations
		tyre = true, -- the bus itself breaks
		rest = true, -- the break at Lou's
		boss = true, -- Arthur Cole and Benno
		caller = true, -- somebody in the coat of the boss at the school
		turns = true, -- what the big trips after trip 20 bring: Marge on board, the kids of bus nine
		calls = true, -- what the kids tell at home
		leaver = true, -- a kid who has had enough
		air = true, -- kids who float up, and the broken bus of the fakes (trips 16 to 20)
		blimp = true, -- its fire, a hole in it, and the sand it throws off
		panel = true, -- the control panel: seat heating, window motor, fuse, and fakes that play with it
		cockpit = true, -- its last four switches: headlights, wipers, door lock, radio
		silly = true, -- its red button
		lock = true, -- the wheel can be locked on a straight stretch
		loose = true, -- lunch boxes, bags and mugs roll into the aisle
		rover = true, -- a bored kid wants to press the red button
		stories = true, -- the small stories, and who decides about Benno
		twists = true, -- from trip 21 on something is different on every trip
		bold = true, -- a fake nobody finds gets bolder: a lamp, a fright, the wheel or the door
		strange = true, -- the dangers after the first four
		sunny = true, -- the quiet trip, once in a run: sun, puddles, no storm
		roof = true, -- something on the roof works loose, and two tie it down faster
		copycat = true, -- a fake in the coat of one of the crew, ten seconds late
		clash = true, -- two problems at once that want opposite things
		ail = true, -- a kid that shivers is cold or sick
		paws = true, -- two kids at two paws, a friend at the other paw, the packed bag
		tells = true, -- the signs of a fake, fewer with every stage
		shelf = true, -- the kids' own things, and the shelves over the windows
		check = true, -- look at the card of a kid in its seat before you grab it
		mess = true, -- what is left behind stays until somebody cleans it
		draw = true, -- kids want to draw: the case, the picture of this trip, and where it hangs
		keeps = true, -- what kids leave behind in the bus, and their goodbye at the door
		lull = true, -- one quiet stretch in every trip
		hum = true, -- a happy bus hums
		hatch = true, -- the round door at the back: a kid that missed the bus, and the way out for the fish
		cloth = true, -- a cloth over the lever until the water comes
	} :: { [string]: boolean },
}
