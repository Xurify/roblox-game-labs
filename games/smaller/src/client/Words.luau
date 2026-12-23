--!strict
-- Every word on the screen. Few, and only what to do.
return {
	title = "Thimble Town",
	play = "Play",
	keys = { { "W A S D", "Walk" }, { "Space", "Jump" }, { "E", "Use" }, { "Mouse", "Look" } },
	town = "Things in the town",
	-- one line at a time, at the bottom
	take = "Take one thing.",
	ready = "You are shrinking. Open a way to the little door.",
	switch = "Pull the red lever by the tree.",
	early = "Drink the cup to shrink now.",
	go = "Follow the lights to the little door.",
	flap = "Too heavy. It opens for the cat.",
	cat = "The cat wants it. Hide.",
	caught = "The cat has it. Get it back from the basket.",
	vacuum = "You dropped it.",
	tall = "Still too big.",
	empty = "You have nothing with you.",
	soon = "The little door closes soon.",
	late = "The little door is closed.",
	-- what E does
	verbs = {
		take = "Take",
		tool = "Take",
		pet = "Pet",
		drink = "Drink",
		lift = "Lift",
		set = "Put down",
	},
	preps = { drawers = "Drawers", ruler = "Ruler", wagon = "Wagon", points = "Switch", biscuit = "Biscuit" } :: { [string]: string },
	keep = "Keep one for next time",
	again = "Again",
	new = "New on the shelf",
	far = "%s: %s from the door",
	brought = "%s brought",
	lights = "Lights found: %d",
}
