--!strict
-- Every colour of the plain version in one place. Season 1 = autumn, 2 = winter.
local function c(s: string): Color3
	return Color3.fromHex(s)
end

local Paint = {
	Rooms = {
		kitchen = { wall = c("9DB08C"), low = c("6B7F62"), floor = c("9C7650") },
		hall = { wall = c("C99A66"), low = c("7C4F33"), floor = c("8A6240") },
		parlour = { wall = c("8E5F74"), low = c("5B3A47"), floor = c("7D5638") },
		nursery = { wall = c("88A7BC"), low = c("587389"), floor = c("A5825C") },
		landing = { wall = c("C7A760"), low = c("7E6034"), floor = c("8A6240") },
		bedroom = { wall = c("BB847B"), low = c("7B4F4B"), floor = c("94704E") },
		attic = { wall = c("8A6C52"), low = c("6A5140"), floor = c("75593F") },
		mainstairs = { wall = c("B98C5E"), low = c("7C4F33"), floor = c("7C5638") },
		backstairs = { wall = c("8C9A84"), low = c("6B7F62"), floor = c("7C5638") },
		sidestairs = { wall = c("7F5A70"), low = c("5B3A47"), floor = c("7C5638") },
	} :: { [string]: { wall: Color3, low: Color3, floor: Color3 } },
	Ceiling = c("D9CBB0"),
	Wood = c("6E4A2F"),
	WoodDark = c("4A3122"),
	WoodLight = c("A97C4F"),
	Cream = c("EFE3C8"),
	Iron = c("3A3A40"),
	Brass = c("D9A441"),
	Red = c("B5473A"),
	Blue = c("4C6E8F"),
	Green = c("5E7F5A"),
	White = c("F4F1EA"),
	Front = c("B8895A"), -- the outside of the house
	Roof = c("6B4048"),
	-- the two seasons
	Flame = { c("FF6A1E"), c("72AAFF") }, -- neon washes a colour out: these are deeper than they look
	Glow = { c("FFCE94"), c("B4D2FF") },
	Ground = { c("9A6B35"), c("DDE8F4") },
	Tree = { c("D9762B"), c("E8F1FA") },
	Shed = { c("E58A32"), c("F2F8FF") }, -- what falls off a thing the other family moves
	Gold = c("FFCF5C"),
	Ink = c("2A2028"),
}

return Paint
