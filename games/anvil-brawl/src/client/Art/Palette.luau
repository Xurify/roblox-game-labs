--!strict
-- One palette and two typefaces for the whole game.
local C = Color3.fromRGB

local Palette = {
	Iron = C(78, 68, 90),
	IronDark = C(48, 41, 57),
	IronDeep = C(30, 25, 36),
	IronPale = C(128, 116, 138),
	Basalt = C(86, 72, 98),
	BasaltDark = C(50, 42, 62),
	Ember = C(255, 122, 31),
	EmberDeep = C(196, 62, 20),
	Molten = C(255, 212, 94),
	White = C(255, 244, 214),
	Teal = C(63, 167, 150),
	TealDark = C(30, 92, 88),
	TealDeep = C(22, 80, 79),
	Coral = C(232, 104, 74),
	Bone = C(255, 240, 217),
	BoneDim = C(204, 186, 170),
	Wood = C(142, 92, 62),
	WoodDark = C(92, 58, 46),
	Leather = C(150, 86, 50),
	LeatherDark = C(98, 54, 38),
	Brass = C(222, 164, 74),
	Red = C(214, 58, 44),
	Violet = C(150, 96, 210),
	Danger = C(255, 34, 132), -- "this is about to hurt you", and nothing else in the game wears it
}

local display = Font.new("rbxasset://fonts/families/DenkOne.json", Enum.FontWeight.Regular)
local text = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)

return {
	C = Palette,
	Display = display,
	Text = text,
}
